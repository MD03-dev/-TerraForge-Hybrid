extends RefCounted

# Clean-room simulation model. Data is intentionally compact and tick-driven.

const TILE_GRASS := 0
const TILE_FLOWER := 1
const TILE_FOREST := 2
const TILE_SHALLOW_WATER := 3
const TILE_DEEP_WATER := 4
const TILE_SAND := 5
const TILE_MOUNTAIN := 6
const TILE_SNOW := 7
const TILE_LAVA := 8
const TILE_SWAMP := 9
const TILE_FERTILE := 10
const TILE_DARK_ROCK := 11
const TILE_BEACH := 12
const TILE_AUTUMN := 13
const TILE_SCORCHED := 14
const TILE_CRYSTAL := 15
const TILE_COUNT := 16

const UNIT_HUMAN := 0
const UNIT_ORC := 1
const UNIT_ELF := 2
const UNIT_DWARF := 3
const UNIT_SKELETON := 4
const UNIT_MAGE := 5
const UNIT_DEER := 6
const UNIT_WOLF := 7
const UNIT_TROLL := 8
const UNIT_DRAGON := 9
const UNIT_GOLEM := 10
const UNIT_BIRD := 11

const EVENT_CLEAR := "Clear"
const EVENT_RAIN := "Rain"
const EVENT_WIND := "Wind"
const EVENT_STORM := "Storm"
const EVENT_HEAT := "Heatwave"
const EVENT_SNOW := "Snowfall"

var map_w := 80
var map_h := 48
var tiles := PackedInt32Array()
var variations := PackedInt32Array()
var decorations := PackedInt32Array()
var fire_life := PackedInt32Array()
var disease_life := PackedInt32Array()
var units: Array[Dictionary] = []
var settlements: Array[Dictionary] = []
var buildings: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var factions: Array[Dictionary] = []
var relations: Dictionary = {}
var dirty_tiles: Array[Vector2i] = []
var active_fire: Dictionary = {}
var day := 1
var season_index := 0
var weather := EVENT_CLEAR
var seed_value := 1
var rng := RandomNumberGenerator.new()
var world_name := "New World"
var event_log: Array[String] = []
var simulation_quality := "Low"
var unit_cap := 260
var particle_cap := 100
var _next_unit_id := 1
var _next_settlement_id := 1

const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
const TILE_NAMES := ["Grass", "Flower Meadow", "Forest Floor", "Shallow Water", "Deep Water", "Sand", "Mountain", "Snow", "Lava", "Swamp", "Fertile Soil", "Dark Rock", "Beach", "Autumn Grass", "Scorched Earth", "Crystal Field"]
const UNIT_NAMES := ["Human", "Orc", "Elf", "Dwarf", "Skeleton", "Mage", "Deer", "Wolf", "Troll", "Dragon", "Golem", "Bird"]
const SETTLEMENT_NAMES := ["Elderfall", "Greenhollow", "Stonewatch", "Dawnmere", "Ironwood", "Ashford", "Starvale", "Frostgate", "Sunreach", "Mosskeep", "Brightwater", "Emberhold"]

func configure(width: int, height: int, quality: String, seed_override: int = 0) -> void:
    map_w = clampi(width, 48, 128)
    map_h = clampi(height, 32, 80)
    simulation_quality = quality
    _apply_quality(quality)
    seed_value = seed_override if seed_override != 0 else int(Time.get_unix_time_from_system()) % 2147483647
    rng.seed = seed_value
    generate_world()

func _apply_quality(quality: String) -> void:
    match quality:
        "Low":
            unit_cap = 220
            particle_cap = 55
        "Medium":
            unit_cap = 420
            particle_cap = 100
        "High":
            unit_cap = 720
            particle_cap = 180
        _:
            unit_cap = 1000
            particle_cap = 260

func generate_world() -> void:
    tiles.resize(map_w * map_h)
    variations.resize(map_w * map_h)
    decorations.resize(map_w * map_h)
    fire_life.resize(map_w * map_h)
    disease_life.resize(map_w * map_h)
    units.clear()
    settlements.clear()
    buildings.clear()
    particles.clear()
    factions.clear()
    relations.clear()
    active_fire.clear()
    dirty_tiles.clear()
    event_log.clear()
    day = 1
    season_index = 0
    weather = EVENT_CLEAR
    _next_unit_id = 1
    _next_settlement_id = 1
    world_name = _make_world_name()

    # Layered value-noise-like fields, sampled at a low frequency and blurred by neighborhood patches.
    var elevation := PackedFloat32Array()
    var moisture := PackedFloat32Array()
    elevation.resize(map_w * map_h)
    moisture.resize(map_w * map_h)
    for y in range(map_h):
        for x in range(map_w):
            var broad := sin(float(x) * 0.105 + float(seed_value % 97) * 0.03) * 0.32
            broad += cos(float(y) * 0.13 + float(seed_value % 53) * 0.05) * 0.28
            broad += rng.randf_range(-0.23, 0.23)
            var idx := _index(x, y)
            elevation[idx] = broad
            moisture[idx] = sin(float(x) * 0.07 + float(y) * 0.11) * 0.5 + rng.randf_range(-0.35, 0.35)
    for y in range(map_h):
        for x in range(map_w):
            var idx := _index(x, y)
            var edge := minf(minf(float(x), float(y)), minf(float(map_w - 1 - x), float(map_h - 1 - y)))
            var h := elevation[idx] - (0.42 if edge < 3.0 else 0.0)
            var m := moisture[idx]
            var tile := TILE_GRASS
            if h < -0.35:
                tile = TILE_DEEP_WATER
            elif h < -0.18:
                tile = TILE_SHALLOW_WATER
            elif h > 0.57:
                tile = TILE_MOUNTAIN if m > -0.1 else TILE_SNOW
            elif h > 0.38:
                tile = TILE_DARK_ROCK if m < -0.25 else TILE_CRYSTAL if rng.randf() < 0.08 else TILE_MOUNTAIN
            elif m < -0.48:
                tile = TILE_SAND
            elif m > 0.62:
                tile = TILE_SWAMP
            elif m > 0.25:
                tile = TILE_FOREST
            elif rng.randf() < 0.06:
                tile = TILE_FLOWER
            elif rng.randf() < 0.04:
                tile = TILE_FERTILE
            tiles[idx] = tile
            variations[idx] = rng.randi_range(0, 3)
            decorations[idx] = _choose_decoration(tile)
            fire_life[idx] = 0
            disease_life[idx] = 0
    _make_beach_edges()
    _create_factions()
    _create_settlement(1, int(map_w * 0.22), int(map_h * 0.27), _random_settlement_name())
    _create_settlement(2, int(map_w * 0.78), int(map_h * 0.73), _random_settlement_name())
    _create_settlement(3, int(map_w * 0.78), int(map_h * 0.25), _random_settlement_name())
    _create_settlement(4, int(map_w * 0.22), int(map_h * 0.75), _random_settlement_name())
    _create_initial_units()
    _log("A new world called %s has formed." % world_name)
    mark_all_dirty()

func _make_world_name() -> String:
    var first := ["Aether", "Eldergreen", "Myth", "Ever", "Storm", "Silver", "Amber", "Moss", "Frost", "Sun"]
    var second := ["reach", "fall", "mere", "vale", "wood", "hollow", "wilds", "haven", "march", "isle"]
    return first[rng.randi_range(0, first.size() - 1)] + second[rng.randi_range(0, second.size() - 1)]

func _random_settlement_name() -> String:
    return SETTLEMENT_NAMES[rng.randi_range(0, SETTLEMENT_NAMES.size() - 1)]

func _create_factions() -> void:
    factions = [
        {"id": 1, "name": "Verdant Crown", "color": Color(0.31, 0.72, 0.49), "food": 95, "wood": 70, "stone": 35, "gold": 45, "research": 0.0, "tech": 0, "military": 0, "culture": "Sylvan", "alive": true},
        {"id": 2, "name": "Ember Dominion", "color": Color(0.88, 0.43, 0.27), "food": 90, "wood": 55, "stone": 50, "gold": 50, "research": 0.0, "tech": 0, "military": 0, "culture": "Ironbound", "alive": true},
        {"id": 3, "name": "Azure Compact", "color": Color(0.33, 0.59, 0.88), "food": 80, "wood": 60, "stone": 60, "gold": 60, "research": 0.0, "tech": 0, "military": 0, "culture": "Maritime", "alive": true},
        {"id": 4, "name": "Dune Clans", "color": Color(0.83, 0.70, 0.34), "food": 75, "wood": 45, "stone": 65, "gold": 65, "research": 0.0, "tech": 0, "military": 0, "culture": "Nomad", "alive": true}
    ]
    relations["1:2"] = "war"
    relations["1:3"] = "neutral"
    relations["1:4"] = "neutral"
    relations["2:3"] = "neutral"
    relations["2:4"] = "neutral"
    relations["3:4"] = "alliance"

func _create_initial_units() -> void:
    var origins := [
        {"team": 1, "kind": UNIT_HUMAN, "x": int(map_w * 0.22), "y": int(map_h * 0.27)},
        {"team": 2, "kind": UNIT_ORC, "x": int(map_w * 0.78), "y": int(map_h * 0.73)},
        {"team": 3, "kind": UNIT_ELF, "x": int(map_w * 0.78), "y": int(map_h * 0.25)},
        {"team": 4, "kind": UNIT_DWARF, "x": int(map_w * 0.22), "y": int(map_h * 0.75)}
    ]
    for origin in origins:
        for i in range(6):
            _spawn_unit(int(origin.kind), int(origin.team), int(origin.x) + rng.randi_range(-3, 3), int(origin.y) + rng.randi_range(-3, 3))
    for i in range(12):
        var x := rng.randi_range(4, map_w - 5)
        var y := rng.randi_range(4, map_h - 5)
        if is_land(_tile(x, y)):
            _spawn_unit(UNIT_DEER if i % 2 == 0 else UNIT_BIRD, 0, x, y)

func _create_settlement(team: int, x: int, y: int, name: String) -> void:
    if settlements.size() >= 64:
        return
    var spot := _find_safe_cell(Vector2i(x, y), 6)
    var settlement_id := _next_settlement_id
    _next_settlement_id += 1
    settlements.append({
        "id": settlement_id,
        "team": team,
        "x": spot.x,
        "y": spot.y,
        "name": name,
        "population": 8,
        "food": 45,
        "level": 1,
        "age": 0,
        "happiness": 75.0,
        "loyalty": 100.0,
        "plague": 0,
        "building_timer": 0
    })
    _place_building(team, spot.x, spot.y, 5)
    _place_building(team, spot.x + 2, spot.y + 1, 1)
    _place_building(team, spot.x - 2, spot.y + 1, 0)

func _place_building(team: int, x: int, y: int, kind: int) -> void:
    if buildings.size() >= 260:
        return
    var p := _find_safe_cell(Vector2i(x, y), 2)
    buildings.append({"team": team, "x": p.x, "y": p.y, "kind": clampi(kind, 0, 11), "level": 1})

func _spawn_unit(kind: int, team: int, x: int, y: int) -> void:
    if units.size() >= unit_cap:
        return
    var p := _find_safe_cell(Vector2i(x, y), 4)
    var hp := 28
    var attack := 4
    if kind == UNIT_ORC or kind == UNIT_TROLL:
        hp = 38
        attack = 6
    elif kind == UNIT_DRAGON or kind == UNIT_GOLEM:
        hp = 95
        attack = 12
    elif kind == UNIT_SKELETON:
        hp = 22
        attack = 4
    elif kind == UNIT_MAGE:
        hp = 24
        attack = 9
    elif kind == UNIT_DEER or kind == UNIT_BIRD:
        hp = 16
        attack = 1
    var unit_id := _next_unit_id
    _next_unit_id += 1
    units.append({
        "id": unit_id,
        "kind": kind,
        "team": team,
        "x": p.x,
        "y": p.y,
        "hp": hp,
        "max_hp": hp,
        "attack": attack,
        "age": 0,
        "hunger": 0,
        "cooldown": rng.randi_range(0, 2),
        "wander": rng.randi_range(0, 3),
        "target_x": p.x,
        "target_y": p.y,
        "disease": 0
    })

func _find_safe_cell(origin: Vector2i, radius: int) -> Vector2i:
    for attempt in range(100):
        var x := clampi(origin.x + rng.randi_range(-radius, radius), 1, map_w - 2)
        var y := clampi(origin.y + rng.randi_range(-radius, radius), 1, map_h - 2)
        var t := _tile(x, y)
        if t != TILE_SHALLOW_WATER and t != TILE_DEEP_WATER and t != TILE_LAVA and t != TILE_MOUNTAIN and t != TILE_DARK_ROCK:
            return Vector2i(x, y)
    return Vector2i(clampi(origin.x, 1, map_w - 2), clampi(origin.y, 1, map_h - 2))

func _choose_decoration(tile: int) -> int:
    if tile == TILE_FOREST:
        return rng.randi_range(0, 5) if rng.randf() < 0.52 else -1
    if tile == TILE_GRASS or tile == TILE_FLOWER or tile == TILE_FERTILE or tile == TILE_AUTUMN:
        return rng.randi_range(6, 10) if rng.randf() < 0.11 else -1
    if tile == TILE_MOUNTAIN or tile == TILE_DARK_ROCK:
        return 5 if rng.randf() < 0.2 else -1
    if tile == TILE_CRYSTAL:
        return 7 if rng.randf() < 0.65 else -1
    if tile == TILE_SNOW:
        return 15 if rng.randf() < 0.13 else -1
    if tile == TILE_SWAMP:
        return 8 if rng.randf() < 0.15 else -1
    return -1

func _make_beach_edges() -> void:
    for y in range(1, map_h - 1):
        for x in range(1, map_w - 1):
            var t := _tile(x, y)
            if t != TILE_SHALLOW_WATER and t != TILE_DEEP_WATER:
                var near_water := false
                for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
                    if _tile(x + d.x, y + d.y) == TILE_SHALLOW_WATER:
                        near_water = true
                        break
                if near_water and (t == TILE_GRASS or t == TILE_SAND):
                    tiles[_index(x, y)] = TILE_BEACH

func is_land(tile: int) -> bool:
    return tile != TILE_SHALLOW_WATER and tile != TILE_DEEP_WATER

func _index(x: int, y: int) -> int:
    return y * map_w + x

func _tile(x: int, y: int) -> int:
    if x < 0 or y < 0 or x >= map_w or y >= map_h:
        return TILE_DEEP_WATER
    return tiles[_index(x, y)]

func paint_tile(x: int, y: int, tile: int) -> void:
    if x < 0 or y < 0 or x >= map_w or y >= map_h:
        return
    var idx := _index(x, y)
    tiles[idx] = clampi(tile, 0, TILE_COUNT - 1)
    if tile == TILE_SHALLOW_WATER or tile == TILE_DEEP_WATER:
        decorations[idx] = -1
        fire_life[idx] = 0
        active_fire.erase(idx)
    else:
        decorations[idx] = _choose_decoration(tile)
    dirty_tiles.append(Vector2i(x, y))

func spawn_tool(kind: int, x: int, y: int) -> void:
    match kind:
        UNIT_HUMAN, UNIT_ORC, UNIT_ELF, UNIT_DWARF, UNIT_SKELETON, UNIT_MAGE, UNIT_DEER, UNIT_WOLF, UNIT_TROLL, UNIT_DRAGON, UNIT_GOLEM, UNIT_BIRD:
            var team := 0
            match kind:
                UNIT_HUMAN:
                    team = 1
                UNIT_ORC:
                    team = 2
                UNIT_ELF:
                    team = 3
                UNIT_DWARF:
                    team = 4
            _spawn_unit(kind, team, x, y)

func create_settlement(x: int, y: int) -> void:
    var team := 1
    var smallest_score := 2147483647
    for faction in factions:
        var candidate_team := int(faction.id)
        var candidate_score := _team_population(candidate_team) + _team_settlement_count(candidate_team) * 8
        if candidate_score < smallest_score or (candidate_score == smallest_score and rng.randf() < 0.5):
            smallest_score = candidate_score
            team = candidate_team
    _create_settlement(team, x, y, _random_settlement_name())
    for i in range(4):
        _spawn_unit(_unit_for_team(team), team, x + rng.randi_range(-2, 2), y + rng.randi_range(-2, 2))
    _log("A new settlement was founded by %s." % _faction_name(team))

func _unit_for_team(team: int) -> int:
    match team:
        1:
            return UNIT_HUMAN
        2:
            return UNIT_ORC
        3:
            return UNIT_ELF
        4:
            return UNIT_DWARF
        _:
            return UNIT_HUMAN

func ignite(x: int, y: int, strength: int = 24) -> void:
    for yy in range(maxi(0, y - 1), mini(map_h, y + 2)):
        for xx in range(maxi(0, x - 1), mini(map_w, x + 2)):
            var idx := _index(xx, yy)
            var t := _tile(xx, yy)
            if t == TILE_FOREST or t == TILE_GRASS or t == TILE_AUTUMN or t == TILE_FLOWER:
                fire_life[idx] = maxi(fire_life[idx], strength)
                active_fire[idx] = true
    _effect(x, y, 0, 1.0)

func meteor(x: int, y: int) -> void:
    for yy in range(maxi(0, y - 4), mini(map_h, y + 5)):
        for xx in range(maxi(0, x - 4), mini(map_w, x + 5)):
            var dist := Vector2(float(xx - x), float(yy - y)).length()
            if dist <= 1.6:
                paint_tile(xx, yy, TILE_LAVA)
                fire_life[_index(xx, yy)] = 0
            elif dist <= 3.0:
                paint_tile(xx, yy, TILE_SCORCHED if rng.randf() < 0.6 else TILE_MOUNTAIN)
                ignite(xx, yy, 18)
    for unit in units:
        var dist := Vector2(float(int(unit.x) - x), float(int(unit.y) - y)).length()
        if dist <= 4.0:
            unit.hp = int(unit.hp) - maxi(1, 15 - int(dist * 3.0))
    _effect(x, y, 2, 1.5)
    _log("A meteor carved a crater into the world.")

func trigger_event(event_name: String, x: int = -1, y: int = -1) -> void:
    match event_name:
        "Plague":
            var cx := x if x >= 0 else rng.randi_range(5, map_w - 6)
            var cy := y if y >= 0 else rng.randi_range(5, map_h - 6)
            for yy in range(maxi(0, cy - 7), mini(map_h, cy + 8)):
                for xx in range(maxi(0, cx - 7), mini(map_w, cx + 8)):
                    disease_life[_index(xx, yy)] = 90
            for unit in units:
                if abs(int(unit.x) - cx) <= 7 and abs(int(unit.y) - cy) <= 7:
                    unit.disease = 65
            _log("A plague outbreak spread through the region.")
        "Earthquake":
            var cx2 := x if x >= 0 else rng.randi_range(5, map_w - 6)
            var cy2 := y if y >= 0 else rng.randi_range(5, map_h - 6)
            for yy2 in range(maxi(0, cy2 - 5), mini(map_h, cy2 + 6)):
                for xx2 in range(maxi(0, cx2 - 5), mini(map_w, cx2 + 6)):
                    var d := Vector2(float(xx2 - cx2), float(yy2 - cy2)).length()
                    if d < 4.0 and rng.randf() < 0.28:
                        paint_tile(xx2, yy2, TILE_MOUNTAIN if rng.randf() < 0.5 else TILE_SCORCHED)
            for unit2 in units:
                if abs(int(unit2.x) - cx2) <= 5 and abs(int(unit2.y) - cy2) <= 5:
                    unit2.hp = int(unit2.hp) - rng.randi_range(3, 12)
            _effect(cx2, cy2, 2, 1.2)
            _log("An earthquake reshaped the land.")
        "Rain":
            weather = EVENT_RAIN
            _log("Heavy rain swept across the world.")
        "Storm":
            weather = EVENT_STORM
            _log("A violent storm is crossing the world.")
        "Heatwave":
            weather = EVENT_HEAT
            _log("A heatwave is drying the land.")
        "Blessing":
            for faction in factions:
                if faction.alive:
                    faction.food = int(faction.food) + 30
                    faction.gold = int(faction.gold) + 20
            _log("A golden blessing enriched every living kingdom.")

func tick() -> void:
    day += 1
    if day % 30 == 0:
        season_index = (season_index + 1) % SEASONS.size()
        _season_change()
    if day % 18 == 0:
        _change_weather()
    _update_fire()
    _update_disease()
    _update_units()
    if day % 6 == 0:
        _update_settlements()
        _update_economy()
    if day % 24 == 0:
        _update_diplomacy()
    _update_particles(0.42)

func _season_change() -> void:
    var season: String = str(SEASONS[season_index])
    if season == "Winter":
        for idx in range(tiles.size()):
            if tiles[idx] == TILE_GRASS or tiles[idx] == TILE_FLOWER or tiles[idx] == TILE_FERTILE:
                tiles[idx] = TILE_SNOW
                var x := idx % map_w
                var y := int(idx / map_w)
                dirty_tiles.append(Vector2i(x, y))
    elif season == "Spring":
        for idx in range(tiles.size()):
            if tiles[idx] == TILE_SNOW:
                tiles[idx] = TILE_GRASS
                dirty_tiles.append(Vector2i(idx % map_w, int(idx / map_w)))
    _log("Season changed to %s." % season)

func _change_weather() -> void:
    var choices := [EVENT_CLEAR, EVENT_CLEAR, EVENT_RAIN, EVENT_WIND, EVENT_STORM, EVENT_HEAT, EVENT_SNOW]
    weather = choices[rng.randi_range(0, choices.size() - 1)]
    _log("Weather: %s." % weather)

func _update_fire() -> void:
    var keys := active_fire.keys()
    for key in keys:
        var idx := int(key)
        if idx < 0 or idx >= fire_life.size() or fire_life[idx] <= 0:
            active_fire.erase(key)
            continue
        fire_life[idx] -= 1
        if fire_life[idx] <= 0:
            active_fire.erase(key)
            var px := idx % map_w
            var py := int(idx / map_w)
            if tiles[idx] == TILE_FOREST or tiles[idx] == TILE_GRASS or tiles[idx] == TILE_AUTUMN:
                tiles[idx] = TILE_SCORCHED
                dirty_tiles.append(Vector2i(px, py))
        elif rng.randf() < (0.17 if weather == EVENT_WIND or weather == EVENT_HEAT else 0.08):
            var nx := (idx % map_w) + rng.randi_range(-1, 1)
            var ny := int(idx / map_w) + rng.randi_range(-1, 1)
            if nx >= 0 and ny >= 0 and nx < map_w and ny < map_h:
                var nidx := _index(nx, ny)
                var nt := tiles[nidx]
                if nt == TILE_FOREST or nt == TILE_GRASS or nt == TILE_AUTUMN or nt == TILE_FLOWER:
                    fire_life[nidx] = maxi(fire_life[nidx], 15)
                    active_fire[nidx] = true
    if weather == EVENT_RAIN or weather == EVENT_STORM:
        for key2 in active_fire.keys():
            var id2 := int(key2)
            fire_life[id2] = maxi(0, fire_life[id2] - 2)

func _update_disease() -> void:
    for idx in range(disease_life.size()):
        if disease_life[idx] > 0:
            disease_life[idx] -= 1
    for unit in units:
        if int(unit.disease) > 0:
            unit.disease = int(unit.disease) - 1
            if day % 4 == 0:
                unit.hp = int(unit.hp) - 1

func _update_units() -> void:
    # Build a spatial hash once per tick to avoid O(n²) full-population scans.
    var buckets: Dictionary = {}
    for i in range(units.size()):
        var pos := Vector2i(int(units[i].x), int(units[i].y))
        if not buckets.has(pos):
            buckets[pos] = []
        buckets[pos].append(i)
    var dead: Array[int] = []
    for i in range(units.size()):
        var unit: Dictionary = units[i]
        unit.age = int(unit.age) + 1
        unit.cooldown = maxi(0, int(unit.cooldown) - 1)
        if int(unit.hp) <= 0 or int(unit.age) > 6000:
            dead.append(i)
            continue
        var x := int(unit.x)
        var y := int(unit.y)
        var idx := _index(x, y)
        if fire_life[idx] > 0 or _tile(x, y) == TILE_LAVA:
            unit.hp = int(unit.hp) - (2 if int(unit.kind) != UNIT_DRAGON else 1)
        if int(unit.disease) > 0 and day % 5 == 0:
            unit.hp = int(unit.hp) - 1
        if int(unit.team) > 0 and day % 8 == 0:
            _feed_or_starve_unit(unit, x, y)
        var enemy_index := _find_adjacent_enemy(i, x, y, int(unit.team), buckets)
        if enemy_index >= 0:
            if int(unit.cooldown) <= 0:
                var enemy: Dictionary = units[enemy_index]
                enemy.hp = int(enemy.hp) - int(unit.attack)
                unit.cooldown = 2 if int(unit.kind) != UNIT_DRAGON else 1
                _effect(x, y, 3, 0.4)
        elif rng.randf() < (0.78 if int(unit.kind) == UNIT_DRAGON else 0.5):
            _move_unit(unit)
        if int(unit.hp) <= 0:
            dead.append(i)
    dead.reverse()
    for dead_i in dead:
        if dead_i >= 0 and dead_i < units.size():
            units.remove_at(dead_i)

func _find_adjacent_enemy(unit_index: int, x: int, y: int, team: int, buckets: Dictionary) -> int:
    if team == 0:
        return -1
    var candidates: Array[int] = []
    for oy in range(-1, 2):
        for ox in range(-1, 2):
            var p := Vector2i(x + ox, y + oy)
            if buckets.has(p):
                for candidate in buckets[p]:
                    if candidate != unit_index and candidate >= 0 and candidate < units.size():
                        var candidate_unit: Dictionary = units[candidate]
                        var in_range: bool = abs(int(candidate_unit.x) - x) <= 1 and abs(int(candidate_unit.y) - y) <= 1
                        var other_team := int(candidate_unit.team)
                        if in_range and int(candidate_unit.hp) > 0 and other_team > 0 and other_team != team and is_at_war(team, other_team):
                            candidates.append(candidate)
    return candidates[rng.randi_range(0, candidates.size() - 1)] if not candidates.is_empty() else -1

func _move_unit(unit: Dictionary) -> void:
    var kind := int(unit.kind)
    var x := int(unit.x)
    var y := int(unit.y)
    var choices: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
    if int(unit.team) > 0 and rng.randf() < 0.72:
        var target := _nearest_hostile_settlement(int(unit.team), x, y)
        if target.x >= 0:
            var dx := signi(target.x - x)
            var dy := signi(target.y - y)
            choices = [Vector2i(dx, 0), Vector2i(0, dy), Vector2i(dx, dy), Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
    if kind == UNIT_DEER or kind == UNIT_BIRD or kind == UNIT_WOLF:
        choices.shuffle()
    for delta in choices:
        if delta == Vector2i.ZERO:
            continue
        var nx := clampi(x + delta.x, 1, map_w - 2)
        var ny := clampi(y + delta.y, 1, map_h - 2)
        var tile := _tile(nx, ny)
        if tile == TILE_DEEP_WATER or tile == TILE_SHALLOW_WATER or tile == TILE_LAVA or tile == TILE_MOUNTAIN:
            continue
        unit.x = nx
        unit.y = ny
        return

func _nearest_hostile_settlement(team: int, x: int, y: int) -> Vector2i:
    var best := Vector2i(-1, -1)
    var best_distance := 999999
    for settlement in settlements:
        var other_team := int(settlement.team)
        if other_team == team or not is_at_war(team, other_team):
            continue
        var distance: int = abs(int(settlement.x) - x) + abs(int(settlement.y) - y)
        if distance < best_distance:
            best_distance = distance
            best = Vector2i(int(settlement.x), int(settlement.y))
    return best

func _feed_or_starve_unit(unit: Dictionary, x: int, y: int) -> void:
    var nearest: Dictionary = {}
    var best_distance := 999999
    for settlement in settlements:
        if int(settlement.team) != int(unit.team):
            continue
        var distance: int = abs(int(settlement.x) - x) + abs(int(settlement.y) - y)
        if distance < best_distance:
            best_distance = distance
            nearest = settlement
    if not nearest.is_empty() and best_distance <= 10 and int(nearest.food) > 0:
        nearest.food = int(nearest.food) - 1
        unit.hunger = maxi(0, int(unit.hunger) - 2)
    else:
        unit.hunger = int(unit.hunger) + 1
        if int(unit.hunger) > 4:
            unit.hp = int(unit.hp) - 1

func _update_settlements() -> void:
    for settlement in settlements:
        var team := int(settlement.team)
        var faction_index := _faction_index(team)
        if faction_index < 0:
            continue
        var faction: Dictionary = factions[faction_index]
        var pop := int(settlement.population)
        var food := int(settlement.food)
        var consumption := maxi(1, int(ceil(float(pop) / 7.0)))
        food -= consumption
        if food < 0:
            settlement.happiness = maxf(5.0, float(settlement.happiness) - 4.0)
            settlement.population = maxi(1, pop - 1)
        else:
            settlement.happiness = minf(100.0, float(settlement.happiness) + 0.5)
            if food > 18 and pop < 48 and rng.randf() < 0.52:
                pop += 1
                food -= 3
                var recruit_kind := _unit_for_team(team)
                if int(faction.tech) >= 2 and rng.randf() < 0.18:
                    recruit_kind = UNIT_MAGE
                _spawn_unit(recruit_kind, team, int(settlement.x) + rng.randi_range(-2, 2), int(settlement.y) + rng.randi_range(-2, 2))
        settlement.population = pop
        settlement.food = clampi(food + 5, 0, 180)
        settlement.age = int(settlement.age) + 6
        settlement.building_timer = int(settlement.building_timer) + 1
        if pop >= 16:
            settlement.level = maxi(int(settlement.level), 2)
        if pop >= 30:
            settlement.level = maxi(int(settlement.level), 3)
        if int(settlement.building_timer) >= 6 and buildings.size() < 240:
            settlement.building_timer = 0
            _place_building(team, int(settlement.x) + rng.randi_range(-4, 4), int(settlement.y) + rng.randi_range(-4, 4), rng.randi_range(0, 10))

func _update_economy() -> void:
    for faction in factions:
        if not faction.alive:
            continue
        var team := int(faction.id)
        var pop := _team_population(team)
        var farms := _count_buildings(team, 1)
        var lumber := _count_buildings(team, 2)
        var mines := _count_buildings(team, 7)
        var markets := _count_buildings(team, 10)
        faction.food = clampi(int(faction.food) + farms * 5 + int(pop / 16) - int(pop / 20), 0, 9999)
        faction.wood = clampi(int(faction.wood) + lumber * 3 + 1, 0, 9999)
        faction.stone = clampi(int(faction.stone) + mines * 2 + 1, 0, 9999)
        faction.gold = clampi(int(faction.gold) + markets * 2 + int(pop / 20), 0, 9999)
        faction.research = float(faction.research) + 0.8 + markets * 0.12 + pop * 0.008
        if float(faction.research) >= 100.0 and int(faction.tech) < 5:
            faction.research = float(faction.research) - 100.0
            faction.tech = int(faction.tech) + 1
            _log("%s discovered technology tier %d." % [faction.name, faction.tech])
        faction.military = _team_population(team)

func _update_diplomacy() -> void:
    if rng.randf() < 0.12:
        var a := rng.randi_range(1, 4)
        var b := rng.randi_range(1, 4)
        if a != b:
            var key := _relation_key(a, b)
            var current := String(relations.get(key, "neutral"))
            if current == "war":
                relations[key] = "neutral"
                _log("A peace treaty ended the war between %s and %s." % [_faction_name(a), _faction_name(b)])
            elif current == "neutral":
                relations[key] = "alliance" if rng.randf() < 0.25 else "war"
                if relations[key] == "alliance":
                    _log("%s and %s signed an alliance." % [_faction_name(a), _faction_name(b)])
                else:
                    _log("%s and %s declared war." % [_faction_name(a), _faction_name(b)])

func _relation_key(a: int, b: int) -> String:
    return "%d:%d" % [mini(a, b), maxi(a, b)]

func is_at_war(a: int, b: int) -> bool:
    return String(relations.get(_relation_key(a, b), "neutral")) == "war"

func _team_population(team: int) -> int:
    var total := 0
    for unit in units:
        if int(unit.team) == team:
            total += 1
    return total

func _team_settlement_count(team: int) -> int:
    var total := 0
    for settlement in settlements:
        if int(settlement.team) == team:
            total += 1
    return total

func _count_buildings(team: int, kind: int) -> int:
    var total := 0
    for building in buildings:
        if int(building.team) == team and int(building.kind) == kind:
            total += 1
    return total

func _faction_index(team: int) -> int:
    for i in range(factions.size()):
        if int(factions[i].id) == team:
            return i
    return -1

func _faction_name(team: int) -> String:
    var idx := _faction_index(team)
    return String(factions[idx].name) if idx >= 0 else "Wildlands"

func _effect(x: int, y: int, kind: int, life: float) -> void:
    if particles.size() >= particle_cap:
        particles.pop_front()
    particles.append({"x": x, "y": y, "kind": kind, "life": life, "max_life": life, "phase": rng.randf() * TAU})

func _update_particles(delta: float) -> void:
    for i in range(particles.size() - 1, -1, -1):
        particles[i].life = float(particles[i].life) - delta
        if float(particles[i].life) <= 0.0:
            particles.remove_at(i)

func _log(message: String) -> void:
    event_log.push_front("Day %d · %s" % [day, message])
    while event_log.size() > 10:
        event_log.pop_back()

func mark_all_dirty() -> void:
    dirty_tiles.clear()
    for y in range(map_h):
        for x in range(map_w):
            dirty_tiles.append(Vector2i(x, y))

func consume_dirty_tiles() -> Array[Vector2i]:
    var result := dirty_tiles.duplicate()
    dirty_tiles.clear()
    return result

func to_save_dict() -> Dictionary:
    var faction_save: Array = []
    for faction in factions:
        var saved_faction: Dictionary = faction.duplicate(true)
        saved_faction["color"] = Color(faction.color).to_html(true)
        faction_save.append(saved_faction)
    return {
        "schema": 2,
        "map_w": map_w,
        "map_h": map_h,
        "seed": seed_value,
        "world_name": world_name,
        "day": day,
        "season_index": season_index,
        "weather": weather,
        "quality": simulation_quality,
        "tiles": Array(tiles),
        "variations": Array(variations),
        "decorations": Array(decorations),
        "fire_life": Array(fire_life),
        "disease_life": Array(disease_life),
        "units": units,
        "settlements": settlements,
        "buildings": buildings,
        "factions": faction_save,
        "relations": relations,
        "next_unit_id": _next_unit_id,
        "next_settlement_id": _next_settlement_id
    }

func load_save_dict(data: Dictionary) -> bool:
    var schema := int(data.get("schema", data.get("version", 0)))
    if schema != 1 and schema != 2:
        return false
    var width := int(data.get("map_w", 64 if schema == 1 else map_w))
    var height := int(data.get("map_h", 34 if schema == 1 else map_h))
    if width < 32 or height < 24 or width > 128 or height > 80:
        return false
    var restored_quality := String(data.get("quality", simulation_quality))
    if restored_quality != "Low" and restored_quality != "Medium" and restored_quality != "High" and restored_quality != "Ultra":
        restored_quality = "Low"
    simulation_quality = restored_quality
    _apply_quality(simulation_quality)
    map_w = width
    map_h = height
    var expected := map_w * map_h
    var source_tiles: Array = data.get("tiles", [])
    if source_tiles.size() != expected:
        return false
    if schema == 1:
        var migrated_tiles := PackedInt32Array()
        migrated_tiles.resize(expected)
        var old_tile_map := [TILE_GRASS, TILE_DEEP_WATER, TILE_FOREST, TILE_SAND, TILE_MOUNTAIN, TILE_LAVA]
        for tile_index in range(expected):
            var old_id := clampi(int(source_tiles[tile_index]), 0, old_tile_map.size() - 1)
            migrated_tiles[tile_index] = old_tile_map[old_id]
        tiles = migrated_tiles
    else:
        tiles = PackedInt32Array(source_tiles)
    variations = PackedInt32Array(data.get("variations", []))
    if variations.size() != expected:
        variations.resize(expected)
    decorations = PackedInt32Array(data.get("decorations", []))
    if decorations.size() != expected:
        decorations.resize(expected)
        decorations.fill(-1)
    fire_life = PackedInt32Array(data.get("fire_life", []))
    if fire_life.size() != expected:
        fire_life.resize(expected)
    disease_life = PackedInt32Array(data.get("disease_life", []))
    if disease_life.size() != expected:
        disease_life.resize(expected)
    units.clear()
    for unit_item in data.get("units", []):
        if unit_item is Dictionary and units.size() < unit_cap:
            var restored_unit: Dictionary = unit_item.duplicate(true)
            if schema == 1 and int(restored_unit.get("kind", 0)) == 2:
                restored_unit["kind"] = UNIT_DRAGON
            restored_unit["x"] = clampi(int(restored_unit.get("x", 1)), 0, map_w - 1)
            restored_unit["y"] = clampi(int(restored_unit.get("y", 1)), 0, map_h - 1)
            restored_unit["hp"] = int(restored_unit.get("hp", 20))
            restored_unit["max_hp"] = int(restored_unit.get("max_hp", maxi(1, int(restored_unit["hp"]))))
            restored_unit["attack"] = int(restored_unit.get("attack", 4))
            restored_unit["age"] = int(restored_unit.get("age", 0))
            restored_unit["hunger"] = int(restored_unit.get("hunger", 0))
            restored_unit["cooldown"] = int(restored_unit.get("cooldown", 0))
            restored_unit["disease"] = int(restored_unit.get("disease", 0))
            restored_unit["target_x"] = int(restored_unit.get("target_x", restored_unit["x"]))
            restored_unit["target_y"] = int(restored_unit.get("target_y", restored_unit["y"]))
            units.append(restored_unit)
    settlements.clear()
    for settlement_item in data.get("settlements", []):
        if settlement_item is Dictionary and settlements.size() < 64:
            var restored_settlement: Dictionary = settlement_item.duplicate(true)
            restored_settlement["x"] = clampi(int(restored_settlement.get("x", 1)), 0, map_w - 1)
            restored_settlement["y"] = clampi(int(restored_settlement.get("y", 1)), 0, map_h - 1)
            restored_settlement["population"] = int(restored_settlement.get("population", 1))
            restored_settlement["food"] = int(restored_settlement.get("food", 0))
            restored_settlement["level"] = clampi(int(restored_settlement.get("level", 1)), 1, 3)
            restored_settlement["age"] = int(restored_settlement.get("age", 0))
            restored_settlement["happiness"] = float(restored_settlement.get("happiness", 70.0))
            restored_settlement["loyalty"] = float(restored_settlement.get("loyalty", 100.0))
            restored_settlement["building_timer"] = int(restored_settlement.get("building_timer", 0))
            settlements.append(restored_settlement)
    buildings.clear()
    for building_item in data.get("buildings", []):
        if building_item is Dictionary and buildings.size() < 260:
            var restored_building: Dictionary = building_item.duplicate(true)
            restored_building["x"] = clampi(int(restored_building.get("x", 1)), 0, map_w - 1)
            restored_building["y"] = clampi(int(restored_building.get("y", 1)), 0, map_h - 1)
            restored_building["kind"] = clampi(int(restored_building.get("kind", 0)), 0, 11)
            buildings.append(restored_building)
    var incoming_factions: Array = data.get("factions", [])
    factions.clear()
    for faction_item in incoming_factions:
        if faction_item is Dictionary:
            var restored_faction: Dictionary = faction_item.duplicate(true)
            if restored_faction.get("color", null) is String:
                restored_faction["color"] = Color.from_string(String(restored_faction["color"]), Color.WHITE)
            factions.append(restored_faction)
    if factions.is_empty():
        _create_factions()
    relations = data.get("relations", relations)
    active_fire.clear()
    for i in range(fire_life.size()):
        if fire_life[i] > 0:
            active_fire[i] = true
    seed_value = int(data.get("seed", seed_value))
    world_name = String(data.get("world_name", "Restored World"))
    day = maxi(1, int(data.get("day", data.get("world_day", 1))))
    season_index = posmod(int(data.get("season_index", int(day / 30.0))), 4)
    weather = String(data.get("weather", data.get("current_weather", EVENT_CLEAR)))
    _next_unit_id = int(data.get("next_unit_id", units.size() + 1))
    _next_settlement_id = int(data.get("next_settlement_id", settlements.size() + 1))
    particles.clear()
    event_log.clear()
    _log("World save restored.")
    mark_all_dirty()
    return true
