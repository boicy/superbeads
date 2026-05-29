---
name: status
description: Use when you want a quick health summary of the current superbeads project — shows open epics and blocked task counts as a markdown table.
---

# superbeads:status

Announce: **Using superbeads:status.**

Run the following read-only `bd` commands and format the results as a markdown table:

```bash
bd stats
bd list --type=epic --status=open
bd blocked
```

Format output as:

| Epic | Open tasks | Blocked |
|------|-----------|---------|
| `<id>` (`<title>`) | N | M |
| **Total** | N | M |

- Each row = one open epic. Derive open task count from `bd list --parent <epic-id> --status=open`. Derive blocked count from `bd blocked` filtered to that epic's children.
- The **Total** row uses the `bd stats` overall counts.
- Read-only: no `bd` write commands.
