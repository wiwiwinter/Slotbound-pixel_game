# Devil's Gamble — Chat Handoff & Project State

> Drop this file into a fresh chat with: **"Read `HANDOFF.md` first, then load the `router` skill before any game-development task."**

---

## 1. Project Identity & Hard Constraints
- **Game Name:** **Devil's Gamble** (formerly `SLOTBOUND`) — `360x640` portrait 16-bit dark-fantasy pixel-art slot-machine roguelike RPG.
- **Engine & Workspace:** Godot Engine **4.7.2** (GDScript, Mobile/Vulkan renderer) at `d:\CODE\PIXEL GAME` (Windows PowerShell 5.1 — use `;`, never `&&`/`||`).
- **Git Remote:** `https://github.com/wiwiwinter/Slotbound-pixel_game` (`main` branch, HEAD at **`b02ecc2`**).
- **Must Preserve for Save Compatibility:**
  - Android Package ID: `com.slotbound.roguelike`
  - Save directory: `user://slotbound_saves/`
  - Signed Debug APK path: `build/android/slotbound-debug.apk`
- **Hard UI/UX Invariants (enforced by tests):**
  - Single global pixel font: **`res://assets/fonts/jersey10.ttf`** (`project.godot` + `resources/themes/dark_fantasy_theme.tres` + `UIDesignSystem.get_number_font()`). Do NOT revert to `silkscreen.ttf`.
  - All interactive buttons must keep **`>= 44x44`** hitboxes inside `360x640`, `360x780`, `360x800`, and `768x1024`.
  - Locked modal sizes (never resize modals based on text length).
  - All 5 heroes face **RIGHT** (`class_*_idle.png`); all enemies & bosses face **LEFT** (`enemy_*.png`). Verified by `tools/art_lint.py`.

---

## 2. User Workflow & Preferences
1. **Always load `router` skill first** (`.agents/skills/router/SKILL.md`) for any game-development task, announce which specialist skill(s) you are opening (`godot-ui-control`, `game-ui-ux`, `godot-shaders`, `game-feel`, etc.), and follow them.
   - All **83** `awesome-gamedev-agent-skills` are installed locally in `.agents/skills/` (gitignored — keep `.agents/` local).
2. **Ponytail mode (`full`)** is preferred: concise one-read replies, smallest complete fix, delete dead code/assets, always end with a 1–2 line `Skipped / Risks` note.
3. **For big visual or architectural changes:** write a detailed plan artifact first and wait for approval before editing code.
4. **Always verify UI changes visually** by capturing a live Vulkan `360x640` screenshot (`godot --path . --windowed --resolution 360x640 --script ...`) — headless tests alone do not catch visual alignment or overlap bugs.

---

## 3. Current Build & Verification Status (`HEAD: b02ecc2`)
- **Automated Tests:** **`50 passed, 0 failed`** (`powershell -ExecutionPolicy Bypass -File tools/run_tests.ps1`), including `test/test_ui_layout_gate.gd` (multi-res layout + focus check across `360x640`, `360x800`, `768x1024`).
- **Art Lint:** **`245 PNGs checked, 0 errors, 0 warnings`** (`python tools/art_lint.py`).
- **Android Build:** Signed `build/android/slotbound-debug.apk` is up to date with `b02ecc2` (`godot --headless --path . --export-debug "Android Debug APK" "build/android/slotbound-debug.apk"`).
- **Untracked local files (safe):** `skills-lock.json`, `resources/shaders/reel_drum_3d.gdshader.uid`, `test/test_ui_layout_gate.gd.uid`, and `.agents/` (gitignored).

---

## 4. What Is Already Built & Working
- **Core Roguelike Loop:** 5 floors with distinct themes & parallax backdrops (Ochre Badlands, Sunken Crypt, Frost Citadel, Obsidian Vault, Abyssal Throne), radial fog-of-war exploration map (`dungeon_map_view.gd`) with floor-specific parchment/fog palettes, hidden Boss, 3-room Side Area vaults, 5 Hero Classes (Ironclad, Stormcaller, Gilded Rogue, Paladin, Warlock) with class Ultimates, Boss Relics, Combo Fever, Reel Smith / Symbol Enchanting, Casino High-Low minigame, Daily Challenge + seeded runs, Run Modifiers, Bestiary & Compendium, Sanctuary Hall meta-progression, and atomic JSON save/load.
- **Art & Shaders:**
  - All 13 chunky left-facing mobs + bosses, 5 right-facing heroes, 12 painted Mystery Event NPCs (`44x44`), sculpted gold `DEVIL'S GAMBLE` title logo, painted Main Menu gothic archway (`main_menu_banner_bg.png`), and painted battle arenas (`canyon`, `crypt`, `vault`, `abyssal`, `boss_throne`, `sanctuary_rest`, `treasure_shop`, `bg_parallax_f1..f5`).
  - **Custom Shaders (`resources/shaders/`):**
    - `fantasy_hp_bar.gdshader` — 10-segment beveled emerald player HP bar (with low-HP crimson pulse) & crimson enemy HP bar.
    - `reel_drum_3d.gdshader` — 2.5D cylindrical parchment drum curvature & payline glow on the 3 spinning reels.
    - `ult_shimmer.gdshader` — golden sweep shimmer on `5/5 ULT READY`.
  - **60fps Painted Lever (`scripts/animation/lever_animation.gd`):** Split into `lever_mount_painted.png` + pivot-rotated `lever_handle_painted.png` with smooth Tween pull/recoil and subtle brass handle glint (legacy yellow `impact_flash` box removed).
  - **Animated `5/5` Ultimate (`scripts/ui/slot_machine_panel.gd`):** Orbiting pixel sparks around the octagonal Hero Class Medallion + vertical float bob + sequential casino-marquee bounce across the 5 cut gems (zero boxy square/orange cover).
  - **Sleek Arcade Slot Buttons:** Visual face decoupled from hitbox — `32px` gleaming brass `Spin Reels` and `26px` dark-iron `Bet`/`Reroll`/`Nudge` keys centered inside full `44px` transparent hitboxes, with `2px` tactile press-depress.
  - **Readable Held Reels:** Tiny `14x14` top-right brass padlock (`icon_hold_lock.png`) replaces the old wide orange `HELD` banner.
  - **Unified Dark-Iron & Antique-Brass UI Kit (`tools/build_clean_modular_ui_kit.py`):** All battle bars (`top_hud_bar`, `wood_ribbon_bar`, `arena_bronze_frame`, `slot_cabinet_chassis`, `equip_dock_bar`) and all modals (`Settings`, `Inventory`, `Shop`, `Sanctuary Hub`, `Codex`, `Run Setup`, `Character Select`, `Daily`, `Casino`, `Outcome`) share one cohesive dark-iron & antique-brass 9-slice frame + crimson silk ribbon headers.

---

## 5. Hard-Won UI Lessons (Do NOT Repeat These Mistakes)
1. **Never Python-erase a flattened AI concept mockup JPEG** to use as a background shell — it always leaves black eraser scars and fights Godot's `VBoxContainer`/`HBoxContainer`. Always use **clean, blank, symmetric 9-slice modular PNGs** (`tools/build_clean_modular_ui_kit.py`) or separate layered sprite exports.
2. **Never set `z_index > 0` on BattleScreen child overlays** (like `ArenaBronzeFrameOverlay` or `SpinActionRow`) — in Godot 2D they will bleed on top of `MainMenu` and `Modal` overlays. Keep `z_index = 0` and use scene tree child order.
3. **Never stretch `equip_dock_bar.png` across the whole `BottomEquipmentBar`** — keep `DockRailPanel` (`60px` native 1:1) separate from the `20px` `InspectorPanel` footer strip below it.
4. **Always use `test/test_ui_layout_gate.gd`** after any UI change to guard against `BattleArena` or `DockRailPanel` vertical stretching on `360x800` phones and `768x1024` tablets.

---

## 6. Key Files Quick Map
- **UI Theme & Design System:** `project.godot`, `resources/themes/dark_fantasy_theme.tres`, `scripts/ui/ui_design_system.gd`, `scripts/ui/modal_stack.gd`
- **Battle HUD & Slot Machine:** `scripts/battle/battle_screen.gd`, `scripts/battle/battle_arena.gd`, `scripts/ui/top_hud.gd`, `scripts/map/compact_map_view.gd`, `scripts/ui/slot_machine_panel.gd`, `scripts/slot/reel_column_controller.gd`, `scripts/animation/lever_animation.gd`, `scripts/ui/bottom_equipment_bar.gd`
- **Modals & Map:** `scripts/ui/main_menu.gd`, `scripts/ui/settings_modal.gd`, `scripts/ui/inventory_modal.gd`, `scripts/ui/shop_modal.gd`, `scripts/ui/hub_modal.gd`, `scripts/map/dungeon_map_view.gd`
- **Active Asset & QA Tools:** `tools/build_clean_modular_ui_kit.py`, `tools/install_phase4_events.py`, `tools/install_phase5_backdrops.py`, `tools/art_lint.py`, `tools/run_tests.ps1`

---

## 7. Possible Next Steps (If Needed)
- Visually inspect a live Vulkan `5/5 ULT READY` battle frame and an active Mystery Event modal in-game to fine-tune spark/NPC polish.
- Physical Android device playtest of `build/android/slotbound-debug.apk`.
- Optional future refactor (non-urgent): split the 4 largest god scripts (`battle_screen.gd` 2,124L, `battle_arena.gd` 1,757L, `slot_machine_panel.gd` 1,633L, `save_manager.gd` 1,407L) into smaller focused controllers.
