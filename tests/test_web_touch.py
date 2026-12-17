#!/usr/bin/env python3
"""Touch play on a phone, upright and turned, in a real browser.

From the ask "lets make it playable in both direction without turning phone
physically": Chrome, posing as a phone held upright, shows the game upright,
and touches land where things are drawn, in the menu and in a level, before and
after the phone turns. Its Sideways button draws the sideways game a quarter
turn round on the same page, saves that choice, and Upright takes it back. Full
screen locks no direction, from "it should be on portrait or landscape based on
whatever user wants". The page script and the safe areas run only in a browser.

Your own track, from the approved plan for moving it to PROCEDURAL: in the
browser one tap on Paste, or one press of V, starts a copied track; where the
clipboard is refused a box opens to paste into, with Cancel, Play and Esc; Load
opens the browser's own file list; and text that is no track starts nothing,
its row saying so.

It exports a copy of the project with tests/web_probe.gd added, so the game
needs no hook of its own. Chrome is driven over its debugging pipe, muted.

Run:  python tests/test_web_touch.py
Pass: "WEB TOUCH OK", exit code 0. Needs Godot 4.6 with its web export
templates ($GODOT or PATH) and Chrome or Chromium ($CHROME or PATH).
"""
import base64
import json
import os
import select
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

PROJECT = Path(__file__).resolve().parent.parent
UPRIGHT = (390, 664)    # an iPhone 14 held upright, between Safari's bars
SIDEWAYS = (750, 340)   # the same phone held sideways
# A share code as C copies it
SHARE_CODE = "GAAS:300:4:10:15:10:8:0.10:2:777"
# PROCEDURAL's place among the names, and the places of its two last rows
OWN, PASTE, LOAD = 6, 8, 9
# The pause button's centre in points from the picture's top right corner:
# TouchControls.MIN_MARGIN plus half of TouchControls.BUTTON
PAUSE_INSET = 12 + 24


def export(folder):
    """Export a copy of the project with the probe as an autoload; returns the build folder."""
    godot = os.environ.get("GODOT") or shutil.which("godot")
    if not godot:
        sys.exit("WEB TOUCH: Godot not found; set GODOT")
    copy = folder / "project"
    shutil.copytree(PROJECT, copy, ignore=shutil.ignore_patterns(".git", "Builds", "tests", "raw"))
    shutil.copy(PROJECT / "tests/web_probe.gd", copy / "Scripts/web_probe.gd")
    settings = (copy / "project.godot").read_text()
    settings = settings.replace("[autoload]\n", '[autoload]\n\nWebProbe="*res://Scripts/web_probe.gd"\n', 1)
    (copy / "project.godot").write_text(settings)
    build = copy / "Builds"
    build.mkdir()
    run = [godot, "--headless", "--audio-driver", "Dummy", "--path", str(copy)]
    subprocess.run(run + ["--import"], check=True, capture_output=True, timeout=300)
    subprocess.run(run + ["--export-release", "Web", "Builds/GaasRoads.html"], check=True, capture_output=True, timeout=300)
    for source in (PROJECT / "web").glob("GaasRoads.*"):
        shutil.copy(source, build)
    return build


class Handler(SimpleHTTPRequestHandler):
    extensions_map = SimpleHTTPRequestHandler.extensions_map | {".wasm": "application/wasm"}

    def log_message(self, *args):
        pass


def serve(build):
    server = ThreadingHTTPServer(("127.0.0.1", 0), partial(Handler, directory=str(build)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server, "http://127.0.0.1:%d/GaasRoads.html" % server.server_address[1]


class Chrome:
    """One page of a headless Chrome, over its debugging pipe."""

    def __init__(self, profile):
        binary = os.environ.get("CHROME") or next(filter(None, map(shutil.which,
                ["google-chrome-stable", "google-chrome", "chromium", "chromium-browser"])), None)
        if not binary:
            sys.exit("WEB TOUCH: Chrome not found; set CHROME")
        to_chrome, self.out = os.pipe()
        self.inp, from_chrome = os.pipe()

        def wire():  # Chrome reads commands on file 3 and answers on file 4
            a, b = os.dup(to_chrome), os.dup(from_chrome)
            os.dup2(a, 3)
            os.dup2(b, 4)

        self.process = subprocess.Popen(
            [binary, "--headless=new", "--remote-debugging-pipe", "--mute-audio", "--no-first-run",
             "--enable-unsafe-swiftshader", "--user-data-dir=%s" % profile, "about:blank"],
            preexec_fn=wire, close_fds=False, start_new_session=True,
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        os.close(to_chrome)
        os.close(from_chrome)
        self.buffer = b""
        self.number = 0
        self.log = []
        self.events = []
        self.session = None
        target = next(t for t in self.send("Target.getTargets")["targetInfos"] if t["type"] == "page")
        self.session = self.send("Target.attachToTarget", targetId=target["targetId"], flatten=True)["sessionId"]
        self.send("Runtime.enable")
        self.fingers = {}

    def close(self):
        os.killpg(self.process.pid, signal.SIGKILL)
        self.process.wait(timeout=10)

    def _read(self, deadline):
        while b"\0" not in self.buffer:
            left = deadline - time.monotonic()
            if left <= 0 or not select.select([self.inp], [], [], left)[0]:
                raise TimeoutError("Chrome did not answer")
            chunk = os.read(self.inp, 1 << 16)
            if not chunk:
                raise RuntimeError("Chrome closed")
            self.buffer += chunk
        message, self.buffer = self.buffer.split(b"\0", 1)
        return json.loads(message)

    def send(self, method, **params):
        self.number += 1
        message = {"id": self.number, "method": method, "params": params}
        if self.session:
            message["sessionId"] = self.session
        os.write(self.out, json.dumps(message).encode() + b"\0")
        deadline = time.monotonic() + 60
        while True:
            answer = self._read(deadline)
            if answer.get("method") == "Runtime.consoleAPICalled":
                self.log.append(" ".join(str(a.get("value", "")) for a in answer["params"]["args"]))
            if answer.get("method") == "Page.fileChooserOpened":
                self.events.append(answer["params"])
            if answer.get("id") == self.number:
                if "error" in answer:
                    raise RuntimeError("%s: %s" % (method, answer["error"]["message"]))
                return answer["result"]

    def js(self, expression):
        return self.send("Runtime.evaluate", expression=expression, returnByValue=True)["result"].get("value")

    def phone(self, size):
        self.send("Emulation.setDeviceMetricsOverride", width=size[0], height=size[1], deviceScaleFactor=3, mobile=True)
        self.send("Emulation.setTouchEmulationEnabled", enabled=True, maxTouchPoints=5)

    def probe(self):
        return self.js("window.gaasProbe") or {}

    def until(self, condition, seconds=10):
        """The game's state once it meets the condition, or as it is when time runs out."""
        deadline = time.monotonic() + seconds
        while True:
            state = self.probe()
            try:
                if condition(state):
                    return state
            except (KeyError, IndexError):
                pass
            if time.monotonic() > deadline:
                return state
            time.sleep(0.05)

    def screen(self, x, y):
        """Where a point of the picture is on the phone's screen."""
        state = self.probe()
        # Turned, the picture's top is at the screen's right edge and its left at the screen's top
        return (state["size"][1] - y, x) if state["turned"] else (x, y)

    def _touch(self, kind):
        points = [{"x": p[0], "y": p[1], "id": i} for i, p in self.fingers.items()]
        self.send("Input.dispatchTouchEvent", type=kind, touchPoints=points)
        time.sleep(0.12)

    def down(self, finger, x, y):
        self.fingers[finger] = self.screen(x, y)
        self._touch("touchStart")

    def move(self, finger, x, y):
        self.fingers[finger] = self.screen(x, y)
        self._touch("touchMove")

    def up(self, finger):
        # Chrome keeps a finger a touchMove leaves out; touchEnd lifts the one it names
        x, y = self.fingers.pop(finger)
        self.send("Input.dispatchTouchEvent", type="touchEnd", touchPoints=[{"x": x, "y": y, "id": finger}])
        time.sleep(0.12)

    def drop(self):
        self.fingers = {}
        self._touch("touchCancel")

    def tap(self, x, y):
        self.down(9, x, y)
        self.up(9)

    def shot(self, path):
        Path(path).write_bytes(base64.b64decode(self.send("Page.captureScreenshot", format="png")["data"]))


def centre(rect):
    return rect[0] + rect[2] / 2, rect[1] + rect[3] / 2


class Checks:
    def __init__(self):
        self.failed = 0

    def __call__(self, ok, what, seen=""):
        self.failed += not ok
        print("%s %s%s" % ("ok  " if ok else "FAIL", what, "" if ok else "  [%s]" % (seen,)), flush=True)


# Headless Chrome gives no full screen and has nothing to lock, so both are
# stood in for before the page's own script reads them
FULL_SCREEN = """
window.gaasLocks = [];
Element.prototype.requestFullscreen = function () { return Promise.resolve(); };
if (window.screen.orientation) screen.orientation.lock = function (to) { gaasLocks.push(to); return Promise.resolve(); };
"""


def canvas_box(chrome):
    return chrome.js("(function(){var r=document.getElementById('canvas').getBoundingClientRect();return [r.x,r.y,r.width,r.height]})()")


def pause(chrome):
    s = chrome.probe()
    chrome.tap(s["size"][0] - PAUSE_INSET, PAUSE_INSET)
    return chrome.until(lambda s: s["paused"] and "resume" in s["panel"], 3)


def play(chrome, url, check):
    chrome.phone(UPRIGHT)
    chrome.send("Page.enable")
    chrome.send("Page.addScriptToEvaluateOnNewDocument", source=FULL_SCREEN)
    chrome.send("Page.navigate", url=url)
    s = chrome.until(lambda s: s["controls"], 90)
    if not s.get("controls"):
        check(False, "the game starts on its controls screen", (s, chrome.log[-5:]))
        return
    check(not s["turned"] and s["size"] == list(UPRIGHT) and canvas_box(chrome) == [0, 0, *UPRIGHT],
          "upright page: the picture stands upright and fills it", (s, canvas_box(chrome)))
    chrome.tap(100, 250)
    s = chrome.until(lambda s: not s["controls"])
    check(not s["controls"], "a tap closes the controls screen", s)

    opened = []
    for i, band in enumerate(s["names"]):
        chrome.tap(*centre(band))
        opened.append(chrome.until(lambda s: s["sel"] == i, 3)["sel"])
    check(opened == list(range(8)), "upright page: a tap on each of the 8 rows opens that world", opened)

    missed = []
    for i, (x, y, w, h) in enumerate(chrome.probe()["names"]):
        for at in (y + 3, y + h - 3):
            chrome.tap(x + w - 30, y + h / 2)  # choose it from another row first, then the edge
            chrome.tap(*centre(chrome.probe()["names"][(i + 3) % 8]))
            chrome.until(lambda s: s["sel"] == (i + 3) % 8, 3)
            chrome.tap(x + w - 30, at)
            seen = chrome.until(lambda s: s["sel"] == i, 3)["sel"]
            if seen != i:
                missed.append((i, at, seen))
    check(not missed, "upright page: taps 3 points inside each row's edges open the right world", missed)

    chrome.tap(*centre(chrome.probe()["buttons"]["screen"]))
    time.sleep(0.5)
    check(chrome.js("gaasLocks") == [], "full screen on the upright game locks no direction", chrome.js("gaasLocks"))

    chrome.tap(*centre(chrome.probe()["names"][0]))
    s = chrome.until(lambda s: s["sel"] == 0 and len(s["cells"]) == 3, 3)
    chrome.tap(*centre(s["cells"][0]))
    s = chrome.until(lambda s: s["scene"] == "Game" and s["ready"], 60)
    check(s["scene"] == "Game" and not s["paused"] and s["fov"] == 80, "a tap on the first level starts it, with the upright camera", s)

    chrome.down(1, 100, 450)
    s = chrome.until(lambda s: abs(s["stick"][0] - 100) < 1, 3)
    check(abs(s["stick"][0] - 100) < 1 and abs(s["stick"][1] - 450) < 1, "the stick starts under the thumb", s["stick"])
    for to, held, what in [((160, 450), ["right"], "pushed right steers right"), ((40, 450), ["left"], "pushed left steers left"),
                           ((100, 380), ["up"], "pushed up gives gas"), ((100, 520), ["down"], "pulled down brakes")]:
        chrome.move(1, 100, 450)
        chrome.move(1, *to)
        s = chrome.until(lambda s: s["held"] == held, 3)
        check(s["held"] == held, "thumb " + what, s["held"])
    chrome.move(1, 100, 450)
    chrome.move(1, 160, 450)
    chrome.down(2, 300, 450)
    s = chrome.until(lambda s: s["held"] == ["right", "accept"], 3)
    check(s["held"] == ["right", "accept"], "a second finger on the right half jumps while steering", s["held"])
    chrome.up(2)
    s = chrome.until(lambda s: s["held"] == ["right"], 3)
    check(s["held"] == ["right"], "lifting the jump finger keeps steering", s["held"])
    chrome.down(2, chrome.probe()["size"][0] / 2 + 6, 300)
    s = chrome.until(lambda s: "accept" in s["held"], 3)
    check("accept" in s["held"], "just right of the middle jumps", s["held"])
    chrome.up(1)
    s = chrome.until(lambda s: s["held"] == ["accept"], 3)
    check(s["held"] == ["accept"], "lifting the stick thumb keeps the jump held", s["held"])
    chrome.up(2)
    s = chrome.until(lambda s: s["held"] == [], 3)
    check(s["held"] == [], "lifting all releases everything", s["held"])

    chrome.down(1, 100, 450)
    chrome.move(1, 160, 450)
    chrome.down(2, 300, 450)
    chrome.until(lambda s: s["held"] == ["right", "accept"], 3)
    chrome.phone(SIDEWAYS)
    s = chrome.until(lambda s: s["size"] == list(SIDEWAYS) and s["held"] == [] and s["fov"] == 75)
    check(not s["turned"] and s["held"] == [] and s["fov"] == 75 and s["scene"] == "Game" and not s["paused"]
          and canvas_box(chrome) == [0, 0, *SIDEWAYS],
          "phone turned sideways mid-level: touches let go, the sideways view fills the page, the level goes on", (s, canvas_box(chrome)))
    chrome.drop()
    chrome.down(1, 120, 260)
    chrome.move(1, 180, 260)
    s = chrome.until(lambda s: s["held"] == ["right"], 3)
    check(s["held"] == ["right"], "sideways page: thumb pushed right steers right", s["held"])
    chrome.up(1)
    chrome.down(2, 600, 260)
    s = chrome.until(lambda s: s["held"] == ["accept"], 3)
    check(s["held"] == ["accept"], "sideways page: right half jumps", s["held"])
    chrome.up(2)

    chrome.phone(UPRIGHT)
    chrome.until(lambda s: s["size"] == list(UPRIGHT))
    time.sleep(0.06)
    chrome.down(2, 300, 450)
    s = chrome.until(lambda s: "accept" in s["held"], 3)
    check(s["fov"] == 80 and "accept" in s["held"], "60 ms after turning back upright a finger on the right half jumps", s)
    chrome.up(2)
    s = chrome.probe()
    check(not s["paused"], "turning upright does not pause", s)

    # Safe areas of the upright screen: the camera at its top, the home bar at its bottom
    chrome.send("Emulation.setSafeAreaInsetsOverride", insets={"top": 47, "bottom": 34})
    s = chrome.until(lambda s: s["insets"] == [0, 47, 0, 34], 5)
    check(s["insets"] == [0, 47, 0, 34], "upright: the insets are the screen's own", s["insets"])
    chrome.send("Emulation.setSafeAreaInsetsOverride", insets={})
    s = chrome.until(lambda s: s["insets"] == [0, 0, 0, 0], 5)

    s = pause(chrome)
    check(s["paused"] and "turn" in s["panel"], "the pause button at the top right pauses, and the panel offers Sideways", s)
    chrome.tap(*centre(s["panel"]["turn"]))
    s = chrome.until(lambda s: s["turned"] and s["size"] == list(reversed(UPRIGHT)) and s["fov"] == 75)
    check(s["turned"] and s["paused"] and s["size"] == list(reversed(UPRIGHT)) and s["fov"] == 75,
          "Sideways draws the sideways game on the upright page and keeps the pause", s)
    chrome.send("Emulation.setSafeAreaInsetsOverride", insets={"top": 47, "bottom": 34})
    s = chrome.until(lambda s: s["insets"] == [47, 0, 34, 0], 5)
    check(s["insets"] == [47, 0, 34, 0], "turned: the camera side is the picture's left, the home bar its right", s["insets"])
    chrome.send("Emulation.setSafeAreaInsetsOverride", insets={})
    chrome.until(lambda s: s["insets"] == [0, 0, 0, 0], 5)
    chrome.tap(*centre(chrome.probe()["panel"]["resume"]))
    chrome.until(lambda s: not s["paused"], 3)
    chrome.down(1, 120, 300)
    chrome.move(1, 180, 300)
    chrome.down(2, 520, 300)
    s = chrome.until(lambda s: s["held"] == ["right", "accept"], 3)
    check(s["held"] == ["right", "accept"], "turned picture: touches steer and jump where they are drawn", s["held"])
    chrome.up(2)
    chrome.up(1)

    # The choice is saved: a fresh visit opens turned
    chrome.js("window.gaasProbe = null")
    chrome.send("Page.navigate", url=url)
    s = chrome.until(lambda s: s["scene"] == "MainMenu" and s["turned"] and s["size"] == list(reversed(UPRIGHT)), 90)
    check(s.get("turned") and s["buttons"].get("turn"), "the next visit opens sideways and offers the way back", s)
    time.sleep(0.5)  # the first frames after loading are slow enough to swallow a tap
    chrome.tap(*centre(chrome.probe()["buttons"]["screen"]))
    time.sleep(0.5)
    check(chrome.js("gaasLocks") == [], "full screen on the sideways game locks no direction", chrome.js("gaasLocks"))
    chrome.tap(*centre(chrome.probe()["buttons"]["turn"]))
    s = chrome.until(lambda s: not s["turned"] and s["size"] == list(UPRIGHT))
    check(not s["turned"] and canvas_box(chrome) == [0, 0, *UPRIGHT], "Upright takes the upright game back", (s, canvas_box(chrome)))


def box_open(chrome, wanted=True, seconds=5):
    deadline = time.monotonic() + seconds
    while bool(chrome.js("!!document.getElementById('gaas-paste')")) != wanted and time.monotonic() < deadline:
        time.sleep(0.05)
    return bool(chrome.js("!!document.getElementById('gaas-paste')"))


def press_box(chrome, what):
    """A tap on a part of the paste box, which stands upright on the screen, not turned with the game."""
    x, y = chrome.js("(function(){var r=document.querySelector('#gaas-paste %s').getBoundingClientRect();"
            "return [r.x+r.width/2,r.y+r.height/2]})()" % what)
    for kind, points in (("touchStart", [{"x": x, "y": y, "id": 1}]), ("touchEnd", [])):
        chrome.send("Input.dispatchTouchEvent", type=kind, touchPoints=points)
    time.sleep(0.12)


def key(chrome, code, name, number):
    for kind in ("keyDown", "keyUp"):
        chrome.send("Input.dispatchKeyEvent", type=kind, code=code, key=name, windowsVirtualKeyCode=number)
        time.sleep(0.08)


def copy_text(chrome, text):
    chrome.send("Runtime.evaluate", expression="navigator.clipboard.writeText(%s)" % json.dumps(text),
            awaitPromise=True, userGesture=True)


def own_page(chrome, url):
    """A fresh visit with PROCEDURAL open on the phone; the controls screen was seen on the first one."""
    chrome.phone(UPRIGHT)
    # Straight from page to page: after about:blank in between, Chrome delivered no touches
    chrome.js("window.gaasProbe = null")
    chrome.send("Page.navigate", url=url)
    s = chrome.until(lambda s: s["scene"] == "MainMenu" and not s["controls"] and not s["turned"], 90)
    time.sleep(0.5)  # the first frames after loading are slow enough to swallow a tap
    chrome.tap(*centre(chrome.probe()["names"][OWN]))
    return chrome.until(lambda s: s["sel"] == OWN and len(s["cells"]) == 10, 5)


def pick(chrome, row, path):
    chrome.events.clear()
    chrome.tap(*centre(chrome.probe()["cells"][row]))
    deadline = time.monotonic() + 5
    while not chrome.events and time.monotonic() < deadline:
        chrome.js("0")  # reads the events waiting on the pipe
        time.sleep(0.05)
    if chrome.events:
        chrome.send("DOM.setFileInputFiles", files=[str(path)], backendNodeId=chrome.events[0]["backendNodeId"])
    return bool(chrome.events)


def own_track(chrome, url, folder, check):
    origin = url.rsplit("/", 1)[0]
    chrome.send("Page.setInterceptFileChooserDialog", enabled=True)
    chrome.send("Browser.setPermission", permission={"name": "clipboard-read"}, setting="denied", origin=origin)

    s = own_page(chrome, url)
    check(s.get("sel") == OWN and len(s["cells"]) == 10, "a tap on PROCEDURAL shows the ten rows of your own track", s)
    chrome.tap(*centre(s["cells"][PASTE]))
    check(box_open(chrome), "clipboard refused: a tap on Paste opens the box", chrome.log[-5:])
    press_box(chrome, "button[type=button]")
    s = chrome.probe()
    check(not box_open(chrome, False) and s["scene"] == "MainMenu", "Cancel closes the box and starts nothing", s)
    chrome.tap(*centre(s["cells"][PASTE]))
    box_open(chrome)
    press_box(chrome, "textarea")
    chrome.send("Input.insertText", text=SHARE_CODE)
    press_box(chrome, "button[type=submit]")
    s = chrome.until(lambda s: s["scene"] == "Game", 30)
    check(s["scene"] == "Game" and s["seed"] == 777, "Play in the box starts the pasted track", s)

    chrome.send("Browser.grantPermissions", permissions=["clipboardReadWrite", "clipboardSanitizedWrite"], origin=origin)
    s = own_page(chrome, url)
    copy_text(chrome, "see you on Friday")
    chrome.tap(*centre(s["cells"][PASTE]))
    s = chrome.until(lambda s: s["rows"][PASTE] == "No track copied", 5)
    check(s["scene"] == "MainMenu" and s["rows"][PASTE] == "No track copied",
          "copied text that is no track starts nothing and the row says so", s)
    copy_text(chrome, SHARE_CODE)
    chrome.tap(*centre(s["cells"][PASTE]))
    s = chrome.until(lambda s: s["scene"] == "Game", 30)
    check(s["scene"] == "Game" and s["seed"] == 777, "one tap on Paste starts a copied track", s)

    s = own_page(chrome, url)
    wrong = folder / "notes.txt"
    wrong.write_text("see you on Friday\n")
    opened = pick(chrome, LOAD, wrong)
    s = chrome.until(lambda s: s["rows"][LOAD] == "Not a track file", 5)
    check(opened and s["scene"] == "MainMenu" and s["rows"][LOAD] == "Not a track file",
          "Load opens the browser's file list; a file that is no track starts nothing", (opened, s))
    level = PROJECT / "Levels/nebula_prelude.txt"
    opened = pick(chrome, LOAD, level)
    s = chrome.until(lambda s: s["scene"] == "Game", 30)
    check(opened and s["scene"] == "Game" and s["track"].split() == level.read_text().split(),
          "a picked track file plays its rows", (opened, s.get("scene")))

    # A computer: keys, and PROCEDURAL only highlighted in the list of worlds
    chrome.send("Emulation.setTouchEmulationEnabled", enabled=False)
    chrome.send("Emulation.setDeviceMetricsOverride", width=1280, height=720, deviceScaleFactor=1, mobile=False)
    for allowed in (True, False):
        if not allowed:
            chrome.send("Browser.resetPermissions")
            chrome.send("Browser.setPermission", permission={"name": "clipboard-read"}, setting="denied", origin=origin)
        chrome.js("window.gaasProbe = null")
        chrome.send("Page.navigate", url=url)
        chrome.until(lambda s: s["scene"] == "MainMenu" and not s["turned"], 90)
        time.sleep(0.5)
        for _ in range(OWN):
            key(chrome, "ArrowDown", "ArrowDown", 40)
        s = chrome.until(lambda s: s["sel"] == OWN, 5)
        if allowed:
            copy_text(chrome, SHARE_CODE)
        key(chrome, "KeyV", "v", 86)
        if allowed:
            s = chrome.until(lambda s: s["scene"] == "Game", 30)
            check(s["scene"] == "Game" and s["seed"] == 777, "one press of V starts a copied track", s)
        else:
            check(box_open(chrome), "clipboard refused: V opens the box", chrome.log[-5:])
            key(chrome, "Escape", "Escape", 27)
            s = chrome.probe()
            check(not box_open(chrome, False) and s["scene"] == "MainMenu" and s["sel"] == OWN, "Esc closes the box", s)


def main():
    signal.alarm(900)  # nothing here may wait for ever
    check = Checks()
    with tempfile.TemporaryDirectory(prefix="gaas-web-") as temp:
        build = export(Path(temp))
        server, url = serve(build)
        chrome = Chrome(Path(temp) / "profile")
        try:
            play(chrome, url, check)
            own_track(chrome, url, Path(temp), check)
        finally:
            chrome.close()
            server.shutdown()
    print("WEB TOUCH %s" % ("OK" if not check.failed else "FAIL (%d checks)" % check.failed))
    return 1 if check.failed else 0


if __name__ == "__main__":
    sys.exit(main())
