# Zombie Defense workspace

Game development plan: [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md). Implementation proceeds one phase at a time.

Phase 0 is complete and verified in Studio, including the reopened saved snapshot.
Implementation is stopped for code review. See [phase notes](docs/phase-notes.md)
for verification status and the review gate before Phase 1.

## Build and sync game code

Install the pinned, checksum-verified Rojo CLI into this workspace:

```powershell
powershell -NoProfile -File .\tools\install-rojo.ps1
```

Build the game foundation or its separate verification place:

```powershell
powershell -NoProfile -File .\tools\build.ps1
powershell -NoProfile -File .\tools\build.ps1 -Tests
python .\tools\verify-build.py
```

Outputs are `build/phase-0.rbxlx` and `build/phase-0-tests.rbxlx`. These are code-only
places; saved Studio map snapshots belong in `places/`. Tests are excluded from the
normal game build. Opening the test place and pressing Play should print both
foundation startup messages and the Phase 0 verification result.

For continuous sync, install the matching Studio plugin using
`.\.tools\rojo-7.7.1\rojo.exe plugin install`, restart Studio, run
`.\.tools\rojo-7.7.1\rojo.exe serve default.project.json`, and connect through Rojo's
Studio toolbar. See the [official Rojo installation guide](https://rojo.space/docs/v7/getting-started/installation/).

For a one-shot MCP sync, the build helper also generates `build/studio-sync.luau`
(`studio-sync-tests.luau` for tests). After saving a native Studio backup, execute
the generated script using Studio MCP `execute_luau` in Edit mode. It imports only
the project's named code folders, checks class conflicts, and verifies exact source
contents. It preserves unrelated instances. This helper is additive: use Rojo for
file deletions/renames, or remove obsolete owned instances explicitly after review.

Both approaches keep source in `src/` authoritative. The project leaves unknown
instances in services untouched and does not manage Workspace or map geometry.
After running the test import, remove `ServerScriptService.Phase0Verification`
before saving a game snapshot. Avoid running both sync approaches concurrently.

This workspace uses Roblox Studio's official built-in MCP server. No third-party Roblox plugin, Node package, or API key is needed for the MCP connection itself.

## First connection

1. Open Roblox Studio and sign in with your Roblox account.
2. Open or create a place (Baseplate is enough for a connection test).
3. Open **Assistant > ... > Manage MCP Servers** and enable **Enable Studio as MCP server**.
4. Restart the Codex client with this workspace open. The project must be trusted for `.codex/config.toml` to load.
5. Ask the AI to list connected Studio instances. Studio should show a green connected-client indicator.

For VS Code, `.vscode/mcp.json` contains the same connection. Use **MCP: List Servers** from the Command Palette, select **Roblox_Studio**, and start it. Actual AI access depends on the AI extension you use.

## Check installation

From this folder in PowerShell:

```powershell
powershell -NoProfile -File .\tools\check-setup.ps1
```

The script checks installation and the launcher file, not a live MCP handshake.

To check the MCP handshake and discover connected Studio sessions (read-only):

```powershell
node .\tools\check-mcp.cjs
```

## Save work

Save local Studio places into `places/` as `.rbxl` or `.rbxlx`. Make a separate saved copy before large AI edits. The initial setup does not create or publish a game.

## Official references

- [Studio setup](https://create.roblox.com/docs/studio/setup)
- [Studio MCP](https://create.roblox.com/docs/studio/mcp)
- [Codex MCP configuration](https://developers.openai.com/codex/mcp)
- [Paid random items policy](https://create.roblox.com/docs/production/monetization/paid-random-items)
