---
paths:
  - "plugins/tmt/**"
---

# tmt — layout

Part of this repository's instructions; the cross-plugin rules and the list of
rules files are in the root `CLAUDE.md` ("Where the rules live"). tmt's
ownership of the ticket envelope is in the root's "Core design rule"; what it
shares with tce (per-project config, migrations) is in `tce-tmt.md` next to
this file.

## Layout

```
plugins/tmt/                    # the tmt plugin
├── .claude-plugin/plugin.json  # plugin manifest (name: tmt, version)
├── README.md                   # the tmt plugin docs (consumer-facing)
├── commands/*.md               # /tmt:init, /tmt:create, /tmt:update, /tmt:list
├── hooks/hooks.json            # ticket-status PostToolUse hooks (git add reminder, status validation)
├── scripts/*.sh                # lib.sh, next-ticket.sh, valid-statuses.sh, open_tickets.sh + hook scripts
└── templates/tmt/              # config skeleton (TICKET_PREFIX=) /tmt:init copies into a project
```
