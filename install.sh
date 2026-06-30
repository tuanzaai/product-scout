#!/bin/bash
# Product Scout — one-line installer (Claude Code skill format)
# Usage: curl -fsSL https://raw.githubusercontent.com/tuanzaai/product-scout/main/install.sh | bash

set -e

SKILL_DIR="$HOME/.claude/skills/product-scout"

echo "Installing Product Scout..."
echo ""

# Create skill directory
mkdir -p "$SKILL_DIR"

# Download SKILL.md
if command -v curl &> /dev/null; then
  curl -fsSL "https://raw.githubusercontent.com/tuanzaai/product-scout/main/SKILL.md" -o "$SKILL_DIR/SKILL.md"
elif command -v wget &> /dev/null; then
  wget -q "https://raw.githubusercontent.com/tuanzaai/product-scout/main/SKILL.md" -O "$SKILL_DIR/SKILL.md"
else
  echo "Error: curl or wget is required"
  exit 1
fi

echo "SKILL.md installed to $SKILL_DIR/SKILL.md"

# Check environment
echo ""
echo "Checking environment..."

MISSING=""

if command -v gh &> /dev/null; then
  GH_VERSION=$(gh --version | head -1)
  echo "  [OK] $GH_VERSION"
  if gh auth status &> /dev/null; then
    echo "  [OK] gh authenticated"
  else
    echo "  [!!] gh not authenticated — run: gh auth login"
    MISSING="$MISSING gh-auth"
  fi
else
  echo "  [!!] gh CLI not found — install: https://cli.github.com"
  MISSING="$MISSING gh"
fi

if command -v jq &> /dev/null; then
  echo "  [OK] jq $(jq --version)"
else
  echo "  [!!] jq not found — install: brew install jq / apt install jq"
  MISSING="$MISSING jq"
fi

if command -v base64 &> /dev/null; then
  echo "  [OK] base64"
else
  echo "  [!!] base64 not found (usually built-in)"
  MISSING="$MISSING base64"
fi

if command -v browser-act &> /dev/null; then
  echo "  [OK] browser-pilot CLI $(browser-act --version 2>/dev/null || echo '(version unknown)')"
else
  echo "  [--] browser-pilot not found (optional, for Product Hunt)"
  echo "       install: https://github.com/tuanzaai/browser-pilot"
fi

echo ""

if [ -n "$MISSING" ]; then
  echo "WARNING: Missing required dependencies:$MISSING"
  echo "Product Scout will not work correctly until these are installed."
  echo ""
fi

echo "Done! Start your AI coding assistant and type /product-scout to begin."
echo ""
echo "Optional: copy the example config to customize defaults:"
echo "  curl -fsSL https://raw.githubusercontent.com/tuanzaai/product-scout/main/product-scout.example.yaml -o ./product-scout.yaml"
