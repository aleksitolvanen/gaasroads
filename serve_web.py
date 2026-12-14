#!/usr/bin/env python3
"""Serve Builds/ locally for testing the web export.

The web export is single-threaded and needs no cross-origin isolation
headers, so this server sends none. It maps .wasm to application/wasm.

Usage: python serve_web.py [port]
"""
import sys
from functools import partial
from http.server import HTTPServer, SimpleHTTPRequestHandler


class Handler(SimpleHTTPRequestHandler):
    extensions_map = SimpleHTTPRequestHandler.extensions_map | {".wasm": "application/wasm"}


port = int(sys.argv[1]) if len(sys.argv) > 1 else 8060
httpd = HTTPServer(("127.0.0.1", port), partial(Handler, directory="Builds"))
print(f"Serving Builds/ at http://127.0.0.1:{port}/GaasRoads.html")
httpd.serve_forever()
