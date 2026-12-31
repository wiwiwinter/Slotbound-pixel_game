extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("[FAIL] ", msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== DEVIL'S GAMBLE v2.6.0 UI Overhaul Test Suite ===")
	_test_font_floor_token()
	_test_main_menu_continue_card()
	_test_run_summary_copy_seed()
	_test_settings_replay_tutorial()

	print("=== UI Overhaul Tests: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_font_floor_token() -> void:
	_check(UIDesignSystem.FONT_FLOOR >= 10, "UIDesignSystem.FONT_FLOOR is at least 10px")
	_check(UIDesignSystem.FONT_BODY >= 12, "UIDesignSystem.FONT_BODY is at least 12px")


func _test_main_menu_continue_card() -> void:
	var main_packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := main_packed.instantiate() as MainGame
	root.add_child(main_node)

	var bs := main_node.battle_screen
	var tmp_dir := OS.get_environment("TEMP").replace("\\", "/") + "/DEVIL'S GAMBLE_v260_ui_test"
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	bs.save_manager.save_dir = tmp_dir
	bs.progression_controller.floor_number = 2
	bs.progression_controller.stage_index = 4
	bs.progression_controller.active_class_id = "stormcaller"
	bs.progression_controller.run_seed = 0x1A2B3C
	bs.save_manager.save_active_run(
		bs.progression_controller,
		bs.combat_controller.player_state,
		bs.inventory_manager,
		bs.relic_manager,
		bs.shop_manager,
		bs.slot_machine_panel.probability_config,
		bs.combat_controller,
		bs.slot_machine_panel
	)

	main_node.main_menu.refresh_from_save(bs.save_manager)
	var txt := main_node.main_menu.continue_button.text
	_check(txt.contains("Floor 2, Stage 4/8"), "Continue button shows Floor & Stage (got: %s)" % txt)
	_check(txt.contains("Stormcaller"), "Continue button shows Hero class (got: %s)" % txt)
	_check(txt.contains("SB-1A2B3C"), "Continue button shows formatted Seed (got: %s)" % txt)

	bs.save_manager.clear_active_run()
	main_node.queue_free()


func _test_run_summary_copy_seed() -> void:
	var packed := load("res://scenes/battle/battle_screen.tscn") as PackedScene
	var bs := packed.instantiate() as BattleScreen
	root.add_child(bs)

	bs.progression_controller.run_seed = 0xABCDEF
	bs._on_run_victory({"floor_number": 3, "encounters_cleared": 24, "gold": 180, "shards_earned": 50})
	_check(bs.outcome_body_label.text.contains("Relics:"), "Victory summary shows Relics count")
	_check(bs.outcome_body_label.text.contains("SB-ABCDEF"), "Victory summary shows Seed code")
	_check(bs.copy_seed_button != null and bs.copy_seed_button.visible, "Victory summary shows Copy Seed button")
	_check(bs.copy_seed_button.text.contains("SB-ABCDEF"), "Copy Seed button displays seed code")

	bs._on_run_defeated({"floor_number": 2, "stage_index": 5, "stages_per_floor": 8, "turns": 6, "encounters_cleared": 12, "shards_earned": 18})
	_check(bs.outcome_body_label.text.contains("SB-ABCDEF"), "Defeat summary shows Seed code")
	_check(bs.copy_seed_button.visible, "Defeat summary shows Copy Seed button")

	# Audit #6: Unseeded run hides Copy Seed instead of copying fake SB-000000
	bs.progression_controller.run_seed = 0
	bs._on_run_defeated({"floor_number": 1, "stage_index": 2, "stages_per_floor": 8, "turns": 3, "encounters_cleared": 1, "shards_earned": 4})
	_check(not bs.copy_seed_button.visible, "Audit #6: Unseeded run hides Copy Seed button")
	_check(bs.outcome_body_label.text.contains("Seed: Random"), "Audit #6: Unseeded run shows Seed: Random")

	# Audit #1/#2: Floor 6+ DungeonMapView header uses real run_seed & base biome rule_id stays intact
	bs.progression_controller.run_seed = 0x12345
	var expected_mod := BiomeCatalog.get_endless_modifier(6, 0x12345)
	var m6 := DungeonMapManager.generate_floor_map(6, 8, RandomNumberGenerator.new(), DungeonGenerator.new(), false)
	bs.progression_controller.current_map = m6
	bs.open_full_map(false)
	_check(bs.dungeon_map_view.floor_title_label.text.contains(String(expected_mod["title"])), "Audit #1: Floor 6 map header matches run_seed endless modifier")
	_check(BiomeCatalog.get_biome(6)["rule_id"] == &"badlands_gold", "Audit #2: Floor 6 base biome rule_id remains badlands_gold")

	bs.queue_free()


func _test_settings_replay_tutorial() -> void:
	var main_packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := main_packed.instantiate() as MainGame
	root.add_child(main_node)

	_check(main_node.settings_modal.replay_tutorial_btn != null, "SettingsModal exposes Replay Tutorial button")
	var card_w := main_node.settings_modal.card_panel.get_combined_minimum_size().x
	_check(card_w <= 350.0, "SettingsModal fits inside 360px portrait width (got %.1f)" % card_w)

	main_node.battle_screen.save_manager.tutorial_completed = true
	main_node.main_menu.visible = true
	main_node._on_settings_replay_tutorial()
	_check(not main_node.battle_screen.save_manager.tutorial_completed, "Replay Tutorial resets tutorial_completed flag")

	main_node.queue_free()
