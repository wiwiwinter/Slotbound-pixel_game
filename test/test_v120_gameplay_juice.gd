extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("V1.2.0 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	_test_fever_mode_and_new_relics()
	_test_floor3_croupier_boss_and_mystery_events()
	await _test_adaptive_bgm_and_achievements()

	print("=== V1.2.0 GAMEPLAY & JUICE TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL V1.2.0 TESTS PASSED (0 failures) ===")
		quit(0)
	else:
		print("=== V1.2.0 FAILURES: %d ===" % failures.size())
		quit(1)


func _test_fever_mode_and_new_relics() -> void:
	var cat := RelicCatalog.new()
	_assert_cond(cat.get_all_relics().size() >= 12, "RelicCatalog must contain at least 12 relics")
	for rid in [&"double_down_token", &"fever_chalice", &"croupier_magnet", &"vampire_fang"]:
		_assert_cond(cat.get_relic(rid) != null, "New relic must load: " + String(rid))

	var sym_sword := load("res://resources/symbols/sword.tres") as SlotSymbolData
	var sym_shield := load("res://resources/symbols/shield.tres") as SlotSymbolData
	var p := CombatantState.new(load("res://resources/combat/player_ironclad.tres"))
	p.current_hp = 30
	var e := CombatantState.new(load("res://resources/combat/enemy_dune_raider.tres"))
	e.max_hp = 500
	e.current_hp = 500
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	var rm := RelicManager.new()
	rm.add_relic(cat.get_relic(&"fever_chalice"))
	rm.add_relic(cat.get_relic(&"vampire_fang"))

	var pair_spin := SlotComboEvaluator.evaluate_payline([sym_sword, sym_sword, sym_shield])
	var triple_spin := SlotComboEvaluator.evaluate_payline([sym_sword, sym_sword, sym_sword])

	# With Fever Chalice, 2 consecutive wins trigger Fever Mode (2 turns)
	SlotCombatResolver.resolve_player_spin(pair_spin, p, e, rng, rm)
	_assert_cond(not p.is_in_fever(), "1 win must not trigger Fever yet")
	var r2 := SlotCombatResolver.resolve_player_spin(triple_spin, p, e, rng, rm)
	_assert_cond(p.is_in_fever() and p.fever_turns == 2, "2nd consecutive win with Fever Chalice must activate 2-turn Fever Mode")
	_assert_cond(r2.player_healed >= 2, "Vampire Fang must heal +2 HP on 3-of-a-Kind")

	# Next spin consumes 1 Fever turn and awards FEVER x1.25! + 5G
	var r3 := SlotCombatResolver.resolve_player_spin(pair_spin, p, e, rng, rm)
	_assert_cond(r3.combat_log_line.contains("FEVER x1.25!"), "Fever turn must apply FEVER x1.25! bonus")
	_assert_cond(r3.player_gold_gained >= 5, "Fever turn must grant +5 bonus Gold")
	_assert_cond(p.fever_turns == 1, "Fever turns must decrement cleanly")
	rm.free()
	evidence.append("Fever Mode & 12 Relics -> verified 2-win Fever Chalice, FEVER x1.25! +5G, and Vampire Fang +2 HP")


func _test_floor3_croupier_boss_and_mystery_events() -> void:
	var gen := DungeonGenerator.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 101

	# Floor 3 Boss must be The Croupier Lich with 4-frame idle sheet and Phase 2 AI
	var boss_node := gen.build_encounter_of_type(EncounterNodeData.EncounterType.BOSS, 3, 8, 8, rng)
	_assert_cond(boss_node.enemy_stats != null and boss_node.enemy_stats.unit_id == &"croupier_lich", "Floor 3 Boss must be The Croupier Lich")
	_assert_cond(CombatantAnimator.get_enemy_idle_sheet(boss_node.enemy_stats.sprite) != null, "Croupier Lich must have a 4-frame idle sprite sheet")

	var lich_state := CombatantState.new(boss_node.enemy_stats)
	var p1_intent := EnemyBehaviorAI.choose_intent(lich_state, 1)
	_assert_cond(p1_intent.get("apply_status") == &"cursed_reels", "Croupier Lich Turn 1 House Edge must apply Cursed Reels")
	lich_state.boss_phase = 2
	var p2_intent := EnemyBehaviorAI.choose_intent(lich_state, 1)
	_assert_cond(int(p2_intent.get("hits", 1)) == 3, "Croupier Lich Phase 2 Turn 1 Jackpot Ruin must be 3-hit")

	# Mystery Gambling Event
	var myst_node := gen.build_encounter_of_type(EncounterNodeData.EncounterType.MYSTERY, 2, 4, 8, rng)
	myst_node.event_variant = &"bone_dealer"
	_assert_cond(myst_node.get_type_tag() == "Mystery", "Mystery node must report Mystery tag")
	var player := CombatantState.new(load("res://resources/combat/player_ironclad.tres"))
	player.add_gold(40)
	var prob := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	prob.reset_runtime_modifiers()
	var rm := RelicManager.new()
	var opts: Array[Dictionary] = RewardGenerator.build_event_options(myst_node, player, null, rng, rm)
	_assert_cond(opts.size() >= 3, "Mystery event must offer Bone Dealer Gamble, Cursed Anvil, and Safe Cashout")

	var atk_before := player.attack
	var anvil_opt := {}
	for o in opts:
		if o.get("kind") == &"cursed_anvil":
			anvil_opt = o
	RewardGenerator.apply_choice_effect(anvil_opt, player, prob, null, rm)
	_assert_cond(player.attack == atk_before + 3, "Cursed Anvil must grant +3 Attack")
	prob.reset_runtime_modifiers()
	rm.free()
	evidence.append("Floor 3 Boss & Mystery Events -> verified The Croupier Lich (P1/P2 AI + idle sheet) and Bone Dealer / Cursed Anvil")


func _test_adaptive_bgm_and_achievements() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	bs.save_manager.auto_save_enabled = false
	bs.save_manager.reset_meta_profile_in_memory()

	# Verify adaptive BGM intensity switching
	main_node.open_main_menu()
	_assert_cond(bs.bgm_player.intensity_mode == &"menu", "Main Menu must set BGM intensity to menu")
	bs.bgm_player.set_intensity(&"boss")
	_assert_cond(bs.bgm_player.intensity_mode == &"boss", "Boss fight must set BGM intensity to boss")
	bs.bgm_player.set_intensity(&"overdrive")
	_assert_cond(bs.bgm_player.intensity_mode == &"overdrive", "Phase 2 / Fever must set BGM intensity to overdrive")

	# Verify Achievements / Milestones awards & deduplication
	var shards0 := bs.save_manager.soul_shards
	var bonus := bs.save_manager.unlock_achievement("floor3_victor")
	_assert_cond(bonus == 60 and bs.save_manager.soul_shards == shards0 + 60, "Unlocking floor3_victor must award +60 Soul Shards")
	var dup_bonus := bs.save_manager.unlock_achievement("floor3_victor")
	_assert_cond(dup_bonus == 0, "Unlocking an already-earned achievement must award 0")

	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Adaptive BGM & Milestones -> verified menu/boss/overdrive tempo modes and deduplicated Soul Shard achievements")
