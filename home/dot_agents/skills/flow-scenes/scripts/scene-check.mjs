#!/usr/bin/env node
// Checks one animated scene in a headless Chrome it starts itself, at 2x density. No dependencies:
// it speaks the DevTools protocol over Node's own WebSocket.
//
//   node scene-check.mjs shots   --url URL --stage SEL --marks a:1200,b:2500 --out DIR [--name N] [--phone] [--page]
//   node scene-check.mjs zoom    --url URL --stage SEL --mark a:1200 --rect x,y,w,h --out FILE [--phone]
//   node scene-check.mjs measure --url URL --stage SEL --marks a:1200,b:2500 [--phone]
//   node scene-check.mjs loop    --url URL --stage SEL [--seconds 30] [--phone]
//   node scene-check.mjs still   --url URL --stage SEL --out FILE [--phone]
//   node scene-check.mjs pause   --url URL --stage SEL
//   node scene-check.mjs scroll  --url URL [--width 1440]
//   node scene-check.mjs page    --url URL --out FILE [--width 1440] [--phone]
//
// Every command also takes --width and --height (the window, 1440x900), --phone (390 wide), and --anchor SEL (an
// element to scroll to instead of the stage: see `reveal`).
//
// --stage is a CSS selector for the scene's stage ([data-ss-stage]) or any ancestor of it. A mark is a beat the
// scene's script names with act.mark(); `a:1200` waits for mark `a`, then 1200 ms more. Every command prints
// PASS/FAIL lines and exits 1 if any line failed. See ../checks.md for what each line means and how to fix it.
import { spawn } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";

const args = process.argv.slice(2);
const command = args[0];
const option = (name, fallback) => {
  const at = args.indexOf(`--${name}`);
  return at === -1 ? fallback : (args[at + 1] ?? fallback);
};
const flag = (name) => args.includes(`--${name}`);

const CHROME =
  process.env.CHROME_PATH ??
  (process.platform === "darwin"
    ? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    : "google-chrome");

const phone = flag("phone");
const VIEW = phone
  ? { width: 390, height: 1100, mobile: true }
  : { width: Number(option("width", 1440)), height: Number(option("height", 900)), mobile: false };

let failed = false;
const pass = (line) => console.log(`PASS  ${line}`);
const fail = (line) => {
  failed = true;
  console.log(`FAIL  ${line}`);
};
const note = (line) => console.log(`      ${line}`);

const sleep = (ms) => new Promise((done) => setTimeout(done, ms));

/** Starts Chrome and answers a `send(method, params)` for its first page, the console lines seen, and `close`. */
async function browser() {
  const profile = mkdtempSync(join(tmpdir(), "scene-check-"));
  const chrome = spawn(
    CHROME,
    [
      "--headless=new",
      "--remote-debugging-port=0",
      `--user-data-dir=${profile}`,
      "--hide-scrollbars",
      "--no-first-run",
      "--disable-background-timer-throttling",
      "--disable-renderer-backgrounding",
      "about:blank",
    ],
    { stdio: ["ignore", "ignore", "pipe"] },
  );
  const port = await new Promise((done, giveUp) => {
    let text = "";
    chrome.stderr.on("data", (chunk) => {
      text += String(chunk);
      const found = /DevTools listening on ws:\/\/[^:]+:(\d+)\//.exec(text);
      if (found) done(Number(found[1]));
    });
    chrome.on("exit", () => giveUp(new Error(`Chrome did not start (${CHROME}). Set CHROME_PATH.`)));
    setTimeout(() => giveUp(new Error("Chrome did not open its DevTools port")), 15000);
  });
  const targets = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
  const page = targets.find((target) => target.type === "page");
  const socket = new WebSocket(page.webSocketDebuggerUrl);
  await new Promise((done) => socket.addEventListener("open", done, { once: true }));
  let next = 0;
  const waiting = new Map();
  const logs = [];
  socket.addEventListener("message", (event) => {
    const message = JSON.parse(String(event.data));
    if (message.id !== undefined) {
      const { done, giveUp } = waiting.get(message.id) ?? {};
      waiting.delete(message.id);
      if (message.error) giveUp?.(new Error(message.error.message));
      else done?.(message.result);
    } else if (message.method === "Runtime.consoleAPICalled") {
      const words = message.params.args.map((arg) => arg.value ?? arg.description ?? "").join(" ");
      logs.push({ type: message.params.type, words });
    }
  });
  const send = (method, params = {}) =>
    new Promise((done, giveUp) => {
      const id = ++next;
      waiting.set(id, { done, giveUp });
      socket.send(JSON.stringify({ id, method, params }));
    });
  const close = async () => {
    socket.close();
    const gone = new Promise((done) => chrome.once("exit", done));
    chrome.kill();
    await gone;
    // Chrome's helpers may still be letting go of the profile.
    rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
  };
  return { send, logs, close };
}

/** Runs `source` (an async function's source) in the page with `input` and answers its JSON value. */
async function run(send, source, input = {}) {
  const result = await send("Runtime.evaluate", {
    expression: `(${source})(${JSON.stringify(input)})`,
    awaitPromise: true,
    returnByValue: true,
  });
  if (result.exceptionDetails) {
    throw new Error(result.exceptionDetails.exception?.description ?? result.exceptionDetails.text);
  }
  return result.result.value;
}

async function open(send, url, { reduced = false } = {}) {
  await send("Page.enable");
  await send("Runtime.enable");
  await send("Emulation.setDeviceMetricsOverride", {
    width: VIEW.width,
    height: VIEW.height,
    deviceScaleFactor: 2,
    mobile: VIEW.mobile,
  });
  await send("Emulation.setEmulatedMedia", {
    features: [{ name: "prefers-reduced-motion", value: reduced ? "reduce" : "no-preference" }],
  });
  await send("Page.navigate", { url });
  await sleep(600);
  await run(send, `async () => { await document.fonts.ready; }`);
  await sleep(400);
}

// In the page: the stage element a selector names, itself or the first inside it.
const STAGE = `(selector) => {
  const found = document.querySelector(selector);
  if (!found) throw new Error("no element matches " + selector);
  const stage = found.matches("[data-ss-stage]") ? found : found.querySelector("[data-ss-stage]");
  if (!stage) throw new Error("no stage ([data-ss-stage]) at or inside " + selector);
  return stage;
}`;

/** Scrolls the stage into view and answers its box. The scroll goes in steps, as a visitor's does, so observers fire. */
const reveal = (send, stage) =>
  run(
    send,
    `async ({ selector, anchor }) => {
      const stage = (${STAGE})(selector);
      // --anchor names the element to bring two fifths of the way down the window instead of centring the stage:
      // the copy of a section whose arrival there brings its scene to the front (a deck of cards that deals one forward).
      const held = anchor ? document.querySelector(anchor) : null;
      if (anchor && !held) throw new Error("no element matches --anchor " + anchor);
      const target = held
        ? held.getBoundingClientRect().top + scrollY - innerHeight * 0.38
        : stage.getBoundingClientRect().top + scrollY - Math.max(8, (innerHeight - stage.offsetHeight) / 2);
      const from = scrollY;
      for (let step = 1; step <= 16; step++) {
        scrollTo({ top: from + ((target - from) * step) / 16, behavior: "instant" });
        await new Promise((done) => requestAnimationFrame(done));
      }
      await new Promise((done) => setTimeout(done, 400));
      // Scrolling can remount the scene (a deck that replays a scene as its card comes to the front), so the stage
      // is looked up again, and given a few seconds to take its size.
      let shown = (${STAGE})(selector);
      let box = shown.getBoundingClientRect();
      for (let tries = 0; tries < 30 && (box.width < 50 || box.height < 50); tries++) {
        await new Promise((done) => setTimeout(done, 100));
        shown = (${STAGE})(selector);
        box = shown.getBoundingClientRect();
      }
      if (box.width < 50 || box.height < 50) throw new Error("the stage is " + Math.round(box.width) + "x" + Math.round(box.height) + "px: its container gives it no width (a preview wrapper needs width: 100%)");
      // In the page's own coordinates, which is what a screenshot's clip takes.
      return { x: box.x + scrollX, y: box.y + scrollY, top: scrollY, width: box.width, height: box.height, layout: shown.dataset.layout ?? "" };
    }`,
    { selector: stage, anchor: option("anchor", "") },
  );

/** Waits until the stage's script names `mark`, then `after` ms more. Answers false if the mark never came. */
const waitMark = async (send, stage, mark, after) => {
  const came = await waitMarkOnce(send, stage, mark, after);
  if (typeof came === "string") {
    fail(`"${mark}:${after}" waits past the beat (the script is already at "${came.slice(5)}"): wait less than the beat holds`);
    return true;
  }
  return came;
};

const waitMarkOnce = (send, stage, mark, after) =>
  run(
    send,
    `async ({ selector, mark, after }) => {
      const stage = (${STAGE})(selector);
      const start = Date.now();
      while (stage.dataset.mark !== mark) {
        if (Date.now() - start > 90000) return false;
        await new Promise((done) => setTimeout(done, 30));
      }
      await new Promise((done) => setTimeout(done, after));
      // The script moved on while we waited: the picture is of the next beat, not this one.
      return stage.dataset.mark === mark ? true : "late:" + (stage.dataset.mark ?? "");
    }`,
    { selector: stage, mark, after },
  );

const marksOf = (text) =>
  String(text ?? "")
    .split(",")
    .filter(Boolean)
    .map((entry) => {
      const [mark, after] = entry.split(":");
      return { mark, after: Number(after ?? 1000) };
    });

async function capture(send, clip, file) {
  const shot = await send("Page.captureScreenshot", { format: "png", clip: { ...clip, scale: 1 } });
  mkdirSync(dirname(resolve(file)), { recursive: true });
  writeFileSync(file, Buffer.from(shot.data, "base64"));
  note(`saved ${resolve(file)}`);
}

// In the page: every fault a still frame of the scene can show. Cards are [data-card], lines [data-line], and the
// places a line may end besides a card are [data-anchor].
const MEASURE = `async ({ selector }) => {
  const stage = (${STAGE})(selector);
  const faults = [];
  const box = (element) => element.getBoundingClientRect();
  const seen = (element) => {
    let node = element;
    while (node && node !== stage.parentElement) {
      const style = getComputedStyle(node);
      if (style.display === "none" || style.visibility === "hidden" || Number(style.opacity) < 0.5) return false;
      node = node.parentElement;
    }
    const size = box(element);
    return size.width > 0 && size.height > 0;
  };
  const name = (element) => {
    const text = (element.textContent ?? "").trim().replace(/\\s+/g, " ").slice(0, 28);
    return (element.dataset.card || element.className?.baseVal || String(element.className).split(" ")[0] || element.tagName) + (text ? ' "' + text + '"' : "");
  };
  const stageBox = box(stage);
  const cards = [...stage.querySelectorAll("[data-card]")].filter(seen);

  // 1. Cards on top of each other, and cards cut by the stage's edge (a card marked data-bleed may run off it).
  for (let first = 0; first < cards.length; first++) {
    const a = box(cards[first]);
    if (!cards[first].hasAttribute("data-bleed") && (a.left < stageBox.left - 0.5 || a.right > stageBox.right + 0.5 || a.top < stageBox.top - 0.5 || a.bottom > stageBox.bottom + 0.5)) {
      faults.push("card cut by the stage's edge: " + name(cards[first]));
    }
    for (let second = first + 1; second < cards.length; second++) {
      if (cards[first].contains(cards[second]) || cards[second].contains(cards[first])) continue;
      const b = box(cards[second]);
      const overlapX = Math.min(a.right, b.right) - Math.max(a.left, b.left);
      const overlapY = Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top);
      if (overlapX > 1 && overlapY > 1) faults.push("cards overlap by " + Math.round(overlapX) + "x" + Math.round(overlapY) + "px: " + name(cards[first]) + " and " + name(cards[second]));
      else if (overlapX > 1 && overlapY > -6 && overlapY <= 1) faults.push("cards closer than 6px: " + name(cards[first]) + " and " + name(cards[second]));
    }
  }

  // 2. Text cut without an ellipsis or a fade, anywhere in the stage.
  for (const element of stage.querySelectorAll("*")) {
    if (!seen(element) || element.children.length > 0 || !(element.textContent ?? "").trim()) continue;
    const style = getComputedStyle(element);
    if (element.scrollWidth > element.clientWidth + 1 && style.overflowX !== "visible") {
      const faded = style.maskImage !== "none" || style.webkitMaskImage !== "none";
      if (style.textOverflow !== "ellipsis" && !faded) faults.push("text cut with no ellipsis or fade: " + name(element));
    }
  }

  // 3. A glyph off its text line: in a row laid out on a centre line, every svg, img and text box shares one centre.
  for (const row of stage.querySelectorAll("*")) {
    if (!seen(row)) continue;
    const style = getComputedStyle(row);
    const inRow = (style.display.includes("flex") && style.flexDirection.startsWith("row") && style.alignItems === "center") ||
      (style.display.includes("grid") && style.alignItems === "center" && style.gridTemplateRows.split(" ").length === 1);
    if (!inRow) continue;
    const kids = [...row.children].filter(seen);
    const glyphs = kids.filter((kid) => kid.matches("svg, img") || (kid.children.length === 1 && kid.firstElementChild.matches("svg, img") && !(kid.textContent ?? "").trim()));
    const words = kids.filter((kid) => (kid.textContent ?? "").trim() && box(kid).height < 30);
    if (glyphs.length === 0 || words.length === 0) continue;
    const centre = (element) => (box(element).top + box(element).bottom) / 2;
    const line = centre(words[0]);
    for (const glyph of glyphs) {
      const off = centre(glyph) - line;
      if (Math.abs(off) > 1) faults.push("glyph " + off.toFixed(1) + "px off its text line in: " + name(row));
    }
  }

  // 4. Text columns: inside one card, the lines of text start on at most three left edges (mark, text, inset text).
  for (const card of cards) {
    const lefts = new Set();
    for (const element of card.querySelectorAll("*")) {
      if (!seen(element) || element.children.length > 0 || !(element.textContent ?? "").trim()) continue;
      if (element.previousElementSibling && seen(element.previousElementSibling) && Math.abs(box(element.previousElementSibling).top - box(element).top) < 4) continue;
      lefts.add(Math.round(box(element).left));
    }
    const edges = [...lefts].sort((a, b) => a - b);
    for (let at = 1; at < edges.length; at++) {
      const gap = edges[at] - edges[at - 1];
      if (gap > 0 && gap <= 3) faults.push("text edges " + gap + "px apart (should be one edge) in: " + name(card));
    }
  }

  // 5. Trailing columns: rows of one list end on one right edge.
  for (const list of stage.querySelectorAll("[data-rows]")) {
    const rights = [...list.children].filter(seen).map((row) => { const last = [...row.querySelectorAll("*")].filter((el) => seen(el) && el.children.length === 0).reduce((far, el) => Math.max(far, box(el).right), 0); return Math.round(last); });
    if (rights.length > 1 && Math.max(...rights) - Math.min(...rights) > 1) faults.push("rows of a list end on different right edges (" + rights.join(", ") + ") in: " + name(list));
  }

  // 6. Lines: each drawn line starts and ends on a card or an anchor, and no two cross.
  // A straight line's box has no width or height, so a line counts as seen by its ancestors alone.
  const lines = [...stage.querySelectorAll("[data-line]")].filter((line) => line.hasAttribute("data-on") && seen(line.parentElement));
  const anchors = [...cards, ...[...stage.querySelectorAll("[data-anchor]")].filter(seen)].map(box);
  const point = (line, at) => {
    const local = line.getPointAtLength(at);
    const matrix = line.getScreenCTM();
    return { x: local.x * matrix.a + local.y * matrix.c + matrix.e, y: local.x * matrix.b + local.y * matrix.d + matrix.f };
  };
  const paths = lines.map((line) => {
    const length = line.getTotalLength();
    return { line, points: Array.from({ length: 41 }, (_, step) => point(line, (length * step) / 40)) };
  });
  const held = (spot) => anchors.some((rect) => spot.x >= rect.left - 3 && spot.x <= rect.right + 3 && spot.y >= rect.top - 3 && spot.y <= rect.bottom + 3);
  for (const { line, points } of paths) {
    for (const [end, spot] of [["start", points[0]], ["end", points[40]]]) {
      if (!held(spot)) faults.push("line's " + end + " touches no card or anchor at (" + Math.round(spot.x - stageBox.left) + ", " + Math.round(spot.y - stageBox.top) + "): d=" + (line.getAttribute("d") ?? "").slice(0, 40));
    }
  }
  const crosses = (a, b, c, d) => {
    const side = (p, q, r) => (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x);
    return side(a, b, c) * side(a, b, d) < 0 && side(c, d, a) * side(c, d, b) < 0;
  };
  const inCard = (spot) => cards.some((card) => { const rect = box(card); return spot.x > rect.left && spot.x < rect.right && spot.y > rect.top && spot.y < rect.bottom; });
  for (let first = 0; first < paths.length; first++) {
    for (let second = first + 1; second < paths.length; second++) {
      let crossed = false;
      for (let a = 0; a < 40 && !crossed; a++) {
        for (let b = 0; b < 40 && !crossed; b++) {
          // A crossing hidden under a card is not seen.
          if (crosses(paths[first].points[a], paths[first].points[a + 1], paths[second].points[b], paths[second].points[b + 1]) && !inCard(paths[first].points[a])) crossed = true;
        }
      }
      if (crossed) faults.push("two lines cross in the open: d=" + (paths[first].line.getAttribute("d") ?? "").slice(0, 30) + " and d=" + (paths[second].line.getAttribute("d") ?? "").slice(0, 30));
    }
  }

  // 7. The page never scrolls sideways.
  if (document.documentElement.scrollWidth > innerWidth + 1) faults.push("the page scrolls sideways by " + (document.documentElement.scrollWidth - innerWidth) + "px");
  return { faults, cards: cards.length, lines: lines.length, layout: stage.dataset.layout ?? "" };
}`;

const FRAMES = `async ({ selector, seconds }) => {
  const stage = (${STAGE})(selector);
  const deltas = [];
  const marks = [];
  let last = performance.now();
  const start = last;
  await new Promise((done) => {
    const step = (now) => {
      deltas.push(now - last);
      last = now;
      const mark = stage.dataset.mark ?? "";
      if (marks.at(-1) !== mark) marks.push(mark);
      if (now - start < seconds * 1000) requestAnimationFrame(step);
      else done();
    };
    requestAnimationFrame(step);
  });
  deltas.shift();
  const sorted = [...deltas].sort((a, b) => a - b);
  const total = deltas.reduce((sum, delta) => sum + delta, 0);
  return {
    frames: deltas.length,
    fps: (1000 * deltas.length) / total,
    p99: sorted[Math.floor(sorted.length * 0.99)],
    worst: sorted.at(-1),
    slow: deltas.filter((delta) => delta > 20).length,
    marks,
  };
}`;

const stage = option("stage", "[data-ss-stage]");
const url = option("url");
if (!url) {
  console.log("FAIL  --url is required: the page the scene is on, on the project's running dev server");
  process.exit(1);
}
const suffix = phone ? "phone" : "desktop";

try {
  await fetch(url);
} catch {
  console.log(`FAIL  nothing answers at ${url}: start the project's dev server, or fix --url`);
  process.exit(1);
}
const { send, logs, close } = await browser();
try {
  if (command === "shots") {
    const out = option("out", "scene-shots");
    const name = option("name", "scene");
    await open(send, url);
    const box = await reveal(send, stage);
    note(`stage ${Math.round(box.width)}x${Math.round(box.height)}, layout ${box.layout}`);
    for (const { mark, after } of marksOf(option("marks"))) {
      if (!(await waitMark(send, stage, mark, after))) {
        fail(`the mark "${mark}" never came: is the scene playing, and does its script call act.mark("${mark}")?`);
        continue;
      }
      const now = await reveal(send, stage);
      const clip = flag("page")
        ? { x: 0, y: now.top, width: VIEW.width, height: VIEW.height }
        : { x: now.x - 8, y: now.y - 8, width: now.width + 16, height: now.height + 16 };
      await capture(send, clip, join(out, `${name}-${suffix}-${mark}.png`));
    }
    if (!failed) pass("shots taken; open each one and read it");
  } else if (command === "zoom") {
    await open(send, url);
    await reveal(send, stage);
    const [{ mark, after }] = marksOf(option("mark"));
    if (!(await waitMark(send, stage, mark, after))) fail(`the mark "${mark}" never came`);
    const now = await reveal(send, stage);
    const [x, y, width, height] = option("rect", "0,0,320,240").split(",").map(Number);
    // The rect is in the stage's own pixels as drawn; the shot is twice as dense again, so details read.
    const shot = await send("Page.captureScreenshot", {
      format: "png",
      clip: { x: now.x + x, y: now.y + y, width, height, scale: 2 },
    });
    const file = option("out", "scene-shots/zoom.png");
    mkdirSync(dirname(resolve(file)), { recursive: true });
    writeFileSync(file, Buffer.from(shot.data, "base64"));
    note(`saved ${resolve(file)}`);
  } else if (command === "measure") {
    await open(send, url);
    await reveal(send, stage);
    for (const { mark, after } of marksOf(option("marks"))) {
      if (!(await waitMark(send, stage, mark, after))) {
        fail(`the mark "${mark}" never came`);
        continue;
      }
      const found = await run(send, MEASURE, { selector: stage });
      if (found.cards === 0) fail(`at "${mark}": no [data-card] is showing; mark the scene's cards so they can be measured`);
      else if (found.faults.length === 0) {
        pass(`at "${mark}" (${found.layout}): ${found.cards} cards, ${found.lines} lines, nothing out of place`);
      }
      for (const fault of found.faults) fail(`at "${mark}" (${found.layout}): ${fault}`);
    }
  } else if (command === "loop") {
    await open(send, url);
    await reveal(send, stage);
    const seconds = Number(option("seconds", 30));
    const timing = await run(send, FRAMES, { selector: stage, seconds });
    note(
      `${timing.frames} frames in ${seconds}s: ${timing.fps.toFixed(1)} fps, p99 ${timing.p99.toFixed(1)} ms, worst ${timing.worst.toFixed(1)} ms, ${timing.slow} over 20 ms`,
    );
    note(`marks seen: ${timing.marks.filter(Boolean).join(" > ")}`);
    if (timing.fps < 58) fail(`${timing.fps.toFixed(1)} fps: under 58`);
    else if (timing.slow > timing.frames * 0.01) fail(`${timing.slow} frames over 20 ms: more than 1 in 100`);
    else pass("frame timing holds 60 fps");
    const named = timing.marks.filter(Boolean);
    if (new Set(named).size === named.length && flag("looping")) {
      fail("the script never came round to a mark it had named: give --seconds more than one loop");
    } else if (flag("looping")) pass("the loop came round");
    const warnings = logs.filter((log) => /\[scene-kit\]|loop seam/i.test(log.words));
    if (warnings.length === 0) pass("the kit warned of nothing (loop seam, script errors)");
    for (const warning of warnings) fail(`the kit warns: ${warning.words}`);
    const errors = logs.filter((log) => log.type === "error");
    for (const error of errors) note(`console error (yours?): ${error.words.slice(0, 160)}`);
  } else if (command === "still") {
    await open(send, url, { reduced: true });
    const box = await reveal(send, stage);
    await sleep(1500);
    const state = await run(
      send,
      `async ({ selector }) => {
        const stage = (${STAGE})(selector);
        const before = stage.innerHTML.length + "|" + (stage.dataset.mark ?? "");
        await new Promise((done) => setTimeout(done, 2500));
        const after = stage.innerHTML.length + "|" + (stage.dataset.mark ?? "");
        const running = document.getAnimations().filter((animation) => animation.playState === "running" && stage.contains(animation.effect?.target ?? null)).length;
        const cards = [...stage.querySelectorAll("[data-card]")].filter((card) => Number(getComputedStyle(card).opacity) > 0.5).length;
        return { moved: before !== after, running, cards };
      }`,
      { selector: stage },
    );
    if (state.moved) fail("under reduced motion the scene still changes: give the Stage a poster and no moving parts");
    else pass("under reduced motion the scene holds still");
    if (state.running > 0) fail(`${state.running} animations still run under reduced motion`);
    else pass("no animation runs under reduced motion");
    if (state.cards === 0) fail("the still shows no card: set the Stage's poster to the finished state");
    else pass(`the still shows ${state.cards} cards`);
    const now = await reveal(send, stage);
    await capture(
      send,
      { x: now.x - 8, y: now.y - 8, width: box.width + 16, height: box.height + 16 },
      option("out", `scene-shots/still-${suffix}.png`),
    );
  } else if (command === "pause") {
    await open(send, url);
    await reveal(send, stage);
    await sleep(2500);
    const state = await run(
      send,
      `async ({ selector }) => {
        const stage = (${STAGE})(selector);
        const running = () => document.getAnimations().filter((animation) => animation.playState === "running" && stage.contains(animation.effect?.target ?? null)).length;
        const playing = stage.innerHTML;
        await new Promise((done) => setTimeout(done, 1200));
        const played = stage.innerHTML !== playing || running() > 0;
        const home = scrollY;
        const away = stage.getBoundingClientRect().top + scrollY > innerHeight * 1.5 ? 0 : document.documentElement.scrollHeight;
        scrollTo({ top: away, behavior: "instant" });
        await new Promise((done) => setTimeout(done, 1200));
        const off = stage.hasAttribute("data-offscreen");
        const before = stage.innerHTML;
        await new Promise((done) => setTimeout(done, 3000));
        const stopped = stage.innerHTML === before;
        const stillRunning = running();
        scrollTo({ top: home, behavior: "instant" });
        await new Promise((done) => setTimeout(done, 2500));
        const resumed = !stage.hasAttribute("data-offscreen");
        return { played, off, stopped, stillRunning, resumed, far: Math.abs(away - home) > innerHeight };
      }`,
      { selector: stage },
    );
    if (!state.far) note("the page is too short to scroll the stage out of view; test this on a page with content after it");
    if (!state.played) fail("the scene was not playing while on screen");
    else pass("the scene plays while on screen");
    if (state.off && state.stopped) pass("off screen, the script stops");
    else fail("off screen, the scene keeps changing: it must run inside the kit's Stage, which pauses it");
    if (state.stillRunning > 0) fail(`${state.stillRunning} CSS animations keep running off screen: they must sit inside the stage element`);
    else pass("off screen, no animation runs");
    if (state.resumed) pass("back on screen, it resumes");
    else fail("back on screen, it did not resume");
  } else if (command === "scroll") {
    await open(send, url);
    const timing = await run(
      send,
      `async () => {
        const deltas = [];
        let last = performance.now();
        const end = document.documentElement.scrollHeight - innerHeight;
        await new Promise((done) => {
          const step = (now) => {
            deltas.push(now - last);
            last = now;
            scrollBy(0, 14);
            if (scrollY < end - 1) requestAnimationFrame(step);
            else done();
          };
          requestAnimationFrame(step);
        });
        deltas.shift();
        const sorted = [...deltas].sort((a, b) => a - b);
        const total = deltas.reduce((sum, delta) => sum + delta, 0);
        return { frames: deltas.length, fps: (1000 * deltas.length) / total, p99: sorted[Math.floor(sorted.length * 0.99)], worst: sorted.at(-1), slow: deltas.filter((delta) => delta > 20).length, sideways: document.documentElement.scrollWidth - innerWidth };
      }`,
    );
    note(
      `scrolled the page top to bottom in ${timing.frames} frames: ${timing.fps.toFixed(1)} fps, p99 ${timing.p99.toFixed(1)} ms, worst ${timing.worst.toFixed(1)} ms, ${timing.slow} over 20 ms`,
    );
    if (timing.fps < 57 || timing.slow > timing.frames * 0.02) fail("scrolling drops frames");
    else pass("scrolling holds 60 fps");
    if (timing.sideways > 1) fail(`the page scrolls sideways by ${timing.sideways}px at ${VIEW.width}px`);
    else pass(`no sideways scroll at ${VIEW.width}px`);
  } else if (command === "page") {
    // The whole page in one picture at half size, after a scroll down and back so everything scroll-triggered shows.
    await open(send, url);
    const size = await run(
      send,
      `async () => {
        const end = document.documentElement.scrollHeight - innerHeight;
        for (let y = 0; y <= end; y += innerHeight / 3) {
          scrollTo({ top: y, behavior: "instant" });
          await new Promise((done) => setTimeout(done, 60));
        }
        scrollTo({ top: 0, behavior: "instant" });
        await new Promise((done) => setTimeout(done, 1200));
        return { height: document.documentElement.scrollHeight, sideways: document.documentElement.scrollWidth - innerWidth };
      }`,
    );
    const shot = await send("Page.captureScreenshot", {
      format: "png",
      captureBeyondViewport: true,
      clip: { x: 0, y: 0, width: VIEW.width, height: size.height, scale: 0.5 },
    });
    const file = option("out", `scene-shots/page-${String(VIEW.width)}.png`);
    mkdirSync(dirname(resolve(file)), { recursive: true });
    writeFileSync(file, Buffer.from(shot.data, "base64"));
    note(`saved ${resolve(file)} (${VIEW.width}x${size.height})`);
    if (size.sideways > 1) fail(`the page scrolls sideways by ${size.sideways}px at ${VIEW.width}px`);
    else pass(`no sideways scroll at ${VIEW.width}px`);
  } else {
    console.log("commands: shots, zoom, measure, loop, still, pause, scroll, page (see the head of this file)");
    failed = true;
  }
} catch (error) {
  fail(error instanceof Error ? error.message : String(error));
} finally {
  await close();
}
process.exit(failed ? 1 : 0);
