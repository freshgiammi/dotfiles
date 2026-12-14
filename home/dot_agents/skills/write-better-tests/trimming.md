# Trimming, cutting and merging tests

Reached from `SKILL.md`. The keeps and useless lists there are the criteria; this file is the routine.

A **cover** is the kept test that asserts a cut test's input and expected outcome. A matching title proves only that the name exists.

## Spend little

One package (or module) at a time, in one session, by one agent. The inventory is mechanical, so no one reads the whole suite: run the script, read only what it flags, write one verdict table, run the suite once.

## The routine

1. **Baseline.** Record the test count (`checks.md` section 1) and, when the project has a coverage tool (`checks.md` section 11), the package's line and branch coverage. When it has none, ask before adding one.
2. **Inventory.** `inventory.sh files <dir>` ranks files by test count and asserts per test; `inventory.sh tests <files>` flags each test `THIN`, `COUNT`, `SNAP`, `EACH` or `SEQ` (`checks.md` section 11). Flags are leads. Read a flagged test, a file with many tests and few asserts each, and files that test one screen or flow at several layers (state, view, rendered frame).
3. **Verdict per candidate**, stopping at the first that fits:
   - **KEEP** when it matches "Keeps its place". A security, identity or permission test is cut only with a cover.
   - **CUT** when it is useless in the sense of `SKILL.md`: a change-detector, a pin on a minor detail, compiler-guarded, vacuous, or a test of a fake. These need no cover.
   - **CUT with cover** when a kept test asserts the same input and outcome. Name the cover's exact leaf title.
   - **CUT with cover across layers** when two layers assert the same branch with the same input and outcome: keep the deterministic (fast, precise) test, cut the slower duplicate, and name the kept test as cover. Transport-specific assertions (auth over the wire, serialisation, error mapping, real-process lifecycle) are not duplicates: each transport keeps its own. Security, identity, permission, sanitizing, leakage and exact-list tool guards are exempt: one test per branch per layer stays.
   - **MERGE** when it has one unique assertion: add it as an expect to its cover, then drop the test.
   - **SEQUENCE** when adjacent tests share one arrangement (a `SEQ` flag, confirmed by reading) and their outcomes are independent reads of one state or consecutive steps of one flow. The merged test labels every expect with its step, so a failure names the step. Setup cost is the reason: a renderer, fixture world or server booted per test. Keep separate any refusal, security, identity or permission test that must go red on its own, tests whose setups differ, and tests where a later step passes only because an earlier one left state behind.
   - **FOLD** a family of single-assertion tests of one function or area into one looped test before considering KEEP: keep every row, pass the row/input name as the expect message (object-wrapped expects, so the diff names the row). A family sharing one arrangement folds even when each test builds its own state, by extracting one `check` helper called once per row. Distinct branches never fold together; input variations of one branch do.
   - **KEEP (unsure)** when none fits.
4. **Verify each cut with a cover**:
   1. List every cut first; each cover resolves to a kept test, not to another cut.
   2. Compare bodies assertion by assertion: each cut assertion has a named line in its cover, or is a gap.
   3. Compare input and direction, not only the branch: the same error from a different input, or the opposite outcome, is no duplicate.
   4. An assertion in a shared contract suite (the tests every implementation of an interface runs) is production-side: reducing it is a source decision, recorded and kept out of the test edit.
   5. Each entrance to the branch (handlers, front ends, servers, signal lists) keeps its own test.
   6. The case is live: grep the source for the event or value (`checks.md` section 4); a case the source never produces is dead, not covered.
5. **One table**, in the scratchpad: `file:line | title | verdict | cover or reason`. Whoever briefed you reads it before anything is deleted.
6. **Apply.** Delete a file only when every test in it is cut, after grepping its importers (many runners fail on an empty file or suite). Then one `mutate-batch.sh` call over the covers of cuts that guard contracts, security or persistence; a cover that survives its mutation returns to the table as a gap.
7. **Prove.** Run the package's tests once and coverage again. The package may lose about one point; each newly uncovered line is listed as minor detail or overtested, and any other loss restores its cut. Check generated families with the before and after name diff (`checks.md` section 1): every removed name is a row now in a table.

Done when every flagged test has a verdict, the report shows the count before and after (cuts, merges and folds counted apart, since a merge or fold lowers the count without lowering coverage; judge those by count first — fewer tests with the same assertions — then suite time and setup count), and the coverage delta is stated or its tool is named missing.
