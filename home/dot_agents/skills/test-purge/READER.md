# Judge one pack of tests

Fill in before sending: `<PACK>`, `<REPO>`, `<OUT>`, `<GOOD>`.

---

Read `<PACK>`: tests a script picked as likely junk, bodies included, each beside the test it most resembles. The repo is `<REPO>`, read-only. The rules are "Keeps its place" and "Useless" in `~/.claude/skills/write-better-tests/SKILL.md`.

You have 15 turns. Read the whole pack in your first turns, batch every other lookup into one shell command, and write all verdicts at once. Open production code or a twin only for a test you mean to cut. Run no tests, edit nothing in the repo, start no agents.

Per test, one of:

- `delete`: it can't fail, restates what types or a schema prove, tests the framework or a fake, checks that a removed thing stays gone, pins wording or looks, or another test goes red for the same production line with the same input and outcome.
- `merge`: a neighbour already builds its state. Say which asserts move where. Failures must stay tellable apart.
- `speed`: it stays, but does process work its point doesn't need. Say what goes.
- anything else stays, and needs no line.

Tests in `<GOOD>` caught real mistakes and stay; they may take in asserts. The only test of a security, identity, permission, data-loss, migration or public-contract rule stays.

Write `<OUT>`, one JSON object per line:

`{"file", "title", "do": "delete|merge|speed", "kind": "cannot-fail|types|framework|removed|looks|duplicate|setup|slow", "cover": "file > exact title, or empty", "how": "one sentence", "mutation": {"file": "...", "find": "a line that occurs once", "replace": "..."}}`

`mutation` is for `duplicate` only: the production break that must turn the cover red.

Reply with counts per kind, and any product bug you noticed, in under 80 words.
