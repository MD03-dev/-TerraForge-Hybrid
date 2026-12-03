# Original art asset catalog

All art in this project was generated specifically for TerraForge Hybrid and is not extracted from the supplied APK.

| File | Grid / dimensions | Usage |
|---|---:|---|
| `terrain_atlas.png` | 8×2 cells, 256×64 | 16 terrain variants at 32×32 |
| `unit_atlas.png` | 8×2 cells, 256×64 | 12 creature/unit sprites at 32×32 |
| `building_atlas.png` | 4×3 cells, 192×144 | 12 building sprites at 48×48 |
| `decoration_atlas.png` | 8×2 cells, 256×64 | Trees, rocks, crystals, plants and props |
| `effects_atlas.png` | 4×4 cells, 128×128 | Fire, smoke, impact burst and magic frames |
| `app_icon.png` | 256×256 | Project icon |
| `audio/ui_tick.wav` | 22.05 kHz mono PCM | Soft interface confirmation |
| `audio/fire_whoosh.wav` | 22.05 kHz mono PCM | Fire placement sound |
| `audio/meteor_impact.wav` | 22.05 kHz mono PCM | Meteor impact sound |
| `audio/arcane_blessing.wav` | 22.05 kHz mono PCM | Blessing effect sound |

Texture filtering is nearest-neighbor to preserve pixel edges. The world uses a 32-pixel cell size and the chunk renderer scales naturally through the camera zoom.
