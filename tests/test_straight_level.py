"""straight_level.py, and the levels it measures.

From the request for more steering: "In general we should avoid being able to go
straight for long periods of time."

Run: python tests/test_straight_level.py
"""
import contextlib
import io
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
import straight_level  # noqa: E402

BOOTSTRAP = ROOT / "Levels" / "grid_bootstrap.txt"
# What is taken out of the straightened Bootstrap: 40 m, further than its ship
# jumps in The Grid (32 m)
HOLE_ROWS = range(100, 120)


def measure(*args):
    """Exit code and report of one run of the check."""
    out = io.StringIO()
    with mock.patch.object(sys, "argv", ["straight_level.py", *map(str, args)]), contextlib.redirect_stdout(out):
        try:
            straight_level.main()
        except SystemExit as end:
            return end.code, out.getvalue().splitlines()


def without_bends():
    """Bootstrap's rows with the whole lane on columns 4 and 5: the same holes,
    steps and length, and nothing to steer for."""
    rows = []
    for line in BOOTSTRAP.read_text().splitlines():
        floor = [height for height in line[::2] if height not in ".9"]
        rows.append("." * 8 + f"{floor[0]}." * 2 + "." * 8 if floor else "." * 20)
    return rows


class StraightParts(unittest.TestCase):
    def measure_rows(self, rows):
        with tempfile.TemporaryDirectory() as folder:
            level = Path(folder) / BOOTSTRAP.name
            level.write_text("\n".join(rows))
            return measure(level)

    def test_no_authored_level_goes_straight_for_long(self):
        code, lines = measure(ROOT / "Levels" / "*.txt")
        self.assertEqual(code, 0, "\n".join(line for line in lines if "TOO LONG" in line))

    def test_a_lane_without_bends_is_one_straight_part(self):
        code, lines = self.measure_rows(without_bends())
        self.assertEqual(code, 1, lines)
        # runway and level are 286 rows: 570 m from the first to the last, at 30 m/s
        self.assertRegex(lines[0], r" 19\.0 s  rows -24\.\.261 ")

    def test_a_hole_too_long_to_jump_ends_a_straight_part(self):
        rows = without_bends()
        for r in HOLE_ROWS:
            rows[r] = "." * 20
        code, lines = self.measure_rows(rows)
        self.assertEqual(code, 0, lines)
        # 142 rows are left behind the hole: 282 m, and half a metre of the ship's nose
        self.assertRegex(lines[0], r" 9\.4 s  rows 119\.\.261 ")


if __name__ == "__main__":
    unittest.main()
