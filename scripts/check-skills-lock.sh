#!/usr/bin/env bash
# Fails when the repo tracks a skill that skills.sh installs. The skill lock
# file lists those skills; the lock stays tracked, the skill folders do not.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

LOCK=home/dot_agents/dot_skill-lock.json
SKILLS=home/dot_agents/skills

[ -f "$LOCK" ] || { echo "check-skills-lock: missing $LOCK" >&2; exit 1; }

names=$(python3 -c 'import json, sys; print("\n".join(sorted(json.load(open(sys.argv[1]))["skills"])))' "$LOCK")

bad=0
while IFS= read -r name; do
  [ -n "$name" ] || continue
  tracked=$(git ls-files -- "$SKILLS/$name/")
  if [ -n "$tracked" ]; then
    echo "tracked skills.sh skill: $name" >&2
    echo "$tracked" | sed 's/^/  /' >&2
    bad=1
  fi
done <<< "$names"

if [ "$bad" -ne 0 ]; then
  echo "Untrack them with: git rm -r --cached <path>. skills.sh installs them from $LOCK." >&2
  exit 1
fi
echo "check-skills-lock: no skills.sh skill is tracked"
