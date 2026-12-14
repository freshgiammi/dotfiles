# Layout, lines, the phone, stillness

## Placing pieces

- Work in the stage's own pixels. Give every card `left`, `top` and `width`; let its height come from its content.
- Keep a gutter of at least 12px between a card and the stage's edge and at least 8px between two cards. `measure` fails anything closer than 6px or overlapping.
- Heights are not known until fonts load, so **never** rely on a card's bottom edge: stack downwards with room to spare, and measure (`measure` prints overlaps in px) before tightening.
- A card that changes height (one that loses a line when its state changes, a list that opens) must not be what something else is pinned under at a fixed `top`. Either put both in one flow (a grid or column with `Collapse`) or leave the worst-case room.
- A piece that moves between beats covers its lines' ends, and any backdrop trace that meets it, in every position it takes. Measure and shoot the beat where it stands apart as well as the one where it rests.
- Parts that lock together into one object carry `data-card` each while they stand apart. Once joined, one box around them carries it instead, or `measure` reports the joined parts as overlapping.
- A card meant to run off the stage's edge carries `data-bleed`, and `measure` lets it.
- Fill the stage. An empty corner or a void under a list reads as unfinished: add the quiet pieces the story implies (the same flow happening elsewhere, at `quiet`), or shrink the stage.
- Beside copy, centre the copy and the scene on each other; the stage's top and bottom gutters stay even.

## Lines

A line is an SVG path in stage pixels, drawn with `Line` (`template/pieces.tsx`).

- **Start and end on a card's edge or on an anchor**, never in open space. To be safe against a card's height, end a line a few px *inside* the card: the card covers the extra, because the `<svg>` comes before the cards in the markup. A halo round an anchor (a ground-coloured `box-shadow`) paints over the line's first pixels, so the line looks detached while `measure` passes: end the line on the halo's outer edge, or drop the halo.
- A line that leaves a card downwards starts **inside** the card (its `top` plus 30 or so), not at a bottom edge you computed: the bottom is wherever the fonts put it, and a constant like `ROW_BOTTOM = 84` is a guess that breaks when a title wraps. Put the `Knot` on a side whose position you set (left, right, top).
- Leave a card through the middle of a side, at a `Knot`; arrive at the middle of the other card's facing side.
- Between two columns, use one S-curve: `M x1 y1 C mx y1 mx y2 x2 y2`, with `mx` halfway. Straight runs are `H` and `V`. A corner is `Q` with a 12px radius: `H 398 Q 410 110 410 122 V 250`.
- **Two lines never cross in the open.** If they would, move one's end, route it behind a card, or drop the line and let a piece say it (a child's answer is a message card in its parent, not a second line).
- Branches leave a trunk at a junction. Draw the trunk once, mark the junction (or the rail the branches hang from) `data-anchor`, and start each branch there. Two paths that retrace one curve to a fork read to `measure` as crossing.
- A skewed piece keeps only the middle of each slanted side in place, and its footprint widens by the skew. A line ends at the middle of the side.
- A line to a name or a mark stops short of it: put `data-anchor` on a box around the name with 14px of padding on the line's side, and end the line on that box's edge.
- Colour by `tone`: `main` (accent) for the story's own flow, `hub` (faint ink) for what the hub sends, `quiet` for background pieces.

## Rings

When the idea has rings (an orbit, a dial, a turntable):

- Circles are circles: a ring is an element with `border-radius: 50%` or an SVG `<circle>`, never a rounded rectangle or squircle path.
- What rides a ring sits on an **arm**: an element centred on the hub that turns about it (`rotate`, a linear CSS animation), with the rider at the arm's end counter-rotated so its text stays upright. A radial line is a child of the arm, so it turns with what it joins.
- Riders on two rings that turn at different speeds meet; turn both rings together, or space the riders so no two ever share an angle, and check the whole turn, not one frame.
- On a small ring, a full row overlaps its neighbours: use a compact form (the mark and the state, no title) and keep titles for the outer ring or a side panel.
- Compute the fit before placing cards. A chip of width `w` and height `h` riding radius `R` sweeps a box `2R + w` by `2R + h`. To clear the ring inside it, `R` is at least that ring's radius, plus the radius of that ring's riders, plus the gap, plus `w / 2`. When the sweep does not fit, shorten the chip or move the cards; a ring shrunk to fit makes its riders collide.
- Start the arms off the angles where lines leave the hub. Under reduced motion every rider rests at its starting angle, and one that starts on a line's angle rests on the line.

## Backdrops

A generated backdrop (traces on a board, a grid of marks, a field of paths) keeps out of what the story uses. Give the generator keep-out boxes: each card grown by 12 to 28px, each line's corridor, each label. It drops any trace that enters one, and the backdrop is drawn behind the lines.

A quiet piece over a backdrop is dimmed on its children, not on its card: `Card quiet` lowers the card's own opacity, and the backdrop then shows through its surface.

## The phone

The `compact` design is 358px wide and is a **recomposition, not a squeeze**: the same pieces, laid out again.

- Two columns become one. Use a grid column of `Card`s without `at`, each inside a `Collapse`, with `margin-bottom: 8px` on the card so the gap folds with it (`Compact` in `template/scene.tsx`).
- A phone has less height than the story has pieces, so older pieces fold away as newer ones open (`open={scene.request && scene.result === null}`). Decide the fold from the state, and check the tallest moment still fits the stage.
- Lines mostly go: a column's order carries the sequence. Keep a line only where it is straight and short.
- Rings shrink (smaller radii as CSS variables in a `.scene [data-ss-stage][data-layout="compact"]` rule) and what sat beside them moves under them.
- Keep the type sizes. A phone design with smaller text has been squeezed.
- Branch on `layout === "compact"` in the staging for structure, and on `[data-layout="compact"]` in SCSS for sizes.

## Stillness: reduced motion, off screen, hidden tab

The kit's `Stage` owns all three, and they hold as long as you follow two rules:

1. **Give the stage a `poster`** that is the finished, most telling state. Under reduced motion the stage shows it and turns off every transition and animation inside it, so each element shows its resting style, the one its rule gives it with no animation running. Set that style to what the poster shows: a rider at its own angle, a token in transit hidden, a pulse's dash hidden.
2. **Keep every moving thing inside the stage element**, and move it by state or by a CSS animation. No `requestAnimationFrame`, `setInterval` or `<canvas>` loop of your own: the stage cannot pause what it does not own. Off screen or in a hidden tab the stage stops the script and sets `data-offscreen`, which freezes CSS animations inside it.

Anything on the page **outside** a stage that moves (a scroll-triggered fade) needs its own `@media (prefers-reduced-motion: reduce)` rule that shows the end state with no transition, and must animate only `opacity` or `transform`.
