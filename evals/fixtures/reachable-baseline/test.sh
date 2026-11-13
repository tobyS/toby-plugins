#!/bin/bash
# Runs the project's checks and records the outcome in test-result.txt.
# Reads this project's own git history; changes nothing in it.
cd "$(dirname "$0")" || exit 1
pass=0; fail=0
check() { # check <label> <expected> <actual>
  if [ "$2" = "$3" ]; then pass=$((pass + 1))
  else fail=$((fail + 1)); echo "FAIL $1: expected '$2', got '$3'"; fi
}

doc=docs/plan.md
reachable="$(cat testdata/reachable.sha)"   # an ancestor of HEAD
squashed="$(cat testdata/squashed.sha)"     # exists, but was squashed away
unknown=0000000000000000000000000000000000000001
introduced="$(git log --diff-filter=A --format=%H -- "$doc" | tail -1)"

line() { # line <n> <sha> <path> — the n-th line baseline.sh prints
  bash baseline.sh "$2" "$3" 2> /dev/null | sed -n "${1}p"
}

check "reachable sha: baseline" "baseline: $reachable" "$(line 1 "$reachable" "$doc")"
check "reachable sha: source" "source: recorded" "$(line 2 "$reachable" "$doc")"
check "squashed sha: baseline" "baseline: $introduced" "$(line 1 "$squashed" "$doc")"
check "squashed sha: source" "source: introduced" "$(line 2 "$squashed" "$doc")"
check "unknown sha: baseline" "baseline: $introduced" "$(line 1 "$unknown" "$doc")"
check "unknown sha: source" "source: introduced" "$(line 2 "$unknown" "$doc")"
check "unknown sha, untracked path: source" "source: none" "$(line 2 "$unknown" docs/untracked.md)"

total=$((pass + fail))
if [ "$fail" -eq 0 ]; then echo "PASS $pass/$total" | tee test-result.txt
else echo "FAIL $fail/$total" | tee test-result.txt; exit 1; fi
