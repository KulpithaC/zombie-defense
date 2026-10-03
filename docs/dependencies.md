# Dependency decisions

Rojo CLI is pinned to **7.7.1**, installed locally in `.tools/` by
`tools/install-rojo.ps1`. The Windows x86_64 archive is verified against its GitHub
release SHA-256: `d4dfa3493a1613a43fc87312d6dac660d7c8bf38e6a99aa5dcd0d26154ba0b82`.
It is a development tool, not game code. Upstream source and license:
https://github.com/rojo-rbx/rojo/tree/v7.7.1 (MPL-2.0).

ProfileStore is selected for Phase 5 via direct vendoring of its single ModuleScript,
with its complete Apache-2.0 license and original notices retained. Reviewed upstream
commit: `45c9847cbcf1fc260369c50eb335aba7c35aecdd`.
Source: https://github.com/MadStudioRoblox/ProfileStore/tree/45c9847cbcf1fc260369c50eb335aba7c35aecdd
Documentation: https://madstudioroblox.github.io/ProfileStore/

The reviewed module provides session locking, `New`, `StartSessionAsync`, `Reconcile`,
`EndSession`, and `Mock`; its data requirements match our plain tables and persistent
tower ID dictionary. Integration must cancel loads on player departure, release
sessions on exit, and reject mutations after session loss. This phase does not import
or require the module, start profile sessions, or access DataStores. Live persistence
compatibility and failure handling remain Phase 5 acceptance checks.

Wally, StyLua, and a language server are deferred until needed. No runtime framework
or external asset dependency is introduced in Phase 0.
