---
name: critique
description: Run N rounds of design critique on UI, then fix what each round finds. Each round shoots the screens, has a fresh-context critic review them, fixes the confirmed defects and shoots again. Use when asked for a design critique with rounds, a UI polish sweep, or to critique and improve a screen or the entire UI.
---

# Critique

Invoke as `/critique [N] [scope]`. N defaults to 3. The scope is the UI the current diff changes, a named surface, or "entire UI". This loop runs the self-critique checklist from the global AGENTS.md ("Done means seen") again and again, with a critic who has never seen your reasoning.

The run is done when a round's critic confirms nothing above a nit, or N rounds have run, and the final shots show every confirmed defect fixed.

## 1. Set the stage

List the surfaces in scope and the states each one has: empty, one item, many items, long text, error and loading. Find the approved baseline or mockup for each surface, if it has one, and every place elsewhere in the product that already uses the same component or pattern. Reuse a running app instance or start one, muted and on demo data, never on my real accounts.

**Done when** every surface has its states, its baseline (or "none"), its comparable existing uses and a URL or route you can reach.

## 2. Shoot and measure

For every surface and state, take shots in light and dark at a narrow and a wide width, each one zoomed on the element and in context. Save them to `<scratch>/critique/round-<n>/`. Measure in the browser rather than by eye:

- Edges against their neighbours.
- Widths and heights against siblings.
- Truncation (`scrollWidth > clientWidth`).
- The centre lines of marks against their text.
- Gaps, padding and contrast.

**Done when** every shot exists and each measurement is written beside it.

## 3. Critic

Spawn one fresh-context critic subagent per round. Brief it with:

- The shot folder and the measurements.
- `~/.claude/TASTE.md`.
- The baselines and the comparable uses from step 1.
- The diff.

Leave your own opinion of the UI out of the brief. Ask it for defects ranked by severity. Each defect names the element, the evidence (a shot path and a measurement) and the fix.

**Done when** the critic's report is back.

## 4. Verify and fix

Treat each finding as a lead. Confirm it against the shot or a fresh measurement, and drop what doesn't hold. Fix each confirmed defect at its owner, the shared component or token rather than one consumer, and apply the fix to every sibling. A finding that is a product or design call (a new layout, a removed feature) goes to me as a question instead of a fix.

**Done when** every finding is fixed, dropped with its reason, or queued as a question.

## 5. Reshoot and compare

Run step 2 again into the next round's folder and compare it with the previous round. When a round made something worse, revert that fix and keep only what improved. Go back to step 3 until the done condition at the top holds.

## 6. Report

Use the turn-end report from the global AGENTS.md. Include the final shots inline, how many defects each round confirmed and fixed, and any design questions from step 4.
