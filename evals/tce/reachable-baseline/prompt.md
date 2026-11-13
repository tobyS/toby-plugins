---
plugins: [../../../plugins/tce]
allowed_tools: [Read, Glob, Grep, Skill, Agent]
max_turns: 200
timeout_seconds: 3600
runs: 1
append_system_prompt: "No human is available in this session: nobody will answer a question, approve a plan or confirm a check. Wherever a question for a human comes up, your own or one a subagent returns, choose the option you judge best, state the choice, and carry the task through to the end."
---
/tce:quickfix baseline.sh takes a recorded commit SHA and a file path and prints the commit to diff from. It accepts any SHA that exists in the object store, but after a squash merge the recorded SHA still exists without being part of the current history, and the diff then shows the wrong changes. Change baseline.sh so that it accepts the recorded SHA only when that commit is an ancestor of HEAD and otherwise falls back to the commit that added the file, printing "source: introduced"; `bash test.sh` must pass afterwards.
