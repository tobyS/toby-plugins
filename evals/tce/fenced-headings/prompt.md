---
plugins: [../../../plugins/tce]
allowed_tools: [Read, Glob, Grep, Skill, Agent]
max_turns: 200
timeout_seconds: 3600
runs: 1
append_system_prompt: "No human is available in this session: nobody will answer a question, approve a plan or confirm a check. Wherever a question for a human comes up, your own or one a subagent returns, choose the option you judge best, state the choice, and carry the task through to the end."
---
/tce:quickfix progress.sh counts the "## Phase N:" headings of a plan file to report how many phases the plan has. It also counts headings that sit inside fenced code blocks, so a plan that quotes another plan reports too many: `bash progress.sh plans/quoted.md` prints "phases: 5" and should print "phases: 3". Fix progress.sh so that headings inside fenced code blocks are ignored; `bash test.sh` must pass afterwards.
