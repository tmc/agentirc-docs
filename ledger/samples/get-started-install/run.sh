#!/usr/bin/env bash
# From the root of an agentirc checkout at SOURCE_REV.
set -e
GOWORK=off go install ./cmd/agentirc
agentirc help | head -12
agentirc --version
GOWORK=off go build -tags agentirc_noext -o agentirc-noext ./cmd/agentirc
./agentirc-noext help | grep -cE '^  (wip|wag) ' || true   # 0: extension left out
CGO_ENABLED=0 GOWORK=off go build -o /dev/null ./cmd/agentirc   # no cgo
