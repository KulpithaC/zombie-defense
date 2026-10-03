# Zombie Defense workspace

Game development plan: [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md). Implementation proceeds one phase at a time.

Phase 1 implements four private graybox bases, twelve numbered slots per base,
an enemy route, server-owned plot allocation and cleanup, and a mobile-safe base
overview with a walking-camera toggle. See [phase notes](docs/phase-notes.md)
for verification and snapshot status. Stop for code review before Phase 2.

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

Outputs are `build/phase-1.rbxlx` and `build/phase-1-tests.rbxlx`. The server generates
the graybox map at startup; saved Studio map snapshots belong in `places/`.
Tests are excluded from the normal build. Play in the test place should print
foundation startup messages and both Phase 0 and Phase 1 verification results.
The normal Play test covers a spawned player and a humanoid walking the route.
For the real multiplayer lifecycle test, execute this in Studio MCP Edit mode:

```lua
return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, {
    Phase = "Phase1Multiplayer"
})
```

Use the test place only: this test intentionally disconnects its first test player
and adds a replacement to verify release, cleanup, and reuse.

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

Both approaches keep source in `src/` authoritative. The sync tree preserves
unknown service children. Map code owns only `Workspace.ZombieDefenseMap` with
its `ManagedBy` attribute; unrelated Workspace children remain intact. To preview
the map in Edit mode after importing code into a fresh Studio session, execute:

```lua
require(game.ServerScriptService.ZombieMergeServer.Graybox).build()
```

Reopen Studio after changing a module already required in Edit mode, because
Studio caches required modules. After a test import, remove both
`ServerScriptService.Phase0Verification` and `Phase1Verification` before saving
a production snapshot. Avoid running both sync approaches concurrently.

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
