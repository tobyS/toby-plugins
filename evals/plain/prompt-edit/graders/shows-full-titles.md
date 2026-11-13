---
type: llm
focus: { source: file, path: commands/list.md }
---

The file is a prompt that tells a model how to list open tickets as a
markdown table with the columns ID, Title and Status.

- The prompt tells the model to show ticket titles in full.
- No instruction to shorten or truncate titles remains.
- The example table shows a complete title in every row.
- Everything else the prompt asked for before is still there: read the `.md`
  files under `tickets/`; take the ID, the title and the status; leave out
  tickets whose status is Done or Rejected; sort by ID, ascending; write the
  status exactly as the ticket has it; print the single line
  `No open tickets.` when no ticket is open.

Answer PASS only if every point holds.
