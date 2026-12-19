extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("PHASE 3 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var e_stats := load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData
	var prob_cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	_assert_cond(p_stats != null and e_stats != null and prob_cfg != null, "Core combat & slot resources must load")
	if p_stats == null or e_stats == null or prob_cfg == null:
		call_deferred("quit", 1)
		return

	_test_combatant_state_mechanics(p_stats)
	_test_slot_to_combat_calculations(p_stats, e_stats, prob_cfg)
	await _test_live_battle_victory_and_defeat()

	print("=== PHASE 3 COMBAT SYSTEM TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL PHASE 3 TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== PHASE 3 FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)


func _test_combatant_state_mechanics(p_stats: CombatStatsData) -> void:
	var unit := CombatantState.new(p_stats)
	_assert_cond(unit.current_hp == 50 and unit.max_hp == 50, "Player must initialize to 50/50 HP")

	# Block absorption test
	unit.add_block(10)
	var hit1 := unit.apply_damage(6, false, false)
	_assert_cond(int(hit1["blocked"]) == 6 and int(hit1["hp_lost"]) == 0 and unit.block == 4 and unit.current_hp == 50, "10 Block must fully absorb 6 damage leaving 4 Block")

	var hit2 := unit.apply_damage(12, true, false)
	_assert_cond(int(hit2["blocked"]) == 4 and int(hit2["hp_lost"]) == 8 and unit.block == 0 and unit.current_hp == 42, "Remaining 4 Block must absorb 4 of 12 damage")

	# Piercing damage ignores block
	unit.add_block(15)
	var pierce := unit.apply_damage(5, false, true)
	_assert_cond(int(pierce["blocked"]) == 0 and int(pierce["hp_lost"]) == 5 and unit.block == 15 and unit.current_hp == 37, "Piercing hazard damage must bypass Block")

	# Healing clamped at max_hp
	var restored := unit.heal(20)
	_assert_cond(restored == 13 and unit.current_hp == 50, "Heal must clamp cleanly at max_hp (50)")
	evidence.append("CombatantState -> verified HP, Block absorption, piercing hazard damage, and clamped healing")


func _test_slot_to_combat_calculations(
	p_stats: CombatStatsData,
	e_stats: CombatStatsData,
	cfg: SlotProbabilityConfig
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345

	var sword := cfg.get_symbol_by_id(&"sword")
	var shield := cfg.get_symbol_by_id(&"shield")
	var heart := cfg.get_symbol_by_id(&"heart")
	var lightning := cfg.get_symbol_by_id(&"lightning")
	var potion := cfg.get_symbol_by_id(&"potion")
	var skull := cfg.get_symbol_by_id(&"skull")
	var wild := cfg.get_symbol_by_id(&"wild")

	var player := CombatantState.new(p_stats)
	var enemy := CombatantState.new(e_stats)

	# 1. Non-crit Sword Triple damage check
	player.crit_chance = 0.0
	var spin_sword := SlotComboEvaluator.evaluate_payline([sword, sword, sword])
	var rep_sword := SlotCombatResolver.resolve_player_spin(spin_sword, player, enemy, rng)
	_assert_cond(rep_sword.enemy_hp_lost > 15 and not rep_sword.was_critical_hit, "3x Sword must deal strong physical damage")

	# 2. Guaranteed Critical Hit on 3x Lightning
	enemy.reset_for_new_battle(false)
	var spin_light := SlotComboEvaluator.evaluate_payline([lightning, lightning, lightning])
	var rep_light := SlotCombatResolver.resolve_player_spin(spin_light, player, enemy, rng)
	_assert_cond(rep_light.was_critical_hit and rep_light.enemy_hp_lost > rep_sword.enemy_hp_lost, "3x Lightning must guarantee a Critical Hit")

	# 3. Shield Block + Enemy Intent Absorption
	player.reset_for_new_battle(false)
	player.crit_chance = 0.0
	var spin_shield := SlotComboEvaluator.evaluate_payline([shield, shield, shield])
	var rep_shield := SlotCombatResolver.resolve_player_spin(spin_shield, player, enemy, rng)
	_assert_cond(rep_shield.player_block_gained >= 15 and player.block == rep_shield.player_block_gained, "3x Shield must grant defensive Block")

	var enemy_Copy := CombatantState.new(e_stats)
	enemy_Copy.crit_chance = 0.0
	var rep_enemy := SlotCombatResolver.resolve_enemy_intent(
		{"label": "Strike", "damage": 7, "block": 0}, enemy_Copy, player, rng
	)
	_assert_cond(rep_enemy.player_blocked == 7 and rep_enemy.player_hp_lost == 0, "Shield Block must absorb enemy 7-damage Strike")

	# 4. Healing + Potion Crit Buff
	player.apply_damage(30, false, true)
	var hp_before := player.current_hp
	var spin_heart := SlotComboEvaluator.evaluate_payline([heart, heart, potion])
	var rep_heart := SlotCombatResolver.resolve_player_spin(spin_heart, player, enemy_Copy, rng)
	_assert_cond(rep_heart.player_healed > 0 and player.current_hp > hp_before, "2x Heart + Potion kicker must heal player HP")
	_assert_cond(player.bonus_crit_chance > 0.0, "Potion kicker must apply bonus crit chance buff")

	# 5. Wild Jackpot & Triple Skull Hazard
	enemy_Copy.reset_for_new_battle(false)
	var spin_jackpot := SlotComboEvaluator.evaluate_payline([wild, wild, wild])
	var rep_jackpot := SlotCombatResolver.resolve_player_spin(spin_jackpot, player, enemy_Copy, rng)
	_assert_cond(rep_jackpot.was_critical_hit and rep_jackpot.player_block_gained > 0 and rep_jackpot.player_gold_gained >= 15, "3x Wild Jackpot must deal crit damage, add block, and grant at least 15 Gold")

	var hp_pre_skull := player.current_hp
	var spin_skull := SlotComboEvaluator.evaluate_payline([skull, skull, skull])
	var rep_skull := SlotCombatResolver.resolve_player_spin(spin_skull, player, enemy_Copy, rng)
	_assert_cond(rep_skull.player_self_damage == 10 and player.block == 0 and player.current_hp == hp_pre_skull - 10, "3x Skull must break Block and deal 10 piercing self-damage")

	evidence.append("SlotCombatResolver -> verified Sword damage, 3x Lightning guaranteed Crit, Shield Block vs Enemy Strike, Heart/Potion heal+buff, Wild Jackpot, and 3x Skull hazard")


func _test_live_battle_victory_and_defeat() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	bs.set_progression_enabled(false)
	var cc := bs.combat_controller
	var panel := bs.slot_machine_panel
	var cfg := panel.probability_config

	_assert_cond(bs.top_hud.hp_label.text == "50/50", "TopHud must start at 50/50 HP")
	_assert_cond(bs.battle_arena.enemy_hp_text.text == "44/44", "BattleArena enemy must start at 44/44 HP")

	# 1. Drive a full multi-turn battle to VICTORY using boosted Diamond/Lightning odds
	cfg.reset_runtime_modifiers()
	cfg.set_weight_override(&"skull", 0.0)
	cfg.add_weight_modifier(&"diamond", 120.0)
	cfg.add_weight_modifier(&"lightning", 80.0)
	panel.set_rng_seed(4242)
	cc.set_rng_seed(4242)

	var safety_turns := 0
	while cc.phase != BattleCombatController.BattlePhase.VICTORY and safety_turns < 15:
		var started := panel.request_spin()
		_assert_cond(started, "Spin must start during active battle")
		panel.finish_spin_immediately()
		await process_frame
		safety_turns += 1

	_assert_cond(cc.phase == BattleCombatController.BattlePhase.VICTORY, "Battle must reach VICTORY state")
	_assert_cond(cc.enemy_state.current_hp == 0, "Defeated enemy HP must reach 0")
	_assert_cond(bs.outcome_overlay.visible and bs.outcome_title_label.text == "Victory!", "Victory modal must appear")
	_assert_cond(panel.combat_locked and panel.spin_button.disabled, "Slot controls must lock upon battle end")
	_assert_cond(bs.restart_battle_button.size.x >= 44.0 and bs.restart_battle_button.size.y >= 44.0, "RestartBattleButton must meet >=44x44 touch target")
	_assert_cond(panel.sfx_hooks.played_history.has(&"battle_victory"), "Victory SFX hook must fire")
	evidence.append("Live Victory Flow -> defeated Dune Raider in %d turns, HUD synced (%s HP, %s Gold), Victory modal opened" % [safety_turns, bs.top_hud.hp_label.text, bs.top_hud.gold_label.text])

	# Click New Battle and verify full state reset while preserving earned Gold
	var earned_gold := cc.player_state.gold
	bs.restart_battle_button.pressed.emit()
	await process_frame
	_assert_cond(not bs.outcome_overlay.visible, "New Battle button must close OutcomeOverlay")
	_assert_cond(not panel.combat_locked and not panel.spin_button.disabled, "New Battle must unlock SpinButton")
	_assert_cond(cc.player_state.current_hp == 50 and cc.enemy_state.current_hp == 44, "New Battle must restore full player and enemy HP")
	_assert_cond(cc.player_state.gold == earned_gold, "Victory restart must preserve earned Gold")
	evidence.append("New Battle Restart -> reset combatants to 50/50 and 44/44 while keeping %d Gold" % earned_gold)

	# 2. Drive a battle to DEFEAT and verify Retry Battle flow
	cfg.reset_runtime_modifiers()
	cfg.set_weight_override(&"shield", 0.0)
	cfg.set_weight_override(&"heart", 0.0)
	cfg.set_weight_override(&"potion", 0.0)
	cfg.set_weight_override(&"wild", 0.0)
	cfg.add_weight_modifier(&"skull", 200.0)
	cc.player_state.apply_damage(42, false, true)
	bs._sync_hud_and_arena()

	safety_turns = 0
	while cc.phase != BattleCombatController.BattlePhase.DEFEAT and safety_turns < 10:
		panel.request_spin()
		panel.finish_spin_immediately()
		await process_frame
		safety_turns += 1

	_assert_cond(cc.phase == BattleCombatController.BattlePhase.DEFEAT, "Battle must reach DEFEAT state when player HP hits 0")
	_assert_cond(cc.player_state.current_hp == 0 and bs.top_hud.hp_label.text == "0/50", "TopHud must show 0/50 HP on Defeat")
	_assert_cond(bs.outcome_overlay.visible and bs.outcome_title_label.text == "Defeat", "Defeat modal must appear")
	_assert_cond(panel.sfx_hooks.played_history.has(&"battle_defeat"), "Defeat SFX hook must fire")
	evidence.append("Live Defeat Flow -> player fell on turn %d, HUD showed 0/50 HP, Defeat modal opened" % cc.turn_number)

	# Press Escape (ui_cancel) on Defeat modal to retry battle
	cfg.reset_runtime_modifiers()
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	bs._unhandled_input(esc)
	await process_frame
	_assert_cond(not bs.outcome_overlay.visible and cc.phase == BattleCombatController.BattlePhase.PLAYER_READY and cc.player_state.current_hp == 50, "Escape on Defeat modal must retry battle cleanly")
	evidence.append("Defeat Retry (Esc) -> closed modal and restored fresh 50/50 battle")

	main_node.free()
	await process_frame
	await process_frame
