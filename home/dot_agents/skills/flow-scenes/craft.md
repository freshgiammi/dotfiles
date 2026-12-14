# Craft

The still-frame and story rules every scene is held to. Values for timing and placement live in [motion.md](motion.md) and [layout.md](layout.md); this page is the judgement around them.

## Restraint

- **Count the real strings:** the thing acted on, what is typed, the result; usually 3 to 7 per scene. Everything else on a card is a placeholder bar or is left out.
- **Real words where the eye lands, bars at the edges.** A bar in the focal card reads unfinished; a bar in a supporting row is fine.
- **A small card is one line of content:** a mark, a name, a value. A gray bar under a real name reads as noise.
- **Label and value match:** both words or both bars.
- **One number gets to be big;** the rest are lines.
- **Placeholder widths vary** row to row (60, 45, 70, 52%).
- **Say it once.** The signal appears on the piece it belongs to, not echoed on every card.
- **Simplify before polishing:** the fewest pieces and strings that explain the product, then borders and badges only where earned.
- **The heaviest marks sit on what the story is about.** Proportion, space and surface make the hierarchy, not more boxes.
- **Space follows the story.** The payoff gets the room; no empty band in the middle while the result is crowded at an edge.
- **Dots, halos and badges sit fully inside their piece's edge.**

## Type

- **Fit the text before sizing the box,** with insets on every side and a line height of at least 1.3 on small text.
- **11 to 15px UI text** at the stage's design size.
- **One family:** the product's. Monospace only for code, identifiers and aligned numbers.
- **Sentence case** unless the real product uses caps; hierarchy from spacing and one weight step.
- **No real headings** in a scene: a card's title is a `div`, so the scene stays out of the page's outline.

## Spacing and alignment

- **Words keep a 12px inset** from a card's edge; bars may bleed, words do not.
- **A fixed `gap` of 8 to 12px between neighbours,** never leftover `space-between`.
- **A title over its subtitle reads as one item:** 4 to 6px between the lines; the air comes from the card's padding.
- **No near-tangents.** Edges 1 to 3px apart read as an accident: line them up exactly or part them by at least 8px.
- **Centre a label on its letters:** `text-box: trim-both cap alphabetic` on a label beside an icon or inside a pill.
- **Nested shapes pad evenly,** and the outer radius is the inner radius plus that padding.
- **Columns line up:** rows of one kind share one grid template with fixed tracks.

## Icons and marks

- **Icons come from the product's own pack** (its icon package, sprite or `Icon` component), at one size and one stroke weight per scene. A hand-drawn glyph never matches its neighbours.
- **Small icons are filled** at 14px and under; thin outlines go wiry.
- **One opaque colour per icon,** faded with `opacity`.
- **The product's real mark, or a plain wordmark.** A letter in a coloured square is an invented logo.
- **An AI feature shows what it does.** A sparkle, wand or purple as the AI colour is stock decoration; the product's own icon is fine.

## Colour

- **One neutral family** for every card; status colours mean status.
- **Five inks and one accent** to start, all from the site's tokens.
- **Quiet is not faint:** check every ink against the real ground in both schemes.
- **The focal piece is lifted the way the product would lift it** (its raised surface, its shadow, a label in the accent), never ringed to point at it.
- **On a dark ground depth comes from a lighter surface,** not a shadow.
- **Nothing translucent overlaps:** stacked pieces take opaque fills.

## Story

- **Pick the shape from what the product is valued for:** how it feels to use (one gesture, the result under it), a flow (a few states told as one object), or what the system does (the consequence lands somewhere else, joined by a line).
- **Beauty decides.** The calmer, better-framed version beats the one with more story.
- **Open on a picture that works as a still;** the first real content is on stage before the first beat.
- **A piece arrives at the beat it pays off,** carrying its content; a card opens full, never as a blank surface for a moment.
- **A changing label changes on itself:** the same element, its words crossfaded; never a second element swapped in.
- **The poster is the frame most people see** (a thumbnail, reduced motion, a screenshot): the beat that tells the story alone, with the result left on stage, never caught mid-change.
- **Cover each moving piece in turn;** if the story reads the same without it, cut it.

## Loops

- **A reset removes what the loop added as one thing,** in one quick reverse stagger or behind the scene's fade, with a seen cause where one exists.
- **Data never rewinds in view.** Snap it back while hidden, or bring the next loop's data in as new.
- **The payoff holds about 2s;** nothing sits still for more than 3s, and the next action starts within a second of the reset.

## Review order

Look at every shot as the most exacting designer you know would, the one who screenshots the one wrong thing and asks "what is this?". Fix the largest visible fault first: framing, then hierarchy, then motion, then polish, and re-shoot after each.
