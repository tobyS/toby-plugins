# TP-0049c: tce — one implementer, tests once in full, a direct path for Small

**Status:** In Progress
**Estimated Complexity:** Large
**Created:** 2026-11-13
**Updated:** 2026-11-23

Sub-ticket of TP-0049 (the epic). Third in order, after TP-0049b. Absorbs
TP-0045i (concerns survive a session break) and TP-0045k (model pins for the
step agents), which are closed with this ticket. Its last phase is the
epic's one release.

## Problem Statement

The back half of a ticket repeats work:

- The loop dispatches a new implementer per phase, 4 to 7 per run, and each
  re-reads every document. In the one run measured by step (GH-37), the
  implementers were 36% of the tokens.
- A plan with N phases runs the full checks 2N+1 times: the implementer, then
  `/tce:commit`'s checklist, per phase, and the verifier at the end. A second
  commit per phase only records a hash that nothing reads.
- The implementer is told not to re-read code the research covered.
- A small change takes the same path as a large one. The quickfix lane runs
  researcher, planner, challenger, presenter, implementer and verifier, and
  asked four questions about a one-sentence fix.
- All step agents run on the session's model and effort (TP-0045k).
- Concerns live only in the orchestrator's conversation and are lost across
  a session break (TP-0045i).

## Desired Outcome

One implementer carries a plan through its phases and hands over only when
its context has grown heavy. The full checks run once, in the verifier. A
Small intent is built by one agent straight from the intent, with a short
plan of its own, and passes the same verifier and gate. The step agents
carry deliberate model and effort settings. tce is released once, with
everything the epic changed.

## Out of Scope

- The intent, the planner, the plan template and the brief (TP-0049b).
- A profile section for test policy.
- Parallel tickets, and a workflow script for the build stretch.
- Delivery after the merge (TP-0035, TP-0045j) and the test-meaningfulness
  gate (TP-0046).

## References

- `thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md`
  — decisions 6 to 11
- `thoughts/shared/tickets/TP-0045i-concerns-survive-session-break.md`
- `thoughts/shared/tickets/TP-0045k-step-agent-model-pins.md`
