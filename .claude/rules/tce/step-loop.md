---
paths:
  - "plugins/tce/**"
---

# tce — the step loop and its documents

Part of this repository's instructions; the cross-plugin rules and the list of
rules files are in the root `CLAUDE.md` ("Where the rules live"). tce's other
rules are in `overview.md` and `project-config.md` next to this file, and in
`../tce-tmt.md`.

## The plan-compliance gate must stay wired across the verifier and the loop (TP-0020)

`plugins/tce/agents/plan-compliance-checker.md` is the plugin's one **non-research
(verification) agent** — a fresh-context, read-only subagent that the `verifier`
runs after final verification and **before** the ticket's done transition, in every
step command whose lane reaches verify (`/tce:work`, `/tce:implement`,
`/tce:quickfix`). It receives **only** the combined criteria list (the ticket's
acceptance criteria — none for a ticketless intent — the intent's, and the plan's
Automated/Manual success criteria) and the implementation diff — never the
ticket, plan, research, or the reasoning that produced the code (that isolation is
the point: a checker that can rationalize gaps away is worthless). It returns one
verdict per criterion (met / not met / cannot verify from diff / needs human
verification); any "not met" **blocks** the done flip and loops back into the fix
flow, and Manual items are reported as needing human verification, never silently
passed. It is **criteria-coverage-only by hard prompt constraint** — it keeps
the three-part `## CRITICAL:` / `## What NOT to Do` / `## REMEMBER:` envelope,
which the researcher and the codebase agents carried until TP-0049b rewrote
them in plain style — no quality/style/security commentary, no suggestions.

The gate spans three files that must move together:

- `plugins/tce/agents/plan-compliance-checker.md` — the agent (its read scope:
  **may** read post-change source, **may not** read `thoughts/` docs).
- `plugins/tce/agents/verifier.md` — **runs** the gate (TP-0045b): it assembles the
  criteria and the diff from the baseline the loop resolved, dispatches the checker
  with only those two, then attempts the items the checker could not settle before
  escalating (TP-0032's attempt-before-escalate consumer). The checker itself is
  unchanged.
- `plugins/tce/references/work-loop.md` — Step 8 resolves the base commit (the
  plan's first-phase `**Base commit**`, which the `implementer` records so the diff
  is precise) and runs the bounded fix loop; Step 11's Closeout records the gate
  and gates the done transition on it. The lanes of `/tce:implement`,
  `/tce:quickfix` and `/tce:work` only name these steps.

**RULE: When you change the closing flow, the criteria sources, the diff
mechanics, or the agent's contract, update the agent file, `verifier.md` and
`work-loop.md` in the same commit.** The agent, being a subagent and not a Skill-invocable command, carries no
`disable-model-invocation` classification — TP-0017 is unaffected, and no manifest
entry is needed (agents are auto-discovered from `agents/`).

**The gate's baseline is resolved by a shipped script, not by prompt prose
(TP-0030).** `plugins/tce/scripts/baseline.sh` turns a recorded SHA into a usable
one: a base commit recorded on a branch that is later squash- or rebase-merged is
not an ancestor of the merged history, so the gate's `git diff` would fail with
`fatal: bad object` (fresh clone) or silently report the branch's own squashed-away
changes as the implementation (originating clone). The script probes **reachability**
with `git merge-base --is-ancestor`, never mere existence — `git cat-file -e`
succeeds on the dangling commits a deleted branch leaves behind, which would make
the behaviour differ between the author's machine and CI — and falls back to the
commit that introduced the document into the current history. It is invoked only
from `work-loop.md` (Step 7 resolves the research baseline for the implementer's
state check, Step 8 the gate baseline before dispatching the verifier; the
verifier diffs from it), so
**the script joins the same-commit span above: change the baseline mechanics and
you update `baseline.sh`, `work-loop.md` and `verifier.md` together.** The
`plan-compliance-checker` agent is *not* part of that span — it never sees or
computes the baseline (it has no `Bash` tool); the diff always arrives
pre-computed.

## The intent spans a template, a command and the discovery (TP-0045a)

An **intent** (`thoughts/shared/intents/`) is the agent-facing agreement on what a
ticket — or ticketless input — means in this codebase: scope, observable outcome,
anchors, acceptance criteria (each with its `check:`), decisions (each with its
rejected alternative), open questions, and in its frontmatter the size the agent
decided and the design-exploration record (`design:`). `/tce:intent` authors it
with the human; the ticket is read and never modified. Ticket intents are named
`YYYY-MM-DD-[PREFIX]-XXXX-<slug>.md`, ticketless
ones `YYYY-MM-DD-<slug>.md` (TP-0045c: every step command and `/tce:work` take
one by path; see the ticketless naming span below). There is at most one intent
per ticket — a re-run updates it. `/tce:intent --autonomous "<description>"`
(TP-0045c, `/tce:quickfix`'s only Skill edge) writes a ticketless intent without
dialogue, or returns `insufficient: <criterion> — …` and writes nothing.

Discovery: `ticket.sh`'s recursive substring match finds intents with no change;
`stage.sh` reports them as the sixth record line (`intent:`), and `/tce:list`
shows an Intent column. The step agents read the intent right after the ticket,
and every step command refuses to run without one (`work-loop.md` Step 3).

`/tce:intent` runs `branch.sh create` before its existing-intent lookup: under
Branch per ticket the branch is cut from the *fetched* remote base, so an intent
committed on the local base before the branch exists would be missing from the
ticket branch. That is why `intent.md` is the `create` site for new intents in
the TP-0031 span (`project-config.md`).

Since TP-0048 `/tce:intent` shows no draft and no closing summary of its own:
every round is two lines of understanding plus numbered prose questions (scope
matching first), the intent is written and committed after the last round, and
the command then dispatches `tce:presenter` with `kind: intent` and prints its
return; a correction rewrites the intent in place and presents again. It runs
no `work.sh preflight` — the presenter is read-only and dispatches nothing, so a
background run only delays its one result. `--autonomous` stays one line and
dispatches nothing.

Since TP-0049b the dialogue is **one interview** for every size — no tracks, no
phase that gates on the human confirming something. It asks about scope and
outcome, and about a criterion only on doubt; the agent writes the criteria,
each with how it is checked (`check: human — …` for what only a human can
judge, which the presenter lists as an exception), and **decides the size**
from stated signals without asking — the presenter shows it as a fixed
`Size:` line of the intent summary (`work-brief.md`). For scope and size it
may read code around the anchors and dispatch one `tce:codebase-locator`;
`--autonomous` keeps Grep and Glob only and writes `size: Small`. Since
TP-0049c the step loop reads `size:`: `Small`, with neither research nor a
plan on disk, is position row 10, the direct path (the orchestrator rule
below) — so the size is load-bearing, and `intent.md`'s "Size" section tells
the agent what Small triggers.

The **design-exploration decision** (TP-0045h, absorbed by TP-0049b) is a step
of `/tce:intent` after the sufficiency test — not a fourth criterion, so the
two-copies rule below is untouched — and its outcome is the intent's `design:`
frontmatter line: a `DECISION.md` path, `plan directly — <reason>`, or
`pending`. `work-loop.md` Step 3 greps the line and stops on `pending` before
any dispatch (the signal is listed in `work-dispatch.md`); `planner.md`
follows the record and keeps its own question only for intents without one;
`--autonomous` returns `insufficient: design — …` for a non-trivial UX change.
`/tce:intent` is the line's only writer: `commands/design_explore.md` takes a
ticket ID or intent path, names its folder
`thoughts/shared/mockups/<YYYY-MM-DD>-<ID>-<slug>/` and commits it through
`/tce:commit`, and `/tce:intent` finds the committed `DECISION.md` by that
folder name. `ticket.sh` matches file basenames, so it does not list the
decision; the record carries the path.

**RULE: When you change the intent's sections, frontmatter or naming, update
`plugins/tce/references/intent-document-template.md`, `commands/intent.md`,
`scripts/stage.sh` (if naming or location) and `commands/list.md` in the same
commit. When you change the `design:` line's values or the mockup folder's
name, update `intent.md`, the template, `references/work-loop.md` (Step 3),
`references/work-dispatch.md` (signals), `agents/planner.md` and
`commands/design_explore.md` together; when you change the criteria line's
`check:` form or the size line, update `references/work-brief.md` and
`agents/presenter.md` with them — and for the size line's name or values
also `references/work-dispatch.md` (the signal and row 10) and
`references/work-loop.md` (Step 7), which act on `Small`.**

## tce: the step commands are orchestrators (TP-0045b, TP-0045c)

`/tce:work`, `/tce:research`, `/tce:plan`, `/tce:implement` and `/tce:quickfix`
run each step in a fresh agent — `researcher`, `planner`, `plan-challenger`,
`implementer`, `verifier` (which dispatches the unchanged
`plan-compliance-checker`) and `presenter` (TP-0048: the read-only agent that
writes every human-facing summary from a fresh context; `/tce:intent`
dispatches it too; the `plan-challenger` checks the plan in `mode: plan` and
the presenter's plan brief or delta in `mode: brief`, one round) — and keep nothing in their own context but paths,
returns and the ticket (or, ticketless, the intent). Each step is described
**once**: its working in its agent, the dispatch / ask / resume loop in
`plugins/tce/references/work-loop.md`. A command carries only its **lane** —
which position rows it starts from, which steps it runs, what it prints
otherwise — and reads `work-loop.md` at point of use. **No command re-describes
a step inline**; a step change is an agent edit, a loop change is a
`work-loop.md` edit.

Since TP-0049b **the run stops at most once at the plan** (Step 6). The
planner has no question round: it decides routine points itself
(`*(decided for you)*`) and asks only where readings lead to materially
different work, the choice is costly to reverse or only the human has the
input. It writes a committed **draft** first (`mode: write`); what it asks is
the plan's `## Questions for you` section, in `work-brief.md`'s question
layout, and exists only while questions are open. The presenter copies the
questions into the brief, the loop greps the plan for that heading
(`work-dispatch.md`'s signals) and stops for the answers when it is there;
when it is not, the profile's **Plan stop** line decides (`project-config.md`,
"Agreed profile sections"): approval under `always` or without the line, no
stop at all under `questions only`. The reply resumes the planner with
`mode: answer`, which folds the answers in as `*(yours)*` decisions and
removes the section, and the build starts **without a second presentation**
(under `always` a free-text push-back still gets `mode: revise` and a delta;
under `questions only` it travels as `push-back:` on `answer`). The state is
on disk, so a new session asks again: a draft is position row 8 like any
unstarted plan — `stage.sh` ignores the section — and `/tce:implement`, which
treats row 8 as approved, runs Step 6 from point 4 first when the grep finds
it. `/tce:quickfix` stops at the plan for questions only. The practice
candidates left the planner with the round: the presenter lists them at the
end of the run (`project-config.md`, "Standing rules").

Since TP-0049c **one implementer carries a plan through its phases** (Step 7).
A dispatch names the phase to start with (`phase:`); the implementer builds
from it onward — one log block and **one commit per phase** — and hands over
at a phase boundary when its context has grown heavy. The hand-over rule
lives in `agents/implementer.md` only (its step 8: counts the agent can make
itself, because no context figure reaches a sub-agent), and a hand-over is an
ordinary `done` return. The loop re-runs `stage.sh` after each return,
dispatches again while phases remain, and stops as `blocked` when a `done`
return logged no phase. The checks run **where they inform, and once in
full**: per phase the implementer runs the phase's Automated criteria, the
tests meaningful to that phase, and typecheck and lint or format; the
verifier runs every suite once; `/tce:commit` runs none (a project that wants
checks before every commit says so in its own `CLAUDE.md`). The log's
`**Commit**` line holds the phase commit's subject, not its hash, so no
second commit follows a phase; `stage.sh` never read that line. What an
interrupted dispatch left uncommitted is committed as that phase's commit
after its checks ran again (the implementer's step 0). This contract is
written down in `agents/implementer.md`, `references/work-loop.md` (Step 7),
`references/work-dispatch.md` (the payload and the note under the table),
`commands/commit.md`, `references/plan-document-template.md`,
`agents/planner.md` (which tests a phase names) and `plugins/tce/README.md`;
a change to the dispatch granularity, the hand-over rule or who runs which
checks touches all of them.

Since TP-0049c **a Small intent takes the direct path**. Position row 10 —
no research, no plan, the intent's `size:` line says `Small` — sits before
"no research" (now row 11), because a first-match table needs the narrower
condition first. Step 7 dispatches the implementer in `mode: direct` with
`research: none` and a `base-commit:` the orchestrator read. It reads the
code around the anchors and writes a short plan — at most two phases, the
planner's template and naming, no questions section — with phase 1's log
block holding the base commit, commits it alone, and continues as in
`mode: phase`. No researcher, planner, challenger or brief runs and there is
no plan stop; verifier, gate and dossier are unchanged. The gate's
independent criteria on this path are the intent's: nobody challenges the
builder's own phase criteria, and the verifier judges the intent's criteria
whatever the short plan says. When the work needs more than two phases, a
design question or a question only the human can settle, the implementer
writes nothing and returns `done` with `artifact: none` and a summary that
starts `Not small:`; the loop then runs Step 5 in the same run without
re-deriving the position, and the committed research document is what puts
the intent on the full path (row 9) from then on. Two crash cases follow
from what is on disk. After "not small" and before the research commit the
state is row 10 again, and the direct dispatch repeats — no agent may edit
the intent, so there is no marker. After the short plan's commit `stage.sh`
reports `0/N` with `source: log`, so the run resumes on row 7 and never on
row 8, which would brief and stop on a plan nobody is meant to approve.
`research: none` goes to the implementer, the verifier and the presenter's
dossier dispatch, and such a payload has no `research-baseline:` line. The
lanes: `/tce:work` and `/tce:quickfix` take row 10 and go on with research
after "not small" (quickfix's own not-small stop still applies to a
planner's draft); `/tce:implement` builds directly and prints its not-small
line; `/tce:research` researches a Small intent when asked, which is how the
human overrules the size; `/tce:plan` names both commands. The contract is
written down in `references/work-dispatch.md` (signal, row, notes,
payloads), `references/work-loop.md` (Step 7, and `research: none` in Steps
8, 9 and 11), `references/agent-returns.md`, `agents/implementer.md`,
`agents/verifier.md`, `agents/presenter.md`,
`references/dossier-template.md` (the Research line),
`references/plan-document-template.md` (its readers), the five lanes,
`commands/intent.md` ("Size"), `references/intent-document-template.md` and
`plugins/tce/README.md`; a change to the row, the mode, the "not small"
return or `research: none` touches all of them.

The mechanism rests on platform facts that are not visible in any one file:

- **Foreground is required, and checked — for every step command.** In an
  interactive session subagents
  run in the background by default, and a background agent's own dispatches
  return asynchronously — the researcher's fan-out would arrive after it
  finished. `work.sh preflight` (`work-loop.md` Step 0) refuses the run unless
  `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1` and `BASH_DEFAULT_TIMEOUT_MS` ≥
  600000 are set (under that variable, a Bash command that reaches its timeout
  is stopped, not backgrounded). It also compares the profile's
  `tce-config-version` with the plugin's and warns, never refuses, when the
  profile is older (TP-0045d); the warning's words and the instruction to
  print them are in `work.sh`'s output, because real runs follow them there.
  There is no inline fallback: it would be the
  second step description TP-0045c removed.
- **Prose questions, kept by the allowlist (TP-0048).** A command's
  `allowed-tools` grant lasts one turn. The plan stop — the brief's
  questions, or the approval — and every other question are asked in prose
  and end the turn, so the reply arrives in a later turn without that grant. The loop's five shipped scripts (`ticket.sh`,
  `stage.sh`, `branch.sh`, `baseline.sh`, `work.sh`) are therefore in the
  allowlist `/tce:init` offers — `Bash(<home>/.claude/plugins/cache/*/tce/*/scripts/<x>.sh *)`
  for a marketplace install (the version directory sits after `tce`, so the
  `*` must too; verified on a real run), the absolute script path for a
  directory-loaded tce — and a reply in a later turn runs without prompts.
  AskUserQuestion stays only in `/tce:init`, `/tce:refresh` and `/tce:ticket`.
- **Scripts run only in the orchestrator**, so every command that runs the loop
  grants, in its own `allowed-tools`, the scripts its lane's steps call. The grant does not reach subagents,
  so the agents receive paths and values (`references:`, `baseline:`,
  `base-commit:`) and never call a `${CLAUDE_PLUGIN_ROOT}` script. What they
  need without a prompt — reading tce's references, editing `thoughts/shared/`,
  local git, the profile's commands — is the allowlist `/tce:init` offers,
  which since TP-0048 also carries the scripts for the orchestrator's own
  later turns (bullet above).
- **`/tce:init`'s allowlist append is the third sanctioned `settings.json`
  edit** (after `/tmt:init`'s hook removal and `/tsf:init`'s append): only on
  explicit approval, surgically, re-offered on re-run; `/tce:refresh`
  re-offers the five script entries the same way when they no longer match
  the resolved plugin root (append only). Its one removal
  (TP-0045g) is tce's own stale `Read(<plugin root>/**)` entry — the
  single-slash form up to 1.7.0 wrote, which never matched — by exact string,
  in the same approval. **Never widen it — never `git push`, never `gh`, never
  any other key, never any other removal.** The five script entries are not a
  widening: they are read-only or tce-scoped helpers tce ships for the loop,
  and none of them pushes. Pushing and `gh pr create`
  are granted only in `work.md`'s and `quickfix.md`'s own `allowed-tools`,
  for delivery — the other lanes never deliver.
- **Only "exists, non-empty, committed" is checked mechanically**
  (`work.sh artifact`). No script parses an agent's return or an
  agent-authored document; the orchestrator reads returns as text, and the
  plan challenger and the verifier — agents — check content.
- **Position is on disk.** `stage.sh`, `ticket.sh` and a handful of plan
  headings (`work-dispatch.md`'s position table) decide the next step, so a run
  interrupted anywhere resumes with the same command and argument in a new
  session. Position row 1 (`undelivered:`) exists so a standalone
  `/tce:implement` under Pull request delivery leaves work `/tce:work` still
  delivers.
- **No tce agent is pinned, by decision (TP-0049c, which settles TP-0045k).**
  The six step agents, the plan-compliance checker and the four research
  sub-agents (`codebase-analyzer`, `codebase-pattern-finder`,
  `thoughts-analyzer`, `web-search-researcher`) are `model: inherit`, and no
  agent carries an `effort:` line, so they follow the session's model and
  effort: the user chooses the model for the whole process by running the
  session on it. This is the settled policy, no longer a placeholder until
  cost data arrives — never add a pin or an `effort:` line to save cost.
  Never add a `model:` to any step command (TP-0024) — TP-0045c deleted the
  one model-pinned wrapper command for that reason. The two locators
  (`codebase-locator`, `thoughts-locator`) keep `model: haiku` (TP-0017).
  **Precedence** (read from the docs on 2026-11-23, observed the same day on
  Claude Code 2.1.330): an agent file's `model:` line, `inherit` included,
  outranks `CLAUDE_CODE_SUBAGENT_MODEL` since Claude Code 2.1.251, and
  `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` (2.1.257 or later) restores the
  override for every agent. `plugins/tce/README.md` ("Agents") tells
  consumers to set the pair; change one text and you change the other. The
  sentence in `.claude/rules/tle.md` that the variable outranks frontmatter
  predates 2.1.251 and waits for a tle ticket. **Observed** under a session
  on `opus` (`claude-opus-5-5`): both locators resolved to
  `claude-haiku-5-5` and `codebase-analyzer` to the session's model; with
  `CLAUDE_CODE_SUBAGENT_MODEL=haiku` alone `codebase-analyzer` stayed on the
  session's model, with `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` added it ran on
  `claude-haiku-5-5`; with `sonnet` and the force flag `codebase-locator`
  ran on `claude-sonnet-5-5`. Produced by one-line headless dispatches in a
  scratch project (`--plugin-dir`, `--setting-sources project`,
  `--model opus`), the model read from `message.model` in the sub-agent's
  transcript (the runbook in `tle.md`). Not covered: the six step agents
  and the other `inherit` agents, an `effort:` line, an interactive session
  and the desktop app.

Six same-commit spans:

- **Loop** — the step sequence, the position table, the stop rendering and the
  lane format: `references/work-loop.md`, `references/work-dispatch.md`,
  `references/work-brief.md`, `agents/plan-challenger.md` and
  `agents/presenter.md` (Step 6's draft → plan check → presenter → brief
  check → plan stop order, its one-round bound, and no presenter after the
  answers) and the lanes in `commands/work.md`,
  `research.md`, `plan.md`, `implement.md` and `quickfix.md` (a renumbered
  position row changes every lane's start rows; `implement.md`'s row 8 and
  `quickfix.md`'s Step 6 name the questions grep; every lane says what it
  does on row 10, and `implement.md` carries the lane's not-small line).
- **Return shape** — the `tce-return` block, its status vocabulary, fields and
  retry note, and the planner's modes (`write`, `answer`, `revise`,
  `challenge-fix`) with their fields: `references/agent-returns.md`, the six
  agents' `## Return` sections (each a filled-in copy, the TP-0039 lesson),
  `references/work-loop.md` and `references/work-dispatch.md` (whose payloads
  mirror the agents' "What you receive").
- **Brief and question layout** — `references/work-brief.md`,
  `agents/planner.md` (the plan's questions section and change lines),
  `references/plan-document-template.md` (the `## Questions for you` heading
  and its item layout), `agents/presenter.md` (the brief's questions block),
  `agents/plan-challenger.md` (`mode: brief` checks the layout, the questions
  included), `references/work-loop.md` (Step 6, which greps the heading) and
  `references/work-dispatch.md` (the signal). `work-brief.md`'s Full values mirror the profile template's
  `## Presentation` Full bullet.
- **Fix-loop counter** — `- **Fix rounds**: n/3` per phase and
  `- **Final fix rounds**: n/3` on the last phase, bound 3:
  `references/plan-document-template.md`, `agents/implementer.md`,
  `agents/verifier.md`, `references/work-dispatch.md` and
  `references/work-loop.md` (Step 8).
- **Ticketless naming** — `ticket: none` marks a ticketless payload, the
  intent's slug (filename minus `YYYY-MM-DD-` and `.md`) is the document ID, and
  research, plan and dossier are named `YYYY-MM-DD-<slug>.md`, found by passing
  the bare slug to the unchanged `stage.sh` / `ticket.sh`:
  `references/work-loop.md` (Entry), `references/work-dispatch.md` (common
  block), `agents/researcher.md`, `agents/planner.md`,
  `agents/implementer.md` (`mode: direct` writes the short plan under the
  planner's names), `agents/verifier.md`,
  `references/dossier-template.md` and `commands/intent.md` (the Autonomous
  mode's slug-uniqueness rule — the only guard against a slug that the
  delimited match would confuse with another document; under Branch per
  ticket it also covers branch names, since `branch.sh create` would resume
  an existing same-named branch).
- **Concerns** (TP-0045i, absorbed by TP-0049c) — an agent that returns a
  concern also writes it into its own artifact, and the dossier is collected
  from disk, so a run resumed in a new session loses none; the orchestrator's
  bullets still travel to the dossier dispatch, as a second copy:
  `references/agent-returns.md` (who writes where),
  `agents/researcher.md` and `references/research-document-template.md` (a
  `## Concerns` section after Open Questions, present only with a concern),
  `agents/planner.md` and `references/plan-document-template.md` (the same
  after `## Decisions`; `stage.sh` does not read it), `agents/implementer.md`
  (an entry of the phase log's `**Issues**` line that starts `concern:` —
  the log's fields are unchanged), `agents/verifier.md` (its own concerns
  are the "For you to check:" bullets; `mode: dossier` collects all of them,
  each once), `references/dossier-template.md` (the `## Concerns`
  description; the counted-facts line has no concerns count),
  `references/work-loop.md` (Step 4's `done with concerns` bullet, Step 9)
  and `references/work-dispatch.md` (the verifier's `concerns:` line, the
  rendering note). The plan-challenger's human items and a presenter's
  concern stay in the run only: both agents are read-only by design, and
  the challenger's notes are printed with the brief.

**RULE: change any of these and you update every file of its span in the same
commit.** The dossier's counted-facts line and filename add
`references/dossier-template.md`, `agents/verifier.md` and `work-loop.md`.

## Consuming commands must re-read their input context documents (TP-0013)

The tce workflow is a chain — `/tce:ticket` → `/tce:intent` → `/tce:research` →
`/tce:plan` → `/tce:implement` (plus `/tce:review`, and `/tce:quickfix` / `/tce:work`
running several steps in one session). Each step produces a **context document** (the ticket, the intent, the
research doc, the plan doc) that later steps consume. When a later step runs in the **same
conversation** as an earlier one — most acutely when one command runs several steps — the model is
tempted to lean on what is already in the conversation history instead of freshly
reading those documents, which lets the relevant content drift to the back of its
attention.

**RULE: Every consuming command (`review`, `intent`) and every step agent
(`researcher`, `planner`, `plan-challenger`, `implementer`, `verifier`, `presenter`) must instruct an explicit, unconditional, full re-read of its input context
documents in chain order (ticket → intent, if one exists → research → plan) on every invocation or dispatch — even when a
document already appears earlier in the conversation or was produced by an earlier step
in the same session, and even when a resumed agent read it before. When you add or edit such a command or agent, or change which documents it
consumes, keep that ordered re-read instruction intact in the same commit.** Since
TP-0045c the step commands (`research`, `plan`, `implement`, `quickfix`, `work`)
are orchestrators: they pass paths and read only the ticket (ticketless: the
intent), never the research's or the plan's body, by `work-loop.md`'s invariant —
so the re-read is implemented once, in the agents. A ticketless payload
(`ticket: none`) skips the ticket and starts the chain at the intent. This rule concerns the
workflow documents, not the underlying code: the separate "do **not** re-read **source files**
the research already covers" guidance is gone from both agents that carried it — the planner
lost it in TP-0049b, the implementer in TP-0049c. For both, the documents are the starting
context, and they read code wherever the work needs it. The motivation mirrors the "Core design rule" in the root `CLAUDE.md` —
commands load the context that matters from files at runtime, never from fading
conversation state.
`/tce:intent` is a consumer too: it re-reads the ticket and any existing intent
fully before drafting.

## The ticket-sufficiency criteria have two copies — keep the three-part test in sync (TP-0022)

The three-part ticket-sufficiency test — **scope determinable, outcome
observable, at least one concrete anchor into the system** — appears in two
places, each in a different register by design:

- `plugins/tce/templates/tce/tickets.md` ("What tce needs from a ticket") — the
  **canonical** copy: the consumer-facing contract and the fullest statement.
  Conflicts resolve toward it.
- `plugins/tce/commands/intent.md` ("Sufficiency test") — the operational copy,
  **applied with the human** as the first step of the dialogue (TP-0045a), and
  autonomously by its `--autonomous` mode, which names the failed criterion in
  its `insufficient:` return (TP-0045c).

`work.md` carried a one-line copy until TP-0045b and `research.md` its own
"Ticket Sufficiency Check" until TP-0045c. Neither applies the test any more:
every step command refuses to run without an intent, so the test has always
been applied before it starts.

Unlike the AskUserQuestion block (the root `CLAUDE.md`), these copies are **not byte-identical**:
`tickets.md` is descriptive prose and `intent.md` an operational check, so
demanding identity would fight their registers. What must stay in
sync is the **substance** — the three criteria, their meaning, and any
category-level example (an anchor *kind*, a "not required" item). Per-copy
wording and register may differ.

**RULE: When you change the three-part sufficiency test — add, remove, or
redefine a criterion, or change a category-level example (an anchor kind, a "not
required" item) — update both copies in the same commit, reconciling the
substance toward the canonical `tickets.md` copy.** Purely stylistic or register wording
(criterion labels, qualifiers, punctuation) is exempt. This is a semantic-mirror
rule (like the TP-0013 re-read rule), not the byte-identical AskUserQuestion rule
in the root `CLAUDE.md`. Verify by reading the two passages and confirming their criteria and
example sets agree in substance.
