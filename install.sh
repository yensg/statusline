#!/usr/bin/env bash
# Installer for the custom Claude Code statusline.
# Usage: bash install.sh
set -e

CFG="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
SRC="$(cd "$(dirname "$0")" && pwd)/statusline-command.sh"
DST="$CFG/statusline-command.sh"

command -v jq >/dev/null 2>&1 || {
  echo "ERROR: jq not found. Install it first:"
  echo "  macOS: brew install jq"
  echo "  Linux: sudo apt install jq   (or your package manager)"
  exit 1
}

mkdir -p "$CFG"
cp "$SRC" "$DST"
chmod +x "$DST"
echo "Installed script -> $DST"

SETTINGS="$CFG/settings.json"
if [ ! -f "$SETTINGS" ]; then
  printf '{\n  "statusLine": { "type": "command", "command": "bash %s" }\n}\n' "$DST" > "$SETTINGS"
  echo "Created $SETTINGS with statusLine."
else
  # Merge statusLine into existing settings.json via jq
  tmp=$(mktemp)
  jq --arg cmd "bash $DST" \
     '.statusLine = { "type": "command", "command": $cmd }' \
     "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"
  echo "Updated statusLine in $SETTINGS."
fi

echo "Done. Restart Claude Code (or start a new session) to see it."
