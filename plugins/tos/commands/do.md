---
description:
  Implement or fix something in one go — free text, a ticket or an intent — your
  own way, with a plan on disk and an independent review before the result is
  handed over.
argument-hint: "<what to do | ticket ID | intent path>"
disable-model-invocation: true
---

# Do

The task: $ARGUMENTS

How you get this done is up to you and the rules you already have. Only the
following is fixed.

## The project's rules

From `${CLAUDE_PROJECT_DIR}/.claude/tce/profile.md` read only the sections
`## Commit convention`, `## Branch convention` and `## Delivery` — find the
headings and read just those; a missing one means there is no rule for it. The
rest of that file is written for another plugin and may be out of date: do not
read it, and learn everything else about the project your usual way. Also read
`${CLAUDE_PROJECT_DIR}/.claude/tce/tickets.md`, which says how tickets are
handled (reading one, its status transitions). Follow what you read; where it
says "tce", read "you". If the files are missing, go by what the repository
shows and mention `/tos:init` in your final report.

## The task

- A ticket ID: read the ticket as `tickets.md` describes.
- Documents for that ticket that already exist for the same work under
  `thoughts/shared/` (`intents/`, `research/`, `plans/`) are your starting
  point: continue from where they stand instead of starting over.
- Ask before you start only if an ambiguity changes what gets built. Otherwise
  decide, and note the assumption in the plan.

## The paper trail

- Before you build, write your plan to
  `thoughts/shared/plans/YYYY-MM-DD-<ticket-id>-<slug>.md` (without a ticket:
  `YYYY-MM-DD-<slug>.md`). Its shape is yours. Keep it true as the work changes
  course. Note the course changes at the end of the doc.
- Findings from the codebase or the web that are worth keeping go to
  `thoughts/shared/research/`, named the same way.

## Size

If the task is too large for this one context, hand parts of it — for example
research, planning, pieces of the implementation, whatever helps — to subagents.

## Before you hand over

1. Run the project's checks and fix what fails.
2. Then, mandatorily, run these four agents in parallel:
   `requirements-reviewer`, `fit-reviewer`, `test-reviewer` and
   `security-reviewer`. Give each the original task (verbatim, plus the ticket
   or intent path if there is one) and how to see the change (the commit range
   or the working tree) — nothing about your reasoning.
3. Challenge what they return. Fix the findings that hold, drop the ones that do
   not, and run the checks again if you changed anything in code.
4. Finish as the profile and `tickets.md` say (commit, branch, delivery, ticket
   status), and report what you did.
