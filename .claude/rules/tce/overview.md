---
paths:
  - "plugins/tce/**"
  - "evals/**"
---

# tce — layout, invocation control, testing

Part of this repository's instructions; the cross-plugin rules and the list of
rules files are in the root `CLAUDE.md` ("Where the rules live"). tce's other
rules are in `step-loop.md` and `project-config.md` next to this file, and in
`../tce-tmt.md`.

## Layout

```
plugins/tce/                    # the tce plugin (CLAUDE_PLUGIN_ROOT points here once installed)
├── .claude-plugin/plugin.json  # plugin manifest (name: tce, version)
├── README.md                   # the tce plugin docs (consumer-facing)
├── commands/*.md               # the /tce:* slash commands
├── agents/*.md                 # research subagents, the plan-compliance checker, and the six
│                               #   step agents the step commands dispatch (researcher, planner,
│                               #   plan-challenger, implementer, verifier, presenter)
├── hooks/hooks.json            # SessionStart init nudge
├── scripts/*.sh                # lib.sh, ticket.sh (thoughts lookup by ID), baseline.sh
│                               #   (resolve a diff baseline from a recorded SHA), branch.sh
│                               #   (branch-per-ticket step: create / switch / check), stage.sh
│                               #   (per-ticket workflow stage: research/plan docs + progress),
│                               #   work.sh (the step commands' preflight + artifact check), check-init.sh
├── references/*.md             # runtime reference files (document templates; the step loop
│                               #   work-loop, and agent-returns, work-brief, work-dispatch,
│                               #   dossier-template)
│                               #   commands and agents Read at point of use — never copied
│                               #   into consuming projects
└── templates/tce/              # skeletons /tce:init copies into a consuming project
                                #   (profile.md, tickets.md, design-system.md) — source of truth for their structure
evals/                          # tce's eval suite (not shipped): the tce/ and plain/ suites,
                                #   fixtures/, solutions/, run.sh, selftest.sh — "Testing changes"
```

## Invocation control: tce's classification (TP-0017)

The general rule and the flag's side effects are in the root `CLAUDE.md`
("Invocation control"). The tce commands are classified in two sets:

- **Delegation targets — must NEVER carry the flag**: `ticket`, `intent`, `research`,
  `plan`, `implement`, `commit`. The live Skill edges: `/tce:quickfix`
  Skill-invokes `tce:intent --autonomous` (so `intent` must stay unflagged;
  interactive sessions and `/tce:discuss` hand off to it too); every workflow
  command prose-invokes `/tce:commit` ("use the `/tce:commit` command" resolves
  to a Skill-tool call at runtime) — since TP-0049b `/tce:design_explore` too,
  for its mockup folder; that is an outbound edge to an unflagged target, so
  `design_explore` keeps its own flag — and the step agents invoke `tce:commit`
  through the Skill tool, so `commit` must stay unflagged for them too. Since
  TP-0045c no command Skill-invokes `research`, `plan`, `implement` or `ticket`
  any more (quickfix runs the loop itself and no longer creates tickets); they
  stay unflagged **by decision**, so a prose request ("research TP-0042",
  "implement the plan") still reaches them — flagging them would change
  behaviour no ticket asked for. The step commands dispatch their agents
  through the Agent tool, not the Skill tool; the agents carry no
  classification.
- **User-only — carry the flag deliberately** (side-effectful or top-level, no
  inbound delegation): `init`, `refresh`, `work`, `quickfix`, `review`, `discuss`,
  `design_explore`. Benefits: the model can't fire them spontaneously, and their
  descriptions leave the always-on skill listing in every consuming project.
- **Read-only and prose-requested — deliberately unflagged**: `list`. It has no
  inbound delegation edge, so the rule's letter would put it in the set above. It
  stays unflagged because it is strictly read-only and is exactly the thing a
  user asks for in prose ("show me the open tickets", "what's half-implemented?")
  — a phrasing a flagged skill cannot serve. tmt's `/tmt:list` is unflagged for
  the same reason. **Never "tidy" the flag onto it.**

## Testing tce changes

The general checks (manifests, scripts, end to end) are in the root `CLAUDE.md`
("Testing changes").

- **tce's interactive real-run checks are Toby's, in real projects.** Manual
  items that need an interactive tce run in a consuming project (init dialogs,
  `/tce:intent` rounds, a `/tce:work` run answered across turns, practice
  candidates over several tickets) are not run in a scratch project by
  default: Toby tests them by using the new version in his real projects.
  Still attempt everything the shell can settle, but at a run's closing check
  list such items as "deferred to real-project use", and don't block a
  ticket's done transition on them once he has said so.
- **tce eval suite:** `evals/` holds five tasks in two suites — `evals/tce/`
  starts each through `/tce:quickfix`, `evals/plain/` gives the same task as
  a plain prompt with no plugin loaded; graders, `case.yaml` and the scaffold
  wrapper are copies that `evals/run.sh check` compares. `bash
  evals/selftest.sh` and `evals/run.sh check` call no model and run anywhere;
  `evals/run.sh load` runs both suites read-only (capped at $5 per suite,
  works inside the nono sandbox). The scored run is **Toby's, outside the
  sandbox** — nono refuses every eval run that grants Bash, and a tce run
  outlives an agent's 10-minute shell call: `evals/run.sh run <label>` (opus,
  one run per case, $90 cap per label; a re-run skips results that exist)
  writes the label's table into
  `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md`. Raw results
  and traces stay in `evals/results/` (ignored). Hand the command over with
  its label; never gate anything on the score. `run` puts a `git` wrapper
  first on `PATH` for each harness call, because the harness's shell sandbox
  leaves a macOS run without a working `git` (claude-code#108887, seen on
  2.1.325, 2026-11-14) — the first baseline measured exactly that and is
  kept as `baseline-no-git`. Never remove the wrapper without a scored run
  that shows `fact denied: 0` without it.
