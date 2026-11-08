---
date: 2026-11-08T12:13:23Z
git_commit: d32b834b3d39b34dc5ebd83377b8a44c22329b00
branch: main
repository: toby-plugins
topic: "Show full ticket titles in /tce:list"
tags: [research, codebase, tce, tce-list, list-md, table-rendering]
status: complete
last_updated: 2026-11-08
---

# Research: Show full ticket titles in /tce:list

**Date**: 2026-11-08T12:13:23Z
**Git Commit**: d32b834b3d39b34dc5ebd83377b8a44c22329b00
**Branch**: main
**Repository**: toby-plugins

## Research Question

Ticketless intent `thoughts/shared/intents/2026-11-08-list-full-ticket-titles.md`:
`/tce:list`'s Title cell should show the ticket's full title, never truncated.
The other cells and columns are out of scope. The intent asks research to say
(1) which other files state that `/tce:list` truncates titles and need the same
change, and (2) how the "Why the table must stay narrow" rationale reads once
titles are no longer truncated.

## Summary

The truncation rule lives in one shipped file, `plugins/tce/commands/list.md`,
in two passages: the **Title** cell rule (`list.md:132-136`, "truncated to at
most 45 characters", word-boundary cut, trailing `...`) and the "Why the table
must stay narrow" subsection (`list.md:173-181`, "truncate titles as
specified"). A third passage, the glyph rule in "Output format"
(`list.md:161-168`), lists `...` among the allowed ASCII cell contents. The
truncation marker is the only cell content that produces `...`. The example
table (`list.md:208-215`) uses short titles and shows no truncation.

Outside `list.md`, the only other non-historical statement of title
truncation is `CLAUDE.md:1380-1385` (the TP-0033 section on `/tce:list`):
"That is why titles are truncated and cells stay to a word or two".
`plugins/tce/README.md` does not mention truncation. Neither does the
`tickets.md` template's `## Listing tickets` placeholder, `init.md`, or tmt's
`/tmt:list` and `open_tickets.sh`, which print the full title. Mentions under
`thoughts/` are historical records of TP-0033.

The rule was added in TP-0033 (`8882cde`), and its `...` marker was fixed in
`ef3821d`. It answered a renderer behaviour: Claude Code collapses a markdown
table that is wider than the terminal into stacked key/value cards
(anthropics/claude-code#44696). Current web sources say #44696 is closed as
fixed in Claude Code 2.1.141: cells now wrap inside their column instead of
forcing the fallback. The stacked layout still exists in current releases, and
users report that the table's total rendered width, driven by cell content,
still triggers it. In this repo, 53 of 62 ticket titles and 13 of 16 open
titles are longer than 45 characters. The longest open title is 80
characters, and the longest overall is 95.

## Detailed Findings

### The Title cell rule (`plugins/tce/commands/list.md`)

- `list.md:132-136`, in Step 5 "Cell rules": "**Title** — the ticket title,
  **truncated to at most 45 characters**, cut at a word boundary where possible
  and marked with a trailing `...` (three ASCII periods, not the `…` ellipsis
  character — that one is ambiguous-width). Long titles otherwise widen the
  table until the renderer collapses it (see "Why the table must stay
  narrow")."
- The title value comes from Step 2 (`list.md:58-67`). Step 2 runs the
  adapter's `## Listing tickets` mechanism and collects "title" per ticket,
  with no length handling. For this repo the adapter takes the title from the
  `# TP-NNNN: <title>` heading with the prefix stripped
  (`.claude/tce/tickets.md`, "Listing tickets").
- The column order (`list.md:125-126`) puts `Title` second, after `Ticket`.

### The glyph rule that names `...` (`list.md:161-168`)

- "**Only single-width, text-presentation characters in cells.** The non-ASCII
  glyph set is exactly three: `✓` (U+2713), `–` (U+2013) and `└─` (U+2514
  U+2500); everything else in a cell is plain ASCII (`~`, `?`, `/`, `...`,
  digits and letters)."
- `...` appears in that ASCII list because the truncation marker needs it. No
  other cell rule produces `...`. `~` comes from the sidecar progress, `?`
  from unknown progress and failed `stage.sh`, `/` from `n/m`.
- The same bullet bans `…` (U+2026) by name. That ban dates from the TP-0033
  gate fix (below).

### The "Why the table must stay narrow" rationale (`list.md:173-181`)

- Full text: "When a table exceeds the terminal width, Claude Code's renderer
  collapses it into stacked key/value cards — one card per row — which
  destroys the skimmability that is the whole point of this command. Keep the
  table as narrow as the content allows: truncate titles as specified, and keep
  every other cell to a word or two. The same flattening happens in
  screen-reader mode and in non-interactive (`-p`) output, so put the ticket ID
  first and keep headings short enough that a `Heading: value` reading still
  makes sense."
- The paragraph does three things. It states the collapse behaviour. It gives
  two narrowness instructions: truncate titles, and keep every other cell to a
  word or two. It sets the ID-first and short-heading rules for the flattened
  readings (screen reader, `-p`). Only the title instruction refers to
  truncation. The "every other cell" clause covers cells the intent leaves out
  of scope.
- The Title cell rule points to this subsection by name (`list.md:135-136`).

### Other statements of title truncation

The search covered every `.md`, `.sh` and `.json` file outside `thoughts/`,
for "truncat", "45 char", "narrow" and "title":

- `CLAUDE.md:1380-1385`, in the "`/tce:list` splits enumeration from
  derivation (TP-0033)" section: "One output constraint is a platform fact,
  not taste: Claude Code's renderer lays markdown tables out itself (so cells
  are never hand-padded), but **collapses a table that exceeds the terminal
  width into stacked key/value cards**, which destroys the skimmability the
  command exists for. That is why titles are truncated and cells stay to a
  word or two — and why emoji-presentation glyphs (`✅`) are banned in cells
  while `✓` (U+2713, Neutral width) is used instead." This is the only other
  live statement.
- `plugins/tce/README.md:245`: the command catalog row "List tickets with
  their tce stage (research / plan / implementation)". No truncation or width
  statement.
- `plugins/tce/templates/tce/tickets.md:68-83`, the `## Listing tickets`
  placeholder: requires "canonical ID, title and status". No length statement.
- `plugins/tce/commands/init.md:766-772`, the 1.2.0 Idempotency bullet for
  `## Listing tickets`: no title statement.
- `plugins/tmt/commands/list.md:13` and `plugins/tmt/scripts/open_tickets.sh:56-64`:
  tmt's own listing prints `ID: TITLE` with the full title.
- Every other "truncat" hit outside `thoughts/` concerns Bash output
  truncation (`verifier.md:63`, `implementer.md:84`, tsf files), not titles.

### Current title lengths in this repo (measured)

Titles were measured from line 1 of every `thoughts/shared/tickets/TP-*.md`,
with the `# TP-NNNN: ` prefix stripped (the adapter's rule):

- 62 tickets. 53 have a title longer than 45 characters. The longest is 95
  characters.
- 16 tickets are not Done or Rejected, which is the default listing. 13 of
  them are over 45 characters, and the longest is 80.

### Renderer behaviour today (web research)

- **anthropics/claude-code#44696** ("Wide markdown tables collapse into stacked
  key-value cards"): closed as completed on 2026-05-14. The bot comment says
  "fixed as of version 2.1.141". The issue was locked on 2026-07-04. Two
  later comments report the stacked fallback still fires on wider tables. One
  says "column count isn't the trigger, total rendered width is."
  https://github.com/anthropics/claude-code/issues/44696
- **Changelog** (https://raw.githubusercontent.com/anthropics/claude-code/main/CHANGELOG.md):
  - 2.1.141: "Fixed markdown tables with cell wrapping falling back to the
    vertical key-value layout instead of rendering as a bordered … grid
    (regression in 2.1.136)". Cells wrap inside their column.
  - 2.1.152: names the "narrow-terminal stacked layout".
  - 2.1.314: "Fixed markdown tables jumping between grid and stacked layouts on
    half-typed rows while streaming". Both layouts exist in the current line.
- **#82950** ("Make the markdown-table → Header:-value list fallback
  configurable", closed not-planned 2026-09-16): reports the trigger is
  content width, not column count. A 4-column table with long cells falls back
  at about 100 terminal columns and becomes a grid again at about 120. The
  layout re-evaluates on resize. https://github.com/anthropics/claude-code/issues/82950
- **#24949**, an earlier report of the same collapse, was stale-closed. A
  commenter says `COLUMNS=220` in settings was ignored.
  https://github.com/anthropics/claude-code/issues/24949
- **#37808**: OSC 8 link sequences inflated measured column width. Closed as
  a duplicate of #16321. https://github.com/anthropics/claude-code/issues/37808
- **Accessibility docs** (https://code.claude.com/docs/en/accessibility.md):
  screen reader mode renders tables as "`Header: value` sentences instead of a
  box-character grid". `-p` output is plain text
  (https://code.claude.com/docs/en/headless.md). This matches the existing
  `list.md:179-181` sentence.
- No official doc states the grid/stacked threshold. Whether a minimum column
  width or a row-height limit applies after 2.1.141 is undocumented.

## Code References

- `plugins/tce/commands/list.md:58-67` — Step 2 collects the title per ticket from the adapter
- `plugins/tce/commands/list.md:125-126` — column order, `Title` second
- `plugins/tce/commands/list.md:132-136` — the Title cell rule: 45-character truncation, `...` marker, pointer to the narrow-table subsection
- `plugins/tce/commands/list.md:161-168` — single-width glyph rule; `...` in the allowed ASCII list; `…` banned
- `plugins/tce/commands/list.md:173-181` — "Why the table must stay narrow": collapse behaviour, "truncate titles as specified", "every other cell to a word or two", ID-first and short headings for flattened readings
- `plugins/tce/commands/list.md:203-218` — example table (short titles, no truncation shown)
- `CLAUDE.md:1380-1385` — TP-0033 section: "That is why titles are truncated and cells stay to a word or two"
- `CLAUDE.md:1335-1378` — the TP-0033 section and its RULE (stage.sh/list.md span; `## Listing tickets` span), which the Title cell rule is not part of
- `plugins/tce/README.md:245` — catalog row, no truncation statement
- `plugins/tmt/scripts/open_tickets.sh:56-64` — tmt's listing prints the full title
- `plugins/tce/.claude-plugin/plugin.json:3` — tce version `1.8.0`

## Architecture Documentation

- `list.md` is a prompt. No script renders the table. `stage.sh` supplies
  only stage data, and the title comes from the adapter's enumeration, run by
  the model. A change to the Title cell rule changes no script or machine
  contract. The `stage.sh` six-line record and its `source:` vocabulary
  (`list.md:96-114`) do not involve titles.
- CLAUDE.md's TP-0033 RULE (`CLAUDE.md:1371-1375`) binds `stage.sh` ↔
  `list.md` and the `## Listing tickets` section ↔ template / `init.md` /
  `refresh.md` / README. Cell rendering rules belong to neither span. The
  section's closing paragraph (`CLAUDE.md:1380-1385`) restates the rendering
  constraint as background.
- `/tce:list` is unflagged (no `disable-model-invocation`) by decision
  (`CLAUDE.md`, TP-0017 section). Its frontmatter grants only `stage.sh`
  (`list.md:4`). It has no dialog site.
- Releases: per `CLAUDE.md` "Releasing", a version bump touches the plugin's
  `plugin.json` and the matching `.claude-plugin/marketplace.json` entry. The
  tag is handed to the human. The standing rules in `CLAUDE.md` classify a
  behaviour change as a minor bump and put the release phase last, after
  verification.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-09-09-TP-0033-tce-list-workflow-stage.md:339-346`
  — the TP-0033 web research found #44696 ("roughly 6+ columns of moderate
  width"). The table has 8 columns (7 without Priority). The collapse was
  "raised with the user, who chose to keep the locked columns and truncate
  titles."
- `thoughts/shared/plans/2026-09-09-TP-0033-tce-list-workflow-stage.md:646-660`
  — implementation log for phase 4: "a 45-character title cap and a 'why the
  table must stay narrow' rule are in the command."
- `thoughts/shared/plans/2026-09-09-TP-0033-tce-list-workflow-stage.md:627-629`
  — manual check confirmed 2026-09-10 that the table did not collapse at the
  user's terminal width ("7 columns rendered, Priority omitted for tmt; titles
  truncated to 45 characters").
- `thoughts/shared/plans/2026-09-09-TP-0033-tce-list-workflow-stage.md:656-660`
  and `:860-864` — the plan-compliance gate caught the truncation rule's
  original `…` (U+2026) marker as outside the locked glyph set. It was
  replaced with three ASCII periods (commit `ef3821d`). The `...` entry in
  the ASCII list and the explicit `…` ban come from that fix.
- `git log -- plugins/tce/commands/list.md`: `8882cde` (added, tce 1.2.0),
  `ef3821d` (glyph fix), `fca6803` (TP-0045a Intent column), `13164b8`
  (TP-0045e grant unquoting).

## Related Research

- `thoughts/shared/research/2026-09-09-TP-0033-tce-list-workflow-stage.md` — the original `/tce:list` research, including the renderer and glyph-width analysis

## Open Questions

1. **What the "Why the table must stay narrow" subsection says once titles are
   full.** Its title clause ("truncate titles as specified", `list.md:178`)
   loses its referent. The rest still applies: the collapse behaviour,
   "every other cell to a word or two", and ID-first and short headings for
   flattened readings. Current Claude Code wraps cell text inside a column
   (2.1.141). The stacked layout still triggers on total rendered width. In
   this repo 13 of 16 default-listed titles exceed 45 characters, up to 80.
   The choices: (a) keep the subsection and replace the title clause with a
   statement that the Title column is the one cell exempt from narrowness,
   accepting wrapping or a collapse at narrow terminals; (b) keep the
   subsection unchanged except for deleting the title clause; (c) something
   else the human names.
2. **Whether `...` stays in the allowed ASCII list at `list.md:163`.** Only the
   truncation marker produces it. A full title can still contain `...` as
   part of its own text. The choice is between removing it from the list
   (leaving `~`, `?`, `/`, digits and letters) and keeping the list as it
   stands. Intent criterion 2 ("no other passage of `list.md` still tells the
   command to truncate or shorten titles") does not cover it, because the
   list does not instruct truncation.

## Practice candidates

None.
