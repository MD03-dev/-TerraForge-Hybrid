# Architecture overview

## Runtime flow

`main.gd` owns the Godot scene-facing layer: UI, input, camera, chunk texture cache, minimap, save/load orchestration and draw calls. `simulation.gd` owns seeded world state and fixed-step simulation rules.

## Rendering performance

- The map is 80×48 cells by default, with selectable 64×40, 80×48, 112×64 and 128×80 world sizes.
- Terrain is grouped into 10×10-cell chunks.
- Each chunk is rasterized to an `ImageTexture` when the world is generated or a tile in that chunk changes.
- Each frame draws cached chunk textures, then draws only units/buildings/effects intersecting the visible world rectangle.
- The initial world seeds four distinct kingdoms. The Low profile caps units at 220 and effects at 55. Higher presets raise these limits.
- Weather overlays are capped to a fixed number of screen-space samples. Static art is nearest-neighbor filtered; mobile uses the Compatibility renderer. Touchscreen input supports one-finger painting and two-finger pan/pinch zoom.

## Simulation performance

- Simulation advances at a fixed 0.42-second base tick.
- Low profile processes at most two accumulated ticks per rendered frame; other profiles process at most three.
- Combat uses a per-tick spatial hash keyed by tile coordinate; units only inspect adjacent buckets rather than scanning the entire unit list for every attack.
- Fire propagation tracks active burning cells rather than scanning the entire map for each flame update.
- Settlement/economy and diplomacy updates run less frequently than unit movement.

## Save format

Schema v2 stores dimensions, seed, tile arrays, environmental timers, units, settlements, buildings, faction data, relations and generated ids. Faction colors are serialized as HTML color strings. The loader validates dimensions and required tile count, clamps entity positions, caps loaded collections and supports a best-effort migration from the earlier TerraForge v1 save layout (64×34 tiles and six legacy terrain IDs).

## Limitations

This preview does not yet implement full pathfinding, naval travel, diplomacy UI actions, advanced culture/religion simulation, mod support, cloud sync or multiplayer. Faction relationships can evolve automatically; the player currently influences the world through god powers and world editing.
