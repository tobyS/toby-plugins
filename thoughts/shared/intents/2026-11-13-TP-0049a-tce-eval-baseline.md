---
date: 2026-11-13
ticket: TP-0049a
ticket_ref: thoughts/shared/tickets/TP-0049a-tce-eval-baseline.md
source: thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md
size: Medium
status: agreed
last_updated: 2026-11-13
---

# Intent: an eval suite for tce and its baseline against a plain prompt

## Ticket

TP-0049a (`thoughts/shared/tickets/TP-0049a-tce-eval-baseline.md`), first
sub-ticket of the TP-0049 epic. The ticket is the human's; this file is the
agreement on what it means here. Written directly from the discussion of
2026-11-13, without a `/tce:intent` dialogue.

## Scope

**In:**
- An eval suite for the tce plugin, run with `claude plugin eval`: 4 to 6
  cases, each a realistic task in a small fixture project, graded on the
  result.
- For every case, a score for tce and a score for a plain prompt on the same
  task with the same graders.
- One recorded baseline run on tce as it is today (1.8.0): per case the two
  scores, the cost, the duration and the turns, plus the Claude Code version
  and the model.
- A place for results that TP-0049b and TP-0049c add theirs to, so the three
  runs can be read side by side.
- The command to run the suite, written where this repository documents
  testing (`CLAUDE.md`, "Testing changes").

**Out:**
- Any change to tce's commands, agents, references or scripts.
- Cases that need a human answer mid-run, and cases longer than the harness
  allows per run (3,600 seconds, 200 turns). The full lane with its plan stop
  is evaluated only as far as it runs unattended.
- Gating a CI pipeline on the score.
- Evals for tmt, tle and tsf.
- Code from private consuming projects in any fixture: this repository is
  public.

## Observable outcome

One command, run from this repository, executes the suite against
`plugins/tce` and against no plugin, and reports both scores per case. A
results document under `thoughts/shared/` holds the baseline numbers and
says how they were produced.

## Anchors

- `claude plugin eval` — present in the installed Claude Code 2.1.322
  (`claude plugin eval --help`); its `--ablation with-without` adds the
  no-plugin arm.
- https://code.claude.com/docs/en/plugin-evals — case layout (`prompt.md` or
  `case.yaml` plus `graders/`), fixtures through `context.scaffold_script`,
  the isolation rules and the grader types.
- `plugins/tce/` — holds no `evals/` directory today.
- `plugins/tce/commands/quickfix.md` — the one tce lane that runs from a
  description to a verified change without a human, and so the first
  candidate for the tce arm.
- `CLAUDE.md`, "Testing changes" — where the repository documents how to
  test plugins.
- `thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md`
  — the run data the eval is meant to replace as evidence.

## Acceptance criteria

- [ ] The suite holds at least 4 cases; each has a task prompt, a fixture and
      at least two graders, one of them deterministic (regex, tool use or
      file existence). — check: list the suite's files.
- [ ] Every case yields a tce score and a plain-prompt score from the same
      graders. — check: the run's JSON result.
- [ ] At least one case has been run end to end by the agent, with its JSON
      result saved. If the sandbox prevents a run, the exact command is
      handed over and the reason is stated. — check: the command and its exit
      status.
- [ ] The baseline run of the whole suite is recorded: per case both scores,
      cost, duration and turns; Claude Code version and model. — check: the
      results document.
- [ ] Every case finishes inside the harness's per-run limits, and its turn
      and time caps are set explicitly. — check: the case files and the run
      result.
- [ ] No fixture contains code from a private project. — check: the fixture
      sources are generated or written for the suite.
- [ ] Nothing under `plugins/tce/commands`, `agents`, `references` or
      `scripts` changed. — check: `git diff --stat` against the base commit.
- [ ] `claude plugin validate ./plugins/tce` and `claude plugin validate .`
      pass. — check: both commands.
- [ ] `CLAUDE.md`'s "Testing changes" names the command that runs the suite
      and where results are recorded. — check: read the section.

## Decisions

- **Use `claude plugin eval`** — over replay scripts of our own: it ships the
  no-plugin arm, the report and the isolation, and is maintained with the
  platform.
- **Record the baseline before any behaviour change** — over building the
  suite alongside TP-0049b: without it the later changes cannot be compared.
- **Start with cases that run without a human** — over full-lane cases with
  scripted answers: both arms must run unattended and fit the per-run limit.
- **Cases are modelled on real finished work** — over invented tasks: a suite
  of made-up tasks measures the wrong thing; private code stays out, so the
  fixtures are written for the suite.
- **Grade what was produced** — over grading the steps taken: the question is
  whether the result is better, and the plain-prompt arm takes other steps by
  definition.

## Open questions

None.

## Questions for research

- [ ] How does a case start a user-only command? `/tce:quickfix` and
      `/tce:work` carry `disable-model-invocation`, so a plain task prompt
      will not trigger them, while a prompt that names the command means
      nothing in the no-plugin arm. If one case cannot serve both arms, the
      fallback is two single-arm suites with the same graders.
- [ ] Does a run's isolated workspace let tce read `.claude/tce/profile.md`
      and `tickets.md` that a scaffold script wrote? The docs say project
      configuration is not loaded; tce reads these as plain files.
- [ ] Do the step commands' preflight requirements reach a run?
      `CLAUDE_CODE_*` variables are inherited; `BASH_DEFAULT_TIMEOUT_MS` may
      not be.
- [ ] Which tools must be granted (`--allow-tools`) for a tce run to edit,
      run tests and commit inside the workspace?
- [ ] Can the suite run inside the nono sandbox, or is running it the
      human's?
- [ ] What does one run of the suite cost and how long does it take? Propose
      the runs per case and a `--max-cost-usd` cap.
- [ ] Where does the suite live — `plugins/tce/evals/`, which a marketplace
      install would copy to consumers, or another directory named with
      `--eval-dir`?
- [ ] Which finished tickets make good models for cases, and how is a fixture
      project with a test suite kept small?
- [ ] How noisy are the scores between runs, and is three runs per case
      enough to tell a real difference?

## Notes

Size Medium: new files only, no behaviour change, but several unknowns about
the harness that research has to settle first. The numbers this suite
replaces come from session transcripts and are in the discussion record.
