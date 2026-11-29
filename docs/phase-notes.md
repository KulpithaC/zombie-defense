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


## Phase 7 ? Visual polish, audio, balance, and performance

### Changes

- Added industrial surfaces, entry gate lamps, lane edging and a lit core.
  Turrets have metal housings and colored muzzles, and the boss has a glowing
  crown and shoulder armor. See the [asset inventory](../assets/README.md)
  for the original geometry, built-in materials and installed audio references.
- Tower and weapon hits have brief client-side traces and impacts. The owner
  sees floating Coins, merge confirmation and core-hit callouts. Four reusable
  sound voices have separate playback limits. A client keeps at most 12 shot
  parts and eight markers, with short lifetimes and cleanup on plot changes.
- Combat sends effect batches only to owners on simulation ticks, with up to
  64 queued effects per base. Coin feedback combines kills from one tick.
  Stationary enemies skip pivot writes, towers without a target retry after
  0.2 seconds, and tower damage publishes the HUD once at the end of the tick.
- Each base allows 12 towers, 12 active enemies and up to 20 enemy spawns per
  wave. Health scaling plateaus at wave 120. Tower upgrades top out at level 5.
  Wave and wallet arithmetic saturates at the existing saved-data limit
  (9,007,199,254,740,989).

### Studio MCP verification

- Rojo matched all 25 production sources and 33 verification sources. Solo
  Play passed Phase 0?7 regression checks. An initial Phase 7 test assumed
  all 48 enemies would be alive simultaneously. The working towers reduced
  the peak to 44, so the load test now checks a heavy-load floor and enforces
  the 12-enemy ceiling on every base on every tick.
- The deterministic farm started with a fresh wallet and one starter tower.
  It cleared wave 9 and lost at wave 10 after 122.5 seconds of simulation,
  restarting at wave 0 with 600 Coins. Buying level 1 Machine Gun, Bomb and
  Ice towers and a level 3 Machine Gun cost 220 Coins. The upgraded board
  cleared boss 10 another 92.2 seconds later and boss 20 after another 150.1
  seconds. It reached checkpoint 20 with 2,500 Coins and 100 core HP. These
  timings are simulation time and purchases follow a scripted policy.
- A server-side fixture exercised four full boards at wave 120 across
  2,560 ticks, with 48 towers and 44 simultaneous enemies at peak. Stepping
  all four bases took 0.190 ms at p50, 0.868 ms at p95, and 1.958 ms at max
  on the development desktop. All eight stop/restart cycles removed runtime
  enemies and projectiles while retaining the board.
- Rendered Solo Play ran for 85.0 seconds at the wave-120 starting load,
  using one player-owned base and three synthetic bases in Workspace.
  There were 850 server samples and 42 simultaneous enemies at peak. The
  client observed 529 tracers, 529 impacts, 13 Coin callouts and one merge
  callout, with four loaded audio voices. It peaked at 10 shot parts and
  three markers. The three synthetic bases had zero runtime objects after
  teardown, and the player base had zero remaining enemies and projectiles.
  The client ended with zero shot parts and markers. The console recorded no
  game errors. The local Studio sample included time in the background and
  measured 68.0 ms at p95 over 1,574 frames, so it is an observed Studio
  figure rather than a target-device performance result.
- An initial visual check showed overlapping core-hit callouts under repeated
  attacks. The callout was shifted to the side of the core and its repeat
  interval extended beyond its visible lifetime. A follow-up eight-second
  client sample during heavy combat observed at most one core-hit callout
  at once.

### Review limits

- The rendered run used a Core i5-12400F and GeForce RTX 5060. The one-window
  test used one rendering client. Four independent clients and physical
  mobile device performance remain unverified. The Studio window was
  minimized and desktop automation reported active user input during the
  attempted emulator setup.
- The farm and boss timings document a reproducible path. Whether the pace
  feels right remains for the user playtest. The wave-120 health cap bounds
  calculations and load, and late-game economic balance remains provisional.
- Studio used ProfileStore Mock. Published DataStore persistence and
  cross-server handoff remain pending.

### Snapshots

- [Before](../places/phase-7-before.rbxl) matches the Phase 6 after-place
  from `b60f829`. SHA-256
  `05CAAFA017D21031FAE39B786CEB892AEA708D7C3BE51D972937B806C52C7DF7`.
- [After](../places/phase-7-after.rbxl) is a local native Studio save
  with four decorated plots, 48 slots, 20 waypoints, empty runtime folders,
  and the production scripts. The second 85-second heavy run on this
  revision peaked at 43 enemies and again ended with empty runtime effect
  folders and no game errors. SHA-256
  `3DB19C1F7E7510B1682D06D903B017033C28AE320798EC85A3FE002FD0DD1767`.
- Studio MCP saved to the original tab filename. The saved contents were
  copied to the Phase 7 after-place, and the Phase 6 file was restored
  byte-for-byte from the before snapshot. Close the current Studio tab
  before opening the Phase 7 after-place for review.


## Phase 8 — Containment Outpost map

The four sectors sit within one walkable outpost with a continuous ground
surface, connected roads, loading areas, a command post, a supply building,
a maintenance building, perimeter walls, and an entrance gantry. Each zombie
lane has a numbered breach gate. The map also has service trucks, crates,
a radio mast, and roadside lights. Plot ownership, slot positions and wave
routes use the existing game data. The local playtest uses afternoon lighting after a dimmer first pass hid detail on the mobile viewport.

### Verification

- Studio MCP Solo Play passed Phase 0–7. The Phase 7 test now waits for combat
  initialization before reading the map, because a saved snapshot may contain
  an older map that the server replaces on startup. The heavy fixture reached
  44 simultaneous enemies across four bases.
- A live character used Humanoid movement to walk from sector 01, through
  both roads and into the adjacent sector. All four route points completed.
- Reviewed the automatic board camera in the existing 750 by 381 Studio
  emulated viewport and an eye-level view set through MCP. The eye-level
  check used a temporary camera override after automated Walk clicks did
  not toggle the button on the emulated viewport. Manual touch verification
  and a first-time-player playtest remain open.
- Rojo verified 26 production script sources and 34 verification sources.
  The saved native place contains four plots, 48 slots, 20 waypoints and 360
  outpost descendants. Verification scripts and live combat objects were
  removed from the saved place.

### Snapshots

- [Before](../places/phase-8-before.rbxl) matches the Phase 7 after-place.
  SHA-256 `3DB19C1F7E7510B1682D06D903B017033C28AE320798EC85A3FE002FD0DD1767`.
- [After](../places/phase-8-after.rbxl) is a local native Studio save.
  SHA-256 `16975DE7DE5EC51ECA26C0E30746128B13A263176F725D79460FAD22B301E18C`.


### Phase 8 breach revision

- A roofed quarantine bay hides the spawn on each sector. Zombies turn
  inside the bay and cross the broken gate before entering the visible
  service lane. Edge lines, skid marks and gate markings replace the
  repeated arrows.
- The owner sees flashing gate lamps and a boss callout with an impact
  cue. A Studio wave-10 fixture verified that the roof occluded the boss
  from the play camera and that the callout and lamp animation started
  before its first visible emergence.
- Replaced the globe-shaped trees with 30 low-poly trees in varied
  clusters. The six mesh references loaded in Studio. A credit sign is
  beside the entrance. See the [asset inventory](../assets/README.md).
- Rojo verified 27 production and 35 verification sources. Phase 0?7
  passed in Studio MCP Solo Play. The first farm loop reached the boss
  in 153.5 seconds of combat simulation, compared with 122.5 seconds
  before the new route. It carried 620 Coins into the restart, and the
  scripted upgraded board cleared boss 20 with 100 core HP. The heavy
  fixture hit the 48-enemy fleet cap and lost all 32 level-1-board heavy
  attempts. The slower opening and heavy-board balance remain for playtest.
- [Breach snapshot](../places/phase-8-breach.rbxl) contains four revised
  routes, 28 waypoints, 30 trees, and empty combat folders. The comparison
  snapshot above preserves the first outpost map. SHA-256
  `64EEC5A867D486B5F839A13CC85AA7B984B30EACB2AD21FD7FB9CD4DA4EE723B`.


### Phase 8 compound layout revision

- Each sector now has a curved service road around a pump building, grouped
  defense pads on concrete aprons, and a dedicated transformer yard. The
  terrain and roads connect the sector to the rest of the outpost. The
  owner highlight now marks the core. Slot IDs and server ownership
  continue to use the same 12-slot board, including saved towers.
- Studio MCP Solo Play passed Phase 0?7. The updated geometry checks
  compare each pad against every route segment and confirm collision
  clearance along the turns. The first run found a barrier in the
  approach and the final run passed all 715 Phase 1 checks after it moved.
  A live client request bought a tower onto pad 01 and merged it into the
  starter on pad 05. All eight tree and rock mesh references loaded.
- The starter lost at boss 10 after 173.8 seconds of combat simulation,
  up from 153.5 seconds in the breach revision. It carried 610 Coins into
  the restart. The upgraded board cleared boss 20 with 100 core HP.
  The four-base wave-120 fixture again hit the 48-enemy cap and lost
  all 32 heavy attempts with level-1 boards. Opening pace and heavy-wave
  balance need player feedback.
- [Compound snapshot](../places/phase-8-compound.rbxl) has four sectors,
  48 pads, 32 waypoints and empty runtime folders. SHA-256
  `93EE212A91E52E045D30E64290946F510E3FCCA3B557ADF24404A0B7AE2C141A`.


### Phase 8 head-on layout revision

- Rebuilt the sectors around the defense axis. The player rally spot is
  behind the power core, the breach is directly ahead, and two sets of pads
  flank an open courtyard. The camera sits behind the player on this axis.
  Characters spawn facing the visible breach. The south pair rotates
  180 degrees with its assets, route, slots and camera so both sides face
  their outward perimeter. All 12 slot IDs remain usable in existing saves.
- The hidden spawn still turns behind the quarantine wall. The first visible
  part of the route leads toward the camera. Regular enemies spread into
  five offsets after the door, and the boss leads from the center.
- Studio MCP Solo Play passed Phase 0?7. Phase 1 ran 617 checks covering
  camera fit, collinearity and waypoint clearance across the four plots.
  Verified the live player heading and the north camera. For the south
  picture, a temporary runtime and avatar position staged a wave within
  the same Studio window and verified the screen placement of entrance,
  core and player. A four-client playtest remains open.
- In the farm fixture, the starter reached boss 10 in 155.3 seconds and
  retained 600 Coins on rollback. The upgraded board again cleared boss
  20 at full core HP.
- [Head-on snapshot](../places/phase-8-head-on.rbxl) contains four sectors,
  48 pads, 24 waypoints, and clean runtime folders. SHA-256
  `9F5C34211B01E580AFE2A682F7E39A1EB522CB8034CFE2DD98FA001B9642A5CF`.

### Phase 8 first-session review build

- Started from the native head-on snapshot. In Studio Solo Play at
  596 × 635, the avatar stayed below the core, the first zombies emerged
  at the far end of the courtyard, and the pad banks stayed visible on
  either side. The original shop hint gave the entire buy and merge loop
  while the player still had zero Coins.
- The shop now explains how the starter earns Coins, then points to the
  machine gun when it becomes affordable. Selecting a shop card asks for
  an empty pad. Placing a level-1 machine gun early in the run gives the
  merge instruction, and selecting a tower shows its stats and how to merge.
- In Studio MCP Solo Play, mouse input selected the shop card, placed a
  machine gun on pad 01, and clicked pads 01 and 05 to merge into a single
  level-2 machine gun on pad 05. Bomb on pad 09 and Ice on pad 02 were
  purchased with Coins earned during the same automatic run. That board
  cleared the first boss and entered wave 11 with 100 core HP and 635
  Coins, without player weapon fire. From the live camera the boss
  appeared in the center doorway and advanced toward the core.
- Studio MCP passed Phase 0–7, including 617 plot checks and 93 combat
  checks. The separate farm fixture reached boss 10 in 155.3 simulation
  seconds and retained 600 Coins on rollback. In the four-base heavy
  fixture the sample peaked at 40 enemies, with 16 heavy losses across
  32 attempts. Rojo verified 27 production and 35 verification sources.
- [Before](../places/phase-8-review-before.rbxl) is byte-identical to
  the head-on snapshot. [Review](../places/phase-8-review.rbxl) is the local
  Studio save for Phase 8 feedback. It contains four plots, 48 pads,
  24 waypoints and empty combat folders. Test scripts were removed before
  saving. Review SHA-256
  `8E2DC14DC2CBDD880B8796ACEF870995CA75212E8229C718B17C28B77636CD88`.
- Player feedback on whether the opening is engaging is still pending.
  The south orientation has prior simulated coverage. Four live players,
  real mobile input, and cross-server persistence in a published test
  experience remain open.

### Phase 8 placement and sidearm controls

- Player review reported that placement clicks in Base View could land on
  the wrong spot. Board and weapon picking now convert GUI-inset input
  using `ScreenPointToRay`. In the live Base View, the old projection
  missed pad 01 at its screen coordinates while the corrected ray hit it.
  A mouse click on those coordinates placed the purchased tower on pad 01.
  The final build matched the screen projections of all 12 pad centers.
- The starter Sidearm is a Roblox Tool granted to the player's Backpack.
  The server requires the tool to be physically equipped for fire, reload,
  and upgrades. The weapon HUD appears while equipped, and the tower
  shop returns after putting it away. The shop uses the lower left in a
  wide viewport and leaves space below for the hotbar in narrower viewports.
- Studio MCP Solo Play passed Phase 0–7. Pressing 1 equipped the Sidearm
  from the Backpack. With the avatar positioned beside the lane for a clear
  shot, a mouse click hit a live zombie and reduced ammo from 6 to 5.
  Pressing R refilled the magazine and pressing 1 again put the gun away.
  Physical touch input and hotbar layout on a real phone remain open.
- [Before](../places/phase-8-controls-before.rbxl) matches the prior
  review save. [Controls review](../places/phase-8-controls.rbxl) is the
  new local Studio save with 48 pads and 24 waypoints. Test scripts and
  live combat objects were absent at save time. Review SHA-256
  `A994C4CA07D5130E37103CEBF1080A7C28B3E9377395A3D3D16D2A4E7C51B1F9`.

### Phase 8 armory and placement preview

- The map no longer renders pad numbers. Its 12 slot IDs per plot still
  identify towers stored in existing saves.
- Selecting a tower card previews a translucent, client-only model of
  that tower and level over an empty pad. The placed tower and its preview
  use the same geometry. On touch, the first tap previews and the second
  tap on the same pad purchases.
- An equipped Sidearm shows rounds remaining and magazine size at the
  bottom right. Press R or tap the counter to reload. The separate Armory
  opens while the Sidearm is holstered and sells sequential upgrades.
  The same Sidearm progresses through five levels. Damage per shot is
  5/7/9/11/14, magazine size is 6/8/10/12/15, and shot intervals are
  0.65/0.55/0.45/0.38/0.32 seconds. Existing weapon levels and the first
  three upgrade prices carry over. An upgrade preserves the rounds
  currently loaded. The next reload fills the larger magazine.
- In Studio MCP, hovering pad 01 showed the ghost and clicking placed the
  tower on the same pad. The Armory displayed all five levels. A live
  level-2 purchase while holstered changed the counter to 8/8 after
  equipping and reloading. Phase 0–7 passed, including the sequence through
  weapon level 5, its magazine size, damage, and shot interval. Touch
  preview and ammo placement on a physical phone remain open.
- [Before](../places/phase-8-armory-before.rbxl) matches the controls
  snapshot. [Armory review](../places/phase-8-armory.rbxl) is the local
  Studio save with 48 unnumbered pads and clean runtime folders. SHA-256
  `34215DE521685CEB2E99F47A7D55CCD72F9295C68190A602BD36492C9D3428DB`.

### Phase 8 walk-up Armory and new combat models

- Each base has an Armory booth to the left of its rally pad. Approaching
  the counter opens the modal automatically, leaving closes it, and
  clicking Close dismisses it until the player returns. The server
  validates distance to the player's own counter before selling a tier.
- The scrollable shop displays five weapon cards with 3D previews,
  damage, magazine size, shots per second, and purchase state. The
  current Coin balance is in the lower-left footer. Upgrades retain
  their existing level, price, and combat stats. Patrol, Ranger, Scout,
  Vanguard, and Arc each have a distinct in-hand model matching the
  shop preview.
- The Machine gun now has twin barrels, the Bomb tower a raised mortar,
  and the Ice tower a crystal and paired cooling rails. The placement
  preview uses the same geometry as the placed tower.
- Studio MCP moved a live character to the counter, opened the modal,
  bought Ranger for 90 Coins, and verified the changed Tool geometry
  and wallet. Moving back to the rally pad closed the modal. Real
  mobile layout and physical touch remain open.
- Phase 0–7 passed in Solo Play on the final build. Verified the Bomb
  mortar and Ice crystal in the placement previews.
- [Before](../places/phase-8-depot-before.rbxl) matches the prior Armory
  save. [Walk-up Armory](../places/phase-8-depot.rbxl) has four signed
  booths and empty runtime folders. SHA-256
  `E603B53B24C00828960592795FF42E2B8B0F389A88BF93B91FCA5AD198A77274`.

### Phase 8 free aim and ammo display

- The equipped Sidearm shows a cartridge icon and ammo count with no
  background. Both turn red at zero. R and the indicator still reload.
- World clicks send an aim point. The server casts from the equipped
  weapon's muzzle attachment, spends a round on hits and misses, and
  applies damage only to live enemies in the owner's base. A solid
  obstruction stops the shot. A miss in open air draws a tracer to the
  range limit.
- During Studio MCP Solo Play, six clicks on an empty pad spent six
  rounds and emitted six tracers. The observed starting point of the
  last tracer was within 0.001 studs of the local muzzle. The final
  production snapshot showed red 0/6 and clicking the counter restored
  6/6. Phase 0–7 passed, including wall, open-air, and enemy shot cases.
  Physical mobile tapping remains untested.
- [Before](../places/phase-8-aim-before.rbxl) matches the depot save.
  [Aim review](../places/phase-8-aim.rbxl) is the local production
  snapshot. SHA-256
  `A4FC8D3F8084F893BD93E22C8F598D3F6BE92A0EE1DCF0C3CD92189EEA4AE59A`.
