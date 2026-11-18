---
paths:
  - "plugins/tle/**"
---

# tle — layout, the engine, the verdict vector, the pins

Part of this repository's instructions; the cross-plugin rules and the list of
rules files are in the root `CLAUDE.md` ("Where the rules live").

## Layout

```
plugins/tle/                    # the tle plugin (Toby Loop Engineering)
├── .claude-plugin/plugin.json  # plugin manifest (name: tle, version)
├── README.md                   # the tle plugin docs (consumer-facing)
├── commands/*.md               # /tle:define (goal authoring), /tle:run (one loop iteration)
├── agents/*.md                 # loop-verifier, loop-spec-planner, loop-implementer,
│                               #   loop-goal-critic (define-time, not part of the loop)
└── references/*.md             # goal-file-template.md, Read by /tle:define at point of use
                                #   (tle has no hooks, scripts, or templates — it writes no project config)
```

## tle's engine model — one iteration per turn (TP-0025)

This is tle's load-bearing governance rule, the analogue of TP-0020's
gate-spans-four-files rule. The mechanism is not obvious from any single file, and
every part of it is a consequence of one platform fact:

**`/goal` evaluates only at turn end.** Its evaluator runs once per turn, at Stop,
and does not call tools — it judges only what has been surfaced in the conversation.
So:

- **`/tle:run` performs exactly one iteration and ends its turn.** A runner that
  loops internally receives *zero* evaluations until it finishes, which forfeits
  per-iteration supervision, Claude Code's built-in stall guard, and any
  enforceability of the condition's budget clause.
- **All agent dispatch is foreground.** If a subagent or background shell is still
  running when a turn ends, Claude Code **skips that turn's evaluation** — a
  backgrounded verifier silently disables the loop's driver.
- **The condition string `/tle:define` generates carries the restart directive**
  ("…if it has not, run the next iteration with `/tle:run <goal-file>`"), not just
  the completion test. It is part of the engine, not decoration: it is what
  re-invokes the runner on the next turn even when compaction has dropped the
  runner's skill body. It is also why `/tle:run` must stay unflagged (see TP-0017
  below).
- **An active goal is not programmatically detectable** — no hook field, env var,
  status-line field, CLI flag, or `stream-json` event reports it. `/tle:run`'s
  goal-condition check is prompt-level by design; never "fix" it by parsing
  `transcript_path`.
- **The runner keeps its own stall check.** `/goal`'s built-in guard fires only on
  *no tool use* for several consecutive turns; a loop that keeps busily working
  while producing identical verdicts sails straight past it.

**RULE: When you change the iteration steps in `plugins/tle/commands/run.md`, update
the condition-string template in `plugins/tle/references/goal-file-template.md` and
the flow described in `plugins/tle/README.md` in the same commit.** The three
describe one mechanism from three angles — the runner executes it, the template
generates the string that drives it, and the README is what a user follows.

## The verdict vector is a machine contract (TP-0025)

The `<!-- verdict-vector -->` block in each `NNN-verify.md` is parsed, not read. It
spans three files:

- `plugins/tle/references/goal-file-template.md` supplies the **stable `item-NN`
  IDs** the vector keys on (which is why goal files are immutable and why the
  checklist carries no pass-state field — live pass state *is* the latest vector).
- `plugins/tle/agents/loop-verifier.md` **emits** it verbatim, one item per line, in
  goal-file order.
- `plugins/tle/commands/run.md` **parses** it for the convergence check and compares
  it against the previous iteration's for the stall check.

**RULE: When you change the vector's format, its markers, or the item-ID scheme,
update all three files in the same commit.** A whole-file comparison was deliberately
rejected — verify reports carry prose and evidence that differ even when nothing was
achieved, so a file-level stall check would never fire (the "asserted rather than
checked invariant" failure mode from the independent review).

## tle's model pins are policy — agents pinned, commands open (TP-0029)

tle's loop runs unattended, so its cost has to be a property of the plugin rather
than of whichever model the user happened to be on when they started it. The three
agents that do the loop's repeated work therefore carry **explicit** pins, and
everything the user invokes stays open:

- **`loop-implementer` and `loop-verifier` — `model: sonnet`; `loop-spec-planner`
  — `model: opus`.** Largest consumer, highest repeat count, and the loop's only
  genuine decision, respectively. Always the **alias**, never a full model ID and
  never a `[1m]` suffix, so each pin tracks the current release of its tier
  (TP-0024's precedent, and TP-0017's `haiku` locators before it).
- **`loop-goal-critic` stays `model: inherit`.** One dispatch per loop, in an
  interactive session whose model the user chose, guarding the one immutable
  artifact in the workflow — the saving is nil and a miss is expensive.
- **Neither `/tle:run` nor `/tle:define` carries `model:`.** TP-0024's rule for
  user-invoked commands: there is no per-skill override for plugin consumers, so a
  command-level pin silently removes the consumer's model choice.

Three platform facts make this a rule rather than a preference:

- **`inherit` resolves against the *active* model at dispatch time.** A `model:`
  later added to `/tle:run` would cascade into every agent still saying `inherit`;
  the explicit pins are what make the three loop agents immune to it. (Whether a
  command's turn-scoped pin even reaches a subagent dispatched inside that turn is
  undocumented — that uncertainty is also why an eco runner stays deferred.)
- **A wrong value fails silently.** `claude plugin validate` does not read agent
  `model:` values at all — `model: bogus-model-xyz` passes — and an unrecognized or
  allowlist-blocked value falls back to the inherited model instead of erroring.
  Nothing catches a typo before a real dispatch.
- **`CLAUDE_CODE_SUBAGENT_MODEL` outranks frontmatter.** A consumer who sets it
  defeats all three pins at once. It is documented in `plugins/tle/README.md` as
  the escape hatch, which is also why the pins are not additionally made
  configurable.

**RULE: Treat the three pins as deliberate — never "tidy" them back to `inherit`,
never swap an alias for a model ID, and never add a `model:` field to `/tle:run`
or `/tle:define`. When you change a pin, prove the new value on a real dispatch
before committing** — the subagent transcript at
`~/.claude/projects/<project>/<session>/subagents/agent-<agentId>.jsonl` records
`message.model` on every assistant line, and the parent session transcript records a
`resolvedModel` per dispatch. Validation will not tell you, and that transcript
format is internal to Claude Code and can change between releases, so it belongs in
a verification runbook and never in shipped plugin code.

## Invocation control: tle's classification (TP-0017)

The general rule and the flag's side effects are in the root `CLAUDE.md`
("Invocation control").

The tle commands classify the same way as tce's, but `/tle:run`'s omission is load-bearing
rather than merely permitted:

- **`/tle:define` — carries the flag.** Nothing delegates into it; `/tle:run` is
  explicitly forbidden from editing goal files, so there is no inbound edge.
- **`/tle:run` — must NEVER carry the flag**, even though no tce-style command
  delegates into it. Its caller is the *platform*: when `/goal` returns "not yet
  met" it starts another turn, and the condition string names `/tle:run` — which
  reaches the model as an instruction to invoke the skill. A flagged skill fired
  that way (or by a `/loop` schedule) arrives as plain text instead of executing,
  which silently kills the loop after one iteration.

tle's four agents, being subagents rather than Skill-invocable commands, carry no
classification (agents are auto-discovered from `agents/`; no manifest entry). Three
of them are dispatched by `/tle:run`; `loop-goal-critic` is dispatched only by
`/tle:define`, at definition time, and is not part of the loop engine.
