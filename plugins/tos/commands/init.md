---
description: Set up a project for /tos:do — agree how it runs checks, commits, branches, delivers and handles tickets, and write that to .claude/tce/ (the config tce uses too).
disable-model-invocation: true
---

# Init

`/tos:do` reads the project's rules from `.claude/tce/profile.md` and
`.claude/tce/tickets.md` — the same two files the tce plugin uses, so both
plugins can work on one repository.

**If either file exists, change nothing.** Say the project is already set up
(the files belong to whoever wrote them; `/tce:init` and `/tce:refresh`
maintain them when tce is installed) and stop.

Otherwise:

1. Look at the repository — manifests, scripts, CI configuration, the git
   history, contributor docs — and work out what the sections below need.
2. Show the user what you found as a short draft and ask, in prose, for what
   you could not determine and for corrections. The branch model, the delivery
   and the ticket system are the user's decisions: propose what the history
   suggests, never settle them alone.
3. After the user agrees, write the two files with exactly these headings, and
   create `thoughts/shared/plans/` and `thoughts/shared/research/`. Do not
   commit; leave that to the user.

Keep every section to the few lines the facts need. Write no
`tce-config-version` comment: a profile without it is one `/tce:init` will
later complete, should the project adopt tce.

## `.claude/tce/profile.md`

```markdown
# Project Profile

## Tech stack
[languages, frameworks, package manager, datastore]

## Commands
[test, typecheck and lint/format commands, each with the directory to run it in; "none" where there is none]

## Conventions
[the project's own do/don't rules an implementer must honor]

## Commit convention
[the message format, with where a ticket ID goes]

## Branch convention
[**Current branch** — work stays on the session's branch — or **Branch per ticket** with the name pattern, the base branch and its remote]

## Delivery
[**Direct** — no pull request — or **Pull request** against the base branch; the user merges, never the agent]
```

## `.claude/tce/tickets.md`

```markdown
# Ticket System

## System
[the ticket system, or "none"]

## Canonical ticket ID
[the filesystem-safe ID form used in `thoughts/` filenames and commit scopes, and how other spellings normalize to it]

## Reading a ticket
[the concrete file glob, CLI command or MCP tool that returns a ticket's content]

## Status / completion
[the concrete action when work starts, completes or is rejected — or "do not transition — remind the user instead"]
```
