---
name: write-better-tests
description: Test economy. Decide whether a change needs a test (the default is none), then write or fix one; cut, merge or trim existing tests. Load before the first edit to a test file, fixture or harness, however small.
---

# write-better-tests

## The one idea

A test is **insurance on a behaviour whose breakage costs someone**. It earns its place by going **red** when that behaviour breaks; a **mutation** proves it: break the one production line the test names, watch the focused run go red, restore. A **pin** on a minor detail (wording, glyph, colour, spacing, geometry) costs every future run and edit and insures nothing. The suite stays small by default: no new test is the normal outcome of a small change.

## First, the project's test kit

Read the repo's agent doc (`AGENTS.md`, `CLAUDE.md`) and the testing doc it names, then the test scripts in its manifest (`package.json`, `pyproject.toml`, `Makefile`, `go.mod`'s tooling). **Done when** you can name: the command that runs one test file, and one test by title; the project's fixtures for time, storage, processes and network (a test clock, an in-memory store, a fake); how live or slow suites are gated; and the gate commands a change must pass. Where the project names none of these, say so in the report and use the runner's defaults.

When a test title carries a requirement tag the project defines, read that requirement before you add, move or remove the tag.

## Is a test needed? Run this before writing

Stop at the first answer that fits.

1. **Docs, comments, renames, moves, refactors, formatting, copy, glyphs, colours, spacing, geometry, ordering, layout?** No test: existing tests guard a refactor, and a small UI change is checked by looking at it.
2. **Matches an item in "Keeps its place" below?** A test, at the lowest layer that sees the behaviour (`kinds-and-examples.md`, "What makes a test worth keeping").
3. **A bug fix?** One regression test, red before the fix, at the layer where the bug lived.
4. **A user interaction (key, click, hover, resize) whose input class has no test?** One test for the class; a second input in that class adds an expect to it.
5. **Anything else?** No test; the report says so.

**Extend first.** Before a new test, find the one that already builds this state (`checks.md` section 3) and add an expect to it. A new test needs a state no existing test can take without changing its title.

**Budget.** A feature gets one test for the behaviour and one for the safety direction (what must not happen). An input class gets one reducer or view test and at most one rendered-frame test. Report `tests added: N, removed: M` on every change; a positive net carries a one-line reason.

**Fold first.** Before keeping N single-assertion tests of one function or area, fold them into one looped test that keeps every row, with the row's input in the failure message so a failure names the row. Folds are judged by count and readability, not suite time: fewer tests with the same assertions is the win. A loop that needs sequential awaits extracts one `check` helper and calls it once per row. Tests of distinct branches (refusal vs success, different gates) stay apart; input variations of one branch fold. Refusal, security, identity and permission tests of distinct branches each go red on their own.

## Keeps its place

- the only test of a branch whose failure breaks a user, a contract, or data;
- untrusted-input or security handling: sanitising, path traversal, secret leakage;
- an auth or identity gate, permission mode, persistence rule or retention window;
- one side of an inequality or a window, with both sides kept;
- the safety direction: the forbidden thing does not happen, beside a positive control;
- real renderer, socket or process behaviour that no unit test can see;
- a public API, CLI, wire or `--json` shape, or an architecture-boundary test (which imports a module may make).

## Useless

- a change-detector: a package-name scaffold, a literal list or its order, a byte or copy snapshot, descriptor metadata, a hand copy of a doc's list;
- a pin on a minor detail: wording, a glyph, a colour, a column width or row index of something that is not itself the feature;
- a literal the compiler or schema already guards: a tagged-union discriminator, a literal enum set;
- vacuous: a filter that matches nothing, a type-only or count-only check, a setup with no outcome assertion;
- a test of a fake or in-memory fixture instead of production;
- a rendered-frame replay of a state transition a reducer test already asserts;
- a repeated matrix row, a per-row copy of one rule, or a per-endpoint copy of a shared gate;
- a real-timing twin of a deterministic test that proves the same outcome.

Open `kinds-and-examples.md` when you classify a test and need a precedent. Open `checks.md` before any grep, mutation or gate run, and when a shell command fails.

## Writing or fixing a test

1. **Name the source branch** as `file:line`.
2. **Find who else asserts it** and extend that test when it asserts the same branch.
3. **Title it as the observable behaviour**: the words an observer sees fail, for example `refuses an agent token on settings.set`.
4. **Assert the outcome**: a returned value, stored row, emitted event, rendered output, error type, or what reached the fake. A call count is an outcome only when the call is the behaviour.
5. **Mutate once per behaviour** for contract, security, persistence and regression tests: collect the mutations in one JSON file and run `mutate-batch.sh <file>` once (`checks.md` section 8). Interaction and UI tests of a minor path skip it; the report says so.
6. **Gate** the focused file, then the project's gate commands for the files you changed.

A failing or flaky test: reproduce on the focused file (`checks.md` section 2); read the branch it names and the requirement it serves to decide which side is wrong, and report to whoever briefed you when a requirement or a recorded decision blocks you; replace real timers, sleeps and live services with the project's test clock and fakes; then run steps 5 and 6.

Reuse the project's fixtures before writing one.

## Cutting, merging or trimming existing tests

Read `trimming.md` before the first deletion: it holds the verdict tree, the routine, the cover rules and the coverage budget. When the brief is a slow suite rather than fewer tests, read `speed.md` instead: fixture templating, shared module graphs, splitting by measured wall, and guards that keep the win from reverting.

## Guardrails

- Change a shared contract suite (the tests every implementation of an interface runs) only in its own source change.
- Restore a file from your saved copy; `git checkout` and `git stash` drop other edits in a shared tree.
- Run the full suite once at the end of the task, unless the project's rules reserve it for CI.
