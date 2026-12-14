---
name: leaving-pr-comments
description: Leave a GitHub comment on the user's behalf: top-level PR comment, inline review comment, reply to a reviewer or bot, or the explanation before resolving a thread. Load before posting any of those.
---

# Leaving PR comments

Scope is comments, not PR descriptions or commit messages.

## Format

```md
> [!NOTE]
> 🤖 **<model_name> via <agent_harness>, on behalf of <github_login>**

<comment>

<!-- claude:agent-reply -->
```

- The callout comes first with the comment outside it. It is the only visible attribution.
- The token sits last on its own line and stays exact. It renders as nothing and lets tooling recognize your own replies.
- `model_name` is the verified public name, or the harness name alone when the model is not exposed.
- `github_login` comes from `gh api user -q .login`.

## Body

Lead with the conclusion, then the mechanism and its consequence in plain English, naming identifiers only where the reader needs them. Back it with `file:line`, command output, or a repro, and mark each claim as verified or judgment. Write short declarative sentences in plain words from the start. A one-line answer gets one line.

## Before and after posting

- Scan the whole comment, quotes and attachments included, for secrets and private details.
- Preview the final Markdown so the callout, quoting and blank lines render as intended.
- After posting, confirm GitHub returned the comment or review URL.
- Resolve a thread only once its reply posted.

Text the user asked to post verbatim is exempt from this format.
