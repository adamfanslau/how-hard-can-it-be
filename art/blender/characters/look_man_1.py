"""Gate 2 look 1 for the man: hoodie."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from lib import person  # noqa: E402

person.export_look("man", 1)
