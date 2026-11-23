<!--
Runtime reference: the dispatch / ask / resume loop of tce's step commands.
Read at the point of use — always in full, even if already read earlier in the
session — by /tce:work, /tce:research, /tce:plan, /tce:implement and
/tce:quickfix, each of which runs it in its own lane (the steps it runs, the
rows it starts from, where it stops). Never copied into consuming projects.

This file is the one description of the loop: the commands carry only their
lane, and the agents carry each step's working. Changes to this file are
command-contract changes under the CLAUDE.md rule "tce: the step commands are
orchestrators" (the loop span: this file, work-dispatch.md, work-brief.md and
the five commands' lanes). Every question it asks is a prose question (see
"Asking in prose"). The run stops at most once at the plan (Step 6): the
plan's open questions travel in the presenter's brief, a plan without
questions stops for approval unless the profile's `## Presentation` section
says `Plan stop: questions only`, and the practice candidates are listed at
the end of the run ("Standing rules"). A `size: Small` intent without
research and plan takes the direct path and does not reach Step 6 at all:
Step 7 dispatches the implementer in `mode: direct`, which writes a short
plan from the intent and builds it — or says the work is not small, and the
run goes on with research (Step 5).

Contents:
1. Asking in prose
2. Invariants
3. Entry (ticket ID or intent path)
4. Steps 0–12
5. Standing rules
6. Lanes
-->

# The step loop

Throughout this file, `<command>` is the name of the command running the loop
(e.g. `/tce:work`), `<argument>` is its argument as the user gave it (a ticket
ID or an intent path), and `<ID>` is the canonical ticket ID — or, for a
ticketless intent, the intent's slug (see Entry). `[PREFIX]-XXXX` stands for a
canonical ticket ID as `tickets.md` defines it.

### Asking in prose

Every question this loop asks is a prose message that ends your turn:

- Context first: the one or two lines the human needs to answer without
  opening a document.
- Then the questions, numbered `1.`, `2.`, … — one decision each, its
  options lettered `a)`, `b)`, … in the order returned, the recommended one
  marked "(recommended)".
- Close with one line: "Reply with the numbers and letters, or in your own
  words."

A plan's open questions are already in this shape when they reach you: the
presenter's brief carries them with their context (Step 6). Print the brief
as returned and add only the closing line Step 6 gives.

Then end the turn. The human's reply arrives in a later turn and continues
the run from the step that asked; nothing about the ask is kept but what is
on disk and the planner's agent ID.

---

## Invariants

1. **One agent per step, in the foreground.** Dispatch with "Use the
   tce:<agent> agent" and wait for its result: `tce:researcher`,
   `tce:planner`, `tce:plan-challenger`, `tce:presenter`, `tce:implementer`,
   `tce:verifier`.
2. **Artifacts travel by path, never by contents.** Payloads are the
   `key: value` lines in `work-dispatch.md`; you never paste a document into a
   prompt and never read the research's or plan's body. You read only what the
   position table names, the agents' returns, and the ticket (for a ticketless
   intent: the intent).
3. **You never edit code, the research or the plan's body.** Your only writes
   are the plan's `## Implementation Closeout`, the ticks on Manual items the
   human confirmed (Step 12), the ticket's done transition, the delivery, and
   the standing rules the human accepted or declined at the run's closing
   ("Standing rules") — one line each in the project's `CLAUDE.md` or the
   profile.
4. **Only `needs decision` and `blocked` reach the human**, plus the
   presenter's returns (the plan brief with the plan's open questions, a
   delta, the dossier summary with its practices list) and the closing
   confirmation of items left for them. `done with concerns` never stops the
   run.
5. **Ask in prose and end the turn.** The scripts the loop calls are in the
   project's allowlist (`/tce:init`), so a reply in a later turn runs without
   prompts; without those entries a later turn prompts once per script.
6. **The position is re-derived from disk** after every step, never
   remembered.

## Entry

The argument is a ticket reference **or** a path into
`thoughts/shared/intents/`.

- **A ticket reference** (as `tickets.md` defines it) → a ticket run; `<ID>`
  is its canonical ID.
- **A path into `thoughts/shared/intents/`** → grep the file's `ticket:`
  frontmatter line. A ticket ID → continue exactly as for that ticket. `none`
  → a **ticketless** run: `<ID>` is the intent's **slug** — its filename
  without the leading `YYYY-MM-DD-` and the `.md` — and every payload carries
  `ticket: none`, `ticket-file: none` and `intent: <that path>`. If the file
  is not on the current checkout and `profile.md`'s `## Branch convention`
  says **Branch per ticket**, it may live only on its own branch: treat the
  run as ticketless with `<ID>` = the filename's slug, and check its
  `ticket:` line at the end of Step 2 instead. With no file and any other
  convention, it is "anything else".
- **Anything else** (no argument, free text, another path) → refuse and stop
  with the running command's usage line and: "Write an intent first with
  `/tce:intent`, or explore with `/tce:discuss`."

## Step 0 — Preflight

Run `"${CLAUDE_PLUGIN_ROOT}/scripts/work.sh" preflight`. Unless both
`foreground:` and `timeout:` say `ok`, your **entire reply** is the five lines
between the fences below, **exactly as written**
— every character and line break; the fence lines are not part of it, so do
not wrap it in a code block; nothing before it, nothing after it, no mention
of the check's output and no re-run line — and stop:

```
This tce command needs foreground agents and a long Bash timeout. Quit Claude Code,
then start it again with:

  export CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1
  export BASH_DEFAULT_TIMEOUT_MS=600000
```

Otherwise, if `profile:` says `older <profile version> <plugin version>`, the
output ends with a three-line warning in bold. Your next message, before any
other tool call, is those three lines **exactly as written** and nothing else
— every character and line break, no sentence of your own around them, no
summary of them at the end of the run — and you carry on with the run in the
same turn. Print it once per run: `/tce:quickfix` reaches this step twice. Any other `profile:` value prints nothing.

## Step 1 — Ticket

Resolve the canonical ticket ID as `tickets.md` describes. Read the ticket now,
fully, with `tickets.md`'s read mechanism — even if it appeared earlier in this
conversation. Ticketless: there is no ticket; read the intent at the end of
Step 2 instead, fully — it is the input, and it may live only on its branch.

## Step 2 — Branch

Read the `## Branch convention` section of `profile.md`. If it is absent or says
**Current branch**, skip this step entirely and print nothing (ticketless: then
read the intent now, as Step 1 says). If it says
**Branch per ticket**, resolve the branch name from the recorded pattern (a
`<slug>` element is a short kebab-case slug of the ticket title) — ticketless:
the **ticketless branch name**, the recorded pattern with the intent's slug
substituted for `<ticket-id>` and a `<slug>` element dropped together with one
adjoining separator (`-`, `_` or `/`), so `<ticket-id>-<slug>` and
`<ticket-id>` both give `<intent-slug>`, and `feature/<ticket-id>` gives
`feature/<intent-slug>` — and run
`"${CLAUDE_PLUGIN_ROOT}/scripts/branch.sh" switch <branch>`: `switched` or
`already` → continue (one line naming the branch); `missing` → refuse as in
Step 3 point 2 — `/tce:intent` cuts the ticket branch before it writes the
intent, so a missing branch means there is no intent yet, and `<command>` never
cuts one itself; `dirty` → ask the user to commit or stash, then re-run;
`blocked` → report the `detail:` line and stop.

`missing` on a ticketless run has one exception:

- The intent file is on the current checkout (an intent written before tce
  1.6.0, committed where the session is) → run
  `"${CLAUDE_PLUGIN_ROOT}/scripts/branch.sh" create <branch> <base> <remote> --trust-local`.
  `created` → print one line: "Cut <branch> from the local <base>, which
  holds this intent (written before tce 1.6.0)."; `dirty` → ask the user to
  commit or stash, then re-run; any other result → report the `detail:` line
  and stop.
- Otherwise → refuse and stop: "No intent at <path> — write one with
  `/tce:intent`."

Ticketless, after the branch is in place: if the intent file is not on disk,
stop: "<branch> does not contain <path>; switch to the branch that holds the
intent and re-run `<command> <argument>`." Otherwise read the intent now,
fully; if its `ticket:` line is not `none`, refuse and stop: "<path> is
<that ticket>'s intent — run `<command> <that ticket>`."

## Step 3 — Intent and parent

1. Run `"${CLAUDE_PLUGIN_ROOT}/scripts/ticket.sh" <ID>` and
   `"${CLAUDE_PLUGIN_ROOT}/scripts/stage.sh" <ID>`.
2. If `stage.sh`'s `intent:` line is empty, refuse and stop:
   "No intent for <ID> — run `/tce:intent <ID>` first."
3. If the ticket has a parent (per `tickets.md`'s "Parent / epic tickets"), run
   `ticket.sh` for the parent too; its ticket, research and plan paths become
   the `parent:` field. Ticketless: `parent: none`.
4. **Design exploration** is decided in the intent, not inside this flow.
   `grep -n '^design:' <the intent's path>` and take the first match, the
   frontmatter record. `pending` → stop, before any dispatch: "Design
   exploration is pending for <ID> — run `/tce:design_explore <ID>`, then
   `/tce:intent <ID>` to record the decision, then `<command> <argument>`
   again." (ticketless: the intent's path in place of `<ID>` in both
   commands). Any other value, or no such line — an intent written before
   the record existed — → continue: the planner follows the record, and puts
   the design question into the plan only when there is none.

## Step 4 — Position

Read `${CLAUDE_PLUGIN_ROOT}/references/work-dispatch.md` **now — in full**, and
take the first row of its position table that matches. If that row is not
among your lane's start rows, print your lane's *otherwise* line and stop.
Otherwise print one line:
"<ID>: continuing at <step> (phases done: <k>/<N>)" — leave out the
parenthesis before a plan exists. Then run the steps below from there, in
order, re-running `stage.sh` (and the table) after each, and only those steps
your lane names; after its last one, print what the lane says and stop.

**Every dispatch** uses the payload `work-dispatch.md` gives for that agent and
mode. **Every return** is read for its `tce-return` block:

- Missing or unreadable → resume the agent once with the retry note from
  `${CLAUDE_PLUGIN_ROOT}/references/agent-returns.md`, verbatim; a second
  failure is `blocked`.
- `artifact:` names a path → run
  `"${CLAUDE_PLUGIN_ROOT}/scripts/work.sh" artifact <path>`; anything but
  `yes`/`yes`/`yes` is `blocked`, naming the failed check.
- `blocked`, or `needs decision` outside planning → render it per
  `work-dispatch.md` and stop.
- `done with concerns` → keep the concerns for the dossier and continue.
  Yours is the second copy: the agent also wrote each concern into its own
  artifact (`agent-returns.md` says where), so a run resumed in a new
  session, which has lost your copy, loses no concern. Only the
  plan-challenger's and the presenter's concerns exist in the run alone.

## Step 5 — Research

Dispatch `tce:researcher`. When its summary names config drift, keep its
drift line for the final summary: "Research found tce config looks stale
(<what drifted>) — consider `/tce:refresh`."

## Step 6 — Planning (the one plan stop)

The planner decides what it can and writes a draft plan; what only the human
can settle is a section of that plan, `## Questions for you`, which the brief
shows. So the run stops here at most once: for the answers when the plan
has questions; otherwise for approval — unless the profile's **Plan stop**
line says `questions only`, and then not at all.

1. Read `${CLAUDE_PLUGIN_ROOT}/references/work-brief.md` **now — in full**.
2. **Draft.** Dispatch `tce:planner` with `mode: write`, then run Step 4's
   artifact check on the plan it names. It returns no questions of its own:
   they are in the plan.
3. **Challenge the plan.** Dispatch `tce:plan-challenger` with `mode: plan`.
   On `needs decision`, resume the planner with `mode: challenge-fix` and the
   failing lines, run Step 4's artifact check on the plan it names, then
   challenge again — at most 3 rounds; then stop with `needs decision`. Keep
   its human items.
4. **Present.** Dispatch `tce:presenter` with `kind: brief` and the plan as
   `artifact:`. Then dispatch `tce:plan-challenger` with `mode: brief` and
   the presenter's return before its block as `brief:`. On `needs decision`,
   dispatch the presenter once more with the failing lines as `findings:`
   and check its return once more — one round, never more. Print the
   presenter's last return before its block exactly as returned, then, under
   "Challenger notes:", the plan check's human items and the last brief
   check's remaining fail and human lines (leave the heading out when there
   are none).
5. **The plan stop.** Run `grep -n '^## Questions for you' <the plan's path>`.
   - **Found** — the plan has open questions, and the brief you just printed
     shows them. Close your message with this line, and end the turn:

     "Reply with the numbers and letters, or in your own words. **approve**
     takes every recommended option; **stop** keeps the draft committed —
     come back with `<command> <argument>`."
   - **Not found** — the plan has nothing to ask. Read the **Plan stop**
     line of `profile.md`'s `## Presentation` section:
     - `questions only` → the human chose to be stopped for questions only,
       and the brief you printed is all they need: add nothing to it and
       continue in the same turn — with Step 7, or with what your lane
       prints after this step.
     - `always`, a section without that line, or no `## Presentation`
       section → ask, as the last lines of your message, and end the turn:

       "Approve the plan? Reply **approve** to start implementation — it
       runs to the dossier without further questions unless something
       blocks — **stop** to keep the plan committed and come back later
       with `<command> <argument>`, or write your push-back."
6. **The reply.**
   - **stop** → stop. The plan's design-exploration question answered with
     its stop option is a stop too — and so is a bare **approve** while that
     option is the recommended one: "Run `/tce:design_explore <ID>`
     (ticketless: the intent's path in place of `<ID>`), then
     `<command> <argument>` again."
   - **Answers, or approve with nothing else** → without open questions,
     continue with Step 7. With open questions, map the reply onto each
     question and file the answer under the label that leads that question
     in the brief (its `Header:`); resume the planner with `mode: answer` and
     the answers verbatim, each under its label — `answers: recommended` for
     a bare **approve**. Run Step 4's artifact check on the plan it names
     and grep again. A section that is still there comes with a
     `needs decision` return carrying a question the answers opened: ask it
     as "Asking in prose" says, end the turn, and take the reply as this
     point again. Once the section is gone, challenge the plan as in
     point 3, then continue with Step 7. No presenter runs after the
     answers: what they changed is on record in the plan's `## Decisions`.
   - **A reply that also pushes back in free text** — anything beyond
     answers, **approve** or **stop**. What happens depends on the profile's
     **Plan stop** line (point 5):
     - `questions only` → the text is folded in and the build starts, with
       no second look: resume the planner with `mode: answer`, the answers
       filed as in the bullet above and the text verbatim as `push-back:`,
       then go on exactly as that bullet says — artifact check, grep (a
       section still there is a `needs decision` to ask), challenge,
       Step 7, no presenter. What the text changed is on record in the
       plan's `## Decisions`.
     - `always`, no such line or no section → the human sees what changed
       and is asked again: resume the planner with `mode: revise`, the text
       verbatim as `push-back:` and any answers as `answers:`. Run Step 4's
       artifact check on the plan it names, challenge it as in point 3,
       then present as in point 4 but with `kind: delta` and the planner's
       change lines as `changes:`, print, and run the plan stop (point 5)
       again. A `needs decision` from `revise` is asked like one from
       `answer`.

When this step is reached from the position table with a plan already
written (row 8), start at point 4.

## Step 7 — Implement

**The direct build** — reached from position row 10: a `size: Small` intent
with no research and no plan. Run `git rev-parse HEAD` and dispatch
`tce:implementer` with `mode: direct`, `research: none` and that SHA as
`base-commit:`. It reads the code around the intent's anchors, writes a
short plan of at most two phases, commits it and builds it as in
`mode: phase` — or finds that the work is not small and writes nothing. Read
its return:

- **`artifact: none` and a summary that starts `Not small:`** → nothing was
  written, and the disk still shows row 10. Do not re-derive the position.
  When your lane has Step 5, continue with it now, in the same run, and go
  on from there as your lane says: the research document, once committed, is
  what makes this run and every later one take the full path. When your lane
  has no Step 5, print its *not small* line and stop.
- **Anything else** → re-run `stage.sh` and go on as for any plan: point 1
  below does not apply (there is no research document), and point 2's
  comparison starts from `k` = 0. A `done` or `done with concerns` return
  that left no plan on disk is `blocked` like one that logged no phase.

For a plan that exists (rows 7 and 8):

1. **Repository state check** — only when `stage.sh` names a research
   document. Grep the research document's `git_commit:`
   frontmatter line and run
   `"${CLAUDE_PLUGIN_ROOT}/scripts/baseline.sh" <git_commit> <research-path>`.
   Pass its `baseline:` to every implementer dispatch as `research-baseline:`
   (or `none` on `source: none`); the implementer spot-checks what changed
   since. A plan built directly has no research: its dispatches carry
   `research: none` and no `research-baseline:`.
2. Dispatch `tce:implementer` with `mode: phase` and `phase: k + 1`. When the
   plan has no `**Base commit**` yet (grep), first run `git rev-parse HEAD`
   and pass it as `base-commit:`. One dispatch may complete several phases:
   the implementer goes on with the next phase after each phase's commit and
   hands over at a phase boundary when its context has grown heavy. After
   each return, re-run `stage.sh` and compare its `k` with the `k` before the
   dispatch:
   - `k = N` → every phase is logged: continue with Step 8.
   - `k` moved and `k < N` → dispatch again, fresh, with the new `k + 1`.
   - `k` unchanged on a `done` or `done with concerns` return → stop as
     `blocked`: "the implementer returned done without logging a phase".
     Nothing else keeps the loop from spinning.

## Step 8 — Verify

1. Resolve the base commit: the plan's first `**Base commit**` (grep); failing
   that, a `**Base commit**` in a legacy `.status.md` next to the plan; failing
   that — ticket runs only — the parent of
   `git log --grep="[PREFIX]-XXXX" --format=%H | tail -1` (this finds
   something only when the commit convention puts the ticket ID in messages).
   Run `"${CLAUDE_PLUGIN_ROOT}/scripts/baseline.sh" <base> <plan-path>`. With
   no base at all, or on `source: none`, stop as `blocked`: the gate cannot
   run against a real diff — never guess a baseline.
2. Dispatch `tce:verifier` with `mode: verify`, the `baseline:` and its
   `source` — and `research: none` when `stage.sh` names no research
   document (a plan built directly).
3. On `needs decision`: read the last phase's `Final fix rounds` (grep). Below
   3/3 → dispatch `tce:implementer` with `mode: fix` and the verifier's lines
   (`research: none` and no `research-baseline:` for a plan built directly),
   then verify again. At 3/3 → stop with `needs decision` and the evidence.

## Step 9 — Dossier

Dispatch `tce:verifier` with `mode: dossier` and the concerns the returns of
this session carried — `concerns: none` when there were none, as in a run
resumed after a session break — and `research: none` for a plan built
directly. The verifier collects the concerns from the documents and adds
yours where they are not among them, so the dossier lists the earlier ones
either way. Its artifact check covers the dossier.

## Step 10 — Delivery

Read the `## Delivery` section of `profile.md`.

- **Absent or Direct:** the dossier's presentation is printed in Step 11. Merge reference:
  `direct: <branch> @ <short sha>`.
- **Pull request:** the base branch and remote come from the Branch convention.
  Run `git push -u <remote> <branch>`. Then run `gh pr view <branch> --json url`:
  if a pull request exists (a session died after opening it), use its URL;
  otherwise run
  `gh pr create --base <base> --head <branch> --title "[PREFIX]-XXXX: <ticket title>" --body-file <dossier-path>`
  — ticketless: `--title "<intent title>"`, the intent's `# Intent: `
  heading with that prefix stripped.
  `gh pr view` exiting non-zero because no pull request exists is the normal
  case, not a failure. If any other command fails, stop as `blocked` with its
  last output line. The merge
  reference is the pull request's URL. tce never merges.

**When your lane says *no delivery*:** run no command of this step. Direct → merge reference `direct: <branch> @ <short sha>`; Pull request →
merge reference `undelivered: <branch> @ <short sha>` (run
`/tce:work <argument>` to deliver).

**Reached from position row 1** (the Closeout's Merge reference says
`undelivered:`): deliver as above, then rewrite that Closeout line with the
new merge reference, commit the plan with the `/tce:commit` command (under
Pull request delivery, `git push` again), and re-derive the position.

## Step 11 — Closeout and summary

1. Append to the plan:

   ```markdown
   ## Implementation Closeout

   - **Plan-compliance gate**: [the verifier's verify summary, one line]
   - **Manual verification**: [verified by agent | pending: <items for you to check>]
   - **Merge reference**: [from Step 10]
   - **Ticket**: [PREFIX]-XXXX → Done   (or: → Done once the items above are checked; ticketless: none (ticketless intent))
   ```

2. If nothing is left for the human to check, make the done transition per
   `tickets.md`'s "Status / completion" (for tmt: `**Status:** Done`); if the
   policy says tce does not transition, say which transition is due.
   Ticketless: skip — there is no ticket.
3. Commit the plan and the ticket (ticketless: the plan) with the
   `/tce:commit` command; under Pull request delivery, `git push` again.
4. Print the summary: dispatch `tce:presenter` with `kind: dossier`, the
   dossier as `artifact:` and the research document as `research:`
   (`research: none` for a plan built directly), and print
   its return before the block exactly as returned — a practices list closes
   it when the research has candidates that are not yet recorded ("Standing
   rules" below); under Pull request, add the pull request's URL. Add the
   config-drift line if Step 5 kept one. If items are pending, continue with
   Step 12.

## Step 12 — Items for you to check

Reached from Step 11, or from the position table when the Closeout says
`pending:`. Restate every pending item in full — what to run or do and what
pass looks like (from the plan's `## Verification`) — then ask, as the last
lines of your message, and end the turn:

"Have you checked the items above? Reply **all pass** — I tick them in the
plan, mark the ticket done and commit — **not yet** — nothing changes; re-run
`<command> <argument>` when you have checked them — or describe what failed."

- **All pass:** tick each pending Manual item in the plan, appending
  ` — confirmed by user YYYY-MM-DD`; set the Closeout's Manual verification
  line to `confirmed by user YYYY-MM-DD` and its Ticket line to `→ Done`
  (ticketless: leave it); make the done transition per `tickets.md`
  (ticketless: skip); commit with `/tce:commit` (and `git push` under Pull
  request delivery).
- **Not yet:** stop.
- **Any other reply** reports a failure: keep the Closeout's Manual
  verification line `pending:`, append ` — last check failed: <the human's
  text, one line>`, commit, and stop with a `needs decision` that names it.
  Fixing it is the human's call — a new ticket, or a fix — and a re-run asks
  this question again.

## Standing rules

A standing rule is a project practice the human has accepted once, so no
later run proposes or asks it again. You write them; the agents never do.
They are recorded at the run's closing, never before the plan: a list of
practices is no reason to stop a run that could go on to the build.

- **From the practices list.** When the dossier summary of Step 11 closed
  with a practices block, the human may reply with the numbers they accept —
  together with Step 12's answer, or in a later message of this session —
  or with **none**. Each candidate whose number the human accepted becomes
  one line at the end of the project's `CLAUDE.md`, under a
  `## Standing rules` heading (append the heading at the end of the file when
  it is absent): `- <the proposed rule, as the block states it>`. Each
  candidate the reply does not accept becomes one line under
  `## Declined standing rules` in `profile.md` (insert the section after
  `## Presentation`, or at the end of the file, when it is absent; drop the
  template's placeholder line `None yet.` if present): `- <the rule>`. The
  researcher omits both lists from later candidates. Touch nothing else in
  either file. Commit both with `/tce:commit` as one docs-only commit.
  Without a reply to the list nothing is written — an unanswered list is
  neither accepted nor declined, and a later run's research lists the
  candidates again.
- **From an "always".** When any reply in this loop says the human always
  wants something ("always <X>", "from now on <X>"), add one line to your
  next question message — the plan stop or Step 12's check: "Record "<X>" as
  a standing rule for this project? Reply **yes** or **no** with your other
  answers." With no question left in the run, it is the last line of
  Step 11's summary. **yes** → the `CLAUDE.md` write above; **no** → the
  declined line; no answer → nothing is written. Offer each "always" once.

## Lanes

Each command that runs this loop names its **lane** in its own body. Read it
as:

- **Start rows** — the rows of `work-dispatch.md`'s position table the command
  acts on. Any other row → the *otherwise* line.
- **Steps** — which of Steps 5–12 it runs, and any variant (e.g. Step 10 *no
  delivery*); after its last step it prints what the lane says and stops.
- **Otherwise** — what it prints when the matched row is not a start row,
  by default "<ID> is at <step>; next: `<next command> <argument>`", and then
  it stops.
- **Not small** — only in a lane that starts at row 10 and has no Step 5:
  what it prints, before it stops, when the direct build returns "not small"
  (Step 7).

Steps 0–4 run in every lane.
