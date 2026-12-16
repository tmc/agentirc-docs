#!/usr/bin/env bash
# From the root of an agentirc checkout at SOURCE_REV.
GOWORK=off go test -count=1 -v ./internal/cli -run '^TestDemoBoard$'
