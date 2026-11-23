<!--
Runtime reference for the commands that run work-loop.md and for
/tce:intent. Read at the point of use — always in full, even if already read
earlier in the session — by the `planner` agent before it writes a plan's
questions (sections 1-3 and 7 are its contract), by the `presenter` agent
before it composes any presentation (all sections are its contract), and by
the running command (work-loop.md Step 6) before it prints the brief and
takes the human's reply. Never copied into consuming projects.

Changes to this file are command-contract changes under the CLAUDE.md rule
"tce: the step commands are orchestrators" (the brief/question-layout span): a change
to the question layout, the presentation's blocks or skeletons, the budget
rule or the delta markers updates this file, plugins/tce/agents/planner.md,
plugins/tce/agents/presenter.md, plugins/tce/agents/plan-challenger.md,
plan-document-template.md (the questions section) and work-loop.md in the
same commit. The practices block is part of the standing-rules span
(CLAUDE.md, "Agreed profile sections"). Section 8
mirrors the **Full** bullet of plugins/tce/templates/tce/profile.md's
`## Presentation` section; change one and you change the other. Its
**Plan stop** line is read by the running command (work-loop.md Step 6
point 5), not by the presenter.

Contents:
1. Terminal constraints (why the layout looks like this)
2. Questions
3. What a decision is
4. The presentation
5. Budget and overflow
6. The push-back delta
7. Phrasing for the reader
8. Full's values (no `## Presentation` section)
-->

# Terminal constraints

The questions and the presentations are read in the Claude Code terminal,
not as files. Claude Code collapses a markdown table whose cells carry prose into
stacked key/value cards, which destroys skimmability. So:

- **No tables with prose cells.** Headings, short bullets and lines with
  counted values only.
- **One takeaway line first**, with counts.
- **Counted facts, never confidence numbers.** "tests in 3/4 phases" is real;
  "90% confident" is decoration.
- **The full artifact is linked by path, never shown.**

# Questions

The planner decides what it can and writes what only the human can settle
into the plan's `## Questions for you` section, as a numbered list: one
decision per item, recommended option first. The section exists only while
questions are open — the planner removes it, heading included, once the
answers are folded in, and the step loop greps for the heading to tell a
draft from a settled plan. Each item is **self-contained**: the human decides
from the item alone, without having read the intent, the research or the
plan, so an item never points elsewhere ("see research.md").

```
1. Question: [the decision, as a question ending in "?"]
   Header: [max 12 characters]
   Options:
   - [label, 1-5 words] (Recommended) — [one line: why this is recommended]
   - [label] — [one line: what it means]
   If not recommended: [what changes in the plan with the other option]
2. ...
```

- At most 4 options per question; 2-3 is normal.
- The recommendation is the planner's, with its reasoning in the option's
  description. Every question has one, and the draft is planned on it: a
  human who replies "approve" takes every recommended option.
- `Header:` is the short label the human's answer is filed under in
  `answers:`. The brief shows it as the lead of its question, so the
  orchestrator can file a reply without reading the plan.
- The human reads the questions in the brief (the questions block, section
  4), which the presenter copies from the plan. The orchestrator prints the
  brief and adds one closing line (`work-loop.md` Step 6); it asks nothing
  of its own.
- A question that the human's answers or push-back open is returned by the
  planner before its block, in this layout, and kept in the plan's section;
  the orchestrator asks it in prose, as `work-loop.md`'s "Asking in prose"
  says.

# What a decision is

A **decision** is a point where a reasonable colleague might have chosen
differently. Following an existing pattern of the codebase, CLAUDE.md or the
profile is not one, and neither is the only option the code leaves open.

- The planner records as `*(decided for you)*` only decisions in this sense.
  It makes them itself, and turns one into a question (section 2) only when
  the readings lead to materially different work, when the choice is costly
  to reverse, or when only the human has the input. A decision costs the
  human one line in the brief; a question costs them a stop.
- The presenter shows **every** line the artifact marks as made on the
  human's behalf — the plan's and the dossier's `*(decided for you)*` lines,
  the intent's `## Decisions` — and adds none of its own. The plan challenger
  checks the plan brief and delta against the plan (its `mode: brief`).

# The presentation

What the human reads instead of the artifact. It is composed by the
`presenter` from the touchpoint's items in the profile's `## Presentation`
section (`Plan shows` for `brief` and `delta`, `Intent shows`, `Dossier
shows`), in that list's order, after its fixed lines:

1. **The takeaway line**, with counts — never cut.
2. **The path** — `Plan:`, `Intent:` or `Dossier:` followed by the artifact's
   path — never cut, and the `path` item is satisfied by it.
3. **The size line**, on `kind: intent` only — `Size: <size> — <reason, one
   line>`, from the intent's `size:` field and the size reason that opens its
   `## Notes` (the size alone when the intent gives no reason) — never cut,
   whatever `Intent shows` lists. `/tce:intent` decides the size without
   asking, so this line is where the human sees it and can correct it.

Then one block per item:

- **questions** (brief) — `## Questions for you`, one numbered item per
  question of the plan's section, in the plan's order and with nothing added
  or dropped: `<n>. <Header> — <the question>`, then the one or two lines of
  context the `Questions:` sub-field asks for, the options lettered `a)`,
  `b)`, … with the recommended one first and marked "(recommended)", each
  with its one line, and `Otherwise: <what changes in the plan>`. Shown
  whenever the plan has the section, whatever `Plan shows` lists — where the
  list names `questions`, and right after the path when it does not (a
  profile filled before the item existed) — and never cut: the run stops for
  these. A plan without the section gets no block.
- **understanding and approach** — `Understood:` and `Approach:`, two lines
  each, from the plan's Overview and Implementation Approach; the approach
  ends with `— rejected: <alternative, one line why>`.
- **decisions made for you** — `## Decided for you (push back on any)`, one
  bullet per `*(decided for you)*` line: `- <choice> — over <alternative>:
  <why>`.
- **decisions** (intent) — `## Decisions`, one bullet per decision, same
  shape.
- **phases** — `## Phases`, the line `Phases: <n> · tests in <x>/<n> · files
  touched <f> · manual checks <c>`, then `<k>. <scope> — <files> — <tests>`
  per phase.
- **risk** — `Risk: <the riskiest assumption, one line, or none>`.
- **Scope In and Out** (intent) — `## In` and `## Out`, one bullet each.
- **Out list** (intent) — `## Out`, one bullet each.
- **outcome** (intent) — `Outcome: <one or two lines>`.
- **acceptance criteria** (intent) — `## Acceptance criteria`, one bullet
  each.
- **counted facts** (dossier) — the dossier's counted-facts line, verbatim.
- **what was built** (dossier) — `## Built`, one bullet per change.
- **items for you to check** (dossier) — `## For you to check`, one bullet
  per pending item, with what to run or look at; `None.` when there are none.
- **concerns** (dossier) — `## Concerns`, one bullet each, or `None.`
- **exceptions** — `## Exceptions`: what deviates from the project's CLAUDE.md,
  the profile's `## Conventions` or recorded practice, or what the reader
  would not expect from the ticket or intent. For an intent, also every
  criterion only a human can check (`check: human`), with what they will be
  asked to look at: it is a check that comes back to them. Routine work never
  goes here. None → the single line `Exceptions: none.`
- **sample** — `## Likely push-backs`: up to three statements a careful
  reviewer would most likely push back on — an inconsistency, a claim without
  evidence, a choice against the reader's likely expectation — numbered, one
  sentence each. Only the ones that are really there: a fixed number produces
  doubts where there are none, so one or two is a complete block, and with
  none the block is the single line `Likely push-backs: none.` Omitted when
  the `Sample:` sub-field says off.
- **practices** (dossier) — closes a dossier summary when the research
  document's `## Practice candidates` lists candidates that are not yet
  recorded: `## Practices seen repeatedly`, the candidates numbered, each
  exactly as the research states it with its count, then the line "Reply
  with the numbers to record as standing rules — the rest are declined and
  not proposed again; **none** declines all. No reply records nothing."
  Leave out every candidate the project's CLAUDE.md, the profile's
  `## Conventions` or its `## Declined standing rules` already states; with
  none left, with `None.` in the research, or with `research: none` (a plan
  built directly from a Small intent has no research document), there is no
  block. Shown
  whatever `Dossier shows` lists, and never cut. The orchestrator writes the
  reply (`work-loop.md`, "Standing rules") — the accepted ones into the
  project's CLAUDE.md, the others into the profile.

Every line is **self-contained**: it names its subject and makes sense
alone. Never "see phase 2", a line number, "as above" or a pronoun whose
antecedent is in another line. The `Formatting:` sub-field governs the
markup.

Takeaway lines per kind:

```
brief:    PLAN:     [q] questions · [m] decided for you · [e] exceptions · [k] risks
delta:    CHANGED:  [m] decided for you · [e] exceptions · [k] risks
intent:   INTENT:   [i] in · [o] out · [c] criteria · [d] decisions · [e] exceptions
dossier:  DONE:     [c] for you to check · [e] exceptions · [n] concerns
```

The brief's line names no action, because the same brief is printed whether
the run stops for answers, for approval or not at all; `[q]` is `0` for a
plan without open questions.

The Full skeleton for `kind: brief` — every `Plan shows` item in Full's
order; the questions block is there only for a plan that has open questions:

```
PLAN:     [q] questions · [m] decided for you · [e] exceptions · [k] risks
Plan: [path]

Understood: [2 lines]
Approach:   [2 lines] — rejected: [alternative, one line why]

## Questions for you
1. [Header] — [the question]
   [one or two lines of context]
   a) [label] (recommended) — [why]
   b) [label] — [what it means]
   Otherwise: [what changes in the plan]

## Decided for you (push back on any)
- [choice] — over [alternative]: [why]

## Phases
Phases: [n] · tests in [x]/[n] · files touched [f] · manual checks [c]
1. [scope] — [files] — [tests]

Risk: [one line]

## Exceptions
- [what deviates, and from what]

## Likely push-backs
1. [one sentence]
```

The push-backs block has one to three items; with none it is the single line
`Likely push-backs: none.`

The Full skeletons for `kind: intent` and `kind: dossier` follow the same
pattern with their items: takeaway, path (for an intent, then the size line),
then the blocks in the order section 8 lists them; a dossier summary ends
with the practices block when there is one. A Compact or Custom presentation
is the same skeleton with only the blocks its `shows` line names, in that
line's order — plus a plan's questions and a dossier's practices block, which
are shown under every preset.

# Budget and overflow

The `Line budget:` sub-field bounds every **non-empty** printed line — the
takeaway, the path, headings and the overflow line included.

The budget is a **target, not a hard cap**: a presentation up to a quarter
over it (rounded up — 5 lines at 20, 15 at 60) is within budget. Use that
room to keep a block whole rather than cut it mid-way; trim only beyond it.

- Never cut: the takeaway, the path, an intent's size line, a plan's
  questions, every decision made on the human's behalf, the exceptions, the
  sample and a dossier's practices block.
- When the rest does not fit within that room, drop whole lines from the end of the longest
  remaining block first, and repeat. A block reduced to its heading is
  dropped entirely.
- What was dropped is offered once, as the last line:
  `More on request: <topic> (<n> lines), <topic> (<n> lines)` — each topic
  named by its subject (`phases 4-7`, `acceptance criteria`, `what was built
  in the export module`), never a bare count.
- When the never-cut lines alone exceed the budget, print them anyway and
  say so in the return's `summary:` — a hidden decision costs more than a
  long brief.

# The push-back delta

After a push-back, the presenter shows only what changed, from the
planner's change lines (`changes:` — one per change, `+` added, `~` changed,
`-` removed, each naming its subject: a decision, a phase, the risk, a
criterion) and the plan:

```
CHANGED:  [m] decided for you · [e] exceptions · [k] risks
Plan: [path]

## Decided for you (push back on any)
+ [new choice] — over [alternative]: [why]
~ [changed choice] — over [alternative]: [why]

## Phases
~ 2. [scope] — [files] — [tests]
```

- `CHANGED:` carries the new counts.
- Only the blocks that changed appear; every line in them is marked `+`
  (new) or `~` (changed). A removed line is shown as `- [line] (removed)`.
- `## Exceptions` and `## Likely push-backs` appear only when the change
  altered them; the budget rule applies unchanged.

# Phrasing for the reader

Every question, presentation and delta is phrased for the `## Reader` section
of the project's `profile.md`. Terms within the reader's fluency are used
without explanation; the first time a tool, library, pattern or abbreviation
outside it appears, name it and explain it in half a sentence. This governs
vocabulary and depth, not length — the line budget and the bounds in
`agent-returns.md` still apply. Without a `## Reader` section (or with **Not
described**), write for a developer fluent in the project's stack.

# Full's values

Used when the profile has no `## Presentation` section, and for any
sub-field a section leaves out — a Custom one, or one filled before the
sub-field existed. They mirror the template's **Full** bullet:

- **Questions:** prose; two lines of context per question; recommended answer marked.
- **Plan stop:** always
- **Line budget:** 60
- **Intent shows:** path, Scope In and Out, outcome, acceptance criteria, decisions, exceptions, sample
- **Plan shows:** path, understanding and approach, questions, decisions made for you, phases, risk, exceptions, sample
- **Dossier shows:** path, counted facts, what was built, decisions made for you, items for you to check, concerns, exceptions
- **Sample:** up to three statements a careful reviewer would most likely push back on, or none
- **Formatting:** headings and short bullets

The **Plan stop** line is the step loop's, not the presenter's: it decides
whether the running command stops for approval at a plan without open
questions (`work-loop.md` Step 6 point 5) and changes nothing in a
presentation. `always` is the value of a profile without the section and of
a section without the line, so a project that never set it keeps its
approval stop.
