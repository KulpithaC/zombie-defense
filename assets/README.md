# Assets

Phase 0 imports no external models, textures, audio, or animations. Record ownership,
source URLs, licenses, and any embedded-script inspection here before adding assets.

Phase 1 map geometry and Phase 2 tower/zombie models are original procedural Roblox
Parts defined in this repository. No Toolbox models or embedded third-party scripts
were imported. Enemy movement uses server-driven pivots rather than animation assets.

Phase 2 uses Roblox's installed engine sounds as quiet prototype feedback:
`rbxasset://sounds/impact_water.mp3` (pitched shot) and
`rbxasset://sounds/impact_explosion_03.mp3` (core hit). Both paths were verified in
the installed Roblox content directory. No audio files are copied or redistributed
in this repository. Phase 7 uses a four-channel client mix with separate tower/weapon, bomb, core
impact, and progression cues. The mix references the same installed impact sounds
and the installed `rbxasset://sounds/volume_slider.ogg` with event-specific pitch,
volume, and playback limits. All four channels loaded in Studio Solo Play. The
engine files are referenced in place and remain part of the Roblox installation.

The Phase 7 map, turrets, zombie variants, boss armor, tracers, and labels are
original Parts and UI implemented in `src/`. Surface appearance uses Roblox
built-in materials. The phase imports zero external assets or embedded scripts.
