#!/bin/bash
# Runner of tce's eval suite: two single-arm suites of the same five tasks,
# evals/tce/ (started through /tce:quickfix, tce loaded) and evals/plain/
# (the task as a plain prompt, no plugin loaded).
#
# Usage: evals/run.sh check
#        evals/run.sh load [tce|plain [<case>]]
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
# Exit: 0 ok · 1 a check or a load failed · 64 usage.
set -u

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

cases="typo-fix fenced-headings reachable-baseline rename-command prompt-edit"

usage() {
  echo "usage: evals/run.sh check | load [tce|plain [<case>]]" >&2
  exit 64
}

is_case() { # is_case <name>
  local c
  for c in $cases; do
    if [ "$c" = "$1" ]; then return 0; fi
  done
  return 1
}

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

  # Formatted in jq: printf follows the locale's decimal separator.
  cost="$(jq -r '((.costUsd // 0) * 100 | round) as $cents
    | "\($cents / 100 | floor).\($cents % 100 | tostring | if length < 2 then "0" + . else . end)"' "$json")"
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
  *)
    usage
    ;;
esac
