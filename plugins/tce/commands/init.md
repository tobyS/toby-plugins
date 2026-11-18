---
description: Set up the tce workflow in this project — analyze the repo, agree a profile and ticket system, and write .claude/tce/ config + scaffold thoughts/.
disable-model-invocation: true
---

# Initialize tce Workflow

You are tasked with setting up the **tce** context-engineering workflow in the
current project. This means analyzing the project, agreeing on its profile and
ticket system with the user, and writing the project-local config the other tce
commands rely on.

**Do not write any files until the user confirms** (Phase 4). Analyze first,
propose, discuss, then write.

### AskUserQuestion dialog guidelines

When asking the user something, follow these rules:

- Use the AskUserQuestion tool when a small set of concrete options exists
  (2–4); ask in plain prose only when the answer is genuinely free-form.
- Print a short intro paragraph (1–3 plain sentences) as a normal message
  before invoking the tool — it carries all context. The question text contains
  only the question itself: no background, no nested parentheticals.
- Put the recommended or detected option first, append " (Recommended)" to its
  label, and give the reasoning (e.g. how it was detected) in that option's
  description.
- At most 4 questions per call — batch related questions into one call. Never
  offer an "Other" or "custom" option: the tool adds one automatically.
- Headers ≤12 characters; labels 1–5 words; descriptions 1–2 plain sentences on
  what choosing the option means. Plain text only — markdown is not rendered
  inside the dialog.
- Use multiSelect only when choices are not mutually exclusive, and phrase the
  question accordingly.

## What gets created

All tce project config lives under `.claude/tce/` (Git-tracked, shared with the
team) plus the `thoughts/` document tree:

```
.claude/tce/
├── profile.md      # stack, commands, code map, conventions, research sources (read by commands & agents)
├── tickets.md      # which ticket system the project uses and how tce works with it
└── design-system.md # optional: design tokens for /tce:design_explore
thoughts/shared/{intents,research,plans,reviews,mockups,discussions,dossiers}/   # with .gitkeep
```

The slash commands (`/tce:commit`, `/tce:plan`, …) read `profile.md` and
`tickets.md` at runtime, so you never hand-edit the commands themselves. tce
requires *a* ticket system (tickets are the entry point of the workflow), but it
doesn't care which one — `tickets.md` is the adapter.

Note: `thoughts/shared/tickets/` is **not** scaffolded here — it belongs to the
tmt plugin (`/tmt:init` creates it) and only applies when tmt is the chosen
ticket system.

## Phase 0: Preflight — check dependencies

Before analyzing, verify the tools the workflow relies on and report the result
to the user:

```bash
command -v git >/dev/null && echo "git: ok" || echo "git: MISSING (required)"
command -v gh  >/dev/null && echo "gh: ok"  || echo "gh: not found (optional — for GitHub permalinks in /tce:research, required if GitHub Issues is the ticket system)"
```

- If **`gh` is missing**, note it's optional for permalinks — but it becomes
  required if the user picks GitHub Issues as the ticket system below.
- Continue with setup regardless — these are warnings, not blockers.

## Phase 1: Analyze the project

Investigate the repository to draft an accurate profile. Do this yourself (use
Glob/Grep/Read/Bash); spawn the `codebase-locator`/`codebase-analyzer` agents only
if the project is large and the layout is unclear.

Gather:

1. **Stack & tooling** — look for manifests and lockfiles: `package.json`,
   `composer.json`, `go.mod`, `pyproject.toml`/`requirements.txt`, `Cargo.toml`,
   `Gemfile`, `pom.xml`, `build.gradle`, etc. Identify languages, frameworks, and
   the package manager actually in use (bun/npm/pnpm/yarn, pip/uv/poetry, …).
2. **Commands** — derive the real **test**, **typecheck**, and **lint/format**
   commands from `package.json` scripts, `composer.json` scripts, `Makefile`,
   `Taskfile`, CI config (`.github/workflows/*`), etc. Note the directory each
   must run in (important for monorepos).
3. **Layout / code map** — detect monorepo vs single app and the top-level
   apps/packages, then build a **code map** of where each kind of code lives (entry
   points, application/business logic, models/schema, migrations, interface/UI/API,
   tests, config). The research agents (`codebase-locator`/`analyzer`/`pattern-finder`)
   rely on this map, so make it accurate.
4. **Conventions** — skim an existing `CLAUDE.md`/`README.md` and a couple of
   source files for naming, structure, and any explicit do/don't rules worth
   carrying into the profile.
5. **Preferred research sources** — from the detected stack, assemble the
   authoritative documentation URLs the `web-search-researcher` agent should
   prioritize: the official docs site for each language, framework, and major
   library/dependency in use (read `package.json`/`composer.json`/etc. dependency
   lists to find the notable ones). Propose concrete URLs (e.g. the framework's docs
   domain, the language reference, key library docs) — don't invent obscure ones;
   prefer official/maintainer sites you're confident about.
6. **Ticket system** — detect which system the project most likely uses, to
   pre-select it in Phase 2:
   - **tmt** — `.claude/tmt/config` exists, or `thoughts/shared/tickets/` contains
     `<PREFIX>-NNNN-*.md` files, or a legacy `TICKET_PREFIX=` line sits in
     `.claude/tce/config` (projects set up by tce ≤1.x, where the ticket system
     was built in).
   - **GitHub Issues** — the `origin` remote points at github.com AND there are
     signals issues are actually used (`#NNN` references or `Fixes #NNN` in
     recent commit messages, issue templates under `.github/`).
   - **Jira** — `KEY-123`-style uppercase ticket keys in recent commit messages
     or branch names, or Jira URLs in the README/docs.
   - **Linear** — Linear-style keys (e.g. `ENG-123`) plus `linear.app` links in
     README/PRs/docs, or a `.linear` config.
   - Treat all of these as a *suggestion* — the user decides in Phase 2.
7. **Existing setup** — check whether `.claude/tce/profile.md` or
   `.claude/tce/tickets.md` already exist (see "Idempotency" below).
8. **Template install** — detect leftovers of the original
   [claude-template](https://github.com/tobyS/claude-template), the
   plugins' predecessor. Check regardless of whether `.claude/tce/` exists —
   a migration may be half-done. Record which of these tce-superseded
   artifacts are present; they feed the cleanup step in Phase 4:
   - `.claude/commands/{research_codebase,create_plan,implement_plan,commit,code_review,design_explore,discuss}.md`
     (these are the predecessor template's **original** filenames — frozen, not
     tce's current command names; see the note in `CLAUDE.md`)
   - `.claude/agents/{codebase-analyzer,codebase-locator,codebase-pattern-finder,thoughts-analyzer,thoughts-locator,web-search-researcher}.md`
   - root `scripts/ticket.sh`
   - `.claude/references/design-system.md` — classify it: **pristine** if it
     still contains the template's placeholder strings (e.g. "Replace this
     with your project's actual design system tokens."), otherwise
     **customized**.
   - `CLAUDE.md` workflow-boilerplate sections — candidates only; the user
     approves each edit in Phase 4: the ticket-numbering paragraph in
     `## General`, `## Git Commit Discipline`, `## Implementation Phase
     Discipline`.

   (The template's ticket scripts and its `.claude/settings.json` hook
   entries are tmt's side of the migration — `/tmt:init` cleans those up.)
9. **Commit convention** — sniff the project's existing commit style from history to
   pre-select a default in Phase 2 (the user decides). Scan the last ~30 subjects
   (`git log --format=%s -n 30`): if a majority match `^\w+(\(.+\))?: ` → **Conventional
   Commits**; else if a majority match `^#?\d+[: ]` → **Issue-reference (`#<ticket-number>`)**;
   otherwise → **Plain / freeform**. Empty or mixed history → default to **Conventional
   Commits**. This is only a suggestion.
10. **Branch convention** — gather a suggestion for Phase 2 (the user decides):
    - **Base branch candidate:** for the remote `git remote` lists (the first, if
      several), `git symbolic-ref --short refs/remotes/<remote>/HEAD` names the
      remote's default branch; if that ref is absent, fall back to the current
      branch (`git branch --show-current`). No remote → "no remote", current branch.
    - **Model suggestion:** if `git log --merges --first-parent -n 30 --format=%s`
      shows merge commits, or `git branch -r` lists branches matching the
      ticket-ID form detected in item 6, suggest **Branch per ticket**; otherwise
      **Current branch**. Empty history → **Current branch**. This is only a
      suggestion — a branch model is team policy.
11. **Delivery, reader & presentation** — gather a suggestion for Phase 2 (the
    user decides):
    - **Delivery:** suggest **Pull request** only when item 10 suggested
      **Branch per ticket** *and* found merge commits; otherwise **Direct**.
    - **Reader:** nothing to detect — it describes the person, not the repo.
    - **Presentation:** nothing to detect — it is how much the person wants
      to see; suggest **Compact**.
    All three are only suggestions — a delivery rule, a reader description and
    a presentation preset are team or personal policy.
12. **`thoughts/` directory rules** — read any `CLAUDE.md` under `thoughts/`
    (e.g. `thoughts/CLAUDE.md`, which the original claude-template shipped).
    If it restricts which directories may exist under `thoughts/shared/` (a
    list of allowed folders, a "Do NOT create arbitrary directories" rule, a
    structure tree or naming table that enumerates them), note every directory
    tce scaffolds (Phase 4 step 4) that it does not allow. tce's agents load
    that file as memory and refuse to write where it forbids, so a missing
    entry stops `/tce:intent` or `/tce:work` mid-run.

## Phase 2: Propose

Present your findings and proposed config for review. Do **not** write anything yet.

```
Here's what I found and what I propose for the tce setup:

**Stack:** [summary]

**Proposed commands (profile.md):**
- Test:      [command(s) + directory]
- Typecheck: [command(s) or "none"]
- Lint:      [command(s)]

**Layout / conventions to record:** [summary]

**Preferred research sources** (for /tce:research web lookups):
- [https://docs.example-framework.com] — [framework] official docs
- [https://lang-reference.example.org] — [language] reference
- [https://lib.example.com] — [notable dependency] docs
  → Add, remove, or correct any of these.

**Design system file?** [Yes if the project has a frontend you'll mock up with
/tce:design_explore — I'll seed .claude/tce/design-system.md from the template;
otherwise No.]

**Permission allowlist for /tce:work:** [N] entries are missing from
.claude/settings.json[, and one stale tce Read entry would be removed] — I'll
show them and ask once the config files are written. [Or: all present,
nothing to add.]

**thoughts/ directory rules:** [only when Phase 1 item 12 found a gap]
[file] does not allow [directories]; tce writes there, so I propose adding
them to its allowed list (and to its structure tree or naming table, if it
has one). You approve the edit when the files are written.
```

If Phase 1 detected a template install, extend the proposal with this
subsection (list only what actually exists):

```
**Template install detected** — this project was set up from the original
claude-template, which the plugins replace:
- Files to remove (after your confirmation in the write phase): [the detected
  .claude/commands/*.md, .claude/agents/*.md, scripts/ticket.sh]
- CLAUDE.md sections proposed for removal/replacement (you approve each edit
  individually): [the detected sections]
- Design system: [pristine skeleton — remove it; say Yes above to seed a fresh
  .claude/tce/design-system.md instead | customized — I'll move it to
  .claude/tce/design-system.md]
- The template's ticket scripts and settings.json hook entries are handled by
  /tmt:init.
```

Then ask about the **ticket system** with the AskUserQuestion tool, following
the AskUserQuestion dialog guidelines (above). tce requires one. Use this copy
verbatim — print the intro, then ask:

Intro (message above the dialog):

```
tce needs a ticket system — tickets are the entry point of the workflow:
research, planning, and implementation all start from a ticket.
```

Question: "Which ticket system does this project use?" — header: "Tickets",
options:

1. **tmt (Toby Markdown Tickets)** — Tickets as markdown files in this repo
   (thoughts/shared/tickets/), managed by the tmt plugin.
2. **GitHub Issues** — Issues on this repo's GitHub, accessed through the gh
   CLI.
3. **Jira** — You'll be asked how Claude reaches Jira: a CLI tool, an MCP
   server, or the REST API with a token.
4. **Linear** — You'll be asked how Claude reaches Linear: an MCP server or a
   CLI.

Move the system detected in Phase 1 to position 1, append " (Recommended)" to
its label, and prefix its description with the detection reasoning, e.g.
"Detected: thoughts/shared/tickets/ contains tmt tickets. " or "Detected:
template install with ticket scripts — /tmt:init migrates the prefix. " (A
custom system arrives via the automatic "Other" option — never offer one
yourself.)

Follow up — in the same AskUserQuestion call where sensible — on the two policy
choices recorded in `tickets.md`. Use this copy verbatim; print the intro
(replace [system] with the chosen system):

```
Two policy choices for how tce works with [system] — both are recorded in
.claude/tce/tickets.md and can be changed there anytime. Status transitions
happen at two moments: a ticket is marked in progress when implementation
starts, and done/closed when all phases are complete and verified.
```

Question: "Should tce update ticket statuses itself?" — header: "Status". For
tmt, offer (in this order):

1. **Update automatically (Recommended)** — tce marks the ticket in progress
   when work starts and done when implementation completes, committed together
   with the work. The natural fit for tickets that live in this repo.
2. **Remind only** — tce never touches ticket status; it tells you when a
   transition is due and you make it yourself.

For shared team systems (Jira/Linear/GitHub), reverse the order and the
recommendation:

1. **Remind only (Recommended)** — Safer for a shared team system: teammates
   see status changes only when you make them yourself. tce tells you when a
   transition is due.
2. **Update automatically** — tce transitions the ticket itself when work
   starts and when implementation completes.

Question: "May tce create tickets in your ticket system?" — header:
"Creation", same options for every system:

1. **Allowed (Recommended)** — /tce:ticket creates the ticket from your text
   after one confirmation; every ticket remains reviewable in your ticket system.
2. **Not allowed** — /tce:ticket hands you the finished ticket as copy/paste
   content instead, unless you allow it once.

Then ask about the **commit convention** with the AskUserQuestion tool, following the
AskUserQuestion dialog guidelines (above). **Use this copy verbatim** — print the
intro, then ask (move the convention detected in Phase 1 to position 1, append
" (Recommended)" to its label, and note in its description that it matches the
project's existing commits):

```
How should tce format commit messages? It writes commits during the workflow
(after research, planning, and each implementation phase), and /tce:commit follows
this convention. It's recorded in .claude/tce/profile.md and you can change it there
anytime.
```

Question: "Which commit convention should tce use?" — header: "Commits", options:

1. **Conventional Commits** — `type(ticket-id): description`, e.g. `feat(TP-0001): …`.
   Types: feat, fix, refactor, docs, test, chore, style, perf, ci, build.
2. **Plain / freeform** — `ticket-id: description`, e.g. `TP-0001: …`. Imperative
   subject, no type prefix.
3. **Issue-reference** — `#ticket-id: description`, e.g. `#123: …`. Best for numeric
   issue trackers like GitHub.

Then ask about the **branch convention** with the AskUserQuestion tool, following the
AskUserQuestion dialog guidelines (above). **Use this copy verbatim** — print the
intro, then ask (move the model suggested in Phase 1 to position 1, append
" (Recommended)" to its label, and prefix its description with the detection
reasoning, e.g. "Detected: no merge commits in recent history. " or "Detected:
remote branches named after ticket IDs. "):

```
Which branch should tce work on? By default tce works on whatever branch the
session is on. If this project develops each ticket on its own branch, tce can
cut that branch from a freshly fetched base before it writes the first artifact
and switch to it in later sessions. It's recorded in .claude/tce/profile.md and
you can change it there anytime.
```

Question: "Which branch model should tce follow?" — header: "Branches", options:

1. **Current branch** — tce never creates or switches branches; research, plan
   and implementation land on whatever branch the session is on.
2. **Branch per ticket** — tce creates the ticket's branch from the base branch
   before the first artifact and switches to it in later sessions; it stops and
   asks when the base cannot be fetched.

If the user picks **Branch per ticket**, follow up in a second AskUserQuestion
call. Use this copy verbatim; print the intro:

```
Two details for the branch-per-ticket model. The branch name is derived from the
canonical ticket ID; the base branch is where ticket branches are cut from — tce
fetches it before branching and never substitutes another branch.
```

Question: "Which branch name pattern?" — header: "Branch name", options:

1. **`<ticket-id>` (Recommended)** — the canonical ticket ID alone, e.g. `TP-0001`.
2. **`feature/<ticket-id>`** — a `feature/` prefix plus the ID, e.g. `feature/TP-0001`.
3. **`<ticket-id>-<slug>`** — the ID plus a short kebab-case slug of the ticket
   title, e.g. `TP-0001-login-timeout`.

Question: "Which base branch?" — header: "Base branch", options: the candidate
from Phase 1 first with " (Recommended)" and the description "Detected:
<remote>/HEAD points at it." (or "Detected: the current branch."), then `main`,
`develop`, `master` minus whichever equals the candidate — each described as
"Ticket branches are cut from <name> on <remote>." The remote is the one from
Phase 1; when there is none, say so in the descriptions ("no remote — tce will
ask you to confirm the base is current each time").

Then settle the **delivery** rule. If the branch answer is **Current branch**,
fill **Direct** without asking — a pull request needs a ticket branch. If it is
**Branch per ticket**, ask with the AskUserQuestion tool, following the
AskUserQuestion dialog guidelines (above). **Use this copy verbatim** — print the
intro, then ask (move the option suggested in Phase 1 to position 1, append
" (Recommended)" to its label, and prefix its description with the detection
reasoning, e.g. "Detected: merge commits in recent history. "):

```
How should a ticket's finished work be delivered? By default tce leaves it on
the ticket branch and you take it from there. With a pull request, tce opens
one against the base branch when /tce:work finishes, you review and merge it,
and the next ticket starts only once it is merged. It's recorded in
.claude/tce/profile.md and you can change it there anytime.
```

Question: "How should finished ticket work be delivered?" — header: "Delivery",
options:

1. **Direct** — no pull request; the work stays on the ticket branch for you to
   take further.
2. **Pull request** — tce opens a pull request against the base branch; you
   merge it before the next ticket starts.

Then ask for the **reader** description. The answer is free-form, so ask **in
prose**, not with AskUserQuestion. **Use this copy verbatim** — print the intro:

```
tce can phrase its questions and summaries for you. If you are fluent in some
of this project's stack and new to other parts, describe that in two or three
lines and tce will explain only the unfamiliar parts. It's recorded in
.claude/tce/profile.md — tighten it there as you learn.
```

Then ask: "Describe yourself as the reader in two or three lines — which parts
of this stack you know well, and which are new to you." Offer one example line
built from the detected Tech stack, e.g. "Fluent in <stack A>; new to <tool B> —
name it and say in half a sentence what it does the first time it appears."
Write what the user gives as the **Described** bullet, lightly tidied but in
their words. Only an explicit "skip" or "none" fills **Not described**; silence
is not a skip — re-ask.

Then settle the **presentation** preset. Ask with the AskUserQuestion tool,
following the AskUserQuestion dialog guidelines (above). **Use this copy
verbatim** — print the intro, then ask:

```
How much should tce show you? Every summary — the plan brief, the dossier, the
intent — is written by a fresh agent that picks out what needs you: the
decisions made on your behalf, what deviates from this project's practice, and
up to three statements you would most likely push back on. The preset decides
which other items it always shows, how many lines it may take, and whether a
run stops at a plan that has no questions for you. It's recorded in
.claude/tce/profile.md and you can change it there anytime.
```

Question: "Which presentation preset?" — header: "Summaries", options:

1. **Compact (Recommended)** — only what needs you, in about 20 lines: the path,
   the plan's questions and phases, the decisions made for you, the exceptions
   and up to three likely push-backs. A run stops at the plan only when the
   plan has questions for you.
2. **Full** — the sections tce has always shown (phases, risk, what was built),
   plus exceptions and likely push-backs, in about 60 lines. A run always
   stops at the plan for your approval.
3. **Guided** — four short questions, and tce writes a custom preset from
   your answers.

For **Compact** or **Full**, fill that preset. For **Guided**, run a short
interview **in prose** (the answers are free-form), one question per message,
each with Compact's value as the suggested answer:

1. "About how many lines should a summary take?" (Compact: 20, Full: 60)
2. "Which items should each summary always show?" — offer Full's three lists
   (Intent shows, Plan shows, Dossier shows) and let the user strike items.
3. "Should each summary end with up to three statements you would most likely
   push back on — yes or no?"
4. "Any formatting preference?" (Compact: the reply-highlight convention the
   project's CLAUDE.md defines, if any; otherwise headings and short bullets)

Fill **Custom** from the answers, with every sub-field the template lists
(Questions stays Compact's line unless the user says otherwise, and so does
Plan stop: `questions only`). Only an explicit "skip" or "none" leaves the
section out (= **Full**); silence is not a skip — re-ask.

For anything genuinely ambiguous in the rest of the proposal (e.g. which of
several test commands is canonical), ask the user, following the
AskUserQuestion dialog guidelines (above).

## Phase 3: Refine

Iterate with the user until they confirm. Adjust the commands, code map,
conventions, commit convention, branch convention, delivery, reader,
presentation, preferred research sources, ticket-system answers, and whether to include the design system file based on
their feedback.

For non-file ticket systems, **verify access before writing**: ask the user for
an existing ticket reference and try the read mechanism (e.g. `gh issue view 123`,
the Jira CLI/MCP call). If it fails, resolve tooling/auth with the user now —
`tickets.md` must only document mechanisms that actually work.

If the user picked **tmt** and it isn't set up yet (no `.claude/tmt/config`),
tell them how to get it — do not try to set it up from here:

```
tmt isn't set up in this project yet. Install and initialize it first:
  /plugin install tmt@toby-plugins   (if not installed)
  /tmt:init                          (agrees a ticket prefix, scaffolds thoughts/shared/tickets/)
Then re-run /tce:init — I'll pick up the tmt config from there.
```

You may finish the rest of the tce setup in the same run and leave the
ticket-system section marked as pending tmt; in that case remind the user to
re-run `/tce:init` after `/tmt:init`.

## Phase 4: Write (only after explicit confirmation)

All seeded files come from the plugin's `templates/tce/` directory. **Copy the
skeletons into the project, then fill in the analyzed values** — `templates/tce/` is
the single source of truth for their structure, so don't reproduce it from memory.

```bash
mkdir -p "${CLAUDE_PROJECT_DIR}/.claude/tce"
cp "${CLAUDE_PLUGIN_ROOT}/templates/tce/profile.md" "${CLAUDE_PROJECT_DIR}/.claude/tce/profile.md"
cp "${CLAUDE_PLUGIN_ROOT}/templates/tce/tickets.md" "${CLAUDE_PROJECT_DIR}/.claude/tce/tickets.md"
```

1. **`.claude/tce/profile.md`** — fill in every section from your analysis: Tech stack,
   Commands, Code map, Conventions, Commit convention, Branch convention,
   Delivery, Reader, Presentation, and Preferred research sources.
   Replace the `[...]` / `<...>` / `https://...` placeholders with real values, and
   delete guidance lines and table rows that don't apply. (Read the copied file first
   to see the exact structure to populate.) Fill the `tce-config-version` HTML comment
   on the first line with the installed plugin version (the `version` field of
   `${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`). Leave `## Dev environment` as
   the template's `[not set]` placeholder — it isn't derivable from static analysis;
   `/tce:design_explore` (or the user, by hand) fills it in later.

   For **`## Commit convention`**, replace the bracketed guidance with just the chosen
   convention's spec (one of the three blocks the template lists), keeping the
   intro paragraph above it. Use the canonical ticket-ID form for this project's
   ticket system (e.g. for tmt, `feat(TP-0042): …` / `TP-0042: …` / `#TP-0042: …`).

   For **`## Branch convention`**, replace the bracketed guidance with just the
   chosen model's bullet, keeping the intro paragraph above it. For **Branch per
   ticket**, fill the name pattern, base branch and remote with the agreed values
   (keep `<ticket-id>` literally in the pattern — it is resolved per ticket at
   runtime) and keep the model's sub-bullets that describe the stop-and-ask rule
   and which commands act. For **Current branch**, keep just that one bullet.

   For **`## Delivery`** and **`## Reader`**, replace the bracketed guidance with
   just the chosen bullet, keeping the intro paragraph above it. For
   **Described**, write the user's lines in place of the `<…>` placeholder,
   lightly tidied but in their words.

   For **`## Presentation`**, replace the bracketed guidance with just the
   chosen preset's bullet **and its sub-fields** — the **Plan stop** line
   among them — keeping the intro paragraph above it. For **Custom**, write
   the Guided answers into the sub-fields.

   Keep **`## Declined standing rules`** exactly as the template has it — its
   intro and the `None yet.` line; the step loop and `/tce:refresh` fill it.

2. **`.claude/tce/tickets.md`** — fill the backend sections (System, Canonical
   ticket ID, Reading, Parent/epic, Creating, Title/body layout, Status/completion,
   Listing) for the agreed system and policy choices. Leave the "What tce needs
   from a ticket" section untouched — it is backend-independent. Guidance per
   system:

   - **tmt**: tickets are files at `thoughts/shared/tickets/<PREFIX>-NNNN-slug.md`
     (prefix from `.claude/tmt/config`); canonical ID `<PREFIX>-NNNN`, sub-tickets
     `<PREFIX>-NNNNa`; *reading* = read the matching file; *parent* = strip the
     letter suffix and read that ticket; *creating* = determine the next free
     number by scanning the directory for the highest `<PREFIX>-NNNN`, then write
     the file following the structure of existing tickets (initial status Open;
     statuses Open, In Progress, Done, Rejected — a tmt hook validates them);
     *title/body layout* = a `# <PREFIX>-NNNN: <title>` heading, then the
     `**Status:**` / meta lines, then the body; *status* = edit the `**Status:**`
     line (start → In Progress, complete → Done, reject → Rejected), terminal
     statuses Done and Rejected; *listing* = glob
     `thoughts/shared/tickets/<PREFIX>-*.md`, title from the `# <PREFIX>-NNNN:
     <title>` heading, status from the `**Status:**` line, complexity from
     `**Estimated Complexity:**`, priority "none".
   - **GitHub Issues**: canonical ID `GH-<n>` in filenames/commit scopes (the
     issue itself is `#<n>`); *reading* = `gh issue view <n> --comments`;
     *parent* = linked/tracking issues if the project uses them; *creating* =
     `gh issue create --title ... --body ...` (if allowed; initial state open);
     *title/body layout* = the issue title field and the issue body field;
     *status* = start → remind or reopen/label, complete → `gh issue close <n>`,
     reject → `gh issue close <n> --reason "not planned"`, or remind-only per the
     policy choice, terminal status closed; *listing* = `gh issue list --state
     all --limit 200 --json number,title,state,labels`, complexity and priority
     from labels if the project uses them, otherwise "none".
   - **Jira / Linear / custom**: write down exactly the access mechanism the
     user confirmed in Phase 3 (CLI invocations, MCP tool names, URL patterns),
     the canonical ID form (native keys like `ABC-123` usually work as-is), how a
     title + body map to the system's fields, the agreed creation policy and
     start/complete/reject transitions with the system's terminal statuses, and
     the query that enumerates tickets for listing (plus where complexity and
     priority live in that result, or "none").

3. **`.claude/tce/design-system.md`** (only if agreed) — copy the template; the user
   fills in real tokens later:

   ```bash
   cp "${CLAUDE_PLUGIN_ROOT}/templates/tce/design-system.md" "${CLAUDE_PROJECT_DIR}/.claude/tce/design-system.md"
   ```

   Exception: if Phase 1 classified the template's
   `.claude/references/design-system.md` as **customized**, move that file
   here instead of copying the skeleton — the user's tokens carry over.

4. **Scaffold the `thoughts/` tree** (skip any that already exist), with a
   `.gitkeep` in each so empty dirs are committable. (`tickets` is deliberately
   absent — that's tmt's directory.)

   ```bash
   cd "${CLAUDE_PROJECT_DIR}"
   for d in research plans reviews mockups discussions intents dossiers; do
     mkdir -p "thoughts/shared/$d"
     touch "thoughts/shared/$d/.gitkeep"
   done
   ```

   If Phase 1 item 12 found a `thoughts/` rules file that does not allow some
   of these directories, show the concrete edit — the entries added to its
   allowed list, and to its structure tree and naming table where it has them,
   each with a one-line purpose in the file's own style — and apply it only on
   the user's approval (free-form, as for the CLAUDE.md sections in step 5).
   Change nothing else in that file.

5. **Template cleanup** (only when Phase 1 detected template artifacts):

   a. **Superseded files** — list the detected files again, then ask,
      following the AskUserQuestion dialog guidelines (above). Use this copy
      verbatim — print the intro, then ask:

      Intro (message above the dialog):

      ```
      These files from the original claude-template are replaced by the tce
      plugin (git history preserves them):

      [the detected list: .claude/commands/*.md, .claude/agents/*.md,
      scripts/ticket.sh, and — if pristine — .claude/references/design-system.md]
      ```

      Question: "Remove the superseded template files listed above?" —
      header: "Cleanup", options:

      1. **Remove them (Recommended)** — The tce plugin's commands and agents
         replace them; git history preserves the files.
      2. **Keep them** — The un-namespaced commands keep appearing alongside
         the /tce:* versions until you remove them manually.

      On approval, delete exactly the listed files; remove
      `.claude/commands/`, `.claude/agents/`, `.claude/references/`, and
      `scripts/` only if they are empty afterwards. A **customized**
      design-system file is not deleted — it was moved in step 3 (delete the
      old location only as part of that move).

   b. **CLAUDE.md sections** — for each workflow-boilerplate section
      identified in Phase 1, show a concrete proposal (the text to delete or
      replace, and what supersedes it) and apply only the edits the user
      approves — free-form approval per edit, since the set varies by
      project. Never touch content you can't attribute to the template.

   Never touch anything under `thoughts/shared/` — existing tickets,
   research, plans, and mockups are the project's data and carry over as-is.

6. **Allowlist** — `/tce:work`'s agents run in their own contexts, where its
   command-level grants do not reach, so the tools they need must not prompt.
   Compute the entries:
   - tce's own files. The agents read tce's reference files at the point of
     use, from `${CLAUDE_PLUGIN_ROOT}/references`, which lies outside the
     project directory. Look at the path `${CLAUDE_PLUGIN_ROOT}` resolved to in
     this session: under `~/.claude/plugins/` (a marketplace install, whose
     cache directory changes with every version) → `Read(~/.claude/plugins/**)`;
     anywhere else (a directory-sourced marketplace or `--plugin-dir`, which
     load the plugin from its source directory) → `Read(//<that path, without
     its leading slash>/**)`, e.g. `Read(//src/tce/**)` for `/src/tce`. The
     double slash is Claude Code's absolute form: a single leading `/` is
     relative to the project, so `Read(/src/tce/**)` never matches.
     **Stale entry:** if `permissions.allow` holds that single-slash form for
     this path — exactly `Read(<that path>/**)`, which tce up to 1.7.0 wrote —
     offer its removal in this step's dialog. Match that exact string only;
     never remove any other entry.
   - the agents' documents: `Edit(thoughts/shared/**)`
   - local git: `Bash(git add:*)`, `Bash(git commit:*)`, `Bash(git diff:*)`,
     `Bash(git log:*)`, `Bash(git show:*)`, `Bash(git status:*)`,
     `Bash(git rev-parse:*)`, `Bash(git branch:*)`
   - the profile's test, typecheck and lint commands: `Bash(<command>:*)`
   - tce's scripts, one entry each for `ticket.sh`, `stage.sh`, `branch.sh`,
     `baseline.sh` and `work.sh`. The step commands ask their questions in
     prose and end the turn, and a command's own grant lasts only that turn,
     so the scripts the loop runs after the reply must be allowed here. Look
     at the same resolved `${CLAUDE_PLUGIN_ROOT}`: under `~/.claude/plugins/`
     (a marketplace install) →
     `Bash(<home>/.claude/plugins/cache/*/tce/*/scripts/<x>.sh *)`, with
     `<home>` written out as the absolute home directory (Claude Code does not
     expand `~` in a Bash rule) and `<x>` the script's name — the two `*`
     stand for the marketplace and the version directory, so the entry
     survives every update; anywhere else → `Bash(<that path>/scripts/<x>.sh *)`,
     e.g. `Bash(/src/tce/scripts/stage.sh *)` for `/src/tce`.

   **Never** `git push` and never `gh` — pushing and opening a pull request
   happen only in `/tce:work` itself, which grants them for its own turn. tce's
   scripts are different: they are read-only or tce-scoped helpers the loop
   calls on every step, including after a prose reply, and they never push. Skip
   entries `permissions.allow` already holds; if none are missing and no
   stale entry is present, skip this step silently. Show the exact entries
   that would be appended to `${CLAUDE_PROJECT_DIR}/.claude/settings.json`
   `permissions.allow`, and the stale entry that would be removed, then ask.
   Use this copy verbatim — print the intro, then ask:

   Intro (message above the dialog):

   ```
   These permission entries let /tce:work's agents read tce's reference files,
   commit, and run your project's test commands, and let the tce commands run
   their own scripts after you answer a question, without stopping on a prompt.
   They are appended to .claude/settings.json; nothing else in that file
   changes.
   ```

   Question: "Append these entries to .claude/settings.json?" — header:
   "Allowlist", options:

   1. **Append them (Recommended)** — Teammates get them once you commit the
      file.
   2. **Skip** — /tce:work will stop on a permission prompt for each of these
      until you allow them.

   When a stale entry is present, use this intro instead (with the stale
   entry's path for `<path>`):

   ```
   These permission entries let /tce:work's agents read tce's reference files,
   commit, and run your project's test commands, and let the tce commands run
   their own scripts after you answer a question, without stopping on a prompt.
   They are appended to .claude/settings.json, and the entry
   Read(<path>/**) is removed: an earlier tce wrote it with a single leading
   slash, which Claude Code reads as a path inside this project, so it never
   matched. Nothing else in that file changes.
   ```

   and this question: "Apply these changes to .claude/settings.json?" —
   header: "Allowlist", options:

   1. **Apply them (Recommended)** — Teammates get them once you commit the
      file.
   2. **Skip** — /tce:work will stop on a permission prompt for each of these
      until you allow them.

   On approval, edit surgically: if the file does not exist, create it with only
   `{"permissions": {"allow": [...]}}`; otherwise append the missing entries to
   the existing `permissions.allow` array (creating the array if needed), no
   duplicates, remove exactly the stale array element if one is present, and
   leave every other key and entry byte-identical.

7. **Confirm and hand off:**

   ```
   tce is set up:
   - .claude/tce/profile.md
   - .claude/tce/tickets.md    (ticket system: [system])
   - [.claude/tce/design-system.md — remember to fill in real tokens]
   - thoughts/shared/* scaffolded
   - [.claude/settings.json — N allowlist entries appended[, stale Read entry
     removed], only if step 6 ran]
   - [template migration: removed N superseded files, edited CLAUDE.md
     sections (…), moved/replaced the design-system file — only what ran]

   Commit these, then start the workflow from a ticket:
   [create a ticket in your system (or with /tce:ticket), agree its intent with /tce:intent <ID> — then /tce:research <ID> or /tce:work <ID>]
   ```

   Do **not** commit automatically — leave that to the user (or suggest `/tce:commit`).

## Idempotency

If `.claude/tce/profile.md` or `.claude/tce/tickets.md` already exist, do not
clobber them. Read them, show what differs from your fresh analysis, and ask
whether to update specific values. Treat re-running `/tce:init` as "review and
amend the existing setup," not "start over."

Also compare the `tce-config-version` HTML comment at the top of `profile.md`
against the installed plugin version (`${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`):

- **Same version** — report "tce config is already up to date (v[X.Y.Z])" and
  leave it alone (apart from any amendments agreed above).
- **Older or missing** — tell the user the config was written by an older tce
  (a `profile.md` without the comment predates version markers), walk through
  any config changes the newer version requires, and update the marker to the
  installed version. Ask before writing, as always. Today these are the
  changes to walk through:

  - A `profile.md` without the comment needs the version-marker comment line added.
  - A `profile.md` without a `## Dev environment` section (added for
    `/tce:design_explore`'s automated baseline capture) needs the section
    inserted, directly after `## Commands`, with its `[not set]` placeholder —
    never guess a URL.
  - A `profile.md` without a `## Branch convention` section (added in tce 1.1.0)
    needs it inserted directly after `## Commit convention`. Do not assume a
    model: run the branch-convention dialog from Phase 2 and fill the section
    from the answer. **Current branch** is what the project effectively had so
    far, so it is the safe answer when in doubt.
  - A `tickets.md` without a `## Listing tickets` section (added in tce 1.2.0 for
    `/tce:list`) needs it inserted directly after `## Status / completion`, and
    that section extended with the project's terminal statuses. Fill both from
    the backend already recorded rather than re-asking: the enumeration mechanism
    follows from the system named in `## System` (see the per-system guidance in
    Phase 4 step 2), and the terminal statuses from the status policy already
    written down. Priority is "none" unless the backend demonstrably has one.
  - A `profile.md` without `## Delivery` and `## Reader` sections (added in tce
    1.3.0) needs them inserted, in that order, directly after `## Branch
    convention`. Run the Delivery dialog (only under Branch per ticket — else
    fill **Direct**) and the Reader prompt from Phase 2, and fill from the
    answers. **Direct** is what the project effectively had so far, so it is
    the safe answer; for Reader, write what the user describes, and only an
    explicit skip fills **Not described**. The user may decline the upgrade;
    an absent section behaves exactly like its default. Also create
    `thoughts/shared/intents/` with a `.gitkeep` if it is missing.
  - tce 1.4.0 changes no config file, but its orchestrating `/tce:work` needs
    the allowlist from Phase 4 step 6. On every re-run — on the same version
    too — compute the entries and offer the missing ones with that step's
    dialog; skip silently when none are missing.
  - tce 1.7.1 corrects the `Read` entry for a directory-sourced tce (Phase 4
    step 6): the every-re-run check above offers `Read(//…/**)` as missing and
    the stale single-slash entry's removal; nothing is version-gated.
  - tce 1.8.0 asks every step-command question in prose, so the loop's
    scripts run in a later turn than the command's own grant: the
    every-re-run check above now also offers the five script entries of
    Phase 4 step 6 (`ticket.sh`, `stage.sh`, `branch.sh`, `baseline.sh`,
    `work.sh`) when they are missing. A `profile.md` without a
    `## Presentation` section (added in tce 1.8.0) needs it inserted directly
    after `## Reader`: run the presentation dialog from Phase 2 (Compact,
    Full or Guided) and fill from the answer. The user may decline; an
    absent section behaves exactly like **Full**, the preset closest to what
    the project saw so far. A `profile.md` without `## Declined standing
    rules` (added in tce 1.8.0) needs it inserted after `## Presentation`
    (or after `## Reader` when the user declined Presentation), as the
    template has it. Then offer the **standing-rule catch-up** once: tce
    1.8.0's research proposes recurring decisions as standing rules, but only
    from one ticket's documents, so the history so far is never counted. If
    the user accepts, have the `tce:thoughts-analyzer` agent report the
    `## Decisions` lines of every intent and plan under `thoughts/shared/`
    (fenced code ignored, each with its ticket ID or slug); keep what two or
    more tickets decided the same way, counted once per ticket, minus what
    `CLAUDE.md`, `## Conventions` or the declined list already states; show
    the draft as a numbered list in prose (`<n>. <rule> — <k> tickets:
    <IDs>`) and ask for the numbers to record. Accepted ones become one line
    each under a `## Standing rules` heading at the end of the project's
    `CLAUDE.md`; the others one line each under `## Declined standing
    rules`. Nothing under `thoughts/` is written. Declining the catch-up
    writes nothing; `/tce:refresh` offers it again.
  - A `## Presentation` section without a **Plan stop** sub-field (added
    after tce 1.8.0) needs the line added after its Questions line:
    `always` under Full, `questions only` under Compact; under Custom, ask
    in prose which of the two. For Full and Compact, also offer to bring
    `Plan shows` and `Sample` to the template's current values. The user
    may decline; a section without the line behaves exactly like `always`.
  - tce 1.4.3 scaffolds `thoughts/shared/dossiers/` (where `/tce:work`'s
    verifier writes the dossier): create it with a `.gitkeep` if it is missing.
    On every re-run, also run Phase 1 item 12 and offer the `thoughts/` rules
    edit from Phase 4 step 4 when a scaffolded directory is not allowed there.

**Legacy projects:** a `.claude/tce/config` file (with `TICKET_PREFIX=`) comes
from tce ≤1.x, where the ticket system was built into this plugin. tce no longer
reads it; the prefix now lives in `.claude/tmt/config` (the tmt plugin reads the
legacy file as a fallback until `/tmt:init` migrates it). Point the user at
`/tmt:init`, which migrates the prefix and offers to delete the legacy file.

**Template installs:** the Phase 1 template probe runs even when `.claude/tce/`
already exists, so leftovers of the original claude-template are caught on
re-runs too — a re-run reviews, amends, and finishes any incomplete migration
via the Phase 4 cleanup step.

## Notes

- Writing files under `.claude/` is an ordinary file write (it just needs the
  normal write approval). The edits this command makes to
  `.claude/settings.json` are the allowlist append in Phase 4 step 6 and, in
  the same approval, the removal of tce's own stale single-slash `Read` entry
  for the current plugin root — only on explicit approval, surgically, and
  never widened (never `git push`, never `gh`, never any other key,
  never any other removal). The template's hook entries there are
  `/tmt:init`'s job.
- The one `CLAUDE.md` edit besides the approved template-boilerplate and
  `thoughts/` rules edits is the 1.8.0 catch-up's `## Standing rules` lines,
  each one approved by number.
- Template migration never touches anything under `thoughts/shared/` — the
  document tree carries over unchanged.
- `.claude/tce/` is meant to be **committed** — it's shared project config, not
  personal settings.
