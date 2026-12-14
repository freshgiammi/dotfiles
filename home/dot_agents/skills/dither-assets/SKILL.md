---
name: dither-assets
description: Bake ordered-dither (Bayer) PNGs from a project's manifest — threshold masks, figures drawn from a coverage function, pictures reduced to a few tones — and compare PNGs pixel by pixel. Use when a static dithered image must be made, re-baked, or checked against a reference.
---

# Dither assets

One script, `scripts/dither.mjs` in this skill's folder: plain Node, no dependencies, no browser. The project owns its **manifest** (a JSON array, one entry per PNG) wherever it keeps assets; the skill holds no project's data.

```sh
D=~/.claude/skills/dither-assets/scripts/dither.mjs
node $D bake <manifest.json> [--out-dir <dir>] [--only <out>...]   # paths in the manifest resolve from its folder
node $D compare <a.png> <b.png> [<a.png> <b.png> ...]              # "N pixels differ: <b>" per pair; exit 1 when any N > 0
```

## Make or change an asset

1. **Write the entry** in the manifest (kinds below). A new project starts its manifest beside the assets it produces.
2. **Bake to a scratch dir first**: `bake <manifest> --out-dir "$(mktemp -d)" --only <out>`.
3. **Read each baked PNG back** (open the image) and `compare` it against the committed file or the reference it must match.
4. **Bake in place** with `--only` the entries you changed. **Done when** every changed PNG is read back, every one with a reference compares at 0, and `git status` shows only the files you meant to change.

## Manifest kinds

Every entry has `kind` and `out`; `matrix` (2, 4 or 8, default 4) is the Bayer side.

| Kind    | Fields                                                    | Result                                                                                                                          |
| ------- | --------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| `level` | `size`, `ranks`, `cell` (default 1)                       | a white mask, `size` px square, lighting the dots whose rank is under `ranks` (of `matrix²`), each dot `cell` px; transparent elsewhere |
| `field` | `module`, `export` (default `default`), `cells`, `lit`, `ground` | `cells` px square, one px per dot: `lit` RGB where the coverage beats the dot's rank, `ground` RGB elsewhere                    |
| `image` | `image`, `crop` (`[x, y, w, h]`), `cells`, then `palette` or `levels` (default 6) | the picture box-averaged to `cells` square; with `palette` each dot is the nearest palette colour or black (flat art), otherwise each channel is dithered to `levels` steps |

A `field` module exports a function `(u, v) => coverage`, with `u` and `v` from -0.5 to 0.5 at each dot's centre (`v` grows downward) and coverage clamped to 0–1.

## The rule

A dot at column `x`, row `y` (row 0 at the top) takes the recursive Bayer rank `r` of `(x mod n, y mod n)`, where the lowest bit of the coordinates weighs most. It is lit where `coverage × n² > r`. A runtime shader with the same rank formula draws the same dots when its rows also count from the top; one that counts from the bottom (WebGL's `gl_FragCoord`) matches only over a vertically flipped source.

## Gotchas

- Baking re-encodes the PNG, so an unchanged image can come back with new bytes and identical pixels: bake with `--only`, and let `compare`, never the diff, judge an image.
- An `image` bake is a box average; a browser's canvas resampling is not, so pictures first shrunk elsewhere differ by a few pixels. Keep the committed file unless the new look is wanted.
- Show a baked asset at one image pixel per dot with `image-rendering: pixelated`.
