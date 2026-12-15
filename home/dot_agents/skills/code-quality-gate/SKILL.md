---
name: code-quality-gate
description: Review or gate a branch's changes through correctness, type safety, wire shapes and structure, fixing what is clear as local commits and bringing the rest back as decisions. Load for every code review of a branch, PR or diff, whatever skill, command or harness started it, and whenever a branch is checked before it ships.
---

# Code quality gate

Invoke as `/code-quality-gate [branch-or-pr]`; with no argument it gates the current branch. `/code-quality-gate report [branch-or-pr]` is the read-only gate: it stops after step 4 and reports every verdict as step 7 does, with no commits. A review takes the `report` form unless the ask also wants the fixes. One pass covers four lenses (correctness, type safety, wire shapes, structure) over one branch's changes, and its fixes land as commits on that branch. The pass is local: it never pushes, opens, edits or comments on a pull request; publishing is the human's.

The repo's `AGENTS.md` / `CLAUDE.md` and docs are the source of truth for vocabulary, validation commands, test rules and scope. Read them before step 2, and the doc of every area the diff touches.

## Steps

### 1. Find the branch and its base

Work on the branch in its own git worktree, so the user's checkout stays as they left it. Reuse an existing worktree for that branch. When the worktree holds uncommitted changes, ask before going on. The base is the open PR's base when one exists (`gh pr view <branch> --json baseRefName`, a read), else the repo's default branch.

**Done when** the worktree is at the branch tip and its base is known.

### 2. Map the blast radius

List the diff against the merge-base with the base branch. Then, for every changed exported symbol (types, functions, schemas, RPC or IPC contracts, events, stored columns), find its consumers in every package, changed or not.

**Done when** every changed export has its consumers listed. The diff plus those consumers is the review scope. Code outside it is reported, never fixed.

### 3. Audit through every lens

Read every file in the scope through each lens in [Lenses](#lenses). For correctness, also run the harness's `code-review` skill where it has one, as `code-review high <branch>`: an explicit level (with none it reuses the last one typed), no `--comment` (that posts on the PR) and no `--fix`. When the review began as a `code-review` run, its findings are that run, and a harness without the skill leaves correctness to your own read.

Write each finding as a **claim**: `file:line`, lens, what is wrong, its consequence, and the evidence. A large diff can fan out to read-only auditors, one per package; brief them from [`references/worker-brief.md`](references/worker-brief.md).

**Done when** every file in the scope has been read through every lens.

### 4. Give every claim a verdict

Re-read the cited code at its current lines and test each hidden assumption behind the claim. Auditor reports, `code-review` output and your own first read are all claims until this step. Each claim ends with one verdict:

- **fix**: a confirmed defect or simplification inside the scope, owned by this branch;
- **decision**: it changes a public contract, product behaviour, security, persisted data, or a decision written in the repo's docs, so the human chooses;
- **refuted** or **load-bearing**, with the one-line reason;
- **out of scope**: real, outside the scope, reported for later.

**Done when** every claim has a verdict.

### 5. Fix

One commit per coherent **slice**, at the **owner** of the behaviour, in the repo's commit style. Update the docs the slice makes wrong in the same commit. Keep current behaviour unless the finding is about behaviour; the code is the truth and the docs follow it.

Code reads as written by a careful human: full words for names, comments only for the why or an invariant in one short line, plain control flow over clever one-liners.

Tests follow the repo's test rules. A fixed bug gets a test that goes **red** without the fix: stash only the source change, run the test, see it fail, restore. A run that also stashed the test proves nothing.

Parallel fixers each get their own worktree and branch and the brief in [`references/worker-brief.md`](references/worker-brief.md). Their reports are claims too: read each diff before merging, and after every merge rerun the tests of every package the merged slices touched.

**Done when** every `fix` verdict has a commit, or is downgraded to another verdict with the reason.

### 6. Validate

Run the repo's definition of done (checks, format, the touched packages' tests) the way the repo prescribes, plus any CI-only check the repo documents. Paste failures as they are.

**Done when** all of it passes, or each remaining failure is shown to predate the branch.

### 7. Report

The commits stay on the local branch. Report to the human: lead with the **decisions**, ordered by impact, each with its context, the options, what each one costs, and your recommendation. Execute a decision only on the human's command, as a further round of steps 5 to 7. After the decisions: the commits made (one line each, written with the `pr-writing` skill's change summary), the out-of-scope findings, the refuted claims worth knowing, and the residual risk.

**Done when** every verdict appears in the report and every commit is listed once.

## Lenses

### Correctness

Bugs in the diff and in its interaction with the consumers: lifecycle and ordering, error paths, concurrency, resource cleanup, security of untrusted input. The branch's current behaviour is the intended one unless it is a defect.

### Type safety

Read `~/.agents/skills/typescript-best-practices/SKILL.md` and its `references/patterns.md`, then `~/.agents/skills/principle-type-system-discipline/SKILL.md` and `~/.agents/skills/principle-boundary-discipline/SKILL.md`. Apply them across package lines too: an RPC or IPC call is typed end to end from one shared definition, with no cast or `unknown` where the two sides meet.

### Wire shapes

Everything that crosses a process, the network, or storage: RPC payloads, events, persisted rows, IPC.

- One field per fact. A value derivable from other fields is derived by the reader, not sent.
- Variants are a discriminated union, not a bag of optional fields.
- A field optional or duplicated only for an older peer exists only once a contract has shipped. Check the tags and releases before keeping one.
- Each shape has one schema, at the boundary, and both sides derive their type from it.

### Structure

The indicators, each with the change that usually removes it:

- **implicit coupling**: two units agree on something no type or import states (a string key, an ordering, an env var); make the agreement a shared definition.
- **layer-first folders**: code grouped by kind (`utils/`, `types/`, `hooks/`) instead of by feature; move it next to its only consumer.
- **duplication**: one meaning in two places; keep one owner. Similar code with different owners, lifecycles or failure isolation stays separate.
- **representable illegal states**: types that admit combinations the domain forbids; reshape them so the illegal value cannot be built.
- **god files**: one file owning several responsibilities; split by responsibility, not by size.
- **shotgun surgery**: one change of meaning forces edits in many places; give the meaning one registry or definition the places derive from.
- **layering violations**: an inner layer importing an outer one, or a package reaching around another's public surface; restore the direction the repo documents.
- **pass-through wrappers**: a function or module that only forwards; inline it after checking every call site.
- **errors / validation not at the boundary**: parsing or defensive checks deep inside, or raw external data travelling inward; parse once at the boundary into a typed value and trust it inside.

When a lesson recurs, prefer a lint rule or a type over a comment (`~/.agents/skills/principle-encode-lessons-in-structure/SKILL.md`).
