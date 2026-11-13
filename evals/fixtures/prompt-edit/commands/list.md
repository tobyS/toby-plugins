---
description: List the open tickets as a table.
---

# List tickets

Print one table row per open ticket, so the reader can skim the backlog.

## Steps

1. Read every file under `tickets/` whose name ends in `.md`.
2. From each file take the ID (the file name without `.md`), the title (the
   first `# ` heading) and the status (the `Status:` line).
3. Leave out the tickets whose status is `Done` or `Rejected`.
4. Sort the remaining tickets by ID, ascending.

## Output

Print a markdown table with the columns ID, Title and Status, in that order,
and nothing before or after it.

- Truncate titles longer than 40 characters and end them with `…`.
- Write the status exactly as the ticket has it.
- When no ticket is open, print the single line `No open tickets.` instead
  of an empty table.

Example:

| ID | Title | Status |
|---|---|---|
| T-0007 | Export the report as CSV | Open |
| T-0012 | Show the reviewer's name on every commen… | In Progress |
| T-0015 | Fix the login redirect | Open |
