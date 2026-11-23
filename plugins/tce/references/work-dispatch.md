<!--
Runtime reference for the commands that run work-loop.md (/tce:work,
/tce:research, /tce:plan, /tce:implement, /tce:quickfix). Read at the point of
use — always in full, even if already read earlier in the session — by every
such command when it derives its position (work-loop.md Step 4) and before each
dispatch. Never copied into consuming projects.

Changes to this file are command-contract changes under the CLAUDE.md rule
"tce: the step commands are orchestrators": the payloads are the agents' "What you
receive" sections seen from the other side (return-shape span: agent-returns.md,
the six agents, work-loop.md, this file), and the bounds are the fix-loop span
(plan-document-template.md, implementer.md, verifier.md, this file). The
signal for a plan's open questions is the `## Questions for you` heading the
planner writes (brief/question-layout span: plan-document-template.md,
planner.md, work-brief.md, work-loop.md Step 6, this file). Change one
side and you change the other in the same commit. The profile's
**Plan stop** line, one of the signals, belongs to the profile section's
lifecycle (CLAUDE.md, "Agreed profile sections").

Contents:
1. The position table
2. Payloads, per agent and mode
3. Bounds
4. Resume and re-dispatch
5. Rendering what reaches the human
-->

# The position table

The position is always derived from disk, never from the conversation. Read
the signals, then take the **first** row that matches.

Signals:

`<ID>` is the canonical ticket ID or, for a ticketless intent, the intent's
slug (work-loop.md, Entry).

- `stage.sh <ID>` — `research:`, `plan:`, `progress:` (`k/N`, `?/N` or empty)
  and `source:` (`log | sidecar | unknown | no-plan`).
- `ticket.sh <ID>` — a path under `thoughts/shared/dossiers/` means a dossier
  exists.
- In the plan, `grep -n` for: `^## Verification`, the verifier's `suites:`
  line and its `— not met —` lines; `^## Implementation Closeout` and its
  `**Manual verification**` and `**Merge reference**` lines;
  `\*\*Base commit\*\*`; `Final fix rounds`; and `^## Questions for you` — a
  draft whose questions are still open (work-loop.md Step 6 point 5). It
  does not change the row: a plan with or without that section is row 8
  until its first log exists.
- In the research document, `grep -n` for its `git_commit:` line.
- In the intent, `grep -n` for its `design:` frontmatter line — `pending`
  stops the run at work-loop.md Step 3, before any dispatch.
- In `profile.md`, the **Plan stop** line of its `## Presentation` section:
  `questions only` or `always`, and `always` when the section or the line is
  missing. It does not change the row either: it decides whether row 8's
  plan stop asks for approval when the plan has no open questions
  (work-loop.md Step 6 point 5).

Reading these lines is how the orchestrator reads the documents — never their
body.

| # | When | Next step |
|---|---|---|
| 1 | Closeout's Merge reference says `undelivered:` | delivery (Step 10), then rewrite the Merge reference line, and re-derive |
| 2 | Closeout's Manual verification says `verified by agent` or `confirmed by user` | report done, stop |
| 3 | Closeout's Manual verification says `pending:` | Step 12 (items for you to check) |
| 4 | a dossier exists | delivery, then closeout |
| 5 | `k/N` with `k = N`, `## Verification` exists, no `— not met —` line, no ❌ on its `suites:` line | dossier |
| 6 | `k/N` with `k = N` | verify |
| 7 | `k/N` with `k < N`, or `source: sidecar` | implement (sidecar: `phase: first-incomplete`) |
| 8 | plan exists, `source: unknown` | presentation, then the plan stop |
| 9 | research exists, no plan | plan |
| 10 | no research | research |

Row 1 comes first: a closeout written by a lane without delivery carries both
`undelivered:` and a final Manual verification value, and below the "done"
row it would never be delivered.

A phase logged `❌ Blocked` or `⚠️ Partial` is not done, so row 7 sends
the implementer back to it; the implementer reads its log and continues. On
`source: sidecar` the first implementer dispatch transcribes the legacy
sidecar's progress into the plan's logs, after which `stage.sh` reports
`source: log`.

Row 7 is one dispatch, not one phase: the implementer builds from the phase
it is given onward and may complete several before it returns. `stage.sh`'s
`k` after the return says how far it got, and the row matches again while
`k < N` (work-loop.md Step 7).

# Payloads

Dispatch with "Use the tce:<agent> agent" and a prompt of exactly these
`key: value` lines — paths relative to the project root, never contents. Every
payload starts with the common block:

```
ticket: [PREFIX]-XXXX            (or: none — a ticketless intent)
ticket-file: <path, or none for a hosted ticket system; none when ticket: none>
intent: <path>
references: <the plugin's references directory>
profile: .claude/tce/profile.md
tickets: .claude/tce/tickets.md
```

With `ticket: none` the intent is the only input. The document ID is the
intent's **slug**: its filename without the leading `YYYY-MM-DD-` and the
`.md`. `stage.sh` and `ticket.sh` take the slug where they would take a ticket
ID; `parent:` is always `none`.

Then, per agent and mode:

- **researcher** — `parent: <ticket, research, plan paths of the parent, or
  none>`, `branch: <current branch>`.
- **planner, `mode: write`** — `research: <path>`, `parent: …`,
  `mode: write`.
- **planner, `mode: answer`** — `research:`, `parent:`, `plan: <path>`,
  `mode: answer`, `answers:` followed by each question's `Header:` label and
  the human's answer, verbatim, one per line — or `answers: recommended`
  when the human approved without answering; optionally `push-back:`
  followed by free text the reply carried beside its answers, verbatim.
- **planner, `mode: revise`** — `research:`, `parent:`, `plan: <path>`,
  `mode: revise`, `push-back:` followed by the human's text, verbatim; when
  the reply also answered questions, `answers:` as on `answer`.
- **planner, `mode: challenge-fix`** — `research:`, `parent:`, `plan:`,
  `mode: challenge-fix`, `findings:` followed by the challenger's `fail`
  lines, verbatim.
- **plan-challenger, `mode: plan`** — `plan:`, `research:`, `mode: plan`.
- **plan-challenger, `mode: brief`** — `plan:`, `research:`, `mode: brief`,
  and `brief:` followed by the presenter's last return before its block (the
  brief or the delta), verbatim. (In both modes it takes `intent:`,
  `profile:` and `references:` from the common block and ignores the rest.)
- **presenter** — `artifact: <path>`, `kind: brief | delta | intent |
  dossier`; on `brief`, `delta` and `dossier` also `research: <path>` (a
  dossier summary lists the research's practice candidates); on `delta` also
  `changes:` followed by the planner's change lines, verbatim; on a re-run
  after the brief check also `findings:` followed by the challenger's `fail`
  lines, verbatim.
- **implementer, `mode: phase`** — `research:`, `plan:`,
  `research-baseline: <sha or none>` (Step 7 point 1), `mode: phase`,
  `phase: <k+1>` (or `first-incomplete` on `source: sidecar`), `phases: <N>`,
  and — only while the plan has no `**Base commit**` — `base-commit: <sha>`,
  the output of `git rev-parse HEAD` taken right before this dispatch.
  `phase:` is the phase to start with: the dispatch builds from it onward.
- **implementer, `mode: fix`** — `research:`, `plan:`, `research-baseline:`,
  `mode: fix`,
  `findings:` followed by the verifier's lines before its block, verbatim.
- **verifier** — `research:`, `plan:`, `baseline: <sha>`,
  `baseline-source: recorded | introducing`, `mode: verify | dossier`; in
  `dossier` mode also `concerns:` followed by every `concerns:` bullet the
  run's agents returned, verbatim (`concerns: none` when there were none).

A retry after an unreadable return adds `note:` with the retry note from
`agent-returns.md`, verbatim.

# Bounds

| Loop | Bound | Where the count lives |
|---|---|---|
| challenger → planner `challenge-fix` | 3 rounds per challenge — after `write`, after `answer` and after `revise` | in the run (a crash restarts it at round 1) |
| brief check → presenter | 1 round | in the run |
| a phase's own fix loop | 3 rounds | the phase's log, `Fix rounds: n/3` — the implementer's |
| verifier → implementer `fix` | 3 rounds | the last phase's log, `Final fix rounds: n/3` |

When a bound is exhausted, the step is `needs decision`: show the last round's
evidence and stop — except the brief check, whose remaining lines are printed
under "Challenger notes:" with the brief (work-loop.md Step 6) and do not stop
the run. Both on-disk counts survive a re-run: a dispatch that finds
its counter at 3/3 returns `needs decision` again without changing anything. A
human who wants three more rounds fixes what they can, sets that line to `0/3`,
and re-runs — say so in the stop message.

# Resume and re-dispatch

- **Resume** the planner with `SendMessage` to its agent ID, carrying the new
  `mode:` line and its fields (`plan:` with `answers:`, `push-back:` or
  `findings:`), so it keeps what it already read — also in a later turn,
  when the human's prose reply arrives.
- **Re-dispatch fresh** when the agent ID is lost (a new session, a compacted
  conversation without it) or the resume fails or its result does not arrive
  — whether the resume happens in the turn that dispatched the planner or in
  a later one, after a prose reply: a fresh dispatch with the same mode and the same verbatim
  answers, push-back or findings. Every agent re-reads its documents from
  disk, and a draft's open questions are in the plan, so a fresh dispatch
  loses nothing that matters.
- Every other step is a fresh dispatch.

# Rendering what reaches the human

Only `needs decision` and `blocked` stop the run. Render either as:

```
<STOPPED: needs decision | STOPPED: blocked> — <one takeaway line: which step, what happened>

Needed: <what the human has to decide or do, one or two lines>
Run:    <the exact command, file or steps, when there is one>
Then:   <command> <argument>
```

- Take the content from the return's `summary:`, `blocked-on:` and the lines
  before the block — never invent evidence.
- Phrase it for the profile's `## Reader`: name and explain in half a sentence
  any tool, library, pattern or abbreviation outside the reader's fluency.
- `done with concerns` never stops the run: keep its `concerns:` bullets for
  the verifier's dossier dispatch, and repeat none of them before then.
