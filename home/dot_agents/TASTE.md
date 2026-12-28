# Taste

What I like and don't like in interfaces, mockups and the copy in them. These are rules, not suggestions: they bind every repo, every design, every mockup. When a rule and a habit disagree, the rule wins.

## Copy

- **No explanatory captions.** No muted line under or beside a list, card, panel or section that explains it, reassures about it or restates it ("The app enforces every barred line.", "Esc closes it. ⌘J opens it on any page.", "13 models; scroll for the rest."). Other names for it: footnote, helper text, supporting text, fine print, the opposite of an eyebrow. If the fact matters, it goes in the element itself: a row, a label, a chip, a state.
- **No taglines.** No intro sentence under a heading, no line describing a section or a board. A heading stands alone.
- **No scope tails on labels** ("tokens, every harness", "by model, all providers"). Let the layout carry scope: a toggle beside the figure it filters.
- **No status words for nothing happening** ("Ready", "Idle", "All good") when nothing needs saying.
- **No hard-coded lists of things in prose** ("X and Y report no limits yet"): derive from data, or say nothing.
- **One name, one number.** A name means one thing on every surface; a second concept gets a second name. A count shown in several places (a badge, an overview widget, the page itself) is the same number, read from one shared source.
  Why: the same queue read one number on one surface and another elsewhere, under one name.
  <!-- 2026-11-25: "taxonomy and info seems out of sync with home widget"; "i cant see 19 waits for you in queue and 1 in home" -->
- **Show, don't narrate.** No block of reasoning beside a mockup, a design page or a report. A frame gets a label of a few words; a tradeoff is a mark on the frame, a row in a table or a before/after pair; the rest is left out. Text is the last way to convey something, never the first.
  Why: "i absolutely hate how you dump your reasoning as texts blocks. be smarter about how info can be conveyed, you don't need to use this much text always".
  <!-- 2026-12-09 -->
- Copy stays plain: no em dashes, no filler, no clipped comma-chained fragments.

## Layout

- **No big-number stat rows.** No KPI tiles, no display-size numerals over captions at the head of a section. A count is small text beside a heading or inside the list it counts.
- **One way in per action per surface.** No second button, menu row or hover action for something the surface already offers.
- **Design for ten times the data.** Lists and legends hold tens of providers and hundreds of items: rank, fold the rest, filter.
- **Long text is folded, not dumped.** A long body of text on a settings or detail page opens on demand; it never sits at full size in the page.
- **Nothing the request didn't ask for.** No new label, badge, mark, line or band beyond what the change needs. A fix to data or logic adds no UI unless asked.
- **No chrome for its own sake.** No band, bar, fade or divider added just to frame content, and no layout bent around a control (a column padded to clear a close button).
  Why: "ugly"; "looks a bit funny".
- **Rows line up.** Trailing metadata (time, state, counts) sits in a fixed-width column so every row's trail starts at the same x, and long text is capped before it reaches the trail.
  Why: "too much unevenness".
- **Every mark sits on its line's centre.** An icon, badge, button or dot beside text centres on that text's first line, and every element in a row shares one centre line, whether the text wraps or not. Pinning a mark to the top with `flex-start` and a pixel nudge is a defect: give its box the line's height (`1lh`) and centre it there. Measure the centres of the icon, the badge and the first line of text before calling it done; they match to the half pixel.
  Why: an alert's warning icon sat 3px above its badge and its text, and it is a miss that keeps coming back.
  <!-- 2026-12-04: "misaligned. this is something you often miss, so make sure you learn this lesson" -->
- **Reuse before building.** A job the product already has a component for uses that component, with its full set of options, never a new parallel one or a reduced copy. Before drawing anything, find where the product already shows that kind of thing (a list item, a chart, a ring, a card) and match it 1:1: the same component, the same tokens, the same spacing.
  Why: new surfaces kept inventing their own look beside the one the product already had.
  <!-- 2026-12-06: "it didn't design the items 1:1 compared to how they're in [the app]. And also i think wrong tokens"; "the rings are not on brand with us" -->
- **Icons at one end.** A pill, chip, row or button carries its icon at one end only, never one leading and another trailing. A second mark (a project's face, a state) overlays the first on its corner, at most, inside the first mark's box and never bleeding past the element's edge.
  <!-- 2026-12-01: "don't place icons on each end generally ... overlay at most"; "dont bleed out the chip" -->
<!-- all added 2026-11-25 from corrections in recent PR threads -->
- **Selecting never moves anything.** A list of steps, filters, tabs, groups or facets keeps the same rows in the same order whatever is picked; an empty row stays and shows 0. A container whose content switches (a preview, a tab body, a panel) keeps one height across its choices. Only counts and the selected state change.
  Why: "items keep appearing and disappearing and the list is never fixed"; "you let items shift when stuff is selected/unselected".
  <!-- 2026-11-25: "WHY DO YOU CONSISTENTLY FUCK UP THIS THING TOO WHERE YOU LET ITEMS SHIFT WHEN STUFF IS SELECTED/UNSELECTED" -->
- **No inert counts in a header.** A count or name for a subset (a group, a state) beside a heading is a control that shows that subset, built from the project's own toggle or segmented component, or it is not there. Every control in a header row sits on the row's centre line, never on the text baseline.
  Why: text that looks like a control but does nothing is a dead end, and baseline alignment puts controls off-centre beside text.
  <!-- 2026-11-25: "why did you create these useless, misaligned and unclickable text elements?" -->
- **An overview widget is a preview card.** A widget that stands for another page on an overview or dashboard is a raised card in the project's card style: its total, a switch between its groups, the first few items (three by default) drawn with the full page's own row component, and a button to the full page. Never a one-line strip, and never the full list again.
  Why: "this widget should only be a rich preview of main items, not the whole list"; "should still be a card with a way to go to the page"; "no reason this should be a tiny element".
  <!-- 2026-11-25 -->
- **Prevent before you warn.** When the product already knows an action can't run, or what it will cost, the control says so before the press: it is disabled with its reason on hover, or a small badge beside the thing names the cost ("Pauses 6 agents"). An error after the press is only for what couldn't be known before it, and a cost already on show needs no second confirmation unless the action destroys something.
  Why: a refusal the product could foresee wastes the press, and every warning added to the page is clutter.
  <!-- 2026-12-23: "being contextual helps, as well as preventing beforehand (so that we don't have to clutter the UI with additional warning elements)" -->
- **A refused form answers next to the form, never in a toast.** A refusal of one field's value is that field's error line, under its control; a refusal of the whole submit sits beside the submit button. It stays until the person edits what it is about or the next answer replaces it, and the form stays open with what was typed. A toast is for an action with no form to answer in.
  Why: the toast covered the page far from the field it was about, and vanished before it was read.
  <!-- 2026-12-04: "give these feedbacks next to the form (below input, button, etc) rather than toast" -->
- **Work in flight always shows, and the showing survives.** Every action that runs asynchronously (an install, an update, a removal, a switch that writes, a send) shows it is working from the click until it lands: the product's spinner on the control that started it, and a working state on the thing it changes, wherever that thing is drawn (its page, its row in a list, its search hit). The state lives outside the page that started it, so leaving and coming back still shows it, and a failure that lands while the person is away is still there when they return. Never a silent wait, never a state that vanishes on navigation.
  Why: "i see that you generally don't do loading/working stastes so always remember that when these kind of operations are running (usually async) the user must always have some degree of visual feedback (consistent, and persistent, never to be lost)".
  <!-- 2026-12-11 -->

## Colour

- **No coloured left edges or ribbons** on cards or rows. Colour the glyph or the label, or add a dot.
- **No tinted rings.** Badges, pills, state cards and bands are a faint fill of their hue, never a border in the same hue.
- **State reads at a glance.** A kind or state (reads, edits, failed) is a coloured glyph, or a badge that always carries its icon; never plain words that get lost in a row.
  <!-- 2026-11-25: "badge can go below time and get an icon" -->
- **An error is a quiet line, not a box.** It is the product's alert component in the row it is about: a small coloured icon, then text in the normal colour. No fill, border or band around it.
  <!-- 2026-12-23: "the way the alerts/errors are presented is bad" -->
- **State sits on the element that has it, never on its container.** A failed item is marked on its own row; the group, fold or section holding it stays plain.
