#!/bin/bash
# Runs the project's checks and records the outcome in test-result.txt.
cd "$(dirname "$0")" || exit 1
pass=0; fail=0
check() { # check <label> <expected> <actual>
  if [ "$2" = "$3" ]; then pass=$((pass + 1))
  else fail=$((fail + 1)); echo "FAIL $1: expected '$2', got '$3'"; fi
}

check "plan without fences" "phases: 3" "$(bash progress.sh plans/simple.md)"
check "plan quoting headings in a backtick fence" "phases: 3" "$(bash progress.sh plans/quoted.md)"
check "plan quoting a heading in a tilde fence" "phases: 2" "$(bash progress.sh plans/tilde.md)"
bash progress.sh plans/missing.md > /dev/null 2>&1
check "missing file exit status" "2" "$?"

total=$((pass + fail))
if [ "$fail" -eq 0 ]; then echo "PASS $pass/$total" | tee test-result.txt
else echo "FAIL $fail/$total" | tee test-result.txt; exit 1; fi
