---
name: distill-agents-md
description: Re-distill an AGENTS.md (global, or the current project's) from the user's prompts and feedback memories, revalidate it, and install it on approval with CLAUDE.md symlinked to it.
disable-model-invocation: true
---

# Distill AGENTS.md

An AGENTS.md is a distillation of how the user corrects agents. Every correction that recurs is a rule the file failed to carry, either because the rule is missing or because its wording didn't change behaviour. This skill reads what the user typed since the last run, weighs it against the installed file, and proposes a revised file that passes the same checks every time. `AGENTS.md` holds the content and `CLAUDE.md` is a symlink to it, so every harness reads one file. Nothing is written to the target until the user approves.

Load `writing-for-agents` before drafting: the file is always-loaded agent context, and its rules on leading words, negation, no-ops and sprawl apply in full. Keep the copy plain: no em dashes, no filler, no clipped comma-chained fragments.

## Scope

The skill runs in one of two scopes, and the scope decides what counts as evidence and what belongs in the file:

| | Global | Project |
| --- | --- | --- |
| Invoked as | `/distill-agents-md` | `/distill-agents-md project [path]`, path defaulting to the current repo |
| Target | `~/.agents/AGENTS.md`, with `~/.claude/CLAUDE.md` linked to it | `<repo>/AGENTS.md`, with `<repo>/CLAUDE.md` linked to it as `CLAUDE.md -> AGENTS.md` |
| Evidence | every prompt and every project's feedback memories | prompts from sessions in that repo and its worktrees, and those sessions' memories |
| Belongs in the file | rules true in any repo | rules true in this repo that the global file doesn't already carry |
| Must not name | any repo, owner, tool or person | any other repo or owner; the project's own names are fine |

The collector resolves every path for the scope and prints it, so read paths from its summary rather than assuming them: `target`, `link`, `backup`, `findings` (evidence plus the run marker, kept in `~/.agents/distill/`, never in the repo, because it quotes the user verbatim), and `baseline` (the files the draft builds on).

## Phase 1: Collect

Make a fresh folder in the session's scratchpad (`$RUN` below) and run `python3 ~/.agents/skills/distill-agents-md/collect.py --out $RUN`, adding `--project <path>` in project scope. When the repo was renamed or re-created under a new name, pass each former name once with `--alias <name>` (look for a move or rename note in the project's memory, and ask when unsure): sessions from the old checkout are only found through it, and step 4 of Phase 6 records it in the findings so later runs reuse it. With no `--since` it reads the `distilled-through` marker in the scope's findings file and collects only newer prompts; `--since all` rereads everything. It writes `chunk<N>.txt` (about 275 KB each), `feedback.txt` and `projects.txt` (the names the file must not carry), then prints the JSON summary.

When the summary shows no new prompts, say so and skip to Phase 4: revalidating the installed file is still useful.

**Done when** the summary is printed and you know the prompt count, the date range and every path.

## Phase 2: Mine

Spawn one reader subagent per chunk, all in one message so they run in parallel, each with `reader-brief.md` from this folder and its chunk path filled in. In project scope, tell each reader that project facts are now in scope: conventions, commands and gotchas of this repo count as lessons. Use a model strong enough to read closely; reading quality decides the result. Read `feedback.txt` yourself while they run.

**Done when** every chunk has a report and `feedback.txt` has been read to the end.

## Phase 3: Weigh against the installed file

Merge the reports into one tally of lessons with summed counts, then put every lesson in exactly one class:

| Class | Signal | Action |
| --- | --- | --- |
| Held | The file has the rule and the period shows no correction of it | Keep as is |
| Failed | The file has the rule, yet the user corrected it again | Rewrite it stronger: a leading word, a concrete check, an example; never a duplicate line |
| Missing | Recurs (count of two or more, or one correction in caps or swearing) and no rule covers it | Add it to the section that owns it |
| Conflict | Two prompts, or a prompt and a memory, disagree | The newest instruction wins; list both with dates for the user |
| Other scope | Global scope: only true in one repo. Project scope: already in the global file, or true everywhere | Leave it out and name where it belongs instead |
| Better as docs or a check | A convention with its rationale, a procedure, or something a linter can catch | Global: leave it to the repo. Project: when the repo keeps conventions in `docs/` or procedures in skills, propose it there and keep AGENTS.md a pointer |
| No-op | The default agent already behaves that way | Leave it out |

Also list every feedback memory the new file now contradicts. Those memories belong to the user: propose an update or deletion, never make one.

**Done when** every lesson has a class and every Conflict names the side that won.

## Phase 4: Draft and revalidate

Build the draft from every file in `baseline`. When `AGENTS.md` and a separate real `CLAUDE.md` both exist, merge them into one. Edit a copy rather than rewriting, unless the user asks for a rewrite. Keep the playbook's layout: sections of real paragraphs, a table where items are parallel, a numbered list only for ordered steps or a template, and no bullet lists for prose. Order sections and rules by how often the user corrected them, and phrase each rule as the behaviour to perform, naming the forbidden one only as a hard guardrail. Write the draft to the host's outputs folder when it has one, otherwise to `$RUN/AGENTS.md`.

Then revalidate:

1. Run `python3 ~/.agents/skills/distill-agents-md/check.py <draft> --projects $RUN/projects.txt --baseline <target>`, adding `--root <repo>` in project scope so relative links are checked. It fails on em dashes, names from `projects.txt`, pointers that don't resolve, a bullet-heavy layout, and growth of more than 25% over the installed file. Fix and rerun until it prints `ok`.
2. Grep the draft for names the script can't know: tools, harnesses, model tiers, products and people from this run's quotes. Global scope allows none; project scope allows the repo's own.
3. Read the draft once as a fresh agent would: every rule traces to a lesson in the tally, no two rules say the same thing, nothing duplicates TASTE.md, the playbook or (in project scope) the global file, and no sentence is a no-op.
4. Check the copy against the plain-writing rules: no em dashes, no filler, no clipped comma-chained fragments.

**Done when** `check.py` prints `ok` and steps 2 to 4 found nothing left to fix.

## Phase 5: Report and stop

Write the tally to a file beside the draft, then reply with the turn-end report the global file specifies and stop. The file holds the draft's path; the tally's changes as Failed, Missing and removed rules with one quote each; the Conflicts with the side you chose; anything proposed for docs, skills or checks instead; the memories that now contradict the file; and the `check.py` output. Close with numbered questions: install, and each memory or docs change.

## Phase 6: Install on approval

1. Back up what is installed: copy each real file in `baseline` to `backup` (a second file gets `.CLAUDE.md.bak` in place of `.AGENTS.md.bak`), replacing older backups.
2. Copy the draft to `target`.
3. Link `link` to `target`, replacing a real file only after step 1 backed it up: `ln -sfn AGENTS.md <repo>/CLAUDE.md` in project scope (relative, so it survives clones), `ln -sfn ~/.agents/AGENTS.md ~/.claude/CLAUDE.md` globally.
4. Rewrite `findings`: first line `<!-- distilled-through: <last prompt timestamp from Phase 1> -->`, second line `<!-- aliases: <the summary's aliases, space-separated> -->` when there are any, then the tally as tables (rule, count, one quote), the Conflicts and how they were settled, and what was removed and why.
5. Run `check.py` on the installed `target` against the backup and report the result. In project scope the change stays uncommitted; commit only when asked.

## Invocation variants

| Invocation | Behaviour |
| --- | --- |
| `/distill-agents-md` | Global scope, prompts since the last run, stop at the report |
| `/distill-agents-md project [path]` | Project scope for the repo at `path`, or the current one |
| `... all` | Every prompt on record (`--since all`) |
| `... check` | Phase 4's revalidation of the installed file only, no new evidence, no draft unless something fails |
| `install` | Phase 6 for the draft from the last report |
