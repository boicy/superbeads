---
description: Materialize a superpowers spec into a beads epic (Mode A) or a superpowers plan into beads child tasks (Mode B). This is the sole place bd write commands live.
argument-hint: "[epic|tasks] [--epic-id <id>]"
---

# superbeads-materialize

This is the **only** place `bd` write commands live. Skills orchestrate; this command executes. It implements the field mapping defined in `skills/using-superbeads/SKILL.md` — see there for canonical field definitions; do not duplicate them here.

## Graph schema (verified empirically)

```json
{"nodes":[{"key":"t1","title":"...","type":"task","description":"...","design":"...","acceptance":"...","notes":"...","priority":2}],
 "edges":[{"from_key":"t1","to_key":"<node-key>","type":"parent-child"},
          {"from_key":"t1","to_id":"<existing-issue-id>","type":"parent-child"},
          {"from_key":"t1","to_key":"t2","type":"blocks"}]}
```

Key rules:
- `nodes` use `key` (local reference within this graph).
- `edges` use `from_key`/`to_key` to reference nodes within the graph, or `from_key`/`to_id` to reference **existing** issues by their beads ID.
- Edge types: `parent-child`, `blocks`.
- Verified via `bd create --graph <file> --dry-run` → "Created N issues".

---

## MODE A — Materialize spec → epic

Use when `$ARGUMENTS` begins with `epic` or when a superpowers spec needs to be persisted for the first time.

Write each long field to a temp file, then create the epic:

```bash
# Write long content to temp files (mktemp avoids collisions; trap cleans up on exit)
TMPD=$(mktemp -d)
trap 'rm -rf "$TMPD"' EXIT

printf '%s' "<purpose/problem statement>" > "$TMPD/bd-desc.txt"
printf '%s' "<architecture / key decisions>" > "$TMPD/bd-design.txt"

bd create \
  --type=epic \
  --title="<spec title>" \
  --body-file "$TMPD/bd-desc.txt" \
  --design-file "$TMPD/bd-design.txt" \
  --acceptance="<success criteria>" \
  --notes="<open questions / notes>" \
  --labels=superbeads,spec
```

After creation, direct the user to `bd show <epic-id>` to review the persisted record.

---

## MODE B — Materialize plan → child tasks under an existing epic

Use when `$ARGUMENTS` begins with `tasks` or when a superpowers plan needs to be persisted under an already-created epic.

Requires an existing epic ID (`--epic-id <id>` in `$ARGUMENTS`, or obtained from context).

### Preferred path — single `bd create --graph` call

Build a graph JSON file where parent-child edges use `to_id` to reference the existing epic, then create in one shot:

```bash
# Build the plan graph (write this JSON to a temp file; trap cleans up on exit)
PLAN_JSON=$(mktemp /tmp/plan.XXXXXX.json)
trap 'rm -f "$PLAN_JSON"' EXIT

cat > "$PLAN_JSON" << 'EOF'
{
  "nodes": [
    {
      "key": "t1",
      "title": "<Task 1 title>",
      "type": "task",
      "description": "<what and why>",
      "design": "<bite-sized steps / code / commands>",
      "acceptance": "<done criteria>",
      "notes": "<open items>",
      "priority": 2
    },
    {
      "key": "t2",
      "title": "<Task 2 title>",
      "type": "task",
      "description": "<what and why>",
      "design": "<bite-sized steps / code / commands>",
      "acceptance": "<done criteria>",
      "notes": "",
      "priority": 2
    }
  ],
  "edges": [
    {"from_key": "t1", "to_id": "<existing-epic-id>", "type": "parent-child"},
    {"from_key": "t2", "to_id": "<existing-epic-id>", "type": "parent-child"},
    {"from_key": "t2", "to_key": "t1", "type": "blocks"}
  ]
}
EOF

# Dry-run first to verify shape
bd create --graph "$PLAN_JSON" --dry-run

# If output says "Created N issues" (no errors), run for real
bd create --graph "$PLAN_JSON"
```

### Fallback path — per-task with individual dep wiring

Use this if the graph path produces unexpected results or if tasks have complex long-form design content that is easier to pipe:

```bash
# Temp dir for per-task design files; trap cleans up on exit (including failure)
TMPD=$(mktemp -d)
trap 'rm -rf "$TMPD"' EXIT

# Create each task; --parent links it to the epic
printf '%s' "<design content for task 1>" > "$TMPD/task1-design.txt"
TASK1=$(bd create \
  --type=task \
  --title="<Task 1 title>" \
  --description="<what and why>" \
  --design-file "$TMPD/task1-design.txt" \
  --acceptance="<done criteria>" \
  --parent "<existing-epic-id>" \
  --labels=superbeads \
  --silent) || { echo "bd create failed for task 1" >&2; exit 1; }

printf '%s' "<design content for task 2>" > "$TMPD/task2-design.txt"
TASK2=$(bd create \
  --type=task \
  --title="<Task 2 title>" \
  --description="<what and why>" \
  --design-file "$TMPD/task2-design.txt" \
  --acceptance="<done criteria>" \
  --parent "<existing-epic-id>" \
  --labels=superbeads \
  --silent) || { echo "bd create failed for task 2" >&2; exit 1; }

# Wire blocking deps: TASK2 depends on TASK1 (TASK1 blocks TASK2)
bd dep add "$TASK2" "$TASK1"
```

`bd dep add <issue> <depends-on>` means `<issue>` depends on `<depends-on>` (i.e., `<depends-on>` must complete first).

After creation, direct the user to `bd show <epic-id>` and `bd children <epic-id>` to review all persisted tasks.

---

## Scratch safety-net

If a wrapped superpowers skill writes a scratch file to `docs/superpowers/` despite the override contract, ingest each file's content into the right bead field and delete it. Never commit anything under `docs/superpowers/`.

**Procedure:** The agent already knows the active workflow context — it just materialized the epic or is executing a known task, so it knows exactly which issue ID and which field (description → `--body-file`, design → `--design-file`) each scratch file's content belongs to. There is no filename convention to parse; the agent uses that workflow knowledge to resolve the mapping for each file found.

```bash
# Find any scratch files left by superpowers skills
find docs/superpowers -type f | while IFS= read -r f; do
  # Agent resolves TARGET ISSUE ID and FIELD from ACTIVE WORKFLOW CONTEXT
  # (the issue it just materialized / is currently executing), then runs:
  bd update "<resolved-issue-id>" --body-file "$f"    # for description content
  # bd update "<resolved-issue-id>" --design-file "$f" # for design content
  rm "$f"
done

# Remove empty directories left behind
find docs/superpowers -type d -empty -delete
```

Use `--body-file` / `--design-file` rather than shell substitution to avoid mangling multi-line or special-character content. Map scratch file content to bead fields using the table in `skills/using-superbeads/SKILL.md`.

---

## Summary of bd write commands used here

| Operation | Command |
|---|---|
| Create epic from spec | `bd create --type=epic ...` |
| Create task graph | `bd create --graph <file>` |
| Create single task | `bd create --type=task --parent <id> ...` |
| Wire blocking dep | `bd dep add <issue> <depends-on>` |
| Update field from scratch file | `bd update <id> --body-file <file>` / `--design-file <file>` |

No `bd` write command appears in any skill file — all writes go through this command.
