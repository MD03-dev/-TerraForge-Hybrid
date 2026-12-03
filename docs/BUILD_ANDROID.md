# Build an Android APK

This archive contains Godot source code, not a prebuilt APK. Exporting requires Godot Editor, matching export templates, Android SDK and Java SDK on the build machine.

## 1. Import and run once

1. Install Godot 4.3 or newer.
2. Extract the source ZIP.
3. Open Godot Project Manager → Import and select the extracted `project.godot`.
4. Open the project and run with F6/F5.
5. Fix any import/parser warning before attempting Android export.

## 2. Configure Android export

1. In Godot Editor, open Editor Settings → Export → Android.
2. Configure the Android SDK path, Java SDK path and debug keystore.
3. Install export templates that exactly match the Godot editor version.
4. Open Project → Export and add an Android preset.
5. Use package id `org.terraforge.hybrid` or change it to your own reverse-domain id before publishing.
6. Start with ARM64. Add ARMv7 only after confirming it works with the selected Godot version and the target device.
7. Export a debug APK first and install it on a physical device.

## 3. Command-line export (optional)

After creating an Android export preset named `Android` in the editor, the project can be exported using a matching Godot executable:

```sh
godot --headless --editor --path . --quit
godot --headless --path . --export-debug "Android" build/terraforge-hybrid-debug.apk
```

The export preset is intentionally not bundled because Android SDK, Java SDK, signing and keystore paths are machine-specific.

## 4. Before public distribution

- Verify the APK installs and launches on Android 10+ devices.
- Test Low preset on a low-memory phone, then Medium/High on stronger devices.
- Test touch painting, two-finger pan/pinch, Save/Load and all event tools.
- Measure FPS, RAM and thermal behavior over a 20-minute session.
- Set the app version, package id, privacy/support links and signing identity for your release.
- Do not publish as a stable build until the device test matrix passes.

Never include a private release keystore or signing password in a public repository.
