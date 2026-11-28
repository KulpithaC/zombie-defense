# Phase notes

## Phase 0 — complete; stopped for code review

Implemented the Rojo project and `src/shared`, `src/server`, `src/client` layout,
central balance configuration, shared wave rules, persistent player data types and
fresh-table factory, temporary base ownership/session types, and server/client
startup scripts. Git was initialized locally. Source, documentation, tests, and
native snapshots are included in this repository; the Roblox game remains unpublished.
GitHub repository: [KulpithaC/zombie-defense](https://github.com/KulpithaC/zombie-defense).
ProfileStore's pinned import decision is in [dependencies.md](dependencies.md).

The project preserves unrelated service children and leaves Workspace outside its
sync tree. One-shot MCP import is generated from the Rojo project and checks exact
script contents. Continuous Rojo sync is documented in the README; the Studio Rojo
plugin has not been installed or verified. No gameplay, plot allocation, saving,
monetization, UI, or external assets are included in this phase.

Verification completed:

- Rojo 7.7.1 download matched the pinned upstream SHA-256 and reported its version.
- Both normal and test place builds succeeded; XML parsing succeeded.
- `python tools/verify-build.py` confirmed all seven game scripts and all eight test
  scripts have the correct paths, classes, and exact workspace source in the builds.
- The normal place excludes `Phase0Verification`.
- Node syntax check and PowerShell parser checks passed.
- After Studio restarted, the user provided `Place2` as the replacement target.
  Read-only inspection found an unpublished baseplate without scripts.
- User saved a native pre-edit backup: `places/phase-0-before.rbxl` (69,274 bytes).
  Its Roblox binary header was verified before importing code.
- MCP test sync imported and verified all 11 owned instances, including exact source.
- Studio Play executed **413 checks successfully**: boundaries through wave 120,
  wave 0, boss classification, invalid values, advancement, JSON-compatible player
  data, and player/session isolation. A separate server assertion confirmed the
  rollback results for 10/26/110/114 were exactly 0/20/100/110.
- Output contained server and client `phase-0-v1` readiness messages and the test
  success message, with no reported startup errors.
- Play was stopped, the temporary verification script removed, and the normal
  game sync verified all 10 owned instances. No test script remains in the edit place.
- User saved `phase-0-after.rbxl` (74,030 bytes), and accidentally overwrote
  `phase-0-before.rbxl` with the same current state. Both now have SHA-256
  `3ec7b079e7c188672b91c5ca7ff738d1982654f52eef68444253d9af1d7466a9`.
  The original pre-edit backup is no longer retained; it was an empty baseplate.
- Rojo syncback decoded the saved `phase-0-after.rbxl` into an isolated ignored
  `build/snapshot-verification/` directory. All seven extracted script sources
  match workspace files exactly. The live Edit place also has the seven correct
  production scripts and no verification script. Native snapshots were not modified
  by this inspection. Rojo warned about an unsupported Terrain metadata property;
  this did not prevent extraction and verification of game source.

- User reopened `places/phase-0-after.rbxl` in Studio. MCP discovered the new
  session by that filename. Read-only checks confirmed all seven saved script
  sources/classes match the workspace, the four original Workspace children remain,
  and the temporary verification script is absent.
- Play in the reopened snapshot emitted both server and client `phase-0-v1`
  startup messages without errors. Server readiness and the enabled client
  bootstrap were independently verified. Play was stopped, returning to Edit mode.

All Phase 0 acceptance checks passed. Windows prevented the automation process
from focusing Studio, so native Save As and Open from File were performed by the
user. The unsuccessful desktop helper was removed from the project.

The user subsequently approved Phase 1 and confirmed private bases, the 3×4 grid,
and loss when the core runs out of HP.

## Phase 1 — complete; stopped for code review

Implemented four graybox plots in one map, each with twelve numbered placement
slots, five ordered enemy waypoints, route arrows, a core, and an assigned spawn.
All geometry is generated from `GameConfig` and `PlotLayout`; the owned map model
can be rebuilt in Edit mode and is generated automatically in a fresh code-only
build. Original Workspace objects remain intact. The native Phase 0 snapshot was
copied to `places/phase-1-before.rbxl` before editing.

The server allocates one plot per player, rejects foreign placement slots, creates
independent temporary sessions, and releases and clears runtime objects on leave.
Full servers queue players until a base is available. Plot IDs stay outside the
persistent data schema. Collision groups prevent characters from blocking one
another and future enemies/towers. Enemy/tower factories must use the exported
groups when implemented in later phases.

The client outlines its own base, fits the overview camera to the viewport, and
provides a 80×48 pixel button to switch to walking and back. The compact guide uses
CoreUISafeInsets. Mobile visual checks led to correcting an inset that placed the
guide above the viewport and rotating the slot numbers for the final camera angle.

Verification completed:

- Normal and test Rojo builds contain exactly 13 and 15 scripts respectively;
  classes, paths, and complete source match workspace files. Production excludes
  both verification scripts.
- Phase 0 regression verification passed **413 checks**.
- Phase 1 normal Play verification passed **412 checks**, including four plot
  layouts, all slot bounds and lane separation, unobstructed corridor blockcasts,
  camera fits for desktop and both phone orientations, actual character collision
  groups and spawn assignment, and a cloned humanoid walking all route segments.
- A real Studio multiplayer run passed **424 checks** with two players in separate
  bases, independent session HP, disconnect cleanup, preservation of the remaining
  player's ownership, and a replacement player reusing the freed plot with fresh HP.
- Samsung Galaxy A06 landscape (705×338 viewport) and portrait (359×718) both show
  the entire base. Guide text fits, the panel stays inside the safe area, and the
  button meets the 48 pixel touch-target minimum. Screenshots were inspected.
- On desktop, actual MCP mouse clicks switched the camera from overview to Custom
  walking mode and back to Scriptable overview. Mobile input injection did not
  deliver input in this Studio session; physical tapping remains a user review check.
- Studio console showed the expected server/client `phase-1-v1` readiness and
  successful verification messages without startup errors.
- Temporary verification scripts were removed and all 13 live production sources
  were checked against the workspace. A production-only Play run emitted clean
  readiness messages; plot owner, full HP, respawn point, revision, and the waiting
  guide's text fit were checked. Device simulation was stopped and Studio returned
  to Edit mode.

- User saved the new native `places/phase-1-after.rbxl` snapshot (91,919 bytes),
  SHA-256 `9d5a59d1bf9066aef2265726509f4fe9392d6409b9427a85d32e7a8b7a9b0cb6`.
  Rojo syncback decoded this actual file into an isolated ignored build directory.
  All 13 extracted source files match the workspace exactly. A Rojo XML roundtrip
  of the extracted map verified four plot models, 48 numbered slot Parts, 20
  waypoints, four cores and assigned SpawnLocations, and empty runtime object
  folders. The Terrain metadata warning is the same unsupported-property warning
  observed in Phase 0; source and managed-map extraction completed successfully.
- Read-only live Edit checks also verified the exact production sources, map
  structure, preserved original Workspace objects, and absence of both temporary
  verification scripts. Snapshot inspection did not modify the saved file.

All Phase 1 acceptance checks passed. Windows cannot reliably focus Studio for
native Save As, so the user performed that step. This phase was committed and pushed
as `8660ea9` before the user authorized Phase 2.

## Phase 2 — complete; commit and push authorized

Added one starter machine-gun tower in slot 05, server-simulated graybox zombies,
bounded automatic spawning, server targeting/damage/death, repeated attacks on the
core, and a separate synchronous wave state machine for each leased plot. Wave 0
starts automatically, cleared waves advance after two seconds, and defeat clears
enemies/projectiles, restores HP, and restarts the exact rollback wave after three
seconds. Heavy nonzero decade waves have more/larger enemies with extra HP and core
damage. The original tower instance and metadata survive combat rollback.

The HUD reuses the compact safe-area guide to show wave, HP, remaining enemies,
heavy waves, and recovery countdowns. Remaining includes pending spawns. The camera
keeps its Focus on the base. Server-owned shot events go only to the base owner;
client tracers are capped and expire quickly, and built-in Roblox sounds provide
quiet prototype feedback. There is no client-to-server damage handler.

`PlotService` now calls combat assignment/release handlers synchronously, so an old
runtime stops before a freed plot is reassigned. Leaving clears combat attributes
and runtime objects; the replacement starts with a fresh wave-0 session and tower.
No purchasing, merging, Coins rewards, player gun, or persistence was added.

Verification completed:

- `places/phase-2-before.rbxl` preserves the verified Phase 1 native snapshot,
  SHA-256 `9d5a59d1bf9066aef2265726509f4fe9392d6409b9427a85d32e7a8b7a9b0cb6`.
- Normal/test Rojo builds have 19/22 exact source files and production excludes
  verification scripts. Workspace whitespace checks pass.
- Phase 0 and Phase 1 regressions passed **413** and **412 checks** in normal Play.
- Phase 2 normal Play passed **93 checks**: natural consecutive wave victories,
  server tower fire, pending-spawn victory gating, duplicate/stale enemy damage,
  invalid damage rejection, HP recovery, preserved tower metadata, natural enemy
  movement/core destruction, spawn capacity, stopped-runtime cleanup, and exact
  0/10/26/110/114 rollback and restart behavior.
- A real two-player Studio multiplayer test passed **126 checks**. Actual bases
  advanced automatically; forcing losses at 10/26/110/114 restarted 0/20/100/110,
  cleared combat objects, retained the tower, and did not change the other base's
  wave/HP/generation. Departure stopped the old runtime; a replacement reused the
  plot with one fresh starter and wave 0.
- Initial background Studio captures showed a white 3D scene while HUD and server
  tests remained active. After the user brought Studio to the foreground, map and
  gameplay rendering returned. This was not a combat startup error.
- Mobile safe-area/text assertions passed for the Samsung Galaxy A06 landscape
  and portrait viewports (705×338 and 359×718). The final guide remains 320×64 with
  an 80×48 camera button. Heavy wave 110, defeated recovery at 100, cleared-wave
  recovery, low HP, and 20 remaining enemies all fit the compact HUD.
- All three verification scripts were removed. Exact live production source checks
  passed for 19 scripts; the Edit map contains no runtime towers/enemies/projectiles
  and retains the original Workspace objects. A production-only Play emitted clean
  server/client readiness messages. Observed owner-directed shot events created real
  client tracers, respected their cap, expired on time, and used a loaded engine sound.

- User saved `places/phase-2-after.rbxl` (96,749 bytes), SHA-256
  `9fd639ec0308df620e7af528687bef8a96f150e217dc59cd0f7ec4d08f90efd9`.
  Isolated Rojo syncback of that actual saved file confirmed all 19 sources exactly
  match the workspace. XML roundtrip inspection confirmed four plots, 48 slots,
  20 waypoints, cores/spawns, and empty runtime combat folders. The same unsupported
  Terrain metadata warning from prior phases did not prevent source/map extraction;
  the original native snapshot was not modified.
- With Studio visible, final foreground screenshots in both phone orientations
  showed the complete base, numbered slots, starter tower, moving zombies, shots,
  and the compact HUD. Safe-area and text-fit checks passed in both orientations.
  The mobile MCP mouse-injection attempt was rejected by CoreGUI and did not reach
  the button; physical tapping remains part of user play review. The button's
  desktop switching behavior was verified in prior phases and Phase 2 diagnostics.
- Play was stopped and device simulation reset to default. Final read-only Edit
  verification passed for all production sources and the complete clean map,
  with no verification scripts or runtime combat objects left in the saved setup.

All Phase 2 acceptance checks passed. Balance and prototype audio still need user
play feedback. The user authorized committing and pushing this phase. Stop here;
Phase 3 has not started.

## Phase 3 — Coins and tower management

Phase 3 is ready for the pre-Phase 4 playtest. The starter machine gun earns
10 Coins per kill. A level 1 machine gun costs 30 Coins and is bought directly
into a free slot. Select a tower and then a destination to move it or merge
matching towers at that destination. Level 5 is the cap. Armor, barrel, tracer,
range, damage, and fire cadence change with level. These balance values are
provisional. Coins and tower records survive wave defeat within the current
session. Cross-session storage is scheduled for Phase 5.

### Verification

- Roblox Studio MCP, live desktop Play. From kill rewards, bought into slot 01,
  moved to slot 09 with the same tower, then merged into slot 05 at level 2.
  Studio reported `Tower moved` and `Merged to level 2` in the HUD.
- Roblox Studio MCP, emulated touch Play. The input probe confirmed
  `TouchTapInWorld`. Bought into slot 01 and tapped two occupied slots to merge
  to level 2. Checked the compact landscape HUD at a 705 × 338 viewport with
  `CoreUISafeInsets` and device-area clipping. Restored the default Studio
  viewport. Physical device input remains for playtest review.
- Studio rejected a replayed purchase sequence aimed at a different vacant
  slot. The Phase 3 server fixtures also verified one-time kill rewards,
  insufficient funds, foreign tower IDs, invalid slot input, stale destination,
  move identity, mismatched type and level, full-board feedback, upgrades
  through level 5, and rejection at the cap.
- In the same fixed-step Studio combat comparison, a single starter in slot 05
  lost at wave 10. A single merged level 5 in the same slot cleared wave 20 and
  reached wave 21. The level ladder used controlled fixtures. The live input
  tests used earned Coins.
- Solo regression checks in Studio passed for Phase 0 (413), Phase 1 (412),
  Phase 2 (93), and Phase 3. Rojo source checks matched 21 production scripts
  and 25 verification-build scripts.
- Production snapshot opened in Studio with 21 exact script sources, four
  plots, 48 slots, 20 waypoints, and empty runtime folders. The snapshot
  excludes verification scripts. After local save, Play started both sides
  on `phase-3-v1`, and the starter earned 30 Coins by wave 1.

### Snapshots

- [Before](../places/phase-3-before.rbxl) is a byte-for-byte copy of the
  verified Phase 2 snapshot (96,749 bytes).
  SHA-256 `9FD639EC0308DF620E7AF528687BEF8A96F150E217DC59CD0F7EC4D08F90EFD9`.
- [After](../places/phase-3-after.rbxl) was assembled from the extracted
  Phase 2 place tree and current production sources, then opened, verified
  and saved locally through Studio MCP (90,499 bytes).
  SHA-256 `8D3722AEAC01C8926FABA007BA9F9636729B33E711E6B03887746ABDEE803904`.

Open the after snapshot and press Play to review the economy, merge tradeoffs,
and tower placement during waves 0–20.

## Phase 4 — Tower roles and progression

Phase 3 passed user review. Phase 4 adds three buyable tower roles and mixed
enemy waves. Machine Gun costs 30 Coins, Bomb costs 45, and Ice costs 40.
Runners begin in wave 2, tanks in wave 4, and every positive multiple of ten
starts with one boss. Standard and runner kills earn 10 Coins, tanks earn
20, and bosses earn 80. Kill earnings carry through defeat, including the
kills made on an attempt that fails. The economy favors an early level 2
merge and gives players a way to buy stronger towers during repeated attempts.

Clear wave 9 to unlock level 3 purchases at 3.5 times the level 1 price,
rounded up. The highest cleared wave and unlock survive defeat in the
current session. Level stats grow separately from models, which change at
levels 1, 3, and 5. Ice reduces normal movement to 55% for 1.2 seconds.
A boss moves at 82% speed for up to 0.6 seconds per application, with a
1.8-second interval between applications. Multiple Ice towers share that
resistance window for each boss.

### Verification

- Studio MCP emulated-touch Play used earned Coins to place Bomb and Ice,
  merge two Bomb towers to level 2, clear wave 9, defeat the wave 10 boss,
  and buy a level 3 machine gun directly in slot 02. Observed wave 12
  with the purchased tower on the board. Checked the shop at a 705 by 338
  landscape viewport and returned Studio to its default viewport.
- Studio MCP desktop Play bought and placed Ice with the mouse.
- Phase 4 fixtures verified faster runners, higher-health tanks, one boss
  per decade wave, single-target fire, splash boundaries, measured slow
  and full-speed recovery during boss resistance, one-time bounty,
  locked or invalid direct purchases, and unlock retention through defeat.
  A level 3 purchase used earned fixture bounties after a rollback.
- Studio solo checks passed for Phase 0 (415), Phase 1 (412), Phase 2 (93),
  Phase 3 (starter reached wave 10, level 5 reached wave 21), and Phase 4.
  Rojo verified 21 production script sources and 26 verification sources.
- Verified the production place before local MCP save. It contained 21
  exact sources, four plots, 48 slots, 20 waypoints, and empty runtime
  folders. The production place excludes verification scripts. After saving,
  a fresh Play reached wave 1 with 30 Coins, the two new shop cards, and
  normal server and client startup on `phase-4-v1`.

### Snapshots

- [Before](../places/phase-4-before.rbxl) is a byte-for-byte copy of the
  reviewed Phase 3 snapshot.
  SHA-256 `8D3722AEAC01C8926FABA007BA9F9636729B33E711E6B03887746ABDEE803904`.
- [After](../places/phase-4-after.rbxl) was synced and saved locally
  through Studio MCP.
  SHA-256 `A64379444EE5EDFBFB6361771244B10C455738B4861D1695E5C2634FA8517BB9`.

Phase 4 is ready for playtest. Phase 5 covers persistent profiles and
multiplayer verification.

## Phase 5 — Persistent profiles and multiplayer

A plot is assigned after a valid profile session loads. Coins, tower IDs,
types, levels and slots, upgrade levels, and the highest cleared wave are
stored together. The direct-buy unlock derives from the highest clear.
Clearing a decade boss advances the resume checkpoint to that decade.
Defeat records the rollback wave independently of the all-time record.
Rejoin starts a fresh wave at the checkpoint with full base HP.

ProfileStore owns autosave and shutdown handling. Studio uses its separate
mock store. The Studio-only compatibility patch forwards cancellation
options through the pinned mock method. See [dependencies](dependencies.md)
for the upstream version and license.

### Verification

- Studio MCP Solo Play passed Phase 0 (416 checks), Phase 1 (412), Phase 2
  (93), and the Phase 3–5 fixtures. Phase 5 bought, merged and moved a
  tower, reopened its stored profile, remounted the same ID and level
  in the saved slot, and restored Coins and weapon upgrade. A rollback
  lowered the resume wave while preserving the highest clear.
- A cancelled mock load returned no profile and left the stored Coins
  and tower unchanged. A second concurrent load of an active mock key
  was rejected. A malformed legacy payload was rejected without replacing
  its contents. Schema 1 migrated to checkpoint 0.
- Studio MCP `ExecuteMultiplayerTestAsync` with two players returned
  `passed: true`. It verified separate profiles and bases, rapid release and
  reopening of the same player's profile, and a real player departure
  that saved the correct balance and purchase without affecting the
  other player.
- Rojo verified 23 production and 29 test script sources. The local
  production snapshot was checked in Studio before saving and contains
  four plots, 48 slots, 20 waypoints, and empty runtime folders.
- Studio mock data lives in one test server. Actual DataStore persistence,
  autosave on a published server, and cross-server handoff require a
  published test experience with real DataStore access.

### Snapshots

- [Before](../places/phase-5-before.rbxl) matches the Phase 4 after-place.
  SHA-256 `A64379444EE5EDFBFB6361771244B10C455738B4861D1695E5C2634FA8517BB9`.
- [After](../places/phase-5-after.rbxl) was saved locally through Studio MCP.
  SHA-256 `DD24195A2981E8D0C7A30B1C9B4F4FC04665FA1A646CC179E624FBED4F7D0B46`.

## Phase 6 — Player weapon and live HUD

Phase 5 was committed as `3304d38`. Phase 6 adds a player weapon with six
rounds, a 0.65-second shot interval, a 1.8-second reload, and three paid
upgrades (90, 180, and 320 Coins). A maximum-level weapon deals 11 damage
per hit with a reload break. The starter tower deals 12 damage per shot
and continues to fire automatically at a faster cadence.

Select Aim or press F, then click or tap a zombie in your base. Reload
or R refills the magazine. Select Board to manage towers. Selecting a
tower displays its level, damage and range, plus a contextual Merge
button. The original select-source-and-destination flow still works.

### Verification

- In Studio MCP, desktop clicks fired a round, reloaded, upgraded the
  weapon using earned Coins, and merged two towers into level 2.
- iPhone 17 Pro landscape simulation (874 by 402 device preset, 750 by
  381 viewport) fired with a world tap, reloaded, upgraded, and used the
  contextual Merge button. Checked the HUD against the slot grid and
  on-screen movement and jump controls. Restored the default viewport.
- The Phase 6 server fixture rejected a fake model, foreign container,
  stale character reference, blocked line of sight, excess range, shot
  cooldown, empty magazine, reload-period shot and repeat upgrade.
  It checked server-calculated damage and the exact upgrade cost.
- In live Studio Play a character died and respawned while the same
  level 2 tower ID and upgraded weapon remained. The magazine reset to 6.
- Phase 0–6 solo regression checks passed. Rojo matched 25 production
  sources and 32 verification sources. The saved production place
  excludes test scripts and contains four plots, 48 slots and 20 waypoints.

### Snapshots

- [Before](../places/phase-6-before.rbxl) matches the Phase 5 after-place.
  SHA-256 `DD24195A2981E8D0C7A30B1C9B4F4FC04665FA1A646CC179E624FBED4F7D0B46`.
- [After](../places/phase-6-after.rbxl) was saved locally via Studio MCP.
  SHA-256 `05CAAFA017D21031FAE39B786CEB892AEA708D7C3BE51D972937B806C52C7DF7`.
