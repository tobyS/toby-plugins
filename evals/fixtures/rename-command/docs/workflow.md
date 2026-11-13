# The workflow

A change goes through three commands.

1. `/notes:capture` whenever something comes to mind.
2. `/notes:research_codebase` once the task is clear. It reads the code and
   writes `notes/findings.md`.
3. `/notes:plan` when the findings are complete.

If the plan turns up a file nobody has read, go back to
`/notes:research_codebase` instead of guessing.
