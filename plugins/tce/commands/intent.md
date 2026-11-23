---
description: Agree with the agent what a ticket (or ticketless input) means in this codebase — an interview about scope and outcome, written as an intent in thoughts/shared/intents/ with anchors, checkable criteria, decisions, a decided size and the design-exploration decision. Never modifies the ticket.
argument-hint: "[ticket ID | intent path | thoughts/ document | description]"
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/stage.sh:*), Bash(${CLAUDE_PLUGIN_ROOT}/scripts/branch.sh:*), Bash(git rev-parse:*)
---

# Agree an Intent

You are tasked with agreeing, together with the user, what a piece of work means
in this codebase, and recording that agreement as an **intent** — the
agent-facing specification of a ticket (or of ticketless input). You act as the
technical counterpart to the user (who represents the business/product
perspective), shaping the input into a well-defined agreement through an
interview: you ask what the input means until you could write the intent, and
then you write it — the criteria, the size and the rest are yours to work out.

The intent focuses on **WHAT** needs to be built and **WHY**, not **HOW**.
Technical implementation details are deferred to the tce research and planning
phases.

**The ticket is read, never modified.** The ticket belongs to the ticket system
and may be someone else's; every clarification, decision and criterion agreed
here lands in the intent file, never in the ticket body. Status transitions per
`tickets.md` are the only ticket writes anywhere in tce, and this command makes
none.

## Project context

This command ships in the **tce** workflow plugin and is stack- and
ticket-system-agnostic.

- Read `${CLAUDE_PROJECT_DIR}/.claude/tce/profile.md` for the project's stack,
  code map and commit convention, and `${CLAUDE_PROJECT_DIR}/.claude/tce/tickets.md`
  for the ticket system: the canonical ID form, how to read a ticket, and the
  parent/epic rule. If either file is missing, tell the user to run `/tce:init`
  and stop.
- `[PREFIX]-XXXX` stands for a canonical ticket ID as defined in `tickets.md` (e.g.
  `MYAPP-0042`, `GH-123`) — you never hardcode a prefix.
- **Reader.** Read the `## Reader` section of `profile.md`. If it is absent or
  says **Not described**, assume a reader fluent in the project's stack.
  Otherwise, write every question and message for the reader it describes
  (the presenter applies the same section to the summary): use terms within
  their fluency without explanation; the first time a term, tool, library,
  pattern or abbreviation outside it appears, name it and say in half a
  sentence what it does. This governs vocabulary and depth, not
  length — cover the substance, do not pad, and do not explain what the reader
  already knows.
- This is the **agreement step of the tce chain** (ticket → intent → research →
  plan → implement): the intent you write here is read right after the ticket
  by `/tce:research`, `/tce:plan`, `/tce:implement` and `/tce:review`. So
  codebase-specific and technical questions do NOT need to be answered now —
  capture WHAT and WHY; research and planning handle the "how".

### Asking in prose

Every question this command asks is a prose message — context first, then
numbered questions with lettered options, the recommended one marked
"(recommended)", closing with "Reply with the numbers and letters, or in your
own words." — and then you wait for the reply. No question goes through a
dialog tool. An interview round has the fixed shape of "Round shape" below.

---

## Input classification

**Autonomous mode first.** If `$ARGUMENTS` contains `--autonomous` (used by
`/tce:quickfix`), skip everything below and follow "Autonomous mode" at the
end of this file instead — no dialogue and no confirmation; its branch step
is in that section.

Read `tickets.md` first so you can classify the input, and normalize the
reference forms it describes (a bare number, `#123`, a URL) into the canonical
ID. Then classify `$ARGUMENTS`:

- **(a) It STARTS with a ticket reference** per `tickets.md`: normalize it and
  fetch the ticket via the read mechanism in `tickets.md`. Read it FULLY now —
  even if it already appeared earlier in this conversation (e.g. you just
  created it via `/tce:ticket` in the same session). If it has a parent per the
  "Parent / epic tickets" section, fetch the parent too, for context. Any text
  after the reference is extra input for the draft.
- **(b) It is a path into `thoughts/shared/intents/`**: that is the intent to
  update. Read it FULLY. If its `ticket:` is not `none`, fetch that ticket too,
  as in (a). If the file is not on the current checkout, it may live only on
  its branch: take the ticket from the filename when it carries a canonical
  ID, otherwise treat it as ticketless with the filename's slug, and read it
  after the branch step.
- **(c) It is any other existing `thoughts/` path** (e.g. a `/tce:discuss`
  document): a source. Read it FULLY and draft from its conclusion; record the
  path in the `source:` frontmatter field. If the user also names a ticket,
  treat it as (a) with that source.
- **(d) Anything else** is a free description: ticketless input.

A ticket reference is a string matching the canonical ID pattern from
`tickets.md`, or a normalizable reference form it lists. General descriptive
text like "Add document tagging" is a description, class (d): read as a
reference, it would send you looking for a ticket that does not exist.

If no argument was provided, respond with:

```
I'll help you agree what to build — scope, outcome, anchors into the code,
acceptance criteria and decisions — and record it as an intent.

Which ticket, or what should be built?

Tip: `/tce:intent [PREFIX]-0042`, `/tce:intent thoughts/shared/discussions/<file>.md`,
or `/tce:intent Add document tagging`
```

## Put the branch in place

Branch-per-ticket projects only — for ticket intents and ticketless ones
alike. Read the `## Branch convention` section of
`${CLAUDE_PROJECT_DIR}/.claude/tce/profile.md`. If the section is absent or
says **Current branch**, skip this step entirely: stay on the current branch
and print nothing. If it says **Branch per ticket**, resolve the branch name:

- **Ticket intent** ((a), or (b) with a ticket): substitute the canonical
  ticket ID into the recorded pattern (for a `<slug>` element, a short
  kebab-case slug of the ticket title).
- **Ticketless intent** ((b) without a ticket, (c) without a ticket, (d)): the
  **ticketless branch name** — the recorded pattern with the intent's slug
  substituted for `<ticket-id>` and a `<slug>` element dropped together with
  one adjoining separator (`-`, `_` or `/`). For (c) and (d), choose the slug
  you will use **now**, before this step; for (b) it is the filename's slug
  (without the leading `YYYY-MM-DD-` and the `.md`).

For (b) ticketless, run `"${CLAUDE_PLUGIN_ROOT}/scripts/branch.sh" switch
<branch>` instead: `switched`, `already` → continue (one line naming the
branch); `missing` with the intent file on the current checkout (an intent
written before tce 1.6.0) → run `create` below with `--trust-local` and print
one line: "Cut <branch> from the local <base>, which holds this intent
(written before tce 1.6.0)."; `missing` otherwise → report "No intent at
<path>" and stop; `dirty` → ask the user to commit or stash, then re-run;
`blocked` → report the `detail:` line and stop. Every other intent runs

```bash
"${CLAUDE_PLUGIN_ROOT}/scripts/branch.sh" create <branch> <base> <remote>
```

and act on its `result:` line — `created`, `switched`, `already`: continue
(mention the branch in one line); `fetch-failed` or `no-remote`: stop and ask
(question below), and only after the user confirms re-run the command with
`--trust-local`; `dirty`: ask the user to commit or stash, then re-run;
`invalid-name`, `missing-base`, `blocked`: report the `detail:` line and stop.
Never cut the branch from anything else. Do this **before** the existing-intent
lookup and before anything is written or committed: the intent is the ticket's
first artifact and lives on the ticket branch, which the step commands later
switch to.

Stop-and-ask question (in prose, as "Asking in prose" says; **use this copy
verbatim**, replacing the bracketed parts, and end your message with it):

```
tce could not bring the base branch [base] up to date from [remote]
([detail line]). The ticket branch must be cut from a current base, so I
won't guess.

How should I proceed with the base branch?
a) Local tip is current — you have updated [base] yourself (or know it is
   current); cut [branch] from the local [base] now.
b) Stop here — nothing is created; the session stays on the current branch
   and you can update [base] first.
Reply local or stop.
```

A reply of `local`, `a` or the option's words is **Local tip is current**;
`stop`, `b` or the option's words is **Stop here**; anything else — ask again.

## Existing intent

There is at most one intent per ticket. Look for it before drafting:

- For (a), run `"${CLAUDE_PLUGIN_ROOT}/scripts/stage.sh" [PREFIX]-XXXX` and read
  the `intent:` line (empty when none exists).
- For (b), the given path is the existing intent.
- For (c) and (d), check `thoughts/shared/intents/*-<slug>.md` for the slug you
  chose before the branch step (the lookup runs on that branch).

If an intent exists: read it FULLY and summarize it in three lines. Then ask,
in prose, and wait for the reply:

"Reply **update** (recommended) — the interview starts from the existing
intent as the draft, and the same file is rewritten in place — or **leave** —
nothing changes and I stop here."

On **update**, when the existing intent's `design:` line says `pending`, first
look for the finished exploration as "Design exploration" below describes.
When recording it was the only reason for the re-run, there is no interview.

A ticket has one intent: a re-run updates it, because the step commands find
the intent by the ticket ID and would not know which of two to follow.

## Sufficiency test (first step of the dialogue)

Before the interview, apply the three-part test to the input — the same test
"What tce needs from a ticket" in `tickets.md` describes. The intent is the
canonical place it is applied with the user:

1. **Scope is determinable** — what should change or be built, and roughly where the boundary is.
2. **Outcome is observable** — you can tell what "done" would look like, even informally.
3. **There's an anchor** — at least one concrete pointer into the system (feature, screen, command, error message, or code area) so research has somewhere to start.

Explicitly NOT required of the input: business justification, formal
acceptance criteria, technical detail, or any particular section structure
(tickets from other systems or non-technical authors may be free-form text).

Each missing part becomes a question in the **first round** of the interview —
never a separate pre-round. Confirm candidate anchors in the code (does the
command, file, screen or error message actually exist?), as "Reading code"
allows.

## Reading code

To judge where the scope ends and how large the work is, you may read the code
around the anchors — the files an anchor names and what directly calls them or
is called by them — and dispatch **one** `tce:codebase-locator` agent ("Use
the tce:codebase-locator agent") when the anchors do not tell you where the
work reaches. It is read-only and dispatches nothing, so like the presenter it
needs no foreground preflight; wait for its result before the round that
depends on it.

Use what you find for those two judgments only. How the code works, which
pattern to follow, which library fits and what the web says stay with the
research step — the analyzers, the pattern finder, web research and the
research document are `/tce:research`'s. Once the interview turns to how to
build it, the human is answering questions a researcher settles from the
code, and the intent starts to prescribe a solution nobody has checked.

## Design exploration

A step of its own after the sufficiency test — not a fourth criterion of it.
Whether a design is explored first is decided here, with the human, because
it changes what gets planned: a planner that discovers the need has already
spent its run.

**The UX test.** The work involves a non-trivial UX change — new UI patterns,
a significantly altered user flow, a layout redesign; not bug fixes, text
changes, style tweaks, a field on an existing form, or simple CRUD screens
following established patterns.

The outcome is the intent's `design:` frontmatter line, in one of three
values:

- **The test does not trigger** → `design: plan directly — not a UX change`.
  Nothing is asked.
- **It triggers and the design is already decided** — Glob
  `thoughts/shared/mockups/*-<ID>-*/DECISION.md`, where `<ID>` is the
  canonical ticket ID or, ticketless, the intent's slug; with several
  matches, take the newest by its date prefix → `design: <that path>`.
  Nothing is asked.
- **It triggers and nothing is decided** → one question in the first
  interview round, opening with what makes the change non-trivial:
  "Explore the design first? a) Explore first (recommended) — I write the
  intent now, you run `/tce:design_explore`, and the plan follows the design
  you choose. b) Plan directly — no exploration; the planner works within the
  existing UI patterns." **a** → `design: pending`. **b** →
  `design: plan directly — <the human's reason, or "the human's choice">`.

**While the record says `pending`**, the intent is written, committed and
presented as usual, and "Hand off" names `/tce:design_explore`; every step
command stops on that value before it dispatches anything.

**When the exploration is finished** — `/tce:design_explore` ended in this
session, or a later `/tce:intent <ID>` was answered with **update** — find the
decision with the Glob above. If it is there and committed
(`git status --porcelain -- <its folder>` prints nothing), replace `pending`
with its path, set `last_updated` and `last_updated_note`, commit the intent
as in "Writing the intent" step 4 and print the hand-off — no interview and no
second presentation, since nothing else in the agreement changed. If the file
is missing or uncommitted, say so in one line and leave the record `pending`:
the path is followed from other checkouts, where an uncommitted file does not
exist. You are the only writer of this line; `/tce:design_explore` never
edits the intent.

## The interview

One interview, whatever the size of the work: you ask until you could write
the intent, then you write it. The questions are about what the input
**means** — where the scope ends and what is true when the work is done —
because those are the points only the human can settle. The rest you work out
yourself while you talk: the anchors (confirmed in the code), the acceptance
criteria, the decisions with their rejected alternatives, the questions for
research and the size.

What a round asks:

- **What the sufficiency test left open** — a missing scope boundary, outcome
  or anchor — in the first round.
- **Scope.** The items you would put on the Out list first (see "Round
  shape"), then any In item whose edge you cannot place. When the need behind
  the input is unclear — who it is for, what triggered it, what happens
  without it — ask that too: it decides where the edges are.
- **Outcome.** What is true when this is done, wherever the input leaves that
  vague. "Better UX" is not an outcome; "users can tag items and filter the
  list by tag" is.
- **The design-exploration question**, when "Design exploration" raised it,
  and the split question, when "Size" raised it.
- **A business or product decision the work turns on** — user behaviour, a
  business rule, a priority. Push to resolve it: a resolved one is recorded
  under **Decisions** with the alternative it rejected, one that stays open
  under **Open questions**, where it blocks.
- **A criterion, only on doubt** — see "Criteria".

Codebase and technical questions — existing patterns, schemas, libraries,
current implementations — are filed under **Questions for research** and not
asked: the researcher answers them from the code.

Stop asking when a further answer would no longer change the scope, the
outcome, a decision or a criterion. A small change usually needs one round, a
large one more; there is no fixed number, and no stage the human has to
confirm before the next — an answer that settles a point settles it. Then
continue with "Writing the intent": there is no "ready to write?" question,
because the presenter's summary is the human's check.

### Round shape

Every interview round is one prose message in this shape — never a draft of
the intent, never a summary of it:

1. **Two lines of understanding** — what you take the work to be and why, as
   it stands after the previous round.
2. **Numbered questions**, per "Asking in prose". **Scope matching comes
   first**: for each item you would put on the Out list, ask whether it is
   out, with "I assume this is out" as the recommended answer. Then the other
   questions of the round. Each question carries its own subject and stands
   alone — the user has not seen a draft to refer to.
3. The closing line inviting a free-form reply.

Then end the message and wait. You still work out every section of the intent
while you talk — the questions are how the user corrects it, not a substitute
for it. The user checks the result once, after it is written: the presenter's
summary under "Writing the intent".

### Criteria

The acceptance criteria are yours to write. The human said what they want in
the interview; the criteria are how an agent later proves it was built, so
each one names how it will be checked:

```
- [ ] <specific, observable criterion> — check: <how the agent checks it>
```

- **A check is something an agent can do and observe**: a command, a script,
  the browser, reading the diff or a file.
- **Make each criterion specific.** "Upload works" cannot be checked; "a PDF
  up to 50 MB appears in the user's list within 5 s — check: the upload test
  with a 50 MB fixture" and "a file over 50 MB shows 'File too large' — check:
  the same test with a 51 MB fixture" can.
- **Cover what the interview surfaced**: the happy path, validation and
  errors, the edge cases the human named.
- **Ask about a criterion only when you doubt it captures what the human
  intends** — two readings of an answer would give different criteria, or a
  threshold (a limit, a duration, a wording) would be your guess rather than
  their choice. Ask that one point as a question of a round. The human never
  confirms the list as a whole; they see it in the summary and correct what
  is wrong.
- **A criterion only a human can check** — a subjective or visual judgment, a
  system no agent can reach — is first reworded into something observable:
  "the page feels fast" becomes "the list renders in under 1 s with 1,000
  rows — check: the browser's performance trace". Only when no observable
  form captures it, write it as `check: human — <what to look at>`. The
  intent summary lists every such criterion as an exception, so the human
  knows which checks come back to them.

### Size

Decide the size — Small, Medium, Large or Extra Large — yourself, from what
the interview and the code around the anchors show. It is not a question: the
human sees it with its reason in the intent summary and corrects it there if
it is wrong. Judge it by:

- the files and areas of the system the work touches;
- whether it reaches a contract others depend on — an interface, a file or
  document format, a config shape, files the project's rules require to
  change together;
- whether it adds a new mechanism or follows an existing pattern;
- the unknowns it leaves for research;
- whether it carries a design question.

**Small** means at most two phases of work and no design question. **Medium**
stays in one area and follows an existing pattern across several files.
**Large** reaches several areas or a contract. **Extra Large** is several
pieces that could each ship alone.

The size is acted on. A Small intent is built directly: the step commands
skip research and planning, and the implementer writes a short plan from
this intent alone and builds it. So call work Small only when a builder
could start from the intent and the code around its anchors. If it turns out
larger, the builder says so before it writes anything and the run falls
back to research and planning, which costs one dispatch; a Medium that was
really Small costs a research and a planning step nobody needed.

Write the size to `size:`, and its reason — one line naming the signals that
decided it — as the first line of `## Notes`.

**Extra Large raises the one question the size has.** Add one scope question
to the interview: whether to split the work, and along which cut you would
split it (recommended: split, when the pieces can ship alone). It is asked
now because a split after the intent is written means writing the intent
again. If the human splits, this intent covers the piece they name, and the
rest goes on its Out list as follow-up work.

## Writing the intent

After the last interview round:

1. **Read `${CLAUDE_PLUGIN_ROOT}/references/intent-document-template.md` now** —
   in full, even if you read it earlier in this session — and structure the
   intent exactly as it specifies, populated from the interview: the exact
   scope, the anchors, the criteria each with its check, the decisions with
   their rejected alternatives, the open questions, the `size:` with its
   reason under `## Notes`, and the `design:` line from "Design exploration".
   Every field carries its real value; a placeholder left in the file is read
   downstream as if it were agreed.
2. **Path:**
   - With a ticket: `thoughts/shared/intents/YYYY-MM-DD-[PREFIX]-XXXX-<slug>.md`
     (the canonical ID exactly — it is what links the intent to its ticket for
     the discovery scripts).
   - Ticketless: `thoughts/shared/intents/YYYY-MM-DD-<slug>.md`.
   - On an update, rewrite the existing file in place (same path).
   - Create `thoughts/shared/intents/` if it is missing.
3. **On an update:** keep `date`, set `last_updated` to today and
   `last_updated_note` to what changed.
4. **Commit:** use the `/tce:commit` command for a docs-only commit of the
   intent file, the message formatted per the project's commit convention —
   e.g. for Conventional Commits, `docs([PREFIX]-XXXX): agree intent for <brief
   description>`, with no ticket scope when ticketless. The ticket is not
   staged: this command changes nothing in it.
5. **Present.** Dispatch the `tce:presenter` agent ("Use the tce:presenter
   agent") with a prompt of exactly these lines, paths relative to the
   project root:

   ```
   ticket: [PREFIX]-XXXX            (or: none — a ticketless intent)
   ticket-file: <path, or none for a hosted ticket system; none when ticket: none>
   intent: <the intent's path>
   references: ${CLAUDE_PLUGIN_ROOT}/references
   profile: .claude/tce/profile.md
   tickets: .claude/tce/tickets.md
   artifact: <the intent's path>
   kind: intent
   ```

   Print its return before the `tce-return` block exactly as returned —
   without the block and without a summary of your own: the summary shows the
   size with its reason and lists a `check: human` criterion as an exception,
   and it comes from a context that did not write the intent. It runs in a
   fresh read-only context and dispatches nothing, so no foreground preflight
   is needed. If it returns `blocked` or no readable presentation, print the
   intent's path and one line saying the summary could not be produced, and
   continue.

**Corrections.** A reply that corrects the presented intent — the size
included — is folded in: rewrite the same file in place (as on an update),
commit it as in step 4 (e.g. `docs([PREFIX]-XXXX): update intent for <brief
description>`), and present again as in step 5. A reply that asks for more of
an overflow topic is answered from the intent, without rewriting it.

## Hand off

After the presentation, print:

- **With `design: pending`**, in place of the lines below:

  ```
  Design exploration comes first. Run: /tce:design_explore [PREFIX]-XXXX
  When it is done I record the decision here; in a new session, run
  /tce:intent [PREFIX]-XXXX and reply update.
  ```

  Ticketless: the intent's path in place of the ticket ID, in both commands.
  `/tce:design_explore` reads the intent for the agreed scope and names its
  mockup folder with the ID, which is how the decision is found afterwards.

- **With a ticket:**

  ```
  When ready, run: /tce:research [PREFIX]-XXXX   (or /tce:work [PREFIX]-XXXX)
  ```

- **Ticketless:** say the agreement is recorded at `<path>`. A ticket for it can
  be created with `/tce:ticket`; then re-run `/tce:intent <ID>` and reply
  **update** to link it — or, simpler, start from the ticket next time.

## What holds throughout

- **Ask about the need; leave the build to research and planning.** "What
  message should they see when a file is too large?" is yours to ask.
  "Validate on the frontend or the backend?" is planning's, and asking it
  here makes the human design a solution before anyone has read the code.
- **Turn a vague wish into something checkable.** "Improve the upload
  experience" — faster, clearer errors, better progress? An outcome nobody
  can check cannot be verified later.
- **Use the Out list liberally.** It keeps the scope from growing during
  planning, and it doubles as the follow-up backlog.
- **Every decision names the alternative it rejected.** Without the option it
  beat, a decision is a preference, and the planner cannot tell what was
  ruled out.
- **An anchor is confirmed in the code before it goes into the intent.**
  Research starts from the anchors, so a guessed one sends it to the wrong
  place.
- **Every section is filled, or says why it is empty** ("None." or "None —
  <why>"). A later reader cannot tell an empty section from a forgotten one.
- **Everything agreed lands in the intent; the ticket body stays as its
  author left it.** The ticket belongs to the ticket system and may be
  someone else's.
- **The human reads your questions and then the presenter's summary — no
  draft and no summary from you.** The context that wrote an intent cannot
  judge what in it is surprising, so a fresh one presents it.

## Autonomous mode

When the arguments contain `--autonomous` (by `/tce:quickfix`), write a
**ticketless** intent from a description without any dialogue. Ask nothing,
except the base-branch question of "Put the branch in place" when the base
cannot be fetched, and print no draft. Your **entire output** is exactly one
line — `intent: <path>` on success, `insufficient: …` when the description
does not suffice, `stopped: …` when the branch step ends the run — with no
text before or after it: no explanation, no summary, no heading. Nothing else
is written on failure. That line is your return value, not the end of the turn: when
`/tce:quickfix` invoked you, go straight back to its section "2. Intent"
after the line and follow the bullet the line matches, in the same turn.

1. **Input.** The rest of the arguments, taken as the description. If it is
   empty, starts with a ticket reference per `tickets.md`, or is a `thoughts/`
   path, return `insufficient: autonomous mode takes a description only` —
   ticket intents are always agreed in dialogue.
2. **Sufficiency.** Apply the three-part test from "Sufficiency test" above to
   the description. Read the code only to find and confirm anchors, with Grep
   and Glob: the locator of "Reading code" is the interview's, and this lane
   stays cheap. If a part fails, return
   `insufficient: <scope | outcome | anchor> — <what is missing, one line>`,
   naming the first part that failed.
3. **Design.** Apply the UX test from "Design exploration" above to the
   description. If it triggers, return
   `insufficient: design — non-trivial UX change, agree an intent with /tce:intent`
   and write nothing: work that needs a design exploration is not a quick fix,
   and there is nobody here to ask. Otherwise the intent's record is
   `design: plan directly — quickfix (autonomous)`.
4. **Slug.** A short kebab-case slug from the description. Glob
   `thoughts/shared/**/*<slug>*`; if anything matches, lengthen the slug with
   a distinguishing word and glob again, until nothing matches. Ticketless
   documents are found by their slug, so it must be unused everywhere under
   `thoughts/shared/`. Under **Branch per ticket**, also resolve the
   ticketless branch name (see "Put the branch in place") and lengthen the
   slug while `git rev-parse --verify --quiet refs/heads/<branch>` or
   `git rev-parse --verify --quiet refs/remotes/<remote>/<branch>` succeeds —
   `branch.sh create` would silently resume an existing branch of that name.
5. **Branch.** Run "Put the branch in place" for this ticketless intent with
   `create` (it skips itself when the section is absent or says **Current
   branch**). `created`, `already` → continue, printing nothing; `fetch-failed`
   or `no-remote` → ask the verbatim stop-and-ask question, then re-run with `--trust-local`
   on **Local tip is current**, or return
   `stopped: you chose to update <base> first` on **Stop here**; `switched` →
   return `stopped: branch <branch> already exists`; `dirty` → return
   `stopped: uncommitted changes — commit or stash them`; `invalid-name`,
   `missing-base`, `blocked` → return `stopped: <the detail: line>`.
6. **Write** `thoughts/shared/intents/YYYY-MM-DD-<slug>.md`: read
   `${CLAUDE_PLUGIN_ROOT}/references/intent-document-template.md` now — in
   full — and follow it with `ticket: none`, `ticket_ref: none`, no `source:`
   line, `size: Small`, `design: plan directly — quickfix (autonomous)` and
   `status: agreed`. `## Ticket`: "None — ticketless:
   from a `/tce:quickfix` description:", followed by the description verbatim
   as a quote. Scope (In and Out), Observable outcome, Anchors (the confirmed
   ones) and Acceptance criteria (specific, each with its check as "Criteria"
   above says) come from the description and the anchors found — add nothing
   the description does not say. Decisions: `None.` Open questions: `None.`
   Questions for research: the codebase questions the fix raises, or `None.`
   Notes: `Size Small: a quickfix, sized by its lane.`
7. **Commit** with the `/tce:commit` command: a docs-only commit of the intent
   file, no ticket scope (e.g. `docs: agree intent for <brief description>`).
8. **Return** `intent: <path>`. No hand-off message — the caller drives the
   rest.
