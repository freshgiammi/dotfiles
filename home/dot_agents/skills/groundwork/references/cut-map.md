# Cut map

One data object feeds both renderers: the `visualization.page` template for trama and the terminal renderer for Claude Code and other CLIs. Fill it once, then render it without retyping any number.

## Data

```json
{
  "feature": {
    "label": "PR 123",
    "url": "https://github.com/acme/app/pull/123",
    "total": 12000,
    "target": 40
  },
  "slices": [
    {
      "ref": "#101",
      "short": "Parser fix",
      "url": "https://github.com/acme/app/pull/101",
      "title": "Fix the parser crash on empty input",
      "verdict": "ready",
      "lines": 1200,
      "estimate": false,
      "note": "Live on main: removes the crash on empty input"
    }
  ],
  "stays": {
    "ref": "123",
    "title": "The feature itself",
    "note": "Turns everything on: the switch, the UI and its migrations"
  },
  "decision": "Cut #101 now (10%). Say go for slice 2 to reach the 40% target."
}
```

| Field | Meaning |
| --- | --- |
| `feature.label`, `feature.url` | The feature's name and link. `url` is optional. |
| `feature.total` | Changed lines in the feature against its base: additions plus deletions. |
| `feature.target` | Percent of those lines to take out, or `null` for no target. |
| `slices[].ref` | Short identity: PR number, slice number or commit. |
| `slices[].short` | Axis label in the charts. Keep it to one or two words. |
| `slices[].url` | Optional PR link for the page and CLI. |
| `slices[].title` | The slice's name in one line. |
| `slices[].verdict` | One of the six values below. |
| `slices[].lines` | Changed lines this slice takes out of the feature, measured on the same baseline as `total`. |
| `slices[].estimate` | `true` when `lines` is an estimate. The label takes `~` and the bar is faded. |
| `slices[].note` | One clause on what main gains, or why it is held or stays. |
| `stays` | Optional card for what remains in the feature. Its lines are the remainder after every cut slice. |
| `decision` | Optional recommendation line under the map. Quote only shares the map shows. |

### Verdicts

| Verdict | Label | Counted as cut | Page tone and icon | CLI glyph |
| --- | --- | --- | --- | --- |
| `ready` | Ready | yes | success, `check` | `✓` |
| `needs-go` | Needs go | yes | accent, `circle-half` | `◐` |
| `open` | Open | yes | accent, `git-pull-request` | `↗` |
| `merged` | Merged | yes | important, `git-merge` | `●` |
| `held` | Held | no | warning, `prohibit` | `✕` |
| `stays` | Stays | no | muted, `git-branch` | `↳` |

Order `slices` the way the cuts would land: Ready first, then Needs go. That order sets the stages in the size chart and the rows in the bar chart. Held and stays slices keep their cards but add no bar or chart stage. When the map is redrawn after landing, change the landed slices to `merged`, open PRs to `open`, and replace estimates with measured `lines`.

## Page renderer

For a harness that draws `visualization.page`, open [`cut-map.html`](cut-map.html), replace only the `DATA` object at the top of its script with the map's data, and wrap the whole file in one `visualization.page` fence. Run `page_check`, read the picture, and fix any warning before sending. The HTML carries its own CSS, charts, band, cards and decision strip; leave everything below `DATA` unchanged.

## CLI renderer

For Claude Code and other terminal harnesses, write the data to a scratch JSON file and run:

```bash
node ~/.agents/skills/groundwork/scripts/cut-map-cli.mjs <path-to-data.json>
```

Print its stdout in one fenced text block so the bars keep their alignment. With no path or `-` it reads stdin. It prints plain text; `--color` forces ANSI colour where the terminal supports it, and colour turns on by itself only when stdout is a TTY. Every state also has a glyph, so the layout reads the same without colour. The block is 78 columns wide.
