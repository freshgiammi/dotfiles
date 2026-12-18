## Sitrep: release action and in-app update

**Built and documented. Nothing is committed yet, and the release workflow has never run.**

### What changed

- **Added** a release workflow. A run bumps every version by the bump you pick, commits it to `main`, tags it, builds the DMG and the Flatpak, and publishes them with GitHub's generated notes as the changelog.
- **Added** a one-click update in Settings › Daemon. It lists up to three newer releases with their notes, downloads the new app, checks its size and SHA-256, swaps it into Applications and reopens. The old copy stays in `~/.local/share/trama/updates/previous` for rollback.
- **Changed** the two lifecycle tests that pinned the version to `0.1.0`, so a release does not turn the suite red.
- **Changed** the install docs to describe the release and update steps.

```mermaid
flowchart LR
  A[Run release, pick bump] --> B[Bump versions and tag main]
  B --> C[Build DMG and Flatpak]
  C --> D[Publish with notes]
  D --> E[App offers newer releases]
  E --> F[Download, verify, swap, reopen]
```

```visualization.page
<div class="list">
  <h2>Status <span class="count">8</span></h2>
  <div class="item">
    <span>Version bump, dry run<small class="muted">21 files bumped, frozen-lockfile install passes</small></span>
    <span class="badge" data-tone="success"><i class="icon" data-icon="check"></i>Pass</span>
  </div>
  <div class="item">
    <span>Download host allowlist<small class="muted">The test fails without the allowlist, passes with it</small></span>
    <span class="badge" data-tone="success"><i class="icon" data-icon="check"></i>Pass</span>
  </div>
  <div class="item">
    <span>Touched packages, after review fixes<small class="muted">Lint clean, package suites green</small></span>
    <span class="badge" data-tone="success"><i class="icon" data-icon="check"></i>Pass</span>
  </div>
  <div class="item">
    <span>Settings › Daemon update block<small class="muted">Mock, light and dark shots</small></span>
    <span class="badge" data-tone="success"><i class="icon" data-icon="check"></i>Pass</span>
  </div>
  <div class="item">
    <span>Fresh-context critic review<small class="muted">10 findings: 8 fixed, 1 minor left, 1 needs Linux</small></span>
    <span class="badge" data-tone="warning"><i class="icon" data-icon="warning"></i>Partly fixed</span>
  </div>
  <div class="item">
    <span>Real release run on GitHub<small class="muted">Run it once with a patch bump</small></span>
    <span class="badge" data-tone="muted"><i class="icon" data-icon="clock"></i>Not run</span>
  </div>
  <div class="item">
    <span>Download, swap and relaunch<small class="muted">Only the disk-image steps ran, against a toy image</small></span>
    <span class="badge" data-tone="muted"><i class="icon" data-icon="clock"></i>Not run</span>
  </div>
  <div class="item">
    <span>Flatpak install and relaunch<small class="muted">Needs a Linux host</small></span>
    <span class="badge" data-tone="muted"><i class="icon" data-icon="clock"></i>Not run</span>
  </div>
</div>
```

### Decided for you

| Decision | Why |
|---|---|
| One release workflow file, so the manual build-only runs are gone | One path to a release |
| Every non-plugin package moves in lockstep | The app and the daemon share one version |
| The Update block stays hidden while GitHub is off | No standing error for a deliberate choice |

### Questions

1. Turn on GitHub's immutable releases for the repo now, and add release signing later? Recommended: yes. Signing needs a key only you can create.
2. Ask for a confirm when an agent is still working, the way Stop asks today? Recommended: yes.
3. Commit the workflow, the updater and the skill note as three commits, and open a pull request? Recommended: yes. The workflow does nothing until it is on `main`.
4. Test the Flatpak update on a Linux machine before the first Linux release? Recommended: yes.
