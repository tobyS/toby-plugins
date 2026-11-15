# tce eval suite

Five small tasks, run by `claude plugin eval` once with tce (through
`/tce:quickfix`) and once as a plain prompt with no plugin, and graded on the
files the run leaves behind. Not shipped: it sits outside `plugins/`.
Results: `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md`.

## Layout

```
evals/
├── run.sh                  # check | load | run <label> | facts <label> | record <label>
├── selftest.sh             # no model calls: scaffolds, tests, regex graders, the runner
├── fixtures/scaffold.sh    # builds one case's project in the current directory
├── fixtures/<case>/        # the project's files, once per case
├── solutions/<case>.patch  # reference solution, used by selftest.sh only
├── tce/<case>/             # prompt.md, case.yaml, scaffold.sh, graders/*.md
├── plain/<case>/           # the same, minus the plugin and the command prefix
└── results/                # ignored by git: load/, <label>/
```

## A case

A case is a fixture project plus one directory per suite. `prompt.md` holds
the run settings (`max_turns: 200`, `timeout_seconds: 3600`, the no-human
line) and the task; the tce one adds `plugins: [../../../plugins/tce]` and
starts its body with `/tce:quickfix `. Three things are byte-identical copies
in both suites, and `run.sh check` refuses a scored run when they differ:
`graders/`, `case.yaml` and `scaffold.sh` (a two-line wrapper around
`fixtures/scaffold.sh`). The scaffold adds tce's `.claude/tce/` files and the
`thoughts/shared/` folders to both arms, so both start from the same project.

No grader runs code. Each fixture's `test.sh` writes its outcome to
`test-result.txt`, which a `regex` grader reads; `llm` graders name their
file with `focus:`, `regex` graders with `target:`.

**Portable patterns:** a `regex` pattern stays in the subset JavaScript and
POSIX ERE share — no `\d`, `\w`, `\s`, `\b`, no `(?` — single-quoted on one
line, because `selftest.sh` evaluates it with `grep -E`.

## Adding a case

1. `fixtures/<case>/`: the project with `README.md`, `.gitignore`
   (`test-result.txt`) and a `test.sh` that fails on the unsolved task.
2. `solutions/<case>.patch`: a `git diff` that solves it.
3. `tce/<case>/` and `plain/<case>/`: `prompt.md`, `case.yaml`, `scaffold.sh`
   and at least two graders, one of them `regex`; copy the three shared parts.
4. Add the name to the `cases=` list in `run.sh` and in `selftest.sh`.
5. `bash evals/selftest.sh`, `evals/run.sh check`, then `evals/run.sh load`.

## The runner

| Mode | Does | Prints |
|---|---|---|
| `check` | compares the two suites' copies and the case rules; no model | `check: ok (<n> cases, <g> graders per suite)` or `check: FAIL <case>: <what>` |
| `load [tce\|plain [<case>]]` | read-only harness run on sonnet, at most $5 per suite; works inside the nono sandbox | `load: <suite> ok (…)` or `load: FAIL <suite>: <what>` |
| `run <label> [<case>...]` | the scored run (opus, 1 run per case, $90 cap per label), plain before tce; skips results that exist | `result: <label> <suite> <case> score=… turns=… seconds=… cost=… error=…`, `run: FAIL …`, `run: cap reached (…)` |
| `facts <label>` | what the label's `typo-fix` run shows about the harness | `fact …` lines, then `facts: ok` or `facts: CHECK` |
| `record <label>` | writes the label's section into the results document | `recorded: <document path>` or `record: FAIL <label>: <what>` |

`run` grants Bash, Write and Edit, so it needs a terminal **outside the nono
sandbox**; `facts` follows a `typo-fix` call and `record` follows the tenth
result on their own. Settings (`TCE_EVAL_MODEL`, `TCE_EVAL_RUNS`,
`TCE_EVAL_CAP_USD`, `TCE_EVAL_DRY`, …) and exit codes are in `run.sh`'s
header. `run` passes `--keep-temp`, which leaves each run's read-only, sealed
directory under `/private/tmp/e-*` until it is removed by hand.

`run` puts a `git` wrapper first on `PATH` for every harness call
(`evals/results/.git-shim/git`, written on each run). On macOS the harness's
shell sandbox otherwise leaves a run without a working `git`
([claude-code#108887](https://github.com/anthropics/claude-code/issues/108887),
seen on 2.1.325): a tce run then stops at its first commit, and a task whose
test reads the history cannot pass. A `fact denied:` above 0 after a
`typo-fix` run is the sign that the wrapper did not take.
