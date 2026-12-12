# SLOTBOUND Android Release Checklist

## Pre-Export Configuration (Verified in Repo)
- **Version:** `1.0.0` (`version/code = 1`) in `project.godot` and `export_presets.cfg`.
- **Package ID:** `com.slotbound.roguelike` (Portrait orientation locked, `360x640` base canvas with `canvas_items` + `expand`, safe-area cutout padding enabled on mobile).
- **Rendering & Battery:** Forward Mobile renderer with OpenGL3 fallback, nearest-neighbor pixel filtering, 2D pixel snapping, ETC2/ASTC texture compression enabled, and `max_fps = 60`.
- **Touch & Lifecycle:** All interactive buttons `>= 44x44 px`, `emulate_mouse_from_touch` enabled, Android hardware Back button handled (`NOTIFICATION_WM_GO_BACK_REQUEST`), and automatic save persistence on pause/background/exit (`NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_FOCUS_OUT`, `NOTIFICATION_WM_CLOSE_REQUEST`).
- **Test Exclusion:** `export_presets.cfg` excludes `test/*` and `*.md` from packaged APK/AAB builds.

## Building Locally for Android (Godot 4.7+)
1. Open the project in Godot Editor (`godot -e --path .`).
2. Install **Godot Android Export Templates** via `Editor -> Manage Export Templates`.
3. Configure Android SDK & JDK paths under `Editor -> Editor Settings -> Export -> Android`.
4. **Debug APK (Device Testing):**
   ```powershell
   mkdir build\android -Force
   godot --headless --path . --export-debug "Android Debug APK" build/android/slotbound-debug.apk
   ```
5. **Release AAB (Google Play):**
   - Generate a release keystore (`keytool -genkey -v -keystore release.keystore -alias slotbound -keyalg RSA -keysize 2048 -validity 10000`).
   - Assign the keystore path/alias/password locally in `Project -> Export -> Android Release AAB (Google Play)` (never commit `.keystore` files to Git).
   - Export via `Project -> Export -> Export Project`.

## Device Verification Steps
- Install APK via `adb install -r build/android/slotbound-debug.apk`.
- Confirm launch opens directly on the **SLOTBOUND Main Menu** in portrait orientation.
- Verify touch responsiveness on **Spin Reels**, **Pull** lever, **Hold 1..3**, **Reroll**, tap-to-inspect reel symbols, **Bag**, **Shop**, **Sanctuary Hub**, and **Settings**.
- Background the app mid-run, force-close it, relaunch, and verify **Continue Run (Floor X, Stage Y/8)** restores exact HP, Gold, items, relics, and floor progress while preserving permanent Soul Shards and upgrades.
