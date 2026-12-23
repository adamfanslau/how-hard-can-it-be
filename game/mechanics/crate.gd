class_name Crate
extends CharacterBody3D
## A crate the hero can push along the floor and stand on. It is heavy enough
## to hold a pressure plate down. Its origin is the middle of its base.

const GRAVITY: float = 22.0
## The highest edge between two floors that a pushed crate rides over.
const LIP: float = 0.03
## The size the crate model is drawn at.
const MODEL_SIZE: Vector3 = Vector3(0.8, 0.6, 0.8)
## How far a crate is dragged between two puffs of dust, in metres.
const DUST_EVERY: float = 0.35

@export var size: Vector3 = Vector3(0.8, 0.6, 0.8)

## Where the hero takes hold of it.
var grip: CrateGrip

var _start: Vector3
var _scrape: AudioStreamPlayer
## Counts down from the last push; the scraping sound stops when it runs out.
var _pushed: float = 0.0
## How far it has been dragged since it last raised dust.
var _dragged: float = 0.0


func _ready() -> void:
	add_to_group(&"heavy")
	var middle: Vector3 = Vector3(0.0, size.y / 2.0, 0.0)
	var model: Node3D = Kit.model("crate")
	model.scale = size / MODEL_SIZE
	add_child(model)
	add_child(Greybox.collider(size, middle))
	_start = global_position
	grip = CrateGrip.new()
	grip.crate = self
	add_child(grip)
	_scrape = Sfx.loop(&"scrape", self)


func _physics_process(delta: float) -> void:
	_pushed -= delta
	if _scrape.playing != (_pushed > 0.0):
		_scrape.playing = _pushed > 0.0
	velocity = Vector3(0.0, 0.0 if is_on_floor() else velocity.y - GRAVITY * delta, 0.0)
	move_and_slide()


## Moves the crate by `motion`, as far as it can go. `carried` is for what
## moves it without dragging it over the floor: a conveyor.
func push(motion: Vector3, carried: bool = false) -> void:
	if motion.length() > 0.0001 and is_on_floor() and not carried:
		_pushed = 0.12
		_dragged += motion.length()
		if _dragged > DUST_EVERY:
			_dragged = 0.0
			if Sfx.settled():
				Fx.dust(self, Vector3(0.0, 0.04, 0.0), 3, size.x * 0.45)
	var hit: KinematicCollision3D = move_and_collide(motion)
	if hit == null or absf(hit.get_normal().y) > 0.3:
		return
	# Stopped by something upright. If it is only the edge where one floor
	# meets another (a lift, say), ride over it.
	var rest: Vector3 = hit.get_remainder()
	if not test_move(global_transform.translated(Vector3.UP * LIP), rest):
		global_position.y += LIP
		move_and_collide(rest)


## How far the crate's side is from someone standing at `from` and facing
## along `direction`.
func gap_from(from: Vector3, direction: Vector3, radius: float) -> float:
	var half_along: float = (absf(direction.x) * size.x + absf(direction.z) * size.z) / 2.0
	return (global_position - from).dot(direction) - half_along - radius


## Back to where it started.
func reset() -> void:
	global_position = _start
	velocity = Vector3.ZERO


## True if someone standing at `from` is pressed against the crate's side and
## facing along `direction`, so that pushing can carry on. `slack` is how far
## from the side that someone may be.
func is_pushed_from(from: Vector3, direction: Vector3, radius: float, slack: float = 0.12) -> bool:
	var offset: Vector3 = global_position - from
	var sideways: Vector3 = direction.cross(Vector3.UP)
	var half_along: float = (absf(direction.x) * size.x + absf(direction.z) * size.z) / 2.0
	var half_across: float = (absf(sideways.x) * size.x + absf(sideways.z) * size.z) / 2.0
	var gap: float = gap_from(from, direction, radius)
	return (
		gap > -0.1
		and gap < slack
		and absf(offset.dot(sideways)) < half_across + radius * 0.5
		and absf(offset.y) < 0.3
	)
