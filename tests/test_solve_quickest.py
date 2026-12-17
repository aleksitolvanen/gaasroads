"""solve_level.py --quickest, which the medal times are worked out from.

From the approved medal plan: a flat straight level's quickest run is full
throttle all the way, and a level that forces the ship to slow down takes
longer than that.

Run: python tests/test_solve_quickest.py
"""
import contextlib
import io
import re
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
import solve_level  # noqa: E402

ROAD = "1." * 10
GAP = ".." * 10
# Four 22 m gaps with 6 m of road after each: a jump at top speed flies 24 m,
# so no run lands them all without braking
HOPS = [ROAD] * 8 + ([GAP] * 11 + [ROAD] * 3) * 4 + [ROAD] * 8


class Quickest(unittest.TestCase):
    def quickest(self, rows):
        with tempfile.TemporaryDirectory() as folder:
            level = Path(folder) / "grid_probe.txt"
            level.write_text("\n".join(rows) + "\n")
            out = io.StringIO()
            with mock.patch.object(sys, "argv", ["solve_level.py", str(level), "--quickest"]), \
                    contextlib.redirect_stdout(out), self.assertRaises(SystemExit) as end:
                solve_level.main()
        self.assertEqual(end.exception.code, 0, out.getvalue())
        return float(re.search(r"quickest ([\d.]+)s", out.getvalue())[1])

    def test_a_flat_straight_level_is_full_throttle(self):
        # 1.5 s from 12 to 30 m/s over 31.5 m, then 30 m/s to 5 m past the
        # last of 60 rows: 1.5 + (2 x 60 + 19.5) / 30
        self.assertAlmostEqual(self.quickest([ROAD] * 60), 6.15, delta=0.03)

    def test_a_forced_slowdown_costs_time(self):
        # 72 rows: full throttle would take 1.5 + (2 x 72 + 19.5) / 30
        self.assertGreater(self.quickest(HOPS), 6.95 + 0.1)


if __name__ == "__main__":
    unittest.main()
