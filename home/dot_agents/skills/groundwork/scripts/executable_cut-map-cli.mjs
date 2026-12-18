#!/usr/bin/env node
// Print a groundwork cut map for a terminal. Reads the data JSON from a path, or stdin with no path or "-".

import { readFileSync } from "node:fs";

const WIDTH = 78;
const BAR_WIDTH = 20;
const CARD_CELLS = 24;
const BAND_CELLS = 54;
const FRACTIONS = ["", "▏", "▎", "▍", "▌", "▋", "▊", "▉"];

const VERDICTS = {
  ready: { label: "Ready", glyph: "✓", color: "32", group: "good", cut: true },
  "needs-go": { label: "Needs go", glyph: "◐", color: "33", group: "go", cut: true },
  open: { label: "Open", glyph: "↗", color: "36", group: "good", cut: true },
  merged: { label: "Merged", glyph: "●", color: "32", group: "good", cut: true },
  held: { label: "Held", glyph: "✕", color: "33", group: null, cut: false },
  stays: { label: "Stays", glyph: "↳", color: "90", group: "stay", cut: false },
};

const BAND_GROUPS = {
  good: { char: "█", glyph: "✓", color: "32" },
  go: { char: "▓", glyph: "◐", color: "33" },
  stay: { char: "░", glyph: "↳", color: "90" },
};

function parseArgs(argv) {
  let file = null;
  let color = null;
  for (const arg of argv) {
    if (arg === "--color") color = true;
    else if (arg === "--no-color") color = false;
    else if (arg === "--help" || arg === "-h") return { help: true };
    else if (file === null) file = arg;
    else throw new Error(`unexpected argument: ${arg}`);
  }
  return { file, color };
}

function fail(message) {
  throw new Error(message);
}

function readData(file) {
  const raw = file === null || file === "-" ? readFileSync(0, "utf8") : readFileSync(file, "utf8");
  let data;
  try {
    data = JSON.parse(raw);
  } catch (error) {
    fail(`data is not valid JSON: ${error.message}`);
  }
  validate(data);
  return data;
}

function validate(data) {
  if (!data || typeof data !== "object" || Array.isArray(data)) fail("data must be a JSON object");
  const feature = data.feature;
  if (!feature || typeof feature !== "object") fail("feature is required");
  if (typeof feature.label !== "string" || !feature.label.trim()) fail("feature.label must be a non-empty string");
  if (typeof feature.total !== "number" || !(feature.total > 0)) fail("feature.total must be a positive number");
  if (feature.target != null && (typeof feature.target !== "number" || feature.target < 0 || feature.target > 100)) {
    fail("feature.target must be a number from 0 to 100, or null");
  }
  if (!Array.isArray(data.slices)) fail("slices must be an array");
  data.slices.forEach((slice, index) => {
    const where = `slices[${index}]`;
    if (!slice || typeof slice !== "object") fail(`${where} must be an object`);
    if (typeof slice.title !== "string" || !slice.title.trim()) fail(`${where}.title must be a non-empty string`);
    if (!(slice.verdict in VERDICTS)) fail(`${where}.verdict must be one of: ${Object.keys(VERDICTS).join(", ")}`);
    if (typeof slice.lines !== "number" || slice.lines < 0) fail(`${where}.lines must be a non-negative number`);
    if (slice.ref == null) slice.ref = "";
    if (slice.short == null) slice.short = String(slice.ref);
    if (slice.note == null) slice.note = "";
  });
  if (data.stays != null) {
    if (typeof data.stays !== "object") fail("stays must be an object or null");
    if (typeof data.stays.title !== "string" || !data.stays.title.trim()) fail("stays.title must be a non-empty string");
    if (data.stays.ref == null) data.stays.ref = feature.label;
    if (data.stays.note == null) data.stays.note = "";
  }
  if (data.decision != null && typeof data.decision !== "string") fail("decision must be a string or null");
}

const fmt = (value) => Math.round(value).toLocaleString("en-US");
const share = (value, total) => Math.round((value / total) * 100) + "%";

function blocks(value, max, width) {
  if (!(max > 0) || !(value > 0)) return "";
  const n = Math.max(0, Math.min(1, value / max)) * width;
  let whole = Math.floor(n);
  let eighths = Math.round((n - whole) * 8);
  if (eighths === 8) {
    whole += 1;
    eighths = 0;
  }
  return "█".repeat(whole) + FRACTIONS[eighths];
}

function allocate(values, cells) {
  const sum = values.reduce((a, b) => a + b, 0);
  if (!sum) return values.map(() => 0);
  const exact = values.map((value) => (value / sum) * cells);
  const base = exact.map(Math.floor);
  let left = cells - base.reduce((a, b) => a + b, 0);
  const order = exact
    .map((value, index) => ({ index, fraction: value - Math.floor(value) }))
    .sort((a, b) => b.fraction - a.fraction || a.index - b.index);
  for (let i = 0; i < left; i++) base[order[i % order.length].index] += 1;
  return base;
}

function wrap(prefix, hanging, text, width) {
  const words = String(text ?? "").trim().split(/\s+/).filter(Boolean);
  if (!words.length) return [prefix.trimEnd()];
  const lines = [];
  let line = prefix + words[0];
  for (let i = 1; i < words.length; i++) {
    const word = words[i];
    if (line.length + 1 + word.length > width) {
      lines.push(line);
      line = hanging + word;
    } else {
      line += " " + word;
    }
  }
  lines.push(line);
  return lines;
}

function render(data, useColor) {
  const paint = (text, code) => (useColor ? `\x1b[${code}m${text}\x1b[0m` : text);
  const lines = [];
  const { feature } = data;
  const total = feature.total;
  const target = feature.target ?? null;
  const cuttable = data.slices.filter((slice) => VERDICTS[slice.verdict].cut);
  const removed = cuttable.reduce((sum, slice) => sum + slice.lines, 0);
  const remaining = Math.max(0, total - removed);
  const hasEstimate = cuttable.some((slice) => slice.estimate) || Boolean(data.stays && data.stays.estimate);

  const left = `Groundwork · ${feature.label}`;
  const right = `${fmt(total)} changed lines` + (target != null ? ` · ${target}% target` : "");
  if (left.length + 2 + right.length <= WIDTH) {
    lines.push(left + " ".repeat(WIDTH - left.length - right.length) + right);
  } else {
    lines.push(left);
    lines.push(...wrap("", "  ", right, WIDTH));
  }

  if (cuttable.length) {
    const stages = [{ name: "Today", value: total, estimate: false }];
    let running = total;
    let estimated = false;
    for (const slice of cuttable) {
      running -= slice.lines;
      estimated = estimated || Boolean(slice.estimate);
      stages.push({ name: slice.short, value: Math.max(0, running), estimate: estimated });
    }
    const nameWidth = Math.max(6, ...stages.map((stage) => stage.name.length)) + 1;
    const valueWidth = Math.max(7, ...stages.map((stage) => fmt(stage.value).length));
    lines.push("", "Size after each slice");
    const chartTitle = lines.pop();
    const rightTitle = "changed lines left";
    lines.push(chartTitle + " ".repeat(Math.max(2, WIDTH - chartTitle.length - rightTitle.length)) + rightTitle);
    for (const stage of stages) {
      const bar = blocks(stage.value, total, BAR_WIDTH);
      const row = "  " + stage.name.padEnd(nameWidth) + bar.padEnd(BAR_WIDTH + 2) + fmt(stage.value).padStart(valueWidth) + (stage.estimate ? " ~" : "");
      lines.push(stage.estimate ? paint(row, "2") : row);
    }
    if (target != null) {
      const targetLines = Math.round(total * (1 - target / 100));
      const position = Math.max(0, Math.min(BAR_WIDTH, Math.round((targetLines / total) * BAR_WIDTH)));
      const marker = " ".repeat(2 + nameWidth) + "─".repeat(position) + "┬" + "─".repeat(BAR_WIDTH - position);
      lines.push(paint(marker + ` ${target}% target: ${fmt(targetLines)} left`, "2"));
    }
  }

  lines.push("", "Where the lines go");
  const groupLines = { good: 0, go: 0, stay: remaining };
  for (const slice of cuttable) groupLines[VERDICTS[slice.verdict].group] += slice.lines;
  const activeGroups = Object.keys(BAND_GROUPS).filter((key) => groupLines[key] > 0);
  if (activeGroups.length) {
    const widths = allocate(activeGroups.map((key) => groupLines[key]), BAND_CELLS);
    const segments = activeGroups.map((key, index) => BAND_GROUPS[key].char.repeat(widths[index])).filter(Boolean);
    lines.push("  [" + segments.join(" ") + "]");
    const legend = activeGroups.map((key) => {
      const group = BAND_GROUPS[key];
      let label = "Stays";
      if (key === "good") label = cuttable.some((slice) => slice.verdict === "merged") ? "Landed" : "Ready";
      if (key === "go") label = "Needs go";
      return paint(`${group.glyph} ${label} ${share(groupLines[key], total)}`, group.color);
    });
    lines.push("  " + legend.join("    "));
  } else {
    lines.push("  (no lines)");
  }

  lines.push("", "Slices");
  const cards = [...data.slices];
  if (data.stays && remaining > 0) {
    cards.push({ ...data.stays, verdict: "stays", lines: remaining, estimate: hasEstimate });
  }
  for (const slice of cards) {
    const meta = VERDICTS[slice.verdict];
    const prefix = `  ${meta.glyph} ${meta.label.padEnd(8)} ${String(slice.ref).padEnd(4)}  `;
    const titleLines = wrap(prefix, " ".repeat(prefix.length), slice.title, WIDTH);
    titleLines.forEach((line, index) => {
      lines.push(index === 0 && meta.color ? paint(line, meta.color) : line);
    });
    const showMeter = meta.cut || slice.verdict === "stays";
    if (showMeter) {
      const cells = Math.max(1, Math.round((slice.lines / total) * CARD_CELLS));
      const estimate = Boolean(slice.estimate);
      const barChar = slice.verdict === "stays" ? "░" : estimate ? "▓" : "█";
      const value = slice.verdict === "stays"
        ? `${estimate ? "~" : ""}${fmt(slice.lines)} left`
        : `${estimate ? "~" : ""}${fmt(slice.lines)} lines`;
      const detailPrefix = "      " + barChar.repeat(cells) + " " + value + " · ";
      const detailLines = wrap(detailPrefix, "      ", slice.note, WIDTH);
      detailLines.forEach((line) => lines.push(estimate || slice.verdict === "stays" ? paint(line, "2") : line));
    } else {
      const noteLines = wrap("      ", "      ", slice.note, WIDTH);
      noteLines.forEach((line) => lines.push(line));
    }
    lines.push("");
  }
  if (lines[lines.length - 1] === "") lines.pop();

  if (data.decision) {
    lines.push("");
    const decisionLines = wrap("→ ", "  ", data.decision, WIDTH);
    decisionLines.forEach((line, index) => {
      lines.push(index === 0 ? paint(line.slice(0, 2), "36") + line.slice(2) : line);
    });
  }
  return lines.join("\n") + "\n";
}

const help = `Usage: cut-map-cli.mjs [path|-] [--color|--no-color]

Prints a groundwork cut map from the data JSON. Reads stdin when no path or "-" is given.
Colour is on when stdout is a TTY and NO_COLOR is unset, or with --color.`;

try {
  const args = parseArgs(process.argv.slice(2));
  if (args.help) {
    console.log(help);
    process.exit(0);
  }
  const data = readData(args.file);
  const useColor = args.color ?? (Boolean(process.stdout.isTTY) && !process.env.NO_COLOR);
  process.stdout.write(render(data, useColor));
} catch (error) {
  console.error(`cut-map: ${error.message}`);
  process.exit(1);
}
