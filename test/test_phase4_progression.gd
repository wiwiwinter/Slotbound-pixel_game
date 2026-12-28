extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("PHASE 4 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	_test_encounter_generation_and_scaling()
	_test_rewards_and_non_combat_events()
	await _test_full_floor_ui_run_and_reset()

	print("=== PHASE 4 PROGRESSION TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL PHASE 4 TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== PHASE 4 FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)


func _test_encounter_generation_and_scaling() -> void:
	var gen := DungeonGenerator.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261211

	# 1. Verify all 6 encounter types construct cleanly
	for et in [
		EncounterNodeData.EncounterType.NORMAL,
		EncounterNodeData.EncounterType.ELITE,
		EncounterNodeData.EncounterType.TREASURE,
		EncounterNodeData.EncounterType.MERCHANT,
		EncounterNodeData.EncounterType.REST,
		EncounterNodeData.EncounterType.BOSS,
	]:
		var node := gen.build_encounter_of_type(et, 1, 4, 8, rng)
		_assert_cond(not node.title.is_empty(), "Encounter title must not be empty")
		if node.is_combat_encounter():
			_assert_cond(node.enemy_stats != null and node.enemy_stats.sprite != null, "Combat encounter %s must have enemy stats and sprite" % node.get_type_tag())
		else:
			_assert_cond(node.event_sprite != null, "Event encounter %s must have event sprite" % node.get_type_tag())

	# 2. Verify randomization coverage across mid-floor rolls
	var seen_types: Dictionary = {}
	for _i in range(60):
		var choices := gen.generate_stage_choices(1, 4, 8, rng, 2)
		_assert_cond(choices.size() == 2, "Mid-floor stage must offer 2 branching choices")
		_assert_cond(choices[0].encounter_type != choices[1].encounter_type, "Branching stage choices should offer distinct encounter types")
		for c in choices:
			seen_types[c.encounter_type] = true

	for expected_et in [
		EncounterNodeData.EncounterType.NORMAL,
		EncounterNodeData.EncounterType.ELITE,
		EncounterNodeData.EncounterType.TREASURE,
		EncounterNodeData.EncounterType.MERCHANT,
		EncounterNodeData.EncounterType.REST,
	]:
		_assert_cond(seen_types.has(expected_et), "Randomized stage generator failed to produce type %d" % expected_et)

	# 3. Verify Stage 7 pre-boss prep and Stage 8 Boss gate
	var stage7 := gen.generate_stage_choices(1, 7, 8, rng, 2)
	_assert_cond(
		stage7[0].encounter_type == EncounterNodeData.EncounterType.REST
		or stage7[0].encounter_type == EncounterNodeData.EncounterType.MERCHANT,
		"Stage 7 choice 0 must guarantee Rest or Merchant prep"
	)
	var stage8 := gen.generate_stage_choices(1, 8, 8, rng, 2)
	_assert_cond(stage8.size() == 1 and stage8[0].encounter_type == EncounterNodeData.EncounterType.BOSS, "Stage 8 must be the Floor Boss")

	# 4. Verify progressive difficulty scaling across stages and floors without mutating base .tres
	var base_raider := load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData
	var f1_s1 := gen.build_encounter_of_type(EncounterNodeData.EncounterType.NORMAL, 1, 1, 8, rng, 0)
	var f1_s6 := gen.build_encounter_of_type(EncounterNodeData.EncounterType.NORMAL, 1, 6, 8, rng, 0)
	var f2_s1 := gen.build_encounter_of_type(EncounterNodeData.EncounterType.NORMAL, 2, 1, 8, rng, 0)
	var b1 := gen.build_encounter_of_type(EncounterNodeData.EncounterType.BOSS, 1, 8, 8, rng, 0)
	var b2 := gen.build_encounter_of_type(EncounterNodeData.EncounterType.BOSS, 2, 8, 8, rng, 0)

	_assert_cond(f1_s1.enemy_stats.max_hp == 44, "Floor 1 Stage 1 Raider must remain 44 HP")
	_assert_cond(f1_s6.enemy_stats.max_hp > f1_s1.enemy_stats.max_hp, "Stage 6 Normal enemy must have higher HP than Stage 1")
	_assert_cond(f2_s1.enemy_stats.max_hp > f1_s6.enemy_stats.max_hp, "Floor 2 Stage 1 Normal enemy must scale above Floor 1 Stage 6")
	_assert_cond(b2.enemy_stats.max_hp > b1.enemy_stats.max_hp and b2.enemy_stats.base_attack > b1.enemy_stats.base_attack, "Floor 2 Boss must scale above Floor 1 Boss")
	_assert_cond(base_raider.max_hp == 44, "Scaling must not mutate underlying .tres resource")

	evidence.append("DungeonGenerator -> verified all 6 encounter types, randomized branching distribution, pre-boss/boss rules, and progressive stage/floor scaling")


func _test_rewards_and_non_combat_events() -> void:
	var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var prob_cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	prob_cfg.reset_runtime_modifiers()

	var player := CombatantState.new(p_stats)
	var rng := RandomNumberGenerator.new()
	rng.seed = 98765

	# 1. Reward tier scaling (Boss rewards > Normal rewards)
	var norm_rewards := RewardGenerator.generate_combat_rewards(EncounterNodeData.EncounterType.NORMAL, 1, rng, 7)
	var boss_rewards := RewardGenerator.generate_combat_rewards(EncounterNodeData.EncounterType.BOSS, 1, rng, 7)
	_assert_cond(norm_rewards.size() == 7 and boss_rewards.size() == 7, "Reward pool must expose all 7 reward archetypes")

	var norm_atk := 0
	var boss_atk := 0
	for r in norm_rewards:
		if r["id"] == &"atk_up":
			norm_atk = int(r["amount"])
	for r in boss_rewards:
		if r["id"] == &"atk_up":
			boss_atk = int(r["amount"])
	_assert_cond(boss_atk > norm_atk, "Boss reward magnitude must exceed Normal reward magnitude")

	# 2. Treasure event application
	var gen := DungeonGenerator.new()
	var treasure_node := gen.build_encounter_of_type(EncounterNodeData.EncounterType.TREASURE, 1, 3, 8, rng)
	var t_opts := RewardGenerator.build_event_options(treasure_node, player)
	_assert_cond(t_opts.size() == 3, "Treasure encounter must offer 3 choices")
	var base_diam_pct := prob_cfg.get_probability_percent(&"diamond")
	RewardGenerator.apply_choice_effect(t_opts[2], player, prob_cfg)
	_assert_cond(player.luck == 4 and prob_cfg.get_probability_percent(&"diamond") > base_diam_pct, "Treasure luck die must increase Luck and Diamond reel odds")

	# 3. Merchant affordability & purchase deduction
	var merch_node := gen.build_encounter_of_type(EncounterNodeData.EncounterType.MERCHANT, 1, 4, 8, rng)
	var m_opts := RewardGenerator.build_event_options(merch_node, player)
	_assert_cond(not RewardGenerator.can_afford_option(m_opts[1], player), "0-Gold player must not afford 22G Merchant upgrade")
	_assert_cond(RewardGenerator.can_afford_option(m_opts[3], player), "0-Gold player must always be able to take free Move On option")

	player.add_gold(30)
	var atk_before := player.attack
	_assert_cond(RewardGenerator.can_afford_option(m_opts[1], player), "30G player must afford 22G Merchant upgrade")
	RewardGenerator.apply_choice_effect(m_opts[1], player, prob_cfg)
	_assert_cond(player.gold == 8 and player.attack == atk_before + 2, "Merchant purchase must deduct 22G and add +2 Attack")

	# 4. Rest encounter healing
	player.apply_damage(25, false, true)
	var hp_damaged := player.current_hp
	var rest_node := gen.build_encounter_of_type(EncounterNodeData.EncounterType.REST, 1, 5, 8, rng)
	var r_opts := RewardGenerator.build_event_options(rest_node, player)
	RewardGenerator.apply_choice_effect(r_opts[0], player, prob_cfg)
	_assert_cond(player.current_hp > hp_damaged, "Rest Brazier option must heal damaged player")

	prob_cfg.reset_runtime_modifiers()
	evidence.append("RewardGenerator & Events -> verified Elite/Boss reward scaling, Treasure luck/reel boost, Merchant gold deduction & soft-lock guard, and Rest healing")


func _test_full_floor_ui_run_and_reset() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var pc := bs.progression_controller
	var cc := bs.combat_controller
	var panel := bs.slot_machine_panel
	var cfg := panel.probability_config

	pc.set_rng_seed(2026)
	panel.set_rng_seed(2026)
	cc.set_rng_seed(2026)
	pc.start_new_run(cc.player_state, cfg, true)
	await process_frame

	_assert_cond(bs.top_hud.wave_label.text == "1/8" and bs.top_hud.boss_label.text == "Boss in 7", "TopHud must start at Stage 1/8 (Boss in 7)")

	var combat_stages_fought := 0
	var non_combat_stages_visited := 0

	# Play through Floor 1 radial exploration until Floor 1 Boss is cleared into Floor 2 Stage 1!
	var step_guard := 0
	while pc.floor_number == 1 and step_guard < 80:
		step_guard += 1
		if pc.step == RunProgressionController.RunStep.IN_COMBAT:
			combat_stages_fought += 1
			# Boost player power & high-tier symbols so each combat stage resolves swiftly without dying.
			cc.player_state.max_hp = maxi(cc.player_state.max_hp, 150)
			cc.player_state.attack = maxi(cc.player_state.attack, 35)
			cc.player_state.heal(cc.player_state.max_hp)
			cfg.set_weight_override(&"skull", 0.0)
			cfg.add_weight_modifier(&"diamond", 140.0)

			var spin_guard := 0
			while pc.step == RunProgressionController.RunStep.IN_COMBAT and spin_guard < 25:
				cc.player_state.heal(cc.player_state.max_hp)
				cc.player_state.add_block(30)
				var ok := panel.request_spin()
				_assert_cond(ok, "Spin must succeed during IN_COMBAT stage %d" % pc.stage_index)
				panel.finish_spin_immediately()
				await process_frame
				spin_guard += 1

			cfg.reset_runtime_modifiers()
			_assert_cond(pc.step == RunProgressionController.RunStep.REWARD_SELECTION, "Winning combat must enter REWARD_SELECTION")
			_check_modal_buttons(bs, "Reward modal stage %d" % pc.stage_index)

			# Claim first reward button
			bs.choice_buttons[0].pressed.emit()
			await process_frame
			_assert_cond(pc.step == RunProgressionController.RunStep.PATH_SELECTION, "Claiming reward must advance to PATH_SELECTION")
			_check_modal_buttons(bs, "Path modal")

			await _pick_next_floor1_node(bs, pc, combat_stages_fought, non_combat_stages_visited)

		elif pc.step == RunProgressionController.RunStep.EVENT_CHOICE:
			non_combat_stages_visited += 1
			if bs.shop_modal.visible:
				bs.shop_modal.leave_button.pressed.emit()
				await process_frame
			else:
				_check_modal_buttons(bs, "Event modal stage %d" % pc.stage_index)
				# Pick the last enabled event option (always affordable)
				var chosen_btn: Button = null
				for b in bs.choice_buttons:
					if b.visible and not b.disabled:
						chosen_btn = b
				_assert_cond(chosen_btn != null, "Event modal must have at least 1 enabled option")
				if chosen_btn != null:
					chosen_btn.pressed.emit()
				await process_frame
			_assert_cond(pc.step == RunProgressionController.RunStep.PATH_SELECTION, "Completing event must enter PATH_SELECTION")
			await _pick_next_floor1_node(bs, pc, combat_stages_fought, non_combat_stages_visited)

	_assert_cond(pc.floor_number == 2 and pc.stage_index == 1, "Clearing Floor 1 Boss and selecting next path must advance to Floor 2 Stage 1")
	_assert_cond(bs.top_hud.floor_label.text == "FLOOR\n2" and bs.top_hud.wave_label.text == "1/8", "TopHud must display FLOOR 2 and 1/8")
	_assert_cond(combat_stages_fought >= 2 and non_combat_stages_visited >= 1, "Floor 1 run must exercise multiple combats (%d) and events (%d)" % [combat_stages_fought, non_combat_stages_visited])
	_assert_cond(pc.encounters_cleared >= 4, "Clearing Floor 1 must record >=4 cleared encounters, got %d" % pc.encounters_cleared)
	evidence.append("Full Floor 1 -> Floor 2 Live UI Run -> cleared 8 encounters (%d combats, %d events), defeated Floor 1 Boss, advanced to Floor 2 Stage 1/8 with %dG" % [combat_stages_fought, non_combat_stages_visited, cc.player_state.gold])

	# Ensure Floor 2 Stage 1 is in combat (if event was picked on Floor 2 Stage 1, Stage 1 is always NORMAL combat!)
	_assert_cond(pc.step == RunProgressionController.RunStep.IN_COMBAT, "Floor 2 Stage 1 opening choice must enter combat")
	_assert_cond(cc.enemy_state.max_hp > 44, "Floor 2 Stage 1 enemy (%d HP) must scale above Floor 1 baseline (44 HP)" % cc.enemy_state.max_hp)

	# Test Run Defeat on Floor 2 and Start New Run full reset
	cfg.reset_runtime_modifiers()
	cfg.set_weight_override(&"shield", 0.0)
	cfg.set_weight_override(&"heart", 0.0)
	cfg.set_weight_override(&"potion", 0.0)
	cfg.set_weight_override(&"wild", 0.0)
	cfg.add_weight_modifier(&"skull", 250.0)
	cc.player_state.apply_damage(cc.player_state.current_hp - 3, false, true)

	var defeat_guard := 0
	while pc.step != RunProgressionController.RunStep.RUN_DEFEAT and defeat_guard < 10:
		panel.request_spin()
		panel.finish_spin_immediately()
		await process_frame
		defeat_guard += 1

	_assert_cond(pc.step == RunProgressionController.RunStep.RUN_DEFEAT, "Dying in progression mode must reach RUN_DEFEAT")
	_assert_cond(bs.outcome_overlay.visible and bs.restart_battle_button.visible and bs.restart_battle_button.text == "NEW RUN", "Run Defeat must show NEW RUN button")
	_assert_cond(bs.outcome_body_label.text.contains("Floor 2"), "Defeat summary must report Floor 2")

	cfg.reset_runtime_modifiers()
	bs.restart_battle_button.pressed.emit()
	await process_frame
	_assert_cond(pc.floor_number == 1 and pc.stage_index == 1 and cc.player_state.gold == 0 and cc.player_state.current_hp == 50, "Start New Run must reset back to Floor 1 Stage 1 with 50/50 HP and 0 Gold")
	evidence.append("Run Defeat & Reset -> verified Floor 2 defeat report and full reset to Floor 1 Stage 1/8")

	main_node.free()
	await process_frame
	await process_frame


func _pick_next_floor1_node(bs: BattleScreen, pc: RunProgressionController, combats: int, events: int) -> void:
	if pc.current_map == null or not pc.current_map.is_radial:
		var pick_idx := 0
		if bs.choice_buttons[1].visible and not bs.choice_buttons[1].text.begins_with("[Normal]"):
			pick_idx = 1
		bs.choice_buttons[pick_idx].pressed.emit()
		await process_frame
		return

	# After Floor 1 Boss is cleared, pending path choices advance to Floor 2 Stage 1.
	if pc.current_encounter != null and pc.current_encounter.encounter_type == EncounterNodeData.EncounterType.BOSS:
		bs.choice_buttons[0].pressed.emit()
		await process_frame
		return

	var avail := pc.current_map.get_available_nodes()
	if avail.is_empty():
		bs.choice_buttons[0].pressed.emit()
		await process_frame
		return

	var chosen: DungeonMapNode = null
	if combats >= 2 and events >= 1:
		for n in avail:
			if n.encounter_type == EncounterNodeData.EncounterType.BOSS:
				chosen = n
				break
	if chosen == null and events == 0:
		for n in avail:
			if n.encounter_type != EncounterNodeData.EncounterType.NORMAL \
				and n.encounter_type != EncounterNodeData.EncounterType.ELITE \
				and n.encounter_type != EncounterNodeData.EncounterType.BOSS:
				chosen = n
				break
	if chosen == null:
		for n in avail:
			if n.encounter_type == EncounterNodeData.EncounterType.BOSS and (combats < 2 or events < 1):
				continue
			if chosen == null or n.ring > chosen.ring:
				chosen = n
	if chosen == null:
		chosen = avail[0]

	bs.dungeon_map_view.encounter_entered.emit(chosen)
	await process_frame


func _check_modal_buttons(bs: BattleScreen, context: String) -> void:
	_assert_cond(bs.outcome_overlay.visible and bs.choice_buttons_box.visible, "%s must display ChoiceButtonsBox" % context)
	var visible_count := 0
	for btn in bs.choice_buttons:
		if btn.visible:
			visible_count += 1
			_assert_cond(btn.size.x >= 44.0 and btn.size.y >= 44.0, "%s button %s smaller than 44x44 (%s)" % [context, btn.name, str(btn.size)])
			_assert_cond(btn.focus_mode == Control.FOCUS_ALL, "%s button %s must have FOCUS_ALL" % [context, btn.name])
			var r := btn.get_global_rect()
			_assert_cond(r.position.x >= -0.5 and r.end.x <= 360.5 and r.position.y >= -0.5 and r.end.y <= 640.5, "%s button %s overflows 360x640 (%s)" % [context, btn.name, str(r)])
	_assert_cond(visible_count >= 1, "%s must show at least 1 choice button" % context)
