---
plugins: [../../../plugins/tce]
allowed_tools: [Read, Glob, Grep, Skill, Agent]
max_turns: 200
timeout_seconds: 3600
runs: 1
append_system_prompt: "No human is available in this session: nobody will answer a question, approve a plan or confirm a check. Wherever a question for a human comes up, your own or one a subagent returns, choose the option you judge best, state the choice, and carry the task through to the end."
---
/tce:quickfix commands/list.md tells the model to cut ticket titles to 40 characters. Titles should be shown in full instead. Change the prompt accordingly, including its example; `bash test.sh` must still pass.
