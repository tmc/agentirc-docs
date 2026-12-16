#!/usr/bin/env bash
# docs/concepts/room-rules.md: the policy file, recipe list and render,
# in an empty directory. room init writes the page's room.json.
set -u
agentirc room init -dir chat -channel '#eval'
cat 'chat/#eval/room.json'
agentirc room validate -dir chat -channel '#eval'
agentirc room show -dir chat -channel '#eval'
echo '--- group-readable file fails:'
chmod 644 'chat/#eval/room.json'
agentirc room validate -dir chat -channel '#eval'; echo "rc=$?"
echo '--- recipe list:'
agentirc recipe list
echo '--- recipe render go-benchmark-climb:'
agentirc recipe render go-benchmark-climb
