# Suite speed

Reached from `SKILL.md` when the brief is a slow suite. The unit of cost is the wall: fixture setup, module imports and spawned processes are paid per test exactly like assertions are, and a parallel suite's wall is its longest file, not its sum. Cutting tests is `trimming.md`'s branch; speed's branch changes what each kept test costs.

## Measure first

1. **Baseline with conditions.** One full run, recording wall time, worker count and machine load; a duration without its load is not comparable to the next run's. Read per-file and per-test durations from the runner's JSON report and name the five slowest files. Done when each of the five has a duration measured alone, not only under full-suite load.
2. **Attribute each slow file in one line**: fixture builds per test, scenario shaping (processes the test itself spawns), the production calls under test, or imports. The runner's own split (tests / import / transform) tells imports apart from the rest.
3. **Read flags as leads.** `SEQ` fires on any shared boot pattern — that is not a shared arrangement. `THIN` counts expect calls, not rows asserted inside one rich `toEqual`. A `COUNT` assertion is the outcome when suppression or retention is the behaviour. Verdicts still follow `trimming.md`; speed work changes setups, not verdicts.

Done when every slow file has its one-line attribution and a number measured alone.

## Structural fixes, in the order they pay

1. **Template the fixture.** When a setup step builds the same world per test (a git repo, a seeded store, a booted server), build it once per worker process and copy it per test. Repoint only the plain-text files that name the template's own path (clone `origin` urls, worktree `gitdir` pointers in both directions); binary stores copy unchanged. Give every concurrent writer its own scratch resource — a shared index or file is where parallel copies corrupt. Clean templates up on signals as well as exit, because a worker pool ends workers by signal. Evict a failed template build from the cache so the next caller retries it. Done when copies are proven independent (a write in one copy is invisible in another) and the copy-versus-build cost is measured.
2. **Share the module graph where it is safe.** Per-file isolation re-imports everything per file; import-bound suites fix by running in one graph (`isolate: false` in Vitest). The partition is the work: files that mock a module, stub a global, fake timers without restoring, or switch test environment stay isolated, in an explicit registry the guard below keeps exact. Evidence is shuffled-order runs (several seeds, per package and in the full suite), not a single green run: pollution is order-dependent.
3. **Split by wall, not by lines.** Balance the parts by measured per-test durations, smallest file first-class. Move bodies verbatim and prove it (every original test body appears in exactly one new file); shared helpers go to the project's support folder. A 40-test file of fast in-memory tests is not a wall problem, and a 4-test file with one 10-second test still is.
4. **Overlap independent production reads last.** Only when profiles show the production calls dominating. Reductions keep consuming results in the original order; unique scratch resources come first (fix 1's rule at production scale). Cap concurrency as a stated budget choice: parallel spawns call it a budget — a per-read timeout in production is a product decision, and spawn storms on a loaded machine trip it. Never fix load flakes by raising that budget silently.
5. **Timeout bumps last, per test.** A longer timeout needs an alone-duration measurement, stays on that one test, and leaves the global timeout where it was.

## Encode the win so it cannot revert

A speed fix held only by intention reverts the first time someone restructures the fixture. Encode each mechanism structurally, in the project's guard-test idiom:

- A **speed budget test** on the fixed path, with the bound placed between the old and new costs on a wide margin (copies at 42 ms against rebuilds at seconds: ten copies under 5 seconds). The margin is what makes a timing test acceptable.
- A **config pin**: the shared/isolated partition and its registry are asserted against the files that match the mock/stub/timer patterns, exactly, so a new mocking file fails until it joins the registry.
- A **mock scan** over the shared suites: no module mocks; spies and fake timers only beside their restore call in the same file.
- A **size cap** on test files with an explicit exception registry for fast suites that legitimately run long. Past the cap, split (fix 3) or record the exception as a deliberate decision in the diff.

Done when every guard has been seen red under a mutation and green restored.

## Flakes under load are data

Attribute before fixing anything. Run the failing set alone, in parallel groups, at the project's CI worker shape, and under the load that failed it; then revert the speed change alone (patch out, rerun the same stress) to separate pre-existing sensitivity from regression. The usual mechanisms: a per-read production budget tripping under CPU starvation, and tests synchronizing on producer-side signals (a fake body's emitted sample) while the consumer lags — synchronize on consumer-visible state, never on the producer's say-so. A flake that reproduces on the base code at the same load is reported with that evidence, not absorbed into the speed change.

## Trimming interplay

Speed first, trimming second: a measured audit with zero cuts is a valid outcome, stated with counts. Fake-side contract runs often cost nothing and cut nothing. Reducing a shared contract suite is a source decision (see `trimming.md` step 4), never a speed fix. Sequence-merging saves only when tests truly share one arrangement and read it independently; the common boot pattern is not that.
