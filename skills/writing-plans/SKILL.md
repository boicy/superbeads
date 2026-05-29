---
name: writing-plans
description: Use when you have a spec or requirements for a multi-step task in a superbeads project, before touching code — and beads is the source of truth instead of a markdown plan file.
---

# superbeads:writing-plans

Announce: **Using superbeads:writing-plans.**

Thin wrapper over `superpowers:writing-plans`. Runs its full decomposition discipline unchanged and intercepts three specific steps inside that dialogue. Do not restate the override contract or field mapping here — see `skills/using-superbeads/SKILL.md`.

**Override active from the start.** While running superpowers:writing-plans: do NOT write any plan file under `docs/superpowers/`; do NOT offer the subagent-driven vs inline-execution choice; and do NOT invoke `superpowers:executing-plans`. These are replaced by the beads steps below.

**Calibration — task design fields for markdown deliverables:** superpowers:writing-plans says "show complete code in every step." For THIS plugin's deliverables (markdown skill/command/hook files), each task's `design` field must capture required STRUCTURE + key content + exact verification commands — not an entire ghost-written copy of the target file. Right-size tasks accordingly.

## Step 1 — Run superpowers:writing-plans

Invoke `superpowers:writing-plans` via the Skill tool. Execute its full checklist as written:

- Scope check (split if needed)
- Map file structure and decomposition
- Define bite-sized TDD tasks (failing test → implement → pass → commit)
- Apply No Placeholders discipline
- Self-review (spec coverage, placeholder scan, type consistency)
- (intercept) Save plan to docs/superpowers/plans/ → see Step 2
- (intercept) Execution handoff → see Step 4

## Step 2 — Intercept: persist plan → child tasks (replaces "Save plan file")

**Do NOT** write to `docs/superpowers/`. Instead, immediately after self-review (at the point superpowers would save the plan file), build a graph JSON — one node per plan Task (`type=task`), steps from each task's design go into that node's `design` field, blocking dependencies become `blocks` edges — then attach all tasks as children of the **existing epic** via `to_id: <existing-epic-id>`. Run `/superbeads-materialize` MODE B.

Key correctness point: the epic already exists (created by `superbeads:brainstorming`). Use `to_id: <epic-id>` in every parent-child edge — do NOT create a new epic. The graph schema and the `bd create --graph` call are documented in `commands/superbeads-materialize.md`; do not restate them here.

## Step 3 — Intercept: review gate → bd show (replaces "User reviews plan file")

Direct the user to review the persisted tasks:

> "Plan materialized. Run `bd list --parent <epic-id>` to see all child tasks, and `bd show <task-id>` to inspect any individual task. Let me know if you want changes before we move to execution."

Wait for approval. If changes are requested, update tasks via `/superbeads-materialize` and re-check for completeness.

## Step 4 — Intercept: handoff → superbeads:executing-plans (replaces "Execution handoff")

**Do NOT** invoke `superpowers:executing-plans` or `superpowers:subagent-driven-development`. Offer `superbeads:executing-plans` instead.

## Scratch safety-net

If `superpowers:writing-plans` writes a scratch file to `docs/superpowers/` despite this override, `/superbeads-materialize` ingests it and deletes it. See `using-superbeads` for the procedure.
