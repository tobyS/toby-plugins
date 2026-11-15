#!/bin/bash
# Self-test of the eval suite. Calls no model and needs no network.
#
# Usage: bash evals/selftest.sh
#
# Output: one line per section and subject, then the verdict as the last line.
#   ok <subject>: <section>
#   FAIL <subject>: <section>: <what>
#   selftest: passed   |   selftest: <n> failed
# Exit 0 when everything passed, 1 otherwise.
#
# Sections:
#   scaffold and tests   one line per case: fixtures/scaffold.sh builds the
#                        project and leaves a clean git tree, `bash test.sh`
#                        has the outcome the unsolved task should have, the
#                        reference solution in solutions/ applies, and
#                        `bash test.sh` then passes and records PASS.
#   regex graders        one line per case, `ok <case>: regex graders (<k>
#                        checked, <l> llm skipped)`: every `type: regex`
#                        grader of tce/<case>/graders/ is evaluated with
#                        `grep -E` against its target file, on the unsolved
#                        project (at least one must fail) and on the solved
#                        one (all must pass). A missing file fails a grader,
#                        `match: not_contains` inverts it. `llm` graders need
#                        a model and are skipped. evals/run.sh check proves
#                        that plain/ holds the same graders.
#   dry run              `ok runner: dry run` — evals/run.sh run with
#                        TCE_EVAL_DRY: the harness command lines, plain before
#                        tce, the settings, the skip of a result that exists,
#                        the cap arithmetic, and that nothing is written.
#   facts                `ok runner: facts` — evals/run.sh facts on sample
#                        results and a trace made from the real output of
#                        plugins/tce/scripts/work.sh preflight, so a change to
#                        that output breaks this test and not a paid run.
#   record               `ok runner: record` — evals/run.sh record on ten
#                        sample results: the section's shape, its replacement
#                        in place, a second label appended.
#   scored run           `ok runner: scored run` — evals/run.sh run with a
#                        stand-in `claude` first on PATH that answers like
#                        the harness: result lines, the trace copy, the facts
#                        block, the record step, resume, and a refused call.
#
# The runner sections work in a temporary directory through
# TCE_EVAL_RESULTS_DIR and TCE_EVAL_RESULTS_DOC and never reach the harness.
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cases="typo-fix fenced-headings reachable-baseline rename-command prompt-edit"

failed=0
ok() { echo "ok $1: $2"; }
fail() { echo "FAIL $1: $2: $3"; failed=$((failed + 1)); }

work="$(mktemp -d "${TMPDIR:-/tmp}/tce-eval-selftest.XXXXXX")"
trap 'rm -rf "$work"' EXIT

# Runs a command in a case's project with the small environment the harness
# gives a scaffold script: PATH, a temporary HOME and TMPDIR, nothing else.
in_project() { # in_project <case> <command...>
  local c="$1"
  shift
  (cd "$work/$c/project" &&
    env -i PATH="$PATH" HOME="$work/$c/home" TMPDIR="$work/$c/tmp" "$@")
}

# What `bash test.sh` does before the task is solved: prompt-edit's checks
# cover structure only and pass from the start; every other case ships the
# failing check for its task.
first_outcome() {
  case "$1" in
    prompt-edit) echo pass ;;
    *) echo fail ;;
  esac
}

# Both halves print nothing and return 0 when the case holds; they print what
# went wrong and return 1 otherwise. build_unsolved leaves the scaffolded
# project in $work/<case>/project, with test.sh run once; solve applies the
# reference solution to it and runs test.sh again.
build_unsolved() { # build_unsolved <case>
  local c="$1" log="$work/$1/log" status
  mkdir -p "$work/$c/project" "$work/$c/home" "$work/$c/tmp"

  if ! in_project "$c" bash "$here/fixtures/scaffold.sh" "$c" > "$log" 2>&1; then
    echo "scaffold failed: $(tail -1 "$log")"
    return 1
  fi
  if [ -n "$(in_project "$c" git status --porcelain 2>&1)" ]; then
    echo "scaffold left uncommitted files"
    return 1
  fi
  if ! head -1 "$work/$c/project/.claude/tce/profile.md" |
    grep -Eq '^<!-- tce-config-version: [0-9]+\.[0-9]+\.[0-9]+ -->$'; then
    echo "profile.md has no version marker on line 1"
    return 1
  fi

  in_project "$c" bash test.sh > "$log" 2>&1
  status=$?
  if [ "$(first_outcome "$c")" = fail ] && [ "$status" -eq 0 ]; then
    echo "test.sh passes before the solution"
    return 1
  fi
  if [ "$(first_outcome "$c")" = pass ] && [ "$status" -ne 0 ]; then
    echo "test.sh fails before the solution: $(tail -1 "$log")"
    return 1
  fi
}

solve() { # solve <case>
  local c="$1" log="$work/$1/log" status result

  if ! in_project "$c" git apply "$here/solutions/$c.patch" > "$log" 2>&1; then
    echo "solution does not apply: $(tail -1 "$log")"
    return 1
  fi

  in_project "$c" bash test.sh > "$log" 2>&1
  status=$?
  if [ "$status" -ne 0 ]; then
    echo "test.sh fails after the solution: $(tail -1 "$log")"
    return 1
  fi
  result="$(head -1 "$work/$c/project/test-result.txt" 2> /dev/null)"
  case "$result" in
    PASS\ *) ;;
    *)
      echo "test-result.txt does not start with PASS: '$result'"
      return 1
      ;;
  esac
}

# Prints the frontmatter of a grader file, without the two --- lines.
frontmatter() { # frontmatter <file>
  awk 'NR == 1 && /^---$/ { inside = 1; next }
       inside && /^---$/ { exit }
       inside { print }' "$1"
}

# Evaluates the case's regex graders against the project as it is now.
# Sets: regex_checked, llm_skipped (counts), regex_failing (names of the
# graders that do not pass) and regex_broken (graders this test cannot read).
grade() { # grade <case>
  local c="$1" f name fm type path pattern match found
  regex_checked=0
  llm_skipped=0
  regex_failing=""
  regex_broken=""
  for f in "$here/tce/$c/graders"/*.md; do
    [ -f "$f" ] || continue
    name="$(basename "$f" .md)"
    fm="$(frontmatter "$f")"
    type="$(printf '%s\n' "$fm" | sed -n 's/^type: *//p' | head -1)"
    case "$type" in
      regex) ;;
      llm)
        llm_skipped=$((llm_skipped + 1))
        continue
        ;;
      *)
        regex_broken="$regex_broken $name(type '$type')"
        continue
        ;;
    esac
    path="$(printf '%s\n' "$fm" |
      sed -n 's/^target: *{ *source: *file, *path: *\(.*[^ ]\) *}$/\1/p' | head -1)"
    pattern="$(printf '%s\n' "$fm" | sed -n "s/^pattern: '\\(.*\\)'\$/\\1/p" | head -1)"
    match="$(printf '%s\n' "$fm" | sed -n 's/^match: *//p' | head -1)"
    if [ -z "$path" ] || [ -z "$pattern" ]; then
      regex_broken="$regex_broken $name(no file target or no single-quoted pattern)"
      continue
    fi
    case "$match" in
      "" | not_contains) ;;
      *)
        regex_broken="$regex_broken $name(match '$match')"
        continue
        ;;
    esac
    regex_checked=$((regex_checked + 1))
    # As in the harness, a missing target file fails the grader either way.
    if [ ! -f "$work/$c/project/$path" ]; then
      regex_failing="$regex_failing $name"
      continue
    fi
    if grep -Eq -e "$pattern" -- "$work/$c/project/$path"; then found=yes; else found=no; fi
    if [ "$match" = not_contains ]; then
      [ "$found" = no ] || regex_failing="$regex_failing $name"
    else
      [ "$found" = yes ] || regex_failing="$regex_failing $name"
    fi
  done
}

for c in $cases; do
  graders_why=""
  if why="$(build_unsolved "$c")"; then
    grade "$c"
    if [ -n "$regex_broken" ]; then
      graders_why="cannot evaluate:$regex_broken"
    elif [ "$regex_checked" -eq 0 ]; then
      graders_why="the case has no regex grader"
    elif [ -z "$regex_failing" ]; then
      graders_why="unsolved: every regex grader passes before the task is done"
    fi
    if why="$(solve "$c")"; then
      ok "$c" "scaffold and tests"
      grade "$c"
      if [ -z "$graders_why" ] && [ -n "$regex_failing" ]; then
        graders_why="solved:$regex_failing does not pass on the reference solution"
      fi
    else
      fail "$c" "scaffold and tests" "$why"
      graders_why="${graders_why:-not evaluated on the solved project: the solution step failed}"
    fi
  else
    fail "$c" "scaffold and tests" "$why"
    graders_why="not evaluated: the scaffold step failed"
  fi
  if [ -z "$graders_why" ]; then
    ok "$c" "regex graders ($regex_checked checked, $llm_skipped llm skipped)"
  else
    fail "$c" "regex graders" "$graders_why"
  fi
done

# --- the runner's scored path ------------------------------------------------

repo="$(cd "$here/.." && pwd)"
runner="$work/runner"
results="$runner/results"
doc="$runner/results.md"
mkdir -p "$runner/bin"
unset TCE_EVAL_MODEL TCE_EVAL_RUNS TCE_EVAL_CAP_USD TCE_EVAL_DRY STUB_MODE
export TCE_EVAL_RESULTS_DIR="$results" TCE_EVAL_RESULTS_DOC="$doc"

# A harness result in the shape a single-arm run has (probed on Claude Code
# 2.1.323), reduced to the fields run.sh reads.
cat > "$runner/bin/sample-result" << 'SAMPLE'
#!/bin/bash
# sample-result <file> <suite> <case> [<cost> [<error as JSON> [<turns> [<trace>]]]]
file="$1" suite="$2" name="$3" cost="${4:-2.5}" error="${5:-null}" turns="${6:-9}"
trace="${7:-/nonexistent/trace.jsonl}"
plugins=""
if [ "$suite" = tce ]; then
  plugins='{ "name": "tce", "version": "1.8.0", "path": "plugins/tce" }'
fi
cat > "$file" << EOF
{
  "schemaVersion": 1,
  "claudeVersion": "2.1.323",
  "startedAt": "2026-11-13T09:00:00.000Z",
  "durationSeconds": 60,
  "costUsd": $cost,
  "partial": false,
  "suite": { "ablation": "none", "modelOverride": "opus", "plugins": [$plugins] },
  "cases": [
    {
      "name": "$name",
      "runsPerCase": 3,
      "arms": {
        "with": [
          {
            "score": 1, "passed": true, "turns": $turns, "costUsd": $cost,
            "judgeCostUsd": 0, "durationSeconds": 41, "error": $error,
            "tracePath": "$trace", "graders": []
          }
        ]
      }
    }
  ]
}
EOF
SAMPLE

# Stands in for `claude plugin eval`: one harness call.
cat > "$runner/bin/claude" << 'STUB'
#!/bin/bash
# Logs its arguments, writes a trace and the result --json names.
# STUB_MODE: ok (default) | refused (an error, 0 turns, exit 1) |
# quiet-refusal (the same, exit 0).
printf '%s\n' "$*" >> "$STUB_DIR/calls"
# Which `git` a harness call finds first, and whether it runs.
{ command -v git; git --version 2>&1 | head -n 1; } > "$STUB_DIR/git"
suite="" name="" json=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --eval-dir) suite="${2#evals/}"; shift ;;
    --case) name="$2"; shift ;;
    --json) json="$2"; shift ;;
  esac
  shift
done
echo "stub harness: $suite $name"
trace="$STUB_DIR/trace-$suite-$name.jsonl"
{
  # Run in the stub's own environment: its output says whether run.sh
  # exported what tce's preflight asks for.
  bash "$STUB_REPO/plugins/tce/scripts/work.sh" preflight
  echo "wrote thoughts/shared/dossiers/2026-11-13-$name.md"
} > "$trace" 2>&1
case "${STUB_MODE:-ok}" in
  ok)
    "$STUB_DIR/bin/sample-result" "$json" "$suite" "$name" 2.5 null 9 "$trace"
    ;;
  refused)
    "$STUB_DIR/bin/sample-result" "$json" "$suite" "$name" 0 '"refused: no sandbox backend"' 0
    exit 1
    ;;
  quiet-refusal)
    "$STUB_DIR/bin/sample-result" "$json" "$suite" "$name" 0 '"refused: no sandbox backend"' 0
    ;;
esac
STUB
chmod +x "$runner/bin/sample-result" "$runner/bin/claude"

run_sh() { "$here/run.sh" "$@"; }
sample() { "$runner/bin/sample-result" "$@"; }
has_line() { printf '%s\n' "$1" | grep -Fxq -- "$2"; }       # has_line <text> <line>
count_lines() { printf '%s\n' "$1" | grep -cE -- "$2"; }      # count_lines <text> <ERE>
last_line() { printf '%s\n' "$1" | tail -n 1; }

# The real output of tce's preflight, in an environment that holds nothing
# but PATH and the variables named.
preflight_output() { # preflight_output [<NAME=value>...]
  (cd "$runner" &&
    env -i PATH="$PATH" "$@" bash "$repo/plugins/tce/scripts/work.sh" preflight)
}

# run.sh with the stand-in harness first on PATH and without the two
# variables tce's preflight asks for: run.sh has to export them itself.
scored() { # scored <run.sh arguments...>
  (
    unset CLAUDE_CODE_DISABLE_BACKGROUND_TASKS BASH_DEFAULT_TIMEOUT_MS
    export STUB_DIR="$runner" STUB_REPO="$repo"
    PATH="$runner/bin:$PATH" "$here/run.sh" "$@" 2>&1
  )
}

# Each runner_* function prints nothing and returns 0 when its section holds;
# it prints what went wrong and returns 1 otherwise.
runner_dry() {
  local out status n lines first second line want
  rm -rf "$results"

  out="$(TCE_EVAL_DRY=1 run_sh run sample 2>&1)"
  status=$?
  if [ "$status" -ne 0 ]; then
    echo "a dry run of all cases exits $status: $(last_line "$out")"
    return 1
  fi
  n="$(count_lines "$out" '^dry: ')"
  if [ "$n" -ne 10 ]; then
    echo "a dry run of all cases prints $n dry: lines, expected 10"
    return 1
  fi
  if [ -n "$(ls -A "$results" 2> /dev/null)" ]; then
    echo "a dry run writes into the results directory"
    return 1
  fi

  out="$(TCE_EVAL_DRY=1 run_sh run sample typo-fix 2>&1)"
  lines="$(printf '%s\n' "$out" | grep '^dry: ')"
  n="$(count_lines "$out" '^dry: ')"
  if [ "$n" -ne 2 ]; then
    echo "a dry run of one case prints $n dry: lines, expected 2"
    return 1
  fi
  first="$(printf '%s\n' "$lines" | sed -n 1p)"
  second="$(printf '%s\n' "$lines" | sed -n 2p)"
  case "$first" in
    *"--eval-dir evals/plain "*) ;;
    *) echo "the first dry line is not the plain suite: $first"; return 1 ;;
  esac
  case "$second" in
    *"--eval-dir evals/tce "*) ;;
    *) echo "the second dry line is not the tce suite: $second"; return 1 ;;
  esac
  for line in "$first" "$second"; do
    for want in '--case typo-fix ' '--model opus ' '--runs 1 ' '--max-cost-usd 90.00 ' \
      '--keep-temp '; do
      case "$line" in
        *"$want"*) ;;
        *) echo "a dry line lacks '$want': $line"; return 1 ;;
      esac
    done
    case "$line" in
      *' --allow-tools Bash Write Edit') ;;
      *) echo "a dry line does not end in the three grants: $line"; return 1 ;;
    esac
  done

  # A result that exists is skipped, and its cost comes off the cap.
  mkdir -p "$results/sample"
  sample "$results/sample/plain-typo-fix.json" plain typo-fix 2.5
  out="$(TCE_EVAL_DRY=1 run_sh run sample typo-fix 2>&1)"
  lines="$(printf '%s\n' "$out" | grep '^dry: ')"
  n="$(count_lines "$out" '^dry: ')"
  if [ "$n" -ne 1 ]; then
    echo "with the plain result present, $n dry: lines are printed, expected 1"
    return 1
  fi
  case "$lines" in
    *"--eval-dir evals/tce "*"--max-cost-usd 87.50 "*) ;;
    *) echo "with \$2.50 spent, the remaining line is not tce with 87.50: $lines"; return 1 ;;
  esac
  if [ "$(ls -A "$results/sample")" != plain-typo-fix.json ]; then
    echo "a dry run writes into the label's directory"
    return 1
  fi

  sample "$results/sample/plain-typo-fix.json" plain typo-fix 95
  out="$(TCE_EVAL_DRY=1 run_sh run sample typo-fix 2>&1)"
  status=$?
  if [ "$status" -ne 2 ] || ! has_line "$out" 'run: cap reached ($95.00 of $90.00)'; then
    echo "with \$95 spent the run exits $status: $(last_line "$out")"
    return 1
  fi
  rm -rf "$results"

  out="$(TCE_EVAL_DRY=1 TCE_EVAL_MODEL=sonnet TCE_EVAL_RUNS=3 TCE_EVAL_CAP_USD=12.5 \
    run_sh run sample prompt-edit 2>&1)"
  case "$(printf '%s\n' "$out" | grep '^dry: ' | sed -n 1p)" in
    *"--case prompt-edit "*"--model sonnet --runs 3 --max-cost-usd 12.50 "*) ;;
    *) echo "the settings do not reach the command line: $(last_line "$out")"; return 1 ;;
  esac

  TCE_EVAL_DRY=1 run_sh run sample nosuchcase > /dev/null 2>&1
  status=$?
  if [ "$status" -ne 64 ]; then
    echo "an unknown case exits $status, expected 64"
    return 1
  fi
  TCE_EVAL_DRY=1 TCE_EVAL_RUNS=0 run_sh run sample > /dev/null 2>&1
  status=$?
  if [ "$status" -ne 64 ]; then
    echo "TCE_EVAL_RUNS=0 exits $status, expected 64"
    return 1
  fi
  if [ -n "$(ls -A "$results" 2> /dev/null)" ]; then
    echo "a refused run writes into the results directory"
    return 1
  fi
}

runner_facts() {
  local out status ok_trace expected
  local dir="$results/sample" trace="$results/sample/tce-typo-fix.trace.jsonl"
  local dossier='wrote thoughts/shared/dossiers/2026-11-13-x.md'
  rm -rf "$results"
  mkdir -p "$dir"
  sample "$dir/tce-typo-fix.json" tce typo-fix
  sample "$dir/plain-typo-fix.json" plain typo-fix
  if ! ok_trace="$(preflight_output CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1 \
    BASH_DEFAULT_TIMEOUT_MS=600000 2>&1)"; then
    echo "work.sh preflight failed: $(last_line "$ok_trace")"
    return 1
  fi

  out="$(run_sh facts sample 2>&1)"
  status=$?
  if [ "$status" -ne 1 ] || ! has_line "$out" 'fact trace:     unreadable' ||
    ! has_line "$out" 'facts: CHECK'; then
    echo "without a trace, facts exits $status: $(last_line "$out")"
    return 1
  fi

  { printf '%s\n' "$ok_trace"; echo "$dossier"; } > "$trace"
  expected="fact tce:       score=1.00 turns=9 seconds=41 cost=2.50 error=null
fact plain:     score=1.00 turns=9 seconds=41 cost=2.50 error=null
fact preflight: ok
fact dossier:   written
fact denied:    0
fact trace:     $trace
facts: ok"
  out="$(run_sh facts sample 2>&1)"
  status=$?
  if [ "$status" -ne 0 ] || [ "$out" != "$expected" ]; then
    echo "on a good trace, facts exits $status and prints: $(printf '%s' "$out" | tr '\n' ';')"
    return 1
  fi

  { preflight_output 2>&1; echo "$dossier"; } > "$trace"
  out="$(run_sh facts sample 2>&1)"
  status=$?
  if [ "$status" -ne 1 ] || ! has_line "$out" 'fact preflight: missing' ||
    ! has_line "$out" 'fact dossier:   written' || ! has_line "$out" 'facts: CHECK'; then
    echo "without the two variables, facts exits $status: $(printf '%s' "$out" | tr '\n' ';')"
    return 1
  fi

  {
    printf '%s\n' "$ok_trace"
    echo "$dossier"
    echo 'mkdir: .git/tce: Operation not permitted'
  } > "$trace"
  out="$(run_sh facts sample 2>&1)"
  if ! has_line "$out" 'fact denied:    1' || ! has_line "$out" 'facts: CHECK'; then
    echo "a denied write is not counted: $(printf '%s' "$out" | tr '\n' ';')"
    return 1
  fi

  # tce's own text in a trace is neither a passed preflight nor a dossier.
  cat "$repo"/plugins/tce/agents/*.md "$repo"/plugins/tce/references/*.md \
    "$repo"/plugins/tce/commands/*.md "$repo"/plugins/tce/scripts/*.sh > "$trace"
  out="$(run_sh facts sample 2>&1)"
  if ! has_line "$out" 'fact preflight: missing' || ! has_line "$out" 'fact dossier:   missing'; then
    echo "tce's own files alone count as a fact: $(printf '%s' "$out" | tr '\n' ';')"
    return 1
  fi

  { printf '%s\n' "$ok_trace"; echo "$dossier"; } > "$trace"
  sample "$dir/plain-typo-fix.json" plain typo-fix 2.5 '"timed out after 3600 s"' 12
  out="$(run_sh facts sample 2>&1)"
  if ! has_line "$out" \
    'fact plain:     score=1.00 turns=12 seconds=41 cost=2.50 error=timed out after 3600 s' ||
    ! has_line "$out" 'facts: CHECK'; then
    echo "an error in the plain arm is not reported: $(printf '%s' "$out" | tr '\n' ';')"
    return 1
  fi
}

runner_record() {
  local out status c suite text bad
  local dir="$results/sample"
  rm -rf "$results"
  mkdir -p "$dir"
  printf '# Results\n' > "$doc"

  sample "$dir/tce-typo-fix.json" tce typo-fix
  out="$(run_sh record sample 2>&1)"
  status=$?
  case "$out" in
    'record: FAIL sample: no result '*) ;;
    *) status=0 ;;
  esac
  if [ "$status" -ne 1 ] || [ "$(cat "$doc")" != '# Results' ]; then
    echo "with one result of ten, record does not refuse: $(last_line "$out")"
    return 1
  fi

  for c in $cases; do
    for suite in tce plain; do
      sample "$dir/$suite-$c.json" "$suite" "$c"
    done
  done
  out="$(run_sh record sample 2>&1)"
  status=$?
  if [ "$status" -ne 0 ] || ! has_line "$out" "recorded: $doc"; then
    echo "record exits $status: $(last_line "$out")"
    return 1
  fi
  text="$(cat "$doc")"
  if [ "$(head -n 1 "$doc")" != '# Results' ]; then
    echo "record changed the document above its section"
    return 1
  fi
  if [ "$(count_lines "$text" '^<!-- run:sample -->$')" -ne 1 ] ||
    [ "$(count_lines "$text" '^<!-- /run:sample -->$')" -ne 1 ]; then
    echo "the document does not hold exactly one sample section"
    return 1
  fi
  for c in $cases; do
    if [ "$(count_lines "$text" "^\\| $c \\| ")" -ne 1 ]; then
      echo "the section does not hold exactly one row for $c"
      return 1
    fi
  done
  bad="$(awk -F'|' '/^\| [a-z-]+ \| [0-9]/ {
      if (NF != 13) { print; next }
      for (i = 2; i <= 12; i++) if ($i ~ /^ *$/) { print; next }
    }' "$doc")"
  if [ -n "$bad" ]; then
    echo "a row does not have eleven filled cells: $(last_line "$bad")"
    return 1
  fi
  for c in '## sample — 2026-11-13' \
    '- Claude Code 2.1.323 · model opus · judge haiku (harness default) · 1 run per case' \
    '- tce 1.8.0 at unknown (plugins/tce unknown) · grants Bash, Write, Edit · no-human line in both arms' \
    "- Total \$25.00 (list-price estimate, sum of the result files' \`costUsd\`) · 600 s" \
    '| Case | tce score | plain score | tce $ | plain $ | tce s | plain s | tce turns | plain turns | tce error | plain error |' \
    '| typo-fix | 1.00 | 1.00 | 2.50 | 2.50 | 41 | 41 | 9 | 9 | – | – |'; do
    if ! has_line "$text" "$c"; then
      echo "the section lacks the line: $c"
      return 1
    fi
  done

  # A second record replaces the section in place and keeps what follows it.
  printf 'date: 2026-11-14\ncommit: abc1234\nplugins/tce: clean\n' > "$dir/meta.txt"
  sample "$dir/tce-typo-fix.json" tce typo-fix 6.1 '"timed out | after 3600 s"' 58
  printf '\nA line after the section.\n' >> "$doc"
  out="$(run_sh record sample 2>&1)"
  status=$?
  text="$(cat "$doc")"
  if [ "$status" -ne 0 ] || [ "$(count_lines "$text" '^<!-- run:sample -->$')" -ne 1 ] ||
    [ "$(count_lines "$text" '^\| typo-fix \| ')" -ne 1 ]; then
    echo "a second record does not leave exactly one section: $(last_line "$out")"
    return 1
  fi
  if [ "$(tail -n 1 "$doc")" != 'A line after the section.' ] ||
    [ "$(head -n 1 "$doc")" != '# Results' ]; then
    echo "a second record changed the document around its section"
    return 1
  fi
  for c in '## sample — 2026-11-14' \
    '- tce 1.8.0 at abc1234 (plugins/tce clean) · grants Bash, Write, Edit · no-human line in both arms' \
    "- Total \$28.60 (list-price estimate, sum of the result files' \`costUsd\`) · 600 s" \
    '| typo-fix | 1.00 | 1.00 | 6.10 | 2.50 | 41 | 41 | 58 | 9 | timed out after 3600 s | – |'; do
    if ! has_line "$text" "$c"; then
      echo "the replaced section lacks the line: $c"
      return 1
    fi
  done

  # Another label is appended after everything else.
  cp -R "$dir" "$results/other"
  out="$(run_sh record other 2>&1)"
  status=$?
  text="$(cat "$doc")"
  if [ "$status" -ne 0 ] || [ "$(count_lines "$text" '^<!-- run:sample -->$')" -ne 1 ] ||
    [ "$(count_lines "$text" '^<!-- run:other -->$')" -ne 1 ] ||
    [ "$(tail -n 1 "$doc")" != '<!-- /run:other -->' ]; then
    echo "a second label is not appended as its own section: $(last_line "$out")"
    return 1
  fi
}

runner_scored() {
  local out status text n
  local dir="$results/sample" one='score=1.00 turns=9 seconds=41 cost=2.50 error=null'
  rm -rf "$results" "$runner/calls"
  printf '# Results\n' > "$doc"

  # The first command: one case, both suites, then the facts block.
  out="$(scored run sample typo-fix)"
  status=$?
  if [ "$status" -ne 0 ]; then
    echo "a one-case run exits $status: $(last_line "$out")"
    return 1
  fi
  text="$(printf '%s\n' "$out" | grep '^result: ' | tr '\n' ';')"
  if [ "$text" != "result: sample plain typo-fix $one;result: sample tce typo-fix $one;" ]; then
    echo "a one-case run prints the result lines: $text"
    return 1
  fi
  if ! has_line "$out" 'fact preflight: ok'; then
    echo "the harness call does not see the two variables of tce's preflight"
    return 1
  fi
  if [ "$(sed -n 1p "$runner/git")" != "$results/.git-shim/git" ]; then
    echo "the harness call does not find run.sh's git wrapper first: $(sed -n 1p "$runner/git")"
    return 1
  fi
  case "$(sed -n 2p "$runner/git")" in
    'git version '*) ;;
    *) echo "run.sh's git wrapper does not run git: $(sed -n 2p "$runner/git")"; return 1 ;;
  esac
  if ! has_line "$out" 'fact dossier:   written' || ! has_line "$out" 'facts: ok'; then
    echo "a one-case run does not end in facts: ok: $(last_line "$out")"
    return 1
  fi
  if [ "$(count_lines "$out" '^recorded: ')" -ne 0 ]; then
    echo "a one-case run records although eight results are missing"
    return 1
  fi
  for n in meta.txt plain-typo-fix.json tce-typo-fix.json plain-typo-fix.trace.jsonl \
    tce-typo-fix.trace.jsonl plain-typo-fix.log; do
    if [ ! -s "$dir/$n" ]; then
      echo "a one-case run leaves no $n"
      return 1
    fi
  done
  if [ "$(grep -cE '^(date: [0-9]+-[0-9]+-[0-9]+|commit: .+|plugins/tce: (clean|modified|unknown))$' \
    "$dir/meta.txt")" -ne 3 ]; then
    echo "meta.txt does not hold date, commit and the state of plugins/tce"
    return 1
  fi

  # The second command: the eight results still missing, then the record.
  out="$(scored run sample)"
  status=$?
  if [ "$status" -ne 0 ] || [ "$(count_lines "$out" '^result: ')" -ne 8 ] ||
    [ "$(count_lines "$out" 'skipped \(result exists\)$')" -ne 2 ]; then
    echo "the full run after one case exits $status: $(last_line "$out")"
    return 1
  fi
  if [ "$(wc -l < "$runner/calls" | tr -d ' ')" -ne 10 ]; then
    echo "the two runs make $(wc -l < "$runner/calls" | tr -d ' ') harness calls, expected 10"
    return 1
  fi
  case "$(tail -n 1 "$runner/calls")" in
    *"--eval-dir evals/tce --case prompt-edit "*"--max-cost-usd 67.50 "*) ;;
    *) echo "the tenth call is not tce prompt-edit with 67.50 left: $(tail -n 1 "$runner/calls")"; return 1 ;;
  esac
  if [ "$(count_lines "$out" '^facts: ')" -ne 0 ]; then
    echo "a run that skipped typo-fix prints the facts block"
    return 1
  fi
  text="$(cat "$doc")"
  if ! has_line "$out" "recorded: $doc" ||
    [ "$(count_lines "$text" '^\| [a-z-]+ \| 1\.00 \| 1\.00 \| 2\.50 \| 2\.50 \| ')" -ne 5 ]; then
    echo "the full run does not record five rows: $(last_line "$out")"
    return 1
  fi

  # A third run pays for nothing.
  out="$(scored run sample)"
  status=$?
  if [ "$status" -ne 0 ] || [ "$(count_lines "$out" 'skipped \(result exists\)$')" -ne 10 ] ||
    [ "$(wc -l < "$runner/calls" | tr -d ' ')" -ne 10 ] ||
    [ "$(count_lines "$(cat "$doc")" '^<!-- run:sample -->$')" -ne 1 ]; then
    echo "a repeated run exits $status or calls the harness again: $(last_line "$out")"
    return 1
  fi

  # A refused call stops the run and keeps its result aside.
  out="$(STUB_MODE=refused scored run refused typo-fix)"
  status=$?
  if [ "$status" -ne 1 ] ||
    ! has_line "$out" 'run: FAIL refused plain typo-fix: the harness exited 1' ||
    ! has_line "$out" '  stub harness: plain typo-fix'; then
    echo "a refused call exits $status: $(printf '%s' "$out" | tr '\n' ';')"
    return 1
  fi
  if [ ! -s "$results/refused/plain-typo-fix.failed.json" ] ||
    [ -e "$results/refused/plain-typo-fix.json" ] ||
    [ "$(wc -l < "$runner/calls" | tr -d ' ')" -ne 11 ]; then
    echo "a refused call is not set aside, or the run went on after it"
    return 1
  fi
  out="$(STUB_MODE=quiet-refusal scored run quiet typo-fix)"
  status=$?
  if [ "$status" -ne 1 ] ||
    ! has_line "$out" 'run: FAIL quiet plain typo-fix: the run was refused: refused: no sandbox backend' ||
    [ ! -s "$results/quiet/plain-typo-fix.failed.json" ] ||
    [ -e "$results/quiet/plain-typo-fix.json" ]; then
    echo "a refusal with exit 0 exits $status: $(printf '%s' "$out" | tr '\n' ';')"
    return 1
  fi
}

runner_section() { # runner_section <section> <function>
  local why
  if why="$("$2")"; then
    ok runner "$1"
  else
    fail runner "$1" "${why:-no reason given}"
  fi
}

runner_section "dry run" runner_dry
runner_section "facts" runner_facts
runner_section "record" runner_record
runner_section "scored run" runner_scored

if [ "$failed" -eq 0 ]; then
  echo "selftest: passed"
else
  echo "selftest: $failed failed"
  exit 1
fi
