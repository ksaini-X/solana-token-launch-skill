#!/usr/bin/env bash
# Solana Token Launch Skill — Standard Installer
# Usage: ./install.sh [-y] [--project]
set -euo pipefail

# ── Defaults ────────────────────────────────────────────────────
SKILL_NAME="solana-token-launch"
NON_INTERACTIVE=false
INSTALL_LOCATION="personal"   # personal = ~/.claude/skills/ | project = ./.claude/skills/

# ── Parse args ──────────────────────────────────────────────────
for arg in "$@"; do
  case $arg in
    -y) NON_INTERACTIVE=true ;;
    --project) INSTALL_LOCATION="project" ;;
  esac
done

# ── Resolve install path ─────────────────────────────────────────
if [[ "$INSTALL_LOCATION" == "project" ]]; then
  SKILLS_DIR="./.claude/skills"
else
  SKILLS_DIR="$HOME/.claude/skills"
fi

DEST="$SKILLS_DIR/$SKILL_NAME"

# ── Confirm ──────────────────────────────────────────────────────
if [[ "$NON_INTERACTIVE" == false ]]; then
  echo ""
  echo "Solana Token Launch Skill Installer"
  echo "===================================="
  echo "Install location: $DEST"
  echo ""
  read -rp "Proceed? [Y/n] " confirm
  confirm=${confirm:-Y}
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo "Aborted."; exit 0; }
fi

# ── Install ──────────────────────────────────────────────────────
echo "Installing skill to $DEST..."
mkdir -p "$DEST"
cp -r skill/. "$DEST/"
cp -r agents/ "$DEST/agents/" 2>/dev/null || true
cp -r commands/ "$DEST/commands/" 2>/dev/null || true
cp -r rules/ "$DEST/rules/" 2>/dev/null || true

# Copy CLAUDE.md if no existing one at target
CLAUDE_TARGET="$HOME/.claude/CLAUDE.md"
if [[ "$INSTALL_LOCATION" == "project" ]]; then
  CLAUDE_TARGET="./.claude/CLAUDE.md"
fi

if [[ ! -f "$CLAUDE_TARGET" ]]; then
  echo "Copying CLAUDE.md to $CLAUDE_TARGET..."
  mkdir -p "$(dirname "$CLAUDE_TARGET")"
  cp CLAUDE.md "$CLAUDE_TARGET"
else
  echo "CLAUDE.md already exists at $CLAUDE_TARGET — skipping (add skill reference manually)"
fi

echo ""
echo "✅ Solana Token Launch Skill installed to $DEST"
echo ""
echo "Quick start:"
echo "  - Ask Claude: 'Design the tokenomics for my protocol'"
echo "  - Ask Claude: 'Create a Token-2022 mint with transfer fees'"
echo "  - Run: /launch-check <MINT_ADDRESS>  to verify before launch"
echo "  - Run: /scaffold-token-launch  to generate a launch project"