"""Puzzle part: gear medium. The drawing is in art/blender/lib/parts.py."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from lib import parts  # noqa: E402

parts.build("gear_medium")
