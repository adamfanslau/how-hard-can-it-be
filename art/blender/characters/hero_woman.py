"""The woman hero."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from lib import person  # noqa: E402

person.export_hero("woman")
