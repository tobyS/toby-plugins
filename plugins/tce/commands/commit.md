---
description: Commit the current session's changes after a short review of what is staged, with a commit message in the project's configured convention. Runs no tests, typecheck or lint.
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/branch.sh:*)
---

# Commit Changes

Commit all changes from the current chat session to Git.

## Project context

This command ships in the **tce** workflow plugin and is stack-agnostic. The
project's commit convention and branch convention live in
`${CLAUDE_PROJECT_DIR}/.claude/tce/profile.md`.

**Read `${CLAUDE_PROJECT_DIR}/.claude/tce/profile.md` before you commit** and
follow its `## Commit convention` and `## Branch convention` sections. If
that file is missing, tell the user to run `/tce:init`, and meanwhile use the
default message format below.

**This command runs no tests, typecheck or lint.** In a tce run the
`implementer` agent runs the checks that inform each phase before it commits,
and the `verifier` agent runs every suite once, after the last phase; outside
a run, whoever commits decides what to run first. A commit of documents and a
commit of code therefore take the same path here: a caller that asks for a
"docs-only commit" names the commit's type, nothing more. If the project's
`CLAUDE.md` asks for checks before a commit, that instruction applies: run
what it names, and commit only when it passes.

## Pre-Commit Checklist

Before committing, verify each item:

### a) Review staged files
Check `git status` and `git diff --staged` to ensure:
- No unintended files (temp files, `.env` changes, debug code)
- All intended changes are staged

### b) TODO items added
If any "add to TODO" or similar was mentioned in the chat, ensure the items are added to `TODO.md`.

### c) Ticket state updated
If a ticket was finished, handle its status per the "Status / completion" section
of `${CLAUDE_PROJECT_DIR}/.claude/tce/tickets.md`: update it via the documented
mechanism if the policy allows tce to transition tickets (for tmt, edit the
`**Status:**` line in the ticket file), otherwise remind the user that the
transition is due.

### d) Branch check (branch-per-ticket projects only)
If the chat is about a ticket or a ticketless intent and the `## Branch
convention` section of `${CLAUDE_PROJECT_DIR}/.claude/tce/profile.md` says
**Branch per ticket**, resolve the ticket's branch name from the recorded
pattern — for a ticketless intent, the pattern with the intent's slug
(filename minus `YYYY-MM-DD-` and `.md`) substituted for `<ticket-id>` and a
`<slug>` element dropped together with one adjoining separator (`-`, `_` or
`/`) — and run
`"${CLAUDE_PLUGIN_ROOT}/scripts/branch.sh" check <branch> <base>`. On
`on-branch`, continue silently. On `on-base`, `elsewhere` or `detached`, warn
before committing — one plain sentence quoting the `detail:` line and stating
that the convention puts this ticket's work (for a ticketless intent: this
intent's work) on `<branch>` — and ask whether to
commit here anyway or stop so the user can switch first; wait for the answer.
This is a reminder, not enforcement: git hooks and forge rulesets are the
project's business. Skip this item when the section is absent, says **Current
branch**, or the commit is about neither a ticket nor a ticketless intent.

## Commit Message Format

Read the **`## Commit convention`** section of
`${CLAUDE_PROJECT_DIR}/.claude/tce/profile.md` and format the message exactly as it
specifies — the convention there governs the subject shape and where the ticket ID
goes. If the chat is about a ticket, include its canonical ticket ID (as defined in
`.claude/tce/tickets.md`, e.g. `MYAPP-0042`, `GH-123`) in the place the convention
prescribes; omit it when the commit isn't about a ticket. Regardless of convention:

**Rules:**
- Explain "what" was done, not "how" (the code shows how)
- Include "why" for non-obvious decisions (if not already in ticket)
- Keep first line under 72 characters

**If `profile.md` has no `## Commit convention` section** (older config, or no
profile), default to **Conventional Commits**:

```
<keyword>(<ticket-id>): <description>

<optional body explaining what was done and why certain decisions were made>
```

**Keywords:** feat, fix, refactor, docs, test, chore, style, perf, ci, build

## Important

- **NEVER run `git push`** - the human decides when to push
- `branch.sh check` only reports; this command never creates or switches branches
- Commit TODO.md together with other artifacts if it was updated
- If the ticket system stores tickets as files in the repo (tmt), commit ticket
  state changes in the same commit as the implementation
