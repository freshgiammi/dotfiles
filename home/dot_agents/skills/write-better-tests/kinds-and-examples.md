# Examples behind the rules

Each pattern below is a verdict that has held up, with a neutral example. Match a test to the pattern, not to the example's names.

## Useless tests

### Change-detectors and copies

- **Scaffold constant**: `exposes its package name` asserts a string literal; nothing a user relies on can break it.
- **Literal order**: `names the four groups in order`, `returns the paths sorted` when the order is no contract.
- **Byte snapshot beside a content check**: `writes two-space indented JSON with a trailing newline` next to a test that already reads the file back and checks its content.
- **Copy snapshot**: a help screen asserted line by line; any wording change turns it red and no behaviour does.
- **Metadata pin**: a setting's descriptor fields (label, group, "applies to new sessions") asserted as data.
- **Hand copy of a doc's list**: a test that keeps its own copy of a table the docs hold and never reads the doc.
- **The same default pinned twice**: a defaults test repeating the values the policy tests already pin; keep one pin per documented value.
- **Compiler-guarded literal**: `keeps the _tag discriminator on every error` under a tagged-union type, or `rejects unknown enum values` behind a literal schema; a rename already fails the type check or the decode.

### Vacuous or setup-only

- **A filter that matches nothing**: a rendered-output test that keeps only lines containing a marker the render mode never draws, so it cannot fail.
- **No outcome**: spawns a process, then asserts only that no error was thrown.
- **Type-only**: `expect(x.steer).toBeTypeOf("function")` when the behaviour test of `steer` would already throw on undefined.

### Duplicates at another layer or entry point

- **A frame replay of a reducer test**: driving the UI with key presses to assert the same state transition the reducer test asserts directly.
- **A per-endpoint copy of one gate**: "refuses a call with no token" written for each endpoint, when one middleware owns the check and one test covers it.
- **A front-end copy of a server rule**: the CLI and the MCP tool each assert a refusal the server makes; the server's test is the one that counts.
- **One row of an existing loop**: a standalone test of a single input the looped test already runs.
- **A test of the fixture**: a contract suite run against the in-memory fake while the real implementation is covered over its socket elsewhere.
- **A real-timing twin**: a real boot racing two clients next to a deterministic test-clock version asserting the same outcome; keep the deterministic one.
- **A pure function behind a query**: a retention predicate unit-tested when the test of the real prune already proves the same rows survive.

### Per-row families with identical bodies

- Fifty-two tests of the form `appends and reads back ${kind}` and `rejects a malformed ${kind} payload` share two bodies; fold them into two looped tests with the kind in the failure message.

## Looks removable, is not

### A cover that does not assert the cut's assertion

- A test of "arrows move and wrap, tab and return accept the highlighted item" was cut citing an arrows-only test as cover: Return accepting the item lost its only assertion, and the remaining Return lines asserted the opposite case. A grep for the accept action's identifier found it.
- "Refuses null on a path that is not a setting" looked like a duplicate of an unknown-key test, but that test sends a number, and the validator has a separate branch for null.
- A cover that names a constant (`HUMAN_TOOLS`) is no cover: a constant is not a test.

### Circular covers

- Two tests, a state test and a frame test of the same double-click, each named the other as its cover; cutting both removes the behaviour. List every cut before verifying, so a cover never resolves to another cut.

### Same branch, different input or direction

- A byte cap test with a multi-byte character is the only one that sees a UTF-8 boundary; a sibling with ASCII input is not its cover.
- "Cleans, then caps" and "caps the cleaned text, so stripped characters do not count" assert opposite orders.
- In a delivery table, the only row with a given status is that status's only test.
- "Does not launch over a held lock, and launches once it is gone" covers a direction its sibling (launches exactly once) never checks.

### Different layer or backend that only looks identical

- A process-group kill tested at the transport and again at the body: the body test checks that `exited` is reported only after the tree is gone (ordering), not the kill.
- An adopt guard and a spawn guard that refuse the same input are separate branches; each keeps its test.
- The human-facing and the agent-facing handlers of one command are separate branches.
- A signal list (`SIGTERM`, `SIGINT`, `SIGHUP`) handled by one function: dropping one signal passes every other signal's test, so check which entry a cut removes, by name.
- Removing a check from a shared contract suite is a source change, not a test change.

### State only one test reaches

- A test whose title overclaims, but whose state (a message that arrives after a wake and stays unread) no other test builds, stays; retitle it instead.

### Partial cover inside a whole test

- An error-mapping test that repeats one covered case but also holds the only check of another error's fields stays whole.

### Dead for a good reason

- A test of how the client handles a `resumed` event the server never emits: a source grep for the event is empty, so the case is dead and the test may go. Check the source before you call a cut a loss.

## What makes a test worth keeping

- The only test of one entry point (one signal, one flag, one route).
- The only usage-error test of a command.
- The only test of a replace branch (an existing entry is replaced, not duplicated).
- A traversal guard: an address that is not a bare digest is refused on remove and on get.
- Untrusted-text sanitising: control characters and escape forms removed; a hostile body cannot forge a footer.
- A leak scan that asserts the scanned log is non-empty first, so an empty log cannot pass.
- An identity fall-through: an agent's credential never falls back to the human's.
- An architecture-boundary test (the core imports no adapter); never weaken it.
- Both sides of a window: kept inside the grace period, deleted past it.
- A property test that asserts how many cases it accepted, so it cannot pass vacuously.
- The safety direction: Escape on a force-end confirmation leaves nothing forced.
- The real socket or renderer behaviour no fake covers (ordering of a history window, a quit key destroying the renderer).
- Both halves of a behaviour that crosses a process boundary, one test per side.
