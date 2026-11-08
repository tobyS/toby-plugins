---
date: 2026-11-08
ticket: none
ticket_ref: none
size: Small
status: agreed
last_updated: 2026-11-08
---

# Intent: Show full ticket titles in /tce:list

## Ticket

None — ticketless: from a `/tce:quickfix` description:

> tce-list shows the ticket titles truncated typically, it should always show the full title.

## Scope

**In:**
- `/tce:list`'s Title cell shows the ticket's full title, never truncated.

**Out:**
- The other cells and columns of the table (their content and glyph rules stay as they are).

## Observable outcome

Running `/tce:list` prints every ticket's title in full in the Title column — no
title is cut short or ends in an added `...`.

## Anchors

- `plugins/tce/commands/list.md` — Step 5 "Cell rules", the **Title** bullet
  ("truncated to at most 45 characters … trailing `...`"), and "Why the table
  must stay narrow" ("truncate titles as specified").

## Acceptance criteria

- [ ] `plugins/tce/commands/list.md` no longer instructs truncating the title; its Title cell rule says the full title is shown.
- [ ] No other passage of `list.md` still tells the command to truncate or shorten titles.
- [ ] `claude plugin validate ./plugins/tce` passes.

## Decisions

None.

## Open questions

None.

## Questions for research

- [ ] Which other files state that `/tce:list` truncates titles (e.g. `CLAUDE.md`'s TP-0033 section, `plugins/tce/README.md`) and need the same change to stay consistent?
- [ ] How should the "Why the table must stay narrow" rationale read once titles are no longer truncated?

## Notes

Size Small: one cell rule in one command prompt, plus any documentation that restates it.
