// Privaterevs reports hex words that begin with the first six hex digits
// of a private agentirc commit. The commits are listed as SHA-256
// digests of those six digits, one per line, so that the published tree
// does not carry the prefixes themselves.
//
// Usage:
//
//	go run ./scripts/privaterevs DIGESTS FILE...
//
// A hex word is 6 to 40 hex digits, all lower or all upper case (a mixed
// word such as Ed25519 is not a hash), bounded by non-word
// characters. Lines in DIGESTS that are empty or begin with # are
// skipped, and DIGESTS itself is not scanned. It prints each match as
// file:line: word, then a summary line "hits words digests", and exits
// 1 if anything matched and 2 if DIGESTS lists nothing.
package main

import (
	"bufio"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"os"
	"regexp"
	"strings"
)

var hexWord = regexp.MustCompile(`\b([0-9a-f]{6,40}|[0-9A-F]{6,40})\b`)

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: privaterevs DIGESTS FILE...")
		os.Exit(2)
	}
	digests, err := readDigests(os.Args[1])
	if err != nil {
		fmt.Fprintf(os.Stderr, "privaterevs: %v\n", err)
		os.Exit(2)
	}
	if len(digests) == 0 {
		fmt.Fprintf(os.Stderr, "privaterevs: no digests in %s\n", os.Args[1])
		os.Exit(2)
	}
	hits, words := 0, 0
	for _, name := range os.Args[2:] {
		if name == os.Args[1] {
			continue
		}
		data, err := os.ReadFile(name)
		if err != nil {
			continue
		}
		for i, line := range strings.Split(string(data), "\n") {
			for _, w := range hexWord.FindAllString(line, -1) {
				words++
				sum := sha256.Sum256([]byte(strings.ToLower(w[:6])))
				if digests[hex.EncodeToString(sum[:])] {
					hits++
					fmt.Printf("%s:%d: %s\n", name, i+1, w)
				}
			}
		}
	}
	fmt.Printf("%d %d %d\n", hits, words, len(digests))
	if hits > 0 {
		os.Exit(1)
	}
}

func readDigests(name string) (map[string]bool, error) {
	f, err := os.Open(name)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	m := make(map[string]bool)
	s := bufio.NewScanner(f)
	for s.Scan() {
		l := strings.TrimSpace(s.Text())
		if l == "" || strings.HasPrefix(l, "#") {
			continue
		}
		m[strings.ToLower(l)] = true
	}
	return m, s.Err()
}
