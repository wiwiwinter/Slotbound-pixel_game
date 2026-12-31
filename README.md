<p align="center">
  <img src="docs/media/devils_gamble_icon_preview.png" alt="Devil's Gamble Crowned Skull Icon" width="112" />
</p>

<h1 align="center">DEVIL'S GAMBLE</h1>

<p align="center">
  <strong>Dark-fantasy portrait mobile pixel-art slot-machine roguelike RPG built in Godot Engine 4.x (GDScript)</strong><br/>
  <em>Turn-based dungeon combat driven by a three-reel mechanical slot machine.</em>
</p>

<p align="center">
  <img src="docs/media/slot_spin_demo.gif" alt="Devil's Gamble Slot Machine Spin & Jackpot Animation" />
</p>

Version: `3.0.0` (Android Portrait Ready)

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
git clone https://github.com/wiwiwinter/DEVIL'S GAMBLE-pixel_game.git
cd DEVIL'S GAMBLE-pixel_game
godot --path .
```

### Open in Godot Editor
```powershell
godot -e --path .
```

When launched interactively, **Devil's Gamble** opens on the torchlit dungeon-gate **Main Menu** (`Continue`, `New Run`, `Next: Hero` cycler, `Heat: 0..5` ascension, `Daily` seeded run, `Heroes` animated selector, `Sanctuary`, `Settings`, `Codex`, `Mod:` Challenge Mutator cycler, and `Seed:` clipboard paste).

---

## How to Play

1. **Spin the Slot Machine:** Tap **Spin Reels** or pull the mechanical **Lever** on the right side of the cabinet to roll three symbols onto the center payline. On your first run, a dimmed & softly blurred **3-Step Guided Tutorial** introduces combat, Hold/Reroll, potions, and Ultimates as soon as you enter battle.
2. **Manipulate the Reels & Trigger Fever:**
   - **Tap any reel column** directly while idle to lock/unlock up to two reels before spinning (consumes Hold charges).
   - Tap **Reroll** for a free-action bonus spin of unheld reels without triggering an enemy attack, or **Nudge** to step a reel by 1 symbol.
   - Toggle **Bet 10G** to wager gold for `1.5x` spin power (high risk if you roll Skulls).
   - Landing **3 winning spins in a row** ignites **Fever Overdrive** for 2 turns (`+30%` damage, `+1` bonus Ultimate charge, overdrive BGM).
   - Every spin charges your **Arcane Energy Tube Ultimate Meter** (color-matched to your hero class). At 5/5 charge, it ignites into **`★ ULT READY!`** to unleash your hero's signature skill without ending your turn.
3. **Read Enemy Intents & Grid Hazards:** Check the `Next:` banner above the enemy to anticipate multi-hits, Block/Gold theft, Reel Locks (`LOCK`), or cell hazards (`Burn`, `Frost`, `Curse`).
4. **Explore Fog-of-War Floors & Side Vaults:** Advance across 8 branching stages per floor (Normal, Elite, Treasure, Merchant Shop, Rest Brazier, 9 Mystery `?` events, 3-Room Hidden Side Area Vaults, and Floor Boss) across **5 distinct biomes** plus Floor 6+ Endless Mode.
5. **Grow Permanently:** Runs, Bestiary first-kills (`+5/+10/+20`), Event/Vault discoveries (`+10`), and Flawless Boss clears (`+15`) award **Soul Shards**. Open **Sanctuary Hall** to buy permanent Fortune Altar blessings, unlock Cabinet Skins, forge Blacksmith Vault gear & Starting Keepsakes, and review All-Time Records.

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
| <img src="assets/sprites/symbols/sym_wild.png" width="32" /> | **Wild** | Wild | Substitutes for any non-hazard symbol. `3x Wild` triggers the Devil's Grand Jackpot. |
| <img src="assets/sprites/symbols/sym_skull.png" width="32" /> | **Skull** | Hazard | Piercing self-curse (`2x` = -5 HP, `3x` = -10 HP and breaks Block). Warlock turns Skulls into damage! |

### Playable Hero Classes (Animated Idle Sprites)
<p align="center">
  <img src="docs/media/heroes_showcase.gif" alt="Devil's Gamble 5 Hero Classes: Ironclad, Gilded Rogue, Stormcaller, Paladin, Warlock" />
</p>
<p align="center">
  <sub><strong>Ironclad</strong> (Knight) · <strong>Gilded Rogue</strong> (Rogue) · <strong>Stormcaller</strong> (Mage) · <strong>Paladin</strong> (Holy Ward) · <strong>Warlock</strong> (Blood Pact)</sub>
</p>

### Multi-Phase Floor Bosses
<p align="center">
  <img src="docs/media/bosses_showcase.gif" alt="Devil's Gamble Floor Bosses: Skullvault Warden, Gilded Automaton, The Croupier Lich" />
</p>
<p align="center">
  <sub><strong>F1:</strong> Skullvault Warden · <strong>F2:</strong> Gilded Automaton · <strong>F3:</strong> The Croupier Lich · <strong>F4:</strong> The Arch-Croupier · <strong>F5+:</strong> The Devil's Sovereign</sub>
</p>

### Legendary Loot Tier
<p align="center">
  <img src="docs/media/legendary_items.png" alt="Devil's Gamble 5 Legendary Items" />
</p>
<p align="center">
  <sub><strong>Excalibur of Sevens</strong> · <strong>Thunderlord's Scepter</strong> · <strong>Sovereign's Golden Aegis</strong> · <strong>Crown of Infinite Fortune</strong> · <strong>Elixir of Destiny</strong></sub>
</p>

### Roguelike Systems
- **5 Hero Classes, Ultimates & Trigger-Based Subclass Perks:** Choose from 5 classes with animated idle/action sheets, Mastery badges, color-matched **Arcane Energy Tube** Ultimate meters (*Aegis Slam*, *Loaded Hand*, *Arcane Tempest*, *Divine Light*, *Soul Detonate*), and **Class Level-Up Perks** offered between floors (including active combat triggers like *Thorns Plate*, *Midas Edge*, *Static Charge*, *Radiant Ward*, and *Hex Shield*).
- **Symbol Enchanting & Reel Smith:** Upgrade symbol tiers (`Lv1 -> Lv3`) and imbue symbols at Elite Reel Smith rewards with permanent run enchants (`Vampiric`, `Chain Lightning`, `Gilded`, `Warded`).
- **Devil's Boss Pacts & Run-Defining Curses:** Clearing a Floor Boss offers 3 high-stakes Boss Pacts with huge power spikes and real tradeoffs (e.g., *Cursed Furnace*: Double Gold, but start every fight with 1 Burn cell; *Abyssal Eye*: +20% Crit & +2 Atk, -12 Max HP).
- **Combo Fever Overdrive & Dynamic Audio:** 3 consecutive winning spins ignite 2-turn **Fever Overdrive** (`+30%` damage, `+1` Ult charge, overdrive chiptune layer). Includes low-HP heartbeat + `&"low_hp"` BGM below 30% HP and distinct material SFX (potion cork pop, parchment rustle, blade draw, coin burst).
- **Fog-of-War Dungeon Map, 5 Biomes & 3-Room Side Areas:** Scout an illustrated parchment DAG map with Fog of War, animated stepping-stone trails, 5 multi-layer parallax biomes (*Ochre Badlands*, *Ashen Crypt*, *Gilded Vault*, *Abyssal Vault*, *Void Vault*), flickering wall torches, 9 Mystery `?` events, and hidden 3-room Side Area Vaults.
- **Ascension Heat, Challenge Mutators & Daily Runs:** Stack **Heat 0..5** (`+25%` Shards per Heat) with **Challenge Mutators** (*All Elites +40%*, *Glass Cannon +35%*, *Vampire Reels +30%*, *Burned Drums +45%*), or compete on UTC-seeded **Daily Runs** with rotating House Rules and a persistent Daily Streak.
- **23-Entry Bestiary & Discovery Bounties:** Track 23 Normal, Elite, and Boss enemies (including high-floor horrors *Dread Harvester*, *Abyssal Juggernaut*, and *The Devil's Sovereign*) with first-kill Shard bounties (`+5/+10/+20`), first-time Event/Side-Vault discovery bounties (`+10`), and Flawless Boss bounties (`+15`).
- **Dark-Fantasy 9-Slice RPG UI & Unified Silkscreen Typography:** Custom pixel-art obsidian-gold frames, chiseled stone/gold/arcane buttons, wax-notched parchment headers, antique wood/brass slot cabinet, locked non-rescaling modals, and 100% unified **Silkscreen** pixel typography.
- **Separated Crash-Safe Save System:** `SaveManager` stores permanent meta progression (`meta_profile.json`) separately from active runs (`active_run.json`, including enchants, perks, curses, map fog, and mid-combat state) with atomic writes, `.bak` recovery, and `SB1:...` backup codes.

---

## Controls & Accessibility

- **Touch / Mouse:** All interactive buttons meet `>=44x44` mobile touch targets. Tap **Spin Reels**, **Pull**, any reel column to **Hold**, **Reroll**, **Nudge**, **Bet 10G**, **ULT**, **Menu** (Guide/Settings/Sanctuary), **Map**, or bottom gear & quick-use potion slots.
- **Keyboard:** `Tab` / `Shift+Tab` to navigate focus (`#F5B942` gold border), `Enter` or `Space` to activate, and `Esc` to close modals or dismiss the tutorial.
- **Android Hardware Back:** Closes the topmost modal or opens **Pause & Settings** during battle.
- **Settings Modal (`Main Menu -> Settings` or in-battle `Menu -> Settings`):**
  - `Music`, `Sound Effects`, `Master Volume`, and `Vibration` (Android haptics)
  - `Spin Speed` (`1x / 1.5x / 2x`), `Damage Numbers`, `Screen Shake`, `Reduced Motion`, `Large Text`, `One-Handed Lever Swap`, and `Colorblind Palette` (`Default` / `Deuteranopia` / `Protanopia`)
  - Save Backup export/import (`SB1:...`), `Replay Tutorial`, and two-tap confirmed `Clear Active Run Save`

---

## Project Structure

```text
.
├── project.godot              # Godot 4.7.2 config (360x640 portrait, Mobile renderer, Silkscreen font, v2.10.0)
├── export_presets.cfg         # Android Debug APK and Google Play Release AAB presets (com.devilsgamble.roguelike)
├── ASSETS.md                  # Asset provenance & licenses (SIL OFL 1.1 + MIT)
├── DESIGN.md                  # Visual direction, WCAG AA palette, design rationale
├── DEVLOG.md                  # Phase-by-phase engineering changelog
├── RELEASE_CHECKLIST.md       # Android signing, 16 KB alignment, and on-device QA guide
├── assets/
│   ├── audio/                 # Adaptive looping dungeon BGM and 16-bit PCM WAV combat/material SFX
│   ├── fonts/                 # Unified Silkscreen pixel font (silkscreen.ttf, SIL OFL 1.1)
│   ├── shaders/               # Tutorial frosted blur/dim shader and combatant FX shaders
│   └── sprites/               # 192 pixel-art PNGs (heroes, 23 enemies/bosses, events, parallax biomes, 9-slice RPG UI)
├── resources/
│   ├── combat/                # Player, Normal, Elite, and Boss CombatStatsData .tres files
│   ├── economy/               # Configurable EconomyConfig pricing and reward table
│   ├── items/                 # 39 Weapon, Armor, Accessory, and Consumable .tres files (Common to Legendary)
│   ├── relics/                # 15 passive RelicData .tres files
│   ├── slot/                  # Default SlotProbabilityConfig weighted table
│   ├── symbols/               # 9 SlotSymbolData .tres definitions
│   └── themes/                # Dark-fantasy Silkscreen UI Theme resource
├── scenes/
│   ├── battle/                # BattleScreen and BattleArena
│   ├── effects/               # SwordSlash, LightningStrike, CriticalHit, Healing, Jackpot, DamageNumber
│   ├── main/                  # Root Main host scene (BattleScreen + MainMenu + SettingsModal + CharacterSelect)
│   ├── slot_machine/          # Reusable mechanical L-bracket LeverAnimation
│   └── ui/                    # TopHud, SlotMachinePanel, BottomEquipmentBar, Inventory/Shop/Hub/Map/Casino modals
├── scripts/
│   ├── animation/             # CombatantAnimator, VFX, and mechanical lever controllers
│   ├── audio/                 # Adaptive BgmPlayer and pooled SfxHooks
│   ├── autoload/              # UIPalette color constants and pixel StyleBox builders
│   ├── battle/                # BattleScreen and BattleArena controllers
│   ├── combat/                # CombatantState, HeroPerkCatalog, EnemyBehaviorAI, SlotCombatResolver, BattleCombatController
│   ├── economy/               # EconomyConfig and ShopManager
│   ├── inventory/             # ItemData, ItemCatalog, and InventoryManager
│   ├── main/                  # Root MainGame lifecycle, menu, and Android Back controller
│   ├── progression/           # BiomeCatalog, DungeonMapManager, DungeonGenerator, RewardGenerator, RunProgressionController
│   ├── relics/                # RelicData, RelicCatalog, and RelicManager
│   ├── save/                  # Crash-safe atomic JSON SaveManager (meta_profile.json + active_run.json)
│   ├── slot/                  # Symbols, probability config, ReelColumnController, combo & grid evaluator
│   └── ui/                    # UIDesignSystem, CodexData, HUD, cabinet, modals, and UIMotion
├── tools/                     # run_tests.ps1, bump_version.ps1, art_lint.py, balance_sim.gd
└── test/                      # 48 headless Godot automated test suites
```

---

## Running Automated Tests

Run all automated checks from the project root:

```powershell
# Run all 48 headless automated test suites:
powershell -ExecutionPolicy Bypass -File tools/run_tests.ps1

# Lint all 299 pixel-art PNG assets (dimensions, alpha, import sidecars):
python tools/art_lint.py

# Run headless 729-combination odds & 200-fight balance simulation:
godot --headless --path . --script res://tools/balance_sim.gd
```

---

## Exporting for Android

Android export presets are pre-configured in `export_presets.cfg` (App ID `com.devilsgamble.roguelike` preserved for save compatibility, `arm64-v8a` + `armeabi-v7a`, SDK 24-36, `permissions/vibrate=true`, portrait immersive mode, excluding `test/*`, `*.md`, and `docs/*`).

1. Open the project in **Godot Editor** and install the Android Export Templates (`Editor -> Manage Export Templates`).
2. Configure your Android SDK and JDK paths in `Editor -> Editor Settings -> Export -> Android`.
3. Export a Debug APK for device testing:
   ```powershell
   mkdir build\android -Force
   godot --headless --path . --export-debug "Android Debug APK" build/android/devils-gamble-debug.apk
   adb install -r build/android/devils-gamble-debug.apk
   ```
4. For Google Play release signing and 16 KB page-alignment QA steps, follow [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md).

---

## Development Roadmap

All 11 core development phases and 11 post-launch expansion releases (`v1.5.0` through `v2.11.0`) are complete:

- **Phases 1-11 (Completed):** Portrait mobile architecture, 3-reel mechanical slot machine, turn-based RPG combat, branching dungeon progression, equipment & potions, relics & synergies, multi-phase bosses, merchant economy, crash-safe separated JSON saves, pixel art & chiptune audio, and Android export pipeline.
- **`v1.5.0` - `v2.3.0`:** 5 Hero Classes & Ultimates, Quick-Use Potions, Symbol Upgrades, Daily Runs & House Rules, Cabinet Skins, 2D Illustrated Map, Casino High-Low Mini-Game, Save Backup & Custom Seeds, 729-combo live odds, Elite Affixes, Boss Reel Locks, and Colorblind Palettes.
- **`v2.4.0` - `v2.6.0`:** 3x3 Grid Patterns & Cell Hazards (`Burn`/`Frost`/`Curse`), Fog of War, 5 Biomes + Floor 6+ Endless Modifiers, 3-Room Hidden Side Area Vaults, 9 Mystery Events, and expanded enemy roster.
- **`v2.7.0` - `v2.8.0`:** Combatant FX shaders, enemy action sheets, parallax backdrops & wall torches, `art_lint.py`, Arcane Energy Tube Ultimate Meter, 3 high-floor Apex foes (*Dread Harvester*, *Abyssal Juggernaut*, *The Devil's Sovereign*), Tap-to-Hold reels, calmer Top HUD, and locked non-rescaling modals.
- **`v2.9.0` - `v2.10.0`:** Rebranded to **Devil's Gamble**, full 9-Slice Dark-Fantasy RPG UI revamp + torchlit dungeon-gate title screen, unified typography, custom Sanctuary icons & faceted rank gems, **Symbol Enchanting & Reel Smith**, **Devil's Boss Pacts & Curses**, **Trigger-Based Class Level-Up Perks**, **Combo Fever Overdrive**, **Challenge Mutators**, **Bestiary/Event/Flawless Bounties**, and **Material & Low-HP Heartbeat SFX**.
- **`v2.11.0`:** Full RPG UI & Overworld overhaul — **Textured Obsidian-Slate, Dark-Oak (Iron/Brass/Crimson), & Grimoire Vellum UI Kit**, unified **Rounded Beveled Stone Tablet** buttons across all modals & Slot Action Deck, **12-frame hand-pixelled Slot Lever**, zero-PNG **Forged Blade RPG HP Bars**, **Wandering Broker Storefront** (`HOT! -25%` Featured Deal & Broker's Favor), **5-Floor RPG Overworld Terrain + Seamless Warcraft Circular Bayer-Dithered Fog of War**, **7 Hand-Pixelled 16-Bit RPG Map Landmarks** & subtle stepping-stone trails, **Sanctuary Hall RPG Hub** (Hero Portrait Crest, Brass-Oak Shard Treasury, fixed Blacksmith category filters, dedicated animated Training Dummy tab), **Illustrated RPG Codex** (Odds/Symbols/Classes/Bosses/Bestiary), **Adventurer's Pack** (`Bag 12-socket | Stats | Relics 16-pedestal`), **Pause & Settings RPG Mixer** (Emerald toggles, 4-segment volume gauge, classic bottom footer), and a new **16-bit Horned Crowned Skull & Crossed Swords Android App Icon**.
