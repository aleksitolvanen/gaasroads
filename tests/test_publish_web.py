"""publish_web.py must refuse a page folder that cannot play the song or install.
A changed page script must reach a phone that still holds the one before.

Run: python tests/test_publish_web.py
"""
import json
import re
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import publish_web as pw  # noqa: E402

REAL = {name: (pw.WEB / name).read_bytes() for name in pw.PAGE_FILES}
PAGE = '<script src="GaasRoads.page.js"></script><link rel="manifest" href="GaasRoads.webmanifest">'


class PageFiles(unittest.TestCase):
    def test_the_shipped_files_pass(self):
        self.assertEqual(pw.check_page_files(PAGE, dict(REAL)), [])

    def test_a_missing_song_fails(self):
        files = dict(REAL)
        files[f"{pw.NAME}.song.mp3"] = b""
        self.assertIn("GaasRoads.song.mp3 is missing or empty", pw.check_page_files(PAGE, files))

    def test_an_mp4_song_fails(self):
        files = dict(REAL)
        files[f"{pw.NAME}.song.mp3"] = bytes(4) + b"ftyp" + bytes(100)
        self.assertTrue(any("not an MP3 file" in p for p in pw.check_page_files(PAGE, files)))

    def test_an_ogg_song_fails(self):
        files = dict(REAL)
        files[f"{pw.NAME}.song.mp3"] = b"OggS" + bytes(100)
        self.assertTrue(any("not an MP3 file" in p for p in pw.check_page_files(PAGE, files)))

    def test_a_page_that_does_not_load_the_script_fails(self):
        problems = pw.check_page_files("<head></head>", dict(REAL))
        self.assertIn("the exported page does not load GaasRoads.page.js", problems)
        self.assertIn("the exported page does not load GaasRoads.webmanifest", problems)

    def test_a_manifest_with_browser_bars_or_an_unpublished_icon_fails(self):
        files = dict(REAL)
        manifest = json.loads(files[f"{pw.NAME}.webmanifest"])
        manifest["display"] = "browser"
        manifest["icons"][0]["src"] = "nothing.png"
        files[f"{pw.NAME}.webmanifest"] = json.dumps(manifest).encode()
        problems = pw.check_page_files(PAGE, files)
        self.assertTrue(any("browser bars" in p for p in problems))
        self.assertTrue(any("nothing.png" in p for p in problems))

    def test_a_changed_script_is_published_at_a_new_address(self):
        """From the report "mobile phone is forcing the game into landscape?": phones ran the
        new game with the page script they still held from the release before."""
        def published(script):
            with tempfile.TemporaryDirectory() as folder:
                builds, web = Path(folder, "Builds"), Path(folder, "web")
                builds.mkdir()
                web.mkdir()
                (builds / "GaasRoads.html").write_text(f"<head>{PAGE}</head>", encoding="utf-8")
                (builds / "GaasRoads.wasm").write_bytes(b"\0asm")
                for name, data in (REAL | {"GaasRoads.page.js": script}).items():
                    (web / name).write_bytes(data)
                with mock.patch.multiple(pw, BUILDS=builds, WEB=web):
                    page = pw.build_folder()["index.html"].decode("utf-8")
            return re.search(r'<script src="(GaasRoads\.page\.js[^"]*)"', page).group(1)

        script = REAL["GaasRoads.page.js"]
        self.assertNotEqual(published(script + b"\n"), published(script))


if __name__ == "__main__":
    unittest.main()
