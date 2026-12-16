#!/usr/bin/env bash
# docs/guides/parser-race.md "Run the scripted race", from the root of an
# agentirc checkout at SOURCE_REV. recorded.sh covers "Open the recorded race".
# Python runs isolated (-I). -I leaves the script's own directory off
# sys.path, so the launcher adds back that one directory (for peers.py
# and replay.py) and runs run.py as __main__.
OUT=$(mktemp -d)
GOWORK=off python3 -I -c 'import runpy, sys
d = "examples/parser-race"
sys.path.insert(0, d)
sys.argv = [d + "/run.py", "--output", sys.argv[1]]
runpy.run_path(d + "/run.py", run_name="__main__")' "$OUT"
