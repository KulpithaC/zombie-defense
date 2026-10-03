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

Stop after this phase for code review. Phase 1 has not started. Its private-base,
3×4 grid, and base-HP loss-condition decisions still require confirmation as specified
in [the implementation plan](../IMPLEMENTATION_PLAN.md).
