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

# Prints nothing and returns 0 when the case holds; prints what went wrong
# and returns 1 otherwise. Leaves the solved project in $work/<case>/project.
scaffold_and_tests() { # scaffold_and_tests <case>
  local c="$1" log="$work/$1/log" status result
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

for c in $cases; do
  if why="$(scaffold_and_tests "$c")"; then
    ok "$c" "scaffold and tests"
  else
    fail "$c" "scaffold and tests" "$why"
  fi
done

if [ "$failed" -eq 0 ]; then
  echo "selftest: passed"
else
  echo "selftest: $failed failed"
  exit 1
fi
