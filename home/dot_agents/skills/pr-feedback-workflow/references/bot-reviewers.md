# Bot reviewers

A bot review is a **confirming pass**, not a search. Requesting a review,
fixing the batch it returns, and requesting again converges slowly and reads as
reactive patching, because it is. A bot reports a few findings per round even
when the code holds many more, so an empty round means the bot ran out of
comments, not that the code is clean.

## Review it yourself first

Read the changed files end to end, or send a fork or subagent on an exhaustive
adversarial pass, hunting the categories a careful reviewer hunts: edge cases,
shadowing and scoping, inconsistent handling between similar code paths,
off-by-one boundaries, silently dropped cases. Fix everything that pass turns
up, then request the bot review.

Your own review is done when every changed hunk has been read in full, not when
nothing new has turned up lately.

## One request per round of work

Request the bot once, fix the real issues it found, re-review that fix alone,
and report. A second request waits for the user to ask for it.

Phrasing that implies looping ("iterate", "another review round", "until it is
clean") authorizes real effort on your own review to genuine convergence. It
authorizes one bot request.

## Verify every claim

Check each bot claim against the code and tests before acting on it, exactly as
for a human reviewer. Bot reviewers assert wrong things confidently: wrong AST
shapes, stale line references, claims their own quoted snippet contradicts.
Re-read the cited location, and where the claim is about behavior, reproduce it
by running the test, parsing the snippet, or running the command.

When a claim resurfaces unchanged after evidence refuted it, say so plainly in
the reply and leave it there.
