#!/usr/bin/env python3
"""Makes every sound effect of the game from arithmetic: no recordings.

    uv run --with numpy python3 art/audio/build_sounds.py        (or: make sounds)

Writes one 16-bit mono WAV per sound into game/assets/audio/sfx/, and a table of
what was made (length, level, pitch) into build/sounds/sounds.json for checking.

A sound is a function in SOUNDS that returns samples between -1 and 1. The
table gives each its loudest level in decibels below full scale, so that the
balance between sounds is set in one place. Tuned notes are in C, the key of
the music. The random numbers are seeded by the sound's name: building twice
gives the same files.
"""
from __future__ import annotations

import json
import wave
import zlib
from pathlib import Path

import numpy as np

RATE = 44100
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game" / "assets" / "audio" / "sfx"
REPORT = ROOT / "build" / "sounds"

# Notes of the music's key, in hertz.
C4, G4, C5, D5, F5, G5, C6, G6, C7 = 261.63, 392.0, 523.25, 587.33, 698.46, 783.99, 1046.5, 1568.0, 2093.0

_rng = np.random.default_rng(0)


# ------------------------------------------------------------------ pieces


def seconds(length: float) -> np.ndarray:
    """The time of every sample of a sound this long."""
    return np.arange(int(RATE * length)) / RATE


def tone(freq, length: float, shape: str = "sine") -> np.ndarray:
    """A note. `freq` is a number, or (start, end) for a glide between two."""
    t = seconds(length)
    if isinstance(freq, tuple):
        start, end = freq
        # A glide that is even to the ear: equal ratios in equal times.
        hertz = start * (end / start) ** (t / max(length, 1e-9))
    else:
        hertz = np.full_like(t, float(freq))
    phase = 2 * np.pi * np.cumsum(hertz) / RATE
    if shape == "sine":
        return np.sin(phase)
    if shape == "soft":  # a sine with a little warmth
        return (np.sin(phase) + 0.25 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase)) / 1.33
    if shape == "hollow":  # odd harmonics, like a clarinet or a game console
        return (np.sin(phase) + np.sin(3 * phase) / 3 + np.sin(5 * phase) / 5) / 1.53
    if shape == "buzz":  # many harmonics, like a motor
        out = np.zeros_like(t)
        for k in range(1, 9):
            out += np.sin(k * phase) / k
        return out / 1.8
    raise ValueError(shape)


def hiss(length: float, low: float, high: float) -> np.ndarray:
    """Noise holding only the pitches between `low` and `high` hertz.

    It is built from its spectrum, so it repeats without a click: the end runs
    into the start. That is what lets a hum or a scrape loop.
    """
    count = int(RATE * length)
    freqs = np.fft.rfftfreq(count, 1 / RATE)
    edge = 0.25  # how gently the band's edges fall away, in octaves
    with np.errstate(divide="ignore"):
        octaves = np.log2(np.maximum(freqs, 1e-6))
    gain = 1 / (1 + np.exp(-(octaves - np.log2(low)) / edge))
    gain *= 1 / (1 + np.exp((octaves - np.log2(high)) / edge))
    spectrum = gain * np.exp(2j * np.pi * _rng.random(len(freqs)))
    spectrum[0] = 0
    out = np.fft.irfft(spectrum, count)
    return out / np.max(np.abs(out))


def fade(length: float, attack: float = 0.004, decay: float = 0.1, hold: float = 0.0) -> np.ndarray:
    """Loudness over time: quick in, held, then dying away."""
    t = seconds(length)
    rise = np.clip(t / max(attack, 1e-6), 0, 1)
    fall = np.exp(-np.maximum(t - attack - hold, 0) / max(decay, 1e-6))
    return rise * fall


def swell(length: float, peak: float = 0.5) -> np.ndarray:
    """Loudness that grows to a peak part-way through and falls again."""
    t = seconds(length) / length
    return np.where(t < peak, np.sin(0.5 * np.pi * t / peak) ** 2,
                    np.cos(0.5 * np.pi * (t - peak) / (1 - peak)) ** 2)


def mix(*parts: tuple[float, np.ndarray] | np.ndarray, length: float | None = None) -> np.ndarray:
    """Adds sounds, each optionally starting late: `(0.2, sound)` starts at 0.2 s."""
    placed = [(0.0, p) if isinstance(p, np.ndarray) else p for p in parts]
    total = max(int(start * RATE) + len(part) for start, part in placed)
    if length is not None:
        total = int(length * RATE)
    out = np.zeros(total)
    for start, part in placed:
        begin = int(start * RATE)
        end = min(begin + len(part), total)
        out[begin:end] += part[: end - begin]
    return out


def tidy_ends(sound: np.ndarray, length: float = 0.004) -> np.ndarray:
    """Brings the first and last few milliseconds to silence, against clicks."""
    count = min(int(length * RATE), len(sound) // 2)
    ramp = np.linspace(0, 1, count)
    sound = sound.copy()
    sound[:count] *= ramp
    sound[-count:] *= ramp[::-1]
    return sound


def note(freq: float, length: float, shape: str = "hollow", decay: float | None = None) -> np.ndarray:
    return tone(freq, length, shape) * fade(length, 0.004, decay or length / 3)


# ------------------------------------------------------------------ sounds


def step(pitch: float) -> np.ndarray:
    """A soft shoe on a hard floor."""
    tap = hiss(0.09, 180 * pitch, 1100 * pitch) * fade(0.09, 0.002, 0.016)
    thud = tone((120 * pitch, 75 * pitch), 0.09) * fade(0.09, 0.002, 0.022)
    return mix(tap, 0.7 * thud)


def jump() -> np.ndarray:
    return tone((C5 * 0.5, C5), 0.16, "soft") * fade(0.16, 0.006, 0.07)


def land() -> np.ndarray:
    thud = tone((150, 58), 0.16) * fade(0.16, 0.002, 0.045)
    scuff = hiss(0.16, 150, 900) * fade(0.16, 0.002, 0.02)
    return mix(thud, 0.5 * scuff)


def pick_up() -> np.ndarray:
    return mix(note(G5, 0.07), (0.06, note(C6, 0.14)))


def put_down() -> np.ndarray:
    bump = tone((140, 80), 0.1) * fade(0.1, 0.002, 0.03)
    return mix(note(C6, 0.07), (0.06, note(G5, 0.12)), (0.07, 0.8 * bump))


def fuse_in() -> np.ndarray:
    click = hiss(0.03, 1800, 7000) * fade(0.03, 0.001, 0.005)
    # Mains buzz for a moment, as the contact is made.
    buzz = tone(98, 0.16, "buzz") * fade(0.16, 0.004, 0.05) * (0.6 + 0.4 * tone(49, 0.16))
    return mix(click, (0.012, 0.7 * buzz), (0.11, note(G5, 0.08)), (0.18, note(C6, 0.22)))


def fuse_out() -> np.ndarray:
    click = hiss(0.03, 1800, 7000) * fade(0.03, 0.001, 0.005)
    return mix(click, (0.02, note(C6, 0.08)), (0.09, note(G5, 0.18)))


def lever(heavy: float) -> np.ndarray:
    """A big switch thrown: a knock, a low thump, and the metal ringing."""
    knock = hiss(0.06, 250, 2800) * fade(0.06, 0.001, 0.011)
    thump = tone((110 * heavy, 62 * heavy), 0.26) * fade(0.26, 0.002, 0.07)
    ring = (tone(1320 * heavy, 0.3) + 0.6 * tone(1974 * heavy, 0.3) + 0.4 * tone(3105 * heavy, 0.3))
    ring = ring * fade(0.3, 0.001, 0.07) / 2
    return mix(knock, thump, 0.16 * ring)


def pedal(down: bool) -> np.ndarray:
    glide = (170, 105) if down else (105, 175)
    thunk = tone(glide, 0.12, "soft") * fade(0.12, 0.003, 0.035)
    click = hiss(0.02, 900, 4000) * fade(0.02, 0.001, 0.004)
    return mix(0.5 * click, thunk)


def button() -> np.ndarray:
    tick = hiss(0.02, 1500, 6000) * fade(0.02, 0.001, 0.004)
    return mix(tick, (0.045, 0.7 * tick), (0.01, 0.5 * note(C6, 0.06)))


def door(opening: bool) -> np.ndarray:
    """A sliding door on compressed air."""
    length = 0.55
    t = seconds(length) / length
    # Air: bright noise whose loudness swells and whose colour moves.
    low = hiss(length, 500, 1600)
    high = hiss(length, 1800, 6500)
    slide = t if opening else 1 - t
    air = (low * (1 - slide) + high * slide) * swell(length, 0.3 if opening else 0.6)
    rumble = tone(72, length, "soft") * swell(length, 0.5) * 0.5
    stop = tone((130, 70), 0.12) * fade(0.12, 0.002, 0.03)
    return mix(0.8 * air, rumble, (length - 0.1, 0.9 * stop))


def lift() -> np.ndarray:
    """A goods lift moving: a motor that starts, runs, and stops with a bump."""
    length = 1.9
    t = seconds(length)
    speed = np.clip(t / 0.25, 0, 1) * np.clip((length - 0.1 - t) / 0.25, 0, 1)
    hertz = 55 + 35 * speed
    phase = 2 * np.pi * np.cumsum(hertz) / RATE
    motor = sum(np.sin(k * phase) / k for k in range(1, 7)) / 1.6
    whine = np.sin(6.02 * phase) * 0.12
    rattle = hiss(length, 300, 1500) * (0.6 + 0.4 * np.sin(2 * np.pi * 11 * t)) * 0.25
    bump = tone((120, 60), 0.14) * fade(0.14, 0.002, 0.04)
    return mix((motor + whine + rattle) * speed, (length - 0.16, bump))


HUM = 120.0  # the pitch a running machine settles on
HUM_LENGTH = 2.0


def machine_hum() -> np.ndarray:
    """A running machine. It loops: every part fits the length a whole number of times."""
    t = seconds(HUM_LENGTH)
    drone = (np.sin(2 * np.pi * HUM * t) + 0.5 * np.sin(2 * np.pi * 2 * HUM * t)
             + 0.25 * np.sin(2 * np.pi * 3 * HUM * t)) / 1.75
    drone *= 1 + 0.08 * np.sin(2 * np.pi * 3 * t)
    fans = hiss(HUM_LENGTH, 350, 2200) * (1 + 0.15 * np.sin(2 * np.pi * 1.5 * t))
    return 0.75 * drone + 0.5 * fans


def machine_start() -> np.ndarray:
    """Fans and drives spinning up, with three beeps as it checks itself."""
    length = 2.6
    t = seconds(length)
    run = np.clip(t / (length - 0.4), 0, 1) ** 1.6
    hertz = 28 + (HUM - 28) * run
    phase = 2 * np.pi * np.cumsum(hertz) / RATE
    drone = (np.sin(phase) + 0.5 * np.sin(2 * phase) + 0.25 * np.sin(3 * phase)) / 1.75
    low = hiss(length, 150, 700)
    high = hiss(length, 350, 2200)
    fans = low * (1 - run) + high * run
    body = (0.75 * drone + 0.5 * fans) * np.clip(t / 0.5, 0, 1) ** 1.5
    beeps = mix((0.25, note(C6, 0.07, "sine", 0.03)), (0.55, note(C6, 0.07, "sine", 0.03)),
                (0.85, note(G6, 0.16, "sine", 0.06)), length=length)
    return body + 0.3 * beeps


def machine_stop() -> np.ndarray:
    length = 1.3
    t = seconds(length)
    run = 1 - np.clip(t / length, 0, 1) ** 0.7
    hertz = 26 + (HUM - 26) * run
    phase = 2 * np.pi * np.cumsum(hertz) / RATE
    drone = (np.sin(phase) + 0.5 * np.sin(2 * phase) + 0.25 * np.sin(3 * phase)) / 1.75
    fans = hiss(length, 250, 1600)
    return (0.75 * drone + 0.5 * fans) * run ** 1.2


def scrape() -> np.ndarray:
    """A crate dragged across the floor. It loops."""
    length = 1.0
    t = seconds(length)
    grit = hiss(length, 140, 1400)
    judder = 0.65 + 0.35 * np.sin(2 * np.pi * 13 * t) * np.sin(2 * np.pi * 2 * t)
    return grit * judder + 0.12 * np.sin(2 * np.pi * 64 * t) * judder


def van(arriving: bool) -> np.ndarray:
    """The agency's van: pulling up with a squeak of brakes, or driving off."""
    length = 1.8 if arriving else 1.6
    t = seconds(length)
    along = t / length
    if arriving:
        hertz = 150 - 85 * along ** 0.6
        loud = np.clip(along / 0.5, 0, 1) ** 1.5 * np.clip((length - t) / 0.3, 0.25, 1)
    else:
        # Up through the revs, a gear change, up again, and away.
        hertz = np.where(along < 0.45, 70 + 150 * along, 95 + 150 * (along - 0.45))
        loud = np.clip(t / 0.08, 0, 1) * (1 - along) ** 1.3
    phase = 2 * np.pi * np.cumsum(hertz) / RATE
    engine = sum(np.sin(k * phase) / k for k in range(1, 7)) / 1.6
    engine *= 1 + 0.25 * np.sin(phase / 2)
    tyres = hiss(length, 250, 1400) * 0.35
    sound = (engine + tyres) * loud
    if arriving:
        squeak = tone((2300, 1900), 0.2) * fade(0.2, 0.02, 0.07) * (1 + 0.5 * tone(31, 0.2))
        return mix(sound, (length - 0.42, 0.22 * squeak))
    slam = tone((150, 70), 0.12) * fade(0.12, 0.002, 0.03) + hiss(0.12, 300, 2500) * fade(0.12, 0.001, 0.012)
    return mix(sound, 0.8 * slam)


def ui_move() -> np.ndarray:
    return note(C6, 0.05, "sine", 0.012)


def ui_select() -> np.ndarray:
    return mix(note(C6, 0.07), (0.06, note(G6, 0.2)))


def card(arriving: bool) -> np.ndarray:
    """A sheet of paper sliding in or away."""
    length = 0.22
    paper = hiss(length, 700, 6000) * swell(length, 0.7 if arriving else 0.3)
    tap = hiss(0.03, 300, 2000) * fade(0.03, 0.001, 0.006)
    return mix(paper, (length - 0.03, 0.8 * tap)) if arriving else paper


def tick() -> np.ndarray:
    """A box ticked on the checklist."""
    scratch = hiss(0.05, 2000, 8000) * fade(0.05, 0.002, 0.012)
    return mix(0.5 * scratch, (0.03, note(G6, 0.3, "sine", 0.09)), (0.03, 0.4 * note(C7, 0.3, "sine", 0.06)))


def complete() -> np.ndarray:
    """The end of a shift: four rising notes, the last one held."""
    notes = [(0.0, C5), (0.1, G5), (0.2, C6), (0.32, G6)]
    parts = []
    for start, freq in notes:
        long = freq == G6
        length = 0.9 if long else 0.16
        voice = tone(freq, length, "hollow") + 0.5 * tone(freq * 1.004, length, "sine")
        parts.append((start, voice * fade(length, 0.005, 0.3 if long else 0.06)))
    parts.append((0.32, 0.5 * tone(C6, 0.9, "soft") * fade(0.9, 0.005, 0.3)))
    return mix(*parts)


def fizz() -> np.ndarray:
    """Something electrical giving up: crackle, and a sad little slide down."""
    length = 0.6
    t = seconds(length)
    crackle = hiss(length, 2500, 9000)
    gate = (_rng.random(len(t) // 220 + 1) > 0.45).repeat(220)[: len(t)]
    crackle = crackle * gate * np.exp(-t / 0.2)
    sigh = tone((G4, C4 * 0.75), 0.45, "hollow") * fade(0.45, 0.02, 0.16)
    return mix(crackle, (0.12, 0.6 * sigh))


def bubble() -> np.ndarray:
    return tone((420, 950), 0.06, "soft") * fade(0.06, 0.003, 0.025)


E5 = 659.25


def plug(going_in: bool) -> np.ndarray:
    """A fat plug pushed home or pulled out: a slide and a clunk, with two notes."""
    slide = hiss(0.07, 900, 3500) * swell(0.07, 0.6)
    clunk = tone((150, 90), 0.12, "soft") * fade(0.12, 0.002, 0.035)
    click = hiss(0.02, 1800, 7000) * fade(0.02, 0.001, 0.004)
    if going_in:
        return mix(0.5 * slide, (0.06, clunk), (0.06, 0.6 * click), (0.15, note(E5, 0.08)), (0.22, note(G5, 0.2)))
    return mix(0.8 * clunk, 0.5 * click, (0.03, 0.5 * slide), (0.1, note(G5, 0.07)), (0.17, note(E5, 0.16)))


def cable_taut() -> np.ndarray:
    """A cable pulled tight: a string plucked, its pitch settling with a wobble."""
    length = 0.42
    t = seconds(length)
    hertz = G4 / 2 * (1 + 0.3 * np.exp(-t / 0.04)) * (1 + 0.025 * np.sin(2 * np.pi * 17 * t))
    phase = 2 * np.pi * np.cumsum(hertz) / RATE
    string = np.sin(phase) + 0.45 * np.sin(2 * phase) + 0.2 * np.sin(3 * phase)
    snap = hiss(0.02, 1200, 5000) * fade(0.02, 0.001, 0.004)
    return mix(string * fade(length, 0.002, 0.11), 0.5 * snap)


def valve_turn() -> np.ndarray:
    """A stiff wheel turned: three squeaks over a low grind."""
    squeaks = []
    for index, start in enumerate((0.0, 0.17, 0.34)):
        rise = 1 + 0.08 * index
        squeak = tone((880 * rise, 1320 * rise), 0.11, "hollow") * swell(0.11, 0.35)
        squeaks.append((start, 0.7 * squeak))
    grind = hiss(0.55, 180, 900) * swell(0.55, 0.4)
    stop = tone((140, 85), 0.1) * fade(0.1, 0.002, 0.03)
    return mix(0.45 * grind, *squeaks, (0.5, stop))


def flow() -> np.ndarray:
    """Something starts to run through a pipe: a rush, with bubbles in it."""
    length = 0.9
    rush = hiss(length, 250, 1700) * swell(length, 0.3)
    bubbles = []
    for start, pitch in ((0.05, 330), (0.13, 520), (0.2, 410), (0.31, 620), (0.4, 470), (0.52, 560), (0.63, 390)):
        bubbles.append((start, 0.5 * tone((pitch, pitch * 1.7), 0.06) * fade(0.06, 0.004, 0.02)))
    return mix(0.6 * rush, *bubbles)


def gear(going_on: bool) -> np.ndarray:
    """A gear dropped onto its peg, or lifted off: metal on metal, and a ratchet."""
    heavy = 1.0 if going_on else 0.8
    clack = hiss(0.04, 700, 5000) * fade(0.04, 0.001, 0.008)
    ring = tone(1760 * heavy, 0.22) + 0.6 * tone(2637 * heavy, 0.22) + 0.35 * tone(4120 * heavy, 0.22)
    ring = ring * fade(0.22, 0.001, 0.05) / 2
    ratchet = hiss(0.015, 2000, 7000) * fade(0.015, 0.001, 0.003)
    ticks = [(0.07 + 0.035 * i, 0.5 * ratchet) for i in range(3 if going_on else 2)]
    thump = tone((120 * heavy, 70 * heavy), 0.12) * fade(0.12, 0.002, 0.03)
    return mix(clack, 0.6 * thump, 0.2 * ring, *ticks)


def gears_turn() -> np.ndarray:
    """Gears turning: a steady ticking over a low whirr. It loops."""
    length = 1.0
    t = seconds(length)
    tick = hiss(0.03, 1400, 5200) * fade(0.03, 0.001, 0.006)
    ticks = mix(*[(i / 8, tick * (1.0 if i % 2 == 0 else 0.7)) for i in range(8)], length=length)
    whirr = (np.sin(2 * np.pi * 90 * t) + 0.4 * np.sin(2 * np.pi * 180 * t)) * (1 + 0.1 * np.sin(2 * np.pi * 4 * t))
    return ticks + 0.3 * whirr


def gears_jam() -> np.ndarray:
    """Gears that cannot turn, or a gear that will not go on: knocks, then a dull stop."""
    knock = hiss(0.05, 400, 3000) * fade(0.05, 0.001, 0.01)
    thump = tone((150, 85), 0.14, "soft") * fade(0.14, 0.002, 0.04)
    knocks = [(start, level * (knock + 0.8 * thump[: len(knock)])) for start, level in
              ((0.0, 1.0), (0.07, 0.8), (0.13, 0.65), (0.18, 0.5))]
    bonk = tone((196, 130), 0.2, "hollow") * fade(0.2, 0.003, 0.06)
    return mix(*knocks, (0.24, 0.8 * bonk))


def belt_run() -> np.ndarray:
    """A conveyor running: a low rumble with rollers ticking by. It loops."""
    length = 2.0
    t = seconds(length)
    rumble = (np.sin(2 * np.pi * 55 * t) + 0.5 * np.sin(2 * np.pi * 110 * t)) / 1.5
    rumble *= 1 + 0.12 * np.sin(2 * np.pi * 2 * t)
    rub = hiss(length, 200, 950) * (1 + 0.2 * np.sin(2 * np.pi * 3 * t))
    tick = hiss(0.02, 900, 3200) * fade(0.02, 0.001, 0.005)
    ticks = mix(*[(i / 6, 0.5 * tick) for i in range(12)], length=length)
    return 0.7 * rumble + 0.45 * rub + ticks


def belt(starting: bool) -> np.ndarray:
    """A conveyor's motor taking up the load, or letting it go."""
    length = 0.5
    t = seconds(length) / length
    run = t ** 0.7 if starting else (1 - t) ** 0.7
    hertz = 30 + 25 * run
    phase = 2 * np.pi * np.cumsum(hertz) / RATE
    motor = (np.sin(phase) + 0.5 * np.sin(2 * phase) + 0.3 * np.sin(4 * phase)) / 1.8
    rub = hiss(length, 200, 950)
    clack = hiss(0.03, 600, 3500) * fade(0.03, 0.001, 0.007)
    body = (0.7 * motor + 0.4 * rub) * (0.25 + 0.75 * run)
    return mix(body, (0.0 if starting else length - 0.04, 0.6 * clack))


def fan_run() -> np.ndarray:
    """A fan blowing: air, beaten by the blades, over a low note. It loops."""
    length = 1.0
    t = seconds(length)
    air = hiss(length, 250, 2600) * (1 + 0.3 * np.sin(2 * np.pi * 14 * t))
    drone = np.sin(2 * np.pi * G4 / 4 * t) + 0.4 * np.sin(2 * np.pi * G4 / 2 * t)
    return air + 0.35 * drone


def panel_ok() -> np.ndarray:
    """Two things agree: the same note twice, then the one above, like a level finding its mark."""
    return mix((0.0, note(G5, 0.12, "sine", 0.08)), (0.11, note(G5, 0.12, "sine", 0.08)),
               (0.24, note(C6, 0.4, "hollow", 0.25)))


def presence(arriving: bool) -> np.ndarray:
    """An assistant notices somebody, or decides nobody is there: two soft
    notes going up, or coming down and trailing off."""
    first, second = (C5, G5) if arriving else (G5, C5)
    last = 0.34 if arriving else 0.5
    return mix((0.0, note(first, 0.16, "sine", 0.1)), (0.13, note(second, last, "sine", last * 0.7)),
               (0.13, 0.25 * note(second * 2, last, "sine", last * 0.5)))


# name: (the sound, loudest level in dB below full scale, loops, when it is heard)
SOUNDS: dict[str, tuple] = {
    "step_1": (lambda: step(1.0), -16, False, "A footstep"),
    "step_2": (lambda: step(1.12), -16, False, "A footstep"),
    "step_3": (lambda: step(0.9), -16, False, "A footstep"),
    "jump": (jump, -14, False, "Jumping"),
    "land": (land, -10, False, "Landing"),
    "pick_up": (pick_up, -12, False, "Picking something up"),
    "put_down": (put_down, -12, False, "Putting something down"),
    "fuse_in": (fuse_in, -8, False, "A fuse goes into its box"),
    "fuse_out": (fuse_out, -10, False, "A fuse is taken out"),
    "lever_on": (lambda: lever(1.0), -5, False, "A handle is pulled"),
    "lever_off": (lambda: lever(0.84), -7, False, "A handle is pushed back"),
    "pedal_down": (lambda: pedal(True), -9, False, "Weight goes onto a pedal"),
    "pedal_up": (lambda: pedal(False), -12, False, "Weight comes off a pedal"),
    "button": (button, -10, False, "A button is pressed"),
    "door_open": (lambda: door(True), -8, False, "A door opens"),
    "door_close": (lambda: door(False), -8, False, "A door closes"),
    "lift": (lift, -11, False, "The goods lift goes up or down"),
    "machine_start": (machine_start, -8, False, "A machine starts"),
    "machine_hum": (machine_hum, -21, True, "A machine is running"),
    "machine_stop": (machine_stop, -8, False, "A machine loses power"),
    "scrape": (scrape, -20, True, "A crate is pushed"),
    "van_in": (lambda: van(True), -9, False, "The agency's van pulls up"),
    "van_out": (lambda: van(False), -8, False, "The van drives off"),
    "ui_move": (ui_move, -16, False, "Moving between choices on a menu"),
    "ui_select": (ui_select, -11, False, "Choosing on a menu"),
    "card_in": (lambda: card(True), -14, False, "The job sheet arrives"),
    "card_out": (lambda: card(False), -16, False, "The job sheet is put away"),
    "tick": (tick, -10, False, "A job on the checklist is done"),
    "complete": (complete, -6, False, "The shift is finished"),
    "fizz": (fizz, -9, False, "A wrong move"),
    "bubble": (bubble, -15, False, "The temp reacts with a bubble"),
    "plug_in": (lambda: plug(True), -8, False, "A plug goes into a socket"),
    "plug_out": (lambda: plug(False), -10, False, "A plug is pulled out"),
    "cable_taut": (cable_taut, -10, False, "A cable runs out"),
    "valve_turn": (valve_turn, -11, False, "A valve's wheel is turned"),
    "flow": (flow, -12, False, "A pipe starts to flow"),
    "gear_on": (lambda: gear(True), -8, False, "A gear is hung on a peg"),
    "gear_off": (lambda: gear(False), -10, False, "A gear is taken off"),
    "gears_turn": (gears_turn, -17, True, "Gears are turning"),
    "gears_jam": (gears_jam, -9, False, "Gears jam, or a gear will not fit"),
    "belt_run": (belt_run, -20, True, "A conveyor is running"),
    "belt_start": (lambda: belt(True), -11, False, "A conveyor starts, or turns round"),
    "belt_stop": (lambda: belt(False), -12, False, "A conveyor stops"),
    "fan_run": (fan_run, -22, True, "A fan is blowing"),
    "panel_ok": (panel_ok, -12, False, "The pressure panel's two sides agree"),
    "presence_on": (lambda: presence(True), -13, False, "The assistant sees somebody in a room"),
    "presence_off": (lambda: presence(False), -13, False, "The assistant switches a room off"),
}


# ------------------------------------------------------------------ output


def main() -> None:
    global _rng
    OUT.mkdir(parents=True, exist_ok=True)
    REPORT.mkdir(parents=True, exist_ok=True)
    wanted = {f"{name}.wav" for name in SOUNDS}
    for stale in OUT.glob("*.wav"):
        if stale.name not in wanted:
            raise SystemExit(f"{stale} is not made by this script: remove it or add it to SOUNDS")
    report = []
    for name, (make, level, loops, heard) in SOUNDS.items():
        _rng = np.random.default_rng(zlib.crc32(name.encode()))
        sound = np.asarray(make(), dtype=np.float64)
        if not loops:
            sound = tidy_ends(sound)
        sound = sound / np.max(np.abs(sound)) * 10 ** (level / 20)
        samples = np.round(sound * 32767).astype("<i2")
        with wave.open(str(OUT / f"{name}.wav"), "wb") as out:
            out.setnchannels(1)
            out.setsampwidth(2)
            out.setframerate(RATE)
            out.writeframes(samples.tobytes())
        spectrum = np.abs(np.fft.rfft(sound))
        freqs = np.fft.rfftfreq(len(sound), 1 / RATE)
        report.append({
            "name": name, "heard": heard, "loops": loops,
            "seconds": round(len(sound) / RATE, 3),
            "peak_db": level,
            "rms_db": round(float(20 * np.log10(np.sqrt(np.mean(sound ** 2)))), 1),
            "strongest_hz": round(float(freqs[np.argmax(spectrum)])),
            "centre_hz": round(float((freqs * spectrum).sum() / spectrum.sum())),
            "seam": round(float(abs(sound[0] - sound[-1])), 4) if loops else None,
        })
    (REPORT / "sounds.json").write_text(json.dumps(report, indent=1) + "\n")
    for row in report:
        print(f"[sound] {row['name']:14} {row['seconds']:5.2f} s  peak {row['peak_db']:4} dB  "
              f"rms {row['rms_db']:6.1f} dB  strongest {row['strongest_hz']:5} Hz  "
              f"centre {row['centre_hz']:5} Hz" + ("  loops" if row["loops"] else ""))


if __name__ == "__main__":
    main()
