---
date: 2026-11-13
ticket: TP-0049c
ticket_ref: thoughts/shared/tickets/TP-0049c-tce-build-and-direct-path.md
source: thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md
size: Large
status: agreed
last_updated: 2026-11-13
---

# Intent: one implementer, tests once in full, a direct path for Small

## Ticket

TP-0049c (`thoughts/shared/tickets/TP-0049c-tce-build-and-direct-path.md`),
third sub-ticket of the TP-0049 epic. It absorbs TP-0045i and TP-0045k. The
ticket is the human's; this file is the agreement on what it means here.
Written directly from the discussion of 2026-11-13, without a `/tce:intent`
dialogue.

## Scope

**In:**
- **One implementer through the phases.** The loop dispatches the
  implementer until every phase is logged. An implementer may complete
  several phases and hands over when its context has grown heavy. The
  per-phase log and the per-phase commit stay.
- **Tests where they inform, once in full.** `/tce:commit` runs no tests,
  typecheck or lint. The implementer runs, per phase, the tests that are
  meaningful for that phase and that show it caused no unwanted side effect,
  plus typecheck and lint or format. The verifier runs everything.
- **One commit per phase.** The second commit that only records the phase
  commit's hash goes.
- **Reading code.** The implementer is no longer told not to re-read code
  the research covered.
- **The direct path for Small.** One new position row: no research, no plan,
  and the intent says `size: Small` means build directly. The implementer
  gets a `direct` mode: it writes a short plan from the intent (at most two
  phases, the same template) and continues as in phase mode. Payloads carry
  `research: none`; the verifier and the presenter accept it.
- **The "not small" escape.** If the short plan would need more than two
  phases or raises a design question, the implementer writes nothing and
  says so; the orchestrator dispatches the researcher, and from then on the
  table picks the full path.
- **`/tce:quickfix` on the direct path.** It stays the ticketless entry: an
  autonomous intent, then the same loop.
- **Model and effort settings for the step agents and the research
  sub-agents** (TP-0045k), each proven on a real dispatch.
- **Concerns on disk** (TP-0045i): every agent writes a concern into its own
  artifact as well, and the dossier collects them from disk.
- **Plain prompts** for every file this ticket touches.
- **The epic's release**, as the last phase: version bump in both manifests,
  the Idempotency entries for what TP-0049b and this ticket added to the
  project config, the tag command handed to the human. TP-0045h, TP-0045i,
  TP-0045k and the epic are closed with it.

**Out:**
- The intent, the planner, the plan template and the brief (TP-0049b).
- One context for a whole Medium or Large run: building keeps a context of
  its own, separate from planning.
- A profile section for test policy; a project that wants another policy
  writes a line into its `CLAUDE.md`.
- A "skip if already green" rule in `/tce:commit`.
- Parallel tickets in worktrees, and a workflow script for the build
  stretch.
- Delivery after the merge (TP-0035, TP-0045j) and the test-meaningfulness
  gate (TP-0046).
- tmt, tle and tsf.

## Observable outcome

A run with a three-phase plan finishes with every phase logged and committed
once, and with fewer implementer dispatches than a dispatch per phase needs
whenever one context suffices. The full checks run once per ticket, in the
verifier. A Small intent goes from `/tce:work` or `/tce:quickfix` to a
verified change without a researcher, planner or challenger dispatch, and
`stage.sh` and `/tce:list` report it like any other ticket. tce is released
once, with everything the epic changed.

## Anchors

- `plugins/tce/agents/implementer.md` — "Every mode starts the same way"
  with the re-read ban at line 61; "Process — `mode: phase`", step 4
  (Verify), step 6 (the log format) and step 7 (the commit and the second,
  hash-recording commit); "Process — `mode: fix`".
- `plugins/tce/commands/commit.md` — "Pre-Commit Checklist", steps a) to d).
- `plugins/tce/references/work-loop.md` — Step 7 (one dispatch per phase,
  "continue only when `progress:` moved"), Step 8, the lanes.
- `plugins/tce/references/work-dispatch.md` — the position table (rows 7 to
  10), the implementer's and verifier's payloads, the bounds table.
- `plugins/tce/agents/verifier.md` — the input chain that reads the
  research, step 1 (all suites), the dossier's `## Concerns`.
- `plugins/tce/agents/presenter.md` — `research:` on `brief` and `delta`.
- `plugins/tce/commands/quickfix.md` — "3. The loop" and the "Not-small
  stop"; `plugins/tce/commands/work.md`, `implement.md`.
- `plugins/tce/scripts/stage.sh` — reads phase headings and the log's
  Status line, not the Commit line.
- The agents' frontmatter: `model: inherit` in the six step agents, the
  compliance checker and four research sub-agents; `model: haiku` in the two
  locators; no `effort` anywhere.
- `plugins/tce/.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`
  — tce at 1.8.0; `plugins/tce/commands/init.md`, `## Idempotency`.
- `plugins/tce/README.md` — the lines that describe `/tce:commit`'s
  pre-commit checks.
- `CLAUDE.md` — "Releasing", and the "All six agents are `model: inherit`"
  bullet.

## Acceptance criteria

- [ ] `commit.md` has no step that runs tests, typecheck or lint; its other
      steps are intact. — check: read the file.
- [ ] `implementer.md` asks, per phase, for the tests meaningful to the
      phase plus typecheck and lint or format, and for one commit per phase.
      — check: read the file.
- [ ] In a scratch-project run with a plan of three phases, `stage.sh`
      reports 3/3, the log holds three phase blocks, and the history holds
      one commit per phase that changes source. — check: `stage.sh` and
      `git log`.
- [ ] The same run shows that the loop continues an implementer across
      phases: fewer implementer dispatches than phases, or a hand-over the
      implementer explains. — check: the run's transcript.
- [ ] A run interrupted between two phases resumes at the next unlogged
      phase in a new session. — check: a scratch-project run.
- [ ] In a scratch-project run with a Small intent, no researcher, planner
      or challenger is dispatched; a plan of at most two phases exists with
      its log, `## Verification` and Closeout; a dossier exists; `stage.sh`
      and `/tce:list` report the ticket. — check: the transcript, the files,
      `stage.sh`.
- [ ] A Small intent whose work needs more than two phases ends with the
      implementer having written nothing, the researcher dispatched in the
      same run, and a re-run taking the full path. — check: a scratch-project
      run.
- [ ] `/tce:quickfix` takes the direct path, and its resume line still names
      `/tce:work <intent path>`. — check: read the file; a scratch-project
      run.
- [ ] The verifier and the presenter complete with `research: none`. —
      check: the Small run above.
- [ ] `scripts/stage.sh`, `commands/list.md` and the implementation log's
      format are unchanged. — check: `git diff --stat`.
- [ ] Every agent with a model or effort setting has it proven on a real
      dispatch, with the resolved model recorded; `CLAUDE.md` states the
      policy. — check: the dispatch's transcript, as `CLAUDE.md`'s pin
      runbook describes.
- [ ] A concern an agent returned before a session break appears in the
      dossier written after the resume. — check: a scratch-project run
      resumed in a new session.
- [ ] The files this ticket touches carry no `## CRITICAL`, `## What NOT to
      Do` or `## REMEMBER` section. — check: grep.
- [ ] Every `CLAUDE.md` rule whose span this ticket changes is updated in
      the same commit as the change. — check: read the rules against the
      diff.
- [ ] The eval suite has been re-run and its results recorded beside the
      baseline and the run after TP-0049b; a case that scores lower is
      explained. — check: the results document.
- [ ] Release: one version bump in `plugin.json` and `marketplace.json`,
      `init.md`'s Idempotency list covers what the epic added to the project
      config, `claude plugin tag --dry-run ./plugins/tce` passes, and the
      tag command is handed to the human. — check: the two manifests,
      `init.md`, the dry run.
- [ ] `claude plugin validate ./plugins/tce` and `claude plugin validate .`
      pass. — check: both commands.

## Decisions

- **The direct path is one position row and one implementer mode** — over a
  second command, a second loop or a second agent: one description of each
  step stays.
- **The builder writes a short plan** — over no plan document: the log, the
  verification record and the Closeout live in the plan, and `stage.sh`,
  `/tce:list` and the verifier keep working unchanged.
- **"Not small" falls back to research in the same run** — over stopping for
  the human, and over rewriting the intent's size: the research document on
  disk is what makes later runs take the full path.
- **Small means at most two phases and no design question** — over a new
  threshold: it is quickfix's rule today.
- **One implementer that hands over when its context is heavy** — over one
  per phase, which re-reads every document each time, and over one for the
  whole plan whatever its length: the human's experience is that agents get
  worse beyond roughly 300k tokens.
- **Tests leave `/tce:commit` entirely** — over a "skip if already green"
  sentence: the verifier's full run and CI are the net.
- **Typecheck and lint stay with the implementer per phase** — over leaving
  them to the verifier: a formatter's changes belong in the phase's commit,
  and a formatting-only fix round is waste.
- **No profile section for test policy** — over a configurable one: every
  agreed section spans the template, init, refresh and the README, and one
  `CLAUDE.md` line serves the rare project that needs another policy.
- **Pins by alias, plus effort, each proven on a real dispatch** — over
  `inherit` everywhere: a run otherwise costs whatever the session is on.
- **One release at the end of the epic** — over a release per sub-ticket.

## Open questions

None.

## Questions for research

- [ ] How does an implementer judge that its context has grown heavy, in
      words an agent can apply: a number of phases, the size of a phase, its
      own sense of it?
- [ ] How do the fix-round counters and Step 7's "continue only when
      `progress:` moved" work when one dispatch covers several phases?
- [ ] Where does the new row go in the first-match table, and what happens
      on a crash between the "not small" return and the research commit, or
      between the short plan being written and its first log block (row 8
      would send that to presentation and approval)?
- [ ] Who records the base commit on the direct path, and what does
      `research-baseline: none` mean for the implementer's state check?
- [ ] With a plan written by the builder itself, are the gate's criteria
      still independent? The intent's criteria are; the plan's are the
      builder's own.
- [ ] How do the lanes of `/tce:research`, `/tce:plan` and `/tce:implement`
      answer for a Small intent that has no research and no plan?
- [ ] Which pins: which agents move to a smaller model, which get a lower
      effort, and does a plugin agent's `effort` frontmatter take effect?
      The docs digest of 2026-11-10 says frontmatter outranks
      `CLAUDE_CODE_SUBAGENT_MODEL` unless `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1`
      is set, which contradicts `CLAUDE.md`'s tle section; verify.
- [ ] Which shipped text besides `commit.md` describes the pre-commit
      checks (the README, the commit skill's description, `init.md`, the
      profile template), and does the allowlist `/tce:init` offers change?
- [ ] Where does each agent write a concern, and does the dossier template's
      counted-facts line change?
- [ ] Which `CLAUDE.md` rules and same-commit spans does this ticket touch
      (loop, return shape, fix-loop counter, ticketless naming, the
      plan-compliance gate, the delegation graph, the pin policy)?
- [ ] Which version does the release carry? New behaviour is a minor bump by
      the standing rule; `/tce:commit` no longer running tests changes what
      every consumer gets.

## Notes

Size Large: the implementer, the commit command, Steps 7 and 8 of the loop,
the position table, three lanes, the agents' frontmatter and the release.
Because nothing is released in between, the session that runs this ticket
uses the released 1.8.0 unless Claude Code is started with `--plugin-dir`
pointing at this repository. The run data behind the decisions is in the
discussion record.
