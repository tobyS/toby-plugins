---
date: 2026-11-13T08:30:17Z
git_commit: e6e259420b2856ac022ed282515b4389fb1484c6
branch: main
repository: toby-plugins
topic: "TP-0049a: an eval suite for tce and its baseline against a plain prompt"
tags: [research, tce, evals, plugin-eval, quickfix, work-loop, preflight, nono, fixtures]
status: complete
last_updated: 2026-11-13
---

# Research: TP-0049a — an eval suite for tce and its baseline against a plain prompt

**Date**: 2026-11-13T08:30:17Z
**Git Commit**: e6e259420b2856ac022ed282515b4389fb1484c6
**Branch**: main
**Repository**: toby-plugins

## Research Question

What does `claude plugin eval` offer and require, and what does tce's
unattended lane (`/tce:quickfix`) need from a run, so that a suite of 4 to 6
cases can score tce against a plain prompt and record a baseline on tce 1.8.0?
The intent (`thoughts/shared/intents/2026-11-13-TP-0049a-tce-eval-baseline.md`)
lists nine questions for research; each is answered under "Answers to the
intent's questions".

## Summary

- **The harness fits the intent's shape.** `claude plugin eval` (shipped in
  Claude Code 2.1.269) runs each case as a `claude -p` child in an empty
  temporary workspace, with only the target plugin loaded, and by default runs
  it again without the plugin and reports the delta. Graders are `regex`,
  `tool_used`, `tool_order`, `file_exists`, `llm` and `baseline`; there are no
  custom-code graders, so no grader can run a test suite.
- **One case can serve both arms.** Probed on 2.1.323: a prompt body that
  starts with a slash command is expanded in the with-plugin arm, also for a
  command that carries `disable-model-invocation: true`. In the no-plugin arm
  the same text arrives as a plain request; the model notes the command is not
  installed and works from the rest of the line.
- **tce's config reaches a run as plain files.** A scaffold-written
  `.claude/tce/profile.md` is readable in both arms, `CLAUDE_PROJECT_DIR` is
  the workspace, and the plugin's `SessionStart` hook fires in the with-arm.
  `BASH_DEFAULT_TIMEOUT_MS=600000` and
  `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1`, exported in the launching shell,
  were present in the run's hook environment.
- **The suite cannot run inside the nono sandbox as profiled today.** Every
  run that grants `Bash` is refused before it starts, twice over: unreadable
  `PATH` directories, then credential files under the profile's
  `filesystem.deny` rules. Runs without a Bash grant work. A tce run needs
  Bash, so the baseline run, and the one end-to-end case of acceptance
  criterion 3, are the human's unless the profile changes.
- **Several facts could therefore not be observed** and need one Bash-granting
  run outside the cage: plugin scripts under the Bash sandbox, `git commit` in
  the workspace, writes below `.git/`, Bash in subagents, and the cost and
  duration of a quickfix run.
- **`/tce:quickfix` runs unattended only under conditions.** It ends the turn
  when the planner returns questions, when the plan has more than two phases,
  or when verification leaves items for the human. In a `claude -p` child
  nobody replies, so the run ends there.
- **A suite can live outside `plugins/tce/`.** Probed: with the repository
  root as the target, cases under `<root>/evals/` can name the plugin with
  `plugins: [../../plugins/tce]`. A suite under `plugins/tce/` is copied to
  consumers on a marketplace install.
- **No cost or noise data exists** for a completed quickfix run. The anchors
  on file are $4.20 and 7 minutes to reach four questions, and $17 to $46 for
  full `/tce:work` runs.

## Detailed Findings

Three kinds of evidence are kept apart below. **Documented** is the official
page, quoted. **Probed** is what a throwaway plugin showed in this session:
Claude Code 2.1.323, 2026-11-13, macOS, inside the nono sandbox, `--model
sonnet`, one run per arm. **Not verified** is neither.

### The harness: case layout and fields

Documented at https://code.claude.com/docs/en/plugin-evals.

- A case is a directory with a `prompt.md`, a `case.yaml`, or both, below the
  eval directory. "A case without at least one grader fails to load".
- `prompt.md` frontmatter, with defaults: `runs` 3 (1 to 50, per arm),
  `max_turns` 10 (cap 200), `timeout_seconds` 300 (cap 3600), `allowed_tools`
  `[]`, `tags`, `model`, `plugins` (default: the nearest enclosing plugin,
  relative to the case directory), `append_system_prompt`, and `env`, whose
  keys "must match `EVAL_[A-Z0-9_]*`; any other key fails the run". "An unknown
  key is an error."
- `case.yaml` is optional and requires `schema_version: "1.1"` and `name`.
  Only it can carry `context.scaffold_script`, `context.history_file`,
  `context.add_dirs`, `execution.prompt` and a `graders:` list. The run
  settings sit under `execution:` there. When both files exist, `prompt.md`
  frontmatter overrides and its body is the prompt.
- `graders/<name>.md`: frontmatter `type` (required), `weight` (default 1),
  `arm` (unset, `with-only` or `both`).
- "Claude receives the body exactly as you wrote it."
- Changelog 2.1.299 added `--disallow-tools` and a `disallowed_tools` case
  field; the docs page does not describe them, the local `--help` lists the
  flag.

Probed: `claude plugin eval init --bare <name>` writes `prompt.md` with
`max_turns: 10` and `allowed_tools: [Read, Glob, Grep, Skill]`, and
`graders/criteria.md` with `type: llm`. A case with a `case.yaml`
(`execution:` and `context:`) plus a `prompt.md` body plus `graders/*.md`
loaded and ran.

### Graders and scoring

Documented:

| Type | Passes when |
|---|---|
| `regex` | the JavaScript `pattern` is found in the target; `match: not_contains` or `match: "count:N"`; `flags: i` |
| `tool_used` | calls to `tool` whose JSON input matches `input_match` number between `min` (1) and `max` |
| `tool_order` | the first matching `before` call precedes the first matching `after` call |
| `file_exists` | "A file Claude created matches the `path` glob … Only files created during the run count." |
| `llm` | "A judge model votes PASS on the rubric in at least two of three votes." |
| `baseline` | a judge finds the run at least as good as a reference transcript in the case directory |

- "There are no custom-code graders."
- Targets for `regex` and `llm`: `last_message` (default), `trace` ("the
  session as JSON, one message per line"; an `llm` judge sees only the first
  12 and last 12 messages), `files` (paths Claude created, "Not their
  contents, and not files that a scaffold created or that Claude only
  modified"), `{ source: file, path: <path> }` ("The contents of one file in
  the workspace after the run"), `mock_calls`.
- Git history is not documented as a target. Probed: the workspace's `.git/`
  files are ordinary workspace files (a Glob in the run listed
  `.git/logs/HEAD`, `.git/refs/heads/master`). Whether a `source: file` grader
  may read them is not verified.
- "A run's score is the fraction of its graders that passed, weighted if you
  set weights, and the case's score is the mean across its runs."
  `--threshold` (default 1.0) compares the with-arm case score; the delta
  "never changes the exit code".
- In a two-arm run, every `tool_used` grader on `Skill` and every grader
  marked `arm: with-only` is excluded from the score in both arms and shown as
  a "plugin-fired indicator". `arm: both` forces scoring.
- "An `llm` grader asks a model for a verdict, so its answer can differ
  between runs, and it differs more the longer the text it has to read." The
  docs point to a `regex` over a file's contents for long output. The judge
  defaults to haiku per `--help`; `--judge-model` overrides it.

Probed: a `regex` grader with `target: { source: file, path:
.claude/tce/profile.md }` matched a scaffold-written file in both arms. A
`tool_used: Skill` grader came back `withOnly: true, scored: false`.

### Isolation, scaffold and what a run sees

Documented:

- "Each run gets a temporary home directory, working directory, and Claude
  Code configuration, and the agent under test runs there as a `claude -p`
  child process with only your plugin loaded."
- "Project-scoped configuration isn't read anywhere either: no `.claude/`
  directory, `CLAUDE.md`, or `.mcp.json` loads from above the workspace or
  inside it, even one a `scaffold_script` wrote."
- The scaffold "runs as you, outside the agent's sandbox, and only when you
  pass `--scaffold`". It "starts in the empty workspace with a small fixed
  environment: your shell's `PATH`, `HOME` set to the run's temporary home
  directory, `TMPDIR` … Nothing else from your shell reaches it, and neither
  do the case's `EVAL_*` variables." Non-zero exit or more than 120 seconds
  scores the run 0 with `scaffold failed`. "Use the script for files and git
  state only".
- "For each run, Claude Code switches off git hooks, credential helpers, and
  other programs a repository's git configuration can start."
- "A run can't read the eval directory".

Probed:

- Workspace: `/private/tmp/e-<id>/home/cwd`; `HOME` is `/private/tmp/e-<id>/home`.
- The scaffold ran in **both** arms. It saw neither `EVAL_PROBE` nor
  `BASH_DEFAULT_TIMEOUT_MS`.
- A scaffold-written `.claude/tce/profile.md` was read with the Read tool in
  both arms. "Not loaded" means not loaded as configuration; the file is on
  disk.
- The scaffold's `git init`, repo-local `git config user.name/user.email` and
  commit worked. With `HOME` temporary there is no global git identity.
- The plugin is loaded **in place** from the target path (`source:
  probe@inline`, `path:` the source directory), not from a copy. The with-arm
  therefore runs the working tree's plugin.
- With-arm init record: `permissionMode: dontAsk`; tools `Task, Glob, Grep,
  Read, Skill, TaskStop, ToolSearch` for a case listing `[Read, Glob, Grep,
  Skill, Agent]`; the plugin's three commands in `slash_commands`; the
  plugin's agent in `agents`. Three built-in plugins are also listed
  (`cc-plugin-agents-md`, `cc-plugin-privacy`, `cc-plugin-plugin-authoring`),
  in both arms.
- The plugin's `SessionStart` hook fired in the with-arm and its
  `additionalContext` reached the model. In the hook: `CLAUDE_PROJECT_DIR`
  and `PWD` were the workspace, `CLAUDE_PLUGIN_ROOT` the source directory.
- Without `--keep-temp` the run directories, traces included, are deleted.
  With it they stay under `/private/tmp/e-<id>/` read-only, with `home/` and
  `tmp/` sealed (mode 000).

### Starting a tce command from a prompt

Documented: nothing on the plugin-evals page. The headless page says
"User-invoked skills and custom commands work. Include `/skill-name` in the
prompt string and Claude Code expands it before running."
(https://code.claude.com/docs/en/headless). A third-party issue reports the
opposite for eval runs, with no version given
(https://github.com/joelstoddard/guardrails/issues/157).

Probed, one run per arm each:

| Prompt body | With plugin | Without plugin |
|---|---|---|
| `/probe:user-only alpha` (command has `disable-model-invocation: true`) | command body ran, 1 turn | "The `/probe:user-only` command isn't installed in this session, so it didn't run. I'm treating your message as a plain request, and "alpha" on its own doesn't tell me what to do." |
| `/probe:open beta` (unflagged) | command body ran, 1 turn | not run |
| "Use the probe:open skill with the argument gamma." | Skill tool called once, body ran | not run |

So `/tce:quickfix <description>` as a prompt body starts the lane in the
with-arm, and the no-plugin arm receives the command name followed by the
description as text. A tce description after the command name was not itself
run in either arm.

In the baseline arm an Agent call for a plugin agent fails with `Agent type
'probe:echo' not found` (documented as expected, and probed).

### Environment variables and the preflight

- `plugins/tce/scripts/work.sh:101-132`: `preflight` reports `foreground: ok`
  only when `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS` is the string `1`, and
  `timeout: ok` only when `BASH_DEFAULT_TIMEOUT_MS` is numeric and at least
  600000 (`TIMEOUT_FLOOR`, `work.sh:47`). It exits 0 on every outcome.
- `plugins/tce/references/work-loop.md:97-112`: unless both say `ok`, the
  command's entire reply is a fixed five-line block and the run stops.
  `/tce:quickfix` reaches Step 0 twice (`commands/quickfix.md:34-37`,
  `work-loop.md:119`).
- Documented: "The run inherits only an allowlist from your shell: basics such
  as `PATH` and locale, proxy and certificate settings, the variables that
  select and authenticate your model provider, most `ANTHROPIC_*` and
  `CLAUDE_CODE_*` configuration, and `EVAL_*`." The allowlist is not given by
  name. A case's `env` accepts only `EVAL_*` keys, and the CLI has no env
  flag.
- Probed: with both variables exported in the shell that ran `claude plugin
  eval`, the with-arm's `SessionStart` hook process saw
  `BASH_DEFAULT_TIMEOUT_MS=600000` and
  `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1`, and the case's `EVAL_PROBE`.
- Not verified: the same two variables in the environment of a Bash tool
  call, which is where `work.sh preflight` runs.

### Tools and permissions

Documented:

- "Runs never stop to ask for permission. Built-in tools that need a grant you
  didn't give, such as `Bash`, `Write`, `Edit`, `WebFetch`, and `WebSearch`,
  are removed from the session".
- A case's `allowed_tools` may list only the read-only set: `Read`, `Glob`,
  `Grep`, `NotebookRead`, `Skill`, `AskUserQuestion`, `Agent`, `TodoWrite` and
  the task tools. Everything else comes from `--allow-tools`, which "applies
  to every case in the run" and accepts patterns, e.g. `"Bash(npm test *)"`,
  `"WebFetch(domain:example.com)"`.
- "A case's `allowed_tools` and a skill's own `allowed-tools` frontmatter
  can't widen any of them."
- "When you grant `Bash` in any form, every command runs under Claude Code's
  OS-level sandbox. Writes are confined to the run's workspace, your home
  directory and Claude Code configuration are unreadable, and network access
  is limited to domains you grant." The sandboxing page lists `hooks` and
  `config` inside `.git` as write-protected paths.
- "Put the target before `--tag`, `--allow-tools`, and `--json`."

What a quickfix run uses (from the command and agent files):

- Orchestrator: Read, Grep, Glob, Skill (`tce:intent --autonomous`,
  `tce:commit`), Write and Edit (the intent, the plan's Closeout), Agent (six
  step agents), and Bash for `work.sh`, `ticket.sh`, `stage.sh`,
  `baseline.sh`, `branch.sh` under `${CLAUDE_PLUGIN_ROOT}/scripts/` plus git
  (`plugins/tce/commands/quickfix.md:5`).
- Agents: the researcher fans out to the locator, analyzer, pattern-finder
  and thoughts agents, and to `web-search-researcher` (WebSearch, WebFetch)
  when third-party code is involved (`plugins/tce/agents/researcher.md`);
  planner, implementer and verifier write files, run the profile's commands
  and commit through `tce:commit`.
- `plugins/tce/commands/commit.md:26-43`: a docs-only commit skips tests,
  typecheck and lint; every other commit runs the profile's commands first.
- Under Direct delivery nothing pushes (`work-loop.md:314-339`).

Probed: a subagent dispatched in a run without a Bash grant reported the tools
`Agent, Glob, Grep, Read, Skill, ToolSearch`. Not verified: that a Bash grant
reaches subagents, and that `${CLAUDE_PLUGIN_ROOT}/scripts/*.sh` can be read
and executed under the Bash sandbox when the plugin sits below the home
directory, as this repository does.

Known reports on Bash-granting runs (all open unless noted):

- macOS, 2.1.309: "the sandbox denies the git binary itself, so git never
  runs inside a case" — https://github.com/anthropics/claude-code/issues/108887
- Linux, up to 2.1.312: every Bash write fails with `Read-only file system` —
  https://github.com/anthropics/claude-code/issues/104631
- macOS with Docker Desktop: Bash-granting runs refused —
  https://github.com/anthropics/claude-code/issues/106939 (changelog 2.1.293
  lists a fix for the `~/.docker/bin` case)
- A plugin that declares `dependencies` never loads in the eval sandbox —
  https://github.com/anthropics/claude-code/issues/99246 (tce declares none)
- A third-party suite on 2.1.316 found that 32 of 33 timed-out with-arm runs
  had called `Agent` under the 300-second default —
  https://github.com/melodic-software/claude-code-plugins/pull/11901

### Inside the nono sandbox

Probed, with `--scaffold --allow-tools Bash Write Edit`:

1. First refusal, both arms, zero turns, zero cost, exit 1: "a PATH directory
   could not be examined for keychain credential helpers (EPERM), so the Bash
   sandbox cannot exclude them — a Bash-granting evaluation cannot run in this
   environment". Two `PATH` entries exist and are unreadable here:
   `/Users/toby/.config/zsh/.iterm2` and `/Users/toby/go/bin`. `nono why`
   reports for both: `DENIED — Reason: path_not_granted`.
2. With `PATH` reduced to the readable directories, second refusal: "a
   credentials file in this environment (the AWS config / shared credentials
   file, the GCP application-default credentials, a kubeconfig, or an
   Anthropic profile config) could not be followed (EPERM), so the Bash
   sandbox cannot exclude the files it points at — a Bash-granting evaluation
   cannot run here". `nono why` reports `~/.aws`, `~/.config/gcloud` and
   `~/.kube` as `DENIED — Reason: filesystem_deny`, and `~/.config/anthropic`
   and `~/.anthropic` as `path_not_granted`.
3. No further variant was tried.

Runs without a Bash grant (read-only tools, scaffold included) completed
inside the sandbox with exit 0.

Documented: "If you grant Bash or PowerShell on a machine with no sandbox
backend, Claude Code refuses each run rather than running it unconfined."
Running the eval inside another sandbox is not documented. Under `--json`, or
when stdin or stdout is not a terminal, the trust prompt cannot be asked and
the run is refused unless `--trust-plugin` is passed.

### The unattended lane: `/tce:quickfix`

- `plugins/tce/commands/quickfix.md:1-6`: `disable-model-invocation: true`;
  `allowed-tools` grants the five scripts, `git rev-parse`, `git log`, `git
  push`, `gh pr create`, `gh pr view`.
- `quickfix.md:25-28`: stops when `.claude/tce/profile.md` or
  `.claude/tce/tickets.md` is missing. `tickets.md` is read by every step
  agent even with `ticket: none`; no ticket mechanism runs, and tmt is not
  referenced.
- `quickfix.md:39-62`: Skill-invokes `tce:intent --autonomous <description>`.
  `plugins/tce/commands/intent.md:463-514`: the mode applies the three-part
  sufficiency test, picks a unique slug, writes
  `thoughts/shared/intents/YYYY-MM-DD-<slug>.md` with `size: Small`, commits
  it, and returns one line: `intent: <path>`, `insufficient: …` or
  `stopped: …`.
- `quickfix.md:64-76`: runs `work-loop.md` Steps 5 to 12, Step 6 without the
  approval question.
- A completed run leaves the intent, a research document, a plan (with
  implementation logs, `## Verification` and the Closeout) and a dossier, all
  named `YYYY-MM-DD-<slug>.md`, each committed; each phase is a code commit
  plus a plan commit.

Where the lane ends the turn for a human:

| Stop | Condition | Source |
|---|---|---|
| Planner questions | the planner returns one or more | `work-loop.md:211-223`, `agents/planner.md:89-109` |
| Not-small stop | the design-exploration question, or more than 2 phases | `quickfix.md:78-87` |
| Closing check | the Closeout's Manual verification is pending | `work-loop.md:366-376` |
| Insufficient description | scope, outcome or anchor missing | `quickfix.md:55-57` |
| Challenger still failing after 3 rounds | `needs decision` | `work-loop.md:224-228` |
| Fix loop exhausted (3/3) | implementer or verifier `needs decision` | `agents/implementer.md:121-134`, `work-loop.md:305-307` |
| Any agent `blocked` | e.g. a commit that would ask | `work-loop.md:189-200` |

The plan-approval question (`work-loop.md:238-250`) is not part of this lane.
The planner's closing `Practices` item appears only when the research lists
practice candidates, which come from earlier intents and plans under
`thoughts/`.

What the lane needs from a fixture project:

- A git repository with an initial commit and a git identity.
- `.claude/tce/profile.md`. `work.sh` reads only its line 1 marker; an older
  marker prints a three-line warning and continues, anything not comparable
  is silent (`work.sh:58-99`). `## Commands` supplies the test, typecheck and
  lint commands. Absent sections mean: Branch convention → Current branch,
  Delivery → Direct, Presentation → Full (line budget 60), Reader → fluent,
  Commit convention → Conventional Commits.
- `.claude/tce/tickets.md` (must exist).
- `plugins/tce/scripts/lib.sh:11-13`: `tce_project_root` is
  `${CLAUDE_PROJECT_DIR:-$PWD}`. `stage.sh:59-62` and `ticket.sh:28-31` exit 1
  when `<root>/thoughts` does not exist.
- `plugins/tce/hooks/hooks.json:3-13` and `scripts/check-init.sh:56-114`: at
  SessionStart, a missing `profile.md` makes the hook inject the `/tce:init`
  nudge as `additionalContext`; with the file present it is silent. In an eval
  run this applies to the with-arm only.

### What the result records

Probed (`--json <path>`; the same document is written as
`aggregate-result.json`):

- Top level: `schemaVersion`, `claudeVersion`, `startedAt`, `durationSeconds`,
  `costUsd`, `partial`, `suite` (`root`, `ablation`, `modelOverride`,
  `threshold`, `concurrency`, `plugins[]` with name, version and path).
- Per case: `name`, `promptMarkdown`, `runsPerCase`, `timeoutSeconds`,
  `maxTurns`, `graders[]`, and `aggregates` with `score`, `passRate`,
  `scoreWithout`, `passRateWithout`, `delta`.
- Per run, under `arms.with[]` and `arms.without[]`: `score`, `passed`,
  `turns`, `costUsd`, `judgeCostUsd`, `durationSeconds`, `startedAt`, `error`,
  `tracePath`, `graders[]` (with `explanation`, `withOnly`, `scored`).
- The model appears only as `suite.modelOverride`, and only when `--model` is
  passed. Otherwise it is in the trace's init record (`model:
  claude-sonnet-5-5` in the probe), which is deleted without `--keep-temp`.
- `turns` counted main-session turns: a run that dispatched one subagent and a
  run whose dispatch failed both reported 6.
- `costUsd` is "a list-price cost estimate, not … plan usage" (documented).
  Whether it includes subagent usage is not verified. The traces carry
  `rate_limit_event` records: runs draw on the account's own limits.
- Results go to `<target>/<eval dir>/results/<timestamp>/` with
  `aggregate-result.json` and `report.html` ("written by each run; add to
  .gitignore"). `--output-dir`, `--json` and `--report` redirect them. A run
  started from a Claude Code session keeps the report local; `--no-publish`
  does so everywhere.
- Exit codes: 0 pass, 1 a case below the threshold or a load or start error,
  2 partial (cost ceiling or rejected credential), 130, 143.

Probe costs, for scale only: $0.02 to $0.07 and 2 to 20 seconds per run on
sonnet, for prompts of one to six tool calls.

### Where a suite can live

- Documented: the default is `evals/` under the plugin root;
  `"experimental": { "evals": "<dir>" }` in `plugin.json` or `--eval-dir`
  names another directory, "a directory below the plugin root"; an absolute
  path or one with `..` is not accepted.
- Documented: on a marketplace install "Claude Code copies the plugin into
  `cache/<marketplace>/<plugin>/<version>/` … Files outside the plugin
  directory aren't copied." No exclusion inside the plugin directory is
  listed, so a directory below `plugins/tce/` travels to consumers.
- Probed: a case whose `plugins:` entry points outside the target directory
  fails to load ("outside the containment root … the enclosing plugin for a
  target inside one you control, else the directory you ran `claude plugin
  eval` against").
- Probed: a marketplace-shaped root (`.claude-plugin/marketplace.json`,
  `plugins/<name>/`, `evals/<case>/`) run as `claude plugin eval .` with
  `plugins: [../../plugins/<name>]` in the case loaded the plugin, defaulted
  to `with-without`, and wrote results to `<root>/evals/results/<timestamp>/`.
- This repository today: no `evals/` directory anywhere, no `experimental`
  key in any manifest, and `.gitignore` holds three entries (`.DS_Store`,
  `.claude/settings.local.json`, `.claude-commit`).
- `claude plugin validate` is documented for manifests, skills, agents and
  commands; nothing says it reads eval cases.

### Where results and testing are documented today

- `CLAUDE.md:1500-1537`, `## Testing changes`: six bullets — Manifests,
  Scripts, End to end, tce's interactive real-run checks, tsf scripts, tsf end
  to end. `CONTRIBUTING.md:95-112` repeats the validate commands and the
  script smoke test and points back to it.
- `thoughts/shared/` has `discussions/`, `dossiers/`, `intents/`, `mockups/`,
  `plans/`, `research/`, `reviews/` (one file) and `tickets/`. The only file
  with run measurements is the discussion of 2026-11-13.
- `plugins/tce/scripts/ticket.sh:33` finds every file under `thoughts/` whose
  name contains the ID. `stage.sh:64-66` reads `research/`, `plans/` and
  `intents/` only.

### Models for cases

Facts about finished work in this repository (public) whose outcome a command
checks. Sizes and counts are as the documents record them.

| Work | What changed | Checked by |
|---|---|---|
| TP-0045d | `work.sh preflight` compares the profile's version marker with the plugin's | an 8-row table of inputs and expected `profile:` lines (`thoughts/shared/plans/2026-10-30-TP-0045d-orchestrator-improvements.md:216-232`) |
| TP-0030 | `baseline.sh` resolves a recorded SHA by reachability, falling back to the commit that introduced the document | 22 assertions in scratch repositories (`thoughts/shared/plans/2026-09-02-TP-0030-drift-check-rewritten-history.md:251-305`) |
| TP-0033 | `stage.sh` derives a ticket's stage; fenced code is stripped before headings are matched | expected `progress:` and `source:` values per ID, plus a synthetic epic fixture (`thoughts/shared/plans/2026-09-09-TP-0033-tce-list-workflow-stage.md:262-291`) |
| TP-0043 (tsf) | `plan.sh` accepts bullet and paragraph field forms and rejects an empty criterion | `plan.sh check` on four plan files (`thoughts/shared/plans/2026-09-28-TP-0043-tsf-format-problems-never-reach-a-human.md:268-271`) |
| TP-0031 | `branch.sh` `create` / `switch` / `check` | `result:` lines per mode |
| TP-0002, TP-0005, TP-0006 | a name changed across many files | a grep that finds no old name |
| "Helo" typo | a one-word fix in `greet.sh` with `test.sh` | `bash test.sh`, 4 checks; the quickfix lane ran it headless to a dossier, "Criteria met 9/9" (`thoughts/shared/plans/2026-10-17-TP-0045c-single-step-commands-on-agents.md:860-876, 925`) |
| list-full-ticket-titles | a one-sentence change to a markdown prompt | unfinished: the quickfix run reached four questions |

The same plan records a quickfix on "a 5-option CLI rewrite" that needed the
planner's 8 questions answered and then stopped as larger than a quickfix (3
phases) (`…TP-0045c…md:928`).

Fixtures used so far share one shape: built with `mktemp -d` outside the
repository, `git init` with one commit, a minimal `profile.md` (Test `ls` or a
shell test script, Typecheck and Lint none, Current branch, Conventional
Commits), `tickets.md` copied from the template, `thoughts/shared/`
scaffolded
(`thoughts/shared/plans/2026-10-27-TP-0045e-defects-from-stage-2-run.md:105-121`,
`thoughts/shared/plans/2026-10-30-TP-0045d-orchestrator-improvements.md:567-577`).
Under the Bash sandbox, network access "is limited to domains you grant", so a
fixture whose tests need a package install needs a network grant as well.

### Answers to the intent's questions

1. **How does a case start a user-only command?** With the command as the
   prompt body. Probed: it runs in the with-arm despite
   `disable-model-invocation`; the no-plugin arm reads the same line as a
   plain request. The fallback of two single-arm suites is not forced.
2. **Can tce read a scaffold-written `profile.md` and `tickets.md`?** Yes,
   probed for `profile.md` with the Read tool in both arms and with a file
   grader; `CLAUDE_PROJECT_DIR` is the workspace.
3. **Do the preflight variables reach a run?** Both were present in the run's
   hook environment when exported in the launching shell. Not verified for
   the Bash tool. A case cannot set them.
4. **Which tools must be granted?** `--allow-tools Bash Write Edit` for the
   whole run, plus `Read, Glob, Grep, Skill, Agent` in each case's
   `allowed_tools`. `WebSearch` and `WebFetch` are removed unless granted;
   the researcher's web agent uses them.
5. **Can the suite run inside nono?** Not with a Bash grant under the current
   profile; see "Inside the nono sandbox". Read-only runs can.
6. **Cost and duration of one suite run?** Not measurable in this session.
   The count is cases × runs × 2 arms, plus three judge calls per `llm`
   grader per run. `--max-cost-usd` is checked before each run launches, so
   the overrun is at most the runs in flight; there is no per-run cost cap,
   only `max_turns` and `timeout_seconds`. See Open Question 5.
7. **Where does the suite live?** Three placements work; see "Where a suite
   can live" and Open Question 2.
8. **Which finished tickets are models, and how is a fixture kept small?**
   See "Models for cases".
9. **How noisy are the scores?** No data. The docs: "One run of a
   non-deterministic agent tells you little, so each case runs three times by
   default", and "A single run is noisy, so confirm any change at the default
   three runs before you trust it." Anthropic's eval guidance gives no run
   count; it notes that a 75% per-trial success rate passes three of three
   trials 42% of the time, and that a 95% interval is the mean ± 1.96 standard
   errors. For 15 pass/fail runs per arm (5 cases × 3) the standard error of a
   rate near 0.5 is about 0.13.

## Code References

- `plugins/tce/commands/quickfix.md:1-6` — frontmatter: `disable-model-invocation: true`, `allowed-tools`
- `plugins/tce/commands/quickfix.md:25-37` — config check and preflight
- `plugins/tce/commands/quickfix.md:39-62` — the autonomous intent and its three return lines
- `plugins/tce/commands/quickfix.md:64-93` — the lane, the not-small stop, resuming
- `plugins/tce/commands/intent.md:463-514` — Autonomous mode
- `plugins/tce/references/work-loop.md:97-119` — Step 0, the fixed refusal block
- `plugins/tce/references/work-loop.md:208-253` — Step 6, questions and the plan check
- `plugins/tce/references/work-loop.md:314-388` — delivery, closeout, closing check
- `plugins/tce/scripts/work.sh:47, 58-132` — `TIMEOUT_FLOOR`, `profile_state`, `preflight`
- `plugins/tce/scripts/work.sh:134-151` — `artifact`
- `plugins/tce/scripts/lib.sh:11-13` — `tce_project_root`
- `plugins/tce/scripts/stage.sh:59-66` — the `thoughts/` requirement and the three directories read
- `plugins/tce/scripts/ticket.sh:26-33` — substring match over `thoughts/`
- `plugins/tce/hooks/hooks.json:3-13`, `plugins/tce/scripts/check-init.sh:47-114` — the SessionStart nudge
- `plugins/tce/commands/commit.md:26-43` — docs-only commits skip the checks
- `plugins/tce/templates/tce/profile.md`, `plugins/tce/templates/tce/tickets.md` — the skeletons fixtures copy
- `plugins/tce/.claude-plugin/plugin.json:3` — version 1.8.0; no `experimental` key
- `CLAUDE.md:1500-1537` — `## Testing changes`
- `CONTRIBUTING.md:95-112` — the short testing notes
- `.gitignore:1-8` — three entries

## Architecture Documentation

- **Scripts run only in the orchestrator, and position is on disk.** The step
  commands pass paths to agents and re-derive the next step from `stage.sh`
  after each one (`CLAUDE.md`, "tce: the step commands are orchestrators").
  An eval run exercises this as one `claude -p` session.
- **All six step agents are `model: inherit`.** A run's model is the session
  model, which `--model` or the case's `model` sets for the child.
- **Scratch-project testing has a fixed recipe here**: `--plugin-dir` with
  `--setting-sources project`, evidence read from the JSON result
  (`permission_denials`), a probe paired with a control run, logs kept under
  `.git/tce/<label>/`.
- **Measurements are recorded as a table with a provenance paragraph above
  and a what-was-not-measured statement below**
  (`thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md:20-60`).
- **Shipped scripts** start with `#!/bin/bash`, document their stdout contract
  in the header comment, use plain `set -e`, source `lib.sh`, print labelled
  `key: value` lines and exit 0 for every reported outcome
  (`plugins/tce/scripts/branch.sh:31-47`, `baseline.sh:16-28`,
  `work.sh:13-39`).

## Historical Context (from thoughts/)

- `thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md`
  — the six `/tce:work` runs (88 to 3,204 diff lines, 0:31 to 5:09 agent time,
  $17 to $46, Opus 5.5), decision 2 "Measure first", and the quickfix run of
  2026-11-08: "took 7 minutes and $4.20 to reach four questions".
- `thoughts/shared/discussions/2026-10-15-tce-work-first-run-findings.md:114-148`
  — the one comparison on file, new flow against old flow, by token volume
  from transcripts: 2.89M per 100 changed lines against 3.26M.
- `thoughts/shared/plans/2026-10-17-TP-0045c-single-step-commands-on-agents.md:856-928`
  — headless runs of the step commands in a `greet.sh`/`test.sh` scratch
  project, including a completed quickfix.
- `thoughts/shared/plans/2026-10-28-TP-0045f-ticketless-branch-and-delivery.md:594-596`
  — "Headless mode has no AskUserQuestion, so the question was rendered in
  prose"; a headless `/tce:work` "stopped at plan approval, which headless
  mode cannot answer".
- `thoughts/shared/dossiers/2026-10-27-TP-0045e-defects-from-stage-2-run.md:42-46`
  — `claude -p` in an untrusted scratch folder ignored the project's allow
  rules; the reproductions ran with test-harness flags.
- `thoughts/shared/plans/2026-07-04-TP-0017-adopt-frontmatter-machinery.md:441-454`
  — the only turn count on file: 62 turns for a typo fix through the old
  inline `/tce:work`.
- `thoughts/shared/research/2026-11-08-list-full-ticket-titles.md` — the
  research the 2026-11-08 quickfix run wrote before it stopped.
- `thoughts/shared/tickets/TP-0049-tce-leaner-workflow.md` — the epic: the
  suite is re-run after TP-0049b and after TP-0049c, and the three results are
  read side by side; no release in between.

## Related Research

- `thoughts/shared/research/2026-10-17-TP-0045c-single-step-commands-on-agents.md` — the quickfix lane and ticketless intents
- `thoughts/shared/research/2026-10-27-TP-0045e-defects-from-stage-2-run.md` — headless runs and `allowed-tools` under `claude -p`
- `thoughts/shared/research/2026-10-30-TP-0045d-orchestrator-improvements.md` — the preflight's version check and transcript-based counts
- `thoughts/shared/research/2026-08-28-TP-0029-tle-agent-model-pins.md` — reading the model of a dispatch from a transcript

External:

- https://code.claude.com/docs/en/plugin-evals
- https://code.claude.com/docs/en/plugins/cli-reference#plugin-eval
- https://code.claude.com/docs/en/plugins-reference (`experimental.evals`)
- https://code.claude.com/docs/en/plugins/loading#in-place-and-copied-plugins
- https://code.claude.com/docs/en/sandboxing
- https://code.claude.com/docs/en/headless
- https://code.claude.com/docs/en/skills (`disable-model-invocation`)
- https://code.claude.com/docs/en/env-vars (`BASH_DEFAULT_TIMEOUT_MS`, `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS`)
- https://code.claude.com/docs/en/changelog (2.1.269, 2.1.283, 2.1.293, 2.1.295, 2.1.299, 2.1.319)
- https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents
- https://www.anthropic.com/research/statistical-approach-to-model-evals
- Issues: https://github.com/anthropics/claude-code/issues/108887,
  https://github.com/anthropics/claude-code/issues/104631,
  https://github.com/anthropics/claude-code/issues/106939,
  https://github.com/anthropics/claude-code/issues/99269,
  https://github.com/anthropics/claude-code/issues/99246,
  https://github.com/anthropics/claude-code/issues/98690,
  https://github.com/anthropics/claude-code/issues/78523

## Open Questions

1. **Who runs the Bash-granting cases, and where?** Inside the nono sandbox
   every run that grants Bash is refused before it starts (unreadable `PATH`
   directories, then credential files the profile denies on purpose). A tce
   run needs Bash. The choices: (a) the human runs the suite in a terminal
   outside the sandbox, with both environment variables exported, and the
   agent writes the suite and hands over the exact command — the intent's
   third criterion already allows this; (b) the nono profile is changed so the
   harness can examine those paths, which means granting read access to
   directories under `filesystem.deny` rules; (c) something else the human
   names. Under (a), the facts listed under 6 are also the human's first run
   to settle.
2. **Where does the suite live?** (a) `plugins/tce/evals/`: the default, run
   as `claude plugin eval ./plugins/tce`, and copied to every consumer on a
   marketplace install; (b) a directory at the repository root, e.g.
   `evals/`, run as `claude plugin eval .` with `plugins:
   [../../plugins/tce]` in each case: not shipped, probed to work in a
   marketplace-shaped layout but not in this repository; (c) another
   directory below `plugins/tce/`, named by `--eval-dir` or
   `experimental.evals`: shipped like (a). In each case the harness writes
   `results/<timestamp>/` inside the eval directory, which `.gitignore` does
   not cover today.
3. **What is the plain-prompt arm's prompt?** (a) One case for both arms with
   `/tce:quickfix <description>` as the body: the no-plugin arm then sees the
   unknown command name in front of the description and says so before it
   works; (b) two single-arm suites with the same graders and `--ablation
   none`, the plain one holding the description alone: no delta in the
   report, and the two results are joined by hand.
4. **How is a run scored that ends on a tce question?** The quickfix lane
   ends the turn on planner questions, on the not-small stop and on a pending
   closing check, and nobody answers in a run. The choices: (a) it scores
   what is on disk at that point, so a question counts against tce; (b) every
   case carries an `append_system_prompt` saying that no human is available,
   in both arms, which changes the conditions tce runs under without touching
   its files; (c) cases are written so tightly that the planner has nothing
   to ask, accepting that this cannot be guaranteed.
5. **How many runs per case, on which model, under which cost cap?** No
   completed quickfix run has a recorded cost; the anchors are $4.20 for a run
   that stopped at its questions and $17 to $46 for `/tce:work`, both on Opus
   5.5. A suite of 5 cases is 10 agent runs at one run per case and 30 at the
   default three; half of them are plain-prompt runs. The docs call a single
   run noisy and ask for three before a change is trusted. The step agents
   inherit the run's model, so `--model` decides what both arms cost, and
   passing it is also what writes the model into the result. `--max-cost-usd`
   stops new runs once spent; nothing caps a single run except its turn and
   time limits.
6. **What must the first Bash-granting run show before cases are written
   against it?** Not observable in this session: that
   `${CLAUDE_PLUGIN_ROOT}/scripts/*.sh` executes under the Bash sandbox
   although the plugin sits below the home directory; that `git commit` works
   in the workspace (an open macOS issue reports git denied); that writes
   below `.git/` other than `hooks` and `config` succeed (the implementer and
   verifier keep check output under `<git-dir>/tce/`); that the Bash grant
   reaches subagents; that both preflight variables are set in a Bash call;
   and how many turns and seconds a quickfix run takes against the caps of 200
   and 3,600. A probe case for these exists only in this session's scratch
   directory and would have to be rewritten.
7. **Which 4 to 6 pieces of finished work become cases?** "Models for cases"
   lists what is on file. The suite needs tasks a grader can judge without
   running anything: a regex over a file's contents, a created file, the
   trace, or a judge model. A test script that writes its own result into a
   file is one way a deterministic grader can see a test outcome; the trace of
   the test command is another.
8. **Where is the results document, and what is it called?** No directory
   under `thoughts/shared/` holds results today. TP-0049b and TP-0049c add
   their runs to the same document. A file whose name contains `TP-0049a` is
   found by `ticket.sh TP-0049a`; `stage.sh` and `/tce:list` read only
   `research/`, `plans/` and `intents/`.

## Practice candidates

1. A check that guards quality rather than safety warns and lets the run continue instead of refusing. — 3 tickets: TP-0004, TP-0045d, TP-0048
2. Documents written by an older tce version keep working without a re-run. — 2 tickets: TP-0045f, TP-0045h
3. A shipped script documents its stdout contract in its header comment, prints labelled `key: value` lines and exits 0 for every reported outcome. — 5 places: `plugins/tce/scripts/branch.sh:31-41`, `plugins/tce/scripts/baseline.sh:16-19`, `plugins/tce/scripts/work.sh:13-17`, `plugins/tce/scripts/stage.sh:12-18`, `plugins/tsf/scripts/preflight.sh:36-52`
4. A claim about platform behaviour carries the date or version it was verified on. — 3 places: `plugins/tsf/scripts/diff.sh:57`, `CLAUDE.md:1164`, `plugins/tce/README.md:366`
5. A recorded measurement states how it was produced and what it does not cover. — 3 places: `thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md:20-60`, `thoughts/shared/research/2026-10-30-TP-0045d-orchestrator-improvements.md:338-359`, `thoughts/shared/dossiers/2026-10-30-TP-0045d-orchestrator-improvements.md:62`
