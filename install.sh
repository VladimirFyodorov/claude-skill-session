#!/usr/bin/env bash
# install.sh — Install claude-skill-session into a Claude Code project or globally
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET=""

while [[ "${1:-}" != "" ]]; do
  case "$1" in
    --target) TARGET="${2:-}"; shift 2 ;;
    *)        echo "Unknown flag: $1" >&2; exit 1 ;;
  esac
done

TARGET="${TARGET:-$HOME/.claude/skills/session}"
echo "Installing claude-skill-session to: $TARGET"

mkdir -p "$TARGET"
cp "$SCRIPT_DIR/SKILL.md" "$TARGET/SKILL.md"
echo "  ✓ SKILL.md"

echo ""
echo "Installation complete."
echo "Open Claude Code and type: /session"
