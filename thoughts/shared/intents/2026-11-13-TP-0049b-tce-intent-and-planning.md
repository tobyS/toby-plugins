---
date: 2026-11-13
ticket: TP-0049b
ticket_ref: thoughts/shared/tickets/TP-0049b-tce-intent-and-planning.md
source: thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md
size: Large
status: agreed
last_updated: 2026-11-13
---

# Intent: an interview-style intent, a planner that decides, one stop at the plan

## Ticket

TP-0049b (`thoughts/shared/tickets/TP-0049b-tce-intent-and-planning.md`),
second sub-ticket of the TP-0049 epic. It absorbs TP-0045h and that ticket's
intent (`thoughts/shared/intents/2026-11-02-TP-0045h-design-exploration-in-intent.md`),
whose decisions hold here. The ticket is the human's; this file is the
agreement on what it means here. Written directly from the discussion of
2026-11-13, without a `/tce:intent` dialogue.

## Scope

**In:**
- **The intent dialogue.** `/tce:intent` interviews the human to understand
  what the input means. It asks about scope and outcome, and about a
  criterion only when it doubts the criterion captures the human's
  intention.
- **Criteria the agent can verify.** Each acceptance criterion names how it
  will be checked. A criterion only a human can check is reworded into
  something observable where possible; otherwise the intent summary shows it
  as an exception.
- **Size decided by the agent.** The intent records the size with its reason
  and shows it; it is not a question. To judge scope and size the intent may
  read code around the anchors and dispatch one locator.
- **Design exploration decided in the intent** (TP-0045h), with the two
  `/tce:design_explore` defects from that ticket.
- **A planner that decides.** It makes routine judgment calls and asks only
  where readings lead to materially different work or the choice is costly
  to reverse.
- **One stop at the plan.** The planner writes the draft plan with its open
  questions marked; the brief carries the questions; with questions the run
  stops once, and after the answers the build starts without a second
  presentation. Without questions the brief is printed and the run goes on.
- **The plan-stop switch.** A sub-field of the profile's `## Presentation`
  section: Full always stops for approval, Compact stops only for questions.
- **The plan's body.** Per phase: what changes (classes, functions and other
  artifacts, by symbol and file), what is refactored on the way, and the
  precedent to follow. No mandatory code blocks or line numbers, and no
  sections that restate the research. One phase by default.
- **Observed verification.** The plan's second kind of criterion is one the
  verifier observes by running something; the planner adds no human check
  the intent does not have.
- **The brief.** It shows the phases (one line each), the questions, the
  decisions made for the human, the exceptions, and up to three likely
  push-backs or none.
- **Reading code.** The planner is no longer told not to re-read code the
  research covered.
- **Plain prompts.** Every file this ticket touches, and the researcher with
  its sub-agents, is written without prohibition lists: reasons and scope
  instead, and a filled-in example where a format is fragile.

**Out:**
- The implementer, the verifier, `/tce:commit`, the loop's build steps and
  the direct path for Small (TP-0049c). This ticket only records the size.
- Merging research and planning into one context.
- A model pin for `/tce:intent`; the session model is the user's choice.
- A second presentation after the human's answers.
- A version bump, a tag or a release.
- tmt, tle and tsf, and the AskUserQuestion guidelines block they share with
  `/tce:init`, `/tce:refresh` and `/tce:ticket`.

## Observable outcome

A ticket whose plan raises no question goes from `/tce:work` to the first
implementer dispatch without a stop under the Compact preset, and with one
approval stop under Full or without a `## Presentation` section. A ticket
whose plan raises questions stops once, with the questions in the brief. An
intent written by `/tce:intent` carries its size without having asked for
it, and every criterion says how it will be checked.

## Anchors

- `plugins/tce/commands/intent.md` — "Sufficiency test" (the ban on research
  agents), "Size assessment & track selection" (the size as a question),
  "Compressed discussion", "Full discussion" with "Phase 4: Define
  acceptance criteria" and its gate.
- `plugins/tce/references/intent-document-template.md` — `## Acceptance
  criteria`, bare checkboxes today.
- `plugins/tce/agents/planner.md` — line 24 ("DO NOT pick an answer to an
  open question yourself"), line 70 (the re-read ban), `mode: questions`,
  the design exploration check, line 155 ("specific file paths, line numbers
  and code changes"), line 286 ("When in doubt whether something is decided,
  it is a question").
- `plugins/tce/references/plan-document-template.md` — "Changes Required"
  with its code block, the sections around the phases, and "Manual
  Verification (requires human testing)" at line 149.
- `plugins/tce/references/work-loop.md` — Step 6, which stops for the
  questions (point 2) and again for approval (point 5), and Step 3 point 4.
- `plugins/tce/references/work-dispatch.md` — position rows 8 and 9, the
  planner's and presenter's payloads.
- `plugins/tce/references/work-brief.md` — the question layout, the
  presentation's blocks, the sample of three, Full's values.
- `plugins/tce/agents/presenter.md` and `plugins/tce/agents/plan-challenger.md`
  (its `mode: brief`).
- `plugins/tce/templates/tce/profile.md` — `## Presentation` and its
  presets; `plugins/tce/commands/init.md`, `refresh.md` and
  `plugins/tce/README.md` carry the section's lifecycle.
- `plugins/tce/commands/plan.md`, `quickfix.md` and `implement.md` — lanes
  that name Step 6 or the approval.
- `plugins/tce/commands/design_explore.md` — the mockup folder name and the
  uncommitted `DECISION.md`.
- `plugins/tce/agents/researcher.md` and the five research sub-agents.

## Acceptance criteria

- [ ] `intent.md` describes one interview: questions about what the input
      means, a criterion asked about only on doubt, no phase that gates on
      the human confirming criteria. — check: read the file.
- [ ] The intent template's criteria carry how each is checked, and
      `intent.md` says how a human-only criterion is handled. — check: read
      both files.
- [ ] `/tce:intent` records the size without asking for it, and states the
      signals it decides by. — check: read the file; a scratch-project run of
      `/tce:intent` shows no size question.
- [ ] `intent.md` allows reading code around the anchors and one locator
      dispatch for scope and size, and names what stays with research. —
      check: read the file.
- [ ] The design-exploration outcome is recorded in the intent and followed
      by the planner; `/tce:design_explore` names its folder with the ticket
      ID and commits `DECISION.md`. — check: read the files.
- [ ] `planner.md` no longer tells the planner to ask whenever in doubt; it
      states when a question is warranted. — check: read the file.
- [ ] In a scratch-project run under Compact, a plan without questions
      reaches the first implementer dispatch with no turn ending at the
      plan. — check: the run's transcript.
- [ ] In a scratch-project run, a plan with a question stops once, the
      question appears in the brief, and after the answer no second brief is
      printed. — check: the run's transcript.
- [ ] Without a `## Presentation` section, and under Full, the run stops
      once for approval. — check: a scratch-project run without the section.
- [ ] The plan template and `planner.md` require neither code blocks nor
      line numbers; each phase names what changes, what is refactored on the
      way and the precedent. — check: read both files.
- [ ] `stage.sh` reports the same record for a plan written to the new
      template as for one written to the old, and `scripts/stage.sh` and
      `commands/list.md` are unchanged. — check: run `stage.sh` on both
      fixtures; `git diff --stat`.
- [ ] The plan template's second kind of criterion is verification the
      verifier observes. — check: read the file.
- [ ] The Compact preset's plan line shows the phases, the questions, the
      decisions made for the human, the exceptions and the sample; the
      sample is "up to three, or none". — check: read the profile template
      and `work-brief.md`.
- [ ] The plan-stop sub-field is in the profile template, `init.md`'s fill
      and Idempotency list, `refresh.md` and the README. — check: grep the
      five files.
- [ ] The files this ticket touches, the researcher and its sub-agents carry
      no `## CRITICAL`, `## What NOT to Do` or `## REMEMBER` section. —
      check: grep.
- [ ] Every `CLAUDE.md` rule whose span this ticket changes is updated in
      the same commit as the change. — check: read the rules against the
      diff.
- [ ] The eval suite of TP-0049a has been re-run and its results recorded
      beside the baseline; a case that scores lower is explained. — check:
      the results document.
- [ ] `claude plugin validate ./plugins/tce` and `claude plugin validate .`
      pass, and no version changed. — check: both commands; `git diff` on
      the two manifests.

## Decisions

- **The planner decides and asks only what matters** — over asking every
  open question: the recommended option was taken in 23 of 31 questions, and
  the decided-for-you lines let the human catch the rest.
- **The questions travel in the brief, one stop** — over a question round
  and then an approval: two summons, and 6 of 6 approvals were a plain yes.
- **The draft plan is a written file before the brief** — over the planner
  returning a temporary plan as text: a fresh context presents an artifact,
  never the context that wrote it.
- **No second presentation after the answers** — over showing a delta and
  asking again: what changed appears in the dossier.
- **The plan stop is a sub-field of `## Presentation`** — over a new profile
  section or init dialog: Full keeps today's stop, so un-upgraded projects
  change nothing.
- **Research and planning stay in separate contexts** — over merging them as
  Anthropic's guidance suggests: research in the planner's context distracts
  from the findings.
- **The plan names what changes, the refactoring and the precedent** — over
  a deliverables-only plan: the implementer should not rediscover them; and
  over today's code and line numbers: they go stale after the first phase.
- **Criteria are the agent's, asked about only on doubt** — over working
  them out with the human in a gated phase: the intent is for the agent, and
  the dialogue is for understanding.
- **The size is decided, shown and not asked** — over a size question in the
  first round.
- **The intent may read code and use one locator** — over no code access,
  which leaves the size a guess, and over a research step, which pulls the
  dialogue into how to build it.
- **The brief keeps the decisions made for the human** — over showing only
  phases and exceptions: the 7 answers that overrode a recommendation would
  have been hidden.
- **Up to three push-backs or none** — over always three: a fixed number
  produces doubts where there are none.
- **Plain style per touched file** — over a separate sweep ticket.

## Open questions

None.

## Questions for research

- [ ] How do the planner's modes (`questions`, `write`, `revise`,
      `challenge-fix`) collapse when the draft is written first, and which
      payload carries the human's answers?
- [ ] How does a stop with open questions look on disk, so a run resumed in
      a new session asks again instead of building? Position rows 8 and 9
      and `stage.sh`'s record must keep working unchanged.
- [ ] Where does the `Practices` item go once there is no question round
      before the plan?
- [ ] How do the lanes of `/tce:plan`, `/tce:implement` (row 8, "treated as
      approved") and `/tce:quickfix` ("6 without the approval question")
      read after the change?
- [ ] Can Full stay byte-identical for un-upgraded projects when the
      questions move into the brief, or does Full change too?
- [ ] What does the challenger's `mode: brief` check about questions carried
      in a brief?
- [ ] Which signals decide the size, and how does the Large / Extra Large
      conversation about splitting a ticket survive without the full track?
- [ ] Has this repository's `CLAUDE.md` been split into per-plugin files?
      The split is a chore planned before this ticket. If it has not
      happened, report that before anything else; if it has, find tce's
      rules where they now live.
- [ ] Which `CLAUDE.md` rules and same-commit spans does this ticket touch
      (loop, brief and question layout, the three agreed profile sections,
      the intent span, the sufficiency test's two copies, the re-read rule)?
- [ ] Does the three-part prompt envelope of `plan-compliance-checker.md`,
      which `CLAUDE.md` calls a hard constraint, stay as it is? It is not
      touched here unless research finds a reason.
- [ ] Which decisions of the TP-0045h intent need adjusting now that the
      planner has no question round of its own?

## Notes

Size Large: the intent command and its template, the planner, the plan
template, Step 6 of the loop, the brief contract, two agents' checks and the
profile section's five lifecycle files. The run data behind the decisions is
in the discussion record. No release: the epic releases once, in TP-0049c,
so this ticket adds its Idempotency entry without stamping a version.
