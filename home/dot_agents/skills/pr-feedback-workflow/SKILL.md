---
name: pr-feedback-workflow
description: Address PR review feedback end-to-end in an isolated worktree. Pull the review comments, classify and implement them, push, and reply to every reviewer. Use when asked to address PR feedback, respond to review comments, or work a PR's comments without disturbing the current branch.
allowed-tools: Bash, Read, Edit, Write, Grep, Glob, AskUserQuestion
---

# PR feedback workflow

Invoke as `/pr-feedback <pr-number-or-url>` or naturally, for example "handle
the feedback on PR 482."

The workflow is done when every unresolved thread on the PR has either a pushed
fix or a reply saying why not, and the worktree is gone.

## Step 1. Reach the PR's worktree

Work on the PR branch through a git worktree, so the user's own checkout and
branch stay as they left them. A PR has exactly one worktree, found by its
`pr-<PR>` branch from any directory in the repo, so look it up before creating
anything.

```bash
ORIG=$(git worktree list --porcelain | awk 'NR==1{print substr($0,10)}')   # main checkout; Step 8 returns here
git worktree prune     # forget worktrees whose tmp dir was cleared
WT=$(git worktree list --porcelain | awk '/^worktree /{p=substr($0,10)} $1=="branch" && $2=="refs/heads/pr-<PR>"{print p}')
```

**`$WT` is set:** reuse it. `cd "$WT"` and `git pull --ff-only`. Ask the user
first when it holds uncommitted changes, and when the pull refuses because the
branch was force-pushed, check for unpushed commits as in Step 8 before
resetting to `origin/<head-ref>`.

**`$WT` is empty:** create it under `/tmp`, which the OS clears on reboot, so
worktrees never pile up next to the repo.

```bash
gh pr view <PR> --json headRefName -q '.headRefName'
git fetch origin <head-ref>
WT=/tmp/pr-worktrees/$(gh repo view --json name -q .name)-pr-<PR>
mkdir -p "$(dirname "$WT")"
git worktree add --track -B pr-<PR> "$WT" origin/<head-ref>
cd "$WT"
```

The `pr-<PR>` branch belongs to this workflow, so `-B` can reset it on a re-run
and it never collides with a branch of the user's. Passing a bare
`origin/<head-ref>` instead would leave a detached HEAD, which Step 6 cannot
push from. The prune above clears the git entry a cleared `/tmp` leaves behind,
so a rebooted machine starts from the empty case.

## Step 2. Pull PR info and review comments

```bash
gh pr view <PR> --json title,body,number,url,reviews
gh api repos/{owner}/{repo}/pulls/<PR>/comments      # inline review comments
gh api repos/{owner}/{repo}/pulls/<PR>/reviews       # review-level verdicts
gh pr view <PR> --comments                           # top-level issue comments
```

Read every thread to its last message, including the ones opened early and
buried. Mark which threads are already resolved, so they stay settled, and
group the rest by file or topic.

This step ends with a list holding every unresolved thread on the PR, each with
its comment id.

## Step 3. Classify each item

Classify every thread on that list as one of two kinds.

**Trivial.** Typos, renames, formatting, comment wording, import order,
test-only tweaks, and nits the reviewer spelled out exactly.

**Non-trivial.** Anything touching control flow, function signatures, business
logic, error handling, data flow, or public API, and anything where
implementing the reviewer's intent takes a judgment call.

An unclear item is non-trivial. An unnecessary check-in costs far less than
shipping an unreviewed logic change.

When a bot reviewer such as GitHub Copilot has commented, read
[`references/bot-reviewers.md`](references/bot-reviewers.md) before acting on
its comments or requesting another review.

Then draft the plan: per thread, what you will change and why.

## Step 4. Confirm before implementing

All items trivial and small: implement now. Any item non-trivial: get a
go-ahead first, through `AskUserQuestion` or chat, summarizing per thread what
the reviewer asked and what you intend to do. Say so and ask when a request is
ambiguous or collides with another comment.

A comment from the user in a thread is an instruction rather than feedback. It
settles what happens on that thread, outranking the reviewer's own request, and
it is the go-ahead this step would otherwise stop to ask for.

## Step 5. Implement

Change what the confirmed plan says, and keep the diff inside what the review
asked for; unrelated cleanup waits for the user to ask. Run the project's test
and lint commands before committing. CLAUDE.md, package.json, or the Makefile
names them.

## Step 6. Commit and push

Write the commit message per `pr-writing`'s commit-message form: an imperative
subject describing the actual code change (mechanism, not "address review
feedback on PR #N"). The PR number and which reviewer asked belong in Step
7's reply, not the commit subject.

```bash
git add -A
git commit -m "<subject from pr-writing>"
git push origin HEAD:<head-ref>
```

Use one commit per logical fix where practical, or one clean commit when the
changes are small and related. Mirror the user's usual commit style when recent
history shows it.

An instruction to hold off on committing or pushing holds off Step 7 too. A
reply is public and effectively irreversible, since it tells reviewers the
problem is fixed, so it carries the same risk as the push. Implement, show the
diff, and get a go-ahead covering both.

## Step 7. Reply to reviewers

Reply on each thread, so reviewers learn what happened without re-reading the
diff.

`unslop` has `disable-model-invocation: true`, so this workflow can never call
it. Only the user can, by typing `/unslop`. Write each reply's body plain
from the start: no em dashes, no filler, no AI vocabulary. `pr-writing` has
the full list. Don't draft loosely and expect a pass to catch it.

Every comment this step posts opens with the identity note and ends with the
hidden token on its own final line: the note tells readers an agent wrote it,
and the token is how a later pass tells your own replies from a comment the
user typed. Build both once and wrap each body.

```bash
HEAD_NOTE=$'> [!NOTE]\n> 🤖 <model_name> via <agent_harness>, under guidance from the user.\n\n'
TAIL_TOKEN=$'\n\n<!-- claude:agent-reply -->'

gh api repos/{owner}/{repo}/pulls/<PR>/comments/<comment_id>/replies \
  -f body="${HEAD_NOTE}Fixed in <commit-sha>: <one-line description>${TAIL_TOKEN}"
```

Threads you left alone, whether you disagreed, judged them out of scope, or need
more information, get a reply saying which and why.

Where no per-thread reply path exists, post one summary comment mapping each
reviewer point to what was done, written plain per the note above.

```bash
gh pr comment <PR> --body "${HEAD_NOTE}Addressed feedback: ...${TAIL_TOKEN}"
```

Resolve each thread whose fix is pushed, so the next reader sees only what is
still open. Leave a thread open when the reply asks the reviewer something or
declines their request: resolving it there ends a conversation that is still
live.

```bash
gh api graphql -f query='mutation($id:ID!){resolveReviewThread(input:{threadId:$id}){thread{isResolved}}}' -f id=<threadId>
```

This step ends when every thread on Step 2's list has a reply, and every thread
with a pushed fix is resolved.

## Step 8. Clean up

Confirm the worktree holds nothing unpushed before removing it. Removal resets
the `pr-<PR>` branch, which leaves any commit that never reached the remote on
no branch at all, recoverable only through the reflog.

```bash
git fetch -q origin <head-ref>
git log --oneline origin/<head-ref>..HEAD   # must print nothing
```

When that prints a commit, or `git worktree remove` reports uncommitted
changes, stop and tell the user, keeping the worktree and its work where it is.
This is the normal end state for a run held back from pushing.

With nothing unpushed, remove the worktree and sync the user's own checkout.

```bash
cd "$ORIG"                           # main checkout, set in Step 1
git worktree remove "$WT"
git pull                             # sync the original branch/worktree
```

## Reaching the PR branch

Reach the PR branch only by `cd`-ing into the worktree from Step 1, and push
only from there. This holds for every step, including ones that look like they
need a checkout: `git checkout`, `git switch`, and `gh pr checkout` move the
current checkout's HEAD and would disturb whatever the user is working on.
