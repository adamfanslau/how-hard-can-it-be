"""Gate 0 blockout: woman, proportion A (head is 42% of height)."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from lib import person  # noqa: E402

person.export_blockout("woman", "a")
