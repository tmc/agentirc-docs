---
title: "Race two parser proposals"
description: "Six loopback peers: two proposers, a critic who decides what runs, a runner who measures, and an observer whose log is checked with agentirc monitor."
icon: "flag-checkered"
---

Can either of two proposals beat the baseline parser by 2% on your
machine? Six peers share a room, and each has one job:

- an **operator** proposes the baseline;
- two **proposers** each nominate a Go implementation;
- a **critic** posts a signed GO or HOLD on each proposal;
- a **runner** measures only what the critic approved;
- an **observer** keeps the log that is checked at the end.

The proposals, the critic's decisions and the acknowledgments are
scripted by default. The messages, the correctness check and the
benchmarks are real.

## Open the recorded race

The original race was run by six independent agents, and its
observer's log ships with the example. The inspector shows the log of
a room whose directory other users can read, but its views refuse to
load the room's policy there, and a checkout made with the usual umask
leaves `examples/parser-race/recorded` readable by all. Copy it
somewhere private first. From the root of an agentirc checkout:

```shell
REC=$(mktemp -d)/recorded
cp -R examples/parser-race/recorded "$REC"
chmod -R go-rwx "$REC"
GOWORK=off go run ./cmd/agentirc inspect -dir "$REC" -listen 127.0.0.1:0
```

Open the address it prints and choose the hillclimb view. The recorded
winner is `v4-zero-alloc` at 57,130 ns/op. `Ctrl+C` closes it.

<Note>
Untested here: the page was not opened in a browser. The same commands
were run with a fixed port, and the view's JSON API reported the
recorded winner. Run against the checkout's directory directly, as the
example's README says, the inspector listed the messages, but the view
answered with an error about the `#lab` directory's permissions.
</Note>

## Run the scripted race

With Go 1.27, Python 3 and Bash, from the root of the checkout:

```sh
OUT=$(mktemp -d)
GOWORK=off python3 examples/parser-race/run.py --output "$OUT"
```

It took a little over two minutes here. It prints each step, ending
with the winner:

```text
…
Rehearsal passed. Starting the live round in #lab.
Critic GO: v0-naive …
Critic GO: v1-hoist-re …
Critic GO: v4-zero-alloc …
Runner is measuring v0-naive.
v0-naive: 3,448,941.0 ns/op, promoted, blob …
Runner is measuring v1-hoist-re.
v1-hoist-re: 323,096.0 ns/op, promoted, blob …
Runner is measuring v4-zero-alloc.
v4-zero-alloc: 41,354.0 ns/op, promoted, blob …
PASS: v4-zero-alloc at 41,354.0 ns/op. Evidence: OUT
```

Timings vary by machine and run.

## What is checked

Before the race, a rehearsal in `#practice` must pass
`agentirc monitor -require-control` over a private copy of the
observer's log, with only the runner and critic pinned. After it,
`$OUT/summary.json` must show the inspector and the monitor agreeing on
the winner, its median and its transcript's hash, with zero violations,
and the transcript fetched by hash from the runner must match the
original byte for byte.

The monitor's checks are on [room rules](/concepts/room-rules): a
promotion needs an earlier GO from a pinned critic who is neither the
proposer nor the runner, and a 2% improvement over the incumbent.

To have six people or agents make and sign their own decisions, add
`--agents` and follow `examples/parser-race/ROLES.md`.
