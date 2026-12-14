#!/usr/bin/env bash
# One mutation: check the test command is green, break one line of a production file, run it again, restore.
# Usage: mutate.sh [--expect <text>] [--no-baseline] <file> <find> <replace> -- <test command...>
#   <file> is a path from the repo root (or absolute); <find> is literal and must occur exactly once.
#   The command runs from the repo root, unmutated first (it must exit 0, and print <text> when --expect is given),
#   then mutated: a non-zero exit is RED.
# Exit: 0 RED and restored, 1 SURVIVED (green with the mutation), 2 usage, refusal or run error, 3 restore MISMATCH.
set -u

usage() {
  echo "usage: mutate.sh [--expect <text>] [--no-baseline] <file> <find> <replace> -- <test command...>" >&2
  exit 2
}
EXPECT=""
BASELINE=1
while [ $# -gt 0 ]; do
  case "$1" in
    --expect) [ $# -ge 2 ] || usage; EXPECT=$2; shift 2 ;;
    --no-baseline) BASELINE=0; shift ;;
    *) break ;;
  esac
done
[ $# -ge 5 ] && [ "$4" = "--" ] || usage
PROD=$1
FIND=$2
REPL=$3
shift 4

ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "not inside a git repository" >&2; exit 2; }
case "$PROD" in /*) TARGET=$PROD ;; *) TARGET="$ROOT/$PROD" ;; esac
[ -f "$TARGET" ] || { echo "no such production file: $PROD" >&2; exit 2; }
[ -n "$FIND" ] || { echo "refused: empty <find>" >&2; exit 2; }
[ "$FIND" != "$REPL" ] || { echo "refused: <find> equals <replace>, nothing to mutate" >&2; exit 2; }

PY=$(
  cat <<'EOF'
import sys
mode, path, find = sys.argv[1], sys.argv[2], sys.argv[3].encode()
data = open(path, "rb").read()
if mode == "count":
    print(data.count(find))
elif mode == "replace":
    if data.count(find) != 1:
        sys.exit(2)
    with open(path, "wb") as f:
        f.write(data.replace(find, sys.argv[4].encode(), 1))
EOF
)
COUNT=$(python3 -I -c "$PY" count "$TARGET" "$FIND") || COUNT=-1
[ "$COUNT" = 1 ] || { echo "refused: <find> occurs $COUNT times in $PROD (need exactly 1)" >&2; exit 2; }

BDIR=$(mktemp -d "${TMPDIR:-/tmp}/mutate.XXXXXX") || { echo "cannot create a backup dir" >&2; exit 2; }
BACKUP="$BDIR/$(basename "$PROD")"
cp "$TARGET" "$BACKUP" && cmp -s "$TARGET" "$BACKUP" || { echo "backup failed, nothing mutated" >&2; exit 2; }

# run <log>: the test command from the repo root, its output in <log>; returns its exit status.
run() { (cd "$ROOT" && NO_COLOR=1 FORCE_COLOR=0 "$@") > "$LOG" 2>&1; }
clean() { sed $'s/\x1b\[[0-9;]*[A-Za-z]//g' "$1"; }
expected() { [ -z "$EXPECT" ] || grep -qF -- "$EXPECT" "$1"; }

echo "mutating $PROD: $FIND -> $REPL"
echo "backup: $BDIR"

if [ "$BASELINE" = 1 ]; then
  LOG="$BDIR/baseline.log"
  if ! run "$@" || ! expected "$LOG"; then
    clean "$LOG" | tail -n 12
    echo "RUN ERROR: the unmutated command is not green${EXPECT:+ with \"$EXPECT\" in its output}  restored: ok  backup: $BDIR"
    exit 2
  fi
fi

APPLIED=0
RESTORED=none
restore_now() {
  if [ "$APPLIED" = 1 ]; then
    APPLIED=0
    cp "$BACKUP" "$TARGET"
    if cmp -s "$BACKUP" "$TARGET"; then RESTORED=ok; else RESTORED=MISMATCH; fi
  fi
}
trap restore_now EXIT
trap 'restore_now; exit 130' INT TERM HUP

APPLIED=1
if ! python3 -I -c "$PY" replace "$TARGET" "$FIND" "$REPL"; then
  restore_now
  echo "replace failed  restored: $RESTORED  backup: $BDIR" >&2
  [ "$RESTORED" = ok ] && exit 2
  exit 3
fi

LOG="$BDIR/mutated.log"
run "$@"
STATUS=$?
restore_now

if [ "$STATUS" -ne 0 ]; then
  VERDICT=RED
elif expected "$LOG"; then
  VERDICT=SURVIVED
else
  VERDICT="RUN ERROR"
fi
echo "evidence (last lines of the mutated run, log $LOG):"
clean "$LOG" | grep -v '^[[:space:]]*$' | tail -n 12 | sed 's/^/  /'
echo "$VERDICT  restored: $RESTORED  backup: $BDIR"

[ "$RESTORED" = ok ] || exit 3
case "$VERDICT" in
  RED) exit 0 ;;
  SURVIVED) exit 1 ;;
  *) exit 2 ;;
esac
