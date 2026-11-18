---
paths:
  - "plugins/tsf/**"
---

# tsf — the dispatcher, the environment, the gates and the landing

Part of this repository's instructions; the cross-plugin rules and the list of
rules files are in the root `CLAUDE.md` ("Where the rules live"). tsf's machine
contracts are in `contracts.md` next to this file.

## Layout

```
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
```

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
see TP-0029's transcript runbook in `.claude/rules/tle.md`).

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

## Invocation control: tsf's classification (TP-0017)

The general rule and the flag's side effects are in the root `CLAUDE.md`
("Invocation control").

The tsf commands classify by the same logic, with the same load-bearing omission as
tle's `/tle:run` (`.claude/rules/tle.md`):

- **`/tsf:init` and `/tsf:spec` — carry the flag.** Both are interactive, human-run
  and side-effectful (labels, issues, branches); nothing delegates into them.
- **`/tsf:cycle` — must NEVER carry the flag.** Its caller is the `/loop` runner,
  which fires `/tsf:cycle` as a prompt every iteration; a flagged skill fired that
  way arrives as plain text and the factory silently stops after one cycle. The
  flag is omitted, never written as `false`.

tsf's agents are dispatched by `/tsf:cycle` through the Agent tool, not the Skill
tool, so they carry no classification either.

## Testing tsf changes

The general checks (manifests, scripts, end to end) are in the root `CLAUDE.md`
("Testing changes").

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
