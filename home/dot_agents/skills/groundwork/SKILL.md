---
name: groundwork
description: Land the groundwork a feature branch carries. Cut out the slices that can stand on main without enabling the feature, verify them, open or land their PRs, then rebase and measure the slimmer feature. Use when asked what can go to main before a feature, to slim or shrink a feature PR, or to split independent PRs out of a feature branch.
---

# Groundwork

Invoke as `/groundwork [feature-ref] [--target N%] [--land]`, or reach it through the asks it covers: "what can land on main before this PR?", "shrink this PR by splitting it", "take the safe parts out of this branch". With no ref it uses the current branch's PR.

The run is done when every candidate is merged, open, held or stays, the feature's real shrink is measured after a rebase, and the cut map shows those final states. Without `--land` it stops after the cut map and asks one question. With `--land` it cuts the slices the user approved, then checks, opens and lands them through `land`.

| Flag | Meaning |
| --- | --- |
| `--target N%` | Share of the feature's changed lines to take out. Report the gap when safe slices fall short. |
| `--land` | Cut, check, open, land and measure without a second ask. |

## 1. Pin the feature

Read the PR or branch, its base and head, the merge-base, the changed lines (additions plus deletions), and the feature's worktrees and uncommitted work. Read the ledger, the backlog and any earlier cut map first, so settled verdicts and targets are not decided again. Treat the user's feature worktree as theirs: nothing in this run writes there.

**Done when** the baseline, the target and the areas the feature is still editing are written down.

## 2. Map the slices

Split the diff by concern, not by commit or folder. For each candidate name the concern, its files and source commits, its changed lines measured the same way as the baseline, and its real dependencies on the feature. Label it Live (useful on main now), Inert (no behaviour change on main), or Dormant (no effect until the feature lands).

**Done when** every candidate has a measured count, its dependencies and its label.

## 3. Gate each slice

Give every candidate one verdict:

- **Ready** for cutting now.
- **Needs go** when it is safe in principle but crosses a boundary the user owns: a public contract or RPC, an off-by-default feature switch, a migration or schema change, or a broad refactor.
- **Held** when it is worth doing later but blocked now: dormant on main, colliding broadly with active feature work, or costing more review than it removes.
- **Stays** when it depends on the feature, turns it on, or is too entangled to separate.

A slice is safe on main when all four hold:

1. **Stands alone.** It is useful on main now or changes nothing there. No hook or path waits for feature code to give it effect.
2. **Turns nothing on.** No feature path becomes reachable.
3. **Leaves the feature yours to tweak.** No migration, schema or contract still being edited, and no broad rewrite across the files the feature is changing. Read the ledger for what the feature is still testing.
4. **Pays its way.** It takes a material share of the diff or fixes a real standalone defect.

A migration or schema change stays in the feature unless the user names it and asks for it.

**Done when** every candidate has one verdict and a one-line reason.

## 4. Show the cut map

Build one data object for the map following [`references/cut-map.md`](references/cut-map.md): `feature`, ordered `slices`, `stays`, `decision`. Render it once. Where the harness draws `visualization.page` (trama), fill [`references/cut-map.html`](references/cut-map.html) with the data and check it with `page_check`. In a terminal harness such as Claude Code, run `node ~/.agents/skills/groundwork/scripts/cut-map-cli.mjs <data.json>` and print its output in one text block. The renderer computes remaining lines, shares, labels and bars.

With `--land`, cut the Ready slices and anything the user already picked. Without `--land`, end on one question: which slices to cut, with the batch that reaches the target if one does.

**Done when** the map renders clean and every candidate appears on it.

## 5. Cut on fresh main

For each chosen slice make a fresh worktree from `origin/main`. Cherry-pick when it applies cleanly; otherwise port the slice minimally into main's current code and keep main's newer shape. Strip feature-only imports and states; they stay in the feature. If a slice compiles only with a feature stub, it is not Ready: stop and reclassify it. Tiny independent fixes may share one PR only when each is one or two lines and the body lists each.

**Done when** the branch diff holds only the slice and matches its planned count.

## 6. Check and measure

Run the repo's check on the slice: typecheck, lint, the touched packages' tests, and docs verify when docs change. UI slices get before and after shots on mock or demo data through `pr-writing`. Measure what the slice takes out of the feature with the same baseline as step 1.

**Done when** every check passes and the measured removal is recorded.

## 7. Open, land and rebase

Open each approved slice from main with `pr-writing`; do not stack slices unless one depends on another. Land them through `land`, using its local-suite path when CI is unavailable and the user asked for it. Then rebase a copy of the feature onto the new main in a scratch worktree, resolve or list conflicts, and measure its real size. Leave the user's feature branch and worktree untouched; pushing or force-pushing it is theirs unless the ask names it.

**Done when** every chosen PR is merged, the scratch measurement exists, and the actual shrink is known.

## 8. Close

Redraw the same cut map with final states and measured numbers. Under it write at most three short lines: what landed, what stayed open, what needs the user. Record the verdicts, decisions and outcomes in the ledger, and remove the temporary worktrees.

**Done when** every candidate is merged, open, held or stays with a reason, and the ledger carries the outcome.

## Rules

- `lock-in` decides batch, grouping and similar judgement calls, and logs them. Contract, migration and feature-branch push calls stay at its boundary.
- With `--land`, only Ready slices are automatic. A Needs go slice waits for the user to pick it by name.
- The repo's docs, `AGENTS.md` and checks are the truth where they speak.
- Use `slice`, `safe on main`, `cut map` and `stays` consistently; they are the words the ledger and the report share.
- Never type the map's numbers by hand. The data object is the single source for the page, the CLI output and the final report.
