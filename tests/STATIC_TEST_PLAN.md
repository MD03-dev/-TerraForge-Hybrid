# Manual/runtime test plan before public sharing

## Import and first boot

1. Import `project.godot` in Godot 4.3+.
2. Confirm no parser, missing resource or import warnings.
3. Run the main scene in landscape mode.
4. Confirm the world, UI, terrain art, unit art and minimap appear.
5. On mobile, verify one-finger brush painting, two-finger pan and pinch zoom; check that UI taps do not paint the world.

## Tools

1. Paint each of the 16 terrain types with brush radius 1 and 5.
2. Spawn each of the 12 unit types; check land placement and unit caps.
3. Create multiple settlements and forests.
4. Select Small, Standard, Large and Huge, then create a new world and verify map bounds/minimap.
5. Test fire spread, meteor impact, plague, earthquake, rain, storm, heatwave and blessing.
6. Confirm erase removes nearby units, buildings and settlements.

## Simulation

1. Run at 1×, 2× and 4× for at least 10 minutes each.
2. Confirm population growth, resource changes, research tiers and faction relation changes.
3. Confirm units attack only hostile factions and wildlife does not start faction wars.
4. Confirm rain/storm reduces active fires and fire converts terrain to scorched ground.
5. Create a large population and verify the configured unit/particle caps are respected.

## Save data

1. Save a newly generated world.
2. Change terrain, spawn units, advance the day, and load.
3. Confirm map size, units, settlements, buildings, faction resources, relations, day, season and weather restore.
4. Test malformed JSON and wrong map dimensions; loading must fail without crashing.
5. Test importing a v1 save from the earlier TerraForge prototype (64×34).

## Performance matrix

Test at minimum:

- Low-end Android 10+ device: Low preset, 1×, target stable 30 FPS.
- Mid-range Android device: Medium preset, target stable 45–60 FPS.
- Higher-end Android device: High/Ultra presets, target stable 60 FPS.

Measure cold start, average/1% low FPS, memory after 20 minutes, thermal throttling, save latency and behavior after app background/resume. Record device model, Android version, SoC, RAM and build hash.

## Release gate

Do not label the build stable until import, runtime, save/load and physical-device tests pass. Attach test logs and benchmark measurements to the release notes.
