# Checks and commands

Run from the repo root. Keep outputs in a work folder outside the repo (`WORK=$(mktemp -d)`). Read each exit status from the command itself: `grep` and `git grep` exit 1 on no match, which is a result, not an error. The scripts here sit beside this file (`~/.claude/skills/write-better-tests/`); the project's own commands come from its agent doc and manifest (SKILL.md, "First, the project's test kit").

## 1. Test names before and after (counts every generated row)

Take the before list on a clean tree at the base, before you edit anything, with the runner's own listing:

| Runner | One line per test                                                                                                          |
| ------ | -------------------------------------------------------------------------------------------------------------------------- |
| vitest | `vitest run <path> --reporter=json --outputFile="$WORK/before.json"`, then flatten (below)                                |
| jest   | `jest <path> --json --outputFile="$WORK/before.json"`, then flatten (below)                                                |
| pytest | `pytest <path> --collect-only -q > "$WORK/before.txt"`                                                                    |
| go     | `go test ./... -list '.*' > "$WORK/before.txt"` (top-level tests; subtests appear only in `go test -v -run` output)        |
| cargo  | `cargo test -- --list > "$WORK/before.txt"`                                                                                |
| node   | `node --test --test-reporter=tap <files> > "$WORK/before.tap"`, then `grep -E '^\s*(not )?ok ' "$WORK/before.tap"`          |

Flatten a vitest or jest JSON report to sorted names, with totals on stderr:

```sh
flat() { node -e 'const r=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"));const out=[];for(const f of r.testResults)for(const a of f.assertionResults)out.push(f.name+" > "+a.fullName);process.stdout.write(out.sort().join("\n")+"\n");console.error("total="+r.numTotalTests+" failed="+r.numFailedTests)' "$1"; }
flat "$WORK/before.json" > "$WORK/before.txt"
```

After the edit, repeat into `after.txt`, then `diff "$WORK/before.txt" "$WORK/after.txt"` (`<` lines are removed names, `>` added). Read the diff itself; its exit status does not answer the question.

## 2. One file, one test by name, or repeats

The project's runner, narrowed: vitest and jest take a file and `-t "<title substring>"`; pytest takes `file::test` or `-k`; go takes `-run '^TestName$'`; cargo takes the name as a filter; `node --test` takes files and `--test-name-pattern`. For a flaky test, repeat it (`vitest --repeats 5`, `pytest --count 5` with pytest-repeat, `go test -count 5`).

## 3. Who reaches a branch, or asserts an intent

```sh
git grep -n -F -- '<symbol, value or event>' | grep -E '(^|/)(tests?|spec|__tests__)/|[._](test|spec)\.'   # who asserts it
git grep -n -F -- '<exact test title>'                                                                    # does a cover title exist, exactly?
```

`git grep` reads tracked files only, so build output and dependencies stay out. Strip any requirement tag from a title before you grep it.

## 4. Dead-case check

A case the production code never produces is dead, not covered: grep the source for the event or value a test asserts before you call a cut a loss.

```sh
git grep -n -F -- '<the status, value or event the test waits for>' | grep -vE '(^|/)(tests?|spec|__tests__)/|[._](test|spec)\.'
```

An empty result is the finding: the case is dead and its test may go. A hit inside the tests alone is not the source producing it.

## 5. Titles and loops in a file, without running it

```sh
git show HEAD:<test file> | grep -nE '^[[:space:]]*(it|test)\(|def test|func Test'   # titles at a ref
inventory.sh tests <test file>                                                       # titles, assert counts and flags
```

A grep count of `it(` counts source lines, not generated rows; use section 1 for counts.

## 6. Requirement tags and real timers

```sh
git grep -ohE '\[R[0-9]+\]' | sort | uniq -c | sort -rn   # a tag census, when the project tags titles; adapt the pattern
git grep -n -E 'setTimeout|sleep\(|time\.Sleep|asyncio\.sleep' | grep -E '(^|/)tests?/|[._]test\.'   # real timers in tests
```

## 7. Scope and size of a cut

```sh
git diff --name-only <base> -- | grep -vE '(^|/)tests?/|[._](test|spec)\.'   # a test-only cut prints nothing
git diff --numstat <base> -- <test file>                                      # first column 0 = removal-only
```

## 8. Mutation (the red run)

A mutation edits a production file, so run it only when the task allows source edits. Collect the task's mutations in one JSON file and run them in one call:

```sh
WORK=$(mktemp -d); cat > "$WORK/mutations.json" <<'EOF'
[{"label": "floor", "file": "src/clamp.mjs", "find": "Math.max(lo, v)", "replace": "v",
  "command": ["node", "--test", "test/clamp.test.mjs"], "expect": "pass 1"}]
EOF
~/.claude/skills/write-better-tests/mutate-batch.sh "$WORK/mutations.json"
```

Each entry: `file` (from the repo root), `find` (literal, exactly once), `replace`, `command` (the focused test run as an argv array, run from the repo root), optional `expect` and `label`. Every distinct command first runs unmutated and must exit 0; `expect` is text its output must also contain (a passed count, the test's title), so a filter that matches nothing reads as an error instead of a survivor. Use it whenever the command narrows by title. Then per entry: `RED` (the mutated run exited non-zero), `SURVIVED` (it stayed green, so no test pins that line), `RUN ERROR` (a red baseline, a missing `expect`, or a refusal such as a `find` that is not unique). The last line is `ALL RED + RESTORED` (exit 0) or `FAILED: <n> survived/error/mismatch` (exit 1); exit 3 means a restore MISMATCH, checked first; exit 130 means interrupted, with the file in flight restored. Every entry runs even when one fails.

`mutate.sh [--expect <text>] <file> <find> <replace> -- <command...>` re-runs one mutation, same exit codes (0 RED, 1 SURVIVED, 2 usage or run error, 3 restore MISMATCH). The by-hand fallback, only when the scripts cannot run: copy the file under `$WORK`, edit one line, run the focused file, copy the copy back, and `cmp` it, never `git checkout`.

## 9. Gate, stop at the first failure

1. The focused file (section 2).
2. The project's gate commands (format, lint, type check) for the files you changed, as its agent doc names them.

Read each status. A wide change runs the project's full gate as its definition of done names it.

## 10. Shell gotchas

- macOS has no `timeout` by default, and its `/bin/bash` is 3.2 (no associative arrays).
- BSD `sed -i` needs an empty suffix: `sed -i '' 's/a/b/' file`.
- `command | head` or `| tail` reports the pipe's status: run the command alone and read `$?`.
- In zsh, an unquoted glob with no match aborts the line (`no matches found`): quote it, as in `--include='*.ts'`; and an unquoted `$var` is one word, so pass a list as an array.
- Read large test files by range (`sed -n '120,200p' file`) or by title (section 5), not whole.
- Branch names move while others edit: resolve test names at the base you work on before you act on a list.

## 11. Inventory and coverage (trimming)

`inventory.sh files <dir>` ranks test files by test count and asserts per test; `inventory.sh tests <files>` gives one row per test. It reads JS/TS, Python, Go and Rust tests by extension. Flags are leads from a line scan, not verdicts: `THIN` (one assert or none), `COUNT` (every assert is a call or length count), `SNAP` (snapshot), `EACH` (generated rows, which section 1 counts row by row), `SEQ` (the same first three body lines as the test before it: one arrangement, a SEQUENCE candidate, to confirm by reading). A helper that asserts inside is invisible to it.

Coverage needs the runner's coverage tool (`vitest --coverage` with `@vitest/coverage-v8`, `jest --coverage`, `pytest --cov`, `go test -cover`, `cargo llvm-cov`). When the project has it, run it before and after a trim and compare line and branch totals; when it does not, name that in the report and lean on the cover comparison and the mutation batch.
