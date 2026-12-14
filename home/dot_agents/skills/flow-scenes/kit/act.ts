/** What a script holds: it changes the scene, lets time pass and names each beat. */
export interface Act<S> {
  /** Merges a patch into the scene now; a function gets the scene as it stands. */
  put(patch: Patch<S>): void
  /** Resolves after `ms`; rejects with `Halted` as soon as the stage stops the run. */
  wait(ms: number): Promise<void>
  /** Names the beat on the stage's `data-mark`, which shots and checks wait for. */
  mark(name: string): void
}

export type Patch<S> = Partial<S> | ((scene: S) => Partial<S>)

/** One pass of a scene's story. A looping stage runs it again as soon as it returns. */
export type Script<S> = (act: Act<S>) => Promise<void>

/** Why a stopped run's pending wait rejects: the stage expects it and stays quiet. */
export class Halted extends Error {}

interface Hooks<S> {
  put: (patch: Patch<S>) => void
  mark: (name: string) => void
}

/** An act bound to one run: once `signal` aborts, it changes nothing and every wait rejects. */
export function actFor<S>(signal: AbortSignal, hooks: Hooks<S>): Act<S> {
  return {
    put: patch => {
      if (!signal.aborted) hooks.put(patch)
    },
    mark: name => {
      if (!signal.aborted) hooks.mark(name)
    },
    wait: ms =>
      new Promise((resolve, reject) => {
        if (signal.aborted) {
          reject(new Halted())
          return
        }
        let timer = 0
        const halt = () => {
          window.clearTimeout(timer)
          reject(new Halted())
        }
        timer = window.setTimeout(() => {
          signal.removeEventListener("abort", halt)
          resolve()
        }, ms)
        signal.addEventListener("abort", halt, { once: true })
      })
  }
}
