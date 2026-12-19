extends "res://test/support/test_base.gd"

const TEST_DIR := "res://test/.tmp_wave4_daily"


func run_tests() -> void:
	suite_name = "WAVE4 DAILY RUN DETERMINISM"
	var seed_val := 20261217

	# 1. Verify derived sub-seeds are distinct
	var s_combat := RunProgressionController.derive_subseed(seed_val, "combat")
	var s_slot := RunProgressionController.derive_subseed(seed_val, "slot")
	var s_shop := RunProgressionController.derive_subseed(seed_val, "shop")
	var s_events := RunProgressionController.derive_subseed(seed_val, "events")
	var s_f1 := RunProgressionController.derive_subseed(seed_val, "floor:1")
	var s_f2 := RunProgressionController.derive_subseed(seed_val, "floor:2")
	var distinct := {}
	for v in [s_combat, s_slot, s_shop, s_events, s_f1, s_f2]:
		distinct[v] = true
	assert_eq(distinct.size(), 6, "All 6 derived Daily sub-seeds must be distinct")

	# 2. Two runs with the same seed build identical Floor 1 & Floor 2 maps despite divergent intermediate RNG draws
	var pc_a := RunProgressionController.new()
	var pc_b := RunProgressionController.new()
	var p_a := CombatantState.new()
	var p_b := CombatantState.new()
	var cfg_a := SlotProbabilityConfig.new()
	var cfg_b := SlotProbabilityConfig.new()
	root.add_child(pc_a)
	root.add_child(pc_b)
	await process_frame

	pc_a.set_rng_seed(seed_val)
	pc_b.set_rng_seed(seed_val)
	pc_a.start_new_run(p_a, cfg_a, false)
	pc_b.start_new_run(p_b, cfg_b, false)
	assert_eq(JSON.stringify(pc_a.current_map.to_dict()), JSON.stringify(pc_b.current_map.to_dict()), "Floor 1 Daily maps must be identical")

	# Consume divergent intermediate reward draws on Player A only
	for _i in range(17):
		pc_a.rng.randi()

	# Advance both to Floor 2 via boss defeat -> path selection
	var boss_a := pc_a.generator.build_encounter_of_type(EncounterNodeData.EncounterType.BOSS, 1, 8, 8, pc_a.rng)
	var boss_b := pc_b.generator.build_encounter_of_type(EncounterNodeData.EncounterType.BOSS, 1, 8, 8, pc_b.rng)
	pc_a.current_encounter = boss_a
	pc_b.current_encounter = boss_b
	pc_a._advance_to_path_selection("", p_a)
	pc_b._advance_to_path_selection("", p_b)
	assert_eq(pc_a.floor_number, 2, "Player A advanced to Floor 2")
	assert_eq(pc_b.floor_number, 2, "Player B advanced to Floor 2")
	assert_eq(JSON.stringify(pc_a.current_map.to_dict()), JSON.stringify(pc_b.current_map.to_dict()), "Floor 2 Daily maps must remain identical despite divergent Floor 1 reward draws")
	record_evidence("P0-5 Map Determinism -> verified identical Floor 1 & Floor 2 maps across divergent intermediate RNG draws")

	# 3. Daily Streak is NOT credited on start, IS credited on first Floor Boss kill, and seed persists across save/load
	var sm := SaveManager.new()
	sm.auto_save_enabled = false
	sm.set_save_directory(ProjectSettings.globalize_path(TEST_DIR))
	root.add_child(sm)
	await process_frame

	sm.reset_meta_profile_in_memory()
	pc_a.bind_save_manager(sm)
	pc_a.is_daily_run = true
	pc_a.daily_date_key = "2026-12-17"
	pc_a.daily_streak_credited = false
	pc_a.set_rng_seed(seed_val)
	pc_a.start_new_run(p_a, cfg_a, false)
	assert_eq(sm.daily_streak, 0, "Daily streak must NOT be credited just for starting a run")

	# Save & reload run seed
	assert_true(sm.save_active_run(pc_a, p_a, null, null, null, cfg_a), "Save Daily active run")
	var saved := sm.load_active_run_data()
	assert_eq(int(saved.get("run_seed", 0)), seed_val, "Saved Daily run must persist run_seed")
	assert_eq(String(saved.get("daily_date_key", "")), "2026-12-17", "Saved Daily run must persist daily_date_key")

	# Defeating Floor 1 Boss credits streak once
	pc_a.current_encounter = pc_a.generator.build_encounter_of_type(EncounterNodeData.EncounterType.BOSS, 1, 8, 8, pc_a.rng)
	pc_a.on_combat_finished(true, {"enemy_name": "Boss", "turns": 4}, p_a)
	assert_eq(sm.daily_streak, 1, "Defeating first Floor Boss on Daily run must credit daily_streak = 1")
	record_evidence("P0-5 Daily Streak & Seed Save -> verified 0 streak on start, +1 on boss kill, and run_seed persistence")

	JsonStore.clear_json_with_backup(sm.get_meta_path())
	JsonStore.clear_json_with_backup(sm.get_run_path())
	for n in [pc_a, pc_b, sm]:
		n.queue_free()
	await process_frame
