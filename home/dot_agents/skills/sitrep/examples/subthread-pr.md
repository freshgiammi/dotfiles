## Sitrep: review of the branch-tracking round two

**Not ready to merge. One high finding and three medium ones block it, and five low ones can follow.**

### Findings

- **High:** a worktree removed after the thread's last turn loses its branches, and the Diff pane keeps reading the dead path. Smallest fix: the daemon marks the folder gone when a read finds no worktree at its path.
- **Medium:** `agents.poll` returns duplicate rows for an ended subthread opened beside its parent. Fix: deduplicate by id before sorting.
- **Medium:** an answer start can hold the transcript fold with no time limit, because `handOff` runs several git calls per branch. Fix: run it under a timeout, as the turn-end read already does.
- **Medium:** each tool read that hits a known repo walks the reflog, so 200 file reads in a folder repo cost about 200 serial git batches. Fix: note branches once per repo per turn.

The five low findings are in the review thread, [thread 390](/t/390).

### Status

```visualization.page
<div class="list">
  <h2>Status <span class="count">3</span></h2>
  <div class="item">
    <span>Branch and session diff tests<small class="muted">Two files, 17 tests</small></span>
    <span class="badge" data-tone="success"><i class="icon" data-icon="check"></i>Pass</span>
  </div>
  <div class="item">
    <span>Compact-format edge values<small class="muted">Checked against Node's Intl</small></span>
    <span class="badge" data-tone="success"><i class="icon" data-icon="check"></i>Pass</span>
  </div>
  <div class="item">
    <span>Full test suite<small class="muted">Only the two files above ran</small></span>
    <span class="badge" data-tone="muted"><i class="icon" data-icon="clock"></i>Not run</span>
  </div>
</div>
```

### Questions

1. Have the high and medium findings fixed on this branch before the replay you asked for? Recommended: yes. The replay should show the final logic.
