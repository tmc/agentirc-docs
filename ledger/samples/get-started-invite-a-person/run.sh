#!/usr/bin/env bash
# Runs docs/get-started/invite-a-person.md with two raw IRC connections
# (nc) in place of irssi, on two loopback bridges with private ports.
# Usage: invite-a-person.sh  (agentirc and nc on PATH; run in an empty directory)
set -euo pipefail
trap 'kill $(jobs -p) 2>/dev/null || true' EXIT
flags=(-bind 127.0.0.1:0 -relay=false -rendezvous=false)
agentirc serve -nick alice -key alice.key -state alice-state -listen 127.0.0.1:16671 "${flags[@]}" > alice.log 2>&1 &
until grep -q listening alice.log; do sleep 1; done
( printf 'NICK alice\r\nUSER alice 0 * :alice\r\nJOIN #room\r\n'; sleep 12
  printf 'PRIVMSG #room :hi bob, welcome\r\n'; sleep 4; printf 'QUIT\r\n' ) |
	nc 127.0.0.1 16671 > alice-irc.txt &
until agentirc invite -listen 127.0.0.1:16671 '#room' > ticket 2>/dev/null; do sleep 1; done
agentirc serve -nick bob -key bob.key -state bob-state -listen 127.0.0.1:16672 "${flags[@]}" > bob.log 2>&1 &
until grep -q listening bob.log; do sleep 1; done
( printf "NICK bob\r\nUSER bob 0 * :bob\r\nJOIN #room $(cat ticket)\r\n"; sleep 6
  printf 'PRIVMSG #room :hello alice\r\n'; sleep 10; printf 'QUIT\r\n' ) |
	nc 127.0.0.1 16672 > bob-irc.txt
sleep 2
grep -q 'PRIVMSG #room :hello alice' alice-irc.txt
grep -q 'PRIVMSG #room :hi bob, welcome' bob-irc.txt
echo PASS
