# TP-0049b: Interview-Style Intent, a Planner That Decides, One Stop at the Plan — Implementation Plan

## Overview

tce's front half asks more and writes more than it needs to. This plan turns
`/tce:intent` into one interview that ends in criteria the agent can check and
a size the agent decides, moves the design-exploration decision into the
intent (TP-0045h), lets the planner decide routine points and write a draft
plan whose remaining questions travel in the brief, and reduces the plan to at
most one stop — none under the Compact preset when nothing is open. The plan
document loses its mandatory code, and every touched prompt, plus the
researcher and its six sub-agents, is rewritten without prohibition lists. No
version is bumped: the epic releases once, in TP-0049c.

## Current State Analysis

- `plugins/tce/commands/intent.md` (514 lines) proposes a size and invites the
  human to override it (`:212-216`, `:261-263`), routes to a compressed or a
  six-phase full discussion (`:250-367`) with three "Do not proceed" gates
  (`:312`, `:321`, `:341`), bans agents (`:202-204`, `:327`, `:448-449`) and
  never mentions design exploration. The template's criteria are bare
  checkboxes (`intent-document-template.md:67-69`).
- `plugins/tce/agents/planner.md` has four modes; `questions` writes nothing
  and returns every open point (`:81-125`), the loop asks them in a prose
  round and stops, and after `write` the brief and "Approve the plan?" stop
  the run a second time (`work-loop.md` Step 6, points 2 and 5).
- A committed plan without a log is position row 8 in every lane; nothing on
  disk says whether a plan still has unanswered questions, and
  `/tce:implement` treats row 8 as approved (`implement.md:41-43`).
- `plan-document-template.md` demands a code block per change (`:68-77`) and
  carries six sections no consumer names; the planner adds "line numbers and
  code changes throughout" (`planner.md:153-156`).
- `## Presentation` has seven sub-fields; none controls the stop, the sample
  is always three push-backs, and Compact's plan line shows neither phases
  nor questions (`templates/tce/profile.md:139-169`).
- `/tce:design_explore` names its folder without the ticket ID
  (`design_explore.md:158-159`) and never commits (`:290-348`).
- Ten of thirteen agents carry the `CRITICAL` / `What NOT to Do` / `REMEMBER`
  envelope; `design_explore.md` has `## CRITICAL RULES`.
- The practices item is the closing question of the planner's round
  (`planner.md:102-109`, `work-loop.md:255-270`).

## Desired End State

A ticket whose plan raises no question goes from `/tce:work` to the first
implementer dispatch without a stop under Compact, and with one approval stop
under Full or without a `## Presentation` section. A plan with questions stops
once, the questions are in the brief, and after the answers the build starts
without a second brief. An intent written by `/tce:intent` carries its size
without having asked for it, every criterion says how it is checked, and the
design-exploration outcome is a line in the intent. `stage.sh`, `list.md`, the
log format and the manifests are byte-identical to today.

Verified by the greps and the `stage.sh` fixture comparison in the phases, by
three headless scratch runs that start at position row 8, and by the eval
re-run the human starts.

### Key Discoveries:

- `stage.sh` ignores every non-phase heading in a plan (research section 8,
  scratch run in section 5), so an extra section in the draft leaves its
  record, `list.md` and rows 8 and 9 unchanged.
- The orchestrator reads documents only through `grep -n` for named lines
  (`work-dispatch.md:37-44`), and its one read of an intent is the `ticket:`
  frontmatter line (`work-loop.md:83-87`) — the pattern both new on-disk
  signals follow.
- `/tce:quickfix`'s lane already runs Step 6 without the approval question
  (`quickfix.md:70-73`) — the shape Compact gets.
- The presenter's fallback "a sub-field a Custom section leaves out means
  Full's value" (`presenter.md:66-67`, `work-brief.md:252-253`) is the
  precedent for a missing plan-stop line.
- `ticket.sh` matches file basenames only (`ticket.sh:33`), so a folder named
  with the ticket ID does not make `DECISION.md` appear in its listing.
- The Guided interview is prose with Compact's value as the suggested answer,
  and "Questions stays Compact's line unless the user says otherwise"
  (`init.md:428-443`).
- `evals/fixtures/scaffold.sh <case>` builds a committed scratch project with
  tce config and no `## Presentation` section — the scratch runs reuse it.
- Only `agent-returns.md:59-62`, `:77` and `planner.md:220`, `:259` name the
  `plan-questions` step value; `implementer.md` and `verifier.md` do not, so
  they stay untouched.

## What We're NOT Doing

- The implementer, the verifier, `/tce:commit`, Steps 7 and 8 of the loop and
  the direct path for Small (TP-0049c). `implementer.md`, `verifier.md` and
  `plan-compliance-checker.md` are not edited, so they keep their envelope.
- No version bump, tag or release; no change to `plugin.json` or
  `marketplace.json`.
- No change to `scripts/stage.sh`, `scripts/ticket.sh`, `commands/list.md`,
  the dossier template or the log format.
- No change to tmt, tle, tsf or the AskUserQuestion guidelines block.
- No second presentation after the human's answers.
- No migration of existing intents, plans or mockup folders.

## Implementation Approach

Four phases, cut along the same-commit spans the rules files define, so every
phase commit leaves the contract consistent:

1. The intent side (intent span, plus the small loop and brief edits the
   design record and the size line need).
2. The planning side with Full's behaviour for everyone: draft with questions,
   one stop, the plan template, the practices list at the run's end (loop,
   return-shape, brief and standing-rules spans in one commit).
3. The switch: the plan-stop sub-field, the new preset values and their
   lifecycle (agreed-profile-sections span), and this repository's profile.
4. The researcher and its sub-agents in plain style, and the closing items.

The open-questions state is a section in the committed draft that the
orchestrator greps for, so position stays on disk and `stage.sh` is untouched.
Each rules file that describes a changed span is edited in the same phase.

## Decisions

- **The planner decides and asks only what matters** — over asking every open question: the recommended option was taken in 23 of 31 questions *(yours)*
- **The questions travel in the brief, one stop** — over a question round and then an approval: two summons, and 6 of 6 approvals were a plain yes *(yours)*
- **The draft plan is a written file before the brief** — over the planner returning a temporary plan as text: a fresh context presents an artifact *(yours)*
- **No second presentation after the answers** — over showing a delta and asking again: what changed is on record in the plan *(yours)*
- **The plan stop is a sub-field of `## Presentation`** — over a new profile section or init dialog: Full keeps today's stop *(yours)*
- **Research and planning stay in separate contexts** — over merging them: research in the planner's context distracts from the findings *(yours)*
- **The plan names what changes, the refactoring and the precedent** — over a deliverables-only plan and over today's code and line numbers: the first makes the implementer rediscover, the second goes stale *(yours)*
- **Criteria are the agent's, asked about only on doubt** — over a gated criteria phase with the human: the dialogue is for understanding *(yours)*
- **The size is decided, shown and not asked** — over a size question in the first round *(yours)*
- **The intent may read code and use one locator** — over no code access and over a research step *(yours)*
- **The brief keeps the decisions made for the human** — over showing only phases and exceptions: overridden recommendations would be hidden *(yours)*
- **Up to three push-backs or none** — over always three: a fixed number produces doubts where there are none *(yours)*
- **Plain style per touched file** — over a separate sweep ticket *(yours)*
- **The design-exploration check moves to `/tce:intent`, as a step after the sufficiency test, with a three-value record** — over the planner's first question: a "stop" answer wasted a whole planner run (TP-0045h) *(yours)*
- **A `pending` record stops every step command before any dispatch; only `/tce:intent` writes the `DECISION.md` path; `/tce:design_explore` commits the whole folder** — over the alternatives TP-0045h rejected *(yours)*
- **The practice candidates are asked at the end of the run** — over the brief (a Compact run would stop at almost every plan) and over `/tce:refresh` only *(yours)*
- **`/tce:implement` and `/tce:quickfix` ask a plan's open questions** — over refusing and over building on the recommendations: they run the loop's one plan stop *(yours)*
- **Under Full a free-text push-back gets the delta and a second ask; under Compact the reply is folded in and the build starts** — over folding in everywhere: Full keeps today's behaviour *(yours)*
- **Splitting is one scope question when the agent judges Extra Large** — over an exception line and over dropping it: a split after the intent is written means redoing it *(yours)*
- **An intent without a design record gets the design question in the brief** — over planning directly and over stopping before planning: older intents keep working *(yours)*
- **This repository's profile gets the plan-stop sub-field by hand** — over waiting for the release: runs here exercise the no-stop path first *(yours)*
- **Standing rule: a check that guards quality rather than safety warns and lets the run continue** — over leaving it unrecorded: accepted at planning *(yours)*
- **Standing rule: documents written by an older tce version keep working without a re-run** — over leaving it unrecorded: accepted at planning *(yours)*
- **Standing rule: an init Idempotency entry is added only when a release changes what the project config must contain** — over leaving it unrecorded: accepted at planning *(yours)*
- **Standing rule: several small related items are handled in one ticket** — over leaving it unrecorded: accepted at planning *(yours)*
- **Standing rule: a shipped script documents its stdout contract in its header comment and exits 0 for every reported outcome** — over leaving it unrecorded: accepted at planning *(yours)*
- **Standing rule: a claim about platform behaviour carries the date or version it was verified on** — over leaving it unrecorded: accepted at planning *(yours)*
- **Standing rule: a recorded measurement states how it was produced and what it does not cover** — over leaving it unrecorded: accepted at planning *(yours)*
- **Standing rule: a runtime reference file opens with an HTML comment naming who reads it and when, its span and its contents** — over leaving it unrecorded: accepted at planning *(yours)*
- **The planner's modes become `write`, `answer`, `revise` and `challenge-fix`** — over reusing `revise` for answers: `revise` returns change lines for a delta, and answers get no delta *(decided for you)*
- **A draft's open questions are a `Questions for you` section in the plan, removed once answered, and the orchestrator greps for its heading** — over reading the state from the presenter's return: `/tce:implement` dispatches no presenter, and a grep keeps `stage.sh` unchanged *(decided for you)*
- **A bare "approve" on a plan with open questions takes every recommended option** — over asking again: the recommendation is the planner's stated default *(decided for you)*
- **The brief's takeaway line starts with `PLAN:` and counts the questions** — over keeping `APPROVE?`: the same brief is printed when the run does not stop *(decided for you)*
- **The questions block is always shown when the plan has questions, whatever the profile's `Plan shows` line lists, and is never cut** — over making it an optional item: profiles written at 1.8.0 do not list it, and the run stops for it *(decided for you)*
- **The second criteria heading stays `Manual Verification`; only its meaning changes** — over renaming it: the verifier and the implementer, both TP-0049c's, read that string *(decided for you)*
- **The practices list is a closing block of the presenter's dossier summary, read from the research document** — over the planner returning the candidates: the list survives a new session and needs no planner *(decided for you)*
- **A candidate already recorded as accepted or declined is not listed, and a run that gets no reply writes nothing** — over declining by silence: an unanswered question is not consent *(decided for you)*
- **The design record is a `design:` frontmatter line of the intent** — over a section: the orchestrator already greps one frontmatter line and never reads the body *(decided for you)*
- **The size is shown as a fixed line of the intent summary, with its reason** — over a new `Intent shows` item: existing profiles show it without an edit *(decided for you)*
- **The size is judged by files and areas touched, contracts or same-commit spans reached, new mechanism versus existing pattern, unknowns and a design question; Small means at most two phases and no design question** — over leaving it to feel: these are the reasons past intents gave, and the Small test is `/tce:quickfix`'s *(decided for you)*
- **A profile section without the plan-stop line stops for approval** — over deriving the value from the preset's name: a missing sub-field already means Full's value *(decided for you)*
- **A Custom preset gets Compact's plan-stop value unless the human says otherwise, with no fifth Guided question** — over extending the interview: the Questions line is handled the same way *(decided for you)*
- **Full and Compact both get the questions in their plan line and the "up to three, or none" sample; Compact also gets the phases** — over changing Compact only: there is one sample definition and one place for questions *(decided for you)*
- **The Idempotency entry keys on the missing sub-field and names no version** — over stamping one: TP-0049c's release assigns it *(decided for you)*
- **This repository's `## Presentation` is brought to the whole new Compact bullet, plan line and sample included** — over adding the one line only: the profile then matches the preset it names *(decided for you)*
- **`ticket.sh` stays unchanged and does not list `DECISION.md`; the intent's record carries the path** — over renaming the file or changing the script: this ticket's criterion asks for the folder name and the commit only *(decided for you)*
- **The dossier template is not extended; the plan's Decisions section is the record of what the answers changed** — over a new dossier line: the dossier is the verifier's, which is TP-0049c's *(decided for you)*
- **`/tce:design_explore` takes a ticket ID or an intent path as the start of its argument** — over inferring the ID from the session: the folder name needs it *(decided for you)*
- **All six research sub-agents are covered by the plain-style rewrite** — over the five the intent's anchor list counts: its scope says "its sub-agents" *(decided for you)*
- **`/tce:quickfix` never stops for approval, whatever the profile's plan-stop line says** — over following the profile: that is the lane's existing rule *(decided for you)*
- **`/tce:intent --autonomous` keeps Grep and Glob only and keeps writing Small** — over giving it the locator: the quickfix lane stays cheap and its size is fixed by definition *(decided for you)*
- **The plan template drops Current State Analysis, Desired End State, What We're NOT Doing, Testing Strategy, Performance Considerations and Migration Notes; out-of-scope surprises become decision lines** — over keeping them optional: no consumer names them and they restate the intent or the research *(decided for you)*
- **The three stop criteria are verified by headless scratch runs that start with a seeded plan; a full run from research on and the interactive `/tce:intent` dialogue are deferred to real-project use** — over full scratch runs: a whole run outlives a shell call, and the repository's testing rule defers interactive runs *(decided for you)*
- **TP-0045h's ticket is set to Done in the last phase** — over leaving it to the closeout: the closeout transitions only the ticket it runs for *(decided for you)*
- **The practices reply is recorded at the run's closing, the only part of Steps 11 and 12 this ticket touches** — over leaving the closing steps alone: the human chose the end of the run *(decided for you)*

## Phase 1: The intent — one interview, checkable criteria, a decided size, design exploration

### Overview

`/tce:intent` becomes one interview; the intent records its size, how each
criterion is checked and the design-exploration outcome; the loop stops on a
pending exploration; `/tce:design_explore` names its folder with the ID and
commits it. The planner follows the record and keeps its existing question
for intents without one (the question moves into the brief in Phase 2).

### Changes Required:

#### 1. The intent document

**File**: `plugins/tce/references/intent-document-template.md`
**Changes**: Add the `design:` frontmatter line after `size:` (`:31-40`);
change the criteria line (`:67-69`) to carry its check; in the rules
(`:88-101`) say what a check is (a command, a script, the browser, reading the
diff or a file), how a human-only criterion is written, and that `## Notes`
holds the size's reason; update the header comment (`:1-20`).

```
size: Small | Medium | Large | Extra Large
design: <path to DECISION.md> | plan directly — <reason> | pending

- [ ] [specific, observable criterion] — check: [how the agent checks it]
- [ ] [criterion only a human can judge] — check: human — [what to look at]
```

#### 2. The intent command

**File**: `plugins/tce/commands/intent.md`
**Changes**:
- Replace "Size assessment & track selection", "Compressed discussion" and
  "Full discussion" (`:206-367`) with one section, "The interview": rounds in
  the existing "Round shape" (`:231-248`), asking about scope and outcome
  until the agent could write the intent; a criterion is asked about only
  when the agent doubts it captures the human's intention. No gate on the
  human confirming criteria.
- "Criteria" paragraph: the agent writes them, each with its check; a
  human-only criterion is first reworded into something observable, otherwise
  written with `check: human` so the summary lists it as an exception.
- "Size" paragraph: decided from the signals in the Decisions above, written
  to `size:` with its reason in `## Notes`, never asked. When the agent judges
  Extra Large, one scope question in the interview: whether to split, and
  along which cut.
- After "Sufficiency test" (`:187-204`): replace the agent ban with "Reading
  code": the command may read code around the anchors and dispatch one
  `tce:codebase-locator`, for scope and size only; analyzers, web research and
  a research document stay with the research step. The three criteria of the
  test are not changed (two-copies rule).
- New step "Design exploration" after the sufficiency test: the UX test in
  the planner's wording (`planner.md:110-113`), asked only when it triggers;
  the record's three values; on `pending` the intent is written and committed
  and the human is told to run `/tce:design_explore <ID>`; when the
  exploration finishes in the same session, or on a later `/tce:intent <ID>`
  → update, the command finds the committed
  `thoughts/shared/mockups/*-<ID>-*/DECISION.md`, writes its path into
  `design:` and commits.
- Autonomous mode (`:461-514`): apply the UX test; when it triggers return
  `insufficient: design — non-trivial UX change, agree an intent with
  /tce:intent` and write nothing; otherwise write `design: plan directly —
  quickfix (autonomous)`. Criteria carry their check. Grep/Glob only and
  `size: Small` stay.
- Rewrite "Important Guidelines" (`:432-459`) and the bold `CRITICAL` at `:92`
  as plain rules with their reasons; update the frontmatter description.

#### 3. Design exploration

**File**: `plugins/tce/commands/design_explore.md`
**Changes**: `argument-hint` becomes `"[ticket-id | intent path] [UI challenge
to explore]"`; when the argument starts with a ticket reference (per
`tickets.md`) or an intent path, resolve `<ID>` (the canonical ID, or the
intent's slug) and read the intent for the agreed scope. Folder name at
`:158-159`, `:247` and `:296`; `DECISION.md`'s `ticket:` line (`:303`) takes
the ID or slug. Phase 5 (`:290-348`) ends by committing the whole folder with
the `/tce:commit` command (docs-only) and keeps suggesting `/tce:intent <ID>`.
Rewrite `## CRITICAL RULES` (`:20`) and the bold `IMPORTANT` / `CRITICAL`
lines (`:198`, `:214`) as plain rules with reasons.

```
thoughts/shared/mockups/<YYYY-MM-DD>-<ID>-<slug>/     (with an ID)
thoughts/shared/mockups/<YYYY-MM-DD>-<slug>/          (topic only, as today)
```

#### 4. The loop and the planner follow the record

**File**: `plugins/tce/references/work-loop.md`
**Changes**: Step 3 point 4 (`:174-176`) becomes: grep the intent's `design:`
line; `pending` → stop before any dispatch with "Design exploration is pending
for <ID> — run `/tce:design_explore <ID>` (ticketless: the intent path), then
`/tce:intent <ID>` to record the decision, then `<command> <argument>`
again."; any other value or no line → continue.

**File**: `plugins/tce/references/work-dispatch.md`
**Changes**: Signals (`:28-44`): add "In the intent, `grep -n` for its
`design:` line".

**File**: `plugins/tce/agents/planner.md`
**Changes**: The design exploration check (`:110-120`) reads the intent's
`design:` line first: a path → read that `DECISION.md`, the plan follows it;
`plan directly` → no question; no line → today's content grep and question.

#### 5. The intent summary

**File**: `plugins/tce/references/work-brief.md`, `plugins/tce/agents/presenter.md`
**Changes**: For `kind: intent`, a third fixed line after the path, never
cut; the exceptions definition (`work-brief.md:138-141`) gains "a criterion
only a human can check" for intents; the presenter's process step 4 names it.

```
Size: [size] — [reason, one line]
```

#### 6. Mentions and rules

**File**: `plugins/tce/commands/quickfix.md`, `plugins/tce/README.md`
**Changes**: `quickfix.md` Rule 1 (`:97-98`) and README `:238`, `:248`,
`:285-287`: design exploration is decided in the intent; a quickfix that is a
non-trivial UX change is refused by the intent step. README's `/tce:intent`
description: interview, checks, decided size.

**File**: `.claude/rules/tce/step-loop.md`, `.claude/rules/tce/overview.md`
**Changes**: The intent-span paragraph (`step-loop.md:96-103`): one interview,
the `design:` line, the size line. `overview.md` classification: name the
`design_explore` → `/tce:commit` edge (an unflagged target; `design_explore`
keeps its flag).

### Success Criteria:

#### Automated Verification:

No unit test applies: the repository has no runner for prompt files (profile:
Typecheck none, Lint none). The phase's tests are the validate commands and
the greps below, run from the repository root.

- [x] `claude plugin validate .` passes
- [x] `claude plugin validate ./plugins/tce`, `./plugins/tmt`, `./plugins/tle` and `./plugins/tsf` pass
- [x] `grep -n '^design:' plugins/tce/references/intent-document-template.md` prints at least one line
- [x] `grep -c 'check:' plugins/tce/references/intent-document-template.md` prints 2 or more
- [x] `grep -n 'check: human' plugins/tce/commands/intent.md plugins/tce/references/intent-document-template.md` prints a line for each file (how a human-only criterion is written)
- [x] `grep -nE 'Compressed discussion|Full discussion|Do not proceed until|override the size' plugins/tce/commands/intent.md` prints nothing
- [x] `grep -n 'tce:codebase-locator' plugins/tce/commands/intent.md` prints at least one line
- [x] `grep -nE '^## (CRITICAL|What NOT to Do|REMEMBER|Important Guidelines)' plugins/tce/commands/intent.md plugins/tce/commands/design_explore.md` prints nothing
- [x] `grep -n 'mockups/<YYYY-MM-DD>-<ID>-<slug>' plugins/tce/commands/design_explore.md` and `grep -n '/tce:commit' plugins/tce/commands/design_explore.md` each print at least one line
- [x] `grep -n 'design:' plugins/tce/references/work-loop.md plugins/tce/references/work-dispatch.md plugins/tce/agents/planner.md` prints a line for each file
- [x] `grep -n 'insufficient: design' plugins/tce/commands/intent.md` prints at least one line
- [x] `git diff --stat c9949b4 -- plugins/tce/scripts plugins/tce/commands/list.md plugins/tce/templates/tce/tickets.md plugins/tce/.claude-plugin .claude-plugin` prints nothing
- [x] `wc -m .claude/rules/tce/step-loop.md .claude/rules/tce/overview.md` shows both below 40000

#### Manual Verification:

Observed by the verifier; none of these needs a human.

- [x] Reading `intent.md`: one interview about what the input means, a criterion asked about only on doubt, no phase that gates on the human confirming criteria, the size signals stated, code reading and one locator allowed, and what stays with research named — verified by agent, see ## Verification
- [x] Reading `intent.md` and `intent-document-template.md` together: the template's criteria carry how each is checked, and `intent.md` says how a human-only criterion is handled — reworded into something observable where possible, otherwise written with `check: human` so the intent summary lists it as an exception — verified by agent, see ## Verification
- [x] Reading `intent.md` "Sufficiency test" against `templates/tce/tickets.md` "What tce needs from a ticket": the three criteria and their examples still agree — verified by agent, see ## Verification
- [x] Reading the phase commit's diff against `step-loop.md` and `overview.md`: every rule whose span the phase changed is updated in that commit — verified by agent, see ## Verification
- [x] In a scratch project (see Testing Strategy), the first turn of a headless `/tce:intent` run on a one-line description contains no question about the size — verified by agent, see ## Verification

### Implementation log

- **Status**: ✅ Complete
- **Base commit**: `50948e7d17dbf63b6a88f265c6cc87ceb14a5059`
- **Commit**: `9a8a6fd` feat(TP-0049b): make the intent one interview with a decided size
- **Did**: `intent.md` as one interview (checks per criterion, decided size, Reading code, Design exploration, autonomous `insufficient: design`); template `design:` + `check:`; `design_explore.md` ID argument, folder name, commit; loop Step 3, dispatch signals, planner, the summary's `Size:` line; quickfix rule 1, README, two rules files. No tests added (no runner for prompt files).
- **Issues**: Step 6's design-stop message also changed ("ticketless: the intent's path"), since `/tce:design_explore` now takes one → kept to that one phrase; the plan lists Step 3 only.
- **Verification**: ✅ validate (marketplace + 4 plugins), ✅ 11 greps, ✅ untouched-contracts diff, ✅ rules files below 40000
- **Fix rounds**: 0/3

---

## Phase 2: Planning — a planner that decides, questions in the brief, one stop

### Overview

The planner writes a draft plan and decides what it can; what is left is a
section of the plan that the brief shows. The run stops once: for the answers
when there are questions, otherwise for approval (the switch that removes the
approval stop under Compact comes in Phase 3). The plan template loses its
mandatory code, and the practice candidates move to the end of the run.

### Changes Required:

#### 1. The plan template

**File**: `plugins/tce/references/plan-document-template.md`
**Changes**: The template block (`:28-135`) keeps the title, `## Overview`,
`## Implementation Approach`, `## Decisions`, the phase headings,
`### Success Criteria:` with its two headings, the conditional UI/UX section
and a short `## References`; it gains the questions section and drops the
sections listed in the Decisions above. Per phase, `### Changes Required:`
becomes three labelled parts and carries no mandatory code block or line
number; a snippet stays only where the exact shape is the decision. Success
criteria guidelines (`:137-173`): the second kind is what the verifier
observes by running something, and the planner adds no human check the
intent does not have; the heading text stays. "Structuring patterns"
(`:209-235`) becomes: one phase by default, another only at a real
dependency boundary (a same-commit span, a migration, a change that cannot
be verified before an earlier one lands). The fix-round lines (`:185-207`)
are not touched. Update the header comment. (The skeleton below is indented
so this plan's own headings stay unambiguous.)

```
    ## Questions for you          (only while questions are open)

    1. Question: [the decision, ending in "?"]
       Header: [max 12 characters]
       Options:
       - [label] (Recommended) — [why]
       - [label] — [what it means]
       If not recommended: [what changes in the plan]

    ## Phase 1: [Descriptive Name]

    ### Changes Required:

    - **Changes**: [classes, functions and other artifacts, by symbol and file]
    - **Refactored on the way**: [what, or "nothing"]
    - **Precedent**: [built the way X and Y are built]
```

#### 2. The planner

**File**: `plugins/tce/agents/planner.md`
**Changes**: Rewritten in plain style, without the three envelope sections
(`:21-29`, `:270-286`): the role with its reason, scope instead of
prohibitions, filled-in returns kept.
- Modes (`:31-57`, `:81-185`): `write` writes and commits the draft; `answer`
  (new; fields `plan:`, `answers:` by `Header:` label or `answers:
  recommended`, optionally `push-back:`) folds the answers in as `*(yours)*`
  decisions, removes the questions section and returns only the block;
  `revise` and `challenge-fix` as today, `revise` also accepting `answers:`.
- When a question is warranted: readings lead to materially different work,
  the choice is costly to reverse, or only the human has the input. Everything
  else is decided and recorded as `*(decided for you)*`. Lines `:24`, `:98-100`
  and `:286` go.
- Questions are written into the plan's questions section in
  `work-brief.md`'s layout, recommended option first.
- The design check: record first (Phase 1); without a record the question
  goes into the questions section, and the return's summary says so.
- The practices item (`:102-109`, `:129-131`) is removed.
- The re-read ban (`:69-77`) becomes: the research is the starting context;
  read code where the plan needs it. The chain-order re-read of the documents
  stays word for word in substance.
- `:153-156` follows the new template: symbols and files, the refactoring,
  the precedent; one phase by default; no human check the intent lacks.
- Return (`:187-268`): `step: plan` in every mode; the summary's first line
  stays as it is and the second names the open questions; a question that an
  answer or push-back opens is still `needs decision` in the question layout.
  Update the frontmatter description.

```
summary: Phases: 1 · Commit: 9b41c07
  Questions: 1 (date format); 3 decided for you.
```

#### 3. The loop

**File**: `plugins/tce/references/work-loop.md`
**Changes**: Step 6 (`:208-253`) becomes:
1. Read `work-brief.md`.
2. Dispatch the planner with `mode: write`; artifact check.
3. Challenge, as today.
4. Present and check the brief, as today.
5. The plan stop. `grep -n '^## Questions for you' <plan>`. Found → close the
   message with "Reply with the numbers and letters, or in your own words.
   **approve** takes every recommended option; **stop** keeps the draft
   committed — come back with `<command> <argument>`." and end the turn. Not
   found → today's "Approve the plan?" lines and end the turn.
6. The reply. **stop** (or the design question answered with stop, with
   today's `/tce:design_explore` message) → stop. Answers or **approve**
   without other text → with open questions resume the planner with
   `mode: answer`, run the artifact check, grep again (a section still there
   is `needs decision`), challenge as in point 3, then Step 7 — no presenter.
   A reply that also pushes back in free text → `mode: revise` with the
   push-back and any answers, challenge, present with `kind: delta`, print,
   ask again.

Row 8 still starts at point 4. "Asking in prose" (`:31-46`) loses the
planner's `Understood:` / `Approach:` context line; invariants 3 and 4
(`:61-69`) name the brief's questions and the closing as the place standing
rules are written. "Standing rules" (`:255-278`) moves below Step 12 and
says: when the dossier summary carried a practices block and the human
replies with numbers — with Step 12's answer or in a later message — write
the accepted and the not-accepted lines exactly as today and commit once; no
reply writes nothing. The "always" offer keeps its text with "the plan stop"
in place of "the approval, a question round". Step 11 point 4 passes
`research:` to the presenter. Update the header comment.

**File**: `plugins/tce/references/work-dispatch.md`
**Changes**: Signals: add the questions grep. Rows 8 and 9 keep their
conditions; their next-step cells become "presentation, then the plan stop"
and "plan". Payloads (`:93-113`): planner `write` (no `answers:`), `answer`,
`revise` (optional `answers:`), `challenge-fix`; presenter gets `research:`
on `dossier` too. Bounds (`:134`): the challenger rounds also run after
`answer`. Resume (`:149-152`): the field list. Update the header comment.

**File**: `plugins/tce/references/agent-returns.md`
**Changes**: `needs decision` (`:30-32`, `:38-40`): a planner question that
an answer or a push-back opened. Step values (`:59-62`) without
`plan-questions`. Bodies (`:77-80`): the planner writes change lines on
`revise` and a question on `needs decision`, otherwise nothing.

```
step: one of research | plan | challenge | brief-check | present | implement | fix | verify | dossier
```

#### 4. The brief contract, the presenter and the challenger

**File**: `plugins/tce/references/work-brief.md`
**Changes**: "Questions" (`:42-88`) describes the plan's questions section;
the `Understood:` / `Approach:` preface, the `0 questions` line and the
practices item leave it. "What a decision is" (`:90-101`) states when the
planner asks. "The presentation" (`:103-191`): a **questions** block, placed
after the path when the `shows` line does not name it, each question with its
context, lettered options (recommended first) and what changes otherwise; a
**practices** block that closes a dossier summary when the research lists
candidates not yet recorded; the brief's takeaway line. "Budget and
overflow" (`:202-203`): questions and the practices block are never cut.
The delta section stays. Update the header comment.

```
brief:    PLAN:     [q] questions · [m] decided for you · [e] exceptions · [k] risks
```

**File**: `plugins/tce/agents/presenter.md`
**Changes**: Plain style, envelope sections removed (`:21-29`, `:128-144`);
`research:` also on `dossier` (`:45`); the questions and practices blocks;
the filled-in Compact brief (`:92-118`) with one question; the summary names
`Questions: <q>` or `Practices: <n>`. Update the description.

**File**: `plugins/tce/agents/plan-challenger.md`
**Changes**: Plain style, envelope sections removed (`:38`, `:152-167`); both
checklists stay at five items. `mode: plan` item 1 (`:49-51`): a criterion is
verifiable by a command or is an observation the verifier makes by running
something, and a human-only check is one the intent carries. `mode: brief`
item 1 (`:66-69`): every `*(decided for you)*` line and every open question
of the plan appears; item 5: the never-cut lines include the questions.

#### 5. The lanes and the docs

**File**: `plugins/tce/commands/plan.md`, `implement.md`, `quickfix.md`, `work.md`
**Changes**:
- `plan.md` (`:2`, `:9-15`, `:39-44`): start rows "9 (plan) and 8
  (presentation, then the plan stop)"; after the answers are folded in, or on
  approve, print the plan's path and the next command.
- `implement.md` (`:33-34`, `:41-43`): row 8 without a questions section is
  treated as approved and goes straight to Step 7; with one, Step 6 from
  point 4 runs first.
- `quickfix.md` (`:2`, `:70-73`, `:78-81`, `:104-106`): Step 6 without the
  approval stop — the brief is printed and the run stops there only for
  questions; the not-small stop keys on the planner's return naming the
  design question, or on more than two phases, checked after the draft is
  written.
- `work.md` (`:2`, `:39-40`): "planning with its one stop".

**File**: `plugins/tce/README.md`, `plugins/tce/templates/tce/profile.md`,
`plugins/tce/references/research-document-template.md`, `plugins/tce/agents/researcher.md`
**Changes**: README `:237-238`, `:272-281`, `:288-300` (the planning
paragraph) and `:462-470` (standing rules are offered at the end of the
run). The profile template's `## Declined standing rules` intro (`:173-178`):
"when you answer the practices list at the end of a run". In the research
template and `researcher.md`, only where a sentence says the planner asks the
candidates. `commands/refresh.md` Phase 4 and `init.md`'s 1.8.0 bullet write
"exactly as the step loop does" and need no edit.

**File**: `.claude/rules/tce/step-loop.md`, `.claude/rules/tce/project-config.md`
**Changes**: `step-loop.md`: the orchestrators paragraph and the "Prose
questions" bullet (`:141-150`), the three span descriptions, and the re-read
rule's sentence about source files (`:248-251`), which now names
`implementer.md` only. `project-config.md`: the standing-rules paragraph and
its span list (the presenter shows the candidates at the end of the run).

### Success Criteria:

#### Automated Verification:

The phase's test is the `stage.sh` fixture comparison; the rest are the
validate commands and greps, run from the repository root.

- [x] `claude plugin validate .` passes
- [x] `claude plugin validate ./plugins/tce`, `./plugins/tmt`, `./plugins/tle` and `./plugins/tsf` pass
- [x] Test: with two scratch projects `/tmp/tp0049b-stage/old` and `/tmp/tp0049b-stage/new`, each holding `thoughts/shared/plans/2026-01-01-FAKE-0001-fixture.md` with two phases and no log — one written to the old template (code blocks, Testing Strategy), one to the new (a questions section, no code) — `diff <(cd /tmp/tp0049b-stage/old && CLAUDE_PROJECT_DIR=$PWD /Users/toby/code/work/toby-plugins/plugins/tce/scripts/stage.sh FAKE-0001) <(cd /tmp/tp0049b-stage/new && CLAUDE_PROJECT_DIR=$PWD /Users/toby/code/work/toby-plugins/plugins/tce/scripts/stage.sh FAKE-0001)` prints nothing, and each record shows `progress: ?/2` and `source:   unknown`
- [x] `git diff --stat c9949b4 -- plugins/tce/scripts plugins/tce/commands/list.md plugins/tce/agents/implementer.md plugins/tce/agents/verifier.md plugins/tce/agents/plan-compliance-checker.md plugins/tce/references/dossier-template.md plugins/tce/.claude-plugin .claude-plugin` prints nothing
- [x] `grep -rn 'plan-questions\|mode: questions' plugins/tce .claude/rules` prints nothing
- [x] `grep -nE '^## (CRITICAL|What NOT to Do|REMEMBER)' plugins/tce/agents/planner.md plugins/tce/agents/presenter.md plugins/tce/agents/plan-challenger.md plugins/tce/references/*.md plugins/tce/commands/plan.md plugins/tce/commands/implement.md plugins/tce/commands/quickfix.md plugins/tce/commands/work.md` prints nothing
- [x] `grep -n -i 'in doubt\|line numbers and code changes\|do not re-read source' plugins/tce/agents/planner.md` prints nothing
- [x] `grep -n 'Specific code to add/modify\|Current State Analysis\|Testing Strategy\|requires human testing' plugins/tce/references/plan-document-template.md` prints nothing
- [x] `grep -n 'Refactored on the way\|Precedent' plugins/tce/references/plan-document-template.md` prints at least two lines
- [x] `grep -n 'Questions for you' plugins/tce/references/plan-document-template.md plugins/tce/references/work-loop.md plugins/tce/references/work-dispatch.md plugins/tce/references/work-brief.md plugins/tce/agents/planner.md plugins/tce/commands/implement.md` prints a line for each file
- [x] `grep -n 'mode: answer' plugins/tce/agents/planner.md plugins/tce/references/work-loop.md plugins/tce/references/work-dispatch.md` prints a line for each file
- [x] `grep -n 'Practices' plugins/tce/agents/planner.md` prints nothing, and `grep -n -i 'practices' plugins/tce/references/work-brief.md plugins/tce/agents/presenter.md` prints a line for each file
- [x] `wc -m .claude/rules/tce/step-loop.md .claude/rules/tce/project-config.md` shows both below 40000

#### Manual Verification:

Observed by the verifier; none of these needs a human.

- [x] Reading `planner.md`: it states when a question is warranted and no longer says to ask whenever in doubt; it requires neither code blocks nor line numbers — verified by agent, see ## Verification
- [x] Reading `plan-document-template.md`: each phase names what changes, what is refactored on the way and the precedent; the second kind of criterion is what the verifier observes — verified by agent, see ## Verification
- [x] Reading the phase commit's diff against `step-loop.md` and `project-config.md`: every rule whose span the phase changed is updated in that commit — verified by agent, see ## Verification
- [x] Scratch run B (Testing Strategy): a seeded plan with one open question — the run ends its turn after one brief that contains the question; resumed with the answer, the planner runs in `mode: answer` and no presenter is dispatched again — verified by agent, see ## Verification
- [x] Scratch run C (Testing Strategy): no `## Presentation` section and a seeded plan without questions — the run ends its turn on "Approve the plan?" and dispatches no implementer — verified by agent, see ## Verification

### Implementation log

- **Status**: ✅ Complete
- **Commit**: `f7e74f4` feat(TP-0049b): let the planner decide and stop once at the plan
- **Did**: Plan template (questions section, three-part changes, observed verification, one phase by default); `planner.md` in plain style with `write`/`answer`/`revise`/`challenge-fix`; loop Step 6 as one plan stop, "Standing rules" after Step 12; dispatch signals, rows, payloads; `agent-returns.md` without `plan-questions`; brief's questions and practices blocks, `PLAN:` line; `presenter.md` and `plan-challenger.md` in plain style; four lanes, README, profile template, `researcher.md`, two rules files. Test: the `stage.sh` fixture comparison (no runner for prompt files).
- **Issues**: The brief leads each question with its `Header:` label → the orchestrator files answers without reading the plan. A practices reply of **none** declines all (the plan names numbers and no reply only). After a design-exploration stop on an intent without a record, the re-run's brief still shows the draft's design question → `mode: answer` follows a `DECISION.md` that exists by then. The planner's and challenger's descriptions now name `/tce:implement`.
- **Verification**: ✅ validate (marketplace + 4 plugins), ✅ `stage.sh` fixture diff (`?/2`, `unknown` on both), ✅ untouched-contracts diff, ✅ 9 greps, ✅ rules files below 40000
- **Fix rounds**: 0/3

---

## Phase 3: The plan-stop switch and the presets

### Overview

The profile's `## Presentation` section gains the sub-field that decides
whether a run stops at a plan without questions, and the presets get their
new plan line and sample. The loop reads the sub-field; this repository's
profile is brought to the new Compact bullet.

### Changes Required:

#### 1. The profile template

**File**: `plugins/tce/templates/tce/profile.md`
**Changes**: In the `## Presentation` block (`:139-169`): the intro names the
step loop as the reader of the plan-stop line; each preset gets the
sub-field after its Questions line and the new plan line and sample; the
Custom bullet's sub-field list names it.

```
Full:
  - **Plan stop:** always
  - **Plan shows:** path, understanding and approach, questions, decisions made for you, phases, risk, exceptions, sample
  - **Sample:** up to three statements a careful reviewer would most likely push back on, or none
Compact:
  - **Plan stop:** questions only
  - **Plan shows:** path, questions, decisions made for you, phases, exceptions, sample
  - **Sample:** up to three statements a careful reviewer would most likely push back on, or none
```

#### 2. The brief contract and the presenter

**File**: `plugins/tce/references/work-brief.md`, `plugins/tce/agents/presenter.md`
**Changes**: "Full's values" (`work-brief.md:250-262`) mirrors the new Full
bullet. The sample block (`:142-145`): up to three statements, and the single
line `Likely push-backs: none.` when there are none; the Full skeleton
(`:161-186`) follows. `presenter.md`: the description and intro (`:3`,
`:14-15`), process step 4 (`:74-79`) and the filled-in brief say "up to
three, or none".

#### 3. The loop reads the switch

**File**: `plugins/tce/references/work-loop.md`, `plugins/tce/references/work-dispatch.md`
**Changes**: Step 6 point 5: without a questions section, read the profile's
plan-stop line — `questions only` → print nothing more and continue with
Step 7 in the same turn; `always`, no line or no section → the approval
question. Point 6: under `questions only` a reply's free text is passed to
`mode: answer` as `push-back:` and the build starts; under `always` it is a
push-back with a delta. `work-dispatch.md` Signals: the profile's plan-stop
line, `always` when the section or the line is missing. `/tce:quickfix`'s
lane is unchanged: it never stops for approval.

#### 4. The section's lifecycle

**File**: `plugins/tce/commands/init.md`
**Changes**: The verbatim presentation dialog (`:406-426`): "up to three
statements" in the intro; the Compact and Full option lines as below. Guided
(`:428-443`): question 3 says "up to three"; the fill rule adds "Plan stop
stays Compact's line unless the user says otherwise". Phase 4 fill
(`:515-517`) needs no new wording beyond the sub-field's name. Idempotency
(`:738-818`): one new bullet, keyed on the missing sub-field. The
AskUserQuestion guidelines block is not touched.

```
1. **Compact (Recommended)** — only what needs you, in about 20 lines: the path,
   the plan's questions and phases, the decisions made for you, the exceptions
   and up to three likely push-backs. A run stops at the plan only when the
   plan has questions for you.
2. **Full** — the sections tce has always shown (phases, risk, what was built),
   plus exceptions and likely push-backs, in about 60 lines. A run always
   stops at the plan for your approval.

  - A `## Presentation` section without a **Plan stop** sub-field (added
    after tce 1.8.0) needs the line added after its Questions line:
    `always` under Full, `questions only` under Compact; under Custom, ask
    in prose which of the two. For Full and Compact, also offer to bring
    `Plan shows` and `Sample` to the template's current values. The user
    may decline; a section without the line behaves exactly like `always`.
```

**File**: `plugins/tce/commands/refresh.md`, `plugins/tce/README.md`
**Changes**: `refresh.md` (`:32-37`): `## Presentation` is preserved with
every sub-field, **Plan stop** included. README `:454-461`: the presets name
the plan stop, the line budget, the shown items, "up to three likely
push-backs or none" and the formatting; `:272-281` and `:288-300`: under
Compact a plan without questions does not stop.

**File**: `.claude/rules/tce/project-config.md`
**Changes**: "Agreed profile sections": the sub-field list gains Plan stop;
the readers gain the step loop (the plan-stop line).

#### 5. This repository's profile

**File**: `.claude/tce/profile.md`
**Changes**: `## Presentation` (`:133-149`) becomes the template's new intro
and Compact bullet: the plan-stop line `questions only`, the new plan line
and the new sample. The version marker and every other section stay.

### Success Criteria:

#### Automated Verification:

No unit test applies (no runner for prompt files); the phase's tests are the
validate commands and the greps, run from the repository root.

- [x] `claude plugin validate .` passes
- [x] `claude plugin validate ./plugins/tce`, `./plugins/tmt`, `./plugins/tle` and `./plugins/tsf` pass
- [x] `grep -c 'Plan stop' plugins/tce/templates/tce/profile.md plugins/tce/commands/init.md plugins/tce/commands/refresh.md plugins/tce/README.md plugins/tce/references/work-brief.md` prints a count of 1 or more for each of the five files
- [x] `grep -n 'Plan stop' plugins/tce/references/work-loop.md plugins/tce/references/work-dispatch.md .claude/rules/tce/project-config.md .claude/tce/profile.md` prints a line for each file
- [x] `grep -n 'Plan shows:\*\* path, questions, decisions made for you, phases, exceptions, sample' plugins/tce/templates/tce/profile.md .claude/tce/profile.md` prints a line for each file
- [x] `grep -rn 'three likely push-backs\|three statements' plugins/tce .claude/tce/profile.md | grep -v 'up to three'` prints nothing
- [x] `diff <(sed -n '/^# Full.s values/,$p' plugins/tce/references/work-brief.md | grep '^- \*\*') <(sed -n '/^- \*\*Full\*\*/,/^- \*\*Compact\*\*/p' plugins/tce/templates/tce/profile.md | grep '^  - \*\*' | sed 's/^  //')` prints nothing
- [x] `head -1 .claude/tce/profile.md` still prints the 1.8.0 version marker, and `git diff --stat c9949b4 -- plugins/tce/.claude-plugin .claude-plugin plugins/tce/scripts plugins/tce/commands/list.md` prints nothing
- [x] `wc -m .claude/rules/tce/project-config.md` shows it below 40000

#### Manual Verification:

Observed by the verifier; none of these needs a human.

- [x] The AskUserQuestion guidelines block in `init.md` and `refresh.md` is byte-identical to commit `c9949b4`'s (extract heading through last bullet from both versions and diff) — verified by agent, see ## Verification
- [x] Reading the phase commit's diff against `project-config.md` and `tce-tmt.md`: the template, init's dialog, fill and Idempotency list, refresh, the README, `work-brief.md`'s Full values and `presenter.md` changed in that one commit — verified by agent, see ## Verification
- [x] Scratch run A (Testing Strategy): Compact with `questions only` and a seeded plan without questions — the run dispatches the presenter and then the implementer in the same turn, with no approval question — verified by agent, see ## Verification
- [x] Scratch run C repeated with a Full section in the profile: the run ends its turn on "Approve the plan?" — verified by agent, see ## Verification

### Implementation log

- **Status**: ✅ Complete
- **Commit**: `7994c4c` feat(TP-0049b): add the plan-stop switch and the new presets
- **Did**: `Plan stop` sub-field, new plan lines and "up to three, or none" sample in the profile template; `work-brief.md` (sample block, Full skeleton in Full's order, Full's values) and `presenter.md` (Compact example with phases and two push-backs); loop Step 6 points 5 and 6 read the switch; dispatch signal; init dialog, Guided, fill and Idempotency bullet; refresh, README, `project-config.md`; this repository's profile. No tests added (no runner for prompt files).
- **Issues**: Three files beyond the plan's list, so the commit stays consistent → `plan.md`'s lane (prints the next command right after the brief under `questions only`), `work.md`'s intro, `step-loop.md`'s one-stop paragraph. Full's line puts `questions` after understanding and approach → the Full skeleton and the presenter's placement rule follow the list's order.
- **Verification**: ✅ validate (marketplace + 4 plugins), ✅ 5 greps, ✅ Full's-values diff, ✅ version marker and untouched-contracts diff, ✅ `project-config.md` below 40000
- **Fix rounds**: 0/3

---

## Phase 4: Research agents in plain style, and the closing items

### Overview

The researcher and its six sub-agents lose their prohibition lists, the rule
sentence that compares the compliance checker with them is corrected,
TP-0045h is closed, and the eval re-run is handed over.

### Changes Required:

#### 1. The researcher and its sub-agents

**File**: `plugins/tce/agents/researcher.md`, `codebase-locator.md`,
`codebase-analyzer.md`, `codebase-pattern-finder.md`, `thoughts-locator.md`,
`thoughts-analyzer.md`, `web-search-researcher.md`
**Changes**: Remove the `CRITICAL`, `What NOT to Do` and `REMEMBER` sections
(lines in research section 11) and the `DO NOT` / `Don't` lists. Each agent
states its job with the reason and the scope instead — the codebase agents
describe what exists because judging it is the caller's job; the researcher
writes the document and asks nothing because the planner decides — and keeps
its payload, process, output format and filled-in example unchanged.
`thoughts-locator.md`'s and `thoughts-analyzer.md`'s `Remember:` lines and
`web-search-researcher.md`'s "Excluded Sources (Never Use These)" heading
(`:65`) are reworded with their reason. Frontmatter is not changed.
Precedent: `presenter.md:8-15` and `work-brief.md:29-40`.

#### 2. The rule that names the envelope

**File**: `.claude/rules/tce/step-loop.md`
**Changes**: The gate paragraph (`:27-30`): the compliance checker keeps the
three-part envelope as its hard prompt constraint; the comparison "Like the
codebase agents" goes, because those agents no longer carry it.

#### 3. Closing items

**File**: `thoughts/shared/tickets/TP-0045h-design-exploration-in-intent.md`
**Changes**: The status line becomes `Done` and the updated line today's
date. Nothing else in the ticket is written.

### Success Criteria:

#### Automated Verification:

No unit test applies (no runner for prompt files); the phase's tests are the
validate commands, the greps and the eval suite's two model-free checks, run
from the repository root.

- [x] `claude plugin validate .` passes
- [x] `claude plugin validate ./plugins/tce`, `./plugins/tmt`, `./plugins/tle` and `./plugins/tsf` pass
- [x] `grep -lE '^## (CRITICAL|What NOT to Do|REMEMBER)' plugins/tce/agents/researcher.md plugins/tce/agents/codebase-locator.md plugins/tce/agents/codebase-analyzer.md plugins/tce/agents/codebase-pattern-finder.md plugins/tce/agents/thoughts-locator.md plugins/tce/agents/thoughts-analyzer.md plugins/tce/agents/web-search-researcher.md` prints nothing
- [x] `git diff --name-only c9949b4 -- plugins/tce | xargs grep -lE '^## (CRITICAL|What NOT to Do|REMEMBER)'` prints nothing
- [x] `grep -c 'DO NOT' plugins/tce/agents/researcher.md plugins/tce/agents/codebase-locator.md plugins/tce/agents/codebase-analyzer.md plugins/tce/agents/codebase-pattern-finder.md` prints 0 for each file
- [x] `git diff c9949b4 -- plugins/tce/agents | grep -E '^[+-](name|tools|disallowedTools|model):'` prints nothing (no agent's name, tools or model changed)
- [x] `grep -n '^\*\*Status:\*\* Done' thoughts/shared/tickets/TP-0045h-design-exploration-in-intent.md` prints one line
- [x] `bash evals/selftest.sh` and `evals/run.sh check` exit 0
- [x] `git diff --stat c9949b4 -- plugins/tce/.claude-plugin .claude-plugin plugins/tce/scripts plugins/tce/commands/list.md plugins/tce/agents/implementer.md plugins/tce/agents/verifier.md plugins/tce/agents/plan-compliance-checker.md plugins/tmt plugins/tle plugins/tsf evals` prints nothing

#### Manual Verification:

- [x] Observed by the verifier: a headless dispatch of `tce:codebase-locator` (Testing Strategy) on "where do the tce step agents live" returns its output format with file paths and no recommendation — verified by agent, see ## Verification
- [x] Observed by the verifier: reading the phase commit's diff against `step-loop.md` — the rule sentence changed in the same commit as the agents — verified by agent, see ## Verification
- [x] For the human (the intent's criterion, and the repository's rule that the scored run is the human's, outside the sandbox): run `cd /Users/toby/code/work/toby-plugins && evals/run.sh run after-TP-0049b`. Pass: `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md` holds a table between the `run:after-TP-0049b` markers beside the baseline, and a case that scores lower than the baseline has a line explaining it. The score gates nothing — confirmed by user 2026-11-23
- [ ] Deferred to real-project use: a `/tce:work` run from research on under Compact, and an interactive `/tce:intent` dialogue with the new interview — not run; deferred by the user 2026-11-23, who reports a bug if problems occur

### Implementation log

- **Status**: ✅ Complete
- **Commit**: `d1e1cf8` feat(TP-0049b): write the research agents in plain style
- **Did**: `researcher.md` and the three codebase agents lose the envelope for a "What the job covers" section (role, reason, scope; the defect and config-drift cases kept); `thoughts-locator.md`, `thoughts-analyzer.md` and `web-search-researcher.md` reworded with reasons; `step-loop.md`'s gate sentence; TP-0045h set to Done. No tests added (no runner for prompt files).
- **Issues**: Three sentences inside process sections changed too, so no `DO NOT` or bare prohibition is left → the analyzer's Step 3, the researcher's web-research and config-drift steps; payloads, output formats and examples are untouched.
- **Verification**: ✅ validate (marketplace + 4 plugins), ✅ 3 envelope and `DO NOT` greps, ✅ frontmatter diff, ✅ TP-0045h status, ✅ `evals/selftest.sh` and `evals/run.sh check`, ✅ untouched-contracts diff
- **Fix rounds**: 0/3

---

## Testing Strategy

### Unit Tests:

- None exist for prompt files. The one script-level test is the `stage.sh`
  fixture comparison in Phase 2; `bash evals/selftest.sh` and
  `evals/run.sh check` guard the eval suite in Phase 4.

### Integration Tests:

Scratch runs, started as the repository's standing rule says (with
`--plugin-dir` and `--setting-sources project`). Each uses a fresh project:

```
S=/tmp/tp0049b-scratch/<case> && rm -rf "$S" && mkdir -p "$S" && cd "$S"
bash /Users/toby/code/work/toby-plugins/evals/fixtures/scaffold.sh typo-fix
# seed thoughts/shared/intents|research|plans/2026-11-18-fix-greeting-typo.md, commit
CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1 BASH_DEFAULT_TIMEOUT_MS=600000 \
  claude -p "/tce:work thoughts/shared/intents/2026-11-18-fix-greeting-typo.md" \
  --plugin-dir /Users/toby/code/work/toby-plugins/plugins/tce \
  --setting-sources project --output-format stream-json --verbose --max-turns 40
```

- **Seed**: a ticketless intent (with `design: plan directly — not a UX
  change`), a short research document and a one-phase plan in the new
  template, all committed, so the run starts at position row 8.
- **Run A** (Phase 3): the profile gets a Compact `## Presentation` section
  with `questions only`; the plan has no questions. Pass: the stream shows a
  `tce:presenter` dispatch followed by a `tce:implementer` dispatch in the
  same turn and no "Approve the plan?".
- **Run B** (Phase 2): the plan has a questions section with one question.
  Pass: one `tce:presenter` dispatch, the turn ends with the question in the
  brief; `claude -p --resume <session id> "1. a)"` with the same flags shows a
  `tce:planner` dispatch with `mode: answer`, then the implementer, and no
  second `tce:presenter` dispatch.
- **Run C** (Phases 2 and 3): the scaffold's profile as it is (no section),
  then with a Full section. Pass: the turn ends on "Approve the plan?" and
  no implementer is dispatched.
- **Intent run** (Phase 1): `claude -p "/tce:intent Fix the typo in the
  greeting"` with the same flags. Pass: the first turn asks nothing about the
  size.
- **Locator run** (Phase 4): `claude -p "Use the tce:codebase-locator agent:
  where do the tce step agents live?"` with `--plugin-dir`, from the
  repository root.

The permission flag a nested headless run needs inside the sandbox is the
verifier's to settle (TP-0048 used `--settings <file>` with allow rules). If
the sandbox refuses a nested run, the item goes to the human with the
commands above and these pass conditions.

### Manual Testing Steps:

1. The eval re-run, by the human, outside the sandbox (Phase 4).
2. Real-project use of `/tce:work` under Compact and of `/tce:intent`
   (deferred, as the repository's testing rule says).

## Performance Considerations

None at runtime. The rules files loaded on demand are cut off at 40,000
characters; `step-loop.md` (18,708) and `project-config.md` (14,392) grow by
a few sentences and are checked with `wc -m` in the phases that touch them.

## Migration Notes

- Intents without a `design:` line keep working: the planner asks its design
  question in the brief. Intents with bare-checkbox criteria keep working:
  the verifier copies criteria as written.
- Plans written to the old template keep working: every heading a script or
  an agent reads is unchanged, and a plan without a questions section has no
  open questions.
- Profiles without the plan-stop line, or without the section, stop for
  approval as today. They get the line through `/tce:init`'s upgrade list
  once TP-0049c's release changes the version; this repository's profile gets
  it in Phase 3.
- The run that implements this plan reads the loop's reference files from the
  working tree. From Phase 2 on, its own closing steps follow the new text;
  every phase commit keeps the spans consistent, and the practices block is
  empty for this ticket because all nine candidates are already recorded.

## References

- Original ticket: `thoughts/shared/tickets/TP-0049b-tce-intent-and-planning.md`
- Intent: `thoughts/shared/intents/2026-11-13-TP-0049b-tce-intent-and-planning.md`
- Absorbed: `thoughts/shared/tickets/TP-0045h-design-exploration-in-intent.md` and `thoughts/shared/intents/2026-11-02-TP-0045h-design-exploration-in-intent.md`
- Related research: `thoughts/shared/research/2026-11-18-TP-0049b-tce-intent-and-planning.md`
- Source discussion: `thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md`
- Similar implementation: `thoughts/shared/plans/2026-11-07-TP-0048-show-the-human-only-what-needs-the-human.md` (the last change to the brief contract and the profile section's lifecycle)

## Verification

Baseline: `50948e7d17dbf63b6a88f265c6cc87ceb14a5059` (recorded) · suites: ✅ claude plugin validate (marketplace, tce, tmt, tle, tsf), ✅ evals/selftest.sh, ✅ evals/run.sh check

Criteria: ticket — none (no acceptance-criteria section); intent 1-18; plan Phase 1 19-36, Phase 2 37-54, Phase 3 55-67, Phase 4 68-80. The scratch runs were headless `claude -p` runs (Claude Code 2.1.327) with `--plugin-dir plugins/tce --setting-sources project`, in projects built by `evals/fixtures/scaffold.sh typo-fix` and seeded with a ticketless intent, research and a one-phase plan (position row 8); the init event of each run shows tce loaded from the working tree (`tce@inline`).

- 1. `intent.md` describes one interview; a criterion asked about only on doubt; no phase gating on confirmed criteria — met — `plugins/tce/commands/intent.md:276-314` ("no stage the human has to confirm"), `:353-358`
- 2. The template's criteria carry their check; `intent.md` says how a human-only criterion is handled — met — `plugins/tce/references/intent-document-template.md:73-74`, `:98-107`; `plugins/tce/commands/intent.md:359-365`
- 3. `/tce:intent` records the size without asking and states its signals — met — `plugins/tce/commands/intent.md:369-388`; ran `/tce:intent Fix the typo in the greeting` headless in a scratch project: the first turn asked three scope questions and none about the size
- 4. `intent.md` allows code reading and one locator dispatch, and names what stays with research — met — `plugins/tce/commands/intent.md:213-228`
- 5. The design outcome is recorded in the intent and followed by the planner; `/tce:design_explore` names its folder with the ID and commits `DECISION.md` — met — `plugins/tce/commands/intent.md:242-274`, `plugins/tce/agents/planner.md:118-139`, `plugins/tce/commands/design_explore.md:176`, `:367`
- 6. `planner.md` no longer says to ask whenever in doubt; it states when a question is warranted — met — `plugins/tce/agents/planner.md:90-108`; ran `grep -n -i 'in doubt'` on it: nothing
- 7. Under Compact a plan without questions reaches the first implementer dispatch with no turn ending at the plan (MANUAL) — met — ran scratch run A twice (Compact, `Plan stop: questions only`, plan without questions): `tce:presenter` → `tce:plan-challenger` `mode: brief` → `tce:implementer` in one turn, no approval question. Seen besides: in both runs the orchestrator had not printed the brief when it dispatched the implementer (the runs were ended at that dispatch)
- 8. A plan with a question stops once, the question is in the brief, no second brief after the answer (MANUAL) — met — ran scratch run B: the first turn ended after one brief with the question "README — Should the misspelled sample output in `README.md` be corrected too?" (options a/b) and the closing line; `claude -p --resume <session> "1. a)"` dispatched `tce:planner` with `mode: answer`, then `tce:plan-challenger` `mode: plan`, then `tce:implementer` — no presenter, no brief text; the plan's questions section was gone and the answer a `*(yours)*` line
- 9. Without a `## Presentation` section, and under Full, the run stops once for approval (MANUAL) — met — ran scratch run C without the section and again with a Full section: each turn ended on "Approve the plan? Reply **approve** …", no implementer dispatched
- 10. Template and `planner.md` require neither code blocks nor line numbers; a phase names changes, refactoring, precedent — met — `plugins/tce/references/plan-document-template.md:66-70`, `:113-117`; `plugins/tce/agents/planner.md:174-178`
- 11. `stage.sh` reports the same record for a new-template and an old-template plan; `stage.sh` and `list.md` unchanged — met — ran `stage.sh FAKE-0001` on both fixtures: identical records (`progress: ?/2`, `source:   unknown`), `diff` empty; `git diff --stat <baseline> -- plugins/tce/scripts plugins/tce/commands/list.md` prints nothing
- 12. The template's second kind of criterion is what the verifier observes — met — `plugins/tce/references/plan-document-template.md:147-158`
- 13. Compact's plan line shows phases, questions, decisions made for the human, exceptions, sample; the sample is "up to three, or none" — met — `plugins/tce/templates/tce/profile.md:168`, `:170`; `plugins/tce/references/work-brief.md:156-162`; the briefs of runs A to C carried two push-backs each
- 14. The plan-stop sub-field is in the profile template, init's fill and Idempotency list, refresh and the README — met — `plugins/tce/templates/tce/profile.md:156`, `:165`; `plugins/tce/commands/init.md:520`, `:820`; `plugins/tce/commands/refresh.md:38`; `plugins/tce/README.md:482`
- 15. The touched files, the researcher and its sub-agents carry no `## CRITICAL`, `## What NOT to Do` or `## REMEMBER` section — met — ran the grep over the 30 files changed since the baseline: nothing
- 16. Every rule whose span the ticket changes is updated in the same commit — met — `git show --stat` per phase commit: `9a8a6fd` carries `step-loop.md` and `overview.md`, `f7e74f4` `step-loop.md` and `project-config.md`, `7994c4c` `project-config.md` and `step-loop.md`, `d1e1cf8` `step-loop.md`, each with the files of the span it changed; the AskUserQuestion block's eight copies hash identically
- 17. The eval suite has been re-run and recorded beside the baseline (MANUAL) — for you to check — `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md` has no `run:after-TP-0049b` section yet
- 18. Both validate commands pass and no version changed — met — ran both: "Validation passed", exit 0; `git diff <baseline>` on the two manifests is empty (`1.8.0` in both)
- 19. `claude plugin validate .` passes — met — ran it: exit 0
- 20. validate for tce, tmt, tle, tsf passes — met — ran all four: exit 0
- 21. `grep -n '^design:'` on the intent template — met — ran it: `:40`
- 22. `grep -c 'check:'` on the intent template is 2 or more — met — ran it: `5`
- 23. `grep -n 'check: human'` prints a line per file — met — ran it: `intent.md:363`, `:440`; `intent-document-template.md:74`, `:106`
- 24. No `Compressed discussion`, `Full discussion`, `Do not proceed until`, `override the size` in `intent.md` — met — ran the grep: nothing
- 25. `tce:codebase-locator` in `intent.md` — met — ran it: `:217`, `:218`
- 26. No envelope or `Important Guidelines` heading in `intent.md` and `design_explore.md` — met — ran the grep: nothing
- 27. The folder pattern and `/tce:commit` in `design_explore.md` — met — ran both greps: `:176`, `:367`
- 28. `design:` in `work-loop.md`, `work-dispatch.md`, `planner.md` — met — ran it: `work-loop.md:185`, `work-dispatch.md:50`, `planner.md:119`
- 29. `insufficient: design` in `intent.md` — met — ran it: `:530`
- 30. Scripts, `list.md`, the tickets template and both manifests unchanged since `c9949b4` — met — ran the `git diff --stat`: nothing
- 31. `step-loop.md` and `overview.md` below 40000 characters — met — ran `wc -m`: 23180 and 6472
- 32. Reading `intent.md`: one interview, criterion on doubt, no gating phase, size signals, code reading and one locator, what stays with research (MANUAL) — met — read the file at head: `plugins/tce/commands/intent.md:276-314`, `:353-358`, `:369-388`, `:213-228`; the headless intent run (3) behaved accordingly
- 33. Reading `intent.md` and the template together: checks per criterion, the human-only criterion (MANUAL) — met — read both: `intent-document-template.md:73-74`, `:98-107`; `intent.md:341-365` (reworded first, else `check: human`, listed as an exception)
- 34. `intent.md`'s sufficiency test against `tickets.md`'s "What tce needs from a ticket" (MANUAL) — met — diffed the section between baseline and head: the three criteria and the not-required list are unchanged (`intent.md:200-206`), only the lead-in and the anchor-confirmation sentence changed; the tickets template is unchanged (`plugins/tce/templates/tce/tickets.md:92-101`)
- 35. Phase 1's commit against `step-loop.md` and `overview.md` (MANUAL) — met — `git show --stat 9a8a6fd`: both rules files with `intent.md`, the template, `design_explore.md`, `work-loop.md`, `work-dispatch.md`, `planner.md`, `work-brief.md`, `presenter.md`; the added rule text names the interview, the `design:` line, the size line and the `design_explore` → `/tce:commit` edge
- 36. The first turn of a headless `/tce:intent` run contains no size question (MANUAL) — met — ran it (see 3): three scope questions, no size question, `permission_denials: []`
- 37. `claude plugin validate .` passes — met — ran it: exit 0
- 38. validate for tce, tmt, tle, tsf passes — met — ran all four: exit 0
- 39. The `stage.sh` fixture comparison — met — ran it on two fixtures of my own (old template with code blocks, an in-fence phase heading and Testing Strategy; new template with a questions section and no code), two phases, no log: `diff` empty, both `progress: ?/2` and `source:   unknown`
- 40. Scripts, `list.md`, implementer, verifier, compliance checker, dossier template and manifests unchanged since `c9949b4` — met — ran the `git diff --stat`: nothing
- 41. No `plan-questions` or `mode: questions` in `plugins/tce` and `.claude/rules` — met — ran the grep: nothing
- 42. No envelope heading in planner, presenter, challenger, the references and the four lanes — met — ran the grep: nothing
- 43. No `in doubt`, `line numbers and code changes`, `do not re-read source` in `planner.md` — met — ran the grep: nothing
- 44. No `Specific code to add/modify`, `Current State Analysis`, `Testing Strategy`, `requires human testing` in the plan template — met — ran the grep: nothing
- 45. `Refactored on the way` and `Precedent` in the plan template — met — ran it: `:69`, `:70`, `:107`, `:110`
- 46. `Questions for you` in the six files — met — ran it: a line for each (`plan-document-template.md:51`, `work-loop.md:250`, `work-dispatch.md:45`, `work-brief.md:50`, `planner.md:191`, `implement.md:45`)
- 47. `mode: answer` in `planner.md`, `work-loop.md`, `work-dispatch.md` — met — ran it: `planner.md:205`, `work-loop.md:279`, `work-dispatch.md:110`
- 48. No `Practices` in `planner.md`; `practices` in `work-brief.md` and `presenter.md` — met — ran both: nothing; `work-brief.md:163`, `presenter.md:114`
- 49. `step-loop.md` and `project-config.md` below 40000 characters — met — ran `wc -m`: 23180 and 15834
- 50. Reading `planner.md`: when a question is warranted, no ask-when-in-doubt, no code blocks or line numbers required (MANUAL) — met — read the file at head: `plugins/tce/agents/planner.md:90-108`, `:174-178`; in run B the answer went in through `mode: answer`
- 51. Reading the plan template: changes, refactoring, precedent; the second kind is what the verifier observes (MANUAL) — met — read the file at head: `plugins/tce/references/plan-document-template.md:66-70`, `:99-117`, `:147-158`
- 52. Phase 2's commit against `step-loop.md` and `project-config.md` (MANUAL) — met — `git show --stat f7e74f4`: both rules files with the loop, return-shape, brief-layout and standing-rules span files it changed (`work-loop.md`, `work-dispatch.md`, `work-brief.md`, `agent-returns.md`, the plan template, planner, presenter, challenger, researcher, four lanes, profile template, README); a grep of the span files it left alone (research template, `refresh.md`, `init.md`) finds no sentence about the planner asking
- 53. Scratch run B (MANUAL) — met — see 8
- 54. Scratch run C: no section, plan without questions (MANUAL) — met — ran it: `tce:presenter` and the brief check, then the turn ended on "Approve the plan?"; no implementer dispatch in the stream
- 55. `claude plugin validate .` passes — met — ran it: exit 0
- 56. validate for tce, tmt, tle, tsf passes — met — ran all four: exit 0
- 57. `Plan stop` counted in the five lifecycle files — met — ran it: 4, 3, 1, 3, 3
- 58. `Plan stop` in `work-loop.md`, `work-dispatch.md`, `project-config.md`, this repository's profile — met — ran it: a line for each (`work-loop.md:257`, `work-dispatch.md:52`, `project-config.md:114`, `.claude/tce/profile.md:147`)
- 59. Compact's `Plan shows` line in the template and this repository's profile — met — ran it: `templates/tce/profile.md:168`, `.claude/tce/profile.md:150`
- 60. No "three likely push-backs" or "three statements" without "up to three" — met — ran the grep pair: nothing
- 61. `work-brief.md`'s Full values equal the template's Full bullet — met — ran the `diff`: empty, eight sub-fields on each side
- 62. The profile's 1.8.0 marker stays; manifests, scripts and `list.md` unchanged — met — ran both: `<!-- tce-config-version: 1.8.0 -->`; the `git diff --stat` prints nothing
- 63. `project-config.md` below 40000 characters — met — ran `wc -m`: 15834
- 64. The AskUserQuestion block in `init.md` and `refresh.md` is byte-identical to `c9949b4`'s (MANUAL) — met — extracted the block from both versions of both files and ran `cmp`: identical (20 lines each)
- 65. Phase 3's commit against `project-config.md` and `tce-tmt.md` (MANUAL) — met — `git show --stat 7994c4c`: the profile template, `init.md` (dialog `:414-446`, fill `:520`, Idempotency `:820`), `refresh.md`, README, `work-brief.md`, `presenter.md` and `project-config.md` in the one commit
- 66. Scratch run A (MANUAL) — met — see 7
- 67. Scratch run C with a Full section (MANUAL) — met — ran it: the turn ended on "Approve the plan?"; no implementer dispatch
- 68. `claude plugin validate .` passes — met — ran it: exit 0
- 69. validate for tce, tmt, tle, tsf passes — met — ran all four: exit 0
- 70. No envelope heading in the researcher and its six sub-agents — met — ran the grep: nothing
- 71. No envelope heading in any file changed under `plugins/tce` — met — ran it over the 26 changed files: nothing
- 72. `DO NOT` count is 0 in the researcher and the three codebase agents — met — ran it: 0, 0, 0, 0
- 73. No agent's name, tools or model changed — met — ran the diff grep: nothing
- 74. TP-0045h's status is Done — met — ran the grep: `thoughts/shared/tickets/TP-0045h-design-exploration-in-intent.md:3`
- 75. `bash evals/selftest.sh` and `evals/run.sh check` exit 0 — met — ran both: "selftest: passed", "check: ok (5 cases, 19 graders per suite)"
- 76. Manifests, scripts, `list.md`, implementer, verifier, compliance checker, tmt, tle, tsf and `evals` unchanged — met — ran the `git diff --stat`: nothing
- 77. A headless `tce:codebase-locator` dispatch returns file paths in its format and no recommendation (MANUAL) — met — ran `claude -p "Use the tce:codebase-locator agent: where do the tce step agents live?"` from the repository root: the agent's return lists the 13 agent files and the commands, references and rules that name them, grouped by role with paths; a grep of the return for recommend, should, suggest, consider, improve prints nothing
- 78. Phase 4's commit against `step-loop.md` (MANUAL) — met — `git show --stat d1e1cf8`: `step-loop.md` with the seven agent files; the sentence is at `.claude/rules/tce/step-loop.md:27-30`
- 79. The scored eval re-run, by the human (MANUAL) — for you to check — see 17
- 80. Deferred to real-project use: `/tce:work` from research on under Compact, an interactive `/tce:intent` dialogue (MANUAL) — for you to check — the shell-settled parts are 3, 7, 8 and 9; the full run and the dialogue are not

For you to check:
- 17, 79. Run the scored eval re-run — run `cd /Users/toby/code/work/toby-plugins && evals/run.sh run after-TP-0049b`; pass looks like a table between the `run:after-TP-0049b` markers in `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md`, beside the baseline, with a line of explanation for any case that scores below the baseline. It needs you because the sandbox refuses eval runs that grant Bash and the run outlives a ten-minute shell call; the score gates nothing.
- 80. Deferred to real-project use — in a project whose profile says `Plan stop: questions only`, run `/tce:work <ticket>` from research on, and `/tce:intent <ticket>` interactively; pass looks like a run that reaches the first implementer without a stop when the plan has no questions, with the brief visible before the build starts, and an interview that asks about scope and outcome, never about the size, and ends in a summary with a `Size:` line. It needs you because it is an interactive run answered across turns, which this repository's testing rule leaves to real projects.

## Implementation Closeout

- **Plan-compliance gate**: suites green; 45 met, 0 not met, 13 cannot verify from diff, 22 manual — all 13 and 19 of the manual ones proven by commands and seven headless scratch runs; criteria met 77/80
- **Manual verification**: confirmed by user 2026-11-23 — 17/79 the scored eval re-run (recorded as `after-TP-0049b`; no case below the baseline); 80 not run: deferred to real-project use by the user's decision (a `/tce:work` run from research on under Compact, an interactive `/tce:intent` dialogue), problems come back as bug reports
- **Merge reference**: direct: main @ 766c226
- **Ticket**: TP-0049b → Done
