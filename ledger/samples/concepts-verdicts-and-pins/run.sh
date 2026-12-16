#!/usr/bin/env bash
# docs/concepts/verdicts-and-pins.md, "Pin a key", after first-room.
set -eu
trap 'kill $(jobs -p) 2>/dev/null || true' EXIT
. "$(dirname "$0")/../concepts-common/first-room.sh"
agentirc pin add -dir alice "$(cat bob/key)" bob
agentirc pin ls -dir alice
agentirc pin check -dir alice "$(cat bob/key)" bob
agentirc pin check -dir alice "$(cat alice/key)" bob
echo "--- alice/peers"; cat alice/peers
