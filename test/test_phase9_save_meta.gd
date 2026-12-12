extends SceneTree

const TEST_SAVE_DIR := "res://test/.tmp_phase9_save"

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("PHASE 9 ASSERT FAILED: " + msg)


func _cleanup_test_dir() -> void:
	var abs_dir := ProjectSettings.globalize_path(TEST_SAVE_DIR)
	if DirAccess.dir_exists_absolute(abs_dir):
		var d := DirAccess.open(abs_dir)
		if d != null:
			d.list_dir_begin()
			var fname := d.get_next()
			while not fname.is_empty():
				if not d.current_is_dir():
					DirAccess.remove_absolute(abs_dir.path_join(fname))
				fname = d.get_next()
			d.list_dir_end()
		DirAccess.remove_absolute(abs_dir)


func _run_all_tests() -> void:
	_cleanup_test_dir()
	var abs_dir := ProjectSettings.globalize_path(TEST_SAVE_DIR)

	_test_meta_persistence_across_restart(abs_dir)
	await _test_run_save_load_separation_and_hub_ui(abs_dir)

	_cleanup_test_dir()

	print("=== PHASE 9 SAVE & META PROGRESSION TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL PHASE 9 TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== PHASE 9 FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)


func _test_meta_persistence_across_restart(abs_dir: String) -> void:
	var sm1 := SaveManager.new()
	sm1.set_save_directory(abs_dir)
	sm1.reset_meta_profile_in_memory()
	sm1.add_soul_shards(80)

	var u1 := sm1.purchase_upgrade("iron_constitution")
	var u2 := sm1.purchase_upgrade("sharpened_edge")
	var u3 := sm1.purchase_upgrade("starting_purse")
	var unl := sm1.unlock_equipment("stormblade")
	sm1.saved_speed_index = 2
	sm1.saved_reduced_shake = true
	var saved_ok := sm1.save_meta_profile()

	_assert_cond(bool(u1["ok"]) and bool(u2["ok"]) and bool(u3["ok"]), "Permanent meta upgrades must succeed with 80 Shards")
	_assert_cond(bool(unl["ok"]) and sm1.is_equipment_unlocked("stormblade"), "Unlocking Stormblade Rapier must persist in unlocked_equipment")
	_assert_cond(saved_ok and FileAccess.file_exists(sm1.get_meta_path()), "meta_profile.json must be written to disk")
	var remaining_shards := sm1.soul_shards
	sm1.free()

	# Simulate fresh application restart with a new SaveManager instance
	var sm2 := SaveManager.new()
	sm2.set_save_directory(abs_dir)
	var loaded_ok := sm2.load_meta_profile()
	_assert_cond(loaded_ok, "Fresh SaveManager must load meta_profile.json cleanly")
	_assert_cond(sm2.soul_shards == remaining_shards, "Soul Shards must persist across restart (%d == %d)" % [sm2.soul_shards, remaining_shards])
	_assert_cond(sm2.get_upgrade_level("iron_constitution") == 1 and sm2.get_upgrade_level("sharpened_edge") == 1 and sm2.get_upgrade_level("starting_purse") == 1, "Permanent upgrade levels must persist across restart")
	_assert_cond(sm2.is_equipment_unlocked("stormblade"), "Unlocked equipment must persist across restart")
	_assert_cond(sm2.saved_speed_index == 2 and sm2.saved_reduced_shake, "Accessibility/speed settings must persist across restart")

	# Verify permanent upgrades apply to a fresh hero
	var p := CombatantState.new(load("res://resources/combat/player_ironclad.tres") as CombatStatsData)
	var cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	cfg.reset_runtime_modifiers()
	sm2.apply_meta_bonuses_to_new_run(p, cfg)
	_assert_cond(p.max_hp == 55 and p.attack == 9 and p.gold == 15, "Permanent upgrades must grant +5 Max HP, +1 Atk, +15 Gold on new run")

	cfg.reset_runtime_modifiers()
	sm2.free()
	evidence.append("Meta Persistence -> verified Soul Shards (%d), 3 upgrades, Stormblade unlock, and settings persisted across simulated restart" % remaining_shards)


func _test_run_save_load_separation_and_hub_ui(abs_dir: String) -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var sm := bs.save_manager
	var pc := bs.progression_controller
	var player := bs.combat_controller.player_state
	var inv := bs.inventory_manager
	var rm := bs.relic_manager
	var shop := bs.shop_manager
	var cfg := bs.slot_machine_panel.probability_config

	sm.set_save_directory(abs_dir)
	sm.load_meta_profile()

	# Mutate active run state: Floor 2 Stage 4, 77 Gold, 1 relic, 1 shop discount, damaged HP
	pc.floor_number = 2
	pc.stage_index = 4
	pc.encounters_cleared = 11
	player.gold = 77
	player.current_hp = 38
	rm.add_relic(rm.catalog.get_relic(&"loaded_die"))
	shop.discount_level = 1

	# Open Sanctuary Hub via GuideOverlay -> OpenHubButton
	bs.open_guide()
	await process_frame
	bs.open_hub_button.pressed.emit()
	await process_frame
	_assert_cond(bs.hub_modal.visible, "OpenHubButton must open Sanctuary Hub modal")

	var vp := bs.get_viewport_rect().size
	var hub_rect := bs.hub_modal.card_panel.get_global_rect()
	_assert_cond(hub_rect.end.x <= vp.x + 1.0 and hub_rect.end.y <= vp.y + 1.0, "HubCard must fit within 360x640 portrait viewport")
	_assert_cond(bs.hub_modal.save_run_button.size.y >= 44.0 and bs.hub_modal.resume_run_button.size.y >= 44.0, "Hub action buttons must meet >=44px mobile touch height")

	# Save active run via Hub Save Run button
	bs.hub_modal.save_run_button.pressed.emit()
	await process_frame
	_assert_cond(sm.has_saved_run(), "Save Run button must write active_run.json to disk")

	# Wipe in-memory run state (simulating restart) and Resume via Hub button
	pc.floor_number = 1
	pc.stage_index = 1
	player.gold = 0
	rm.reset_for_new_run()
	shop.reset_for_new_run()

	bs.hub_modal.resume_run_button.pressed.emit()
	await process_frame
	_assert_cond(not bs.hub_modal.visible, "Resuming saved run must close HubModal")
	_assert_cond(pc.floor_number == 2 and pc.stage_index == 4 and pc.encounters_cleared == 11, "Resumed run must restore Floor 2 Stage 4 (11 clears)")
	_assert_cond(player.gold == 77 and player.current_hp == 38, "Resumed run must restore Gold (77G) and HP (38)")
	_assert_cond(rm.collected_relics.size() == 1 and shop.discount_level == 1, "Resumed run must restore collected relics and shop discount level")

	# Record run end: active_run.json clears while permanent meta upgrades & history persist!
	var shards_before := sm.soul_shards
	var earned := sm.record_run_result({
		"floor_number": 2,
		"stage_index": 4,
		"stages_per_floor": 8,
		"encounters_cleared": 11,
		"gold": 77,
	})
	_assert_cond(not sm.has_saved_run(), "Completing/ending a run must clear active_run.json")
	_assert_cond(earned > 0 and sm.soul_shards == shards_before + earned, "Ending a run must award permanent Soul Shards")
	_assert_cond(sm.run_history.size() == 1, "Run history must record completed run summary")
	_assert_cond(sm.get_upgrade_level("iron_constitution") == 1, "Clearing run save must preserve permanent meta upgrades")

	# Verify Unlocks and History tabs render cleanly in HubModal
	bs.open_hub()
	bs.hub_modal.unlocks_tab_button.pressed.emit()
	await process_frame
	bs.hub_modal.history_tab_button.pressed.emit()
	await process_frame
	_assert_cond(not bs.hub_modal.empty_history_label.visible, "History tab must display recorded run entry")
	bs.hub_modal.close_hub()

	cfg.reset_runtime_modifiers()
	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Run Save/Load & Hub UI -> verified active_run.json restore (Floor 2 Stage 4, 77G, 38 HP, 1 Relic), run-end clearing, +%d Shards history log, and 360x640 Hub bounds" % earned)
