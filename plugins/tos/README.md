# tos — Toby One Shot

Hand the agent a task and let it work its own way.

```
/tos:do add CSV export to the orders list
/tos:do fix the timezone bug in the weekly report
/tos:do MYAPP-0042
/tos:do thoughts/shared/intents/2026-11-20-MYAPP-0042-csv-export.md
```

tos is the counterpart to [`tce`](../tce/README.md). tce leads the agent
through a guided, human-gated process; tos fixes only what has to be fixed and
leaves the rest to the model:

- **The project's rules.** The agent reads how the project commits, branches,
  delivers and handles tickets from `.claude/tce/` — and nothing else from
  there: stack, commands and conventions it learns from the repository itself.
- **A paper trail.** The plan goes to `thoughts/shared/plans/`, research
  findings to `thoughts/shared/research/`, named like tce's documents
  (`YYYY-MM-DD-<ticket-id>-<slug>.md`). Their shape is the agent's choice.
- **Delegation when needed.** A task too large for one context is split across
  subagents.
- **A mandatory review.** Before handing over, the agent runs the project's
  checks and then four fresh-context reviewers in parallel. They see the task
  and the change, not the agent's reasoning. The agent challenges their
  findings, fixes the ones that hold, and reports.

| Reviewer | Asks |
|----------|------|
| `requirements-reviewer` | Does the change do what was asked — all of it, and nothing else? |
| `fit-reviewer` | Does the code belong in this codebase, and is it as simple as the task allows? |
| `test-reviewer` | Would the tests fail if the feature were broken? |
| `security-reviewer` | Does the change open a hole? |

## Install

```bash
/plugin marketplace add tobyS/toby-plugins
/plugin install tos@toby-plugins
```

Then run `/tos:init` once per project — unless the project already uses tce,
in which case there is nothing to set up.

## Commands

| Command | What it does |
|---------|--------------|
| `/tos:do <task \| ticket ID \| intent path>` | Does the task and hands over the reviewed result. |
| `/tos:init` | Agrees the project's rules with you and writes `.claude/tce/profile.md` and `tickets.md`. Does nothing when they exist. |

Both are started by you only; the agent never invokes them on its own.

## Using tos and tce on one repository

Both plugins read the same config and write to the same `thoughts/shared/`
folders, so you choose per task: `/tce:work` for work you want to steer step
by step, `/tos:do` for work you want to hand off.

- **Config.** `.claude/tce/` is shared. `/tos:init` writes a slim version of it
  (only the sections tos reads) and only when it is missing. If you add tce
  later, run `/tce:init`: it finds the existing files and completes them.
  Until then tce's commands would work from an incomplete profile.
- **Documents.** `/tce:list` shows a tos plan as the ticket's plan; since a
  tos plan has no tce implementation log, its progress shows as unknown.
- **One plugin per ticket.** `/tos:do` can pick up a ticket tce has started —
  it reads the existing intent, research and plan and continues from there.
  The other direction is not supported: tce's steps expect documents in tce's
  own format.
