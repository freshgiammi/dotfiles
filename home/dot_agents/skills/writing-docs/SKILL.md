---
name: writing-docs
description: "Write documentation for human readers: a docs-site page (tutorial, guide, reference, concept), a README, or a restructured docs section. Load before writing, editing, splitting or reviewing any of them. Agent-facing docs (skills, AGENTS.md) belong to writing-for-agents; PR prose to pr-writing."
---

# Writing docs

A docs page answers one reader's question, so they can act on it and close the tab. Everything below serves that goal.

A repo's own docs conventions (a style guide, a docs `AGENTS.md`, the vocabulary of existing pages, its callout and image syntax) override this skill. Read them and two neighbouring pages before the first edit, and match them.

## 1. Name the reader and the question

Write down, for yourself, who lands on this page and what they are trying to do: "a new user who just installed it and wants a first result", "an operator who needs every setting's default". If you cannot name one reader and one question, the page is two pages.

## 2. Pick one page type

There are four kinds of documentation, and each page is exactly one of them. The failure is **collapse**: a tutorial that stops to explain internals, a reference that turns into a walkthrough, a how-to that teaches basics. Mixed pages serve no reader well. When a page starts drifting into a second type, move that material to a page of that type and link to it.

| Type        | Reader is…  | Answers                         | Shape                         |
| ----------- | ----------- | ------------------------------- | ----------------------------- |
| Tutorial    | learning    | "Show me it working"            | one guided path, no branches  |
| How-to      | working     | "How do I do X?"                | ordered steps toward a goal   |
| Reference   | working     | "What exactly is X?"            | complete, consistent entries  |
| Explanation | studying    | "Why is it like this?"          | discussion, context, tradeoffs |

The anatomy and the rules for each type are in [`PAGE-TYPES.md`](PAGE-TYPES.md). Read the section for the type you are writing.

For a whole docs set, the common sections a tool's documentation needs map onto the types:

- **Overview / purpose**: the opening of the landing page and of each section. Never a page of its own.
- **Quick start**: a tutorial, covering the most common scenario end to end.
- **How-to**: one how-to page per task, covering the extra use cases and options.
- **Technical details** (what is inside, how it works): reference for the facts, explanation for the design.
- **Prerequisites / assumptions**: a short list where the reader first needs it, on the tutorial and on any how-to with its own requirements.
- **Troubleshooting / FAQ**: only real, observed problems, each written as symptom → cause → fix. A page of its own once there are more than a handful.
- **Further reading**: links to related pages and to the upstream docs of the dependencies the reader touches.

## 3. Scope: document your thing

Explain your tool or process and nothing else. A dependency's own docs (Git, AWS, GitLab CI, React) are the source of truth for that dependency. Restating them in your docs creates a copy that goes stale the day upstream changes, and that you now have to maintain. Link to the upstream page instead, and write down only what upstream cannot know: how your project uses the dependency, the setting you chose, the quirk you hit.

The same applies inside the project. Every fact has **one owning page**. Other pages link to it rather than restate it, so a change in behaviour is a one-page edit.

## 4. Structure

- **Small pages, linked.** One page covers one question, at a size read in one sitting. Split a page when it answers two questions or when readers would scroll past most of it to find their part. Link generously between pages.
- **Headings are the reader's index.** Sentence case. In a tutorial or how-to, each heading is the action the reader takes next ("Add a provider", "Review the change", "End it"). A how-to page title names the task, and a reference title names the thing ("Settings"). Use the site's generated table of contents; add one by hand only when the renderer has none and the page has more than four sections.
- **Steps are headings with a paragraph each.** Under each action heading, a short paragraph says what to do, what the reader will see, and what to watch for. The section reads as a walk through the product, not a checklist. A numbered list is only for a short run of clicks inside one action.
- **Tables for parallel facts.** Options, states and defaults read best as rows. A choice between options is a table with a "Use it for" column, so the reader can pick without reading the rest.
- **Collapse optional depth.** Long sample output, per-platform variants and FAQ answers can go in a collapsible block. Keep required steps, warnings and screenshots in view: a collapsed step gets skipped.
- **Callouts for hazards.** Reserve warning callouts for what loses data, money or time, or what cannot be undone. A page with a callout in every section has none.
- **Images show what words can't place.** A screenshot earns its place when the reader must find something on screen. Its alt text says what to notice, not what the image is. Crop to the relevant part, and keep shots current or delete them.

## 5. Prose

Write like a teammate sitting next to the reader and walking them through the product. The warmth comes from guiding them, not from adjectives, exclamation marks or selling.

- **Orient first.** Open with what the thing is, then where the page takes the reader. "A thread is one piece of work: a live agent, its transcript and the folder it works in." "This page walks from a fresh install to a reviewed change." A definition takes the house shape: the term, a colon, its parts.
- **Walk alongside.** Tell the reader what they will see after they act ("the thread opens on its transcript"), where to look ("its row in the sidebar shows a bell"), and what to do when it looks different. Connect sections with a sentence that says why this comes next, so the page reads as one walk.
- **Reassure where a reader would worry.** Say what is safe, what keeps running and what can be undone, at the moment the worry forms: "Closing the window stops nothing, so your agents keep working." "Its worktree stays on disk, so you can restore the thread later."
- **Say what doesn't happen for them.** Readers assume automation, so rule it out in a flat sentence where the assumption would form: "Nothing is approved for you." Spell out destructive outcomes exactly: what is removed, whether it can be undone, and the condition ("but only when git considers it merged").
- **Give the why in one clause, beside the choice it justifies**, joined by "so": "The default gives the agent its own git worktree, so threads never share uncommitted changes." Reasoning longer than a clause goes to an explanation page, linked from here.
- **One word per concept.** Use the glossary word every time and link it on first use in a page. A synonym reads as a second concept.
- **Name the actual thing.** UI labels exactly as they appear ("choose End thread"), settings as a path ("Settings › Composer › Start from the remote branch"), commands, keys, paths and shortcuts in code, with the other platform's variant the first time.
- **You, present tense, no "we".** Steps are imperatives inside the paragraph: "Press `⌘B` to open the inspector and pick Diff."
- **Links read as part of the sentence.** The link text is the target page's title, and the sentence says what the reader finds there: "[Reviewing changes](./review-changes.md) goes through the pane in full."
- **End on where next.** A short closing paragraph names the one or two pages the reader most likely needs now, each with a clause on what it covers, so nobody is left at a dead end.
- **No strings of short parallel phrases.** A sentence that stacks three or more short phrases with commas reads as generated: "How a thread lives, where it works, and how it ends." "Tokens, what agents can reach, and what stays on your machine." It names topics without saying anything about them. Say the one thing the reader gets instead ("A thread keeps its own worktree until you delete it."), give each item its own sentence with a verb, or make the items a real list or table when they are parallel facts. This holds hardest where the pattern is most tempting: page descriptions, section taglines, opening sentences and "Where next" lines. A description is one plain sentence that answers the page's question, never a list of its topics. Two items joined by "and" are fine, and so is a run of concrete names the sentence needs as data ("Claude Code, opencode and pi").
- **Short sentences, one idea each.** For sentence-level style, run the patterns in `~/.agents/skills/unslop/SKILL.md` over the draft.

Pages for developers explain the design in concepts: what each part owns, and why the parts talk the way they do. Leave file paths, line links, constant names and error identifiers to the code, where the reader can find them and where they cannot go stale. Name a component the way the team talks about it, so a search finds it.

## 6. Verify

Documentation is a claim about behaviour, and the code is the truth. Before calling a page done:

- Every command was run, or read in the source, and its output matches what the page shows.
- Every label, setting, default and path was checked against the code or the running app, not memory and not another doc.
- Every link resolves, anchors included. Use the site's link checker when it has one.
- When code and an existing doc disagree, the code wins; fix the doc, or report it if the code looks wrong.

For a new or restructured page, add one **reader round**: give the page to a fresh subagent with no project context, tell it who the intended reader is, and ask it to follow the page as written and report every point where it got stuck, guessed, or found a term used before it was defined. Fix those gaps, then repeat only if the fixes were large. Small edits to an existing page skip this.

**Done when:** the page's reader, question and type are named; every section fits that type; every fact is either owned by this page or linked to its owner; every claim was checked against code or a command; every link resolves; and for a new page, the reader round came back with no gaps.
