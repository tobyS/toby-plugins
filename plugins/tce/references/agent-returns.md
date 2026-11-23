<!--
Runtime reference for the commands that run work-loop.md. Read at the point
of use — always in full, even if already read earlier in the session — by every
agent those commands and `/tce:intent` dispatch (`researcher`, `planner`,
`plan-challenger`, `implementer`, `verifier`, `presenter`) before it composes
its return, and by the running command when a return is unreadable. Never copied into consuming projects.

Changes to this file are command-contract changes under the CLAUDE.md rule
"tce: the step commands are orchestrators" (the return-shape span): a change to the
status vocabulary, the block's fence name, a field, the field order or the
retry note updates this file, the six agents' `## Return` sections, work-loop.md
and work-dispatch.md in the same commit. Where an agent writes a concern on
disk is the same rule's concerns span: this file, the researcher and the
research template, the planner and the plan template, implementer.md,
verifier.md, dossier-template.md, work-loop.md and work-dispatch.md.

Contents:
1. The status vocabulary
2. The return block
3. Bodies before the block
4. Length bounds
5. The parsing rule and the retry note
-->

# The status vocabulary

Every return carries exactly one of four statuses:

- **`done`** — the step finished and its artifact is on disk and committed.
  A step that finishes without writing anything is `done` too, with
  `artifact: none`: the challenger's checks, and the implementer's
  "not small" — in `mode: direct` it found that the work is larger than
  Small, wrote nothing, and says so in a summary that starts `Not small:`.
  The orchestrator then goes on with research; nothing is wrong, so it is
  neither `blocked` nor a decision for the human.
- **`done with concerns`** — the step finished, but something the human should
  know about remains. The concerns travel to the dossier; they do **not**
  interrupt the run. Each concern is also written into the agent's own
  artifact (see `concerns:` below): the return lives in the orchestrator's
  conversation, which a session break ends, and the dossier is written from
  what is on disk.
- **`needs decision`** — the step needs the human: a question that an answer
  or a push-back opened for the planner, the challenger's or verifier's
  failures, or an exhausted fix loop (with the evidence of the last round).
- **`blocked`** — a situation the agent can neither resolve nor defer: a
  mismatch between plan and reality, a missing tool or credential, a commit
  that would ask. Never use it for something the agent could resolve itself
  or could record as a concern.

Only `needs decision` and `blocked` reach the human. The research and implement
steps never return `needs decision` except for an exhausted fix loop; questions
are the planner's alone. It writes them into the draft plan, where the
presenter's brief shows them, and that draft is a `done` return — the planner
returns `needs decision` only for a question that came up while it folded the
human's answers or push-back in.

# The return block

Your final message ends with exactly one fenced block tagged `tce-return`. No
angle brackets anywhere inside it and no nested fences — it travels back to the
orchestrator as text and must survive that. The fields, in this order:

```tce-return
status: done
step: research
artifact: thoughts/shared/research/2026-10-11-MYAPP-0042-export-csv.md
summary: Export lives in src/export/; CSV writer reused from reports.
  Two open questions recorded for planning (date format, encoding).
  No tce config drift.
concerns: none
```

- **`status:`** — one value of the vocabulary above.
- **`step:`** — one of `research | plan | challenge | brief-check | present |
  implement | fix | verify | dossier`.
- **`artifact:`** — the path of the document the step wrote or changed,
  relative to the project root, or `none` (`challenge` and `brief-check`
  write nothing, and neither does an `implement` return whose summary starts
  `Not small:`). On `present` it is the presented document, which the
  presenter reads and never changes.
- **`summary:`** — at most 3 lines; continuation lines are indented two spaces.
  Counted facts, never confidence numbers.
- **`concerns:`** — `none`, or one `- ` bullet per concern on the following
  lines, indented two spaces. An agent that writes an artifact also writes
  each concern into it, in the same words, before its commit:
  - the **researcher** — one line under `## Concerns` in the research
    document;
  - the **planner** — one line under `## Concerns` in the plan;
  - the **implementer** — an entry that starts `concern:` in the `**Issues**`
    line of the phase's log;
  - the **verifier** — its concerns are the "For you to check:" bullets of
    the plan's `## Verification`, which it writes anyway.

  The verifier's dossier collects them from there. The challenger and the
  presenter write no file, so their concerns stay in the run.
- **`blocked-on:`** — only with `status: blocked`: what is in the way and the
  exact command, file or decision the human needs. Leave the field out
  otherwise.

# Bodies before the block

Some returns carry more than the block. **Before** the block:

- the **planner**, after a push-back (`mode: revise`), writes one change line
  per change; on `needs decision`, the question that an answer or a push-back
  opened, in `work-brief.md`'s question layout; otherwise nothing — a draft's
  questions are in the plan, and the brief is the presenter's;
- the **presenter**, on `step: present`, writes the presentation, in
  `work-brief.md`'s presentation or delta layout;
- the **challenger** (`step: challenge` and `step: brief-check`) and the
  **verifier** write their one-line-per-item findings.

No other agent writes anything outside the block.

# Length bounds

- The block: at most 25 lines.
- The planner's change lines, or its questions on `needs decision`: at most
  60 lines.
- A presentation: the profile's `## Presentation` line budget (60 without
  the section), counted as `work-brief.md` says — a target with a quarter's
  room, not a hard cap.
- Findings before the block: one line per item, at most 30 lines; the full
  evidence goes into the artifact.
- The full artifact is always named by path and never inlined.

# The parsing rule and the retry note

The orchestrator reads the block as text. **No script parses it**, and no
script parses any agent-authored document; the only mechanical check is that
the named artifact exists, is non-empty and is committed.

A return without a readable `tce-return` block — missing, malformed, or with a
status outside the vocabulary — gets **one** retry. The orchestrator resumes the
agent with this note, verbatim:

```
Your return did not contain a readable tce-return block. End your reply with
exactly the block shown in your own ## Return section, fields in that order.
```

A second unreadable return is treated as `blocked`, naming the agent and the
step.
