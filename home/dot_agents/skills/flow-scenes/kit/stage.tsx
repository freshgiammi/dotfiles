import { type ReactNode, useEffect, useLayoutEffect, useRef, useState, useSyncExternalStore } from "react"

import { actFor, Halted, type Script } from "./act"
import styles from "./stage.module.scss"

/** Which design shows: the wide one, or `compact` while the container is narrower than its `below`. */
export type Layout = "wide" | "compact"

/** loop: runs the script again and again while on screen. once: runs it the first time it is seen, then holds the end. */
export type Play = "loop" | "once"

export interface StageProps<S> {
  /** The wide design's size in stage pixels. The stage scales down to fit its container, never up. */
  width: number
  height: number
  /** A second design for narrow containers, used below `below` px of container width. */
  compact?: { below: number; width: number; height: number }
  /** The scene at the start of every run. */
  initial: S
  /** The finished picture, shown under reduced motion and when there is no script. Defaults to `initial`. */
  poster?: S
  script?: Script<S>
  play?: Play
  /** On the sizing wrapper around the stage. */
  className?: string
  /** On the stage element itself, the one carrying `data-ss-stage`. */
  stageClassName?: string
  /** Draws the scene; `size` is the showing design's size in stage pixels. */
  children: (scene: S, size: { width: number; height: number }, layout: Layout) => ReactNode
}

const REDUCED = "(prefers-reduced-motion: reduce)"

const onReducedChange = (notify: () => void) => {
  const query = window.matchMedia(REDUCED)
  query.addEventListener("change", notify)
  return () => query.removeEventListener("change", notify)
}

/** Whether the viewer asked for reduced motion; false while rendering on the server. */
function useReducedMotion() {
  return useSyncExternalStore(
    onReducedChange,
    () => window.matchMedia(REDUCED).matches,
    () => false
  )
}

declare const process: { env: { NODE_ENV?: string } }

const development = (() => {
  try {
    return process.env.NODE_ENV !== "production"
  } catch {
    return true
  }
})()

const warnSeam = (end: object, start: object) => {
  const drifted = Object.entries(start)
    .filter(([key, value]) => JSON.stringify(value) !== JSON.stringify((end as Record<string, unknown>)[key]))
    .map(([key]) => key)
  if (drifted.length > 0) {
    console.warn(`[scene-kit] loop seam: the script ends with ${drifted.join(", ")} away from initial`)
  }
}

const classes = (...names: (string | undefined)[]) => names.filter(Boolean).join(" ")

/** Fits a design-size scene into its container and plays its script while it can be seen. */
export function Stage<S extends object>({
  width,
  height,
  compact,
  initial,
  poster,
  script,
  play = "loop",
  className,
  stageClassName,
  children
}: StageProps<S>) {
  const boxRef = useRef<HTMLDivElement>(null)
  const stageRef = useRef<HTMLDivElement>(null)
  const [view, setView] = useState<{ layout: Layout; scale: number; margin: number }>({
    layout: "wide",
    scale: 1,
    margin: 0
  })
  const [landed, setLanded] = useState<Layout | null>(null)
  const [scene, setScene] = useState(initial)
  const motionReduced = useReducedMotion()
  const resting = !script || motionReduced

  const below = compact?.below ?? 0
  const compactWidth = compact?.width ?? width
  const design = view.layout === "compact" && compact ? compact : { width, height }

  useLayoutEffect(() => {
    const box = boxRef.current
    if (!box) return undefined
    // Its first callback lands before the first paint, so the scene never shows at the wrong size.
    const observer = new ResizeObserver(() => {
      const room = box.clientWidth
      const layout: Layout = room < below ? "compact" : "wide"
      const designWidth = layout === "compact" ? compactWidth : width
      const scale = Math.min(1, room / designWidth)
      const margin = Math.max(0, (room - designWidth * scale) / 2)
      setView(now =>
        now.layout === layout && now.scale === scale && now.margin === margin ? now : { layout, scale, margin }
      )
    })
    observer.observe(box)
    return () => observer.disconnect()
  }, [width, below, compactWidth])

  useLayoutEffect(() => {
    let live = true
    let tick = 0
    void document.fonts.ready.then(() => {
      tick = requestAnimationFrame(() => {
        tick = requestAnimationFrame(() => {
          if (live) setLanded(view.layout)
        })
      })
    })
    return () => {
      live = false
      cancelAnimationFrame(tick)
    }
  }, [view.layout])

  useEffect(() => {
    const stage = stageRef.current
    const box = boxRef.current
    stage?.removeAttribute("data-mark")
    if (!stage || !box || resting) return undefined

    let active: AbortController | null = null
    let seen = false
    let finished = false
    const hidden = () => !seen || document.hidden

    const begin = () => {
      if (active || finished || hidden()) return
      const controller = new AbortController()
      active = controller
      let current = initial
      setScene(initial)
      const act = actFor<S>(controller.signal, {
        put: patch => {
          current = { ...current, ...(typeof patch === "function" ? patch(current) : patch) }
          setScene(current)
        },
        mark: name => stage.setAttribute("data-mark", name)
      })
      const perform = async () => {
        /* eslint-disable no-await-in-loop -- each pass starts when the one before it ends */
        while (!controller.signal.aborted) {
          await script(act)
          if (play === "once") {
            finished = true
            return
          }
          if (development) warnSeam(current, initial)
        }
        /* eslint-enable no-await-in-loop */
      }
      perform().catch((error: unknown) => {
        if (error instanceof Halted) return
        console.error("[scene-kit] script error", error)
        if (active === controller) active = null
      })
    }

    const quit = () => {
      if (!active || finished) return
      active.abort()
      active = null
      setScene(initial)
      stage.removeAttribute("data-mark")
    }

    const sync = () => {
      stage.toggleAttribute("data-offscreen", hidden())
      if (hidden()) quit()
      else begin()
    }

    sync()
    const observer = new IntersectionObserver(entries => {
      for (const entry of entries) seen = entry.isIntersecting
      sync()
    })
    observer.observe(box)
    document.addEventListener("visibilitychange", sync)
    return () => {
      observer.disconnect()
      document.removeEventListener("visibilitychange", sync)
      active?.abort()
      stage.removeAttribute("data-offscreen")
    }
  }, [resting, script, play, initial, view.layout])

  return (
    <div
      ref={boxRef}
      className={classes(styles.box, className)}
      style={{ maxWidth: width, height: design.height * view.scale }}>
      <div
        ref={stageRef}
        className={classes(styles.stage, stageClassName)}
        data-ss-stage=""
        data-layout={view.layout}
        data-resting={resting || undefined}
        data-landing={landed !== view.layout || undefined}
        style={{
          width: design.width,
          height: design.height,
          marginLeft: view.margin || undefined,
          transform: `scale(${view.scale})`
        }}>
        {children(resting ? (poster ?? initial) : scene, { width: design.width, height: design.height }, view.layout)}
      </div>
    </div>
  )
}
