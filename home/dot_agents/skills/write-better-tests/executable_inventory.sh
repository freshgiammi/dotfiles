#!/usr/bin/env bash
# Test inventory without reading a single test: leads for trimming, never verdicts.
#   inventory.sh files <dir>       one row per test file under <dir>: tests, asserts, asserts/test, lines, snapshots
#   inventory.sh tests <file>...   one row per test: file:line, asserts, flags, title
# Languages by extension: JS/TS (it/test with expect or assert), Python (def test_), Go (func Test), Rust (#[test]).
# Flags: THIN (one assert or none), COUNT (every assert is a call or length count), SNAP (snapshot), EACH (generated
# rows), SEQ (same first three body lines as the test before it: same arrangement, a merge candidate).
set -euo pipefail
mode="${1:-}"; shift || true

# The patterns for one file, by its extension: test start, assert, count assert, snapshot, generated rows.
patterns() {
  case "$1" in
    *.py) printf '%s\n' '^[[:space:]]*(async[[:space:]]+)?def[[:space:]]+test' '(^|[^a-z_])assert|self\.assert|pytest\.raises' 'call_count|assert_called|len\(' 'snapshot' '@pytest\.mark\.parametrize|subTest' ;;
    *.go) printf '%s\n' '^func[[:space:]]+Test' 't\.(Error|Errorf|Fatal|Fatalf)|assert\.|require\.' 'len\(' 'snaps\.|golden' 't\.Run\(' ;;
    *.rs) printf '%s\n' '^[[:space:]]*#\[(tokio::)?test' 'assert(_eq|_ne)?!' '\.len\(\)|times\(' 'insta::assert' '#\[case|rstest' ;;
    *) printf '%s\n' '^[[:space:]]*(it|test)(\.each|\.skip|\.only|\.todo)?[[:space:]]*[(`]' 'expect\(|assert(\.[a-zA-Z]+)?\(|t\.(is|deepEqual|true|false|throws)\(' 'toHaveBeenCalled|toHaveLength|\.length\)|callCount' 'toMatchSnapshot|toMatchInlineSnapshot|snapshot\(' '\.each|for \(const .* of ' ;;
  esac
}

list_tests() {
  for f in "$@"; do
    { read -r start; read -r assert; read -r count; read -r snap; read -r each; } < <(patterns "$f")
    # Why the environment: `awk -v` strips a level of backslashes, which breaks `\(` and `\.` in the patterns.
    START="$start" ASSERT="$assert" COUNT="$count" SNAP="$snap" EACH="$each" awk '
      BEGIN { START = ENVIRON["START"]; ASSERT = ENVIRON["ASSERT"]; COUNT = ENVIRON["COUNT"]; SNAP = ENVIRON["SNAP"]; EACH = ENVIRON["EACH"] }
      function flush() {
        if (title != "") {
          flags = ""
          if (n <= 1) flags = flags "THIN,"
          if (n > 0 && counts == n) flags = flags "COUNT,"
          if (snapped) flags = flags "SNAP,"
          if (rows) flags = flags "EACH,"
          if (sig != "" && sig == prevsig) flags = flags "SEQ,"
          prevsig = sig
          printf "%s:%d\t%d\t%s\t%s\n", FILENAME, at, n, (flags == "" ? "-" : substr(flags, 1, length(flags) - 1)), title
        }
      }
      $0 ~ START {
        flush()
        n = 0; counts = 0; snapped = 0; rows = pending || ($0 ~ EACH); pending = 0; body = 0; sig = ""
        at = FNR; t = $0
        if (match(t, /["`'"'"'][^"`'"'"']+/)) title = substr(t, RSTART + 1, RLENGTH - 1)
        else if (match(t, /(def|func|fn)[[:space:]]+[A-Za-z0-9_]+/)) { title = substr(t, RSTART, RLENGTH); sub(/^(def|func|fn)[[:space:]]+/, "", title) }
        else title = "(title on the next line)"
      }
      $0 ~ EACH && title == "" { pending = 1 }
      $0 ~ EACH && title != "" { rows = 1 }
      title != "" && body < 3 && FNR > at {
        line = $0; gsub(/^[[:space:]]+|[[:space:]]+$/, "", line)
        if (line != "" && line != "{" && line != "}" && line !~ /^(\)|\}\)|\/\/|#)/) { sig = sig "|" line; body++ }
      }
      $0 ~ ASSERT { n++; if ($0 ~ COUNT) counts++ }
      $0 ~ SNAP { snapped = 1 }
      END { flush() }
    ' "$f"
  done
}

case "$mode" in
  files)
    dir="${1:?usage: inventory.sh files <dir>}"
    find "$dir" \( -name node_modules -o -name .git -o -name dist -o -name build -o -name target -o -name .venv \) -prune -o -type f \
      \( -name '*.test.*' -o -name '*.spec.*' -o -name 'test_*.py' -o -name '*_test.py' -o -name '*_test.go' -o -path '*/tests/*.rs' \) -print |
      sort | while read -r f; do
        rows=$(list_tests "$f")
        t=$(printf '%s' "$rows" | grep -c . || true)
        e=$(printf '%s\n' "$rows" | awk -F'\t' '{ s += $2 } END { print s + 0 }')
        l=$(wc -l < "$f" | tr -d ' ')
        s=$(printf '%s\n' "$rows" | grep -c 'SNAP' || true)
        awk -v t="$t" -v e="$e" -v l="$l" -v s="$s" -v f="$f" 'BEGIN { printf "%d\t%d\t%.1f\t%d\t%d\t%s\n", t, e, (t ? e / t : 0), l, s, f }'
      done | sort -rn
    ;;
  tests)
    [ "$#" -gt 0 ] || { echo "usage: inventory.sh tests <file>..." >&2; exit 2; }
    list_tests "$@"
    ;;
  *)
    echo "usage: inventory.sh files <dir> | tests <file>..." >&2
    exit 2
    ;;
esac
