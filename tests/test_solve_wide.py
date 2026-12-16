"""solve_level.py on levels wider than ten columns and on levels whose road forks.

From the plan accepted for the level whose road forks in a wide Y: the solver
reads a level of any width, with its middle where the game keeps it, and proves
each way alone, because its yes for a whole level said only that one of its
ways can be flown.

Run: python tests/test_solve_wide.py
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
import solve_level  # noqa: E402

# Parallax from its split to the pads both ways jump to
FORK_ROWS = slice(88, 195)
# What is taken out of the right way: 60 m, further than any jump
CUT_ROWS = range(140, 170)


def solve(*args):
    """Exit code and report of one run of the solver."""
    out = io.StringIO()
    with mock.patch.object(sys, "argv", ["solve_level.py", *map(str, args)]), contextlib.redirect_stdout(out):
        try:
            solve_level.main()
        except SystemExit as end:
            return end.code, out.getvalue().splitlines()


class WideLevels(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = Path(folder.name)

    def test_blank_columns_on_both_sides_change_nothing(self):
        level = ROOT / "Levels" / "solar_aphelion.txt"
        padded = self.folder / level.name
        padded.write_text("\n".join("." * 12 + line + "." * 12 for line in level.read_text().splitlines()))
        runs = []
        for path in (level, padded):
            tape = self.folder / "run.tape"
            code, lines = solve(path, "--tape", tape)
            self.assertEqual(code, 0, lines)
            states = lines[0].split(" states")[0].split()[-1]
            runs.append((states, tape.read_text()))
        self.assertEqual(runs[0], runs[1])

    def test_a_fork_with_one_broken_way_fails(self):
        rows = (ROOT / "Levels" / "solar_parallax.txt").read_text().splitlines()
        for r in CUT_ROWS:
            rows[r] = "".join(".." if cell[1] == "R" else cell for cell in map("".join, zip(rows[r][::2], rows[r][1::2])))
        level = self.folder / "solar_fork.txt"
        level.write_text("\n".join(rows[FORK_ROWS]))
        code, lines = solve(level, "--k", "15", "--stall", "20000")
        self.assertEqual(code, 1, lines)
        self.assertEqual(len(lines), 2, lines)
        self.assertRegex(lines[0], r"left way .* classical COMPLETABLE")
        self.assertRegex(lines[1], r"right way .* NOT COMPLETABLE")
        self.assertEqual(solve(level, "--k", "15", "--way", "left")[0], 0)


if __name__ == "__main__":
    unittest.main()
