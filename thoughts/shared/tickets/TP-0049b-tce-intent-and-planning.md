# TP-0049b: tce — an interview-style intent, a planner that decides, one stop at the plan

**Status:** In Progress
**Estimated Complexity:** Large
**Created:** 2026-11-13
**Updated:** 2026-11-18

Sub-ticket of TP-0049 (the epic). Second in order, after TP-0049a. Absorbs
TP-0045h (design exploration decided in the intent), which is closed with
this ticket. No version bump and no tag: the epic releases once, in TP-0049c.

**Before starting:** check whether this repository's `CLAUDE.md` has been
split into per-plugin files. The split is a chore planned between TP-0049a
and this ticket. If it has not happened, say so before research starts.

## Problem Statement

The front half of a ticket asks more and writes more than it needs to:

- The intent's full track works the acceptance criteria out with the human
  and gates on them, and its size is a question. The human wants the dialogue
  to be about what the input means; the criteria are for the agent.
- The planner is told to ask whenever in doubt. Of 31 questions, the
  recommended option was taken 23 times.
- The run stops twice at the plan: for the questions, then for approval. 6 of
  6 approvals were a plain yes.
- The plan template demands code blocks and line numbers; plans run to 437
  to 938 lines, go stale after the first phase, and plan 4 to 6 phases for
  changes of about a hundred lines.
- The plan template calls its second kind of criterion "requires human
  testing"; 2 to 5 checks came back to the human in 4 of 6 runs.
- The brief always carries three likely push-backs, whether there are any or
  not.

## Desired Outcome

The intent is an interview that ends in criteria the agent can verify
itself, with the size decided by the agent. The planner decides routine
points and asks only what matters; its questions travel in the brief, so the
run stops at most once at the plan. The plan names what changes, what is
refactored on the way and which precedent to follow, without mandatory code.

## Out of Scope

- The implementer, the verifier, `/tce:commit` and the direct path for Small
  (TP-0049c). This ticket records the size; TP-0049c acts on it.
- Merging research and planning into one context.
- A release.

## References

- `thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md`
  — decisions 3 to 6 and 11
- `thoughts/shared/tickets/TP-0045h-design-exploration-in-intent.md` and its
  intent, `thoughts/shared/intents/2026-11-02-TP-0045h-design-exploration-in-intent.md`
