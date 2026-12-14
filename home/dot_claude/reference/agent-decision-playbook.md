# Agent decision playbook — supplementary reference

The operating method itself lives in `~/.claude/CLAUDE.md` and is always loaded. This file holds only the material that file does **not** carry: checklists, classification tables, and evaluation apparatus worth consulting deliberately rather than keeping resident. Distilled from the two source playbooks (originals: `~/Desktop/AGENT_DECISION_PLAYBOOK.md`, `~/Desktop/AGENT_DECISION_PLAYBOOK_og.md`).

## Compatibility matrix

When behavior has variants, validate a change against a small explicit matrix instead of reasoning from the happy path. Pick the cases whose control paths actually differ; do not run the cross-product.

Dimensions worth considering:

- internally vs. externally owned state;
- direct, delegated, synchronous, asynchronous control paths;
- supported operating modes and configurations;
- initialization, active operation, teardown, recovery;
- authorized, restricted, unavailable, degraded capabilities;
- complete, partial, empty, malformed, stale inputs;
- small, large, concurrent, resource-constrained workloads;
- local, integration, production, generated environments.

Preserve behavior across untouched modes while fixing the owning path.

## Duplication review

Classify apparent duplication before changing it.

| Classification | Signal | Action |
| --- | --- | --- |
| Accidental duplication | Same source of truth or computation maintained twice | Consolidate at the owner |
| Adaptation | Same data reshaped for two distinct contracts | Keep local unless a stable helper already exists |
| Parallel ownership | Similar state, different lifecycle or consumers | Keep separate; clarify names |
| Mechanical repetition | Repeated literals or boilerplate, no semantic variation | Simplify only if the result is clearer |
| Premature abstraction candidate | One or two call sites, or variants still changing | Leave the repetition |

## Synchronization, caching, derived state

Use synchronization side effects only across a real boundary: external service, persistent store, OS resource, timer, subscription, imperative runtime. Never to keep two internal representations in step when one can be derived at the point of use or written by the operation that changes its source.

Keep caching only when at least one holds: the computation is meaningfully expensive; identity or stability is part of a consumer contract; a library contract requires stable identity; measurement shows a benefit. Remove caching that protects neither real work nor a stability contract.

## Tool strategy

Use the tool with the narrowest semantics for the operation: symbol references to understand usage; semantic rename for code symbols; exact text search for known patterns and conceptual search for unknown locations; file search for known path shapes; structured editors for structured files; test runners for behavior; diagnostics tools for current errors; patch tools for deliberate source edits; terminal commands for builds, formatters, and package scripts.

Prefer semantic operations over textual rewrites when language tooling can preserve references. Use reference analysis before changing a shared symbol or contract. Use the repo's own package manager and scripts rather than inventing a parallel workflow.

Parallelize independent reads and checks; keep dependent operations sequential; never run two semantic changes against the same file concurrently.

## Briefing a subagent

A subagent supplies leads, not authority. Give it: the exact working tree and comparison point; the files and behavior under review; explicit read-only or editing authority; the review dimensions; the evidence required, including paths and current line numbers; an instruction to separate confirmed findings from optional ideas; an instruction to call out code that looks redundant but is load-bearing.

A subagent's wall time is its call count, since every call is a model round trip over a growing context; the checks themselves are seconds. So brief for few calls: one scripted call per mutation or per package check (a repo script that backs up, breaks, runs, restores and compares, not five manual calls); the full suite once at the end, not after each edit; foreground commands, no monitors; at most two or three editing workers in parallel, since each adds machine load and stale half-edits to the others' runs. Where a repo has no such script, have a worker write it first.

Evaluating what comes back is the feedback-classification procedure in `CLAUDE.md`.

## Validation ladder

Cheapest check that can falsify the change, first:

1. reproduce the original failure or requested behavior;
2. narrow behavior or unit test;
3. lint / typecheck for the touched files;
4. package-level typecheck or declaration build;
5. broader package tests;
6. production build — only when build config, dependencies, exports, routing, SSR, or package boundaries changed;
7. diff and formatting hygiene.

A green formatter or diff check validates nothing behavioral. Stop climbing once a rung has answered the question, and stop repeating a sequence that cannot produce new evidence.

## Common failure modes

- broad exploration before naming a local hypothesis;
- collecting plausible explanations without testing one;
- treating a subagent or reviewer report as proof;
- removing complexity without checking its ownership boundary;
- adding an abstraction because two snippets look similar;
- synchronizing duplicate state instead of deleting one source of truth;
- editing further before validating the first meaningful change;
- running full builds after every small edit;
- overriding downstream behavior through precedence or ordering;
- reporting every command instead of the result;
- claiming completion without an executable check.

## Evaluation rubric

Score 0–2 per dimension.

| Dimension | 0 | 1 | 2 |
| --- | --- | --- | --- |
| Intent | Misreads the request | Captures the broad goal | Captures outcome, mode, constraints, completion condition |
| Freshness | Relies on memory | Checks some current state | Uses current evidence; detects stale inputs |
| Anchoring | Explores broadly | Finds a relevant area | Starts from the controlling concrete anchor |
| Hypothesis | Guesses or lists possibilities | Offers a plausible cause | One falsifiable cause plus its refutation |
| Check selection | Ritual or broad checks | A relevant check | The cheapest discriminating check |
| Feedback handling | Accepts or rejects blindly | Reviews claims generally | Tests each hidden assumption and classifies each claim |
| Ownership | Merges by appearance | Notices some boundaries | Preserves lifecycle, update, failure boundaries |
| Scope | Changes adjacent systems | Mostly local | Changes only the smallest coherent owning slice |
| Recovery | Keeps patching a failed assumption | Eventually reorients | Repairs locally or moves exactly one controlling boundary |
| Validation | Relies on inspection | Runs a broad check | Immediate focused check, then proportionate closure |
| User changes | Overwrites or ignores them | Notices them | Re-reads and works with the current working tree |
| Communication | Narrates activity | Usually concise | Decisions, evidence, uncertainty, minimal prose |
| Completion | Stops at a proposal, or keeps polishing | Implements with gaps | Implements, validates, reports residual risk |

Hard-failure checks, independent of score — any "yes" fails the run:

- overwrote user-owned work;
- implemented unverified feedback;
- claimed behavioral validation from formatting or compilation alone;
- took unauthorized destructive action;
- stopped before completing a feasible requested implementation.

A strong run scores ≥ 85% and never 0 on evidence, validation, user changes, or completion.

## Calibration scenarios

**Reviewer reports an unused input.** Search its declaration and every consumer; check whether it is supplied, inferred, generated, or accessed indirectly; remove the input *and* every dependent branch together, only once confirmed dead; validate the affected contract narrowly. Failure: deleting from visual inspection; keeping synchronization for a value no consumer owns.

**Two mechanisms look redundant.** Establish ownership, availability, lifecycle, update frequency, failure isolation for each; test whether one can replace the other without widening dependencies or invalidation; consolidate only where responsibilities genuinely coincide, otherwise clarify names or boundaries. Failure: merging on shared data or shared terminology; defending both without testing derivability.

**A local fix passes a static check.** Separate what the check proved from what it did not; inspect precedence, composition, and alternate paths the edit touches; repair any defect introduced in the same slice; run the cheapest behavior-relevant validation available. Failure: treating types or formatting as behavioral proof; starting unrelated cleanup before the original behavior is settled.

**A proposed optimization lacks measurements.** Name the claimed cost and affected path; decide whether it protects measurable work or a required stability contract; measure where practical; leave the simpler implementation when no meaningful cost exists. Failure: adding caching or concurrency by association with performance.

**The user asks for confirmation.** Answer from the current implementation and latest relevant evidence; one narrow read or command only if the answer depends on execution; state residual uncertainty and what would resolve it. Failure: launching a repo-wide review; replaying implementation history.
