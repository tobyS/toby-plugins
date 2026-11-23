---
description: Run a small fix from your description to a verified change — an autonomously written ticketless intent, then a direct build from it (one implementer, with a short plan of its own), verification and the dossier, without research, planning or plan approval; research and a plan follow only when the fix turns out not to be small. No ticket. Needs CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1 and BASH_DEFAULT_TIMEOUT_MS=600000.
argument-hint: "[small fix, described]"
disable-model-invocation: true
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/ticket.sh:*), Bash(${CLAUDE_PLUGIN_ROOT}/scripts/stage.sh:*), Bash(${CLAUDE_PLUGIN_ROOT}/scripts/baseline.sh:*), Bash(${CLAUDE_PLUGIN_ROOT}/scripts/work.sh:*), Bash(git rev-parse:*), Bash(git log:*), Bash(${CLAUDE_PLUGIN_ROOT}/scripts/branch.sh:*), Bash(git push:*), Bash(gh pr create:*), Bash(gh pr view:*)
---

# Quickfix

Take a small, well-understood fix from its description to a verified change
with as little ceremony as the work allows. You write no ticket: the
description becomes a **ticketless intent**, written without dialogue and
sized Small, and the loop takes the direct path from it: the implementer
builds the fix straight from the intent, with a short plan of its own, and
the verifier checks it exactly as in every other tce command. Researcher,
planner and challenger run only when the implementer finds the work is not
small. You are the agents' **orchestrator**; you ask only when an agent
genuinely needs a decision, and you stop as soon as a plan shows the work is
larger than a quickfix. Branching and delivery follow the profile,
as for a ticket: under Branch per ticket the work lives on its own branch,
under Pull request it ends with an open pull request.

## Project context

This command ships in the **tce** workflow plugin and is stack- and
ticket-system-agnostic.

- Read `${CLAUDE_PROJECT_DIR}/.claude/tce/profile.md` (reader, commit
  convention) and `${CLAUDE_PROJECT_DIR}/.claude/tce/tickets.md`. If either is
  missing, tell the user to run `/tce:init` and stop.
- The agents receive `${CLAUDE_PLUGIN_ROOT}/references` as `references:`.

**Usage:** `/tce:quickfix <the fix, described>` — what is wrong, what should
happen instead, and where (a command, screen, error message or file). With no
argument, ask "What should I fix?" and stop.

## 1. Preflight

Read `${CLAUDE_PLUGIN_ROOT}/references/work-loop.md` **now — in full**, and
run its Step 0 with `<command>` = `/tce:quickfix` before anything is written.

## 2. Intent

Invoke the `tce:intent` skill through the Skill tool with `--autonomous`
followed by the description, verbatim. It writes and commits a ticketless
intent and returns one line. Read its output by this rule: the **last** line
that starts with `intent:`, `insufficient:` or `stopped:` decides; any other
text is ignored. That line is the skill's return to you, not your reply: never end
the turn on it — always act on the matching bullet below in the same turn.
Each stop prints its quoted message **exactly as written**, with only the
placeholder filled in, and nothing after it.

- `intent: <path>` → run `"${CLAUDE_PLUGIN_ROOT}/scripts/work.sh" artifact
  <path>`. Continue with that path as `<argument>` only when `exists:`,
  `nonempty:` and `committed:` all say `yes`; otherwise stop: "The intent
  step named <path>, but that file is not written and committed. Re-run
  `/tce:quickfix`, or use `/tce:intent` for a dialogue."
- `insufficient: <line>` → stop: "Not enough to go on: <line>. Re-run
  `/tce:quickfix` with that added, or use `/tce:intent` for a dialogue."
  (`<line>` is everything after `insufficient: `.)
- `stopped: <line>` → stop: "Stopped before the intent was written: <line>.
  Nothing was written. Re-run `/tce:quickfix` once that is resolved."
  (`<line>` is everything after `stopped: `.)
- neither → stop: "The intent step returned no result. Re-run
  `/tce:quickfix`, or use `/tce:intent` for a dialogue."

## 3. The loop

Run `work-loop.md` from its Entry with `<command>` = `/tce:quickfix` and the
intent path as `<argument>`, in this lane:

- **Start rows:** all. A fresh intent starts at row 10: its size is Small
  and nothing else exists, so the run begins at Step 7 with the direct
  build.
- **Steps:** 7 — implement, on row 10 as the direct build; 8 — verify,
  with the bounded fix loop and the gate; 9 — dossier; 10 — delivery; 11 —
  closeout and summary; 12 — items for you to check. Steps 5 and 6 run only
  after the direct build returned "not small" (Step 7 then continues with
  Step 5 in the same run), or when the loop finds research or a draft
  already on disk: 5 — research; 6 **without the approval stop**: the
  planner's draft, the challenger rounds, the presenter and the brief check;
  print the presentation and the challenger notes; then, when the plan has a
  `## Questions for you` section, stop for the answers and fold them in as
  Step 6 says — otherwise go straight on: this lane never stops for
  approval.
- **Otherwise:** none.

**Not-small stop.** It applies once a planner's draft exists — that is,
after the direct build returned "not small" and the lane went on with
research and planning; the implementer's "not small" alone does not stop the
run. Stop — right after the draft is written, before the
challenger runs and before anything is asked — when the planner's return
names the design-exploration question among the plan's questions (its
summary says `design exploration`), or when the total `<m>` of `stage.sh`'s
`progress:` line (`<n>/<m>` or `?/<m>`) is above 2:

```
This is larger than a quickfix (<the design-exploration question | N phases>).
The intent and any plan stay committed. Create a ticket and run
/tce:intent <ID> to agree it, or continue with /tce:work <intent path>.
```

**Resuming.** Wherever the loop prints a re-run line (`<command> <argument>`
in a stop message, "Stop here" or "Not yet"), print
`/tce:work <intent path>` instead: a second `/tce:quickfix` would write a
second intent. `/tce:work` follows the same branch convention and delivery,
so it resumes exactly where this run stopped.

## Rules

1. **Small means at most two phases and no design question.** Design
   exploration is decided in the intent: the intent step refuses a
   description that is a non-trivial UX change (`insufficient: design — …`).
   The implementer applies the same rule before it writes its short plan:
   with more than two phases, a design question or a question only you can
   settle it writes nothing, and the lane goes on with research and
   planning — where a question is asked in the brief, and the not-small stop
   catches a plan of more than two phases. A plan is never trimmed to fit —
   a larger fix is a ticket's work.
2. **Never skip verification.** The verifier, the bounded fix loop and the
   plan-compliance gate run exactly as in every other lane.
3. **Branch and deliver only as the profile says** — the branch convention
   and delivery apply exactly as for a ticket; under Current branch and
   Direct the work stays where the session is.
4. **Ask only on a genuine decision** — a plan's open question (including one
   that an answer opens), a `needs decision` or `blocked` stop, or the
   closing items for you to check. The planner has already decided what it
   could; what is left is the human's, so it is never guessed away.
