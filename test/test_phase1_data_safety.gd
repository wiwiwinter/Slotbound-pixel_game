extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# 1.2 Strict seed parser
	if RunProgressionController.parse_seed_code("") != 0:
		printerr("FAIL: empty string must parse to 0 (Random)")
		quit(1)
		return
	if RunProgressionController.parse_seed_code("random clipboard text") != 0:
		printerr("FAIL: arbitrary text must parse to 0 (Random)")
		quit(1)
		return
	if RunProgressionController.parse_seed_code("SB-123") != 0 or RunProgressionController.parse_seed_code("SB-GGGGGG") != 0:
		printerr("FAIL: malformed SB- code must parse to 0")
		quit(1)
		return
	if RunProgressionController.parse_seed_code("SB-1A2B3C") != 0x1A2B3C:
		printerr("FAIL: valid SB-1A2B3C did not parse to 0x1A2B3C")
		quit(1)
		return

	var scene := load("res://scenes/main/main.tscn") as PackedScene
	var inst := scene.instantiate() as MainGame
	root.add_child(inst)
	await process_frame
	await process_frame

	var bs := inst.battle_screen
	var sm := bs.save_manager
	var pc := bs.progression_controller
	sm.auto_save_enabled = false
	sm.set_save_directory("res://.godot/tmp_test_p1_safety")
	sm.reset_meta_profile_in_memory()

	# Save an active Floor 2 run
	pc.floor_number = 2
	pc.stage_index = 3
	sm.selected_mutator_id = "glass_cannon"
	pc.active_mutator_id = "glass_cannon"
	if not sm.save_active_run(pc, bs.combat_controller.player_state, bs.inventory_manager, bs.relic_manager, bs.shop_manager, bs.slot_machine_panel.probability_config):
		printerr("FAIL: could not save active run for safety test")
		quit(1)
		return

	# 1.1 Overwrite confirmation gate from all 3 entry points
	inst.open_main_menu()
	await process_frame

	# Entry 1: New Run -> Hero -> Run Rules -> Start Run
	inst.main_menu.play_new_run_requested.emit()
	await process_frame
	if not inst.character_select_modal.visible:
		printerr("FAIL: Play New Run did not open Step 1 (CharacterSelectModal)")
		quit(1)
		return
	inst.character_select_modal.begin_run_button.pressed.emit()
	await process_frame
	if not inst.run_setup_modal.visible:
		printerr("FAIL: Next from CharacterSelectModal did not open Step 2 (RunSetupModal)")
		quit(1)
		return
	inst.run_setup_modal.start_run_button.pressed.emit()
	if not inst.confirm_dialog.visible:
		printerr("FAIL: Start Run from RunSetupModal did not trigger ConfirmDialog when saved run exists")
		quit(1)
		return
	inst.confirm_dialog.close_dialog()
	inst.run_setup_modal.close_modal()
	if not sm.has_saved_run():
		printerr("FAIL: cancelling Play New Run deleted saved run")
		quit(1)
		return

	# Entry 2: Choose Hero -> Begin Run
	inst.character_select_modal.begin_run_requested.emit("warlock")
	if not inst.confirm_dialog.visible:
		printerr("FAIL: Hero Begin Run did not trigger ConfirmDialog when saved run exists")
		quit(1)
		return
	inst.confirm_dialog.close_dialog()

	# Entry 3: Daily Challenge card -> Start Daily
	inst.main_menu.daily_run_requested.emit()
	await process_frame
	if not inst.daily_challenge_modal.visible:
		printerr("FAIL: Daily button did not open DailyChallengeModal")
		quit(1)
		return
	inst.daily_challenge_modal.start_button.pressed.emit()
	if not inst.confirm_dialog.visible:
		printerr("FAIL: Start Daily did not trigger ConfirmDialog when saved run exists")
		quit(1)
		return
	inst.confirm_dialog.close_dialog()
	inst.daily_challenge_modal.close_modal()

	# 1.4 Mutator locked to run across save/load & immune to menu changes mid-run
	sm.selected_mutator_id = "none"
	var loaded := sm.load_active_run_data()
	var p_copy := CombatantState.new(bs.combat_controller.player_stats)
	if not sm.apply_active_run(loaded, pc, p_copy, bs.inventory_manager, bs.relic_manager, bs.shop_manager, bs.slot_machine_panel.probability_config):
		printerr("FAIL: apply_active_run failed")
		quit(1)
		return
	if pc.active_mutator_id != "glass_cannon":
		printerr("FAIL: active_mutator_id did not restore from active_run.json (got '%s')" % pc.active_mutator_id)
		quit(1)
		return

	# Verify shard bonus uses summary.mutator_id (glass_cannon +35%) even though menu is now "none"
	var shards_locked := sm.record_run_result({
		"floor_number": 2, "stage_index": 3, "stages_per_floor": 8,
		"encounters_cleared": 10, "gold": 50, "is_victory": false,
		"heat_level": 0, "mutator_id": "glass_cannon",
	})
	var shards_none := sm.record_run_result({
		"floor_number": 2, "stage_index": 3, "stages_per_floor": 8,
		"encounters_cleared": 10, "gold": 50, "is_victory": false,
		"heat_level": 0, "mutator_id": "none",
	})
	if shards_locked <= shards_none:
		printerr("FAIL: locked mutator_id did not increase shard payout (%d vs %d)" % [shards_locked, shards_none])
		quit(1)
		return

	# 1.3 Daily run hides Copy Seed and shows Daily YYYY-MM-DD
	pc.is_daily_run = true
	pc.daily_date_key = "2026-12-28"
	pc.run_seed = 20261228
	bs._on_run_defeated({"floor_number": 1, "stage_index": 2, "stages_per_floor": 8, "turns": 3, "encounters_cleared": 1, "shards_earned": 4})
	if bs.copy_seed_button != null and bs.copy_seed_button.visible:
		printerr("FAIL: Copy Seed button should be hidden on Daily runs")
		quit(1)
		return
	if not bs.outcome_body_label.text.contains("Daily 2026-12-28"):
		printerr("FAIL: Daily defeat summary did not show 'Daily 2026-12-28'")
		quit(1)
		return

	# 1.5 Restart after daily defeat clears daily flag and seed
	bs._on_restart_battle_pressed()
	if pc.is_daily_run or not pc.daily_date_key.is_empty() or pc.run_seed != 0:
		printerr("FAIL: restart after defeat did not clear daily flag/date/seed")
		quit(1)
		return

	# 1.6 Backup labels and validation
	if inst.settings_modal.export_backup_btn.text != "Back up progress" or inst.settings_modal.import_backup_btn.text != "Restore progress":
		printerr("FAIL: Settings backup buttons not renamed")
		quit(1)
		return
	var code := sm.export_meta_backup_code()
	if not sm.is_valid_meta_backup_code(code) or sm.is_valid_meta_backup_code("garbage"):
		printerr("FAIL: is_valid_meta_backup_code validation failed")
		quit(1)
		return

	# 1.7 Defeat -> Sanctuary -> Close must reopen Defeat summary (no dead-screen softlock)
	bs._on_run_defeated({"floor_number": 1, "stage_index": 2, "stages_per_floor": 8, "turns": 3, "encounters_cleared": 1, "shards_earned": 4})
	bs._rs_sanctuary_btn.pressed.emit()
	await process_frame
	if not bs.hub_modal.visible or bs.outcome_overlay.visible:
		printerr("FAIL: Sanctuary button from Defeat did not open HubModal")
		quit(1)
		return
	bs.hub_modal.close_hub()
	await process_frame
	if not bs.outcome_overlay.visible:
		printerr("FAIL: Closing Sanctuary opened from Defeat did not restore outcome_overlay")
		quit(1)
		return

	# 1.8 Resuming a non-Ironclad save restores the class title (not 'Ironclad')
	pc.active_class_id = "stormcaller"
	sm.save_active_run(pc, bs.combat_controller.player_state, bs.inventory_manager, bs.relic_manager, bs.shop_manager, bs.slot_machine_panel.probability_config)
	var loaded_sc := sm.load_active_run_data()
	var p_sc := CombatantState.new(bs.combat_controller.player_stats)
	sm.apply_active_run(loaded_sc, pc, p_sc, bs.inventory_manager, bs.relic_manager, bs.shop_manager, bs.slot_machine_panel.probability_config)
	if p_sc.display_name != "Stormcaller":
		printerr("FAIL: apply_active_run did not restore Stormcaller display_name (got '%s')" % p_sc.display_name)
		quit(1)
		return

	sm.clear_active_run()
	print("PASS: Phase 1 data-safety invariants verified (overwrite gate, strict seed, daily label, mutator lock, clean restart, backup wording).")
	quit(0)
