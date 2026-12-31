extends SceneTree

# Headless verification suite for Devil's Gamble v3.0 ("Devil's Pact" Expansion):
# M1: Elemental Status Reactions (Shatter Shock + Stun, Rotting Burst AoE)
# M2: Floor 2+ Double Battles (Duo combat, Tap-to-Target, AoE Cleave, Overkill Splash)
# M3: Boss Phase-2 Dramatic Rule Shifts (F1 Summon Squire, F2 Overclock, F3+ Velvet Drum)
# M4: Enemy Slot-Sabotage Gimmicks (Velvet Blindfold, Mimic Coin, Overheated Drum)
# M5: Camp Companions (Ember Imp, Shield Squire, Treasure Hound)
# M6: Devil's Loot Gamble, Arcane Sigil Scrolls (Midas Edge, Blood Chalice, Exorcism Seal) & Save/Resume

var failures: int = 0
var passed: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: %s" % msg)
	else:
		failures += 1
		push_error("FAIL: %s" % msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var main_node := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main_node)
	for _i in range(4):
		await process_frame

	var bs: BattleScreen = main_node.battle_screen
	bs.save_manager.auto_save_enabled = false
	var cc := bs.combat_controller
	var cfg := bs.slot_machine_panel.probability_config
	var sword := cfg.get_symbol_by_id(&"sword")
	var bolt := cfg.get_symbol_by_id(&"lightning")
	var heart := cfg.get_symbol_by_id(&"heart")

	# --- M1: Elemental Status Reactions (Shatter Shock + Stun & Rotting Burst) ---
	var raider := load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData
	var cultist := load("res://resources/combat/enemy_ash_cultist.tres") as CombatStatsData
	cc.start_encounter_battle(raider)
	cc.enemy_state.max_hp = 120
	cc.enemy_state.current_hp = 120
	cc.enemy_state.add_status(&"vulnerable", 2)
	var bolt_spin := SlotComboEvaluator.evaluate_payline([bolt, bolt, sword])
	var rep_shat := SlotCombatResolver.resolve_player_spin(bolt_spin, cc.player_state, cc.enemy_state, cc.rng, bs.relic_manager)
	_check(rep_shat.reaction_callout.contains("SHATTER SHOCK"), "M1: Lightning vs Vulnerable triggers Shatter Shock")
	_check(cc.enemy_state.get_status(&"stun") >= 1, "M1: Shatter Shock applies 1-turn Stun")
	var stun_rep := SlotCombatResolver.resolve_enemy_intent({"damage": 12, "hits": 1}, cc.enemy_state, cc.player_state, cc.rng, bs.relic_manager)
	_check(stun_rep.player_hp_lost == 0 and stun_rep.combat_log_line.contains("STUNNED"), "M1: Stunned enemy skips its turn")

	cc.start_encounter_battle(raider)
	cc.enemy_state.max_hp = 120
	cc.enemy_state.current_hp = 120
	cc.enemy_state.add_status(&"bleed", 3)
	cc.enemy_state.add_status(&"poison", 3)
	var sw_spin := SlotComboEvaluator.evaluate_payline([sword, sword, heart])
	var rep_rot := SlotCombatResolver.resolve_player_spin(sw_spin, cc.player_state, cc.enemy_state, cc.rng, bs.relic_manager)
	_check(rep_rot.reaction_callout.contains("ROTTING BURST") and rep_rot.is_aoe_hit, "M1: Bleed + Poison triggers AoE Rotting Burst")

	# --- M2: Floor 2+ Double Battles (Tap-to-Target, AoE Cleave, Overkill Splash) ---
	cc.start_encounter_battle(raider, cultist)
	_check(cc.has_double_battle() and cc.enemies.size() == 2, "M2: Double Battle initializes 2 living enemies")
	cc.set_target_enemy(1)
	bs._sync_hud_and_arena()
	_check(cc.targeted_enemy_idx == 1 and cc.enemy_state == cc.enemies[1], "M2: Tap-to-Target switches active enemy_state to partner")
	_check(bs.battle_arena.enemy_name_label.text == raider.display_name, "M2: Switching target to partner keeps primary Enemy HUD bound to Enemy 1")
	cc.set_target_enemy(0)
	var partner_hp_before := cc.enemies[1].current_hp
	var cleave_spin := SlotComboEvaluator.evaluate_payline([sword, sword, sword])
	cc.resolve_spin_turn(cleave_spin)
	_check(cc.enemies[1].current_hp < partner_hp_before, "M2: 3x Sword Cleave AoE damages BOTH enemies")

	# Reroll/Nudge single kill must NOT end Double Battle while partner lives!
	cc.start_encounter_battle(raider, cultist)
	cc.enemies[0].current_hp = 1
	cc.enemies[1].max_hp = 60
	cc.enemies[1].current_hp = 60
	var reroll_hit := SlotComboEvaluator.evaluate_payline([sword, sword, heart])
	cc.resolve_reroll_spin(reroll_hit, false)
	_check(cc.phase != BattleCombatController.BattlePhase.VICTORY and cc.targeted_enemy_idx == 1, "M2: Reroll killing Enemy 1 keeps Double Battle active for surviving partner")

	# Overkill Splash test
	cc.start_encounter_battle(raider, cultist)
	cc.enemies[0].current_hp = 2
	var p2_before := cc.enemies[1].current_hp
	var single_hit := SlotComboEvaluator.evaluate_payline([sword, sword, heart])
	cc.resolve_spin_turn(single_hit)
	_check(not cc.enemies[0].is_alive() and cc.enemies[1].current_hp < p2_before, "M2: Overkill damage splashes onto surviving partner")
	_check(cc.targeted_enemy_idx == 1 and cc.enemy_state == cc.enemies[1], "M2: Auto-retargets surviving enemy when Enemy 1 dies")

	# --- M3: Boss Phase-2 Dramatic Rule Shifts ---
	var warden := load("res://resources/combat/enemy_skullvault_warden.tres") as CombatStatsData
	cc.start_encounter_battle(warden)
	cc.enemies[0].current_hp = roundi(float(cc.enemies[0].max_hp) * 0.45)
	cc._check_boss_phase_shift(null)
	_check(cc.has_double_battle() and cc.enemies[1].display_name.contains("Squire"), "M3: F1 Skullvault Warden Phase 2 summons Boneguard Squire")

	var auto_boss := load("res://resources/combat/enemy_gilded_automaton.tres") as CombatStatsData
	cc.start_encounter_battle(auto_boss)
	cc.enemies[0].current_hp = roundi(float(cc.enemies[0].max_hp) * 0.45)
	cc._check_boss_phase_shift(null)
	_check(cc.boss_overclock_active, "M3: F2 Gilded Automaton Phase 2 activates High-Roller Overclock")

	# --- M4: Enemy Slot-Sabotage Gimmicks ---
	bs.slot_machine_panel.set_enemy_sabotage(&"velvet_blindfold")
	_check(bs.slot_machine_panel.active_sabotage == &"velvet_blindfold" and bs.slot_machine_panel.reel_controllers[2]._blindfold_curtain.visible, "M4: Velvet Blindfold shrouds Reel 3")
	bs.slot_machine_panel.clear_enemy_sabotage()
	_check(bs.slot_machine_panel.active_sabotage == &"" and not bs.slot_machine_panel.reel_controllers[2]._blindfold_curtain.visible, "M4: clear_enemy_sabotage lifts Velvet Blindfold")

	# --- M5 & M6: Camp Companions + Arcane Sigil Scrolls + Save/Resume ---
	cc.start_encounter_battle(raider)
	cc.player_state.active_companion_id = "ember_imp"
	cc.player_state.active_sigils = ["midas_edge", "blood_chalice"]
	var gold_before := cc.player_state.gold
	var hp_before_e := cc.enemy_state.current_hp
	var mix_spin := SlotComboEvaluator.evaluate_payline([sword, bolt, heart])
	cc.resolve_spin_turn(mix_spin)
	_check(cc.player_state.gold >= gold_before + 3, "M6: Midas Edge Sigil grants +3G per Sword")
	_check(cc.enemy_state.current_hp < hp_before_e - 8, "M5/M6: Ember Imp + Blood Chalice deal bonus piercing damage")

	bs.battle_arena.bind_companion("treasure_hound")
	_check(bs.battle_arena._companion_sprite != null and bs.battle_arena._companion_sprite.visible, "M5: Camp Companion sprite renders in BattleArena")

	# Verify Devil's Loot Gamble option appears in Reward Selection
	bs.progression_controller.on_combat_finished(true, {"enemy_name": "Dune Raider", "turns": 3}, cc.player_state)
	var has_gamble := false
	for opt in bs.progression_controller._pending_options:
		if String(opt.get("kind", "")) == "devils_loot_gamble":
			has_gamble = true
			break
	_check(has_gamble, "M6: Post-combat rewards include Devil's Double-or-Nothing Loot Gamble")

	main_node.free()
	await process_frame
	print("=== V3.0 DEVIL'S PACT EXPANSION: %d passed, %d failed ===" % [passed, failures])
	quit(1 if failures > 0 else 0)
