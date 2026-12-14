# The review loop

Run every command below before you report. Each prints `PASS` and `FAIL` lines and exits 1 on a `FAIL`. For each `FAIL`: fix it, then rerun **the same command**. Then go down the checklist at the foot of this page.

Run one command at a time and read every line it prints, unfiltered: a count through `grep -c` once hid a `FAIL`. Leave the files alone while a command runs, since the dev server reloads the page on a save and the run fails on the reload.

```sh
C=<this skill>/scripts/scene-check.mjs                          # Node 22 or later
U=<page URL>                                                    # the page the scene is on, on the running dev server
S='<selector>'                                                  # the scene's stage, or any element that holds it
M=<beat>:500,<beat>:800,<beat>:600                             # measure: every beat; each wait 500 ms or more, and under its hold
P=<beat>:300,<beat>:1600                                        # shots: each wait at most its hold minus 1000 ms
O=<shots folder>                                                # one git ignores
```

The script starts its own headless Chrome (set `CHROME_PATH` if Chrome is not in the usual place) at 2x density and needs the dev server running. `--phone` runs any command at 390px. `--stage` takes the first stage (`[data-ss-stage]`) at or inside the selector, so on a page with several scenes pick a selector only yours matches (the section's `aria-labelledby`, the scene's own class: `'[class*="_pulls_"]'`).

| # | Command | Checks |
| --- | --- | --- |
| 1 | `node $C shots --url $U --stage "$S" --marks $P --out $O --name <scene>` and again with `--phone` | Saves a picture per beat. **Open and read each one**, and check it shows the beat in its name. |
| 2 | `node $C zoom --url $U --stage "$S" --mark <beat>:<wait from $P> --rect x,y,w,h --out $O/<scene>-zoom-<what>.png` | A 4x close-up of a part of the stage (`rect` in stage pixels as drawn). One per kind of card. |
| 3 | `node $C measure --url $U --stage "$S" --marks $M` and again with `--phone` | At each beat: cards overlapping or cut, text cut, glyphs off their line, ragged text edges, lines detached or crossing, sideways scroll |
| 4 | `node $C loop --url $U --stage "$S" --seconds <one loop + 5> --looping` | Frame timing over a whole loop, that the loop comes round, and that the kit warns of nothing (a loop seam) |
| 5 | `node $C still --url $U --stage "$S" --out $O/<scene>-still.png` | Reduced motion: nothing moves, and the still shows the finished picture. Open the picture. |
| 6 | `node $C pause --url $U --stage "$S"` | The scene stops off screen and resumes on it |
| 7 | `node $C scroll --url $U` | Only when you changed the page around the scene: scrolling holds 60 fps, no sideways scroll |
| 8 | `node $C page --url $U --out $O/page.png` | Only when you changed the page around the scene: the whole page in one picture. Open it. |

The two wait lists differ because `shots` and `zoom` capture about 0.7 s after the wait and `measure` reads at once (SKILL.md, step 5). Each `measure` wait is 500 ms or more, so a card still arriving has passed half opacity; a card under half opacity is not counted, and the lines that end on it read as detached.

Under `--phone`, each `measure` line prints the layout it measured, and `shots` prints it once; it should say `compact`. A run that says `wide` measured before the stage switched: rerun it.

A scene that plays once (`play="once"`): run `loop` without `--looping`, with `--seconds` a little over its length.

A scene that only comes to the front when some copy is scrolled to (a deck of cards that deals one forward as its section arrives): add `--anchor '<that copy's selector>'` to every command.

## What a FAIL means, and the fix that worked

| FAIL | Cause | Fix |
| --- | --- | --- |
| `--url is required` | No page given | Pass the scene's page on the dev server |
| `the mark "x" never came` | The script has no `act.mark("x")`, the selector found another scene's stage, or the scene is not on screen | Mark every beat; narrow `--stage`; add `--anchor` for a scene that needs its copy in view |
| `the mark "x" never came` or `Inspected target navigated or closed`, on the first run after an edit | The dev server reloaded the page or remounted the scene during the run; the checker finds the stage once per wait and kept watching the old one | Rerun once before changing code |
| `"x:1500" waits past the beat` | The settle time is longer than the beat holds, so the shot or measure saw the next beat | Use a wait shorter than the `act.wait` after that mark |
| `the stage is 0x0px` | The preview wrapper gives the scene no width | Use the wrapper in [structure.md](structure.md#seeing-it) as written |
| `nothing answers at …` | The dev server is not running, or the URL is wrong | Start it, or fix `--url` |
| `no [data-card] is showing` | Cards built by hand without the mark | Use `Card` from `pieces.tsx`, or add `data-card=""` |
| `cards overlap by WxH` | A card is taller than you assumed, or two share a place | Move the lower one down by the overlap plus 8px; or put both in one flow |
| `cards closer than 6px` | Same, nearly | Leave 8px or more |
| `card cut by the stage's edge` | The stage is too short or narrow for its tallest moment | Raise the stage's `height` (or the `compact` one); on a phone, fold an older piece away earlier |
| `text cut with no ellipsis or fade` | A line of text is wider than its box | Shorten the words to fit; only a message's body may fade (`mask-image`), a title gets `text-overflow: ellipsis` as a last resort |
| `glyph Npx off its text line` | An icon sits in an inline box with a line-height | Make the icon's wrapper `display: grid` (or `flex`), and the row `align-items: center` |
| `text edges Npx apart (should be one edge)` | Two lines of a card start at nearly the same x | Put them in the same grid column |
| `rows of a list end on different right edges` | Trailing parts are not in one column | `justify-self: end` in a fixed last column |
| `line's start/end touches no card or anchor` | The path stops in open space, or the card it met moved or shrank | End the path 4 to 6px inside the card; for a name or a mark, wrap it in a `data-anchor` box and end on its edge |
| The same, at a wait under 500 ms, on a line that looks right in the shots | The card is still arriving, under half opacity, so it does not count | Measure at `:500` or later |
| `getTotalLength is not a function` | `data-line` and `data-on` sit on an element that is not SVG geometry | Draw the line as a `path`; check a `div` leader on the shots |
| `two lines cross in the open` | Two paths share a gutter | Move one end, route one behind a card, or delete one and let a piece carry the meaning |
| `the page scrolls sideways` | Something is wider than the phone | Find it with the phone shot; it is usually a fixed `width` in px |
| `N fps: under 58` / `frames over 20 ms` | Something animates layout or paint over a big area | Animate only opacity and transform; no `width`/`height`/`top`/`left`/`filter` transitions; no blur |
| A flat `30.0 fps`, p99 about 33 ms | The headless display is throttled or the machine is loaded (other checker runs, a build), not the scene | Check no other checker is running, rerun `loop` alone, and compare with a scene already shipped on the same machine |
| `the script never came round` | `--seconds` is shorter than one loop | Give it the loop's length plus 5 |
| `the kit warns: loop seam…` | The loop's last state is not its first | End the script with `act.put(initial)` after the fade-out, or make the last beat equal the first |
| `under reduced motion the scene still changes` / `animations still run` | No `poster`, or something moves outside the stage or by its own timer | Set `poster`; move the animation inside the stage and drive it by state or CSS |
| `the still shows no card` | `poster` is the empty state | Make `poster` the finished state, `shown: true` |
| `off screen, the scene keeps changing` / `animations keep running off screen` | The same: motion the stage does not own | The same |
| `pause` FAILs under the note `the page is too short to scroll the stage out of view` | The page has no room below the scene, so the scene never left the screen | Give the page or the preview wrapper 1200px below the scene ([structure.md](structure.md#seeing-it)) and rerun |

## What measure cannot see

A `measure` line with no `FAIL` covers only what it reads, so check the rest on the shots or with a probe in a browser tool.

- It reads cards by `[data-card]` and lines by `[data-line]` with `data-on`. A rider, chip or label without `data-card` is never checked for overlap or for the stage's edge. Its `PASS` line counts the lines it measured: compare that with the lines lit at that beat. A shortfall is a line without `data-on`, or one inside an element under half opacity.
- It skips anything under half opacity, itself or through an ancestor, so a dimmed part goes unmeasured.
- It finds cut text only in an innermost element whose `overflow` is not `visible`. Text spilling out of a flex child is not seen: probe `scrollWidth > clientWidth` on the card's children.
- It checks a glyph against its text only in a row laid out with `align-items: center`, and the right edges of a list only on an element marked `data-rows`.
- A dashed line or a pulse whose dash is shorter than its path never closes: compare `getTotalLength()` with its `stroke-dasharray`.

## The checklist: rough edges every scene so far had to clear

These all happened while shipped scenes were built. `measure` catches some; the rest only your eyes on the shots do. Tick every line.

**Cards**

- [ ] No two cards touch or overlap at any beat, wide or phone. (A card two lines taller than planned sat on the row under it.)
- [ ] A card that shrinks or grows leaves nothing stranded: no line left hanging in the gap, no neighbour pinned to where its edge used to be. (A card lost a line on its last state; the line under it was left floating.)
- [ ] Nothing important is cut by the stage's edge or its fade.
- [ ] The stage has no empty band or corner at any beat; if it has, add the quiet pieces the story implies or shrink the stage.
- [ ] On the phone the tallest moment fits, and the last frame shows the payoff.

**Inside a card**

- [ ] Every glyph is centred on its text line (zoom to see). (A status glyph sat 2px low; a severity chip 1px low.)
- [ ] All text in a card starts on one left edge; trailing things end on one right edge. (A row's state badge sat 3px left of the age under it.)
- [ ] No title is cut mid-word: rewrite it shorter. (A row read "The window is read before th…".)
- [ ] Identifiers the product shortens show in their shortened form, not a long name clipped by its box.
- [ ] A value that changes (a status, a count) swaps in its own cell and nothing beside it jumps; where the old value was wider, the gap it leaves is closed or hidden. (A status's "Done" left a hole before the name after it.)
- [ ] Badges are a faint fill of their hue with an icon; no ring, no coloured edge.

**Lines**

- [ ] Every line starts and ends on something, at every beat it is drawn.
- [ ] No two lines cross where both can be seen.
- [ ] No line starts from a card's computed bottom edge; it starts inside the card. (A trial scene hung its lines from `ROW_BOTTOM = 84`.)
- [ ] A line to a name or mark stops a clear 10 to 14px short of it.
- [ ] Circles are true circles; nothing riding a ring collides with a card beside it or with another rider at any point of the turn. (Riders on two orbits met; chips on the outer ring ran over the side panels.)
- [ ] A dot at a line's end near the stage's edge is not half-faded by an edge mask.

**Sense**

- [ ] Every message card stands on one side: the party it names and its face are the *other* party, and "To"/"From" agree with who sent it. (A trial scene showed both sides' cards as "To".)
- [ ] The same item carries the same name, number and state everywhere on the page.
- [ ] For a new scene, the head comment holds the idea (the world, every concept with its verdict, the pick), and the stage shows the pick, not a layout of another scene.

**Time**

- [ ] Each card can be read before the next thing happens, and nothing waits longer than reading it takes (see the holds in [motion.md](motion.md)).
- [ ] The loop's reset is never seen: the scene fades out, resets, fades in empty.
- [ ] Nothing pops: every piece that appears also has a way to leave, because it stays mounted.
- [ ] The first second is not blank for long, and the poster frame tells the story alone.

**Page**

- [ ] The project's typecheck, lint and format commands pass after your last edit.
- [ ] Inline custom properties only for a per-instance value the stylesheet reads ([motion.md](motion.md#what-moves-and-what-never-does)), no new colour outside the palette, no caption explaining the scene.
- [ ] Every beat reads in both colour schemes, every colour a site token or a mix of two ([parts.md](parts.md#the-look)).
- [ ] A temporary preview route is gone: `git diff` of the routing file is empty.
