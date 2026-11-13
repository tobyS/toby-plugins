# TP-0049: tce — a leaner workflow, measured against a plain prompt (epic)

**Status:** Open
**Estimated Complexity:** Extra Large
**Created:** 2026-11-13
**Updated:** 2026-11-13

**Epic.** The work is carried by three sub-tickets, in this order; this ticket
holds the whole-chain outcome and is done when all three are:

1. `TP-0049a` — an eval suite for tce and its first numbers, against a plain
   prompt, before anything changes.
2. `TP-0049b` — intent and planning: an interview-style intent with criteria
   the agent can verify, a planner that decides, at most one stop at the
   plan, a plan without mandatory code. Absorbs `TP-0045h`.
3. `TP-0049c` — build: one implementer through the phases, tests out of
   `/tce:commit`, a direct path for Small, model and effort pins. Absorbs
   `TP-0045i` and `TP-0045k`, and carries the epic's release.

**No release in between.** The sub-tickets bump no version and hand over no
tag. The epic's one release is the last phase of `TP-0049c`.

## Problem Statement

A `/tce:work` run costs $17 to $46 and writes 900 to 1,900 lines of documents
whether the change is 88 lines or 3,204. Half the agent time passes before
building starts. A ticket takes 5 to 9 human inputs over two sessions, the
run stops twice at the plan although 6 of 6 approvals were a plain yes, and
the quickfix lane asked four questions about a one-sentence fix. Nobody has
measured whether tce beats a plain prompt.

The review of 2026-11-13 found tce's two ends in line with what Anthropic
recommends today — an agreed definition of done, and verification by a fresh
context that runs something — and its middle heavier than the current models
need: plans with mandatory code and line numbers, a planner told to ask
whenever in doubt, an implementer per phase, the full suite run 2N+1 times,
and prompts built on prohibition lists.

## Desired Outcome

After the intent, a ticket reaches a verified change with at most one stop
at the plan and the closing check. A Small ticket is built by one agent
straight from its intent and still passes the independent verifier. The
fixed cost per ticket falls, and an eval suite shows what tce contributes
against a plain prompt, before and after the changes.

## Acceptance Criteria

The detailed criteria live in the sub-tickets' intents. The epic is done
when:

- [ ] TP-0049a, TP-0049b and TP-0049c are Done.
- [ ] The eval suite has been run before the changes, after TP-0049b and
      after TP-0049c, and the three results are recorded side by side.
- [ ] TP-0045h, TP-0045i and TP-0045k are closed with the sub-ticket that
      absorbed them.
- [ ] One tce release carries the whole epic; no version was bumped before
      it.

## Out of Scope

- Merging research, planning and building into one context for work that is
  not Small.
- Parallel tickets in worktrees, and the build stretch as a plugin workflow
  script — deferred as experiments.
- Delivery after the merge (TP-0035, TP-0045j) and the test-meaningfulness
  gate (TP-0046).
- tmt, tle and tsf.
- Splitting this repository's `CLAUDE.md` — a chore outside the tce workflow.

## References

- `thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md`
  — the review, the run data and every decision
