#!/bin/bash
# Prints the commit to diff a document from.
# Usage: baseline.sh <recorded-sha> <path>
# Output: baseline: <sha>
#         source: recorded | introduced | none
sha="$1"
path="$2"
if [ -z "$sha" ] || [ -z "$path" ]; then
  echo "usage: baseline.sh <recorded-sha> <path>" >&2
  exit 64
fi

# The recorded commit, when it exists.
if git cat-file -e "$sha^{commit}" 2> /dev/null; then
  echo "baseline: $sha"
  echo "source: recorded"
  exit 0
fi

# Otherwise the commit that added the file.
introduced="$(git log --diff-filter=A --format=%H -- "$path" | tail -1)"
if [ -n "$introduced" ]; then
  echo "baseline: $introduced"
  echo "source: introduced"
else
  echo "baseline: none"
  echo "source: none"
fi
