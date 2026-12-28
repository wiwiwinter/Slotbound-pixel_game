extends SceneTree

# Regression tests for all ponytail-audit findings (#1-#8, #12).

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
	await _test_save_resume_prism_awakened_map_and_battle_state()
	await _test_hub_resume_from_main_menu()
	await _test_colorblind_and_text_scale_live()
	await _test_honest_next_intent_preview()
	await _test_wired_v220_features_ui()

	if _failures > 0:
		push_error("test_v251_audit_fixes: %d failures" % _failures)
		quit(1)
	else:
		print("ALL test_v251_audit_fixes CHECKS PASSED")
		quit(0)


func _test_save_resume_prism_awakened_map_and_battle_state() -> void:
	var tmp_dir := ProjectSettings.globalize_path("res://test/.tmp_v251_audit")
	DirAccess.make_dir_recursive_absolute(tmp_dir)

	var main_node := (load("res://scenes/main/main.tscn") as PackedScene).instantiate() as MainGame
	root.add_child(main_node)
	await process_frame

	var bs := main_node.battle_screen
	bs.save_manager.save_dir = tmp_dir
	bs.save_manager.auto_save_enabled = false

	# Set up Tri-Line Prism, an Awakened Relic, a Mystery node with specific variant, and mid-battle state
	bs.shop_manager.tri_line_unlocked = true
	var fang := bs.relic_manager.catalog.get_relic(&"blood_fang")
	bs.relic_manager.add_relic(fang)
	bs.relic_manager.awaken_relic(&"blood_fang")

	# Pick a combat node and a mystery node on the map to verify exact unit_id & event_variant preservation
	var test_map := bs.progression_controller.current_map
	var saved_enemy_node_id := ""
	var saved_enemy_uid := ""
	var saved_mystery_node_id := ""
	var saved_mystery_var := ""
	for nid in test_map.nodes.keys():
		var mn: DungeonMapNode = test_map.nodes[nid]
		if saved_enemy_node_id.is_empty() and mn.encounter_type == EncounterNodeData.EncounterType.NORMAL and mn.encounter_data != null and mn.encounter_data.enemy_stats != null:
			saved_enemy_node_id = nid
			saved_enemy_uid = String(mn.encounter_data.enemy_stats.unit_id)
		if saved_mystery_node_id.is_empty() and mn.encounter_type == EncounterNodeData.EncounterType.MYSTERY and mn.encounter_data != null:
			saved_mystery_node_id = nid
			saved_mystery_var = String(mn.encounter_data.event_variant)

	bs.combat_controller.turn_number = 4
	bs.combat_controller.enemy_state.current_hp = 17
	bs.slot_machine_panel.hold_charges = 1
	bs.slot_machine_panel.reroll_charges = 0
	bs.slot_machine_panel.rng.seed = 424242
	bs.slot_machine_panel.rng.randi()
	var saved_slot_rng_state := bs.slot_machine_panel.rng.state

	var ok_save := bs.save_manager.save_active_run(
		bs.progression_controller,
		bs.combat_controller.player_state,
		bs.inventory_manager,
		bs.relic_manager,
		bs.shop_manager,
		bs.slot_machine_panel.probability_config,
		bs.combat_controller,
		bs.slot_machine_panel
	)
	_check(ok_save, "Audit #1/#2/#4: save_active_run succeeds")

	# Wipe runtime state and reload
	bs.shop_manager.tri_line_unlocked = false
	bs.slot_machine_panel.multi_line_enabled = false
	bs.relic_manager.reset_for_new_run()
	var loaded := bs.save_manager.load_active_run_data()
	var ok_load := bs.save_manager.apply_active_run(
		loaded,
		bs.progression_controller,
		bs.combat_controller.player_state,
		bs.inventory_manager,
		bs.relic_manager,
		bs.shop_manager,
		bs.slot_machine_panel.probability_config,
		bs.combat_controller,
		bs.slot_machine_panel
	)
	_check(ok_load, "Audit #1/#2/#4: apply_active_run succeeds")
	_check(bs.shop_manager.tri_line_unlocked and bs.slot_machine_panel.multi_line_enabled, "Audit #1: Tri-Line Prism survives save & resume")
	_check(bs.relic_manager.is_relic_awakened(&"blood_fang"), "Audit #1: Awakened Relic (+) survives save & resume")
	if not saved_enemy_node_id.is_empty():
		var rn: DungeonMapNode = bs.progression_controller.current_map.get_node(saved_enemy_node_id)
		_check(rn != null and rn.encounter_data != null and rn.encounter_data.enemy_stats != null and String(rn.encounter_data.enemy_stats.unit_id) == saved_enemy_uid, "Audit #2: Map enemy unit_id preserved (%s)" % saved_enemy_uid)
	if not saved_mystery_node_id.is_empty():
		var mn2: DungeonMapNode = bs.progression_controller.current_map.get_node(saved_mystery_node_id)
		_check(mn2 != null and mn2.encounter_data != null and String(mn2.encounter_data.event_variant) == saved_mystery_var, "Audit #2: Map Mystery event_variant preserved (%s)" % saved_mystery_var)
	_check(bs.combat_controller.enemy_state.current_hp == 17 and bs.combat_controller.turn_number == 4, "Audit #4: Mid-battle enemy HP (17) & turn (4) preserved")
	_check(bs.slot_machine_panel.hold_charges == 1 and bs.slot_machine_panel.reroll_charges == 0, "Audit #4: Mid-battle Hold/Reroll charges preserved")
	_check(bs.slot_machine_panel.rng.state == saved_slot_rng_state, "Audit #4: Mid-battle slot RNG state preserved")

	main_node.queue_free()
	await process_frame
	var d := DirAccess.open(tmp_dir)
	if d != null:
		d.list_dir_begin()
		var fn := d.get_next()
		while not fn.is_empty():
			if not d.current_is_dir():
				d.remove(fn)
			fn = d.get_next()
		d.list_dir_end()
	DirAccess.remove_absolute(tmp_dir)


func _test_hub_resume_from_main_menu() -> void:
	var main_node := (load("res://scenes/main/main.tscn") as PackedScene).instantiate() as MainGame
	root.add_child(main_node)
	await process_frame
	var bs := main_node.battle_screen
	bs.save_manager.auto_save_enabled = false

	# Open Sanctuary Hub from Main Menu, then trigger Resume Run
	main_node.open_main_menu()
	main_node._on_menu_hub_requested()
	_check(bs.hub_modal.visible, "Audit #3: Hub opened from Main Menu")
	main_node._on_hub_resume_run()
	_check(not main_node.main_menu.visible and not bs.hub_modal.visible, "Audit #3: Resuming from Menu->Hub stays in battle instead of reopening Main Menu")
	main_node.queue_free()
	await process_frame


func _test_colorblind_and_text_scale_live() -> void:
	var main_node := (load("res://scenes/main/main.tscn") as PackedScene).instantiate() as MainGame
	root.add_child(main_node)
	await process_frame
	var bs := main_node.battle_screen
	bs.save_manager.auto_save_enabled = false

	# #5: Colorblind mode actually updates TopHud & Item rarity colors
	UIPalette.colorblind_mode = UIPalette.ColorblindMode.OFF
	bs.top_hud.refresh_palette()
	var def_hp_col := bs.top_hud.hp_caption.get_theme_color("font_color")
	bs.cycle_colorblind_mode()
	var cb_hp_col := bs.top_hud.hp_caption.get_theme_color("font_color")
	_check(def_hp_col != cb_hp_col, "Audit #5: TopHud HP caption color updates live on Colorblind mode change")
	var rare_item := bs.inventory_manager.catalog.get_item(&"loaded_gauntlets")
	_check(rare_item.get_rarity_color() == UIPalette.semantic_color(&"rare"), "Audit #5: Item rarity color uses UIPalette.semantic_color")
	UIPalette.colorblind_mode = UIPalette.ColorblindMode.OFF

	# #6: Text: Large actually increases font_size on overridden labels
	var base_sz := bs.top_hud.gold_label.get_theme_font_size("font_size")
	bs.toggle_text_size()
	var large_sz := bs.top_hud.gold_label.get_theme_font_size("font_size")
	_check(large_sz == base_sz + 2, "Audit #6: Text: Large bumps TopHud label font_size (%d -> %d)" % [base_sz, large_sz])
	bs.toggle_text_size()
	_check(bs.top_hud.gold_label.get_theme_font_size("font_size") == base_sz, "Audit #6: Text: Normal restores exact base font_size")

	main_node.queue_free()
	await process_frame


func _test_honest_next_intent_preview() -> void:
	var ctrl := BattleCombatController.new()
	ctrl.player_stats = load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	root.add_child(ctrl)
	var elite := load("res://resources/combat/enemy_iron_executioner.tres") as CombatStatsData
	ctrl.start_encounter_battle(elite)
	# Drop elite below 30% HP on turn 1 -> turn 2 (even) triggers Desperate Enrage!
	ctrl.enemy_state.current_hp = maxi(1, roundi(float(ctrl.enemy_state.max_hp) * 0.25))
	ctrl.next_intent_preview = ctrl._build_enemy_intent(2)
	_check(ctrl.next_intent_preview.get("id", &"") == &"desperate_enrage", "Audit #7: next_intent_preview includes reactive Desperate Enrage")
	ctrl.queue_free()
	await process_frame


func _test_wired_v220_features_ui() -> void:
	var main_node := (load("res://scenes/main/main.tscn") as PackedScene).instantiate() as MainGame
	root.add_child(main_node)
	await process_frame

	# #8a: Bone Dealer includes High-Low Cards option and BattleScreen has live CasinoMinigameModal
	var bs := main_node.battle_screen
	_check(bs.casino_modal != null, "Audit #8a: BattleScreen instantiates CasinoMinigameModal")
	var enc := EncounterNodeData.new()
	enc.encounter_type = EncounterNodeData.EncounterType.MYSTERY
	enc.event_variant = &"bone_dealer"
	var opts := RewardGenerator.build_event_options(enc, bs.combat_controller.player_state, bs.inventory_manager.catalog, RandomNumberGenerator.new(), bs.relic_manager)
	var has_hl := false
	for o in opts:
		if StringName(o.get("kind", &"")) == &"high_low_cards":
			has_hl = true
	_check(has_hl, "Audit #8a: Bone Dealer offers High-Low Cards option")

	# #8b: SettingsModal has Copy Save & Load Save backup buttons
	_check(main_node.settings_modal.export_backup_btn != null and main_node.settings_modal.import_backup_btn != null, "Audit #8b: SettingsModal exposes Copy Save / Load Save backup buttons")

	# #8c: RunSetupModal has Seed paste button parsing SB-XXXXXX codes
	_check(main_node.run_setup_modal != null and main_node.run_setup_modal.seed_paste_btn != null, "Audit #8c: RunSetupModal exposes custom Seed paste button")
	_check(main_node.run_setup_modal.set_custom_seed_code("SB-1A2B3C") and main_node.run_setup_modal.custom_seed_value == 0x1A2B3C, "Audit #8c: RunSetupModal parses and stores SB-1A2B3C seed")

	main_node.queue_free()
	await process_frame
