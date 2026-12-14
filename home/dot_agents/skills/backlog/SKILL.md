---
name: backlog
description: Park work for a future implementation in the project's backlog in the agent notes folder of the vault, which takes precedence over memory for that. Use when the user wants work stored or remembered for later, asks what is parked or planned, or wants a parked item refined, turned into a Jira ticket or handoff, started or closed.
---

# Backlog

The backlog holds parked work: changes to make later, each written so an agent can implement it
cold. Memory holds facts about the user and the project. When something is both, park it here
and give memory only the pointer described in [Recall](#recall).

## Location

Park items in the project's folder in the vault: `<vault>/<folder>/Projects/<owner>/<repo>/backlog/`.
Read `vault` and `folder` from `~/.config/agent-vault.json`, a small JSON file each machine holds,
so the same item resolves on any machine:

```json
{ "vault": "/path/to/the/vault", "folder": "🤖 Agents" }
```

`<owner>/<repo>` is the repo's origin remote: the remote `https://github.com/acme/app` gives
`acme/app`. With no remote, use the project folder name. An item never holds an absolute path to
the vault or to a checkout, because those differ between machines. The backlog stays out of the
repo and out of temp directories.

```text
backlog/
├── index.md                the index
├── <slug>.md               one item each
└── <slug>/                 optional artifacts for the item (probes, patches, images)
```

## Format

Every note follows the `agent-notes` skill: the same frontmatter fields, the same status values and
the same section order. Load it before writing an item. Each item below uses
the `backlog-item` type, and the index uses `backlog-index`.

## Parking an item

1. **Read the anchors now.** Open the file paths, symbols, branches, commits and PRs the item
   touches, rather than recalling them. A future agent acts on these, so they have to be current.
2. **Check the index** for an item covering the same work, and refine that one. Separate pieces
   of work get one item each, linked through `related`.
3. **Write `<slug>.md`** from [the item template](#item-template). The slug is short kebab-case
   naming the change, such as `widget-data-brand` rather than `level-3`.
4. **Add or update the index entry.** It has a linked title and at most two lines, as in
   [the index format](#index-format).
5. **First item in this project?** Create `index.md` and add the pointer line to the project's
   `MEMORY.md`, as described in [Recall](#recall).
6. **Move deferred-work memories.** A memory entry that is really parked work, such as a
   deferred task or a future idea, belongs here. Offer to migrate it, then delete the memory
   file and its index line.

**Done when** an agent with only the item file and the repo could implement it. Every claim
points to a path, symbol, commit or PR. The text never refers to the conversation ("as
discussed", "earlier", "the user said"). Every undecided choice sits under Open questions
instead of being guessed. Re-read the file as that agent before reporting the item parked.

## Item template

```markdown
---
type: backlog-item
title: <imperative title>
project: <owner/repo>
status: parked            # parked | in-progress | done | dropped
created: YYYY-MM-DD
updated: YYYY-MM-DD
area: <package, module or subsystem>
related: [<other item slugs, PR links, branches, tickets>]
---

# <title>

## What
The change in a few sentences: what will exist afterwards that does not exist now.

## Why
The problem or risk it removes, with the evidence, such as a bug, a divergence or a failing
case. Keep verified facts apart from inferences.

## How
Describe the design with the steps in order, code snippets of the intended shape, and a mermaid
or ASCII diagram when a flow or boundary is involved. Name the files to touch. Name any work
already done, such as a local branch holding a prototype, and its state.

## Acceptance criteria
Checkable statements about behaviour, tests, types and docs that must hold when the work is done.

## Constraints
Rules the implementation must respect, such as API or type shapes that must not change, repo
conventions, and stacking or release rules.

## Open questions
Decisions not yet made, each with who decides and what depends on it.

## Context
Anchors: `path:line`, commit SHAs, PRs, branches, external repos, related tickets.
```

Every section stays in the note. Write `None.` under one with nothing to say.
Bulky material such as a probe, a patch, a screenshot or an exported diagram goes in `<slug>/`,
and the item links to it.

## Index format

```markdown
---
type: backlog-index
title: Backlog
project: <owner/repo>
status: active
created: YYYY-MM-DD
updated: YYYY-MM-DD
---

# Backlog

- **[<title>](<slug>.md)** · `parked`
  <What and why in at most two lines.>
```

List `in-progress` entries first, then `parked`, each group ordered by impact. A closed item
keeps its entry, marked `done` or `dropped`, until the user asks to prune.

## Recall

Nothing loads `index.md` automatically. The project's `MEMORY.md` carries one line that names the
project by its key rather than by a path, so it works on every machine:

```markdown
- Backlog: parked future work at <folder>/Projects/<owner>/<repo>/backlog/index.md in the vault named by ~/.config/agent-vault.json. Read it when asked what's planned or before starting work in an area it covers.
```

Read `index.md` when the user asks what is parked or planned, when work starts in an area an
entry covers, or when the current discussion may already have an item. Before acting on an item,
read the item itself. It describes the repo as it was when parked, so check its anchors and
update the item where they have moved.

## Using an item

- **Jira ticket.** The title becomes the summary, and What, Why and How become the description.
  Each acceptance criterion maps to one on the ticket. Constraints, Open questions and Context go
  at the end of the description. Keep the code blocks and diagrams, and attach the `<slug>/`
  artifacts.
- **Handoff.** Give the item together with the current state of its anchors, such as branches
  rebased or PRs merged since it was parked, addressed to the agent that will implement it.
- **Starting and closing.** On start, set `status: in-progress` and `updated`. On completion, set
  `done`, record the PR or commit under Context, and update the index entry.
