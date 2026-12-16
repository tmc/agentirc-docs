// Mdxsafe reports prose in Markdown pages that MDX would parse as markup
// or an expression: a bare < or { outside code. Mintlify parses .md pages
// as MDX and can drop a page that has one, while md2html renders it.
//
// It also reports lines wider than 80 columns, tabs counted as 8, in code
// a reader types or reads as source: fences marked sh, shell, go or json.
// Output blocks (text) show what a program printed and are not checked.
//
// Usage:
//
//	go run ./scripts/mdxsafe FILE...
//
// Code fences, inline code, frontmatter, and lines that are only a known
// component tag are skipped. HTML entities (&lt;, &#123;) are the way to
// write the characters in prose. It exits 1 if it reports anything.
package main

import (
	"bufio"
	"fmt"
	"os"
	"regexp"
	"strings"
)

// sourceLangs are the fence languages whose lines must fit in maxWidth.
var sourceLangs = map[string]bool{"sh": true, "shell": true, "go": true, "json": true}

const maxWidth = 80

// component matches a line that is only an opening or closing tag of a
// component both renderers know.
var component = regexp.MustCompile(`^\s*</?(Note|Warning|Tip|Info|Card|CardGroup|Columns|Steps|Step|Accordion|AccordionGroup|Frame)(\s[^<>]*)?/?>\s*$`)

var inlineCode = regexp.MustCompile("`[^`]*`")

func main() {
	bad := 0
	for _, name := range os.Args[1:] {
		n, err := check(name)
		if err != nil {
			fmt.Fprintf(os.Stderr, "mdxsafe: %v\n", err)
			os.Exit(2)
		}
		bad += n
	}
	if bad > 0 {
		os.Exit(1)
	}
}

func check(name string) (int, error) {
	f, err := os.Open(name)
	if err != nil {
		return 0, err
	}
	defer f.Close()
	bad := 0
	fence := ""
	lang := ""
	front := false
	sc := bufio.NewScanner(f)
	for n := 1; sc.Scan(); n++ {
		line := sc.Text()
		if n == 1 && line == "---" {
			front = true
			continue
		}
		if front {
			if line == "---" {
				front = false
			}
			continue
		}
		t := strings.TrimLeft(line, " \t")
		if fence != "" {
			if strings.HasPrefix(t, fence) {
				fence = ""
				continue
			}
			if sourceLangs[lang] {
				if w := width(line); w > maxWidth {
					fmt.Printf("%s:%d: %d columns in a %s block: %s\n", name, n, w, lang, line)
					bad++
				}
			}
			continue
		}
		if strings.HasPrefix(t, "```") || strings.HasPrefix(t, "~~~") {
			fence = t[:3]
			if strings.HasPrefix(t, "````") {
				fence = "````"
			}
			lang, _, _ = strings.Cut(strings.TrimLeft(t, "`~"), " ")
			continue
		}
		if component.MatchString(line) {
			continue
		}
		prose := inlineCode.ReplaceAllString(line, "")
		if strings.ContainsAny(prose, "<{}") {
			fmt.Printf("%s:%d: bare < or { in prose: %s\n", name, n, line)
			bad++
		}
	}
	return bad, sc.Err()
}

// width is the display width of line, with tabs at every 8 columns.
func width(line string) int {
	w := 0
	for _, r := range line {
		if r == '\t' {
			w += 8 - w%8
			continue
		}
		w++
	}
	return w
}
