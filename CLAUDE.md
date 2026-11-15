# toby-plugins marketplace — repository instructions

This repository is the **`toby-plugins` marketplace**, a monorepo whose plugins live
under `plugins/`. There are four plugins: **`tce`** — the context-engineering workflow
you install into other projects — **`tmt`** (Toby Markdown Tickets) — a
lightweight markdown ticket tracker that works standalone and is tce's native ticket
backend — **`tle`** (Toby Loop Engineering) — an autonomous convergence loop that
drives a greenfield project toward a machine-checkable goal — and **`tsf`** (Toby
Software Factory) — an agentic factory that works a GitHub-issue backlog one step per
cycle, with async human gates on the issue (released in slices: `0.x`, see
`plugins/tsf/DESIGN.md`). (Marketplace = `toby-plugins`; plugins = `tce`, `tmt`, `tle`,
`tsf`; keep the names distinct.) When you work
here, you are developing the marketplace and its plugins — and the repo **dogfoods tce
and tmt**: tickets are tmt tickets (prefix `TP`) in `thoughts/shared/tickets/`, and the
tce workflow applies (`.claude/tce/` + `.claude/tmt/` are this project's own config).

**tle is deliberately not dogfooded here.** It targets greenfield app projects with a
boot command and a test suite, not a markdown plugin monorepo with no runtime — and it
is the opposite trade-off from tce (autonomous convergence versus human-gated context
engineering). Never wire tle into this repo's own workflow; develop it here, use it
elsewhere.

**tsf is not dogfooded here either.** It targets projects whose backlog is GitHub
issues, with a dedicated factory clone, a second GitHub account as the factory
identity and a project-provided environment contract; this repo's tickets are tmt
tickets. A project is on tce or on tsf for its ticket work, never both.

The root `README.md` documents the **marketplace** (how to add it, the plugin
catalog, repo layout, release flow). For what each plugin is and how it's consumed,
see `plugins/tce/README.md`, `plugins/tmt/README.md`, `plugins/tle/README.md` and
`plugins/tsf/README.md`.

## Layout

```
.claude-plugin/marketplace.json # the marketplace (name: toby-plugins) — lists plugins by relative source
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
plugins/tmt/                    # the tmt plugin
├── .claude-plugin/plugin.json  # plugin manifest (name: tmt, version)
├── README.md                   # the tmt plugin docs (consumer-facing)
├── commands/*.md               # /tmt:init, /tmt:create, /tmt:update, /tmt:list
├── hooks/hooks.json            # ticket-status PostToolUse hooks (git add reminder, status validation)
├── scripts/*.sh                # lib.sh, next-ticket.sh, valid-statuses.sh, open_tickets.sh + hook scripts
└── templates/tmt/              # config skeleton (TICKET_PREFIX=) /tmt:init copies into a project
plugins/tle/                    # the tle plugin (Toby Loop Engineering)
├── .claude-plugin/plugin.json  # plugin manifest (name: tle, version)
├── README.md                   # the tle plugin docs (consumer-facing)
├── commands/*.md               # /tle:define (goal authoring), /tle:run (one loop iteration)
├── agents/*.md                 # loop-verifier, loop-spec-planner, loop-implementer,
│                               #   loop-goal-critic (define-time, not part of the loop)
└── references/*.md             # goal-file-template.md, Read by /tle:define at point of use
                                #   (tle has no hooks, scripts, or templates — it writes no project config)
plugins/tsf/                    # the tsf plugin (Toby Software Factory)
├── .claude-plugin/plugin.json  # plugin manifest (name: tsf, version)
├── README.md                   # the tsf plugin docs (consumer-facing)
├── DESIGN.md                   # the binding design (state machine, agents, contracts)
├── TODO.md                     # deferred items, each with why and what would close it
├── commands/*.md               # /tsf:init, /tsf:spec (both flagged), /tsf:cycle (unflagged dispatcher)
├── agents/*.md                 # 12 step agents: 8 workers (triage, research, plan, implement,
│                               #   verify-fix, manual-verify, dossier, merge-resolver) and
│                               #   4 read-only gates (plan-compliance, spec-coverage,
│                               #   security, integration)
├── references/*.md             # cycle-dispatch, cycle-write-phase, cycle-report — Read by
│                               #   /tsf:cycle at point of use
├── references/templates/*.md   # spec, research, plan, journal-entry, question-comment,
│                               #   park-comment, report, dossier, pr-body, result-block —
│                               #   Read by commands and agents at point of use
├── scripts/*.sh                # lib.sh, preflight.sh (contract + runner check), scan.sh,
│                               #   gh-read.sh, gh-write.sh (the one REST write helper),
│                               #   push.sh, diff.sh (logic head + diffs), plan.sh (the one
│                               #   plan parser)
└── templates/
    ├── tsf/                    # config.md skeleton + scripts/ (contract-script skeletons)
    └── github/                 # tsf-comment-pickup.yml (a workflow) and
                                #   tsf-ci-fast-path.yml (a steps FRAGMENT, not a workflow)
evals/                          # tce's eval suite (not shipped): the tce/ and plain/ suites,
                                #   fixtures/, solutions/, run.sh, selftest.sh — "Testing changes"
```

To add another plugin: create `plugins/<name>/` (with its own `.claude-plugin/plugin.json`)
and add an entry to `.claude-plugin/marketplace.json` with `source: "./plugins/<name>"`.

## Core design rule: keep the plugins project-agnostic

Nothing project-specific belongs in a plugin (its `commands/`, `agents/`, `hooks/`,
`scripts/`). All per-project data lives in the consuming project: `.claude/tce/`
(created by `/tce:init` — `profile.md` + `tickets.md`, markdown only) and
`.claude/tmt/config` (created by `/tmt:init` — machine-readable, parsed by tmt's
shell scripts/hooks). When editing:

- **No stack literals in tce commands.** Don't hardcode `php artisan`, `bun run`,
  framework names, or paths like `[project-root]/backend`. Instead, instruct the
  command to read `${CLAUDE_PROJECT_DIR}/.claude/tce/profile.md` and use what it finds.
- **No ticket-system literals in tce commands.** tce is ticket-system-agnostic: how to
  resolve/read/create tickets and the status policy come from the project's
  `.claude/tce/tickets.md`. tmt conventions may appear only as the *example* of a
  generic mechanism ("for tmt, …"). **`[PREFIX]-XXXX` is a placeholder** for a
  canonical ticket ID (e.g. `MYAPP-0042`, `GH-123`) — never a real prefix.
- **tmt owns the ticket envelope.** Prefix (`TICKET_PREFIX` in `.claude/tmt/config`),
  numbering, file location (`thoughts/shared/tickets/`), the `**Status:**` enum and
  its enforcement hooks all live in `plugins/tmt/`. tce declares payload expectations
  ("What tce needs from a ticket" in its `tickets.md` template); `/tce:intent` records
  the agreed meaning in an intent and `/tce:ticket` writes the human's own text;
  `/tmt:create` is envelope-only (it leaves the content to the user). The plugins
  coordinate **only through project config files**, never by calling into each other
  (there is no cross-plugin `${CLAUDE_PLUGIN_ROOT}`).
- **No tce command writes into an existing ticket's body** — clarifications,
  research findings and decisions go into the intent (or the research/plan); status
  transitions per `tickets.md` are the only ticket writes. That applies to sessions
  in this repo too: do not fold findings into tickets.
- **Reference shipped scripts via `${CLAUDE_PLUGIN_ROOT}/scripts/...`** in command and
  hook text. This variable is substituted inline (per plugin) and survives updates.
- **Reference files (`plugins/tce/references/`) are part of the command contract.**
  Commands Read them at runtime via `${CLAUDE_PLUGIN_ROOT}/references/...`, and the
  read must be instructed **at the point of use** (auto-compaction keeps only the
  first ~5k tokens of an invoked command and does not restore earlier tool outputs —
  a reference file survives precisely because it is re-read from disk when needed).
  Editing a reference file is editing the command: the loop span and
  TP-0013 rules below apply to it. Unlike `templates/`, reference files are never
  copied into consuming projects.
- **Scripts must not assume their own location maps to the project.** Use the helpers
  in each plugin's `scripts/lib.sh`: `tce_project_root` / `tmt_project_root`
  (`CLAUDE_PROJECT_DIR` or `$PWD`) and `tmt_ticket_prefix` (reads `.claude/tmt/config`,
  with a legacy fallback to `.claude/tce/config` from tce ≤1.x). tmt hook scripts
  no-op silently when no prefix is configured; user-invoked scripts error and point to
  `/tmt:init`.

## Why per-project config, not plugin `userConfig` (for the ticket prefix)

Claude Code plugins support [`userConfig`](https://code.claude.com/docs/en/plugins-reference#user-configuration)
— values declared in `plugin.json` that Claude Code prompts for **when the plugin is
enabled**, stored in the user's `settings.json` under `pluginConfigs[<id>].options`,
and substitutable as `${user_config.KEY}` in hook/MCP/LSP/monitor configs and
(non-sensitive) in skill/agent content. It is tempting to move tmt's `TICKET_PREFIX`
there and drop the `.claude/tmt/config` file. **Don't** — the scope is wrong:

- `userConfig` is **per-user, per-plugin-install**, prompted once at enable time. It has
  **no per-project dimension**: one developer working across several tmt repos would get
  a single shared prefix (ID collisions), and the value is **not Git-tracked**, so
  teammates cloning the repo wouldn't inherit it and could desync ticket IDs. The ticket
  prefix is inherently per-project and team-shared — exactly what `.claude/tmt/config`
  (committed) provides and `userConfig` cannot.
- Substituting `${user_config.*}` to replace placeholders doesn't help either: the docs
  grant substitution in *skill and agent content*, **not in `commands/*.md`** (our
  commands), and it would inject the machine-global value anyway. Placeholders in
  commands are almost entirely illustrative; the operational prefix is resolved at
  runtime by tmt's scripts. Keep it that way.

**Where `userConfig` *is* the right tool:** install-time, user-scoped, non-project state.
We use exactly one entry — `show_setup_reminders` (boolean, default `true`) — to greet
the user at enable time (its `title`/`description` carry the "what tce is / run
`/tce:init` next" blurb) and to let them silence the setup nudge. Its value is passed to
the `SessionStart` hook as `${user_config.show_setup_reminders}`; `check-init.sh` stays
silent only when the value is the literal `"false"` (empty / un-substituted on older
Claude Code = reminders on). See the next section.

**`${user_config.*}` is only legal in a hook's *exec* form.** Claude Code hard-fails a
hook whose **shell-form** `command` string contains `${user_config.*}` (the substituted
value would be re-parsed by the shell) — the session start then reports
`SessionStart:startup hook error`. So the entry must split executable and arguments:
`{"command": "${CLAUDE_PLUGIN_ROOT}/scripts/check-init.sh", "args":
["${user_config.show_setup_reminders}"]}`. In exec form there is no shell, so the path
needs no quoting and each element is substituted individually. Claude Code additionally
exports every option as `$CLAUDE_PLUGIN_OPTION_<KEY>` in the hook's environment;
`check-init.sh` reads `$CLAUDE_PLUGIN_OPTION_SHOW_SETUP_REMINDERS` as a fallback when
`$1` is absent. **Never move a `${user_config.*}` reference into a shell-form command.**

## Prompting `/tce:init`: the `SessionStart` hook + enable-time greeting

The plugin must steer a fresh project toward `/tce:init` without it being run manually.
There is **no "plugin installed" hook event** in Claude Code (the hook-event list keeps
growing, but none fires on install/enable/update). So we use two complementary mechanisms:

- **`SessionStart` hook → `scripts/check-init.sh`** (matcher `startup|resume|clear`). It
  guards on `${CLAUDE_PROJECT_DIR}/.claude/tce/profile.md` (the first file `/tce:init`
  writes): if missing, it emits `additionalContext` with one of **two nudge variants** —
  if the project carries the claude-template signature (`scripts/next-ticket.sh` +
  `.claude/commands/research_codebase.md`), a migration-tailored nudge; otherwise the
  generic introduce-tce nudge (offer + brief docs, run on confirm). If `profile.md`
  exists, it's a silent no-op. This is **project-state-aware** and also covers fresh
  clones — the closest equivalent to an install-time trigger, since the first session
  after install is uninitialized.
- **`userConfig` enable-time greeting** (`show_setup_reminders`, above) — fires once when
  the plugin is enabled, the actual post-install moment.

A hook **cannot execute a slash command** — it only injects context — so both mechanisms
*advise/offer*; `/tce:init` still runs interactively (and `init.md` asks before writing
files). If you change the intro/advice wording, update it in `check-init.sh` (both
heredocs), the `userConfig` `description`, and `plugins/tce/README.md` together so they
don't drift.

## Migrations & version markers (TP-0003)

Both init commands detect prior installs and migrate them, confirmed and listed —
never automatic, and never touching anything under `thoughts/shared/`:

- **Version markers** record the plugin version that last wrote the project config:
  `TMT_CONFIG_VERSION=` in `.claude/tmt/config` (sourced shell; unknown keys are inert
  to the scripts) and a `<!-- tce-config-version: X.Y.Z -->` HTML comment on line 1 of
  `.claude/tce/profile.md` (tce has no machine-readable file; never create
  `.claude/tce/config` — that name is the tce ≤1.x legacy path tmt still sources as a
  fallback). `work.sh preflight` reads the marker's line-1 shape too, so a change to
  that shape also updates `work.sh`. Inits stamp the marker from `${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`
  and compare it on re-run ("already up to date" / upgrade walk-through). **If a new
  plugin version changes what the project config must contain, extend the init's
  Idempotency upgrade list in the same commit.**
- **claude-template migration**: detection is presence-based (the template has no
  tags/releases and users were told to edit the copied files — content hashes are
  useless). Cleanup duties split by successor ownership: `/tmt:init` removes the 4
  ticket scripts, `create_ticket.md`, the template's two PostToolUse entries in
  `.claude/settings.json` (tmt's sanctioned settings.json edit, approval-gated — the only other ones are
  `/tsf:init`'s and `/tce:init`'s allowlist appends — `/tce:refresh`'s script re-offer
  included — see the tsf rules and the
  `/tce:work` orchestrator rule) and
  offers to delete the legacy `.claude/tce/config`; `/tce:init` removes the 7
  un-namespaced commands, 6 agents, `scripts/ticket.sh`, proposes CLAUDE.md
  boilerplate-section edits (approved individually), and moves a customized
  `.claude/references/design-system.md` to `.claude/tce/design-system.md` (pristine
  skeletons are deleted). No artifact appears in both lists.
  - **The cleanup list uses the template's *original* filenames, not tce's current
    command names.** The predecessor template shipped `research_codebase.md`,
    `create_plan.md`, `implement_plan.md`, `commit.md`, `code_review.md`,
    `design_explore.md`, `discuss.md` (the signature check in `check-init.sh` keys on
    `research_codebase.md`). These are frozen historical filenames of an external repo
    — when tce renames one of *its own* commands (e.g. TP-0005 `research_codebase`→
    `research`, TP-0006 `code_review`→`review`), the migration detection list in
    `init.md` Phase 1 must **stay on the old template names**, otherwise `/tce:init`
    looks for files that never existed and fails to clean up a real migration.

## The plan-compliance gate must stay wired across the verifier and the loop (TP-0020)

`plugins/tce/agents/plan-compliance-checker.md` is the plugin's one **non-research
(verification) agent** — a fresh-context, read-only subagent that the `verifier`
runs after final verification and **before** the ticket's done transition, in every
step command whose lane reaches verify (`/tce:work`, `/tce:implement`,
`/tce:quickfix`). It receives **only** the combined criteria list (the ticket's
acceptance criteria — none for a ticketless intent — the intent's, and the plan's
Automated/Manual success criteria) and the implementation diff — never the
ticket, plan, research, or the reasoning that produced the code (that isolation is
the point: a checker that can rationalize gaps away is worthless). It returns one
verdict per criterion (met / not met / cannot verify from diff / needs human
verification); any "not met" **blocks** the done flip and loops back into the fix
flow, and Manual items are reported as needing human verification, never silently
passed. Like the codebase agents it is **criteria-coverage-only by hard prompt
constraint** (the three-part `## CRITICAL:` / `## What NOT to Do` / `## REMEMBER:`
envelope, re-pointed from "documentarian" to "compliance checker") — no
quality/style/security commentary, no suggestions.

The gate spans three files that must move together:

- `plugins/tce/agents/plan-compliance-checker.md` — the agent (its read scope:
  **may** read post-change source, **may not** read `thoughts/` docs).
- `plugins/tce/agents/verifier.md` — **runs** the gate (TP-0045b): it assembles the
  criteria and the diff from the baseline the loop resolved, dispatches the checker
  with only those two, then attempts the items the checker could not settle before
  escalating (TP-0032's attempt-before-escalate consumer). The checker itself is
  unchanged.
- `plugins/tce/references/work-loop.md` — Step 8 resolves the base commit (the
  plan's first-phase `**Base commit**`, which the `implementer` records so the diff
  is precise) and runs the bounded fix loop; Step 11's Closeout records the gate
  and gates the done transition on it. The lanes of `/tce:implement`,
  `/tce:quickfix` and `/tce:work` only name these steps.

**RULE: When you change the closing flow, the criteria sources, the diff
mechanics, or the agent's contract, update the agent file, `verifier.md` and
`work-loop.md` in the same commit.** The agent, being a subagent and not a Skill-invocable command, carries no
`disable-model-invocation` classification — TP-0017 is unaffected, and no manifest
entry is needed (agents are auto-discovered from `agents/`).

**The gate's baseline is resolved by a shipped script, not by prompt prose
(TP-0030).** `plugins/tce/scripts/baseline.sh` turns a recorded SHA into a usable
one: a base commit recorded on a branch that is later squash- or rebase-merged is
not an ancestor of the merged history, so the gate's `git diff` would fail with
`fatal: bad object` (fresh clone) or silently report the branch's own squashed-away
changes as the implementation (originating clone). The script probes **reachability**
with `git merge-base --is-ancestor`, never mere existence — `git cat-file -e`
succeeds on the dangling commits a deleted branch leaves behind, which would make
the behaviour differ between the author's machine and CI — and falls back to the
commit that introduced the document into the current history. It is invoked only
from `work-loop.md` (Step 7 resolves the research baseline for the implementer's
state check, Step 8 the gate baseline before dispatching the verifier; the
verifier diffs from it), so
**the script joins the same-commit span above: change the baseline mechanics and
you update `baseline.sh`, `work-loop.md` and `verifier.md` together.** The
`plan-compliance-checker` agent is *not* part of that span — it never sees or
computes the baseline (it has no `Bash` tool); the diff always arrives
pre-computed.

## The branch convention spans one script and every command that acts on it (TP-0031)

`.claude/tce/profile.md`'s `## Branch convention` section (template:
`plugins/tce/templates/tce/profile.md`) is agreed at `/tce:init`, preserved as
**hand-authored** by `/tce:refresh` (a branch model is policy, not something
re-analysis can verify), and read at runtime. It has two options — **Current
branch** (the default; a profile without the section means exactly this and
produces byte-identical behaviour to a release without the feature) and **Branch
per ticket** (name pattern with the `<ticket-id>` placeholder, base branch,
remote). tce adapts to the repository, not the reverse (TP-0030): no branch
name, forge or merge strategy ships in plugin text.

The git work lives in exactly one shipped location, `plugins/tce/scripts/branch.sh`
(`create` / `switch` / `check`, three-line stdout contract, exit 0 for every
reported outcome — the `baseline.sh` pattern). The commands only decide whether
the convention applies, resolve the branch name, call the script, and act on its
`result:` line:

- `plugins/tce/commands/intent.md` — the `create` site for new intents —
  ticket and ticketless, `--autonomous` included — before the existing-intent
  lookup (the intent is the work's first artifact). Its stop-and-ask question
  (base branch cannot be fetched), asked in prose since TP-0048, is the one
  verbatim copy.
- `plugins/tce/references/work-loop.md` (Step 2) — `switch`, for every step
  command that runs the loop (`/tce:work`, `/tce:research`, `/tce:plan`,
  `/tce:implement`, `/tce:quickfix`), before any agent is dispatched and before
  `stage.sh` looks for the intent. It creates in one case only — a ticketless
  intent written before tce 1.6.0 that has no branch, cut from the local base
  with `--trust-local` and announced in one line. Otherwise `/tce:intent` cuts
  the branch before it writes the intent, so `missing` means there is no
  intent and the command refuses. It carries no copy of the dialog. The agents
  never branch; the researcher checks it is on the branch it was given.
- `plugins/tce/commands/review.md` — `switch`, before `ticket.sh` (the
  ticket's documents live on the ticket branch); never creates.
- `plugins/tce/commands/commit.md` — `check` as pre-commit item h); warns and
  asks in prose (no AskUserQuestion block in commit.md), never refuses.
- `plugins/tce/commands/init.md` (gather item 10, the two verbatim dialogs, refine
  list, Phase 4 fill, the 1.1.0 Idempotency bullet) and `refresh.md` (hand-authored,
  preserved) own the section's lifecycle, per the refresh-tracks-init rule below.

Every invoking command pre-authorizes the script with
`Bash(${CLAUDE_PLUGIN_ROOT}/scripts/branch.sh:*)` in its `allowed-tools`; no raw
`git switch`/`git fetch` grants exist anywhere (the loop's commands grant it for
`work-loop.md` Step 2). Ticket creation (`/tce:ticket`),
`/tce:discuss`, `/tce:design_explore`, `/tce:init` and
`/tce:refresh` never branch — work that is neither a ticket nor a ticketless
intent stays where the session is, and tmt ticket files land on the branch the
session is on (normally the base) so numbering stays shared. A ticketless
intent's branch name is the recorded pattern with the intent's slug for
`<ticket-id>` and a `<slug>` element dropped together with one adjoining
separator; that rule is stated in `work-loop.md`, `intent.md` and `commit.md`.

**RULE: When you change `branch.sh`'s modes, arguments or `result:` vocabulary,
update `intent.md`, `work-loop.md`, `review.md` and `commit.md` in the same
commit; when you change the section's options or
sub-fields, update the template, `init.md`'s dialogs + fill + Idempotency bullet,
`refresh.md`'s hand-authored list and `plugins/tce/README.md` together.** The
absent-section guard ("no section or Current branch → skip, print nothing") is
what keeps un-upgraded projects byte-identical — never weaken it.

## The intent spans a template, a command and the discovery (TP-0045a)

An **intent** (`thoughts/shared/intents/`) is the agent-facing agreement on what a
ticket — or ticketless input — means in this codebase: scope, observable outcome,
anchors, acceptance criteria, decisions (each with its rejected alternative), open
questions. `/tce:intent` authors it with the human; the ticket is read and never
modified. Ticket intents are named `YYYY-MM-DD-[PREFIX]-XXXX-<slug>.md`, ticketless
ones `YYYY-MM-DD-<slug>.md` (TP-0045c: every step command and `/tce:work` take
one by path; see the ticketless naming span below). There is at most one intent
per ticket — a re-run updates it. `/tce:intent --autonomous "<description>"`
(TP-0045c, `/tce:quickfix`'s only Skill edge) writes a ticketless intent without
dialogue, or returns `insufficient: <criterion> — …` and writes nothing.

Discovery: `ticket.sh`'s recursive substring match finds intents with no change;
`stage.sh` reports them as the sixth record line (`intent:`), and `/tce:list`
shows an Intent column. The step agents read the intent right after the ticket,
and every step command refuses to run without one (`work-loop.md` Step 3).

`/tce:intent` runs `branch.sh create` before its existing-intent lookup: under
Branch per ticket the branch is cut from the *fetched* remote base, so an intent
committed on the local base before the branch exists would be missing from the
ticket branch. That is why `intent.md` is the `create` site for new intents in
the TP-0031 span above.

Since TP-0048 `/tce:intent` shows no draft and no closing summary of its own:
every round is two lines of understanding plus numbered prose questions (scope
matching first), the intent is written and committed after the last round, and
the command then dispatches `tce:presenter` with `kind: intent` and prints its
return; a correction rewrites the intent in place and presents again. It runs
no `work.sh preflight` — the presenter is read-only and dispatches nothing, so a
background run only delays its one result. `--autonomous` stays one line and
dispatches nothing.

**RULE: When you change the intent's sections, frontmatter or naming, update
`plugins/tce/references/intent-document-template.md`, `commands/intent.md`,
`scripts/stage.sh` (if naming or location) and `commands/list.md` in the same
commit.**

## Agreed profile sections: Delivery, Reader and Presentation follow the branch-convention lifecycle (TP-0045a, TP-0048)

`profile.md`'s `## Delivery` (**Direct** — the default — or **Pull request**,
which requires Branch per ticket and reuses its base branch and remote),
`## Reader` (**Not described** — the default — or **Described:** the reader's
fluency) and `## Presentation` (**Full** — the default — **Compact**, or
**Custom** from init's Guided interview; each preset a full set of
sub-fields: Questions, Line budget, Intent / Plan / Dossier shows, Sample,
Formatting) are agreed at `/tce:init`, preserved as hand-authored by
`/tce:refresh`, and absent by default. Readers since 1.4.0: `## Reader` →
`intent.md`, and the planner (questions), the step commands' stop
messages and the verifier's dossier; `## Delivery` → `work-loop.md`'s Step 10
(`/tce:work` and `/tce:quickfix` deliver; `/tce:implement` records
`undelivered:` under Pull request). Readers since 1.8.0: `## Presentation` →
the `presenter` agent (plan brief and delta, dossier summary, intent summary),
the plan challenger's brief check (the line budget), and the questions of
`work-loop.md` and `intent.md` (the Questions line).

**RULE: When you change any of the three sections' options or sub-fields,
update the template, `init.md`'s dialogs + fill + Idempotency bullet,
`refresh.md`'s four hand-authored sites and `plugins/tce/README.md`
together.** The absent-section guard (no section → the default, print
nothing) is what keeps un-upgraded projects byte-identical — never weaken it.
For `## Presentation` the default is **Full**, which the presenter still
renders (TP-0048 decided one presentation path everywhere), so an absent
section means Full's sub-field values, not 1.7.1's planner-written text.
Those values are restated in `references/work-brief.md` ("Full's values"),
which the presenter reads when the section is absent — a change to the
Full bullet updates that copy and `agents/presenter.md` too.

**Standing rules (TP-0048) are a fourth hand-authored section plus one
sanctioned `CLAUDE.md` edit.** The researcher lists **practice candidates**
(`## Practice candidates` in `references/research-document-template.md`:
a decision two or more tickets made the same way, counted once per ticket,
or a convention seen in two or more places, fenced code ignored); the
planner asks them as one closing `Practices` question; and the
**orchestrator** — never an agent — writes the reply: accepted rules as one
line each under `## Standing rules` at the end of the consuming project's
`CLAUDE.md`, declined ones under `profile.md`'s `## Declined standing rules`
(template default `None yet.`; written by the loop and `/tce:refresh`'s
catch-up, preserved by refresh, never filled by init). That append is the
only `CLAUDE.md` write a tce run makes, and only for the numbers the human
named — never reword, reorder or remove a line there, and never write a
rule nobody accepted. The researcher omits whatever `CLAUDE.md`,
`## Conventions` or the declined list already states, which is what keeps a
rule from being proposed twice. **RULE: change the candidate format, the
`Practices` item or where the two lists live and you update the research
template, `agents/researcher.md`, `agents/planner.md`,
`references/work-brief.md` (the practices item), `references/work-loop.md`
(Step 6 "Standing rules"), `commands/refresh.md` (Phase 4),
`commands/init.md` (the 1.8.0 bullet), the profile template and
`plugins/tce/README.md` together.**

## tce: the step commands are orchestrators (TP-0045b, TP-0045c)

`/tce:work`, `/tce:research`, `/tce:plan`, `/tce:implement` and `/tce:quickfix`
run each step in a fresh agent — `researcher`, `planner`, `plan-challenger`,
`implementer`, `verifier` (which dispatches the unchanged
`plan-compliance-checker`) and `presenter` (TP-0048: the read-only agent that
writes every human-facing summary from a fresh context; `/tce:intent`
dispatches it too; the `plan-challenger` checks the plan in `mode: plan` and
the presenter's plan brief or delta in `mode: brief`, one round) — and keep nothing in their own context but paths,
returns and the ticket (or, ticketless, the intent). Each step is described
**once**: its working in its agent, the dispatch / ask / resume loop in
`plugins/tce/references/work-loop.md`. A command carries only its **lane** —
which position rows it starts from, which steps it runs, what it prints
otherwise — and reads `work-loop.md` at point of use. **No command re-describes
a step inline**; a step change is an agent edit, a loop change is a
`work-loop.md` edit. The mechanism rests on platform facts that are not visible
in any one file:

- **Foreground is required, and checked — for every step command.** In an
  interactive session subagents
  run in the background by default, and a background agent's own dispatches
  return asynchronously — the researcher's fan-out would arrive after it
  finished. `work.sh preflight` (`work-loop.md` Step 0) refuses the run unless
  `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1` and `BASH_DEFAULT_TIMEOUT_MS` ≥
  600000 are set (under that variable, a Bash command that reaches its timeout
  is stopped, not backgrounded). It also compares the profile's
  `tce-config-version` with the plugin's and warns, never refuses, when the
  profile is older (TP-0045d); the warning's words and the instruction to
  print them are in `work.sh`'s output, because real runs follow them there.
  There is no inline fallback: it would be the
  second step description TP-0045c removed.
- **Prose questions, kept by the allowlist (TP-0048).** A command's
  `allowed-tools` grant lasts one turn. Every question and the plan approval
  are asked in prose and end the turn, so the reply arrives in a later turn
  without that grant. The loop's five shipped scripts (`ticket.sh`,
  `stage.sh`, `branch.sh`, `baseline.sh`, `work.sh`) are therefore in the
  allowlist `/tce:init` offers — `Bash(<home>/.claude/plugins/cache/*/tce/*/scripts/<x>.sh *)`
  for a marketplace install (the version directory sits after `tce`, so the
  `*` must too; verified on a real run), the absolute script path for a
  directory-loaded tce — and a reply in a later turn runs without prompts.
  AskUserQuestion stays only in `/tce:init`, `/tce:refresh` and `/tce:ticket`.
- **Scripts run only in the orchestrator**, so every command that runs the loop
  grants, in its own `allowed-tools`, the scripts its lane's steps call. The grant does not reach subagents,
  so the agents receive paths and values (`references:`, `baseline:`,
  `base-commit:`) and never call a `${CLAUDE_PLUGIN_ROOT}` script. What they
  need without a prompt — reading tce's references, editing `thoughts/shared/`,
  local git, the profile's commands — is the allowlist `/tce:init` offers,
  which since TP-0048 also carries the scripts for the orchestrator's own
  later turns (bullet above).
- **`/tce:init`'s allowlist append is the third sanctioned `settings.json`
  edit** (after `/tmt:init`'s hook removal and `/tsf:init`'s append): only on
  explicit approval, surgically, re-offered on re-run; `/tce:refresh`
  re-offers the five script entries the same way when they no longer match
  the resolved plugin root (append only). Its one removal
  (TP-0045g) is tce's own stale `Read(<plugin root>/**)` entry — the
  single-slash form up to 1.7.0 wrote, which never matched — by exact string,
  in the same approval. **Never widen it — never `git push`, never `gh`, never
  any other key, never any other removal.** The five script entries are not a
  widening: they are read-only or tce-scoped helpers tce ships for the loop,
  and none of them pushes. Pushing and `gh pr create`
  are granted only in `work.md`'s and `quickfix.md`'s own `allowed-tools`,
  for delivery — the other lanes never deliver.
- **Only "exists, non-empty, committed" is checked mechanically**
  (`work.sh artifact`). No script parses an agent's return or an
  agent-authored document; the orchestrator reads returns as text, and the
  plan challenger and the verifier — agents — check content.
- **Position is on disk.** `stage.sh`, `ticket.sh` and a handful of plan
  headings (`work-dispatch.md`'s position table) decide the next step, so a run
  interrupted anywhere resumes with the same command and argument in a new
  session. Position row 1 (`undelivered:`) exists so a standalone
  `/tce:implement` under Pull request delivery leaves work `/tce:work` still
  delivers.
- **All six agents are `model: inherit` by decision.** Today's steps run on the
  session's model; pins (the TP-0029 policy) wait for cost data from real runs
  (TP-0045k). Never add a `model:` to any step command (TP-0024) — TP-0045c
  deleted the one model-pinned wrapper command for that reason.

Five same-commit spans:

- **Loop** — the step sequence, the position table, the stop rendering and the
  lane format: `references/work-loop.md`, `references/work-dispatch.md`,
  `references/work-brief.md`, `agents/plan-challenger.md` and
  `agents/presenter.md` (Step 6's plan check → presenter → brief check order
  and its one-round bound) and the lanes in `commands/work.md`,
  `research.md`, `plan.md`, `implement.md` and `quickfix.md` (a renumbered
  position row changes every lane's start rows).
- **Return shape** — the `tce-return` block, its status vocabulary, fields and
  retry note: `references/agent-returns.md`, the six agents' `## Return`
  sections (each a filled-in copy, the TP-0039 lesson), `references/work-loop.md`
  and `references/work-dispatch.md` (whose payloads mirror the agents' "What you
  receive").
- **Brief and question layout** — `references/work-brief.md`,
  `agents/planner.md` (questions and change lines), `agents/presenter.md`,
  `agents/plan-challenger.md` (`mode: brief` checks the layout) and
  `references/work-loop.md` (Step 6). `work-brief.md`'s Full values mirror the profile template's
  `## Presentation` Full bullet.
- **Fix-loop counter** — `- **Fix rounds**: n/3` per phase and
  `- **Final fix rounds**: n/3` on the last phase, bound 3:
  `references/plan-document-template.md`, `agents/implementer.md`,
  `agents/verifier.md`, `references/work-dispatch.md` and
  `references/work-loop.md` (Step 8).
- **Ticketless naming** — `ticket: none` marks a ticketless payload, the
  intent's slug (filename minus `YYYY-MM-DD-` and `.md`) is the document ID, and
  research, plan and dossier are named `YYYY-MM-DD-<slug>.md`, found by passing
  the bare slug to the unchanged `stage.sh` / `ticket.sh`:
  `references/work-loop.md` (Entry), `references/work-dispatch.md` (common
  block), `agents/researcher.md`, `agents/planner.md`, `agents/verifier.md`,
  `references/dossier-template.md` and `commands/intent.md` (the Autonomous
  mode's slug-uniqueness rule — the only guard against a slug that the
  delimited match would confuse with another document; under Branch per
  ticket it also covers branch names, since `branch.sh create` would resume
  an existing same-named branch).

**RULE: change any of these and you update every file of its span in the same
commit.** The dossier's counted-facts line and filename add
`references/dossier-template.md`, `agents/verifier.md` and `work-loop.md`.

## Invocation control: `disable-model-invocation` must respect the delegation graph (TP-0017)

`disable-model-invocation: true` blocks Skill-tool invocation **entirely** (not just
spontaneous model triggering) and removes the command's description from Claude's
context. The tce commands are therefore classified in two sets:

- **Delegation targets — must NEVER carry the flag**: `ticket`, `intent`, `research`,
  `plan`, `implement`, `commit`. The live Skill edges: `/tce:quickfix`
  Skill-invokes `tce:intent --autonomous` (so `intent` must stay unflagged;
  interactive sessions and `/tce:discuss` hand off to it too); every workflow
  command prose-invokes `/tce:commit` ("use the `/tce:commit` command" resolves
  to a Skill-tool call at runtime); and the step agents invoke `tce:commit`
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

The tle commands classify the same way, but `/tle:run`'s omission is load-bearing
rather than merely permitted:

- **`/tle:define` — carries the flag.** Nothing delegates into it; `/tle:run` is
  explicitly forbidden from editing goal files, so there is no inbound edge.
- **`/tle:run` — must NEVER carry the flag**, even though no tce-style command
  delegates into it. Its caller is the *platform*: when `/goal` returns "not yet
  met" it starts another turn, and the condition string names `/tle:run` — which
  reaches the model as an instruction to invoke the skill. A flagged skill fired
  that way (or by a `/loop` schedule) arrives as plain text instead of executing,
  which silently kills the loop after one iteration.

tle's four agents, being subagents rather than Skill-invocable commands, carry no
classification (agents are auto-discovered from `agents/`; no manifest entry). Three
of them are dispatched by `/tle:run`; `loop-goal-critic` is dispatched only by
`/tle:define`, at definition time, and is not part of the loop engine.

The tsf commands classify by the same logic, with the same load-bearing omission as
`/tle:run`:

- **`/tsf:init` and `/tsf:spec` — carry the flag.** Both are interactive, human-run
  and side-effectful (labels, issues, branches); nothing delegates into them.
- **`/tsf:cycle` — must NEVER carry the flag.** Its caller is the `/loop` runner,
  which fires `/tsf:cycle` as a prompt every iteration; a flagged skill fired that
  way arrives as plain text and the factory silently stops after one cycle. The
  flag is omitted, never written as `false`.

tsf's agents are dispatched by `/tsf:cycle` through the Agent tool, not the Skill
tool, so they carry no classification either.

Side effects of the flag to keep in mind: a flagged command also cannot be preloaded
into subagents or fired by a scheduled task's prompt; user invocation (`/tce:…`) is
unaffected. **When adding a command or a new delegation edge (a command instructing
"invoke the X skill" or "use the /tce:X command"), re-derive this classification** —
flagging a delegation target breaks its callers at runtime with no validation-time
error.

## tle's engine model — one iteration per turn (TP-0025)

This is tle's load-bearing governance rule, the analogue of TP-0020's
gate-spans-four-files rule. The mechanism is not obvious from any single file, and
every part of it is a consequence of one platform fact:

**`/goal` evaluates only at turn end.** Its evaluator runs once per turn, at Stop,
and does not call tools — it judges only what has been surfaced in the conversation.
So:

- **`/tle:run` performs exactly one iteration and ends its turn.** A runner that
  loops internally receives *zero* evaluations until it finishes, which forfeits
  per-iteration supervision, Claude Code's built-in stall guard, and any
  enforceability of the condition's budget clause.
- **All agent dispatch is foreground.** If a subagent or background shell is still
  running when a turn ends, Claude Code **skips that turn's evaluation** — a
  backgrounded verifier silently disables the loop's driver.
- **The condition string `/tle:define` generates carries the restart directive**
  ("…if it has not, run the next iteration with `/tle:run <goal-file>`"), not just
  the completion test. It is part of the engine, not decoration: it is what
  re-invokes the runner on the next turn even when compaction has dropped the
  runner's skill body. It is also why `/tle:run` must stay unflagged (see TP-0017
  above).
- **An active goal is not programmatically detectable** — no hook field, env var,
  status-line field, CLI flag, or `stream-json` event reports it. `/tle:run`'s
  goal-condition check is prompt-level by design; never "fix" it by parsing
  `transcript_path`.
- **The runner keeps its own stall check.** `/goal`'s built-in guard fires only on
  *no tool use* for several consecutive turns; a loop that keeps busily working
  while producing identical verdicts sails straight past it.

**RULE: When you change the iteration steps in `plugins/tle/commands/run.md`, update
the condition-string template in `plugins/tle/references/goal-file-template.md` and
the flow described in `plugins/tle/README.md` in the same commit.** The three
describe one mechanism from three angles — the runner executes it, the template
generates the string that drives it, and the README is what a user follows.

## The verdict vector is a machine contract (TP-0025)

The `<!-- verdict-vector -->` block in each `NNN-verify.md` is parsed, not read. It
spans three files:

- `plugins/tle/references/goal-file-template.md` supplies the **stable `item-NN`
  IDs** the vector keys on (which is why goal files are immutable and why the
  checklist carries no pass-state field — live pass state *is* the latest vector).
- `plugins/tle/agents/loop-verifier.md` **emits** it verbatim, one item per line, in
  goal-file order.
- `plugins/tle/commands/run.md` **parses** it for the convergence check and compares
  it against the previous iteration's for the stall check.

**RULE: When you change the vector's format, its markers, or the item-ID scheme,
update all three files in the same commit.** A whole-file comparison was deliberately
rejected — verify reports carry prose and evidence that differ even when nothing was
achieved, so a file-level stall check would never fire (the "asserted rather than
checked invariant" failure mode from the independent review).

## tle's model pins are policy — agents pinned, commands open (TP-0029)

tle's loop runs unattended, so its cost has to be a property of the plugin rather
than of whichever model the user happened to be on when they started it. The three
agents that do the loop's repeated work therefore carry **explicit** pins, and
everything the user invokes stays open:

- **`loop-implementer` and `loop-verifier` — `model: sonnet`; `loop-spec-planner`
  — `model: opus`.** Largest consumer, highest repeat count, and the loop's only
  genuine decision, respectively. Always the **alias**, never a full model ID and
  never a `[1m]` suffix, so each pin tracks the current release of its tier
  (TP-0024's precedent, and TP-0017's `haiku` locators before it).
- **`loop-goal-critic` stays `model: inherit`.** One dispatch per loop, in an
  interactive session whose model the user chose, guarding the one immutable
  artifact in the workflow — the saving is nil and a miss is expensive.
- **Neither `/tle:run` nor `/tle:define` carries `model:`.** TP-0024's rule for
  user-invoked commands: there is no per-skill override for plugin consumers, so a
  command-level pin silently removes the consumer's model choice.

Three platform facts make this a rule rather than a preference:

- **`inherit` resolves against the *active* model at dispatch time.** A `model:`
  later added to `/tle:run` would cascade into every agent still saying `inherit`;
  the explicit pins are what make the three loop agents immune to it. (Whether a
  command's turn-scoped pin even reaches a subagent dispatched inside that turn is
  undocumented — that uncertainty is also why an eco runner stays deferred.)
- **A wrong value fails silently.** `claude plugin validate` does not read agent
  `model:` values at all — `model: bogus-model-xyz` passes — and an unrecognized or
  allowlist-blocked value falls back to the inherited model instead of erroring.
  Nothing catches a typo before a real dispatch.
- **`CLAUDE_CODE_SUBAGENT_MODEL` outranks frontmatter.** A consumer who sets it
  defeats all three pins at once. It is documented in `plugins/tle/README.md` as
  the escape hatch, which is also why the pins are not additionally made
  configurable.

**RULE: Treat the three pins as deliberate — never "tidy" them back to `inherit`,
never swap an alias for a model ID, and never add a `model:` field to `/tle:run`
or `/tle:define`. When you change a pin, prove the new value on a real dispatch
before committing** — the subagent transcript at
`~/.claude/projects/<project>/<session>/subagents/agent-<agentId>.jsonl` records
`message.model` on every assistant line, and the parent session transcript records a
`resolvedModel` per dispatch. Validation will not tell you, and that transcript
format is internal to Claude Code and can change between releases, so it belongs in
a verification runbook and never in shipped plugin code.

## tsf: the dispatcher owns every GitHub write (TP-0034a)

tsf's agents return text; only `/tsf:cycle` (and, interactively, `/tsf:spec` and
`/tsf:init`) talk to GitHub (DESIGN.md §11.3). That keeps the state machine's label
transitions in one place and the read-back / full-label-set / retry logic in one
script. The seam spans:

- `plugins/tsf/scripts/gh-write.sh` and `push.sh` — the **only** write paths. Every
  REST call shares `tsf_api` in `scripts/lib.sh`, whose outcome classes (`ok`,
  `rejected` = GitHub said no, `denied` = no GitHub headers, i.e. a proxy refused,
  `transport` = retried once, `auth`) are the scripts' most load-bearing logic.
- `plugins/tsf/commands/cycle.md` and `references/cycle-write-phase.md` (factory
  identity), `commands/spec.md` and `commands/init.md` (`--as ambient`) — the callers.
- the agents, whose `## CRITICAL` envelope forbids any GitHub access, push, label
  or comment.

**RULE: When you change a `gh-write.sh`/`push.sh` subcommand, flag or `result:`
vocabulary, update `cycle.md`, `cycle-write-phase.md`, `spec.md` and `init.md` in the
same commit.** Never add `gh` or `git push` to an agent's tools or a command's
`allowed-tools`: GitHub is reached only through the plugin's scripts, and never
through `gh` porcelain (REST only — the first consumer's sandbox blocks GraphQL).

**A write the state machine builds on must be observed, not assumed.**
`update-branch` reports a 202 that means "accepted", and GitHub documents no
completion signal, so the script watches the head until it moves and reports
`not-moved` when it does not (TP-0036). Any future asynchronous endpoint gets
the same treatment: a caller that runs `prepare`, commits and pushes on the
strength of an accepted-but-unfinished write is rejected as non-fast-forward
and parks the ticket.

**A script writes its own output files.** Anything the dispatcher must pass on
without reading — a rework brief, the plan's criteria, a diff — is written by
the script through its own `--out` flag, never by a shell redirect:
`/tsf:cycle` grants each script by exact prefix in `allowed-tools`, and a
redirect changes the command string and stops matching.

**A link the factory publishes must name a ref that outlives the branch
(TP-0039).** The marker block and the pull request's Artifacts pointed at
`blob/<branch>/…`, and the merge cycle deletes that branch — three dead links
per landed ticket, on the issue a human returns to months later. So `marker`
and `pr-edit` take `--ref`, and the merge cycle re-points both at the
**merge commit** (`merge_sha:`, already printed by `merge`) before deleting
the branch. It must be the merge commit and not a branch commit: after a
squash merge the branch's own commits are unreachable from the default
branch, and GitHub documents no retention for those. `pr-edit --ref` rewrites
only the ref segment of a link — that is mechanical re-pointing, and it is
where a script's licence to touch artifact text stops.

## tsf: the result block is a machine contract (TP-0034a)

A worker agent's final message ends with three fenced blocks — `tsf-result`,
`tsf-comment`, `tsf-journal` — without angle brackets or nested fences, so they
survive the `[harness: …]` marker and `<` escaping on subagent output. The contract
spans `plugins/tsf/references/templates/result-block.md` (format, the
allowed-outcomes table, the parsing rules), each agent's `## Return` section,
`commands/cycle.md` Step 6 and `references/cycle-write-phase.md`.

**RULE: When you change a fence name, a field, the allowed-outcomes table or the
parsing rules, update all of them in the same commit.**

**Each worker's `## Return` carries a filled-in copy of the skeleton
(TP-0039).** The point-of-use Read is not enough on its own: three of the
first real run's seven dispatches skipped it, and the Sonnet one then
invented a `<result>…</result>` block of its own, costing a re-dispatch and a
second full verify run. So every worker now shows the fences and fields with
**that step's own legal values**, and still reads the template for the
outcome table and the parsing rules. The skeletons must keep
`result-block.md`'s field order (`next-step` before `next-label`), which is
deliberately **not** the outcome table's column order — so a field reorder is
nine files, not one.

**Every row's `next-step` is a value of the closed `Next step` vocabulary — the
table has no wildcard row (TP-0037).** A `blocked` return's `next-step` is where
the ticket resumes on re-queue, and the parser only checks that the row exists,
so a wildcard "the step itself" let `verify-fix` / `manual-verify` reach the
journal, where the dispatcher reads them as unreadable and re-parks on every
resume. Hence explicit rows: verify-fix and manual-verify block to `verify` (a
new episode re-runs them), merge-resolver to `landing`, implement by mode
(fresh `implement`, fix `verify`, rework `review`, format-fix whatever its
`resume-to:` names), the rest to themselves. A dispatcher-written entry without a
valid result repeats the **derived** step, never an agent's name.

## tsf: a machine contract's error must show the shape (TP-0043)

There are **two** invalid-return retry paths, and both must hand the agent the
**required form**, not just the complaint: `result-block.md`'s parsing rules (a
malformed result block) and `commands/cycle.md` Step 6's plan check (a plan
`plan.sh` rejected). Naming the field is not enough, and that is measured rather
than assumed — the GH-41 run spent its one re-dispatch on a guess, because the
message named the `**Verification:**` field but never said the marker had to be a
bullet. The agent read the message correctly, dropped the offending qualifier,
failed again, and a human ended up checking out the branch to edit a markdown
field they had not written.

So each note points at the reference template **and** at the copy the agent
already has in front of it — its own `## Return` section, or the plan template's
field skeleton quoted in the note — since an agent that skipped the point-of-use
Read still has that one (TP-0039 C1). The note names **one** canonical form even
where the parser tolerates several (see the plan-parser rule below): a note
listing the variants would invite a choice.

The plan check is also the one detector with **two** re-dispatches rather than
one, and the one whose exhaustion parks `tsf:needs-answer` rather than
`tsf:needs-human` — a malformed artifact in the factory's own format is the
factory's to repair, and what is left over is a question a human answers on the
issue.

**RULE: when you add a mechanical gate on an agent's output, its rejection message
carries the shape the output must take, and the gate joins this rule rather than
inventing its own retry text.**

## tsf: the journal's `Next step` is the derived state (TP-0034a)

Labels are a cache; the ticket's state is the last journal entry's `Next step`,
validated against the artifacts (DESIGN.md §3.3–§3.4). A parked ticket's `Next step`
names the **parking step itself** — the step that parked resumes with the reply.
The span: `references/templates/journal-entry.md` (entry shape, closed vocabulary,
the dispatcher-only entries), `references/cycle-dispatch.md` (derivation, validation,
rows), and the agents' `tsf-journal` blocks.

**RULE: The `Next step` vocabulary is closed and grows only with a slice; change it,
the entry shape or a dispatch row and you update all three in the same commit.** A
factory-side label that disagrees is corrected; a human-side one is parked
`tsf:needs-human` — never "fix" that into a guess.

**The one mapping that is not a guess (TP-0043): `tsf:answered` on a
`tsf:needs-human` park resumes the ticket, exactly as `tsf:queued` does, with no
reply required.** "Never guess a state" stops the dispatcher inventing *workflow*
state; recognizing one unambiguous human "I have acted" signal as another is not
that — and the comment-pickup workflow sets `tsf:answered` automatically every
time a person replies, so it is the label a human who has been answering questions
reaches for. Re-parking to teach them the other one is hostile. A `tsf:answered`
with no journal at all is still a park: that guard is the one that matters.

**A park comment is an instruction, not a diagnostic.** Every dispatcher-written
park comment is composed from `references/templates/park-comment.md`: what
happened in plain language, what it means for the ticket, what the person should
do, and which label hands it back (**replace**, never "add" — two `tsf:*` state
labels at once is the one label set the factory deliberately leaves to a human).
The diagnostic string stays in the journal the comment links; the only exceptions
are the parks where no journal ever reached GitHub, a failed `prepare` and a
failed push, where the failing command's last output line goes inline because
otherwise it is nowhere. The comment names no script, step, mode, `result:` value
or result block — the reader has never read tsf's internals, and a park is the
worst moment to start. **RULE: a new park site composes from that template; never
write a fresh one-liner at the site.**

## tsf: the environment contract check (TP-0034a)

The factory never runs a destructive or environment-specific command line itself; it
runs the project's `prepare`, `env_up`, `env_reset`, `verify` (mandatory) and
`env_check` (optional) scripts (DESIGN.md §8). `prepare <branch> <base-branch>` —
the base branch as a second argument, so a project script can create a missing
branch without reading tsf config — is the contract signature. The span:
`scripts/preflight.sh` (the check), `commands/init.md` (Phase 4 step 3 and the
per-command explanations), `commands/cycle.md` (Step 1, and the prepare calls),
`templates/tsf/scripts/*` (the skeletons' signatures and comments),
`templates/tsf/config.md` and `plugins/tsf/README.md`.

**RULE: When you rename a contract command or change its signature, update all of
them in the same commit.**

## tsf: `/tsf:init`'s allowlist append is the second sanctioned `settings.json` edit (TP-0034a)

An unattended factory must not stop on a permission prompt, and a project's
`permissions.allow` is what its dedicated clone inherits once committed. So
`/tsf:init` appends the approved entries — the registered contract scripts, the
workers' local git, `Edit(thoughts/factory/**)`, the profile's build/test/lint
commands, and `Read(~/.claude/plugins/**)` (the agents read tsf's reference
templates at the point of use, from outside the project directory; a denied read
there blocks a step, and `/tsf:cycle`'s own frontmatter grant does not extend to
its subagents — verified on a real dispatch) — to `.claude/settings.json`
`permissions.allow`, **only on explicit approval, surgically** (create the file with just that key if absent; otherwise
append missing entries, leave every other key byte-identical). It is the repo's
second sanctioned `settings.json` edit after `/tmt:init`'s legacy-hook removal.

**RULE: Never widen it — never `git push`, never `gh`, never any other key.** The
plugin's own scripts are granted by `/tsf:cycle`'s `allowed-tools`, which workspace
trust never gates.

**The permission mode is documentation, never something `/tsf:init` writes
(TP-0039).** The factory session runs with `--dangerously-skip-permissions`
inside a sandbox, and the **dispatcher** depends on that as much as the
agents do — it writes the journal, the gate reports and the comment bodies,
and runs the project's contract scripts with a shell redirect no allowlist
entry can match. A project's `settings.json` cannot set that mode anyway, so
it belongs in `plugins/tsf/README.md`, `/tsf:init`'s clone checklist and
DESIGN.md §5.3 — keep those three saying the same thing. Note the asymmetry
that makes the allowlist and the recommended `permissions.deny` rules both
worth having: **deny rules apply in every mode, allow rules are inert under
bypass**.

## tsf: `config.md` is prose-only; scripts take arguments (TP-0034a)

`.claude/tsf/config.md` is read by the commands and agents, never by a script. Every
tsf script receives what it needs as arguments (repository, identity, credential
source, logins, paths) — the `branch.sh` / `stage.sh` division of labour. There is no
machine-readable companion file and no clone path (the factory's session is opened in
its clone).

**RULE: Never make a tsf script parse `config.md`; when a script needs a new value,
add an argument and pass it from the calling command in the same commit.** When a
tsf version changes what `config.md` must contain, extend `/tsf:init`'s Idempotency
upgrade list in the same commit.

## tsf: the gate report is a machine contract (TP-0034b)

A gate returns **report content**, not a result block — it has `Read, Grep, Glob`
and no `Write`, so the dispatcher writes the file. The report's first two lines
are parsed: `head:` (the **logic head** the gate judged) and `verdict:`
(`pass`/`fail`). A report whose `head:` is not the branch's current logic head is
**stale and counts as missing**, which is what makes the gates re-run after a fix
and *not* re-run after a journal or report commit. `verdict: fail` iff a
criterion is "not met" or a finding is blocking; "cannot verify from diff" and
"needs human verification" travel to the dossier instead.

**RULE: When you change the two machine lines, the verdict vocabulary or the
report's file naming, update `references/templates/report.md`, the **four**
gate agents (plan-compliance, spec-coverage, security **and** integration) and
`references/cycle-dispatch.md` in the same commit.** Reports are numbered
`reports/<gate>-<episode>-<round>.md` and never overwritten: the round
counter is derived from those filenames.

**Evidence line numbers are the post-change source's, never the patch
file's (TP-0039).** The diff reaches a gate as a *file*, so the numbers
nearest to hand are positions inside `.tsf-tmp/pr-diff.patch` — and that is
what the first run committed and linked from the pull request as evidence
(`slugify.ts:98-131` for a 45-line file). The rule is stated **verbatim and
byte-identically** in all four gate agents and in `report.md`'s `# Evidence`
section; change it in one and you change it in all five. The dispatcher
cannot catch a bad citation — invariant 3 stops it reading past the two
machine lines — so the agents' prompts are the only place this can be fixed.

## tsf: fix mode is entered from the reports, never from a label (TP-0034b)

When a gate fails, the ticket **stays** `tsf:verify` and the dispatcher dispatches
`tsf:implement` in `mode: fix` with the failing report paths. There is no
`tsf:fix` label and there must never be one: the reports on the branch are the
state. Both counters are read from disk, never from conversation — the **episode**
from the journal's last `- Episode:` line, the **round** and the verify-fix
**attempt** from the report filenames — because filenames alone cannot tell
"episode 1, attempt 3" from "episode 2, attempt 1".

**RULE: A fix-mode or verify-fix return to `tsf:verify` stays inside the current
episode; only implement, rework **and a resume** open a new one. When you change
the bounds, the counters or where they are read from, update
`references/cycle-dispatch.md`, `references/templates/journal-entry.md` and
`plugins/tsf/README.md` together.** The resume case (TP-0036) is not an
exception to be tidied away: a ticket parked at `tsf:verify` was very likely
parked by an exhausted bound, and resuming it into the same episode would
re-park it on its first cycle back.

## tsf: the environment contract's cadence (TP-0034b)

`prepare` runs every cycle. `env_up` runs in every implementation-flavored cycle
and must therefore be idempotent. `env_reset` runs **on ticket switch** — the
signal is the branch checked out *before* `prepare`, compared with the ticket's
branch; nothing else is remembered between cycles. `env_check` runs before
implementation when the project registered one. A non-zero exit from any of them
parks the ticket `tsf:needs-human` rather than letting an agent flail against a
broken stack.

**Every contract script and the project's `verify` run with the Bash tool's
maximum timeout**, with output redirected to a file before it is read (TP-0036).
The default is two minutes, which a real suite outlives; a command that reaches
its timeout is moved to the background — which the cycle's foreground
requirement forbids — or meets an outcome Claude Code does not document. The
preflight enforces `BASH_DEFAULT_TIMEOUT_MS` as a runner requirement, beside
`CLAUDE_CODE_DISABLE_BACKGROUND_TASKS`. The redirect is not tidiness: a
**failing** command returns only a truncated excerpt with no file path.

**RULE: The cadence lives in `commands/cycle.md` Step 4 and is described in
`templates/tsf/scripts/*` and `plugins/tsf/README.md`; change it in all three in
the same commit.** Never replace the branch comparison with a marker file:
`prepare`'s `git clean -fd` deletes untracked files by design.

**`verify` itself is skipped when CI already answered for the same commit
(TP-0039).** In verification mode `local`, a scan reporting `ci: success` on
a `pr_head:` equal to `git rev-parse HEAD` **after** prepare is the local
run's verdict — same commit, same suite, since the contract registers
`verify` as the command CI runs. The equality is measured after prepare and
never against the scan alone (the scan ran at Step 2; a push since then must
run the suite), and no `checks:` test is added — `ci: success` already
implies at least one required run. The skip lands **on** row 6's green
branch, not past it: that branch also extracts the criteria and dispatches
`tsf:manual-verify`.

## tsf: the logic head and the PR diff are `diff.sh`'s job (TP-0034b)

DESIGN.md §3.5 defines both; `plugins/tsf/scripts/diff.sh` is the only place that
computes them. The PR diff is `git diff <base>...HEAD -- . ':(exclude)thoughts/'`
written to an **untracked file inside the clone** that the next `prepare` run
deletes — computed locally because the REST diff is capped at 300 files, 20,000
lines and 1 MB with undocumented behaviour above them. The logic head is
`git rev-list -1 HEAD -- . ':(exclude)thoughts/'`, and approval validity is
`git merge-base --is-ancestor` (reachability, never mere existence — the
`baseline.sh`/TP-0030 lesson).

**RULE: Never compose a raw `git diff`, `git rev-list` or `git merge-base` in
command or agent prose, and never fetch the diff over REST. No base commit is
recorded anywhere.** The gates receive the diff **by path**; the dispatcher never
reads it (invariant 3).

## tsf: the gates are read-only by configuration (TP-0034b)

`tools: Read, Grep, Glob` — no `Bash`, no `Write`, no `Agent`. That is what makes
the starvation contract enforceable rather than a matter of prompt discipline:
a gate cannot run `git`, cannot post, and cannot edit, even if its reasoning
drifts. Each gate's payload is exactly its §11.2 inputs and nothing else —
plan-compliance gets the per-increment criteria, spec-coverage the spec's text,
security only the diff — so none of them ever sees the reasoning that produced
the code.

**RULE: Never add a tool to a gate's frontmatter, and never widen a gate's
payload to include the plan's prose, the research, the journal or another gate's
report.** The dossier agent is the deliberate opposite — it reads everything,
because honest synthesis needs it.

## tsf: the agent pins and inline workers are policy (TP-0034a)

The factory loop runs unattended, so — as with tle (TP-0029) — its cost is a property
of the plugin: `tsf:triage` and `tsf:research` pin `model: sonnet`, `tsf:plan` pins
`model: opus`. Aliases only, never model IDs, never `inherit`, and no `model:` on any
tsf command. Workers carry the allowlist `tools: Read, Write, Edit, Grep, Glob, Bash`
**without `Agent`**: each step works inline in its own fresh context (DESIGN.md §11),
and a nested dispatch would compound the foreground requirement the runner depends
on.

**RULE: Never tidy a pin to `inherit`, never add `Agent` to a worker's tools, and
prove a changed pin on a real dispatch** (validation does not read `model:` values —
see TP-0029's transcript runbook).

## tsf: the landing is a decision cycle plus a write-free merge cycle (TP-0034c)

DESIGN.md §9.3's landing spans **two** cycles, and the split is forced by the
ruleset rather than chosen: the required status check is evaluated on the pull
request's **head commit**, so any push — a journal entry included — makes the
head unchecked and the server refuses the merge. So the first cycle syncs,
gates, and records a landing decision entry naming the head CI must be green
on; the second cycle confirms and merges, and **writes nothing to the
repository at all** — no journal entry, no commit, no push, no comment. Its
only writes are GitHub writes: the merge, the state-label clear, and the branch
deletion.

That also makes the journal's last entry the signal for *which* cycle is
running: a landing **decision** entry — `step: landing` **with an `- Attempt:`
line**, the only shape that carries one — means the decision is recorded, so
the next cycle is the merge. The `- Attempt:` line is load-bearing (TP-0037): a
resume or park entry after a landing park also says `step: landing`, and keyed
on the heading alone a re-queued landing skipped its decision cycle — no sync,
no integration gate, no approval check — and merged whatever a human had pushed
meanwhile. The same line bounds the attempt count, which restarts at the newest
`tsf:landing` entry without one (the review entry or a resume).

**RULE: When you change the landing's steps, what the decision entry records
(its `- Attempt:` line included), or which of the two cycles performs a write,
update `commands/cycle.md`,
`references/cycle-dispatch.md` (row 12), `references/cycle-write-phase.md`,
`references/cycle-report.md` and `references/templates/journal-entry.md` in the
same commit.** Never let the merge cycle write to the branch "just this once":
that is the one change that silently breaks every landing.

**"Write-free" means the *repository* (TP-0039).** The merge cycle makes
five GitHub writes — the merge, the label clear, the two link rewrites and
the branch deletion — and they are all legal, because none of them moves the
pull request head. Do not conflate the two: the prohibition is on commits and
pushes, not on talking to GitHub.

## tsf: one landing in flight, picked from the scan alone (TP-0034c)

At most one `tsf:landing` ticket is actionable at a time (§5.2, §9.3), because
every landing makes the other approved pull requests out of date under the
strict up-to-date rule — a second sync would waste a CI run and void the first
decision.

The load-bearing detail is **where** this is decided: in `cycle.md`'s Step 3,
from the scan records only. No branch is checked out at that point, so the
journal cannot be consulted. The in-flight landing is therefore identified as
the `tsf:landing` ticket with the **oldest approval** (`review_ref:`), which is
equivalent because an approval does not move while its landing runs, and the
wait between the landing's two cycles is the scan's own `ci:` on the decided
head.

**RULE: Never "improve" this by reading the journal at pick time — it is not
available there. When you change the pick order or what makes a landing
actionable, update `commands/cycle.md` Step 3 and `references/cycle-dispatch.md`
row 12 in the same commit.**

## tsf: the CI workflow must not path-filter `thoughts/**` (TP-0034c)

A required status check that a path filter excludes never reports for a commit
that touches only filtered paths — GitHub leaves it "expected", and the merge
is blocked forever rather than skipped. The landing's decision commit touches
**only** `thoughts/`, so a project that path-filters its verification workflow
can never land anything.

This is a requirement tsf places on the consuming project, not something the
plugin can enforce, which is why it is printed in `/tsf:init`'s ruleset
checklist and stated in the consumer README.

**The sanctioned way to make those commits cheap is the CI fast path**
(`templates/github/tsf-ci-fast-path.yml`, TP-0036): a **fragment** the project
pastes into the job that provides the required check, which inherits the parent
commit's concluded result when a push touches only `thoughts/` — and **runs the
full suite for every other parent state**, because at landing a
`cancel-in-progress` workflow cancels the first of the two pushes' runs and
inheriting `cancelled` would report a colour nobody tested. It reports the
check; a path filter does not. `/tsf:init` cannot verify a workflow's behaviour,
so it asks the user to confirm the fragment is installed.

**RULE: When you change what the landing commits, the ruleset checklist or the
fast path's three-way rule, keep `commands/init.md`,
`templates/github/tsf-ci-fast-path.yml`, `plugins/tsf/README.md` and DESIGN.md
§9.2/§12 saying the same thing.**

## tsf: the logic head's mechanical-merge exclusion spans a script and a trailer (TP-0034c)

DESIGN.md §3.5 excludes "mechanical sync merges" from the logic head but names
no mechanism, and the obvious one does not work: the server-side update-branch
merge commit is **authored by the identity that called the endpoint** — the
factory — and is indistinguishable by authorship from any ordinary factory
commit (verified 2026-09-19). Two discriminators do work, and `diff.sh
logic-head` uses both:

- **committer `GitHub <noreply@github.com>` (login `web-flow`) on a two-parent
  commit** — GitHub made it, so it is a sync merge;
- **the trailer `Tsf-Resolution: mechanical`** — the merge-resolver classified
  its own resolution. A resolution marked `logic`, or carrying no trailer at
  all, counts as the logic head: failing closed costs one avoidable
  re-approval, against silently landing unreviewed behaviour.

The walk is `git rev-list --first-parent`. That flag is load-bearing, not an
optimization: a sync merge makes the base branch's commits reachable from the
ticket branch, and without it the newest of *those* becomes the logic head —
invalidating the approval on every sync and defeating the exclusion entirely.

**RULE: `logic-head` feeds gate staleness (row 8), approval validity (row 10)
and the landing decision for EVERY ticket, not just landing ones — a change
here is never landing-local. When you change the exclusion rule or the trailer,
update `scripts/diff.sh`, `agents/merge-resolver.md` and
`references/templates/result-block.md` in the same commit.**

## tsf: the scan record is a machine contract (TP-0036)

`scripts/scan.sh` prints one record per ticket and `/tsf:cycle` Step 3 plus
`references/cycle-dispatch.md` are its only readers. Its **documentation is the
script's own header block** — there is no second copy — and it is as much a
contract as the result block or the gate report, which is exactly what slice 2
and slice 3 did not treat it as: fields were added in place, and one field was
left carrying two different types.

Two field rules are load-bearing and were paid for in defects:

- **`review_commit:` and `review_at:` are separate fields.** They answer
  different questions — approval validity is measured against the commit
  (`diff.sh ancestor`, §4 row 10) and landings are ordered by the timestamp
  (§9.3) — and the single overloaded `review_ref:` they replaced could serve
  only one, which is why the landing could not decide.
- **`ci:` and `checks:` are separate fields.** `ci: pending` with `checks: 0`
  means no required check exists for this head, which is what a merge conflict
  looks like (GitHub runs no `pull_request` workflow while one is open);
  `checks: 1` means a run is genuinely in flight. Collapsing them hides the
  conflict.

The **staleness rule lives in the scan, and applies to changes-requested
reviews only**: a CHANGES_REQUESTED review that is not newer than the factory's
last pull-request comment is reported as `review: none`, because GitHub keeps
one state per reviewer and it would otherwise stay actionable forever. An
**approval is never staled by age** — its guard is whether the logic head moved
past it. Do not "make this symmetric": the landing's own decision cycle posts a
pull-request comment, so a timestamp rule would stale the approval the landing
depends on.

**RULE: when you add, rename, retype or re-scope a record field — including
which states carry it — update `scripts/scan.sh`'s header, `commands/cycle.md`
Step 3 and `references/cycle-dispatch.md` in the same commit.** A state that
does not carry a field the row for it consumes is the defect class this rule
exists to stop.

## tsf: the plan is parsed by a script, never by the dispatcher (TP-0036)

`scripts/plan.sh` is the only thing that parses a plan. `check` validates it —
every increment carries a `**Verification:**` or `**Manual:**` field, increment
numbers are unique, every addendum names an increment that exists and restates
its fields — and `criteria` writes the numbered criteria and the manual items to
files. The dispatcher runs `check` when `tsf:plan` returns **and** when
`tsf:implement` returns (addenda are written then); a failure is an invalid
return, so a plan that does not parse never reaches the human's approval.

This exists because `cycle.md` invariant 3 forbids the dispatcher reading a
plan's or spec's body while five places told it to extract criteria verbatim.
The gates now receive **paths** — the criteria file, the spec, the diff — and
the criteria file is the only plan-derived input any gate gets, so the
starvation contract holds and plan-compliance still has something to judge.

**Fenced code blocks are stripped before any heading is matched.** A plan for a
project that documents markdown quotes headings that look exactly like the real
ones; tce's `stage.sh` established this against this repository's own corpus
(TP-0033), and the same lesson applies here.

**RULE: the increment and addendum shapes are a contract shared by
`scripts/plan.sh`, `references/templates/plan.md` and every agent that writes or
reads a plan (`agents/plan.md`, `agents/implement.md`, `agents/plan-compliance.md`,
`agents/manual-verify.md`). Rename a field or change a heading shape and you
change all of them in the same commit.** Never re-introduce verbatim criteria
into a spawn payload.

**The parser is liberal in shape and the template is not — and that asymmetry is
deliberate (TP-0043).** `plan.sh` accepts a field marker with or without a bullet
and with or without a qualifier inside the bold span, while
`references/templates/plan.md` keeps showing exactly one canonical form and never
lists the variants. A writing agent given one shape copies it; one given a list of
permitted shapes has been invited to choose. Variants arrive regardless — that is
what the tolerance absorbs — so they should arrive as drift the parser swallows,
not as options the contract endorses. **Never "reconcile" the two by documenting
the tolerated forms or by tightening the parser back to the template.**

**A field's text runs to the next field, bold bullet, heading or section — never
to the first blank line, and a field that states nothing is `invalid`.** The
truncation this replaced was silent and cost real verification: the first run's own
approved plan lost the command that verifies its increment 1 while `check`
reported `ok`, so the plan-compliance gate judged a criterion whose body had been
thrown away. The substance test therefore lives in the parser, which stamps each
`FIELD` record with one flag the validation and the extraction both read — so
there is **one** notion of "empty", not two that must agree. Never add a second
emptiness test in a reader, and never let `check` pass what `criteria` would emit
blank.

## tsf: implementation is batched; progress lives in the journal (TP-0036)

Fresh-mode implementation builds at most `implement_batch` increments per cycle
and the cycle pushes them, so a crash, a usage limit or a dead session costs one
batch rather than a whole plan — `prepare` discards only what was never pushed.
Rework and fix mode are one cycle each and are not batched.

The progress record is the journal's `- Increments: <built> of <total>` line on
`step: implement` entries; the ticket's **built set** is the union of those
lines since it last entered `tsf:implement`. It is read for two things: what the
next batch skips, and the **no-progress guard** — a cycle whose line adds
nothing new parks the ticket. Like every tsf counter, it is read from disk,
never from conversation.

Two consequences that are easy to break:

- **The pull request opens only on the last batch** (the return whose
  `next-step:` is `verify`), and intermediate batches post **no** issue comment —
  a batched implementation is one step over several cycles, and §10 gives a step
  one comment. The agent still returns a `tsf-comment`, because the parsing
  rules require one; the write phase simply does not post it. That last batch
  is also the one that writes `pr-body.md` (next section).
- **`result-block.md` carries a second `implement | continued` row**
  (`tsf:implement` / `implement`) that only fresh mode may use.

**RULE: change the batching, the `- Increments:` line or the no-progress guard
and you update `agents/implement.md`, `references/templates/journal-entry.md`,
`references/templates/result-block.md`, `references/cycle-dispatch.md` row 5 and
`references/cycle-write-phase.md` in the same commit.**

## tsf: the pull request's text is an agent artifact (TP-0037)

Invariant 3 of `/tsf:cycle` forbids the dispatcher reading a spec, plan,
dossier or pull-request body and writing artifact content — and the pull
request's title and body are made of the spec's title and outcome and the
plan's decisions. So the text is written by agents and reaches GitHub **by
path**, exactly like the diff, the criteria and the review brief:

- **One file, one shape.** `thoughts/factory/GH-<n>/pr-body.md`, committed on
  the ticket branch: the title on line 1, an empty line 2, the body from
  line 3. It is committed rather than untracked so it survives a cycle that
  dies between the push and `pr-create`, and so the dossier agent has
  something to correct.
- **Writers:** the implement agent's **final fresh batch** writes it (and
  `/tsf:cycle` Step 6 treats that return as invalid without it); the dossier
  agent rewrites it when the live pull request does not match the template and
  says which field in the result block's `pr-fix:`.
- **Scripts:** `gh-write.sh pr-create`, `pr-edit --field title|body|both` and
  `merge` take `--pr-file` and split it themselves; `gh-read.sh pr --out`
  writes the **live** pull request in the same shape, for the dossier's
  validation and for the squash commit — so the live text and the committed
  file compare line by line, and the dispatcher never holds either.
- **The landing refusal** is written by the dossier agent too (`mode: refusal`,
  `cause:`), dispatched in the decision cycle; the dispatcher posts it.

**RULE: when you change the file's name or shape, `--pr-file`/`--field`/`--out`,
`pr-fix:` or who writes the file, update `references/templates/pr-body.md`,
`scripts/gh-write.sh`, `scripts/gh-read.sh`, `agents/implement.md`,
`agents/dossier.md`, `references/templates/result-block.md`,
`references/cycle-write-phase.md`, `references/cycle-dispatch.md` (rows 9 and
12) and `commands/cycle.md` (invariant 3, Step 6) in the same commit.** Never
reintroduce a `--title`/`--body-file` pair composed by the dispatcher, and
never pass pull-request text in a spawn payload.

## `/tce:list` splits enumeration from derivation (TP-0033)

`/tce:list` prints one table row per ticket combining the backend's status with
the tce stage. It is built on a seam that must not be collapsed:

- **Enumeration is backend-specific** and comes from the project's
  `.claude/tce/tickets.md` — the `## Listing tickets` section (how to enumerate,
  where complexity and priority live) plus the terminal statuses named in
  `## Status / completion`. A GitHub backend enumerates with `gh issue list`, a
  tmt one with a directory glob; **no shipped script can do this** without
  hardcoding one backend.
- **Derivation is backend-independent** and lives in
  `plugins/tce/scripts/stage.sh`, which never reads tce config and receives
  ticket IDs as arguments — the `branch.sh` division of labour. It maps IDs onto
  `thoughts/` documents and derives implementation progress from the plan.

`stage.sh`'s six-line record (the `intent:` line appended last) and its `source: log | sidecar | unknown |
no-plan` enum are a **machine contract** that `list.md` parses. Three derivation
rules are load-bearing, each established against this repo's own corpus rather
than assumed:

- **Fenced code blocks are stripped before any heading is matched.** Plans in a
  plugin repo quote the plugin's own markdown, so in-fence `## Phase N:` and
  `## Implementation Closeout` headings are real, confirmed false positives.
- **Completion is never derived from success-criteria checkboxes.** Completed
  plans routinely leave Manual Verification items unticked (they are ticked only
  on human confirmation), and nine fully-implemented plans here have zero ticked
  boxes.
- **The `sidecar` source is approximate by nature** — the legacy `.status.md`
  format was never standardized and took five distinct done-marker shapes. The
  command must present it as approximate (`~n/m`), never as exact.

IDs are matched as **delimited segments** (`-<id>-` or `-<id>.md`), deliberately
stricter than `ticket.sh`'s substring match, so an epic cannot claim its
sub-tickets' documents. Do not "simplify" the two into one matcher.

**RULE: When you change `stage.sh`'s record format, its `source:` vocabulary or
its derivation rules, update `list.md` in the same commit; when you change the
`## Listing tickets` section's shape or sub-fields, update the template,
`init.md`'s Phase 4 fill + Idempotency bullet, `refresh.md`'s factual list and
`plugins/tce/README.md` together** (the refresh-tracks-init rule applied to the
adapter). `/tce:list` is not part of the ticket→research→plan→implement chain, so
the loop span does not reach it, and it has no dialog site, so it
carries no copy of the AskUserQuestion block.

One output constraint is a platform fact, not taste: Claude Code's renderer lays
markdown tables out itself (so cells are never hand-padded), but **collapses a
table that exceeds the terminal width into stacked key/value cards**, which
destroys the skimmability the command exists for. That is why titles are
truncated and cells stay to a word or two — and why emoji-presentation glyphs
(`✅`) are banned in cells while `✓` (U+2713, Neutral width) is used instead.

## Consuming commands must re-read their input context documents (TP-0013)

The tce workflow is a chain — `/tce:ticket` → `/tce:intent` → `/tce:research` →
`/tce:plan` → `/tce:implement` (plus `/tce:review`, and `/tce:quickfix` / `/tce:work`
running several steps in one session). Each step produces a **context document** (the ticket, the intent, the
research doc, the plan doc) that later steps consume. When a later step runs in the **same
conversation** as an earlier one — most acutely when one command runs several steps — the model is
tempted to lean on what is already in the conversation history instead of freshly
reading those documents, which lets the relevant content drift to the back of its
attention.

**RULE: Every consuming command (`review`, `intent`) and every step agent
(`researcher`, `planner`, `plan-challenger`, `implementer`, `verifier`, `presenter`) must instruct an explicit, unconditional, full re-read of its input context
documents in chain order (ticket → intent, if one exists → research → plan) on every invocation or dispatch — even when a
document already appears earlier in the conversation or was produced by an earlier step
in the same session, and even when a resumed agent read it before. When you add or edit such a command or agent, or change which documents it
consumes, keep that ordered re-read instruction intact in the same commit.** Since
TP-0045c the step commands (`research`, `plan`, `implement`, `quickfix`, `work`)
are orchestrators: they pass paths and read only the ticket (ticketless: the
intent), never the research's or the plan's body, by `work-loop.md`'s invariant —
so the re-read is implemented once, in the agents. A ticketless payload
(`ticket: none`) skips the ticket and starts the chain at the intent. This is distinct from — and must
**not** weaken — the separate "do **not** re-read **source files** the research already
covers" guidance in `planner.md`/`implementer.md`: that concerns the underlying code, this
concerns the workflow documents. The motivation mirrors the "Core design rule" above —
commands load the context that matters from files at runtime, never from fading
conversation state.
`/tce:intent` is a consumer too: it re-reads the ticket and any existing intent
fully before drafting.

## `/tce:refresh` re-analysis must track `/tce:init`'s analysis

`/tce:refresh` (reconcile `.claude/tce/profile.md` and the `tickets.md` backend adapter
with the actual repo) re-implements the same project analysis `/tce:init` Phase 1 performs
— stack/tooling, the build/test/lint commands, the code map, and the ticket-system adapter
— described **in its own words** rather than shared at runtime (commands don't read each
other's markdown). The two descriptions can silently drift.

**RULE: When you change what `/tce:init` Phase 1 detects, or how it fills profile.md's
factual sections (Tech stack, Commands, Code map) or the `tickets.md` backend adapter,
update `/tce:refresh`'s Phase 1 in the same commit — and vice versa.** `/tce:refresh` also
maintains the `tce-config-version` marker the same way init does (see "Migrations & version
markers"). It reconciles existing config but does **not** define new *required* config
(that's init's Idempotency upgrade list), so it needs no upgrade-list entry. Note the
drift *detection* that recommends `/tce:refresh` lives in the `researcher` agent
(surfaced by `work-loop.md` Step 5 for every lane that researches); `/tce:refresh` itself is the *fix*.

The **standing-rule catch-up** (TP-0048) is the second analysis the two commands share in
their own words: `/tce:refresh` Phase 4 runs it every time, `/tce:init` once, in its 1.8.0
Idempotency bullet. Both dispatch `tce:thoughts-analyzer` over the `## Decisions` sections
of every intent and plan (fenced code ignored), keep what two or more tickets decided the
same way (counted once per ticket), drop what is already stated, ask by number in prose and
write exactly as the step loop does. It is refresh's one reach into `thoughts/`, and it only
reads there. **Change the clustering rule or the writes in one and you change the other.**

## The AskUserQuestion guidelines block is duplicated — keep the copies identical

The `### AskUserQuestion dialog guidelines` block (dialog copy rules: intro text
above the dialog, recommended-first with reasoning in the description, tool limits,
plain text only) is deliberately duplicated **byte-identically** in eight places: the
eight commands with dialog sites of their own — `plugins/tce/commands/{init,
refresh,ticket}.md`, `plugins/tmt/commands/{init,update}.md`,
`plugins/tle/commands/define.md` and `plugins/tsf/commands/{init,spec}.md`.
(Duplication instead of a shared reference file because cross-plugin references are
forbidden — five of the eight copies are tmt's, tle's and tsf's — and because the guidelines
govern every dialog site throughout a command body rather than one moment of use, which
is what point-of-use reference files are for. See the core design rule.
`work-loop.md` and `intent.md` carried copies until TP-0048, which made every
question of the step loop and of `/tce:intent` a prose question; each now has a
short "Asking in prose" section instead, which is not part of this rule.)

**RULE: When you edit the block in one file, update all eight copies in the same
commit.** Verify by extracting each block (heading through its last bullet) and
diffing. Related: the verbatim dialog copy in `tce/init.md` (ticket-system + policy
dialogs) and `tmt/init.md` (prefix dialog) is part of the commands' contract —
wording changes go through normal commits/review and are never improvised at
runtime (TP-0001).

## The ticket-sufficiency criteria have two copies — keep the three-part test in sync (TP-0022)

The three-part ticket-sufficiency test — **scope determinable, outcome
observable, at least one concrete anchor into the system** — appears in two
places, each in a different register by design:

- `plugins/tce/templates/tce/tickets.md` ("What tce needs from a ticket") — the
  **canonical** copy: the consumer-facing contract and the fullest statement.
  Conflicts resolve toward it.
- `plugins/tce/commands/intent.md` ("Sufficiency test") — the operational copy,
  **applied with the human** as the first step of the dialogue (TP-0045a), and
  autonomously by its `--autonomous` mode, which names the failed criterion in
  its `insufficient:` return (TP-0045c).

`work.md` carried a one-line copy until TP-0045b and `research.md` its own
"Ticket Sufficiency Check" until TP-0045c. Neither applies the test any more:
every step command refuses to run without an intent, so the test has always
been applied before it starts.

Unlike the AskUserQuestion block above, these copies are **not byte-identical**:
`tickets.md` is descriptive prose and `intent.md` an operational check, so
demanding identity would fight their registers. What must stay in
sync is the **substance** — the three criteria, their meaning, and any
category-level example (an anchor *kind*, a "not required" item). Per-copy
wording and register may differ.

**RULE: When you change the three-part sufficiency test — add, remove, or
redefine a criterion, or change a category-level example (an anchor kind, a "not
required" item) — update both copies in the same commit, reconciling the
substance toward the canonical `tickets.md` copy.** Purely stylistic or register wording
(criterion labels, qualifiers, punctuation) is exempt. This is a semantic-mirror
rule (like the TP-0013 re-read rule), not the byte-identical AskUserQuestion rule
above. Verify by reading the two passages and confirming their criteria and
example sets agree in substance.

## Testing changes

- **Manifests:** `claude plugin validate .` (marketplace) and
  `claude plugin validate ./plugins/tce` / `./plugins/tmt` / `./plugins/tle` /
  `./plugins/tsf` (each plugin).
- **Scripts:** create a throwaway project dir with `.claude/tmt/config`
  (`TICKET_PREFIX=FAKE`) and `thoughts/shared/tickets/`, then run e.g.
  `CLAUDE_PROJECT_DIR=/tmp/fakeproj plugins/tmt/scripts/next-ticket.sh`. The hook
  scripts take their JSON on stdin (`echo '{"tool_input":{...}}' | …`).
- **End to end:** `/plugin marketplace add .` then `/plugin install tmt@toby-plugins`
  and `/plugin install tce@toby-plugins` in a scratch project, run `/tmt:init` +
  `/tce:init`, and exercise the commands. (Reverts: uninstall + `marketplace remove`.)
  For tle, `/plugin install tle@toby-plugins` in a **scratch greenfield app project**
  that already boots and runs tests (not this repo — see the intro), then
  `/tle:define` → paste the `/goal` condition → `/tle:run <goal-file>` and let it
  advance a few iterations.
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
- **tsf scripts:** the REST scripts take every value as an argument, so they run
  directly against a **scratch GitHub repository**; for logic that must not touch
  GitHub, put a fake `gh` first on `PATH` that answers with a status line,
  `X-GitHub-Request-Id` headers and a JSON body (a missing header block is how a
  proxy denial looks). `prepare.sh` is testable against a local bare remote.
- **tsf end to end:** a scratch project with a real GitHub repository and a
  **second GitHub account** as the factory identity (write collaborator, its token
  as `GH_TOKEN`). In your own working copy: `/tsf:init`, commit, `/tsf:spec`. In a
  **separate clone** with `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1`,
  `BASH_DEFAULT_TIMEOUT_MS=600000` and the factory `GH_TOKEN` exported, started
  with `--dangerously-skip-permissions` inside a sandbox (the dispatcher needs
  it, not just the agents): `/tsf:cycle` once, then `/loop /tsf:cycle`, replying
  on the issue as yourself.

## Releasing

Bump `version` in **both** the plugin's `.claude-plugin/plugin.json` and the matching
entry in `.claude-plugin/marketplace.json`, then `claude plugin tag ./plugins/<name>`
to create the `<name>--v<version>` git tag. Each plugin is versioned and tagged
independently. Consumers pick up the new version with
`/plugin marketplace update toby-plugins`.

**The human creates the tag, outside the sandbox — the agent never does.**
Agent sessions here run in a nono sandbox that signs commits with an agent key
through `GIT_CONFIG_GLOBAL`. `claude plugin tag` strips that variable from the
`git` it spawns and reads the signing key from `~/.gitconfig` only (repo-local
config is ignored too), so inside the sandbox it fails on the personal key the
sandbox denies — and no nono profile change can fix that without exposing the
personal key (investigated 2026-10-28). An unsigned tag is not an acceptable
fallback. So the agent bumps and commits, runs
`claude plugin tag --dry-run ./plugins/<name>` (it validates `plugin.json`
against the marketplace entry and needs no signing), and then **hands the human
the exact command**: `claude plugin tag ./plugins/<name>` when the bump commit
is HEAD, otherwise `git tag -s <name>--v<version> <sha> -m "<name> <version>"`
on the bump commit (`claude plugin tag` can only ever tag HEAD). A plan's
release phase records the tag as handed over, not as created.

**Tagging is part of the release, not an afterthought.** A version bump
committed without its tag is an incomplete release — and it is the step that
actually gets forgotten: tsf's `0.1.0` and `0.2.0` and tle's `1.0.0` all
shipped untagged and had to be backfilled later. So the hand-over happens in
the same session as the bump, and the release is done only when the human
confirms the tag exists (`git tag --list '<name>--v*'`; `git tag -v <tag>` for
the signature).

**Versioning convention:** every plugin in this marketplace starts at `1.0.0` (tce
did; new plugins follow suit). One exception: a plugin whose first release is
**staged across several tickets** and listed in the marketplace before it is
complete carries `0.x` versions, one bump per stage, and reaches `1.0.0` with
the stage that completes it (tsf: `0.1.0` → `0.2.0` → `1.0.0`, DESIGN.md §12).
A consumer must be able to tell which stage they have, and each stage must be a
version change `/plugin marketplace update` notices.

## Conventions

- **Always work on `main`** — this project uses no branching or PR strategy.
  Commit directly to `main`; do not create feature branches or open PRs.
- Commits: concise, conventional commits, what-not-how.
- Don't auto-push; the human decides when to push.
- Markdown-heavy repo — when editing a command, preserve its existing structure and
  altitude; most commands are long prompts and small surgical edits are safer than
  rewrites.

## Standing rules

- A plugin release with new behaviour is a minor version bump, and one that only fixes defects is a patch.
- The release phase is the plan's last phase and runs after verification, so the tag lands on verified code.
- Test plugin behaviour in a scratch project started with `--plugin-dir` and `--setting-sources project`, so your own settings cannot hide a miss.
- An artifact is judged or presented by a fresh-context agent, never by the context that wrote it.
- Keep exactly one copy of each dialog and one site per check, and have other callers reuse it.
- Prefer the solution that leaves existing machine contracts unchanged (`stage.sh`, `list.md`, the log format, payload fields).
