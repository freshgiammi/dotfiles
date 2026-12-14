import type { ReactNode } from "react"

import styles from "./collapse.module.scss"

export interface CollapseProps {
  /** Shown at full height when true, folded to nothing when false; the children stay mounted either way. */
  open: boolean
  /**
   * clip: the opening edge uncovers the content in place, for rows and text.
   * drop: the content slides down whole into the opening space, for cards and messages.
   */
  reveal?: "clip" | "drop"
  className?: string
  children: ReactNode
}

/** Opens and closes its content's height, so whatever follows it moves along. */
export function Collapse({ open, reveal = "clip", className, children }: CollapseProps) {
  return (
    <div
      className={className ? `${styles.collapse} ${className}` : styles.collapse}
      data-expanded={open || undefined}
      data-entry={reveal}
      aria-hidden={!open || undefined}>
      <div className={styles.window}>
        <div className={styles.content}>{children}</div>
      </div>
    </div>
  )
}
