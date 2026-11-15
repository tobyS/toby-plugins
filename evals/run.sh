#!/bin/bash
# Runner of tce's eval suite: two single-arm suites of the same five tasks,
# evals/tce/ (started through /tce:quickfix, tce loaded) and evals/plain/
# (the task as a plain prompt, no plugin loaded).
#
# Usage: evals/run.sh check
#        evals/run.sh load [tce|plain [<case>]]
#        evals/run.sh run <label> [<case>...]
#        evals/run.sh facts <label>
#        evals/run.sh record <label>
#
# check — calls no model. Compares the two suites' copies and the rules every
#   case follows: graders/, case.yaml and scaffold.sh are byte-identical in
#   both suites; the tce prompt.md without its `plugins:` line and without
#   the `/tce:quickfix ` prefix equals the plain prompt.md; a case has at
#   least two graders, one of them `type: regex`; `max_turns:` and
#   `timeout_seconds:` are set; every pattern stays in the subset JavaScript
#   and POSIX ERE share. Prints
#     check: ok (<n> cases, <g> graders per suite)
#   or one line per finding and exits 1:
#     check: FAIL <case>: <what>
#
# load — a read-only run of the real harness on sonnet, at most $5 per suite:
#   no Bash, Write or Edit grant, so it also runs inside a sandbox. It proves
#   that the cases load, that every scaffold succeeds, that no case is solved
#   before a run, and that the tce suite loads plugins/tce while the plain
#   suite loads no plugin. Without an argument it runs plain, then tce; with
#   a case name, that one case. Prints exactly one line per suite:
#     load: tce ok (<n> cases, plugin tce <version>, $<cost>)
#     load: plain ok (<n> cases, no plugin, $<cost>)
#     load: FAIL <suite>: <what>
#   and exits 1 when a suite failed. The harness's own output and result are
#   kept in evals/results/load/ (ignored by git).
#
# run — the scored run: grants Bash, Write and Edit, so it needs a terminal
#   outside a sandbox that refuses such runs. <label> names the run
#   (`baseline`, `after-TP-0049b`); it matches ^[a-zA-Z0-9][a-zA-Z0-9._-]*$
#   and is not `load`. Without a case name it runs all five. It runs `check`
#   first, exports the two variables tce's preflight asks for, and then makes
#   one harness call per case and suite, plain before tce, each writing
#   <results>/<label>/<suite>-<case>.json. A result that exists is skipped,
#   so an interrupted or partial run is continued by the same command and no
#   case is paid for twice. Before each call the label's spending so far (the
#   `costUsd` of every result file of the label, failed attempts included) is
#   taken off the cap and the rest is handed to the harness. Prints
#     run: <label> <suite> <case> started (harness output: <log>)
#     run: <label> <suite> <case> skipped (result exists)
#     result: <label> <suite> <case> score=<s> turns=<t> seconds=<d> cost=<c> error=<e>
#     run: FAIL <label> <suite> <case>: <what>   then the log's last lines
#     run: cap reached ($<spent> of $<cap>)       and exits 2
#   score, turns, seconds and cost are means over the case's runs, the error
#   is the first one or `null`. A harness call that exits non-zero, reports a
#   partial run, or was refused (an error and 0 turns) is a failure: its
#   result is kept as <suite>-<case>.failed.json, the run stops and exits
#   with the harness's status (1 when that was 0). When a typo-fix call ran,
#   the `facts` block follows; when all ten results of the label exist,
#   `record` follows. <results>/<label>/ also holds meta.txt (date, commit,
#   state of plugins/tce at the label's first use), each call's log and
#   report, and the first run's trace as <suite>-<case>.trace.jsonl.
#
#   Every harness call gets <results>/.git-shim first on PATH: a two-line
#   wrapper named `git` that runs the real binary by its full path. Without
#   it, `git` cannot be found inside a run on macOS — the harness's shell
#   sandbox denies git's credential helpers after resolving their symlinks,
#   which denies the git binary itself, and /usr/bin/git (an xcrun shim)
#   cannot write its cache there. Running the binary by full path still
#   works. Seen on Claude Code 2.1.325, 2026-11-14, in 9 of 10 runs; open as
#   https://github.com/anthropics/claude-code/issues/108887.
#
#   Settings, from the environment:
#     TCE_EVAL_MODEL        model of both arms (opus)
#     TCE_EVAL_RUNS         runs per case, 1 to 50 (1)
#     TCE_EVAL_CAP_USD      spending cap per label (90)
#     TCE_EVAL_RESULTS_DIR  <results>, relative to the repository root
#                           (evals/results)
#     TCE_EVAL_RESULTS_DOC  the results document `record` writes into
#                           (thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md)
#     TCE_EVAL_DRY          set to anything: print each harness command line,
#                           prefixed `dry: `, and run and write nothing
#
# facts — what the label's typo-fix run shows about the harness, read from
#   its two results and the tce arm's trace. Prints
#     fact tce:       score=<s> turns=<t> seconds=<d> cost=<c> error=<e>
#     fact plain:     score=<s> turns=<t> seconds=<d> cost=<c> error=<e>
#     fact preflight: ok | missing
#     fact dossier:   written | missing
#     fact denied:    <n> | unknown
#     fact trace:     <path> | unreadable
#     facts: ok | CHECK
#   preflight: the trace holds the line tce's work.sh prints only when both
#   of its requirements are met. dossier: the trace names a file under
#   thoughts/shared/dossiers/ dated within a day of the run. denied: trace
#   lines with "Operation not permitted" or "Read-only file system".
#   `facts: ok` needs no error in either arm, `preflight: ok`,
#   `dossier: written` and `denied: 0`; the score is shown, not required.
#   Exits 1 on `facts: CHECK`.
#
# record — writes the label's section into the results document, between
#   the markers `<!-- run:<label> -->` and `<!-- /run:<label> -->`: replaced
#   in place when the markers exist, appended at the end otherwise. Needs the
#   label's ten results and the document. Prints
#     recorded: <document path>
#     record: FAIL <label>: <what>               and exits 1
#
# Exit: 0 ok · 1 a check, a load, the facts or the record failed, or a
#   harness call failed with status 0 or 1 · 2 the cap is reached (or the
#   harness's own status 2: a partial run) · 64 usage · otherwise the
#   harness's status.
set -u

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

cases="typo-fix fenced-headings reachable-baseline rename-command prompt-edit"

usage() {
  {
    echo "usage: evals/run.sh check"
    echo "       evals/run.sh load [tce|plain [<case>]]"
    echo "       evals/run.sh run <label> [<case>...]"
    echo "       evals/run.sh facts <label>"
    echo "       evals/run.sh record <label>"
  } >&2
  exit 64
}

is_case() { # is_case <name>
  local c
  for c in $cases; do
    if [ "$c" = "$1" ]; then return 0; fi
  done
  return 1
}

# `load` is refused: its results directory belongs to the load mode.
is_label() { # is_label <name>
  local re='^[a-zA-Z0-9][a-zA-Z0-9._-]*$'
  [ "$1" != load ] && [[ "$1" =~ $re ]]
}

# Settings of the scored run (see the header).
model="${TCE_EVAL_MODEL:-opus}"
runs="${TCE_EVAL_RUNS:-1}"
cap="${TCE_EVAL_CAP_USD:-90}"
results_dir="${TCE_EVAL_RESULTS_DIR:-evals/results}"
results_doc="${TCE_EVAL_RESULTS_DOC:-thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md}"
dry="${TCE_EVAL_DRY:-}"

# jq helpers every mode shares. Numbers are formatted in jq: printf follows
# the locale's decimal separator. `arm` is the one arm of a single-arm result.
# An error text is put on one line and loses its pipes, so it fits a `key=`
# line and a table cell.
jq_defs='
def fixed2: ((. * 100) | round) as $c
  | "\($c / 100 | floor).\($c % 100 | tostring | if length < 2 then "0" + . else . end)";
def avg: if length == 0 then 0 else add / length end;
def arm: [.cases[0].arms.with[]?];
def first_error: ([arm[] | .error | select(. != null)][0]) as $e
  | if $e == null then null else ($e | tostring | gsub("[\\s|]+"; " ")) end;
def summary: "score=\(arm | map(.score) | avg | fixed2)"
  + " turns=\(arm | map(.turns) | avg | round)"
  + " seconds=\(arm | map(.durationSeconds) | avg | round)"
  + " cost=\(arm | map(.costUsd) | avg | fixed2)"
  + " error=\(first_error // "null")";
'

# --- check -----------------------------------------------------------------

check_failed=0
check_fail() { # check_fail <case> <what>
  echo "check: FAIL $1: $2"
  check_failed=$((check_failed + 1))
}

# Prints the frontmatter of a markdown file, without the two --- lines.
frontmatter() { # frontmatter <file>
  awk 'NR == 1 && /^---$/ { inside = 1; next }
       inside && /^---$/ { exit }
       inside { print }' "$1"
}

check_case() { # check_case <case> — adds the case's grader count to $graders
  local c="$1" t="evals/tce/$1" p="evals/plain/$1" f n suite
  if [ ! -d "$t" ] || [ ! -d "$p" ]; then
    check_fail "$c" "the case directory is missing in evals/tce or evals/plain"
    return
  fi

  if ! diff -r "$t/graders" "$p/graders" > /dev/null 2>&1; then
    check_fail "$c" "graders/ differs between the suites"
  fi
  for f in case.yaml scaffold.sh; do
    if ! cmp -s "$t/$f" "$p/$f"; then
      check_fail "$c" "$f differs between the suites"
    fi
  done

  if [ ! -f "$t/prompt.md" ] || [ ! -f "$p/prompt.md" ]; then
    check_fail "$c" "prompt.md is missing"
  else
    if ! frontmatter "$t/prompt.md" | grep -Fxq 'plugins: [../../../plugins/tce]'; then
      check_fail "$c" "the tce prompt.md does not load ../../../plugins/tce"
    fi
    if ! grep -q '^/tce:quickfix ' "$t/prompt.md"; then
      check_fail "$c" "the tce prompt.md does not start its task with /tce:quickfix"
    fi
    if grep -q -e '^plugins:' -e '/tce:' "$p/prompt.md"; then
      check_fail "$c" "the plain prompt.md names a plugin or a tce command"
    fi
    if ! sed -e '/^plugins: /d' -e 's#^/tce:quickfix ##' "$t/prompt.md" |
      cmp -s - "$p/prompt.md"; then
      check_fail "$c" "prompt.md differs beyond the plugins: line and the /tce:quickfix prefix"
    fi
    for suite in tce plain; do
      for f in max_turns timeout_seconds; do
        if ! frontmatter "evals/$suite/$c/prompt.md" | grep -Eq "^$f: *[0-9]+ *$"; then
          check_fail "$c" "$f is not set in evals/$suite/$c/prompt.md"
        fi
      done
    done
  fi

  n="$(find "$t/graders" -maxdepth 1 -type f -name '*.md' 2> /dev/null | wc -l | tr -d ' ')"
  graders=$((graders + n))
  if [ "$n" -lt 2 ]; then
    check_fail "$c" "fewer than two graders ($n)"
  fi
  if ! grep -q '^type: regex$' "$t"/graders/*.md 2> /dev/null; then
    check_fail "$c" "no grader of type regex"
  fi
  for f in "$t"/graders/*.md; do
    [ -f "$f" ] || continue
    if grep -E '^pattern:' "$f" | grep -Eq '\\[dDwWsSbB]|\(\?'; then
      check_fail "$c" "the pattern of $(basename "$f" .md) leaves the portable subset (\\d, \\w, \\s, \\b or (?)"
    fi
  done
}

run_check() {
  local c n=0
  graders=0
  for c in $cases; do
    check_case "$c"
    n=$((n + 1))
  done
  # A case directory outside the list would run in the harness unchecked.
  for c in evals/tce/*/ evals/plain/*/; do
    [ -d "$c" ] || continue
    case "$(basename "$c")" in
      results) ;;
      *) is_case "$(basename "$c")" || check_fail "$(basename "$c")" "${c%/} is not in run.sh's case list" ;;
    esac
  done
  if [ "$check_failed" -ne 0 ]; then return 1; fi
  echo "check: ok ($n cases, $graders graders per suite)"
}

# --- load ------------------------------------------------------------------

load_suite() { # load_suite <suite> [<case>] — prints the suite's one line
  local suite="$1" only="${2:-}" name out json log expected count status what
  local plugin cost
  name="$suite${only:+-$only}"
  out="evals/results/load/$name"
  json="$out.json"
  log="$out.log"

  for what in claude jq; do
    if ! command -v "$what" > /dev/null 2>&1; then
      echo "load: FAIL $suite: $what is not on PATH"
      return 1
    fi
  done

  mkdir -p evals/results/load
  rm -rf "$out" "$json" "$log"

  if [ -n "$only" ]; then
    expected="$only"
    count="1 case"
    set -- --case "$only"
  else
    expected="$(printf '%s\n' $cases | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')"
    count="$(printf '%s\n' $cases | wc -l | tr -d ' ') cases"
    set --
  fi

  claude plugin eval . --eval-dir "evals/$suite" "$@" \
    --ablation none --scaffold \
    --model sonnet --runs 1 -j 5 --max-cost-usd 5 --threshold 0 \
    --trust-plugin --no-publish \
    --output-dir "$out" --json "$json" > "$log" 2>&1
  status=$?
  if [ "$status" -ne 0 ]; then
    echo "load: FAIL $suite: the harness exited $status (see $log)"
    return 1
  fi
  if [ ! -s "$json" ]; then
    echo "load: FAIL $suite: the harness wrote no result (see $log)"
    return 1
  fi

  what="$(jq -r --arg suite "$suite" --arg expected "$expected" '
    ([.cases[].name] | sort | join(" ")) as $names
    | [.cases[] | .name as $n | .arms.with[] | select(.error != null)
        | "\($n): \(.error)"] as $errors
    | [.cases[] | select((.arms.with | length) == 0) | .name] as $unrun
    | [.cases[] | select(any(.arms.with[]; .score >= 1)) | .name] as $solved
    | if $names != $expected then "the cases are [\($names)], expected [\($expected)]"
      elif .partial == true then "the run is partial (cost cap or credential)"
      elif ($unrun | length) > 0 then "no run for \($unrun | join(", "))"
      elif ($errors | length) > 0 then "run error in \($errors[0])"
      elif ($solved | length) > 0 then "scored 1 before any change: \($solved | join(", "))"
      elif $suite == "tce" and ((.suite.plugins | length) != 1 or .suite.plugins[0].name != "tce")
        then "the suite did not load exactly the plugin tce"
      elif $suite == "plain" and (.suite.plugins | length) != 0
        then "the suite loaded a plugin"
      else "" end
    | gsub("\n"; " ")' "$json" 2> /dev/null)" || what="the result is not in the expected shape (see $json)"
  if [ -n "$what" ]; then
    echo "load: FAIL $suite: $what"
    return 1
  fi

  cost="$(jq -r "$jq_defs"'(.costUsd // 0) | fixed2' "$json")"
  if [ "$suite" = tce ]; then
    plugin="plugin tce $(jq -r '.suite.plugins[0].version' "$json")"
  else
    plugin="no plugin"
  fi
  echo "load: $suite ok ($count, $plugin, \$$cost)"
}

run_load() { # run_load [<suite> [<case>]]
  local failed=0
  if [ "$#" -eq 0 ]; then
    load_suite plain || failed=1
    load_suite tce || failed=1
  else
    load_suite "$@" || failed=1
  fi
  return "$failed"
}

# --- run -------------------------------------------------------------------

need() { # need <mode> <program> — prints the mode's failure line, returns 1
  if ! command -v "$2" > /dev/null 2>&1; then
    echo "$1: FAIL $2 is not on PATH"
    return 1
  fi
}

check_settings() {
  local re_runs='^[0-9]+$' re_cap='^[0-9]+(\.[0-9]+)?$'
  if ! [[ "$runs" =~ $re_runs ]] || [ "$runs" -lt 1 ] || [ "$runs" -gt 50 ]; then
    echo "run: TCE_EVAL_RUNS must be a number from 1 to 50, got '$runs'" >&2
    exit 64
  fi
  if ! [[ "$cap" =~ $re_cap ]]; then
    echo "run: TCE_EVAL_CAP_USD must be an amount such as 90 or 12.50, got '$cap'" >&2
    exit 64
  fi
}

# Prints what the label has cost so far, as a number: the sum of .costUsd
# over the result files in its directory, failed attempts included.
label_spent() { # label_spent <label dir>
  local f n=0
  local -a files
  for f in "$1"/*.json; do
    [ -f "$f" ] || continue
    files[n]="$f"
    n=$((n + 1))
  done
  if [ "$n" -eq 0 ]; then
    echo 0
    return 0
  fi
  jq -s '[.[] | .costUsd // 0] | add' "${files[@]}"
}

# Sets spent_fmt, cap_fmt and remaining_fmt (two decimals) and budget_left
# (yes while at least one cent of the cap remains).
budget() { # budget <label dir>
  local spent line
  spent="$(label_spent "$1")" || return 1
  line="$(jq -rn --arg cap "$cap" --argjson spent "$spent" "$jq_defs"'
    ($cap | tonumber) as $c | ($c - $spent) as $r
    | "\($spent | fixed2) \($c | fixed2)"
      + " \(if $r > 0 then ($r | fixed2) else "0.00" end)"
      + " \(if ($r * 100 | round) > 0 then "yes" else "no" end)"')" || return 1
  read -r spent_fmt cap_fmt remaining_fmt budget_left <<< "$line"
}

write_meta() { # write_meta <label dir> — the label's first use
  local commit state
  commit="$(git rev-parse --short HEAD 2> /dev/null)" || commit=unknown
  if state="$(git status --short -- plugins/tce 2> /dev/null)"; then
    if [ -z "$state" ]; then state=clean; else state=modified; fi
  else
    state=unknown
  fi
  {
    echo "date: $(date +%Y-%m-%d)"
    echo "commit: $commit"
    echo "plugins/tce: $state"
  } > "$1/meta.txt"
}

# Writes the `git` wrapper the harness calls find first on PATH (see the
# header) and sets git_shim_dir to its directory, as an absolute path. The
# real binary is the `git` in git's own exec path: a path the harness's
# sandbox lets a run execute.
git_shim_dir=""
write_git_shim() {
  local real dir
  real="$(git --exec-path 2> /dev/null)/git"
  if [ ! -x "$real" ]; then real="$(command -v git)" || return 1; fi
  case "$results_dir" in
    /*) dir="$results_dir/.git-shim" ;;
    *) dir="$PWD/$results_dir/.git-shim" ;;
  esac
  mkdir -p "$dir" || return 1
  printf '#!/bin/sh\nexec '\''%s'\'' "$@"\n' "${real//\'/\'\\\'\'}" > "$dir/git" || return 1
  chmod +x "$dir/git" || return 1
  git_shim_dir="$dir"
}

# One harness call. Returns 0 after a result (or a dry line), otherwise the
# status the whole run exits with.
run_one() { # run_one <label> <suite> <case> <remaining>
  local label="$1" suite="$2" c="$3" remaining="$4"
  local out="$results_dir/$1" json log status what trace
  local -a cmd
  json="$out/$suite-$c.json"
  log="$out/$suite-$c.log"
  cmd=(claude plugin eval . --eval-dir "evals/$suite" --case "$c"
    --ablation none --scaffold --model "$model" --runs "$runs"
    --max-cost-usd "$remaining" --threshold 0 --trust-plugin --no-publish
    --keep-temp --output-dir "$out/$suite-$c" --json "$json"
    --allow-tools Bash Write Edit)

  if [ -n "$dry" ]; then
    printf 'dry:'
    printf ' %q' "${cmd[@]}"
    printf '\n'
    return 0
  fi

  echo "run: $label $suite $c started (harness output: $log)"
  PATH="$git_shim_dir:$PATH" "${cmd[@]}" > "$log" 2>&1
  status=$?

  if [ "$status" -ne 0 ]; then
    what="the harness exited $status"
  elif [ ! -s "$json" ]; then
    what="the harness wrote no result"
  else
    what="$(jq -r --arg case "$c" "$jq_defs"'
      if (.cases | length) != 1 or .cases[0].name != $case
        then "the result does not hold exactly the case \($case)"
      elif .partial == true then "the run is partial (cost cap or credential)"
      elif (arm | length) == 0 then "the result holds no run"
      elif any(arm[]; .error != null and (.turns // 0) == 0)
        then "the run was refused: \(first_error)"
      else "" end' "$json" 2> /dev/null)" || what="the result is not in the expected shape"
  fi
  if [ -n "$what" ]; then
    if [ -f "$json" ]; then mv -f "$json" "$out/$suite-$c.failed.json"; fi
    echo "run: FAIL $label $suite $c: $what"
    tail -n 15 "$log" | sed 's/^/  /'
    if [ "$status" -eq 0 ]; then status=1; fi
    return "$status"
  fi

  trace="$(jq -r '.cases[0].arms.with[0].tracePath // empty' "$json")"
  if [ -n "$trace" ] && [ -f "$trace" ] && [ -r "$trace" ]; then
    cp "$trace" "$out/$suite-$c.trace.jsonl"
  fi
  echo "result: $label $suite $c $(jq -r "$jq_defs"'summary' "$json")"
}

have_all_results() { # have_all_results <label dir>
  local c suite
  for c in $cases; do
    for suite in tce plain; do
      [ -s "$1/$suite-$c.json" ] || return 1
    done
  done
}

run_scored() { # run_scored <label> [<case>...]
  local label="$1" out="$results_dir/$1" requested c suite
  local ran_typo_fix=0 facts_status=0
  shift
  if [ "$#" -eq 0 ]; then requested=" $cases "; else requested=" $* "; fi

  need run jq || return 1
  run_check || return 1

  # What tce's preflight (plugins/tce/scripts/work.sh) asks of a session.
  export CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1
  export BASH_DEFAULT_TIMEOUT_MS=600000

  if [ -z "$dry" ]; then
    need run claude || return 1
    need run git || return 1
    mkdir -p "$out" || return 1
    if ! write_git_shim; then
      echo "run: FAIL $label: cannot write the git wrapper below $results_dir/.git-shim"
      return 1
    fi
    if [ ! -f "$out/meta.txt" ]; then write_meta "$out"; fi
  fi

  for c in $cases; do
    case "$requested" in *" $c "*) ;; *) continue ;; esac
    for suite in plain tce; do
      if [ -e "$out/$suite-$c.json" ]; then
        echo "run: $label $suite $c skipped (result exists)"
        continue
      fi
      if ! budget "$out"; then
        echo "run: FAIL $label $suite $c: cannot add up the result files in $out"
        return 1
      fi
      if [ "$budget_left" = no ]; then
        echo "run: cap reached (\$$spent_fmt of \$$cap_fmt)"
        return 2
      fi
      run_one "$label" "$suite" "$c" "$remaining_fmt" || return $?
      if [ "$c" = typo-fix ] && [ -z "$dry" ]; then ran_typo_fix=1; fi
    done
  done
  if [ -n "$dry" ]; then return 0; fi

  if [ "$ran_typo_fix" -eq 1 ]; then
    run_facts "$label" || facts_status=1
  fi
  if have_all_results "$out"; then
    run_record "$label" || return 1
  fi
  return "$facts_status"
}

# --- facts -----------------------------------------------------------------

run_facts() { # run_facts <label> — returns 1 on `facts: CHECK`
  local out="$results_dir/$1" suite json line verdict=ok
  local trace preflight=missing dossier=missing denied=unknown days
  need facts jq || return 1

  for suite in tce plain; do
    json="$out/$suite-typo-fix.json"
    if [ -s "$json" ] && line="$(jq -r "$jq_defs"'summary' "$json" 2> /dev/null)"; then
      jq -e "$jq_defs"'first_error == null' "$json" > /dev/null 2>&1 || verdict=CHECK
    else
      line="no result ($json)"
      verdict=CHECK
    fi
    printf 'fact %-10s %s\n' "$suite:" "$line"
  done

  trace="$out/tce-typo-fix.trace.jsonl"
  if [ -f "$trace" ] && [ -r "$trace" ]; then
    # The digits keep work.sh's own source, which holds a variable at that
    # place and enters the trace when a run reads the file, from matching.
    if grep -Eq 'foreground dispatch and a [0-9]+ ms Bash timeout are set' "$trace"; then
      preflight=ok
    fi
    # A dossier is named after the day it was written. tce's own prompts hold
    # example paths with a placeholder or an old date; the run's day, give or
    # take one for the time zone and midnight, keeps those from matching.
    days="$(jq -r '.startedAt | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601
      | [. - 86400, ., . + 86400] | map(strftime("%Y-%m-%d")) | join("|")' \
      "$out/tce-typo-fix.json" 2> /dev/null)" || days=""
    if [ -n "$days" ] &&
      grep -Eq "thoughts/shared/dossiers/($days)-[A-Za-z0-9._-]+\\.md" "$trace"; then
      dossier=written
    fi
    denied="$(grep -cE 'Operation not permitted|Read-only file system' "$trace")"
  else
    trace=unreadable
  fi
  printf 'fact %-10s %s\n' "preflight:" "$preflight"
  printf 'fact %-10s %s\n' "dossier:" "$dossier"
  printf 'fact %-10s %s\n' "denied:" "$denied"
  printf 'fact %-10s %s\n' "trace:" "$trace"

  if [ "$preflight" != ok ] || [ "$dossier" != written ] || [ "$denied" != 0 ]; then
    verdict=CHECK
  fi
  echo "facts: $verdict"
  [ "$verdict" = ok ]
}

# --- record ----------------------------------------------------------------

run_record() { # run_record <label>
  local label="$1" out="$results_dir/$1" c suite missing="" n=0
  local lines versions models runs_n tce_version total seconds first_day
  local day commit=unknown state=unknown per row section tmp start end
  local -a files
  need record jq || return 1

  for c in $cases; do
    for suite in tce plain; do
      if [ -s "$out/$suite-$c.json" ]; then
        files[n]="$out/$suite-$c.json"
        n=$((n + 1))
      else
        missing="$missing $suite-$c"
      fi
    done
  done
  if [ -n "$missing" ]; then
    echo "record: FAIL $label: no result in $out for$missing"
    return 1
  fi
  if [ ! -f "$results_doc" ]; then
    echo "record: FAIL $label: the results document $results_doc does not exist"
    return 1
  fi
  start="<!-- run:$label -->"
  end="<!-- /run:$label -->"
  if grep -Fxq -- "$start" "$results_doc" && ! grep -Fxq -- "$end" "$results_doc"; then
    echo "record: FAIL $label: $results_doc holds '$start' without its closing marker"
    return 1
  fi

  if ! lines="$(jq -rs "$jq_defs"'
      ([.[].claudeVersion // "unknown"] | unique | join(", ")),
      ([.[].suite.modelOverride // "session default"] | unique | join(", ")),
      ([.[] | arm | length] | unique | map(tostring) | join(", ")),
      ([.[] | .suite.plugins[0].version // empty] | unique | join(", ")),
      ([.[].costUsd // 0] | add | fixed2),
      ([.[].durationSeconds // 0] | add | round),
      ([.[].startedAt // empty] | min // "" | .[0:10])' "${files[@]}" 2> /dev/null)"; then
    echo "record: FAIL $label: the results in $out are not in the expected shape"
    return 1
  fi
  {
    read -r versions
    read -r models
    read -r runs_n
    read -r tce_version
    read -r total
    read -r seconds
    read -r first_day
  } <<< "$lines"

  day=""
  if [ -f "$out/meta.txt" ]; then
    day="$(sed -n 's/^date: //p' "$out/meta.txt" | head -1)"
    commit="$(sed -n 's/^commit: //p' "$out/meta.txt" | head -1)"
    state="$(sed -n 's#^plugins/tce: ##p' "$out/meta.txt" | head -1)"
  fi
  if [ -z "$day" ]; then day="${first_day:-undated}"; fi
  if [ "$runs_n" = 1 ]; then per="1 run per case"; else per="$runs_n runs per case"; fi

  section="$out/section.md"
  {
    echo "$start"
    echo "## $label — $day"
    echo
    echo "- Claude Code $versions · model $models · judge haiku (harness default) · $per"
    echo "- tce ${tce_version:-unknown} at ${commit:-unknown} (plugins/tce ${state:-unknown}) · grants Bash, Write, Edit · no-human line in both arms"
    echo "- Total \$$total (list-price estimate, sum of the result files' \`costUsd\`) · $seconds s"
    echo
    echo "| Case | tce score | plain score | tce \$ | plain \$ | tce s | plain s | tce turns | plain turns | tce error | plain error |"
    echo "|---|---|---|---|---|---|---|---|---|---|---|"
    for c in $cases; do
      if ! row="$(jq -rn --arg case "$c" \
        --slurpfile t "$out/tce-$c.json" --slurpfile p "$out/plain-$c.json" "$jq_defs"'
        def cells: [
          (arm | map(.score) | avg | fixed2),
          (arm | map(.costUsd) | avg | fixed2),
          (arm | map(.durationSeconds) | avg | round | tostring),
          (arm | map(.turns) | avg | round | tostring),
          (first_error // "–" | if . == "" then "error" else . end)];
        ($t[0] | cells) as $a | ($p[0] | cells) as $b
        | "| \($case) | \($a[0]) | \($b[0]) | \($a[1]) | \($b[1]) | \($a[2]) | \($b[2])"
          + " | \($a[3]) | \($b[3]) | \($a[4]) | \($b[4]) |"' 2> /dev/null)"; then
        row="| $c | unreadable result | | | | | | | | | |"
      fi
      echo "$row"
    done
    echo "$end"
  } > "$section"
  if grep -q 'unreadable result' "$section"; then
    echo "record: FAIL $label: a result in $out is not in the expected shape (see $section)"
    return 1
  fi

  tmp="$(mktemp "${TMPDIR:-/tmp}/tce-eval-record.XXXXXX")" || return 1
  if grep -Fxq -- "$start" "$results_doc"; then
    awk -v start="$start" -v end="$end" -v section="$section" '
      $0 == start {
        while ((getline line < section) > 0) print line
        skipping = 1
        next
      }
      skipping { if ($0 == end) skipping = 0; next }
      { print }' "$results_doc" > "$tmp"
  else
    {
      cat "$results_doc"
      # End the document's last line, then leave one empty line.
      if [ -s "$results_doc" ]; then
        if [ -n "$(tail -c 1 "$results_doc")" ]; then echo; fi
        if [ -n "$(tail -n 1 "$results_doc")" ]; then echo; fi
      fi
      cat "$section"
    } > "$tmp"
  fi
  if ! cat "$tmp" > "$results_doc"; then
    rm -f "$tmp"
    echo "record: FAIL $label: cannot write $results_doc"
    return 1
  fi
  rm -f "$tmp"
  echo "recorded: $results_doc"
}

# --- modes -----------------------------------------------------------------

mode="${1:-}"
[ "$#" -gt 0 ] && shift

case "$mode" in
  check)
    [ "$#" -eq 0 ] || usage
    run_check || exit 1
    ;;
  load)
    [ "$#" -le 2 ] || usage
    if [ "$#" -ge 1 ]; then
      case "$1" in tce | plain) ;; *) usage ;; esac
    fi
    if [ "$#" -eq 2 ]; then
      is_case "$2" || usage
    fi
    run_load "$@" || exit 1
    ;;
  run)
    [ "$#" -ge 1 ] || usage
    is_label "$1" || usage
    label="$1"
    shift
    for c in "$@"; do
      is_case "$c" || usage
    done
    check_settings
    run_scored "$label" "$@"
    exit $?
    ;;
  facts)
    [ "$#" -eq 1 ] || usage
    is_label "$1" || usage
    run_facts "$1" || exit 1
    ;;
  record)
    [ "$#" -eq 1 ] || usage
    is_label "$1" || usage
    run_record "$1" || exit 1
    ;;
  *)
    usage
    ;;
esac
