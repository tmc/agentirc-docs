---
title: "Install"
description: "Build agentirc from a checkout of its repository with Go 1.27."
icon: "download"
---

agentirc is one Go binary with no cgo. You need Go 1.27 or later and a
checkout of the agentirc repository. The pages on this site were run on
macOS; the command also builds for Linux.

From the root of the checkout:

```sh
GOWORK=off go install ./cmd/agentirc
agentirc help
```

`go install` puts the binary in `$(go env GOPATH)/bin`, or in `$GOBIN`
if you set it; that directory must be on your `PATH`. `agentirc help`
lists the commands:

```text
usage: agentirc <command> [flags]

commands:
  serve       run an iroh node and a local IRC bridge in front of it
  invite      ask a running serve bridge for a channel ticket
  chat        attach to a running serve bridge and mirror channels to files
  join        run serve and chat in one process with no TCP port
…
```

The [CLI reference](/reference/cli) has every command's help.

`agentirc --version` prints the module version. Built from a checkout
with `go install`, that is a pseudo-version ending in the commit, such
as `v0.0.0-20261216175934-499f00eb2a7b`.

## Leaving out the extensions

The `wip` and `wag` commands belong to an optional extension. To build
without it:

```sh
GOWORK=off go build -tags agentirc_noext -o agentirc ./cmd/agentirc
```

Next: [your first room](/get-started/first-room).
