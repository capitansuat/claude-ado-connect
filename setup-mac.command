#!/bin/bash
# Connect Claude Desktop to Azure DevOps Boards (macOS)
# No admin rights needed. Installs a private, user-local Node and configures Claude.
# Usage: ./setup-mac.command [organization]   (if omitted, you will be asked)
set -uo pipefail

ORG="${1:-}"
if [ -z "$ORG" ]; then
  printf "Azure DevOps organization name (e.g. contoso): "
  read -r ORG
fi
if [ -z "$ORG" ]; then echo "ERROR: organization is required."; exit 1; fi

NODE_MAJOR="24"   # Node Active LTS line. Bump only if this line reaches end of life.
INSTALL_DIR="$HOME/.claude-devops"
CLAUDE_DIR="$HOME/Library/Application Support/Claude"
CONFIG="$CLAUDE_DIR/claude_desktop_config.json"

echo "==> Setting up the Claude to Azure DevOps connection for org: $ORG"

ARCH_RAW="$(uname -m)"
if [ "$ARCH_RAW" = "arm64" ]; then ARCH="arm64"; else ARCH="x64"; fi

mkdir -p "$INSTALL_DIR"

NODE_DIR="$(find "$INSTALL_DIR" -maxdepth 1 -type d -name "node-v${NODE_MAJOR}*-darwin-${ARCH}" 2>/dev/null | head -1 || true)"
if [ -z "$NODE_DIR" ] || [ ! -x "$NODE_DIR/bin/node" ]; then
  echo "==> Downloading a private copy of Node.js (no admin needed)"
  LISTING="$(curl -fsSL "https://nodejs.org/dist/latest-v${NODE_MAJOR}.x/" || true)"
  if [ -z "$LISTING" ]; then echo "ERROR: could not reach nodejs.org."; exit 1; fi
  FILE="$(printf '%s' "$LISTING" | grep -oE "node-v${NODE_MAJOR}\.[0-9]+\.[0-9]+-darwin-${ARCH}\.tar\.gz" | head -1 || true)"
  if [ -z "$FILE" ]; then echo "ERROR: no Node download found (arch ${ARCH})."; exit 1; fi
  if ! curl -fsSL "https://nodejs.org/dist/latest-v${NODE_MAJOR}.x/${FILE}" -o "$INSTALL_DIR/node.tar.gz"; then echo "ERROR: download failed."; exit 1; fi
  tar -xzf "$INSTALL_DIR/node.tar.gz" -C "$INSTALL_DIR"
  rm -f "$INSTALL_DIR/node.tar.gz"
  NODE_DIR="$INSTALL_DIR/${FILE%.tar.gz}"
fi

NODE_BIN="$NODE_DIR/bin/node"
NPX_CLI="$NODE_DIR/lib/node_modules/npm/bin/npx-cli.js"
if [ ! -x "$NODE_BIN" ] || [ ! -f "$NPX_CLI" ]; then echo "ERROR: Node not set up correctly."; exit 1; fi
echo "==> Using Node at: $NODE_BIN"

mkdir -p "$CLAUDE_DIR"

"$NODE_BIN" -e '
const fs = require("fs");
const [cfgPath, nodeBin, npxCli, org] = process.argv.slice(1);
let cfg = {};
if (fs.existsSync(cfgPath)) {
  const raw = fs.readFileSync(cfgPath, "utf8").trim();
  if (raw) { try { cfg = JSON.parse(raw); } catch (e) { console.error("ERROR: existing Claude config is not valid JSON. Aborting."); process.exit(1); } }
  fs.copyFileSync(cfgPath, cfgPath + ".bak." + Date.now());
}
if (typeof cfg !== "object" || cfg === null || Array.isArray(cfg)) cfg = {};
if (!cfg.mcpServers || typeof cfg.mcpServers !== "object") cfg.mcpServers = {};
cfg.mcpServers.ado = { command: nodeBin, args: [npxCli, "-y", "@azure-devops/mcp", org] };
fs.writeFileSync(cfgPath, JSON.stringify(cfg, null, 2) + "\n");
console.log("==> Claude config updated: " + cfgPath);
' "$CONFIG" "$NODE_BIN" "$NPX_CLI" "$ORG"
RC=$?
[ $RC -ne 0 ] && { echo "ERROR: config update failed."; exit $RC; }

echo ""
echo "Done. Next steps:"
echo "  1. Quit Claude Desktop completely, then open it again."
echo "  2. Ask Claude: List my Azure DevOps projects."
echo "  3. A browser opens the first time. Sign in with your organization account."
echo ""
