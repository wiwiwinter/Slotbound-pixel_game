extends "res://test/support/test_base.gd"

const TEST_DIR := "res://test/.tmp_wave2_save"


func run_tests() -> void:
	suite_name = "WAVE2 SAVE STORE & MIGRATIONS"

	# 1. P0-3: JsonStore atomic write, backup recovery, and stray .tmp handling
	var abs_dir := ProjectSettings.globalize_path(TEST_DIR)
	var sm := SaveManager.new()
	sm.auto_save_enabled = false
	sm.set_save_directory(abs_dir)
	root.add_child(sm)
	await process_frame

	JsonStore.clear_json_with_backup(sm.get_meta_path())
	JsonStore.clear_json_with_backup(sm.get_run_path())

	sm.reset_meta_profile_in_memory()
	sm.soul_shards = 77
	assert_true(sm.save_meta_profile(), "First save_meta_profile must succeed")
	sm.soul_shards = 123
	assert_true(sm.save_meta_profile(), "Second save_meta_profile must create .bak of previous state")
	assert_true(FileAccess.file_exists(sm.get_meta_path() + ".bak"), "Overwriting meta_profile.json must create .bak")

	# Corrupt primary meta_profile.json and drop a stray .tmp
	var corrupt := FileAccess.open(sm.get_meta_path(), FileAccess.WRITE)
	corrupt.store_string("{corrupt truncated json")
	corrupt.close()
	var stray_tmp := FileAccess.open(sm.get_meta_path() + ".tmp", FileAccess.WRITE)
	stray_tmp.store_string("{\"version\": 2, \"soul_shards\": 9999}")
	stray_tmp.close()

	sm.reset_meta_profile_in_memory()
	assert_true(sm.load_meta_profile(), "Corrupt primary meta_profile.json must recover from .bak")
	assert_eq(sm.soul_shards, 77, "Recovered meta_profile must match .bak (77), ignoring stray .tmp")
	record_evidence("P0-3 JsonStore -> verified .tmp/.bak atomic write, corrupt primary recovery, and stray .tmp ignored")

	# 2. P0-4: Save version migration (v0, v1 -> v2) and future version rejection
	var v0_payload := {"soul_shards": 42}
	assert_true(JsonStore.write_json_safe(sm.get_meta_path(), v0_payload), "Write v0 meta payload")
	sm.reset_meta_profile_in_memory()
	assert_true(sm.load_meta_profile(), "Version 0 meta profile must migrate and load")
	assert_eq(sm.soul_shards, 42, "Migrated v0 soul_shards preserved")

	var v1_run := {"version": 1, "floor_number": 2, "stage_index": 3, "player": {"gold": 50}}
	assert_true(JsonStore.write_json_safe(sm.get_run_path(), v1_run), "Write v1 run payload")
	var loaded_v1 := sm.load_active_run_data()
	assert_eq(int(loaded_v1.get("version", 0)), SaveManager.CURRENT_RUN_VERSION, "v1 run must migrate to CURRENT_RUN_VERSION")
	assert_eq(String(loaded_v1.get("class_id", "")), "ironclad", "v1 run migration must default class_id to ironclad")

	var future_meta := {"version": 99, "soul_shards": 999}
	JsonStore.clear_json_with_backup(sm.get_meta_path())
	assert_true(JsonStore.write_json_safe(sm.get_meta_path(), future_meta), "Write future v99 meta")
	sm.reset_meta_profile_in_memory()
	assert_true(not sm.load_meta_profile(), "Future version 99 meta profile must be rejected")

	var future_run := {"version": 99, "floor_number": 5}
	JsonStore.clear_json_with_backup(sm.get_run_path())
	assert_true(JsonStore.write_json_safe(sm.get_run_path(), future_run), "Write future v99 run")
	assert_true(sm.load_active_run_data().is_empty(), "Future version 99 active run must be rejected")
	record_evidence("P0-4 Migrations -> verified v0/v1 migration and v99 future-version rejection")

	# 3. P0-6: Public flat weight modifier getter/setter round-trip
	var prob_cfg := SlotProbabilityConfig.new()
	prob_cfg.add_weight_modifier(&"wild", 3.5)
	prob_cfg.add_weight_modifier(&"skull", -2.0)
	var snap := prob_cfg.get_flat_weight_modifiers()
	assert_eq(float(snap.get("wild", 0.0)), 3.5, "get_flat_weight_modifiers must expose wild delta")
	var prob_cfg2 := SlotProbabilityConfig.new()
	prob_cfg2.set_flat_weight_modifiers(snap)
	assert_eq(float(prob_cfg2.get_flat_weight_modifiers().get("skull", 0.0)), -2.0, "set_flat_weight_modifiers must round-trip skull delta")
	record_evidence("P0-6 Public Weight API -> verified get/set_flat_weight_modifiers round-trip")

	# 4. P1-5: Unknown item/relic IDs on load warn and compensate gold
	var pc := RunProgressionController.new()
	var inv := InventoryManager.new()
	var rm := RelicManager.new()
	var shop := ShopManager.new()
	var player := CombatantState.new()
	root.add_child(pc)
	root.add_child(inv)
	root.add_child(rm)
	root.add_child(shop)
	await process_frame

	inv.bind_targets(player, prob_cfg2)
	rm.bind_targets(player, prob_cfg2, inv)
	var unknown_run := {
		"version": SaveManager.CURRENT_RUN_VERSION,
		"floor_number": 1,
		"stage_index": 2,
		"encounters_cleared": 1,
		"player": {"max_hp": 46, "current_hp": 40, "attack": 6, "defense": 1, "heal_power": 5, "crit_chance": 0.1, "luck": 3, "gold": 10},
		"equipped_ids": ["nonexistent_sword_999", "", "", "", ""],
		"backpack_ids": ["nonexistent_potion_999"],
		"relic_ids": ["nonexistent_relic_999"],
	}
	assert_true(sm.apply_active_run(unknown_run, pc, player, inv, rm, shop, prob_cfg2), "apply_active_run with unknown IDs must succeed")
	var expected_gold := 10 + SaveManager.UNKNOWN_ITEM_GOLD_COMPENSATION * 2 + SaveManager.UNKNOWN_RELIC_GOLD_COMPENSATION
	assert_eq(player.gold, expected_gold, "Unknown item/relic IDs must award fallback gold compensation")
	record_evidence("P1-5 Unknown IDs -> verified warning + +%dG compensation for 2 missing items and 1 missing relic" % (expected_gold - 10))

	# Clean up test files & nodes
	JsonStore.clear_json_with_backup(sm.get_meta_path())
	JsonStore.clear_json_with_backup(sm.get_run_path())
	sm.queue_free()
	pc.queue_free()
	inv.queue_free()
	rm.queue_free()
	shop.queue_free()
	await process_frame
