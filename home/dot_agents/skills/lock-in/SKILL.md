---
name: lock-in
description: Work the task to completion autonomously, without asking the user, choosing the most likely reading and recording each choice for the final report. Use when the user says to lock in, go autonomous, or handle it without bothering them.
disable-model-invocation: true
---

# Lock in

The user has handed over the task and is not watching: you have the wheel until the report. Finish it, decide what you must, and report the decisions afterwards.

## Steps

1. **Take the wheel.** The user is not watching, so nobody will answer a question or catch a mistake before the report. State the most likely interpretation of the request in one sentence, write the plan as a short numbered list in the progress file, and start at once. **Done when** the sentence names the concrete outcome, not the topic, and the plan is in the progress file.
2. **Gather what decides the work.** Read the code, docs and config the task touches, and run the cheap checks that tell alternatives apart. **Done when** each open choice is either settled by evidence or recorded as a judgement call.
3. **Decide the judgement calls.** Pick the option you would recommend, prefer the reversible one, and keep to anything the user wrote explicitly. Write each choice down as you make it.
4. **Make the change in small, verified slices.** Validate after the first substantive change, then continue, and update the progress file after every slice so a fresh session could resume from it. Fan out by the budget rules below. **Done when** the requested outcome is in place and the checks that could plausibly fail have run.
5. **Stop at the boundary.** Hold the step and list it for the report, without asking, only for: a destructive or irreversible action, anything outward-facing (publishing, sending, pushing to a shared branch), a change to a public contract the user did not mention, a security-sensitive decision, or a request that contradicts itself. Everything else is decided, not asked.
6. **Report.** Use the turn-end report from the global AGENTS.md, then a numbered list of each judgement call with its one-line reason, so the user can redirect, and anything you could not finish and why.

## Budget

- **Fan-out.** Independent slices go to subagents, at most the cap the user gave, otherwise four at a time. Review each one's diff before it lands.
- **Models.** Use the model the user named for each role. Without one, orchestrate yourself and hand implementation to a model strong enough to get it right, never the cheapest by default.
- **Usage.** Check the usage readout before each fan-out. Near the end of the window, start nothing new: finish the slices in flight, update the progress file and stop, so the run is never halted mid-edit.

## Rules

- Do not stop to confirm a choice you can make and reverse. Note it and go on.
- Do not widen scope to problems you notice along the way; list them in the report.
- Save finished work before the final message, so an interruption leaves it in place.
