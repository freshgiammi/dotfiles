---
name: land
description: Land a change on main through a PR. It rebases, commits by concern, opens or updates the PR, waits for CI by event stream and fixes failures, then squash-merges and closes what the merge finishes. Use when asked to merge, land, ship or "squash if CI green" a branch or PR, alone or as a list or stack.
---

# Land

Invoke as `/land [pr-or-branch ...] [--review N] [--local-ci]`, or reach it through the asks it covers: "open a PR, squash if CI green", "merge 341 and 342, then rebase 299", "review and squash merge". With no target it lands the current branch. A list lands in the order given, and each PR finishes step 6 before the next one starts.

The run is done when every target is merged, everything the merge finishes is closed, and each dependent PR sits rebased on the new main.

| Flag | Meaning |
| --- | --- |
| `--review N` | Run up to N review rounds before the merge (step 4). The ask "do a review and squash" means `--review 1`. |
| `--local-ci` | CI is broken, as I said. Run the repo's full suite locally in place of CI (step 5). |

## 1. Pin the target

For each target, read the real state before touching anything:

```bash
gh pr view <pr-or-branch> --json number,state,baseRefName,headRefName,isCrossRepository,mergeStateStatus,url
git status --short; git log --oneline -1
```

A merged or closed PR gets a fresh branch from main, never a reopen. In a fork, every `gh` write names `--repo` matching `origin`. Work in the checkout where the branch already lives, and create a worktree only when the branch isn't checked out anywhere. Note the tip SHA in the ledger before any rebase.

Read the repo's conventions from `git log -20 --format=%s`, the PR template and the contributing docs: the commit style, whether titles carry a ticket key, and the merge method the repo allows (`gh repo view --json squashMergeAllowed,mergeCommitAllowed,rebaseMergeAllowed`). Squash is the default when the repo allows it and I didn't name another method.

**Done when** each target has its PR (or "none yet"), base, head SHA and merge method in the ledger.

## 2. Commit and rebase

Commit the uncommitted work that belongs to the ask, one commit per concern, with setup, formatting and mechanical changes in commits of their own. Then `git fetch origin` and rebase onto the base. Resolve conflicts in favour of what main now holds plus this branch's intent, and run the repo's own checks on what the branch touches: typecheck, lint, and the tests of the touched packages.

**Done when** the branch sits on the current base and the local checks pass.

## 3. Push and open or update the PR

Push, with `--force-with-lease` only after rebasing a branch that this run owns. Write or refresh the title and body with the `pr-writing` skill so they describe what the branch holds now. UI changes carry before and after shots from mock or demo data. A new PR whose work has a ticket moves the ticket to review.

**Done when** the PR's title, body and head match the branch.

## 4. Review rounds (with `--review N`)

Each round runs the `code-quality-gate` skill on the branch, which verifies every finding against the code and fixes the confirmed ones at their owner, including every sibling, as local commits. Push them and start the next round. Stop after N rounds or when a round confirms nothing. A decision the gate brings back holds the merge until I answer it. Unresolved review threads from people are handled the way the global AGENTS.md defines "address the feedback", with replies written by `pr-writing`, not in this loop.

**Done when** the last round confirmed nothing, or N rounds ran and their findings are fixed or listed as open.

## 5. Wait for CI and fix it

Wait by event stream, never by polling. Start the watcher in the background, read the checks once when it attaches, then read them again after every event:

```bash
gh event listen --resource <pr-url> --event com.github.pull_request.check_suite.status.changed.v1 --follow --timeout 60m
gh pr checks <pr>
```

On a red check, read its log (`gh run view <run-id> --log-failed`), fix the cause at its owner, commit, push, and keep listening. A flake is retried once with `gh run rerun <run-id> --failed`, and a second failure counts as real.

With `--local-ci`, run the repo's full suite locally in place of the wait. If branch protection still blocks the merge, stop and ask, since forcing past it is my call.

**Done when** every required check is green, or the local suite passed under `--local-ci`.

## 6. Merge and close what it finishes

```bash
gh pr merge <pr> --squash --delete-branch --subject "<title per repo convention>"
gh pr view <pr> --json state,mergeCommit
```

Then close everything the merge finishes:

- The ticket moves to done.
- The local branch is deleted, and the worktree too when this run created it or it is clean.
- The user's checkout of main is fast-forwarded when it is clean.

Each PR that was based on the merged branch is rebased onto main and retargeted to it. After a squash, rebase only that PR's own commits onto main, so the merged commits drop out:

```bash
git rebase --onto origin/main <merged-head-sha> <dependent-branch>
git push --force-with-lease
gh pr edit <dependent-pr> --base main
```

**Done when** the PR reads `MERGED`, the ticket, branch and worktree are closed, and every dependent PR is on main.

## 7. Report

Use the turn-end report from the global AGENTS.md: each PR merged with its link, the CI failures fixed and their causes, anything left open, and the dependent PRs now waiting.
