---
date: 2026-11-13
topic: "tce reviewed against Anthropic's current practice: less interaction, less reading, more throughput"
status: complete
---

# Technical Discussion: tce reviewed against Anthropic's current practice

## Challenge

Does tce produce better results than a plain prompt in the Claude Code
harness, and how can it ask the human less, show the human less, and push
more and larger tickets through? The review compared tce 1.8.0's prompts with
what Anthropic publishes today and with the six `/tce:work` runs recorded in
this repository's session transcripts. The discussion then settled which
findings to act on.

## What the recorded runs show

Six `/tce:work` runs, tce 1.5 to 1.7.1, Opus 5.5, all in this repository
(markdown only, no test suite). Diff lines exclude `thoughts/`; document lines
are intent, research, plan and dossier together. Time and cost are
whole-session figures from the session's own cost record, so they are upper
bounds.

| Ticket | Diff lines | Document lines | Phases | Agent time | Cost |
|---|---|---|---|---|---|
| TP-0045g | 88 | 882 | 4 | 0:31 | $17 |
| TP-0045e | 112 | 1,295 | 6 | 5:09 | $44 |
| TP-0045d | 175 | 1,461 | 5 | 2:38 | $40 |
| TP-0045f | 305 | 1,525 | 2 | 1:17 | $28 |
| TP-0048 | 1,683 | 1,904 | 7 | 1:18 | $42 |
| TP-0045c | 3,204 | 1,941 | 6 | 1:36 | $46 |

- **The cost does not scale with the change.** A run costs $17 to $46 and
  writes 900 to 1,900 lines of documents for a diff of 88 lines as for one of
  3,204. Token traffic is 26M to 80M per run, mostly cache reads.
- **Half the agent time passes before building starts.** TP-0045g (88 lines):
  research, planning and challenge 15 minutes, building 6, verifying 6.
  TP-0048: 34, 28 and 13.
- **The checks catch things.** The verifier sent work back to the implementer
  in 2 of 6 runs. The challenger made the planner revise in all three runs
  traced step by step.
- **Plan approval never changed a plan.** 6 of 6 approvals were a plain yes.
- **The planner's questions did change things.** Of 31 questions asked in the
  six sessions, the recommended option was taken 23 times and another one 7
  times (one answer could not be parsed).
- **A ticket takes 5 to 9 human inputs over two sessions,** and waiting for
  the human dominates elapsed time (TP-0045e's questions waited about two
  hours).
- **The quickfix lane does not stay small.** The run of 2026-11-08 (one
  sentence: full titles in `/tce:list`) took 7 minutes and $4.20 to reach four
  questions, and has waited on them since.
- **Intent sessions are cheap:** $1.16 to $4.45 each.
- TP-0045e's time includes a verify step of 1 h 42 min that was not
  investigated. No run under 1.8.0 has completed, so the presenter and the
  brief check are unjudged.

No measurement compares tce with a plain prompt. The one comparison on file
(2026-10-15) is the new flow against the old tce flow.

## What Anthropic's guidance says

Sources are listed under References; every quote was checked against the
fetched page.

- **Supported by it:** a definition of done agreed before the work, built
  from in a fresh session; verification by a fresh context that runs
  something and shows evidence; a read-only checker restricted by its tools;
  review loops capped at three rounds; state in files; summaries that lead
  with the outcome.
- **Against splitting phases that share context.** The subagent docs name the
  main conversation for work where "Multiple phases share significant
  context, such as planning, implementation, and testing". The October
  article reports a single agent with skills "frequently outperformed"
  subagent designs and calls splitting by problem type a "telephone game".
- **Against the context-protection rationale.** Best practices lists
  protecting the context window with subagents among the things to stop
  doing: "Running out of context is rarely the problem anymore." The
  harness-design post dropped its per-sprint decomposition at Opus 4.6.
- **Against granular plans.** Its planner stays at deliverables because, with
  granular detail up front, "the errors in the spec would cascade".
- **Against emphasis and prohibition lists.** "piling on emphasis mostly
  makes Claude over-apply the rule"; "Skills developed for prior models are
  often too prescriptive for Claude Fable 5 and can degrade output quality."
  The six step agents and four loop references hold 38 `DO NOT` lines, 45
  `Don't` bullets and 18 CRITICAL / REMEMBER / What-NOT headings in about
  18,000 words.
- **On asking:** "make routine judgment calls yourself, and check in only
  when different readings would lead to materially different work."
- **On measuring:** add complexity "only when it demonstrably improves
  outcomes"; remove one harness component at a time and compare.

## Decisions

### 1. Separate contexts stay

The human's judgment, against Anthropic's guidance: agents get worse beyond
roughly 300k tokens, and research in the planner's context distracts from the
findings. Research, planning and building stay in separate contexts for
everything that is not Small. The eval can revisit this later.

### 2. Measure first

A `claude plugin eval` suite is built and run before any behaviour changes,
and re-run after each change. The command is installed (Claude Code 2.1.322)
and adds a no-plugin baseline arm. Known limits from its documentation: each
run is a non-interactive session in an empty, isolated workspace where no
project configuration and no `CLAUDE.md` load; a run is capped at 3,600
seconds and 200 turns; graders are regex, tool use, file existence or a judge
model, never custom code.

### 3. The intent is an interview, and its criteria are the agent's

The dialogue exists so the agent understands what the input means. The agent
then writes criteria it can verify itself, each naming how it will be checked
(a command, a script, the browser, the diff). It asks about a criterion when
it doubts the criterion captures the human's intention, and not to confirm
one it is sure of. A criterion only a human can check is first reworded into
something observable; if that fails, the intent summary shows it as an
exception. The size is decided by the agent, recorded with its reason and
shown, not asked. To judge scope and size the intent may read code around the
anchors and dispatch one locator; analyzers, web research and a research
document stay with the research step. Which model runs the intent is the
user's choice of session model. Design exploration is decided in the intent
(TP-0045h).

### 4. The planner decides, and the run stops at most once at the plan

The planner makes routine judgment calls and asks only where readings lead to
materially different work or the choice is costly to reverse. It writes the
draft plan with its open questions marked; the challenger checks it; the
presenter prints the brief including the questions. With questions the run
stops once; the answers go back to the planner, the challenger checks again,
and the build starts without a second presentation. Without questions the
brief is printed and the run continues. The switch is a sub-field of
`## Presentation`: Full always stops for approval (today's behaviour),
Compact stops only for questions.

The brief shows the phases (one line each), the questions, the decisions made
for the human, the exceptions, and up to three likely push-backs or none.

### 5. The plan keeps its skeleton and loses its code

Kept, because scripts and agents read them: the phase headings and the
implementation log, `## Decisions` with its two markers, each phase's success
criteria, `## Verification` and the Closeout. Each phase states what changes
(classes, functions and other artifacts, by symbol and file), what is
refactored on the way, and the precedent ("built the way X and Y are built").
Dropped: mandatory code blocks, line numbers, and the sections that restate
the research. A snippet stays only where the exact shape is the decision. One
phase is the default; another is added only at a real dependency boundary.
"Manual verification" becomes verification the verifier observes; the planner
adds no human check the intent does not have.

### 6. Agents may read code

The planner and the implementer are no longer told not to re-read code the
research covered.

### 7. One implementer continues through the phases

The loop dispatches the implementer until every phase is logged. An
implementer may complete several phases and hands over when its context has
grown heavy. The per-phase log and commit stay, so a run still resumes from
disk.

### 8. Tests run where they inform, and once in full

`/tce:commit` runs no tests, typecheck or lint. The implementer runs, per
phase, the tests that are meaningful for that phase, plus typecheck and lint
or format. The verifier runs everything. The second commit per phase, which
only records the hash, goes; `stage.sh` does not read that line. No profile
section describes test policy; a project that wants something else writes one
line into its `CLAUDE.md`.

### 9. A direct path for Small

One loop and one implementer. The position table gets one row: no research,
no plan, and the intent says `size: Small` means build directly. The
implementer gets a `direct` mode: it writes a short plan from the intent (at
most two phases, same template) and continues as in phase mode, with
`research: none` in its payload. If the plan would need more than two phases
or raises a design question, it writes nothing and returns "not small"; the
orchestrator then dispatches the researcher, and from then on the table picks
the full path. `/tce:quickfix` becomes the ticketless entry to this path.

### 10. Model and effort pins

TP-0045k is carried out, extended with the agents' `effort` setting.

### 11. Plain prompts

Every file a ticket touches is rewritten in the plain style: reasons and
scope where there were prohibitions, a filled-in example where a format is
fragile. There is no separate sweep.

### 12. This repository's `CLAUDE.md` is split

At 1,594 lines it loads into every agent of every run here. It is split into
per-plugin files as a chore, outside the tce workflow.

## Rejected and deferred

- **Merging research and planning into one context** — rejected, decision 1.
- **A plan at deliverable level only,** as in Anthropic's harness — rejected:
  the implementer should not rediscover what changes and which precedent to
  follow.
- **Approval by exception as its own change** — folded into decision 4.
- **A "skip if already green" rule in `/tce:commit`** — rejected in favour of
  removing the checks: the verifier and CI are the net.
- **A profile section for test policy** — rejected, decision 8.
- **A notification hint in the README** — dropped; not tce's job.
- **A model pin for the intent** — rejected; the session model is the user's.
- **A separate prompt-sweep ticket** — rejected, decision 11.
- **Parallel tickets in worktrees** — deferred: the development environment
  of a complex project is hard to bring up per worktree.
- **The build stretch as a plugin workflow script** — deferred as a dedicated
  experiment. A script's `agent()` call can demand a schema, which the
  runtime validates and retries, so no script of ours would parse free text;
  documents on disk stay free text.

## Conclusion

Keep the two ends (intent, independent verification) and the separate
contexts, cut the fixed cost of the middle, and measure. One epic, three
sub-tickets, no release until the epic is done:

1. **Eval baseline** — the suite and its first numbers.
2. **Intent and planning** — decisions 3 to 6, with TP-0045h.
3. **Build and the direct path** — decisions 6 to 10, with TP-0045i and
   TP-0045k, and the epic's one release.

TP-0010 is rejected as overtaken. TP-0035 and TP-0045j (delivery after the
merge) and TP-0046 (meaningful tests) stay outside the epic.

### Trade-offs accepted

- **More silent decisions.** A planner that asks less decides wrong more
  often; the decided-for-you lines in the brief and in the dossier are where
  the human catches it.
- **Changes after the human's answers are not shown again** until the
  dossier.
- **The intent's size becomes load-bearing.** A wrong Small costs one
  dispatch; a wrong Medium costs only overhead.
- **Late detection of regressions.** With the full suite only at the end, a
  regression from an early phase costs a fix round.
- **No release in between** means sub-ticket 3 is built with the released
  1.8.0 unless the session loads tce with `--plugin-dir`.

## References

Codebase:

- `plugins/tce/references/work-loop.md` — Step 6 (planning, two stops today),
  Step 7 (one implementer per phase)
- `plugins/tce/references/work-dispatch.md` — the position table and payloads
- `plugins/tce/agents/planner.md:24`, `:286` (ask when in doubt), `:70`
  (re-read ban), `:155` (line numbers and code changes)
- `plugins/tce/agents/implementer.md:61` (re-read ban), step 4 and step 7
- `plugins/tce/commands/commit.md` — checklist steps b to d
- `plugins/tce/commands/intent.md` — sufficiency test, size assessment, the
  full track's Phase 4
- `plugins/tce/references/plan-document-template.md:149` — "Manual
  Verification (requires human testing)"
- `plugins/tce/references/work-brief.md` — the sample's fixed three
- `thoughts/shared/discussions/2026-10-09-tce-one-session-orchestrator.md`,
  `2026-10-15-tce-work-first-run-findings.md`,
  `2026-11-07-tce-show-the-human-only-what-needs-the-human.md`
- Session transcripts of the six runs: `6a810615`, `9d113f2e`, `39ff17da`,
  `4788fd9f`, `346614e5`, `338e8c22`; the quickfix run `38b529f5`

External:

- https://code.claude.com/docs/en/best-practices
- https://code.claude.com/docs/en/sub-agents
- https://code.claude.com/docs/en/plugin-evals
- https://code.claude.com/docs/en/workflows
- https://claude.com/resources/articles/building-agents-when-to-fold-subagents-into-your-main-agent-loop
  (2026-10-22)
- https://www.anthropic.com/research/harness-design-long-running-apps
  (2026-03-24)
- https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5
  and the Fable 5.1 and Opus 5 guides beside it
- https://claude.dev/blog/solving-code-review-at-anthropic/ (2026-10-15)
- https://claude.dev/blog/the-new-rules-of-context-engineering-for-claude-5-generation-models/
  (2026-07-24)
