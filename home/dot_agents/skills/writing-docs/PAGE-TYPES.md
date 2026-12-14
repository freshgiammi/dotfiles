# Page types

The anatomy and rules for each of the four page types named in [`SKILL.md`](SKILL.md). Read the section for the type you are writing.

## Tutorial

A lesson. The reader is new, and the goal is a first success they can see, not completeness. You are responsible for the reader getting there.

**Anatomy:** one sentence on where the page starts and where it ends, with what it assumes linked ("It assumes you have installed trama and have a git project") → one action heading per step, each a short paragraph ending in a visible result → where next.

- One path. Pick the default for every choice and say nothing about the alternatives; options go in how-tos.
- Every step produces something the reader can see (output, a screen, a file), so they know it worked. Show the expected output.
- Explain only what the next step needs. Link to explanation pages for the rest.
- It must work every time, from a clean start. Run it end to end after any change to the product it walks through.
- Promise what the reader will do, not what they will understand.

## How-to

A recipe for a reader who already knows what they want and has the basics.

**Anatomy:** title naming the goal ("Move a thread to another harness") → one sentence on when you would do this → prerequisites, if any beyond the basics → one action heading per step, a short paragraph each → the result → where next.

- The title is the task, as the reader would phrase it. "Configure a provider", not "Providers".
- Start from a state the reader is plausibly in, not from installation.
- Steps only. Concepts get one clause or a link; a how-to that teaches is a tutorial or an explanation in disguise.
- Cover the variants a real reader meets ("On Linux, …", "If the branch already exists, …"), and stop there. Usable beats complete.
- One task per page. Two goals means two how-tos linked to each other.

## Reference

A description of the machinery: settings, commands, flags, API, file formats, states, shortcuts. The reader looks something up while working and leaves.

**Anatomy:** one line on what the page lists → entries, in an order the reader can predict (the product's own structure, or alphabetical).

- Every entry has the same shape: name, what it does, type and default, accepted values, what it refuses and how it fails, a short example when the use is not obvious.
- Mirror the structure of the thing described, so the reader can find an entry without searching.
- Describe; don't instruct or argue. Link to the how-to that uses an entry and the explanation that justifies it.
- Complete and exact. A missing or wrong entry sends the reader astray, so generate the list from the source when you can, then add the prose a generator cannot write.
- Tables for flat lists of short entries; a heading per entry when entries need paragraphs.

## Explanation

Discussion for a reader who wants to understand: how a subsystem fits together, why a design is the way it is, what alternatives were rejected.

**Anatomy:** the question the page answers → the short answer → the reasoning, with context, constraints and tradeoffs → related pages.

- Title it as the topic or the question ("How messages reach a thread", "Why every thread gets a worktree"). Avoid catch-all names like "Background" or "Notes".
- This is where the long why lives: the constraint, the alternative considered, the cost accepted. Write it for the reader who will resist the choice. "Containers are mandatory because a test run must be repeatable on any machine" lands better than "use containers".
- Diagrams earn their place here more than anywhere else; draw the real mechanism, with only the parts the text discusses.
- No steps and no exhaustive facts. Link to the how-to and the reference instead.
