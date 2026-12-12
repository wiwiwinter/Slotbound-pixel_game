extends Control
class_name MainGame

@onready var screen_host: Control = %ScreenHost
@onready var battle_screen: BattleScreen = %BattleScreen
@onready var main_menu: MainMenu = %MainMenu
@onready var settings_modal: SettingsModal = %SettingsModal

var _settings_opened_from_menu: bool = false


func _ready() -> void:
	assert(screen_host != null, "ScreenHost container must exist in main.tscn")
	assert(battle_screen != null, "BattleScreen must exist in main.tscn")
	_connect_menu_and_settings()

	# Show Main Menu on interactive mobile/desktop launches; headless CLI tests start in BattleScreen.
	var user_args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and user_args.is_empty():
		open_main_menu()


func _connect_menu_and_settings() -> void:
	main_menu.play_new_run_requested.connect(_on_play_new_run)
	main_menu.continue_run_requested.connect(_on_continue_run)
	main_menu.hub_requested.connect(_on_menu_hub_requested)
	main_menu.settings_requested.connect(func() -> void: open_settings(true))
	main_menu.how_to_play_requested.connect(_on_menu_how_to_play)
	main_menu.quit_requested.connect(_on_quit_requested)

	battle_screen.settings_menu_requested.connect(func() -> void: open_settings(false))

	settings_modal.music_toggle_requested.connect(_on_settings_toggle_music)
	settings_modal.sfx_toggle_requested.connect(_on_settings_toggle_sfx)
	settings_modal.speed_cycle_requested.connect(_on_settings_cycle_speed)
	settings_modal.shake_toggle_requested.connect(_on_settings_toggle_shake)
	settings_modal.clear_run_save_requested.connect(_on_settings_clear_save)
	settings_modal.return_to_menu_requested.connect(_on_settings_return_to_menu)
	settings_modal.closed.connect(_on_settings_closed)


func open_main_menu() -> void:
	settings_modal.visible = false
	main_menu.open_menu(battle_screen.save_manager)


func open_settings(from_menu: bool = false) -> void:
	_settings_opened_from_menu = from_menu
	settings_modal.open_modal(not from_menu, battle_screen.get_settings_state())


func _on_play_new_run() -> void:
	main_menu.close_menu()
	battle_screen.progression_controller.start_new_run(
		battle_screen.combat_controller.player_state,
		battle_screen.slot_machine_panel.probability_config,
		true
	)
	battle_screen.slot_machine_panel.spin_button.grab_focus()


func _on_continue_run() -> void:
	var data := battle_screen.save_manager.load_active_run_data()
	if battle_screen.save_manager.apply_active_run(
		data,
		battle_screen.progression_controller,
		battle_screen.combat_controller.player_state,
		battle_screen.inventory_manager,
		battle_screen.relic_manager,
		battle_screen.shop_manager,
		battle_screen.slot_machine_panel.probability_config
	):
		main_menu.close_menu()
		battle_screen._sync_hud_and_arena()
		battle_screen.slot_machine_panel.spin_button.grab_focus()
	else:
		_on_play_new_run()


func _on_menu_hub_requested() -> void:
	main_menu.close_menu()
	battle_screen.open_hub()
	if not battle_screen.hub_modal.hub_closed.is_connected(_reopen_menu_after_submodal):
		battle_screen.hub_modal.hub_closed.connect(_reopen_menu_after_submodal, CONNECT_ONE_SHOT)


func _on_menu_how_to_play() -> void:
	main_menu.close_menu()
	battle_screen.open_guide()


func _reopen_menu_after_submodal() -> void:
	open_main_menu()


func _on_settings_toggle_music() -> void:
	battle_screen._on_toggle_music()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_toggle_sfx() -> void:
	battle_screen.toggle_sfx_muted()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_cycle_speed() -> void:
	battle_screen._on_cycle_anim_speed()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_toggle_shake() -> void:
	battle_screen._on_toggle_screen_shake()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_clear_save() -> void:
	battle_screen.save_manager.clear_active_run()
	settings_modal.sync_labels(battle_screen.get_settings_state())
	settings_modal.show_status("Active run save cleared. Permanent upgrades preserved.")
	main_menu.refresh_from_save(battle_screen.save_manager)


func _on_settings_return_to_menu() -> void:
	battle_screen.auto_save_current_state()
	settings_modal.visible = false
	open_main_menu()


func _on_settings_closed() -> void:
	if _settings_opened_from_menu:
		main_menu.refresh_from_save(battle_screen.save_manager)
		main_menu.settings_button.grab_focus()
	else:
		battle_screen.slot_machine_panel.spin_button.grab_focus()


func _on_quit_requested() -> void:
	battle_screen.auto_save_current_state()
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and settings_modal.visible:
		settings_modal.close_modal()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# Android/mobile lifecycle: persist save data on pause/background/exit, and handle hardware Back.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if battle_screen != null and not main_menu.visible:
			battle_screen.auto_save_current_state()
		elif battle_screen != null and battle_screen.save_manager != null and battle_screen.save_manager.auto_save_enabled:
			battle_screen.save_manager.save_meta_profile()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_android_back()


func _handle_android_back() -> void:
	if settings_modal.visible:
		settings_modal.close_modal()
	elif battle_screen.hub_modal.visible:
		battle_screen.hub_modal.close_hub()
	elif battle_screen.shop_modal.visible:
		battle_screen.shop_modal.close_shop()
	elif battle_screen.inventory_modal.visible:
		battle_screen.inventory_modal.close_modal()
	elif battle_screen.guide_overlay.visible:
		battle_screen.close_guide()
	elif not main_menu.visible:
		open_settings(false)
