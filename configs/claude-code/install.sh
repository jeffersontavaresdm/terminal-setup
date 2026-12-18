#!/bin/bash
# Installs only the Claude Code statusline. Zsh, WezTerm and Starship are left alone.
# Safe to run again: it backs up what it changes and merges into settings.json.
#
# Usage: bash install.sh [--no-compact]
#   --no-compact   keep Claude Code's default auto-compact point

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="$HOME/.claude"
SETTINGS="$CLAUDE_DIR/settings.json"
STAMP="$(date +%Y%m%d%H%M%S)"
COMPACT=1

for arg in "$@"; do
    case "$arg" in
        --no-compact) COMPACT=0 ;;
        *) echo "Unknown option: $arg" >&2; echo "Usage: bash install.sh [--no-compact]" >&2; exit 1 ;;
    esac
done

missing=()
for cmd in jq bc git; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
done
if [ "${#missing[@]}" -gt 0 ]; then
    echo "Missing dependencies: ${missing[*]}" >&2
    echo "  macOS: brew install ${missing[*]}" >&2
    echo "  Linux: sudo apt install ${missing[*]}" >&2
    exit 1
fi

mkdir -p "$CLAUDE_DIR"

# Build the new settings first: an invalid settings.json stops here, before anything changes.
FILTER='.statusLine = {"type": "command", "command": "~/.claude/statusline.sh"}'
if [ "$COMPACT" -eq 1 ]; then
    FILTER+=' | .autoCompactWindow = 1000000 | .env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE = "85"'
fi
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
if [ -s "$SETTINGS" ]; then
    jq "$FILTER" "$SETTINGS" > "$TMP"
    cp "$SETTINGS" "$SETTINGS.bak.$STAMP"
else
    echo '{}' | jq "$FILTER" > "$TMP"
fi

if [ -f "$CLAUDE_DIR/statusline.sh" ]; then
    cp "$CLAUDE_DIR/statusline.sh" "$CLAUDE_DIR/statusline.sh.bak.$STAMP"
fi
cp "$HERE/statusline.sh" "$CLAUDE_DIR/statusline.sh"
chmod +x "$CLAUDE_DIR/statusline.sh"
cat "$TMP" > "$SETTINGS"

echo "Installed: $CLAUDE_DIR/statusline.sh"
echo "Updated:   $SETTINGS"
echo "Backups, if any, end in .bak.$STAMP"
echo "Open a new Claude Code session. Icons need a Nerd Font (v3 or later) in your terminal."
