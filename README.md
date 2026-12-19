<p align="center">
  <img src="docs/media/slotbound_icon_preview.png" alt="SLOTBOUND Crowned Skull Icon" width="112" />
</p>

<h1 align="center">SLOTBOUND</h1>

<p align="center">
  <strong>Dark-fantasy portrait mobile pixel-art roguelike RPG built in Godot Engine 4.x (GDScript)</strong><br/>
  <em>Turn-based dungeon combat driven by a three-reel mechanical slot machine.</em>
</p>

<p align="center">
  <img src="docs/media/slot_spin_demo.gif" alt="SLOTBOUND Slot Machine Spin & Jackpot Animation" />
</p>

Version: `2.0.0` (Android Portrait Ready)

---

## Table of Contents
1. [Quick Start](#quick-start)
2. [How to Play](#how-to-play)
3. [Core Gameplay Systems](#core-gameplay-systems)
4. [Controls & Accessibility](#controls--accessibility)
5. [Project Structure](#project-structure)
6. [Running Automated Tests](#running-automated-tests)
7. [Exporting for Android](#exporting-for-android)
8. [Development Roadmap](#development-roadmap)

---

## Quick Start

### Requirements
- **Godot Engine 4.7.x** (built and verified on **Godot 4.7.2**)

### Play Immediately
```powershell
git clone https://github.com/wiwiwinter/Slotbound-pixel_game.git
cd Slotbound-pixel_game
godot --path .
```

### Open in Godot Editor
```powershell
godot -e --path .
```

When launched interactively, SLOTBOUND opens directly on the **Main Menu** (`Continue Run`, `Play New Run`, `Hero` class selector, `Heat: 0..5` ascension toggle, `Daily` seeded run, `Sanctuary Hub`, `Settings`, `How to Play`, and `Quit`).

---

## How to Play

1. **Spin the Slot Machine:** Tap **Spin Reels** or pull the mechanical **Lever** on the right side of the cabinet to roll three symbols onto the center payline. On your first run, a dimmed & softly blurred **3-Step Guided Tutorial** introduces combat, Hold/Reroll, potions, and Ultimates as soon as you enter battle.
2. **Manipulate the Odds & Unleash Ultimates:**
   - Tap **Hold 1 / 2 / 3** beneath the reels to lock up to two reels before spinning (consumes Hold charges).
   - Tap **Reroll** for a free-action bonus spin of unheld reels without triggering an enemy attack.
   - Every spin charges your **Class Ultimate** meter (`ULT ■■■□□`). At 5/5 charge, the button ignites into a pulsing gold **`★ ULT READY!`** action that unleashes your hero's signature skill without ending your turn.
   - Tap any symbol on the reels while idle to read its effect, role, and live odds. Symbols with a gold `+` badge are boosted by your gear or relics.
3. **Read Enemy Intents:** Check the `Next:` banner above the enemy to see their upcoming attack, multi-hit, status debuff, or Hold drain, then plan whether to attack, shield, or heal.
4. **Clear the Floor:** Progress through 8 randomized stages per floor (Normal, Elite, Treasure, Merchant Shop, Rest Brazier, Mystery `?` events, and Floor Boss) via the illustrated 2D branching **Dungeon Map**. Defeating the Stage 8 Boss advances to deeper floors, including Floor 4+ Endless Mode.
5. **Grow Permanently:** Runs award **Soul Shards**. Open the **Sanctuary Hub** (from the Main Menu or top-right **Sanctuary** button) to buy permanent Altar blessings, unlock Slot Cabinet Skins, forge Blacksmith Vault gear & Starting Keepsakes, review All-Time Records, or Save/Resume an active run.

---

## Core Gameplay Systems

### Slot Symbols (Center Payline)
| Icon | Symbol | Role | Effect |
| :---: | :--- | :--- | :--- |
| <img src="assets/sprites/symbols/sym_sword.png" width="32" /> | **Sword** | Attack | Physical strike scaling with Attack. `3x` triggers *Cleave Jackpot* (+3 Bleed). |
| <img src="assets/sprites/symbols/sym_lightning.png" width="32" /> | **Lightning** | Attack | High-crit electric shock. `3x` guarantees a Critical Hit + 2 Vulnerable. |
| <img src="assets/sprites/symbols/sym_diamond.png" width="32" /> | **Diamond** | Attack | Heavy burst damage that also awards Gold. |
| <img src="assets/sprites/symbols/sym_shield.png" width="32" /> | **Shield** | Defense | Grants Block that absorbs incoming enemy damage for the round. |
| <img src="assets/sprites/symbols/sym_heart.png" width="32" /> | **Heart** | Heal | Restores HP. `3x` grants +2 Regen. |
| <img src="assets/sprites/symbols/sym_potion.png" width="32" /> | **Potion** | Heal | Restores HP, grants light Block, boosts next attack Crit, and cleanses 1 negative status. |
| <img src="assets/sprites/symbols/sym_gold.png" width="32" /> | **Gold** | Economy | Awards Gold coins and deals a light skirmish poke. |
| <img src="assets/sprites/symbols/sym_wild.png" width="32" /> | **Wild** | Wild | Substitutes for any non-hazard symbol. `3x Wild` triggers the Grand Jackpot. |
| <img src="assets/sprites/symbols/sym_skull.png" width="32" /> | **Skull** | Hazard | Piercing self-curse (`2x` = -5 HP, `3x` = -10 HP and breaks Block). Wild never escalates Skulls. |

### Playable Hero Classes (Animated Idle Sprites)
<p align="center">
  <img src="docs/media/heroes_showcase.gif" alt="SLOTBOUND 5 Hero Classes: Ironclad, Gilded Rogue, Stormcaller, Paladin, Warlock" />
</p>
<p align="center">
  <sub><strong>Ironclad</strong> (Knight) · <strong>Gilded Rogue</strong> (Rogue) · <strong>Stormcaller</strong> (Mage) · <strong>Paladin</strong> (Holy Ward) · <strong>Warlock</strong> (Blood Pact)</sub>
</p>

### Multi-Phase Floor Bosses
<p align="center">
  <img src="docs/media/bosses_showcase.gif" alt="SLOTBOUND Floor Bosses: Skullvault Warden, Gilded Automaton, The Croupier Lich" />
</p>
<p align="center">
  <sub><strong>Floor 1:</strong> Skullvault Warden · <strong>Floor 2:</strong> Gilded Automaton · <strong>Floor 3 Final Boss:</strong> The Croupier Lich</sub>
</p>

### Legendary Loot Tier
<p align="center">
  <img src="docs/media/legendary_items.png" alt="SLOTBOUND 5 Legendary Items" />
</p>
<p align="center">
  <sub><strong>Excalibur of Sevens</strong> · <strong>Thunderlord's Scepter</strong> · <strong>Sovereign's Golden Aegis</strong> · <strong>Crown of Infinite Fortune</strong> · <strong>Elixir of Destiny</strong></sub>
</p>

### Roguelike Systems
- **Playable Hero Classes, Mastery & Active Ultimates:** Choose from **5 distinct classes** on the dedicated animated **Choose Hero** screen with per-class **Mastery & Clear Badges** (`★ Cleared | Best F3`). Each class charges a 5-spin **Class Ultimate Skill** (*Aegis Slam*, *Loaded Hand*, *Arcane Tempest*, *Divine Light*, *Soul Detonate*) with live charge pips (`ULT ■■■□□`), escalating borders, and a pulsing fiery-gold **`★ ULT READY!`** button + chime when charged.
- **Illustrated 2D Branching Dungeon Map & 7 Dynamic Environments:** Navigate a biome-themed illustrated parchment map with a compass rose, animated stepping-stone trails, bobbing Hero token, `Boss`/`Me` camera jump buttons, and tap-to-inspect route planning. The battlefield background & ambient motes dynamically adapt across **7 pixel-art environments** (Ochre Badlands, Ashen Crypt, Gilded Vault, **Abyssal Vault**, Boss Throne, Rest Campfire, and Torchlit Alcove).
- **Refined Top HUD, Hero Stats & Active Buffs Bar:** Clear top-right navigation (`Sanctuary` primary hub, `Guide` Codex, standalone `Settings` modal), `Stats ▸` shortcut on the Top HUD strip, color-coded **Active Buffs Pill Bar** above your hero, and `Bag` exclusively in the bottom bar.
- **Ascension Heat, Daily Run Modifiers & Endless Floor 4+ Boss:** Push **Heat 0..5** for `+25%` Soul Shards per Heat, play date-seeded **Daily Runs** with rotating House Rules (*Wild Fever*, *Glass Cannon*, *Golden Jackpot*, *Cursed Drums*) and a persistent **Daily Streak**, and challenge Floor 4+ Endless Mode's secret boss **The Arch-Croupier**!
- **Inventory, Equipment & Quick-Use Potions (`Bag`):** 5 active loadout slots plus a 12-slot backpack across **36 items** (**13 potions**) and **5 rarity tiers** (`Common`, `Uncommon`, `Rare`, `Epic`, `Legendary`), with one-tap Quick-Use potion popups and live multi-turn buff timers (`ATK+4 (3t)`, `DEF+3 (3t)`, `CRIT+25% (2t)`).
- **Slot Symbol Upgrades & Mystery Events:** Upgrade individual reel symbols (`Lv1 -> Lv2 -> Lv3`, `+25%` power per level) at Rest Braziers, Merchants, Bosses, and the Whispering Rune Forge; explore **5 interactive Mystery (`?`) casino events**.
- **Sanctuary Meta Progression, Keepsakes & Cabinet Skins:** **10 Fortune Altar permanent blessings** with rank pips, **5 unlockable Slot Cabinet Skins** (*Iron Dungeon*, *Gilded Casino*, *Blood Velvet*, *Arcane Sapphire*, *Crypt Bone*), **25 Blacksmith Vault unlocks** with **Starting Keepsake** equip, and **All-Time Personal Records** in the Chronicle Hall.
- **Relics, Synergies, Boss Intros & 12-Entry Bestiary:** 12 passive relics with live combat trigger popups, 4 build synergies, dramatic Floor Boss intro splashes, a **3-step dimmed & softly blurred first-run guided tutorial** that appears when entering battle, and a **12-entry Bestiary** with persistent kill tracking in `Guide -> Bestiary`.
- **Merchant Shop & Economy:** Configurable `EconomyConfig` resource (`resources/economy/default_economy.tres`), randomized shop inventories, buying and selling backpack items, escalating stock restocks, and run-persistent shop upgrades (`Broker's Charter`, `Expanded Cart`).
- **Separated Save System:** `SaveManager` stores permanent meta progression (`meta_profile.json`) separately from active run state (`active_run.json`), auto-saving on mobile pause/background/exit.

---

## Controls & Accessibility

- **Touch / Mouse:** All interactive buttons meet mobile touch targets. Tap **Spin Reels**, **Pull**, **Hold 1..3**, **Reroll**, **ULT**, reel symbols, **Sanctuary**, **Guide**, **Settings**, **Bag**, or bottom gear & potion slots.
- **Keyboard:** `Tab` / `Shift+Tab` to navigate focus (highlighted with a high-contrast `#F5B942` gold border), `Enter` or `Space` to activate, and `Esc` to close overlays or dismiss the tutorial.
- **Android Hardware Back:** Closes the topmost modal (or tutorial) or opens the **Settings & Pause Menu** during battle.
- **Standalone Settings Modal (`Main Menu -> Settings` or top-right `Set` gear icon):**
  - `Music: On / Off`, `SFX: On / Off`, `Master Vol`, and `Vibe: On / Off` (Android haptics)
  - `Speed: 1x / 1.5x / 2x` (animation speed scaling)
  - `Damage Numbers: On / Off` and `Shake: On / Reduced` (accessibility)
  - Two-tap confirmed `Clear Active Run Save`

---

## Project Structure

```text
.
├── project.godot              # Godot 4.x config (360x640 portrait, Mobile/Compatibility renderer, v2.0.0)
├── export_presets.cfg         # Android Debug APK and Google Play Release AAB presets
├── DESIGN.md                  # Visual direction, verified WCAG AA palette, design rationale
├── DEVLOG.md                  # Complete phase-by-phase engineering changelog
├── RELEASE_CHECKLIST.md       # Android signing, export, and on-device QA guide
├── assets/
│   ├── audio/                 # Looping dungeon BGM and 16-bit PCM WAV combat/UI SFX
│   ├── shaders/               # Frosted dim/blur tutorial shader (tutorial_blur_dim.gdshader) and combat FX shaders
│   └── sprites/               # Pixel-art characters, enemies, bosses, events, arena, symbols, UI
├── resources/
│   ├── combat/                # Player, Normal, Elite, and Boss CombatStatsData .tres files
│   ├── economy/               # Configurable EconomyConfig pricing and reward table
│   ├── items/                 # 36 Weapon, Armor, Accessory, and Consumable .tres files (Common to Legendary)
│   ├── relics/                # 12 passive RelicData .tres files
│   ├── slot/                  # Default SlotProbabilityConfig weighted table
│   ├── symbols/               # 9 SlotSymbolData .tres definitions
│   └── themes/                # Dark-fantasy pixel UI Theme resource
├── scenes/
│   ├── battle/                # BattleScreen and BattleArena
│   ├── effects/               # Reusable SwordSlash, LightningStrike, CriticalHit, Healing, Jackpot, DamageNumber
│   ├── main/                  # Root Main host scene (BattleScreen + MainMenu + SettingsModal)
│   ├── slot_machine/          # Reusable mechanical L-bracket LeverAnimation
│   └── ui/                    # TopHud, SlotMachinePanel, BottomEquipmentBar, InventoryModal, ShopModal, HubModal, MainMenu, SettingsModal
├── scripts/
│   ├── animation/             # Reusable combat VFX and mechanical lever controllers
│   ├── audio/                 # BgmPlayer and pooled SfxHooks
│   ├── autoload/              # UIPalette color constants and pixel StyleBox builders
│   ├── battle/                # BattleScreen and BattleArena controllers
│   ├── combat/                # Stats, statuses, EnemyBehaviorAI, resolver, battle controller
│   ├── economy/               # EconomyConfig and ShopManager
│   ├── inventory/             # ItemData, ItemCatalog, and InventoryManager
│   ├── main/                  # Root MainGame lifecycle, menu, and Android Back controller
│   ├── progression/           # EncounterNodeData, DungeonGenerator, RewardGenerator, RunProgressionController
│   ├── relics/                # RelicData, RelicCatalog, and RelicManager
│   ├── save/                  # Separated JSON SaveManager (meta_profile.json + active_run.json)
│   ├── slot/                  # Symbols, probability config, ReelColumnController, combo evaluator
│   └── ui/                    # HUD, cabinet, modals, SymbolGuide, and UIMotion
└── test/                      # 26 headless Godot automated test suites (Phases 1-11 + UI/VFX + World Map + v1.5-v2.0)
```

---

## Running Automated Tests

Run any individual headless test suite from the project root using `godot_console` (or `godot --headless`):

```powershell
# Core Roadmap Suites (Phases 1 to 11)
godot_console --path . --headless -s res://test/test_phase1_smoke.gd
godot_console --path . --headless -s res://test/test_phase2_slot_machine.gd
godot_console --path . --headless -s res://test/test_phase3_combat.gd
godot_console --path . --headless -s res://test/test_phase4_progression.gd
godot_console --path . --headless -s res://test/test_phase5_inventory.gd
godot_console --path . --headless -s res://test/test_phase6_relics_manipulation.gd
godot_console --path . --headless -s res://test/test_phase7_enemies_bosses.gd
godot_console --path . --headless -s res://test/test_phase8_shop_economy.gd
godot_console --path . --headless -s res://test/test_phase9_save_meta.gd
godot_console --path . --headless -s res://test/test_phase10_art_audio_polish.gd
godot_console --path . --headless -s res://test/test_phase11_mobile_release.gd

# UI/UX, Animation, and Mobile App Shell Suites
godot_console --path . --headless -s res://test/test_stage1_ui_clarity.gd
godot_console --path . --headless -s res://test/test_stage2_slot_animation.gd
godot_console --path . --headless -s res://test/test_stage3_physical_combat.gd
godot_console --path . --headless -s res://test/test_stage4_stage5_effects_polish.gd
godot_console --path . --headless -s res://test/test_mobile_app_menu_settings.gd
godot_console --path . --headless -s res://test/test_expansion_gameplay_depth.gd
godot_console --path . --headless -s res://test/test_redesign_stages1_3.gd
godot_console --path . --headless -s res://test/test_redesign_stages4_6.gd
godot_console --path . --headless -s res://test/test_v120_gameplay_juice.gd
godot_console --path . --headless -s res://test/test_worldmap_stages2_4.gd
godot_console --path . --headless -s res://test/test_worldmap_stages5_8.gd
godot_console --path . --headless -s res://test/test_top_hud_nav.gd
godot_console --path . --headless -s res://test/test_v160_all_improvements.gd
godot_console --path . --headless -s res://test/test_v170_polish.gd
godot_console --path . --headless -s res://test/test_v200_expansion.gd
```

---

## Exporting for Android

Android export presets are pre-configured in `export_presets.cfg` (`com.slotbound.roguelike`, `arm64-v8a` + `armeabi-v7a`, SDK 24-36, `permissions/vibrate=true`, portrait immersive mode, excluding `test/*`, `*.md`, and `docs/*`).

1. Open the project in **Godot Editor** and install the Android Export Templates (`Editor -> Manage Export Templates`).
2. Configure your Android SDK and JDK paths in `Editor -> Editor Settings -> Export -> Android`.
3. Export a Debug APK for device testing:
   ```powershell
   mkdir build\android -Force
   godot --headless --path . --export-debug "Android Debug APK" build/android/slotbound-debug.apk
   adb install -r build/android/slotbound-debug.apk
   ```
4. For Google Play release signing and full QA steps, follow [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md).

---

## Development Roadmap

All 11 development phases are complete:

- **Phase 1 (Completed):** Project foundation, `360x640` portrait mobile configuration, pixel-art rendering, and dark-fantasy UI theme.
- **Phase 2 (Completed):** Three-reel slot machine, 9 symbols, weighted RNG, sequential stopping, combination evaluator, and SFX hooks.
- **Phase 3 (Completed):** Turn-based RPG combat, damage, critical hits, healing, Block, Skull hazards, and Victory/Defeat flows.
- **Phase 4 (Completed):** Randomized 8-stage dungeon progression (Normal, Elite, Treasure, Merchant, Rest, Boss) and reward selection.
- **Phase 5 (Completed):** Inventory, 5 equipment slots, 12-slot backpack, 4 rarities, live stat/probability modifiers, and touch tooltips.
- **Phase 6 (Completed):** 8 passive relics, symbol transmutation, Hold & free-action Reroll mechanics, Luck scaling, jackpots, and 4 synergies.
- **Phase 7 (Completed):** 10 enemy/boss archetypes, distinct AI rotations, two-phase bosses, 6 status effects, animations, and loot tables.
- **Phase 8 (Completed):** Configurable `EconomyConfig`, randomized `ShopModal` (Buy, Sell, Restock, Upgrades), and balanced Gold rewards.
- **Phase 9 (Completed):** Separated JSON save/load (`meta_profile.json` + `active_run.json`), permanent upgrades, vault unlocks, run history, and Sanctuary Hub.
- **Phase 10 (Completed):** Upgraded hero/enemy/canyon pixel art, grounded shadows, looping dungeon BGM, expanded SFX, and 5-stage UI/combat VFX polish.
- **Phase 11 (Completed):** Mobile Main Menu, Settings & Pause modal, Android Back & lifecycle auto-save, display-cutout safe areas, `export_presets.cfg`, and `RELEASE_CHECKLIST.md`.

### Post-Launch Expansions (`v1.5.0` - `v2.0.0`)
- **`v1.5.0`:** Refined Top HUD navigation (`Sanctuary` primary hub, `Guide`, standalone `Settings`), dedicated Hero Stats view, Legendary item tier (30 items), 20 Smith unlocks, 10 Altar blessings, and Crowned Skull adaptive app icon.
- **`v1.6.0`:** One-tap Quick-Use potion modal with multi-turn buff timers, Active Buffs Pill Bar, Slot Symbol Upgrades (`Lv1 -> Lv3`), Starting Keepsakes, 5 Mystery (`?`) events, 11-entry Bestiary, 6 dynamic pixel-art dungeon backgrounds, and Illustrated Interactive 2D Dungeon Map.
- **`v1.7.0`:** Boss Intro splash banners, live Relic & Synergy trigger callouts, Per-Class Mastery & All-Time Personal Records, 3-step first-run guided tutorial, and 4 new retro 16-bit WAV SFX cues.
- **`v2.0.0`:** 5 signature **Class Ultimate Skills** with standout pulsing `★ ULT READY!` button & charge pips, Daily Run Modifiers ("House Rules") & Daily Streak, 5 unlockable Slot Cabinet Skins, Floor 4+ Abyssal Vault biome & secret endgame boss (*The Arch-Croupier*), and frosted **dimmed/blurred in-game tutorial overlay**.
