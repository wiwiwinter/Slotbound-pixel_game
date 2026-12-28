extends SceneTree

const TEST_SAVE_DIR := "res://test/.tmp_mobile_menu_save"

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("MOBILE APP ASSERT FAILED: " + msg)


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

	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var sm := bs.save_manager
	sm.set_save_directory(abs_dir)
	sm.reset_meta_profile_in_memory()

	# 1. Open Main Menu and verify bounds + >=44px touch targets
	main_node.open_main_menu()
	await process_frame
	_assert_cond(main_node.main_menu.visible, "MainMenu must open cleanly")
	_assert_cond(not main_node.main_menu.continue_button.visible, "Continue Run must hide when no active run save exists")
	var menu_rect := main_node.main_menu.menu_card.get_global_rect()
	_assert_cond(menu_rect.end.x <= 360.5 and menu_rect.end.y <= 640.5, "MainMenu card must fit inside 360x640 portrait bounds")
	_assert_cond(main_node.main_menu.play_button.size.y >= 44.0 and main_node.main_menu.settings_button.size.y >= 44.0, "MainMenu buttons must meet >=44px mobile touch height")
	evidence.append("Main Menu -> verified 360x640 portrait bounds, >=44px touch buttons, and conditional Continue Run state")

	# 2. Play New Run from Main Menu (2-step Hero -> Run Rules flow) -> verify battle starts and lifecycle pause auto-saves
	main_node.main_menu.play_button.pressed.emit()
	await process_frame
	main_node.character_select_modal.begin_run_button.pressed.emit()
	await process_frame
	main_node.run_setup_modal.start_run_button.pressed.emit()
	await process_frame
	_assert_cond(not main_node.main_menu.visible and not main_node.run_setup_modal.visible, "Play New Run 2-step flow must close setup and enter BattleScreen")

	bs.progression_controller.floor_number = 2
	bs.progression_controller.stage_index = 3
	bs.combat_controller.player_state.gold = 64
	main_node.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await process_frame
	_assert_cond(sm.has_saved_run(), "NOTIFICATION_APPLICATION_PAUSED must auto-save active_run.json")
	evidence.append("Mobile Lifecycle -> verified NOTIFICATION_APPLICATION_PAUSED auto-saves Floor 2 Stage 3 run")

	# 3. Android hardware Back opens Settings/Pause during battle, and toggles Music/SFX/Speed/Shake
	main_node.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	_assert_cond(main_node.settings_modal.visible and main_node.settings_modal.return_to_menu_btn.visible, "Android Back in battle must open Settings & Pause modal")

	var set_rect := main_node.settings_modal.card_panel.get_global_rect()
	_assert_cond(set_rect.end.x <= 360.5 and set_rect.end.y <= 640.5, "SettingsModal card must fit inside 360x640 portrait bounds")

	main_node.settings_modal.music_btn.pressed.emit()
	main_node.settings_modal.sfx_btn.pressed.emit()
	main_node.settings_modal.speed_btn.pressed.emit()
	main_node.settings_modal.shake_btn.pressed.emit()
	_assert_cond(bs.bgm_player.muted and bs.slot_machine_panel.sfx_hooks.muted, "Settings must toggle Music and SFX mute states")
	_assert_cond(is_equal_approx(bs.battle_arena.animation_speed_scale, 1.5) and bs.battle_arena.reduced_screen_shake, "Settings must toggle Animation Speed (1.5x) and Reduced Screen Shake")

	# Save & Return to Main Menu -> Continue Run must now be visible with Floor 2, Stage 3/8!
	main_node.settings_modal.return_to_menu_btn.pressed.emit()
	await process_frame
	_assert_cond(main_node.main_menu.visible and main_node.main_menu.continue_button.visible, "Save & Return to Menu must reopen MainMenu with Continue Run visible")
	_assert_cond(main_node.main_menu.continue_button.text.contains("Floor 2, Stage 3/8"), "Continue Run button must display saved Floor 2, Stage 3/8")

	# Two-tap Clear Active Run Save confirmation from Settings
	main_node.open_settings(true)
	await process_frame
	main_node.settings_modal.clear_save_btn.pressed.emit()
	_assert_cond(sm.has_saved_run(), "First tap on Clear Active Run Save must ask for confirmation before deleting")
	main_node.settings_modal.clear_save_btn.pressed.emit()
	_assert_cond(not sm.has_saved_run(), "Second confirmation tap must clear active_run.json")
	main_node.settings_modal.close_modal()
	evidence.append("Settings & Android Back -> verified Back-button Pause, Music/SFX/Speed/Shake toggles, Save & Return to Menu, and 2-tap Clear Save guard")

	bs.slot_machine_panel.probability_config.reset_runtime_modifiers()
	main_node.free()
	await process_frame
	await process_frame
	_cleanup_test_dir()

	print("=== MOBILE APP MENU & SETTINGS TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL MOBILE APP MENU & SETTINGS TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== MOBILE APP FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)
