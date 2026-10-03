# Data and ownership contract

The server owns each player's base session by `Player.UserId`. `PlotId` is a
temporary assignment within the current server, allocated and released by `PlotService`.
Players never choose an owner or plot by sending client data. Later server handlers
must derive the owner from the `Player` supplied by Roblox and verify the requested
tower belongs to that player's active profile.

`PlayerData.create()` returns independent, JSON-compatible tables: schema version,
Coins, a dictionary keyed by permanent tower IDs, and base/weapon upgrade levels.
Tower records contain kind, level, and the local placement slot. Physical instances,
plot IDs, enemy state, projectiles, wave state, and combat HP stay outside the saved
data. Actual schema validation and migrations are Phase 5 work.

`BaseSession.create(userId)` defines temporary ownership, plot assignment, wave,
state, and HP. It begins at wave 0 in `Stopped`, without allocating a plot or starting
combat. Negative user IDs are supported for Studio multiplayer tests. Upgrade
effects on maximum HP are applied when those mechanics are introduced.

`PlotAllocator` grants one idempotent lease per player. `PlotService` creates a fresh
session, sets the replicated plot/player attributes, and assigns the respawn point.
When all four plots are occupied, extra players wait in arrival order. Departure
releases the lease, deletes that plot's Towers/Enemies/Projectiles, and grants the
next waiting player a fresh session. Slot requests must pass `PlotService.ownsSlot`;
replicated attributes guide the client, while the server session decides ownership.

Future enemy/tower factories must assign their BaseParts to the groups exported by
`CollisionGroups`. Characters cannot collide with one another or these objects;
ground and the core remain solid. This prevents players from blocking the enemy
route. `CoreHealthDepleted` is the agreed loss condition; actual combat and HP
updates belong to Phase 2.

Wave 0 is never a boss. Losing wave W > 0 restarts exactly
`10 * floor((W - 1) / 10)`; losing wave 0 restarts 0. Winning advances exactly one
wave. Recovery duration is configuration, not a start button. These helpers compute
rules only; the Phase 2 wave controller must actually run the returned restart wave,
clear combat state, and preserve earned Coins and merged towers.

Rejoin checkpoint fields are intentionally deferred until the Phase 5 decision in
the implementation plan. No real save/load behavior is implied by this schema.
