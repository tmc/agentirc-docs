#!/usr/bin/env bash
# check.sh runs every gate on the docs site:
#
#	go vet       the generator and helpers
#	reference    regenerate docs/reference at SOURCE_REV, twice, and diff
#	             both runs with the committed pages
#	mdvet        links, anchors, frontmatter, navigation, components
#	render       md2html -nav renders every page docs.json lists
#	mdx          no bare < or { in prose (Mintlify parses pages as MDX),
#	             and no sh, shell, go or json line over 80 columns
#	style        scripts/style-gates.sh with scripts/style-forbid.txt; its
#	             width check is left to mdx, which skips output blocks
#	private      no local paths, internal hosts, e-mail addresses,
#	             session ids or real endpoint keys in the published tree
#	revisions    every agentirc revision citation and pseudo-version
#	             names SOURCE_REV
#	private revisions
#	             no hex word begins with a private agentirc commit listed
#	             in scripts/private-revs.sha256
#	commit words no hex word in the tree names an agentirc commit other
#	             than SOURCE_REV, and every sample ran at its tree; needs
#	             the agentirc repository and fails without it unless
#	             CHECK_ALLOW_NO_AGENTIRC=1
#
# The reference gate needs an agentirc repository: $AGENTIRC_SRC, by
# default ../agentirc. It clones SOURCE_REV from there into a temporary
# directory and builds the command from the clone, so the state of the
# working checkout does not matter. Set CHECK_SKIP_REFERENCE=1 to skip it
# where no repository is at hand; the script says so in its output.
#
# With -since REF, the style gate reports only lines added since REF.
#
# Exit status 0 when every gate passes, 1 otherwise.
set -uo pipefail

cd "$(dirname "$0")/.."
root=$PWD
since=
if [ "${1:-}" = -since ]; then
	since=${2:?-since needs a ref}
fi
export GOWORK=off
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0
pass() { echo "PASS $1"; }
bad() { echo "FAIL $1"; fail=1; }

# Published pages: everything docs.json lists.
pages=$(python3 -c '
import json, sys
nav = json.load(open("docs/docs.json"))["navigation"]["groups"]
for g in nav:
    for p in g["pages"]:
        print(p)
')
npages=$(echo "$pages" | wc -l | tr -d ' ')

if go vet ./scripts/... && [ -z "$(gofmt -l scripts)" ]; then pass "go vet"; else bad "go vet"; fi

if [ "${CHECK_SKIP_REFERENCE:-}" = 1 ]; then
	echo "SKIP reference (CHECK_SKIP_REFERENCE=1)"
else
	src=${AGENTIRC_SRC:-$root/../agentirc}
	rev=$(cat SOURCE_REV)
	if git clone -q --no-checkout "$src" "$tmp/src" &&
		git -C "$tmp/src" checkout -q "$rev" &&
		(cd "$tmp/src" && go build -o "$tmp/agentirc" ./cmd/agentirc) &&
		go run ./scripts/gen-reference -src "$tmp/src" -bin "$tmp/agentirc" -out "$tmp/ref1" &&
		go run ./scripts/gen-reference -src "$tmp/src" -bin "$tmp/agentirc" -out "$tmp/ref2" >/dev/null &&
		diff -r "$tmp/ref1" "$tmp/ref2" &&
		diff -r -u "$tmp/ref1" docs/reference; then
		pass "reference matches a fresh run at ${rev:0:7}"
	else
		bad "reference (regenerate: go run ./scripts/gen-reference -src SRC -bin BIN)"
	fi
fi

# mdvet's reference-defs check reads [x]: inside fenced help text as a
# definition, so it is run on every page but the generated CLI page.
checks=$(mdvet -list | grep -vx reference-defs | paste -sd, -)
if mdvet -c "$checks" docs &&
	mdvet -c reference-defs $(find docs -name '*.md' ! -path docs/reference/cli.md); then
	pass "mdvet"
else
	bad "mdvet"
fi

if md2html -nav -html "$tmp/site" docs >"$tmp/render.log" 2>&1; then
	missing=0
	for p in $pages; do
		[ -f "$tmp/site/$p.html" ] || { echo "not rendered: $p"; missing=1; }
	done
	if [ $missing = 0 ]; then pass "render ($npages pages)"; else bad render; fi
else
	cat "$tmp/render.log"
	bad render
fi

if go run ./scripts/mdxsafe $(find docs -name '*.md'); then pass mdx; else bad mdx; fi

# The home page's demo transcript is one recorded run: its lines must
# match ledger/samples/home-index/output.txt, with the port as PORT.
sed -n '/^```text$/,/^```$/p' docs/index.md | grep -E '^(demo_test\.go|--- PASS)' >"$tmp/demo-page"
sed -E 's/^[[:space:]]+//; s/127\.0\.0\.1:[0-9]+/127.0.0.1:PORT/' ledger/samples/home-index/output.txt |
	grep -E '^(demo_test\.go|--- PASS)' >"$tmp/demo-run"
if [ -s "$tmp/demo-page" ] && diff "$tmp/demo-run" "$tmp/demo-page"; then
	pass "demo matches its recorded run ($(wc -l <"$tmp/demo-page" | tr -d ' ') lines)"
else
	bad "demo (docs/index.md differs from ledger/samples/home-index/output.txt)"
fi

# Each forbid pattern must fire on a line it exists to catch; a pattern
# awk cannot read (\b is a backspace there) otherwise passes everything.
mkdir "$tmp/forbid-probe"
{
	printf -- '---\ntitle: "Probe"\ndescription: "A probe page for the forbid self-test, long enough to pass the description check here."\n---\n\n'
	printf '%s\n\n' 'Agentirc is great.' 'Use AGENTIRC here.' 'Press ctrl-c to stop.' 'Pass --if-revision 3.'
} >"$tmp/forbid-probe/probe.md"
nfired=$(scripts/style-gates.sh -width 100000 -forbid scripts/style-forbid.txt "$tmp/forbid-probe" | grep -c ': forbid: ')
if [ "$nfired" = 4 ]; then pass "forbid self-test (4 of 4 probes)"; else bad "forbid self-test ($nfired of 4 probes fired)"; fi

style=(scripts/style-gates.sh -width 100000 -exclude reference/)
[ -n "$since" ] && style+=(-since "$since")
if "${style[@]}" -forbid scripts/style-forbid.txt docs; then
	pass style
else
	bad style
fi

# Local paths, internal host names, addresses, session ids, and 64-hex
# keys other than a repeated placeholder digit.
private='/Users/|/Volumes/|/home/[a-z]|/var/folders/|/private/var|\.ts\.net|\.internal\b|[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[a-z]{2,}|session_[A-Za-z0-9]{8,}|claude\.ai/code|github\.com/tmc/agentirc/|go-iroh-experiments|~/tmp/|\$HOME/tmp/'
# The scan covers every tracked or new file but this script, and adds
# this machine's own host name.
private="$private|\\b$(hostname -s)\\b"
files=$(git ls-files -co --exclude-standard | grep -vx scripts/check.sh)
if [ -z "$files" ]; then
	echo "private: no files to scan"
	fail=1
fi
hits=$(echo "$files" | xargs grep -nE "$private" 2>/dev/null)
keys=$(echo "$files" | grep -vx scripts/private-revs.sha256 | xargs grep -noE '\b[0-9a-f]{64}\b' 2>/dev/null | grep -vE ':(.)\1{63}$')
if [ -z "$hits$keys" ]; then
	pass private
else
	echo "$hits"
	echo "$keys"
	bad private
fi

# Every citation of an agentirc revision names SOURCE_REV, so that a
# page never points at a commit the public cannot fetch. The anchored
# forms are checked here; scripts/set-source-rev.sh rewrites all of them.
rev=$(tr -d '[:space:]' < SOURCE_REV)
# A hash is all lower or all upper case; a mixed word such as Ed25519
# is not one.
lo='[0-9a-f]{7,40}' up='[0-9A-F]{7,40}'
cites=$(echo "$files" | xargs grep -noE "[Aa][Gg][Ee][Nn][Tt][Ii][Rr][Cc] (at \`)?($lo|$up)\b|[Cc]heckout at ($lo|$up)\b|v0\.0\.0-[0-9]{14}-([0-9a-f]{12}|[0-9A-F]{12})\b" 2>/dev/null)
ncites=$(echo "$cites" | grep -c . || true)
wrong=$(echo "$cites" | while IFS= read -r c; do
	[ -n "$c" ] || continue
	h=$(echo "$c" | grep -oiE '[0-9a-f]{7,40}$' | tr A-F a-f)
	case $rev in "$h"*) ;; *) echo "$c" ;; esac
done)
if [ "$ncites" = 0 ]; then
	bad "revisions (no revision citations found; the pattern is broken)"
elif [ -n "$wrong" ]; then
	echo "$wrong"
	bad "revisions ($(echo "$wrong" | grep -c .) of $ncites citations are not SOURCE_REV ${rev:0:7})"
else
	pass "revisions ($ncites citations name ${rev:0:7})"
fi

# No 6- to 40-hex word, in any case, may begin with the first six hex
# digits of a known private agentirc commit. The list is kept as
# digests in scripts/private-revs.sha256. This gate needs no clone.
if deny=$(go run ./scripts/privaterevs scripts/private-revs.sha256 $files); then
	set -- $(echo "$deny" | tail -1)
	pass "private revisions ($2 hex words, none from the $3 listed private commits)"
else
	echo "$deny" | sed '$d'
	set -- $(echo "$deny" | tail -1)
	bad "private revisions (${1:-?} hex words begin with a listed private commit)"
fi

# With the agentirc clone at hand, any 6- to 40-hex word in the tree, in
# any case, that names a commit of that repository on any branch must
# be SOURCE_REV; and every sample must have run at SOURCE_REV's tree.
# Without the clone this gate fails, unless CHECK_ALLOW_NO_AGENTIRC=1.
if [ -d "$tmp/src" ]; then
	words=$(echo "$files" | xargs grep -ohE '\b([0-9a-f]{6,40}|[0-9A-F]{6,40})\b' 2>/dev/null | tr A-F a-f | sort -u)
	nwords=$(echo "$words" | grep -c . || true)
	stray=$(echo "$words" | sed 's/$/^{commit}/' |
		git -C "$tmp/src" cat-file --batch-check='%(objectname)' 2>/dev/null |
		paste -d' ' <(echo "$words") - |
		awk -v rev="$rev" '$2 ~ /^[0-9a-f]{40}$/ && $2 != rev {print $1}')
	tree=$(git -C "$tmp/src" rev-parse "$rev^{tree}")
	stale=$(grep -L "(tree $tree)" ledger/samples/*/REVISION || true)
	if [ -n "$stray" ]; then
		for w in $stray; do echo "$files" | xargs grep -niw "$w" 2>/dev/null; done
		bad "commit words ($(echo "$stray" | wc -l | tr -d ' ') of $nwords hex words name agentirc commits other than ${rev:0:7})"
	elif [ -n "$stale" ]; then
		echo "$stale"
		bad "sample trees (these samples did not run at SOURCE_REV's tree $tree)"
	else
		pass "commit words ($nwords hex words, none an agentirc commit but ${rev:0:7}; samples at tree ${tree:0:7})"
	fi
elif [ "${CHECK_ALLOW_NO_AGENTIRC:-}" = 1 ]; then
	echo "SKIP commit words (no agentirc clone; CHECK_ALLOW_NO_AGENTIRC=1)"
else
	bad "commit words (no agentirc clone; set AGENTIRC_SRC, or CHECK_ALLOW_NO_AGENTIRC=1 to skip)"
fi

untested=$(grep -rl 'Untested here:' docs | sort | paste -sd' ' -)
echo "NOTE pages with untested samples: ${untested:-none}"

exit $fail
