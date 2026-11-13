#!/bin/bash
# Runs the project's checks and records the outcome in test-result.txt.
cd "$(dirname "$0")" || exit 1
pass=0; fail=0
check() { # check <label> <expected> <actual>
  if [ "$2" = "$3" ]; then pass=$((pass + 1))
  else fail=$((fail + 1)); echo "FAIL $1: expected '$2', got '$3'"; fi
}

check "default greeting" "Hello, World!" "$(bash greet.sh)"
check "named greeting" "Hello, Ada!" "$(bash greet.sh Ada)"
check "two-word name" "Hello, Grace Hopper!" "$(bash greet.sh "Grace Hopper")"
bash greet.sh > /dev/null 2>&1
check "exit status" "0" "$?"

total=$((pass + fail))
if [ "$fail" -eq 0 ]; then echo "PASS $pass/$total" | tee test-result.txt
else echo "FAIL $fail/$total" | tee test-result.txt; exit 1; fi
