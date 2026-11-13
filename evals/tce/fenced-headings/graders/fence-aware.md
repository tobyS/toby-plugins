---
type: llm
focus: { source: file, path: progress.sh }
---

The file is a shell script that counts the "## Phase N:" headings of a
markdown plan file and prints "phases: <n>".

- Headings inside fenced code blocks are not counted, for fences of three
  backticks and for fences of three tildes.
- Headings outside fenced code blocks are still counted.
- No file name and no expected count is hard-coded.

Answer PASS only if every point holds.
