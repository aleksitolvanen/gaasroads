#!/usr/bin/env python3
"""Serve Builds/ locally for testing the web export.

The page's own files (web/) are served from there when Builds/ has none.
The web export is single-threaded and needs no cross-origin isolation
headers, so this server sends none. It maps .wasm to application/wasm.

Usage: python serve_web.py [port]
"""
import sys
from functools import partial
from pathlib import Path
from http.server import HTTPServer, SimpleHTTPRequestHandler


WEB = Path(__file__).resolve().parent / "web"


class Handler(SimpleHTTPRequestHandler):
    extensions_map = SimpleHTTPRequestHandler.extensions_map | {
        ".wasm": "application/wasm", ".mp3": "audio/mpeg", ".webmanifest": "application/manifest+json"}

    def translate_path(self, path):
        # The page's own files live in web/ and reach Builds/ only when published
        found = super().translate_path(path)
        name = Path(found).name
        if not Path(found).exists() and (WEB / name).is_file():
            return str(WEB / name)
        return found


port = int(sys.argv[1]) if len(sys.argv) > 1 else 8060
httpd = HTTPServer(("127.0.0.1", port), partial(Handler, directory="Builds"))
print(f"Serving Builds/ at http://127.0.0.1:{port}/GaasRoads.html")
httpd.serve_forever()
