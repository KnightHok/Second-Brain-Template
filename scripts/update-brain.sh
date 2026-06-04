#!/usr/bin/env bash
# update-brain.sh — end-of-session brain updater
#
# Finds the last /summarize output in the most recent Continue session,
# shows you what it wants to write, and writes on confirmation.
#
# Usage:
#   make brain-update        # auto-picks latest session for this project
#   make brain-update-pick   # let you choose from recent sessions
#
# Requires: .update-brain.conf in project root

set -euo pipefail

CONF_FILE=".update-brain.conf"
BACKUP_DIR="$HOME/.update-brain/backups"
PICK_MODE=false
[[ "${1:-}" == "--pick" ]] && PICK_MODE=true

# ── Load project config ───────────────────────────────────────────────────────
if [[ -f "$CONF_FILE" ]]; then
  source "$CONF_FILE"
else
  echo "⚠️  No .update-brain.conf found in current directory."
  echo "   cd into your project root and re-run."
  exit 1
fi

: "${PROJECT_NAME:?'.update-brain.conf must define PROJECT_NAME'}"
: "${INDEX_FILE:?'.update-brain.conf must define INDEX_FILE'}"
: "${SESSION_LOG_FILE:?'.update-brain.conf must define SESSION_LOG_FILE'}"
: "${WIN_USER:?'.update-brain.conf must define WIN_USER'}"

SESSIONS_DIR="/mnt/c/Users/${WIN_USER}/.continue/sessions"
SESSIONS_INDEX="${SESSIONS_DIR}/sessions.json"

echo ""
echo "🧠 $PROJECT_NAME"
echo ""

# ── Read session index and find sessions for this project ─────────────────────
PROJECT_WSL_PATH="$(pwd)"

SESSIONS_JSON=$(python3 - "$SESSIONS_INDEX" "$PROJECT_WSL_PATH" <<'PYEOF'
import json, sys, urllib.parse

index_file = sys.argv[1]
project_path = sys.argv[2]

with open(index_file) as f:
    sessions = json.load(f)

def matches(session):
    wd = session.get("workspaceDirectory", "")
    decoded = urllib.parse.unquote(wd)
    return project_path in decoded

matching = [s for s in sessions if matches(s)]
matching.sort(key=lambda s: int(s.get("dateCreated", 0)), reverse=True)
print(json.dumps(matching))
PYEOF
)

SESSION_COUNT=$(python3 -c "import json,sys; print(len(json.loads(sys.argv[1])))" "$SESSIONS_JSON")

if [[ "$SESSION_COUNT" -eq 0 ]]; then
  echo "No sessions found for this project."
  echo "Make sure you've had a Continue session in this workspace."
  exit 1
fi

# ── Pick which session to use ─────────────────────────────────────────────────
if $PICK_MODE; then
  echo "Recent sessions for $PROJECT_NAME:"
  echo ""
  mapfile -t SESSION_TITLES < <(python3 -c "
import json, sys
sessions = json.loads(sys.argv[1])
for s in sessions:
    print(f\"{s.get('title','Untitled')} ({s.get('sessionId','')[:8]})\")
" "$SESSIONS_JSON")

  select CHOICE in "${SESSION_TITLES[@]}"; do
    SESSION_IDX=$((REPLY - 1))
    break
  done
else
  SESSION_IDX=0
fi

# ── Load the actual session file ──────────────────────────────────────────────
SESSION_ID=$(python3 -c "
import json, sys
sessions = json.loads(sys.argv[1])
print(sessions[int(sys.argv[2])]['sessionId'])
" "$SESSIONS_JSON" "$SESSION_IDX")

SESSION_FILE="${SESSIONS_DIR}/${SESSION_ID}.json"

echo "Session: $SESSION_ID"
echo ""

if [[ ! -f "$SESSION_FILE" ]]; then
  echo "❌ Session file not found: $SESSION_FILE"
  exit 1
fi

# ── Extract /summarize output from session JSON ───────────────────────────────
SUMMARIZE_OUTPUT=$(python3 - "$SESSION_FILE" <<'PYEOF'
import json, sys

with open(sys.argv[1]) as f:
    data = json.load(f)

history = data.get("history") or []

last_match = None
for item in history:
    msg = item.get("message", item)  # support both formats
    if msg.get("role") != "assistant":
        continue
    content = msg.get("content", "")
    if isinstance(content, list):
        content = " ".join(
            c.get("text", "") for c in content if isinstance(c, dict)
        )
    if "Session Log Entry" in content and "_index.md" in content:
        last_match = content

print(last_match if last_match else "__NOT_FOUND__")
PYEOF
)

if [[ "$SUMMARIZE_OUTPUT" == "__NOT_FOUND__" ]]; then
  echo "⚠️  No /summarize output found in this session."
  echo "   Run /summarize in Continue first, then re-run this script."
  exit 1
fi

# ── Parse the two sections ────────────────────────────────────────────────────
SESSION_ENTRY=$(python3 - "$SUMMARIZE_OUTPUT" <<'PYEOF'
import sys, re
text = sys.argv[1]
m = re.search(r'##\s*1\..*?Session Log Entry\s*\n(.*?)(?=##\s*2\.)', text, re.S | re.I)
if not m:
    print("")
else:
    entry = m.group(1).strip()
    # strip outer code fences so markdown renders in Obsidian
    entry = re.sub(r'^```[^\n]*\n', '', entry)
    entry = re.sub(r'\n```$', '', entry)
    print(entry.strip())
PYEOF
)

INDEX_DIFF=$(python3 - "$SUMMARIZE_OUTPUT" <<'PYEOF'
import sys, re
text = sys.argv[1]
m = re.search(r'##\s*2\.\s*_index\.md.*?\n(.*)', text, re.S | re.I)
print(m.group(1).strip() if m else "")
PYEOF
)

# ── Fix date/time in session entry ────────────────────────────────────────────
REAL_DATE=$(date +"%Y-%m-%d %H:%M")
REAL_UNIX=$(date +%s)
SESSION_ENTRY=$(echo "$SESSION_ENTRY" | sed "s/## Session:.*$/## Session: $REAL_DATE <small>unix: $REAL_UNIX<\/small>/")

# ── Show what we're about to write ───────────────────────────────────────────
echo "━━━━ Session Log Entry ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "$SESSION_ENTRY"
echo ""
echo "━━━━ _index.md updates ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [[ -z "$INDEX_DIFF" ]]; then
  echo "(none)"
else
  echo "$INDEX_DIFF"
fi
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ── Confirm ───────────────────────────────────────────────────────────────────
read -r -p "Write these to vault? [y/N] " CONFIRM
echo ""
[[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]] && echo "Aborted." && exit 0

# ── Backup ────────────────────────────────────────────────────────────────────
BACKUP_PATH="$BACKUP_DIR/$PROJECT_NAME/$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_PATH"
[[ -f "$INDEX_FILE" ]]       && cp "$INDEX_FILE"       "$BACKUP_PATH/_index.md.bak"
[[ -f "$SESSION_LOG_FILE" ]] && cp "$SESSION_LOG_FILE" "$BACKUP_PATH/session-log.md.bak"
echo "✅ Backed up to $BACKUP_PATH"

# ── Write session log ─────────────────────────────────────────────────────────
if [[ -n "$SESSION_ENTRY" ]]; then
  {
    echo ""
    echo "$SESSION_ENTRY"
    echo ""
    echo "---"
  } >> "$SESSION_LOG_FILE"
  echo "✅ session-log.md updated"
else
  echo "⚠️  Session log entry was empty — skipping"
fi

# ── Write _index.md updates ───────────────────────────────────────────────────
if [[ -n "$INDEX_DIFF" ]]; then
  {
    echo ""
    echo "<!-- Updated $(date +%Y-%m-%d) -->"
    echo "$INDEX_DIFF"
  } >> "$INDEX_FILE"
  echo "✅ _index.md updated"
else
  echo "ℹ️  No _index.md updates to write"
fi

echo ""
echo "🎉 Done — $PROJECT_NAME brain updated"
echo ""
