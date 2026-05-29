# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

`superbeads` is a Claude Code plugin (and single-plugin marketplace) that integrates [beads](https://github.com/steveyegge/beads) — an issue/dependency tracker for coding agents — with [superpowers](https://github.com/obra/superpowers), a skills library for brainstorming, planning, and execution. The intent is to wire beads-backed issue tracking into the superpowers brainstorm → plan → execute workflow.

The repository is at an early/scaffolding stage: it currently contains only the plugin manifests, a license, and a README. There is no source code, build system, or test suite yet.

## Structure

- `.claude-plugin/plugin.json` — the plugin manifest (name, version, metadata).
- `.claude-plugin/marketplace.json` — marketplace definition that publishes this repo as a one-plugin marketplace, with `source: "./"` pointing the `superbeads` plugin at the repo root.

Keep the `name` and `version` consistent between these two files when bumping.

## Adding plugin functionality

Claude Code plugins extend behavior through conventional directories at the plugin root (the repo root here, per `source: "./"`):

- `commands/` — slash commands (Markdown files).
- `skills/` — skills, each in its own subdirectory with a `SKILL.md`.
- `agents/` — subagent definitions.
- `hooks/hooks.json` — lifecycle hooks.

None of these exist yet; create them as features are added. After bumping `version` in `plugin.json`, mirror it in `marketplace.json`.


<!-- BEGIN BEADS INTEGRATION v:1 profile:minimal hash:7510c1e2 -->
## Beads Issue Tracker

This project uses **bd (beads)** for issue tracking. Run `bd prime` to see full workflow context and commands.

### Quick Reference

```bash
bd ready              # Find available work
bd show <id>          # View issue details
bd update <id> --claim  # Claim work
bd close <id>         # Complete work
```

### Rules

- Use `bd` for ALL task tracking — do NOT use TodoWrite, TaskCreate, or markdown TODO lists
- Run `bd prime` for detailed command reference and session close protocol
- Use `bd remember` for persistent knowledge — do NOT use MEMORY.md files

**Architecture in one line:** issues live in a local Dolt DB; sync uses `refs/dolt/data` on your git remote; `.beads/issues.jsonl` is a passive export. See https://github.com/gastownhall/beads/blob/main/docs/SYNC_CONCEPTS.md for details and anti-patterns.

## Session Completion

**When ending a work session**, you MUST complete ALL steps below. Work is NOT complete until `git push` succeeds.

**MANDATORY WORKFLOW:**

1. **File issues for remaining work** - Create issues for anything that needs follow-up
2. **Run quality gates** (if code changed) - Tests, linters, builds
3. **Update issue status** - Close finished work, update in-progress items
4. **PUSH TO REMOTE** - This is MANDATORY:
   ```bash
   git pull --rebase
   git push
   git status  # MUST show "up to date with origin"
   ```
5. **Clean up** - Clear stashes, prune remote branches
6. **Verify** - All changes committed AND pushed
7. **Hand off** - Provide context for next session

**CRITICAL RULES:**
- Work is NOT complete until `git push` succeeds
- NEVER stop before pushing - that leaves work stranded locally
- NEVER say "ready to push when you are" - YOU must push
- If push fails, resolve and retry until it succeeds
<!-- END BEADS INTEGRATION -->
