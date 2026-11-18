# Dossier: TP-0049b — tce — an interview-style intent, a planner that decides, one stop at the plan

## Summary

`/tce:intent` is now one interview that ends in criteria with a check each and a size the agent decides, the planner decides routine points and writes a draft whose remaining questions travel in the brief, and a run stops at the plan at most once — not at all under Compact when the plan has nothing to ask.

Criteria met 77/80 · fix rounds 0 · tests added 0 · decisions made for you 26 · for you to check 2

**Start here:** in both Compact scratch runs without questions the orchestrator dispatched the implementer without having printed the presenter's brief, although Step 6 point 4 says to print it before point 5 lets the run go on ([`plugins/tce/references/work-loop.md:241-262`](https://github.com/tobyS/toby-plugins/blob/45eca7b047043ae1e01322664a004efbcfd8a118/plugins/tce/references/work-loop.md#L241-L262)). The runs were ended at that dispatch, so a later print is not ruled out, and no criterion covers it. This repository's own profile now says `Plan stop: questions only` ([`.claude/tce/profile.md:147`](https://github.com/tobyS/toby-plugins/blob/45eca7b047043ae1e01322664a004efbcfd8a118/.claude/tce/profile.md#L147)), so the next `/tce:work` run here is the first real use of that path.

All links are at `45eca7b047043ae1e01322664a004efbcfd8a118`.

## What was built

Four commits (`9a8a6fd`, `f7e74f4`, `7994c4c`, `d1e1cf8`) changed 30 files outside `thoughts/` (+1468, −1080): 26 under `plugins/tce/`, three rules files under `.claude/rules/tce/` and this repository's profile; no script, manifest, `list.md`, implementer, verifier or compliance checker changed, and no version. Phase 1 rewrote `intent.md` as one interview (a check per criterion, a decided size, code reading with one locator, the design-exploration decision as a `design:` frontmatter line) and made `/tce:design_explore` take a ticket ID, name its folder with it and commit it. Phase 2 gave the planner the modes `write`, `answer`, `revise` and `challenge-fix`, put its open questions into a `## Questions for you` section of the committed draft that the loop greps for, removed mandatory code and six sections from the plan template, and moved the practice candidates to the end of the run. Phase 3 added the `Plan stop` sub-field with its lifecycle (template, init, refresh, README) and the "up to three, or none" sample; Phase 4 rewrote the researcher and its six sub-agents without prohibition lists and set TP-0045h to Done. The stop behaviour was observed in headless `claude -p` scratch runs that start from a seeded plan, so the planner's `mode: write` under the new text and the interactive intent dialogue have not run yet; the scored eval re-run is yours. Each phase touched a few files beyond the plan's list to keep its commit consistent (listed under Concerns).

## Where to look

- [`plugins/tce/references/work-loop.md:250-305`](https://github.com/tobyS/toby-plugins/blob/45eca7b047043ae1e01322664a004efbcfd8a118/plugins/tce/references/work-loop.md#L250-L305) — the plan stop and what each kind of reply does. Whether a plan still has open questions is a plain `grep` for the `## Questions for you` heading, which does not skip fenced code: a plan that quotes that heading at the start of a line reads as a draft with open questions.
- [`plugins/tce/references/work-loop.md:271-275`](https://github.com/tobyS/toby-plugins/blob/45eca7b047043ae1e01322664a004efbcfd8a118/plugins/tce/references/work-loop.md#L271-L275) — a bare **approve** counts as a stop while the design question's recommended option is "stop and explore". That follows from "approve takes every recommended option", but the plan did not spell it out.
- [`plugins/tce/agents/planner.md:92-108`](https://github.com/tobyS/toby-plugins/blob/45eca7b047043ae1e01322664a004efbcfd8a118/plugins/tce/agents/planner.md#L92-L108) — the three conditions under which the planner asks. This wording decides how often a run stops, and no run has exercised it: the scratch runs started from a plan that was already written.
- [`plugins/tce/commands/implement.md:43-49`](https://github.com/tobyS/toby-plugins/blob/45eca7b047043ae1e01322664a004efbcfd8a118/plugins/tce/commands/implement.md#L43-L49) — `/tce:implement` no longer treats every written, unstarted plan as approved: with open questions it shows the brief and asks first. A changed behaviour of an existing command, read here and not run.
- [`plugins/tce/commands/intent.md:369-395`](https://github.com/tobyS/toby-plugins/blob/45eca7b047043ae1e01322664a004efbcfd8a118/plugins/tce/commands/intent.md#L369-L395) — the size signals, the definition of Small and the one split question for Extra Large. Nothing reads `size:` yet; TP-0049c will route Small work by it, so this definition is the one to disagree with now.
- [`plugins/tce/commands/intent.md:260-274`](https://github.com/tobyS/toby-plugins/blob/45eca7b047043ae1e01322664a004efbcfd8a118/plugins/tce/commands/intent.md#L260-L274) — the `pending` design record: every step command stops on it, and only `/tce:intent` replaces it, only with a committed `DECISION.md`. A forgotten re-run of `/tce:intent` leaves a ticket stopped.
- [`plugins/tce/commands/init.md:820-825`](https://github.com/tobyS/toby-plugins/blob/45eca7b047043ae1e01322664a004efbcfd8a118/plugins/tce/commands/init.md#L820-L825) — the upgrade entry for the missing `Plan stop` line names no version, and init walks its upgrade list only for an older profile. Until TP-0049c's release, every Compact profile filled at 1.8.0 keeps stopping for approval unless edited by hand.
- [`plugins/tce/references/work-loop.md:429-444`](https://github.com/tobyS/toby-plugins/blob/45eca7b047043ae1e01322664a004efbcfd8a118/plugins/tce/references/work-loop.md#L429-L444) — the practices list at the run's closing. A reply of **none** declines every candidate, which the plan did not specify; no reply writes nothing.

## Decided for you

- **The planner's modes become `write`, `answer`, `revise` and `challenge-fix`** — over reusing `revise` for answers: `revise` returns change lines for a delta, and answers get no delta
- **A draft's open questions are a `Questions for you` section in the plan, removed once answered, and the orchestrator greps for its heading** — over reading the state from the presenter's return: `/tce:implement` dispatches no presenter, and a grep keeps `stage.sh` unchanged
- **A bare "approve" on a plan with open questions takes every recommended option** — over asking again: the recommendation is the planner's stated default
- **The brief's takeaway line starts with `PLAN:` and counts the questions** — over keeping `APPROVE?`: the same brief is printed when the run does not stop
- **The questions block is always shown when the plan has questions, whatever the profile's `Plan shows` line lists, and is never cut** — over making it an optional item: profiles written at 1.8.0 do not list it, and the run stops for it
- **The second criteria heading stays `Manual Verification`; only its meaning changes** — over renaming it: the verifier and the implementer, both TP-0049c's, read that string
- **The practices list is a closing block of the presenter's dossier summary, read from the research document** — over the planner returning the candidates: the list survives a new session and needs no planner
- **A candidate already recorded as accepted or declined is not listed, and a run that gets no reply writes nothing** — over declining by silence: an unanswered question is not consent
- **The design record is a `design:` frontmatter line of the intent** — over a section: the orchestrator already greps one frontmatter line and never reads the body
- **The size is shown as a fixed line of the intent summary, with its reason** — over a new `Intent shows` item: existing profiles show it without an edit
- **The size is judged by files and areas touched, contracts or same-commit spans reached, new mechanism versus existing pattern, unknowns and a design question; Small means at most two phases and no design question** — over leaving it to feel: these are the reasons past intents gave, and the Small test is `/tce:quickfix`'s
- **A profile section without the plan-stop line stops for approval** — over deriving the value from the preset's name: a missing sub-field already means Full's value
- **A Custom preset gets Compact's plan-stop value unless the human says otherwise, with no fifth Guided question** — over extending the interview: the Questions line is handled the same way
- **Full and Compact both get the questions in their plan line and the "up to three, or none" sample; Compact also gets the phases** — over changing Compact only: there is one sample definition and one place for questions
- **The Idempotency entry keys on the missing sub-field and names no version** — over stamping one: TP-0049c's release assigns it
- **This repository's `## Presentation` is brought to the whole new Compact bullet, plan line and sample included** — over adding the one line only: the profile then matches the preset it names
- **`ticket.sh` stays unchanged and does not list `DECISION.md`; the intent's record carries the path** — over renaming the file or changing the script: this ticket's criterion asks for the folder name and the commit only
- **The dossier template is not extended; the plan's Decisions section is the record of what the answers changed** — over a new dossier line: the dossier is the verifier's, which is TP-0049c's
- **`/tce:design_explore` takes a ticket ID or an intent path as the start of its argument** — over inferring the ID from the session: the folder name needs it
- **All six research sub-agents are covered by the plain-style rewrite** — over the five the intent's anchor list counts: its scope says "its sub-agents"
- **`/tce:quickfix` never stops for approval, whatever the profile's plan-stop line says** — over following the profile: that is the lane's existing rule
- **`/tce:intent --autonomous` keeps Grep and Glob only and keeps writing Small** — over giving it the locator: the quickfix lane stays cheap and its size is fixed by definition
- **The plan template drops Current State Analysis, Desired End State, What We're NOT Doing, Testing Strategy, Performance Considerations and Migration Notes; out-of-scope surprises become decision lines** — over keeping them optional: no consumer names them and they restate the intent or the research
- **The three stop criteria are verified by headless scratch runs that start with a seeded plan; a full run from research on and the interactive `/tce:intent` dialogue are deferred to real-project use** — over full scratch runs: a whole run outlives a shell call, and the repository's testing rule defers interactive runs
- **TP-0045h's ticket is set to Done in the last phase** — over leaving it to the closeout: the closeout transitions only the ticket it runs for
- **The practices reply is recorded at the run's closing, the only part of Steps 11 and 12 this ticket touches** — over leaving the closing steps alone: the human chose the end of the run

## For you to check

- [ ] 17, 79. Run the scored eval re-run — run `cd /Users/toby/code/work/toby-plugins && evals/run.sh run after-TP-0049b`; pass looks like a table between the `run:after-TP-0049b` markers in `thoughts/shared/evals/2026-11-13-TP-0049-tce-eval-results.md`, beside the baseline, with a line of explanation for any case that scores below the baseline. It needs you because the sandbox refuses eval runs that grant Bash and the run outlives a ten-minute shell call; the score gates nothing.
- [ ] 80. Deferred to real-project use — in a project whose profile says `Plan stop: questions only`, run `/tce:work <ticket>` from research on, and `/tce:intent <ticket>` interactively; pass looks like a run that reaches the first implementer without a stop when the plan has no questions, with the brief visible before the build starts, and an interview that asks about scope and outcome, never about the size, and ends in a summary with a `Size:` line. It needs you because it is an interactive run answered across turns, which this repository's testing rule leaves to real projects.

## Concerns

- Research document: it is 1,614 lines, long for a ticket that aims at fewer document lines; the eleven research questions are answered in its section 13.
- Profile, `## Preferred research sources`: two of the three now serve other pages (`slash-commands` serves Skills, `plugins-reference` serves the manifest reference); recorded under the research's External references, not as config drift.
- Research, external quotes: the quotes from the harness-design article are fragments, and the first part of the sub-agents page came through the fetch tool's summarizer; check them against the pages before citing.
- Research, practice candidates: the decision lines come from a heading search over all 78 intent and plan files, not a full read of each; five older plans with differently named decision sections were not mined.
- Research, practice candidates 1 and 2: carried over from the TP-0049a research with their ticket counts, where they were neither accepted nor declined.
- Brief check (plan brief): its budget finding cannot be cleared by cutting, since all 38 lines are never-cut. `work-brief.md` puts the over-budget statement in the presenter's summary, which the challenger's brief payload did not carry.
- Phase 1, `work-loop.md` Step 6: beyond the plan's list, the design-stop message now says "ticketless: the intent's path", because `/tce:design_explore` takes an intent path since this phase; one phrase, logged under the phase's Issues.
- tmt's status reminder (tmt's `PostToolUse` hook, a script Claude Code runs after each shell command, here after `git add` and `git commit`): four steps reported that it reminded that the epic TP-0049 is still Open. Its status was left untouched each time, since only TP-0049b is this run's ticket.
- Phase 2, design question: an intent without a design record that stops for design exploration keeps the design question in the draft; a re-run shows it once more in the brief before `mode: answer` follows the `DECISION.md` that exists by then.
- Phase 2, beyond the plan: a practices reply of **none** declines all candidates, and the brief leads each question with its `Header:` label; the plan specified neither.
- Phase 2, agent descriptions: the planner's and the challenger's frontmatter descriptions now name `/tce:implement`, which the plan did not list.
- Phase 2, fixtures: the `stage.sh` fixtures remain in `/tmp/tp0049b-stage`, the path the plan's criterion names.
- Phase 3, files beyond the plan's list: three were edited so the commit stays consistent — `plan.md`'s lane and intro, `work.md`'s intro, and the one-stop paragraph in `.claude/rules/tce/step-loop.md`.
- Phase 3, Full's order: Full's plan line puts questions after understanding and approach, so the Full skeleton in `work-brief.md` and the presenter's placement rule follow the list's order; under Compact the questions still come right after the path.
- This repository's profile: it now says `Plan stop: questions only`, so a run here no longer stops at a plan without questions.
- Phase 4, process sections: three sentences were reworded beyond the plan's "process unchanged" (the analyzer's Step 3, the researcher's web-research and config-drift steps), so no `DO NOT` or bare prohibition is left.
- Criteria 17, 79: the scored eval re-run is yours, outside the sandbox — run `evals/run.sh run after-TP-0049b`; the score gates nothing.
- Criterion 80: the full `/tce:work` run under Compact and the interactive `/tce:intent` dialogue are deferred to real-project use.
- Compact scratch runs (criteria 7, 66): in both runs without questions, the orchestrator dispatched the implementer without printing the presenter's brief first, although `work-loop.md` Step 6 point 4 says to print it; the runs were ended at that dispatch, so a later print is not ruled out. No criterion covers it.

## Artifacts

- Intent: `thoughts/shared/intents/2026-11-13-TP-0049b-tce-intent-and-planning.md`
- Research: `thoughts/shared/research/2026-11-18-TP-0049b-tce-intent-and-planning.md`
- Plan: `thoughts/shared/plans/2026-11-18-TP-0049b-intent-and-planning.md` (its `## Verification` section holds the evidence per criterion)
