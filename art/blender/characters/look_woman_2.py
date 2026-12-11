"""Gate 2 look 2 for the woman: shirt with pens in the pocket."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from lib import person  # noqa: E402

person.export_look("woman", 2)
