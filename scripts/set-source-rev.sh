#!/usr/bin/env bash
# set-source-rev.sh moves every citation of the agentirc revision in
# SOURCE_REV to another commit of the same tree, in one step:
#
#	SOURCE_REV                       the full hash
#	<old 40, 12 or 7 hex>            the same length of the new hash,
#	                                 in every tracked file
#	v0.0.0-<time>-<old 12 hex>       the new pseudo-version, whose time
#	                                 is the new commit's committer time
#
# Use it when the owner re-signs the same tree under another identity,
# which changes the hash and the pseudo-version but not the code. The
# samples in ledger/samples record the tree they ran at; if REV has a
# different tree the script refuses, because the samples must be run
# again, not relabeled.
#
# Usage:
#
#	scripts/set-source-rev.sh [-n] [-time YYYYMMDDHHMMSS] REV
#
# REV is resolved in $AGENTIRC_SRC (default ../agentirc). With -time,
# REV must be a full 40-hex hash and no repository is read, which skips
# the tree check; it is for dry runs against a made-up hash. With -n
# the script prints the diff it would make and writes nothing.
set -euo pipefail

cd "$(dirname "$0")/.."
dry=0
ts=
while [ $# -gt 1 ]; do
	case $1 in
	-n) dry=1; shift ;;
	-time) ts=${2:?-time needs YYYYMMDDHHMMSS}; shift 2 ;;
	*) break ;;
	esac
done
[ $# = 1 ] || { echo "usage: set-source-rev.sh [-n] [-time YYYYMMDDHHMMSS] REV" >&2; exit 2; }
rev=$1
old=$(tr -d '[:space:]' < SOURCE_REV)

if [ -n "$ts" ]; then
	echo "$rev" | grep -Eqx '[0-9a-f]{40}' || { echo "set-source-rev: -time needs a full 40-hex REV" >&2; exit 2; }
	echo "$ts" | grep -Eqx '[0-9]{14}' || { echo "set-source-rev: -time must be YYYYMMDDHHMMSS" >&2; exit 2; }
	new=$rev
	echo "set-source-rev: no repository read; tree not checked"
else
	src=${AGENTIRC_SRC:-../agentirc}
	new=$(git -C "$src" rev-parse --verify -q "$rev^{commit}") || { echo "set-source-rev: $rev is not a commit in $src" >&2; exit 1; }
	ts=$(TZ=UTC git -C "$src" show -s --date=format-local:%Y%m%d%H%M%S --format=%cd "$new")
	tree=$(git -C "$src" rev-parse "$new^{tree}")
	stale=$(grep -L "(tree $tree)" ledger/samples/*/REVISION || true)
	if [ -n "$stale" ]; then
		echo "set-source-rev: $rev has tree $tree, but these samples ran at another tree; run them again:" >&2
		echo "$stale" >&2
		exit 1
	fi
fi
if [ "$new" = "$old" ]; then
	echo "set-source-rev: SOURCE_REV is already $new"
	exit 0
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
n=0
while IFS= read -r f; do
	[ -f "$f" ] || continue
	grep -Eq "${old:0:7}" "$f" || continue
	mkdir -p "$work/$(dirname "$f")"
	OLD=$old NEW=$new TS=$ts perl -pe '
		BEGIN {
			($o, $n, $t) = @ENV{qw(OLD NEW TS)};
			($o12, $n12, $o7, $n7) = (substr($o,0,12), substr($n,0,12), substr($o,0,7), substr($n,0,7));
		}
		s/v0\.0\.0-\d{14}-\Q$o12\E\b/v0.0.0-$t-$n12/g;
		s/\b\Q$o\E\b/$n/g;
		s/\b\Q$o12\E\b/$n12/g;
		s/\b\Q$o7\E\b/$n7/g;
	' "$f" > "$work/$f"
	if ! cmp -s "$f" "$work/$f"; then
		n=$((n + 1))
		if [ $dry = 1 ]; then
			diff -u "$f" "$work/$f" || true
		else
			cat "$work/$f" > "$f"
		fi
	fi
done < <(git ls-files | grep -vx SOURCE_REV)
if [ $dry = 1 ]; then
	echo "set-source-rev: would rewrite $n files and SOURCE_REV: ${old:0:7} -> ${new:0:7} (v0.0.0-$ts-${new:0:12})"
else
	echo "$new" > SOURCE_REV
	echo "set-source-rev: rewrote $n files and SOURCE_REV: ${old:0:7} -> ${new:0:7} (v0.0.0-$ts-${new:0:12})"
fi
