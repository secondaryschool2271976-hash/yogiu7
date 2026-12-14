#!/usr/bin/env python3
"""Run the in-app update download cell against a local server that can break the transfer.

The cell (game/tests/update_download_cell.gd) drives UpdateFeed with its installer and
browser seams injected, so nothing real is opened. This runner serves the feed and the APK
from a local http.server with Range support and three fault modes, then asserts on the
cell's own lines AND on the server's request log - which is what proves a resume continued
from the byte it stopped at and a failed verification refetched from byte 0, instead of
only proving that a good download works.

    python tools/tests/update_download_cell.py --godot /path/to/godot --scenario cut
    python tools/tests/update_download_cell.py --godot ... --project game --scenario all

Scenarios: clean, cut, poison, unverifiable, all. Exit 0 only when every assertion holds.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import socket
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

PAYLOAD = bytes(range(256)) * (5 * 1024 * 1024 // 256)   # exactly 5 MiB
PAYLOAD_SHA = hashlib.sha256(PAYLOAD).hexdigest()
CHUNK = 2 * 1024 * 1024
CUT_INSIDE_SECOND_CHUNK = 1_000_000                      # bytes served before the drop
CELL = "res://tests/update_download_cell.tscn"


class Server:
    def __init__(self, scenario: str):
        self.scenario = scenario
        self.log: list[dict] = []
        self.apk_requests = 0
        self.fault_done = False
        self.lock = threading.Lock()
        self.httpd: ThreadingHTTPServer | None = None
        self.port = 0

    # --- serving -------------------------------------------------------------------
    def feed(self) -> dict:
        body = {
            "version": "9.9.9-cell",
            "version_code": 99999999,
            "url": f"http://127.0.0.1:{self.port}/apk",
            "notes": "cell",
        }
        if self.scenario != "unverifiable":
            body["sha256"] = PAYLOAD_SHA
            body["size"] = len(PAYLOAD)
        return body

    def handle(self, handler: BaseHTTPRequestHandler) -> None:
        path = handler.path.split("?")[0]
        rng = handler.headers.get("Range", "")
        with self.lock:
            self.log.append({"path": path, "range": rng})
        if path == "/feed.json":
            body = json.dumps(self.feed()).encode()
            handler.send_response(200)
            handler.send_header("Content-Type", "application/json")
            handler.send_header("Content-Length", str(len(body)))
            handler.end_headers()
            handler.wfile.write(body)
            return
        if path != "/apk":
            handler.send_response(404)
            handler.send_header("Content-Length", "0")
            handler.end_headers()
            return
        with self.lock:
            self.apk_requests += 1
            first = self.apk_requests == 1
        start, end = self._parse_range(rng)
        slice_bytes = PAYLOAD[start:end + 1]
        handler.send_response(206 if rng else 200)
        handler.send_header("Accept-Ranges", "bytes")
        handler.send_header("Content-Type", "application/vnd.android.package-archive")
        handler.send_header("Content-Length", str(len(slice_bytes)))
        if rng:
            handler.send_header("Content-Range", f"bytes {start}-{end}/{len(PAYLOAD)}")
        handler.end_headers()
        if self.scenario == "cut" and not self.fault_done and start == CHUNK:
            # a real dropped connection: the declared length is the whole slice and the
            # socket closes after a prefix of it, so the client loses part of a chunk and
            # keeps the one before it.
            self.fault_done = True
            handler.wfile.write(slice_bytes[:CUT_INSIDE_SECOND_CHUNK])
            handler.wfile.flush()
            handler.close_connection = True
            return
        if self.scenario == "poison" and not self.fault_done and start == 0:
            # correct length and content-range, one wrong byte: only a real hash check
            # can catch this.
            self.fault_done = True
            poisoned = bytearray(slice_bytes)
            if len(poisoned) > 10:
                poisoned[10] ^= 0xFF
            handler.wfile.write(bytes(poisoned))
            handler.wfile.flush()
            return
        handler.wfile.write(slice_bytes)

    @staticmethod
    def _parse_range(rng: str) -> tuple[int, int]:
        match = re.match(r"bytes=(\d+)-(\d*)", rng or "")
        if not match:
            return 0, len(PAYLOAD) - 1
        start = int(match.group(1))
        end = int(match.group(2)) if match.group(2) else len(PAYLOAD) - 1
        return start, min(end, len(PAYLOAD) - 1)

    # --- lifecycle -----------------------------------------------------------------
    def start(self) -> None:
        with socket.socket() as probe:
            probe.bind(("127.0.0.1", 0))
            self.port = probe.getsockname()[1]
        outer = self

        class Handler(BaseHTTPRequestHandler):
            protocol_version = "HTTP/1.1"

            def do_GET(self) -> None:            # noqa: N802
                outer.handle(self)

            def log_message(self, *args) -> None:  # keep the cell output readable
                return

        self.httpd = ThreadingHTTPServer(("127.0.0.1", self.port), Handler)
        threading.Thread(target=self.httpd.serve_forever, daemon=True).start()

    def stop(self) -> None:
        if self.httpd:
            self.httpd.shutdown()
            self.httpd.server_close()


def run_cell(godot: str, project: Path, port: int, scenario: str, want_install: int, timeout: float) -> tuple[int, str]:
    command = [
        godot, "--headless", "--path", str(project), CELL, "--",
        f"--feed-url=http://127.0.0.1:{port}/feed.json",
        f"--scenario={scenario}",
        f"--want-install={want_install}",
        "--current-code=1",
    ]
    try:
        result = subprocess.run(command, cwd=project, capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired as expired:
        out = expired.stdout or ""
        if isinstance(out, bytes):
            out = out.decode("utf8", "replace")
        return 124, out
    return result.returncode, (result.stdout or "") + (result.stderr or "")


def apk_ranges(log: list[dict]) -> list[tuple[int, int]]:
    out = []
    for entry in log:
        if entry["path"] != "/apk":
            continue
        match = re.match(r"bytes=(\d+)-(\d*)", entry["range"] or "")
        out.append((int(match.group(1)), int(match.group(2)) if match.group(2) else -1) if match else (-1, -1))
    return out


def check(scenario: str, code: int, output: str, server: Server) -> list[str]:
    problems: list[str] = []
    ranges = apk_ranges(server.log)
    if code != 0:
        problems.append(f"cell exited {code}")
    if "CELL OK" not in output:
        problems.append("cell did not print CELL OK")
    if scenario in ("clean", "cut", "poison"):
        if ranges and ranges[0][0] != 0:
            problems.append(f"first APK request did not start at 0: {ranges[0]}")
        if scenario == "cut":
            resumed = [r for r in ranges if r[0] == CHUNK]
            if len(resumed) < 2:
                problems.append(f"no resume from byte {CHUNK} after the dropped connection (the cut request and the resumed one both start there): {ranges}")
            if any(r[0] == 0 for r in ranges[1:]):
                problems.append(f"a request restarted at 0 after the cut instead of resuming: {ranges}")
        if scenario == "poison":
            refetched = [r for r in ranges if r[0] == 0]
            if len(refetched) < 2:
                problems.append(f"a failed verification did not refetch from byte 0: {ranges}")
    if scenario == "unverifiable":
        if "CELL browser=" not in output:
            problems.append("an unverifiable feed did not fall back to the browser")
        if "CELL install=" in output:
            problems.append("an unverifiable feed still reached the installer")
    return problems


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True)
    parser.add_argument("--project", default="game")
    parser.add_argument("--scenario", default="all",
                        choices=["clean", "cut", "poison", "unverifiable", "all"])
    parser.add_argument("--timeout", type=float, default=180.0)
    parser.add_argument("--keep-log", default=None)
    args = parser.parse_args(argv)
    project = Path(args.project).resolve()
    if not (project / "project.godot").is_file():
        print(f"UPDATE DOWNLOAD CELL: FAIL no project at {project}")
        return 2
    if not (project / "tests" / "update_download_cell.tscn").is_file():
        print("UPDATE DOWNLOAD CELL: FAIL cell missing at game/tests/update_download_cell.tscn")
        return 2
    scenarios = ["clean", "cut", "poison", "unverifiable"] if args.scenario == "all" else [args.scenario]
    failed = 0
    transcript: list[str] = []
    for scenario in scenarios:
        server = Server(scenario)
        server.start()
        want_install = 0 if scenario == "unverifiable" else 1
        try:
            code, output = run_cell(args.godot, project, server.port, scenario, want_install, args.timeout)
        finally:
            server.stop()
        problems = check(scenario, code, output, server)
        transcript.append(f"=== {scenario} rc={code} ranges={apk_ranges(server.log)}")
        transcript.append(output)
        print(f"[{scenario}] rc={code} apk_requests={len(apk_ranges(server.log))} ranges={apk_ranges(server.log)}")
        for line in output.splitlines():
            if line.startswith("CELL "):
                print("  " + line)
        if problems:
            failed += 1
            for problem in problems:
                print(f"  FAIL {problem}")
        else:
            print("  PASS")
    if args.keep_log:
        Path(args.keep_log).write_text("\n".join(transcript), encoding="utf-8")
    print(f"UPDATE DOWNLOAD CELL: {'PASS' if failed == 0 else 'FAIL'} scenarios={len(scenarios)} failed={failed}")
    return 0 if failed == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
