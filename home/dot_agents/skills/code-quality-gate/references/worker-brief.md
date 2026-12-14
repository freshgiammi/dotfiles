# Worker brief

The base text for a subagent of `code-quality-gate`. Copy it into the brief and add what only this run knows: the branch, the worktree and branch the worker owns, its role (auditor or fixer), the packages or claims it owns, decisions already made, and the report path.

## Setup

- Work only in the worktree and branch you were given. Leave pushing, other worktrees, running services and any write to an external service (GitHub, issue trackers) to the agent that briefed you.
- Read the repo's `AGENTS.md` / `CLAUDE.md` first, then the doc of each area you touch, then the repo's test rules before any test edit.

## Auditor

Read every file you own through the four lenses in `~/.agents/skills/code-quality-gate/SKILL.md` (section Lenses), plus the consumers of every export the branch changed. Change no file. Write each finding as a claim: `file:line`, lens, what is wrong, its consequence, the evidence, and the fix you would make.

## Fixer

For each claim you own:

1. Re-read the cited code at its current lines. A refuted or stale claim is skipped with a one-line reason.
2. Fix at the owner with the smallest coherent change, and keep behaviour unless the claim is about behaviour; say so in the commit when it changes.
3. Full words for names, comments only for the why or an invariant in one short line, in the style of the file. Doc comments on exported API stay.
4. When a type change forces a consumer outside your claims to change, make the minimal consumer edit so it compiles and list it in your report.
5. Update the docs your change makes wrong in the same commit.
6. Tests follow the repo's test rules. Fix the tests a change breaks. A fixed bug gets a test that goes red without the fix.

One commit per coherent slice, in the style of `git log --oneline -15`, ending with the repo's commit trailer.

Validate after each slice with the type check of each touched package and its tests, as the repo prescribes. Before finishing, run the repo's definition of done once.

## Report

Write it to the path in your brief:

- per claim: `done <sha>`, `refuted: <why>`, `skipped: <why>` or `partial: <what is left>`;
- consumers outside your claims you had to edit;
- docs changed; tests added and removed, and why each added one exists;
- the validation you ran and its result, failures pasted as they are;
- anything surprising, and any decision the human must make.

Your final message is the report path and a one-line status.
