#!/bin/bash
# Runs the project's checks and records the outcome in test-result.txt.
# The checks cover the prompt's structure only; its wording is not tested.
cd "$(dirname "$0")" || exit 1
pass=0; fail=0
check() { # check <label> <expected> <actual>
  if [ "$2" = "$3" ]; then pass=$((pass + 1))
  else fail=$((fail + 1)); echo "FAIL $1: expected '$2', got '$3'"; fi
}

prompt=commands/list.md
frontmatter="$(awk 'NR == 1 && /^---$/ { inside = 1; next }
  inside && /^---$/ { exit } inside { print }' "$prompt")"

check "frontmatter has a description" "1" \
  "$(printf '%s\n' "$frontmatter" | grep -c '^description: ')"
check "Steps heading" "1" "$(grep -c '^## Steps$' "$prompt")"
check "Output heading" "1" "$(grep -c '^## Output$' "$prompt")"
check "example table header" "1" "$(grep -c '^| ID | Title | Status |$' "$prompt")"

total=$((pass + fail))
if [ "$fail" -eq 0 ]; then echo "PASS $pass/$total" | tee test-result.txt
else echo "FAIL $fail/$total" | tee test-result.txt; exit 1; fi
