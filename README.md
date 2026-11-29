# Zombie Defense workspace

Game development plan: [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md). Implementation proceeds one phase at a time.

The Containment Outpost map is ready for Phase 8 review. Open [phase-8-aim.rbxl](places/phase-8-aim.rbxl)
in Studio and press Play. See the [phase notes](docs/phase-notes.md) for test results.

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

Outputs are `build/phase-8.rbxlx` and `build/phase-8-tests.rbxlx`. The server generates
the Containment Outpost map at startup; saved Studio map snapshots belong in `places/`.
Tests are excluded from the normal build. Play in the test place should print
foundation startup messages and Phase 0 through Phase 7 verification results.
Allow approximately 30 seconds for the live automatic-wave test. The normal test
also verifies a humanoid walking the route and isolated combat simulations.
For the real multiplayer combat lifecycle test, execute this in Studio MCP Edit mode:

```lua
return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, {
    Phase = "Phase2Multiplayer"
})
```

Use the test place only: this test forces losses in the first player's base, then
disconnects that test player and adds a replacement to verify cleanup and reuse.
The Phase 1 lifecycle test remains available with `Phase = "Phase1Multiplayer"`.

Press Play in the normal game to try combat. Your base receives one machine-gun
tower in slot 05 and starts wave 0 automatically. `LEFT` includes enemies still
waiting to spawn. Cleared waves advance after two seconds; defeat restores core HP
and starts the exact rollback wave after three seconds. Heavy waves are marked in
the HUD as boss waves. Runners enter at wave 2 and tanks at wave 4. A boss
leads waves 10, 20, and subsequent multiples of ten. The default camera looks from behind the player toward the breach across the
core and the two tower banks. The Walk button switches camera mode. Walk across the paved roads and marked crossings to explore the other
sectors. Colored traces mark tower fire and impacts. Floating labels show
Coins earned, core hits, and tower merges on your base.

Select a shop card and point at a free pad to preview the tower.
Click the pad to buy and place it. On touch, tap once to preview and
tap the same pad again to buy. Machine guns
cost 30 Coins and fire rapidly at one target, Bomb costs 45 Coins and hits
groups, and Ice costs 40 Coins and slows movement. Bosses resist Ice and
regain full speed between slows. Select an occupied slot and then a
destination to move or merge. Matching towers merge at the destination
through level 5.

Standard and runner kills earn 10 Coins, tanks earn 20, and bosses earn 80.
Clear wave 9 to unlock direct level 3 purchases. Use the shop's level button
to switch between levels 1 and 3. The unlock, Coins, and towers carry through defeat and are saved in one
profile. Rejoining starts at the saved decade checkpoint with full base HP and a
fresh enemy wave. Studio uses an in-memory ProfileStore mock. To test profile
round trips and two-player isolation in Studio, open the verification place
and execute this in Edit mode via MCP:

```lua
return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, {
    Phase = "Phase5Multiplayer"
})
```

The Studio mock shares data across profile sessions in a single test server.
Published servers use the live DataStore.

Equip **Sidearm** from the Roblox hotbar to use the starter weapon. Click or tap
in the world to fire in that direction. Press **R** or tap the ammo counter in the
bottom right to reload. Walk to the **Armory** counter left of your rally
pad to open the shop automatically. Compare damage, magazine size, and
fire rate for all five weapons, then buy the next tier with Coins. Select
a tower to see its stats, then select a matching
tower to merge.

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
Studio caches required modules. After a test import, remove
`ServerScriptService.Phase0Verification` through `Phase7Verification` before saving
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
