# TP-0049c: One Implementer, Checks Once in Full, a Direct Path for Small — Implementation Plan

## Overview

The back half of a tce run repeats work: a fresh implementer per phase that
re-reads every document, the full checks 2N+1 times, a second commit per phase
that records a hash nothing reads, and the whole research-plan-challenge chain
for a one-sentence fix. This plan lets one implementer carry a plan through its
phases, runs the full checks once (in the verifier), builds a `size: Small`
intent straight from the intent, writes every agent's concerns to disk, and
releases tce 1.9.0 with everything the TP-0049 epic changed. The agents get no
model or effort pins: they stay on the session's model, and the rules and the
README say so. TP-0045i and TP-0045k are absorbed.

## Implementation Approach

Five phases, cut along the sets of files that have to change in one commit:

1. The build: the implementer continues through the phases, runs the checks
   that inform a phase, commits once per phase; `/tce:commit` runs no checks.
2. The direct path: one new position row, the implementer's `direct` mode,
   `research: none` in the payloads, the lanes and `/tce:quickfix`.
3. Concerns on disk, and the dossier collecting them from there.
4. The model policy: no pins, stated in the rule and the README.
5. The release.

One phase was rejected: the session that builds this plan loads tce from this
working tree, so its orchestrator re-reads `work-loop.md` and
`work-dispatch.md` after every step while its agents were loaded at session
start. Every phase commit therefore has to leave the loop consistent with both
the old and the new agent text. Phase 1 keeps that true (an implementer that
still stops after one phase is simply dispatched again), and the new row of
Phase 2 never matches this ticket, which has research and a plan.

The implementer and the verifier are rewritten in the plain style when they
are first touched (Phases 1 and 2); later phases add to the rewritten text.
Each rules file that describes a changed span is edited in the phase that
changes it.

**Scratch runs.** The behaviour criteria are observed in headless runs, the way
TP-0049b's were: a fresh project per case, tce loaded from this working tree,
no user settings.

```
S="${TMPDIR:-/tmp}/tp0049c-scratch/<case>" && rm -rf "$S" && mkdir -p "$S" && cd "$S"
bash /Users/toby/code/work/toby-plugins/evals/fixtures/scaffold.sh typo-fix
# seed the documents the case names under thoughts/shared/, then: git add -A && git commit -m "seed"
CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1 BASH_DEFAULT_TIMEOUT_MS=600000 \
  claude -p "<command>" \
  --plugin-dir /Users/toby/code/work/toby-plugins/plugins/tce \
  --setting-sources project --output-format stream-json --verbose
```

- **Run A** (three phases): seed a ticketless intent (`size: Medium`,
  `design: plan directly — not a UX change`), a short research document and a
  plan with three small phases in the current template, so the run starts at
  position row 8; command `/tce:implement <intent path>`.
- **Run B** (resume): Run A's seed, with phase 1 already built, logged
  Complete and committed by hand; command `/tce:implement <intent path>`.
- **Run S1** (Small, with a ticket): seed `.claude/tce/tickets.md` as a copy of
  this repository's, whose adapter reads and lists
  `thoughts/shared/tickets/TP-NNNN-*.md`; a ticket file
  `thoughts/shared/tickets/TP-0001-fix-greeting-typo.md` in that adapter's
  layout (the `# TP-0001: …` heading and the four meta lines, status `Open`);
  and its intent `thoughts/shared/intents/2026-11-23-TP-0001-fix-greeting-typo.md`
  with `ticket: TP-0001` and `size: Small`; no research, no plan; command
  `/tce:work TP-0001`.
- **Run S2** (quickfix): no seed; command `/tce:quickfix Fix the typo in the
  greeting that greet.sh prints` (adapt the wording to the fixture's file).
- **Run N** (not small): a ticketless intent with `size: Small` whose scope
  names three steps that each can only be verified after the one before (a
  format migration that must be applied, the reader switched to the new
  format, the old format's support removed); command `/tce:work <intent path>`.
- **Run C** (concern across a break): Run A's project after its three phases
  are logged, with one line added by hand under a Concerns heading in the
  seeded research document, as if the researcher had returned it before a
  session break; command `/tce:implement <intent path>`, continued to the
  dossier.

A run that outlives one shell call is continued by running the same command
again: the position is on disk, and each continuation is a resume in a new
session. Which permission flag a nested headless run needs inside the sandbox
is the verifier's to settle (TP-0048 used `--settings <file>` with allow
rules); a run the sandbox refuses goes to the human with the command above and
the pass condition of its item.

## Decisions

- **The direct path is one position row and one implementer mode** — over a second command, a second loop or a second agent: one description of each step stays *(yours)*
- **The builder writes a short plan** — over no plan document: the log, the verification record and the Closeout live in the plan, so `stage.sh`, `/tce:list` and the verifier keep working unchanged *(yours)*
- **"Not small" falls back to research in the same run** — over stopping for the human and over rewriting the intent's size: the research document on disk is what makes later runs take the full path *(yours)*
- **Small means at most two phases and no design question** — over a new threshold: it is quickfix's rule today *(yours)*
- **One implementer that hands over when its context is heavy** — over one per phase, which re-reads every document, and over one for the whole plan whatever its length: agents get worse beyond roughly 300k tokens *(yours)*
- **Tests leave `/tce:commit` entirely** — over a "skip if already green" sentence: the verifier's full run and CI are the net *(yours)*
- **Typecheck and lint stay with the implementer per phase** — over leaving them to the verifier: a formatter's changes belong in the phase's commit *(yours)*
- **No profile section for test policy** — over a configurable one: one `CLAUDE.md` line serves the rare project that wants another policy *(yours)*
- **No model or effort pins: every step agent, the compliance checker and the four research sub-agents stay on the session's model with no `effort:` line, and the two locators keep the `haiku` they have** — over the intent's In item "model and effort settings" with its decision "pins by alias, plus effort", and over the three `sonnet` sets the draft plan offered: which model runs the whole process is the user's choice, made by running the session on it *(yours)*
- **One release at the end of the epic, which closes TP-0045i, TP-0045k and the epic** — over a release per sub-ticket *(yours)*
- **The implementer hands over only between phases, and judges "heavy" by what it can count: three phases completed in this dispatch, or — after at least one — two or more fix rounds or more than about thirty files read or changed** — over its own sense alone and over a platform bound in the agent file (`maxTurns`, `autoCompactWindow`): no token figure reaches the agent, a model's own sense tends to wrap up too early or not at all, and a platform bound cuts inside a phase, where the log has no state for it *(decided for you)*
- **A hand-over is a `done` return that names the phases completed and the reason; Step 7 dispatches again while phases remain, and stops as blocked when a `done` return logged no phase** — over a new status: the status vocabulary and `stage.sh` stay as they are, and the stop keeps the loop from spinning *(decided for you)*
- **The log's Commit line holds the phase commit's subject, without a hash** — over filling the hash in with a later commit: a commit cannot contain its own hash, nothing reads the line by hash, and `git log --grep` finds the commit from the subject *(decided for you)*
- **What an interrupted dispatch left uncommitted is committed as that phase's one commit, after its checks ran again** — over today's plan-only commit: with one commit per phase, a stray plan edit means the phase's source changes are uncommitted too *(decided for you)*
- **The new row is row 10 and "no research" becomes row 11** — over appending it: a first-match table needs the narrower condition first; every lane's row numbers are updated in the same commit *(decided for you)*
- **The short plan is committed alone, together with its first log block holding the base commit the orchestrator passed** — over committing the plan first and the log later: `stage.sh` then reports `0/N` from a log, so a crash right after lands on the implement row and never on the presentation row, which would brief and stop on a plan nobody is meant to approve *(decided for you)*
- **A crash between a "not small" return and the research commit repeats the direct dispatch** — over a marker on disk: no agent may edit the intent, and the repeat costs one dispatch *(decided for you)*
- **"Not small" is a `done` return with `artifact: none` and a summary that starts `Not small:`** — over a new status or step value: the plan-challenger already returns `done` without an artifact *(decided for you)*
- **A question only the human can settle makes the work "not small", like a design question** — over the builder deciding it silently: the direct path has no stop, and the full path's planner asks it in the brief *(decided for you)*
- **With `research: none` a payload carries no `research-baseline:`** — over giving `none` a second meaning there: today it means "the research may be stale" *(decided for you)*
- **On the direct path the gate's independent criteria are the intent's; no challenger checks the builder's own phase criteria** — over a challenger dispatch: the intent rules it out, and the verifier judges the intent's criteria whatever the short plan says *(decided for you)*
- **`/tce:implement` builds a Small intent directly; `/tce:research` researches one when asked, which moves it to the full path; `/tce:plan` names both commands** — over refusing in all three: asking for implementation of a Small intent is asking for the direct build, and an explicit `/tce:research` is how the human overrules a Small they disagree with *(decided for you)*
- **`/tce:quickfix` goes on to research and planning in the same run after "not small"; its existing stop after the draft (more than two phases, or the design question) stays** — over stopping right after the research: the loop stays one loop, and a fix that only needed a human answer still finishes *(decided for you)*
- **Concerns go to disk in four places — a Concerns section in the research document, one in the plan, the phase log's Issues line marked `concern:`, and the verifier's "For you to check" bullets — and the dossier collects them from there plus what the run still carries** — over one shared concerns file: each agent writes only its own artifact *(decided for you)*
- **The plan-challenger's human items stay in the run only** — over a write tool for the challenger or an orchestrator write into the plan: it is read-only by design, its notes are printed with the brief, and TP-0045i's own list of write sites does not name it *(decided for you)*
- **The dossier's counted-facts line is unchanged** — over adding a concerns count: the closeout summary reads that line, and the presenter's takeaway already counts concerns from the section *(decided for you)*
- **Sentences in files the intent lists under Out are corrected where this ticket makes them false or defeats its purpose — the planner (concerns, which tests a phase names), the plan template (what a phase costs, which tests, the Concerns section, the log's commit line), `intent.md` and the intent template (what Small now triggers) — and nothing else in them changes** — over leaving them untouched: plans would keep demanding the whole suite per phase, and the template would describe a dispatch per phase *(decided for you)*
- **`commit.md`'s four remaining checklist items are re-lettered a) to d), and the command follows a project's `CLAUDE.md` line that asks for checks before a commit** — over keeping e) to h): a list that starts at e) reads as damaged; the rule that cites "item h)" is updated *(decided for you)*
- **The policy text tells a consumer how to run the agents on another model than the session's — `CLAUDE_CODE_SUBAGENT_MODEL` together with `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` — and Phase 4 observes that, and the locators' `haiku`, on real dispatches** — over stating only "no pins": an agent file's `model: inherit` outranks the plain variable since Claude Code 2.1.251, so a consumer who sets it alone would see no effect *(decided for you)*
- **The outdated sentence in tle's rule and README (`CLAUDE_CODE_SUBAGENT_MODEL` outranks frontmatter — not since Claude Code 2.1.251) is left for a tle ticket** — over correcting it here: the intent puts tle out of scope and the README is consumer text that needs a tle release; tce's rule states the current order with its version and says the tle text predates it *(decided for you)*
- **The release is tce 1.9.0** — over 2.0.0: no config file breaks, and new behaviour is a minor bump by the standing rule, although `/tce:commit` stops running a project's tests *(decided for you)*
- **init's Idempotency list gets no new entry; the Plan-stop entry is stamped "added in tce 1.9.0"** — over an entry announcing the commit change: this ticket adds nothing the project config must contain *(decided for you)*
- **TP-0045i, TP-0045k and the epic TP-0049 are set to Done in the release phase's commit — TP-0045k as settled by the no-pins policy** — over leaving the epic to the closeout: the closeout transitions only the ticket it runs for *(decided for you)*
- **This repository's profile keeps its 1.8.0 marker** — over restamping it in the release phase: `/tce:init` does that in a chore after the release, as it did for 1.8.0 *(decided for you)*

## Phase 1: The build — one implementer through the phases, checks where they inform, one commit per phase

### Overview

The implementer builds a plan from the phase it is given onward and hands over
at a phase boundary when its context has grown heavy. Per phase it runs the
tests that are meaningful for that phase plus typecheck and lint or format,
and commits once. `/tce:commit` runs no checks. The loop dispatches until
every phase is logged.

### Changes Required:

- **Changes**:
  - `plugins/tce/agents/implementer.md`, rewritten in the plain style:
    - frontmatter `description` and the opening paragraph: the job is the
      plan's remaining phases from `phase:` on, not one phase; the `model:`
      line is not changed.
    - "What you receive": `phase:` is the phase to start with.
    - "Every mode starts the same way": the ordered full read of the
      documents stays (the re-read rule); the sentence that forbids re-reading
      source the research analyzed goes — the documents are the starting
      context, and the agent reads code wherever the work needs it.
    - "Process — `mode: phase`", step 0 becomes "Interrupted dispatch": when
      `git status --porcelain -- <plan>` lists the plan, commit what the
      earlier dispatch left — the plan alone when nothing else is uncommitted
      (a 1.8.0 run interrupted between its two commits), otherwise the plan
      with that phase's files as the phase's commit, after running its checks
      again.
    - step 1 (log state): a phase already Complete is skipped; a log block
      that holds only the base commit is a fresh phase; the other cases stay.
    - step 4 (Verify): the phase's Automated criteria; the tests meaningful
      for the phase — the ones it adds or changes and the ones covering the
      code it touched, enough to show it caused no unwanted side effect; the
      profile's typecheck and lint or format commands. The full suites are
      the verifier's, once. A criterion of an older plan that names the whole
      test command is covered, for the phase, by these tests; where the
      project's test command cannot be narrowed, the phase runs it.
    - step 6 (Record): the log block's fields and their order are unchanged;
      the Commit line holds the commit's subject.
    - step 7 (Commit): one commit through `tce:commit` — the phase's files,
      the plan with its ticks and log, the ticket file when its status
      changed. No second commit.
    - new step 8 (Continue or hand over): after the commit, continue with the
      next phase from step 1, unless the counts in the Decisions above say
      the context is heavy; never hand over inside a phase.
    - "Process — `mode: fix`": one commit, the same checks rule.
    - "Return": filled-in examples for several phases built, a hand-over and
      a fix; the summary's first line has this shape:

      ```
      Phases 1-3 of 3 complete — 3 commits. Fix rounds: 1 (phase 2). Tests added: 4.
      Phases 1-2 of 4 complete — 2 commits. Handing over: two fix rounds' output in this context.
      ```
  - `plugins/tce/commands/commit.md`: the `description`; "Project context"
    (the profile is read for the commit convention and the branch convention;
    one paragraph says the command runs no tests, typecheck or lint, where
    tce runs them instead, and that a project's `CLAUDE.md` line asking for
    checks before a commit applies here); "Pre-Commit Checklist" loses items
    a) to d), and the remaining four (review staged files, TODO items, ticket
    state, branch check) become a) to d). "Commit Message Format" and
    "Important" stay.
  - `plugins/tce/references/work-loop.md`, Step 7 point 2: dispatch
    `tce:implementer` with `mode: phase` and `phase: k+1`; it may complete
    several phases. After each return re-run `stage.sh`: `k = N` → Step 8;
    `k` moved and `k < N` → dispatch again, fresh; `k` unchanged on a `done`
    return → stop as blocked ("the implementer returned done without logging
    a phase").
  - `plugins/tce/references/work-dispatch.md`: the implementer's `mode: phase`
    payload (`phase:` is the phase to start with) and the note under the
    position table (one dispatch may complete several phases).
  - `plugins/tce/commands/implement.md`: the `description` and the opening
    paragraph (one implementer that carries the plan through its phases).
  - `plugins/tce/README.md`: the `/tce:commit` row of the helpers table, step
    4 of "Running the step commands", the `implementer` row of the agents
    table, and the profile paragraph that says `/tce:commit` runs the
    project's test, lint and typecheck commands.
  - `plugins/tce/references/plan-document-template.md`: "Structuring
    patterns" (a phase is one verification, one log block and one commit —
    no longer one dispatch); "Success criteria guidelines" and the template's
    first Automated line (a phase names the tests meaningful to it; the whole
    suite runs once, in the verifier); "Implementation-time additions" (the
    log records the phase commit's subject).
  - `plugins/tce/agents/planner.md`, `mode: write` step 5: the Automated
    checks of a phase name the tests meaningful to that phase.
  - `.claude/rules/tce/step-loop.md`: the orchestrator rule gains the build's
    contract (one implementer continues, the hand-over rule lives in
    `implementer.md`, checks per phase in the implementer, in full in the
    verifier, none in `/tce:commit`, one commit per phase); the re-read rule's
    sentence about the implementer's source-file guidance says that both the
    planner and the implementer lost it. `.claude/rules/tce/project-config.md`:
    the branch check is `commit.md`'s item d).
- **Refactored on the way**: `implementer.md`'s `## CRITICAL`, `## What NOT to
  Do` and `## REMEMBER` sections become a "What the job covers" section that
  names each neighbouring owner with its reason, and a closing paragraph.
- **Precedent**: `plugins/tce/agents/planner.md` ("What the job covers", one
  subsection per mode, the closing paragraph) and `plugins/tce/agents/presenter.md`
  for the plain style; `implementer.md`'s own step 1 for reading a phase's
  state from its log.

### Success Criteria:

#### Automated Verification:

No unit test applies (no runner for prompt files); the phase's tests are the
validate commands, the greps and the eval suite's two model-free checks, run
from the repository root.

- [x] `claude plugin validate .` passes
- [x] `claude plugin validate ./plugins/tce`, `./plugins/tmt`, `./plugins/tle` and `./plugins/tsf` pass
- [x] `grep -c '^### [a-h][)]' plugins/tce/commands/commit.md` prints 4, and `grep -n "Run the project's" plugins/tce/commands/commit.md` prints nothing
- [x] `grep -n 'pre-commit checks' plugins/tce/commands/commit.md plugins/tce/README.md` prints nothing
- [x] `grep -nE '^## (CRITICAL|What NOT to Do|REMEMBER)' plugins/tce/agents/implementer.md` prints nothing
- [x] `grep -n -e 'do not re-read source files' -e 'commit the plan once' -e 'once per phase' plugins/tce/agents/implementer.md` prints nothing
- [x] `grep -n -i -e 'agent per phase' -e 'phase per dispatch' plugins/tce/commands/implement.md plugins/tce/README.md` prints nothing
- [x] `grep -n 'one implementer dispatch' plugins/tce/references/plan-document-template.md` and `grep -n 'item h[)]' .claude/rules/tce/project-config.md` print nothing
- [x] `git diff --stat d98cab4 -- plugins/tce/scripts plugins/tce/commands/list.md` prints nothing
- [x] `bash evals/selftest.sh` and `evals/run.sh check` exit 0
- [x] `wc -m .claude/rules/tce/step-loop.md .claude/rules/tce/project-config.md` shows each below 40000

#### Manual Verification:

- [x] Reading `plugins/tce/commands/commit.md`: no step runs tests, typecheck or lint; the staged-files review, the TODO item, the ticket state, the branch check and the message format are intact — verified by agent, see ## Verification
- [x] Reading `plugins/tce/agents/implementer.md`: per phase it asks for the tests meaningful to the phase plus typecheck and lint or format, and for one commit per phase; `git diff d98cab4 -- plugins/tce/agents/implementer.md` shows the log block's seven field names in the same order — verified by agent, see ## Verification
- [x] Reading the phase commit (`git show --stat`) against `.claude/rules/tce/step-loop.md` and `project-config.md`: both rules files changed in the same commit as the files they describe — verified by agent, see ## Verification
- [x] Scratch run A: `stage.sh` reports `3/3`, the plan holds three log blocks, and `git log --stat` shows exactly one commit per phase that changes a file outside `thoughts/` — verified by agent, see ## Verification
- [x] Scratch run A's stream: fewer `tce:implementer` dispatches than phases, or a return whose summary says "Handing over" with a reason — verified by agent, see ## Verification
- [x] Scratch run B: the first `tce:implementer` dispatch of the new session carries `phase: 2`, and phase 1's files are not changed again — verified by agent, see ## Verification

### Implementation log

- **Status**: ✅ Complete
- **Base commit**: `d99f7b63f86eaf5b02da831eec7c9365c936ea97`
- **Commit**: `bc0d57d` feat(TP-0049c): let one implementer carry a plan through its phases
- **Did**: `implementer.md` rewritten in plain style (continues through phases, hand-over rule, per-phase checks, one commit, interrupted dispatch); `commit.md` without check items (a to d); Step 7, payload, `implement.md`, README, plan template, planner, both rules files. No tests added (prompt files).
- **Issues**: step 0 also covers an unfinished phase's uncommitted files (finish the phase, then its checks and commit) — the plan named only the commit; built by a 1.8.0-text implementer, so this phase has a second, hash-recording commit
- **Verification**: ✅ validate (marketplace, tce, tmt, tle, tsf), ✅ 8 grep criteria, ✅ scripts and `list.md` unchanged, ✅ `evals/selftest.sh`, ✅ `evals/run.sh check`, ✅ rules files 24847 / 15923 chars
- **Fix rounds**: 0/3

---

## Phase 2: The direct path for Small

### Overview

A `size: Small` intent without research and plan is built by the implementer
straight from the intent: it writes a short plan and continues as in phase
mode, or says "not small" and writes nothing, and the run falls back to
research. The verifier and the presenter work without a research document.
`/tce:quickfix` enters this path.

### Changes Required:

- **Changes**:
  - `plugins/tce/references/work-dispatch.md`: a new signal (in the intent,
    `grep -n '^size:'`); the position table gets row 10 — no research, no
    plan, the intent's `size:` is `Small` → build directly — and "no
    research" becomes row 11; the notes under the table say why row 10 comes
    first, that an intent without the line or with another size falls to row
    11, and that a direct plan is on the implement row from its first commit.
    Payloads: implementer `mode: direct` (`research: none`, `mode: direct`,
    `base-commit:`); `research:` is a path or `none` for the implementer's
    other modes, the verifier and the presenter; `research-baseline:` only
    with a research path.
  - `plugins/tce/references/work-loop.md`: Step 7 opens with the direct case
    — run `git rev-parse HEAD`, dispatch `tce:implementer` with
    `mode: direct`; a return with `artifact: none` whose summary starts
    `Not small:` means nothing was written: continue with Step 5 in the same
    run without re-deriving the position, or, in a lane without Step 5, print
    that lane's not-small line and stop; otherwise re-run `stage.sh` and go
    on as for any plan. Point 1 (the research baseline) runs only when
    `stage.sh` names a research document. Steps 8, 9 and 11 pass
    `research: none` when there is none. The header comment names the direct
    path.
  - `plugins/tce/references/agent-returns.md`: `done` and the `artifact:`
    field cover a step that finishes without an artifact — the implementer's
    "not small".
  - `plugins/tce/agents/implementer.md`: a "Process — `mode: direct`"
    section — read the code around the intent's anchors; when the work needs
    more than two phases, a design question or a question only the human can
    settle, write nothing and return "not small"; otherwise read
    `<references>/plan-document-template.md` at that point, in full, and write
    the plan where the planner would (ticketless: `YYYY-MM-DD-<slug>.md`),
    with at most two phases, no questions section, the intent's decisions as
    `*(yours)*`, its own as `*(decided for you)*`, and phase 1's log block
    holding the base commit; commit it alone through `tce:commit`; continue
    as in phase mode. "What you receive" and "Every mode starts the same way"
    accept `research: none` (no research to read, no state check). "Return"
    gets the filled-in "not small" example:

    ```
    status: done
    step: implement
    artifact: none
    summary: Not small: needs three phases (the migration, the reader, the removal).
      Nothing written.
    concerns: none
    ```
  - `plugins/tce/agents/verifier.md`, rewritten in the plain style:
    `research:` is a path or `none`, and the chain read skips it on `none`;
    step 1 says this is the ticket's one full run of the checks; the
    dossier's Artifacts name "none — built directly from the intent" for the
    research. The gate's steps, the `## Verification` skeleton and the return
    are unchanged in substance.
  - `plugins/tce/agents/presenter.md`: `research:` may be `none`; a dossier
    summary then has no practices block.
  - `plugins/tce/references/dossier-template.md`: the Research line under
    Artifacts.
  - `plugins/tce/references/plan-document-template.md`: the header comment
    names the implementer's `direct` mode as a second reader.
  - The lanes: `commands/work.md` (description and lane text name the direct
    build); `commands/research.md` (start rows 10 and 11; the otherwise rows
    renumbered); `commands/plan.md` (otherwise: row 11 → "No research …";
    row 10 → "<ID> is Small — `/tce:implement <argument>` builds it directly
    from the intent; run `/tce:research <argument>` first for the full
    path."); `commands/implement.md` (start rows gain 10; its not-small line
    "<ID> is not small (<the implementer's reason>) — run
    `/tce:research <argument>`, then `/tce:plan <argument>`."; otherwise rows
    9 and 11; the usage line); `commands/quickfix.md` (description, opening
    paragraph, the lane — a fresh intent starts at row 10 with the direct
    build, and after "not small" the lane runs Steps 5 and 6 as today — the
    not-small stop, which stays as it is and applies once a planner's draft
    exists, and Rule 1). Its "Resuming" paragraph is not changed.
  - `plugins/tce/commands/intent.md` ("Size") and
    `plugins/tce/references/intent-document-template.md` (header comment):
    a Small intent is built directly, and `size:` is read downstream.
  - `plugins/tce/README.md`: the opening paragraph, the `/tce:quickfix` row,
    and "Running the step commands" (the four command bullets and a sentence
    on what Small skips).
  - `.claude/rules/tce/step-loop.md`: the intent rule (the loop reads
    `size:`; a change to the size line also updates `work-dispatch.md` and
    `work-loop.md`); the orchestrator rule gains the direct path (the row,
    the mode, the base commit, the "not small" return, the two crash cases,
    the lanes); the ticketless naming span gains `agents/implementer.md`.
- **Refactored on the way**: `verifier.md`'s three-part envelope becomes a
  "What the job covers" section and a closing paragraph.
- **Precedent**: `planner.md`'s `mode: write` for where a plan is written and
  how the template is read at the point of use; `ticket: none` in
  `work-dispatch.md` and the agents for a `none` value that shortens the read
  chain; `plan-challenger.md`'s return for `done` with `artifact: none`;
  TP-0045c's inserted first row for renumbering the table and every lane.

### Success Criteria:

#### Automated Verification:

No unit test applies to the prompt files; the phase's test is the `stage.sh`
fixture run below, with the validate commands and the greps.

- [x] `claude plugin validate .` passes
- [x] `claude plugin validate ./plugins/tce`, `./plugins/tmt`, `./plugins/tle` and `./plugins/tsf` pass
- [x] Test: in a throwaway directory holding `thoughts/shared/plans/2026-11-23-FAKE-0001-direct.md` — a plan with two phase headings whose first phase has a log block with only the base-commit line — `CLAUDE_PROJECT_DIR=<that directory> plugins/tce/scripts/stage.sh FAKE-0001` prints `progress: 0/2` and `source:   log`
- [x] `grep -c '^[|] 1[01] [|]' plugins/tce/references/work-dispatch.md` prints 2
- [x] `grep -n 'mode: direct' plugins/tce/agents/implementer.md plugins/tce/references/work-loop.md plugins/tce/references/work-dispatch.md` prints a line for each file
- [x] `grep -n 'research: none' plugins/tce/agents/implementer.md plugins/tce/agents/verifier.md plugins/tce/agents/presenter.md plugins/tce/references/work-dispatch.md` prints a line for each file
- [x] `grep -n 'Not small' plugins/tce/agents/implementer.md plugins/tce/references/work-loop.md plugins/tce/references/agent-returns.md` prints a line for each file
- [x] `grep -c '/tce:work <intent path>' plugins/tce/commands/quickfix.md` prints 2 or more
- [x] `grep -n 'TP-0049c acts on it' .claude/rules/tce/step-loop.md` prints nothing
- [x] `grep -lE '^## (CRITICAL|What NOT to Do|REMEMBER)' plugins/tce/agents/verifier.md plugins/tce/agents/implementer.md plugins/tce/agents/presenter.md plugins/tce/commands/quickfix.md plugins/tce/commands/intent.md` prints nothing
- [x] `git diff --stat d98cab4 -- plugins/tce/scripts plugins/tce/commands/list.md` prints nothing
- [x] `bash evals/selftest.sh` and `evals/run.sh check` exit 0
- [x] `wc -m .claude/rules/tce/step-loop.md` shows it below 40000

#### Manual Verification:

- [x] Scratch run S1: the stream shows no `tce:researcher`, `tce:planner` or `tce:plan-challenger` dispatch; a plan of at most two phases exists with a log block per phase, a verification section and a Closeout; a dossier exists under `thoughts/shared/dossiers/`; `stage.sh TP-0001` reports `n/n` with `source:   log`; a headless `/tce:list include closed` in that project lists TP-0001 with `✓` for Intent, Plan and Implementation and `–` for Research (the argument is needed because the closeout sets the ticket to Done and `/tce:list` without one hides terminal statuses; in `-p` output the table may print as one card per ticket) — verified by agent, see ## Verification
- [x] Scratch run S1: the `tce:verifier` dispatches (verify and dossier) and the `tce:presenter` dispatch carry `research: none` and return `done` or `done with concerns` — verified by agent, see ## Verification
- [x] Scratch run S2: the first dispatch after the intent is written is `tce:implementer` with `mode: direct`, no `tce:researcher` is dispatched, and `grep -n '/tce:work <intent path>' plugins/tce/commands/quickfix.md` shows the resume line unchanged from `d98cab4` — verified by agent, see ## Verification
- [x] Scratch run N: the implementer returns `artifact: none` with "Not small", `git status` and `ls thoughts/shared/plans` show it wrote nothing, a `tce:researcher` dispatch follows in the same run, and — once a research document is committed — a new run's first dispatch is `tce:planner` — verified by agent, see ## Verification
- [x] Reading the five lane commands against the table in `work-dispatch.md`: every row number a lane names matches the row it means — verified by agent, see ## Verification
- [x] Reading the phase commit (`git show --stat`) against `.claude/rules/tce/step-loop.md`: the rules file changed in the same commit as the loop, the lanes, `agent-returns.md` and the agents — verified by agent, see ## Verification

### Implementation log

- **Status**: ✅ Complete
- **Commit**: `f53a314` feat(TP-0049c): build a Small intent directly from the intent
- **Did**: position row 10 and the `size:` signal, Step 7's direct build, implementer `mode: direct` with the "not small" return, `research: none` in the payloads, `verifier.md` rewritten in plain style, presenter, dossier and plan templates, the five lanes, `intent.md` and its template, README, the rules file. No tests added (prompt files).
- **Issues**: two texts the plan did not name were touched because they would contradict the new mode — `work-brief.md` (the practices block names `research: none`) and one body sentence of the plan template (the direct mode's log block) → kept; built by a 1.8.0-text implementer, so a second, hash-recording commit follows
- **Verification**: ✅ validate (marketplace, tce, tmt, tle, tsf), ✅ `stage.sh` fixture (`0/2`, `source: log`), ✅ 8 grep criteria, ✅ scripts and `list.md` unchanged, ✅ `evals/selftest.sh`, ✅ `evals/run.sh check`, ✅ rules file 28209 chars
- **Fix rounds**: 0/3

---

## Phase 3: Concerns on disk

### Overview

Every agent that returns a concern also writes it into its own artifact, and
the verifier's dossier mode collects concerns from disk, so a run resumed in
a new session loses none (TP-0045i).

### Changes Required:

- **Changes**:
  - `plugins/tce/references/agent-returns.md`: `done with concerns` and the
    `concerns:` field say that each concern is also written into the agent's
    artifact, and where.
  - `plugins/tce/agents/researcher.md` (the write step and "Return") and
    `plugins/tce/references/research-document-template.md` (a Concerns
    section after Open Questions, present only when there is a concern; the
    header comment names the verifier as its reader).
  - `plugins/tce/agents/planner.md` ("Return" and the write step) and
    `plugins/tce/references/plan-document-template.md` (an optional Concerns
    section after Decisions, one line per concern).
  - `plugins/tce/agents/implementer.md`: an issue that is also returned as a
    concern starts with `concern:` in the Issues line of the phase it arose
    in (direct mode: phase 1's); the log's fields do not change.
  - `plugins/tce/agents/verifier.md`, `mode: dossier`: the dossier's Concerns
    section lists the research's and the plan's Concerns sections, every
    Issues entry marked `concern:` or left unresolved, and the `concerns:`
    bullets of the payload that are not among those — each once, and without
    what "For you to check" already lists.
  - `plugins/tce/references/dossier-template.md`: the Concerns section's
    description and the header comment; the counted-facts line is untouched.
  - `plugins/tce/references/work-loop.md` (Step 4's `done with concerns`
    bullet, Step 9) and `plugins/tce/references/work-dispatch.md` (the
    verifier's `concerns:` payload line, the rendering note): the run's
    bullets still travel, and are no longer the only copy.
  - `.claude/rules/tce/step-loop.md`: a sixth same-commit span, "Concerns"
    (the files above), and the heading count; root `CLAUDE.md`: the rules
    table's "five spans" becomes six.
- **Refactored on the way**: nothing.
- **Precedent**: `## tce Config Drift (only if found)` in the research
  template for a section that exists only when it has content; the
  verifier's existing collection of unresolved Issues lines.

### Success Criteria:

#### Automated Verification:

No unit test applies to the prompt files; the phase's test is the `stage.sh`
fixture comparison below.

- [x] `claude plugin validate .` passes
- [x] `claude plugin validate ./plugins/tce`, `./plugins/tmt`, `./plugins/tle` and `./plugins/tsf` pass
- [x] Test: two throwaway plans that differ only in a Concerns section after Decisions give byte-identical `stage.sh` records (`diff` prints nothing)
- [x] `grep -n 'Concerns' plugins/tce/references/research-document-template.md plugins/tce/references/plan-document-template.md plugins/tce/agents/researcher.md plugins/tce/agents/planner.md plugins/tce/agents/verifier.md` prints a line for each file
- [x] `grep -n 'concern:' plugins/tce/agents/implementer.md plugins/tce/agents/verifier.md` prints a line for each file
- [x] `git diff d98cab4 -- plugins/tce/references/dossier-template.md | grep -c 'Criteria met \[n\]'` prints 0
- [x] `grep -n 'five spans' CLAUDE.md` and `grep -n 'Five same-commit spans' .claude/rules/tce/step-loop.md` print nothing
- [x] `git diff --stat d98cab4 -- plugins/tce/scripts plugins/tce/commands/list.md plugins/tce/agents/plan-compliance-checker.md` prints nothing
- [x] `bash evals/selftest.sh` and `evals/run.sh check` exit 0
- [x] `wc -m .claude/rules/tce/step-loop.md` shows it below 40000

#### Manual Verification:

- [x] Scratch run C: the dossier written by the new session lists the hand-seeded research concern in its Concerns section, although that session's `tce:verifier` dossier dispatch carried `concerns: none` — verified by agent, see ## Verification
- [x] Reading the phase commit (`git show --stat`) against `.claude/rules/tce/step-loop.md`: every file of the new Concerns span changed in that one commit — verified by agent, see ## Verification

### Implementation log

- **Status**: ✅ Complete
- **Commit**: `94cbe52` feat(TP-0049c): write every agent's concerns to disk
- **Did**: `agent-returns.md` says where each agent writes a concern; a Concerns section in the research and plan templates, written by researcher and planner; implementer marks `concern:` in the Issues line; verifier's dossier mode collects from disk; dossier template, Step 4 and Step 9, the verifier's payload line; the sixth span in the rules file, root `CLAUDE.md`'s table row. No tests added (prompt files).
- **Issues**: the verifier's dossier steps were reordered (collect the concerns, then write) — the plan named only the collection; built by a 1.8.0-text implementer, so a second, hash-recording commit follows
- **Verification**: ✅ validate (marketplace, tce, tmt, tle, tsf), ✅ `stage.sh` fixture (records byte-identical with and without Concerns), ✅ 4 grep criteria, ✅ scripts, `list.md` and the compliance checker unchanged, ✅ `evals/selftest.sh`, ✅ `evals/run.sh check`, ✅ rules file 29558 chars
- **Fix rounds**: 0/3

---

## Phase 4: The model policy — no pins

### Overview

No agent gets a new model or effort setting: every step agent, the compliance
checker and the four research sub-agents stay `model: inherit` without an
`effort:` line, and the two locators keep `haiku`. This phase writes that
policy down where TP-0045k asked for it, tells consumers how the model is
chosen, and observes the stated behaviour on real dispatches.

### Changes Required:

- **Changes**:
  - `.claude/rules/tce/step-loop.md`: the bullet "All six agents are
    `model: inherit` by decision" becomes the settled policy — every tce agent
    except the two locators follows the session's model and effort, by
    decision and no longer "until cost data arrives": the user chooses the
    model for the whole process by running the session on it; no agent
    carries an `effort:` line; never a `model:` on a step command (kept); the
    two locators are `haiku`, with the Claude Code version that was seen
    resolving it; and the order of precedence with its version — an agent
    file's `model:` line, `inherit` included, outranks
    `CLAUDE_CODE_SUBAGENT_MODEL` since Claude Code 2.1.251, and
    `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` restores the override since 2.1.257
    (read from the docs on 2026-11-23, observed in this phase; tle's rule
    predates it).
  - `plugins/tce/README.md`, below the agents table: the agents run on the
    model and effort of your session, the two locators on `haiku`; to run
    them on another model than the session's, set
    `CLAUDE_CODE_SUBAGENT_MODEL` together with
    `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1`, with the Claude Code version this
    needs.
  - No file under `plugins/tce/agents/` changes its `model:` line or gains an
    `effort:` line.
- **Refactored on the way**: nothing.
- **Precedent**: the bullet this phase replaces; the runbook in the rule
  "tle's model pins are policy" (`.claude/rules/tle.md`) for reading a
  dispatch's resolved model from the sub-agent's transcript.

The observations use one-line headless dispatches in a scratch project, with
`CLAUDE_CODE_SUBAGENT_MODEL`, `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` and
`CLAUDE_CODE_EFFORT_LEVEL` unset unless the item sets them:

```
claude -p "Use the tce:<agent> agent: list the files in this directory." \
  --plugin-dir /Users/toby/code/work/toby-plugins/plugins/tce \
  --setting-sources project --model opus
```

The resolved model is the `message.model` of the sub-agent's transcript, as
the runbook says. The dispatch need not do useful work. If an observation
differs from what the docs say, the rule and the README state what was
observed, with the version.

### Success Criteria:

#### Automated Verification:

No unit test applies; the phase's tests are the three observations on real
dispatches.

- [x] `claude plugin validate .` passes
- [x] `claude plugin validate ./plugins/tce`, `./plugins/tmt`, `./plugins/tle` and `./plugins/tsf` pass
- [x] `git diff d98cab4 -- plugins/tce/agents | grep -E '^[+-](model|effort):'` prints nothing
- [x] `grep -l '^effort:' plugins/tce/agents/*.md` prints nothing, `grep -l '^model: inherit' plugins/tce/agents/*.md` lists eleven files, and `grep -l '^model: haiku' plugins/tce/agents/*.md` lists `codebase-locator.md` and `thoughts-locator.md`
- [x] `grep -l '^model:' plugins/tce/commands/*.md` prints nothing
- [x] `grep -n 'All six agents' .claude/rules/tce/step-loop.md` prints nothing, and `grep -n 'CLAUDE_CODE_SUBAGENT_MODEL_FORCE' .claude/rules/tce/step-loop.md plugins/tce/README.md` prints a line for each file
- [x] Test: dispatched as above under `--model opus`, `tce:codebase-locator` and `tce:thoughts-locator` each resolve to a `haiku` model ID, and `tce:codebase-analyzer` resolves to the session's `opus` model
- [x] Test: with `CLAUDE_CODE_SUBAGENT_MODEL=haiku` set, `tce:codebase-analyzer` still resolves to the session's `opus` model; with `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` added, it resolves to a `haiku` model ID
- [x] `git diff --stat d98cab4 -- plugins/tle plugins/tsf plugins/tmt .claude/rules/tle.md plugins/tce/scripts plugins/tce/commands/list.md` prints nothing
- [x] `wc -m .claude/rules/tce/step-loop.md` shows it below 40000

#### Manual Verification:

- [x] Reading `.claude/rules/tce/step-loop.md` and the README note: the policy says no agent is pinned and why, names the locators' `haiku`, and gives the precedence and the override with the Claude Code version and date they were observed on; `git show --stat` of the phase commit shows the rules file and the README together — verified by agent, see ## Verification

### Implementation log

- **Status**: ✅ Complete
- **Commit**: `4f5b623` docs(TP-0049c): state the no-pins model policy for tce's agents
- **Did**: the pin bullet in `.claude/rules/tce/step-loop.md` is the settled policy (no pins, no `effort:`, the locators' `haiku`, the precedence with its versions, what was observed and how); a "Which model the agents run on" note below the README's agents table. No agent file changed. No tests added (prompt files); six headless dispatches observed on Claude Code 2.1.330.
- **Issues**: one dispatch beyond the plan's (`codebase-locator` with `sonnet` and the force flag → `claude-sonnet-5-5`), so the README's "the locators included" is observed → kept; concern: every headless `--plugin-dir` dispatch logged a SessionStart hook error, "Plugin option show_setup_reminders isn't set" (exit 1, the run went on) — outside this phase, not fixed; built by a 1.8.0-text implementer, so a second, hash-recording commit follows
- **Verification**: ✅ validate (marketplace, tce, tmt, tle, tsf), ✅ 4 grep criteria, ✅ locators → `claude-haiku-5-5` and analyzer → `claude-opus-5-5` under `--model opus`, ✅ variable alone → `claude-opus-5-5`, with the force flag → `claude-haiku-5-5`, ✅ tle, tsf, tmt, scripts and `list.md` unchanged, ✅ rules file 31401 chars
- **Fix rounds**: 0/3

---

## Phase 5: Release tce 1.9.0

### Overview

One version bump for the whole epic, the Idempotency list brought up to date,
the absorbed tickets and the epic closed, and the two things that need the
human handed over: the tag and the scored eval run.

### Changes Required:

- **Changes**:
  - `plugins/tce/.claude-plugin/plugin.json` and the tce entry of
    `.claude-plugin/marketplace.json`: `1.8.0` → `1.9.0`.
  - `plugins/tce/commands/init.md`, `## Idempotency`: the Plan-stop entry
    reads "(added in tce 1.9.0)" instead of "(added after tce 1.8.0)". No new
    entry.
  - `.claude/rules/tce/project-config.md`: the sentence that says the
    Plan-stop entry names no version.
  - `thoughts/shared/tickets/TP-0045i-concerns-survive-session-break.md`,
    `TP-0045k-step-agent-model-pins.md` and `TP-0049-tce-leaner-workflow.md`:
    the status line becomes `Done` and the updated line today's date; nothing
    else in a ticket is written.
- **Refactored on the way**: nothing.
- **Precedent**: the 1.8.0 release phase of
  `thoughts/shared/plans/2026-11-07-TP-0048-show-the-human-only-what-needs-the-human.md`,
  and TP-0049b's last phase for closing an absorbed ticket.

The tag is handed over, not created: `claude plugin tag` cannot sign inside
the sandbox, and it validates only committed manifests, so the dry run is the
verifier's.

### Success Criteria:

#### Automated Verification:

No unit test applies; the phase's tests are the validate commands and the
eval suite's two model-free checks, whose fixture reads the new version.

- [x] `grep -n '"version": "1.9.0"' plugins/tce/.claude-plugin/plugin.json .claude-plugin/marketplace.json` prints two lines
- [x] `claude plugin validate .` passes
- [x] `claude plugin validate ./plugins/tce`, `./plugins/tmt`, `./plugins/tle` and `./plugins/tsf` pass
- [x] `grep -n 'after tce 1.8.0' plugins/tce/commands/init.md` prints nothing, and `grep -c 'tce 1.9.0' plugins/tce/commands/init.md` prints 1 or more
- [x] `grep -l '^\*\*Status:\*\* Done' thoughts/shared/tickets/TP-0045i-concerns-survive-session-break.md thoughts/shared/tickets/TP-0045k-step-agent-model-pins.md thoughts/shared/tickets/TP-0049-tce-leaner-workflow.md` lists all three files
- [x] `git diff --name-only d98cab4 -- plugins/tce | xargs grep -lE '^## (CRITICAL|What NOT to Do|REMEMBER)'` prints nothing
- [x] `git diff --stat d98cab4 -- plugins/tce/scripts plugins/tce/commands/list.md plugins/tmt plugins/tle plugins/tsf` prints nothing
- [x] `bash evals/selftest.sh` and `evals/run.sh check` exit 0

#### Manual Verification:

- [x] With the bump committed, `claude plugin tag --dry-run ./plugins/tce` exits 0 and names `tce--v1.9.0` — verified by agent, see ## Verification
- [x] Reading `plugins/tce/commands/init.md`'s Idempotency list against `git diff tce--v1.8.0 -- plugins/tce/templates`: every project-config change since 1.8.0 (the Plan-stop sub-field) has its entry, and `git show --stat` of the phase commit shows `.claude/rules/tce/project-config.md` with `init.md` — verified by agent, see ## Verification
- [ ] For the human (the intent's release criterion; the tag is created outside the sandbox): run `git tag -s tce--v1.9.0 <the last commit that changes plugins/tce or .claude-plugin> -m "tce 1.9.0"` — or `claude plugin tag ./plugins/tce` if that commit is HEAD. Pass: `git tag --list 'tce--v*'` shows `tce--v1.9.0` and `git tag -v tce--v1.9.0` verifies the signature
- [ ] For the human (the intent's eval criterion; the scored run is refused inside the sandbox): run `cd /Users/toby/code/work/toby-plugins && evals/run.sh run after-TP-0049c`. Pass: `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md` holds a table between the `run:after-TP-0049c` markers beside `baseline` and `after-TP-0049b`, and a case that scores lower than before has a line explaining it. The score gates nothing

### Implementation log

- **Status**: ✅ Complete
- **Commit**: `31808dc` chore(TP-0049c): release tce 1.9.0
- **Did**: `plugin.json` and the marketplace entry at 1.9.0; `init.md`'s Plan-stop entry reads "added in tce 1.9.0"; the Plan-stop sentence in `.claude/rules/tce/project-config.md`; TP-0045i, TP-0045k and TP-0049 set to Done. No tests added (manifests and prompt files).
- **Issues**: concern: the epic TP-0049 is Done by the plan's decision while two of its own criteria still wait for the human — the tag and the scored eval run `after-TP-0049c` (both handed over in Manual Verification); this repository's profile keeps its 1.8.0 marker, so `work.sh preflight` warns until `/tce:init` restamps it (the plan's decision); built by a 1.8.0-text implementer, so a second, hash-recording commit follows
- **Verification**: ✅ both manifests at 1.9.0, ✅ validate (marketplace, tce, tmt, tle, tsf), ✅ `init.md` greps, ✅ three tickets Done, ✅ no envelope heading in the changed tce files, ✅ scripts, `list.md`, tmt, tle and tsf unchanged, ✅ `evals/selftest.sh`, ✅ `evals/run.sh check`
- **Fix rounds**: 0/3

---

## References

- Original ticket: `thoughts/shared/tickets/TP-0049c-tce-build-and-direct-path.md`
- Intent: `thoughts/shared/intents/2026-11-13-TP-0049c-tce-build-and-direct-path.md`
- Parent: `thoughts/shared/tickets/TP-0049-tce-leaner-workflow.md`
- Absorbed: `thoughts/shared/tickets/TP-0045i-concerns-survive-session-break.md`, `thoughts/shared/tickets/TP-0045k-step-agent-model-pins.md`
- Related research: `thoughts/shared/research/2026-11-23-TP-0049c-tce-build-and-direct-path.md`
- Source discussion: `thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md` (decisions 6 to 11)
- Similar implementation: `thoughts/shared/plans/2026-11-18-TP-0049b-intent-and-planning.md` (the last change to the loop's spans, and the scratch-run method)

## Verification

Baseline: `d99f7b63f86eaf5b02da831eec7c9365c936ea97` (recorded) · suites: ✅ claude plugin validate (marketplace, tce, tmt, tle, tsf), ✅ evals/selftest.sh, ✅ evals/run.sh check

Criteria: ticket — none (no acceptance-criteria section); intent 1-17; plan Phase 1 18-34, Phase 2 35-53, Phase 3 54-65, Phase 4 66-76, Phase 5 77-88. `d98cab4`, the commit the plan's commands name, is an ancestor of the baseline, and no file outside `thoughts/` differs between the two. The scratch runs were headless `claude -p` runs on Claude Code 2.1.330 (session model `claude-opus-5-5`) with `--plugin-dir plugins/tce --setting-sources project` and a `--settings` file of allow rules, in projects built by `evals/fixtures/scaffold.sh typo-fix` under `/tmp/tp0049c-scratch/<case>` (not under `$TMPDIR`, which lies below `~/.claude` and would put the user's `CLAUDE.md` in a parent directory); each run's init event shows `tce@inline`. A run was started detached from the shell call and watched with foreground calls, because a run outlives a 10-minute call; runs A, B, S2 and N were ended by the watcher at the dispatch named below. Dispatches and returns were read from each run's stream (`.git/tce/run-*.jsonl`). Not covered: an interactive session, Branch per ticket, Pull request delivery, a fix round, and a hand-over (no run reached the counts that trigger one). Seen besides: every headless run logged the SessionStart hook error phase 4's log names; one run stalled on an API request and one verifier dispatch outlived the shell call that then still bounded it — both were repeated.

- 1. `commit.md` has no step that runs tests, typecheck or lint; its other steps are intact — met — `plugins/tce/commands/commit.md:21`, items a) to d) at `:34`, `:39`, `:42`, `:49`, message format `:67`
- 2. `implementer.md` asks per phase for the meaningful tests plus typecheck and lint or format, and one commit per phase — met — `plugins/tce/agents/implementer.md:189-195`, `:240`
- 3. Three-phase scratch run: `stage.sh` 3/3, three log blocks, one commit per phase that changes source — met — ran scratch run A (`/tce:implement <intent path>` from position row 8): `stage.sh` printed `progress: 3/3`, `source:   log`; the plan holds three log blocks; `git log --stat` shows `0e35009` (`greet.sh`), `35c7196` (`README.md`), `090b3e6` (`CHANGELOG.md`), each with the plan, and no other commit
- 4. The loop continues an implementer across phases — met — run A's stream: one `tce:implementer` dispatch (`phase: 1`, `phases: 3`) returned "Phases 1-3 of 3 complete — 3 commits", and the next dispatch was `tce:verifier`
- 5. A run interrupted between two phases resumes at the next unlogged phase in a new session — met — ran scratch run B (phase 1 built, logged and committed by hand; `stage.sh` `1/3`): the new session's first dispatch carried `phase: 2`, its return said "Phases 2-3 of 3 complete — 2 commits"
- 6. Small-intent scratch run: no researcher, planner or challenger; a plan of at most two phases with log, `## Verification` and Closeout; a dossier; `stage.sh` and `/tce:list` report the ticket — met — ran scratch run S1 (`/tce:work TP-0001`), see 48
- 7. A Small intent that needs more than two phases: nothing written, the researcher dispatched in the same run, a re-run on the full path — met — ran scratch run N, see 51
- 8. `/tce:quickfix` takes the direct path; its resume line still names `/tce:work <intent path>` — met — ran scratch run S2, see 50; `plugins/tce/commands/quickfix.md:100`, `:105`
- 9. The verifier and the presenter complete with `research: none` — met — run S1, see 49
- 10. `scripts/stage.sh`, `commands/list.md` and the implementation log's format are unchanged — for you to check — ran `git diff --stat d98cab4 -- plugins/tce/scripts plugins/tce/commands/list.md`: nothing; the log block's seven field names and their order are the same at `d98cab4` and at head (`plugins/tce/agents/implementer.md:218-224`), and `stage.sh` read the logs of runs A, B and S1. The gate returned "not met": the value of the `**Commit**` line changed from "`abc1234` <subject>" to the subject alone (`:220`) — the plan's decision "The log's Commit line holds the phase commit's subject, without a hash"
- 11. Every agent with a model or effort setting is proven on a real dispatch; `CLAUDE.md` states the policy — met — ran five dispatches under `--model opus`, see 72 and 73 (the two locators are the only agents with a setting other than `inherit`); `.claude/rules/tce/step-loop.md:308-337`
- 12. A concern returned before a session break appears in the dossier written after the resume — met — ran scratch run C, see 64
- 13. The touched files carry no `## CRITICAL`, `## What NOT to Do` or `## REMEMBER` section — met — ran the grep over the 27 files outside `thoughts/` changed since the baseline: nothing
- 14. Every rule whose span the ticket changes is updated in the same commit — met — `git show --stat` per phase commit: `bc0d57d` carries `step-loop.md` and `project-config.md`, `f53a314` `step-loop.md`, `94cbe52` `step-loop.md` and `CLAUDE.md`, `4f5b623` `step-loop.md`, `31808dc` `project-config.md`, each with the files of the span it changed (31, 53, 65, 76, 86)
- 15. The eval suite has been re-run and recorded beside the baseline and the run after TP-0049b — for you to check — `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md` has the markers `run:baseline-no-git`, `run:baseline` and `run:after-TP-0049b` (`:77`, `:93`, `:109`) and none for `after-TP-0049c`
- 16. Release: one bump in both manifests, the Idempotency list covers the epic's config additions, the tag dry run passes, the tag command is handed over — met — `plugins/tce/.claude-plugin/plugin.json:3`, `.claude-plugin/marketplace.json:15`; `plugins/tce/commands/init.md:820-825` (86); ran `claude plugin tag --dry-run ./plugins/tce`: exit 0, `Tag:     tce--v1.9.0`; the command is in "For you to check" (87)
- 17. Both validate commands pass — met — ran both: "Validation passed", exit 0
- 18. `claude plugin validate .` passes — met — ran it: exit 0
- 19. validate for tce, tmt, tle, tsf passes — met — ran all four: exit 0
- 20. `grep -c '^### [a-h][)]'` on `commit.md` prints 4, `Run the project's` nothing — met — ran both: `4`, nothing
- 21. No `pre-commit checks` in `commit.md` and the README — met — ran the grep: nothing
- 22. No envelope heading in `implementer.md` — met — ran the grep: nothing
- 23. No `do not re-read source files`, `commit the plan once`, `once per phase` in `implementer.md` — met — ran the grep: nothing
- 24. No `agent per phase`, `phase per dispatch` in `implement.md` and the README — met — ran the grep: nothing
- 25. No `one implementer dispatch` in the plan template, no `item h)` in `project-config.md` — met — ran both greps: nothing
- 26. `git diff --stat d98cab4 -- plugins/tce/scripts plugins/tce/commands/list.md` prints nothing — met — ran it: nothing
- 27. `bash evals/selftest.sh` and `evals/run.sh check` exit 0 — met — ran both: "selftest: passed", "check: ok (5 cases, 19 graders per suite)", exit 0
- 28. Both rules files below 40000 characters — met — ran `wc -m`: 31401 and 15982
- 29. Reading `commit.md`: no step runs checks; staged-files review, TODO item, ticket state, branch check and message format intact (MANUAL) — met — read the file at head: `plugins/tce/commands/commit.md:21-28`, `:34-65`, `:67-90`; in runs A, B, S1 and S2 every phase commit landed through `tce:commit`
- 30. Reading `implementer.md`: meaningful tests plus typecheck and lint or format per phase, one commit per phase; the log block's seven field names in the same order (MANUAL) — met — read the file at head: `plugins/tce/agents/implementer.md:189-202`, `:240-246`; ran `git show d98cab4:plugins/tce/agents/implementer.md` against head: Status, Base commit, Commit, Did, Issues, Verification, Fix rounds in both (`:218-224`)
- 31. Phase 1's commit against both rules files (MANUAL) — met — ran `git show --stat bc0d57d`: `step-loop.md` and `project-config.md` with `implementer.md`, `commit.md`, `work-loop.md`, `work-dispatch.md`, `implement.md`, the README, the plan template and `planner.md`
- 32. Scratch run A: `3/3`, three log blocks, exactly one commit per phase that changes a file outside `thoughts/` (MANUAL) — met — see 3
- 33. Scratch run A's stream: fewer `tce:implementer` dispatches than phases, or a "Handing over" return (MANUAL) — met — one dispatch for three phases, see 4
- 34. Scratch run B: the first `tce:implementer` dispatch carries `phase: 2`, phase 1's files are not changed again (MANUAL) — met — the payload carried `phase: 2`, `phases: 3` and no `base-commit:`; the two new commits (`23d13ca`, `2b8712c`) change `README.md` and `CHANGELOG.md`, not `greet.sh`
- 35. `claude plugin validate .` passes — met — ran it: exit 0
- 36. validate for tce, tmt, tle, tsf passes — met — ran all four: exit 0
- 37. `stage.sh` on a plan whose first phase's log holds only the base commit prints `0/2` and `source:   log` — met — ran it on the fixture: `progress: 0/2`, `source:   log`
- 38. `grep -c '^[|] 1[01] [|]'` on `work-dispatch.md` prints 2 — met — ran it: `2` (`plugins/tce/references/work-dispatch.md:80-81`)
- 39. `mode: direct` in `implementer.md`, `work-loop.md`, `work-dispatch.md` — met — ran it: 9, 2 and 4 lines
- 40. `research: none` in `implementer.md`, `verifier.md`, `presenter.md`, `work-dispatch.md` — met — ran it: 5, 4, 2 and 4 lines
- 41. `Not small` in `implementer.md`, `work-loop.md`, `agent-returns.md` — met — ran it: 2 lines each
- 42. `grep -c '/tce:work <intent path>'` on `quickfix.md` prints 2 or more — met — ran it: `2`
- 43. No `TP-0049c acts on it` in `step-loop.md` — met — ran the grep: nothing
- 44. No envelope heading in `verifier.md`, `implementer.md`, `presenter.md`, `quickfix.md`, `intent.md` — met — ran the grep: nothing
- 45. `git diff --stat d98cab4 -- plugins/tce/scripts plugins/tce/commands/list.md` prints nothing — met — ran it: nothing
- 46. `bash evals/selftest.sh` and `evals/run.sh check` exit 0 — met — ran both: exit 0
- 47. `step-loop.md` below 40000 characters — met — ran `wc -m`: 31401
- 48. Scratch run S1: no researcher, planner or challenger; a plan of at most two phases with log, verification and Closeout; a dossier; `stage.sh` `n/n`, `source:   log`; `/tce:list include closed` lists TP-0001 (MANUAL) — met — ran `/tce:work TP-0001` on a ticket with a Small intent: the stream's dispatches were `tce:implementer` (`mode: direct`), `tce:verifier` twice, `tce:presenter`; the plan has one phase, its log block, `## Verification` (7/7) and the Closeout; `thoughts/shared/dossiers/2026-11-23-TP-0001-fix-greeting-typo.md` exists; `stage.sh TP-0001` printed `progress: 1/1`, `source:   log`; a headless `/tce:list include closed` printed the row `TP-0001 | … | Done | ✓ | – | ✓ | ✓ | Small` (Intent, Research, Plan, Implementation)
- 49. Scratch run S1: the verifier dispatches and the presenter dispatch carry `research: none` and return `done` (MANUAL) — met — all three payloads carried `research: none`; the returns were `done` with `step: verify`, `step: dossier` and `step: present`
- 50. Scratch run S2: the first dispatch after the intent is `tce:implementer` with `mode: direct`, no researcher; the resume line unchanged (MANUAL) — met — ran `/tce:quickfix Fix the typo in the greeting …`: after `tce:intent` and the intent's commit the first dispatch was `tce:implementer` with `research: none`, `mode: direct` and a `base-commit:`; it committed the plan alone, then one phase; the next dispatch was `tce:verifier` (run ended there); the two resume lines read the same at `d98cab4` (`:89`, `:94`) and at head (`plugins/tce/commands/quickfix.md:100`, `:105`)
- 51. Scratch run N: "Not small" with `artifact: none`, nothing written, a researcher dispatch in the same run, and a new run starting with the planner once research is committed (MANUAL) — met — ran `/tce:work <intent path>` on a Small intent of three dependent steps: the implementer returned `artifact: none`, "Not small: needs three phases (the migration, the reader, the removal) …  Nothing written."; `git status --porcelain` and `ls thoughts/shared/plans` printed nothing when the next dispatch, `tce:researcher`, appeared in the same run; after a research document was committed by hand, a new run's first dispatch was `tce:planner` with `mode: write`
- 52. The five lanes' row numbers match the table in `work-dispatch.md` (MANUAL) — met — read the lanes against `plugins/tce/references/work-dispatch.md:69-81`: `research.md:38-49` (start 11 and 10), `plan.md:40-54` (start 9 and 8; otherwise 11, 10, 7 to 3, 2, 1), `implement.md:46-63` (start 10, 8 to 3; otherwise 9 and 11, 2, 1), `work.md:42-48`, `quickfix.md:72-86` (row 10); runs S1, S2 and N started at row 10, runs A and B at rows 8 and 7
- 53. Phase 2's commit against `step-loop.md` (MANUAL) — met — ran `git show --stat f53a314`: `step-loop.md` with `work-loop.md`, `work-dispatch.md`, the five lane commands, `agent-returns.md`, `implementer.md`, `verifier.md` and `presenter.md`
- 54. `claude plugin validate .` passes — met — ran it: exit 0
- 55. validate for tce, tmt, tle, tsf passes — met — ran all four: exit 0
- 56. Two plans that differ only in a Concerns section give byte-identical `stage.sh` records — met — ran `stage.sh` on both fixtures: `diff` printed nothing (`progress: 1/2`, `source:   log` in both)
- 57. `Concerns` in the research and plan templates, `researcher.md`, `planner.md`, `verifier.md` — met — ran it: 2, 3, 3, 2 and 2 lines
- 58. `concern:` in `implementer.md` and `verifier.md` — met — ran it: 4 lines and 1 line
- 59. The dossier template's diff has no `Criteria met [n]` line — met — ran it: `0`
- 60. No `five spans` in `CLAUDE.md`, no `Five same-commit spans` in `step-loop.md` — met — ran both greps: nothing (`CLAUDE.md:44`, `.claude/rules/tce/step-loop.md:339` say six)
- 61. Scripts, `list.md` and the compliance checker unchanged since `d98cab4` — met — ran the `git diff --stat`: nothing
- 62. `bash evals/selftest.sh` and `evals/run.sh check` exit 0 — met — ran both: exit 0
- 63. `step-loop.md` below 40000 characters — met — ran `wc -m`: 31401
- 64. Scratch run C: the dossier of the new session lists the hand-seeded research concern although the dossier dispatch carried `concerns: none` (MANUAL) — met — in run A's project, with three phases logged, a line was added under `## Concerns` in the research document and committed; one session verified and was ended; the next session's first dispatch was `tce:verifier` with `mode: dossier` and `concerns: none`, and the dossier it wrote lists under `## Concerns`: "Two web sources on changelog conventions were blocked by the sandbox …"; the presenter counted "1 concern"
- 65. Phase 3's commit: every file of the Concerns span in one commit (MANUAL) — met — ran `git show --stat 94cbe52`: `step-loop.md` and `CLAUDE.md` with `agent-returns.md`, `researcher.md`, the research template, `planner.md`, the plan template, `implementer.md`, `verifier.md`, the dossier template, `work-loop.md` and `work-dispatch.md`
- 66. `claude plugin validate .` passes — met — ran it: exit 0
- 67. validate for tce, tmt, tle, tsf passes — met — ran all four: exit 0
- 68. No `model:` or `effort:` line added or removed under `plugins/tce/agents` — met — ran the `git diff … | grep`: nothing
- 69. No `effort:` line; eleven `model: inherit` files; `model: haiku` in the two locators — met — ran the three greps: nothing, 11, `codebase-locator.md` and `thoughts-locator.md`
- 70. No `model:` in a tce command — met — ran the grep: nothing
- 71. No `All six agents` in `step-loop.md`; `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` in `step-loop.md` and the README — met — ran both: nothing; 2 lines and 1 line (`plugins/tce/README.md:460`)
- 72. Under `--model opus` both locators resolve to a `haiku` model, `codebase-analyzer` to the session's model — met — ran three one-line headless dispatches (Claude Code 2.1.330, session `claude-opus-5-5`); `message.model` in each sub-agent's transcript: `tce:codebase-locator` and `tce:thoughts-locator` `claude-haiku-5-5`, `tce:codebase-analyzer` `claude-opus-5-5`
- 73. `CLAUDE_CODE_SUBAGENT_MODEL=haiku` alone leaves `codebase-analyzer` on the session's model; with `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` it runs on `haiku` — met — ran both dispatches: `claude-opus-5-5` with the variable alone, `claude-haiku-5-5` with the force flag added
- 74. tle, tsf, tmt, `tle.md`, scripts and `list.md` unchanged since `d98cab4` — met — ran the `git diff --stat`: nothing
- 75. `step-loop.md` below 40000 characters — met — ran `wc -m`: 31401
- 76. Reading the policy in `step-loop.md` and the README note; the phase commit shows both (MANUAL) — met — read both at head: `.claude/rules/tce/step-loop.md:308-337` (no pin and why, the locators' `haiku`, the precedence since 2.1.251 and the override since 2.1.257, read and observed on 2026-11-23 on 2.1.330), `plugins/tce/README.md:455-464`; ran `git show --stat 4f5b623`: both files; the observations it records were reproduced (72, 73)
- 77. `"version": "1.9.0"` prints two lines — met — ran it: `.claude-plugin/marketplace.json:15`, `plugins/tce/.claude-plugin/plugin.json:3`
- 78. `claude plugin validate .` passes — met — ran it: exit 0
- 79. validate for tce, tmt, tle, tsf passes — met — ran all four: exit 0
- 80. No `after tce 1.8.0` in `init.md`; `tce 1.9.0` once or more — met — ran both: nothing, `1`
- 81. TP-0045i, TP-0045k and TP-0049 are `Done` — met — ran the grep: all three files listed
- 82. No envelope heading in any tce file changed since `d98cab4` — met — ran it: nothing
- 83. Scripts, `list.md`, tmt, tle and tsf unchanged since `d98cab4` — met — ran the `git diff --stat`: nothing
- 84. `bash evals/selftest.sh` and `evals/run.sh check` exit 0 — met — ran both: exit 0
- 85. `claude plugin tag --dry-run ./plugins/tce` exits 0 and names `tce--v1.9.0` (MANUAL) — met — ran it: exit 0, "Dry run — would create tag tce--v1.9.0 at HEAD"
- 86. `init.md`'s Idempotency list against the template diff since 1.8.0; the phase commit shows `project-config.md` with `init.md` (MANUAL) — met — ran `git diff tce--v1.8.0 -- plugins/tce/templates`: only `profile.md` — the `Plan stop` sub-field, the `Plan shows` and `Sample` values and two reworded sentences; `plugins/tce/commands/init.md:820-825` adds the line and offers the two values; ran `git show --stat 31808dc`: both files
- 87. The human creates and verifies the signed tag `tce--v1.9.0` (MANUAL) — for you to check — `git tag --list 'tce--v*'` ends at `tce--v1.8.0`; signing needs the personal key outside the sandbox
- 88. The human runs the scored eval run `after-TP-0049c` (MANUAL) — for you to check — see 15; the scored run grants Bash, which the sandbox refuses, and writes the results document

For you to check:
- 87. Create the release tag — run `cd /Users/toby/code/work/toby-plugins && git tag -s tce--v1.9.0 31808dc -m "tce 1.9.0"` (`31808dc` is the last commit that changes `plugins/tce` or `.claude-plugin`; HEAD is a later docs commit, so `claude plugin tag` cannot be used); pass looks like `git tag --list 'tce--v*'` showing `tce--v1.9.0` and `git tag -v tce--v1.9.0` verifying the signature. It needs your signing key, which the sandbox denies. If a fix round changes a plugin file after this, the commit to tag changes with it.
- 15, 88. Run the scored eval run — run `cd /Users/toby/code/work/toby-plugins && evals/run.sh run after-TP-0049c` in a terminal outside the sandbox; pass looks like a table between `run:after-TP-0049c` markers in `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md`, beside `baseline` and `after-TP-0049b`, with a line explaining any case that scores lower. The score gates nothing. The run grants Bash, which the sandbox refuses, and takes about an hour.
- 10. Confirm that the log's `**Commit**` line may hold the subject without the hash — nothing to run: `stage.sh` and `list.md` are unchanged and the log's seven fields and their order are the same, but the gate reads the changed value of that one line as a change of the log's format, which the intent's criterion rules out. Pass looks like you accepting the plan's decision ("The log's Commit line holds the phase commit's subject, without a hash"); otherwise the hash needs its second commit again, which the intent's "one commit per phase" removes. It is a decision between two of the intent's own lines.

## Implementation Closeout

- **Plan-compliance gate**: Suites green. Gate: 29 met, 2 not met, 34 cannot verify, 23 manual; 53 of those 59 settled by runs, 4 left for the human. Criteria met 84/88.
- **Manual verification**: pending: 87 — create and verify the signed tag `tce--v1.9.0` on `31808dc`; 15, 88 — run the scored eval run `after-TP-0049c` outside the sandbox; 10 — confirm that the log's `**Commit**` line may hold the subject without the hash
- **Merge reference**: direct: main @ c9c2051
- **Ticket**: TP-0049c → Done once the items above are checked
