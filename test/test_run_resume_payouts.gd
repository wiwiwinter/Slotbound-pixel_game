extends "res://test/support/test_base.gd"

const TEST_DIR := "res://test/.tmp_wave3_save"


func run_tests() -> void:
	suite_name = "WAVE3 RUN STATE, PAYOUTS & RESUME"
	var abs_dir := ProjectSettings.globalize_path(TEST_DIR)

	var sm := SaveManager.new()
	sm.auto_save_enabled = false
	sm.set_save_directory(abs_dir)
	var pc := RunProgressionController.new()
	var inv := InventoryManager.new()
	var rm := RelicManager.new()
	var shop := ShopManager.new()
	var player := CombatantState.new()
	var prob_cfg := SlotProbabilityConfig.new()
	root.add_child(sm)
	root.add_child(pc)
	root.add_child(inv)
	root.add_child(rm)
	root.add_child(shop)
	await process_frame

	pc.bind_inventory(inv)
	pc.bind_relic_manager(rm)
	pc.bind_shop_manager(shop)
	pc.bind_save_manager(sm)
	inv.bind_targets(player, prob_cfg)
	rm.bind_targets(player, prob_cfg, inv)

	# 1. P0-1: Save Warlock @ Heat 3 + Daily flag and restore onto fresh objects
	sm.reset_meta_profile_in_memory()
	sm.selected_class_id = "warlock"
	sm.selected_heat_level = 3
	pc.is_daily_run = true
	pc.set_rng_seed(20261217)
	pc.start_new_run(player, prob_cfg, true)
	assert_true(sm.save_active_run(pc, player, inv, rm, shop, prob_cfg), "save_active_run must succeed")

	var loaded := sm.load_active_run_data()
	var pc2 := RunProgressionController.new()
	var inv2 := InventoryManager.new()
	var rm2 := RelicManager.new()
	var shop2 := ShopManager.new()
	var player2 := CombatantState.new()
	var prob_cfg2 := SlotProbabilityConfig.new()
	root.add_child(pc2)
	root.add_child(inv2)
	root.add_child(rm2)
	root.add_child(shop2)
	await process_frame
	pc2.bind_inventory(inv2)
	pc2.bind_relic_manager(rm2)
	pc2.bind_shop_manager(shop2)
	pc2.bind_save_manager(sm)
	inv2.bind_targets(player2, prob_cfg2)
	rm2.bind_targets(player2, prob_cfg2, inv2)

	# Mutate menu settings to simulate cold restart with different defaults
	sm.selected_class_id = "ironclad"
	sm.selected_heat_level = 0
	assert_true(sm.apply_active_run(loaded, pc2, player2, inv2, rm2, shop2, prob_cfg2), "apply_active_run must succeed")
	assert_eq(pc2.active_class_id, "warlock", "Restored pc.active_class_id must remain warlock")
	assert_eq(player2.hero_class_id, "warlock", "Restored player.hero_class_id must remain warlock")
	assert_eq(pc2.heat_level, 3, "Restored pc.heat_level must remain 3")
	assert_true(pc2.is_daily_run, "Restored pc.is_daily_run must remain true")
	record_evidence("P0-1 Run State -> verified Warlock, Heat 3, and Daily flag survive cold resume")

	# 2. P0-2: Shards & mastery paid strictly from run summary heat_level/class_id
	sm.reset_meta_profile_in_memory()
	sm.selected_heat_level = 5
	sm.selected_class_id = "ironclad"
	var shards_heat0 := sm.record_run_result({
		"floor_number": 3,
		"stage_index": 8,
		"stages_per_floor": 8,
		"encounters_cleared": 10,
		"gold": 80,
		"is_victory": true,
		"endless_mode": false,
		"heat_level": 0,
		"class_id": "paladin",
	})
	# Expected Heat 0: (10*3 + 2*10 + 30) * 1.0 = 80 shards (Heat 5 would have paid 180!)
	assert_eq(shards_heat0, 80, "Heat 0 summary must pay Heat 0 shards even when menu is Heat 5")
	assert_eq(int(sm.personal_records.get("best_heat_cleared", 0)), 0, "best_heat_cleared must use run heat (0), not menu heat (5)")
	var pal_mastery := sm.get_class_mastery("paladin")
	var iron_mastery := sm.get_class_mastery("ironclad")
	assert_eq(int(pal_mastery.get("victories", 0)), 1, "Victory mastery must go to summary class (paladin)")
	assert_eq(int(iron_mastery.get("victories", 0)), 0, "Menu class (ironclad) must not receive mastery")
	record_evidence("P0-2 Payout Fairness -> verified Heat 0 Paladin run pays 80 shards (not 180) and credits Paladin")

	# 3. P0-7: Exact encounter type (Elite @ Heat 2) and REWARD_SELECTION step survive resume
	sm.reset_meta_profile_in_memory()
	sm.selected_class_id = "ironclad"
	sm.selected_heat_level = 2
	pc.is_daily_run = false
	pc.set_rng_seed(9991)
	pc.start_new_run(player, prob_cfg, false)
	var elite_node := pc.generator.build_encounter_of_type(EncounterNodeData.EncounterType.ELITE, 1, 3, 8, pc.rng)
	var unscaled_hp := elite_node.enemy_stats.max_hp
	pc.current_encounter = elite_node
	pc.stage_index = 3
	pc.step = RunProgressionController.RunStep.IN_COMBAT
	pc.current_map = null  # Test fallback by current_encounter_type directly
	assert_true(sm.save_active_run(pc, player, inv, rm, shop, prob_cfg), "Save Elite encounter")
	var elite_data := sm.load_active_run_data()
	assert_true(sm.apply_active_run(elite_data, pc2, player2, inv2, rm2, shop2, prob_cfg2), "Resume Elite encounter")
	assert_eq(pc2.current_encounter.encounter_type, EncounterNodeData.EncounterType.ELITE, "Resumed encounter must remain ELITE (not downgraded to NORMAL)")
	assert_true(pc2.current_encounter.enemy_stats.max_hp > unscaled_hp, "Resumed Elite at Heat 2 must have Heat-scaled HP")

	# Now save on REWARD_SELECTION and verify resume restores REWARD_SELECTION
	pc.step = RunProgressionController.RunStep.REWARD_SELECTION
	assert_true(sm.save_active_run(pc, player, inv, rm, shop, prob_cfg), "Save REWARD_SELECTION step")
	var reward_data := sm.load_active_run_data()
	assert_true(sm.apply_active_run(reward_data, pc2, player2, inv2, rm2, shop2, prob_cfg2), "Resume REWARD_SELECTION step")
	assert_eq(pc2.step, RunProgressionController.RunStep.REWARD_SELECTION, "Resume must restore REWARD_SELECTION step instead of starting a fight")
	record_evidence("P0-7 Resume Integrity -> verified ELITE @ Heat 2 and REWARD_SELECTION restore cleanly")

	JsonStore.clear_json_with_backup(sm.get_meta_path())
	JsonStore.clear_json_with_backup(sm.get_run_path())
	for n in [sm, pc, inv, rm, shop, pc2, inv2, rm2, shop2]:
		n.queue_free()
	await process_frame
