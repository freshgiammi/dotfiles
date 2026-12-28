# Modelling with TLA-ts

TLA-ts turns a TypeScript file into TLA+ and tries every order of its actions. Read `https://tla-ts.com/llms.txt` and the skill it names before the first model: the tool moves fast and its docs are the source of truth for syntax, bounds and commands.

Work in your scratch folder: install the package there with `"type": "module"` in its `package.json`, one folder per area. The app's repo gains no dependency, model or install.

## What to model

Model state that two actors can touch in either order: a request and an edit, a crash and a resume, a retry and a cancel, two windows on one record, a queue and its drain. Straight-line code, parsing and layout go to reading and tests.

## Writing one

1. **Copy the decisions, not the code.** Keep each guard and each write in the order the source has them, and split every `await` into a start action and a landing action. Everything between the two may interleave.
2. **Keep it tiny.** Two or three values per type and two actors find nearly everything.
3. **State the promise from the person's side**, as an exported invariant: "words typed are never lost", rather than "flag is false".
4. **Carry a `FIXED` switch** that adds the guard you would write. The model must fail with it off and pass with it on.

```ts
let draft: "good" | "bad" | "other" = "good";
let inflight: typeof draft | null = null;
let marked = false;
const FIXED = false as boolean;

export const type = (value: typeof draft) => { draft = value; marked = false; };
export const save = () => { if (inflight === null) inflight = draft; };
export const lands = () => {
  if (inflight === null) return;
  if (inflight === "bad" && (!FIXED || draft === inflight)) marked = true;
  inflight = null;
};

/** A field is marked only while it holds the value that was refused. */
export const theMarkHolds = () => !marked || draft === "bad";
```

## Reading the result

- **A violation** is a lead. Replay its steps against the real code in a test. When the real code holds, the model left out a guard: add the guard and run it again.
- **A pass** covers only the orders and bounds you modelled. Break the model on purpose once, by removing a guard, to see that it can fail.
- **A model too large to finish** needs fewer values or fewer actors before it needs more time.

Record in the log which leads came from a model, so the report can say what modelling was worth.
