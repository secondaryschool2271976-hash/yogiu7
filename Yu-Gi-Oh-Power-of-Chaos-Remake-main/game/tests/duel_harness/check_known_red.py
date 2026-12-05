#!/usr/bin/env python3
"""Compare known_red.json against the cells beside it.

ONE DIRECTION ONLY: listed -> file. This can tell you that a listed red's cell changed (STALE) or
that a listed cell is gone (MISSING). It cannot tell you about a red cell that was never listed -
that needs a run, and the manifest is static. So the absence of a STALE line does not mean the
manifest is complete.

A listed red does not fail anything: this is a record, not a gate on the build. Exit 0 whether it
finds staleness or not. --strict exits 1 for a human who wants it; nothing in the build calls it.
"""
import hashlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
MANIFEST = os.path.join(HERE, "known_red.json")


def md5(path):
    h = hashlib.md5()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def main():
    strict = "--strict" in sys.argv[1:]
    with open(MANIFEST, encoding="utf-8") as f:
        entries = json.load(f).get("known_red", [])
    stale = 0
    for e in entries:
        name = str(e.get("fixture", ""))
        want = str(e.get("md5", ""))
        path = os.path.join(HERE, name)
        if not os.path.exists(path):
            print("MISSING %s (listed md5 %s, file is gone)" % (name, want))
            stale += 1
            continue
        got = md5(path)
        if got == want:
            print("OK      %s (%s)" % (name, got))
        else:
            print("STALE   %s listed %s, file is %s" % (name, want, got))
            stale += 1
    print("%d listed, %d not matching (stale or missing), checked one direction: listed -> file"
          % (len(entries), stale))
    return 1 if (strict and stale) else 0


if __name__ == "__main__":
    sys.exit(main())
