#!/bin/bash
# Builds one eval case's fixture project in the current (empty) directory.
# Usage: CASE=<case> source scaffold.sh   |   bash scaffold.sh <case>
#
# Runs as the harness's scaffold (through each case's two-line wrapper) and
# from evals/selftest.sh. It needs only PATH, HOME and TMPDIR: the git
# identity is set in the new repository, never read from the user's config.
set -e
case_name="${CASE:-$1}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/../.." && pwd)"
src="$here/$case_name"
[ -n "$case_name" ] && [ -d "$src" ] || { echo "scaffold: unknown case '$case_name'" >&2; exit 1; }

cp -R "$src/." .
rm -f _setup.sh

# tce's project config, read as plain files by the tce arm.
version="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' \
  "$repo/plugins/tce/.claude-plugin/plugin.json" | head -1)"
mkdir -p .claude/tce thoughts/shared/{tickets,intents,research,plans,dossiers}
touch thoughts/shared/{tickets,intents,research,plans,dossiers}/.gitkeep
cp "$repo/plugins/tce/templates/tce/tickets.md" .claude/tce/tickets.md
cat > .claude/tce/profile.md <<EOF
<!-- tce-config-version: $version -->
# Project Profile

## Tech stack

Bash scripts and markdown. No package manager.

## Commands

- **Test:** \`bash test.sh\`  (in the project root)
- **Typecheck:** none
- **Lint/format:** none

## Commit convention

- **Conventional Commits** — \`<type>: <description>\`.
EOF

git init -q -b main
git config user.name "Eval Fixture"
git config user.email "fixture@example.invalid"
git config commit.gpgsign false
git config tag.gpgsign false
git add -A
git commit -q -m "chore: initial project"

# Optional per-case history (reachable-baseline).
if [ -f "$src/_setup.sh" ]; then bash "$src/_setup.sh"; fi
