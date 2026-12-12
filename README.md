# SLOTBOUND

SLOTBOUND is a portrait mobile dark-fantasy pixel-art roguelike RPG built in Godot Engine 4.x where turn-based dungeon combat is driven by a three-reel mechanical slot machine.

## Current Development Status

The project follows an incremental 11-phase roadmap:

- **Phase 1 (Completed):** Project foundation, `360x640` Android-ready portrait configuration, nearest-neighbor pixel rendering, dark-fantasy UI theme, responsive three-tier layout, and replaceable placeholder sprites.
- **Phase 2 (Completed):** Independent three-reel slot machine, data-driven symbol resources, configurable weighted RNG probabilities, causal sequential reel stopping, payline combination evaluator, dynamic paytable guide, and SFX hooks.
- **Phase 3 (Completed):** Turn-based RPG combat connecting slot outcomes to damage, critical hits, defensive block, healing, gold plunder, Skull curse hazards, telegraphed enemy turns, and Victory/Defeat flows.
- **Phase 4 (Completed):** Roguelike dungeon progression, randomized encounter generation (Normal, Elite, Treasure, Merchant, Rest, Boss), progressive difficulty scaling, and post-encounter reward selection.
- **Phase 5 (Completed):** Inventory and equipment builds, weapons/armor/accessories/consumables across four rarity tiers, live stat and slot-machine probability modifiers, and touch-friendly item tooltips.
- **Phase 6 (Completed):** Collectible passive relics, payline symbol manipulation, per-reel Hold and free-action Reroll mechanics, Luck probability modifiers, special 3x Jackpot effects, and four gear-relic build synergies.
- **Phase 7 (Completed):** Ten enemy and boss archetypes with distinct AI behaviors, two-phase boss fights (`Skullvault Warden` and `Gilded Automaton`), six combat status effects (`Bleed`, `Poison`, `Weakened`, `Vulnerable`, `Regen`, `Cursed Reels`), event-driven enemy animations, and enemy-specific loot tables.
- **Phase 8 (Completed):** Configurable economy pricing and reward curves (`EconomyConfig`), dedicated Merchant Shop UI (`ShopModal`), randomized shop inventories (equipment, consumables, relics, services), buying and selling backpack items, escalating stock restocks, and run-persistent shop upgrades (`Broker's Charter`, `Expanded Cart`).
- **Phase 9 (Completed):** Persistent JSON save/load (`SaveManager`) cleanly separating `meta_profile.json` (Soul Shards, permanent upgrades, unlocked equipment, run history, settings) from `active_run.json`, paired with the mobile-first Sanctuary Hub UI (`HubModal`).
- **Phase 10 (Completed):** Upgraded dark-fantasy hero, enemy, and canyon arena pixel art; grounded combat shadows; looping chiptune/medieval dungeon BGM (`BgmPlayer`) with persisted Music toggle; and expanded combat/shop SFX cues.
- **Phase 11 (Planned):** Mobile optimization, Android export configuration, lifecycle persistence checks, and release build preparation.

## Core Mechanics

### Slot Symbols (Center Payline)
- **Sword:** Physical attack scaling with player Attack.
- **Lightning:** Arcane shock attack with elevated critical affinity (`3x Lightning` guarantees a Critical Hit).
- **Diamond:** High-tier burst attack that also awards Gold.
- **Shield:** Grants defensive Block that absorbs incoming enemy strikes for the round.
- **Heart:** Restores player HP up to Max HP.
- **Potion:** Restores HP, grants light Block, and adds a `+25%` Critical Hit buff to the next attack.
- **Gold:** Awards coins and deals a light skirmish poke.
- **Wild:** Substitutes for any non-hazard symbol to complete Pairs or Three-of-a-Kind matches; `3x Wild` triggers a Wild Jackpot (Critical Strike + Block + Heal + 15 Gold).
- **Skull:** Cursed hazard (`2x Skull` inflicts 5 piercing self-damage; `3x Skull` breaks active Block and inflicts 10 piercing self-damage). Wild never escalates Skulls.

## Project Structure

```text
.
├── project.godot              # Godot 4.x project config (360x640 portrait, Mobile renderer)
├── DESIGN.md                  # Visual direction, verified WCAG AA palette tokens, rationale
├── DEVLOG.md                  # Phase-by-phase engineering changelog
├── assets/
│   ├── audio/sfx/             # Replaceable 16-bit PCM WAV sound-effect cues
│   └── sprites/               # Pixel-art characters, events, environment, symbols, and UI icons
├── resources/
│   ├── combat/                # CombatStatsData .tres definitions for player, normal, elite, and boss units
│   ├── items/                 # ItemData .tres definitions for weapons, armor, accessories, and consumables
│   ├── relics/                # RelicData .tres definitions for passive relics and slot manipulators
│   ├── slot/                  # SlotProbabilityConfig default probability table
│   ├── symbols/               # Nine SlotSymbolData .tres definitions
│   └── themes/                # Global dark-fantasy pixel UI Theme resource
├── scenes/
│   ├── battle/                # BattleScreen and BattleArena scenes
│   ├── main/                  # Root Main host scene
│   └── ui/                    # TopHud, SlotMachinePanel, and BottomEquipmentBar scenes
├── scripts/
│   ├── audio/                 # Pooled SfxHooks controller
│   ├── autoload/              # UIPalette color constants and StyleBox builders
│   ├── battle/                # BattleScreen and BattleArena view controllers
│   ├── combat/                # Stats, CombatantState, SlotCombatResolver, BattleCombatController
│   ├── inventory/             # ItemData, ItemCatalog, and InventoryManager
│   ├── main/                  # Root screen host script
│   ├── progression/           # EncounterNodeData, DungeonGenerator, RewardGenerator, RunProgressionController
│   ├── relics/                # RelicData, RelicCatalog, and RelicManager (passives, manipulation, synergies)
│   ├── slot/                  # Symbol/probability resources, ReelColumnController, evaluator
│   └── ui/                    # HUD, slot cabinet, and equipment bar scripts
└── test/                      # Headless Godot automated smoke, slot, combat, and progression suites
```

## Running the Game

Requires **Godot Engine 4.3+** (tested on Godot 4.7.2).

### Launch Playable Window
```powershell
godot --path .
```

### Open in Godot Editor
```powershell
godot -e --path .
```

### Controls
- **Touch / Mouse:** Tap **Spin Reels** or the right-side **Pull** lever to spin; tap **`?`** in the top-right HUD to view live symbol probabilities and combat rules; tap bottom stone tabs to inspect gear slots.
- **Keyboard:** `Tab` / `Shift+Tab` to move focus (highlighted by a high-contrast gold border), `Space` or `Enter` to activate controls, and `Esc` to close overlays.

## Running Automated Tests

```powershell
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
godot_console --path . --headless -s res://test/test_stage1_ui_clarity.gd
godot_console --path . --headless -s res://test/test_stage2_slot_animation.gd
godot_console --path . --headless -s res://test/test_stage3_physical_combat.gd
godot_console --path . --headless -s res://test/test_stage4_stage5_effects_polish.gd
```
