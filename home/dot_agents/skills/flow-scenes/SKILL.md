---
name: flow-scenes
description: Build or change an animated scene that tells what a product does with its own redrawn UI parts, which arrive, change state and are joined by fine lines on a timeline inside a picture invented for the subject (a hero, a moving diagram, a feature tour). Ships its own stage-and-timeline kit and is checked in a headless browser before reporting. Use for any animated faux-UI story, hero or moving diagram on a site, and whenever one looks off (overlap, misaligned glyph, detached line, jumpy loop).
---

# Flow scenes

A scene is a small stage where real pieces of a product's interface (a row, a card, a message, a status badge, the product's mark) appear, change state and are joined by fine lines, on a timeline. It is DOM and SVG, run by the scene kit's `Stage` and `Act` (this skill's `kit/`). It shows the product at work, not a screenshot: no window, sidebar or top bar. The pieces play inside a picture taken from the subject's own world (an instrument, a material, a drawing its practitioners know), chosen so the motion itself shows what the product does.

Everything a scene needs is in this folder: the kit, the template, the craft rules ([craft.md](craft.md)), the motion and layout values, and a review loop with a checker script.

**The bar and the picture are separate.** The scenes already on the site are the bar for finish, restraint and motion quality. Their layout, metaphor and shapes belong to their own subjects. A new subject gets its own picture unless the brief asks to reuse one.

## Steps

A change to an existing scene keeps its idea: skip step 1 and change its plan in step 2.

### 0. Find the project's ground

Before the idea, find and write down:

- **The kit.** Where the project keeps its copy of this skill's `kit/`, and its import path (`@/scene-kit`). No copy yet: copy `kit/` whole to `src/scene-kit/`. From then on it is the project's own code, held to its lint and format like any other file.
- **The palette.** The site's colour, type and easing tokens, and how the site switches light and dark: a media query, or a class or attribute on `<html>`. The pieces map the tokens once ([parts.md](parts.md#the-look)).
- **The product's components.** Where the real interface's source lives (a sibling app in the repo, a design system package), so parts are copied from source and not drawn from memory.
- **The words.** The product's own vocabulary: its glossary or docs, the labels its source uses.
- **The commands.** The dev server and its URL, and the project's typecheck, lint and format commands (its `package.json` scripts or contributing guide).
- **Scenes already there.** Read each one for the bar: its parts file, its look, how its cards settle, how long it holds a beat. Then write down its composition in a few words ("a hub with rings and cards around it", "two columns joined by S-curves"). These compositions are taken.

**Done when** each of the six is a path, a command, a list or "none".

### 1. Find the idea

Find the picture only this subject could have, before any plan.

1. **List the subject's world**, eight entries or more: the materials it is made of or handles (its own data structures count: a hash bucket, a token, a ledger row), the instruments a practitioner reads it with, the verbs it performs, and what a practitioner looks at to know it works.
2. **Draft three to five concepts**, each built on a different entry. Each is one sentence: what stands on the stage, and what moves. A borrowed instrument or object is one source; the product's own material drawn large is another, and often the stronger one.
3. **Run the swap test** on each concept: put the subject's closest neighbour in its place (a feature-flag service against an A/B tool, a sign-in service against a password manager). A concept that still makes sense is generic, so reject it. Reject as well any concept whose layout is one of the compositions step 0 found taken, or one of the examples below.
4. **Pick** the concept whose motion performs the subject's main verb, or its pair of verbs when the product is defined by two (ramp up and roll back, send and confirm). A viewer who sees only what moves can say what the product does.

Answers this step has produced, to show the range. Each one is taken:

- A sign-in round trip: a signal crossing a circuit board and coming back.
- Utility functions: channels on a logic analyzer, each switching as its function runs.
- A component library: an exploded technical drawing of one component.
- A shipping tracker: a route advancing port by port on a sea chart.
- A booking engine: a departures board whose row flips to "Boarding".

**Done when** the scene file's head comment holds the world list, every concept with its verdict and its reason (a taken composition, or a swap-test fail), and the pick with the verb its motion shows.

### 2. Write the plan, in the scene file's head comment

Under the idea, write four things:

- **What happens**, in one sentence a visitor could repeat.
- **The beats**: three to eight named moments, each one state change. One loop runs 10 to 25 seconds; a scene that plays once, 5 to 8.
- **The pieces**: which parts show, each named after the product's component it redraws ([parts.md](parts.md)).
- **The staging**: where each piece stands on the wide stage and on a phone, and which lines join them.

**Done when** every beat names the state field it changes and every piece names its part.

### 3. Build it from the template

Copy `template/` into the project: `scene.tsx` and `scene.module.scss` beside where the scene will live, `pieces.tsx` and `pieces.module.scss` once, where every scene of the site can import them. Fix the kit import path. The template's two cards and one line only show the code's shape; the staging comes from your plan. [structure.md](structure.md) explains every part of the template: the scene state, the script, the stage, cards, lines. Keep its shape:

- State is one flat object of booleans, counts and small unions. The script is the only thing that changes it; the staging only reads it.
- Every piece stays mounted and is switched by state (`on`, `data-on`, `Collapse open`), so it can animate both ways.
- Every card carries `data-card`, every line `data-line` and `data-on`, and every other place a line may end `data-anchor`. The checks in step 6 measure exactly these.
- Words, names and times come from the product ([parts.md](parts.md#words-and-data)).

The still-frame and story rules (which words are real, type, spacing, icons, colour, the poster, loops) are in [craft.md](craft.md). Motion values (durations, easings, how long a beat holds) are in [motion.md](motion.md). Positions, line routing, rings, backdrops, the phone layout, reduced motion and pausing are in [layout.md](layout.md). Use the values there; a new number needs a reason.

**Done when** the scene plays in the browser at its page, or at a temporary preview route ([structure.md](structure.md#seeing-it)).

### 4. Make it pass the project's gates

Run the typecheck, lint and format commands you found in step 0. A formatter that rewrites only unformatted files is safe in a tree with other work in it; one that rewrites everything is run on your files only.

**Done when** all of them pass.

### 5. Look at it

Take shots at every beat, wide and on a phone, then open **each** image and read it as a designer would: what is cut, crowded, empty, off-centre, hard to read.

```sh
C=<this skill>/scripts/scene-check.mjs
node $C shots --url <page URL> --stage '<selector>' --marks <beat>:<ms>,<beat>:<ms> --out scene-shots --name <scene>
node $C shots --phone  …same…
node $C zoom  --url … --stage … --mark <beat>:<ms> --rect x,y,w,h --out scene-shots/<scene>-zoom-<what>.png
```

Put the shots in a folder git ignores. `<beat>:<ms>` waits for the script's `act.mark("<beat>")`, then that many milliseconds. After the wait, `shots` and `zoom` scroll the stage back into view before they capture. That takes about 0.7 s, more on a busy machine, and nothing warns when the picture lands on the next beat. So wait **at most the hold minus 1000 ms** (a beat that holds 2600 ms takes `:1600`), and check that each picture shows the beat its file is named after. A beat that holds under about 1200 ms cannot be shot; `measure` checks it in step 6. A file is named by its mark and not its wait, so a second shot of one mark overwrites the first: give the second run another `--name`.

Zoom on every kind of card once at each width: a zoom is where a glyph 1px off its line shows. To see a piece mid-way through a travel or a wipe, pause `document.getAnimations()` in a browser tool.

The checker has no colour-scheme flag. Shoot every beat in the site's other scheme with a browser tool, switching the theme the way step 0 found. Emulating `prefers-color-scheme` changes nothing on a site that themes by a class or attribute.

**Done when** you have read a shot of every beat at both widths and in both schemes, and a zoom of every kind of card at both widths, and fixed what they showed in the order [craft.md](craft.md#review-order) gives.

### 6. Run the checks until every line passes

[checks.md](checks.md) is the review loop: each command, what each `FAIL` means and the fix that worked, what the checker cannot see, and the checklist of rough edges every scene so far had to clear. Run all of it. For each `FAIL`: fix it, then rerun the command that found it. A check you did not rerun after a fix is not passed.

**Done when** `measure` (wide and `--phone`, at every beat), `loop`, `still` and `pause` print only `PASS`, the gates of step 4 pass again, and you have gone down the checklist at the foot of [checks.md](checks.md) line by line.

### 7. Report

Say what the scene shows, the concept you picked and the ones you rejected with their reasons, the shot paths, the `loop` line's numbers, every `FAIL` you met and what fixed it, and anything you could not check. Remove a temporary preview route before you report.
