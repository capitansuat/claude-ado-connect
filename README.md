# claude-ado-connect

Connect the Claude Desktop app to Azure DevOps Boards so Claude can read and update your work items and boards directly in chat. Uses the official Microsoft Azure DevOps MCP server.

Both options below:
- use **your own account and your own permissions** (Claude can only do what you can already do),
- install **nothing** on Azure DevOps itself,
- ask you to confirm before any change is made.

Replace `<your-org>` everywhere with your Azure DevOps organization name (the part after `dev.azure.com/`).

## Option A: No install (try this first)

Some Claude plans let you add a connector by URL.

1. Open Claude settings and look for **Connectors** (or **Custom connectors**).
2. Add a connector with this address:
   ```
   https://mcp.dev.azure.com/<your-org>
   ```
3. Sign in with your organization account when prompted.

If your account shows that an administrator must approve it, this option is blocked for you. Use Option B. There is no way around that approval.

## Option B: One-time script (works on locked-down machines)

This downloads a small private copy of Node into your own user folder. It needs **no admin rights** and changes nothing system wide.

You need the **Claude Desktop app** installed first (the app, not the website).

### macOS

```bash
bash setup-mac.command <your-org>
```
Or double-click `setup-mac.command` and enter the organization when asked. If macOS blocks it, open Terminal, type `bash ` (with a space), drag the file in, add your org, and press Enter.

### Windows

```powershell
powershell -ExecutionPolicy Bypass -File setup-windows.ps1 -Org <your-org>
```
If you omit `-Org`, the script asks for it.

### After running (both)

1. Quit Claude Desktop completely, then open it again.
2. The first time you use a DevOps feature, a browser opens. Sign in with your organization account.

## Check it worked

Ask Claude:

> List my Azure DevOps projects.

If your projects appear, you are connected. You can then ask things like "show my open work items", "move task 12345 to In Progress", or "add a comment to work item 67890". Claude shows what it will change and waits for your confirmation before editing anything.

## If sign-in needs admin approval

Use a Personal Access Token instead of browser sign-in:

1. Create a token at `https://dev.azure.com/<your-org>/_usersSettings/tokens` with **Work Items (Read and Write)** scope and a short expiry, then copy it.
2. Open your Claude config:
   - macOS: `~/Library/Application Support/Claude/claude_desktop_config.json`
   - Windows: `%APPDATA%\Claude\claude_desktop_config.json`
3. Add an `env` block to the `ado` entry:
   ```json
   "ado": {
     "command": "...leave as installed...",
     "args": ["...leave as installed..."],
     "env": { "AZURE_DEVOPS_PAT": "paste-your-token-here" }
   }
   ```
4. Save, restart Claude, try again. Keep the token private and renew it when it expires.

## What gets created

- A private Node copy in your user folder (`~/.claude-devops` or `%USERPROFILE%\.claude-devops`). Safe to delete to undo.
- An `ado` entry in your Claude config. Existing Claude tools are left untouched, and a timestamped backup of the config is made each run.

## How it works

The script resolves the latest Node 24 LTS, unpacks it into your user folder, and points the Claude config at that Node by absolute path (so it works even though GUI apps on macOS do not inherit your shell PATH). The MCP server itself is fetched on demand via `npx @azure-devops/mcp`.

## License

MIT
