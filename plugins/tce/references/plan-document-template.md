<!--
Runtime reference for the tce planning step. Read at the moment of use by the
`planner` agent (before shaping the phases, and again when writing the plan
document) and by the `implementer` agent in `mode: direct` (before it writes
the short plan of at most two phases it builds a Small intent from) — always
in full, even if already read earlier in the session. Never copied into
consuming projects.

Changes to this file are command-contract changes: the fix-loop counter lines
are part of the fix-loop span, and the `## Questions for you` heading and its
item layout are part of the brief/question-layout span (CLAUDE.md, "tce: the
step commands are orchestrators") — the step loop greps a plan for that
heading to tell a draft with open questions from a settled plan. The optional
`## Concerns` section is part of the concerns span of the same rule: the
`verifier` agent in `mode: dossier` copies its lines into the dossier. Downstream
consumers depend on the template's structure: the `presenter` agent reads
`## Overview`, `## Implementation Approach`, `## Decisions` and the questions
section for the brief; the `implementer` agent executes the phases and their
Automated/Manual success-criteria checkboxes, and during implementation appends
a terse `### Implementation log` block to each phase (format owned by the
`implementer` agent); the orchestrating step command appends an
`## Implementation Closeout` section at the end; the `implementer` and
`verifier` agents also add the fix-round lines and a `## Verification`
section. Plans are authored WITHOUT those blocks — with one exception: the
`implementer` in `mode: direct` is author and builder at once, and commits
its short plan together with phase 1's log block holding the base commit.

Contents:
1. The plan document template (all sections; phases with success criteria)
2. What a phase names (changes, refactoring, precedent — no mandatory code)
3. The questions section (only while questions are open)
4. The concerns section (only when there is a concern)
5. Success criteria guidelines (the two kinds + format example)
6. Decisions guidelines (the `## Decisions` line shape and its two markers)
7. Note on implementation-time additions (log blocks — not authored in plans)
8. Structuring patterns (one phase by default; when another is warranted)
9. UI/UX Approach section template (conditional, for plans involving UI work)
-->

# Plan document template

````markdown
# [Feature/Task Name] Implementation Plan

## Overview

[What is being built and why, in a few lines]

## Implementation Approach

[The strategy and its reasoning, and the alternative that was rejected]

## Decisions

- **[decision]** — over [rejected alternative]: [why] *(yours)*
- **[decision]** — over [rejected alternative]: [why] *(decided for you)*

## Concerns

- [Something the human should know that needs no decision from them, one line, with where it applies]

## Questions for you

1. Question: [the decision, as a question ending in "?"]
   Header: [max 12 characters]
   Options:
   - [label, 1-5 words] (Recommended) — [one line: why this is recommended]
   - [label] — [one line: what it means]
   If not recommended: [what changes in the plan with the other option]

## Phase 1: [Descriptive Name]

### Overview

[What this phase accomplishes]

### Changes Required:

- **Changes**: [classes, functions and other artifacts, by symbol and file]
- **Refactored on the way**: [what, or "nothing"]
- **Precedent**: [built the way X and Y are built]

### Success Criteria:

#### Automated Verification:

- [ ] [The tests meaningful to this phase pass: the ones it adds or changes and the ones covering the code it touches]
- [ ] [Type checking / linting passes, as the profile states the commands]

#### Manual Verification:

- [ ] [What the verifier observes by running something, and what pass looks like]

---

## References

- Original ticket: `[PREFIX]-XXXX` (path or URL per the project's ticket system; or the intent path for a ticketless intent)
- Related research: `thoughts/shared/research/[relevant].md`
- Design decision: `thoughts/shared/mockups/[folder]/DECISION.md` (only when the intent records one)
````

A further phase repeats the `## Phase N: [Descriptive Name]` block with the
next number, separated by `---`. The template has no section for the current
state, the end state, a testing strategy or migration notes: the intent and
the research already hold them, and a plan that restates them is longer
without telling the implementer anything new. Something out of scope that the
human might expect to be in scope is one line in `## Decisions`.

# What a phase names

`### Changes Required:` has three labelled parts, because these are what the
implementer would otherwise rediscover:

- **Changes** — what is added or changed: classes, functions, commands,
  sections and other artifacts, each by its symbol and file. Group them by
  component when a phase touches several.
- **Refactored on the way** — what is restructured to make room for the
  change, or "nothing". Naming it keeps a refactoring from surprising the
  reviewer of the diff.
- **Precedent** — the existing code the change is built like, by symbol and
  file, so the implementer follows the project's way instead of inventing one.

Neither a code block nor a line number is required. Both go stale as soon as
the first phase is committed, and the implementer reads the file it edits
anyway. Add a short snippet only where the exact shape is itself the decision
— a file format, a signature another component depends on, a line of text
that must appear verbatim.

# The questions section

`## Questions for you` exists **only while questions are open**. The planner
writes it into a draft plan for what only the human can settle, in the
question layout of `work-brief.md`; the presenter shows every item in the
brief; and when the answers are folded in, the planner removes the whole
section, heading included, and records each answer in `## Decisions` as
`*(yours)*`. A plan without the section has no open question.

The step loop finds the section with a plain `grep` for the heading at the
start of a line, and plain `grep` does not skip code fences. So a plan that
has to quote this heading — a plan about plans — indents the quoted line.

# The concerns section

`## Concerns` exists **only when there is a concern**: something the human
should know that needs no decision from them — research that had gone stale
and was re-checked for the plan, an assumption the plan rests on that could
not be confirmed. It sits after `## Decisions` and holds one `- ` line per
concern, in the words of the `concerns:` bullet the planner returns, with
where it applies. The planner's return lives in the orchestrator's
conversation, which a session break ends; the verifier copies these lines
into the dossier, so the concern still reaches the human. A plan without the
section has no concern. The step loop does not read the section, and it
changes nothing about a plan's progress.

# Success criteria guidelines

Every phase's success criteria come in two kinds, under two fixed headings
that the implementer and the verifier read by name:

1. **Automated Verification** — a command the implementer runs when the phase
   is built, and that would fail if the phase were not done:

   - the tests that are meaningful to the phase — the ones it adds or changes
     and the ones covering the code it touches — named so that the
     implementer can run just those, with the profile's test command narrowed
     to them where it can be
   - the profile's typecheck and lint or format commands, exactly as the
     profile states them
   - a migration that applies, a build that compiles
   - a specific file that should exist, a grep that should or should not match

   Every phase has a test among these, or one line saying why none applies.
   No phase asks for the project's whole test suite: the verifier runs it
   once, after the last phase, and a phase that demands it makes every phase
   pay for a run that says nothing new about it.

2. **Manual Verification** — what the **verifier observes by running
   something**: starting the application and looking at the result, a request
   against a local server, a scratch project, the browser, reading the diff
   against a rule. The heading keeps its name because other agents read it;
   it does not mean "for a human". Word each item so that it says what to run
   or open and what pass looks like.

   A check only a human can make — a visual judgment, a live third-party
   system, a credential nobody in the session has — appears here only when the
   intent carries it (`check: human — …`). The plan adds none of its own: a
   check that comes back to the human is the intent's decision, not the
   planner's.

**Format example:**

```markdown
### Success Criteria:

#### Automated Verification:

- [ ] Backend: the export tests pass, including the new one for the header row
- [ ] Frontend: type checking passes
- [ ] `grep -n 'text/csv' src/export/routes.ts` prints one line

#### Manual Verification:

- [ ] With the dev server running, `curl -s localhost:3000/orders/export` returns a header row and one row per seeded order
- [ ] In the browser, the export button appears on the orders screen for an admin and not for a viewer
```

# Decisions guidelines

Every choice between real alternatives that shaped the plan gets one line in
`## Decisions`, in the intent's Decisions line shape — `- **<decision>** — over
<rejected alternative>: <why>` — so every decision names what it rejected.
`*(yours)*` marks a decision the human made, in the intent or while planning;
`*(decided for you)*` marks one taken on the human's behalf. The dossier counts
the second kind and re-surfaces them, so never leave one out to make the plan
look settled. "None." when the plan involved no such choice.

# Implementation-time additions (do not author these)

During implementation, the `implementer` agent appends a terse
`### Implementation log` block as the last subsection of each phase (status,
the base commit's hash in the first phase's log, the phase commit's subject,
what was done, issues, verification results), and
the orchestrating step command appends an `## Implementation Closeout` section
at the very end of the document (gate result, manual-verification state, a
durable reference for how the change reached the main branch, ticket
transition). The log format is owned by the `implementer` agent. **A plan is
always authored without them** — never include log
blocks, a closeout section, or pre-ticked success-criteria checkboxes when
writing a plan. (The `implementer` that writes a short plan in `mode: direct`
adds phase 1's log block with the base commit as its own agent file says —
there it acts as the implementer, not as the plan's author.)

The step agents add three more, also never authored:

- a `- **Fix rounds**: n/3` line in each phase's log, written by the
  `implementer` agent while it verifies the phase;
- a `- **Final fix rounds**: n/3` line in the **last** phase's log, written by
  the `implementer` agent during the final verify/gate loop;
- a `## Verification` section at the end of the plan (before any Closeout),
  written by the `verifier` agent.

These lines are part of the `implementer` agent's log format.

# Structuring patterns

**One phase is the default.** A phase is one verification, one log block and
one commit, and the implementer works through the phases in order, so every
further phase costs another round of checks and another commit. Add a phase
only at a real dependency boundary:

- a set of files that has to change in one commit ends where the next such
  set begins;
- a migration, or another step that must be applied before the code that
  relies on it can be verified;
- a change that cannot be verified until an earlier one has landed.

Size alone is not a boundary: a change of a hundred lines across four files
is one phase.

Inside a phase, list the changes in the order the dependency runs — schema
before store, store before business logic, logic before API, API before
client — and for a refactoring, the restructuring before the behaviour
change that needs it.

# UI/UX Approach section template

Include this section in the plan when it involves UI work (UI/UX decisions are
made by the `planner` agent in `mode: write`):

```markdown
## UI/UX Approach

**Selected Pattern**: [Specific component pattern]
**Location**: [Reference to example]

**Rationale**:
- [Why this pattern fits the requirements]
- [How it supports the user flow]
- [Accessibility/responsive considerations]

**User Experience Flow**:
1. [Step 1 - what user sees/does]
2. [Step 2 - interaction/feedback]
3. [Step 3 - outcome]

**Visual Elements**:
- Layout: [describe layout approach]
- States: [loading, error, success, empty states]
- Mobile: [responsive behavior]
```
