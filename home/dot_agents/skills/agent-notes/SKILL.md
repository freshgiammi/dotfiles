---
name: agent-notes
description: The schema for every note agents keep in the agent notes folder of the vault (ledgers, handoffs, backlog items and references), and the backlog where work is parked for a future implementation, which takes precedence over memory for that. Load before writing or editing any ledger, handoff or backlog note, so every machine produces the same format, and whenever the user wants work stored or remembered for later, asks what is parked or planned, or wants a parked item refined, turned into a Jira ticket or handoff, started or closed.
---

# Agent notes

Agents keep their notes in one folder of the vault. This skill is the schema for those notes. It
travels with the global skills, so every machine follows the same format whether or not the vault
is synced there.

## Where the notes go

Read `~/.config/agent-vault.json`, a small JSON file each machine holds:

```json
{ "vault": "/path/to/the/vault", "folder": "🤖 Agents" }
```

The notes live in `<vault>/<folder>/`. Paths in a note are relative to that folder, and a note never
holds an absolute path to the vault or to a checkout.

Note paths:

- `Projects/<owner>/<repo>/ledger.md`: the live ledger. Only the `ledger` command writes it.
- `Projects/<owner>/<repo>/ledger-archive/YYYY-MM.md`: closed decisions, facts and questions, filed by the month they closed.
- `Projects/<owner>/<repo>/backlog/index.md` and `Projects/<owner>/<repo>/backlog/<slug>.md`
- `Handoffs/<date>-<project-slug>-<topic>.md`

`<owner>/<repo>` is the repo's origin remote: the remote `https://github.com/acme/app` gives
`acme/app`. With no remote, use the project folder name. Use
`all` as the project for shared notes.

Parking work, reading what is parked, or refining, handing off, starting or closing a parked item
follows [backlog.md](backlog.md); read it before touching any backlog note.

If the vault is not reachable on this machine, write the note to the scratch folder with the same
path and the same format, and say so in your report.

## Frontmatter

Every note starts with these fields, in this order:

- `type`: `ledger`, `handoff`, `backlog-item`, `backlog-index` or `reference`.
- `title`: the note's title in sentence case.
- `project`: the repo key `owner/repo`, or the project folder name, or `all`.
- `status`: one value from the list for the note's type, below.
- `created` and `updated`: dates as `YYYY-MM-DD`.

Then the fields that belong to the type:

- `ledger`: `floor`, the highest ID used for each kind, as `{A: 0, D: 0, F: 0, Q: 0}`. The command writes it.
- `handoff`: `from`, the ledger or note it came from, as a relative link.
- `backlog-item`: `area` and `related`.
- `backlog-index` and `reference`: none.

Status values:

- `ledger`: `active`, `closed`.
- `handoff`: `open`, `picked-up`, `done`.
- `backlog-item`: `parked`, `in-progress`.
- `backlog-index`: `active`.
- `reference`: `current`, `superseded`.

## Body

Sections are always present, in the order given. Write `None.` under a section with nothing to say.

- `ledger`: `## Asks`, `## Decisions`, `## Facts`, `## Open questions`.
- `handoff`: `## Goal`, `## Where it stands`, `## Open items`, `## Next steps`, `## Suggested skills`.
- `backlog-item`: `## What`, `## Why`, `## How`, `## Acceptance criteria`, `## Constraints`, `## Open questions`, `## Context`.
- `backlog-index`: one entry per item, as [backlog.md](backlog.md#index-format) describes.
- `reference`: `## Summary` first, then what the note needs.

## Ledger entries

The ledger holds only what a later session needs and cannot look up: open asks, choices that still
bind, gotchas and unanswered questions. Git and GitHub already hold merges, commits, versions and
who is waiting on CI, so those stay out.

- **One entry per choice.** Before `ledger add`, run `ledger find` on the subject. When a new round
  changes a choice, add the new decision and close the old one by it in the same step, folding in
  whatever still holds and any "rejected, not to be reused".
- **Close at the end.** Before reporting, close every ask you finished and every fact your work made
  stale. A closed ask is deleted: what it settled for good is a decision of its own.
- **Stay under the budget.** When `ledger wake` warns about size, merge entries that say one thing
  until the warning is gone.

A ledger is written only with the `ledger` command. It locks the file, places each line under the
heading for its kind, and refuses anything that breaks the format. Read it with `ledger wake`, which
prints the live file, and search it with `ledger find <regex>` (add `--all` for the archive) or
`ledger show <ID>`.

Each entry is one line: the id in bold, the date, the status, then the text.

```markdown
- **D3** · 2026-12-05 · active. Local branches only, one commit per concern, nothing pushed.
```

Ids have one letter per kind: `A` for asks, `D` for decisions, `F` for facts, `Q` for open questions.
The command gives the next number above the floor and above every id in the live file and the
archive, so a number is never reused.

The text is one sentence, at most 200 bytes, on one line. Evidence such as commit SHAs and test counts
goes in the pull request or commit, not in the entry.

Status values by kind:

- Asks: `open`, `standing`, `waiting`, `deferred`; closing deletes the line.
- Decisions: live `active`; archived `reversed by <ID>`.
- Facts: live `current`; archived `stale`.
- Open questions: live `open`; archived `answered by <ID>`.

Commands:

```sh
ledger add decision "Proposal files go in the thread's outputs folder."   # prints the new ID
ledger status A483 standing           # change a live status; the line stays in ledger.md
ledger close Q114 --by D729           # a question answered by a decision; moves to the archive
ledger close A480                     # an ask done or dropped; deletes the line
ledger find "outputs folder" --all    # search the live file and the archive
ledger show D729                      # one entry and the entry it links to
ledger check                          # grammar, IDs, statuses, lengths, links, size
```

## Links

Link with plain relative paths, such as `../Projects/<owner>/<repo>/ledger.md`. Do not use
`[[wikilinks]]`, since other agents can't follow them.
