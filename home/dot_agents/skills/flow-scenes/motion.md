# Motion values that worked

Use these as given. Each was tuned by eye on shipped scenes; a new number needs a reason.

## Easings

| Name | Value | For |
| --- | --- | --- |
| `var(--ease-out)` | `cubic-bezier(0.23, 1, 0.32, 1)` | Anything arriving or changing state: cards, badges, colour |
| in-out | `cubic-bezier(0.4, 0, 0.2, 1)` | Anything travelling a path: a line drawing, a camera pan, a message moving |
| `linear` | | Only endless turning (an orbit) and opacity under 0.25s |

## Durations

| What | Value | Where it is set |
| --- | --- | --- |
| A card arrives | opacity 0.5s, transform 0.6s, from `translateY(8px) scale(0.985)` | `.card` in `template/pieces.module.scss` |
| A line draws | 0.75s in-out, `stroke-dashoffset` 1 to 0 with `pathLength={1}` | `.line`, same file |
| A value swaps in place (badge, state word, glyph) | 0.35s crossfade, both stacked in one grid cell | `.swap` in `template/scene.module.scss` |
| A row opens or closes | the kit's `Collapse`, about 0.45s | |
| The whole scene fades for the reset | 0.7s | `.fade` in `template/scene.module.scss` |
| A camera or layout pan | 1.1s in-out | |
| A message travels a line | 0.9s in-out | |
| Text streams | one word per 50ms | a count of words in state |
| Text is typed | 30ms a character | a count of characters in state, one `put` per character |
| An orbit turns | 60 to 90s a turn, linear | a CSS animation on the ring's arm |

## Pace: how long a beat holds

Holds are the waits between `put`s. From a 25 s loop that unfolds and a 15 s exchange:

| After | Hold |
| --- | --- |
| The scene fades in, before the first beat | 650 to 700 ms |
| A small change (a badge, a second item) | 500 to 650 ms |
| A card arrives that has a title to read | 1000 to 1500 ms |
| A card with several lines to read | 1600 to 1800 ms |
| Something works (a spinner turns) before it finishes | 1600 to 2300 ms |
| The payoff, before the loop turns | 2900 to 3600 ms |
| Scene faded out, before the reset; after it, before fading in | 550 ms; 400 ms |

A first cut is nearly always too slow: a viewer reads a short card faster than its author expects. Two beats never land in the same frame unless they are one event (a change is accepted and the request it answers closes). When a list fills, stagger its items 550 to 650 ms apart. A line never reaches a card before the card is there. One drawn from a card already on the stage toward the arriving one can switch with it, as in the template: it draws for 0.75 s and lands after the card. One that leaves the arriving card, or lights it from elsewhere, takes its own state field, put about 150 ms after the card's, with no mark.

## What moves, and what never does

- Animate only `opacity`, `transform` (and `translate` / `rotate` / `scale`), `stroke-dashoffset`, `offset-distance` for a token riding a path, and colours. Two exceptions: the kit's `Collapse`, which animates a row's height so what follows moves with it, and `clip-path: inset()` for a wipe across a small shape (a bar filling, a trace being drawn). Text never wipes in: it fades, with a delay timed to whatever reaches it.
- One property has one mover. A CSS animation on a property overrides its transition, and when the animation stops the value snaps. An idle bob and a move into place go on two properties (`translate` and `transform`) or on two nested elements.
- An inline `transitionDelay` applies to every property in the transition. To delay one of them, write the delay in that property's entry in the SCSS.
- A selection, a focus or a playhead moves the way the product's does. A focus outline that the product toggles at each stop is toggled at each stop, never slid between them.
- A value that changes keeps its cell: stack the old and the new in one grid cell and crossfade (`.swap`), so nothing beside it shifts. The cell is as wide as its widest value.
- Whatever appears stays mounted and is switched by state, so it leaves the way it came. A conditional render (`{on && <X />}`) pops in and cannot animate out.
- Endless motion (an orbit, a drifting row) is a CSS animation on an element **inside** the stage; the stage then pauses it off screen and stills it under reduced motion without any code of yours. Under reduced motion each element shows its resting style, so set that to what the poster shows ([layout.md](layout.md#stillness-reduced-motion-off-screen-hidden-tab)).
- A drifting row holds two copies of its content and moves by exactly one copy's width. Each copy ends with trailing padding equal to the gap between items, or the loop jumps at the seam. Fade its ends with a mask; where it fades on two axes, combine the masks with `mask-composite: intersect`.
- Motion values and every style shared by all instances live in the SCSS. A value that differs per instance and that the stylesheet reads (an arm's angle from its index, a part's accent) goes inline as a custom property, cast at the call site: `` style={{ "--angle": `${i / n}turn` } as CSSProperties} ``. The keyframes start from it, and the reduced-motion still keeps it.
