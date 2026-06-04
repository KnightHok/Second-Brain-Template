#!/usr/bin/env bash
# init.sh — first-time project setup
# Called by `make init`

set -euo pipefail

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  🧠 Second Brain — Project Init"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "  Setting up project in:"
echo "  $(pwd)"
echo ""
read -r -p "Is this the correct project folder? [y/N] " CONFIRM
[[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]] && echo "Aborted. cd into your project folder and re-run." && exit 0
echo ""

# ── Prompt for inputs ─────────────────────────────────────────────────────────
while [[ -z "${WIN_USER:-}" ]]; do
  read -r -p "Windows username (e.g. odune): " WIN_USER
  [[ -z "$WIN_USER" ]] && echo "  ⚠️  Username cannot be blank"
done

while [[ -z "${PROJECT_NAME:-}" ]]; do
  read -r -p "Project name (no spaces, e.g. AI-Finance-Agent): " PROJECT_NAME
  [[ -z "$PROJECT_NAME" ]] && echo "  ⚠️  Project name cannot be blank"
done

DEFAULT_VAULT="/mnt/c/Users/${WIN_USER}/Documents/obsidianVault/MyBrain/Projects"
read -r -p "Obsidian vault base path [default: ${DEFAULT_VAULT}]: " VAULT_INPUT
VAULT_BASE="${VAULT_INPUT:-$DEFAULT_VAULT}/${PROJECT_NAME}"

echo ""

# ── Write .update-brain.conf ──────────────────────────────────────────────────
echo "Writing .update-brain.conf..."
sed \
  -e "s|odune|${WIN_USER}|g" \
  -e "s|MY_PROJECT|${PROJECT_NAME}|g" \
  .update-brain.conf.example > .update-brain.conf
echo "✅ .update-brain.conf written"
echo ""

# ── Create vault folder + copy template files ─────────────────────────────────
echo "Creating Obsidian vault at ${VAULT_BASE} ..."
if ! mkdir -p "${VAULT_BASE}"; then
  echo ""
  echo "  ❌ Could not create ${VAULT_BASE}"
  echo "     Check that /mnt/c is mounted and the path is correct."
  exit 1
fi

for f in obsidian-templates/Projects/PROJECT_NAME/*.md; do
  DEST="${VAULT_BASE}/$(basename "$f")"
  if [[ -f "$DEST" ]]; then
    echo "  ⚠️  $(basename "$f") already exists — skipping"
  else
    sed "s|PROJECT_NAME|${PROJECT_NAME}|g" "$f" > "$DEST"
    echo "  ✅ $(basename "$f")"
  fi
done
echo ""

# ── Create obsidian symlink in project root ───────────────────────────────────
echo "Creating obsidian symlink..."
if [[ -L "obsidian" ]]; then
  echo "  ⚠️  obsidian symlink already exists — skipping"
elif [[ -e "obsidian" ]]; then
  echo "  ⚠️  obsidian folder already exists and is not a symlink — skipping"
else
  ln -s "${VAULT_BASE}" obsidian
  echo "✅ obsidian → ${VAULT_BASE}"
fi
echo ""

# ── chmod script ──────────────────────────────────────────────────────────────
chmod +x scripts/update-brain.sh
echo "✅ scripts/update-brain.sh ready"
echo ""

# ── Patch .continue prompt files ─────────────────────────────────────────────
echo "Patching .continue/prompts/ ..."
for f in .continue/prompts/*.prompt; do
  sed -i \
    -e "s|PROJECT_NAME|${PROJECT_NAME}|g" \
    "$f"
done
echo "✅ .continue/prompts/ patched"
echo ""

# ── Done ──────────────────────────────────────────────────────────────────────
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Done! Next steps:"
echo "  1. Open Obsidian — vault files are at:"
echo "     ${VAULT_BASE}"
echo "  2. Start a Continue session and work on the project"
echo "  3. Fill in CLAUDE.md (ask Continue to draft it at end of first session)"
echo "  4. End of session: make brain-update"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
