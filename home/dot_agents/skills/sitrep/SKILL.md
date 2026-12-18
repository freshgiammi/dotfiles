---
name: sitrep
description: "Sitrep: the end-of-turn report as a visual document. A bold verdict, a status list whose states carry icons, five bullets at most, decisions made for the user, and numbered questions. Use only when the user types /sitrep or asks for a sitrep or the pretty end of turn. Ordinary replies stay plain."
---

# Sitrep

A sitrep closes a turn that built, changed or reviewed something. The first screen gives the answer, and the reader goes further only where they need to.

## Sections

Write these in order. Skip any section with nothing in it.

1. Title: `## Sitrep: <what changed, 3 to 6 words>`.
2. Verdict: one bold sentence with the state of the work and what is still open, such as **Built and documented. Two checks are still open.**
3. What changed: up to five bullets. Each opens with **Added**, **Fixed**, **Changed** or **Removed**, then says what it means for the user in plain words. One bullet per feature or fix. For a review, this section is Findings, most severe first.
4. Status: a `visualization.page` fence holding one `list` of checks. Each row has the check's name, a line of result under it, and a badge with its icon: `check` with the `success` tone for pass, `x` with `danger` for fail, `clock` with `muted` for not run. The heading carries the count. States are icons, so they live in the page and not in a markdown table.
5. A mermaid fence, only when a flow or an order shows more than a list does. It sits under What changed and holds about eight nodes at most.
6. Screenshots, for UI changes: a markdown image at its absolute path, one caption each.
7. Decided for you: a table of Decision and Why, one row for each call the user did not make.
8. Questions: numbered, one sentence each, the recommended answer first. Each names the thing it decides in plain words. Ask only what the user must decide.

Every check that did not run keeps its row, with its reason and the step that would run it.

## Writing

- Lead with results. The Status list carries the checks, so the bullets state what changed and do not narrate the steps.
- Use the words the user used. Spell out any shorthand they have not used.
- Prose stays plain: no em dashes, no filler, no clipped comma-chained fragments.
- Paths are absolute. Threads link as `[title](/t/<id>)`, pull requests as `[repo#number](/pull-requests/owner/repo/number)`.
- Each number comes from a run or read in this turn, with what it measured.
- The first screen, from the title through Status, fits without scrolling. The prose stays near 300 words.
- Longer detail goes to a file in the outputs folder, linked in one line.

## Checks before sending

- The verdict names every row that did not pass.
- Each pass comes from a check run in this turn.
- Each question stands alone and is one the user must decide.
- The Status fence went through `page_check`, and its picture was read.

## Examples

`examples/release-action.md` (a build), `examples/subthread-pr.md` (a review) and `examples/overnight-plan.md` (a plan) sit in this skill's `examples` folder. Match their shape, not their wording.
