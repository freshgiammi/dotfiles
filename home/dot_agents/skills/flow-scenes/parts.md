# Parts: the product, redrawn

A scene is made of the product's own components, redrawn for the site with the product's real values. A site usually cannot import the app's components (another bundler, another alias root, app state they need), so it keeps one parts file (`parts.tsx` and its styles) where each part is redrawn once and every scene imports it. Reuse before building: a part that exists is used whole, never rebuilt smaller beside it.

## Adding a part

1. Find the product's component and read its `.tsx` **and** its styles. Read the real file; do not draw it from memory.
2. Copy its anatomy: the order of its parts, its grid or flex, its gaps and paddings in px, its icon set and icon names, sizes and weights, its words.
3. Translate its tokens to the site's palette, once, in a table you keep in the parts file's head comment. The shape of that table:

   | App token | Site |
   | --- | --- |
   | default / subtle / muted text | the site's ink, dim ink, faint ink |
   | success / warning / danger / info | the site's same four, or the app's hex where the site lacks one |
   | default / subtle border | the site's line and soft line |
   | a raised surface | `--scene-raised` (`pieces.module.scss`) |
   | the type scale's small steps | their px sizes, copied |
   | a badge's fill | `color-mix(in srgb, <its tone> 14%, transparent)`, text in the tone, no border |

4. Give the part a doc comment naming the product component it redraws.
5. A state that changes gets every value drawn at once, stacked in a `.swap` cell, the one showing marked `data-shown` (the template's `Badge`).
6. Where the site can import a piece of the product cheaply and safely (its logo mark as a plain SVG component, its icon package), import it by path instead of copying.

Parts that recur in flows: a list row (mark, title, state badge; a meta line under it), a state badge, a person's or service's mark, a request or item card (as its hover card shows it), a message card, a child row in its parent's overview, a status chip, a finding or comment row, a composer field.

## Words and data

- **The product's words only**: the names its glossary or interface uses, with their capitals. A word the product retired stays out.
- State words are the product's own, copied from its source ("Changes requested", "In Progress", "Waiting on you").
- Titles read like real work, in the product's mood (imperative for tasks: "Fix the stale usage limits"). An identifier the product shortens (a branch, a hash, a path) shows already shortened, as the product shows it.
- Write titles **to fit**: a title cut to "The window is read before th…" reads as a mistake. Shorten the words until the whole title shows at the card's width; only a message's body line may fade out at the right. The shorter words stay true: check them against the product's docs.
- Code that may wrap breaks between its arguments, never inside one: wrap each argument in an `inline-block` span.
- **A message is seen from one side.** A message card names the *other* party: "To X" in the sender's view, "From X" in the receiver's, and its face is that other party's mark. Pick whose side the scene stands on and keep it: two cards that both say "To" are two different views shown as one.
- One name, one thing: the same item, key and number mean the same object in every scene on a page.
- No captions, taglines or labels that explain the scene. If a fact matters it is a row, a badge or a state inside a piece.

## The look

`template/pieces.module.scss` opens with `.look`: the scene's own variables (`--scene-ground`, `--scene-raised`, `--scene-panel`, `--scene-line`, `--scene-line-soft`, `--scene-accent`, `--scene-ink`, `--scene-faint`, `--ease-out`) read from the site's tokens. Map them there once; every piece reads only these. Every colour is a site token or a mix of two site tokens, so it follows the site from dark to light; a mix with a fixed grey reads in one scheme and vanishes in the other. Where the site has a token for a raised surface, use it.

- State is a coloured glyph or a badge with its icon, on the element that has it. A faint fill of the hue, never a ring; no coloured left edge.
- Rows line up: trailing things (time, state, counts) end on one right edge; text in a card starts on one left edge.
- The quiet step back for background pieces is `Card quiet` (62% opacity, panel surface), not a new colour.
