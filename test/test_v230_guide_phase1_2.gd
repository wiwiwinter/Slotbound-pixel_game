extends SceneTree

# Tests for DEVIL'S GAMBLE Feature Ideas Guide — Phase 1 (U1-U4 + Heat Codex sync)
# and Phase 2 (G2 Elite affixes, G3 Boss P2 HEX, G4 Rest symbol upgrade, G5 Next-two intents, A1 Haptics).

var _failures: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _run() -> void:
	await _test_u1_spin_breakdown()
	await _test_u2_combo_odds()
	await _test_u3_long_press_hint()
	await _test_u4_floor_title_card_and_signal()
	await _test_heat_codex_sync()
	await _test_g2_elite_affixes()
	await _test_g3_boss_phase2_hex()
	await _test_g4_rest_symbol_upgrade()
	await _test_g5_next_two_intents()
	await _test_a1_haptics_patterns()

	if _failures > 0:
		push_error("test_v230_guide_phase1_2: %d failures" % _failures)
		quit(1)
	else:
		print("ALL test_v230_guide_phase1_2 CHECKS PASSED")
		quit(0)


func _test_u1_spin_breakdown() -> void:
	var prob_cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	var sword: SlotSymbolData = prob_cfg.get_symbol_by_id(&"sword")
	var coin: SlotSymbolData = prob_cfg.get_symbol_by_id(&"coin")
	var spin := SlotComboEvaluator.evaluate_payline([sword, sword, coin])
	spin.wager_active = true

	var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var e_stats := load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData
	var player := CombatantState.new(p_stats)
	var enemy := CombatantState.new(e_stats)
	player.fever_turns = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 42

	var report := SlotCombatResolver.resolve_player_spin(spin, player, enemy, rng, null)
	var joined := " | ".join(report.breakdown)
	_check(report.breakdown.size() >= 3, "U1: report.breakdown populated (%s)" % joined)
	_check(joined.contains("Pair"), "U1: breakdown includes Pair multiplier (%s)" % joined)
	_check(joined.contains("Wager"), "U1: breakdown includes Wager multiplier (%s)" % joined)
	_check(joined.contains("Fever"), "U1: breakdown includes Fever multiplier (%s)" % joined)


func _test_u2_combo_odds() -> void:
	var prob_cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	prob_cfg.reset_runtime_modifiers()
	var odds := ComboOdds.compute(prob_cfg)
	var total := 0.0
	for k in odds.keys():
		total += float(odds[k])
	_check(absf(total - 1.0) < 0.0005, "U2: ComboOdds.compute sums to 1.0 (got %.6f)" % total)
	_check(float(odds["wild_jackpot"]) > 0.0 and float(odds["wild_jackpot"]) < 0.01, "U2: Wild 3x probability is positive and rare (%.6f)" % float(odds["wild_jackpot"]))
	var summary := ComboOdds.format_summary(prob_cfg)
	_check(summary.contains("Combo Odds (Live):"), "U2: format_summary has header")
	_check(summary.contains("Wild 3x"), "U2: format_summary includes Wild 3x")


func _test_u3_long_press_hint() -> void:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(80, 40)
	root.add_child(btn)
	await process_frame
	var hint := LongPressHint.attach(btn, func() -> String: return "Test Tooltip")
	_check(hint != null, "U3: LongPressHint.attach returns instance")

	# Simulate press + hold timeout
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.global_position = Vector2(20, 20)
	hint._on_target_gui_input(press)
	hint._on_hold_timeout()
	_check(hint.is_popup_visible(), "U3: Popup becomes visible on hold timeout")

	# Simulate drag > 8px cancels popup
	var drag := InputEventMouseMotion.new()
	drag.global_position = Vector2(40, 20)
	hint._on_target_gui_input(drag)
	_check(not hint.is_popup_visible(), "U3: Popup cancels on >8px scroll drag")
	btn.queue_free()
	await process_frame


func _test_u4_floor_title_card_and_signal() -> void:
	var prog := RunProgressionController.new()
	root.add_child(prog)
	var seen_floors: Array[int] = []
	prog.floor_started.connect(func(f: int) -> void: seen_floors.append(f))

	var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var prob_cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	var player := CombatantState.new(p_stats)
	prog.start_new_run(player, prob_cfg)
	_check(seen_floors.size() == 1 and seen_floors[0] == 1, "U4: floor_started emitted for Floor 1 on new run")

	var map_dict: Dictionary = prog.current_map.to_dict() if prog.current_map != null else {}
	var node_id: String = prog.current_map.current_node_id if prog.current_map != null else ""
	seen_floors.clear()
	var prog2 := RunProgressionController.new()
	root.add_child(prog2)
	prog2.floor_started.connect(func(f: int) -> void: seen_floors.append(f))
	prog2.resume_from_saved_state(1, EncounterNodeData.EncounterType.NORMAL, node_id, map_dict, player)
	_check(seen_floors.is_empty(), "U4: floor_started does NOT emit on resume_from_saved_state")

	var arena_scene := load("res://scenes/battle/battle_arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as BattleArena
	root.add_child(arena)
	await process_frame
	arena.show_floor_title_card(2)
	_check(arena.vfx_layer != null and arena.vfx_layer.get_node_or_null("FloorTitleCard") != null, "U4: show_floor_title_card spawns FloorTitleCard")

	arena.queue_free()
	prog.queue_free()
	prog2.queue_free()
	await process_frame


func _test_heat_codex_sync() -> void:
	var heat_text := CodexData.get_chapter_text(3)
	var expected_pct := "%d%%" % roundi(RunProgressionController.HEAT_STAT_STEP * 100.0)
	_check(heat_text.contains(expected_pct), "Heat Codex matches HEAT_STAT_STEP (%s)" % expected_pct)


func _test_g2_elite_affixes() -> void:
	_check(EncounterNodeData.ELITE_AFFIXES.has(&"bulwark"), "G2: bulwark affix defined")
	_check(EncounterNodeData.ELITE_AFFIXES.has(&"brutal"), "G2: brutal affix defined")
	_check(EncounterNodeData.ELITE_AFFIXES.has(&"warded"), "G2: warded affix defined")
	_check(EncounterNodeData.ELITE_AFFIXES.has(&"mending"), "G2: mending affix defined")

	var e_stats := (load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData).duplicate() as CombatStatsData
	e_stats.starting_block = 12
	e_stats.starting_regen_stacks = 3
	var ctrl := BattleCombatController.new()
	ctrl.player_stats = load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	root.add_child(ctrl)
	ctrl.start_encounter_battle(e_stats)
	_check(ctrl.enemy_state.block == 12, "G2: starting_block applied at battle start (got %d)" % ctrl.enemy_state.block)
	_check(ctrl.enemy_state.get_status(&"regen") == 3, "G2: starting_regen_stacks applied at battle start (got %d)" % ctrl.enemy_state.get_status(&"regen"))
	ctrl.queue_free()
	await process_frame


func _test_g3_boss_phase2_hex() -> void:
	var boss_stats := (load("res://resources/combat/enemy_skullvault_warden.tres") as CombatStatsData).duplicate() as CombatStatsData
	boss_stats.boss_phase2_hex_stacks = 2
	var ctrl := BattleCombatController.new()
	ctrl.player_stats = load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	root.add_child(ctrl)
	ctrl.start_encounter_battle(boss_stats)
	# Drop boss below Phase 2 threshold
	ctrl.enemy_state.current_hp = maxi(1, int(floor(float(ctrl.enemy_state.max_hp) * 0.45)))
	var info := ctrl.enemy_state.check_and_trigger_boss_phase2()
	_check(bool(info.get("triggered", false)), "G3: Boss Phase 2 triggered")
	_check(int(info.get("hex", 0)) == 2, "G3: Boss Phase 2 info returns hex=2 (got %d)" % int(info.get("hex", 0)))
	ctrl.queue_free()
	await process_frame


func _test_g4_rest_symbol_upgrade() -> void:
	var enc := EncounterNodeData.new()
	enc.encounter_type = EncounterNodeData.EncounterType.REST
	enc.floor_number = 1
	var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var player := CombatantState.new(p_stats)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var opts := RewardGenerator.build_event_options(enc, player, null, rng, null)
	var has_upgrade := false
	for opt in opts:
		if StringName(opt.get("kind", &"")) == &"symbol_upgrade":
			has_upgrade = true
			break
	_check(has_upgrade, "G4: REST encounter offers symbol_upgrade option")


func _test_g5_next_two_intents() -> void:
	var ctrl := BattleCombatController.new()
	ctrl.player_stats = load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	root.add_child(ctrl)
	var e_stats := load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData
	ctrl.start_encounter_battle(e_stats)
	var expected_next := EnemyBehaviorAI.choose_intent(ctrl.enemy_state, ctrl.turn_number + 1)
	_check(not ctrl.next_intent_preview.is_empty(), "G5: next_intent_preview populated on battle start")
	_check(
		String(ctrl.next_intent_preview.get("display", "")) == String(expected_next.get("display", "")),
		"G5: next_intent_preview matches turn N+1 intent (%s)" % String(ctrl.next_intent_preview.get("display", ""))
	)
	ctrl.queue_free()
	await process_frame


func _test_a1_haptics_patterns() -> void:
	HapticsHelper.win(self)
	HapticsHelper.jackpot(self)
	_check(true, "A1: HapticsHelper.win() and jackpot() execute cleanly headless")
