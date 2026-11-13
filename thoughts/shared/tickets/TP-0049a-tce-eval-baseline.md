# TP-0049a: tce — an eval suite and its baseline against a plain prompt

**Status:** In Progress
**Estimated Complexity:** Medium
**Created:** 2026-11-13
**Updated:** 2026-11-13

Sub-ticket of TP-0049 (the epic). First in order: nothing in tce's behaviour
changes before this is done.

## Problem Statement

Whether tce produces a better result than a plain prompt has never been
measured. The one comparison on file sets the new tce flow against the old
one. Without a baseline, the changes of TP-0049b and TP-0049c cannot be
judged either.

## Desired Outcome

`claude plugin eval` runs a small suite of realistic tasks against tce and
against no plugin, and the first results are recorded: score, cost and
duration per task, with and without tce.

## Out of Scope

- Any change to tce's commands, agents, references or scripts.
- Gating a CI pipeline on the score.
- Evals for tmt, tle and tsf.

## References

- `thoughts/shared/discussions/2026-11-13-tce-review-against-anthropic-practice.md`
  — decision 2
- https://code.claude.com/docs/en/plugin-evals
