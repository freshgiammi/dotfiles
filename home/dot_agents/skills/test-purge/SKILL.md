---
name: test-purge
description: Purge a whole test suite into one PR, cheaply. Baseline, flakes, tests that proved their worth, junk removed, CI wall time cut.
disable-model-invocation: true
argument-hint: "[path ...] [--agents N]"
---

# Test purge

A whole-suite **purge** that ends in one PR with before and after numbers. Scripts find the candidates, a few readers judge only those, and every cut is proven. Which test deserves to live is decided by the `write-better-tests` skill: load it, and its `trimming.md` before the first deletion.

`WORK` is a new folder outside the repo; every output goes there. `SKILL` is this folder.

## The budget

Tokens are the user's money. The spend is fixed before the first reader starts:

- **Readers**: 3 at most in the whole run, or the `--agents` number. `--agents 0` means you read the packs yourself.
- **One pass.** A pack is read once, and its verdict stands or is dropped. A second look at the same tests is a new ask.
- **Turns**: 15 at most per reader. Context is paid for again on every turn, so turns cost more than reading.
- **Everything else is a script or you**: history, flakes, applying cuts, mutations, CI.

Before starting readers, tell the user in one line how many, on which model, and the token estimate `shortlist.py` prints. Going past the cap needs their yes. When a usage limit is near, stop, save the verdicts so far, and ship what is proven.

## 1. Baseline

Freeze a worktree of the default branch and leave it untouched while it is measured:

```sh
$SKILL/runs.sh <frozen checkout> $WORK/before 5 --out-flag '--reporter=json --outputFile={}' -- <the full test command>
$SKILL/runs.sh <frozen checkout> $WORK/before-busy 5 --busy 4 --out-flag '--reporter=json --outputFile={}' -- <the full test command>
python3 $SKILL/tally.py $WORK/before $WORK/before-busy
```

Five quiet runs and five with four cores kept busy show two different kinds of flake. More load than that only makes timeouts. Read CI wall time and failures from the provider's run list, and read the annotations of any job that ended within seconds: a job that never started is billing or a missing runner, not a test. Run the suite once on CI's operating system (a container does), since tests that only pass on the developer's machine hide there.

**Done when** you can state wall time quiet and busy, tests, files, lines, every flake with its count, CI wall time, and how many CI failures were for no good reason.

## 2. Tests that earned their place

Search 30 days of CI logs, and the agents' own session logs when the user asks for local use, by script: a test that failed, then passed after an edit to product code. Drop failures of tests being written, mutations and timeouts. Read the few dozen left yourself, only the lines around each failure, and write `path > title` per real catch to `$WORK/good.txt`.

**Done when** every line of `good.txt` names the mistake it caught.

## 3. Shortlist

```sh
python3 $SKILL/shortlist.py <repo> <test dirs> --out $WORK/list --report $WORK/before/r1.json --good $WORK/good.txt --packs 3
```

It ranks every test by likeness to another test, shared setup, weak assertions and time, and marks tests born with a bug fix. The default share is the top fifth of all test lines. On the suite it was tuned on, that fifth held two thirds of the time a full read saved, but only a quarter of the cuts: the rest are small, fast tests whose removal changes the line count and little else. Raise `--share` when the user wants a smaller suite more than a faster one, and tell them what it costs.

## 4. Verdicts

One reader per pack, on a cheap model that reads code well, all started in one message. The whole brief is [`READER.md`](READER.md) with the four values filled in. Then settle the verdicts yourself:

- A test born with a fix, or guarding security, identity, data or a public contract, is cut only when its named cover exists and asserts the same outcome.
- A cut with no cover and any doubt is dropped, not sent back.

**Done when** `$WORK/plan.jsonl` holds every accepted cut and a count of the dropped ones by reason.

## 5. Cut and prove

Apply the plan yourself, a package at a time, running that package's tests after each. Then run one `mutate-batch.sh` call over the covers. A cover that survives its mutation brings its test back.

**Done when** every duplicate removed has a cover that went red, and the suite passes.

## 6. Flakes

Find the cause before touching a wait. A flake is often a product bug, and a wait that quietly runs out costs its full length on every run. Collect all flakes from step 1, fix them together, stress each fixed test 20 times, and only then repeat the full runs. Fixing one at a time repeats the most expensive measurement.

**Done when** each flake has a named cause and a clean stress run, or is listed as open.

## 7. CI wall time

Time each CI step before choosing a fix. Suites mostly wait on processes and timers, so worker count and shards move wall time more than deletions do. Check the bill too: many providers round each job up to a whole minute, so an extra shard has a price. A container stands in for CI only after it is calibrated against a recent green run, and its numbers are reported as estimates.

**Done when** the longest job is named, and either it is shorter or the reason it can't be is stated.

## 8. One PR

Repeat step 1 on the branch, alternating with the frozen checkout so both meet the same load. Commit product fixes, flakes, CI and the purge apart. The PR carries one before and after table: wall time quiet and busy, CI wall time, tests, files, lines, flakes, plus the readers and tokens spent. State the real percentage even when the user guessed higher.

**Done when** the PR is open, the full suite and the project's checks pass on its last commit, and `WORK`, containers and worktrees made here are gone.
