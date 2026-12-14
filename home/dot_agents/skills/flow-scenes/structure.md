# How a scene is built

Read `template/scene.tsx` beside this page: it is a whole working scene in about 150 lines, and each section here is one part of it. Its two cards and one line are a placeholder for the code's shape; what stands on your stage comes from the idea and the plan.

## The four parts

| Part | What it is | Where it lives |
| --- | --- | --- |
| Scene state | One flat object: what is showing and in which state | `Scene` in the scene file |
| Script | An async function that changes the state beat by beat | `script` in the scene file |
| Pieces | The product's parts, filled from the state, in a card shell | the parts file and `pieces.tsx` |
| Staging | Where each piece stands, and the lines between them | the scene's `Wide` and `Compact` |

A small scene keeps state, script and staging in one file. Split the state and script into a `story.ts` only when a second staging (another layout, another page) has to share the story.

## Scene state

```ts
interface Scene {
  /** False while the loop turns over out of sight. */
  shown: boolean;
  request: boolean;
  job: JobState | null; // null: not there yet
  messages: number; // how many have landed
}
const initial: Scene = { shown: false, request: false, job: null, messages: 0 };
const poster: Scene = { shown: true, request: true, job: "done", messages: 2 };
```

- One field per fact. A count for "how many of a list show", `null` for "not there yet", a union for a state.
- `initial` is the empty stage. `poster` is the finished picture: it is what reduced motion shows and what a scene that plays once ends on, so it must tell the story alone.
- Derive everything else when drawing (`review={scene.findings > scene.fixed ? "changes" : "none"}`); a derived value kept in state goes stale.

## The script

```ts
async function script(act: Act<Scene>) {
  await act.wait(350);
  act.put({ shown: true });
  await act.wait(650);
  act.mark("request");
  act.put({ request: true });
  await act.wait(1050);
  …
  act.mark("turn");
  act.put({ shown: false }); // fade the whole scene out
  await act.wait(550);
  act.put(initial); // reset while nobody can see it
  await act.wait(400);
}
```

The kit's `Act` is the whole timeline API, three calls:

| Call | Does |
| --- | --- |
| `act.put(patch)` | Merges a patch into the state now; a function patch (`scene => ({ sent: scene.sent + 1 })`) gets the state as it stands |
| `await act.wait(ms)` | Holds; the only way time passes |
| `act.mark("name")` | Names the beat. Sets `data-mark` on the stage, which is what the checks and shots wait for. Mark every beat. |

Rules that held on every scene so far:

- **A loop ends where it began.** The last `put` restores `initial` exactly, or the kit logs `loop seam` and the picture jumps. The fade-out, reset, fade-in above is the reset to copy: nothing is seen rewinding.
- **A loop that never empties** (a pick that walks a row of options) instead makes its last beat equal its first.
- A script that plays once (`play="once"`) just stops, and the stage holds its last state, so end it on the `poster`.
- A `for` loop with `await` inside trips a `no-await-in-loop` lint rule where the project has one: scope an override to the scenes' folder, with its reason.

## The stage

```tsx
<Stage<Scene>
  width={640} height={600}                               // the wide design, in its own pixels
  compact={{ below: 520, width: 358, height: 620 }}      // the phone design
  initial={initial} poster={poster} script={script}
  play="loop"                                            // or "once"
  className={`${pieces.look} ${styles.scene}`}
>
  {(scene, _size, layout) => …}
</Stage>
```

- `pieces.look` maps the site's palette onto the pieces ([parts.md](parts.md#the-look)), so the scene wears the page's colours. Put it on every scene.
- `className` lands on the kit's sizing wrapper, outside the stage element; `stageClassName` lands on the stage element itself (`[data-ss-stage]`). Custom properties set on the wrapper reach the stage by inheritance, except one that reads another (`--hue: var(--scene-accent)`): it resolves where it is declared, so declare it on or inside the element that holds what it reads.
- The stage draws no ground of its own, so the scene sits on the page itself.
- The render function gets the state, the showing design's size in stage pixels, and the layout.
- The stage scales down to fit its column and never up, so design at the size it is seen: 640 wide beside copy, up to 1280 for a full-width band, 358 for the phone design.
- The stage does three things for you, so never rebuild them: it plays the script only while on screen and in a visible tab, it shows `poster` and stops every animation under reduced motion, and it switches to `compact` below the width you name (`layout === "compact"`, and `data-layout="compact"` on the stage for CSS).

## Pieces and the card shell

`template/pieces.tsx` holds the shell every floating piece wears, and the line:

```tsx
<Card on={scene.request} at={{ left: 348, top: 16, width: 268 }}>…</Card>  // absolute, in stage pixels
<Card on className={styles.step}>…</Card>                                  // no `at`: sits in the flow
<Card on={…} quiet flush at={…}><Row … /></Card>                           // quiet: a step back; flush: the content has its own padding (a list row)
<Line d="M 304 119 C 330 119 322 179 348 179" on={scene.job !== null} />   // tone="main" | "hub" | "quiet"
<Knot x={304} y={119} on={…} />                                            // where a line leaves a card
```

Use these for every card and line: they carry the arrival motion, the draw-in, and the `data-card` / `data-line` / `data-on` / `data-anchor` marks the checks read. A card you must build yourself (a panel that is not a floating piece) carries `data-card=""` by hand. A line you draw yourself carries `data-line` and `data-on` (an always-drawn line takes `data-on=""`): `measure` reads only lines that have both, and without `data-on` it counts 0 lines and passes. `data-line` goes only on SVG geometry (`path`, `line`, `polyline`), since `measure` asks it for its length; a leader drawn as a `div` or a pseudo-element is invisible to the checks, so check it on the shots.

Lines live in one `<svg>` that fills the stage, placed **before** the cards in the markup so cards cover them. `d` is in stage pixels.

## How a loop spends its time

These are shapes of time, picked after the idea; the picture they play in comes from step 1 of the skill.

- **It unfolds**: each beat adds the next piece of a sequence, and quiet pieces show the same flow happening elsewhere. Six to eight beats, about 25 s.
- **An exchange**: something goes out and an answer comes back, once per loop of about 15 s, over a slow continuous motion with a period of 60 to 90 s.
- **A pick that walks**: one choice moves along a fixed set, and what depends on it changes to match. The loop never empties; its last pick is its first.
- **Once**: one change of 5 to 8 s that holds its end.

## Seeing it

A scene on a page is checked there. A scene not yet placed gets a temporary route in the site's router or shell, rendering only the scene inside a wrapper that gives it width and room to scroll:

```tsx
<main style={{ width: "100%", maxWidth: 1344, margin: "0 auto", padding: "120px 16px 1200px", boxSizing: "border-box" }}>
  <MyScene />
</main>
```

Then use `--stage main` for the checks. The bottom padding lets the `pause` check scroll the scene out of view; a wrapper of your own or a brief's needs the same 1200px of room below the scene, or `pause` fails on the page and not the scene. Delete the route and its import before you report; `git diff` of the routing file must be empty.
