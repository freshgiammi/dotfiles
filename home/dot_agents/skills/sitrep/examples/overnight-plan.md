## Sitrep: overnight monorepo and editor plan

**Plan drafted and changed once: the sidebar stays published until the editor moves into the website. Nothing is changed in code yet.**

### What changed

- **Changed** the order so inlining the sidebar is the last step. The editor needs the published sidebar until it moves into the website.
- **Added** three tracks: the monorepo and widgets, the editor's toolchain and host-driven package, then the editor moves into the website and the sidebar follows.
- **Changed** the editor package to never be published. It moves into the monorepo as a private package, since only the website uses it.

```mermaid
flowchart LR
  A0[Vite+ spike] --> A[Monorepo and widgets]
  B[Editor toolchain and host-driven package] --> C1[Editor into website]
  A --> C1
  C1 --> C2[Website hosts editor routes]
  C2 --> C3[Sidebar inlined last]
```

```visualization.page
<div class="list">
  <h2>Status <span class="count">3</span></h2>
  <div class="item">
    <span>Plan file written<small class="muted">plan.md in the thread's outputs</small></span>
    <span class="badge" data-tone="success"><i class="icon" data-icon="check"></i>Pass</span>
  </div>
  <div class="item">
    <span>Code changed<small class="muted">Nothing before your go</small></span>
    <span class="badge" data-tone="muted"><i class="icon" data-icon="clock"></i>Not run</span>
  </div>
  <div class="item">
    <span>Dev server and backend calls<small class="muted">Backend services are down at weekends</small></span>
    <span class="badge" data-tone="muted"><i class="icon" data-icon="clock"></i>Not run</span>
  </div>
</div>
```

### Decided for you

| Decision | Why |
|---|---|
| Checks are tsc, ESLint, Vitest, the production build and Storybook | No dev server and no backend calls, since the backend is down at weekends |

### Questions

1. Start Track A and Track B now, unattended, as planned? Recommended: yes. You confirmed the plan's six answers.
