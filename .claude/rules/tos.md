---
paths:
  - "plugins/tos/**"
---

# tos — layout, the minimal-text rule, the shared config

Part of this repository's instructions; the cross-plugin rules and the list of
rules files are in the root `CLAUDE.md` ("Where the rules live").

## Layout

```
plugins/tos/                    # the tos plugin (Toby One Shot)
├── .claude-plugin/plugin.json  # plugin manifest (name: tos, version)
├── README.md                   # the tos plugin docs (consumer-facing)
├── commands/*.md               # /tos:do (the one-shot), /tos:init (slim config, only when absent)
└── agents/*.md                 # requirements-reviewer, fit-reviewer, test-reviewer, security-reviewer
                                #   (tos has no hooks, scripts, references or templates)
```

## tos stays small on purpose

tos exists because a fully guided process restricts modern models more than it
helps them. Its command and agents say **only what is necessary** and leave
the working style to the model:

- `/tos:do` fixes five things: read the project's rules, where the plan and
  research go, delegate when the task is too large, run the checks and the
  four reviewers before handing over, finish per the project's rules.
- Each reviewer is one lens, a few lines, and one return shape.

A change that adds a step, a format, a gate, a script or a hook to tos needs a
reason stronger than "tce does it". When in doubt, leave it out. The review is
enforced by the prompt alone (decided 2026-11-29); a hook is added only if
runs are seen skipping it.

## tos reads tce's config and never owns it

- `/tos:do` reads three sections of `.claude/tce/profile.md` — `## Commit
  convention`, `## Branch convention`, `## Delivery` — and
  `.claude/tce/tickets.md`. It is told not to read the rest of the profile:
  those sections describe the project for tce and can be stale, and tos wants
  the model to learn the project its own way (decided 2026-12-02). Do not add
  a section to that list without the same test: is it a decision of the
  human's, or a description the model can find itself? Reading `tickets.md` is
  the one sanctioned exception to "no ticket-system literals outside tce": tos
  names no ticket system either, it reads the same project file.
- `/tos:init` writes those files **only when both are absent**, with a subset
  of tce's section headings, spelled exactly as in
  `plugins/tce/templates/tce/`. It writes no `tce-config-version` marker, so a
  later `/tce:init` treats the profile as one to complete. **When tce renames
  one of those headings, update `plugins/tos/commands/init.md` in the same
  commit**: `## Commit convention`, `## Branch convention`, `## Delivery`; and in
  `tickets.md` `## System`, `## Canonical ticket ID`, `## Reading a ticket`,
  `## Status / completion`.
- Compatibility is one-way and by location: tos documents use tce's folders
  and file names, their content is free-form. `stage.sh` reports a tos plan
  with `source: unknown`. tos may continue work tce started; tce never
  continues tos's.
- `/tos:init` asks in prose and has no AskUserQuestion dialog, so it carries
  no copy of the guidelines block.

## Invocation control: tos's classification (TP-0017)

The general rule and the flag's side effects are in the root `CLAUDE.md`
("Invocation control").

- **`/tos:do` and `/tos:init` — both carry the flag.** The human starts them;
  nothing delegates into either (`/tos:do` only mentions `/tos:init` in its
  final report).

The four reviewers are subagents and carry no classification.
