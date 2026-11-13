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

if [ "$failed" -eq 0 ]; then
  echo "selftest: passed"
else
  echo "selftest: $failed failed"
  exit 1
fi
