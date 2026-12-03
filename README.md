# TerraForge Hybrid — v0.2.0 (Community Preview)

A clean-room, free, offline-first 2D pixel-art god sandbox. This is an independent project with original source code and newly generated art. It is **not** a modified WorldBox APK and does not contain WorldBox code, sprites, audio, save data, premium content, or purchase/billing bypasses.

## Included in v0.2.0

- Procedural island world generation with 16 terrain types, four seasonal palettes and selectable 64×40 / 80×48 / 112×64 / 128×80 world sizes.
- Chunked terrain rendering: static terrain is composed into 10×10 tile chunk textures; painting marks only the affected chunk dirty.
- Original sprite atlases: terrain, decorations, 12 unit archetypes, buildings, and animated effects; original WAV sound effects for fire, meteor, blessing and UI feedback.
- God tools for terrain, humans, orcs, elves, dwarves, wildlife, dragon, settlement, forest, fire, meteor, plague, earthquake, rain, and erase.
- Four starting kingdoms (Human, Orc, Elf and Dwarf) with settlements, population, food/wood/stone/gold, growth tiers, research, military units, wars, alliances and diplomacy states.
- Basic unit behavior: faction patrol, hostile target detection, combat, hunger, aging, wildlife roaming, and environmental damage.
- Environment: seasons, weather, spreading fire, rain extinguishing, storms, heatwaves, lava, meteor craters, earthquake damage, and plague event.
- World controls: pause, 1×/2×/4×, brush size, camera pan/zoom, minimap, three local save slots, new world.
- Offline JSON saves with schema versioning and a best-effort v1 TerraForge migration path.
- Low/Medium/High/Ultra presets with unit caps, particle caps, simulation tick budgets, and optional visual overlays.
- No IAP, ads, subscriptions, account requirement, network dependency, paid packs, or locked features in this project.
- Kingdom Ledger and World Chronicle panels for faction resources, technology, relations and recent events.

## Requirements

- Godot 4.3 or newer (Compatibility renderer).
- Android export templates matching the editor version for APK export.
- Android SDK + Java SDK configured in Godot for Android export.

## Open in Godot

1. Extract the archive.
2. Open Godot 4.3+ → Import → select `project.godot`.
3. Open the project and run `scenes/main.tscn` (F6) or the project (F5).
4. For desktop, use WASD or right-drag to pan, wheel to zoom, left-click/drag to use the selected brush.

## Android APK export

1. Install matching export templates in Godot.
2. Configure Android SDK, Java SDK and debug keystore in Editor Settings → Export → Android.
3. Project → Export → add Android preset.
4. Set package id to `org.terraforge.hybrid`, landscape orientation, and ARM64. Enable ARMv7 only when you have validated your template/device matrix.
5. Export a debug APK and install it on a physical device before preparing a public release.

No signing keys, SDK paths or machine-specific secrets are included in this source archive.

## Controls

- Tap/click: apply selected tool.
- Right-drag (desktop): pan. Mouse wheel: zoom.
- Touchscreens: one finger paints; two fingers pan and pinch-zoom.
- Tool controls are split into Terrain, Life, Nature and Events groups.
- Minimap: tap to move the camera target.

## Project layout

- `scripts/main.gd` — runtime UI, input, world rendering, tools and save orchestration.
- `scripts/simulation.gd` — fixed-step simulation and faction/unit/environment systems.
- `assets/*_atlas.png` — original pixel-art sprite sheets generated for this project.
- `audio/*.wav` — original generated sound effects.
- `docs/APK_REFERENCE_NOTES.md` — static inventory of the supplied APK used only as a feature reference.
- `docs/BUILD_ANDROID.md` — Android export setup and command-line build steps.
- `docs/TEST_REPORT.md` — checks actually performed and limitations.
- `docs/ROADMAP.md` — roadmap informed by later sandbox feature categories, with not-yet-shipped items clearly separated.
- `tests/STATIC_TEST_PLAN.md` — repeatable manual/runtime test plan.

## Important limitations

This is a community preview, not a finished commercial-grade release. It has not been runtime-tested in the Godot editor or on Android in this environment because the Godot editor, export templates and Android SDK are unavailable here. The source has been statically reviewed and its archive/assets validated, but you must run the included in-editor and device test plan before sharing a public APK. No claim of parity with a commercial game's latest release is made.

The source is independent. Only systems-level concepts (for example, terrain, settlements, weather, diplomacy and simulation speed) were used as design references from the supplied APK. Proprietary code and artwork were not copied.

## License

Original project source and original art in this archive are released under the MIT License. See `LICENSE`.
