# Dossier: TP-0049a — tce — an eval suite and its baseline against a plain prompt

## Summary

A suite under `evals/` gives five small tasks to tce (through `/tce:quickfix`) and to a plain prompt with no plugin loaded, scores both with the same graders, and writes each run's table into one results document; the suite is built and checked, the scored baseline run is still yours to start.

Criteria met 40/44 · fix rounds 2 · tests added 14 · decisions made for you 12 · for you to check 2

**Start here:** no run that grants the shell has happened yet, so the results document has no `baseline` section. The first command under "For you to check" is the first real use of the scored harness call ([`evals/run.sh:409-413`](https://github.com/tobyS/toby-plugins/blob/64dfec442a77983f0a02e74e62b470eff171e0cf/evals/run.sh#L409-L413)). Its facts block ([`evals/run.sh:531-561`](https://github.com/tobyS/toby-plugins/blob/64dfec442a77983f0a02e74e62b470eff171e0cf/evals/run.sh#L531-L561)) shows whether the tce arm gets past its preflight before the $90 baseline is paid for.

All links are at `64dfec442a77983f0a02e74e62b470eff171e0cf`.

## What was built

Four commits (`4f2da8a`, `eff5f94`, `3b627fa`, `33bc562`) added 109 files outside `thoughts/` (+2592 lines), none of them under `plugins/`. `evals/fixtures/` holds five throwaway projects (typo fix, fenced-heading count, commit lookup by reachability, a rename across files, a one-sentence prompt edit), each built by one scaffold script and each with a reference solution. `evals/tce/` and `evals/plain/` hold the same five cases with 19 graders per suite; graders, `case.yaml` and the scaffold wrapper are byte-identical copies that `evals/run.sh check` compares. `evals/run.sh` wraps `claude plugin eval` in five modes (`check`, `load`, `run`, `facts`, `record`): the scored `run` makes one harness call per case and suite, skips results that exist, takes the label's spending off a $90 cap, and writes the label's table into `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md`. `evals/selftest.sh` calls no model and reports 14 sections (the "tests added"): per case the scaffold with its tests and the regex graders, plus four runner sections, one of which drives the scored path through a stand-in `claude`. The obstacle was the nono sandbox: it refuses every eval run that grants Bash, so only read-only `load` runs happened here, and two things changed against the plan on the way — the harness rejects `target:` on `llm` graders (they carry `focus:`), and the dossier fact needs a dated file name.

## Where to look

- [`evals/run.sh:426-446`](https://github.com/tobyS/toby-plugins/blob/64dfec442a77983f0a02e74e62b470eff171e0cf/evals/run.sh#L426-L446) — how a harness call is judged failed (non-zero exit, partial run, an error with 0 turns). It is built on the result shape of read-only runs and a stand-in; the real harness's exit status and result on a timeout or a refusal are unproven.
- [`evals/run.sh:531-548`](https://github.com/tobyS/toby-plugins/blob/64dfec442a77983f0a02e74e62b470eff171e0cf/evals/run.sh#L531-L548) — the facts read from the trace by `grep`. `preflight: ok` depends on one line of `work.sh`'s output, and `dossier: written` on a file name dated within a day of the run, which deviates from the plan's plain match.
- [`evals/run.sh:483-501`](https://github.com/tobyS/toby-plugins/blob/64dfec442a77983f0a02e74e62b470eff171e0cf/evals/run.sh#L483-L501) — the resume and cap loop: this is what keeps a case from being paid for twice. The cap also counts failed attempts ([`evals/run.sh:358-371`](https://github.com/tobyS/toby-plugins/blob/64dfec442a77983f0a02e74e62b470eff171e0cf/evals/run.sh#L358-L371)), which the plan did not say.
- [`evals/tce/typo-fix/prompt.md:7`](https://github.com/tobyS/toby-plugins/blob/64dfec442a77983f0a02e74e62b470eff171e0cf/evals/tce/typo-fix/prompt.md#L7) — the no-human line both arms get. It changes the conditions tce runs under, and it was not seen to reach a subagent, so the tce score may hinge on the orchestrator answering a planner question itself.
- [`evals/selftest.sh:187`](https://github.com/tobyS/toby-plugins/blob/64dfec442a77983f0a02e74e62b470eff171e0cf/evals/selftest.sh#L187) — the self-test evaluates grader patterns with `grep -E`, where `^` matches at any line start; the harness (JavaScript, no `m` flag) matches it at the file start only. `tests-pass` and `new-file` can pass here and fail there when a run puts text before the first line.
- [`evals/tce/prompt-edit/graders/shows-full-titles.md:3-16`](https://github.com/tobyS/toby-plugins/blob/64dfec442a77983f0a02e74e62b470eff171e0cf/evals/tce/prompt-edit/graders/shows-full-titles.md#L3-L16) — an `llm` grader with `focus:` in place of the plan's `target:`, and rubric D's reworded last point. No self-test evaluates the four `llm` graders; the first scored run is their first use.
- [`evals/fixtures/scaffold.sh:18-41`](https://github.com/tobyS/toby-plugins/blob/64dfec442a77983f0a02e74e62b470eff171e0cf/evals/fixtures/scaffold.sh#L18-L41) — the plain arm's project also holds tce's `.claude/tce/` files and `thoughts/` folders. That keeps the starting state equal, and it means the plain prompt can read them.

## Decided for you

- **Fixture files exist once, under `evals/fixtures/`; each case's `scaffold.sh` is a two-line wrapper** — over copying the project into both suites: only graders, `case.yaml` and the wrapper are duplicated, and `evals/run.sh check` refuses to run when the copies differ.
- **The no-human line also says to decide and carry on** — over stating only that nobody is there: tce's loop ends its turn on a question unless told otherwise, and the line was not seen to reach subagents, so it addresses questions a subagent returns as well.
- **Both arms get the identical project, tce's `.claude/tce/` files and `thoughts/` folders included** — over stripping them from the plain arm: one scaffold per case keeps the starting state provably equal.
- **Cases 1 to 4 ship the failing check for their task, and `test.sh` writes its outcome to `test-result.txt`** — over hidden acceptance tests or a regex on the trace: no grader can run code, and a result file is the one deterministic way a grader sees a test outcome.
- **One results folder per label, one result file per suite and case; a re-run skips what exists** — over one harness call per suite: the first command's `typo-fix` result is part of the baseline, so the $90 cap covers both commands and no case is paid for twice.
- **Turn and time caps at the harness maximum (200 turns, 3,600 s)** — over tighter caps: no completed quickfix run has a measured length; the first command measures it.
- **No "reached the dossier" marker** — over a tce-only grader: the two suites keep identical graders, and a single-arm run scores a `with-only` grader like any other. Raw traces are kept locally instead.
- **The runner writes the results table; you commit it** — over an agent copying numbers from JSON: TP-0049b and TP-0049c must add rows produced the same way.
- **Reference solutions and a self-test that calls no model** — over trusting graders nobody has seen pass: a grader that cannot pass would be found only after a $10 run.
- **The agent's own harness check (`evals/run.sh load`) runs both suites read-only on sonnet, capped at $5 per suite and run** — over no harness run before yours: it proves inside the sandbox that all ten cases load and scaffold; it is a check of phases 2 and 4, so it runs a few times.
- **No network grant: `WebSearch` and `WebFetch` stay removed in both arms** — over granting them: the fixtures are plain bash and markdown, and a grant applies to both arms alike.
- **The judge stays the harness default (haiku) and the report stays local (`--no-publish`)** — over a stronger judge or a published report: each `llm` grader reads one short file, and run output of a private session should not leave the machine by default.

## For you to check

- [ ] 43. Run the first case in a terminal outside the nono sandbox — run
  `cd /Users/toby/code/work/toby-plugins && evals/run.sh run baseline typo-fix`;
  pass looks like two `result:` lines and a facts block ending in
  `facts: ok`. `facts: CHECK` or a harness refusal is a fail: reply with the
  printed block. It needs you because nono refuses every eval run that grants
  the shell (the two refusals under 3, on unreadable `PATH` folders and on
  the credential folders the profile denies on purpose), the plan decided
  against changing the profile, and a tce run outlives an agent's 10-minute
  shell call.
- [ ] 4, 5, 44. Run the baseline, then commit the results document — run
  `cd /Users/toby/code/work/toby-plugins && evals/run.sh run baseline`;
  pass looks like exit 0, eight more `result:` lines, none with a non-null
  `error` (that is criterion 5), and
  `recorded: thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md`;
  the document then has a `## baseline` section with five rows and no empty
  cell (criterion 4). Exit 2 means the $90 cap stopped it: reply with the
  last lines. Then
  `cd /Users/toby/code/work/toby-plugins && git add thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md && git commit -m "docs(TP-0049a): record the tce eval baseline"`.
  Same reason as above; it also spends up to $90 on opus, which is yours to
  start.

## Concerns

- nono (every eval run that grants Bash): refused before it starts. First refusal on the `PATH` entries `/Users/toby/.config/zsh/.iterm2` and `/Users/toby/go/bin` (`nono why`: DENIED, `path_not_granted`); second on the credential paths `~/.aws`, `~/.config/gcloud` and `~/.kube` (DENIED, `filesystem_deny`). The verifier met both again, with 0 turns.
- nono remedies: the hook names two, both your decision — restart with `nono run --allow PATH -- claude`, or a profile draft promoted with `nono profile promote`. No draft was written. The alternative, which the plan took, is running the suite outside the sandbox (research, Open Question 1).
- First shell-granting run (research, Open Question 6): not observable in this session, for that run to settle — plugin scripts under the Bash sandbox, `git commit` in the workspace, writes below `.git`, Bash in subagents, and the cost, turns and duration of a quickfix run.
- Research probes: six small `claude plugin eval` probes on a throwaway plugin in the session scratchpad, with `--trust-plugin` and `--no-publish`, about 0.35 USD list price in total. Nothing was written to the repository besides the research document.
- Claude Code version: the `claude` on `PATH` was 2.1.323 while the intent names 2.1.322; the probes ran on 2.1.323, the verification on 2.1.325.
- No-human line (`prompt.md` of every case): not seen to reach a subagent (one probe run), so tce's planner may still return questions; the outcome then depends on the orchestrator answering them itself.
- Riskiest assumption (tce arm): unverified until the first run outside the cage — plugin scripts executing under the run's Bash sandbox with the repository below the home directory. If it fails, the tce arm stops at its preflight.
- Closing check: it has no fix loop, so a failed first run by you leaves the ticket open and the fix is a separate step.
- `evals/run.sh load`: the agent's read-only harness check spends model usage, capped at $5 per suite and run, and is a check of phases 2 and 4.
- Practices: skipped by you — none of the five candidates was accepted or declined, and the plan records none.
- Plan check, item 3: two harness facts neither document showed — that the `--case` and `-j` flags exist, and whether a regex grader's `^` matches at a line start that is not the file start (grader `new-file`). The flags have since run in `load` (`-j 5` in every call, `--case` in `load plain typo-fix`); the `^` question is the anchor concern below.
- `llm` graders (four, both suites): they carry `focus:` instead of `target:` — the harness rejects `target:` there, and `focus:` is the documented key. Phase 2's prose in the plan still says `target:`.
- Rubric D (`shows-full-titles`): its last point lists the prompt's other instructions instead of "says what it said before", because the judge sees only the file after the run.
- Load check: it proves loading, scaffolding and plugin resolution only. Whether `/tce:quickfix` expands and runs in the tce suite is not shown by it (read-only runs ended after 5 to 10 turns); the first scored run's facts block settles that.
- Anchors (`tests-pass`, `new-file`): a pattern starting with `^` matches only at the file start in the harness (JavaScript, no `m` flag) and at any line start in the self-test (`grep -E`). It matters only if a run puts text before the first line.
- `fact dossier` (`evals/run.sh facts`): deviation — `written` needs a file name dated within a day of the run. `plugins/tce/agents/verifier.md:178` holds a dated example path that the plan's plain match would count as a written dossier.
- Self-test: a fourth runner section, `scored run`, drives the non-dry path of `run` through a stand-in `claude` on `PATH`. The plan's three sections and its grep criterion (prints 3) are unchanged.
- `evals/run.sh`, decided where the plan was silent: `facts` exits 1 on `CHECK` and its block follows a run only when a typo-fix call ran; the cap also counts `.failed.json` results; the label `load` is refused; a failed call with harness status 0 exits 1.
- `load` mode: its cost formatting now uses the shared `jq` helper; re-checked with one read-only call (`load plain typo-fix`, $0.04).
- Scored path: still unproven until the first paid run outside the sandbox — the real harness's exit status and result shape on a timeout or a refusal.
- Criterion 43: the first scored run (`evals/run.sh run baseline typo-fix`) is yours, outside the nono sandbox; a shell-granting eval run was refused here twice with 0 turns.
- Criteria 4, 5, 44: the baseline run (`evals/run.sh run baseline`, up to $90 on opus) and the commit of the results document are yours; until then the document has no baseline section and no case has a measured run length.

## Artifacts

- Intent: `thoughts/shared/intents/2026-11-13-TP-0049a-tce-eval-baseline.md`
- Research: `thoughts/shared/research/2026-11-13-TP-0049a-tce-eval-baseline.md`
- Plan: `thoughts/shared/plans/2026-11-13-TP-0049a-tce-eval-baseline.md` (its `## Verification` section holds the evidence per criterion)
