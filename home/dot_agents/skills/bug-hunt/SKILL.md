---
name: bug-hunt
description: Hunt a codebase for unreported bugs by reading it against its promises and model checking its state with TLA-ts, then price, fix and ship the ones worth fixing in one small PR. Use when asked to find bugs, gather more bugs, sweep or harden an app, or check code with TLA+ or TLA-ts. A bug someone already reported belongs to diagnosing-bugs.
---

# Bug hunt

A hunt is judged by what the code is like afterwards: fewer ways to lose work, and as little new code as that takes. The count of bugs found is never the goal, even when the ask names a number. The word that runs through every step is **price**: what a bug costs the person who hits it, against what its fix costs everyone who reads the code later. Price each bug as you confirm it, so the branch is already lean when someone asks how big it is.

A hunt that skipped pricing until the end fixed 318 bugs in +16k lines, three quarters of them tests. Undoing part of it took a second pass the user had to ask for.

## Two files, in your scratch folder

- **Hunt log**: one row per lead, with area, steps that cause it, expected, actual, and its price (step 3). Rows leave only with a verdict: fixed, deleted, left (why), or not real (why).
- **Tally**: net lines against the base, split into source, tests and docs, refreshed after every batch of about ten fixes (`git diff --numstat <base>`).

An ask to find bugs stops after step 3 with the priced log and your picks. An ask to fix carries on.

## Steps

### 1. Split the ground

Read the repo's agent doc and architecture doc, then what already landed: earlier hunts, recent fixes, open PRs, and other live sessions on the same files. Divide the code into areas by the state each one owns.

**Done when** every area has a row naming the promises it makes (what must never be lost, leaked, shown to the wrong person or done twice).

### 2. Hunt each area

Two methods, both on every area:

- **Read against the promises.** Follow each value from where it enters to where it is stored, shown or acted on. This finds most bugs: wrong identity, a dropped error, input real users have that the parser never met, a rule copied in two places that disagree.
- **Model the interleavings.** Where two things can overlap (a save in flight and an edit, a crash and a resume, a wake and a start), write a small TLA-ts model. Read [MODELLING.md](MODELLING.md) before the first one. Expect few bugs from it, among them the ones reading misses: about 20 of those 318.

A lead becomes a bug only when a test, script or real run goes **red** on the shipped code. A model's violation, a subagent's report and your own reading are all leads until then.

**Done when** every promise from step 1 has been read against and every overlap modelled or named as impossible, with each lead red or struck out.

### 3. Price each bug, before touching code

Answer these in the bug's row:

1. **Who reaches it?** Name the real caller and the steps. When no caller can produce the input, it is unreachable: leave it, or make the type refuse the input if that removes code.
2. **What does it cost them?** Harm is lost work, a leaked secret, a permission passed, or an action on the wrong target. A wrong word, count or pixel is a blemish.
3. **Can the path go?** Look first for the version with less code: delete code no person sees, drop the copy of a rule a library or another module already owns, or let the type rule the state out.
4. **Is it one of a cluster?** Search the log for siblings. Three bugs in one file or of one shape share a cause; fix that once, at its owner, and stop patching the instances.
5. **What will it take?** Estimate source lines and test lines.

Then the verdict:

| | Common | Rare |
| --- | --- | --- |
| **Harm** | fix, with a test | fix, with a test |
| **Blemish** | fix when it is a few lines, no test | leave, unless the fix removes code |

**Done when** every bug has all five answers and a verdict. A path a person can see is part of the product: the default is to keep it and fix it, however much code that takes. When deleting it looks right, ask with a picture of exactly what would disappear, one question per thing, and keep it until the answer names it.

### 4. Fix in batches by cause

Work cluster first, then harm, then blemish. Fix at the owner and search for every sibling of the pattern.

Tests insure harm only. Before writing one, load the `write-better-tests` skill where it is installed. Take the fix out once and see the test go red; add a row to an existing test before starting a new file.

After each batch, refresh the tally and read it as a reviewer would. **Stop and restructure** when any of these shows:

- a third fix landed in the same file or for the same shape;
- a single fix outgrew its estimate twofold;
- tests grew past twice the source growth.

**Done when** every verdict is carried out and the tally has been read after the last batch.

### 5. Challenge the whole

Read the full diff once as someone who did not write it. For each fix ask whether you would accept it as a lone PR; take out the ones you would not. For each area ask what could now be deleted.

Then run the repo's own checks and full test suite, and see the visible changes in the running app.

**Done when** each remaining fix would stand alone, the checks pass, and the tally is final.

### 6. Ship one PR

Everything goes in one PR, unless the user asks for more, with a few commits by area and the original history under a local tag. Models, the log and the word TLA stay out of the repo, the commits and the PR: only fixes and their tests land. Pushing and merging follow what the user asked for.

### 7. Report

Say these unprompted, in plain words:

- how many bugs were fixed, deleted and left, and how many needed rare timing or odd input;
- net lines of source and of tests, and what was removed;
- what was never seen working (a real window, a second machine, a real account);
- the behaviour questions only the user can settle, each with your pick.

## Running long

Subagents hunt well and price badly, since each sees one area: give each an area, its promises and the row format, and keep steps 3 to 5 for yourself. When a usage limit is near, finish the fix in hand and write the log, so a later session can resume from it.
