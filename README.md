# mcp-ado-connect

Connect any MCP-capable AI client to Azure DevOps Boards, so the assistant can read and update your work items and boards directly in chat. It uses the official Microsoft Azure DevOps MCP server, which is a standard MCP server, so it is not specific to one assistant.

Every option below:
- uses **your own account and your own permissions** (the assistant can only do what you can already do),
- installs **nothing** on Azure DevOps itself,
- runs the assistant's own confirmation step before any change.

Replace `<your-org>` everywhere with your Azure DevOps organization name (the part after `dev.azure.com/`).

## Which option do I use?

There are two ways to connect, by transport:

- **Remote (HTTPS URL)** works with clients that accept a remote MCP server: ChatGPT (Developer Mode), Perplexity, Claude, and others. Nothing to install.
- **Local (stdio)** works with clients that launch a local process: Claude Desktop, Claude Code, Cursor, VS Code, Cline, Windsurf, Zed, LM Studio, and Codex CLI. Use the one-time script (auto-configures Claude Desktop) or the snippets in `examples/`.

ChatGPT note: it supports remote MCP only, so use the URL option, not the local script.

## Option A: Remote URL (no install)

Add this MCP server address in your client:
```
https://mcp.dev.azure.com/<your-org>
```
Sign in with your organization account when prompted.

If your account shows that an administrator must approve it, this option is blocked for you. Use Option B with a Personal Access Token. There is no way around that approval.

## Option B: Local (stdio)

You need the client installed, plus Node.js available (the script below provides a private Node so you do not need admin rights).

### Claude Desktop, one-time script

You need the **Claude Desktop app** installed first.

macOS:
```bash
bash setup-mac.command <your-org>
```
Or double-click `setup-mac.command` and enter the organization when asked.

Windows:
```powershell
powershell -ExecutionPolicy Bypass -File setup-windows.ps1 -Org <your-org>
```

Then quit Claude Desktop completely and open it again. The first time, a browser opens for sign-in.

### Other local clients (manual)

Use the snippets in [`examples/`](examples/):

- **JSON clients** (Claude Desktop, Cursor, LM Studio): `examples/mcp-json-clients.json`. Paste the `mcpServers` block into the client's MCP config file:
  - Claude Desktop: `~/Library/Application Support/Claude/claude_desktop_config.json` (macOS), `%APPDATA%\Claude\claude_desktop_config.json` (Windows)
  - Cursor: `~/.cursor/mcp.json`
  - LM Studio: `~/.lmstudio/mcp.json` (macOS/Linux), `%USERPROFILE%\.lmstudio\mcp.json` (Windows)
- **Codex CLI**: `examples/codex-config.toml`, merged into `~/.codex/config.toml`. Or run `codex mcp add ado -- npx -y @azure-devops/mcp <your-org>`.
- **VS Code**: supports MCP via its own configuration. Use the same command (`npx -y @azure-devops/mcp <your-org>`) per the VS Code MCP docs.

## Check it worked

Ask the assistant: "List my Azure DevOps projects." If your projects appear, you are connected. You can then ask for your open work items, move an item to In Progress, or add a comment. The assistant shows what it will change before editing.

## If sign-in needs admin approval (PAT fallback)

1. Create a token at `https://dev.azure.com/<your-org>/_usersSettings/tokens` with **Work Items (Read and Write)** scope and a short expiry.
2. Provide it to the client as an environment variable on the `ado` server entry:
   - JSON clients: add `"env": { "AZURE_DEVOPS_PAT": "your-token" }` to the `ado` block.
   - Codex: add `[mcp_servers.ado.env]` with `AZURE_DEVOPS_PAT = "your-token"`.
3. Restart the client and try again. Keep the token private and renew it when it expires.

## Notes and gotchas

- **Node/npx must be on PATH.** Local clients spawn `npx`. GUI apps on macOS do not inherit your shell PATH, so you may need the absolute path to `npx`/`node` in `command`. The macOS script handles this for Claude Desktop by installing a private Node and writing its absolute path.
- **Small local models.** The server exposes a large tool set. A small local model (for example in LM Studio) may struggle to pick the right tool and can hit context overflows. Limiting which tool groups the server exposes helps.
- **What the script creates.** A private Node copy in your user folder (`~/.claude-devops` or `%USERPROFILE%\.claude-devops`, safe to delete) and an `ado` entry in your Claude config. Existing entries are preserved and a timestamped backup is written each run.

## License

MIT
