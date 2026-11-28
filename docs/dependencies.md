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

Phase 5 vendors the module in `src/server/ProfileStore.luau` with original notices
and [the full Apache-2.0 license](ProfileStore-LICENSE.txt). Source blob before the
local patch was `5b196af86a1eafa2ad5e94ef9398c483e87704ed`. The local patch forwards
the optional cancellation parameter through `.Mock:StartSessionAsync`. Production
uses the live store and Studio uses a dedicated mock namespace.

Wally, StyLua, and a language server are deferred until needed. No runtime framework
or external asset dependency is introduced in Phase 0.
