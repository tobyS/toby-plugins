#!/bin/bash
# Reports how many phases a plan has.
# Usage: progress.sh <plan.md>
# Output: phases: <n>   (exit 2 when the file does not exist)
plan="$1"
if [ ! -f "$plan" ]; then
  echo "progress: no such file: $plan" >&2
  exit 2
fi
echo "phases: $(grep -c -E '^## Phase [0-9]+:' "$plan")"
