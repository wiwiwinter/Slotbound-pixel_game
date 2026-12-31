# Devil's Gamble Android Release Checklist (`v3.0.0`, Version Code `20`)

## 1. Project & Export Configuration
- **App ID:** `com.devilsgamble.roguelike`
- **Version:** `3.0.0` (`version/code = 20`) - sync `project.godot` and `export_presets.cfg` using `tools/bump_version.ps1`.
- **Android SDK:** Release AAB preset (`use_gradle_build=true`) targets `min_sdk = 24`, `target_sdk = 36` (Google Play requirement since Aug 31, 2026). Debug APK preset uses the prebuilt Godot template (`use_gradle_build=false`) with `permissions/vibrate=true`.
- **Architectures:** `arm64-v8a` + `armeabi-v7a`.
- **Permissions:** `permissions/vibrate=true` enabled for `HapticsHelper`.
- **Renderer:** Godot `4.7.2` Mobile renderer (`rendering_method="mobile"`), `60 FPS` cap, ETC2/ASTC texture compression. *(Benchmark Compatibility renderer on low-end devices before shipping widely; verify `tutorial_blur_dim.gdshader` `hint_screen_texture` output.)*
- **Exclusions:** `exclude_filter="test/*,*.md,docs/*"`.
- **Licensing & Provenance:** Verify `LICENSE` and `ASSETS.md` are up to date before store upload.

## 2. Build & 16 KB Page-Size Verification
```powershell
# Bump version across project.godot and export_presets.cfg
powershell -ExecutionPolicy Bypass -File tools/bump_version.ps1 -VersionName "3.0.0" -VersionCode 20

# Export Debug APK
godot --headless --path . --export-debug "Android Debug APK" build/android/devils-gamble-debug.apk

# Verify 16 KB page alignment (Google Play requirement for Android 15+ native binaries)
& "$env:ANDROID_HOME\build-tools\35.0.1\zipalign.exe" -c -P 16 -v 4 build/android/devils-gamble-debug.apk
```
For Google Play AAB release:
```powershell
godot --headless --path . --export-release "Android Release AAB (Google Play)" build/android/devils-gamble-release.aab
bundletool dump config --bundle=build/android/devils-gamble-release.aab
# Confirm PAGE_ALIGNMENT_16K is present
```

## 3. Mandatory On-Device QA Checks
1. **Crash-Safe Lifecycle Autosave (`P0-3`):** Background the app mid-run, force-stop it immediately, relaunch, and verify both `meta_profile.json` and `active_run.json` load intact (or recover from `.bak`).
2. **Hero Class & Heat Cold Resume (`P0-1`):** Start a Warlock run at Heat 3, force-close, relaunch, tap **Continue Run**, and confirm Warlock sprite/passives/holds and Heat 3 enemy stats persist.
3. **Mid-Encounter & Reward Resume (`P0-7`):** Save & cold-resume on an **Elite** fight, a **Merchant** shop, and a **Victory Reward** modal; verify none downgrade to a Normal fight.
4. **Daily Run UTC Determinism (`P0-5`):** Launch Daily Run on two devices in different time zones on the same UTC date and confirm identical Floor 1/2 maps and House Rule.
5. **Haptics & Audio Focus (`P5-6`, `P5-7`):** Confirm tactile vibration triggers on Spin/Crit when `Vibe: On`, and verify BGM pauses/resumes cleanly when backgrounded or interrupted by a phone call.
6. **Play Store Policy:** Complete Data Safety form (offline-only, no network calls), answer simulated-gambling content rating questionnaire accurately, and never link simulated slots to real-money gambling or gambling ads.
