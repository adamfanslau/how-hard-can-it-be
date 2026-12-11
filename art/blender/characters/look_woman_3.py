"""Gate 2 look 3 for the woman: print tee, backpack and headphones."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from lib import person  # noqa: E402

person.export_look("woman", 3)
