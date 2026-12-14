#!/usr/bin/env bash
# Many mutations in one call: one green baseline per distinct test command, then mutate.sh once per entry, in
# sequence, then one summary table.
# Usage: mutate-batch.sh <mutations.json>
#   A JSON array of {"file", "find", "replace", "command": [argv], "expect"?, "label"?}; same semantics as mutate.sh.
#   Every entry runs even when one fails. Each entry's full output is kept under the work dir.
# Exit: 0 ALL RED + RESTORED, 1 FAILED (survived, run error or refusal), 2 bad input file,
#       3 a restore MISMATCH (checked first; every entry was still attempted), 130 interrupted.
set -u

HERE=$(cd "$(dirname "$0")" && pwd)
MUTATE="$HERE/mutate.sh"
[ $# -eq 1 ] || { echo "usage: mutate-batch.sh <mutations.json>" >&2; exit 2; }
JSON=$1
[ -f "$JSON" ] || { echo "no such file: $JSON" >&2; exit 2; }
ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "not inside a git repository" >&2; exit 2; }

WORK=$(mktemp -d "${TMPDIR:-/tmp}/mutate-batch.XXXXXX") || exit 2
ENTRIES="$WORK/entries.bin"

# Emits every entry as NUL-terminated fields: file, find, replace, label, expect, baseline key, count, command...
# Validates the whole file before anything runs.
PY=$(
  cat <<'EOF'
import json, sys
def die(msg):
    sys.stderr.write("invalid mutations file: " + msg + "\n")
    sys.exit(2)
try:
    data = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception as e:
    die(str(e))
if not isinstance(data, list) or not data:
    die("expected a non-empty JSON array")
keys = {}
out = []
for i, e in enumerate(data):
    where = "entry %d" % i
    if not isinstance(e, dict):
        die(where + ": not an object")
    for k in ("file", "find", "replace"):
        if not isinstance(e.get(k), str) or not e[k]:
            die(where + ": %s must be a non-empty string" % k)
    label = e.get("label", "#%d" % i)
    expect = e.get("expect", "")
    command = e.get("command")
    if not isinstance(label, str) or not isinstance(expect, str):
        die(where + ": label and expect must be strings")
    if not isinstance(command, list) or not command or not all(isinstance(t, str) and t for t in command):
        die(where + ": command must be a non-empty array of strings")
    key = keys.setdefault(json.dumps([command, expect]), str(len(keys)))
    fields = [e["file"], e["find"], e["replace"], label, expect, key, str(len(command))] + command
    if any("\0" in f for f in fields):
        die(where + ": NUL characters are not allowed")
    out.append(fields)
for fields in out:
    for f in fields:
        sys.stdout.buffer.write(f.encode("utf-8") + b"\0")
EOF
)
python3 -I -c "$PY" "$JSON" > "$ENTRIES" || { echo "nothing mutated" >&2; exit 2; }

NAMES=(); FILES=(); VERDICTS=(); RESTORES=(); DETAILS=()
i=0
exec 3< "$ENTRIES"
# The in-flight mutate.sh restores its own file on the signal; the loop then stops after it.
STOP=0
trap 'STOP=1' INT TERM HUP
while IFS= read -r -d '' file <&3; do
  [ "$STOP" = 1 ] && break
  IFS= read -r -d '' find <&3
  IFS= read -r -d '' repl <&3
  IFS= read -r -d '' label <&3
  IFS= read -r -d '' expect <&3
  IFS= read -r -d '' key <&3
  IFS= read -r -d '' count <&3
  cmd=()
  for ((t = 0; t < count; t++)); do
    IFS= read -r -d '' a <&3
    cmd+=("$a")
  done

  OUT="$WORK/entry-$i.log"
  # Why: one baseline per distinct command, before its first mutation; a red baseline makes every entry on it an error.
  # (State in files rather than an associative array, which the bash 3.2 macOS ships lacks.)
  STATE="$WORK/baseline-$key.state"
  if [ ! -f "$STATE" ]; then
    BLOG="$WORK/baseline-$key.log"
    if (cd "$ROOT" && NO_COLOR=1 FORCE_COLOR=0 "${cmd[@]}") > "$BLOG" 2>&1 && { [ -z "$expect" ] || grep -qF -- "$expect" "$BLOG"; }; then
      echo green > "$STATE"
    else
      echo red > "$STATE"
    fi
  fi
  case "$file" in /*) TARGET=$file ;; *) TARGET="$ROOT/$file" ;; esac
  if [ "$(cat "$STATE")" = red ]; then
    verdict="RUN ERROR"; restored="not applied"
    detail="the unmutated command is not green${expect:+ with \"$expect\"}: $WORK/baseline-$key.log"
  else
    SHA_BEFORE=$(shasum -a 256 "$TARGET" 2>/dev/null)
    # Sequential on purpose: two mutations of one file must never overlap.
    flags=(--no-baseline)
    [ -n "$expect" ] && flags+=(--expect "$expect")
    "$MUTATE" "${flags[@]}" "$file" "$find" "$repl" -- "${cmd[@]}" > "$OUT" 2>&1 </dev/null
    st=$?
    case "$st" in
      0) verdict=RED ;;
      1) verdict=SURVIVED ;;
      3) verdict=MISMATCH ;;
      130) verdict=INTERRUPTED; STOP=1 ;;
      *) verdict="RUN ERROR" ;;
    esac
    restored=$(sed -n 's/.*restored: \([A-Za-z]*\).*/\1/p' "$OUT" | tail -n 1)
    [ -n "$restored" ] || restored="not applied"
    # Independent of mutate.sh's own cmp: the file must hash the same as before the entry.
    if [ "$(shasum -a 256 "$TARGET" 2>/dev/null)" != "$SHA_BEFORE" ]; then
      restored=MISMATCH; verdict=MISMATCH
    elif [ "$verdict" = INTERRUPTED ]; then
      restored=ok
    fi
    if [ "$verdict" = RED ]; then
      detail=$(sed -n '/^evidence/,$p' "$OUT" | grep -iE 'fail|error|assert|expected' | head -n 2)
    else
      detail=$(grep -E '^(refused|no such|replace failed|backup failed)' "$OUT" | head -n 2)
    fi
    detail="${detail:+$detail
}log: $OUT"
  fi

  NAMES+=("$label"); FILES+=("$file"); VERDICTS+=("$verdict"); RESTORES+=("$restored"); DETAILS+=("$detail")
  i=$((i + 1))
done
exec 3<&-

echo "mutate-batch: $i entries, work dir $WORK"
printf '%-4s %-22s %-40s %-12s %s\n' "#" "label" "file" "verdict" "restored"
bad=0; mismatch=0
for ((k = 0; k < i; k++)); do
  printf '%-4s %-22s %-40s %-12s %s\n' "$((k + 1))" "${NAMES[$k]}" "${FILES[$k]}" "${VERDICTS[$k]}" "${RESTORES[$k]}"
  [ "${VERDICTS[$k]}" = RED ] || bad=$((bad + 1))
  [ "${RESTORES[$k]}" = MISMATCH ] && mismatch=$((mismatch + 1))
done
echo
for ((k = 0; k < i; k++)); do
  echo "${VERDICTS[$k]} ${NAMES[$k]}:"
  printf '%s\n' "${DETAILS[$k]}" | sed 's/^/  /'
done
echo
if [ "$mismatch" -gt 0 ]; then
  echo "FAILED: $bad survived/error/mismatch, $mismatch restore MISMATCH (see the logs above)"
  exit 3
fi
if [ "$STOP" = 1 ]; then
  echo "INTERRUPTED: stopped at the entry in flight; the entries after it did not run"
  exit 130
fi
if [ "$bad" -gt 0 ]; then
  echo "FAILED: $bad survived/error/mismatch"
  exit 1
fi
echo "ALL RED + RESTORED"
exit 0
