---
name: explain-change
description: "Explain a change (a branch, a PR, a diff, a feature just built) to an engineer who has never seen the codebase, with diagrams and code. Use when asked to explain, recap, walk through or present a change, before opening a PR, or when turning that explanation into docs."
---

# Explain a change

The reader is a capable engineer who knows nothing of this codebase and wants the mechanism, not a tour. Write as a teammate across a desk: plain words, present tense, each sentence a fact they could check. The explanation is _grounded_: every name, path, number and rule in it comes from the diff or a real run, never from memory of what the change was meant to do.

## Short recap

When the user asks for a recap, a short version or an eli5, run steps 1 and 2, then write only the problem in one sentence and the parts as a numbered list, each one plain sentence on what it changes for the user. Add one diagram only when the change is a flow, and one snippet only when it adds an API the user will call. Skip the sections of step 3.

## 1. Gather

Read in this order, since each layer explains the next:

1. The size and shape: base, commits, `git diff --stat`, and untracked files.
2. The docs the change touched: they state the design in words.
3. The contracts: schemas, wire shapes, public types, manifests.
4. The entry points: where the new behaviour starts, and the one or two functions that carry it.

**Done when** you can name each part of the change with the file that owns it, and say what was impossible before it.

## 2. Cut it into parts

Group the diff by concern, not by file or by commit. Order the parts as the data flows: contract, then producer, then consumer, then extras. Small fixes that rode along go together in one closing list.

**Done when** each part has one sentence saying what it adds.

## 3. Write

Follow this shape, and leave out a section the change does not have:

- **The problem**: what the reader could not do before, in two or three sentences. Then the change as a numbered list, one bold name and one sentence per part.
- **The big picture**: one mermaid `flowchart` with a subgraph per process or trust boundary, before any detail.
- **One section per part**, numbered, in the order from step 2. Each opens with the mechanism in two or three sentences. Then it shows the smallest real code: the schema, the call site, or the API in use as a consumer would write it, with what comes back. Give a `sequenceDiagram` for any exchange between three or more parties, and a table for parallel facts such as messages, options or limits. Put **the invariant** in bold where a rule makes something impossible ("if two claim it, neither draws it"). Give the reason in one clause beside the choice it explains.
- **Safety as a picture**: when the change runs untrusted input, draw the nested boundaries as subgraphs and say what crosses each one.
- **Along for the ride**: the riders, one bullet each, with real numbers where you measured them.
- **Tests and verification**: what each test proves, and what was checked live.
- **Risk, and how to review it**: name one-way doors and the blast radius. For a large change, give a proposed split into reviewable pull requests, each with its conventional title, in merge order. End on the one decision you need from the reader, as a direct question.

Define each domain word at first use. Link every path from the repository root, and keep diagrams to the boxes the change touches.

**Done when** a reader could rebuild the design from the explanation alone and none of its claims is unchecked.

## 4. Check

Reread against the diff: every path exists, every name is spelled as the code spells it, every number came from a run or the source, and every diagram arrow is a real call or message. Fix what fails, then deliver it where asked: in chat by default, or as a file or a docs page.
