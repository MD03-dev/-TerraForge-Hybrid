# v0.2.0 test report

Date: 2026-12-03

## Checks completed in this environment

- Ran `python3 tools/validate_source.py`: all 55 static checks passed.
- Verified the main scene and project configuration paths exist.
- Verified every `res://` resource reference in the scripts resolves to a file in this archive.
- Loaded all six PNG files with Pillow and confirmed RGBA mode and expected atlas dimensions.
- Verified all four generated WAV effects are mono, 16-bit PCM at 22.05 kHz and contain audio frames.
- Ran a GDScript lexical scan: no lexer error tokens and all `()`, `[]`, `{}` delimiters are balanced in both scripts. This is not a Godot parser or runtime test.
- Inspected the supplied APK container and recorded its Unity version, assembly/resource layout and visible gameplay/monetization symbols in `APK_REFERENCE_NOTES.md`.
- Created the source ZIP and ran `unzip -t`; the archive integrity check reported no compressed-data errors.
- Confirmed that no supplied APK, WorldBox managed assembly or Unity Purchasing library is bundled in this project.

## Not completed — do not treat as passed

- Godot editor import and actual GDScript parser validation.
- Desktop runtime playthrough.
- Save/load round-trip executed inside Godot.
- Android export / APK signing.
- Physical-device testing on Android 10+, ARMv7 or ARM64.
- FPS, RAM, battery, thermal, large-population or long-session benchmarks.

The execution environment did not contain the Godot editor/runtime, Android SDK or Android export templates, and could not download additional tooling. The package is therefore a **source preview**, not a validated public-release APK. Follow `tests/STATIC_TEST_PLAN.md` and `docs/BUILD_ANDROID.md` before sharing a built APK with the community.
