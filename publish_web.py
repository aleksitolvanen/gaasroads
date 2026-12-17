#!/usr/bin/env python3
"""Publish the Web build at tolvanen.dev/gaasroads.

Exports the Web preset, checks the pack and writes the gaasroads/ folder of a
tolvanen-dev checkout. That repository is served as-is by Cloudflare Pages, so
a push to its master branch publishes the folder.

Usage: python publish_web.py <tolvanen-dev checkout> [--push] [--skip-export]

Without --push the folder is only written, for a local check. The Godot binary
comes from --godot, $GODOT or PATH.
"""
import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

PROJECT = Path(__file__).resolve().parent
BUILDS = PROJECT / "Builds"
WEB = PROJECT / "web"
NAME = "GaasRoads"
FOLDER = "gaasroads"

# Files the page needs beside the engine: the song for the page's own audio
# player, the script that starts it and caps the phone's drawing size, the
# home-screen app manifest and its icons. The export does not make them; they
# come from web/ and the page's head include names them.
PAGE_FILES = [
    f"{NAME}.page.js",
    f"{NAME}.song.mp3",
    f"{NAME}.webmanifest",
    f"{NAME}.icon-192.png",
    f"{NAME}.icon-512.png",
]

# Cloudflare Pages refuses files over 25 MiB, and one such file fails the whole
# deploy, every other page on the site included.
MAX_FILE = 25 * 1024 * 1024
PART_SIZE = 20 * 1024 * 1024

# Stands in for the single engine file when the Godot loader fetches it. The
# content type is checked because Pages answers a missing file with the site's
# home page and status 200.
LOADER = """<script>
(function () {
	var PARTS = [%(parts)s];
	var realFetch = window.fetch.bind(window);
	window.fetch = function (input, init) {
		var url = String(input.url || input);
		if (!/%(name)s\\.wasm$/.test(url.split('?')[0])) return realFetch(input, init);
		var base = url.slice(0, url.lastIndexOf('/') + 1), next = 0, reader = null;
		var body = new ReadableStream({
			pull: async function (controller) {
				for (;;) {
					if (!reader) {
						if (next >= PARTS.length) { controller.close(); return; }
						var response = await realFetch(base + PARTS[next++]);
						var type = response.headers.get('Content-Type') || '';
						if (!response.ok || type.split(';')[0].trim() !== 'application/wasm') {
							throw new Error('%(name)s: no engine part at ' + response.url +
								' (HTTP ' + response.status + ', ' + type + ')');
						}
						reader = response.body.getReader();
					}
					var chunk = await reader.read();
					if (chunk.done) { reader = null; continue; }
					controller.enqueue(chunk.value);
					return;
				}
			}
		});
		return Promise.resolve(new Response(body, { headers: { 'Content-Type': 'application/wasm' } }));
	};
})();
</script>
"""


def run(*command, cwd=PROJECT):
    subprocess.run([str(part) for part in command], cwd=cwd, check=True)


def output(*command, cwd):
    return subprocess.run(command, cwd=cwd, check=True, capture_output=True, text=True).stdout.strip()


def export(godot):
    BUILDS.mkdir(exist_ok=True)
    # A fresh checkout has no imported assets yet
    run(godot, "--headless", "--path", ".", "--import")
    run(godot, "--headless", "--path", ".", "--export-release", "Web", f"Builds/{NAME}.html")


def check_page_files(page, files):
    """What is wrong with the page's own files, as a list of sentences; empty when all is well."""
    problems = []
    for name in PAGE_FILES:
        if not files.get(name):
            problems.append(f"{name} is missing or empty")
    if problems:
        return problems
    for name in (f"{NAME}.page.js", f"{NAME}.webmanifest"):
        if f'"{name}"' not in page:
            problems.append(f"the exported page does not load {name}")
    # An MP3 file opens with an ID3 tag or an MPEG frame header; an Ogg or MP4 file does not
    song = files[f"{NAME}.song.mp3"]
    if not (song[:3] == b"ID3" or (song[:1] == b"\xff" and song[1:2] != b"" and song[1] & 0xE0 == 0xE0)):
        problems.append(f"{NAME}.song.mp3 is not an MP3 file, the one format every browser plays")
    if f"{NAME}.song.mp3" not in files[f"{NAME}.page.js"].decode("utf-8"):
        problems.append(f"{NAME}.page.js does not play {NAME}.song.mp3")
    try:
        manifest = json.loads(files[f"{NAME}.webmanifest"])
    except ValueError as error:
        return problems + [f"{NAME}.webmanifest is not JSON: {error}"]
    if manifest.get("display") not in ("fullscreen", "standalone"):
        problems.append(f"{NAME}.webmanifest opens the page with browser bars")
    for icon in manifest.get("icons", []):
        if icon["src"] not in files:
            problems.append(f"{NAME}.webmanifest names {icon['src']}, which is not published")
    if not manifest.get("icons"):
        problems.append(f"{NAME}.webmanifest has no icons")
    return problems


def name_scripts_by_content(page, files):
    """The page, asking for each of its scripts at an address that changes with the script."""
    # The site has browsers keep a script for four hours but fetch the page and the
    # pack on every visit, so after a release they would run the new game with the old script
    for name, data in files.items():
        if name.endswith(".js"):
            version = hashlib.sha256(data).hexdigest()[:12]
            page = page.replace(f'src="{name}"', f'src="{name}?v={version}"')
    return page


def build_folder():
    """The folder's files as {name: bytes}, built whole before anything is written."""
    page = (BUILDS / f"{NAME}.html").read_text(encoding="utf-8")
    if page.count("</head>") != 1:
        sys.exit("publish: expected one </head> in the exported page")

    files = {}
    for source in sorted(BUILDS.glob(f"{NAME}.*")):
        if source.suffix not in (".html", ".wasm", ".import"):
            files[source.name] = source.read_bytes()
    for name in PAGE_FILES:
        source = WEB / name
        files[name] = source.read_bytes() if source.exists() else b""
    problems = check_page_files(page, files)
    if problems:
        sys.exit("publish: " + "; ".join(problems))

    engine = (BUILDS / f"{NAME}.wasm").read_bytes()
    parts = []
    for start in range(0, len(engine), PART_SIZE):
        # The .wasm ending keeps Cloudflare compressing each part
        part = f"{NAME}.part{len(parts)}.wasm"
        files[part] = engine[start:start + PART_SIZE]
        parts.append(part)

    loader = LOADER % {"name": NAME, "parts": ", ".join(f"'{p}'" for p in parts)}
    page = name_scripts_by_content(page, files)
    files["index.html"] = page.replace("</head>", loader + "</head>").encode("utf-8")

    for name, data in files.items():
        if len(data) > MAX_FILE:
            sys.exit(f"publish: {name} is {len(data):,} bytes, over the {MAX_FILE:,} byte limit")
    return files


def write_folder(folder, files):
    folder.mkdir(exist_ok=True)
    # An earlier release may have had more engine parts
    for old in [*folder.glob(f"{NAME}.*"), folder / "index.html"]:
        old.unlink(missing_ok=True)
    for name, data in files.items():
        (folder / name).write_bytes(data)
        print(f"{FOLDER}/{name}: {len(data):,} bytes")


def publish(site, version):
    run("git", "add", "--all", "--", FOLDER, cwd=site)
    if not output("git", "status", "--porcelain", "--", FOLDER, cwd=site):
        print("publish: the site already holds this build")
    else:
        # The path limits the commit to the game, whatever else is staged
        run("git", "commit", "-m", f"{FOLDER}: {version}", "--", FOLDER, cwd=site)
    run("git", "push", "origin", "master", cwd=site)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("site", type=Path, help="a tolvanen-dev checkout")
    parser.add_argument("--push", action="store_true", help="commit the folder and push master")
    parser.add_argument("--skip-export", action="store_true", help="use what is in Builds/ already")
    parser.add_argument("--godot", default=os.environ.get("GODOT") or shutil.which("godot"),
                        help="Godot 4.6 binary")
    args = parser.parse_args()
    site = args.site.resolve()
    if not (site / ".git").exists():
        sys.exit(f"publish: {site} is not a git checkout")
    if not args.godot:
        sys.exit("publish: Godot not found; pass --godot or set GODOT")
    if args.push:
        if output("git", "branch", "--show-current", cwd=site) != "master":
            sys.exit("publish: --push needs the site checkout on master")

    if not args.skip_export:
        export(args.godot)
    # Never publish a pack that carries anything but the game's own files
    run(args.godot, "--headless", "--path", ".", "-s", "tests/check_pack.gd", "--", f"Builds/{NAME}.pck")
    files = build_folder()
    if args.push:
        # Other pages push to this repository often, so pull as late as possible
        run("git", "pull", "--ff-only", "origin", "master", cwd=site)
    write_folder(site / FOLDER, files)

    if args.push:
        publish(site, output("git", "describe", "--always", "--dirty", cwd=PROJECT))


if __name__ == "__main__":
    main()
