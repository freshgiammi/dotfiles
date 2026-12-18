---
name: pr-writing
description: "Write PR-facing prose for a code change: a PR description, a commit message, a change summary, or a GitHub comment posted on the user's behalf (a PR comment, an inline review comment, a reply to a reviewer or bot, the note before resolving a thread). Load before writing or posting any of those, including when the user only asked you to commit, open a PR, land a change or address feedback and the prose is an implied step."
---

# PR writing

This skill sets style and structure. Preserve the technical facts and change
only the wording.

Everything runs on **mechanism and consequence**: say what the change does,
then what it caused or now prevents. Plain English, with code identifiers only
where the user asks for them. Skip em dashes, filler ("in order to"), and AI
vocabulary (delve, leverage, showcase).

Pick the shape that matches the change:

- **PR description**
- **Commit message**
- **Change summary**, for chat or a status update
- **Comment**, posted on GitHub on the user's behalf

## PR description

Describe the PR as one change. Commits get no breakdown, no SHA list, no
per-commit bullets: GitHub already lists them.

Scan-first layout: an emoji marks each section, tables and short lines carry
the content, and every line stays under about 20 words. Outside the Summary, a
paragraph is a sign the content wants a table, a list, or a diagram.

Include a block only when the change touches it:

| Block | Include when |
| --- | --- |
| 🧭 Summary | always |
| 🔀 Flow | control flow, state, or data flow changes |
| 🖼️ UI | anything visible changes |
| ✅ Evidence | always, if any check ran |
| 🚪 Merge danger | always |

Default template, opening with the identity note (see Identity):

````markdown
> [!NOTE]
> 🤖 <model_name> via <agent_harness>, under guidance from the user.

## 🧭 Summary

<two to four short sentences, friendly and technical: mechanism, then consequence>

## 🔀 Flow

```mermaid
<diagram of the flow after the change>
```

## 🖼️ UI

| Before | After |
| --- | --- |
| ![before: <what is wrong>](./before.png) | ![after: <what is fixed>](./after.png) |

## ✅ Evidence

| Check | Before | After |
| --- | --- | --- |
| <test or command> | 🔴 <failing output> | 🟢 <passing output> |

## 🚪 Merge danger

| Door | Blast radius |
| --- | --- |
| 🟢 two-way / 🔴 one-way | 🟢 / 🟡 / 🔴 <one word> |

> [!WARNING]
> <ramifications of merging, only when there are any>
````

**Repo template.** A repo's `.github/pull_request_template.md` (or the one
`gh pr create --template` names) decides the sections. Put each block into the
section it fits (Testing takes Evidence, Screenshots takes UI, Risk takes
Merge danger), fold a block with no matching section into the closest one, and
drop the sections the change does not touch. The identity note still opens
the body, ahead of the template's first section. The default template above
applies only when the repo has none.

### Summary

The one block written as prose, never bullets: a short paragraph in the voice
of a teammate explaining the change across a desk. Open with the problem in a
phrase, then say what the change does and what that fixes. Several unrelated
fixes get one sentence each, in plain connected speech.

### Flow

Draw it when the change alters logic or control flow, and keep only the calls,
states and boundaries the change touches. Use a Mermaid `sequenceDiagram` or
`flowchart` for interaction and branching. Use an ASCII call tree or a `diff`
block when the point is what moved inside a shape that already exists.

### UI

Before and after side by side in one table row, same viewport and same crop.
Capture the before state first, before touching code, since rebuilding it
later is slow. Shoot the change in context, on the real page where users meet
it, in one of two framings: the full viewport, or a 2x zoom (2x device scale,
never upscaled afterwards) cropped around the change with enough of the page
around it to place it. Keep images in
view, never inside `<details>`, since a collapsed screenshot goes unseen. A
multi-change PR gets one row per change, each with a short label above it.

**Attaching images.** `gh` uploads them itself, so the images stay out of the
repo and the branch:

1. Save the screenshots as local files and reference them in the body as
   `![alt](./before.png)`. The alt text says what the reader should notice.
2. Pass the same files with `--attach` on the command that writes the body:
   `gh pr create --body-file body.md --attach ./before.png --attach ./after.png`,
   or `gh pr edit` for an existing PR. `gh` rewrites each local reference to
   the uploaded asset. Up to 50 files per command, and a video renders as a
   player.
3. Read the body back (`gh pr view --json body -q .body`) and confirm no
   `./` reference survived.

If `gh pr edit --help` shows no `--attach`, the installed `gh` is too old:
leave a labelled placeholder per image and tell the user to drag the files in.
Never commit screenshots to the branch for this.

### Evidence

Show the exact check that failed before and passes after, as a before/after
pair. Execution output goes in the table in short form; a screenshot belongs
in the UI block instead.

### Merge danger

- **Door**: 🟢 two-way when the change reverts cleanly, 🔴 one-way when it
  deletes data, migrates, changes a published contract, or sends something
  that cannot be recalled.
- **Blast radius**: one word for who or what a bad merge touches (consumers,
  layout, CI, contributors). 🟢 contained, 🟡 spreads to neighbours, 🔴
  reaches users or other systems.
- Both are judgment, so write them as judgment. The warning callout carries
  what a reader should check before merging, and is omitted when there is
  nothing to warn about.

## Commit message

Check `git log --oneline -20` on the target repo first. If it shows a
consistent `type(scope): subject` prefix (Conventional Commits) or another
structured convention, use it: pick the type and scope the same way the
recent history does, and put the imperative mechanism after the colon. Absent
a convention, an imperative subject line, concise, no trailing period. An
optional body follows a blank line and carries the reason for the change and
its impact; the file-by-file account stays in the diff.

## Change summary

Short bullets, mechanism and consequence each.

## Comment

A top-level PR comment, an inline review comment, a reply to a reviewer or a
bot, or the explanation posted before resolving a thread. A comment carries
its own signature, in place of the PR description's note under
[Identity](#identity):

```md
> [!NOTE]
> 🤖 **<model_name> via <agent_harness>, on behalf of <github_login>**

<comment>

<!-- claude:agent-reply -->
```

- The callout comes first with the comment outside it. It is the only visible
  attribution.
- The token sits last on its own line and stays exact. It renders as nothing
  and lets tooling recognize your own replies.
- `model_name` is the verified public name, or the harness name alone when the
  model is not exposed.
- `github_login` comes from `gh api user -q .login`.

Lead with the conclusion, then the mechanism and its consequence in plain
English, naming identifiers only where the reader needs them. Back it with
`file:line`, command output, or a repro, and mark each claim as verified or
judgment. Write short declarative sentences in plain words from the start. A
one-line answer gets one line.

Before and after posting:

- Scan the whole comment, quotes and attachments included, for secrets and
  private details.
- Preview the final Markdown so the callout, quoting and blank lines render as
  intended.
- After posting, confirm GitHub returned the comment or review URL.
- Resolve a thread only once its reply posted, and only when its fix is
  pushed. A reply that asks the reviewer something or declines their request
  leaves the thread open.

Text the user asked to post verbatim is exempt from this format.

## Artifacts

An artifact is evidence attached to a pull request. It lives on the PR's
Artifacts tab, not in the description. Use one when the evidence is too long
or too interactive for the description: a full test report, a change list, a
before/after comparison, an interactive visual diff. The description keeps a
short Evidence or UI block and points to the artifact by name.

| Format | GitHub `type` | Use for |
| --- | --- | --- |
| Markdown | `generic` | Reports, change lists, notes |
| HTML | `embedded_html` | Interactive evidence. Its scripts run in a sandbox with no network |

Publish one with the REST endpoint, which creates it or replaces the artifact
of the same name:

```sh
gh api --method PUT repos/OWNER/REPO/pulls/N/artifacts/NAME \
  -f type=generic -f commit_oid=HEAD_SHA -F body=@artifact.md
```

- **Name.** The name is the title reviewers see. Use plain words and keep it
  stable, so a republish replaces the same artifact instead of adding one.
- **Commit.** `commit_oid` is the PR head the artifact describes. Take it from
  the head you inspected, and do not publish if the head or base moved while
  you were generating the artifact. The GitHub sample recipes do the same.
- **Read back.** `gh api 'repos/OWNER/REPO/pulls/N/artifacts?commit_oid=all'`
  shows each artifact's name, type and commit. Check them against what you
  meant to publish.
- **Preview.** Public preview. The account needs "Pull Request Artifacts" on
  under Feature Preview on github.com, or the tab stays empty.
- **Extension.** GitHub also ships a `gh pr-artifact` extension. Check
  `gh extension list` before assuming it is installed.
- **Pictures.** GitHub says Markdown artifacts can hold pictures and videos.
  The embed syntax is not checked here, so confirm it against a live artifact
  before relying on it. The `--attach` flow above covers the PR description
  only.

## Identity

Sign every piece of PR-facing prose you post, so readers know AI wrote it and
can judge its accuracy and style themselves. A GFM note opens the text, ahead
of everything else, so it is read before the claims it qualifies. It is the
whole visible attribution, standing in for the generic "Generated with Claude
Code" footer rather than appearing next to it.

```markdown
> [!NOTE]
> 🤖 <model_name> via <agent_harness>, under guidance from the user.
```

`model_name` is the model's verified public name, or the harness name alone
when the model is not exposed.

A PR description ends there. A comment uses the signature and the
`<!-- claude:agent-reply -->` token under [Comment](#comment). A Markdown
artifact opens with the note above. An HTML artifact shows the note as its
first visible element, since the body is a page rather than Markdown.
