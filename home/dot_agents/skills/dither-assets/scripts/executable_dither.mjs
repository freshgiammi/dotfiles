#!/usr/bin/env node
// Ordered-dither (Bayer) PNG baker and pixel compare, plain Node with no dependencies.
// Usage: dither.mjs bake <manifest.json> [--out-dir <dir>] [--only <out>...]
//        dither.mjs compare <a.png> <b.png> [<a.png> <b.png> ...]
// Exit: 0 done (compare: no pixel differs), 1 a compare differs, 2 usage or input error.
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, isAbsolute, resolve } from "node:path";
import { pathToFileURL } from "node:url";
import { deflateSync, inflateSync } from "node:zlib";

const fail = (message) => {
  console.error(message);
  process.exit(2);
};

// ---- PNG ----------------------------------------------------------------------------------------------------------

const SIGNATURE = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
const CRC_TABLE = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k += 1) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});
const crc32 = (bytes) => {
  let c = 0xffffffff;
  for (const b of bytes) c = CRC_TABLE[(c ^ b) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
};

/** Decodes an 8-bit, non-interlaced PNG (grey, grey+alpha, RGB, RGBA or palette) to RGBA. */
function readPng(path) {
  const file = readFileSync(path);
  if (!file.subarray(0, 8).equals(SIGNATURE)) fail(`not a PNG: ${path}`);
  let width = 0;
  let height = 0;
  let type = 0;
  let palette = null;
  let transparency = null;
  const data = [];
  for (let at = 8; at < file.length; ) {
    const length = file.readUInt32BE(at);
    const name = file.toString("latin1", at + 4, at + 8);
    const body = file.subarray(at + 8, at + 8 + length);
    if (name === "IHDR") {
      width = body.readUInt32BE(0);
      height = body.readUInt32BE(4);
      type = body[9];
      if (body[8] !== 8) fail(`${path}: only 8-bit PNGs are read (this one is ${body[8]}-bit)`);
      if (body[12] !== 0) fail(`${path}: interlaced PNGs are not read`);
    } else if (name === "PLTE") palette = body;
    else if (name === "tRNS") transparency = body;
    else if (name === "IDAT") data.push(body);
    else if (name === "IEND") break;
    at += 12 + length;
  }
  const channels = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[type];
  if (channels === undefined) fail(`${path}: colour type ${type} is not read`);
  const raw = inflateSync(Buffer.concat(data));
  const stride = width * channels;
  const rows = Buffer.alloc(stride * height);
  for (let y = 0; y < height; y += 1) {
    const filter = raw[y * (stride + 1)];
    const line = raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1));
    for (let x = 0; x < stride; x += 1) {
      const left = x >= channels ? rows[y * stride + x - channels] : 0;
      const up = y > 0 ? rows[(y - 1) * stride + x] : 0;
      const corner = x >= channels && y > 0 ? rows[(y - 1) * stride + x - channels] : 0;
      let add = 0;
      if (filter === 1) add = left;
      else if (filter === 2) add = up;
      else if (filter === 3) add = (left + up) >> 1;
      else if (filter === 4) {
        const p = left + up - corner;
        const [pa, pb, pc] = [Math.abs(p - left), Math.abs(p - up), Math.abs(p - corner)];
        add = pa <= pb && pa <= pc ? left : pb <= pc ? up : corner;
      }
      rows[y * stride + x] = (line[x] + add) & 0xff;
    }
  }
  const rgba = new Uint8Array(width * height * 4);
  for (let i = 0; i < width * height; i += 1) {
    const s = rows.subarray(i * channels, (i + 1) * channels);
    let pixel;
    if (type === 0) pixel = [s[0], s[0], s[0], 255];
    else if (type === 4) pixel = [s[0], s[0], s[0], s[1]];
    else if (type === 2) pixel = [s[0], s[1], s[2], 255];
    else if (type === 6) pixel = [s[0], s[1], s[2], s[3]];
    else {
      if (palette === null) fail(`${path}: palette PNG with no PLTE`);
      pixel = [...palette.subarray(s[0] * 3, s[0] * 3 + 3), transparency?.[s[0]] ?? 255];
    }
    rgba.set(pixel, i * 4);
  }
  return { width, height, rgba };
}

/** Encodes RGBA as an 8-bit PNG, every row unfiltered. */
function writePng(path, { width, height, rgba }) {
  const chunk = (name, body) => {
    const head = Buffer.alloc(8);
    head.writeUInt32BE(body.length, 0);
    head.write(name, 4, "latin1");
    const tail = Buffer.alloc(4);
    tail.writeUInt32BE(crc32(Buffer.concat([head.subarray(4), body])), 0);
    return Buffer.concat([head, body, tail]);
  };
  const header = Buffer.alloc(13);
  header.writeUInt32BE(width, 0);
  header.writeUInt32BE(height, 4);
  header.set([8, 6, 0, 0, 0], 8);
  const raw = Buffer.alloc((width * 4 + 1) * height);
  for (let y = 0; y < height; y += 1)
    raw.set(rgba.subarray(y * width * 4, (y + 1) * width * 4), y * (width * 4 + 1) + 1);
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(
    path,
    Buffer.concat([
      SIGNATURE,
      chunk("IHDR", header),
      chunk("IDAT", deflateSync(raw, { level: 9 })),
      chunk("IEND", Buffer.alloc(0)),
    ]),
  );
}

// ---- Dither -------------------------------------------------------------------------------------------------------

/** The recursive Bayer rank (0 to n²-1) of a cell, row 0 at the top; the lowest bit of the coordinates weighs most. */
function rank(x, y, n) {
  const cx = x % n;
  const cy = y % n;
  let v = 0;
  for (let k = 0; 1 << k < n; k += 1) {
    const by = (cy >> k) & 1;
    v = v * 4 + 2 * (((cx >> k) & 1) ^ by) + by;
  }
  return v;
}

const clamp01 = (value) => Math.min(1, Math.max(0, value));
const matrixOf = (spec) => {
  const n = spec.matrix ?? 4;
  if (![2, 4, 8].includes(n)) fail(`${spec.out}: matrix must be 2, 4 or 8`);
  return n;
};

/** A white mask with `ranks` of every n² dots lit, each dot `cell` px wide; transparent elsewhere. */
function level(spec) {
  const n = matrixOf(spec);
  const cell = spec.cell ?? 1;
  const rgba = new Uint8Array(spec.size * spec.size * 4);
  for (let y = 0; y < spec.size; y += 1)
    for (let x = 0; x < spec.size; x += 1)
      if (rank(Math.floor(x / cell), Math.floor(y / cell), n) < spec.ranks)
        rgba.fill(255, (y * spec.size + x) * 4, (y * spec.size + x) * 4 + 4);
  return { width: spec.size, height: spec.size, rgba };
}

/** A `cells`-square figure from a coverage field, one px per dot: lit where coverage × n² exceeds the dot's rank. */
async function field(spec, base) {
  const module = await import(pathToFileURL(resolve(base, spec.module)).href);
  const coverage = module[spec.export ?? "default"];
  if (typeof coverage !== "function") fail(`${spec.out}: ${spec.module} exports no function ${spec.export ?? "default"}`);
  const n = matrixOf(spec);
  const size = spec.cells;
  const rgba = new Uint8Array(size * size * 4);
  for (let y = 0; y < size; y += 1)
    for (let x = 0; x < size; x += 1) {
      const c = clamp01(coverage((x + 0.5) / size - 0.5, (y + 0.5) / size - 0.5));
      rgba.set([...(c * n * n > rank(x, y, n) ? spec.lit : spec.ground), 255], (y * size + x) * 4);
    }
  return { width: size, height: size, rgba };
}

/** `crop` of a picture averaged down to `cells` square (a box filter over each cell's source pixels), premultiplied. */
function averaged(picture, crop, size) {
  const [cx, cy, cw, ch] = crop;
  const out = new Float64Array(size * size * 4);
  for (let y = 0; y < size; y += 1)
    for (let x = 0; x < size; x += 1) {
      const [x0, x1] = [cx + Math.floor((x * cw) / size), cx + Math.floor(((x + 1) * cw) / size)];
      const [y0, y1] = [cy + Math.floor((y * ch) / size), cy + Math.floor(((y + 1) * ch) / size)];
      const sum = [0, 0, 0, 0];
      let count = 0;
      for (let sy = y0; sy < Math.max(y1, y0 + 1); sy += 1)
        for (let sx = x0; sx < Math.max(x1, x0 + 1); sx += 1) {
          const at = (sy * picture.width + sx) * 4;
          const a = picture.rgba[at + 3] / 255;
          sum[0] += picture.rgba[at] * a;
          sum[1] += picture.rgba[at + 1] * a;
          sum[2] += picture.rgba[at + 2] * a;
          sum[3] += a;
          count += 1;
        }
      out.set(sum.map((value) => value / count), (y * size + x) * 4);
    }
  return out;
}

/** A picture at `cells` square: each dot the nearest palette colour (or black), or each channel dithered to `levels`. */
function image(spec, base) {
  const picture = readPng(resolve(base, spec.image));
  const size = spec.cells;
  const cells = averaged(picture, spec.crop ?? [0, 0, picture.width, picture.height], size);
  const rgba = new Uint8Array(size * size * 4);
  const n = matrixOf(spec);
  for (let y = 0; y < size; y += 1)
    for (let x = 0; x < size; x += 1) {
      const at = (y * size + x) * 4;
      const [r, g, b, a] = cells.subarray(at, at + 4);
      if (spec.palette !== undefined) {
        // Why: flat art is a few tones; a dot takes one of them rather than an invented blend. Over black, so a
        // transparent dot reads as ground.
        const tones = [...spec.palette, [0, 0, 0]];
        const distance = (tone) => (r - tone[0]) ** 2 + (g - tone[1]) ** 2 + (b - tone[2]) ** 2;
        const nearest = tones.reduce((best, tone) => (distance(tone) < distance(best) ? tone : best));
        rgba.set([...nearest, 255], at);
        continue;
      }
      const t = (rank(x, y, n) + 0.5) / (n * n);
      const steps = (spec.levels ?? 6) - 1;
      const straight = (value) => (a > 0 ? value / a / 255 : 0);
      const channel = (value) => Math.round((Math.floor(straight(value) * steps + t) / steps) * 255);
      if (a > t) rgba.set([channel(r), channel(g), channel(b), 255], at);
    }
  return { width: size, height: size, rgba };
}

// ---- Commands -----------------------------------------------------------------------------------------------------

async function bake(args) {
  const manifestPath = args[0] ?? fail("usage: dither.mjs bake <manifest.json> [--out-dir <dir>] [--only <out>...]");
  const base = dirname(resolve(manifestPath));
  const outDir = args.includes("--out-dir") ? resolve(args[args.indexOf("--out-dir") + 1]) : base;
  const only = args.includes("--only") ? args.slice(args.indexOf("--only") + 1) : null;
  let specs;
  try {
    specs = JSON.parse(readFileSync(manifestPath, "utf8"));
  } catch (error) {
    fail(`cannot read ${manifestPath}: ${error.message}`);
  }
  if (!Array.isArray(specs)) fail(`${manifestPath}: expected a JSON array of assets`);
  for (const spec of specs) {
    if (only !== null && !only.includes(spec.out)) continue;
    const make = { level, field, image }[spec.kind];
    if (make === undefined) fail(`${spec.out}: unknown kind ${spec.kind}`);
    const target = isAbsolute(spec.out) ? spec.out : resolve(outDir, spec.out);
    writePng(target, await make(spec, base));
    console.log(`baked ${target}`);
  }
}

function compare(args) {
  if (args.length < 2 || args.length % 2 !== 0) fail("usage: dither.mjs compare <a.png> <b.png> [...]");
  let differs = false;
  for (let i = 0; i < args.length; i += 2) {
    const [a, b] = [readPng(args[i]), readPng(args[i + 1])];
    if (a.width !== b.width || a.height !== b.height) {
      console.log(`sizes differ (${a.width}x${a.height}, ${b.width}x${b.height}): ${args[i + 1]}`);
      differs = true;
      continue;
    }
    let count = 0;
    for (let p = 0; p < a.rgba.length; p += 4)
      if ([0, 1, 2, 3].some((k) => a.rgba[p + k] !== b.rgba[p + k])) count += 1;
    console.log(`${count} pixels differ: ${args[i + 1]}`);
    differs ||= count > 0;
  }
  return differs ? 1 : 0;
}

const [command, ...rest] = process.argv.slice(2);
if (command === "bake") await bake(rest);
else if (command === "compare") process.exitCode = compare(rest);
else fail("usage: dither.mjs bake <manifest.json> [--out-dir <dir>] [--only <out>...] | compare <a.png> <b.png> [...]");
