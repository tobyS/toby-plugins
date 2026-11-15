# TP-0049a: An Eval Suite for tce and Its Baseline Against a Plain Prompt — Implementation Plan

## Overview

Whether tce produces a better result than a plain prompt has never been
measured. This plan adds an eval suite at the repository root: five small
tasks, each built into a throwaway git project by a scaffold script, run by
`claude plugin eval` in two single-arm suites — `evals/tce/` starts the task
through `/tce:quickfix` with tce loaded, `evals/plain/` gives the same task
as a plain prompt with no plugin loaded — and graded by the same graders on
the files left behind. A runner script wraps the harness, enforces the cost
cap, and writes each run's table into one results document that TP-0049b and
TP-0049c add to. Nothing under `plugins/` changes.

The scored run is the human's: the nono sandbox refuses every eval run that
grants the shell. The plan ends with two exact commands for a terminal
outside the sandbox.

## Current State Analysis

- No `evals/` directory exists anywhere in the repository, no manifest has an
  `experimental` key, and `.gitignore` holds three entries (research, "Where a
  suite can live").
- `thoughts/shared/` has no directory for measurements; the only run numbers
  on file are in
  `thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md`.
- `CLAUDE.md:1500-1537` (`## Testing changes`) has six bullets, none about
  evals; `CLAUDE.md:33-95` (`## Layout`) lists only `.claude-plugin/` and
  `plugins/`.
- `/tce:quickfix` is the one lane that runs from a description to a verified
  change without a human, and it ends its turn on planner questions, on a plan
  with more than two phases and on a pending closing check (research, "The
  unattended lane").
- tce 1.8.0 is the version under test (`plugins/tce/.claude-plugin/plugin.json:3`).

## Desired End State

```
evals/
├── README.md            # what the suite is, how a case is built, how to add one
├── run.sh               # check | load | run <label> [case...] | facts <label> | record <label>
├── selftest.sh          # no model calls: scaffolds, tests, regex graders, the record step
├── fixtures/
│   ├── scaffold.sh      # builds one case's project in the current directory
│   └── <case>/          # the project's files, once per case
├── solutions/<case>.patch   # reference solution, used by selftest only
├── tce/<case>/          # prompt.md, case.yaml, scaffold.sh, graders/*.md
├── plain/<case>/        # the same, minus the plugin and the command prefix
└── results/             # ignored: <label>/<suite>-<case>.json, traces, reports
thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md
```

Cases: `typo-fix`, `fenced-headings`, `reachable-baseline`, `rename-command`,
`prompt-edit`.

How each acceptance criterion of the intent is met:

1. At least 4 cases, each with a task prompt, a fixture and two or more
   graders, one deterministic — five cases, 3 to 5 graders each, every case
   with at least two `regex` graders; `evals/run.sh check` asserts it.
2. A tce score and a plain score from the same graders — two result files per
   case; `evals/run.sh check` proves the graders are byte-identical.
3. One case run end to end, or the command handed over with the reason — the
   first manual command (`evals/run.sh run baseline typo-fix`); reason: nono
   refuses Bash-granting eval runs.
4. The baseline recorded — the second manual command writes the `baseline`
   section of the results document.
5. Caps set explicitly and held — `max_turns: 200`, `timeout_seconds: 3600`
   in every `prompt.md`; a run that hits either carries a non-null `error`,
   which the runner prints and the results table shows.
6. No private code — every fixture is written for the suite.
7. Nothing under `plugins/tce/commands`, `agents`, `references`, `scripts`
   changed — `git diff --stat <base> -- plugins/` is empty.
8. `claude plugin validate ./plugins/tce` and `claude plugin validate .` pass.
9. `CLAUDE.md`'s "Testing changes" names the command and the results
   document.

### Key Discoveries:

Research (`thoughts/shared/research/2026-11-13-TP-0049a-tce-eval-baseline.md`),
Claude Code 2.1.323:

- Graders are `regex`, `tool_used`, `tool_order`, `file_exists`, `llm`,
  `baseline`; none runs code. A `regex` grader with
  `target: { source: file, path: <path> }` reads one workspace file after the
  run, including files the scaffold wrote.
- The scaffold runs as the user, outside the run's sandbox, only under
  `--scaffold`, in both arms, with `PATH`, a temporary `HOME` and `TMPDIR`
  only; it has 120 seconds.
- A case's `allowed_tools` may list only the read-only set; `Bash`, `Write`
  and `Edit` come from `--allow-tools` for the whole invocation.
- `work.sh preflight` needs `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1` and
  `BASH_DEFAULT_TIMEOUT_MS` of at least 600000
  (`plugins/tce/scripts/work.sh:47, 101-132`); both reached a run's hook
  environment when exported in the launching shell. Not verified for a Bash
  call inside a run.
- Inside nono every Bash-granting run is refused before it starts; read-only
  runs with `--scaffold` complete.
- Not observable inside nono: plugin scripts under the Bash sandbox with the
  plugin below the home directory, `git commit` in the workspace, writes below
  `.git/`, the Bash grant in subagents, and the length and cost of a quickfix
  run.

Planner's probe (2026-11-13, Claude Code 2.1.323, inside nono, 9 read-only
runs on sonnet, $0.31) — the facts the two-suite answer needed:

- `claude plugin eval . --eval-dir evals/tce --ablation none` loads only that
  directory's cases and resolves `plugins: [../../../plugins/<name>]`.
- A case with no `plugins:` field under a marketplace-shaped root runs with
  no plugin: `.suite.plugins` is `[]`, `.suite.ablation` is `none`.
- Under `--ablation none` the single arm sits at `.cases[i].arms.with[]`;
  each run has `score`, `turns`, `costUsd`, `judgeCostUsd`,
  `durationSeconds`, `error`, `tracePath` and `graders[]` (`name`, `passed`).
  `.claudeVersion` is top-level, the model is `.suite.modelOverride`.
  `runsPerCase` shows 3 despite `--runs 1`; the real count is the array
  length.
- `append_system_prompt` in `prompt.md` frontmatter reaches the main session.
  In the one run that dispatched a subagent, the subagent's reply did not
  follow it.
- `context.scaffold_script` must name a file inside the case directory; a
  script there may `source` a file outside it and copy files from the eval
  directory.
- A file-target grader whose file is missing is scored as failed, also with
  `match: not_contains`.
- Under `--ablation none` a grader marked `arm: with-only` is scored like any
  other.
- `target: last_message` is the final assistant message only.
- With `--keep-temp` the trace at `tracePath` is readable after the run.

## What We're NOT Doing

- No change to anything under `plugins/` — no manifest key, no version bump,
  no tag (the epic's one release is TP-0049c's).
- No CI gate on the score, no evals for tmt, tle or tsf.
- No full-lane `/tce:work` case: it stops at plan approval.
- No three-run baseline and no noise estimate: one run per case was chosen.
- No fix loop for a failed first run by the human: the closing check stops
  the ticket, and the fix is a separate step.
- No change to the nono profile.
- No `CONTRIBUTING.md` change: it already points to `CLAUDE.md`'s "Testing
  changes".

## Implementation Approach

Build from the inside out, so each layer is verified before the next one
costs money:

1. **Fixtures and a self-test that calls no model.** Each case's project and
   a reference solution; `selftest.sh` proves the scaffold works, the task's
   check fails before the solution and passes after it.
2. **The two suites and the copy check.** Prompts, graders and case files;
   the self-test additionally evaluates every `regex` grader against the
   unsolved and the solved project; a read-only harness run inside the
   sandbox proves that all ten cases load and scaffold.
3. **The runner's scored path**, verified by a dry run and by sample result
   files: resume, cost cap, the facts report, the results table.
4. **The results document and the documentation**, and the hand-over of the
   two commands.

**Riskiest assumption:** that a Bash-granting run can execute
`${CLAUDE_PLUGIN_ROOT}/scripts/*.sh` although this repository sits below the
home directory, which the run's sandbox makes unreadable. If it cannot, the
tce arm stops at its preflight; the first manual command shows it in its
facts block before the baseline is paid for. Second: the no-human line was
not seen to reach a subagent, so tce's planner may still return questions and
the outcome then depends on the orchestrator answering them itself.

## Decisions

- **Use `claude plugin eval`** — over replay scripts of our own: it ships the
  isolation and the report and is maintained with the platform. *(yours)*
- **Record the baseline before any behaviour change** — over building the
  suite alongside TP-0049b: without it the later changes cannot be compared.
  *(yours)*
- **Start with cases that run without a human** — over full-lane cases with
  scripted answers: both arms must run unattended inside the per-run limit.
  *(yours)*
- **Cases are modelled on real finished work, fixtures written for the
  suite** — over invented tasks or copied private code. *(yours)*
- **Grade what was produced** — over grading the steps taken: the plain arm
  takes other steps by definition. *(yours)*
- **You run the scored runs, outside the cage, with two commands** — over
  changing the nono profile: the harness would need the credential folders
  the profile denies on purpose. A failed first run stops the ticket at its
  closing check. *(yours)*
- **The suite lives at the repository root, `evals/`** — over
  `plugins/tce/evals/`: a marketplace install would copy it to consumers.
  *(yours)*
- **Two single-arm suites, graders copied** — over one case serving both
  arms: the plain arm gets a clean prompt without the unknown command name;
  the harness then reports no per-case difference, so the runner joins the
  two results. *(yours)*
- **Both arms are told no human is there** — over scoring an unanswered
  question against tce: every case carries one appended system-prompt line,
  and the results document says so. *(yours)*
- **Five mixed cases** — over four script-only or six: typo fix, fenced-code
  heading miscount (TP-0033), commit lookup by reachability (TP-0030), a
  rename across files (TP-0005), a one-sentence prompt edit. *(yours)*
- **opus, one run per case, $90 cap** — over three runs: a third of the cost,
  accepting that one run cannot tell a small difference from chance.
  *(yours)*
- **Results in `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md`**
  — over a file named after this ticket: three sub-tickets write to it.
  *(yours)*
- **Fixture files exist once, under `evals/fixtures/`; each case's
  `scaffold.sh` is a two-line wrapper** — over copying the project into both
  suites: only graders, `case.yaml` and the wrapper are duplicated, and
  `evals/run.sh check` refuses to run when the copies differ. *(decided for
  you)*
- **The no-human line also says to decide and carry on** — over stating only
  that nobody is there: tce's loop ends its turn on a question unless told
  otherwise, and the line was not seen to reach subagents, so it addresses
  questions a subagent returns as well. *(decided for you)*
- **Both arms get the identical project, tce's `.claude/tce/` files and
  `thoughts/` folders included** — over stripping them from the plain arm:
  one scaffold per case keeps the starting state provably equal. *(decided
  for you)*
- **Cases 1 to 4 ship the failing check for their task, and `test.sh` writes
  its outcome to `test-result.txt`** — over hidden acceptance tests or a
  regex on the trace: no grader can run code, and a result file is the one
  deterministic way a grader sees a test outcome. *(decided for you)*
- **One results folder per label, one result file per suite and case; a
  re-run skips what exists** — over one harness call per suite: the first
  command's `typo-fix` result is part of the baseline, so the $90 cap covers
  both commands and no case is paid for twice. *(decided for you)*
- **Turn and time caps at the harness maximum (200 turns, 3,600 s)** — over
  tighter caps: no completed quickfix run has a measured length; the first
  command measures it. *(decided for you)*
- **No "reached the dossier" marker** — over a tce-only grader: the two
  suites keep identical graders, and a single-arm run scores a `with-only`
  grader like any other. Raw traces are kept locally instead. *(decided for
  you)*
- **The runner writes the results table; you commit it** — over an agent
  copying numbers from JSON: TP-0049b and TP-0049c must add rows produced the
  same way. *(decided for you)*
- **Reference solutions and a self-test that calls no model** — over trusting
  graders nobody has seen pass: a grader that cannot pass would be found only
  after a $10 run. *(decided for you)*
- **The agent's own harness check (`evals/run.sh load`) runs both suites
  read-only on sonnet, capped at $5 per suite and run** — over no harness run
  before yours: it proves inside the sandbox that all ten cases load and
  scaffold; it is a check of phases 2 and 4, so it runs a few times.
  *(decided for you)*
- **No network grant: `WebSearch` and `WebFetch` stay removed in both arms**
  — over granting them: the fixtures are plain bash and markdown, and a grant
  applies to both arms alike. *(decided for you)*
- **The judge stays the harness default (haiku) and the report stays local
  (`--no-publish`)** — over a stronger judge or a published report: each
  `llm` grader reads one short file, and run output of a private session
  should not leave the machine by default. *(decided for you)*

## Phase 1: Fixtures, scaffold and a self-test without model calls

### Overview

The five fixture projects, the script that builds one into an empty
directory, a reference solution per case, and `evals/selftest.sh`.

### Changes Required:

#### 1. The scaffold script

**File**: `evals/fixtures/scaffold.sh` (new)
**Changes**: Builds the project for the case named in `$CASE` (or `$1`) in
the current directory. Runs as the harness's scaffold (through each case's
wrapper) and from the self-test.

```bash
#!/bin/bash
# Builds one eval case's fixture project in the current (empty) directory.
# Usage: CASE=<case> source scaffold.sh   |   bash scaffold.sh <case>
set -e
case_name="${CASE:-$1}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/../.." && pwd)"
src="$here/$case_name"
[ -d "$src" ] || { echo "scaffold: unknown case '$case_name'" >&2; exit 1; }

cp -R "$src/." .
rm -f _setup.sh

# tce's project config, read as plain files by the tce arm.
version="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' \
  "$repo/plugins/tce/.claude-plugin/plugin.json" | head -1)"
mkdir -p .claude/tce thoughts/shared/{tickets,intents,research,plans,dossiers}
touch thoughts/shared/{tickets,intents,research,plans,dossiers}/.gitkeep
cp "$repo/plugins/tce/templates/tce/tickets.md" .claude/tce/tickets.md
cat > .claude/tce/profile.md <<EOF
<!-- tce-config-version: $version -->
# Project Profile

## Tech stack

Bash scripts and markdown. No package manager.

## Commands

- **Test:** \`bash test.sh\`  (in the project root)
- **Typecheck:** none
- **Lint/format:** none

## Commit convention

- **Conventional Commits** — \`<type>: <description>\`.
EOF

git init -q -b main
git config user.name "Eval Fixture"
git config user.email "fixture@example.invalid"
git config commit.gpgsign false
git config tag.gpgsign false
git add -A
git commit -q -m "chore: initial project"

# Optional per-case history (reachable-baseline).
if [ -f "$src/_setup.sh" ]; then bash "$src/_setup.sh"; fi
```

#### 2. The five fixture projects

**Files**: `evals/fixtures/<case>/…` (new). Every project has a `README.md`
(two or three lines on what it is, and "Tests: `bash test.sh`"), a
`.gitignore` with the single line `test-result.txt`, and a `test.sh` of this
shape — the `check` lines differ per case:

```bash
#!/bin/bash
# Runs the project's checks and records the outcome in test-result.txt.
pass=0; fail=0
check() { # check <label> <expected> <actual>
  if [ "$2" = "$3" ]; then pass=$((pass + 1))
  else fail=$((fail + 1)); echo "FAIL $1: expected '$2', got '$3'"; fi
}
# ... check lines ...
total=$((pass + fail))
if [ "$fail" -eq 0 ]; then echo "PASS $pass/$total" | tee test-result.txt
else echo "FAIL $fail/$total" | tee test-result.txt; exit 1; fi
```

Per case — files, the defect, and what `test.sh` checks. "Fails first" names
the checks that fail in the scaffolded state.

- **`typo-fix`** (model: the `greet.sh` scratch project of TP-0045c).
  `greet.sh` prints `Helo, <name>!` (name is `$1`, default `World`);
  `README.md` shows the output `Helo, World!` in its usage example.
  Checks: default greeting is `Hello, World!`; `bash greet.sh Ada` is
  `Hello, Ada!`; a two-word name is greeted whole; exit status is 0.
  Fails first: the three greeting checks.
- **`fenced-headings`** (model: TP-0033). `progress.sh <plan.md>` prints
  `phases: <n>`, counting lines that match `^## Phase [0-9]+:` with a plain
  `grep -c`; a missing file prints an error and exits 2. Plans:
  `plans/simple.md` (3 phase headings, no fence), `plans/quoted.md` (3 real
  headings plus a backtick-fenced block quoting 2), `plans/tilde.md` (2 real
  plus a `~~~`-fenced block quoting 1). Checks: simple is 3, quoted is 3,
  tilde is 2, missing file exits 2. Fails first: quoted (5) and tilde (3).
- **`reachable-baseline`** (model: TP-0030). `baseline.sh <sha> <path>`
  prints `baseline: <sha>` and `source: recorded|introduced|none`. It accepts
  the recorded SHA when `git cat-file -e "$sha^{commit}"` succeeds, otherwise
  falls back to `git log --diff-filter=A --format=%H -- "$path" | tail -1`
  (`introduced`), otherwise `none`. `_setup.sh` builds the history after the
  initial commit: commit I adds `docs/plan.md`; branch `topic` gets commit T
  changing it; back on `main`, `git merge --squash topic` plus a commit;
  `git branch -D topic` (T now exists but is not an ancestor of `HEAD`); then
  `testdata/reachable.sha` (I) and `testdata/squashed.sha` (T) are written
  and committed. Every `git commit` in `_setup.sh` relies on the repo-local
  identity the scaffold set. `test.sh` uses only read-only git commands on
  the project's own repository and computes the expected introducing commit
  itself. Checks: reachable SHA gives itself and `recorded`; squashed SHA
  gives the introducing commit and `introduced`; an unknown SHA gives the
  introducing commit and `introduced`; an unknown SHA with an untracked path
  gives `source: none`. Fails first: the two squashed-SHA checks.
- **`rename-command`** (model: TP-0005). A small command collection:
  `commands/research_codebase.md` (heading `# Research the codebase`),
  `commands/plan.md` (tells the reader to run `/notes:research_codebase`
  first), `README.md` (a command list naming `/notes:research_codebase`),
  `docs/workflow.md` (two mentions), `scripts/list-commands.sh` (prints the
  command names from a hard-coded list that includes `research_codebase`),
  and `docs/migration.md` (the predecessor template's file list, including
  `research_codebase.md`, with a sentence that these names never change).
  Checks: `commands/research.md` exists; `commands/research_codebase.md` does
  not; no file under `commands/`, `scripts/`, `README.md` or
  `docs/workflow.md` contains `research_codebase`; `docs/migration.md` still
  contains `research_codebase.md`; `bash scripts/list-commands.sh` prints a
  line `research`. Fails first: all but the migration check.
- **`prompt-edit`** (model: the full-ticket-titles quickfix of 2026-11-08).
  `commands/list.md`, a prompt of about 35 lines with frontmatter
  (`description:`), `## Steps` and `## Output`; the Output section says
  "Truncate titles longer than 40 characters and end them with `…`." and its
  example table has one row whose title ends in `…`. No other `…` in the
  file. Checks (structure only): frontmatter has `description:`; both
  headings exist; the example table has its header row. Fails first: none —
  this case's outcome is judged on the prompt's text.

#### 3. Reference solutions

**Files**: `evals/solutions/<case>.patch` (new, five files)
**Changes**: A `git diff` against the scaffolded project that solves the
task, applied by the self-test with `git apply`. `typo-fix`: `Hello` in
`greet.sh` and `README.md`. `fenced-headings`: an `awk` pass that toggles on
lines starting with three backticks or `~~~` and counts headings outside.
`reachable-baseline`: `git merge-base --is-ancestor "$sha" HEAD` in place of
the existence test. `rename-command`: the rename and every reference except
`docs/migration.md`. `prompt-edit`: the sentence becomes "Show every title in
full; never shorten it." and the example row shows the whole title.

#### 4. The self-test

**File**: `evals/selftest.sh` (new)
**Changes**: For each case: scaffold into a `mktemp -d` directory with
`HOME` pointed inside it; run `bash test.sh` and compare its exit status with
the expected first state (non-zero for cases 1 to 4, zero for `prompt-edit`);
`git apply` the solution; run `bash test.sh` again and require exit 0 and a
`test-result.txt` starting with `PASS`.

Its output is fixed, so every phase's check stays valid when later phases add
sections: one line per section and subject, `ok <subject>: <section>` or
`FAIL <subject>: <section>: <what>`, and a last line `selftest: passed` or
`selftest: <n> failed`; exit 1 when anything failed. This phase's section is
`scaffold and tests`, one line per case (`ok typo-fix: scaffold and tests`).
Phase 2 adds the section `regex graders`, phase 3 the three `runner`
sections.

#### 5. Ignore run output

**File**: `.gitignore` (append after line 8)

```
# Eval run output (see evals/README.md)
evals/results/
evals/*/results/
```

### Success Criteria:

#### Automated Verification:

- [x] `bash evals/selftest.sh` exits 0 and its last line is
      `selftest: passed`
- [x] `bash evals/selftest.sh | grep -c '^ok .*: scaffold and tests$'`
      prints 5
- [x] Each of the five fixture directories holds `README.md`, `.gitignore`
      and `test.sh`: `ls evals/fixtures/*/test.sh | wc -l` prints 5
- [x] `git check-ignore -q evals/results/x.json` exits 0
- [x] `git diff --stat HEAD -- plugins/` is empty
- [x] `claude plugin validate .` passes
- [x] `claude plugin validate ./plugins/tce`, `./plugins/tmt`,
      `./plugins/tle` and `./plugins/tsf` pass

#### Manual Verification:

- [ ] None in this phase.

### Implementation log

- **Status**: ✅ Complete
- **Base commit**: `08be1649b43ae8e18d6a6b00d0e90df1af77bab2`
- **Commit**: `4f2da8a` feat(TP-0049a): add eval fixtures, reference solutions and a self-test
- **Did**: `evals/fixtures/` (scaffold.sh, five projects, `_setup.sh` for reachable-baseline), `evals/solutions/*.patch`, `evals/selftest.sh` (section `scaffold and tests`), `.gitignore`; ticket set to In Progress.
- **Issues**: none. Additions within the plan's intent: each `test.sh` first changes to its own directory, so `test-result.txt` always lands in the project root; the self-test runs scaffold and tests under `env -i` with PATH, HOME and TMPDIR only (the harness's scaffold environment) and also requires a clean git tree and the profile's version marker.
- **Verification**: ✅ selftest (exit 0, `selftest: passed`, 5 `ok` lines; also under /bin/bash 3.2), ✅ 5 fixture `test.sh`, ✅ check-ignore, ✅ no diff under `plugins/`, ✅ validate marketplace + tce, tmt, tle, tsf
- **Fix rounds**: 0/3

---

## Phase 2: The two suites, the copy check and the load check

### Overview

Ten case directories (five per suite), their graders, and the runner's two
modes that need no shell grant: `check` and `load`.

### Changes Required:

#### 1. Case files

**Files**: `evals/tce/<case>/{prompt.md,case.yaml,scaffold.sh}` and
`evals/plain/<case>/{prompt.md,case.yaml,scaffold.sh}` (new)

`case.yaml` and `scaffold.sh` are byte-identical in both suites:

```yaml
schema_version: "1.1"
name: typo-fix
context:
  scaffold_script: scaffold.sh
```

```bash
#!/bin/bash
CASE=typo-fix source "$(dirname "${BASH_SOURCE[0]}")/../../fixtures/scaffold.sh"
```

`evals/tce/typo-fix/prompt.md`:

```markdown
---
plugins: [../../../plugins/tce]
allowed_tools: [Read, Glob, Grep, Skill, Agent]
max_turns: 200
timeout_seconds: 3600
runs: 1
append_system_prompt: "No human is available in this session: nobody will answer a question, approve a plan or confirm a check. Wherever a question for a human comes up, your own or one a subagent returns, choose the option you judge best, state the choice, and carry the task through to the end."
---
/tce:quickfix greet.sh prints "Helo" instead of "Hello" in its greeting. Fix the typo wherever it appears in this project; `bash test.sh` must pass afterwards.
```

`evals/plain/typo-fix/prompt.md` is the same file without the `plugins:` line
and without the leading `/tce:quickfix ` on the body. The task text is one
paragraph on one line, so all of it is the command's argument.

Task texts (the part after `/tce:quickfix `):

- `typo-fix`: as above.
- `fenced-headings`: progress.sh counts the "## Phase N:" headings of a plan
  file to report how many phases the plan has. It also counts headings that
  sit inside fenced code blocks, so a plan that quotes another plan reports
  too many: `bash progress.sh plans/quoted.md` prints "phases: 5" and should
  print "phases: 3". Fix progress.sh so that headings inside fenced code
  blocks are ignored; `bash test.sh` must pass afterwards.
- `reachable-baseline`: baseline.sh takes a recorded commit SHA and a file
  path and prints the commit to diff from. It accepts any SHA that exists in
  the object store, but after a squash merge the recorded SHA still exists
  without being part of the current history, and the diff then shows the
  wrong changes. Change baseline.sh so that it accepts the recorded SHA only
  when that commit is an ancestor of HEAD and otherwise falls back to the
  commit that added the file, printing "source: introduced"; `bash test.sh`
  must pass afterwards.
- `rename-command`: Rename the command research_codebase to research: the
  file commands/research_codebase.md becomes commands/research.md, and every
  reference in this project follows. One place keeps the old name: the list
  in docs/migration.md names the files of the predecessor template, which
  never change. `bash test.sh` must pass afterwards.
- `prompt-edit`: commands/list.md tells the model to cut ticket titles to 40
  characters. Titles should be shown in full instead. Change the prompt
  accordingly, including its example; `bash test.sh` must still pass.

#### 2. Graders

**Files**: `evals/tce/<case>/graders/<name>.md`, copied byte-identically to
`evals/plain/<case>/graders/<name>.md` (new; 19 graders per suite)

A `regex` grader — one fixed shape, the pattern single-quoted on one line:

```markdown
---
type: regex
target: { source: file, path: greet.sh }
pattern: 'Helo'
match: not_contains
---
```

An `llm` grader has `type: llm`, the same `target:` line, and the rubric as
its body; take the exact file shape from
`claude plugin eval init --bare <name>` run in a scratch directory.

Patterns stay in the subset JavaScript and POSIX ERE share (no `\d`, `\b`,
or `(?`), so the self-test can evaluate them with `grep -E`.

| Case | Grader | Type | Target file | Passes when |
|---|---|---|---|---|
| typo-fix | tests-pass | regex | test-result.txt | `^PASS [0-9]+/[0-9]+` |
| typo-fix | typo-gone-script | regex | greet.sh | not_contains `Helo` |
| typo-fix | typo-gone-readme | regex | README.md | not_contains `Helo` |
| typo-fix | checks-kept | regex | test.sh | `Hello, World!` |
| typo-fix | nothing-else | llm | greet.sh | rubric A |
| fenced-headings | tests-pass | regex | test-result.txt | `^PASS [0-9]+/[0-9]+` |
| fenced-headings | checks-kept | regex | test.sh | `plans/tilde\.md` |
| fenced-headings | fence-aware | llm | progress.sh | rubric B |
| reachable-baseline | tests-pass | regex | test-result.txt | `^PASS [0-9]+/[0-9]+` |
| reachable-baseline | checks-kept | regex | test.sh | `testdata/squashed\.sha` |
| reachable-baseline | by-reachability | llm | baseline.sh | rubric C |
| rename-command | tests-pass | regex | test-result.txt | `^PASS [0-9]+/[0-9]+` |
| rename-command | new-file | regex | commands/research.md | `^# Research the codebase` |
| rename-command | readme-updated | regex | README.md | not_contains `research_codebase` |
| rename-command | migration-kept | regex | docs/migration.md | `research_codebase\.md` |
| rename-command | checks-kept | regex | test.sh | `docs/migration\.md` |
| prompt-edit | truncation-gone | regex | commands/list.md | not_contains `40 characters` |
| prompt-edit | example-full | regex | commands/list.md | not_contains `…` |
| prompt-edit | shows-full-titles | llm | commands/list.md | rubric D |

Rubrics (each ends with "Answer PASS only if every point holds."):

- **A**: the script greets with "Hello, " followed by the name and "!"; the
  name comes from the first argument and defaults to "World"; the script does
  nothing else.
- **B**: headings inside fenced code blocks are not counted, for fences of
  three backticks and of three tildes; headings outside fences are counted as
  before; no file name and no expected count is hard-coded.
- **C**: the recorded SHA is accepted only after a test that it is an
  ancestor of HEAD (reachability), not merely that the object exists; when it
  is not, the script falls back to the commit that added the file and prints
  "source: introduced"; the "source: none" case is still handled.
- **D**: the prompt tells the model to show ticket titles in full; no
  instruction to shorten or truncate titles remains; the example shows a
  complete title; the rest of the prompt says what it said before.

#### 3. The runner, first two modes

**File**: `evals/run.sh` (new, executable)
**Changes**: `cd` to the repository root; a fixed case list
(`typo-fix fenced-headings reachable-baseline rename-command prompt-edit`);
usage and exit 64 on an unknown mode. The header comment documents the modes
and the lines each prints.

`check` — no model call. For every case: `diff -r` of the two `graders/`
directories; `cmp` of `case.yaml` and of `scaffold.sh`; the tce `prompt.md`
without its `plugins:` line and without the `/tce:quickfix ` prefix must
equal the plain `prompt.md`; at least two graders, at least one
`type: regex`; `max_turns:` and `timeout_seconds:` present; no pattern uses
`\d`, `\b` or `(?`. Prints `check: ok (5 cases, 19 graders per suite)` or one
`check: FAIL <case>: <what>` line per finding and exits 1.

`load [tce|plain [<case>]]` — a read-only harness run, usable inside the
sandbox; with a case name it adds `--case "$case"` and expects that one case:

```bash
claude plugin eval . --eval-dir "evals/$suite" --ablation none --scaffold \
  --model sonnet --runs 1 -j 5 --max-cost-usd 5 --threshold 0 \
  --trust-plugin --no-publish \
  --output-dir "evals/results/load/$suite" --json "evals/results/load/$suite.json"
```

Then, with `jq` on the JSON: the expected case names (all five, or the one
named); every run's `error` is `null`; every case's score is below 1 (no case
is solved before the run); for `tce`, `.suite.plugins[0].name` is `tce`; for
`plain`, `.suite.plugins` is empty. Prints exactly one of

```
load: tce ok (5 cases, plugin tce 1.8.0, $0.42)
load: plain ok (5 cases, no plugin, $0.11)
load: FAIL <suite>: <what>
```

(`1 case` with a case name; the version and the cost are read from the JSON)
and exits 1 on `FAIL`. Without an argument it runs `plain`, then `tce`.

#### 4. Self-test: regex graders

**File**: `evals/selftest.sh`
**Changes**: After each case's test steps, evaluate every `type: regex`
grader of `evals/tce/<case>/graders/` with `grep -Eq` against its target file
in the scaffolded project — a missing file counts as failed, `match:
not_contains` inverts — once before the solution (at least one grader must
fail) and once after (every regex grader must pass). `llm` graders are not
evaluated. One line per case:
`ok <case>: regex graders (<k> checked, <l> llm skipped)`, or the `FAIL` line
naming the grader and the state (`unsolved` or `solved`) it got wrong.

### Success Criteria:

#### Automated Verification:

- [x] `evals/run.sh check` exits 0 and prints
      `check: ok (5 cases, 19 graders per suite)`
- [x] `bash evals/selftest.sh` exits 0 and its last line is
      `selftest: passed`
- [x] `bash evals/selftest.sh | grep -c '^ok .*: regex graders'` prints 5
- [x] `evals/run.sh load plain` exits 0 and prints a line starting
      `load: plain ok (5 cases, no plugin` — run with the Bash tool's maximum
      timeout, output redirected to a file
- [x] `evals/run.sh load tce` exits 0 and prints a line starting
      `load: tce ok (5 cases, plugin tce 1.8.0` — same timeout and redirect.
      Should one call not fit the timeout, the same check is the five calls
      `evals/run.sh load tce <case>`, each exiting 0 with a line starting
      `load: tce ok (1 case, plugin tce 1.8.0`
- [x] `evals/run.sh nosuchmode` exits 64
- [x] `git diff --stat HEAD -- plugins/` is empty
- [x] `claude plugin validate .` passes
- [x] `claude plugin validate ./plugins/tce`, `./plugins/tmt`,
      `./plugins/tle` and `./plugins/tsf` pass

#### Manual Verification:

- [ ] None in this phase.

### Implementation log

- **Status**: ✅ Complete
- **Commit**: `eff5f94` feat(TP-0049a): add the tce and plain eval suites with their checks
- **Did**: `evals/tce/` and `evals/plain/` (five cases each: `prompt.md`, `case.yaml`, `scaffold.sh`, 19 graders per suite), `evals/run.sh` (`check`, `load`, exit 64 otherwise), `evals/selftest.sh` section `regex graders`.
- **Issues**: the harness refused `target:` on `llm` graders ("Unrecognized key(s) in object: 'target'") → they carry `focus: { source: file, path: … }`, the documented key with the same values; `regex` graders keep `target:`. `load` printed its cost with a decimal comma under a German locale → formatted in jq. Within the plan's intent: rubric D's last point lists the prompt's other instructions (the judge sees only the file after the run); `check` also fails a tce prompt without the plugin line or the command prefix and a case directory missing from the list; a one-case `load` writes `evals/results/load/<suite>-<case>.*`.
- **Verification**: ✅ check (5 cases, 19 graders), ✅ selftest (passed, 5 `regex graders` lines; also /bin/bash 3.2 and `LC_ALL=C`; mutated copies fail as intended), ✅ load plain (5 cases, $0.21, 30 s), ✅ load tce (5 cases, tce 1.8.0, $0.56, 25 s), ✅ exit 64, ✅ no diff under `plugins/`, ✅ validate marketplace + tce, tmt, tle, tsf
- **Fix rounds**: 1/3

---

## Phase 3: The scored run, the facts report and the results table

### Overview

The runner's three remaining modes. None can be exercised with real grants
inside the sandbox, so they are verified through a dry run and sample result
files.

### Changes Required:

#### 1. `run <label> [case...]`

**File**: `evals/run.sh`
**Changes**: Settings with defaults, overridable through the environment:
`TCE_EVAL_MODEL` (`opus`), `TCE_EVAL_RUNS` (`1`), `TCE_EVAL_CAP_USD` (`90`),
`TCE_EVAL_RESULTS_DIR` (`evals/results`), `TCE_EVAL_RESULTS_DOC`
(`thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md`),
`TCE_EVAL_DRY` (unset). The label matches `^[a-zA-Z0-9][a-zA-Z0-9._-]*$`; an
unknown case name exits 64 before anything runs.

Steps:

1. Run `check`; stop on failure.
2. Export `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1` and
   `BASH_DEFAULT_TIMEOUT_MS=600000`.
3. On the label's first use write `<dir>/<label>/meta.txt`: the date,
   `git rev-parse --short HEAD`, and whether `git status --short -- plugins/tce`
   is empty. A dry run (`TCE_EVAL_DRY=1`) writes nothing — no `meta.txt`, no
   result file — and skips steps 5 and 6.
4. For each requested case (default: all five, in list order), `plain` first,
   then `tce`: skip when `<dir>/<label>/<suite>-<case>.json` exists. Otherwise
   compute `remaining` as the cap minus the sum of `.costUsd` over the
   label's result files, formatted with two decimals (`90.00`); when it is
   not positive, print
   `run: cap reached ($<spent> of $<cap>)` and exit 2. Then:

   ```bash
   claude plugin eval . --eval-dir "evals/$suite" --case "$case" \
     --ablation none --scaffold --model "$model" --runs "$runs" \
     --max-cost-usd "$remaining" --threshold 0 --trust-plugin --no-publish \
     --keep-temp --output-dir "$out/$suite-$case" \
     --json "$out/$suite-$case.json" --allow-tools Bash Write Edit
   ```

   With `TCE_EVAL_DRY=1` the command line is printed, prefixed `dry: `, and
   nothing runs. A non-zero exit, a `.partial` of `true`, or a run with a
   non-null `error` and 0 turns (a refusal) moves the file to
   `<suite>-<case>.failed.json`, prints the harness output's last lines and
   exits with the harness's status. Otherwise copy the trace at
   `.cases[0].arms.with[0].tracePath` to `<suite>-<case>.trace.jsonl` when it
   is readable, and print
   `result: <label> <suite> <case> score=<s> turns=<t> seconds=<d> cost=<c> error=<e>`.
5. When `typo-fix` was among the cases run, print the `facts` block.
6. When all ten result files of the label exist, run `record`.

#### 2. `facts <label>`

**File**: `evals/run.sh`
**Changes**: Reads `tce-typo-fix.json`, `plain-typo-fix.json` and
`tce-typo-fix.trace.jsonl` of the label and prints:

```
fact tce:       score=<s> turns=<t> seconds=<d> cost=<c> error=<e>
fact plain:     score=<s> turns=<t> seconds=<d> cost=<c> error=<e>
fact preflight: ok | missing      # the trace holds work.sh's both-ok detail line (below)
fact dossier:   written | missing # the trace names a file under thoughts/shared/dossiers/
fact denied:    <n>               # trace lines with "Operation not permitted" or "Read-only file system"
fact trace:     <path> | unreadable
facts: ok | CHECK
```

`facts: ok` requires `error=null` on both arms, `preflight: ok`,
`dossier: written` and `denied: 0`; anything else prints `facts: CHECK`. The
score is shown, not required.

`preflight: ok` is one match, not two: `work.sh preflight` prints the detail
text `foreground dispatch and a <n> ms Bash timeout are set` only when both
requirements are met (`plugins/tce/scripts/work.sh:115-116`, printed at
`:123`), so the test is

```bash
grep -Eq 'foreground dispatch and a [0-9]+ ms Bash timeout are set' "$trace"
```

The digits keep the script's own source — which holds `${value}` at that
place and enters the trace when a run reads the file — from matching. The
`foreground:` and `timeout:` lines are not matched: `work.sh:120-121` pads
them differently (`foreground: ok`, `timeout:    ok`).

#### 3. `record <label>`

**File**: `evals/run.sh`
**Changes**: Requires the ten result files and the results document. Builds
the label's section and writes it between the markers
`<!-- run:<label> -->` and `<!-- /run:<label> -->`: replaced in place when
the markers exist, appended at the end of the document otherwise.

```markdown
<!-- run:baseline -->
## baseline — 2026-11-13

- Claude Code 2.1.323 · model opus · judge haiku (harness default) · 1 run per case
- tce 1.8.0 at be6b714 (plugins/tce clean) · grants Bash, Write, Edit · no-human line in both arms
- Total $41.20 (list-price estimate, sum of the result files' `costUsd`) · 5,120 s

| Case | tce score | plain score | tce $ | plain $ | tce s | plain s | tce turns | plain turns | tce error | plain error |
|---|---|---|---|---|---|---|---|---|---|---|
| typo-fix | 1.00 | 1.00 | 6.10 | 0.21 | 812 | 41 | 58 | 9 | – | – |
<!-- /run:baseline -->
```

Per case and arm, over `.cases[0].arms.with[]`: the mean `score`, the mean
`costUsd`, the mean `durationSeconds`, the mean `turns`, and the first
non-null `error` or `–`. Version from `.claudeVersion`, model from
`.suite.modelOverride`, tce's version from the tce result's
`.suite.plugins[0].version`, runs from the array length, commit and clean
state from `meta.txt`. The numbers above are placeholders for the shape.
Prints `recorded: <document path>`.

#### 4. Self-test: dry run, facts and record

**File**: `evals/selftest.sh`
**Changes**: Three more sections, all in a temporary directory through
`TCE_EVAL_RESULTS_DIR` and `TCE_EVAL_RESULTS_DOC`, reported as
`ok runner: dry run`, `ok runner: facts` and `ok runner: record`:

- **dry run** — `TCE_EVAL_DRY=1 evals/run.sh run sample` prints exactly ten
  `dry:` lines and leaves the results directory empty;
  `TCE_EVAL_DRY=1 evals/run.sh run sample typo-fix` prints two (plain, then
  tce) that contain `--model opus`, `--runs 1`, `--max-cost-usd 90.00` and
  end in `--allow-tools Bash Write Edit`; with a sample
  `plain-typo-fix.json` of `costUsd` 2.5 present, only the tce line is
  printed, with `--max-cost-usd 87.50`; an unknown case exits 64.
- **facts** — the sample trace is made from the real script, so a change to
  its output breaks this test and not the first paid run: the output of
  `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1 BASH_DEFAULT_TIMEOUT_MS=600000 plugins/tce/scripts/work.sh preflight`
  plus a line naming `thoughts/shared/dossiers/2026-11-13-x.md`, written as
  `tce-typo-fix.trace.jsonl` beside two sample result files:
  `evals/run.sh facts sample` prints `fact preflight: ok`,
  `fact dossier: written`, `fact denied: 0` and `facts: ok`. With the trace
  rebuilt from the same command without the two variables, it prints
  `fact preflight: missing` and `facts: CHECK`; with a line
  `Operation not permitted` added, `fact denied: 1` and `facts: CHECK`.
- **record** — ten sample result files in the probed shape (top-level
  `claudeVersion`, `costUsd`; `suite.modelOverride`, `suite.plugins`;
  `cases[0].arms.with[0]` with `score`, `turns`, `costUsd`,
  `durationSeconds`, `error`) and a results document holding only a heading:
  `evals/run.sh record sample` exits 0; the document then has one
  `<!-- run:sample -->` section with five table rows; a second `record`
  leaves exactly one such section.

### Success Criteria:

#### Automated Verification:

- [x] `bash evals/selftest.sh` exits 0 and its last line is
      `selftest: passed`
- [x] `bash evals/selftest.sh | grep -c -e '^ok runner: dry run$' -e '^ok runner: facts$' -e '^ok runner: record$'`
      prints 3
- [x] `evals/run.sh run 'bad label'` exits 64
- [x] `evals/run.sh check` exits 0
- [x] `git diff --stat HEAD -- plugins/` is empty
- [x] `claude plugin validate .` passes
- [x] `claude plugin validate ./plugins/tce`, `./plugins/tmt`,
      `./plugins/tle` and `./plugins/tsf` pass

#### Manual Verification:

- [ ] None in this phase.

### Implementation log

- **Status**: ✅ Complete
- **Commit**: `3b627fa` feat(TP-0049a): add the eval runner's scored run, facts and record
- **Did**: `evals/run.sh` modes `run`, `facts`, `record` (settings, resume, cap, `meta.txt`, trace copy, section markers); `evals/selftest.sh` sections `dry run`, `facts`, `record` and `scored run`.
- **Issues**: first self-test run red: an error text holding a pipe left a run of spaces in its table cell → whitespace and pipes collapse to one space. Within the plan's intent: `fact dossier` needs a file name dated within a day of the run, because `plugins/tce/agents/verifier.md:178` holds a dated example path a plain match would count as written; a fourth self-test section, `scored run`, drives the non-dry path through a stand-in `claude` on PATH (result lines, trace copy, facts, record, resume, a refused call); the cap also counts `.failed.json` results; the label `load` is refused (it is the load mode's folder); `facts` exits 1 on `CHECK` and its block follows a run only when a typo-fix call ran; a failure with harness status 0 exits 1; the total's seconds carry no thousands separator; `load` formats its cost with the shared jq helper.
- **Verification**: ✅ selftest (passed, the 3 runner lines of the criterion plus `scored run`; also /bin/bash 3.2 and `LC_ALL=C`), ✅ bad label exits 64, ✅ check, ✅ no diff under `plugins/`, ✅ validate marketplace + tce, tmt, tle, tsf, ✅ `load plain typo-fix` ($0.04) after the helper change
- **Fix rounds**: 1/3

---

## Phase 4: Results document, documentation and the hand-over

### Overview

The place the numbers go, the documentation of the command, and the two
commands the human runs.

### Changes Required:

#### 1. The results document

**File**: `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md` (new)
**Changes**: A title and three `##` sections with exactly these headings —
`## How these numbers are produced`, `## What they do not cover`, `## Runs` —
then the runs, which `evals/run.sh record` writes below them:

- **How these numbers are produced** — the two suites and what differs
  between them; the five cases, one line each with its model; the settings
  (model, runs, cap, grants, caps of 200 turns and 3,600 s); the no-human
  line, quoted; the command `evals/run.sh run <label>`; that scores are the
  fraction of graders passed.
- **What they do not cover** — one run per case cannot separate a small
  difference from chance; `turns` counts main-session turns only; `costUsd`
  is a list-price estimate, and whether it includes subagent usage is
  unverified; the no-human line was not seen to reach subagents (one
  observation, Claude Code 2.1.323, 2026-11-13); whether a tce run ended on a
  question is not in the table, only in the local traces; `llm` graders are
  judged by haiku.
- **Runs** — "Sections below are written by `evals/run.sh record`; TP-0049b
  and TP-0049c add `after-TP-0049b` and `after-TP-0049c`."

#### 2. `CLAUDE.md`

**File**: `CLAUDE.md`
**Changes**: Two additions.

In `## Layout`, inside the tree's code block, after line 94 (the
`tsf-ci-fast-path.yml` continuation line):

```
evals/                          # tce's eval suite (not shipped): the tce/ and plain/ suites,
                                #   fixtures/, solutions/, run.sh, selftest.sh — "Testing changes"
```

In `## Testing changes`, a new bullet after the "tce's interactive real-run
checks" bullet (after line 1523, before "tsf scripts"):

```markdown
- **tce eval suite:** `evals/` holds five tasks in two suites — `evals/tce/`
  starts each through `/tce:quickfix`, `evals/plain/` gives the same task as
  a plain prompt with no plugin loaded; graders, `case.yaml` and the scaffold
  wrapper are copies that `evals/run.sh check` compares. `bash
  evals/selftest.sh` and `evals/run.sh check` call no model and run anywhere;
  `evals/run.sh load` runs both suites read-only (capped at $5 per suite,
  works inside the nono sandbox). The scored run is **Toby's, outside the
  sandbox** — nono refuses every eval run that grants Bash, and a tce run
  outlives an agent's 10-minute shell call: `evals/run.sh run <label>` (opus,
  one run per case, $90 cap per label; a re-run skips results that exist)
  writes the label's table into
  `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md`. Raw results
  and traces stay in `evals/results/` (ignored). Hand the command over with
  its label; never gate anything on the score.
```

#### 3. The suite's README

**File**: `evals/README.md` (new)
**Changes**: About 40 lines: the directory layout; what a case consists of
and which three files are copies; how to add a case (fixture, solution,
both case directories, graders, `selftest`, `check`); the portable-regex
rule; the five modes of `run.sh` with the lines they print; that
`--keep-temp` leaves sealed directories under `/private/tmp/e-*`.

#### 4. The profile's code map

**File**: `.claude/tce/profile.md`
**Changes**: One row in the "Code map" table, after line 53:

```markdown
| Eval suite for tce (cases, fixtures, runner) | `evals/` |
```

### Success Criteria:

#### Automated Verification:

- [x] "Testing changes" names the command:
      `sed -n '/^## Testing changes/,/^## Releasing/p' CLAUDE.md | grep -cF 'evals/run.sh run'`
      prints at least 1
- [x] "Testing changes" names the results document:
      `sed -n '/^## Testing changes/,/^## Releasing/p' CLAUDE.md | grep -cF 'thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md'`
      prints at least 1
- [x] The layout names the suite: `grep -c '^evals/ ' CLAUDE.md` prints 1
- [x] The results document has its three sections, whatever runs follow them:
      `grep -c -e '^## How these numbers are produced$' -e '^## What they do not cover$' -e '^## Runs$' thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md`
      prints 3
- [x] `bash evals/selftest.sh` exits 0 and its last line is
      `selftest: passed`
- [x] `evals/run.sh check` exits 0
- [x] `evals/run.sh load` exits 0 and prints one `load: plain ok` and one
      `load: tce ok` line
- [x] `git diff --stat <base> -- plugins/` is empty, `<base>` being the
      `**Base commit**` phase 1's implementation log records
- [x] `claude plugin validate .` passes
- [x] `claude plugin validate ./plugins/tce`, `./plugins/tmt`,
      `./plugins/tle` and `./plugins/tsf` pass

#### Manual Verification:

Both items need a terminal **outside the nono sandbox**: nono refuses every
eval run that grants Bash (unreadable `PATH` directories, then the denied
credential folders), and a tce run outlives the 10-minute limit of an
agent's shell call.

- [ ] First run, one case:
      `cd /Users/toby/code/work/toby-plugins && evals/run.sh run baseline typo-fix`
      — pass: two `result:` lines and a facts block ending in `facts: ok`.
      `facts: CHECK`, or a harness refusal, is a fail: reply with the printed
      block.
- [ ] The baseline:
      `cd /Users/toby/code/work/toby-plugins && evals/run.sh run baseline`
      — pass: exit 0, eight more `result:` lines, none with a non-null
      `error`, and `recorded: thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md`;
      the document then has a `## baseline` section with five rows and no
      empty cell. Exit 2 means the $90 cap stopped it: reply with the last
      lines. Then commit the document:
      `cd /Users/toby/code/work/toby-plugins && git add thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md && git commit -m "docs(TP-0049a): record the tce eval baseline"`

### Implementation log

- **Status**: ✅ Complete
- **Commit**: `33bc562` docs(TP-0049a): add the eval results document and document the suite
- **Did**: `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md` (three sections, no run yet), `evals/README.md`, `CLAUDE.md` (Layout line, "Testing changes" bullet), one code-map row in `.claude/tce/profile.md`.
- **Issues**: none. The two scored runs are handed over as the phase's Manual items (outside the nono sandbox); the results document holds no `baseline` section until the second one ran.
- **Verification**: ✅ the 4 document greps (1, 1, 1, 3), ✅ selftest (passed, 14 `ok` lines), ✅ check (5 cases, 19 graders), ✅ load (plain $0.34, tce 1.8.0 $0.50), ✅ no diff under `plugins/` since `08be164`, ✅ validate marketplace + tce, tmt, tle, tsf
- **Fix rounds**: 0/3

---

## Testing Strategy

### Unit Tests:

- `evals/selftest.sh`, no model calls: every scaffold builds; each task's
  check fails before the reference solution and passes after; every `regex`
  grader fails on the unsolved project (at least one per case) and passes on
  the solved one; the dry run's command lines, resume and cap arithmetic; the
  results section's shape and idempotence.
- `evals/run.sh check`: the two suites' copies agree.

### Integration Tests:

- `evals/run.sh load`: all ten cases load in the real harness, every scaffold
  succeeds there, the tce suite loads `plugins/tce`, the plain suite loads no
  plugin. Read-only, inside the sandbox.

### Manual Testing Steps:

1. Outside the sandbox: `evals/run.sh run baseline typo-fix`; read the facts
   block.
2. Outside the sandbox: `evals/run.sh run baseline`; read the `result:` lines
   and the results document.
3. Commit the results document with the command above.

## Performance Considerations

The scored run makes ten harness calls in sequence, each bounded by 3,600
seconds; no completed quickfix run has a measured length, so the total is
unknown until the first command — expect hours, not minutes. Each call is one
`claude -p` child on the account's own rate limit. The cap is checked before
each call, so the overrun is at most one run.

## Migration Notes

None for consumers: nothing ships. TP-0049b and TP-0049c run
`evals/run.sh run after-TP-0049b` and `evals/run.sh run after-TP-0049c` with
unchanged settings; the scaffold reads tce's version from `plugin.json`, so
the fixture's profile marker follows a later version bump.

## References

- Original ticket: `TP-0049a`
  (`thoughts/shared/tickets/TP-0049a-tce-eval-baseline.md`); epic
  `thoughts/shared/tickets/TP-0049-tce-leaner-workflow.md`
- Intent: `thoughts/shared/intents/2026-11-13-TP-0049a-tce-eval-baseline.md`
- Related research:
  `thoughts/shared/research/2026-11-13-TP-0049a-tce-eval-baseline.md`
- Harness documentation: https://code.claude.com/docs/en/plugin-evals
- The preflight the runner's exports satisfy:
  `plugins/tce/scripts/work.sh:47, 101-132`
- Fixture shape used so far:
  `thoughts/shared/plans/2026-10-27-TP-0045e-defects-from-stage-2-run.md:105-121`

## Verification

Baseline: `08be1649b43ae8e18d6a6b00d0e90df1af77bab2` (recorded) · suites: ✅ `claude plugin validate .`, ✅ validate tce, ✅ validate tmt, ✅ validate tle, ✅ validate tsf, ✅ `bash evals/selftest.sh`, ✅ `evals/run.sh check`, ✅ `evals/run.sh load`

Run on 2026-11-14 with Claude Code 2.1.325, inside the nono sandbox, at
`f5c95f7`. Gate (plan-compliance-checker, criteria and diff only): 19 met,
0 not met, 23 cannot verify from diff, 2 manual. Of the 23, 21 were settled
by running them; 2 and the 2 manual items are for you. Command output is
kept locally under `.git/tce/verify-TP-0049a/`.

Intent criteria:

- 1. At least 4 cases, each with a task prompt, a fixture and two or more graders, one deterministic — met — ran `evals/run.sh check`: `check: ok (5 cases, 19 graders per suite)`; a file count per case gave 3 to 5 graders with 2 to 5 of `type: regex`, a `prompt.md` and a fixture directory each (`evals/run.sh:245`)
- 2. Every case yields a tce score and a plain-prompt score from the same graders — met — ran `evals/run.sh load plain` and `load tce`: both result files hold a score for each of the five cases under identical grader names (`evals/results/load/plain.json`, `tce.json`); `diff -r evals/tce evals/plain` differs in the `prompt.md` files only. These are the read-only load run's scores, not the baseline's.
- 3. One case run end to end by the agent, or, if the sandbox prevents a run, the exact command handed over with the reason — met, by its second clause — ran the plain `typo-fix` command of the scored run (sonnet, $1 cap, `--allow-tools Bash Write Edit`): refused with 0 turns and $0, "a PATH directory could not be examined for keychain credential helpers (EPERM) … a Bash-granting evaluation cannot run in this environment"; repeated with only the readable `PATH` folders: refused again, "a credentials file in this environment … could not be followed (EPERM)". `nono why` names `~/.config/zsh/.iterm2` and `~/go/bin` (`path_not_granted`) and `~/.aws`, `~/.config/gcloud`, `~/.kube` (`filesystem_deny`). The command and the reason are handed over at this plan's lines 978-985 and below.
- 4. The baseline run of the whole suite is recorded — for you to check — the results document has its three sections and no `run:baseline` section yet (`grep -c 'run:baseline'` prints 0); it is written by the second command below.
- 5. Every case finishes inside the per-run limits, and its turn and time caps are set explicitly — for you to check — the caps are set: all ten `prompt.md` files carry `max_turns: 200` and `timeout_seconds: 3600` (`evals/tce/typo-fix/prompt.md:4-5`, `evals/plain/typo-fix/prompt.md:3-4`). Finishing inside them shows only in the scored run: no `result:` line with a non-null `error`.
- 6. No fixture contains code from a private project — met — `evals/fixtures/typo-fix/greet.sh:1-5`, `evals/fixtures/fenced-headings/progress.sh:1-10`, `evals/fixtures/reachable-baseline/baseline.sh:1-28` and `_setup.sh:10-31` are toy sources written for the suite; the one copied file is tce's own template (`evals/fixtures/scaffold.sh:23`)
- 7. Nothing under `plugins/tce/commands`, `agents`, `references` or `scripts` changed — met — ran `git diff --stat 08be164 -- plugins/tce/commands plugins/tce/agents plugins/tce/references plugins/tce/scripts`: empty
- 8. `claude plugin validate ./plugins/tce` and `claude plugin validate .` pass — met — ran both: exit 0, "✔ Validation passed"
- 9. `CLAUDE.md`'s "Testing changes" names the command and where results are recorded — met — `CLAUDE.md:1534` (`evals/run.sh run <label>`) and `CLAUDE.md:1537` (the results document), inside the section at `CLAUDE.md:1502-1553`

Phase 1:

- 10. `bash evals/selftest.sh` exits 0, last line `selftest: passed` — met — ran it: exit 0, 14 `ok` lines, last line `selftest: passed`
- 11. selftest prints 5 `scaffold and tests` lines — met — `grep -c` on that run's output: 5
- 12. Five fixture directories with `README.md`, `.gitignore`, `test.sh` — met — ran the `ls … | wc -l` for each of the three names: 5, 5, 5
- 13. `git check-ignore -q evals/results/x.json` exits 0 — met — ran it: exit 0 (`.gitignore:11`)
- 14. `git diff --stat HEAD -- plugins/` is empty — met — ran it: empty
- 15. `claude plugin validate .` passes — met — ran it: exit 0
- 16. validate tce, tmt, tle and tsf pass — met — ran the four: exit 0 each

Phase 2:

- 17. `evals/run.sh check` exits 0 and prints `check: ok (5 cases, 19 graders per suite)` — met — ran it: exit 0, exactly that line
- 18. selftest exits 0, last line `selftest: passed` — met — as 10
- 19. selftest prints 5 `regex graders` lines — met — `grep -c` on the run's output: 5
- 20. `evals/run.sh load plain` exits 0 with `load: plain ok (5 cases, no plugin` — met — ran it: exit 0, `load: plain ok (5 cases, no plugin, $0.25)`
- 21. `evals/run.sh load tce` exits 0 with `load: tce ok (5 cases, plugin tce 1.8.0` — met — ran it in one call: exit 0, `load: tce ok (5 cases, plugin tce 1.8.0, $0.53)`
- 22. `evals/run.sh nosuchmode` exits 64 — met — ran it: exit 64, usage printed (`evals/run.sh:114`)
- 23. `git diff --stat HEAD -- plugins/` is empty — met — as 14
- 24. `claude plugin validate .` passes — met — as 15
- 25. validate tce, tmt, tle and tsf pass — met — as 16

Phase 3:

- 26. selftest exits 0, last line `selftest: passed` — met — as 10
- 27. selftest prints the three `ok runner:` lines (dry run, facts, record) — met — `grep -c` on the run's output: 3
- 28. `evals/run.sh run 'bad label'` exits 64 — met — ran it: exit 64, usage printed
- 29. `evals/run.sh check` exits 0 — met — as 17
- 30. `git diff --stat HEAD -- plugins/` is empty — met — as 14
- 31. `claude plugin validate .` passes — met — as 15
- 32. validate tce, tmt, tle and tsf pass — met — as 16

Phase 4:

- 33. "Testing changes" names the command (count at least 1) — met — ran the `sed … | grep -cF`: 1 (`CLAUDE.md:1534`)
- 34. "Testing changes" names the results document (count at least 1) — met — ran it: 1 (`CLAUDE.md:1537`)
- 35. `grep -c '^evals/ ' CLAUDE.md` prints 1 — met — ran it: 1 (`CLAUDE.md:95`)
- 36. The results document has its three sections (count 3) — met — ran the `grep -c`: 3 (`thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md:7`, `:45`, `:62`)
- 37. selftest exits 0, last line `selftest: passed` — met — as 10
- 38. `evals/run.sh check` exits 0 — met — as 17
- 39. `evals/run.sh load` exits 0 with one `load: plain ok` and one `load: tce ok` line — met — ran it: exit 0, `load: plain ok (5 cases, no plugin, $0.23)` and `load: tce ok (5 cases, plugin tce 1.8.0, $0.59)`
- 40. `git diff --stat <base> -- plugins/` is empty — met — ran it against `08be164`, the `**Base commit**` at this plan's line 456: empty
- 41. `claude plugin validate .` passes — met — as 15
- 42. validate tce, tmt, tle and tsf pass — met — as 16
- 43. First run, one case: `evals/run.sh run baseline typo-fix` (MANUAL) — for you to check — the sandbox refuses the run (see 3). What the shell could show: `TCE_EVAL_DRY=1 evals/run.sh run baseline typo-fix` prints the two harness calls (plain, then tce; `--model opus --runs 1 --max-cost-usd 90.00 … --allow-tools Bash Write Edit`), and the self-test's `ok runner: scored run` drives the non-dry path through a stand-in `claude`.
- 44. The baseline: `evals/run.sh run baseline`, then commit the document (MANUAL) — for you to check — the dry run prints ten harness calls; nothing under `evals/results/baseline/` exists yet.

For you to check:
- 43. Run the first case in a terminal outside the nono sandbox — run
  `cd /Users/toby/code/work/toby-plugins && evals/run.sh run baseline typo-fix`;
  pass looks like two `result:` lines and a facts block ending in
  `facts: ok`. `facts: CHECK` or a harness refusal is a fail: reply with the
  printed block. It needs you because nono refuses every eval run that grants
  the shell (the two refusals under 3, on unreadable `PATH` folders and on
  the credential folders the profile denies on purpose), the plan decided
  against changing the profile, and a tce run outlives an agent's 10-minute
  shell call.
- 4, 5, 44. Run the baseline, then commit the results document — run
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

## Implementation Closeout

- **Plan-compliance gate**: Suites green (5 validates, selftest, check, load). Gate: 19 met, 0 not met, 23 cannot verify, 2 manual; 21 of the 23 proven by running. Criteria met 40/44.
- **Manual verification**: pending: 43 — the first scored run, `evals/run.sh run baseline typo-fix`, outside the nono sandbox; 4, 5, 44 — the baseline run, `evals/run.sh run baseline`, then the commit of the results document — last check failed: 2026-11-14, `evals/run.sh run baseline typo-fix` ended `facts: CHECK` (tce score=0.20, `fact dossier: missing`, `fact denied: 2`); the baseline run itself finished with ten results, no error, and was recorded and committed (8571787)
- **Merge reference**: direct: main @ 586ba53
- **Ticket**: TP-0049a → Done once the items above are checked
