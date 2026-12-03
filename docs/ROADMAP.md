# Roadmap — independent clean-room development

The supplied APK is an older Unity 2019 build. The public WorldBox changelog currently lists Android/iOS 0.51.4 (25 May 2026); entries through 0.51.x show later sandbox ideas such as meta-object views, alliance/army management, multi-selection, family/subspecies, genes, languages, religions, more map statistics and history. Those ideas inform this roadmap only; their code and art are not reused.

## v0.2.0 — Hybrid Community Preview (current source)

Terrain chunk cache, 16 terrain types, 12 unit archetypes, settlements/buildings, population and resource loop, simple tech, faction war/alliance relations, climate, disasters, minimap, three local save slots, original visual atlases and performance caps.

## v0.3.0 — Meta & Chronicle

- Select and inspect individual units, settlements, kingdoms and alliances.
- Multi-unit selection and selection history.
- Separate map overlays for kingdom borders, city influence, species and resources.
- Unit task panel and improved event chronicle.
- Population, births/deaths, wars, territory and resource graphs.

## v0.4.0 — Species, Families & Genes

- Subspecies and phenotypes with visual variants.
- Trait groups, gene inheritance and controlled mutation.
- Family trees, lineage, age stages and more detailed reproduction.
- Biome adaptation and species population limits.

## v0.5.0 — Armies & Advanced Strategy

- Army meta objects, captains, rally points and orders.
- Better pathfinding, formations, sieges, walls and defensive structures.
- Diplomacy negotiation, alliance renown, war objectives and peace terms.
- Boats, naval routes, passengers and trade links.

## v0.6.0 — World Laws & Scenario Tools

- Reorderable world laws and scenario presets.
- More creator powers and custom event chains.
- Import/export maps and shareable scenario files.
- Achievement and challenge systems.

## v1.0.0 — Release gate

- Complete localization pass, accessibility and touch UX polish.
- Long-session, low-memory, save migration and corruption tests.
- ARM64/ARMv7 device matrix, crash reporting opt-in and release signing.
- Publish source, checksums, changelog and reproducible build instructions.

A roadmap item is not a shipped feature until it appears in code, has a test case and is verified in a Godot runtime build.
