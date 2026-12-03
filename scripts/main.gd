extends Node2D

const SimScript = preload("res://scripts/simulation.gd")
const CELL := 32
const CHUNK_TILES := 10
const TICK_SECONDS := 0.42

const BRUSH_HUMAN := 40
const BRUSH_ORC := 41
const BRUSH_ELF := 42
const BRUSH_DWARF := 43
const BRUSH_SKELETON := 44
const BRUSH_MAGE := 45
const BRUSH_DEER := 46
const BRUSH_WOLF := 47
const BRUSH_TROLL := 48
const BRUSH_DRAGON := 49
const BRUSH_GOLEM := 50
const BRUSH_BIRD := 51
const BRUSH_SETTLEMENT := 60
const BRUSH_FOREST := 61
const BRUSH_FIRE := 70
const BRUSH_METEOR := 71
const BRUSH_PLAGUE := 72
const BRUSH_QUAKE := 73
const BRUSH_RAIN := 74
const BRUSH_STORM := 75
const BRUSH_HEAT := 76
const BRUSH_BLESSING := 77
const BRUSH_ERASE := 80

var sim = SimScript.new()
var camera: Camera2D
var terrain_image: Image
var decoration_image: Image
var terrain_texture: Texture2D
var unit_texture: Texture2D
var building_texture: Texture2D
var effect_texture: Texture2D
var decoration_texture: Texture2D
var chunk_textures: Dictionary = {}
var dirty_chunks: Dictionary = {}
var tick_accumulator := 0.0
var simulation_speed := 1.0
var paused := false
var selected_brush := 0
var brush_radius := 1
var show_grid := false
var show_borders := true
var show_effects := true
var mouse_panning := false
var last_pointer := Vector2.ZERO
var last_paint_cell := Vector2i(-999, -999)
var active_touches: Dictionary = {}
var primary_paint_touch := -1
var last_pinch_distance := 0.0
var audio_player: AudioStreamPlayer
var sound_effects: Dictionary = {}
var status_label: Label
var tool_label: Label
var notice_label: Label
var minimap: TextureRect
var minimap_image: Image
var minimap_texture: ImageTexture
var notice := "Choose a power, then tap or drag across the world."
var quality_option: OptionButton
var fps_label: Label
var frame_counter := 0
var fps_timer := 0.0
var cached_fps := 0
var weather_rng := RandomNumberGenerator.new()
var info_dialog: AcceptDialog
var save_slot_option: OptionButton
var world_size_option: OptionButton
var selected_world_size := Vector2i(80, 48)
var save_slot := 1

func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _load_art()
    _load_audio()
    weather_rng.randomize()
    _create_camera()
    sim.configure(80, 48, "Low")
    Engine.max_fps = 30
    _rebuild_all_chunks()
    _build_ui()
    _update_minimap()
    _refresh_status()
    queue_redraw()

func _load_art() -> void:
    terrain_image = Image.load_from_file("res://assets/terrain_atlas.png")
    decoration_image = Image.load_from_file("res://assets/decoration_atlas.png")
    terrain_texture = ImageTexture.create_from_image(terrain_image)
    decoration_texture = ImageTexture.create_from_image(decoration_image)
    unit_texture = load("res://assets/unit_atlas.png")
    building_texture = load("res://assets/building_atlas.png")
    effect_texture = load("res://assets/effects_atlas.png")

func _load_audio() -> void:
    audio_player = AudioStreamPlayer.new()
    audio_player.volume_db = -10.0
    add_child(audio_player)
    sound_effects = {
        "fire": load("res://audio/fire_whoosh.wav"),
        "meteor": load("res://audio/meteor_impact.wav"),
        "blessing": load("res://audio/arcane_blessing.wav"),
        "ui": load("res://audio/ui_tick.wav")
    }

func _play_sfx(effect_name: String) -> void:
    if not is_instance_valid(audio_player) or not sound_effects.has(effect_name):
        return
    var stream: AudioStream = sound_effects[effect_name]
    if stream == null:
        return
    if audio_player.playing and audio_player.stream == stream:
        return
    audio_player.stream = stream
    audio_player.play()

func _create_camera() -> void:
    camera = Camera2D.new()
    camera.name = "WorldCamera"
    camera.position = Vector2(sim.map_w * CELL * 0.5, sim.map_h * CELL * 0.5)
    camera.zoom = Vector2(0.48, 0.48)
    camera.position_smoothing_enabled = false
    add_child(camera)
    camera.make_current()

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 10
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    layer.add_child(root)

    var top := PanelContainer.new()
    top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    top.offset_bottom = 50
    top.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.095, 0.105, 0.96), Color(0.25, 0.40, 0.35)))
    root.add_child(top)
    var top_row := HBoxContainer.new()
    top_row.add_theme_constant_override("separation", 12)
    top.add_child(top_row)
    var logo := TextureRect.new()
    logo.texture = load("res://assets/app_icon.png")
    logo.custom_minimum_size = Vector2(38, 38)
    logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    top_row.add_child(logo)
    var title := Label.new()
    title.text = "TERRAFORGE  /  HYBRID SANDBOX"
    title.add_theme_font_size_override("font_size", 16)
    title.add_theme_color_override("font_color", Color(0.84, 0.91, 0.79))
    top_row.add_child(title)
    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_row.add_child(spacer)
    fps_label = Label.new()
    fps_label.add_theme_font_size_override("font_size", 12)
    fps_label.add_theme_color_override("font_color", Color(0.67, 0.81, 0.75))
    top_row.add_child(fps_label)
    status_label = Label.new()
    status_label.add_theme_font_size_override("font_size", 12)
    status_label.add_theme_color_override("font_color", Color(0.93, 0.89, 0.68))
    top_row.add_child(status_label)

    minimap = TextureRect.new()
    minimap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    minimap.custom_minimum_size = Vector2(154, 92)
    minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    minimap.position = Vector2(-166, 58)
    minimap.mouse_filter = Control.MOUSE_FILTER_STOP
    minimap.gui_input.connect(_on_minimap_input)
    root.add_child(minimap)

    var bottom := PanelContainer.new()
    bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    bottom.offset_top = -182
    bottom.add_theme_stylebox_override("panel", _panel_style(Color(0.045, 0.075, 0.084, 0.97), Color(0.21, 0.34, 0.31)))
    root.add_child(bottom)
    var bottom_col := VBoxContainer.new()
    bottom_col.add_theme_constant_override("separation", 3)
    bottom.add_child(bottom_col)
    tool_label = Label.new()
    tool_label.text = "POWER: Grass | Drag to paint · right-drag to move · wheel to zoom"
    tool_label.add_theme_font_size_override("font_size", 13)
    tool_label.add_theme_color_override("font_color", Color(0.85, 0.91, 0.82))
    bottom_col.add_child(tool_label)
    notice_label = Label.new()
    notice_label.text = notice
    notice_label.add_theme_font_size_override("font_size", 11)
    notice_label.add_theme_color_override("font_color", Color(0.65, 0.78, 0.72))
    bottom_col.add_child(notice_label)

    _add_tool_row(bottom_col, "TERRAIN", [
        ["Grass", SimScript.TILE_GRASS], ["Meadow", SimScript.TILE_FLOWER], ["Forest", SimScript.TILE_FOREST], ["Shallow", SimScript.TILE_SHALLOW_WATER], ["Deep", SimScript.TILE_DEEP_WATER], ["Sand", SimScript.TILE_SAND], ["Mountain", SimScript.TILE_MOUNTAIN], ["Snow", SimScript.TILE_SNOW], ["Lava", SimScript.TILE_LAVA], ["Swamp", SimScript.TILE_SWAMP], ["Fertile", SimScript.TILE_FERTILE], ["Crystal", SimScript.TILE_CRYSTAL]
    ])
    _add_tool_row(bottom_col, "LIFE", [
        ["Human", BRUSH_HUMAN], ["Orc", BRUSH_ORC], ["Elf", BRUSH_ELF], ["Dwarf", BRUSH_DWARF], ["Skeleton", BRUSH_SKELETON], ["Mage", BRUSH_MAGE], ["Deer", BRUSH_DEER], ["Wolf", BRUSH_WOLF], ["Troll", BRUSH_TROLL], ["Dragon", BRUSH_DRAGON], ["Golem", BRUSH_GOLEM], ["Bird", BRUSH_BIRD], ["Village", BRUSH_SETTLEMENT]
    ])
    _add_tool_row(bottom_col, "NATURE / EVENTS", [
        ["Forest", BRUSH_FOREST], ["Fire", BRUSH_FIRE], ["Meteor", BRUSH_METEOR], ["Plague", BRUSH_PLAGUE], ["Quake", BRUSH_QUAKE], ["Rain", BRUSH_RAIN], ["Storm", BRUSH_STORM], ["Heatwave", BRUSH_HEAT], ["Blessing", BRUSH_BLESSING], ["Erase", BRUSH_ERASE]
    ])

    var action_scroll := ScrollContainer.new()
    action_scroll.custom_minimum_size = Vector2(0, 36)
    action_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    action_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    bottom_col.add_child(action_scroll)
    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 5)
    action_scroll.add_child(actions)
    _add_action_button(actions, "Pause", _toggle_pause, 68)
    _add_action_button(actions, "1×", _set_speed.bind(1.0), 48)
    _add_action_button(actions, "2×", _set_speed.bind(2.0), 48)
    _add_action_button(actions, "4×", _set_speed.bind(4.0), 48)
    _add_action_button(actions, "Brush −", _change_brush.bind(-1), 72)
    _add_action_button(actions, "Brush +", _change_brush.bind(1), 72)
    _add_action_button(actions, "Grid", _toggle_grid, 54)
    _add_action_button(actions, "Save", _save_world, 58)
    _add_action_button(actions, "Load", _load_world, 58)
    _add_action_button(actions, "New", _new_world, 54)
    _add_action_button(actions, "Kingdoms", _show_kingdoms, 76)
    _add_action_button(actions, "Chronicle", _show_chronicle, 76)
    save_slot_option = OptionButton.new()
    save_slot_option.add_item("Slot 1", 1)
    save_slot_option.add_item("Slot 2", 2)
    save_slot_option.add_item("Slot 3", 3)
    save_slot_option.select(0)
    save_slot_option.item_selected.connect(_on_save_slot_selected)
    save_slot_option.custom_minimum_size = Vector2(82, 32)
    actions.add_child(save_slot_option)
    world_size_option = OptionButton.new()
    world_size_option.add_item("Small", 0)
    world_size_option.add_item("Standard", 1)
    world_size_option.add_item("Large", 2)
    world_size_option.add_item("Huge", 3)
    world_size_option.select(1)
    world_size_option.item_selected.connect(_on_world_size_selected)
    world_size_option.custom_minimum_size = Vector2(88, 32)
    actions.add_child(world_size_option)
    quality_option = OptionButton.new()
    quality_option.add_item("Low", 0)
    quality_option.add_item("Medium", 1)
    quality_option.add_item("High", 2)
    quality_option.add_item("Ultra", 3)
    quality_option.select(0)
    quality_option.item_selected.connect(_on_quality_selected)
    quality_option.custom_minimum_size = Vector2(94, 32)
    actions.add_child(quality_option)
    info_dialog = AcceptDialog.new()
    info_dialog.title = "World Ledger"
    layer.add_child(info_dialog)

func _panel_style(bg: Color, border: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = bg
    style.border_color = border
    style.set_border_width_all(1)
    style.corner_radius_top_left = 7
    style.corner_radius_top_right = 7
    style.corner_radius_bottom_left = 7
    style.corner_radius_bottom_right = 7
    style.content_margin_left = 8
    style.content_margin_right = 8
    style.content_margin_top = 5
    style.content_margin_bottom = 5
    return style

func _add_tool_row(parent: VBoxContainer, group_name: String, tools: Array) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 4)
    parent.add_child(row)
    var group := Label.new()
    group.text = group_name
    group.custom_minimum_size = Vector2(112, 28)
    group.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    group.add_theme_font_size_override("font_size", 10)
    group.add_theme_color_override("font_color", Color(0.55, 0.72, 0.64))
    row.add_child(group)
    var scroll := ScrollContainer.new()
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.custom_minimum_size = Vector2(0, 31)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    row.add_child(scroll)
    var tool_box := HBoxContainer.new()
    tool_box.add_theme_constant_override("separation", 4)
    scroll.add_child(tool_box)
    for item in tools:
        _add_tool_button(tool_box, String(item[0]), int(item[1]))

func _add_tool_button(parent: HBoxContainer, caption: String, brush_id: int) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(72, 28)
    button.add_theme_font_size_override("font_size", 11)
    button.add_theme_stylebox_override("normal", _panel_style(Color(0.10, 0.16, 0.16), Color(0.20, 0.32, 0.28)))
    button.add_theme_stylebox_override("hover", _panel_style(Color(0.17, 0.27, 0.23), Color(0.49, 0.66, 0.49)))
    button.pressed.connect(_set_brush.bind(brush_id))
    parent.add_child(button)

func _add_action_button(parent: HBoxContainer, caption: String, action: Callable, width: float) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(width, 31)
    button.add_theme_font_size_override("font_size", 11)
    button.pressed.connect(action)
    parent.add_child(button)

func _set_brush(brush_id: int) -> void:
    selected_brush = brush_id
    _play_sfx("ui")
    var label := _brush_name(brush_id)
    tool_label.text = "POWER: %s  ·  Brush %d" % [label, brush_radius]
    notice = "%s selected." % label
    _refresh_status()

func _brush_name(id: int) -> String:
    if id >= 0 and id < SimScript.TILE_COUNT:
        return SimScript.TILE_NAMES[id]
    var names := {
        BRUSH_HUMAN: "Human", BRUSH_ORC: "Orc", BRUSH_ELF: "Elf", BRUSH_DWARF: "Dwarf", BRUSH_SKELETON: "Skeleton", BRUSH_MAGE: "Mage", BRUSH_DEER: "Deer", BRUSH_WOLF: "Wolf", BRUSH_TROLL: "Troll", BRUSH_DRAGON: "Dragon", BRUSH_GOLEM: "Golem", BRUSH_BIRD: "Bird", BRUSH_SETTLEMENT: "Settlement", BRUSH_FOREST: "Forest Grove", BRUSH_FIRE: "Fire", BRUSH_METEOR: "Meteor", BRUSH_PLAGUE: "Plague", BRUSH_QUAKE: "Earthquake", BRUSH_RAIN: "Rain", BRUSH_STORM: "Storm", BRUSH_HEAT: "Heatwave", BRUSH_BLESSING: "Blessing", BRUSH_ERASE: "Erase"
    }
    return String(names.get(id, "Power"))

func _toggle_pause() -> void:
    paused = not paused
    notice = "Simulation paused." if paused else "Simulation resumed."
    _refresh_status()

func _set_speed(value: float) -> void:
    simulation_speed = value
    paused = false
    notice = "Simulation speed set to %sx." % str(value)
    _refresh_status()

func _change_brush(delta: int) -> void:
    brush_radius = clampi(brush_radius + delta, 1, 5)
    tool_label.text = "POWER: %s  ·  Brush %d" % [_brush_name(selected_brush), brush_radius]

func _toggle_grid() -> void:
    show_grid = not show_grid
    queue_redraw()

func _on_save_slot_selected(index: int) -> void:
    save_slot = clampi(index + 1, 1, 3)
    notice = "Save slot %d selected." % save_slot
    _refresh_status()

func _on_world_size_selected(index: int) -> void:
    var sizes := [Vector2i(64, 40), Vector2i(80, 48), Vector2i(112, 64), Vector2i(128, 80)]
    selected_world_size = sizes[clampi(index, 0, sizes.size() - 1)]
    notice = "World size will apply to the next new world: %d × %d." % [selected_world_size.x, selected_world_size.y]
    _refresh_status()

func _on_quality_selected(index: int) -> void:
    var labels := ["Low", "Medium", "High", "Ultra"]
    sim.simulation_quality = labels[clampi(index, 0, 3)]
    sim._apply_quality(sim.simulation_quality)
    Engine.max_fps = 30 if sim.simulation_quality == "Low" else 60
    # Trim existing populations safely when dropping the active cap.
    while sim.units.size() > sim.unit_cap:
        sim.units.pop_back()
    while sim.particles.size() > sim.particle_cap:
        sim.particles.pop_front()
    notice = "%s performance preset applied." % sim.simulation_quality
    _refresh_status()

func _show_kingdoms() -> void:
    var lines: Array[String] = []
    lines.append("WORLD: %s  ·  DAY %d" % [sim.world_name, sim.day])
    lines.append("Season: %s  ·  Weather: %s" % [SimScript.SEASONS[sim.season_index], sim.weather])
    lines.append("")
    for faction in sim.factions:
        lines.append("%s — %s" % [String(faction.name), String(faction.culture)])
        lines.append("Population: %d  ·  Tech: %d  ·  Military: %d" % [sim._team_population(int(faction.id)), int(faction.tech), int(faction.military)])
        lines.append("Food %d  /  Wood %d  /  Stone %d  /  Gold %d" % [int(faction.food), int(faction.wood), int(faction.stone), int(faction.gold)])
        lines.append("")
    lines.append("Relations")
    for relation_key in sim.relations.keys():
        lines.append("%s  ·  %s" % [String(relation_key).replace(":", " ↔ "), String(sim.relations[relation_key]).to_upper()])
    info_dialog.dialog_text = "\n".join(lines)
    info_dialog.popup_centered(Vector2i(460, 540))

func _show_chronicle() -> void:
    var lines: Array[String] = ["WORLD CHRONICLE", ""]
    for entry in sim.event_log:
        lines.append(entry)
    if sim.event_log.is_empty():
        lines.append("No major events have been recorded yet.")
    info_dialog.dialog_text = "\n".join(lines)
    info_dialog.popup_centered(Vector2i(440, 420))

func _process(delta: float) -> void:
    fps_timer += delta
    frame_counter += 1
    if fps_timer >= 0.5:
        cached_fps = int(round(float(frame_counter) / fps_timer))
        frame_counter = 0
        fps_timer = 0.0
        if is_instance_valid(fps_label):
            fps_label.text = "%d FPS" % cached_fps
    if not paused:
        tick_accumulator += delta * simulation_speed
        var steps := 0
        var max_steps := 2 if sim.simulation_quality == "Low" else 3
        while tick_accumulator >= TICK_SECONDS and steps < max_steps:
            tick_accumulator -= TICK_SECONDS
            sim.tick()
            steps += 1
        if steps > 0:
            _consume_dirty_tiles()
            _update_minimap()
            _refresh_status()
    queue_redraw()

func _consume_dirty_tiles() -> void:
    for cell in sim.consume_dirty_tiles():
        var key := Vector2i(int(cell.x / CHUNK_TILES), int(cell.y / CHUNK_TILES))
        dirty_chunks[key] = true
    for key in dirty_chunks.keys():
        _rebuild_chunk(key)
    dirty_chunks.clear()

func _rebuild_all_chunks() -> void:
    chunk_textures.clear()
    var count_x := int(ceil(float(sim.map_w) / CHUNK_TILES))
    var count_y := int(ceil(float(sim.map_h) / CHUNK_TILES))
    for cy in range(count_y):
        for cx in range(count_x):
            _rebuild_chunk(Vector2i(cx, cy))
    sim.consume_dirty_tiles()

func _rebuild_chunk(key: Vector2i) -> void:
    var image := Image.create(CHUNK_TILES * CELL, CHUNK_TILES * CELL, false, Image.FORMAT_RGBA8)
    image.fill(Color(0.015, 0.04, 0.05, 1.0))
    for local_y in range(CHUNK_TILES):
        for local_x in range(CHUNK_TILES):
            var x := key.x * CHUNK_TILES + local_x
            var y := key.y * CHUNK_TILES + local_y
            if x >= sim.map_w or y >= sim.map_h:
                continue
            var idx: int = y * int(sim.map_w) + x
            var tile_id := clampi(sim.tiles[idx], 0, SimScript.TILE_COUNT - 1)
            var src := Rect2i((tile_id % 8) * 32, int(tile_id / 8) * 32, 32, 32)
            var dst := Vector2i(local_x * CELL, local_y * CELL)
            image.blit_rect(terrain_image, src, dst)
            var decor_id := int(sim.decorations[idx])
            if decor_id >= 0:
                var decor_src := Rect2i((decor_id % 8) * 32, int(decor_id / 8) * 32, 32, 32)
                image.blend_rect(decoration_image, decor_src, dst)
    chunk_textures[key] = ImageTexture.create_from_image(image)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        var e := event as InputEventMouseButton
        if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
            _zoom_at(e.position, 1.12)
        elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
            _zoom_at(e.position, 1.0 / 1.12)
        elif (e.button_index == MOUSE_BUTTON_RIGHT or e.button_index == MOUSE_BUTTON_MIDDLE):
            mouse_panning = e.pressed
            last_pointer = e.position
        elif e.button_index == MOUSE_BUTTON_LEFT and e.pressed and _is_world_screen_position(e.position):
            var world := _screen_to_world(e.position)
            _use_tool_at(world)
            last_paint_cell = _world_to_cell(world)
    elif event is InputEventMouseMotion:
        var m := event as InputEventMouseMotion
        if mouse_panning:
            camera.position -= m.relative / camera.zoom.x
            _clamp_camera_to_world()
        elif (m.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and _is_world_screen_position(m.position):
            var world := _screen_to_world(m.position)
            var cell := _world_to_cell(world)
            if cell != last_paint_cell:
                _use_tool_at(world)
                last_paint_cell = cell
    elif event is InputEventScreenTouch:
        var touch := event as InputEventScreenTouch
        if touch.pressed:
            active_touches[touch.index] = touch.position
            if active_touches.size() == 1 and _is_world_screen_position(touch.position):
                primary_paint_touch = touch.index
                _use_tool_at(_screen_to_world(touch.position))
                last_paint_cell = _world_to_cell(_screen_to_world(touch.position))
            elif active_touches.size() >= 2:
                primary_paint_touch = -1
                last_pinch_distance = _touch_distance()
        else:
            active_touches.erase(touch.index)
            if touch.index == primary_paint_touch:
                primary_paint_touch = -1
            if active_touches.size() < 2:
                last_pinch_distance = 0.0
                if active_touches.size() == 1 and primary_paint_touch == -1:
                    var remaining_id = active_touches.keys()[0]
                    var remaining_position: Vector2 = active_touches[remaining_id]
                    if _is_world_screen_position(remaining_position):
                        primary_paint_touch = int(remaining_id)
                        last_paint_cell = _world_to_cell(_screen_to_world(remaining_position))
    elif event is InputEventScreenDrag:
        var drag := event as InputEventScreenDrag
        active_touches[drag.index] = drag.position
        if active_touches.size() >= 2:
            # Two-finger gesture pans and pinches; single finger paints.
            camera.position -= drag.relative / camera.zoom.x
            _clamp_camera_to_world()
            var pinch_now := _touch_distance()
            if last_pinch_distance > 0.0 and pinch_now > 0.0:
                var zoom_factor := pinch_now / last_pinch_distance
                camera.zoom = Vector2(clampf(camera.zoom.x * zoom_factor, 0.24, 1.35), clampf(camera.zoom.y * zoom_factor, 0.24, 1.35))
                _clamp_camera_to_world()
            last_pinch_distance = pinch_now
        elif drag.index == primary_paint_touch and _is_world_screen_position(drag.position):
            var touch_world := _screen_to_world(drag.position)
            var touch_cell := _world_to_cell(touch_world)
            if touch_cell != last_paint_cell:
                _use_tool_at(touch_world)
                last_paint_cell = touch_cell

func _touch_distance() -> float:
    if active_touches.size() < 2:
        return 0.0
    var positions: Array = active_touches.values()
    return Vector2(positions[0]).distance_to(Vector2(positions[1]))

func _is_world_screen_position(point: Vector2) -> bool:
    var h := get_viewport_rect().size.y
    return point.y > 52.0 and point.y < h - 190.0

func _screen_to_world(point: Vector2) -> Vector2:
    return get_viewport().get_canvas_transform().affine_inverse() * point

func _world_to_cell(point: Vector2) -> Vector2i:
    return Vector2i(floori(point.x / CELL), floori(point.y / CELL))

func _zoom_at(screen_position: Vector2, factor: float) -> void:
    var before := _screen_to_world(screen_position)
    var next_zoom := clampf(camera.zoom.x * factor, 0.24, 1.35)
    camera.zoom = Vector2(next_zoom, next_zoom)
    var after := _screen_to_world(screen_position)
    camera.position += before - after
    _clamp_camera_to_world()

func _clamp_camera_to_world() -> void:
    var half := get_viewport_rect().size * 0.5 / camera.zoom
    var world_size := Vector2(sim.map_w * CELL, sim.map_h * CELL)
    var min_x := half.x
    var max_x := world_size.x - half.x
    var min_y := half.y
    var max_y := world_size.y - half.y
    camera.position.x = world_size.x * 0.5 if max_x < min_x else clampf(camera.position.x, min_x, max_x)
    camera.position.y = world_size.y * 0.5 if max_y < min_y else clampf(camera.position.y, min_y, max_y)

func _use_tool_at(world_position: Vector2) -> void:
    var center := _world_to_cell(world_position)
    if center.x < 0 or center.y < 0 or center.x >= sim.map_w or center.y >= sim.map_h:
        return
    var changed := false
    var one_shot := selected_brush == BRUSH_METEOR or selected_brush == BRUSH_PLAGUE or selected_brush == BRUSH_QUAKE or selected_brush == BRUSH_RAIN or selected_brush == BRUSH_STORM or selected_brush == BRUSH_HEAT or selected_brush == BRUSH_BLESSING
    var active_radius := 1 if one_shot else brush_radius
    for oy in range(-active_radius + 1, active_radius):
        for ox in range(-active_radius + 1, active_radius):
            if Vector2(float(ox), float(oy)).length() > float(active_radius):
                continue
            var x := center.x + ox
            var y := center.y + oy
            if x < 0 or y < 0 or x >= sim.map_w or y >= sim.map_h:
                continue
            _apply_brush(x, y)
            changed = true
    if changed:
        _consume_dirty_tiles()
        _update_minimap()
        _refresh_status()
        queue_redraw()

func _apply_brush(x: int, y: int) -> void:
    if selected_brush >= 0 and selected_brush < SimScript.TILE_COUNT:
        sim.paint_tile(x, y, selected_brush)
        notice = "%s terrain painted." % SimScript.TILE_NAMES[selected_brush]
    elif selected_brush >= BRUSH_HUMAN and selected_brush <= BRUSH_BIRD:
        var map_kind := {
            BRUSH_HUMAN: SimScript.UNIT_HUMAN, BRUSH_ORC: SimScript.UNIT_ORC, BRUSH_ELF: SimScript.UNIT_ELF, BRUSH_DWARF: SimScript.UNIT_DWARF, BRUSH_SKELETON: SimScript.UNIT_SKELETON, BRUSH_MAGE: SimScript.UNIT_MAGE, BRUSH_DEER: SimScript.UNIT_DEER, BRUSH_WOLF: SimScript.UNIT_WOLF, BRUSH_TROLL: SimScript.UNIT_TROLL, BRUSH_DRAGON: SimScript.UNIT_DRAGON, BRUSH_GOLEM: SimScript.UNIT_GOLEM, BRUSH_BIRD: SimScript.UNIT_BIRD
        }
        sim.spawn_tool(int(map_kind[selected_brush]), x, y)
        notice = "%s spawned." % _brush_name(selected_brush)
    elif selected_brush == BRUSH_SETTLEMENT:
        sim.create_settlement(x, y)
        notice = "Settlement founded."
    elif selected_brush == BRUSH_FOREST:
        for oy in range(-2, 3):
            for ox in range(-2, 3):
                if Vector2(float(ox), float(oy)).length() <= 2.4:
                    sim.paint_tile(x + ox, y + oy, SimScript.TILE_FOREST)
        notice = "A forest grove has grown."
    elif selected_brush == BRUSH_FIRE:
        sim.ignite(x, y)
        _play_sfx("fire")
        notice = "Wildfire started."
    elif selected_brush == BRUSH_METEOR:
        sim.meteor(x, y)
        _play_sfx("meteor")
        notice = "Meteor impact."
    elif selected_brush == BRUSH_PLAGUE:
        sim.trigger_event("Plague", x, y)
        notice = "Plague outbreak triggered."
    elif selected_brush == BRUSH_QUAKE:
        sim.trigger_event("Earthquake", x, y)
        notice = "Earthquake triggered."
    elif selected_brush == BRUSH_RAIN:
        sim.trigger_event("Rain")
        notice = "Rain summoned."
    elif selected_brush == BRUSH_STORM:
        sim.trigger_event("Storm")
        notice = "Storm summoned."
    elif selected_brush == BRUSH_HEAT:
        sim.trigger_event("Heatwave")
        notice = "Heatwave summoned."
    elif selected_brush == BRUSH_BLESSING:
        sim.trigger_event("Blessing")
        _play_sfx("blessing")
        notice = "A blessing spread across the kingdoms."
    elif selected_brush == BRUSH_ERASE:
        _erase_near(x, y)
        notice = "Nearby units and structures erased."

func _erase_near(x: int, y: int) -> void:
    for i in range(sim.units.size() - 1, -1, -1):
        if abs(int(sim.units[i].x) - x) <= 2 and abs(int(sim.units[i].y) - y) <= 2:
            sim.units.remove_at(i)
    for j in range(sim.buildings.size() - 1, -1, -1):
        if abs(int(sim.buildings[j].x) - x) <= 2 and abs(int(sim.buildings[j].y) - y) <= 2:
            sim.buildings.remove_at(j)
    for k in range(sim.settlements.size() - 1, -1, -1):
        if abs(int(sim.settlements[k].x) - x) <= 2 and abs(int(sim.settlements[k].y) - y) <= 2:
            sim.settlements.remove_at(k)

func _update_minimap() -> void:
    if not is_instance_valid(minimap):
        return
    var w: int = int(sim.map_w)
    var h: int = int(sim.map_h)
    minimap_image = Image.create(w, h, false, Image.FORMAT_RGBA8)
    var colors := [Color(0.28,0.56,0.31),Color(0.42,0.64,0.34),Color(0.20,0.40,0.25),Color(0.20,0.55,0.67),Color(0.09,0.30,0.51),Color(0.72,0.61,0.38),Color(0.49,0.51,0.52),Color(0.79,0.86,0.86),Color(0.79,0.30,0.12),Color(0.31,0.46,0.35),Color(0.49,0.69,0.35),Color(0.28,0.29,0.38),Color(0.71,0.65,0.47),Color(0.60,0.48,0.25),Color(0.26,0.22,0.19),Color(0.22,0.55,0.60)]
    for y in range(h):
        for x in range(w):
            minimap_image.set_pixel(x, y, colors[clampi(sim.tiles[y * w + x], 0, colors.size() - 1)])
    for settlement in sim.settlements:
        var faction_index := sim._faction_index(int(settlement.team))
        if faction_index >= 0:
            minimap_image.set_pixel(int(settlement.x), int(settlement.y), sim.factions[faction_index].color)
    minimap_texture = ImageTexture.create_from_image(minimap_image)
    minimap.texture = minimap_texture

func _on_minimap_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        var local := (event as InputEventMouseButton).position
        _move_camera_from_minimap(local)
    elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
        _move_camera_from_minimap((event as InputEventScreenTouch).position)

func _move_camera_from_minimap(local_point: Vector2) -> void:
    var size := minimap.size
    if size.x <= 0.0 or size.y <= 0.0:
        return
    var nx := clampf(local_point.x / size.x, 0.0, 1.0)
    var ny := clampf(local_point.y / size.y, 0.0, 1.0)
    camera.position = Vector2(nx * sim.map_w * CELL, ny * sim.map_h * CELL)
    _clamp_camera_to_world()

func _refresh_status() -> void:
    if not is_instance_valid(status_label):
        return
    var season: String = str(SimScript.SEASONS[int(sim.season_index)])
    var living: int = sim.units.size()
    var run_state := "PAUSED" if paused else "%sx" % str(simulation_speed)
    status_label.text = "%s  ·  Day %d  ·  %s  ·  %s  ·  Life %d  ·  %s" % [sim.world_name, sim.day, season, sim.weather, living, run_state]
    if is_instance_valid(notice_label):
        notice_label.text = notice

func _save_world() -> void:
    var save_path := "user://terraforge_slot_%d.json" % save_slot
    var file := FileAccess.open(save_path, FileAccess.WRITE)
    if file == null:
        notice = "Save failed: storage unavailable."
        _refresh_status()
        return
    file.store_string(JSON.stringify(sim.to_save_dict()))
    file.close()
    notice = "World saved to slot %d on this device." % save_slot
    _refresh_status()

func _load_world() -> void:
    var save_path := "user://terraforge_slot_%d.json" % save_slot
    if not FileAccess.file_exists(save_path):
        # Optional fallback to the v1 filename used by the earlier prototype.
        if save_slot != 1 or not FileAccess.file_exists("user://terraforge_save.json"):
            notice = "No local TerraForge save found."
            _refresh_status()
            return
        var legacy := FileAccess.open("user://terraforge_save.json", FileAccess.READ)
        if legacy == null:
            notice = "Legacy save could not be opened."
            _refresh_status()
            return
        var legacy_data: Variant = JSON.parse_string(legacy.get_as_text())
        legacy.close()
        if legacy_data is Dictionary and sim.load_save_dict(legacy_data):
            _sync_quality_option()
            selected_world_size = Vector2i(sim.map_w, sim.map_h)
            _sync_world_size_option()
            _rebuild_all_chunks()
            _update_minimap()
            notice = "Earlier TerraForge save imported."
            _refresh_status()
            queue_redraw()
        else:
            notice = "Earlier save is invalid or incompatible."
            _refresh_status()
        return
    var file := FileAccess.open(save_path, FileAccess.READ)
    if file == null:
        notice = "Load failed: save file could not be opened."
        _refresh_status()
        return
    var data: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if not (data is Dictionary) or not sim.load_save_dict(data):
        notice = "Save data is invalid or unsupported."
        _refresh_status()
        return
    camera.position = Vector2(sim.map_w * CELL * 0.5, sim.map_h * CELL * 0.5)
    selected_world_size = Vector2i(sim.map_w, sim.map_h)
    _sync_quality_option()
    _sync_world_size_option()
    _clamp_camera_to_world()
    _rebuild_all_chunks()
    _update_minimap()
    notice = "World loaded successfully."
    _refresh_status()
    queue_redraw()

func _sync_quality_option() -> void:
    if not is_instance_valid(quality_option):
        return
    var labels := ["Low", "Medium", "High", "Ultra"]
    var selected := labels.find(sim.simulation_quality)
    quality_option.select(maxi(0, selected))
    Engine.max_fps = 30 if sim.simulation_quality == "Low" else 60

func _sync_world_size_option() -> void:
    if not is_instance_valid(world_size_option):
        return
    var sizes := [Vector2i(64, 40), Vector2i(80, 48), Vector2i(112, 64), Vector2i(128, 80)]
    world_size_option.select(sizes.find(selected_world_size))

func _new_world() -> void:
    sim.configure(selected_world_size.x, selected_world_size.y, sim.simulation_quality)
    paused = false
    simulation_speed = 1.0
    tick_accumulator = 0.0
    camera.position = Vector2(sim.map_w * CELL * 0.5, sim.map_h * CELL * 0.5)
    camera.zoom = Vector2(0.48, 0.48)
    _clamp_camera_to_world()
    _rebuild_all_chunks()
    _update_minimap()
    notice = "A new world has been generated."
    _refresh_status()
    queue_redraw()

func _draw() -> void:
    # Static ground is rendered from a small set of cached chunk textures.
    for key in chunk_textures.keys():
        draw_texture(chunk_textures[key], Vector2(key.x * CHUNK_TILES * CELL, key.y * CHUNK_TILES * CELL))
    var view := _visible_world_rect()
    var left := clampi(floori(view.position.x / CELL), 0, sim.map_w - 1)
    var top := clampi(floori(view.position.y / CELL), 0, sim.map_h - 1)
    var right := clampi(ceili(view.end.x / CELL), 0, sim.map_w)
    var bottom := clampi(ceili(view.end.y / CELL), 0, sim.map_h)
    if show_grid:
        for x in range(left, right + 1):
            draw_line(Vector2(x * CELL, top * CELL), Vector2(x * CELL, bottom * CELL), Color(0.08, 0.13, 0.14, 0.22), 1.0)
        for y in range(top, bottom + 1):
            draw_line(Vector2(left * CELL, y * CELL), Vector2(right * CELL, y * CELL), Color(0.08, 0.13, 0.14, 0.22), 1.0)
    _draw_buildings(left, top, right, bottom)
    _draw_settlements(left, top, right, bottom)
    _draw_units(left, top, right, bottom)
    if show_effects:
        _draw_effects(left, top, right, bottom)
        _draw_weather(view)
    if show_borders:
        draw_rect(Rect2(0, 0, sim.map_w * CELL, sim.map_h * CELL), Color(0.83, 0.91, 0.74, 0.34), false, 2.0)

func _visible_world_rect() -> Rect2:
    var half := get_viewport_rect().size * 0.5 / camera.zoom
    return Rect2(camera.position - half, half * 2.0)

func _draw_buildings(left: int, top: int, right: int, bottom: int) -> void:
    for building in sim.buildings:
        var x := int(building.x)
        var y := int(building.y)
        if x < left - 2 or x > right + 2 or y < top - 2 or y > bottom + 2:
            continue
        var kind := clampi(int(building.kind), 0, 11)
        var src := Rect2((kind % 4) * 48, int(kind / 4) * 48, 48, 48)
        var tint := Color.WHITE
        var fidx := sim._faction_index(int(building.team))
        if fidx >= 0:
            tint = Color(0.92, 0.96, 0.91).lerp(sim.factions[fidx].color, 0.14)
        draw_texture_rect_region(building_texture, Rect2(x * CELL - 8, y * CELL - 12, 48, 48), src, tint)

func _draw_settlements(left: int, top: int, right: int, bottom: int) -> void:
    for settlement in sim.settlements:
        var x := int(settlement.x)
        var y := int(settlement.y)
        if x < left - 2 or x > right + 2 or y < top - 2 or y > bottom + 2:
            continue
        var idx := sim._faction_index(int(settlement.team))
        var tint: Color = Color.WHITE if idx < 0 else sim.factions[idx].color
        var level := int(settlement.level)
        draw_circle(Vector2(x * CELL + 16, y * CELL + 23), 19.0 + level * 3.0, Color(tint.r, tint.g, tint.b, 0.14))
        draw_rect(Rect2(x * CELL + 7, y * CELL + 5, 18, 18), Color(0.24, 0.25, 0.22), true)
        draw_colored_polygon(PackedVector2Array([Vector2(x * CELL + 4, y * CELL + 8), Vector2(x * CELL + 16, y * CELL - 3), Vector2(x * CELL + 28, y * CELL + 8)]), tint)
        draw_rect(Rect2(x * CELL + 14, y * CELL + 13, 5, 10), Color(0.76, 0.64, 0.44))
        draw_rect(Rect2(x * CELL + 10, y * CELL + 2, 12, 3), tint)

func _draw_units(left: int, top: int, right: int, bottom: int) -> void:
    for unit in sim.units:
        var x := int(unit.x)
        var y := int(unit.y)
        if x < left - 1 or x > right + 1 or y < top - 1 or y > bottom + 1:
            continue
        var kind := clampi(int(unit.kind), 0, 11)
        var src := Rect2((kind % 8) * 32, int(kind / 8) * 32, 32, 32)
        var faction_idx := sim._faction_index(int(unit.team))
        var tint := Color.WHITE
        if faction_idx >= 0:
            tint = Color(0.93, 0.96, 1.0).lerp(sim.factions[faction_idx].color, 0.25)
        var dest := Rect2(x * CELL, y * CELL - 3, CELL, CELL)
        draw_texture_rect_region(unit_texture, dest, src, tint)
        if int(unit.hp) < int(unit.max_hp) - 1:
            draw_rect(Rect2(x * CELL + 5, y * CELL + 1, 22, 3), Color(0.13, 0.12, 0.13, 0.82))
            var ratio := clampf(float(unit.hp) / maxf(1.0, float(unit.max_hp)), 0.0, 1.0)
            draw_rect(Rect2(x * CELL + 5, y * CELL + 1, 22 * ratio, 3), Color(0.33, 0.83, 0.43))

func _draw_effects(left: int, top: int, right: int, bottom: int) -> void:
    var phase := int(Time.get_ticks_msec() / 140) % 4
    for idx in sim.active_fire.keys():
        var cell_index := int(idx)
        var x: int = cell_index % int(sim.map_w)
        var y := int(cell_index / sim.map_w)
        if x < left - 1 or x > right + 1 or y < top - 1 or y > bottom + 1:
            continue
        var frame := phase
        draw_texture_rect_region(effect_texture, Rect2(x * CELL + 2, y * CELL - 2, CELL - 4, CELL + 4), Rect2(frame * 32, 0, 32, 32))
    for particle in sim.particles:
        var px := int(particle.x)
        var py := int(particle.y)
        if px < left - 2 or px > right + 2 or py < top - 2 or py > bottom + 2:
            continue
        var frame2 := clampi(int((1.0 - float(particle.life) / maxf(0.01, float(particle.max_life))) * 3.99), 0, 3)
        var kind := clampi(int(particle.kind), 0, 3)
        var src := Rect2(frame2 * 32, kind * 32, 32, 32)
        draw_texture_rect_region(effect_texture, Rect2(px * CELL - 3, py * CELL - 4, 38, 38), src)

func _draw_weather(view: Rect2) -> void:
    if sim.weather != "Rain" and sim.weather != "Storm" and sim.weather != "Snowfall" and sim.weather != "Wind":
        return
    weather_rng.seed = int(Time.get_ticks_msec() / 80)
    var n := 45 if sim.simulation_quality == "Low" else 90
    for i in range(n):
        var x := weather_rng.randf_range(view.position.x, view.end.x)
        var y := weather_rng.randf_range(view.position.y, view.end.y)
        if sim.weather == "Snowfall":
            draw_circle(Vector2(x, y), weather_rng.randf_range(1.0, 2.0), Color(0.86, 0.94, 1.0, 0.65))
        else:
            var len := 7.0 if sim.weather == "Rain" else 11.0
            draw_line(Vector2(x, y), Vector2(x - 3.0, y + len), Color(0.60, 0.78, 0.91, 0.42), 1.0)

