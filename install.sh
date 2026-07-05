#!/bin/bash
# Product Scout v2 — one-line installer (Claude Code skill format)
# Usage: curl -fsSL https://raw.githubusercontent.com/tuanzaai/product-scout/main/install.sh | bash

set -e

SKILL_DIR="$HOME/.claude/skills/product-scout"
REPO_BASE="https://raw.githubusercontent.com/tuanzaai/product-scout/main"

echo "Installing Product Scout v2.0.0..."
echo ""

# Create skill directory + references
mkdir -p "$SKILL_DIR/references"

# Download function
download() {
  local url="$1" dest="$2"
  if command -v curl &> /dev/null; then
    curl -fsSL "$url" -o "$dest"
  elif command -v wget &> /dev/null; then
    wget -q "$url" -O "$dest"
  else
    echo "Error: curl or wget is required"
    exit 1
  fi
}

# Download all skill files
echo "Downloading skill files..."
download "$REPO_BASE/SKILL.md" "$SKILL_DIR/SKILL.md"
download "$REPO_BASE/references/keywords.md" "$SKILL_DIR/references/keywords.md"
download "$REPO_BASE/references/agent-prompts.md" "$SKILL_DIR/references/agent-prompts.md"
download "$REPO_BASE/references/report-template.md" "$SKILL_DIR/references/report-template.md"
download "$REPO_BASE/references/config-schema.yaml" "$SKILL_DIR/references/config-schema.yaml"

echo "  Installed to $SKILL_DIR/"
echo "  ├── SKILL.md"
echo "  └── references/ (4 files)"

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

echo ""

if [ -n "$MISSING" ]; then
  echo "WARNING: Missing required dependencies:$MISSING"
  echo "Product Scout will not work correctly until these are installed."
  echo ""
fi

echo "Done! Start Claude Code and type /product-scout to begin."
echo ""
echo "Optional: copy the example config to customize defaults:"
echo "  curl -fsSL $REPO_BASE/product-scout.example.yaml -o ./product-scout.yaml"
