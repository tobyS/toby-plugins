# toby-plugins marketplace — repository instructions

This repository is the **`toby-plugins` marketplace**, a monorepo whose plugins live
under `plugins/`. There are five plugins: **`tce`** — the context-engineering workflow
you install into other projects — **`tos`** (Toby One Shot) — tce's free-form
counterpart: one command that hands the agent a task and fixes only the project's
rules, a plan on disk and a mandatory independent review — **`tmt`** (Toby Markdown Tickets) — a
lightweight markdown ticket tracker that works standalone and is tce's native ticket
backend — **`tle`** (Toby Loop Engineering) — an autonomous convergence loop that
drives a greenfield project toward a machine-checkable goal — and **`tsf`** (Toby
Software Factory) — an agentic factory that works a GitHub-issue backlog one step per
cycle, with async human gates on the issue (released in slices: `0.x`, see
`plugins/tsf/DESIGN.md`). (Marketplace = `toby-plugins`; plugins = `tce`, `tos`, `tmt`, `tle`,
`tsf`; keep the names distinct.) When you work
here, you are developing the marketplace and its plugins — and the repo **dogfoods tce
and tmt**: tickets are tmt tickets (prefix `TP`) in `thoughts/shared/tickets/`, and the
tce workflow applies (`.claude/tce/` + `.claude/tmt/` are this project's own config).

**tle is deliberately not dogfooded here.** It targets greenfield app projects with a
boot command and a test suite, not a markdown plugin monorepo with no runtime — and it
is the opposite trade-off from tce (autonomous convergence versus human-gated context
engineering). Never wire tle into this repo's own workflow; develop it here, use it
elsewhere.

**tos shares tce's project config and document folders**, so `/tos:do` works in this
repo as it stands (no `/tos:init` needed). A ticket is worked by tce or by tos, not
by both in turn — except that tos may pick up what tce started.

**tsf is not dogfooded here either.** It targets projects whose backlog is GitHub
issues, with a dedicated factory clone, a second GitHub account as the factory
identity and a project-provided environment contract; this repo's tickets are tmt
tickets. A project is on tce or on tsf for its ticket work, never both.

The root `README.md` documents the **marketplace** (how to add it, the plugin
catalog, repo layout, release flow). For what each plugin is and how it's consumed,
see `plugins/tce/README.md`, `plugins/tos/README.md`, `plugins/tmt/README.md`,
`plugins/tle/README.md` and `plugins/tsf/README.md`.

## Where the rules live

This file holds what applies to every plugin. Each plugin's own rules are
path-scoped rules files under `.claude/rules/`: Claude Code loads a file the
first time a session or an agent reads, writes or edits a file matching its
`paths:` frontmatter. So open a file of the plugin you are about to change
before you plan the change — its rules arrive with it.

| File | Loads for | Holds |
|------|-----------|-------|
| `.claude/rules/tce/overview.md` | `plugins/tce/`, `evals/` | tce's layout, its invocation classification, testing (real-run checks, the eval suite) |
| `.claude/rules/tce/step-loop.md` | `plugins/tce/` | the plan-compliance gate, the intent, the step commands as orchestrators and their six spans, the re-read rule, the sufficiency test's two copies |
| `.claude/rules/tce/project-config.md` | `plugins/tce/` | the `/tce:init` nudge, the branch convention, the agreed profile sections and standing rules, refresh-tracks-init, `/tce:list` |
| `.claude/rules/tce-tmt.md` | `plugins/tce/`, `plugins/tmt/` | what the two share: per-project config versus `userConfig`, migrations and version markers |
| `.claude/rules/tmt.md` | `plugins/tmt/` | tmt's layout |
| `.claude/rules/tos.md` | `plugins/tos/` | tos's layout, the minimal-text rule, its use of tce's config, its invocation classification |
| `.claude/rules/tle.md` | `plugins/tle/` | tle's layout, the engine model, the verdict vector, the model pins, its invocation classification |
| `.claude/rules/tsf/dispatcher.md` | `plugins/tsf/` | tsf's layout, the dispatcher's GitHub writes, the environment contract, fix mode, the gates, the pins, the landing, its invocation classification, testing |
| `.claude/rules/tsf/contracts.md` | `plugins/tsf/` | tsf's machine contracts: result block, journal, gate report, scan record, plan parser, batching, pull-request text |

- **Plugin files cite a rule as "the CLAUDE.md rule "<heading>"".** The
  headings are unchanged; the rule now sits in that plugin's file in the
  table above.
- **A rules file that loads on demand is cut off after 40,000 characters**
  (`wc -m`; Claude receives only the start of a longer one). Keep every file
  well below that, and start another file in the plugin's folder rather than
  growing one past it.
- **A new rule goes into the file of the plugin it governs**, with a row here
  when it is a new file. A rule that spans every plugin stays in this file;
  one that spans two gets a file scoped to both, like `tce-tmt.md`.

## Layout

```
.claude-plugin/marketplace.json # the marketplace (name: toby-plugins) — lists plugins by relative source
.claude/rules/                  # each plugin's repository rules, path-scoped — "Where the rules live"
plugins/tce/                    # the tce plugin (CLAUDE_PLUGIN_ROOT points here once installed)
plugins/tos/                    # the tos plugin (Toby One Shot)
plugins/tmt/                    # the tmt plugin
plugins/tle/                    # the tle plugin (Toby Loop Engineering)
plugins/tsf/                    # the tsf plugin (Toby Software Factory)
evals/                          # tce's eval suite (not shipped) — .claude/rules/tce/overview.md
```

Each plugin's own tree is in its rules file.

To add another plugin: create `plugins/<name>/` (with its own `.claude-plugin/plugin.json`)
and add an entry to `.claude-plugin/marketplace.json` with `source: "./plugins/<name>"`,
and give it a rules file under `.claude/rules/` with a row in the table above.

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
  TP-0013 rules (`.claude/rules/tce/step-loop.md`) apply to it. Unlike `templates/`, reference files are never
  copied into consuming projects.
- **Scripts must not assume their own location maps to the project.** Use the helpers
  in each plugin's `scripts/lib.sh`: `tce_project_root` / `tmt_project_root`
  (`CLAUDE_PROJECT_DIR` or `$PWD`) and `tmt_ticket_prefix` (reads `.claude/tmt/config`,
  with a legacy fallback to `.claude/tce/config` from tce ≤1.x). tmt hook scripts
  no-op silently when no prefix is configured; user-invoked scripts error and point to
  `/tmt:init`.

## Invocation control: `disable-model-invocation` must respect the delegation graph (TP-0017)

`disable-model-invocation: true` blocks Skill-tool invocation **entirely** (not just
spontaneous model triggering) and removes the command's description from Claude's
context. Every plugin's commands are therefore classified, and each plugin's rules
file carries its own classification: `.claude/rules/tce/overview.md` (tmt's
`/tmt:list` is covered there), `.claude/rules/tos.md`, `.claude/rules/tle.md` and
`.claude/rules/tsf/dispatcher.md`.

Side effects of the flag to keep in mind: a flagged command also cannot be preloaded
into subagents or fired by a scheduled task's prompt; user invocation (`/tce:…`) is
unaffected. **When adding a command or a new delegation edge (a command instructing
"invoke the X skill" or "use the /tce:X command"), re-derive this classification** —
flagging a delegation target breaks its callers at runtime with no validation-time
error.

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

## Testing changes

- **Manifests:** `claude plugin validate .` (marketplace) and
  `claude plugin validate ./plugins/tce` / `./plugins/tos` / `./plugins/tmt` /
  `./plugins/tle` / `./plugins/tsf` (each plugin).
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
- **Per plugin:** tce's interactive real-run checks and its eval suite are in
  `.claude/rules/tce/overview.md`; tsf's script and end-to-end tests in
  `.claude/rules/tsf/dispatcher.md`.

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
- A check that guards quality rather than safety warns and lets the run continue instead of refusing.
- Documents written by an older tce version keep working without a re-run.
- An init Idempotency entry is added only when a release changes what the project config must contain.
- Several small related items are handled in one ticket rather than one ticket each.
- A shipped script documents its stdout contract in its header comment and exits 0 for every reported outcome.
- A claim about platform behaviour carries the date or version it was verified on.
- A recorded measurement states how it was produced and what it does not cover.
- A runtime reference file opens with an HTML comment naming who reads it and when, its same-commit span and its contents.
