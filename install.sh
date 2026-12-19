#!/usr/bin/env bash
# Install (or update) the claude-crew skill for Claude Code.
#   ./install.sh            copy the skill into ~/.claude/skills/claude-crew
#   ./install.sh --link     also put a `crew` command in ~/.local/bin
# Set CLAUDE_SKILLS_DIR to install somewhere else (for example a project's .claude/skills).
set -eu
SRC="$(cd "$(dirname "$0")" && pwd)/skills/claude-crew"
DEST="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}/claude-crew"
command -v python3 >/dev/null 2>&1 || { echo "claude-crew needs python3 (macOS: xcode-select --install)"; exit 1; }
mkdir -p "$DEST"
cp -R "$SRC/." "$DEST/"
chmod +x "$DEST/bin/"*
echo "Installed the claude-crew skill in $DEST"
if [ "${1:-}" = "--link" ]; then
  mkdir -p "$HOME/.local/bin"; ln -sf "$DEST/bin/crew" "$HOME/.local/bin/crew"
  echo "Linked the crew command: $HOME/.local/bin/crew (make sure ~/.local/bin is on your PATH)"
fi
"$DEST/bin/crew" doctor || true
cat <<NEXT

Next: open Claude Code and say, for example:
  "Set up two crew accounts for me"
Claude walks you through adding and signing in each one. Then try:
  "Ask worker1 to review the last commit"
NEXT
