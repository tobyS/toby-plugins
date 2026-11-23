---
date: 2026-11-23T11:11:25Z
git_commit: 27ce0e681c5f05a020c5cd59469ef6df7fbcb3d5
branch: main
repository: toby-plugins
topic: "TP-0049c: tce — one implementer, tests once in full, a direct path for Small"
tags: [research, codebase, tce, implementer, commit, work-loop, work-dispatch, verifier, presenter, quickfix, model-pins, effort, concerns, release]
status: complete
last_updated: 2026-11-23
---

# Research: TP-0049c — one implementer, tests once in full, a direct path for Small

**Date**: 2026-11-23T11:11:25Z
**Git Commit**: 27ce0e681c5f05a020c5cd59469ef6df7fbcb3d5
**Branch**: main
**Repository**: toby-plugins

## Research Question

What exists today, and where, for the changes TP-0049c's intent agrees
(`thoughts/shared/intents/2026-11-13-TP-0049c-tce-build-and-direct-path.md`):
one implementer that continues through a plan's phases, checks that run once in
full, one commit per phase, a direct path for `size: Small` intents,
`/tce:quickfix` on that path, model and effort settings for the agents,
concerns on disk, plain prompts in the touched files, and the epic's one
release. The intent's eleven "Questions for research" are answered in
"Answers to the intent's questions for research" below.

All paths are relative to the repository root. References are `path:line` at
commit `27ce0e6`; `main` is 43 commits ahead of `origin/main`, so a permalink
at this commit would not resolve.

## Summary

- **The implementer is written for exactly one phase per dispatch**, in seven
  places of `plugins/tce/agents/implementer.md` and in the loop
  (`work-loop.md:318-321`), the README and two command descriptions. Its state
  handling, its fix-round counters and the log are all keyed to a phase, not to
  a dispatch, and `stage.sh` counts log blocks, not phases by number.
- **A fresh phase runs the profile's test, typecheck and lint commands at least
  twice** — implementer step 4 (`implementer.md:127-128`) and `/tce:commit`'s
  items b) to d) (`commit.md:31-43`) — and the verifier runs all of them again
  (`verifier.md:71-73`). The second commit per phase exists because a commit
  cannot contain its own hash and amending is forbidden
  (`implementer.md:152-158`, `:29`); `stage.sh` never reads the `**Commit**`
  line.
- **Nothing reads the intent's `size:` today.** The position table
  (`work-dispatch.md:61-72`) has ten first-match rows; a Small intent without
  research matches row 10 (research). A plan without a log matches row 8
  (presentation, then the plan stop), whoever wrote it.
- **`research:` is an unconditional path in five agents' payloads** (planner,
  plan-challenger, presenter, implementer, verifier). Only the presenter's
  chain says "(when given)" (`presenter.md:75`); the verifier and the
  implementer read the research unconditionally and have no `none` variant.
- **Concerns live on disk only in the dossier**, which the verifier writes from
  the `concerns:` the orchestrator carried in its conversation plus the phase
  logs' unresolved `**Issues**` lines (`verifier.md:150-152`). Researcher,
  planner, challenger and verifier concerns have no document site today; the
  challenger and the presenter have read-only tools.
- **Eleven tce agents are `model: inherit`, the two locators `model: haiku`;
  no file anywhere under `plugins/` has an `effort:` line.** The current docs
  list both `model` and `effort` as supported plugin-agent fields and put the
  agent definition's `model` above `CLAUDE_CODE_SUBAGENT_MODEL` (since
  v2.1.251), which contradicts `.claude/rules/tle.md:110-113` and
  `plugins/tle/README.md:136`. In this research run, on Claude Code 2.1.329,
  both `haiku` locators resolved to `claude-haiku-5-5` while every `inherit`
  agent ran on the session's `claude-fable-5-2`.
- **No documented signal tells a Fable- or Opus-class sub-agent how full its
  context is.** Sub-agents auto-compact (about 967K tokens on a 1M window);
  `maxTurns` and `autoCompactWindow` are supported plugin-agent fields.
- **The release starts from tce 1.8.0** in both manifests. Since the
  `tce--v1.8.0` tag, the project config gained one thing: the `**Plan stop:**`
  sub-field of `## Presentation`, whose Idempotency bullet already exists
  without a version (`init.md:820-825`).

## Detailed Findings

### 1. The implementer today (`plugins/tce/agents/implementer.md`, 230 lines)

**Frontmatter** (`:1-6`): `name`, `description`, `disallowedTools:
AskUserQuestion`, `model: inherit`. The description says "implements exactly
one phase of an approved tce plan — changes, the phase's Automated checks with
a bounded fix loop, the plan's implementation log and the phase commit — or,
in fix mode, fixes what the verifier found."

**One phase per dispatch** is stated at `:3` (description), `:9` ("Your job is
**one phase**"), `:12` ("The orchestrator dispatches you once per phase"),
`:20` (the `## CRITICAL` heading), `:23` ("DO NOT implement more than the phase
you were given"), `:216` and `:226`.

**Payload** (`:32-54`, mirrored at `work-dispatch.md:132-139`): the common
block, `intent:`, `research:`, `plan:`, `mode:` (`phase` or `fix`),
`research-baseline:` ("the commit the research was written at, resolved by the
orchestrator (`baseline.sh`), or `none`"), on `phase` also `phase:` (N, or
`first-incomplete` for a legacy sidecar), `phases:` (M) and — "only while the
plan records no `**Base commit**`" — `base-commit:`; on `fix` `findings:`;
optionally `note:`.

**"Every mode starts the same way"** (`:56-76`):

- The chain read (`:58-60`): "`profile:` and `tickets:`, then the **ticket**
  (unless `ticket: none`) → the **intent** → the **research** → the **plan**,
  without limit/offset." The research is read unconditionally.
- The re-read ban (`:60-62`), verbatim: "These documents ARE your context: do
  not re-read source files the research already analyzed, or files the plan
  references just to "understand" them." It is followed by the three cases in
  which a file is read anyway (`:62-64`) and a limit on spawning a locator or
  analyzer (`:65-66`).
- The repository state check (`:69-76`): with a `research-baseline:` SHA other
  than HEAD, `git diff --stat <research-baseline>..HEAD` and spot-verification
  of what the research and the plan claim about changed files. "With
  `research-baseline: none`, treat the research as potentially stale and
  spot-verify the claims you actually rely on." Today `none` therefore means
  "the baseline could not be resolved", not "there is no research".

**"Running checks"** (`:78-85`): every check runs "with the Bash tool's maximum
timeout, and its output redirected to a file under the `tce/` directory inside
the repository's git directory", never in the background. The verifier has the
same paragraph (`verifier.md:58-67`).

**`mode: phase`** (`:87-158`):

- Step 0 (`:89-95`) — a stray uncommitted plan edit ("an earlier dispatch was
  interrupted before its last plan commit") is committed alone through
  `tce:commit` before anything else. This step exists because of the second
  commit (see "Historical Context").
- Step 1 (`:96-116`) — the log state of the given phase: legacy sidecar
  (`:98-107`); already complete → "change nothing and return `done` with the
  logged commit" (`:108-109`); Partial or Blocked → continue from the log, and
  at `Fix rounds` `3/3` return `needs decision` without changing anything
  (`:110-114`); no log → fresh, and "On phase 1, append its log block now with
  `**Base commit**` set to `base-commit:` (the gate diffs from it)"
  (`:115-116`).
- Step 2 (`:117-120`) — the ticket's start transition on phase 1, committed
  with the phase; skipped on `ticket: none`.
- Step 3 (`:121-126`) — the changes; an unresolvable mismatch logs the phase
  Blocked and returns `blocked` with a three-part `blocked-on:`.
- Step 4 (`:127-128`), verbatim: "**Verify.** Run the phase's Automated
  criteria and the profile's test, typecheck and lint commands (see "Running
  checks")."
- Step 5 (`:129-134`) — "**Fix loop — at most 3 rounds.**" The counter is
  `- **Fix rounds**: n/3` in the phase's log; after the third failing round the
  phase is logged Partial and the return is `needs decision`.
- Step 6 (`:135-150`) — ticks the Automated items and writes the log block.
  The file owns the format (`:13-14`). Its lines (`:140-150`): `**Status**`
  (Complete, Partial or Blocked, each with its glyph), `**Base commit**` (first
  phase's log only), `**Commit**` ("`abc1234` <commit subject per the
  project's commit convention>"), `**Did**`, `**Issues**` ("[none | issue
  description → resolution applied]"), `**Verification**`, `**Fix rounds**:
  n/3`.
- Step 7 (`:152-158`), verbatim: "**Commit** through the Skill tool — invoke
  `tce:commit`, staging the phase's files, the plan, and the ticket file if its
  status changed (skip when `ticket: none` — there is no ticket file). It runs
  the project's full pre-commit checklist and commits only when it is green.
  Put the resulting hash on the log's `**Commit**` line and commit the plan
  once more (a docs-only commit). If the commit workflow would ask anything
  (its branch check) or fails, return `blocked` with what it said."

**`mode: fix`** (`:160-173`): step 0 of phase mode, then the plan's
`## Verification` and the `findings:`; "Fix exactly the failing items";
increments `- **Final fix rounds**: n/3` in the **last** phase's log; re-runs
the affected checks; updates the `**Did**`/`**Issues**` lines of the touched
phases; commits through `tce:commit`.

**Return** (`:175-211`): reads `agent-returns.md` in full; `step:` is
`implement` or `fix`; the summary carries `Phase N/M`, the commit, the fix
rounds and the tests added (`:202-207`). Statuses: `done` / `done with
concerns` ("a deviation from the plan you resolved, a flaky check"), `needs
decision` (fix loop exhausted), `blocked`. `progress:` is not a return field;
it is a line of `stage.sh`'s record.

**Envelope**: `## CRITICAL: …` (`:20`, eight `DO NOT` bullets `:22-29`, one
`ONLY` bullet `:30`), `## What NOT to Do` (`:213`, eight `Don't` bullets
`:215-222`), `## REMEMBER: The log is the run's memory` (`:224`).

### 2. `/tce:commit` today (`plugins/tce/commands/commit.md`, 109 lines) and its callers

**Frontmatter** (`:1-4`): `description: Commit the current session's changes
with pre-commit checks (tests/typecheck/lint from the project profile) and a
commit message in the project's configured convention.` and `allowed-tools:
Bash(${CLAUDE_PLUGIN_ROOT}/scripts/branch.sh:*)`. No
`disable-model-invocation` (a delegation target, `.claude/rules/tce/overview.md`).

**"Project context"** (`:10-20`) is written around the checks: "The project's
actual test, typecheck, and lint commands live in … `profile.md`" (`:12-14`),
"**Before running the checks below, read … `profile.md`**" (`:16-17`), and a
fallback to detected tooling when the profile is missing (`:18-20`).

**"Pre-Commit Checklist"** (`:22-76`), items a) to h):

- a) `:26-29` — "Determine commit type": a docs-only commit ("only
  documentation changes (`.md` files)") skips b), c) and d); a code commit runs
  them. This distinction has no other use inside `commit.md`.
- b) `:31-33` — all tests pass; c) `:35-38` — typecheck, with a note; d)
  `:40-43` — lint/format, with the note "Linters often auto-fix style issues.
  Review the changes they make before staging."
- e) `:45-48` — review staged files; f) `:50-51` — TODO items; g) `:53-58` —
  ticket state per `tickets.md`; h) `:60-76` — the branch check
  (`branch.sh check`), which warns and asks in prose.

**"Commit Message Format"** (`:78-101`) reads the profile's `## Commit
convention`; **"Important"** (`:103-109`) holds the no-push rule and the
ticket-file-in-the-same-commit rule.

Every mention of tests, typecheck or lint in the file: `:2`, `:13`, `:19`,
`:28`, `:31-33`, `:35-38`, `:40-43`.

**References to the checklist by letter**: `.claude/rules/tce/project-config.md:71`
names the branch check "pre-commit item h)"; so do historical plans (TP-0031,
TP-0045c, TP-0045f).

**Callers of `tce:commit`** (27 hits under `plugins/tce/`):

- Step agents, through the Skill tool: `implementer.md:91` (stray plan edit),
  `:152` (phase commit), `:173` (fix); `researcher.md:205`; `planner.md:197`,
  `:224`, `:237`; `verifier.md:134` (plan after verification), `:153`
  (dossier).
- Commands and the loop, in prose: `intent.md:418`, `:564`;
  `design_explore.md:367`; `work-loop.md:368` (Step 10 from row 1), `:389`
  (Step 11), `:413` (Step 12), `:441` (standing rules).
- Mentions without invocation: `refresh.md:231`, `init.md:49`, `:303`, `:741`;
  `templates/tce/profile.md:56`, `:75`, `:100`; `scripts/branch.sh:25`;
  `README.md:250`, `:447`, `:456`.

Most of these call it for a "docs-only commit" — a term that today selects the
skip of b) to d) and also names the commit type.

### 3. The loop: Steps 7 to 9, the position table, resume

**Step 7** (`plugins/tce/references/work-loop.md:310-321`). Point 1 greps the
research document's `git_commit:` line and runs `baseline.sh <git_commit>
<research-path>`; its `baseline:` goes to every implementer dispatch as
`research-baseline:` ("or `none` on `source: none`"). Point 2, verbatim: "For
each phase `k + 1` to `N`, dispatch `tce:implementer` with `mode: phase`. When
the plan has no `**Base commit**` yet (grep), first run `git rev-parse HEAD`
and pass it as `base-commit:`. After each return, re-run `stage.sh`; continue
only when `progress:` moved."

Step 7 names no branch for "progress did not move". What applies is Step 4's
generic return handling (`work-loop.md:205-216`): unreadable → one retry, then
`blocked`; the artifact check; "`blocked`, or `needs decision` outside
planning → render it per `work-dispatch.md` and stop"; "`done with concerns` →
keep the concerns for the dossier and continue."

**Step 8** (`:323-337`). Point 1 resolves the gate's base: the plan's first
`**Base commit**` (grep), then a legacy `.status.md`, then — ticket runs only —
the parent of the first commit whose message names the ticket ID; then
`baseline.sh <base> <plan-path>`; "With no base at all, or on `source: none`,
stop as `blocked`". Point 2 dispatches the verifier. Point 3: on `needs
decision`, the last phase's `Final fix rounds` below 3/3 → implementer `mode:
fix`, then verify again; at 3/3 → stop.

**Step 9** (`:339-342`): "Dispatch `tce:verifier` with `mode: dossier` and the
run's concerns."

**Step 11 point 4** (`:390-396`) dispatches the presenter with `kind: dossier`
"and the research document as `research:`".

**Invariants** (`:58-84`): one agent per step in the foreground (1); artifacts
by path, and the orchestrator reads "only what the position table names, the
agents' returns, and the ticket (for a ticketless intent: the intent)" (2);
the orchestrator's only writes are the Closeout, the confirmed Manual ticks,
the ticket's done transition, the delivery and the standing rules (3);
"`done with concerns` never stops the run" (4); position re-derived from disk
after every step (6).

**The position table** (`plugins/tce/references/work-dispatch.md:61-72`),
first match (`:30-31`); rows 1, 5 and 7 are abridged here:

| # | When | Next step |
|---|---|---|
| 1 | Closeout's Merge reference says `undelivered:` | delivery, then rewrite the line, re-derive |
| 2 | Closeout's Manual verification says `verified by agent` or `confirmed by user` | report done, stop |
| 3 | Closeout's Manual verification says `pending:` | Step 12 |
| 4 | a dossier exists | delivery, then closeout |
| 5 | `k/N` with `k = N`, `## Verification` exists, no `— not met —` line, no failed suite | dossier |
| 6 | `k/N` with `k = N` | verify |
| 7 | `k/N` with `k < N`, or `source: sidecar` | implement |
| 8 | plan exists, `source: unknown` | presentation, then the plan stop |
| 9 | research exists, no plan | plan |
| 10 | no research | research |

**Signals** (`:38-56`): `stage.sh`'s `research:`, `plan:`, `progress:`,
`source:`; `ticket.sh` (a dossier path); greps in the plan (`^## Verification`,
the `suites:` line, `— not met —`, the Closeout's two lines, `\*\*Base
commit\*\*`, `Final fix rounds`, `^## Questions for you`); the research's
`git_commit:` line; the intent's `design:` line; the profile's **Plan stop**
line. "Reading these lines is how the orchestrator reads the documents — never
their body" (`:58-59`). The intent's `size:` line is not a signal.

**Bounds** (`:150-155`): challenger → planner 3 rounds, in the run; brief
check 1 round, in the run; "a phase's own fix loop | 3 rounds | the phase's
log, `Fix rounds: n/3` — the implementer's"; "verifier → implementer `fix` | 3
rounds | the last phase's log, `Final fix rounds: n/3`". "Both on-disk counts
survive a re-run" (`:160-163`).

**Resume** (`:165-178`): only the planner is resumed with `SendMessage`;
"Every other step is a fresh dispatch." A phase logged Blocked or Partial "is
not done, so row 7 sends the implementer back to it" (`:78-79`).

**How today's table treats the direct path's states** (derived from the rows
and from `stage.sh`, not stated in any file):

- Small intent, no research, no plan → row 10 (research). A new row for this
  state is a subset of row 10's condition, so in a first-match table it sits
  before row 10, and its signal is an intent frontmatter line the orchestrator
  does not read yet.
- No research, a plan without any log block → `source: unknown` → row 8:
  presenter `kind: brief` and challenger `mode: brief`, both of which take
  `research:`; then the plan stop per the profile. In the `/tce:implement`
  lane row 8 without a `## Questions for you` section is "treated as approved —
  go straight to Step 7" (`commands/implement.md:44-49`); `/tce:quickfix`
  never stops for approval.
- No research, a plan with at least one log block → rows 7 to 1 exactly as for
  any plan; none of these rows reads `research:`. Step 7 point 1, Step 11
  point 4 and the payloads still name the research document.
- "Not small" returned and nothing written → the disk state is identical to
  the first bullet until a research document is committed; from then on row 9
  (research exists, no plan) matches.

**Row numbers are referenced** in the lanes (`research.md:38-47`,
`plan.md:40-51`, `implement.md:43-56`, `quickfix.md:69`), in `work-loop.md`
(`:307-308` row 8, `:366-369` row 1, `:400-401` row 3), in
`work-dispatch.md:74-82` and in `.claude/rules/tce/step-loop.md` (row 8,
row 1). TP-0045c inserted a new first row and renumbered rows 1–9 to 2–10.

### 4. `research:` in the payloads, and what each consumer does with it

`work-dispatch.md:104-143` gives `research: <path>` to the planner (all four
modes), the plan-challenger (both modes), the presenter (on `brief`, `delta`
and `dossier`), the implementer (both modes) and the verifier. The only field
with a documented `none` value is `ticket:` / `ticket-file:` (`:90-102`) and
`parent:`.

- **Verifier** (`plugins/tce/agents/verifier.md`): payload `:32-50`, "`intent:`,
  `research:` and `plan:` paths" (`:39`); chain read `:52-56` with the single
  conditional "(unless `ticket: none`)". No process step in either mode names
  content taken from the research. The dossier template's `## Artifacts` lists
  `Research: [path]` (`references/dossier-template.md:83`). The `blocked` row
  (`:196-197`) names "a missing baseline", not a missing research.
- **Presenter** (`plugins/tce/agents/presenter.md`): "`research:` on `brief`,
  `delta` and `dossier` — the research document's path" (`:61`); chain "→ the
  **research** (when given) → the **artifact**" (`:72-76`). The one content use
  is on `kind: dossier`: the practices block from the research's `## Practice
  candidates` (`:114-118`; `work-dispatch.md:127-128`).
- **Plan-challenger** (`plugins/tce/agents/plan-challenger.md`): "Read the
  plan, the intent, the research and the profile **in full**" (`:42-44`); `mode:
  plan` item 3 checks the plan against "the research's findings" (`:58-61`).
- **Planner** (`plugins/tce/agents/planner.md`): `blocked` for "a missing
  intent or research" (`:308-309`).
- **Plan-compliance-checker** never receives the research (`:20-26`).

**The gate's criteria** (`verifier.md:74-81`): "the ticket's acceptance
criteria (none when `ticket: none`); the intent's acceptance criteria; every
phase's `#### Automated Verification` and `#### Manual Verification` items."
The checker's own input description words it "the ticket's acceptance criteria
plus the plan's success criteria" (`plan-compliance-checker.md:16-17`) and does
not name the intent's. The list is numbered and carries no origin per item.
The diff is `git diff <baseline> -- . ':(exclude)thoughts/'` (`verifier.md:82-83`),
so commits that only touch `thoughts/` do not change it.

**Who checks a plan's own criteria today**: the plan-challenger's `mode: plan`
checklist (`plan-challenger.md:49-66`) — criteria verifiable, tests per phase,
no contradiction with stack or research, every intent criterion covered,
phases verifiable in order — runs in Step 6 only.

### 5. The lanes, `/tce:quickfix`, and the intent's size

**Lanes** (defined at `work-loop.md:453-466`; "Steps 0–4 run in every lane"):

| Command | Start rows | Steps | For a state it does not start from |
|---|---|---|---|
| `/tce:work` (`work.md:36-42`) | all | 5–12 | none |
| `/tce:research` (`research.md:35-47`) | 10 | 5 | rows 9 and 8 → "research exists at … next: `/tce:plan`"; 7–3 → `/tce:implement`; 2 → done; 1 → `/tce:work` |
| `/tce:plan` (`plan.md:37-51`) | 9, 8 | 6 | row 10 → "No research for <ID> — run `/tce:research <argument>` first." |
| `/tce:implement` (`implement.md:40-56`) | 8, 7, 6, 5, 4, 3 | 6 from point 4 (row 8 with open questions), 7, 8, 9, 10 *no delivery*, 11, 12 | rows 9 and 10 → "No plan for <ID> — run `/tce:plan <argument>` first." |
| `/tce:quickfix` (`quickfix.md:64-78`) | all ("a fresh intent always starts at row 10") | 5, 6 without the approval stop, 7–12 | none |

For a Small intent with no research and no plan today: `/tce:research` and
`/tce:work` dispatch the researcher; `/tce:plan` prints its row-10 line;
`/tce:implement` prints "No plan …".

**Descriptions** that name the dispatch shape: `implement.md:2` ("one fresh
agent per phase"), `implement.md:11` ("the `implementer` agent builds one phase
per dispatch"), `work.md:2` ("one fresh agent per step"), `quickfix.md:2` ("an
autonomously written ticketless intent, then research, plan, implementation,
verification and the dossier in fresh agents, without plan approval").

**`/tce:quickfix`** (`plugins/tce/commands/quickfix.md`, 113 lines):

- `## 2. Intent` (`:39-62`) Skill-invokes `tce:intent --autonomous`; the last
  line starting `intent:`, `insufficient:` or `stopped:` decides. The
  autonomous mode (`commands/intent.md:505-567`) is run by the session itself,
  with Grep and Glob only, and writes `size: Small`, `design: plan directly —
  quickfix (autonomous)` and Notes "Size Small: a quickfix, sized by its lane."
  (`:552-563`); its criteria are written without a human.
- `## 3. The loop` (`:64-96`): the lane above; the intro names "researcher,
  planner and challenger, implementer, verifier" (`:13-14`); the lane also
  dispatches the presenter. All six step agents run in this lane today.
- **Not-small stop** (`:80-90`): "Stop — right after the draft is written,
  before the challenger runs and before anything is asked — when the planner's
  return names the design-exploration question among the plan's questions …
  or when the total `<m>` of `stage.sh`'s `progress:` line … is above 2", with
  the fixed message "This is larger than a quickfix (…). The intent and any
  plan stay committed. Create a ticket and run /tce:intent <ID> to agree it, or
  continue with /tce:work <intent path>." Both triggers come from a planner
  dispatch.
- **Resuming** (`:92-96`): every re-run line prints `/tce:work <intent path>`,
  because "a second `/tce:quickfix` would write a second intent".
- **Rules** (`:98-113`): "**Small means at most two phases and no design
  question.** … A plan is never trimmed to fit — a larger fix is a ticket's
  work." (`:100-104`); "Never skip verification." (`:105-106`).

**The size** (`commands/intent.md:367-395`): decided by the agent from stated
signals, written to `size:` with its reason as the first line of `## Notes`;
"**Small** means at most two phases of work and no design question" (`:382`).
Readers of `size:` today: only the presenter on `kind: intent`
(`presenter.md:110-113`, `work-brief.md:110-114`). The intent template's header
lists the downstream-read fields as `ticket`, `design` and `last_updated`
(`references/intent-document-template.md:11-12`). `.claude/rules/tce/step-loop.md`:
"Nothing reads `size:` yet; TP-0049c acts on it." All eleven intents under
`thoughts/shared/intents/` carry a `size:` line (two say `Small`:
`2026-11-02-TP-0045g-…` and `2026-11-08-list-full-ticket-titles.md`).

### 6. The machine contracts the intent keeps unchanged

**`plugins/tce/scripts/stage.sh`** (295 lines) prints six lines per ID
(`:12-20`): `ticket:`, `research:`, `plan:`, `progress:`, `source:`, `intent:`.
In a plan it reads four things (`plan_progress`, `:108-167`): code fences
(stripped), phase headings (`/^##[ \t]+Phase[ \t]+[0-9]/` and the `###`
variant, `:136`; a number followed by a letter is not counted, `:139`), the
`### Implementation log` heading (`:146`) and the first `Status` line of each
log block (`:154-159`; done when the value starts with the check-mark glyph or
`Complete`). It reads neither `**Commit**`, `**Base commit**`, the counters,
`## Verification` nor the Closeout. `done` counts log blocks with a done
Status; it is not tied to a phase number. Without any log block the source is
`unknown` and the progress `?/m` (`:281-284`).

**`plugins/tce/commands/list.md`** calls `stage.sh` once for all IDs
(`:87-97`) and maps the record to cells (`:137-148`); it does not read `size:`.

**The log format** is owned by `implementer.md:140-150`;
`references/plan-document-template.md:187-209` describes it as an
implementation-time addition and names the two counters.

**`plugins/tce/scripts/work.sh`**: `preflight` (four lines) and `artifact
<path>` (`exists:`, `nonempty:`, `committed:` — the last requires the path to
be tracked and clean, `:142-145`). An artifact check on the plan therefore
needs the plan committed when the implementer returns.

**`plugins/tce/scripts/baseline.sh`**: `<recorded-sha> [<document-path>]`;
with both arguments empty it prints usage and exits 1 (`:30-34`); with a
document path it can fall back to the commit that introduced the document;
without one the result is `source: none`. Called only from `work-loop.md:314`
and `:330`; granted in `work.md`, `implement.md` and `quickfix.md`, not in
`research.md` or `plan.md`.

### 7. Concerns: where they are written today

**Transport**: `work-loop.md:216`, `work-dispatch.md:142-143` ("in `dossier`
mode also `concerns:` followed by every `concerns:` bullet the run's agents
returned, verbatim") and `:196-197`. No file or other on-disk location holds
them between an agent's return and the dossier dispatch.

**On disk today**:

- The dossier's `## Concerns` (`references/dossier-template.md:75-78`: "[A
  concern an agent returned with `done with concerns`, one line, with where it
  applies.]"), filled per `verifier.md:150-152`: "the `concerns:` you received
  plus the phase logs' `**Issues**` lines that stayed unresolved."
- The phase log's `**Issues**` line (`implementer.md:147`); the implementer is
  not told to put a returned concern there.
- The "For you to check:" bullets in `## Verification` (`verifier.md:119-128`),
  which the verifier also returns as `concerns:` bullets (`:189-191`) and the
  dossier copies into `## For you to check`.

**Only returned**:

- Researcher — "a sub-agent failed and the area is thinner than it should be,
  a web source unavailable" (`researcher.md:251-253`). The research template
  has no section for them (`references/research-document-template.md:40-135`).
- Planner — outdated research, "say so as a concern" (`planner.md:86`,
  `:301-303`). The plan template has `## Decisions` and no concerns or risk
  section.
- Plan-challenger — its `human` items (`plan-challenger.md:154-158`); tools
  `Read, Grep, Glob, LS`. The orchestrator prints the plan check's human items
  under "Challenger notes:" with the brief (`work-loop.md:239-249`).
- Implementer — "a deviation from the plan you resolved, a flaky check"
  (`implementer.md:204-207`).
- Presenter — tools `Read, Grep, Glob, LS`; its example carries `concerns:
  none` and the file names no case in which it returns one.

**The counted-facts line** (`dossier-template.md:51`): "Criteria met [n]/[m] ·
fix rounds [r] · tests added [t] · decisions made for you [d] · for you to
check [c]" — it has no concerns count. Its span is the template,
`verifier.md` and `work-loop.md` (`dossier-template.md:9-12`;
`.claude/rules/tce/step-loop.md`). The presenter's dossier takeaway line does
count them: "`DONE: [c] for you to check · [e] exceptions · [n] concerns`"
(`references/work-brief.md:187`), from the dossier's section.

### 8. The agents' frontmatter, and what the platform does with `model` and `effort`

**Frontmatter today** (all under `plugins/tce/agents/`):

| Agent | `model` | Tools |
|---|---|---|
| researcher, planner, implementer, verifier | `inherit` | `disallowedTools: AskUserQuestion` |
| plan-challenger, presenter, plan-compliance-checker | `inherit` | `tools: Read, Grep, Glob, LS` |
| codebase-analyzer, codebase-pattern-finder, thoughts-analyzer, web-search-researcher | `inherit` | a `tools:` allowlist |
| codebase-locator, thoughts-locator | `haiku` | a `tools:` allowlist |

No agent or command under `plugins/` carries `effort:`, `maxTurns`,
`autoCompactWindow`, `skills` or `permissionMode`. No command carries `model:`.
For comparison: tle pins `loop-implementer` and `loop-verifier` to `sonnet`,
`loop-spec-planner` to `opus`, `loop-goal-critic` stays `inherit`; tsf pins all
twelve agents (`sonnet` or `opus`).

**The repository's statements**:

- `.claude/rules/tce/step-loop.md:239-242`: "**All six agents are `model:
  inherit` by decision.** Today's steps run on the session's model; pins (the
  TP-0029 policy) wait for cost data from real runs (TP-0045k). Never add a
  `model:` to any step command (TP-0024)". (The intent and TP-0045k cite this
  bullet as `CLAUDE.md`'s; since the split it lives here.)
- `.claude/rules/tle.md:80-123` holds the pin policy and the runbook: aliases
  only, never a full ID or `[1m]`; "**A wrong value fails silently.** `claude
  plugin validate` does not read agent `model:` values at all"; "**`CLAUDE_CODE_SUBAGENT_MODEL`
  outranks frontmatter.**" (`:110-113`); and the rule "prove the new value on
  a real dispatch before committing — the subagent transcript at
  `~/.claude/projects/<project>/<session>/subagents/agent-<agentId>.jsonl`
  records `message.model` on every assistant line, and the parent session
  transcript records a `resolvedModel` per dispatch" (`:115-123`). None of
  these statements carries a date or a version. `plugins/tle/README.md:136`
  repeats "set `CLAUDE_CODE_SUBAGENT_MODEL` — it outranks every …".

**The current documentation** (fetched 2026-11-23):

- `model` accepts `sonnet`, `opus`, `haiku`, `fable`, a full model ID, or
  `inherit`; omitted, the sub-agent follows the model order
  ([sub-agents](https://code.claude.com/docs/en/sub-agents)).
- The order: "1. The per-invocation `model` parameter … 2. The `model` field
  in the subagent's definition, including `inherit` 3. The
  `CLAUDE_CODE_SUBAGENT_MODEL` environment variable 4. The main conversation's
  model, or the spawning subagent's model for a nested subagent". The env-vars
  page adds: "Before v2.1.251, this variable overrode both the per-invocation
  model and the definition's `model` field"
  ([env-vars](https://code.claude.com/docs/en/env-vars),
  [release v2.1.251](https://github.com/anthropics/claude-code/releases/tag/v2.1.251)).
- `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` (v2.1.257 or later) restores the hard
  override: "Claude Code ignores the `model` field in subagent definitions,
  and Claude can't pass a model when it starts a subagent"
  ([release v2.1.257](https://github.com/anthropics/claude-code/releases/tag/v2.1.257)).
  The three pages agree with each other and contradict `tle.md:110-113` and
  `plugins/tle/README.md:136`.
- `effort`: "Effort level when this subagent is active. Overrides the session
  effort level, but not the `CLAUDE_CODE_EFFORT_LEVEL` environment variable.
  Options: `low`, `medium`, `high`, `xhigh`, `max`; available levels depend on
  the model." A level the model does not support falls back "to the highest
  supported level at or below the one you set"
  ([model-config](https://code.claude.com/docs/en/model-config)). A
  per-invocation `effort` parameter overrides the field (v2.1.292 or later).
  `CLAUDE_CODE_SUBAGENT_EFFORT` sets a default for sub-agents "when nothing
  else names one" (v2.1.315/316). Without any of these, "a subagent on the
  main conversation's model runs at the level you pick in the session … On
  another model, that level doesn't apply."
- Plugin agents: "**Supported fields**: `name`, `description`, `model`,
  `effort`, `maxTurns`, `autoCompactWindow`, `tools`, `disallowedTools`,
  `skills`, `memory`, `background`, `omitClaudeMd`, `isolation`, `color`, and
  the `cacheTtl` key of `experimental`." "**Ignored fields**: `permissionMode`,
  `hooks`, `mcpServers`, and `initialPrompt`."
  ([plugins/components](https://code.claude.com/docs/en/plugins/components);
  [release v2.1.78](https://github.com/anthropics/claude-code/releases/tag/v2.1.78):
  "Added `effort`, `maxTurns`, and `disallowedTools` frontmatter support for
  plugin-shipped agents"). The field list is no longer on
  `/docs/en/plugins-reference`, which now serves the manifest reference.
- What an unrecognized `model` value does for a sub-agent is not documented;
  an allowlist-blocked value is replaced with a warning in interactive
  sessions. Frontmatter that does not parse loads the agent "with every field
  ignored" under its file name.
- Observing the result: `/tasks` names the model and the effort on a
  sub-agent's row (v2.1.242 or later); the `Agent` tool's PostToolUse input
  carries `tool_response.resolvedModel`
  ([hooks](https://code.claude.com/docs/en/hooks)); SubagentStart and
  SubagentStop carry no model field.
- Skills and commands take `model` and `effort` for "the rest of the current
  turn" ([skills](https://code.claude.com/docs/en/skills)); the changelog for
  2.1.330 (2026-11-20) says skills Claude runs with a `model` setting now
  "leave subagents, forks, compaction and `/recap` on the session's model".
- Open upstream reports of a plugin agent's `model:` being ignored:
  [#89723](https://github.com/anthropics/claude-code/issues/89723) (open; a
  community comment attributes it to an unquoted `description:` containing
  `": "`, which strict YAML rejects),
  [#108748](https://github.com/anthropics/claude-code/issues/108748) (open,
  desktop app 2.1.317), [#91890](https://github.com/anthropics/claude-code/issues/91890)
  (a full model ID ignored on 2.1.259). On `effort`:
  [#64706](https://github.com/anthropics/claude-code/issues/64706) (closed; a
  maintainer states the per-agent effort is applied on 2.1.233 and "the session
  transcripts record the effort sent with each request").

**Observed in this research run** (Claude Code 2.1.329, 2026-11-23, a
foreground run with the researcher at spawn depth 1 and its agents at depth
2; read from this session's `subagents/agent-<id>.jsonl` and `.meta.json`
files, an internal format):

- `tce:codebase-locator` and `tce:thoughts-locator` (`model: haiku`):
  `message.model` is `claude-haiku-5-5` on every assistant line.
- `tce:researcher` and the nine `inherit` sub-agents (analyzers,
  pattern-finder, web researchers): `claude-fable-5-2`, the session's model.
- Every assistant line also carries `effort` and `perTurnEffort`: `high` for
  the Fable agents, `medium` for the Haiku locator. No agent has an `effort:`
  field, so this shows where an effort value can be read, not that a pin
  works.
- All thirteen tce agent descriptions are unquoted. Five of them contain
  `": "` — `implementer.md:3` ("… of the tce workflow: implements …"),
  `verifier.md:3`, `planner.md:3`, `researcher.md:3`, `presenter.md:3` — the
  pattern the community comment on #89723 names; the two locators' do not.
  In this session those five agents were registered with their full
  descriptions and their tool restrictions, and `claude plugin validate
  ./plugins/tce` prints "Validation passed" with no frontmatter warning. All
  five are `inherit`, so whether a `model:` on such a file takes effect was
  not observed.

What this does not cover: a pin on one of the five files whose description
contains `": "`, a `sonnet`, `opus` or `fable` pin, a pin that equals the
session model, an `effort:` field, a pinned agent dispatched by the top-level
orchestrator (depth 1), and the desktop app.

**Cost data on record** (GH-37, one ticket, tce 1.4.2, token volume not price;
`thoughts/shared/discussions/2026-10-15-tce-work-first-run-findings.md:114-148`):
implementers 32.0M (36%), verifier with the gate 23.1M (26%), orchestrator
13.8M (16%), research with sub-agents 9.1M (10%), planners 6.8M, dossier 2.6M,
challengers 1.0M; everything except the locators ran on Opus; cache reads were
95–98% of all tokens. No document records output quality per model for any tce
agent.

### 9. What an agent can know about its own context

- The API's context-awareness tags (`<budget:token_budget>`, `<system_warning>Token
  usage: …`) are injected only for Sonnet 5, Sonnet 4.6, Sonnet 4.5 and Haiku
  4.5. "Claude Opus 4.7 and later Opus models, Claude Sonnet 5.5, Claude Fable
  5.2 … and Claude Haiku 5.5 don't receive these injected tags." Their
  substitute, task budgets, is "not supported on Claude Code"
  ([context windows](https://platform.claude.com/docs/en/build-with-claude/context-windows#context-awareness),
  [task budgets](https://platform.claude.com/docs/en/build-with-claude/task-budgets)).
  No Claude Code page documents a context-usage figure passed to a sub-agent's
  model; the status line and hooks expose usage to scripts only.
- "Subagents support automatic compaction. Compaction triggers as the
  subagent's own context window fills"; the window "is sized by its own model,
  not the parent's"; native-1M models "compact before the window fills, at
  about 967K tokens by default"
  ([sub-agents](https://code.claude.com/docs/en/sub-agents),
  [model-config](https://code.claude.com/docs/en/model-config#default-auto-compact-thresholds)).
  An open user report ([#83355](https://github.com/anthropics/claude-code/issues/83355))
  says a pinned sub-agent took the main session's window on 2.1.207–2.1.237.
- Documented bounds: `maxTurns` ("When the subagent reaches the limit, Claude
  Code returns its output marked as partial, and Claude can resume it to
  continue", v2.1.246 or later) and `autoCompactWindow` ("a token count of
  `100000` or more", a plain integer, v2.1.296 or later); both are supported
  plugin-agent fields. `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` applies to sub-agents.
- A finished sub-agent can be resumed with `SendMessage` and keeps "their full
  conversation history"; the loop uses this for the planner only
  (`work-dispatch.md:165-178`). The docs do not say how a resume behaves after
  the sub-agent auto-compacted.
- Published guidance on hand-over is qualitative: state in files and git, one
  feature at a time, a progress note at the end of a session, "Review
  progress.txt, tests.json, and the git logs" at the start of the next
  ([prompting best practices](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices#context-awareness-and-multiwindow-workflows),
  [effective harnesses](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents)).
  The same page warns that a model "might sometimes naturally attempt to bring
  its work to a close as it approaches the context limit" and the harness-design
  post names that "context anxiety"
  ([harness design](https://www.anthropic.com/engineering/harness-design-long-running-apps)).
  No source gives a token threshold, a task count or a self-assessment rule;
  degradation is described as "a performance gradient rather than a hard
  cliff" ([context engineering](https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents)).
- On record in this repository: the human's judgment that "agents get worse
  beyond roughly 300k tokens" (the discussion of 2026-11-13, decision 1; the
  intent's Decisions), and GH-37's "every agent peaked near 200k"
  (`2026-10-15-…findings.md:130-133`, measured when the window was 200k).
- What the implementer already has on disk for a hand-over: the per-phase log
  block and commit, `stage.sh`'s count, and step 1's handling of a phase that
  is already complete, partial or blocked.

### 10. Shipped text that describes what the intent changes

- **The pre-commit checks**: `commit.md:2`, `:10-20`, `:22-43`;
  `implementer.md:154-155`; `plugins/tce/README.md:250` ("Commit with
  pre-commit checks and the profile's commit convention") and `:445-449`
  ("`/tce:commit` runs _your_ test/lint/typecheck commands"). The profile
  template mentions `/tce:commit` only for the commit and branch conventions
  (`templates/tce/profile.md:56`, `:75`, `:100`); `init.md:49` and `:303` do
  not mention checks. The exact string "pre-commit checks" occurs at
  `commit.md:2` and `README.md:250` only. This repository's own skill listing
  shows `commit.md`'s description.
- **The allowlist `/tce:init` offers** (`init.md:634-722`) includes "the
  profile's test, typecheck and lint commands: `Bash(<command>:*)`" (`:655`).
  Those commands are run through Bash by the implementer and the verifier, and
  today also by any agent or session inside `tce:commit`. `/tce:refresh`'s
  re-offer covers the five script entries only (`refresh.md:164-187`).
- **One implementer per phase**: `implementer.md` (section 1),
  `implement.md:2`, `:11`, `README.md:325-327` ("**Implementation** runs one
  `implementer` agent per phase, each committing its phase and logging it in
  the plan. Failing checks get at most three fix rounds per phase."),
  `README.md:430` ("The implementation step: one plan phase per dispatch"),
  `references/plan-document-template.md:213-215` ("A phase is one implementer
  dispatch, one verification and one commit, so every further phase costs a
  fresh context that re-reads everything."), `planner.md:157`,
  `.claude/rules/tce/step-loop.md` ("run each step in a fresh agent").
- **The quickfix lane's agents**: `quickfix.md:2`, `:13-14`, `:69-78`, `:80-90`,
  `:100-104`; `README.md:12`, `:241` ("stops and says so when the fix turns out
  larger than two phases"), `:287`.
- **The re-read ban's mirror in the rules**:
  `.claude/rules/tce/step-loop.md` (TP-0013 section): "This is distinct from —
  and must **not** weaken — the separate "do **not** re-read **source files**
  the research already covers" guidance in `implementer.md` (the planner lost
  it in TP-0049b …)".

### 11. Repository rules and same-commit spans this ticket reaches

All in `.claude/rules/tce/step-loop.md` unless noted; the root `CLAUDE.md`
names them "the step commands as orchestrators and their five spans".

- **Loop span** — `work-loop.md`, `work-dispatch.md`, `work-brief.md`,
  `plan-challenger.md`, `presenter.md` and the five lanes; "a renumbered
  position row changes every lane's start rows".
- **Return-shape span** — `agent-returns.md`, the six agents' `## Return`
  sections, `work-loop.md`, `work-dispatch.md` ("whose payloads mirror the
  agents' "What you receive""). The vocabulary has four statuses and nine
  `step:` values (`agent-returns.md:24-36`, `:62-63`), and says "The research
  and implement steps never return `needs decision` except for an exhausted
  fix loop" (`:38-39`).
- **Fix-loop counter span** — `plan-document-template.md`, `implementer.md`,
  `verifier.md`, `work-dispatch.md`, `work-loop.md` (Step 8).
- **Ticketless naming span** — `work-loop.md` (Entry), `work-dispatch.md`
  (common block), `researcher.md`, `planner.md`, `verifier.md`,
  `dossier-template.md`, `intent.md`. The short plan a builder writes is a
  plan document and follows the same naming (`YYYY-MM-DD-<slug>.md` for a
  ticketless intent); today only `planner.md` states where a plan is written.
- **The plan-compliance gate** — `plan-compliance-checker.md`, `verifier.md`,
  `work-loop.md`, and `baseline.sh` for the baseline mechanics. The rule text
  describes the criteria sources and "the plan's first-phase `**Base
  commit**`, which the `implementer` records". It also says the checker
  "keeps the three-part `## CRITICAL:` / `## What NOT to Do` / `## REMEMBER:`
  envelope".
- **The dossier's counted-facts line and filename** — `dossier-template.md`,
  `verifier.md`, `work-loop.md`.
- **The intent span** — the template, `intent.md`, `stage.sh`, `list.md`; "when
  you change … the size line, update `references/work-brief.md` and
  `agents/presenter.md`". It contains the sentence "Nothing reads `size:` yet;
  TP-0049c acts on it."
- **The re-read rule (TP-0013)** — every step agent keeps the ordered full
  re-read "ticket → intent, if one exists → research → plan"; the paragraph
  names the implementer's source-file guidance (section 10).
- **The pin policy bullet** — `:239-242`, quoted in section 8.
- **Invocation classification** (`.claude/rules/tce/overview.md`) — `commit`
  is a delegation target and stays unflagged; agents carry no classification.
  The intent adds no Skill edge.
- **Platform-fact bullets** in the orchestrator rule: "Scripts run only in the
  orchestrator … the agents receive paths and values (`references:`,
  `baseline:`, `base-commit:`) and never call a `${CLAUDE_PLUGIN_ROOT}`
  script"; "Only "exists, non-empty, committed" is checked mechanically".
- **`.claude/rules/tce/project-config.md`** — `commit.md` "`check` as
  pre-commit item h)"; the **Plan stop** paragraph ("Its Idempotency bullet
  keys on the missing sub-field and names no version; TP-0049c's release makes
  init walk it"); the standing-rules rule names "`references/work-dispatch.md`
  (the presenter's `research:` on `dossier`)".
- **`.claude/rules/tce-tmt.md`** — "If a new plugin version changes what the
  project config must contain, extend the init's Idempotency upgrade list in
  the same commit."
- **Root `CLAUDE.md`** — "Releasing" (both manifests, `claude plugin tag
  --dry-run`, the tag handed to the human in the same session), the standing
  rules (a minor bump for new behaviour, the release phase last, scratch
  projects with `--plugin-dir` and `--setting-sources project`, machine
  contracts unchanged, a platform claim carries its date or version, a runtime
  reference file's opening comment).
- **No rule mentions** `effort:`, a `direct` mode, the implementer's dispatch
  granularity, or concerns as something an agent writes to disk.

### 12. The release

- **Versions**: `plugins/tce/.claude-plugin/plugin.json:3` and
  `.claude-plugin/marketplace.json:15` both say `1.8.0`; the latest tag is
  `tce--v1.8.0`. Four commits have touched `plugins/tce` since
  (`9a8a6fd`, `f7e74f4`, `7994c4c`, `d1e1cf8`, all TP-0049b).
- **What changed in the project config since the tag**
  (`git diff tce--v1.8.0..HEAD -- plugins/tce/templates`): only
  `templates/tce/profile.md` — the `**Plan stop:**` sub-field (`always` under
  Full, `questions only` under Compact), new `Plan shows` and `Sample` values,
  and the reworded intro of `## Declined standing rules`. The intent's
  `design:` line and decided `size:` are document changes, not project config.
- **`init.md`'s `## Idempotency`** (`:743-840`) walks its list only when the
  profile's marker is older than the plugin's (`:753-759`). The Plan-stop
  bullet (`:820-825`) is keyed on the missing sub-field and reads "(added
  after tce 1.8.0)". The every-re-run allowlist check is the 1.4.0 bullet
  (`:787-790`). Bullet patterns: "A `<file>` without `<section>` (added in tce
  X.Y.Z) needs …" and "tce X.Y.Z changes no config file, but …".
- **This repository's profile** is stamped `<!-- tce-config-version: 1.8.0 -->`
  and already carries `Plan stop: questions only` (hand-edited in TP-0049b).
  `work.sh preflight` warns when the profile's marker is older than the
  plugin's (`work.sh:58-99`, `:124-130`).
- **Literals of the version**: `evals/selftest.sh:247`, `:580`, `:608` (sample
  data, "tce 1.8.0"); `evals/fixtures/scaffold.sh:19-25` reads the version from
  `plugin.json` for the fixture's marker; `README.md:502` ("when upgrading to
  1.8.0"); `init.md:794-821`.
- **Release precedents**: 1.5.0 ("new input form (intent paths) and a removed
  command"), 1.6.0 ("a behaviour change …, not a fix"), 1.7.0 ("a new warning
  is new visible behaviour"), 1.8.0 ("over 2.0.0: no config file breaks; new
  behaviour is a minor bump"); patch releases 1.5.1 and 1.7.1 for defects.
- **Tickets to close with the release** per the intent: TP-0045h (already set
  to Done in TP-0049b's last phase), TP-0045i, TP-0045k (both `Open`), and the
  epic TP-0049 (`Open`; its checklist names the three eval results side by
  side). The Closeout's done transition covers only the ticket the run is for
  (`work-loop.md:384-387`).

### 13. The eval suite

`evals/` holds five cases in two suites; `evals/tce/<case>/prompt.md` starts
each task with `/tce:quickfix ` (`evals/run.sh:203-211` checks that). The
scored run is `evals/run.sh run <label>` — the human's, outside the sandbox —
and writes the label's table into
`thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md` between
`<!-- run:<label> -->` markers; TP-0049a's plan names this ticket's label
`after-TP-0049c`. On record there: `baseline` (2026-11-15, $20.53, 3301 s) and
`after-TP-0049b` (2026-11-18, $19.78, 3527 s, every tce score 1.00, 28–33
turns, $3.20–4.70 per case). `evals/run.sh facts` checks, for `typo-fix` only,
a preflight line and "a file under thoughts/shared/dossiers/ dated within a
day of the run" (`evals/run.sh:81-96`). No grader reads a tce artifact or which
agents were dispatched. Because every tce case enters through `/tce:quickfix`,
the suite measures that lane only; the fixture profile carries only the
marker, `## Tech stack`, `## Commands` and `## Commit convention`.
`bash evals/selftest.sh` and `evals/run.sh check` call no model.

### 14. Prompt style in the files this ticket touches

The three-part envelope remains in three agent files: `implementer.md` (`:20`,
`:213`, `:224`), `verifier.md` (`:20`, `:199`, `:210`; six `DO NOT`, eight
`Don't`) and `plan-compliance-checker.md` (`:28`, `:81`, `:92`; five `DO NOT`,
eight `Don't`). Two commands carry a `## CRITICAL` heading
(`commands/discuss.md:11`, `commands/review.md:45`). `commit.md`, the five
lane commands, `presenter.md`, `work-loop.md`, `work-dispatch.md`,
`agent-returns.md` and `dossier-template.md` carry none.

The plain style TP-0049b wrote: a `## What the job covers` section that names
each neighbouring owner with its reason (`planner.md:22-33`; the same heading
in `presenter.md:26`, `researcher.md:19` and three codebase agents), a closing
prose paragraph instead of a REMEMBER section (`planner.md:311-314`,
`presenter.md:181-184`), rules paired with reasons (`intent.md:479-497`) and a
filled-in example where a format is fragile
(`plan-document-template.md:160-175`).

### Answers to the intent's questions for research

1. **How an implementer judges that its context has grown heavy.** No
   documented signal reaches a Fable- or Opus-class sub-agent, and no
   published source gives a threshold (section 9). What exists: the human's
   ~300k figure; platform bounds an agent file can carry (`maxTurns`, which
   returns a partial result the orchestrator can resume, and
   `autoCompactWindow`, minimum 100000); countable facts the agent has
   (phases completed in this dispatch, files read, the plan's phase total);
   and the model's own sense, which the guidance describes as prone to early
   wrap-up on some models. The choice is Open Question 1.
2. **The fix-round counters and "continue only when `progress:` moved".**
   Both counters are lines in phase logs, not per dispatch (section 3), and
   `stage.sh` counts done log blocks, so `progress:` moves by the number of
   phases a dispatch completed. Today's text has no branch for "did not move",
   the payload's `phase:` names one phase, step 1's state cases are keyed to
   that phase, and the return's summary carries one `Phase N/M`. A return for
   "stopped between phases, nothing failed" is expressible as `done`; one for
   "stopped inside a phase, nothing failed" has no status and no log state
   today (Open Question 2).
3. **Where the new row goes, and the two crash windows.** Its condition is a
   subset of row 10's, so it precedes row 10; its signal is the intent's
   `size:` line, which the orchestrator does not grep yet. After a "not
   small" return and before the research commit, the disk state equals the
   state before the dispatch. After the short plan is written and before its
   first log block, the state is row 8 (section 3). Open Question 3.
4. **The base commit on the direct path, and `research-baseline: none`.**
   Today the orchestrator greps the plan for `**Base commit**` and passes
   `git rev-parse HEAD` as `base-commit:`; the implementer writes it into
   phase 1's log before any change. On the direct path no plan exists when
   the dispatch starts. The gate's diff excludes `thoughts/`, so a base taken
   before or after the short plan's commit yields the same diff. `none` on
   `research-baseline:` today means an unresolvable baseline and triggers
   "treat the research as potentially stale" (section 1); Step 7 point 1
   greps a research document that would not exist. Open Question 4.
5. **Whether the gate's criteria are still independent.** The checker gets
   one numbered list from three sources without origin marks; the intent's
   criteria come from `/tce:intent` (or, for a quickfix, from the autonomous
   mode with no human), the plan's from whoever wrote the plan. The
   challenger's `mode: plan` checklist is the only place a plan's criteria
   are checked for being verifiable and for covering the intent, and it runs
   in Step 6 (section 4). Open Question 5.
6. **The lanes for a Small intent without research and plan.** Section 5:
   `/tce:research` starts at row 10 and would dispatch the researcher (after
   which the full path applies), `/tce:plan` prints "No research …",
   `/tce:implement` prints "No plan …". Open Question 6.
7. **Which pins, and whether `effort` takes effect.** `effort` is a
   documented, supported plugin-agent field; no tce, tle or tsf agent uses it
   and nothing in `thoughts/` records it observed. A `model: haiku` pin on a
   tce plugin agent was observed to take effect in this run on 2.1.329. The
   docs digest's statement is confirmed by the current docs and two release
   notes: frontmatter outranks `CLAUDE_CODE_SUBAGENT_MODEL` since v2.1.251,
   and `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` (v2.1.257+) restores the override;
   `tle.md:110-113` and `plugins/tle/README.md:136` state the pre-2.1.251
   behaviour. Which agent gets which model and level is Open Question 7; the
   tle text is Open Question 8.
8. **Shipped text describing the pre-commit checks, and the allowlist.**
   Section 10: `commit.md` (description, Project context, items a to d),
   `implementer.md:154-155`, `README.md:250` and `:445-449`. `init.md` and the
   profile template do not describe the checks. The allowlist's
   `Bash(<command>:*)` entries for the profile's commands keep their users
   (implementer, verifier).
9. **Where each agent writes a concern, and the counted-facts line.**
   Section 7. Sites that exist: the log's `**Issues**` line (implementer),
   `## Verification` (verifier), `## Decisions` (planner), the research
   document (no section for it yet). The challenger and the presenter cannot
   write. The counted-facts line has no concerns count. Open Question 9.
10. **Rules and spans.** Section 11.
11. **The version.** The standing rule and four precedents say minor for new
    behaviour; TP-0048 chose 1.8.0 "over 2.0.0: no config file breaks".
    Open Question 11.

## Code References

- `plugins/tce/agents/implementer.md:3`, `:9`, `:12`, `:20`, `:23`, `:216`, `:226` — one phase per dispatch
- `plugins/tce/agents/implementer.md:32-54` — payload; `:45-46` `research-baseline:`; `:49-50` `base-commit:`
- `plugins/tce/agents/implementer.md:56-76` — chain read, the re-read ban (`:60-62`), the state check (`:69-76`)
- `plugins/tce/agents/implementer.md:78-85` — "Running checks"
- `plugins/tce/agents/implementer.md:87-158` — `mode: phase`: step 0 `:89-95`, log state `:96-116`, Verify `:127-128`, fix loop `:129-134`, log format `:135-150`, the two commits `:152-158`
- `plugins/tce/agents/implementer.md:160-173` — `mode: fix`
- `plugins/tce/agents/implementer.md:175-211` — return; `:213-230` — envelope
- `plugins/tce/commands/commit.md:1-4`, `:10-20`, `:22-76`, `:78-109` — description, project context, checklist a) to h), message format
- `plugins/tce/references/work-loop.md:58-84` — invariants; `:194-216` — Step 4 and the return handling
- `plugins/tce/references/work-loop.md:310-321` — Step 7; `:323-337` — Step 8; `:339-342` — Step 9; `:371-396` — Step 11; `:453-466` — lanes
- `plugins/tce/references/work-dispatch.md:30-31`, `:38-59`, `:61-82` — first match, signals, the table and its notes
- `plugins/tce/references/work-dispatch.md:84-146` — payloads; `:148-163` — bounds; `:165-178` — resume; `:196-197` — concerns
- `plugins/tce/references/agent-returns.md:22-43`, `:61-74` — status vocabulary, fields
- `plugins/tce/agents/verifier.md:32-56` — payload and chain; `:71-73` — all suites; `:74-88` — criteria, diff, gate; `:107-136` — `## Verification`; `:138-153` — dossier mode; `:185-197` — statuses; `:20`, `:199`, `:210` — envelope
- `plugins/tce/agents/presenter.md:49-66`, `:72-76`, `:110-118` — payload, chain, size line, practices block
- `plugins/tce/agents/plan-challenger.md:42-66`, `:154-158` — reads, `mode: plan` checklist, concerns
- `plugins/tce/agents/plan-compliance-checker.md:14-26` — inputs; `:28`, `:81`, `:92` — envelope
- `plugins/tce/agents/planner.md:86`, `:157`, `:301-309` — concern, one phase default, statuses
- `plugins/tce/agents/researcher.md:251-253` — concerns in the return only
- `plugins/tce/references/dossier-template.md:51`, `:75-78`, `:83`, `:92-107` — counted facts, Concerns, Artifacts, counting
- `plugins/tce/references/plan-document-template.md:187-209`, `:211-229` — implementation-time additions, "One phase is the default"
- `plugins/tce/references/work-brief.md:110-114`, `:187` — size line, the dossier takeaway line
- `plugins/tce/commands/quickfix.md:2`, `:13-14`, `:39-62`, `:64-96`, `:98-113` — description, agents, intent step, lane with the not-small stop and resume line, rules
- `plugins/tce/commands/work.md:2`, `:36-42`; `research.md:35-47`; `plan.md:37-51`; `implement.md:2`, `:11`, `:40-56` — descriptions and lanes
- `plugins/tce/commands/intent.md:367-395`, `:505-567` — size, autonomous mode
- `plugins/tce/commands/init.md:634-722`, `:743-840` — allowlist, Idempotency
- `plugins/tce/scripts/stage.sh:12-20`, `:108-167`, `:260-287` — record, plan parser, progress and source
- `plugins/tce/scripts/work.sh:27-32`, `:58-99`, `:136-145` — artifact check, profile version compare
- `plugins/tce/scripts/baseline.sh:16-19`, `:30-34`, `:59-93` — contract and flow
- `plugins/tce/README.md:12`, `:241`, `:250`, `:287`, `:325-327`, `:430`, `:445-449`, `:502` — consumer text
- `plugins/tce/.claude-plugin/plugin.json:3`, `.claude-plugin/marketplace.json:15` — version 1.8.0
- `.claude/rules/tce/step-loop.md` — the gate rule, the intent rule ("Nothing reads `size:` yet"), the orchestrator rule with its five spans and the pin bullet (`:239-242`), the re-read rule
- `.claude/rules/tce/project-config.md:71` — "pre-commit item h)"; the Plan stop paragraph
- `.claude/rules/tle.md:80-123` — pin policy and runbook; `:110-113` — the env-var statement
- `plugins/tle/README.md:136` — the same statement, consumer-facing
- `evals/run.sh:81-96`, `:203-211`; `evals/selftest.sh:247`, `:580`, `:608`; `evals/fixtures/scaffold.sh:19-25`

## Architecture Documentation

- **One description per step.** A step's working lives in its agent, the
  dispatch / ask / resume loop in `work-loop.md`, the payloads and the
  position table in `work-dispatch.md`; a command carries only its lane.
- **Position from disk.** `stage.sh`, `ticket.sh` and a fixed list of greps
  decide the next step; the orchestrator never reads a document's body and
  never remembers a position. Every bound that must survive a crash is a line
  in the plan.
- **Agent modes** are a `mode:` payload field with one "Process — mode: x"
  section each and a shared `## Every mode starts the same way` (implementer,
  verifier); the planner uses one subsection per mode under a single
  `## Process`; the presenter uses `kind:`. One mode borrows from another by
  reference ("First apply phase mode's step 0").
- **Escape returns** use the four statuses. "Writes nothing and returns" exists
  as `blocked` (researcher on a wrong branch, presenter on a missing artifact)
  and as `done` / `needs decision` with "change nothing" (implementer on an
  already complete phase, on an exhausted counter). `/tce:intent --autonomous`
  uses a separate one-line vocabulary (`intent:` / `insufficient:` /
  `stopped:`) read by `quickfix.md`. Quickfix's not-small stop has no status
  word; it is the orchestrator's own reading of the planner's summary and of
  `stage.sh`.
- **Scripts run only in the orchestrator**; agents receive values. Agents
  commit through the `tce:commit` skill and return `blocked` when it would ask.
- **Reference files** open with an HTML comment naming reader and moment,
  the same-commit span and the contents; each is read "**now — in full**" at
  the point of use.
- **Pins elsewhere in the repository** are aliases on agents, never on
  commands (tle, tsf), and each plugin's rules file states its policy.

## Historical Context (from thoughts/)

- `thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md` —
  the review behind the epic; decisions 6 to 11 are this ticket's; the six-run
  cost table; "Late detection of regressions" and "The intent's size becomes
  load-bearing" among the accepted trade-offs.
- `thoughts/shared/research/2026-10-27-TP-0045e-defects-from-stage-2-run.md:61-71`,
  `:264-316` and `thoughts/shared/plans/2026-10-27-TP-0045e-defects-from-stage-2-run.md:66-75` —
  why the second commit exists: "A commit cannot contain its own hash", amend
  is forbidden, `work.sh artifact` needs the plan committed, `stage.sh` never
  reads `**Commit**`; the alternative noted then was a log line that names
  something other than the commit's own hash (the subject line or the parent).
  The fix kept two commits and added step 0 (the stray plan edit).
- `thoughts/shared/plans/2026-10-13-TP-0045b-step-agents-orchestrating-work.md:141-152`,
  `:876-879`, `:1247-1249` — the fix-loop bound of 3 with counters in the log,
  "one `implementer` dispatch per remaining phase", the higher token cost
  "accepted for the clean context"; `:134-136` — "All new agents are `model:
  inherit` … pins can follow from real-run cost data".
- `thoughts/shared/plans/2026-10-17-TP-0045c-single-step-commands-on-agents.md:142` —
  "Quickfix stops as not small when the brief shows more than 2 phases or the
  planner asks the design-exploration question — over a size field in the
  agents' returns: no contract change"; the row renumbering (old 1–9 → 2–10).
- `thoughts/shared/discussions/2026-10-15-tce-work-first-run-findings.md:90-97`,
  `:114-148` — finding 6 (the researcher's "4 web sources blocked by the
  sandbox" never reached the dossier after a resume) and the cost split.
- `thoughts/shared/research/2026-08-28-TP-0029-tle-agent-model-pins.md` and
  `thoughts/shared/plans/2026-08-28-TP-0029-tle-agent-model-pins.md:499-581` —
  the pin runbook (a scratch project, the pin differing from the session model
  in at least one run, the `jq` loop over `subagents/agent-*.jsonl`); its three
  manual items were deferred on 2026-09-02 and never recorded as run; open
  question 6 there: `effort` "not investigated".
- `thoughts/shared/research/2026-10-11-TP-0045b-step-agents-orchestrating-work.md:596-603`,
  `:698-699` and `thoughts/shared/research/2026-10-17-TP-0045c-single-step-commands-on-agents.md:552-562` —
  the precedence reversal was read from the docs twice and its correction in
  the tle text deferred as out of scope.
- `thoughts/shared/plans/2026-11-18-TP-0049b-intent-and-planning.md:85-89`,
  `:150`, `:159`, `:162`, `:541-543` and
  `thoughts/shared/dossiers/2026-11-18-TP-0049b-intent-and-planning.md` — what
  TP-0049b left for this ticket: the implementer, the verifier, `/tce:commit`,
  Steps 7 and 8, the envelope in three agent files, the dossier template, the
  version; the `Manual Verification` heading string is kept because the
  verifier and the implementer read it; the Idempotency bullet without a
  version. Its scratch-run method: headless `claude -p "/tce:work <intent
  path>"` with `--plugin-dir`, `--setting-sources project`, both variables
  exported, a project built by `evals/fixtures/scaffold.sh typo-fix` with
  seeded documents (plan `:808-819`). One open observation there: in both
  Compact no-question runs the orchestrator dispatched the implementer without
  printing the brief first.
- `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md` — the
  results document with `baseline-no-git`, `baseline` and `after-TP-0049b`,
  and its known limits (`:45-60`).
- `thoughts/shared/tickets/TP-0045i-concerns-survive-session-break.md`,
  `thoughts/shared/tickets/TP-0045k-step-agent-model-pins.md` — the absorbed
  tickets; TP-0045i's write targets and its out-of-scope lines (what counts as
  a concern, the status vocabulary, how concerns are shown during a run).
- `thoughts/shared/intents/2026-11-08-list-full-ticket-titles.md` and
  `thoughts/shared/research/2026-11-08-list-full-ticket-titles.md` — the
  quickfix run that stopped at four questions; it has an intent (`size:
  Small`) and research, no plan, so it sits at row 9 today.

## Related Research

- `thoughts/shared/research/2026-11-18-TP-0049b-tce-intent-and-planning.md`
- `thoughts/shared/research/2026-11-13-TP-0049a-tce-eval-baseline.md`
- `thoughts/shared/research/2026-10-30-TP-0045d-orchestrator-improvements.md` ("Items H to L")
- `thoughts/shared/research/2026-10-27-TP-0045e-defects-from-stage-2-run.md`
- `thoughts/shared/research/2026-10-17-TP-0045c-single-step-commands-on-agents.md`
- `thoughts/shared/research/2026-10-11-TP-0045b-step-agents-orchestrating-work.md`
- `thoughts/shared/research/2026-08-28-TP-0029-tle-agent-model-pins.md`
- `thoughts/shared/research/2026-07-12-TP-0024-eco-implement-wrapper-sonnet.md`

## Open Questions

1. **By what rule does the implementer hand over?** No context-usage signal
   reaches a Fable- or Opus-class sub-agent in Claude Code. The candidates the
   findings leave: a count the agent can make itself (phases completed in this
   dispatch, the plan's phase total); the agent's own judgment, stated in
   words; a platform bound in the agent file (`maxTurns` returns a partial
   result that can be resumed; `autoCompactWindow` only moves compaction); or
   a combination. The human's figure is "roughly 300k tokens"; the agent
   cannot read a token count.
2. **What does a hand-over return look like, and can it happen inside a
   phase?** Between phases, today's `done` with `Phase N/M` and a moved
   `progress:` already continues the loop. Inside a phase there is no status
   and no log state for "stopped without a failure" (`Partial` today means an
   exhausted fix loop and returns `needs decision`). Whether `phase:` /
   `phases:` and the summary's `Phase N/M` keep their meaning, and whether the
   "not small" return uses an existing status with `artifact: none` or a new
   value, both touch the return-shape span (`agent-returns.md`, six `## Return`
   sections, `work-loop.md`, `work-dispatch.md`); `agent-returns.md:38-39`
   says the implement step returns `needs decision` only for an exhausted fix
   loop.
3. **How does the table tell the direct path's states apart after a crash?**
   (a) After "not small" and before the research commit the disk shows a
   Small intent with no research and no plan, exactly as before the dispatch;
   the new row would match again. (b) After the short plan is committed and
   before its first log block, row 8 matches: presentation, the brief check
   and — under `Plan stop: always` or without the line — an approval stop,
   with `research:` missing from both payloads. Whether a signal on disk
   (in the plan, or the order of the rows) covers these, or the repeated
   dispatch is accepted, is undecided. A new row also renumbers every lane's
   start rows unless it is appended after row 10, which a first-match table
   does not allow for a subset condition.
4. **Who records the base commit on the direct path, and what does the
   implementer get for `research-baseline:`?** The orchestrator can take
   `git rev-parse HEAD` before the dispatch as today (no plan exists to grep),
   or the builder can record its own HEAD when it writes the plan; the gate's
   diff is the same either way because it excludes `thoughts/`. For the state
   check, `none` currently means "treat the research as potentially stale";
   with no research document the field either is absent, keeps `none` with a
   second meaning, or Step 7 point 1 is skipped when `research:` is `none`.
5. **Does the direct path keep a check on the builder's own plan criteria?**
   The gate judges the intent's criteria and the short plan's criteria alike;
   the plan's are written by the agent whose work they judge, and the
   challenger's plan checklist (criteria verifiable, a test per phase, every
   intent criterion covered) does not run. For a quickfix the intent's
   criteria are also written without a human. The intent's outcome says "no
   researcher, planner or challenger dispatch".
6. **What do `/tce:research`, `/tce:plan` and `/tce:implement` do for a Small
   intent without research and plan?** Today `/tce:research` would research it
   (and thereby move it to the full path), `/tce:plan` says "No research …"
   and `/tce:implement` says "No plan … run `/tce:plan` first", which for a
   Small intent points at a step the direct path never takes. Whether
   `/tce:implement` starts from the new row, and what the other two print, is
   a lane decision in three commands.
7. **Which model and which effort for which agent?** On record: one ticket's
   token split (implementers 36%, verifier with the gate 26%, orchestrator
   16%, research with sub-agents 10%), the policy "aliases only, never on a
   command, each proven on a real dispatch", the two `haiku` locators, and no
   quality comparison per model for any tce agent. The docs add that a
   sub-agent on a model other than the session's does not take the session's
   effort level, and that `xhigh`/`max` exist only on some models. The five
   step agents whose unquoted description contains `": "` match the pattern
   two open upstream reports tie to an ignored `model:`; none of them has
   been observed with a pin. Thirteen
   agents are in scope ("the step agents and the research sub-agents"); the
   plan-compliance-checker is neither by name. How a pin is proven when the
   session model equals the pinned alias (TP-0029's runbook runs each dispatch
   under two session models) belongs to the same decision.
8. **Is the outdated `CLAUDE_CODE_SUBAGENT_MODEL` statement in the tle text
   corrected in this ticket?** `.claude/rules/tle.md:110-113` and
   `plugins/tle/README.md:136` say the variable outranks frontmatter; since
   v2.1.251 it does not (it needs `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1`). The
   intent lists tle under Out, asks to "verify" the contradiction, and
   requires that "`CLAUDE.md` states the policy" for tce's pins, which would
   then sit beside a tle rule saying the opposite about the same variable.
9. **Where does each agent write a concern, and does the dossier's
   counted-facts line change?** Researcher: the research template has no
   section for it. Planner: `## Decisions` holds decisions, and the template
   has no risk or concerns section. Implementer: the `**Issues**` line exists,
   but the log format is to stay unchanged. Verifier: `## Verification` has a
   fixed skeleton. The plan-challenger and the presenter are read-only, so a
   challenger's `human` items need another writer or stay out. The
   counted-facts line is read by the closeout summary and spans three files;
   it has no concerns count today.
10. **What does the log's `**Commit**` line hold with one commit per phase?**
    The intent keeps the log format unchanged and drops the second commit; a
    commit cannot contain its own hash and amending is forbidden. The line
    currently reads "`abc1234` <commit subject>". TP-0045e noted the subject
    line or the parent's hash as the only things a single commit can record.
    Step 0 (the stray plan edit) and `work.sh artifact`'s "committed" check
    depend on the answer.
11. **1.9.0 or 2.0.0?** The standing rule and every precedent say a minor
    bump for new behaviour, and no config file breaks. Against it stands that
    `/tce:commit` stops running a project's tests for every consumer, which
    the intent itself flags.
12. **What happens to texts the intent puts out of scope but which describe
    the changed behaviour?** `references/plan-document-template.md:213-215`
    says "A phase is one implementer dispatch, one verification and one
    commit, so every further phase costs a fresh context that re-reads
    everything" and is part of the fix-loop span; the direct mode writes its
    short plan from "the same template", whose reader is the planner
    (`plan-document-template.md:1-31`). The intent lists the plan template
    under Out.
13. **Do `commit.md`'s remaining items keep their letters, and does item a)
    stay?** Item a) only selects whether b) to d) run. The rules and three
    historical plans refer to the branch check as "item h)"; nine agent sites
    and seven command sites ask for a "docs-only commit".

## Practice candidates

1. Small means at most two phases and no design question. — 3 tickets: TP-0045c, TP-0049b, TP-0049c
2. Stale wording is corrected in the ticket that rewrites the text carrying it, and left alone elsewhere. — 2 tickets: TP-0045c, TP-0045f
3. A loop behaviour is verified from a hand-seeded scratch state that isolates it, not through a full run. — 2 tickets: TP-0045e, TP-0049b
4. A point-of-use read is written "Read `<path>` **now — in full**". — 8 places: `plugins/tce/agents/planner.md`, `plugins/tce/agents/verifier.md`, `plugins/tce/agents/implementer.md`, `plugins/tce/agents/presenter.md`, `plugins/tce/agents/plan-challenger.md`, `plugins/tce/agents/researcher.md`, `plugins/tce/commands/quickfix.md`, `plugins/tce/references/work-loop.md`
5. An agent's `## Return` section shows a filled-in block and ends with a "Which values go together:" list. — 6 places: `plugins/tce/agents/implementer.md`, `plugins/tce/agents/verifier.md`, `plugins/tce/agents/planner.md`, `plugins/tce/agents/plan-challenger.md`, `plugins/tce/agents/presenter.md`, `plugins/tce/agents/researcher.md`
6. A step agent's description opens "Internal to … — not for direct use." and closes "Returns a tce-return block." — 6 places: the six step agents under `plugins/tce/agents/`
7. An agent's `## What you receive` opens "The orchestrator's prompt carries exactly these fields:" and ends with the optional `note:` field. — 6 places: the six step agents under `plugins/tce/agents/`
8. A tce agent that writes and commits carries `disallowedTools: AskUserQuestion`; a read-only agent carries a `tools:` allowlist. — 12 places: `plugins/tce/agents/implementer.md`, `verifier.md`, `planner.md`, `researcher.md` (denylist); `plan-challenger.md`, `presenter.md`, `plan-compliance-checker.md` and the five codebase and thoughts agents (allowlist)
9. An agent whose commit would ask or fails returns `blocked` with what the commit workflow said. — 4 places: `plugins/tce/agents/implementer.md`, `plugins/tce/agents/verifier.md`, `plugins/tce/agents/planner.md`, `plugins/tce/agents/researcher.md`
10. An agent that runs checks uses the Bash tool's maximum timeout, redirects the output to a file under `tce/` in the git directory and never runs a check in the background. — 2 places: `plugins/tce/agents/implementer.md`, `plugins/tce/agents/verifier.md`

## Impact Analysis

### Existing Usages Found

**The implementer (`tce:implementer`)**

- `plugins/tce/references/work-loop.md:318-321` — dispatched once per remaining phase, `mode: phase`
- `plugins/tce/references/work-loop.md:335-337` — dispatched with `mode: fix` after a verifier `needs decision`
- `plugins/tce/references/work-dispatch.md:132-139` — the two payloads; `:69`, `:78-82` — row 7 and its notes
- `plugins/tce/commands/implement.md:2`, `:11`; `plugins/tce/README.md:325-327`, `:430` — describe one phase per dispatch

**`/tce:commit` (`tce:commit`)**

- Nine Skill-tool sites in four agents and seven prose sites in three commands and the loop (section 2)
- `plugins/tce/agents/implementer.md:154-155` — relies on it to run "the project's full pre-commit checklist"

**The `research:` payload field**

- `plugins/tce/references/work-dispatch.md:108-143` — planner (4 modes), plan-challenger (2), presenter (3 kinds), implementer (2), verifier
- `plugins/tce/references/work-loop.md:312-317` (Step 7 point 1), `:390-396` (Step 11 point 4)
- `plugins/tce/agents/implementer.md:40`, `:58-60`; `verifier.md:39`, `:52-56`; `presenter.md:61`, `:72-76`; `plan-challenger.md:32`, `:42-44`; `planner.md:48`
- `plugins/tce/references/dossier-template.md:83` — `Research: [path]` under `## Artifacts`

**The position table's row numbers**

- `plugins/tce/commands/research.md:38-47`, `plan.md:40-51`, `implement.md:43-56`, `quickfix.md:69`
- `plugins/tce/references/work-loop.md:307-308`, `:366-369`, `:400-401`; `work-dispatch.md:74-82`
- `.claude/rules/tce/step-loop.md` (row 8, row 1)

**The implementation log and `stage.sh`**

- `plugins/tce/scripts/stage.sh:136-159` — reads phase headings, the log heading and the first `Status` line
- `plugins/tce/commands/list.md:87-148` — parses `stage.sh`'s record
- `plugins/tce/agents/verifier.md:141-152` — counts fix rounds and collects `**Issues**` lines from the logs
- `plugins/tce/references/work-loop.md:319`, `:325-326`, `:335` — greps `**Base commit**` and `Final fix rounds`
- `evals/fixtures/fenced-headings/` — a fixture that counts `## Phase N:` headings (its own script, not `stage.sh`)

**The intent's `size:` line**

- `plugins/tce/agents/presenter.md:110-113`, `plugins/tce/references/work-brief.md:110-114` — the only readers
- `plugins/tce/commands/intent.md:387-388`, `:555` — the writers

### Current Contract

- **Implementer, `mode: phase`** — Input: the common block, `research:`, `plan:`,
  `research-baseline:`, `phase:`, `phases:`, optionally `base-commit:`. Output:
  one phase's changes, its log block, two commits, a `tce-return` with `step:
  implement` and `Phase N/M` in the summary. Assumptions: a plan and a research
  document exist; the given phase is the only one touched; the plan is
  committed when it returns (`work.sh artifact`).
- **`tce:commit`** — Input: the session's or agent's staged changes and the
  profile. Output: a commit in the project's convention, or a prose question
  from the branch check. Assumptions by callers: a docs-only commit runs no
  checks; a code commit is green when it lands.
- **Position table** — Input: `stage.sh`, `ticket.sh`, the listed greps.
  Output: the first matching row. Assumptions: a plan without a log is an
  unstarted plan awaiting presentation; "no research" always means research is
  next.
- **`stage.sh`** — six lines per ID, `source: log | sidecar | unknown |
  no-plan`; a plan written by any author is counted the same way.
- **Gate** — criteria from the ticket, the intent and the plan; the diff from
  the plan's first `**Base commit**`, excluding `thoughts/`.

### Adaptation Requirements

These are the places whose current text states the behaviour the intent
changes; what each becomes is the plan's decision.

- `plugins/tce/agents/implementer.md:3-30`, `:44-50`, `:60-62`, `:127-128`, `:152-158`, `:202-230` — one phase, the mode list, the re-read ban, the checks, the two commits, the return and the envelope
- `plugins/tce/commands/commit.md:2`, `:10-20`, `:26-43` — description, the profile read "before running the checks", items a) to d)
- `plugins/tce/references/work-loop.md:310-321`, `:339-342`, `:390-396` — Step 7's per-phase dispatch and research grep, the concerns passed to the dossier, the presenter's `research:`
- `plugins/tce/references/work-dispatch.md:38-72`, `:104-155`, `:196-197` — signals, rows, payloads, bounds, concerns
- `plugins/tce/agents/verifier.md:39`, `:52-56`, `:150-152` and `presenter.md:61`, `:114-118` — `research:` and the sources of `## Concerns`
- `plugins/tce/commands/quickfix.md:2`, `:13-14`, `:68-90`, `:100-104` — the lane's agents and the planner-based not-small stop
- `plugins/tce/commands/work.md:2`, `implement.md:2`, `:11`, `:43-56`, `research.md:38-47`, `plan.md:40-51` — descriptions and row numbers
- The frontmatter of the thirteen files under `plugins/tce/agents/`
- `plugins/tce/README.md:12`, `:241`, `:250`, `:287`, `:325-327`, `:430`, `:445-449`
- `.claude/rules/tce/step-loop.md` — the pin bullet, "Nothing reads `size:` yet", the re-read rule's sentence on the implementer, the gate rule's criteria and base-commit description, the envelope sentence
- `plugins/tce/.claude-plugin/plugin.json:3`, `.claude-plugin/marketplace.json:15`, `plugins/tce/commands/init.md:820-825`

### Backward Compatibility Options

Recorded as what the existing text makes possible, without a choice between
them.

- **Plans and logs written before this release**: `stage.sh` and the log
  format are unchanged by the intent, so an existing plan with per-phase logs
  and two commits per phase reads the same. A plan interrupted under 1.8.0
  between its two commits is what step 0 handles today.
- **Intents**: every intent on disk has a `size:` line; an intent without one
  matches no size-based condition and falls to the existing rows. An intent
  with `size: Small` that already has research (`2026-11-08-list-full-ticket-titles.md`)
  matches row 9 and stays on the full path.
- **`research:` as an optional value**: the presenter's chain already says
  "(when given)"; the other four consumers state the path unconditionally.
  `ticket: none` is the existing precedent for a `none` value that shortens
  the read chain.
- **Profiles**: the intent adds no profile section. A profile stamped 1.8.0
  gets the version warning from `work.sh preflight` after the bump until
  `/tce:init` or `/tce:refresh` restamps it; the Plan-stop bullet is the one
  entry init would walk.
- **Consumers who rely on `/tce:commit` running their checks**: the commands
  stay in the profile and in the allowlist; the discussion's stated net is
  the verifier's full run and CI, and "a project that wants another policy
  writes a line into its `CLAUDE.md`" (intent, Out).
