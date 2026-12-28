# Devil's Gamble Development Log

## v2.4.0 - 3x3 Grid Patterns, Corrupted Reel Cells & Review Fixes (Completed: 2026-12-23)

### Completed Features
- **3x3 Grid Patterns (`slot_combo_evaluator.gd`, `slot_spin_result.gd`, `reel_column_controller.gd`):** Added always-active 3x3 board combinations (`Diag \`, `Diag /`, `X-Cross` with independent mixed-symbol Wild payouts, `Col 1-3 Flush`, and `4-Corners`) scaling with floor depth and symbol upgrade levels, with gold cell highlights on the 3x3 reel grid.
- **Corrupted Reel Cells (`slot_combo_evaluator.gd`, `slot_combat_resolver.gd`, `slot_machine_panel.gd`, `enemy_behavior_ai.gd`):** Added `Burn` (`BRN`, `-3 HP` scorch), `Frost` (`FRZ`, `-15%` attack or `+3 Blk` on heal symbols), and `Curse` (`HEX`, `-2 HP` on Skulls or purified for `+3 HP` by Heart/Wild), with reroll-safe turn decay.
- **Review Hardening (`save_manager.gd`, `dungeon_generator.gd`, `casino_minigame_modal.gd`, `long_press_hint.gd`):** Routed `SB1:` meta backup import through the full clamped loader (preserving skins, bounties, mastery, keepsake, and streak while capping shards & upgrade ranks), tiered enemy pools by floor (`min_floor`/`max_floor`), added a `20G` ante & `-8 HP` bust stake to High-Low, aligned Elite relic drops (`1.0`), attached touch `LongPressHint` across Bag/Belt/Shop/Shrine, and unified version syncing in `tools/bump_version.ps1`.

---

## v2.3.0 - Reel-Modifier Relics, Enemy Reel Locks, Elite Affixes & Accessibility (Completed: 2026-12-19)

### Completed Features
- **Phase 1 & 2 Systems (`combo_odds.gd`, `long_press_hint.gd`, `run_progression_controller.gd`, `slot_machine_panel.gd`):** Added per-spin multiplier breakdown tokens, exact 729-combination live Combo Odds in Codex & `balance_sim.gd`, Floor Title Cards, deterministic Elite Affixes (`Bulwark`, `Brutal`, `Warded`, `Mending`), Boss Phase 2 HEX, Enemy Reel Locks (`LOCK(N)`), next-two enemy intents preview, and Win/Jackpot haptic patterns.
- **Phase 3 & 4 Content & Accessibility:** Added 3 reel-modifier relics (*Weighted Drum*, *Wild Seed*, *Echo Chamber* - 15 total), 3 enemies (*Chain Jailer*, *Gilded Mimic*, *Void Croupier* - 15 total), 3 items (*Loaded Gauntlets*, *Clover Signet*, *Chrono Elixir* - 39 total), 2 Mystery events (*Clockwork Smith*, *Cursed Vault Shrine* - 7 total), Bestiary silhouette unlocks, and Colorblind Palette modes (`Default` / `Deuteranopia` / `Protanopia`).

---

## v2.0.0 to v2.2.0 - Class Ultimates, Audit Hardening, Casino Mini-Game & Multi-Track BGM (Completed: 2026-12-19)

### Completed Features
- **`v2.0.0`:** 5 Class Ultimate Skills, Daily Run Modifiers & Streak, 5 Slot Cabinet Skins, Floor 4+ Abyssal Vault & *The Arch-Croupier*, and frosted dimmed/blurred 3-step tutorial.
- **`v2.1.0`:** Atomic JSON saves (`JsonStore`) with versioned migrations, UTC deterministic Daily Runs, static non-rescaling HUD, Hot Hand & status combos, Floor Biome Modifiers, 2-piece Set Bonuses, Relic Awakening (`+`), Sanctuary Bounty Board, One-Handed Lever Swap, `ModalBackdrop`, and `CombatLog`.
- **`v2.2.0`:** Live Held `3x: N%` badge, enemy HP damage preview slice, gear stat delta comparison, reactive Enemy AI, High-Low Casino Mini-Game, Sanctuary Training Dummy, 3 crossfading BGM tracks, `SB1:` Save Backup codes, and `SB-XXXXXX` Custom Seeds.

---

## 2D World Map Progression, Atmospheric Main Menu & Navigation Redesign (v1.4.0, Stages 1 to 8, Completed: 2026-12-12)

### Completed Features
- **Full-Screen Atmospheric Main Menu (`scenes/ui/main_menu.tscn`, `scripts/ui/main_menu.gd`):** Upgraded Main Menu to a full-bleed twilight sanctuary archway scene with drifting pixel `EmberParticles`, animated Hero vs Boss banner, translucent dark-plum glass card framing, and streamlined primary/secondary navigation.
- **Standalone Settings Modal (`scenes/ui/settings_modal.tscn`, `scripts/ui/settings_modal.gd`, `save_manager.gd`):** Expanded standalone Settings with `Master Vol (100/75/50/25%)`, `Dmg: On/Off`, `Speed`, `Shake`, `Vibe`, `Music`, `SFX`, tap-outside-to-dismiss, and full persistence in `meta_profile.json`, completely separate from Sanctuary.
- **2D Branching Dungeon Map System (`scripts/map/`, `scenes/map/`):** Built decoupled `DungeonMapNode`, `DungeonMapData`, and `DungeonMapManager` generating connected 8-row branching DAGs (Row 0 vanguard -> 2-3 lane routes -> Row 6 prep -> Row 7 Floor Boss apex) persisted in `active_run.json`, rendered via touch-scrollable `DungeonMapView` and `MapNodeView` with all 5 visual node states (`COMPLETED`, `CURRENT`, `AVAILABLE`, `LOCKED`, `SPECIAL`) and pixel-stepped connecting paths.
- **Compact In-Game Map & Post-Battle Encounter Preview (`compact_map.tscn`, `encounter_preview.tscn`, `battle_screen.gd`):** Embedded `CompactMapView` below `TopHud` (tappable to inspect the full 2D map mid-battle) and wired post-battle `PATH_SELECTION` into `DungeonMapView` + `EncounterPreviewPanel` (`Enter Encounter` / `Back to Map`).
- **Sanctuary Hub Upgrade Indicators (`hub_modal.gd`):** Added live affordable-upgrade badges (`Altar (N!)`, `Smith (N!)`) while keeping Sanctuary strictly independent of Settings.
- **Automated Verification:** Added `test/test_worldmap_stages2_4.gd` and `test/test_worldmap_stages5_8.gd`; all 22/22 automated test suites pass with 0 failures across 4 mobile/tablet resolutions.

---

## Gameplay Juice, Floor 3 Boss & Milestones Expansion (v1.2.0, Completed: 2026-12-12)

### Completed Features
- **Fever Mode & Near-Miss Reel Tension (`slot_machine_panel.gd`, `combatant_state.gd`, `slot_combat_resolver.gd`):** Added 3-win streak **Fever Mode** (`2` turns of `+25%` damage and `+5G` per spin), ascending musical reel stop chimes (`0.96 -> 1.12 -> 1.28`), and automatic **Near-Miss Jackpot Tension** stretching Reel 3 when Reels 1 and 2 match.
- **Floor 3 Final Boss (*The Croupier Lich*) (`enemy_croupier_lich.tres`, `enemy_behavior_ai.gd`, `dungeon_generator.gd`):** Added crowned skeletal casino-lich pixel art + 4-frame animated idle sheet, unique Phase 1 (*House Edge*, *Rigged Spin x2*, *Soul Ante*) and Phase 2 (*All-In Finale* *Jackpot Ruin x3*, *Fate Lock*) AI, and Floor 3 boss rotation.
- **4 New Build-Defining Relics (12 Total) (`resources/relics/`, `relic_catalog.gd`):** Added `Double-Down Token` (free first Wager per battle), `Fever Chalice` (2-win Fever trigger), `Croupier's Magnet` (`+4.0` Wild Wt & `+2` Luck), and `Vampire Fang` (`+2` HP on 3-of-a-Kind).
- **Mystery (`?`) Gambling Events (`encounter_node_data.gd`, `dungeon_generator.gd`, `reward_generator.gd`):** Added *Bone Dealer's Table* encounters offering high-stakes Rare+ Relic gambles, *Cursed Anvil* (`+3` Attack for `+2` Skull Wt), and *Safe Cashout*.
- **Adaptive BGM, Class Attack SFX & Milestones (`bgm_player.gd`, `battle_screen.gd`, `save_manager.gd`, `hub_modal.gd`):** Added adaptive BGM intensity (`menu`, `normal`, `boss`, `overdrive`), distinct per-class combat SFX pitches, and 6 persistent Soul Shard Milestones displayed in Sanctuary Chronicle.
- **Automated Verification:** Added `test/test_v120_gameplay_juice.gd`; all 20/20 automated test suites pass with 0 failures.

---

## Character Identity, Attack Choreographies & UI/UX Redesign (Stages 4 to 6, Completed: 2026-12-12)

### Completed Features
- **Unique Class & Mob Attack Animations (`battle_arena.gd`):** Implemented distinct combat attack choreographies per class (`knight_heavy_cleave`, `mage_arcane_bolt`, `rogue_shadow_dash`, `paladin_holy_smite`, `warlock_hex_blast`) and per enemy/boss archetype (`melee_raider_lunge`, `agile_twin_jab`, `caster_spell_surge`, `shield_stomp`, `boss_heavy_slam`).
- **Stage 4 (Bag & Relics Collection Redesign):** Added category filter tabs (`All`, `Wpn`, `Arm`, `Acc`, `Item`) and live equipped-gear stat comparison deltas (`vs Eq: +ATK/-DEF/+HP`) to `InventoryModal`, plus a Relics Collection showcase (`X/8 Discovered`, `ACTIVE` status badges, and highlight flashes).
- **Stage 5 (Sanctuary Hub & Categorized Help Codex):** Upgraded `HubModal` into Sanctuary Hall featuring an animated standing hero and 4 facility tabs (`Altar`, `Smith`, `Shrine` listing all 8 relics, and `History`), and added modular `CodexData` (`scripts/ui/codex_data.gd`) with 4 categorized Help tabs (`Odds`, `Symbols`, `Classes`, `Bosses`).
- **Stage 6 (UI Polish & Full Release Verification):** Applied `UIDesignSystem` styling and tactile press micro-feedback across `MainMenu`, `CharacterSelectModal`, `InventoryModal`, `HubModal`, `ShopModal`, and `SettingsModal`, added `test/test_redesign_stages4_6.gd`, and verified all 19/19 automated test suites pass with 0 failures.

---

## Character Identity, UI/UX Redesign & Idle Animations (Stages 1 to 3, Completed: 2026-12-12)

### Completed Features
- **Stage 1 (UI/UX Design System):** Created `UIDesignSystem` (`scripts/ui/ui_design_system.gd`) providing unified dark-fantasy pixel cards, recessed info boxes, 5 semantic button variants (`primary`, `amber`, `stone`, `selected`, `danger`), rarity & class accent tokens, difficulty badges, and tactile press micro-feedback, plus `UIMotion` slide/fade/flash helpers.
- **Stage 2 (5 Playable Classes & Character Selection Screen):** Expanded `HeroClassData` to 5 distinct classes (`Ironclad` Knight, `Stormcaller` Mage, `Gilded Rogue` Rogue, `Paladin` Guardian with Holy Ward `+3` Block, and `Warlock` Occultist with Blood Pact Skull retaliation & HP drain), authored 5 unique 4-frame pixel-art class sprite sheets (`assets/sprites/characters/classes/`), and built `CharacterSelectModal` (`scenes/ui/character_select_modal.tscn`, `scripts/ui/character_select_modal.gd`) with a large live animated preview, difficulty badge, stats, ability, reel bonuses, and starting kit readout.
- **Stage 3 (Player & Enemy Idle Animations):** Created reusable `CombatantAnimator` (`scripts/animation/combatant_animator.gd`) driving smooth 4-frame pixel-art `IDLE` loops and `ATTACK`/`CAST`/`HURT`/`VICTORY`/`DEFEAT` state transitions for all 5 hero classes and all 10 enemy/boss idle sprite sheets (`assets/sprites/characters/idle/`) inside `BattleArena` and `MainMenu`.
- **Automated Verification:** Added `test/test_redesign_stages1_3.gd`; all 18/18 automated test suites pass with 0 failures.

---

## Gameplay Depth Expansion (v1.1.0, Completed: 2026-12-12)

### Completed Features
- **Playable Hero Classes (`scripts/combat/hero_class_data.gd`, `scenes/ui/main_menu.tscn`):** Added 3 selectable starter archetypes on the Main Menu (`Ironclad`, `Stormcaller`, `Gilded Rogue`) with distinct stats, Hold/Reroll charges, starting gear, and reel symbol weight biases, plus a live class stat readout line.
- **High-Stakes Wager & Multi-Line Paylines (`slot_machine_panel.tscn/.gd`, `slot_combo_evaluator.gd`, `slot_combat_resolver.gd`):** Added a `76x44` `Bet 10G / BET ON` push-your-luck Wager toggle inside `SpinActionRow` (`1.5x` attack, block, and heal power per spin) and a purchasable `Tri-Line Prism` shop upgrade that activates Top and Bottom row paylines alongside the Center payline.
- **Reel Deckbuilding & Risk-Reward Shrines (`shop_manager.gd`, `reward_generator.gd`):** Added `[Forge] Purge Skulls (-4 Skull Wt)` to the Merchant shop and a `Blood Altar (-8 Max HP for +3 Atk & -2 Skull Wt)` cursed shrine option to Rest encounters.
- **Ascension Heat (`0..5`), Daily Challenge & Visual Route Preview (`run_progression_controller.gd`, `main_menu.gd`, `save_manager.gd`):** Added selectable `Heat: 0..5` difficulty scaling (+18% enemy HP, +15% enemy Attack, and +25% Soul Shard bonus per Heat), a date-seeded `Daily` challenge button on the Main Menu, and a compact `Route: [Stage X/8] -> Boss in Z` preview in `PATH_SELECTION`.
- **Floor Arena Themes & Android Haptics (`battle_arena.gd`, `scripts/audio/haptics_helper.gd`, `settings_modal.tscn/.gd`):** Added per-floor arena color themes (Floor 1 Ochre Badlands, Floor 2 Ashen Crypt, Floor 3+ Gilded Vault) and `HapticsHelper` (`Input.vibrate_handheld`) wired to lever pulls, reel stops, wagers, hits, crits, and jackpots, backed by a persisted `Vibe: On / Off` toggle in `SettingsModal`.
- **Automated Verification:** Added `test/test_expansion_gameplay_depth.gd`; all 17 automated test suites pass with 0 failures and 0 leaked instances.

---

## Phase 11: Mobile Optimization and Release Preparation (Completed: 2026-12-12)

### Completed Features
- **Mobile App Shell (Main Menu, Settings & Pause Menu):** Added full-screen dark-fantasy `MainMenu` (`scenes/ui/main_menu.tscn`, `scripts/ui/main_menu.gd`) with `Continue Run`, `Play New Run`, `Sanctuary Hub`, `Settings`, `How to Play`, and `Quit Game`, plus a dedicated `SettingsModal` (`scenes/ui/settings_modal.tscn`, `scripts/ui/settings_modal.gd`) with persisted `Music`, `SFX`, `Animation Speed`, `Screen Shake`, 2-tap `Clear Active Run Save`, and `Save & Return to Main Menu`.
- **Android Rendering, Safe-Area, & Lifecycle Optimization:** Updated `project.godot` to `v1.0.0` with `max_fps = 60`, `import_etc2_astc = true`, `fallback_to_opengl3 = true`, and `emulate_mouse_from_touch = true`; added `DisplayServer.get_display_safe_area()` notch/cutout margin padding in `BattleScreen`; wired `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_FOCUS_OUT`, `NOTIFICATION_WM_CLOSE_REQUEST` auto-saving and `NOTIFICATION_WM_GO_BACK_REQUEST` hardware Back navigation in `MainGame`.
- **Android Export & Release Preparation:** Added `export_presets.cfg` (`Android Debug APK` and `Android Release AAB (Google Play)` targeting `com.slotbound.roguelike`, `arm64-v8a` + `armeabi-v7a`, SDK 24-34, excluding `test/*` and `*.md`) and authored `RELEASE_CHECKLIST.md`.
- **Full Release Verification:** Added `test/test_phase11_mobile_release.gd` and `test/test_mobile_app_menu_settings.gd`; verified all 16 automated test suites pass with 0 failures and 0 leaked instances across 5 screen aspect ratios.

### Known Issues
- None. All 11 roadmap phases and all 5 UI/animation improvement stages are complete and verified.

---

## Phase 10: Art, Audio, and Polish (Completed: 2026-12-12)

### Completed Features
- **Upgraded Pixel-Art Sprites & Backdrop (`assets/sprites/`):** Replaced placeholder `player_knight.png` (`28x24` plumed dark-fantasy Ironclad knight with crimson cape, steel armor, and gleaming broadsword), `enemy_raider.png` (`28x24` horned Dune Raider with glowing amber eyes, leather cuirass, crimson sash, and curved scimitar), and `canyon_arena_bg.png` (`320x160` layered badlands sky, mesas, watchtower with glowing ember brazier, and weathered stone battlefield floor).
- **Grounded Arena Presentation (`scenes/battle/battle_arena.tscn`):** Added pixel contact shadows beneath both combatant sprites so characters sit cleanly grounded on the canyon battlefield.
- **Looping Background Music & Expanded SFX (`scripts/audio/bgm_player.gd`, `scripts/audio/sfx_hooks.gd`, `assets/audio/`):** Added `BgmPlayer` with a looping D-minor dark-fantasy dungeon theme (`dungeon_slots_theme.wav`) and persisted `Music: On / Off` toggle inside the Help modal, plus 4 new distinct SFX cues (`sword_slash.wav`, `lightning_strike.wav`, `coin_burst.wav`, `shop_buy.wav`) wired into combat and Merchant shop events.
- **Automated Phase 10 Verification:** Added `test/test_phase10_art_audio_polish.gd` verifying upgraded asset dimensions, BGM playback/mute toggling, expanded SFX triggers, and `360x640` Help modal bounds with 0 leaked instances.

### Known Issues
- None blocking Phase 10.

### Pending Tasks (Upcoming Phases)
- **Phase 11 (Mobile Optimization and Release Preparation):** Rendering optimization, multi-resolution & touch verification, Android export preset configuration (`export_presets.cfg`), application lifecycle/save persistence checks, and release build checklist.

---

## Phase 9: Save System and Meta Progression (Completed: 2026-12-12)

### Completed Features
- **Separated Persistent Save System (`scripts/save/save_manager.gd`):** Implemented `SaveManager` writing two strictly separated JSON files: `meta_profile.json` (permanent Soul Shards, permanent meta upgrades, permanently unlocked equipment, run history log, and speed/screen-shake accessibility settings) and `active_run.json` (run-specific floor, stage, HP, Gold, stats, equipped gear, backpack, relics, flat reel weights, and shop upgrades, cleared automatically when a run ends).
- **Permanent Upgrades & Unlockable Vault Content:** Added 4 multi-rank permanent upgrades (`Iron Constitution` `+5 Starting Max HP`, `Sharpened Edge` `+1 Starting Attack`, `Starting Purse` `+15 Starting Gold`, `Lucky Coin` `+1 Starting Luck`) and 4 permanently unlockable high-tier vault items (`Stormblade Rapier`, `Aegis Bastion Plate`, `Sunfire Elixir`, `Bloodiron Greataxe`) purchasable with Soul Shards earned from runs.
- **Sanctuary Hub UI (`scenes/ui/hub_modal.tscn`, `scripts/ui/hub_modal.gd`):** Built a mobile-first `326px`-wide Sanctuary Hub accessible from the Help menu featuring `Upgrades`, `Unlocks`, and `History` tabs, live Soul Shards readout, `Save Run`, `Resume`, and `Close` (`Esc`) actions, and `UIMotion.pop_in()` transitions.
- **Automated Phase 9 Verification:** Added `test/test_phase9_save_meta.gd` verifying full `meta_profile.json` persistence across simulated app restarts, `active_run.json` save/restore separation, automatic run-save clearing + Soul Shard awards on run end, and live `360x640` `HubModal` UI flows.

### Known Issues
- None blocking Phase 9.

### Pending Tasks (Upcoming Phases)
- **Phase 10 (Art, Audio, and Polish):** Replace placeholder sprites with upgraded art, add idle/ambient character & enemy animations, background music, expanded SFX, and final menu/UI polish.
- **Phase 11 (Mobile Optimization and Release Preparation):** Rendering optimization, multi-resolution & touch verification, Android export configuration, application lifecycle/save persistence checks, and release build preparation.

---

## Phase 8: Shop and Economy (Completed: 2026-12-12)

### Completed Features
- **Configurable Economy Model (`scripts/economy/economy_config.gd`, `resources/economy/default_economy.tres`):** Created `EconomyConfig` with exportable pricing and reward curves (`item_buy_markup`, `relic_buy_markup`, `sell_price_ratio`, `floor_price_growth`, `combat_gold_multiplier`, restock escalation, service pricing, and merchant upgrade costs).
- **Randomized Shop Inventory & Run Upgrades (`scripts/economy/shop_manager.gd`):** Built `ShopManager` generating distinct randomized Merchant stock per visit (2+ equipment/consumables with floor-scaled rarity, 1 unowned Relic, 1 healing or reel-calibration service, and 1 run-persistent shop upgrade: `Broker's Charter` `-15%` price discount up to `-30%`, or `Expanded Cart` `+1` item slot), plus Gold-based buying, backpack selling, and escalating-cost inventory restocking.
- **Mobile-First Merchant Shop UI (`scenes/ui/shop_modal.tscn`, `scripts/ui/shop_modal.gd`):** Built `ShopModal` with `Buy Stock` and `Sell Bag (N)` tabs, `>= 44px`-tall touch targets, live Gold and discount badges, dedicated inline item/relic inspector panel, `Buy` / `Sell` / `Restock` / `Leave Shop` actions, `Esc` support, and `UIMotion.pop_in()` open transitions.
- **Progression & Economy Integration (`run_progression_controller.gd`, `battle_screen.gd`):** Connected `MERCHANT` encounters directly to `ShopModal`, routed combat bounties through `EconomyConfig.compute_combat_bounty()`, and reset run-specific shop upgrades on new runs.
- **Automated Phase 8 Verification:** Added `test/test_phase8_shop_economy.gd` verifying configurable pricing/bounty curves, randomized stock across seeds, `Broker's Charter` live repricing, buying/selling Gold balances, escalating restocks, and live `360x640` `ShopModal` interaction.

### Known Issues
- None blocking Phase 8.

### Pending Tasks (Upcoming Phases)
- **Phase 9 (Save System and Meta Progression):** Persistent save/load separating run state from permanent unlocks, permanent meta upgrades, main hub screen, unlockable content, and run history.
- **Phase 10 to Phase 11:** Final sprite/audio polish and Android export/performance release packaging.

---

## UI/UX & Combat Animation Overhaul (Stages 1 to 5, Completed: 2026-12-12)

### Completed Features
- **Stage 1 (UI Clarity & Visual Hierarchy):** Rebuilt `TopHud` with a prominent Player HP progress bar, explicit text labels (`FLOOR`, `HP`, `Gold`, `Block`, `Fight`, `Boss`, `Bag`, `Help`), and live player status badges; simplified `BattleArena` with green `YOU:` hero vs crimson enemy cards and 2x integer pixel sprites; added tap-to-inspect symbol tooltips (`SymbolGuide`), gold `+` boosted-symbol indicators on reels, readable bottom action bar labels (`Acc1`, `Acc2`, `Relics: N`), and subtle `UIMotion.pop_in()` modal transitions.
- **Stage 2 (Slot Machine Animation):** Built reusable arcade L-bracket `LeverAnimation` (`scenes/slot_machine/lever_animation.tscn`) with upward anticipation, weighted downward sweep past the horizontal mount, bottom-stop impact flash, and spring-back recoil; added 3D cylindrical drum shading bands, spinning vertical pixel speed-streaks, weighted `3px` clunk + `1px` rebound sequential stops, cabinet pull recoil, and gold/crimson win-frame flashes.
- **Stage 3 (Physical Combat):** Created reusable `SwordSlashEffect` (`scenes/effects/sword_slash_effect.tscn`) and lane-staggered `DamageNumber` (`scenes/effects/damage_number.tscn`) scenes; wired `VfxLayer`, auto-fading `CombatSummaryPanel`, player anticipation backswing -> forward sword lunge -> traveling slash arc + pixel sparks -> enemy white flash/knockback/death collapse, and arena screen shake.
- **Stage 4 (Magic, Critical, Defense, Healing, Gold, & Jackpot Effects):** Built reusable `LightningStrikeEffect` (jagged cyan/white arc + sky fork on 3x + electric sparks), `CriticalHitEffect` (controlled hit-stop pause + `CRITICAL!` starburst + stronger shake), `HealingEffect` (rising green/gold heal aura + blue shield barrier mode), and `JackpotEffect` (`JACKPOT!` celebration + coin-burst particles + golden slot cabinet glow).
- **Stage 5 (Final Polish & Accessibility):** Added `Speed: 1x / 1.5x / 2x` animation speed cycling and `Shake: On / Reduced` accessibility toggles inside the Help modal (`>=44px` touch targets), smooth `TopHud` HP bar transitions, Gold counter gain pop, and non-overlapping VFX label layering verified across `360x640`, `360x780`, `768x1024`, and `960x540`.
- **Automated Verification:** Added `test_stage1_ui_clarity.gd`, `test_stage2_slot_animation.gd`, `test_stage3_physical_combat.gd`, and `test_stage4_stage5_effects_polish.gd`; all 11 test suites pass with 0 failures and 0 leaked instances.

---

## Phase 7: Enemies and Boss System (Completed: 2026-12-12)

### Completed Features
- **Expanded Enemy Roster (`assets/sprites/characters/`, `resources/combat/`):** Added 4 new pixel-art enemy and boss sprites and `.tres` combat definitions (`Venom Scorpion`, `Crypt Boneguard`, `Hexweaver Archon`, and Floor 2 Boss `Gilded Automaton`), expanding the dungeon roster to 10 distinct archetypes (5 Normals, 3 Elites, 2 Bosses rotating by floor).
- **Unique AI Behaviors & Boss Mechanics (`scripts/combat/enemy_behavior_ai.gd`):** Implemented 10 distinct AI turn-intent rotations featuring multi-hit strikes (`Twin Fangs x2`, `Twin Sabers x2`, `Arcane Barrage x2`, `Jackpot Laser x3`), self-healing siphons (`Soul Siphon`, `Blood Tithe`, `Void Aegis`), carapace/bulwark fortifications, and slot-machine Hold-charge draining (`Reel Jinx`, `Soul Shackle`, `Magnetic Clamp`).
- **Multi-Phase Boss Encounters (`combat_stats_data.gd`, `combatant_state.gd`, `battle_combat_controller.gd`):** Added automatic Boss Phase 2 transitions (`<= 50%` Max HP) for `Skullvault Warden` (*Undying Rage*) and `Gilded Automaton` (*Jackpot Overdrive*), granting Phase 2 Attack/Block/Regen surges, cleansing 1 negative status, emitting `boss_phase_shifted`, and unlocking escalated Phase 2 move sets (`Skullstorm`, `Doomcleave x2`, `Cataclysm`, `Jackpot Laser x3`, `Magnetic Clamp`, `Meltdown`).
- **Combat Status Effects & Cursed Reels (`combatant_state.gd`, `slot_combat_resolver.gd`, `slot_probability_config.gd`):** Implemented 6 stack/duration status effects (`Bleed` and `Poison` piercing end-of-turn DoTs, `Weakened` `-25%` outgoing damage, `Vulnerable` `+30%` incoming damage, `Regen` end-of-turn healing, and `Cursed Reels` `+6.0` temporary `Skull` hazard weight), plus player combo applications (`3x Sword -> +3 Bleed`, `3x Lightning -> +2 Vulnerable`, `3x Heart -> +2 Regen`, and `Potion -> negative status cleanse`).
- **Enemy Animations & Status HUD Badges (`battle_arena.tscn`, `battle_arena.gd`, `slot_machine_panel.gd`, `battle_screen.gd`):** Wrapped combatant sprites inside fixed `48x40` `Control` slots for layout-safe event-driven `Tween` animations (spawn slide-in, attack lunges, cast/guard hops, hit knockback flashes, Boss Phase 2 scale/gold tremors, and defeat collapse), added inline `BLD`/`PSN`/`WKN`/`VLN`/`RGN`/`HEX` status badges and `[P2]` Boss card styling, and wired live `drain_hold_charges()` handling.
- **Enemy-Specific Loot Tables (`combat_stats_data.gd`, `dungeon_generator.gd`, `reward_generator.gd`, `run_progression_controller.gd`):** Configured per-enemy Gold bounty ranges, `preferred_loot_ids`, `preferred_reward_symbol`, and `relic_drop_chance` so post-combat item drops, symbol weight upgrades, and Boss Rare+ relic rewards correspond to defeated enemy types.
- **Automated Phase 7 Verification:** Added `test/test_phase7_enemies_bosses.gd` verifying all 10 enemy definitions, AI behavior rotations, status effect math and `Cursed Reels` probability shifts, Boss Phase 2 transitions, themed loot table drops, and live `360x640` UI status badges, Hold drains, and settled sprite animations.

### Known Issues
- None blocking Phase 7.

### Pending Tasks (Upcoming Phases)
- **Phase 8 (Shop and Economy):** Dedicated Merchant shop UI, randomized shop inventories, buying and selling equipment/consumables/relics, configurable item prices and gold rewards, shop upgrades, and economy balancing.
- **Phase 9 to Phase 11:** Persistent save system & hub meta-progression, final art/audio polish, and Android export optimization.

---

## Phase 6: Relics and Slot Machine Manipulation (Completed: 2026-12-11)

### Completed Features
- **Relic System & Passive Abilities (`scripts/relics/`, `resources/relics/`):** Created `RelicData` (`relic_data.gd`), `RelicCatalog` (`relic_catalog.gd`), `RelicManager` (`relic_manager.gd`), 8 custom pixel-art relic icons, and 8 `.tres` passive relics (`Bloodforged Fang`, `Thunderlord Coil`, `Gilded Greed Idol`, `Bone Ward Totem`, `Alchemist Alembic`, `Sanctuary Hourglass`, `Gambler's Loaded Die`, and `Prismatic Crown`).
- **Symbol Manipulation:** Implemented pre-landing payline transmutation inside `RelicManager.manipulate_rolled_window()`, allowing `Bone Ward Totem` to transmute the first rolled payline `Skull` into `Shield` once per spin and `Alchemist Alembic` to upgrade payline `Potion` symbols into `Wild` (scaling with Luck), visually landing the transmuted symbols on the animated reel strips.
- **Hold & Reroll Mechanics (`slot_machine_panel.gd`, `slot_machine_panel.tscn`):**
  - Added three `>=44px`-tall per-reel **Hold** buttons (`Hold 1`, `Hold 2`, `Hold 3`) locking up to 2 reels per spin while remaining unheld reels animate and stop sequentially.
  - Added a `114x44` **Reroll** button executing a Free-Action Tactical Reroll of unheld reels (resolving payline bonuses and `Loaded Die` Block without triggering an enemy counter-attack), backed by per-battle Hold/Reroll charges boosted by Relics and `3x Potion` jackpots.
- **Luck Modifiers (`slot_probability_config.gd`, `combatant_state.gd`):** Connected active Luck above baseline (`3`) to dynamically boost `Diamond`, `Wild`, `Lightning`, and `Potion` reel weights, suppress `Skull` hazard weight, and add `+1.5%` Critical Hit chance per point of bonus Luck.
- **Special Jackpot Effects & Build Synergies (`slot_combat_resolver.gd`):**
  - Added named 3x Special Jackpots (*Cleave Jackpot* armor-pierce, *Tempest Jackpot* guaranteed Crit + buff, *Vault Jackpot* Gold + Block, *Bulwark Slam* Block-to-damage slam, *Lifeblood Surge* overheal-to-Block, *Elixir Jackpot* `+1 Hold`, *Coin Avalanche*, and `Prismatic Crown` Super-Jackpot).
  - Implemented 4 dynamic gear + relic **Build Synergies**: `Storm Executioner` (`+0.25x` Crit mult & Crit lifesteal), `Iron Bastion` (`50%` blocked-damage Thorns reflection), `Golden Highroller` (bonus Gold & Gold-scaled attack damage), and `Crimson Alchemist` (`+25%` healing & `+3` Block on heal).
- **Relic Progression Drops & UI Drawer:** Integrated unowned Relic drops into Elite/Boss rewards and Treasure Chest Relic Shrines, and added a `Relics & Synergies` view toggle inside `InventoryModal`.
- **Automated Phase 6 Verification:** Added `test/test_phase6_relics_manipulation.gd` verifying all 8 relics, 4,000-roll Luck probability shifts, symbol transmutations, 4 distinct build synergy outcomes, live animated Hold locking, free-action Reroll turns, and Relics modal UI bounds.

### Known Issues
- None blocking Phase 6.

### Pending Tasks (Upcoming Phases)
- **Phase 7 (Enemies and Boss System):** Expanded enemy variety, distinct AI behaviors, boss-specific abilities, multi-phase bosses, status effects, enemy animations, and enemy loot tables.
- **Phase 8 to Phase 11:** Merchant shop UI & buying/selling economy, persistent save & hub meta-progression, final art/audio polish, and Android export optimization.

---

## Phase 5: Inventory and Equipment (Completed: 2026-12-10)

### Completed Features
- **Item Data Model, Categories, & Rarities (`scripts/inventory/`, `resources/items/`):** Implemented `ItemData` (`item_data.gd`), `ItemCatalog` (`item_catalog.gd`), 10 new pixel-art item/bag icons, and 13 `.tres` item definitions spanning all 4 categories (`WEAPON`, `ARMOR`, `ACCESSORY`, `CONSUMABLE`) and all 4 rarity levels (`COMMON`, `UNCOMMON`, `RARE`, `EPIC`) with verified WCAG AA rarity colors paired with bracketed text labels.
- **Inventory & Equipment Manager (`inventory_manager.gd`):** Implemented 12-slot backpack storage and 5 active loadout slots (`Weapon`, `Armor`, `Accessory 1`, `Accessory 2`, `Consumable`) with equip/unequip displacement swapping and single-use consumable activation (`Heal`, `Block`, `Next-Attack Crit Buff`).
- **Live Stat & Slot Probability Integration:** Connected `InventoryManager` directly to `CombatantState.apply_equipment_bonuses()` (`Attack`, `Defense`, `Max HP`, `Heal Power`, `Crit Chance`) and `SlotProbabilityConfig.set_equipment_weight_modifiers()` (`Sword`, `Shield`, `Heart`, `Gold`, `Lightning`, `Potion`, `Diamond`, `Wild` weights) while preserving independent Phase 4 run-reward modifiers.
- **Mobile-First Equipment Bar, Inventory Modal & Tooltips:** Upgraded `BottomEquipmentBar` (`bottom_equipment_bar.gd`), added the `44x48` `Bag` button to `TopHud`, and built `InventoryModal` (`scenes/ui/inventory_modal.tscn`, `scripts/ui/inventory_modal.gd`) featuring persistent inline touch tooltips, desktop `tooltip_text`, `>=44x44` focusable buttons, empty-bag state feedback, and `Esc` closing.
- **Loot Drops in Rewards & Treasure Chests:** Integrated rarity-filtered equipment and consumable drops into post-battle `RewardGenerator` choices (Uncommon+ on Elites, Rare+ on Bosses) and Treasure Chest Gear Vault options.
- **Automated Inventory Verification:** Added `test/test_phase5_inventory.gd` verifying all 13 catalog items, rarity roll filters, stat and slot probability recalculation, consumable activation, live `InventoryModal` UI click-through, and post-battle item drop collection.

### Known Issues
- None blocking Phase 5.

### Pending Tasks (Upcoming Phases)
- **Phase 6 (Relics and Slot Machine Manipulation):** Passive relic collection, symbol manipulation, reel hold and reroll mechanics, luck modifiers, special jackpot effects, and build synergies.
- **Phase 7 to Phase 11:** Enemy/boss variety & status effects & animations, expanded merchant shop buying/selling economy, persistent save & hub meta-progression, final art/audio polish, and Android export optimization.

---

## Phase 4: Gameplay Progression (Completed: 2026-12-10)

### Completed Features
- **Repository Documentation & Phase 3 Upload:** Authored `README.md` and pushed Phase 3 + documentation (`3e0181d`) to `https://github.com/wiwiwinter/Slotbound-pixel_game` (`main` branch).
- **Enemy Ranks & Event Sprites (`assets/sprites/`, `resources/combat/`):** Generated 8 new replaceable pixel-art sprites and authored `CombatStatsData` `.tres` definitions for Normal enemies (`Ash Cultist`, `Canyon Stalker`, plus `Dune Raider`), Elite enemies (`Iron Executioner`, `Gilded Reaver`), the Floor Boss (`Skullvault Warden`), and non-combat encounters (`Gilded Reliquary` Treasure, `Wandering Broker` Merchant, `Sanctuary Brazier` Rest).
- **Randomized Dungeon & Difficulty Generator (`encounter_node_data.gd`, `dungeon_generator.gd`):** Implemented an 8-stage-per-floor roguelike structure (`Stage 1` vanguard Normal enemies, `Stages 2..6` randomized distinct branching paths across Normal, Elite, Treasure, Merchant, and Rest, `Stage 7` guaranteed Rest/Merchant prep alongside Elite/Treasure risk, and `Stage 8` Floor Boss) with progressive HP/Attack/Defense/Gold scaling across stages and floors without mutating `.tres` assets.
- **Reward Selection & Non-Combat Encounters (`reward_generator.gd`, `run_progression_controller.gd`):**
  - *Post-Battle Rewards:* Three randomized choices from 7 reward archetypes (`+Attack`, `+Defense`, `+Max HP & Heal`, `+Heal`, `+Crit %`, `+Gold`, and `+Symbol Reel Weight`) with higher scaling on Elite and Boss victories.
  - *Treasure, Merchant, and Rest Events:* Interactive options for coin coffers, vitality chalices, luck/Diamond reel attunement, Gold-based Merchant upgrades (with affordability disables and a `0G` scavenge fallback preventing soft-locks), and campfire healing or weapon/shield tempering.
  - *Multi-Floor Continuation & Run Reset:* Defeating the Stage `8/8` Boss advances the player to Floor 2+ with preserved stats/Gold and a 20% floor-transition heal; Run Defeat presents full floor/stage/encounter stats and a `Start New Run` reset.
- **Responsive Progression UI:** Integrated `RunProgressionController` and `288x44` wrapping keyboard-focusable `ChoiceButtonsBox` controls into `BattleScreen`, `TopHud` (`FL X`, `Stage Y/8`, `Boss in Z` / `Boss Fight!`), and `BattleArena` while keeping `set_progression_enabled(false)` single-battle mode intact.
- **Automated Progression Verification:** Added `test/test_phase4_progression.gd` verifying all 6 encounter types, randomized distribution, progressive difficulty scaling, reward/event math, a full live UI run clearing all 8 stages of Floor 1 into Floor 2, and Floor 2 Run Defeat reset.

### Known Issues
- None blocking Phase 4.

### Pending Tasks (Upcoming Phases)
- **Phase 5 (Inventory and Equipment):** Collectible and equippable weapons, armor, accessories, consumables, rarity tiers, equipment stat & slot-probability bonuses, and item tooltips.
- **Phase 6 to Phase 11:** Relics & hold/reroll reel manipulation, enemy/boss variety & status effects, expanded merchant shop buying/selling economy, persistent save & hub meta-progression, final art/audio polish, and Android export optimization.

---

## Phase 3: Combat System (Completed: 2026-12-10)

### Completed Features
- **GitHub Repository Initialization:** Added Godot 4 `.gitignore` and pushed Phase 1 and Phase 2 baseline to `https://github.com/wiwiwinter/Slotbound-pixel_game` (`main` branch).
- **Combatant Statistics & State (`scripts/combat/`, `resources/combat/`):** Implemented `CombatStatsData` (`combat_stats_data.gd`), `player_ironclad.tres` (50 HP, 8 Atk, 6 Def, 7 Heal, 15% Crit, 1.5x Crit Mult, 3 Luck), `enemy_dune_raider.tres` (44 HP, 7 Atk, 4 Def, 10% Crit), and decoupled runtime `CombatantState` (`combatant_state.gd`) with Block absorption, piercing damage support, clamped healing, gold gain, and defeat signals.
- **Slot-to-Combat Resolution (`slot_combat_resolver.gd`, `combat_action_report.gd`):** Connected all 9 symbols and combination tiers (`JACKPOT_WILD`, `THREE_OF_A_KIND`, `PAIR` + 3rd-reel kicker, `SINGLE_MIX` skirmish chips, and `HAZARD_PAIR` / `HAZARD_TRIPLE`) to physical/shock/burst attacks, critical hits (including guaranteed Crit on `3x Lightning` and `3x Wild` plus Potion next-attack Crit buffs), Shield/Potion defensive Block, Heart/Potion healing, Gold plunder, and Skull piercing self-damage.
- **Turn Manager & Enemy Intents (`battle_combat_controller.gd`):** Implemented rotating telegraphed enemy moves (`Strike`, `Guard Bash + Blk`, `Heavy Cleave`), turn-start stale block expiration, enemy counter-attacks, and Victory / Defeat detection.
- **Live Combat UI & Audio Feedback:** Synced `TopHud` and `BattleArena` HP bars, inline `+NB` block badges, turn combat log banners, brief `0.16s` hit/heal sprite tint flashes, six new replaceable combat `.wav` SFX cues (`combat_hit`, `combat_crit`, `combat_block`, `combat_heal`, `battle_victory`, `battle_defeat`), updated Paytable & Combat guide descriptions, and added the accessible `OutcomeOverlay` Victory/Defeat modal (`New Battle` / `Retry Battle` + `Escape` support).
- **Automated Combat Verification:** Added `test/test_phase3_combat.gd` testing unit HP/Block/Heal/Pierce math, every combat resolution branch, and full multi-turn UI battles through both Victory and Defeat + restart flows.

### Known Issues
- None blocking Phase 3.

### Pending Tasks (Upcoming Phases)
- **Phase 4 (Gameplay Progression):** Randomized roguelike encounter generation (normal, elite, treasure, merchant, rest, boss), progressive difficulty scaling, and post-battle reward selection.
- **Phase 5 to Phase 11:** Inventory & equipment stats, relics & hold/reroll manipulation, enemy/boss variety, shop economy, persistent save & hub meta-progression, final art/audio polish, and Android export optimization.

---

## Phase 2: Slot Machine System (Completed: 2026-12-10)

### Completed Features
- **Data-Driven Symbol Definitions:** Created `SlotSymbolData` (`scripts/slot/slot_symbol_data.gd`) and nine `.tres` resources under `resources/symbols/` (`sword.tres`, `shield.tres`, `heart.tres`, `gold.tres`, `lightning.tres`, `potion.tres`, `skull.tres`, `diamond.tres`, `wild.tres`) with icons, categories, payout tiers, Wild-substitution flags, hazard flags, and base weights.
- **Configurable Probability & Weighted RNG:** Implemented `SlotProbabilityConfig` (`scripts/slot/slot_probability_config.gd`) and `resources/slot/default_probabilities.tres` supporting base weights (summing to 100%), per-reel multipliers, runtime flat modifiers, and runtime weight overrides ready for Phase 5 equipment and Phase 6 relics.
- **Payline Combination Detection:** Built `SlotSpinResult` (`scripts/slot/slot_spin_result.gd`) and `SlotComboEvaluator` (`scripts/slot/slot_combo_evaluator.gd`) evaluating Pure Wild Jackpots, natural and Wild-assisted Three-of-a-Kind matches, highest-tier Pair matches (natural, split, and Wild-assisted), literal Skull Hazard pairs/triples (preventing Wild from escalating hazards), and Mixed single lines.
- **Independent Animated Reels & Causal Sequential Stopping:** Created `ReelColumnController` (`scripts/slot/reel_column_controller.gd`) and upgraded `SlotMachinePanel` (`scripts/ui/slot_machine_panel.gd`, `scenes/ui/slot_machine_panel.tscn`) with three independent four-cell downward-scrolling stone reels, pixel-snapped motion, causal sequential stopping (`Reel 0 -> Reel 1 -> Reel 2`), a 2px mechanical settle clunk, keyboard focus preservation, and paired border + text result feedback.
- **Sound-Effect Hooks & Placeholder Audio:** Implemented pooled `SfxHooks` (`scripts/audio/sfx_hooks.gd`) and generated six replaceable `.wav` cues under `assets/audio/sfx/` (`lever_pull`, `reel_tick`, `reel_stop`, `win_pair`, `win_triple`, `skull_omen`).
- **Dynamic Paytable & Odds Guide:** Updated `BattleScreen` (`scripts/battle/battle_screen.gd`, `scenes/battle/battle_screen.tscn`) so the `?` Guide modal dynamically renders live configured symbol percentages from `SlotProbabilityConfig`.
- **Automated Unit & Runtime Suite:** Added `test/test_phase2_slot_machine.gd` verifying all 9 symbols, 4,000-roll statistical probability distribution, zero-weight exclusion, runtime boosts, 9 combination classes, frame-by-frame animated sequential stopping on both Spin and Lever controls, and SFX hook firing.

### Known Issues
- None blocking Phase 2.

### Pending Tasks (Upcoming Phases)
- **Phase 3 (Combat System):** Player/enemy stats, HP damage/critical/block/heal resolution from `SlotMachinePanel.spin_completed` outcomes, enemy turns, and victory/defeat states.
- **Phase 4 (Gameplay Progression):** Randomized roguelike encounter map (normal, elite, treasure, merchant, rest, boss) and reward selection.
- **Phase 5 to Phase 11:** Inventory & equipment stats, relics & hold/reroll manipulation, enemy/boss variety, shop economy, persistent save & hub meta-progression, final art/audio polish, and Android export optimization.

---

## Phase 1: Project Foundation and Visual Prototype (Completed: 2026-12-09)

### Completed Features
- **Godot 4.7 Project Configuration:** Initialized `project.godot` for Android-ready portrait orientation (`360x640` base canvas, `canvas_items` stretch mode, `expand` aspect scaling, `Mobile` renderer, 2D pixel transform/vertex snapping, nearest-neighbor texture filtering, and non-antialiased pixel font rendering).
- **Modular Project Architecture:** Established scalable directory structure (`assets/`, `resources/themes/`, `scenes/main/`, `scenes/battle/`, `scenes/ui/`, `scripts/autoload/`, `scripts/main/`, `scripts/battle/`, `scripts/ui/`, `test/`).
- **Dark-Fantasy Visual Direction & Theme:** Documented verified WCAG AA palette tokens in `DESIGN.md` and `UIPalette` (`scripts/autoload/ui_palette.gd`) and created `resources/themes/dark_fantasy_theme.tres` with crisp pixel borders and high-contrast `#F5B942` keyboard focus rings (`9.12:1`).
- **Replaceable Pixel-Art Placeholder Assets:** Generated 26 pixel-art PNG placeholders across `assets/sprites/` (knight hero, dune raider enemy, badlands canyon arena backdrop, gothic skull cabinet crest, crimson mechanical lever, 7 HUD glyphs, 5 white-outlined gear icons, and all 9 core slot symbols).
- **Modular Battle UI Scenes:**
  - `TopHud` (`scenes/ui/top_hud.tscn`): Parchment floor scroll badge, two-row resource/wave status strip, and `46x48` Symbol Guide button.
  - `BattleArena` (`scenes/battle/battle_arena.tscn`): Weathered parchment map border, canyon backdrop, stage banner, and solid high-contrast player/enemy HUD cards above crisp pixel sprites.
  - `SlotMachinePanel` (`scenes/ui/slot_machine_panel.tscn`): Skull-crested plum-iron cabinet, 3 independent vertical stone reel columns showing a 3x3 static preview of the 9 initial symbols, center payline indicators, `48x124` mechanical lever button, `44px`-tall crimson spin button, and status readout bar.
  - `BottomEquipmentBar` (`scenes/ui/bottom_equipment_bar.tscn`): Six `50x48` stone equipment tabs (5 occupied gear/relic/potion placeholders + 1 empty slot) with amber active selection highlight and a wrapping active-slot inspector drawer.
  - `BattleScreen` & `Main` (`scenes/battle/battle_screen.tscn`, `scenes/main/main.tscn`): Responsive three-tier layout controller (`PORTRAIT_COMPACT`, `PORTRAIT_TABLET`, `WIDE_SPLIT`), Escape-closable Symbol Guide modal, and `READY`/`LOADING`/`EMPTY`/`ERROR` view-state support on all data panels.
- **Automated Verification:** Added `test/test_phase1_smoke.gd` verifying project settings, `>=44x44` touch targets, keyboard focus support, element-by-element UI click-through, view states, and zero viewport overflow across four screen aspect ratios.

### Known Issues
- None blocking Phase 1. When running Godot CLI inside a restricted OS sandbox without `%APPDATA%` write access, Godot prints a non-fatal warning that `user://logs/godot.log` could not be opened; normal desktop and Android runs are unaffected.
- Placeholder `.tscn` files omit optional `uid://` headers until re-saved in the Godot GUI editor; all `res://` paths resolve and run without error.

### Pending Tasks (Upcoming Phases)
- **Phase 2 (Slot Machine System):** Independent 3-reel spinning animations, symbol definitions, configurable weighted probabilities, sequential reel stopping, combination detection, spin results display, and SFX hooks.
- **Phase 3 (Combat System):** Player/enemy stats, HP damage/critical/block/heal resolution from slot outcomes, enemy turns, and victory/defeat states.
- **Phase 4 (Gameplay Progression):** Randomized roguelike encounter map (normal, elite, treasure, merchant, rest, boss) and reward selection.
- **Phase 5 to Phase 11:** Inventory & equipment stats, relics & hold/reroll manipulation, enemy/boss variety, shop economy, persistent save & hub meta-progression, final art/audio polish, and Android export optimization.
