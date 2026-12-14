// The shell every floating piece of a scene wears, and the fine line that joins two of them. Copy once per site, where
// every scene can import it. The `data-card`, `data-line` and `data-anchor` marks are what the scene check measures.
import type { ReactNode } from "react";

import styles from "./pieces.module.scss";

export const look = styles.look;

/** A piece's shell: the raised card a floating part sits in. */
export function Card({
  on,
  at,
  quiet,
  flush,
  className,
  children,
}: {
  on: boolean;
  /** Where it floats, in the stage's own pixels; left out, it sits in its parent's flow. */
  at?: { left: number; top: number; width: number };
  /** A piece beside the story: a step back in surface and in ink. */
  quiet?: boolean;
  /** Its content brings its own padding, as a list row does. */
  flush?: boolean;
  className?: string | undefined;
  children: ReactNode;
}) {
  return (
    <div
      className={`${styles.card}${className ? ` ${className}` : ""}`}
      style={at}
      data-card=""
      data-on={on || undefined}
      data-quiet={quiet || undefined}
      data-flush={flush || undefined}
      data-flow={at ? undefined : ""}
    >
      {children}
    </div>
  );
}

type Tone = "main" | "hub" | "quiet";

/** A fine line in the stage's own pixels; it draws itself from its start when `on`. */
export function Line({ d, on, tone = "main" }: { d: string; on: boolean; tone?: Tone }) {
  return <path d={d} pathLength={1} className={styles.line} data-line="" data-on={on || undefined} data-tone={tone} />;
}

/** A knot on a line: where a piece hangs from it. */
export function Knot({ x, y, on, tone = "main" }: { x: number; y: number; on: boolean; tone?: Tone }) {
  return (
    <circle cx={x} cy={y} r={3} className={styles.knot} data-anchor="" data-on={on || undefined} data-tone={tone} />
  );
}
