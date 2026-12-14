You are mining a log of one developer's prompts to coding agents to learn how they want agents to behave. File: `<CHUNK PATH>`. Read every line of it, in parts with offset/limit; do not sample. Each entry is `### <timestamp> | <project>` followed by the prompt text. Skip entries the human didn't write: briefs from one agent to another, routine and review templates, replayed history.

Extract evidence for a global, project-agnostic CLAUDE.md, in four groups:

1. **Corrections.** Places the user pushes back on what the agent did ("why did you", "no", "again", "I told you", caps, swearing, the same ask repeated). For each, the general lesson in one line, agnostic of the feature it happened on.
2. **Re-clarifications.** Things the user had to ask for more than once (verify it, screenshots, don't commit, a format).
3. **Output preferences.** What they want in replies: shape, length, tone, what a turn-end report holds, links, how changes are reported.
4. **Workflow preferences.** How work gets done: verification, git, PRs, subagents and models, asking vs acting, scope, UI self-review, tests, cost.

Project facts (feature names, APIs) appear only inside a quote. Count recurrences: when a lesson appears more than once, give the count. When a later prompt reverses an earlier one, report both with their dates.

Return a compact report of at most about 900 words, grouped by the four headings. Each item is the lesson, its count, one verbatim quote of at most 25 words, and its timestamp. Strongest and most frequent first, no preamble.
