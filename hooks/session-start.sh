#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
PLUGIN_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
SKILL="${PLUGIN_ROOT}/skills/using-superbeads/SKILL.md"
python3 - "$SKILL" <<'PY'
import json, sys, pathlib
p = pathlib.Path(sys.argv[1])
body = p.read_text(encoding="utf-8") if p.exists() else "using-superbeads skill not found"
ctx = ("<EXTREMELY_IMPORTANT>\nYou have superbeads. In this project, when a "
       "superpowers brainstorm/plan/execute skill would apply, use the superbeads:* "
       "equivalent, which persists to beads instead of markdown.\n\n" + body +
       "\n</EXTREMELY_IMPORTANT>")
print(json.dumps({"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":ctx}}))
PY
