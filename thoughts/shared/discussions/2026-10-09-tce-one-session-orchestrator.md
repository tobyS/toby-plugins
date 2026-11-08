---
date: 2026-10-09
topic: "tce in one session: an orchestrator command with one agent per step"
status: complete
---

# Technical Discussion: tce in one session — an orchestrator command with one agent per step

## Challenge

tce produces good results but every step (`/tce:ticket` → `/tce:research` →
`/tce:plan` → `/tce:implement`) needs a fresh context and therefore a human to
start it. tsf removed the human but at the price of a factory: a dedicated
clone, a second GitHub identity, a label state machine, a scan, journal-derived
state and a two-cycle landing — too much to maintain for a single engineer whose
backlog arrives in sequential epics and whose factory would idle most of the
time.

Wanted: **one command that runs the whole chain in one session**, dispatching a
fresh-context agent per step so the main context stays clean, pulling the human
in only for genuine decisions, and presenting those decisions — and the final
result — in a form made for a human who has not read the artifacts and who may
not know the project's stack. The artifacts must stay the files tce already
uses. Framing agreed during the discussion: this is "tce in one session with
less interaction", **not** "tsf run locally" — tsf is a source of lessons, not
the architecture.

Two hard questions were on the table: can a Claude Code agent dispatch further
agents (the research step fans out to six), and can the human be pulled into a
step that runs inside an agent?

## Platform facts (verified 2026-10-09, Claude Code 2.1.290)

From the official sub-agents and skills docs, plus a spike run in this session:

| Question | Answer | Consequence for the design |
|---|---|---|
| Can an agent dispatch agents? | Yes, three layers below the main conversation by default (`CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH`). **Spike: main → general-purpose → general-purpose → Explore worked; each parent was re-invoked with its child's result.** | The research agent can fan out to the locator/analyzer agents. Only research needs nesting; planning from a research doc dispatches nothing and the orchestrator can run the compliance checker itself. |
| Can an agent ask the user something? | No. `AskUserQuestion` is removed from every subagent. | Every question returns to the orchestrator as data; the orchestrator asks. |
| Can a finished agent be continued with its context? | Yes, `SendMessage` to its id resumes it with full history. **Spike: the resumed agent recalled earlier results and could still dispatch.** | A planner returns questions, the orchestrator asks, the same planner continues. |
| Do agents get MCP tools? | Inherited from the session (chrome-devtools etc.). Plugin agents cannot declare `mcpServers`, `hooks` or `permissionMode`. | Browser self-verification works inside agents; nothing to configure per agent. |
| Do a command's `allowed-tools` reach its agents? | No. Permission prompts pass through to the user. | A smooth run needs the project allowlist (`Read(~/.claude/plugins/**)` for reference templates, the profile's test commands), as `/tsf:init` offers. |
| Can an agent invoke skills? | Yes, through the Skill tool (not those flagged `disable-model-invocation`). | Tempting to have an agent run `/tce:plan`, but that command has ~8 dialog sites that cannot execute inside an agent — the step logic must be rewritten for autonomous execution. |
| Dispatch mode | In an interactive session agents run in the background by default; results arrive as notifications in a later turn. | The orchestrator ends its turn after dispatch and acts on the notification. |
| Orchestrator context after compaction | The invoked command keeps its first 5,000 tokens (25,000 shared across skills). | The orchestrator command stays short; everything long is a reference file read at point of use; run state is re-derived from disk (`stage.sh`). |

## Approaches Explored

### A. New plugin: a local, interactive "tsf without the factory"

**How it works**: a fifth plugin with its own orchestrator command and step
agents, reusing tsf's dispatcher/agent contracts (result block, gates, dossier)
but dropping labels, scan, journal, landing, identity and clone.

**Pros**: clean start; tsf's machine contracts are proven on real runs.

**Cons**: cross-plugin references are forbidden here, so the document
templates, `branch.sh`, `baseline.sh`, `stage.sh` and `ticket.sh` would be
duplicated and drift — which breaks the "same files as tce" promise over time.
It also adds a third describer of the research/plan/implement steps beside
`work.md` and `quickfix.md`. And tsf's contracts carry factory assumptions
(unattended, GitHub-driven) that an interactive session does not need.

### B. Inside tce: the new `/tce:work`, step logic moved into agents (chosen)

**How it works**: the step logic of research, plan and implement moves into
tce agents written for autonomous execution. `/tce:work` becomes the
orchestrator: dispatch agent → receive a short structured return → ask the
human if the return carries questions → resume the agent with the answers →
next step. Because agents cannot ask the user, the single-step commands cannot
become thin wrappers; each becomes a **one-step orchestrator** running the
same dispatch/ask/resume loop around one agent. The composite and the
single-step commands then share one mechanism and one set of agents, and the
composite-tracking rule (the biggest maintenance burden in tce) disappears.

Staged for reversibility:

- **Stage 1**: new agents plus the new `/tce:work`; the single-step commands
  stay untouched. A failed experiment is deleted without touching them.
- **Stage 2**: after a few real tickets, rewire `research`/`plan`/`implement`
  onto the agents.

**Pros**: one set of artifacts and scripts, no duplication, tce improves at the
same time, reversible.

**Cons**: tce gains delivery concerns (push, pull requests) it avoids today —
accepted, and made a profile convention (see below). The interactive single-step
commands lose nothing in stage 1 and change behaviour only in stage 2.

### C. Nothing new: keep `/tce:work` inline

Rejected. The independent review already flagged `/tce:work` for running three
phases in one context window; the whole point of the exercise is the fresh
context per step.

## The human-facing layer

This was the most debated part. The central bet — "the human does not read the
research or the plan" — is exactly what HumanLayer, whose workflow tce descends
from, publicly reversed in March 2026 ("we tried not reading the code for like
six months, it did not work well"; plans grew to ~1000 lines and diverged from
the code). What they replaced it with maps onto the agreed design:

1. **The intent** (new `/tce:intent`, file in `thoughts/shared/intents/`): the
   one artifact authored *with* the human — the agreement on what to build,
   resolved decisions, open questions. It picks up a ticket from the ticket
   system (or takes the human's input, per `tickets.md`) and writes the
   agent-facing specification into `thoughts/` **without rewriting the
   ticket** — the current `/tce:ticket` behaviour of replacing a real ticket's
   content pollutes other people's ticket systems. `/tce:work` refuses without
   an intent and names the command. The ticket-sufficiency test moves onto the
   intent. The name "spec" was rejected (sounds like spec-driven development);
   "intent" is the artifact, "brief" the presentation.
2. **The brief**: **not a file.** It is the planner's return, rendered in the
   terminal by the orchestrator — the human works in the Claude Code harness
   and does not want to open markdown. Content follows HumanLayer's "structure
   outline" and the discipline of `agent-present` (one takeaway line; a glance
   that removes most of the prose; `comparison` blocks for decisions;
   `checklist`/`metrics` blocks for counted facts; full artifact linked, not
   shown):

   ```
   APPROVE?   2 decisions need you · 3 made on your behalf · 1 risk

   Understood: <2 lines, what the ticket means in this codebase>
   Approach:   <2 lines> — rejected: <alternative, one line why>

   Decisions for you
     1. <question>  (a) <recommended, why>  (b) <alternative> — if (b): <what changes>

   Decided for you (push back on any)
     - <assumption> → <choice>

   Phases: 4 · tests in 4/4 · files touched 9 · manual checks 1
     1. <scope> — <files> — <tests>

   Risk: <one line>          Full plan: thoughts/shared/plans/…
   ```

   On push-back the next return shows only what changed (Plannotator's diff
   pattern). The only brief content worth persisting is the **decisions made
   on the human's behalf with the rejected alternative** — those go into the
   plan (a `## Decisions` section) so the dossier can re-surface them and count
   them.
3. **The dossier** at the end, on the pull request: counted facts (criteria met
   n/m, fix rounds used, tests added, decisions made for you), "start here" and
   "where to look" with permalinks at the commit sha, evidence citing source
   line numbers. tsf's dossier and PR-body templates are a usable start.

**Counted facts, never confidence scores.** A confidence number from the model
is uncalibrated decoration; counts are real and can be rendered as ASCII bars.

**The reader section in `profile.md`.** The human may know the stack of one
project intimately and none of another's (PHP/Laravel vs. a pure TypeScript
stack with unfamiliar tools, patterns and abbreviations). The brief must be
as condensed as possible *and* explain the unfamiliar parts — the model cannot
know which is which. So the profile gets two or three lines describing the
reader ("fluent in PHP and Laravel; new to the TypeScript ecosystem; name the
library or pattern and say in half a sentence what it does, the first time it
appears"), read by every human-facing return (questions, brief, dossier), and
tightened by the human as they learn.

**Question ordering (to start with; iterate on real use):**

1. The planner reads intent + research and returns understanding + approach +
   open questions **before writing anything** — cheap, and the plan is built on
   the answers instead of rewritten around them.
2. The orchestrator asks (AskUserQuestion, one decision per block, recommended
   option first with its reasoning, context sufficient to decide without having
   read the artifacts), then resumes the planner.
3. The planner writes the plan and returns the brief.
4. Push-back resumes the planner; the "decided for you" list catches the
   decisions that only appeared while planning.

**Terminal constraints** (platform facts): Claude Code collapses a markdown
table into stacked key/value cards when cells carry prose (content-triggered,
~100 columns; making it configurable was closed "not planned"). The brief uses
headings, short bullets and box lines with counted values; tables only with
single-word cells. Rendering through `agent-present` or an HTML artifact was
deferred: `agent-present` is v0.1 and its mod needs a `present` tool a plain
plugin does not get; its *spec* is imitable in markdown today.

## Verification and agent-to-agent checks

- **No script parses agent-authored formats.** tsf's experience with scripts
  checking agent output (result-block fields, plan markers) was bad: agents
  change their output shape every other day and a script then fails the run.
  Plan criteria ("tests in every phase", "every assumption in the plan appears
  in the brief") are checked by an agent — the **plan challenger** (tsf's open
  gap TP-0041) verifying the brief against the plan. The only mechanical checks
  kept are format-independent: the document exists, is non-empty and is
  committed (the "inline bypass" failure where the deliverable arrives as chat
  text and nothing is written — no agent catches that reliably).
- **The verifier gets a shell and the browser** (TP-0032: a shell-less checker
  escalated 7 of 7 items without trying). It runs tests and Chrome DevTools
  itself; that is what makes "no human verification" possible.
- **Verification green before any review runs; bounded fix loops with the
  counter on disk** (plan log), as tsf does. tce's compliance gate exists and
  needs the bound.
- A **test-meaningfulness gate** (tsf's open gap TP-0042) matters more once
  nobody reads the plan.
- **Status vocabulary**: done / done with concerns / needs decision / blocked.
  Only the last two reach the human; concerns go to the dossier.

## tsf learnings carried into tce regardless of this change

1. A fixed, short return shape for every agent, **shown filled-in inside the
   agent's own prompt** (TP-0039: three of seven first-run dispatches skipped
   the point-of-use read and the Sonnet one invented its own format).
2. Questions and blocks are different things; questions are batched into one
   message, each item self-contained, never "see research.md".
3. Progress lives on disk, never only in the return (TP-0044: pushed commits
   survived while the record of what they were did not). The implement agent
   keeps the plan's per-phase log as it goes; the orchestrator re-derives its
   position from `stage.sh`, so Escape, a dead agent or a crash costs a phase,
   not a run.
4. Evidence cites post-change source line numbers, never patch offsets; links
   are permalinks at the commit sha.
5. Agents reading plugin reference files need `Read(~/.claude/plugins/**)`
   allowed (TP-0034a); `/tce:init` should offer the allowlist entry.
6. Real test suites outlive the 2-minute Bash default (TP-0036): implement and
   verify agents redirect output to a file; the README names
   `BASH_DEFAULT_TIMEOUT_MS`.
7. Orchestrator context dominates cost when returns are long (TP-0038: 26k →
   240k tokens over 12 cycles, 84% of traffic; superpowers measured 650–780k).
   Returns are bounded; artifacts travel by path.

**Not carried**: labels, scan, journal-derived state, the two-cycle landing,
the second GitHub identity, REST-only writes, the clone/`prepare` contract,
implement batching.

## Delivery (pull requests)

tce stays repository-agnostic: whether a pull request is opened, and who
merges, becomes a `## Delivery` section in `profile.md` next to the branch
convention (same template / `init` / `refresh` / README span). With one GitHub
identity the human cannot approve their own PR, so "review accepted" means the
human merges on GitHub; for sequential epic tickets the simplest rule is merge
before the next ticket starts. Left open: stacking branches on unmerged PRs.

## Conclusion

Build it **inside tce** as the successor of `/tce:work`, with the step logic
moved into agents and the single-step commands becoming one-step orchestrators
over the same agents (stage 2). The design is technically confirmed on the
installed Claude Code version (nesting and resume both pass a real spike). The
human-facing layer is the part that can only be learned by use: intent file,
terminal brief with a reader profile, counted facts, questions-first planning —
try it, iterate.

Follow-up tickets, in dependency order:

1. `/tce:intent` + `/tce:ticket` reduced to human-readable ticket creation
   (pointing at `/tce:intent` as the next step) + the reader section in the
   profile.
2. The step agents and the new `/tce:work` (stage 1; old commands untouched).
3. Rewiring `research`/`plan`/`implement` onto the agents (stage 2, after a few
   real tickets).
4. The `## Delivery` profile section (pull requests, merge rule).

### Trade-offs Accepted

- **A third layer of prose** (agent prompts for autonomous execution) until
  stage 2 removes the composite-tracking duplication — accepted because stage 1
  must be deletable.
- **Token cost**: one agent per step plus fan-out plus challenger and verifier
  is more than an inline run; accepted for the clean context and for not
  reading plans. Ceremony should scale with ticket size (quickfix lane).
- **Not reading the plan** is accepted on the strength of the intent, the
  questions-first checkpoint, the decided-for-you list and the challenger —
  the mitigations HumanLayer arrived at after six months without them.
- **Script checks dropped** for agent-authored formats, accepting that an
  agent verifying an agent is less deterministic than a parser.
- **tce gains delivery concerns**, kept out of the plugin text and in the
  profile.

## References

Codebase:

- `plugins/tce/commands/work.md`, `quickfix.md` — the inline composites being
  replaced; `research.md:211-261` (six-agent fan-out), `plan.md` (dialog
  sites), `implement.md` (plan log, compliance gate)
- `plugins/tce/scripts/stage.sh`, `branch.sh`, `baseline.sh`, `ticket.sh`
- `plugins/tce/agents/plan-compliance-checker.md`
- `plugins/tsf/DESIGN.md` §11 (agent roster, starvation), `references/templates/
  {result-block,dossier,pr-body,question-comment}.md`
- `thoughts/shared/tickets/TP-0032`, `TP-0034`, `TP-0036`, `TP-0038`,
  `TP-0039`, `TP-0041`, `TP-0042`, `TP-0043`, `TP-0044` (tsf lessons)
- `thoughts/shared/reviews/2026-07-03-tce-plugin-independent-review.md`
  finding 2.3 (`/tce:work` runs three phases in one window)

External:

- https://code.claude.com/docs/en/sub-agents — nesting, tool filters,
  resume, background default
- https://code.claude.com/docs/en/skills — compaction budget (5,000 / 25,000
  tokens), `disable-model-invocation`
- https://github.com/sjespersen/agent-present — presentation spec (takeaway,
  glance depth, comparison/metrics/checklist blocks)
- https://www.zenml.io/llmops-database/evolution-from-rpi-to-crispy-multi-stage-workflow-for-production-coding-agents
  and https://docs.humanlayer.com/reference/skills-workflows — HumanLayer's
  reversal: design discussion + structure outline, user-owned decisions
- https://github.com/obra/superpowers/blob/main/skills/subagent-driven-development/SKILL.md
  — controller + fresh agent per task, status vocabulary;
  https://github.com/obra/superpowers/pull/2358 — controller bloat
- https://github.com/open-gsd/gsd-core, https://github.com/dfrysinger/qrspi-plus
  — orchestrator-in-main-session prior art
- https://github.com/backnotprop/plannotator — diff of a revised plan
- https://www.anthropic.com/engineering/harness-design-long-running-apps —
  evaluator rubber-stamping
- https://github.com/anthropics/claude-code/issues/82950 — table collapse is
  content-triggered, "not planned"
