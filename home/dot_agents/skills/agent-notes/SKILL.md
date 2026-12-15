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

- `Projects/<owner>/<repo>/ledger.md`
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

- `ledger`: `origin`, the thread or session it came from, as text.
- `handoff`: `from`, the ledger or note it came from, as a relative link.
- `backlog-item`: `area` and `related`.
- `backlog-index` and `reference`: none.

Status values:

- `ledger`: `active`, `closed`.
- `handoff`: `open`, `picked-up`, `done`.
- `backlog-item`: `parked`, `in-progress`, `done`, `dropped`.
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

Each entry is one line: the id in bold, the date, the status, then the text.

```markdown
- **D3** · 2026-12-05 · reversed by A10. Local branches only, one commit per concern, nothing pushed.
```

Ids have one letter per section and a number that only grows: `A` for asks, `D` for decisions, `F`
for facts, `Q` for open questions. A number is never reused.

Status values per section:

- Asks: `open`, `standing`, `done`, `deferred`, `dropped`.
- Decisions: `active`, or `reversed by` the id that replaced it. The old line stays.
- Facts: `current`, or `stale`.
- Open questions: `open`, or `answered by` the id that answers it.

## Links

Link with plain relative paths, such as `../Projects/<owner>/<repo>/ledger.md`. Do not use
`[[wikilinks]]`, since other agents can't follow them.
