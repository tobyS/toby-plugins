---
paths:
  - "plugins/tce/**"
  - "plugins/tmt/**"
---

# tce and tmt — shared project config and migrations

Part of this repository's instructions; the cross-plugin rules and the list of
rules files are in the root `CLAUDE.md` ("Where the rules live"). These two
rules span both plugins, so they load for either.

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
Claude Code = reminders on). See "Prompting `/tce:init`" in
`.claude/rules/tce/project-config.md`.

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
