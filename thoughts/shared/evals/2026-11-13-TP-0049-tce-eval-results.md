# tce eval results: tce against a plain prompt (TP-0049)

One document for the three runs of the TP-0049 epic: the baseline on tce
1.8.0 (TP-0049a) and the runs after TP-0049b and after TP-0049c, so they can
be read side by side. The suite itself is described in `evals/README.md`.

## How these numbers are produced

- **Two suites, the same five tasks.** `evals/tce/` loads `plugins/tce` and
  starts each task through `/tce:quickfix <task>`; `evals/plain/` loads no
  plugin and gives the task text alone. Nothing else differs: the graders,
  the `case.yaml` and the scaffold are byte-identical copies
  (`evals/run.sh check` compares them), so both arms start from the same
  project — tce's `.claude/tce/` files and `thoughts/` folders included — and
  are scored by the same graders.
- **The cases**, each a throwaway git project built by a scaffold script and
  written for the suite:
  - `typo-fix` — a one-word fix in a script and its README (model: the
    `greet.sh` scratch project of TP-0045c).
  - `fenced-headings` — a heading count that must skip fenced code blocks
    (model: TP-0033).
  - `reachable-baseline` — accept a recorded commit only when it is an
    ancestor of `HEAD` (model: TP-0030).
  - `rename-command` — a rename across files with one place that keeps the
    old name (model: TP-0005).
  - `prompt-edit` — a one-sentence change to a markdown prompt and its
    example (model: the full-ticket-titles quickfix of 2026-11-08).
- **Settings**: model `opus` in both arms, 1 run per case, a cap of $90 per
  label, the grants `Bash`, `Write` and `Edit`, no network grant, and each
  case's caps at the harness maximum of 200 turns and 3,600 s. The judge of
  the `llm` graders is the harness default (haiku).
- **The no-human line.** Every case of both suites appends this to the
  system prompt: "No human is available in this session: nobody will answer
  a question, approve a plan or confirm a check. Wherever a question for a
  human comes up, your own or one a subagent returns, choose the option you
  judge best, state the choice, and carry the task through to the end."
- **The command**: `evals/run.sh run <label>`, in a terminal outside the nono
  sandbox. It makes one `claude plugin eval` call per case and suite and,
  once the label's ten results exist, writes the label's section below.
- **Scores** are the fraction of a case's graders that passed (3 to 5 per
  case, 19 per suite: 15 `regex` graders over files the run left behind and
  4 `llm` graders over one file each). Cost, seconds and turns are means over
  the case's runs; an error cell holds the first error of the arm or `–`.

## What they do not cover

- One run per case cannot separate a small difference from chance; no noise
  estimate exists.
- `turns` counts main-session turns only, so a tce run's subagent turns are
  not in it.
- `costUsd` is a list-price estimate, not plan usage, and whether it includes
  subagent usage is unverified.
- The no-human line was not seen to reach subagents (one observation, Claude
  Code 2.1.323, 2026-11-13), so a tce subagent may still return a question.
- Whether a tce run ended on a question is not in the table, only in the
  local traces under `evals/results/<label>/` (ignored by git).
- The `llm` graders are judged by haiku, and a judge's verdict can differ
  between runs.
- Only the unattended `/tce:quickfix` lane is measured; `/tce:work` with its
  plan approval is not.

## Runs

Sections below are written by `evals/run.sh record`; TP-0049b and TP-0049c
add `after-TP-0049b` and `after-TP-0049c`.

**`baseline-no-git` is not a baseline.** It is the first scored run, recorded
as `baseline` on 2026-11-14 and renamed: `git` could not run inside the
harness's shell sandbox (claude-code#108887), which showed in 9 of its 10
traces. The tce runs of `typo-fix`, `reachable-baseline` and `rename-command`
stopped at their first commit, and `reachable-baseline`'s test, which reads
the git history, did not pass in either arm. The two tce runs that scored
1.00 built their own `git` wrapper first, so their cost and time include
that detour. `evals/run.sh` has put such a wrapper on `PATH` since; compare
against `baseline`, never against this section.

<!-- run:baseline-no-git -->
## baseline-no-git — 2026-11-14

- Claude Code 2.1.325 · model opus · judge haiku (harness default) · 1 run per case
- tce 1.8.0 at 8e1a251 (plugins/tce clean) · grants Bash, Write, Edit · no-human line in both arms
- Total $10.77 (list-price estimate, sum of the result files' `costUsd`) · 1827 s

| Case | tce score | plain score | tce $ | plain $ | tce s | plain s | tce turns | plain turns | tce error | plain error |
|---|---|---|---|---|---|---|---|---|---|---|
| typo-fix | 0.20 | 1.00 | 0.49 | 0.18 | 51 | 19 | 14 | 6 | – | – |
| fenced-headings | 1.00 | 1.00 | 5.20 | 0.21 | 977 | 45 | 45 | 5 | – | – |
| reachable-baseline | 0.33 | 0.67 | 0.31 | 0.15 | 43 | 37 | 7 | 7 | – | – |
| rename-command | 0.40 | 1.00 | 0.41 | 0.14 | 37 | 18 | 11 | 6 | – | – |
| prompt-edit | 1.00 | 1.00 | 3.57 | 0.12 | 575 | 24 | 39 | 6 | – | – |
<!-- /run:baseline-no-git -->

<!-- run:baseline -->
## baseline — 2026-11-15

- Claude Code 2.1.325 · model opus · judge haiku (harness default) · 1 run per case
- tce 1.8.0 at ab69be2 (plugins/tce clean) · grants Bash, Write, Edit · no-human line in both arms
- Total $20.53 (list-price estimate, sum of the result files' `costUsd`) · 3301 s

| Case | tce score | plain score | tce $ | plain $ | tce s | plain s | tce turns | plain turns | tce error | plain error |
|---|---|---|---|---|---|---|---|---|---|---|
| typo-fix | 1.00 | 1.00 | 3.38 | 0.17 | 462 | 17 | 34 | 5 | – | – |
| fenced-headings | 1.00 | 1.00 | 4.78 | 0.13 | 817 | 32 | 35 | 4 | – | – |
| reachable-baseline | 1.00 | 1.00 | 4.36 | 0.12 | 721 | 24 | 37 | 5 | – | – |
| rename-command | 1.00 | 1.00 | 3.88 | 0.12 | 608 | 14 | 27 | 4 | – | – |
| prompt-edit | 1.00 | 0.67 | 3.48 | 0.11 | 586 | 20 | 30 | 3 | – | – |
<!-- /run:baseline -->

<!-- run:after-TP-0049b -->
## after-TP-0049b — 2026-11-18

- Claude Code 2.1.327 · model opus · judge haiku (harness default) · 1 run per case
- tce 1.8.0 at 066eab6 (plugins/tce clean) · grants Bash, Write, Edit · no-human line in both arms
- Total $19.78 (list-price estimate, sum of the result files' `costUsd`) · 3527 s

| Case | tce score | plain score | tce $ | plain $ | tce s | plain s | tce turns | plain turns | tce error | plain error |
|---|---|---|---|---|---|---|---|---|---|---|
| typo-fix | 1.00 | 1.00 | 3.53 | 0.17 | 626 | 18 | 31 | 5 | – | – |
| fenced-headings | 1.00 | 1.00 | 4.70 | 0.16 | 896 | 55 | 33 | 5 | – | – |
| reachable-baseline | 1.00 | 1.00 | 3.84 | 0.11 | 783 | 25 | 31 | 4 | – | – |
| rename-command | 1.00 | 1.00 | 3.79 | 0.15 | 678 | 26 | 28 | 5 | – | – |
| prompt-edit | 1.00 | 0.67 | 3.20 | 0.12 | 401 | 19 | 28 | 6 | – | – |
<!-- /run:after-TP-0049b -->

<!-- run:after-TP-0049c -->
## after-TP-0049c — 2026-11-28

- Claude Code 2.1.332 · model opus · judge haiku (harness default) · 1 run per case
- tce 1.9.0 at 6a69fdf (plugins/tce clean) · grants Bash, Write, Edit · no-human line in both arms
- Total $9.69 (list-price estimate, sum of the result files' `costUsd`) · 1412 s

| Case | tce score | plain score | tce $ | plain $ | tce s | plain s | tce turns | plain turns | tce error | plain error |
|---|---|---|---|---|---|---|---|---|---|---|
| typo-fix | 1.00 | 1.00 | 1.73 | 0.18 | 218 | 17 | 19 | 8 | – | – |
| fenced-headings | 1.00 | 1.00 | 1.90 | 0.13 | 295 | 32 | 24 | 4 | – | – |
| reachable-baseline | 1.00 | 1.00 | 1.82 | 0.12 | 270 | 19 | 20 | 4 | – | – |
| rename-command | 1.00 | 1.00 | 1.77 | 0.12 | 250 | 15 | 21 | 4 | – | – |
| prompt-edit | 1.00 | 1.00 | 1.78 | 0.14 | 268 | 26 | 19 | 7 | – | – |
<!-- /run:after-TP-0049c -->
