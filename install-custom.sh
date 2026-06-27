#!/usr/bin/env bash
# Solana Token Launch Skill — Custom Installer (full control)
set -euo pipefail

SKILL_NAME="solana-token-launch"

echo ""
echo "Solana Token Launch Skill — Custom Installer"
echo "=============================================="
echo ""

# ── Step 1: Install location ─────────────────────────────────────
echo "Where to install the skill?"
echo "  1) Personal (~/.claude/skills/) — available in all projects"
echo "  2) Project (./.claude/skills/) — this project only"
echo "  3) Custom path"
echo ""
read -rp "Choice [1]: " loc_choice
loc_choice=${loc_choice:-1}

case $loc_choice in
  1) SKILLS_DIR="$HOME/.claude/skills" ;;
  2) SKILLS_DIR="./.claude/skills" ;;
  3)
    read -rp "Enter full path: " SKILLS_DIR
    ;;
  *) SKILLS_DIR="$HOME/.claude/skills" ;;
esac

DEST="$SKILLS_DIR/$SKILL_NAME"

# ── Step 2: CLAUDE.md placement ──────────────────────────────────
echo ""
echo "Where to place CLAUDE.md?"
echo "  1) ~/.claude/CLAUDE.md (personal, all projects)"
echo "  2) ./.claude/CLAUDE.md (this project only)"
echo "  3) Skip (I'll add the skill reference myself)"
echo ""
read -rp "Choice [1]: " claude_choice
claude_choice=${claude_choice:-1}

case $claude_choice in
  1) CLAUDE_TARGET="$HOME/.claude/CLAUDE.md" ;;
  2) CLAUDE_TARGET="./.claude/CLAUDE.md" ;;
  3) CLAUDE_TARGET="" ;;
  *) CLAUDE_TARGET="$HOME/.claude/CLAUDE.md" ;;
esac

# ── Confirm ──────────────────────────────────────────────────────
echo ""
echo "Installation plan:"
echo "  Skill → $DEST"
[[ -n "$CLAUDE_TARGET" ]] && echo "  CLAUDE.md → $CLAUDE_TARGET" || echo "  CLAUDE.md → skipped"
echo ""
read -rp "Proceed? [Y/n] " confirm
confirm=${confirm:-Y}
[[ "$confirm" =~ ^[Yy]$ ]] || { echo "Aborted."; exit 0; }

# ── Install skill ────────────────────────────────────────────────
echo "Installing skill..."
mkdir -p "$DEST"
cp -r skill/. "$DEST/"
cp -r agents/ "$DEST/agents/" 2>/dev/null || true
cp -r commands/ "$DEST/commands/" 2>/dev/null || true
cp -r rules/ "$DEST/rules/" 2>/dev/null || true

# ── Install CLAUDE.md ────────────────────────────────────────────
if [[ -n "$CLAUDE_TARGET" ]]; then
  mkdir -p "$(dirname "$CLAUDE_TARGET")"
  if [[ -f "$CLAUDE_TARGET" ]]; then
    echo ""
    echo "CLAUDE.md already exists at $CLAUDE_TARGET"
    read -rp "Overwrite? [y/N] " overwrite
    overwrite=${overwrite:-N}
    if [[ "$overwrite" =~ ^[Yy]$ ]]; then
      cp CLAUDE.md "$CLAUDE_TARGET"
      echo "CLAUDE.md overwritten."
    else
      echo "Skipped. Add this to your CLAUDE.md manually:"
      echo "  Skills: .claude/skills/solana-token-launch/skill/SKILL.md"
    fi
  else
    cp CLAUDE.md "$CLAUDE_TARGET"
    echo "CLAUDE.md installed."
  fi
fi

echo ""
echo "✅ Done! Solana Token Launch Skill installed."
echo ""
echo "Usage examples:"
echo "  'Design the tokenomics for my DeFi protocol'"
echo "  'Create a Token-2022 mint with a 1% transfer fee'"
echo "  'Set up 4-year vesting for my team using Streamflow'"
echo "  'Bootstrap liquidity on Meteora with 10k USDC'"
echo "  /launch-check <MINT_ADDRESS>"
echo "  /scaffold-token-launch"