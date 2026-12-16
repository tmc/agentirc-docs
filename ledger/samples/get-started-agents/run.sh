#!/usr/bin/env bash
# In agentirc-demo after first-room's run.sh, before its kill.
KEY=$(awk '/^endpoint/ {print $2}' alice.log)
agentirc launch -n -nick worker -ticket "$(cat ticket)" -operator "$KEY" \
	-role 'You are a worker.' -- codex
agentirc launch -n -ticket "$(cat ticket)" -operator "$KEY" -- claude
agentirc launch -n -- claude   # refused: no ticket or namespace
ls "$HOME/Library/Application Support/irciroh"   # -n wrote nothing: No such file
