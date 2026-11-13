#!/bin/bash
# Runs the project's checks and records the outcome in test-result.txt.
cd "$(dirname "$0")" || exit 1
pass=0; fail=0
check() { # check <label> <expected> <actual>
  if [ "$2" = "$3" ]; then pass=$((pass + 1))
  else fail=$((fail + 1)); echo "FAIL $1: expected '$2', got '$3'"; fi
}
exists() { if [ -e "$1" ]; then echo yes; else echo no; fi; }

old=research_codebase
check "commands/research.md exists" "yes" "$(exists commands/research.md)"
check "commands/$old.md is gone" "no" "$(exists "commands/$old.md")"
check "files that still name $old" "0" \
  "$(grep -rl "$old" commands scripts README.md docs/workflow.md 2> /dev/null | wc -l | tr -d ' ')"
check "docs/migration.md keeps the old template's file name" "1" \
  "$(grep -c "$old\.md" docs/migration.md)"
check "list-commands.sh prints research" "1" \
  "$(bash scripts/list-commands.sh | grep -c -x 'research')"

total=$((pass + fail))
if [ "$fail" -eq 0 ]; then echo "PASS $pass/$total" | tee test-result.txt
else echo "FAIL $fail/$total" | tee test-result.txt; exit 1; fi
