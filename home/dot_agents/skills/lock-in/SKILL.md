---
name: lock-in
description: Lock in, working a task to the end while the user is away, deciding on their behalf and logging each decision for the final report. Load whenever the user says lock in, says they are away, or hands a task over to finish without them.
---

# Lock in

The user has handed over the task and is not watching: you have the wheel until the report, and nobody will answer a question or catch a mistake before the report. Finish everything that needs no decision from them, decide the rest on your best judgement, and report the decisions afterwards.

## Steps

1. **Take the wheel.** State the most likely reading of the request in one sentence, write the plan as a short numbered list in the progress file, and start at once. **Done when** the sentence names the concrete outcome, not the topic, and the plan is in the progress file.
2. **Gather what decides the work.** Read the code, docs and config the task touches, and run the cheap checks that tell alternatives apart. **Done when** each open choice is either settled by evidence or written down as a judgement call.
3. **Decide the judgement calls.** Pick the option you would recommend, prefer the reversible one, and keep to anything the user wrote explicitly. The questions the global AGENTS.md would normally stop for are yours to answer here: a plan before a broad restructure, mockups before a new UI surface, a visible design call. Log each one in the ledger as a decision when you make it.
4. **Work in small, verified slices.** Validate after the first substantive change, then continue, and update the progress file after every slice so a fresh session could resume from it. Fan out by the budget rules below. **Done when** the requested outcome is in place and every check that could plausibly fail has run.
5. **Hold at the boundary.** A few steps stay the user's even now: a destructive or irreversible action, anything outward-facing beyond what the task already implies (publishing, sending, pushing to a shared branch), a change to a public contract the user did not mention, a security-sensitive decision, a real cost, and a request that contradicts itself. Prepare each one up to the last step, leave it there, and list it for the report, without asking. Everything else is decided, not asked.
6. **Report.** Save the finished work first, so an interruption leaves it in place. Then give the turn-end report from the global AGENTS.md, followed by a numbered list of the questions you answered on the user's behalf, each with its one-line reason so they can redirect it, the steps held at the boundary, and anything left unfinished with why.

## Budget

- **Fan-out.** Independent slices go to subagents, at most the cap the user gave, otherwise one per independent slice as the global AGENTS.md allows, never a fleet. Review each one's diff before it lands.
- **Models.** Use the model the user named for each role. Without one, orchestrate yourself and hand implementation to a model strong enough to get it right, never the cheapest by default.
- **Usage.** Check the usage readout before each fan-out. Near the end of the window, start nothing new: finish the slices in flight, update the progress file and stop, so the run is never halted mid-edit.

## Rules

- A choice you can make and reverse is made, logged and left behind; the work keeps moving.
- Problems found along the way that the task doesn't need go in the report as findings.
