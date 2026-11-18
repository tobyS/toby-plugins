---
date: 2026-11-18T12:29:01Z
git_commit: 582a0806f0aa81ea8c63003b886b1d331771a0e3
branch: main
repository: toby-plugins
topic: "TP-0049b: tce — an interview-style intent, a planner that decides, one stop at the plan"
tags: [research, codebase, tce, intent, planner, plan-template, work-loop, work-brief, presenter, plan-challenger, presentation, design-explore, prompt-style, evals]
status: complete
last_updated: 2026-11-18
---

# Research: TP-0049b — an interview-style intent, a planner that decides, one stop at the plan

**Date**: 2026-11-18T12:29:01Z
**Git Commit**: 582a0806f0aa81ea8c63003b886b1d331771a0e3
**Branch**: main
**Repository**: toby-plugins

## Research Question

How do `/tce:intent`, the planner, the plan template, Step 6 of the step loop,
the brief contract, the presenter, the plan challenger, the profile's
`## Presentation` section and `/tce:design_explore` work today (tce 1.8.0), who
reads what they produce, and which repository rules span them — so that
TP-0049b (interview-style intent with agent-verifiable criteria and an
agent-decided size, design exploration decided in the intent, a planner that
decides, questions carried in the brief with at most one stop at the plan, a
plan body without mandatory code, plain prompts) can be planned without
re-reading the code. The intent's eleven "Questions for research" are answered
in their own section.

Inputs: ticket `thoughts/shared/tickets/TP-0049b-tce-intent-and-planning.md`,
intent `thoughts/shared/intents/2026-11-13-TP-0049b-tce-intent-and-planning.md`
(binding), parent `thoughts/shared/tickets/TP-0049-tce-leaner-workflow.md`,
the absorbed `thoughts/shared/tickets/TP-0045h-design-exploration-in-intent.md`
with its intent, and the discussion
`thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md`.

## Summary

- **The `CLAUDE.md` split has happened** (commit `582a080`). tce's rules now
  live in `.claude/rules/tce/overview.md`, `.claude/rules/tce/step-loop.md`,
  `.claude/rules/tce/project-config.md` and `.claude/rules/tce-tmt.md`; the
  root `CLAUDE.md` keeps the cross-plugin rules. Plugin files still cite a
  rule as `the CLAUDE.md rule "<heading>"`; the headings are unchanged.
- **The intent command** (`plugins/tce/commands/intent.md`, 514 lines) is
  built around a size question and two tracks: a compressed discussion
  (at most two rounds) for Small/Medium and a six-phase full discussion with
  three "Do not proceed" gates for Large/Extra Large. The size is proposed
  and the user is invited to override it; no sizing signals are listed. Code
  access is limited to Grep/Glob for anchors; research agents are banned.
  The template's criteria are bare checkboxes. Nothing in `plugins/tce/` or
  `evals/` reads the intent's `size:` or `status:` field today.
- **The planner** has four modes (`questions`, `write`, `revise`,
  `challenge-fix`). `questions` writes nothing and returns the open
  questions, the `Practices` item and the design-exploration question; the
  loop asks them in a prose round that ends the turn, then resumes the
  planner with `write`. The brief and the "Approve the plan?" question are a
  second stop.
- **Position is on disk.** `stage.sh` reads only the plan's filename, its
  `## Phase N` headings, the `### Implementation log` heading and the first
  `Status:` line per log. A committed plan without a log is
  `source: unknown` — position row 8, "presentation, then approval". A draft
  plan with open questions is indistinguishable from a finished plan for
  `stage.sh`, and `/tce:implement` treats row 8 as approved.
- **The plan template** has no frontmatter and carries
  `### Changes Required:` with a code block per phase,
  `#### Automated Verification:` / `#### Manual Verification:` criteria, and
  six sections no consumer names. Only the phase headings, the log, the
  Decisions markers, the two criteria headings, `## Verification` and the
  Closeout are read by scripts, greps or agents.
- **`## Presentation`** (Full / Compact / Custom) has seven sub-fields and a
  five-file lifecycle (template, `init.md`, `refresh.md`, README, plus
  `work-brief.md`'s "Full's values" and `presenter.md`). No Idempotency
  bullet exists for a missing **sub-field** inside an existing section, and
  `/tce:init` walks its upgrade list only when the profile's version marker
  is older than the plugin's — which it is not until the epic's release.
- **`/tce:design_explore`** names its folder `<YYYY-MM-DD>-<slug>` and has no
  commit instruction (the two TP-0045h defects). `ticket.sh` matches file
  basenames only, so a `DECISION.md` inside a folder named with the ticket
  ID is still not listed by it (verified in a scratch fixture).
- **Prompt style:** ten of the thirteen agents carry the three-part
  `## CRITICAL` / `## What NOT to Do` / `## REMEMBER` envelope;
  `design_explore.md` has `## CRITICAL RULES`. The references and the lane
  commands carry none.
- **Evals:** the suite measures only the unattended `/tce:quickfix` lane, on
  a fixture profile without `## Presentation`; no grader reads a tce
  artifact or sees a stop. The scored re-run is the human's, outside the
  sandbox (`evals/run.sh run after-TP-0049b`).

## Detailed Findings

### 1. The repository rules after the split

- `CLAUDE.md` (root): core design rule, invocation control, the
  AskUserQuestion block (eight byte-identical copies: tce `init`, `refresh`,
  `ticket`; tmt `init`, `update`; tle `define`; tsf `init`, `spec`), testing,
  releasing, conventions, six standing rules.
- `.claude/rules/tce/step-loop.md` (loads for `plugins/tce/**`): the
  plan-compliance gate (`:13-70`), the intent span (`:72-108`), "tce: the
  step commands are orchestrators" with its platform facts and five
  same-commit spans (`:110-225`), the re-read rule (`:227-255`), the
  sufficiency test's two copies (`:257-290`).
- `.claude/rules/tce/project-config.md`: the init nudge, the branch
  convention span, "Agreed profile sections: Delivery, Reader and
  Presentation" with the standing-rules span, refresh-tracks-init,
  `/tce:list`'s enumeration/derivation seam.
- `.claude/rules/tce/overview.md`: layout, tce's invocation classification,
  testing (real-run checks, the eval suite).
- `.claude/rules/tce-tmt.md`: `userConfig` versus project config, migrations
  and version markers (the Idempotency rule).
- A rules file loaded on demand is cut off after 40,000 characters
  (`CLAUDE.md`, "Where the rules live"); sizes today: `step-loop.md` 18,708,
  `project-config.md` 14,392, `overview.md` 6,312, `tce-tmt.md` 5,977.

### 2. `/tce:intent` today

`plugins/tce/commands/intent.md` — frontmatter `:1-5`: `description`,
`argument-hint`, `allowed-tools` (`stage.sh`, `branch.sh`, `git rev-parse`);
no `model:` and no `disable-model-invocation`.

| Lines | Section | Content |
|---|---|---|
| 7-24 | Agree an Intent | role; WHAT and WHY, not HOW; ticket never modified |
| 26-51 | Project context | reads `profile.md` and `tickets.md`; `## Reader` rule |
| 53-59 | Asking in prose | every question is a prose message with numbered questions and lettered options |
| 63-106 | Input classification | `--autonomous` short-circuit; inputs (a) ticket, (b) intent path, (c) `thoughts/` document, (d) description |
| 108-166 | Put the branch in place | `branch.sh create` / `switch`, the one verbatim stop-and-ask copy (`:149-163`) |
| 168-185 | Existing intent | at most one intent per ticket; **update** / **leave** |
| 187-204 | Sufficiency test | three parts; the agent ban |
| 206-229 | Size assessment & track selection | size proposed with one line of reasoning; routes to a track |
| 231-248 | Round shape | two lines of understanding, numbered questions (scope matching first), closing line |
| 250-286 | Compressed discussion (Small/Medium) | at most two rounds |
| 288-367 | Full discussion (Large/XL) | six phases |
| 369-416 | Writing the intent | template read, path, commit via `/tce:commit`, `tce:presenter` dispatch with `kind: intent`, corrections |
| 418-430 | Hand off | closing lines |
| 432-459 | Important Guidelines | eleven numbered guidelines |
| 461-514 | Autonomous mode | used by `/tce:quickfix` |

Load-bearing text:

- **The agent ban** — `:202-204`: "Confirm candidate anchors with Grep/Glob
  (does the command, file, screen or error message actually exist?); do not
  spawn research agents — finding out *how* things work is research's job."
  Repeated at `:327`, `:448-449` (guideline 8) and `:479-480` (autonomous:
  "Grep/Glob — no agents").
- **Size as a question** — `:212-216`: the model forms "a first-pass
  understanding" and proposes a size "with **one line of reasoning**";
  `:261-263` (compressed Round 1, first bullet): "explicitly inviting the
  user to override the size, or to expand to the full guided discussion
  instead"; `:348-350` (full Phase 5): "Validate the size … If it feels XL,
  discuss breaking it into smaller tickets." `:223-224`: "An Extra Large
  estimate should still trigger the "break it into smaller tickets"
  conversation from Full-discussion Phase 5."
- **No sizing signals are listed.** The only signal-like list is the
  escalation triggers at `:225-227` ("scope keeps growing, acceptance
  criteria won't settle, an unresolved design decision surfaces").
- **The criteria phase and its gate** — `:330-341`: "This is critical — work
  out specific, testable criteria together"; "Propose initial criteria as a
  checklist"; `:341`: "**Do not proceed until acceptance criteria are
  specific, measurable, and complete.**" The other two gates are `:312`
  (scope) and `:321` (outcome). On the compressed track the criteria are
  worked out by the model (`:268-271`) and asked about only where an answer
  "changes an outcome, an acceptance criterion or a decision" (`:266-268`).
- **Autonomous mode** — one output line: `intent: <path>`,
  `insufficient: <scope | outcome | anchor> — …` (or
  `insufficient: autonomous mode takes a description only`), or
  `stopped: …`. It writes `size: Small`, `status: agreed`, Decisions
  `None.` (`:501-510`) and does not dispatch the presenter.
- **Design exploration** — the file has no mention of `/tce:design_explore`,
  mockups or `DECISION.md`.
- **`## Presentation`** — the file does not name the section; it passes
  `profile:` to the presenter (`:396-403`). It reads `## Reader` (`:38-46`).

`plugins/tce/references/intent-document-template.md` (101 lines):

- Frontmatter `:31-40`: `date`, `ticket`, `ticket_ref`, `source` (optional),
  `size: Small | Medium | Large | Extra Large`,
  `status: agreed | open-questions`, `last_updated`, `last_updated_note`.
- Sections `:42-85`: `## Ticket`, `## Scope` (In / Out),
  `## Observable outcome`, `## Anchors`, `## Acceptance criteria`
  (`- [ ] [specific, testable criterion]` — a bare checkbox, `:67-69`),
  `## Decisions`, `## Open questions`, `## Questions for research`,
  `## Notes` ("Size reasoning, sources, anything agreed that fits nowhere
  above").
- Rules `:88-101`; the header comment `:6-15` names the intent span
  ("update commands/intent.md, scripts/stage.sh and commands/list.md in the
  same commit").

Size reasoning as past intents wrote it (their `## Notes`), the only existing
record of what a size was judged by:

- Small — "a one-rule change in one dialog step plus re-run handling"
  (TP-0045g `:100`); "one cell rule in one command prompt"
  (`2026-11-08-list-full-ticket-titles.md:58`).
- Medium — "about six tce files across two same-commit spans (intent, loop),
  no new mechanism" (TP-0045h `:166`); "four independent small fixes"
  (TP-0045e `:110`); "new files only, no behaviour change, but several
  unknowns" (TP-0049a `:145`).
- Large — "four commands rewired plus `/tce:work` extended, a reference
  file" (TP-0045c `:190`); "four coupled changes across the loop, the
  profile lifecycle, …" (TP-0048 `:253`).

Other size definitions in the plugin: `quickfix.md:97` — "Small means at most
two phases and no new UX flow"; the TP-0049c intent makes `size: Small` the
trigger of the direct path ("Small means at most two phases and no design
question").

### 3. Who reads the intent

- **Existence and location only** — `scripts/stage.sh:66`, `:81-104`, `:258`,
  `:294` (sixth record line `intent:`); `scripts/ticket.sh:33`;
  `commands/list.md:137-138` (Intent column `✓` / `–`);
  `references/work-loop.md:167-170` (Step 3 refuses without an intent).
- **`ticket:` frontmatter line** — `references/work-loop.md:83-87`,
  `:161-163` (grep).
- **`# Intent: ` heading** — `references/work-loop.md:325-326` (ticketless
  pull-request title).
- **`size:` and `status:`** — no reader in `plugins/tce/` or `evals/`.
- **`## Acceptance criteria`** — `agents/verifier.md:74-81` assembles them
  **verbatim, numbered** into the criteria list for the
  `plan-compliance-checker`, and marks "any acceptance criterion that is
  inherently manual (UI/UX, performance, subjective acceptance)" as
  **MANUAL**; `agents/plan-challenger.md:58-59` (plan item 4, "Intent
  covered"); `agents/planner.md:65-67` (binds the plan);
  `references/work-brief.md:131-132`, `:157` (presenter block and the
  `[c] criteria` count).
- **`## Decisions`** — `agents/planner.md:100`, `:158-160` (become
  `*(yours)*`); `references/work-brief.md:98-100`, `:122-123`;
  `agents/researcher.md:110-112`, `commands/refresh.md:193-203`,
  `commands/init.md:801-813` (practice mining).
- **`## Open questions`** — `agents/planner.md:89-93` only.
- **`## Questions for research`** — `agents/researcher.md:145-146`.
- **`## Scope`, `## Observable outcome`** — `agents/planner.md:65-67`;
  `references/work-brief.md:128-130`.
- **Whole document, chain order** — researcher, planner, plan-challenger,
  implementer, verifier, presenter, `commands/review.md:136-141`.

The intent summary the human sees is the presenter's (`kind: intent`). Its
takeaway line is `INTENT:   [i] in · [o] out · [c] criteria · [d] decisions ·
[e] exceptions` (`work-brief.md:157`); its blocks are Scope In and Out, Out
list, outcome, acceptance criteria, decisions, exceptions, sample
(`work-brief.md:122-146`). There is no block for the size. The exceptions
block is defined as "what deviates from the project's CLAUDE.md, the
profile's `## Conventions` or recorded practice, or what the reader would not
expect from the ticket or intent" (`work-brief.md:138-141`). The challenger's
brief check runs on plan briefs and deltas only, not on intent summaries.

### 4. The planner today

`plugins/tce/agents/planner.md` (286 lines) — frontmatter: `name`,
`description` ("… questions first — returns the open questions before writing
anything, then writes and commits the plan; revises on push-back or
challenger findings, returning one line per change …"),
`disallowedTools: AskUserQuestion`, `model: inherit`.

- `:21-29` `## CRITICAL: YOUR ONLY JOB IS AN APPROVABLE PLAN AND THE
  QUESTIONS THAT SETTLE IT` — `:24`: "DO NOT pick an answer to an open
  question yourself — open questions must be DISCUSSED, not assumed; return
  them".
- `:31-57` `## What you receive` — `mode:` one of `questions | write | revise
  | challenge-fix`; `answers:` on `write`; `push-back:` on `revise`;
  `findings:` on `challenge-fix`; `plan:` on `revise` and `challenge-fix`.
- `:59-77` `## Every mode starts the same way` — chain-order re-read; `:69-77`
  the re-read ban: "**The research document IS your codebase context.** Do
  not spawn research agents and do not re-read source files the research
  already analyzed — build on it, don't repeat it." One targeted sub-task or
  one file is allowed when "a **specific implementation detail is
  missing**", and for outdated research.
- `:81-125` `mode: questions` — "Write nothing to disk." Collects every open
  question of four types (`:89-96`); `:98-100`: "Any remaining ambiguity or
  real choice is a question. A decision the intent already records is not."
  The **practice candidates** item (`:102-109`): one closing item,
  `Header: Practices`. The **design exploration check** (`:110-120`, quoted
  under "Design exploration"). `:121-125`: reads `work-brief.md` and writes
  `Understood:` / `Approach:` and the questions.
- `:127-168` `mode: write` — folds the answers (`:129-134`: "the final plan
  must have every decision made"); shapes the phases (`:135-140`: "Aim for
  incremental, testable phases"); makes UI/UX decisions (`:141-145`); writes
  the plan (`:146-160`) "exactly as [the template] specifies, separating
  each phase's success criteria into Automated and Manual verification per
  its guidelines, with specific file paths, line numbers and code changes
  throughout" (`:153-156`); commits via `tce:commit`; returns only the block
  with `Phases: <N> · Commit: <short sha>`.
- `:170-185` `mode: revise` and `mode: challenge-fix` — fold push-back or
  findings; `revise` returns one change line per change (at most 15, `+` /
  `~` / `-`); `challenge-fix` returns only the block.
- `:187-268` `## Return` — three filled-in examples; `step: plan-questions`
  (`artifact: none`) for `questions`, `step: plan` for the others.
- `:270-279` `## What NOT to Do`; `:281-286` `## REMEMBER` — `:286`: "When in
  doubt whether something is decided, it is a question."

Other places that state "the planner asks" or "questions first":
`references/work-brief.md:96-97` ("asks the ones the human should make"),
`:63-65` ("Never present a question without [a recommendation]");
`references/agent-returns.md:30-32`, `:38-40` ("questions are the planner's
alone"), `:59-60` (the `plan-questions` step value), `:77-80`;
`commands/plan.md:2` (description: "questions first, then a challenged plan
and a brief for your approval"); `commands/work.md:2`, `:39-40`;
`plugins/tce/README.md:288-300`.

### 5. Step 6 of the loop, the position table and the lanes

`plugins/tce/references/work-loop.md` — Step 6 (`:208-253`), "the only place
you ask":

1. Read `work-brief.md`.
2. Dispatch the planner with `mode: questions`. If it returns questions, ask
   them in prose and **end the turn** (first stop). On the reply: file each
   answer under its `Header:`; a "stop for design exploration" answer ends
   the run (`:215-218`); otherwise resume the planner with `mode: write` and
   the answers. A `Practices` item is recorded first ("Standing rules",
   `:255-270`).
3. Challenge: `tce:plan-challenger` `mode: plan`; on `needs decision` resume
   the planner with `challenge-fix`; at most 3 rounds.
4. Present: `tce:presenter` `kind: brief`; then the challenger `mode: brief`;
   on `needs decision` the presenter once more with `findings:` — one round.
   Print the presenter's last return and "Challenger notes:".
5. Approve: "Approve the plan? Reply **approve** … **stop** … or write your
   push-back." and **end the turn** (second stop). A push-back resumes the
   planner with `mode: revise`, re-challenges, presents with `kind: delta`
   and asks again.

`:252-253`: "When this step is reached from the position table with a plan
already written (row 8), start at point 4."

Step 3 point 4 (`:174-176`): "A ticket that involves a non-trivial UX change
gets no design exploration inside this flow: the planner asks whether to stop
for `/tce:design_explore`."

"Asking in prose" (`:31-46`): the reply "arrives in a later turn and continues
the run from the step that asked; nothing about the ask is kept but what is
on disk and the planner's agent ID." Invariant 4 (`:66-69`) lists what
reaches the human: `needs decision`, `blocked`, the planning questions, the
presenter's returns and the closing confirmation. Invariant 6 (`:73-74`): the
position is re-derived from disk after every step.

The "always" mechanism (`:271-278`) is the one existing way a yes/no item is
attached to another message: "add one line to your next question message —
the approval, a question round, or Step 12's check … With no question left in
the run, it is the last line of Step 11's summary."

`plugins/tce/references/work-dispatch.md`:

- Signals (`:28-44`): `stage.sh` (`research:`, `plan:`, `progress:`,
  `source:`), `ticket.sh` (a dossier path), and `grep -n` in the plan for
  `^## Verification`, the `suites:` line, `— not met —`,
  `^## Implementation Closeout`, `**Manual verification**`,
  `**Merge reference**`, `\*\*Base commit\*\*`, `Final fix rounds`. "Reading
  these lines is how the orchestrator reads the documents — never their
  body."
- Position rows (`:46-57`): **8** "plan exists, `source: unknown`" →
  "presentation, then approval"; **9** "research exists, no plan" → "plan
  questions"; **10** "no research" → "research".
- Payloads (`:93-113`): planner `questions` (`research:`, `parent:`), `write`
  (+ `answers:` by `Header:` label, `answers: none`), `revise` (+ `plan:`,
  `push-back:`), `challenge-fix` (+ `plan:`, `findings:`); challenger `plan`
  and `brief` (+ `brief:` inline); presenter `artifact:`, `kind: brief |
  delta | intent | dossier`, on `brief` and `delta` also `research:`, on
  `delta` `changes:`, on a re-run `findings:`.
- Bounds (`:130-145`): challenger → planner 3 rounds, "in the run (a crash
  restarts it at round 1)"; brief check → presenter 1 round.
- Resume (`:147-159`): the planner is resumed with `SendMessage` to its
  agent ID "also in a later turn"; when the ID is lost ("a new session, a
  compacted conversation without it") a fresh dispatch gets "the same mode
  and the same verbatim answers, push-back or findings".

The lanes:

- `commands/work.md:38-41` — start rows all; "Steps: 5–12 — research,
  planning with approval, …".
- `commands/plan.md:39-48` — start rows 9 and 8; "Steps: 6 — the planner's
  questions, the plan check, the presenter's brief and its check, and the
  "Approve the plan?" question"; on approve prints the plan's path and
  "Next: `/tce:implement <argument>`".
- `commands/implement.md:41-43` — "Start rows: 8 (plan written, not started —
  treated as approved: go straight to Step 7, no brief and no approval
  question), 7, 6, 5, 4 … and 3"; `:33-34`: "Asking for implementation of a
  written plan is its approval."
- `commands/quickfix.md:70-75` — "6 **without the approval question**: ask
  the planner's questions only when it returns some, run the challenger
  rounds, the presenter and the brief check, print the presentation and the
  challenger notes — then go straight on". Not-small stop (`:78-87`): "when
  the planner's questions include the design-exploration question, or when,
  after the plan is written, the total `<m>` of `stage.sh`'s `progress:`
  line … is above 2 — checked before the challenger runs". Rule 4
  (`:104-106`): "Ask only on a genuine decision — a planner question
  (including one that comes up while the plan is written) …".
- `commands/research.md` — the research lane; names no Step 6.

What `stage.sh` reports for a plan with an extra non-phase section and no
log, run against a scratch fixture
(`CLAUDE_PROJECT_DIR=<dir> plugins/tce/scripts/stage.sh FAKE-0001`, plan body
`## Open questions` … `## Phase 1: A`):

```
ticket:   FAKE-0001
research:
plan:     thoughts/shared/plans/2026-01-01-FAKE-0001-new-layout.md
progress: ?/1
source:   unknown
intent:   thoughts/shared/intents/2026-01-01-FAKE-0001-new-layout.md
```

That is row 8 in every lane: `/tce:work` and `/tce:plan` present and ask for
approval, `/tce:implement` goes straight to Step 7, `/tce:quickfix` presents
and goes on.

### 6. The brief contract, the presenter and the challenger

`plugins/tce/references/work-brief.md` (262 lines):

- `# Questions` (`:42-88`): the planner's question layout (`Question:`,
  `Header:` max 12 characters, `Options:` with the recommended one first and
  its reasoning, `If not recommended:`), at most 4 options; the practices
  item (`:72-85`); "A plan with no open questions returns `Understood:` and
  `Approach:` and the line `0 questions`." One item is five to six lines.
- `# What a decision is` (`:90-101`).
- `# The presentation` (`:103-191`): two fixed lines (takeaway, path), then
  one block per item of the touchpoint's `shows` list. Plan blocks:
  understanding and approach (from the plan's Overview and Implementation
  Approach), decisions made for you, phases (`Phases: <n> · tests in <x>/<n>
  · files touched <f> · manual checks <c>`, then `<k>. <scope> — <files> —
  <tests>` per phase), risk, exceptions, sample. The sample (`:142-145`):
  "`## Likely push-backs`: the three statements a careful reviewer would
  most likely push back on … Omitted when the `Sample:` sub-field says off."
  The brief's takeaway line: `APPROVE?  [m] decided for you · [e] exceptions
  · [k] risks` (`:155`). There is no block for questions.
- `# Budget and overflow` (`:193-213`): never cut — "the takeaway, the path,
  every decision made on the human's behalf, the exceptions and the sample".
- `# The push-back delta` (`:215-238`).
- `# Full's values` (`:250-262`): used "when the profile has no
  `## Presentation` section, and for any sub-field a Custom section leaves
  out".

`plugins/tce/agents/presenter.md` (144 lines; `tools: Read, Grep, Glob, LS`):
description and intro name "three likely push-backs" (`:3`, `:14-15`);
Process step 2 (`:63-70`) reads `## Presentation` — line budget, the `shows`
list, sample, formatting — and falls back to Full's values "without the
section, or for a sub-field a Custom section leaves out"; step 4 (`:74-79`)
"Pick the exceptions and the three likely push-backs by reading"; the
filled-in return (`:92-118`) is a Compact brief with three push-backs; the
summary names "the preset (or `Full (no section)`)". On `brief` and `delta`
it receives `research:` and reads the research document in chain order
(`:45`, `:56-62`).

`plugins/tce/agents/plan-challenger.md` (167 lines; read-only):

- `mode: plan` (`:47-62`): 1 "Criteria are verifiable … either verifiable by
  a command or marked as Manual Verification"; 2 "Tests per phase. Every
  phase has a test among its Automated criteria, or states why none
  applies"; 3 "No contradiction"; 4 "Intent covered"; 5 "Phases verifiable
  in order".
- `mode: brief` (`:64-84`): 1 "Every decision shown" (every
  `*(decided for you)*` line appears in "Decided for you"); 2 "Nothing
  invented … no decision, phase, count, risk or exception … that the plan
  does not contain"; 3 "Real exceptions only"; 4 "Self-contained lines"; 5
  "Budget held" (the `Line budget:`, "60 without the section", a quarter
  over is within budget).
- No item of either mode mentions questions. The agent's intro, its
  `## CRITICAL` heading and its description all say "five".

### 7. The `Practices` item and standing rules

- The researcher lists `## Practice candidates`
  (`references/research-document-template.md:112-127`).
- The planner turns them into one closing question in `mode: questions`
  (`agents/planner.md:102-109`; layout `references/work-brief.md:72-85`).
- The orchestrator records the reply before resuming the planner
  (`references/work-loop.md:255-270`): accepted → `## Standing rules` in the
  project's `CLAUDE.md`; not accepted → `## Declined standing rules` in
  `profile.md`; one docs-only commit.
- Accepted candidates "bind the plan like any other answer"
  (`planner.md:108-109`) and are recorded as `*(yours)*` (`:129-131`).
- `/tce:refresh` Phase 4 runs the same catch-up every time
  (`commands/refresh.md:186-214`); `/tce:init` once, in its 1.8.0 bullet
  (`commands/init.md:801-814`).
- The presenter receives `research:` on a brief, so the candidates are within
  what it reads.
- The TP-0049a dossier records the last run's outcome: "Practices: skipped by
  you — none of the five candidates was accepted or declined"
  (`thoughts/shared/dossiers/2026-11-14-TP-0049a-tce-eval-baseline.md:76`).

### 8. The plan template and what reads a plan

`plugins/tce/references/plan-document-template.md` (262 lines). The plan has
**no YAML frontmatter**; it starts with `# [Feature/Task Name] Implementation
Plan` (`:29`).

| Lines | Element |
|---|---|
| 31-33 | `## Overview` |
| 35-37 | `## Current State Analysis` |
| 39-47 | `## Desired End State`, with `### Key Discoveries:` ("file:line reference") |
| 49-51 | `## What We're NOT Doing` |
| 53-55 | `## Implementation Approach` |
| 57-60 | `## Decisions` (`*(yours)*` / `*(decided for you)*`) |
| 62 | `## Phase 1: [Descriptive Name]` |
| 68-77 | `### Changes Required:` → `#### 1. [Component/File Group]`, `**File**`, `**Changes**`, a fenced code block "Specific code to add/modify" |
| 79-95 | `### Success Criteria:` → `#### Automated Verification:` (`:81`), `#### Manual Verification:` (`:90`) |
| 99-101 | `## Phase 2: …` |
| 105-120 | `## Testing Strategy` (`### Manual Testing Steps:` at `:116`) |
| 122-128 | `## Performance Considerations`, `## Migration Notes` |
| 130-134 | `## References` |

Guidance around it: success-criteria guidelines (`:137-173`) — `:139`
"**Always separate success criteria into two categories**", `:141`
"**Automated Verification** (can be run by execution agents)", `:149`
"2. **Manual Verification** (requires human testing):" (a numbered list item;
the heading itself is `#### Manual Verification:`); decisions guidelines
(`:175-183`); implementation-time additions (`:185-207`: the log, the
Closeout, `Fix rounds`, `Final fix rounds`, `## Verification`); structuring
patterns (`:209-235`); the conditional UI/UX Approach section (`:237-262`).
The template contains no sentence requiring a test per phase (that is the
challenger's item 2) and no sentence about line numbers beyond `:45` and
`:134`; "line numbers and code changes throughout" is `planner.md:153-156`.

How the template is filled in practice:

- `thoughts/shared/plans/2026-11-07-TP-0048-show-the-human-only-what-needs-the-human.md`
  — 869 lines, 7 phases; `## Current State Analysis` 26 lines,
  `## Desired End State` 43, `## Decisions` 37 (34 lines), `## Testing
  Strategy` 21; per phase 26 to 103 lines of `### Changes Required:`.
- `thoughts/shared/plans/2026-11-02-TP-0045g-init-allowlist-absolute-read-path.md`
  — 437 lines, 4 phases, for an 88-line diff; carries a `## Risks` section
  the template does not have.

Which plan elements are read, and by what:

| Plan element | Reader | Kind |
|---|---|---|
| Filename `…-<ID>-….md` / `…-<ID>.md` | `stage.sh:98`; `ticket.sh:33` | script |
| `## Phase N` / `### Phase N` outside fences | `stage.sh:136-144`; via `progress:` → `list.md`, position table, `quickfix.md:78-81` | script |
| `### Implementation log`, first `Status:` value | `stage.sh:146-161`; `implementer.md:96-116` | script, agent |
| Fence lines | `stage.sh:114-129` | script |
| `**Base commit**`, `Fix rounds`, `Final fix rounds` | `work-loop.md:289`, `:295`, `:305`; `implementer.md`; `dossier-template.md:98-99` | grep, agent |
| `## Verification`, `suites:`, `— not met —`, `For you to check:` | `work-dispatch.md:37-38`, `:52`; `work-loop.md:370`; `dossier-template.md:94-107` | grep, agent |
| `## Implementation Closeout`, `**Manual verification**`, `**Merge reference**` | `work-dispatch.md:38-39`, `:48-50`; `work-loop.md:336-352`, `:377-388` | grep |
| `### Success Criteria:` | `implementer.md:137` (log placement) | agent |
| `#### Automated Verification` | `implementer.md:127`, `:135`; `verifier.md:77`; challenger items 1-2 | agent |
| `#### Manual Verification` | `verifier.md:77-81`, `:131-133`; `implementer.md:24`, `:218`; `work-loop.md:377-378`; challenger item 1; the brief's `manual checks <c>` | agent, orchestrator |
| `## Decisions`, `*(decided for you)*` | challenger brief item 1; presenter (`work-brief.md:98-100`, `:119-121`); `verifier.md:144-145`; `dossier-template.md:103-104`, `:133-134`; practice mining | agent |
| `*(yours)*` | written by the planner; no reader counts it | — |
| `## Overview`, `## Implementation Approach` | presenter (`work-brief.md:116-118`) | agent |
| `### Changes Required:`, `**File**`, `**Changes**`, code blocks | read as text by implementer, challenger, presenter ("files touched") | free text |
| `## Current State Analysis`, `## Desired End State`, `### Key Discoveries:`, `## What We're NOT Doing`, `## Testing Strategy`, `## Performance Considerations`, `## Migration Notes`, `## References`, `## UI/UX Approach` | no consumer names these headings | free text |

`stage.sh`'s output changes only with: the plan's filename, a column-0
`## Phase <digit>` / `### Phase <digit>` heading outside fences (a letter
right after the number is not counted), the presence of
`### Implementation log`, the first `Status:` value of each log, fence lines,
a `.status.md` sidecar. Any other heading resets the "in log" state
(`stage.sh:163`) and is otherwise ignored. `commands/list.md` never opens a
plan; it reads `stage.sh`'s six-line record (`:89-148`).

The `plan-compliance-checker` never reads the plan
(`agents/plan-compliance-checker.md:20-26`); it receives the verifier's
numbered criteria list — "Items that require human testing are marked
**MANUAL**" (`:17`) — and the diff.

### 9. `## Presentation`: presets, readers, lifecycle

Template `plugins/tce/templates/tce/profile.md:139-169`:

| Sub-field | Full (`:152-158`) | Compact (`:160-166`) |
|---|---|---|
| Questions | prose; two lines of context per question; recommended answer marked. | prose; one or two lines of context per question; recommended answer marked. |
| Line budget | 60 | 20 |
| Intent shows | path, Scope In and Out, outcome, acceptance criteria, decisions, exceptions, sample | path, Out list, exceptions, sample |
| Plan shows | path, understanding and approach, decisions made for you, phases, risk, exceptions, sample | path, decisions made for you, exceptions, sample |
| Dossier shows | path, counted facts, what was built, decisions made for you, items for you to check, concerns, exceptions | path, counted facts, items for you to check, exceptions |
| Sample | the three statements a careful reviewer would most likely push back on | the same |
| Formatting | headings and short bullets | the reply-highlight convention the project's CLAUDE.md defines, if any; otherwise headings and short bullets |

**Custom** (`:167-169`) is written by init's Guided interview "with the same
sub-fields". Full is "(The default — identical to leaving this section
out.)" (`:150-151`).

Readers at runtime: `agents/presenter.md:63-70` (Line budget, the three
`shows` lists, Sample, Formatting); `agents/plan-challenger.md:79-84` (Line
budget only); `references/agent-returns.md:92-94`;
`references/work-loop.md:265-267` (only as the insertion anchor for
`## Declined standing rules`). The **Questions** sub-field is named as read
by the loop and `/tce:intent` in the template intro (`:143-144`) and in
`.claude/rules/tce/project-config.md`, but no instruction in `work-loop.md`,
`intent.md`, `planner.md` or `presenter.md` reads it.

Lifecycle files:

- `commands/init.md` — gather item 11 (`:156-164`, "suggest **Compact**");
  the verbatim AskUserQuestion dialog (`:406-426`: intro "… what deviates
  from this project's practice, and three statements you would most likely
  push back on"; options "**Compact (Recommended)** — only what needs you,
  in about 20 lines: the path, the decisions made for you, the exceptions
  and three likely push-backs.", "**Full** — the sections tce has always
  shown (phases, risk, what was built), plus exceptions and likely
  push-backs, in about 60 lines.", "**Guided** — four short questions …");
  the Guided interview (`:428-438`); the fill rule (`:440-443`); Phase 4
  fill (`:515-517`: "replace the bracketed guidance with just the chosen
  preset's bullet **and its sub-fields**"); the Idempotency list
  (`:738-818`).
- `commands/refresh.md` — four hand-authored sites (`:32-37`, `:95-97`,
  `:112-116`, `:142-144`) plus the insertion anchor (`:212-213`). Refresh
  has no step that adds a missing section or sub-field.
- `plugins/tce/README.md` — `:178` (config tree), `:220`, `:238`, `:275`,
  `:280`, `:288-300` (the planning paragraph: "three likely push-backs",
  "Reply "approve" (or "stop"); push back in free text and you get only what
  changed"), `:454-461` (the Presentation bullet: "the sample of three
  likely push-backs").
- `references/work-brief.md:250-262` ("Full's values") and
  `agents/presenter.md` mirror the Full bullet.
- `scripts/check-init.sh` checks only that `profile.md` exists.
  `scripts/work.sh:58-99` compares the line-1 version marker and warns when
  the profile is older.

How init's Idempotency works (`commands/init.md:745-754`): "**Same version**
— report "tce config is already up to date (v[X.Y.Z])" and leave it alone";
"**Older or missing** — … walk through any config changes the newer version
requires". Every existing bullet keys on a missing **section** (1.1.0 Branch
convention, 1.3.0 Delivery and Reader, 1.8.0 Presentation and Declined
standing rules) or the missing marker; none describes a missing sub-field
inside an existing section. The plugin is at `1.8.0`
(`plugins/tce/.claude-plugin/plugin.json:3`,
`.claude-plugin/marketplace.json:15`), and this ticket bumps no version, so a
profile stamped `1.8.0` — including this repository's own — is "same version"
until the epic's release in TP-0049c.

This repository's profile (`.claude/tce/profile.md:133-149`) carries
**Compact** with all seven sub-fields at the template's values; it is stamped
`1.8.0`.

The most recent sub-field change (the TP-0048 follow-up of 2026-11-07, the
line budget becoming a soft target) touched `work-brief.md`, `presenter.md`,
`plan-challenger.md`, `agent-returns.md`, `init.md` and the profile template,
with no Idempotency bullet.

### 10. Design exploration (TP-0045h)

`plugins/tce/commands/design_explore.md` (384 lines; `disable-model-invocation:
true`, `argument-hint: "[UI challenge to explore]"`, no `allowed-tools`):

- The argument is a free-text topic (`:45-46`). The file has no `$ARGUMENTS`
  reference, calls neither `ticket.sh` nor `stage.sh`, never resolves a
  ticket ID and never reads an intent. A ticket appears at `:16-18` (the
  placeholder), `:212` ("If the mockup is for a ticket, re-read the ticket's
  "Out of Scope" section"), `:303` (the `ticket:` frontmatter field of
  `DECISION.md`: `"[PREFIX]-XXXX (if applicable, otherwise omit)"`) and
  `:348`.
- Hand-off (`:347-348`): "Tell the user where the documents were saved" and
  "If there's an active ticket with an intent, suggest re-running
  `/tce:intent <ID>` to record the design decision there — never in the
  ticket".
- `## CRITICAL RULES` at `:20`.

The planner's check (`agents/planner.md:110-120`):

> **Design exploration check.** If the ticket involves a non-trivial UX change
> — new UI patterns, a significantly altered user flow, a layout redesign; not
> bug fixes, text changes, style tweaks, a field on an existing form, or simple
> CRUD screens following established patterns — look for a design decision:
> `grep -rl "[PREFIX]-XXXX" thoughts/shared/mockups/*/DECISION.md` (with
> `ticket: none`, grep for the slug instead of the ticket ID). If one exists,
> read it; the plan follows it. If none exists, the first question is whether
> to stop for design exploration, with the options **Stop and run
> /tce:design_explore** (recommended) and **Plan directly** (the plan then
> notes that no formal design exploration was done). If the human picks Stop,
> the orchestrator ends the run; you are not resumed.

It is a content grep over `DECISION.md` files; the folder name plays no role.
Other mentions: `references/work-loop.md:174-176` and `:215-218` (the stop
message passes `<ID>` to a command whose argument is a topic);
`agents/implementer.md:66-67` ("If the plan names a design decision …, read
it and follow it"); `commands/quickfix.md:78-87`, `:97`;
`plugins/tce/README.md:238`, `:248`, `:285-287`;
`templates/tce/profile.md:76-78` ("design explorations … are never moved").
`thoughts/shared/mockups/` holds only `.gitkeep`.

`/tce:quickfix` handles the autonomous return by prefix
(`commands/quickfix.md:43-62`): the last line starting with `intent:`,
`insufficient:` or `stopped:` decides, and `<line>` is passed through
verbatim. It enumerates no reasons, so a further `insufficient:` reason needs
no new branch there.

Invocation classification (`.claude/rules/tce/overview.md`): delegation
targets that never carry the flag — `ticket`, `intent`, `research`, `plan`,
`implement`, `commit`; user-only with the flag — `init`, `refresh`, `work`,
`quickfix`, `review`, `discuss`, `design_explore`; `list` deliberately
unflagged. `design_explore` has no inbound Skill edge and today no outbound
one. The root `CLAUDE.md` requires re-deriving the classification "when
adding a command or a new delegation edge".

Platform facts that bear on "`/tce:intent` continues after the exploration in
the same session": an invoked command's content stays in the conversation
across turns and is not re-read; after auto-compaction only the first 5,000
tokens of each invoked skill are kept (links under "External references").
`intent.md` is 514 lines.

### 11. Prompt style inventory

Three-part envelope (`## CRITICAL:` / `## What NOT to Do` / `## REMEMBER:`):

| File | `## CRITICAL` | `## What NOT to Do` | `## REMEMBER` | `DO NOT` lines | `Don't` bullets |
|---|---|---|---|---|---|
| `agents/researcher.md` | 19 | 243 | 254 | 7 | 8 |
| `agents/codebase-locator.md` | 31 | 131 | 144 | 5 | 11 |
| `agents/codebase-analyzer.md` | 37 | 142 | 157 | 8 | 12 |
| `agents/codebase-pattern-finder.md` | 36 | 165 | 179 | 6 | 11 |
| `agents/thoughts-locator.md` | – | 114 | – (a `Remember:` line at 121) | 0 | 5 |
| `agents/thoughts-analyzer.md` | – | – | – (`Remember:` line at 156) | 0 | 0 |
| `agents/web-search-researcher.md` | – | – | – (`### Excluded Sources (Never Use These)` at 65) | 0 | 0 |
| `agents/planner.md` | 21 | 270 | 281 | 6 | 8 |
| `agents/presenter.md` | 21 | 128 | 138 | 6 | 7 |
| `agents/plan-challenger.md` | 38 | 152 | 161 | 5 | 6 |
| `agents/plan-compliance-checker.md` | 28 | 81 | 92 | 5 | 8 |
| `agents/implementer.md` | 20 | 213 | 224 | 8 | 8 |
| `agents/verifier.md` | 20 | 199 | 210 | 6 | 8 |

- The researcher fans out to **six** sub-agents (`codebase-locator`,
  `codebase-analyzer`, `codebase-pattern-finder`, `thoughts-locator`,
  `thoughts-analyzer`, `web-search-researcher`); the intent's anchor list
  says "the five research sub-agents".
- Commands: `commands/design_explore.md:20` `## CRITICAL RULES` (plus bold
  `**IMPORTANT: …**` at `:198` and `**CRITICAL: …**` at `:214`);
  `commands/intent.md:432` `## Important Guidelines`, `:92` a bold
  `**CRITICAL:**`; `commands/refresh.md:216` `## Important`. `plan.md`,
  `quickfix.md`, `implement.md`, `work.md`, `research.md`, `init.md` carry
  none of the three headings.
- `references/*.md`, `templates/tce/profile.md` and `README.md` carry none.
- `DO NOT` in capitals occurs only in agent files.
- The research sub-agents share one middle structure: `## Core
  Responsibilities`, a strategy section, `## Output Format` with a fenced
  skeleton, `## Important Guidelines`. `thoughts-analyzer.md:123-145` carries
  a worked input-to-output example; `thoughts-locator.md:59-85` an output
  example filled with sample content.
- `.claude/rules/tce/step-loop.md:27-30` describes the compliance checker's
  envelope as a "hard prompt constraint" and words it by comparison: "Like
  the codebase agents it is criteria-coverage-only by hard prompt constraint
  (the three-part … envelope, re-pointed from "documentarian" to "compliance
  checker")".

Where the plain style already exists in the plugin (rule with reason and
scope, or a filled-in fragile format):

- `agents/presenter.md:8-15` (the role stated with its reason) and
  `:140-144` (the cost of each failure).
- `references/work-brief.md:29-40` (a constraint introduced by its cause),
  `:90-94` (a term defined by scope), `:211-213` ("a hidden decision costs
  more than a long brief").
- `references/work-loop.md:31-46` ("Asking in prose", three positive steps).
- `references/agent-returns.md:44-56` (the format's reason, then a filled
  block).
- Filled-in returns: `agents/planner.md:193-255`,
  `agents/presenter.md:92-118`, `agents/plan-challenger.md:106-139`,
  `agents/researcher.md:216-226`.
- `agents/plan-compliance-checker.md:20-26` (the isolation with its reason).

### 12. The eval suite and the scratch-project precedent

- `evals/` holds five tasks in two single-arm suites: `evals/tce/<case>/`
  starts each task with `/tce:quickfix`, `evals/plain/<case>/` gives the same
  text with no plugin; graders, `case.yaml` and the scaffold wrapper are
  byte-identical copies (`evals/run.sh check`).
- Every prompt appends: "No human is available in this session: nobody will
  answer a question, approve a plan or confirm a check. Wherever a question
  for a human comes up, your own or one a subagent returns, choose the
  option you judge best, state the choice, and carry the task through to the
  end." (e.g. `evals/tce/typo-fix/prompt.md:7`).
- The fixture profile (`evals/fixtures/scaffold.sh:24-41`) has the version
  marker, `## Tech stack`, `## Commands` and `## Commit convention` — no
  `## Presentation`, `## Reader`, `## Branch convention` or `## Delivery`.
  Eval runs therefore take the absent-section path (Full).
- Graders (15 `regex`, 4 `llm` per suite) read only the fixture's own files
  (`test-result.txt`, `greet.sh`, …). None reads a plan, an intent, a brief,
  a dossier or the agents dispatched. Whether a run ended on a question is
  not scored. `evals/run.sh facts` checks, for `typo-fix` only, a preflight
  line and a dated dossier path in the trace.
- `/tce:work` is not measured ("it stops at plan approval",
  `thoughts/shared/plans/2026-11-13-TP-0049a-tce-eval-baseline.md:135`).
- The baseline (`thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md:93-107`,
  2026-11-15, tce 1.8.0 at `ab69be2`, opus, one run per case): all five tce
  scores 1.00; plain 1.00 on four cases and 0.67 on `prompt-edit`; tce
  $3.38 to $4.78, 462 to 817 s and 27 to 37 turns per case; plain $0.11 to
  $0.17 and 14 to 32 s. `baseline-no-git` (`:77-91`) "is not a baseline".
- Re-run: "TP-0049b and TP-0049c add `after-TP-0049b` and
  `after-TP-0049c`" (results document `:64-65`);
  `evals/run.sh run after-TP-0049b` with unchanged settings writes its
  section between `<!-- run:after-TP-0049b -->` markers. Per
  `.claude/rules/tce/overview.md`: "The scored run is **Toby's, outside the
  sandbox** — nono refuses every eval run that grants Bash … Hand the
  command over with its label; never gate anything on the score."
  `bash evals/selftest.sh`, `evals/run.sh check` and `evals/run.sh load`
  call no scored run and work inside the sandbox. `evals/selftest.sh`
  hard-codes `tce 1.8.0` in sample data (`:247`, `:580`, `:608`).
- Interactive real-run checks: `.claude/rules/tce/overview.md` — "Manual
  items that need an interactive tce run in a consuming project (init
  dialogs, `/tce:intent` rounds, a `/tce:work` run answered across turns, …)
  are not run in a scratch project by default: Toby tests them by using the
  new version in his real projects. Still attempt everything the shell can
  settle, but at a run's closing check list such items as "deferred to
  real-project use"". The root `CLAUDE.md` standing rule: "Test plugin
  behaviour in a scratch project started with `--plugin-dir` and
  `--setting-sources project`, so your own settings cannot hide a miss."
- Precedent for headless scratch checks: TP-0048 verified a permission rule
  with `claude -p --model haiku --setting-sources user --settings <file>`
  and ran the presenter headless
  (`thoughts/shared/plans/2026-11-07-TP-0048-show-the-human-only-what-needs-the-human.md:802`,
  `:814`); its interactive items were listed for a "scratch consuming
  project, trusted and interactive" (`:855`) and deferred. An untrusted
  scratch folder ignores project `permissions.allow` under `claude -p`
  (`plugins/tce/README.md:366`, "Headless runs").

### 13. Answers to the intent's "Questions for research"

**Q1 — How do the planner's modes collapse when the draft is written first,
and which payload carries the human's answers?**

Today's mode set and the fields each carries are in section 4 and
`work-dispatch.md:93-103`. What the existing contract provides for a
draft-first order:

- `questions` is the only mode that writes nothing; its return is
  `step: plan-questions`, `artifact: none`
  (`agent-returns.md:59-64`). Every other mode returns `step: plan` with the
  plan's path, which the loop checks with `work.sh artifact` (exists,
  non-empty, **committed**; `work-loop.md:195-197`). A draft the presenter
  reads by path therefore has to be a committed file.
- The human's answers travel today as `answers:` on `mode: write`, "each
  filed under its question's `Header:` label" (`planner.md:46-48`,
  `work-dispatch.md:95-98`), with `answers: none` when there were no
  questions. `write` carries no `plan:` field; `revise` and `challenge-fix`
  do. `revise` carries the human's text as `push-back:` and returns change
  lines for the delta; `challenge-fix` carries `findings:` and returns only
  the block.
- The values that would change with the order: the mode list
  (`planner.md:45`), the payload list (`work-dispatch.md:93-103`), the
  resume field list (`work-dispatch.md:149-152`), `agent-returns.md`'s
  `plan-questions` step and its "Bodies before the block" entry for the
  planner (`:77-80`), the planner's three filled-in returns
  (`planner.md:193-255`), and the question-batch length bound
  (`agent-returns.md:91`). These are the return-shape span and the
  brief/question-layout span (section 14).

Which of `write`, `revise` or a new mode receives the answers is a naming
choice inside those spans; the code constrains it only by the fields above.

**Q2 — How does a stop with open questions look on disk, so a run resumed in a
new session asks again instead of building?**

- Without any marker it does not: a committed draft is `plan exists,
  source: unknown` → row 8 (section 5, scratch run). `/tce:work` and
  `/tce:plan` would present and ask for approval; `/tce:implement` treats
  row 8 as approved and goes to Step 7; `/tce:quickfix` presents and goes on.
- Today a run stopped at the question round has no plan on disk, so a new
  session lands on row 9 and asks again — that property comes from
  `questions` writing nothing.
- `stage.sh`'s record is unaffected by any non-phase heading or line in the
  plan (section 8), so a marker in the plan leaves rows 8 and 9 and
  `stage.sh` as they are.
- The orchestrator's existing way to read a plan is `grep -n` for named
  lines (`work-dispatch.md:37-44`); it never reads the body (invariant 2).
  Those greps are plain `grep` and do not strip fences;
  `.claude/rules/tce/project-config.md` records in-fence
  `## Implementation Closeout` headings in this repository's plans as
  "real, confirmed false positives" for heading matches.
- The presenter reads the plan in full on every dispatch, so a brief composed
  at row 8 in a new session shows whatever the plan marks as open. The
  orchestrator sees the presenter's return (takeaway line and `tce-return`
  summary) but not the plan.
- `/tce:implement`'s row 8 dispatches no presenter (`implement.md:41-43`), so
  in that lane only a grep signal or the lane text distinguishes a draft
  with open questions from an approved plan.
- "Plan approval has no on-disk marker"
  (`thoughts/shared/plans/2026-10-13-TP-0045b-step-agents-orchestrating-work.md:187-189`):
  a session that dies after approval and before phase 1's log lands on row 8
  again. After the answers are folded in, the same holds for the new flow.

**Q3 — Where does the `Practices` item go once there is no question round
before the plan?**

The item's current chain is in section 7. The places a run still addresses
the human are: the brief stop, Step 11's summary and Step 12's closing check
(only when items are pending), and the "always" line, which already rides on
"your next question message" or, "with no question left in the run", on "the
last line of Step 11's summary" (`work-loop.md:271-278`). `/tce:refresh`'s
Phase 4 asks the same candidates independently of any run. Which of these
carries the item, and whether an item that is the brief's only question stops
a Compact run, is Open Question 1.

**Q4 — How do the lanes of `/tce:plan`, `/tce:implement` and `/tce:quickfix`
read after the change?**

Their current text is quoted in section 5. The phrases tied to the two-stop
flow: `plan.md:2` ("questions first … a brief for your approval"), `:9-15`,
`:39-44` (start rows "9 (plan questions) and 8 (presentation, then
approval)"; the "Approve the plan?" question; "On **approve**, print …");
`implement.md:2` ("Implement an approved plan"), `:33-34`, `:41-43` ("treated
as approved"); `quickfix.md:2` ("without plan approval"), `:70-73`, `:78-81`
(the not-small stop keyed on "the planner's questions include the
design-exploration question"), `:104-106`; `work.md:2` ("questions only
during planning"), `:39-40` ("planning with approval"); the row names in
`work-dispatch.md:55-56`. `/tce:quickfix`'s lane already runs Step 6 without
the approval question and stops only for planner questions — the shape
Compact gets.

**Q5 — Can Full stay byte-identical for un-upgraded projects when the
questions move into the brief?**

- What Full guarantees today is sub-field values, not text identity:
  `.claude/rules/tce/project-config.md` says "an absent section means Full's
  sub-field values, not 1.7.1's planner-written text"; TP-0048 superseded
  its own "byte-identical to 1.7.1" criterion (plan `:139`, confirmed by the
  user 2026-11-07).
- The question round is not gated by the section: it is the planner's
  `mode: questions` and Step 6 point 2, the same for every preset
  ("Questions are prose regardless of the Presentation section", TP-0048
  plan `:138`). A project without the section goes through two stops today
  (questions, then approval) whenever the planner has questions.
- The stop for approval is likewise ungated today (`work-loop.md:238-250`).
- So with the questions in the brief, a Full project keeps the approval stop
  and loses the separate question stop; its brief gains whatever carries the
  questions. Whether Full's `Plan shows` and `Sample` values themselves
  change is Open Question 4.
- A profile that has the section but not the new sub-field (every profile
  filled at 1.8.0, this repository's Compact one included) falls under the
  presenter's rule "for a sub-field a Custom section leaves out, use Full's
  values" (`presenter.md:66-67`, `work-brief.md:252-253`) — worded for
  Custom; the loop itself reads no sub-field today.

**Q6 — What does the challenger's `mode: brief` check about questions carried
in a brief?**

Nothing today: none of its five items names questions (section 6). The items
that would touch them as worded: item 2 ("claims nothing … that the plan
does not contain") applies to any line; item 4 (self-contained lines)
applies; item 5 (budget) counts every non-empty line against 20 or 60, while
one question in the layout takes five to six lines and questions are not on
the never-cut list (`work-brief.md:202-203`). Item 1 covers only
`*(decided for you)*` lines. The brief check is bounded to one round and
never stops the run (`work-dispatch.md:135`, `:139-142`).

**Q7 — Which signals decide the size, and how does the Large / Extra Large
split conversation survive without the full track?**

`intent.md` lists no signals (section 2). The signals on record are the size
reasons past intents wrote (files touched, same-commit spans reached, new
mechanism or contract change versus none, unknowns) and the two "Small"
definitions (`quickfix.md:97`; the TP-0049c intent). The split conversation
exists only in the full track: `intent.md:223-224` and Phase 5 (`:348-350`).
It was held and declined twice (TP-0048 intent `:253-255`, TP-0045c intent
`:190-194`). See Open Question 5.

**Q8 — Has `CLAUDE.md` been split?** Yes; section 1.

**Q9 — Which rules and same-commit spans does this ticket touch?** Section 14.

**Q10 — Does the three-part envelope of `plan-compliance-checker.md` stay?**

Nothing found in the code requires a change to the agent file in this
ticket. Its only dependency on the plan format is indirect: the criteria text
and the **MANUAL** mark the verifier derives from `#### Manual Verification`
(`plan-compliance-checker.md:17`, `verifier.md:74-81`). The file is not in
the intent's anchor list. One rule sentence refers to it by comparison with
agents this ticket does rewrite: `.claude/rules/tce/step-loop.md:27-30`
("Like the codebase agents …").

**Q11 — Which TP-0045h decisions need adjusting now that the planner has no
question round of its own?**

- "The planner … asks its existing design-exploration question only when the
  intent has no record" and "The planner keeps a fallback for intents
  without a record": the fallback is defined as the **first question of the
  question round** (`planner.md:116-120`), and its stop is handled in Step 6
  point 2 (`work-loop.md:215-218`). Without a round before the draft, the
  fallback question would be asked after a draft plan exists. Open
  Question 6.
- TP-0045h's scope item "tce version bump; the human creates the tag" and
  its last criterion ("tce version bumped, tag handed to the human") are
  overridden by this ticket's "no version bump".
- TP-0045h's observable outcome "After `/tce:design_explore TP-NNNN`,
  `ticket.sh TP-NNNN` lists the folder's `DECISION.md`" and its criterion 7
  do not hold with a folder rename alone (Defect Mechanism). Open
  Question 7.
- `/tce:quickfix`'s not-small stop names "the design-exploration question"
  among the planner's questions (`quickfix.md:78-81`, Rule 1 `:97-98`,
  `README.md:238`); under TP-0045h an autonomous intent always carries a
  record, so that branch is reached only for intents without one.
- Unaffected by the missing round: the three-value record, the `pending` stop
  before any dispatch, one writer of the intent, the whole-folder commit,
  the autonomous `plan directly — quickfix (autonomous)` /
  `insufficient: design — …`, the check as a step after the sufficiency
  test, the UX test's wording.

TP-0045h's own research questions, never researched (it has no research
document):

- *Where does the record sit, and do `stage.sh` or `list.md` need it?*
  `stage.sh` reads no intent content and `list.md` only `stage.sh`'s record,
  so neither needs it. The orchestrator of a ticket run does not read the
  intent's body (invariant 2); its one existing read of an intent is a grep
  of the `ticket:` frontmatter line (`work-loop.md:83-87`).
- *Does `ticket.sh` find the new folder name?* No — Defect Mechanism.
- *How does `/tce:quickfix` handle `insufficient:`?* By prefix, verbatim;
  section 10.
- *Which spans?* Section 14.
- *Do README, `quickfix.md` or `check-init.sh` mention the design question or
  the folder name?* `README.md:285-287` and `:238`; `quickfix.md:78-87`,
  `:97`; `check-init.sh:92` only the words "design-exploration commands".
  The folder pattern appears only in `design_explore.md:158-159`, `:247`,
  `:296`.

### 14. Rules and same-commit spans this ticket reaches

From `.claude/rules/tce/step-loop.md`:

- **The intent span** (`:72-108`) — "When you change the intent's sections,
  frontmatter or naming, update `references/intent-document-template.md`,
  `commands/intent.md`, `scripts/stage.sh` (if naming or location) and
  `commands/list.md` in the same commit." Its descriptive paragraph
  (`:96-103`) states the current dialogue shape ("every round is two lines
  of understanding plus numbered prose questions (scope matching first)").
  `list.md` consumes only the intent's existence through `stage.sh`.
- **Loop span** (`:189-195`) — `work-loop.md`, `work-dispatch.md`,
  `work-brief.md`, `plan-challenger.md`, `presenter.md` and the lanes in
  `work.md`, `research.md`, `plan.md`, `implement.md`, `quickfix.md`.
- **Return-shape span** (`:196-200`) — `agent-returns.md`, the six agents'
  `## Return` sections, `work-loop.md`, `work-dispatch.md`.
- **Brief and question layout span** (`:201-205`) — `work-brief.md`,
  `planner.md`, `presenter.md`, `plan-challenger.md`, `work-loop.md` Step 6;
  "`work-brief.md`'s Full values mirror the profile template's
  `## Presentation` Full bullet."
- **Fix-loop counter span** (`:206-210`) — includes
  `plan-document-template.md` (the `Fix rounds` lines at `:200-203`).
- **Platform-facts bullets** — "Prose questions, kept by the allowlist"
  (`:141-150`: "Every question and the plan approval are asked in prose and
  end the turn") and the orchestrator paragraph (`:112-119`).
- **The re-read rule** (`:227-255`) — its text says the document re-read "is
  distinct from — and must **not** weaken — the separate "do **not**
  re-read **source files** the research already covers" guidance in
  `planner.md`/`implementer.md`" (`:248-251`).
- **The plan-compliance gate** (`:13-51`) — names "the plan's
  Automated/Manual success criteria" (`:20-21`), "Manual items are reported
  as needing human verification" (`:26`) and the comparison "Like the
  codebase agents" (`:27-30`).
- **The sufficiency test's two copies** (`:257-290`) — covers the three
  criteria and category-level examples; the agent ban in `intent.md:202-204`
  is not part of the test, and the canonical copy
  (`templates/tce/tickets.md:85-111`) says nothing about agents or code
  access.

From `.claude/rules/tce/project-config.md`:

- **Agreed profile sections** — "When you change any of the three sections'
  options or sub-fields, update the template, `init.md`'s dialogs + fill +
  Idempotency bullet, `refresh.md`'s four hand-authored sites and
  `plugins/tce/README.md` together"; "a change to the Full bullet updates
  [`work-brief.md`'s "Full's values"] and `agents/presenter.md` too". The
  rule's own text enumerates the sub-fields ("Questions, Line budget,
  Intent / Plan / Dossier shows, Sample, Formatting") and the readers.
- **Standing rules** — "change the candidate format, the `Practices` item or
  where the two lists live and you update the research template,
  `agents/researcher.md`, `agents/planner.md`, `references/work-brief.md`
  (the practices item), `references/work-loop.md` (Step 6 "Standing
  rules"), `commands/refresh.md` (Phase 4), `commands/init.md` (the 1.8.0
  bullet), the profile template and `plugins/tce/README.md` together."
- **`/tce:list`** — `stage.sh`'s record and derivation rules are a machine
  contract; its text also says "Completed plans routinely leave Manual
  Verification items unticked".

From `.claude/rules/tce-tmt.md`: "If a new plugin version changes what the
project config must contain, extend the init's Idempotency upgrade list in
the same commit."

From `.claude/rules/tce/overview.md`: the invocation classification (a new
`design_explore` → `/tce:commit` edge is an edge to an unflagged target); the
layout comment.

From the root `CLAUDE.md`: the AskUserQuestion block's eight copies (`init.md`
and `refresh.md` carry one each; the intent puts the block out of scope);
"the verbatim dialog copy in `tce/init.md` … is part of the commands'
contract — wording changes go through normal commits/review" (the
presentation dialog at `init.md:406-426` names "three statements" and "three
likely push-backs"); "No tce command writes into an existing ticket's body";
standing rules: "An artifact is judged or presented by a fresh-context
agent, never by the context that wrote it", "Keep exactly one copy of each
dialog and one site per check", "Prefer the solution that leaves existing
machine contracts unchanged (`stage.sh`, `list.md`, the log format, payload
fields)".

Reference-file header comments that restate their span and would follow a
span change: `work-loop.md:1-21`, `work-dispatch.md:1-21`,
`work-brief.md:1-27`, `agent-returns.md:1-20`,
`intent-document-template.md:1-20`, `plan-document-template.md:1-24`.

## Defect Mechanism (only for defect tickets)

The ticket is a feature ticket that absorbs two defects of
`/tce:design_explore` from TP-0045h. Their mechanisms:

**Defect A — the mockup folder cannot be found by ticket ID.**

- Intended (TP-0045h): the folder carries the ticket ID (or the ticketless
  slug) so the ticket's design decision can be located.
- Actual: `plugins/tce/commands/design_explore.md:158-159` —
  "Create the mockup directory: `thoughts/shared/mockups/<YYYY-MM-DD>-<slug>/`"
  with "`<slug>` is a short kebab-case description of the challenge". The
  pattern recurs at `:247` and `:296`. The command never resolves a ticket
  ID (its argument is a topic, `:45-46`), so no ID is available to put in
  the name; the only place an ID can land is the `ticket:` line of
  `DECISION.md` (`:303`), filled from whatever the session knows.
- Propagation: `plugins/tce/scripts/ticket.sh:33` is
  `find "$THOUGHTS_DIR" -type f -name "*${TICKET}*" | sort` — it tests
  **file basenames**. A scratch fixture with
  `thoughts/shared/mockups/2026-01-01-FAKE-0001-new-layout/DECISION.md` and
  `thoughts/shared/intents/2026-01-01-FAKE-0001-new-layout.md` returned only
  the intent path for `ticket.sh FAKE-0001`. A folder named with the ID does
  not make `DECISION.md`, `index.html` or the mockup files appear, because
  their own basenames do not contain the ID. `stage.sh` searches only
  `research/`, `plans/` and `intents/` (`:64-66`).
- The one lookup that does find a decision is the planner's content grep
  (`planner.md:114-115`), which depends on the `ticket:` line, not on the
  folder name; for a ticketless run it greps for the intent's slug, which
  the `DECISION.md` template has no field for.

**Defect B — `DECISION.md` is left uncommitted.**

- Intended: the design decision is committed with the work it belongs to.
- Actual: Phase 5 (`design_explore.md:290-348`) gathers metadata with
  `git branch --show-current` and `git rev-parse --short HEAD` (`:294`),
  writes `DECISION.md` (`:296`) and tells the user where the documents were
  saved (`:347`). The file contains no occurrence of "commit" or `git add`
  and no `/tce:commit` reference; the mockup folder, in-place refinements
  (`:284-285`), `design-system.md` updates (`:127`) and the offered
  dev-server URL (`:71`) are equally uncommitted.
- Propagation: `branch.sh` treats only tracked changes as dirty
  (`git status --porcelain --untracked-files=no`, `branch.sh:97`), so an
  untracked mockup folder silently travels across a branch switch;
  `work.sh artifact` is run only on paths an agent returns as `artifact:`,
  never on `DECISION.md`. Other document writers do commit
  (`intent.md:387-390`, `planner.md:161-163`).

## Code References

- `plugins/tce/commands/intent.md:187-204` — sufficiency test and the agent ban
- `plugins/tce/commands/intent.md:206-229` — size assessment and track selection
- `plugins/tce/commands/intent.md:250-286` — compressed discussion
- `plugins/tce/commands/intent.md:288-367` — full discussion; Phase 4 gate at `:341`
- `plugins/tce/commands/intent.md:369-416` — writing, commit, presenter dispatch
- `plugins/tce/commands/intent.md:461-514` — autonomous mode
- `plugins/tce/references/intent-document-template.md:31-40`, `:67-69`, `:88-101` — frontmatter, criteria, rules
- `plugins/tce/agents/planner.md:21-29`, `:69-77`, `:81-125`, `:127-168`, `:170-185`, `:270-286` — envelope, re-read ban, modes, closing
- `plugins/tce/references/plan-document-template.md:28-135`, `:137-173`, `:185-207` — template, criteria guidelines, implementation-time additions
- `plugins/tce/references/work-loop.md:31-46`, `:50-74`, `:174-176`, `:208-278` — asking in prose, invariants, Step 3 point 4, Step 6 with standing rules
- `plugins/tce/references/work-dispatch.md:28-67`, `:93-113`, `:130-159` — signals and position table, payloads, bounds, resume
- `plugins/tce/references/work-brief.md:42-88`, `:103-191`, `:193-213`, `:250-262` — questions, presentation, budget, Full's values
- `plugins/tce/references/agent-returns.md:24-40`, `:58-64`, `:73-96` — statuses, step values, bodies, bounds
- `plugins/tce/agents/presenter.md:63-83`, `:92-118` — process, filled-in Compact brief
- `plugins/tce/agents/plan-challenger.md:47-84` — both checklists
- `plugins/tce/agents/verifier.md:74-81`, `:131-133` — criteria assembly, ticking Manual items
- `plugins/tce/commands/plan.md:39-48`, `implement.md:41-49`, `quickfix.md:70-93`, `work.md:38-41` — lanes
- `plugins/tce/templates/tce/profile.md:139-169` — `## Presentation`
- `plugins/tce/commands/init.md:156-164`, `:406-443`, `:515-517`, `:738-818` — gather, dialog, fill, Idempotency
- `plugins/tce/commands/refresh.md:32-37`, `:95-97`, `:112-116`, `:142-144`, `:186-214` — hand-authored sites, Phase 4
- `plugins/tce/README.md:285-300`, `:454-461` — design-exploration note, planning paragraph, Presentation bullet
- `plugins/tce/commands/design_explore.md:45-46`, `:158-159`, `:290-348` — argument, folder name, Phase 5
- `plugins/tce/scripts/ticket.sh:33` — basename substring lookup
- `plugins/tce/scripts/stage.sh:81-104`, `:108-167`, `:260-294` — document lookup, plan parsing, record
- `evals/fixtures/scaffold.sh:24-41` — fixture profile without `## Presentation`
- `evals/run.sh:437-441`, `:499-542` — the scored run
- `.claude/rules/tce/step-loop.md:72-108`, `:187-225`, `:227-255` — intent span, five spans, re-read rule
- `.claude/rules/tce/project-config.md` — agreed profile sections, standing rules, `/tce:list`

## Architecture Documentation

- **Each step is described once.** A step's working lives in its agent, the
  dispatch / ask / resume loop in `work-loop.md`, and a command carries only
  its lane (start rows, steps, otherwise line).
- **State is on disk; the conversation holds paths and returns.** The
  position is re-derived after every step from `stage.sh`, `ticket.sh` and a
  handful of grepped plan lines. Run-scoped counts (challenger rounds, the
  brief-check round) and the plan approval have no on-disk form.
- **No script parses an agent-authored document**, with one exception by
  design: `stage.sh` reads phase headings and log status. Everything else is
  "exists, non-empty, committed" (`work.sh artifact`) plus agents checking
  content.
- **Human-facing text has one author per artifact:** the presenter, from a
  fresh read-only context, checked by the challenger's brief mode for plan
  briefs and deltas.
- **Questions are prose and end the turn**; the reply arrives in a later
  turn, where only the allowlisted scripts run without a prompt. Subagents
  cannot ask the human (`AskUserQuestion` is removed from every subagent).
- **Profile sections are absent by default**, and the absent case equals a
  named default (Full for `## Presentation`). New sections enter through
  the template, init's dialog + fill + Idempotency bullet, refresh's
  hand-authored list and the README.
- **Reference files are read at the point of use, in full**, and open with an
  HTML comment naming their readers, their same-commit span and their
  contents.
- **Agent prompts share a shape:** role opener, agnosticism paragraph,
  `## What you receive` (the payload), process or mode sections, `## Return`
  with a filled-in example and "Which values go together", framed by the
  three-part envelope in ten of thirteen agents.

## Historical Context (from thoughts/)

- `thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md`
  — the source of this ticket: run data (31 planner questions, recommended
  option taken 23 times; 6 of 6 approvals a plain yes; plans of 437 to 938
  lines; 38 `DO NOT` lines, 45 `Don't` bullets and 18 CRITICAL / REMEMBER /
  What-NOT headings across the six step agents and four loop references)
  and decisions 3 to 6 and 11.
- `thoughts/shared/discussions/2026-10-09-tce-one-session-orchestrator.md:163-173`
  — why questions came first: "cheap, and the plan is built on the answers
  instead of rewritten around them"; headed "to start with; iterate on real
  use".
- `thoughts/shared/plans/2026-10-13-TP-0045b-step-agents-orchestrating-work.md:187-192`
  — "Plan approval has no on-disk marker"; resume by `SendMessage`, fresh
  dispatch when the ID is lost.
- `thoughts/shared/plans/2026-10-17-TP-0045c-single-step-commands-on-agents.md:149`
  — "Invoking `/tce:implement` on a written but unstarted plan counts as
  approval" *(decided for you)*; `:142` the quickfix not-small stop "over a
  size field in the agents' returns: no contract change".
- `thoughts/shared/discussions/2026-10-15-tce-work-first-run-findings.md:44-52`
  — GH-37: the design-exploration question was question 1 of 8; "stop"
  wasted a 112k-token planner run and dropped the other seven.
- `thoughts/shared/research/2026-10-30-TP-0045d-orchestrator-improvements.md:348-354`
  — the `Understood:` / `Approach:` intro was shown in 0 of 7 dialog runs,
  one reason questions became prose.
- `thoughts/shared/plans/2026-11-07-TP-0048-show-the-human-only-what-needs-the-human.md`
  — `:138-139` questions are prose regardless of the section; Full is a
  presenter preset and "byte-identical to 1.7.1" is superseded; `:143` "a
  question that arises while writing returns `needs decision` and is asked
  as a prose round … the presenter does not own questions"; `:148` the
  brief check is one round and never stops the run; `:833` a Compact brief
  came out at 27 lines against 20 because decided-for-you lines are never
  cut; `:867-869` the budget became a soft target.
- `thoughts/shared/intents/2026-11-07-TP-0048-show-the-human-only-what-needs-the-human.md:91-93`
  — the `Practices` item "the loop asks … with the other questions".
- `thoughts/shared/plans/2026-07-05-TP-0019-scale-adaptive-ticket-ceremony.md:60`,
  `:174-194`, `:287-289` — the origin of the size estimate, the two tracks
  and the Extra Large split conversation (then in `/tce:ticket`, moved to
  `/tce:intent` by TP-0045a).
- `thoughts/shared/plans/2026-07-10-TP-0022-sufficiency-criteria-sync-rule.md:137-166`
  — the three-part test and its semantic-mirror rule.
- `thoughts/shared/tickets/TP-0047-communication-style-in-profile.md` —
  Rejected; the form of the planner's questions through the profile.
- `thoughts/shared/intents/2026-11-13-TP-0049c-tce-build-and-direct-path.md`
  — what the next sub-ticket reserves: the implementer, the verifier,
  `/tce:commit`, Steps 7 and 8, the direct path for Small (one new position
  row), model and effort pins, concerns on disk, the epic's release with
  "the Idempotency entries for what TP-0049b and this ticket added to the
  project config" (`:52-55`); it keeps `stage.sh`, `list.md` and the log
  format unchanged (`:138-139`) and asks what happens on "a crash between
  the short plan and its first log block: row 8 would send that to
  presentation and approval" (`:203-206`).
- `thoughts/shared/dossiers/2026-11-14-TP-0049a-tce-eval-baseline.md:19-25`,
  `:65-88` — known limits of the suite; the no-human line "was not seen to
  reach a subagent".

## External references

Anthropic guidance on prompt style, asking and planning:

- https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices
  — "Tell Claude what to do instead of what not to do"; giving the reason
  ("Claude can generalize from the explanation"); "Examples are one of the
  most reliable ways to steer Claude's output format, tone, and structure";
  softening `CRITICAL: You MUST …` to plain wording.
- https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5
  — "Skills developed for prior models are often too prescriptive for Claude
  Fable 5 and can degrade output quality"; "Pause for the user only when the
  work genuinely requires them: a destructive or irreversible action, a real
  scope change, or input that only they can provide."
- https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-2
  — "The model treats an instruction that contains "never" as absolute";
  "delete cautions whose reason no longer holds, and rewrite absolute rules
  with their scope and reason."
- https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-1
  and https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5
  — the source of "make routine judgment calls yourself, and check in only
  when different readings would lead to materially different work" (it is
  not on the Claude Code best-practices page).
- https://code.claude.com/docs/en/best-practices — "piling on emphasis mostly
  makes Claude over-apply the rule"; "Give Claude something it can run that
  comes back pass or fail"; the interview pattern ("Interview me until you
  could write the spec … It keeps asking until the answers add up to a
  spec"); "A reviewer that's asked to find problems will always find
  *something*."
- https://www.anthropic.com/research/harness-design-long-running-apps — the
  planner kept at "product context and high level technical design"; "the
  errors in the spec would cascade into the downstream implementation"
  (quotes are fragments; the fetch tool returned no full sentences).
- https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices
  — "Match the level of specificity to the task's fragility and
  variability"; templates and examples for strict output formats.
- https://code.claude.com/docs/en/sub-agents — the body is the subagent's
  whole system prompt; main conversation versus subagents; `AskUserQuestion`
  is removed from every subagent; resuming with `SendMessage` and the agent
  ID ("You can resume a subagent after restarting Claude Code by resuming
  the same session"; resuming from a brand-new session is not documented).
- https://code.claude.com/docs/en/plugins/components#agents — plugin agent
  frontmatter: supported `name`, `description`, `model`, `effort`,
  `maxTurns`, `tools`, `disallowedTools`, `skills`, …; ignored
  `permissionMode`, `hooks`, `mcpServers`, `initialPrompt`.

Claude Code mechanics:

- https://code.claude.com/docs/en/skills — `allowed-tools` "grants
  permission … during the turn that invokes the skill … The grant clears
  when you send your next message"; after compaction "keeping the first
  5,000 tokens of each" invoked skill, 25,000 combined; skill content "stays
  there across later turns" and is not re-read;
  `disable-model-invocation`.
- https://code.claude.com/docs/en/plugin-evals — isolated `claude -p` runs,
  "Nothing personal or project-level loads"; `max_turns` up to 200,
  `timeout_seconds` up to 3600; grader types; no built-in comparison of two
  runs; what happens when the agent under test asks a question is not
  documented.
- https://code.claude.com/docs/en/plugins/loading#versions-and-updates and
  https://code.claude.com/docs/en/plugins/publish — a pinned `version` keeps
  users on the cached copy until it changes; `--plugin-dir` and local-path
  marketplaces load in place.
- https://code.claude.com/docs/en/plugins/cli-reference — `claude plugin
  validate`, `claude plugin tag`.
- https://code.claude.com/docs/en/headless — `claude -p`, `--resume`,
  commands expanded from the prompt string.
- https://code.claude.com/docs/en/agent-sdk/user-input — `AskUserQuestion`
  limits (1-4 questions, 2-4 options) and its absence in subagents.

Two of the profile's three "Preferred research sources" now serve other
pages: `https://code.claude.com/docs/en/slash-commands` serves the Skills
page and `https://code.claude.com/docs/en/plugins-reference` serves "Plugin
manifest reference"; plugin agents, versions, `validate` and `tag` are on the
`/plugins/components`, `/plugins/loading`, `/plugins/cli-reference` and
`/plugins/publish` pages.

## Related Research

- `thoughts/shared/research/2026-11-13-TP-0049a-tce-eval-baseline.md` — the
  eval suite, the quickfix lane's stops, absent-section defaults
- `thoughts/shared/research/2026-11-07-TP-0048-show-the-human-only-what-needs-the-human.md`
  — the presenter, the brief, `## Presentation`, prose questions, the
  allowlist
- `thoughts/shared/research/2026-10-30-TP-0045d-orchestrator-improvements.md`
  — "Items H to L" (the origin of TP-0045h), dialog-rendering findings
- `thoughts/shared/research/2026-10-17-TP-0045c-single-step-commands-on-agents.md`
  — the lanes and the position table
- `thoughts/shared/research/2026-10-11-TP-0045b-step-agents-orchestrating-work.md`
  — platform facts on subagents, resume, foreground
- `thoughts/shared/research/2026-10-11-TP-0045a-intent-reader-delivery.md` —
  the intent and the agreed profile sections
- `thoughts/shared/research/2026-07-05-TP-0019-scale-adaptive-ticket-ceremony.md`
  — sizes and tracks
- `thoughts/shared/research/2026-07-10-TP-0022-sufficiency-criteria-sync-rule.md`
  — the sufficiency test's copies

## Open Questions

1. **Where does the `Practices` item go?** Today it is the closing item of the
   planner's question round, and its reply is recorded before the plan is
   written. Without that round the candidates can (a) travel in the brief
   beside the planner's questions, (b) ride on the end of the run the way an
   "always" offer does (Step 12's check, or the last line of Step 11's
   summary), or (c) be asked only by `/tce:refresh`'s catch-up, which
   already asks the same candidates. Under (a): does a brief whose only
   question is the `Practices` item stop a Compact run, which otherwise
   would go straight on to the build?

2. **What does `/tce:implement` do with a plan that still has unanswered
   questions?** Today it treats any written, unstarted plan as approved and
   builds. Once a draft with open questions is a committed file, the choices
   are: refuse and point to `/tce:plan` (or `/tce:work`), ask the questions
   itself, or keep building on the planner's recommended options. The same
   question applies to `/tce:quickfix`, which today asks planner questions
   when there are some.

3. **Does a free-text push-back still get a delta and a second ask?** The
   intent rules out "a second presentation after the human's answers".
   Under Full the approval stop remains, and today a reply that is neither
   "approve" nor "stop" triggers a revised plan, a delta presentation and
   the approval question again. Does that push-back loop stay under Full,
   and what happens to text a human writes beside their answers under
   Compact — is it folded in silently, or shown once more?

4. **Does the Full preset change, and what holds for profiles that have the
   section but not the new sub-field?** (a) The intent's brief content
   (phases one line each, the questions, the sample as "up to three, or
   none") is specified for Compact; do Full's `Plan shows` and `Sample`
   values change the same way, which also changes `work-brief.md`'s "Full's
   values", the init dialog's option text and the README? (b) Every profile
   filled at 1.8.0 — this repository's Compact one included — has the
   section without a plan-stop sub-field. `/tce:init` walks its upgrade
   list only when the profile's version is older than the plugin's, and no
   version changes before TP-0049c's release. Until then, does a missing
   sub-field mean "stop for approval" (Full's behaviour) for a Compact
   profile, and should this repository's own `.claude/tce/profile.md` get
   the sub-field by hand in this ticket so the new no-stop behaviour is
   exercised here?

5. **Which signals decide the size, and where does the split conversation
   go?** `intent.md` names no signals today; past intents reasoned with
   files touched, same-commit spans reached, new mechanism or contract
   change, and unknowns, and "Small" is defined elsewhere as at most two
   phases and no design question. The "break it into smaller tickets"
   conversation lives only in the full track's Phase 5, which an
   interview-style intent no longer has. Is splitting raised as a scope
   question when the agent judges Extra Large, shown as an exception in the
   intent summary, or dropped? And where is the size shown — the intent
   summary has no size line or block today, and Compact's `Intent shows` is
   "path, Out list, exceptions, sample".

6. **What happens to an intent without a design-exploration record?**
   TP-0045h keeps the planner's question as a fallback for intents written
   before the change, as the first question of the round. With no round
   before the draft, the options are: the planner plans directly and
   records that as a decision made for the human; the question travels in
   the brief after the draft exists (the waste TP-0045h set out to avoid);
   or the loop stops before any dispatch, as it does for `pending`, and
   asks for `/tce:intent <ID>` to be re-run.

7. **Must `ticket.sh <ID>` list `DECISION.md`?** TP-0045h's observable
   outcome says it does once the folder carries the ID, but `ticket.sh`
   matches file names, not folder names, so it will not (verified). This
   ticket's own criterion asks only for the folder name and the commit, and
   the intent will record the `DECISION.md` path. Is the recorded path
   enough, or should the decision file's own name carry the ID (or
   `ticket.sh` change, against the standing rule that prefers unchanged
   machine contracts)?

8. **Where does "what changed after the answers" appear?** The intent says it
   "appears in the dossier". The dossier shows the plan's
   `*(decided for you)*` lines; answers become `*(yours)*` lines, which no
   dossier section shows, and the planner's change lines exist only in its
   return. The dossier template and the verifier are TP-0049c's scope. Is
   the plan's `## Decisions` section the record for this ticket, with the
   dossier left to TP-0049c, or does this ticket extend the dossier
   template?

9. **Does the second kind of criterion keep the name "Manual Verification"?**
   The heading `#### Manual Verification:` is read by the verifier (which
   marks those items MANUAL and ticks them), the implementer, the loop's
   closing check and the Closeout line, the challenger and the brief's
   "manual checks" count. The intent redefines the kind as verification the
   verifier observes, while the verifier and the implementer are out of
   scope. Keep the heading and change only the template's guidance and the
   planner's instruction, or rename it now and touch the verifier and
   implementer for that one string?

10. **Do questions in a brief count against the line budget?** Compact's
    budget is 20 lines; one question in today's layout takes five to six,
    and the never-cut list (takeaway, path, decisions made for the human,
    exceptions, sample) does not include questions. Are questions never cut
    and outside the budget, or is the question layout shortened for the
    brief?

11. **Is `web-search-researcher` part of the plain-style rewrite?** The intent
    names "the researcher and the five research sub-agents"; the researcher
    fans out to six. `web-search-researcher.md` and `thoughts-analyzer.md`
    already carry none of the three headings the criterion greps for.

## Practice candidates

1. A check that guards quality rather than safety warns and lets the run continue instead of refusing. — 3 tickets: TP-0004, TP-0045d, TP-0048
2. Documents written by an older tce version keep working without a re-run. — 2 tickets: TP-0045f, TP-0045h
3. An init Idempotency entry is added only when a release changes what the project config must contain. — 3 tickets: TP-0045c, TP-0045e, TP-0045f
4. Several small related items are handled in one ticket rather than one ticket each. — 2 tickets: TP-0045e, TP-0048
5. A shipped script documents its stdout contract in its header comment and exits 0 for every reported outcome. — 4 places: `plugins/tce/scripts/branch.sh:39`, `plugins/tce/scripts/stage.sh:38`, `plugins/tce/scripts/work.sh:34`, `plugins/tsf/scripts/preflight.sh:52`
6. A claim about platform behaviour carries the date or version it was verified on. — 3 places: `CLAUDE.md:199`, `plugins/tce/README.md:366`, `plugins/tsf/scripts/diff.sh:57`
7. A recorded measurement states how it was produced and what it does not cover. — 2 places: `thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md:18-60`, `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md:7-60`
8. A runtime reference file opens with an HTML comment naming who reads it and when, its same-commit span and its contents. — 5 places: `plugins/tce/references/work-loop.md:1-21`, `plugins/tce/references/work-dispatch.md:1-21`, `plugins/tce/references/work-brief.md:1-27`, `plugins/tce/references/agent-returns.md:1-20`, `plugins/tce/references/research-document-template.md:1-22`
9. Filled-in format examples in agent prompts use one running fictional example (ticket `MYAPP-0042`, a CSV export). — 4 places: `plugins/tce/references/agent-returns.md:51`, `plugins/tce/agents/planner.md:233`, `plugins/tce/agents/presenter.md:94`, `plugins/tce/agents/plan-challenger.md:107`

## Impact Analysis

The ticket extends four existing contracts: the plan document, the planner's
modes and payloads, the `## Presentation` section and the intent document.

### Existing Usages Found

Plan document:

- `plugins/tce/scripts/stage.sh:108-167` — counts `## Phase N` headings and
  log status; via its record `commands/list.md:139-148`,
  `references/work-dispatch.md:46-57`, `commands/quickfix.md:78-81`
- `plugins/tce/agents/implementer.md:96-158` — reads and writes the phase
  logs, runs "the phase's Automated criteria", places the log "after
  `### Success Criteria:`"
- `plugins/tce/agents/verifier.md:74-81`, `:107-133`, `:141-145` — assembles
  criteria from `#### Automated Verification` and `#### Manual
  Verification`, writes `## Verification`, ticks Manual items
- `plugins/tce/agents/plan-challenger.md:47-84` — both checklists
- `plugins/tce/references/work-brief.md:116-127` — the presenter's plan
  blocks (Overview, Implementation Approach, Decisions markers, phases with
  files and tests, manual-check count, risk)
- `plugins/tce/references/work-loop.md:343-352`, `:368-388` — the Closeout's
  `**Manual verification**` line and Step 12's ticks
- `plugins/tce/references/dossier-template.md:94-107`, `:133-134` — counted
  facts from `## Verification`, logs and `*(decided for you)*`
- `agents/researcher.md:110-112`, `commands/refresh.md:193-199`,
  `commands/init.md:801-806` — mining every plan's `## Decisions` lines
- `evals/fixtures/fenced-headings/` — toy `## Phase N:` documents as task
  input; no grader reads a tce plan

Planner modes and payloads:

- `plugins/tce/references/work-loop.md:211-250` — the four dispatches and
  resumes of Step 6
- `plugins/tce/references/work-dispatch.md:93-103`, `:134`, `:149-158`
- `plugins/tce/references/agent-returns.md:59-64`, `:77-80`, `:91`
- `plugins/tce/commands/quickfix.md:70-73`, `:78-81`, `:104-106`;
  `commands/plan.md:39-44`

`## Presentation`:

- `plugins/tce/agents/presenter.md:63-70`; `agents/plan-challenger.md:79-84`;
  `references/agent-returns.md:92-94`; `references/work-brief.md:250-262`
- `plugins/tce/commands/init.md:406-443`, `:515-517`, `:789-798`;
  `commands/refresh.md` (four sites); `plugins/tce/README.md:454-461`
- `.claude/tce/profile.md:133-149` (this repository, Compact)
- `evals/fixtures/scaffold.sh:24-41` (no section)

Intent document:

- Section 3 lists every reader; `commands/intent.md:501-510` (autonomous
  mode) writes the same template.

### Current Contract

- **Plan:** no frontmatter; filename `YYYY-MM-DD-<ID>-<description>.md` or
  `YYYY-MM-DD-<slug>.md`; `## Phase N: <name>` headings at column 0 outside
  fences; per phase `### Success Criteria:` with `#### Automated
  Verification:` and `#### Manual Verification:` checkbox lists; a
  `## Decisions` section in the intent's line shape with `*(yours)*` /
  `*(decided for you)*`; `## Overview` and `## Implementation Approach` for
  the presenter; authored without logs, `## Verification` or the Closeout.
  Implicit assumptions: every phase has Automated criteria the implementer
  can run and a test (challenger item 2); Manual items exist as a list the
  verifier can tick.
- **Planner:** `mode:` one of four; `questions` writes nothing and returns
  `step: plan-questions`; the others return `step: plan` with a committed
  plan; answers arrive as `answers:` by `Header:` label; a human reply is
  either answers (`write`) or push-back (`revise`).
- **`## Presentation`:** seven sub-fields per preset; an absent section, and
  a sub-field a Custom section leaves out, mean Full's values; only the
  presenter and the challenger's budget item read it; the loop reads none of
  it.
- **Intent:** frontmatter with `size:` (unread) and `status:` (unread);
  criteria as bare checkboxes copied verbatim into the verifier's criteria
  list.

### Adaptation Requirements

- `plugins/tce/agents/plan-challenger.md:49-53` — items 1 and 2 are worded on
  "marked as Manual Verification" and "a test among its Automated criteria";
  they follow whatever the template's two criterion kinds are called and
  whether one phase without its own test is the default.
- `plugins/tce/references/work-brief.md:124-126` — the phases block counts
  `tests in <x>/<n>`, `files touched` and `manual checks <c>` from the plan;
  the per-phase line is `<k>. <scope> — <files> — <tests>`. A plan that
  names symbols and files without a `**File**` list still has to yield these
  counts, and Compact's `Plan shows` has no `phases` item today.
- `plugins/tce/references/work-brief.md:116-118` — "understanding and
  approach" is taken from `## Overview` and `## Implementation Approach`;
  those two headings are read even though the sections around them are not.
- `plugins/tce/agents/verifier.md:74-81` — copies the intent's criteria
  verbatim; a criterion line that also names its check arrives in the
  compliance checker's criteria list as written.
- `plugins/tce/references/work-brief.md:138-146`, `agents/presenter.md:74-79`
  — the exceptions definition and "the three likely push-backs" are the
  places a human-only criterion "shown as an exception" and "up to three,
  or none" land; the sample is on the never-cut list.
- `plugins/tce/commands/implement.md:41-43`, `commands/quickfix.md:70-73` —
  act on row 8 without knowing whether the plan has open questions.
- `plugins/tce/commands/init.md:745-754` — the upgrade list is not walked for
  a same-version profile; a bullet added now takes effect with the version
  bump in TP-0049c.
- `evals/selftest.sh:247`, `:580`, `:608` — hard-code `tce 1.8.0`; unaffected
  while no version changes.

### Backward Compatibility Options

- **Open-questions state on disk.**
  - A grep-able marker inside the committed draft (a section or line the
    position signals name). Pros: `stage.sh`, `list.md` and rows 8 and 9
    stay as they are; the presenter re-reads it in any session. Cons: adds
    one grep signal to `work-dispatch.md` and a rule in each lane that acts
    on row 8; plain grep does not strip fences.
  - Derived from the presenter's return only. Pros: no new plan signal.
    Cons: `/tce:implement` dispatches no presenter on row 8; the state is
    not readable without a dispatch.
- **The second criterion kind.**
  - Keep the `#### Manual Verification:` heading, change its guidance. Pros:
    verifier, implementer, loop, Closeout and compliance checker read the
    same strings. Cons: the name no longer says what the kind is.
  - Rename the heading. Pros: the name matches the meaning. Cons: reaches
    `verifier.md`, `implementer.md`, `work-loop.md` Step 12 and the
    Closeout, which are TP-0049c's files, and old plans keep the old
    heading.
- **The plan-stop switch for existing profiles.**
  - A missing sub-field means Full's value (stop). Pros: matches the
    presenter's existing fallback rule and keeps un-upgraded projects
    unchanged. Cons: a Compact profile filled at 1.8.0 keeps stopping until
    it is edited or upgraded.
  - The preset implies the value when the sub-field is missing. Pros:
    existing Compact profiles get the new behaviour without an edit. Cons:
    behaviour changes without a config change, against the absent-default
    guard the rules describe.
- **Sections that restate the research.**
  - Remove headings no consumer names (`## Current State Analysis`,
    `### Key Discoveries:`, `## Testing Strategy`, `## Performance
    Considerations`, `## Migration Notes`). Pros: no reader breaks. Cons:
    none found in code; older plans keep them.
  - `## Overview`, `## Implementation Approach`, `## Decisions`, the phase
    headings and `### Success Criteria:` with its two lists are read and
    stay addressable under either option.
