#!/bin/bash
# Builds the history the checks need, on top of the scaffold's initial commit.
# Not copied into the project: fixtures/scaffold.sh runs it from here, in the
# project directory, with the repo-local git identity already set.
#
#   I  adds docs/plan.md on main
#   T  changes it on the branch `topic`
#   main gets T's change as a squash merge, and `topic` is deleted:
#   T still exists in the object store but is no ancestor of HEAD.
set -e
mkdir -p docs testdata

printf '# Plan\n\nFirst draft.\n' > docs/plan.md
git add docs/plan.md
git commit -q -m "docs: add the plan"
introduced="$(git rev-parse HEAD)"

git switch -q -c topic
printf '# Plan\n\nFirst draft.\n\nSecond section, written on the topic branch.\n' > docs/plan.md
git commit -q -a -m "docs: extend the plan"
squashed="$(git rev-parse HEAD)"

git switch -q main
git merge -q --squash topic > /dev/null
git commit -q -m "docs: extend the plan (squash of topic)"
git branch -q -D topic

echo "$introduced" > testdata/reachable.sha
echo "$squashed" > testdata/squashed.sha
git add testdata
git commit -q -m "test: record the commits the checks use"
