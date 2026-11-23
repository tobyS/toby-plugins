---
paths:
  - "plugins/tce/**"
---

# tce — init, the profile's agreed sections, refresh and list

Part of this repository's instructions; the cross-plugin rules and the list of
rules files are in the root `CLAUDE.md` ("Where the rules live"). tce's other
rules are in `overview.md` and `step-loop.md` next to this file, and in
`../tce-tmt.md`.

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
- **`userConfig` enable-time greeting** (`show_setup_reminders`, in `.claude/rules/tce-tmt.md`) — fires once when
  the plugin is enabled, the actual post-install moment.

A hook **cannot execute a slash command** — it only injects context — so both mechanisms
*advise/offer*; `/tce:init` still runs interactively (and `init.md` asks before writing
files). If you change the intro/advice wording, update it in `check-init.sh` (both
heredocs), the `userConfig` `description`, and `plugins/tce/README.md` together so they
don't drift.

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
- `plugins/tce/commands/commit.md` — `check` as pre-commit item d) (the last of four since TP-0049c removed the
  items that ran tests, typecheck and lint); warns and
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

## Agreed profile sections: Delivery, Reader and Presentation follow the branch-convention lifecycle (TP-0045a, TP-0048)

`profile.md`'s `## Delivery` (**Direct** — the default — or **Pull request**,
which requires Branch per ticket and reuses its base branch and remote),
`## Reader` (**Not described** — the default — or **Described:** the reader's
fluency) and `## Presentation` (**Full** — the default — **Compact**, or
**Custom** from init's Guided interview; each preset a full set of
sub-fields: Questions, Plan stop, Line budget, Intent / Plan / Dossier shows,
Sample, Formatting) are agreed at `/tce:init`, preserved as hand-authored by
`/tce:refresh`, and absent by default. Readers since 1.4.0: `## Reader` →
`intent.md`, and the planner (questions), the step commands' stop
messages and the verifier's dossier; `## Delivery` → `work-loop.md`'s Step 10
(`/tce:work` and `/tce:quickfix` deliver; `/tce:implement` records
`undelivered:` under Pull request). Readers since 1.8.0: `## Presentation` →
the `presenter` agent (plan brief and delta, dossier summary, intent summary),
the plan challenger's brief check (the line budget), and the questions of
`work-loop.md` and `intent.md` (the Questions line). Since TP-0049b the step
loop reads one sub-field itself: **Plan stop** (`work-loop.md` Step 6
point 5, listed among `work-dispatch.md`'s signals) — `always` (Full) stops
a run for approval at a plan without open questions, `questions only`
(Compact, and Custom unless the user says otherwise) lets it go on, and a
free-text reply is then folded in by `mode: answer` instead of getting a
delta. A plan's questions stop the run under either value, and
`/tce:quickfix` never stops for approval whatever the line says.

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
Full bullet updates that copy and `agents/presenter.md` too. A missing
**Plan stop** line means `always`, in a profile without the section and in
a section filled before the line existed alike — never derive it from the
preset's name, which would change a project's behaviour without a config
change; a change to the line's values or its fallback updates
`references/work-loop.md` (Step 6), `references/work-dispatch.md` (signals)
and the `/tce:plan` lane with the lifecycle files. Its Idempotency bullet
keys on the missing sub-field and names tce 1.9.0, the release that shipped
the line (TP-0049c); a profile stamped 1.8.0 or older makes init walk it.

**Standing rules (TP-0048) are a fourth hand-authored section plus one
sanctioned `CLAUDE.md` edit.** The researcher lists **practice candidates**
(`## Practice candidates` in `references/research-document-template.md`:
a decision two or more tickets made the same way, counted once per ticket,
or a convention seen in two or more places, fenced code ignored); the
`presenter` lists the ones not yet recorded as the closing practices block of
the dossier summary, at the end of the run (TP-0049b — until then the planner
asked them as a closing `Practices` question, which would stop a run that has
nothing else to ask); the human replies with numbers, and the
**orchestrator** — never an agent — writes the reply, or nothing when there
is none: accepted rules as one
line each under `## Standing rules` at the end of the consuming project's
`CLAUDE.md`, declined ones under `profile.md`'s `## Declined standing rules`
(template default `None yet.`; written by the loop and `/tce:refresh`'s
catch-up, preserved by refresh, never filled by init). That append is the
only `CLAUDE.md` write a tce run makes, and only for the numbers the human
named — never reword, reorder or remove a line there, and never write a
rule nobody accepted. The researcher omits whatever `CLAUDE.md`,
`## Conventions` or the declined list already states, which is what keeps a
rule from being proposed twice. **RULE: change the candidate format, the
practices block or where the two lists live and you update the research
template, `agents/researcher.md`, `agents/presenter.md`,
`references/work-brief.md` (the practices block), `references/work-loop.md`
("Standing rules" after Step 12, and Step 11's presenter dispatch),
`references/work-dispatch.md` (the presenter's `research:` on `dossier`),
`commands/refresh.md` (Phase 4), `commands/init.md` (the 1.8.0 bullet), the
profile template and `plugins/tce/README.md` together.**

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
