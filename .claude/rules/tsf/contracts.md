---
paths:
  - "plugins/tsf/**"
---

# tsf — machine contracts and agent artifacts

Part of this repository's instructions; the cross-plugin rules and the list of
rules files are in the root `CLAUDE.md` ("Where the rules live"). tsf's other
rules are in `dispatcher.md` next to this file.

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
