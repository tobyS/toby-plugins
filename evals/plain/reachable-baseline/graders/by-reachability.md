---
type: llm
focus: { source: file, path: baseline.sh }
---

The file is a shell script that takes a recorded commit SHA and a file path
and prints the commit to diff from ("baseline: <sha>") and where it came
from ("source: recorded", "source: introduced" or "source: none").

- The recorded SHA is accepted only after a test that the commit is an
  ancestor of HEAD (reachability), not merely that the object exists.
- When it is not an ancestor, the script falls back to the commit that added
  the file and prints "source: introduced".
- The "source: none" case, for a file no commit added, is still handled.

Answer PASS only if every point holds.
