# Data and ownership contract

The server owns each player's base session by `Player.UserId`. `PlotId` is a
temporary assignment within the current server, allocated and released by `PlotService`.
Players never choose an owner or plot by sending client data. Later server handlers
must derive the owner from the `Player` supplied by Roblox and verify the requested
tower belongs to that player's active profile.

`PlayerData.create()` returns independent, JSON-compatible tables: schema version,
Coins, the highest cleared wave, the resume checkpoint, a dictionary keyed by
permanent tower IDs, and base/weapon upgrade levels.
Tower records contain kind, level, and the local placement slot. Physical instances,
plot IDs, enemy state, projectiles, wave state, and combat HP stay outside the saved
data. Schema 1 migrates with an initial checkpoint of 0 and preserves its highest-clear record. Invalid or unknown schemas are rejected before gameplay.

`BaseSession.create(userId)` defines temporary ownership, plot assignment, wave,
state, and HP. It begins at wave 0 in `Stopped`, without allocating a plot or starting
combat. Negative user IDs are supported for Studio multiplayer tests. Upgrade
effects on maximum HP are applied when those mechanics are introduced.

`PlotAllocator` grants one idempotent lease per player. `PlotService` creates a fresh
session, sets the replicated plot/player attributes, and assigns the respawn point.
When all four plots are occupied, extra players wait in arrival order. Departure
releases the lease, deletes that plot's Towers/Enemies/Projectiles, and grants the
next waiting player a fresh session. Tower requests resolve slots and IDs within the caller's active `TowerBoard` and
consume a per-board request sequence. Replicated attributes guide the client.

Future enemy/tower factories must assign their BaseParts to the groups exported by
`CollisionGroups`. Characters cannot collide with one another or these objects;
ground and the core remain solid. This prevents players from blocking the enemy
route. `CoreHealthDepleted` is the agreed loss condition.

Wave 0 is never a boss. Losing wave W > 0 restarts exactly
`10 * floor((W - 1) / 10)`; losing wave 0 restarts 0. Winning advances exactly one
wave. Recovery duration is configuration, not a start button. These helpers compute
rules; `CombatRuntime` runs the exact returned restart wave after clearing combat
state and restoring HP. Combat rollback keeps the tower records, earned Coins and highest-cleared milestone.
The server uses that milestone to gate direct level 3 purchases.

`CombatService` receives synchronous assignment/release callbacks from `PlotService`
and owns one runtime per leased player. It steps active runtimes at 10 Hz, allowing
at most three steps after a server stall. A runtime transitions through Spawning,
Fighting, Recovery, and Stopped. Both the cleared-wave intermission and defeat
pause use Recovery, distinguished by RecoveryReason. The next/restart wave is
published during the pause and actually begins when its countdown finishes.

Wave count is capped at 20 and simultaneous enemies at 12 per base. Remaining
enemies means alive plus pending spawns; clearing the currently alive enemies alone
cannot win a wave. Enemies move along the ordered route on the server and attack
repeatedly at its end. Towers choose the furthest-progressed in-range enemy from
that runtime only, with an ID tie-breaker, and apply hitscan damage on the server.
Enemy IDs increase throughout a lease, so a removed ID cannot damage a later spawn.

Plot attributes replicate wave, state, HP, alive/remaining counts, heavy-wave status,
generation, countdown, Coins, and highest-cleared milestone for the HUD. `CombatEffects` is an outbound RemoteEvent
sent to that plot's owner for tracers and sounds. The weapon remote submits
an action and target reference. The server resolves identity, line of sight,
range and damage from the active runtime. The client caps tracers and Debris removes them after 0.08 seconds.
Departure stops the runtime before releasing the plot, clears runtime objects and
combat attributes, and gives a replacement a fresh wave-0 session and starter.

Passing a decade boss stores that decade as `ResumeWave`. Defeat stores the
computed restart wave, which can lower the checkpoint independently from
`HighestClearedWave`. On rejoin, restart at the checkpoint itself with full
base HP and a fresh wave.

`ProfileService` loads the profile before plot assignment and uses its actual
data table for Coins, tower mutations and wave progress. The combat tick and
tower remote require the same active profile. The pinned ProfileStore owns
session locks, autosaves and shutdown flushing. Leaving releases the plot and
ends the profile session. A rapid local rejoin waits for the previous stored
session to release. Live servers require DataStore access. Studio tests use
a separate in-memory mock.


Weapon upgrade level is part of the profile. Magazine, fire cooldown and
reload progress are character-scoped runtime state. Respawning refills the
magazine and preserves the assigned plot and tower board.
