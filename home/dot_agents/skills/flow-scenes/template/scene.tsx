// World: <materials, instruments, verbs, what a practitioner looks at to know it works; eight or more>.
// Concepts: 1. <what stands on the stage, what moves>: rejected, <a taken composition, or what it still fits when
// the subject is swapped>. 2. … Picked: <n>, its motion shows <the subject's main verb>.
//
// <What happens, in one sentence.> Beats: <name> (what changes), <name> (what changes), … Loops; the poster is the
// <finished state>.
//
// Wide: <where each piece stands, which lines join them>. A phone: <the one-column order, what folds away>.
//
// Template: a request arrives, the job it starts runs and finishes. Its two cards and one line show the code's shape,
// not a layout: stage the pieces your plan names. Replace `Request` and `Job` with the product's redrawn parts
// (parts.md) and fix the kit import path.
import type { Act, Layout } from "<kit>";
import { Collapse, Stage } from "<kit>";

import { Card, Knot, Line, look } from "./pieces";
import styles from "./scene.module.scss";

type JobState = "running" | "done";

interface Scene {
  /** False while the loop turns over out of sight. */
  shown: boolean;
  request: boolean;
  /** The job's state; null until it starts. */
  job: JobState | null;
}

const initial: Scene = { shown: false, request: false, job: null };
/** The finished picture, which is also the still under reduced motion. */
const poster: Scene = { shown: true, request: true, job: "done" };

/** One loop, about 9 seconds. Every beat is marked, so a shot or a check can wait for it. */
async function script(act: Act<Scene>) {
  await act.wait(350);
  act.put({ shown: true });
  await act.wait(650);
  act.mark("request");
  act.put({ request: true });
  await act.wait(1400);
  act.mark("job");
  act.put({ job: "running" });
  await act.wait(2300);
  act.mark("done");
  act.put({ job: "done" });
  await act.wait(3000);
  // The loop turns over out of sight: fade out, go back to the start, fade in empty.
  act.mark("turn");
  act.put({ shown: false });
  await act.wait(550);
  act.put(initial);
  await act.wait(400);
}

/** Each state's word and glyph; take both from the product's own badge, with its icon set. */
const BADGES: Record<JobState, { word: string; glyph: string }> = {
  running: { word: "Running", glyph: "M6 1.5a4.5 4.5 0 1 1-4.5 4.5" },
  done: { word: "Done", glyph: "M2.5 6.2 5 8.5l4.5-5" },
};

/** A state that changes: every value drawn at once in one cell, the one showing marked, so nothing beside it moves. */
function Badge({ state }: { state: JobState }) {
  return (
    <span className={styles.swap}>
      {(Object.keys(BADGES) as JobState[]).map((value) => (
        <span key={value} className={styles.badge} data-tone={value} data-shown={value === state || undefined}>
          <svg viewBox="0 0 12 12" aria-hidden>
            <path d={BADGES[value].glyph} />
          </svg>
          {BADGES[value].word}
        </span>
      ))}
    </span>
  );
}

function Request() {
  return (
    <div className={styles.request}>
      <span className={styles.key}>REQ-212</span>
      <span className={styles.title}>Usage shows last week's limits</span>
    </div>
  );
}

function Job({ scene }: { scene: Scene }) {
  return (
    <div className={styles.row}>
      <span className={styles.title}>Fix the stale usage limits</span>
      <Badge state={scene.job ?? "running"} />
    </div>
  );
}

/** Wide: the request on the left, the job it starts on the right, one line between them. */
function Wide({ scene }: { scene: Scene }) {
  const started = scene.job !== null;
  return (
    <>
      {/* Lines first, so the cards cover their ends. */}
      <svg className={styles.lines} aria-hidden>
        <Line d="M 290 58 C 322 58 318 89 350 89" on={started} />
        <Knot x={296} y={58} on={started} />
      </svg>
      <Card on={scene.request} at={{ left: 24, top: 32, width: 272 }}>
        <Request />
      </Card>
      <Card on={started} at={{ left: 344, top: 70, width: 272 }}>
        <Job scene={scene} />
      </Card>
    </>
  );
}

/** A phone: one column, the request over the job; the column's order carries the sequence, so no line. */
function Compact({ scene }: { scene: Scene }) {
  return (
    <div className={styles.column}>
      <Collapse open={scene.request} reveal="drop">
        <Card on className={styles.step}>
          <Request />
        </Card>
      </Collapse>
      <Collapse open={scene.job !== null} reveal="drop">
        <Card on className={styles.step}>
          <Job scene={scene} />
        </Card>
      </Collapse>
    </div>
  );
}

export default function TemplateScene() {
  return (
    <Stage<Scene>
      width={640}
      height={150}
      compact={{ below: 520, width: 358, height: 132 }}
      initial={initial}
      poster={poster}
      script={script}
      play="loop"
      className={`${look} ${styles.scene}`}
    >
      {(scene, _size, layout: Layout) => (
        <div className={styles.fade} data-shown={scene.shown || undefined}>
          {layout === "compact" ? <Compact scene={scene} /> : <Wide scene={scene} />}
        </div>
      )}
    </Stage>
  );
}
