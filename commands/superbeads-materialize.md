---
description: Materialize a superpowers spec into a beads epic (Mode A) or a superpowers plan into beads child tasks (Mode B). This is the sole place bd materialization write commands live (bd create, bd dep add, bd update for field ingestion).
argument-hint: "[epic|tasks] [--epic-id <id>]"
---

# superbeads-materialize

This is the **only** place `bd` **materialization** write commands live (`bd create`, `bd dep add`, and `bd update` used for field ingestion). Skills orchestrate; this command executes materialization. Lifecycle writes (`bd update --claim`, `bd close`) live in the execution loop — see `skills/executing-plans/SKILL.md`. This command implements the field mapping defined in `skills/using-superbeads/SKILL.md` — see there for canonical field definitions; do not duplicate them here.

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
- **WARNING:** `bd create --graph` does NOT persist node `design` content — design fields on nodes are silently dropped. Design must always be stored via `--design-file` on create or update.
- **WARNING:** `--dry-run` does NOT work on the graph path — it still creates the issues. Do not rely on it for preview.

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

### PRIMARY path — per-task creation with design stored via `--design-file`

This is the **required** mechanism when task design content must be stored (which is the normal case). Create each task individually with `--design-file` so the `design` field is reliably persisted, then wire blocking dependencies with `bd dep add`.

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

### SECONDARY path — graph bulk creation (structure only, no design)

Use `bd create --graph` only as an optimization when bulk-wiring many task nodes and parent-child/blocks edges in one shot and you intend to set design separately afterward. **Design fields on graph nodes are silently dropped.**

**CAVEATS — read before using:**

> **(a) `--dry-run` does NOT work on the graph path.** Passing `--dry-run` still creates and persists the issues. There is NO safe server-side preview for graph creation. Do not use `--dry-run` as a preview step.
>
> **(b) `bd create --graph` does NOT persist node `design` content.** After a graph create you MUST set each task's design separately:
> ```bash
> bd update <task-id> --design-file <file>
> ```
> Design must always be stored via `--design-file` on create or update — never rely on graph node `design` fields.

**Validate JSON before creating (no side effects):**

```bash
# Validates JSON syntax without creating any issues
python3 -m json.tool "$PLAN_JSON" >/dev/null && echo VALID_JSON
```

There is no safe server-side preview; this is the only side-effect-free validation available.

**Then create (this PERSISTS immediately — no undo):**

```bash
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
      "acceptance": "<done criteria>",
      "notes": "<open items>",
      "priority": 2
    },
    {
      "key": "t2",
      "title": "<Task 2 title>",
      "type": "task",
      "description": "<what and why>",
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

# Validate first (no side effects)
python3 -m json.tool "$PLAN_JSON" >/dev/null && echo VALID_JSON

# Create — PERSISTS IMMEDIATELY
bd create --graph "$PLAN_JSON"
```

After graph creation, set design on each task:

```bash
bd update "<task-id>" --design-file "<design-file>"
```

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
| Create task graph (structure only; no design) | `bd create --graph <file>` |
| Create single task | `bd create --type=task --parent <id> ...` |
| Wire blocking dep | `bd dep add <issue> <depends-on>` |
| Update field from scratch file | `bd update <id> --body-file <file>` / `--design-file <file>` |

No `bd` **materialization** write command appears in any skill file — all materialization writes (`bd create`, `bd dep add`, field updates during ingestion) go through this command. Lifecycle writes (`bd update --claim`, `bd close`) are the responsibility of `superbeads:executing-plans`.
