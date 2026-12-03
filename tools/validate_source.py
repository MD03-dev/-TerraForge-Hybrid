#!/usr/bin/env python3
"""Dependency-free static checks for the TerraForge Hybrid source archive."""
from pathlib import Path
import re
import struct
import sys
import wave

ROOT = Path(__file__).resolve().parents[1]
errors = []
checks = []

def check(condition, message):
    checks.append(message)
    if not condition:
        errors.append(message)

# Project/scene entry point.
project = (ROOT / "project.godot").read_text(encoding="utf-8")
scene_path = re.search(r'run/main_scene="([^"]+)"', project)
check(scene_path is not None, "project main scene is configured")
check('config/features=PackedStringArray("4.3", "GL Compatibility")' in project, "Godot 4.3 Compatibility renderer feature is declared")
check('renderer/rendering_method.mobile="gl_compatibility"' in project, "mobile Compatibility renderer is selected")
if scene_path:
    rel = scene_path.group(1).replace("res://", "")
    check((ROOT / rel).is_file(), "main scene file exists")

# Scene external resources.
scene = (ROOT / "scenes/main.tscn").read_text(encoding="utf-8")
for path in re.findall(r'path="res://([^"]+)"', scene):
    check((ROOT / path).is_file(), f"scene resource exists: {path}")

# Script resource paths.
for script in (ROOT / "scripts").glob("*.gd"):
    contents = script.read_text(encoding="utf-8")
    for path in re.findall(r'res://([A-Za-z0-9_./-]+)', contents):
        check((ROOT / path).is_file(), f"script resource exists: {path}")

# PNG signatures and IHDR dimensions.
expected = {
    "terrain_atlas.png": (256, 64),
    "unit_atlas.png": (256, 64),
    "building_atlas.png": (192, 144),
    "decoration_atlas.png": (256, 64),
    "effects_atlas.png": (128, 128),
    "app_icon.png": (256, 256),
}
for name, dimensions in expected.items():
    path = ROOT / "assets" / name
    valid = False
    if path.is_file():
        data = path.read_bytes()
        if len(data) >= 24 and data[:8] == b"\x89PNG\r\n\x1a\n":
            width, height = struct.unpack(">II", data[16:24])
            valid = (width, height) == dimensions
    check(valid, f"PNG asset dimensions valid: {name} {dimensions}")

# Feature surface exists in source.
simulation = (ROOT / "scripts/simulation.gd").read_text(encoding="utf-8")
main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")
for token in ["_update_units", "_update_settlements", "_update_economy", "_update_diplomacy", "_unit_for_team", "_team_settlement_count", "ignite", "meteor", "trigger_event", "to_save_dict", "load_save_dict"]:
    check(token in simulation, f"simulation feature symbol exists: {token}")
for token in ["_rebuild_chunk", "_update_minimap", "_show_kingdoms", "_show_chronicle", "_save_world", "_load_world", "_draw_weather", "InputEventScreenTouch", "InputEventScreenDrag", "_clamp_camera_to_world", "_on_world_size_selected", "_sync_quality_option", "_sync_world_size_option", "Engine.max_fps", "_play_sfx"]:
    check(token in main, f"runtime/UI feature symbol exists: {token}")

# Validate generated WAV effects as PCM and ensure all expected sound assets are present.
for name in ["ui_tick.wav", "fire_whoosh.wav", "meteor_impact.wav", "arcane_blessing.wav"]:
    audio_path = ROOT / "audio" / name
    valid_audio = False
    try:
        with wave.open(str(audio_path), "rb") as wav:
            valid_audio = wav.getnchannels() == 1 and wav.getsampwidth() == 2 and wav.getframerate() == 22050 and wav.getnframes() > 0
    except (FileNotFoundError, wave.Error, EOFError):
        pass
    check(valid_audio, f"WAV effect is valid mono PCM: {name}")

# Ensure the new project does not quietly ship the supplied game's managed code or purchase hooks.
for forbidden_name in ["Assembly-CSharp.dll", "UnityEngine.Purchasing.dll", "WorldBox.apk"]:
    check(not any(p.name == forbidden_name for p in ROOT.rglob("*")), f"commercial binary not bundled: {forbidden_name}")

print(f"Static checks: {len(checks)}")
for item in checks:
    print(("PASS " if item not in errors else "FAIL ") + item)
if errors:
    print(f"FAILED: {len(errors)}")
    sys.exit(1)
print("All available static checks passed. Godot runtime/export still require external validation.")
