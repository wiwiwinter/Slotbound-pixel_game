extends Control
class_name MainGame

@onready var screen_host: Control = %ScreenHost
@onready var battle_screen: BattleScreen = %BattleScreen
@onready var main_menu: MainMenu = %MainMenu
@onready var settings_modal: SettingsModal = %SettingsModal
@onready var character_select_modal: CharacterSelectModal = %CharacterSelectModal

var _settings_opened_from_menu: bool = false
var _transition_curtain: ColorRect = null
var _transition_tween: Tween = null
var run_setup_modal: RunSetupModal = null
var daily_challenge_modal: DailyChallengeModal = null
var confirm_dialog: ConfirmDialog = null


func _ready() -> void:
	assert(screen_host != null, "ScreenHost container must exist in main.tscn")
	assert(battle_screen != null, "BattleScreen must exist in main.tscn")
	_build_transition_curtain()
	run_setup_modal = RunSetupModal.new()
	run_setup_modal.name = "RunSetupModal"
	add_child(run_setup_modal)
	daily_challenge_modal = DailyChallengeModal.new()
	daily_challenge_modal.name = "DailyChallengeModal"
	add_child(daily_challenge_modal)
	confirm_dialog = ConfirmDialog.new()
	confirm_dialog.name = "ConfirmDialog"
	add_child(confirm_dialog)
	_connect_menu_and_settings()

	# Show Main Menu on interactive mobile/desktop launches; headless CLI tests start in BattleScreen.
	var user_args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and user_args.is_empty():
		open_main_menu()


func _connect_menu_and_settings() -> void:
	main_menu.play_new_run_requested.connect(_on_play_new_run)
	main_menu.choose_hero_requested.connect(_on_choose_hero_requested)
	main_menu.daily_run_requested.connect(_on_daily_run_requested)
	main_menu.class_cycle_requested.connect(_on_class_cycle_requested)
	main_menu.heat_cycle_requested.connect(_on_heat_cycle_requested)
	main_menu.mutator_cycle_requested.connect(_on_mutator_cycle_requested)
	main_menu.continue_run_requested.connect(_on_continue_run)
	main_menu.hub_requested.connect(_on_menu_hub_requested)
	main_menu.settings_requested.connect(func() -> void: open_settings(true))
	main_menu.how_to_play_requested.connect(_on_menu_how_to_play)
	main_menu.quit_requested.connect(_on_quit_requested)

	battle_screen.settings_menu_requested.connect(func() -> void: open_settings(false))
	battle_screen.hub_resume_run_requested.connect(_on_hub_resume_run)

	settings_modal.music_toggle_requested.connect(_on_settings_toggle_music)
	settings_modal.sfx_toggle_requested.connect(_on_settings_toggle_sfx)
	settings_modal.master_vol_cycle_requested.connect(_on_settings_cycle_master_vol)
	settings_modal.speed_cycle_requested.connect(_on_settings_cycle_speed)
	settings_modal.damage_numbers_toggle_requested.connect(_on_settings_toggle_dmg_nums)
	settings_modal.shake_toggle_requested.connect(_on_settings_toggle_shake)
	settings_modal.haptics_toggle_requested.connect(_on_settings_toggle_haptics)
	settings_modal.reduced_motion_toggle_requested.connect(_on_settings_toggle_reduced_motion)
	settings_modal.text_size_toggle_requested.connect(_on_settings_toggle_text_size)
	settings_modal.lever_side_toggle_requested.connect(_on_settings_toggle_lever_side)
	settings_modal.colorblind_cycle_requested.connect(_on_settings_cycle_colorblind)
	settings_modal.export_backup_requested.connect(_on_settings_export_backup)
	settings_modal.import_backup_requested.connect(_on_settings_import_backup)
	settings_modal.replay_tutorial_requested.connect(_on_settings_replay_tutorial)
	settings_modal.clear_run_save_requested.connect(_on_settings_clear_save)
	settings_modal.return_to_menu_requested.connect(_on_settings_return_to_menu)
	settings_modal.closed.connect(_on_settings_closed)

	character_select_modal.hero_selected.connect(_on_character_selected)
	character_select_modal.next_step_requested.connect(_on_character_next_step)
	character_select_modal.begin_run_requested.connect(_on_character_begin_run)
	character_select_modal.closed.connect(func() -> void: open_main_menu())

	run_setup_modal.back_requested.connect(func() -> void: open_character_select())
	run_setup_modal.start_run_requested.connect(_on_run_setup_start_requested)

	daily_challenge_modal.back_requested.connect(func() -> void: open_main_menu())
	daily_challenge_modal.start_daily_requested.connect(func() -> void: _start_guarded(_start_daily_run_now))


func _build_transition_curtain() -> void:
	_transition_curtain = ColorRect.new()
	_transition_curtain.name = "ScreenTransitionCurtain"
	_transition_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_transition_curtain.color = Color(0.05, 0.03, 0.08, 0.0)
	add_child(_transition_curtain)


func play_screen_transition() -> void:
	if _transition_curtain == null or UIMotion.reduced_motion or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	if _transition_tween != null and _transition_tween.is_valid():
		_transition_tween.kill()
	_transition_curtain.color = Color(0.05, 0.03, 0.08, 0.65)
	_transition_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_transition_tween.tween_property(_transition_curtain, "color:a", 0.0, 0.18)


func open_main_menu() -> void:
	play_screen_transition()
	settings_modal.visible = false
	character_select_modal.visible = false
	if run_setup_modal != null:
		run_setup_modal.visible = false
	if daily_challenge_modal != null:
		daily_challenge_modal.visible = false
	if battle_screen != null:
		battle_screen.hide_tutorial_overlay()
		if battle_screen.outcome_overlay != null:
			battle_screen.outcome_overlay.visible = false
		if battle_screen.combat_log_overlay != null:
			battle_screen.combat_log_overlay.visible = false
		battle_screen._reopen_outcome_after_hub = false
		if battle_screen.bgm_player != null:
			battle_screen.bgm_player.set_intensity(&"menu")
	main_menu.open_menu(battle_screen.save_manager)


func open_daily_challenge() -> void:
	main_menu.close_menu()
	daily_challenge_modal.open_modal(battle_screen.save_manager)
	if battle_screen.modal_stack != null:
		battle_screen.modal_stack.push(daily_challenge_modal, func() -> void:
			daily_challenge_modal.close_modal()
			open_main_menu()
		)


func open_character_select() -> void:
	main_menu.close_menu()
	if run_setup_modal != null:
		run_setup_modal.visible = false
	character_select_modal.open_modal(battle_screen.save_manager.selected_class_id, battle_screen.save_manager)
	if battle_screen.modal_stack != null:
		battle_screen.modal_stack.push(character_select_modal, func() -> void:
			character_select_modal.close_modal()
			open_main_menu()
		)


func open_run_setup(class_id: String) -> void:
	var sm := battle_screen.save_manager
	sm.selected_class_id = class_id
	if sm.auto_save_enabled:
		sm.save_meta_profile()
	character_select_modal.visible = false
	main_menu.close_menu()
	run_setup_modal.open_modal(class_id, sm.selected_heat_level, sm.selected_mutator_id)
	if battle_screen.modal_stack != null:
		battle_screen.modal_stack.push(run_setup_modal, func() -> void:
			run_setup_modal.close_modal()
			open_character_select()
		)


func _on_character_next_step(class_id: String) -> void:
	open_run_setup(class_id)


func _on_run_setup_start_requested(class_id: String, heat: int, mutator_id: String, cseed: int) -> void:
	_start_guarded(func() -> void:
		var sm := battle_screen.save_manager
		sm.selected_class_id = class_id
		sm.selected_heat_level = clampi(heat, 0, 5)
		sm.selected_mutator_id = mutator_id
		if sm.auto_save_enabled:
			sm.save_meta_profile()
		if run_setup_modal != null:
			run_setup_modal.close_modal()
		_start_new_run_with_seed(cseed)
	)


func _on_choose_hero_requested() -> void:
	HapticsHelper.tap()
	open_character_select()


func _on_character_selected(class_id: String) -> void:
	var sm := battle_screen.save_manager
	sm.selected_class_id = class_id
	if sm.auto_save_enabled:
		sm.save_meta_profile()
	open_main_menu()


func _saved_floor() -> int:
	if battle_screen == null or battle_screen.save_manager == null:
		return 1
	var data := battle_screen.save_manager.load_active_run_data()
	return maxi(1, int(data.get("floor_number", 1)))


func _start_guarded(start: Callable) -> void:
	if battle_screen == null or battle_screen.save_manager == null or not battle_screen.save_manager.has_saved_run():
		start.call()
		return
	if confirm_dialog == null:
		start.call()
		return
	confirm_dialog.ask(
		"Replace Saved Run?",
		"Replace your Floor %d saved run? Current run progress will be lost." % _saved_floor(),
		start,
		"Replace Run",
		true
	)
	if battle_screen.modal_stack != null:
		battle_screen.modal_stack.push(confirm_dialog, confirm_dialog.close_dialog)


func _on_character_begin_run(class_id: String) -> void:
	_start_guarded(func() -> void:
		var sm := battle_screen.save_manager
		sm.selected_class_id = class_id
		if sm.auto_save_enabled:
			sm.save_meta_profile()
		character_select_modal.visible = false
		_start_new_run_now()
	)


func open_settings(from_menu: bool = false) -> void:
	_settings_opened_from_menu = from_menu
	settings_modal.open_modal(not from_menu, battle_screen.get_settings_state())
	if battle_screen.modal_stack != null:
		battle_screen.modal_stack.push(settings_modal, settings_modal.close_modal)


func _on_class_cycle_requested() -> void:
	var sm := battle_screen.save_manager
	sm.selected_class_id = HeroClassData.get_next_class_id(sm.selected_class_id)
	if sm.auto_save_enabled:
		sm.save_meta_profile()
	HapticsHelper.tap()
	main_menu.refresh_from_save(sm)


func _on_heat_cycle_requested() -> void:
	var sm := battle_screen.save_manager
	sm.selected_heat_level = (sm.selected_heat_level + 1) % 6
	if sm.auto_save_enabled:
		sm.save_meta_profile()
	HapticsHelper.tap()
	main_menu.refresh_from_save(sm)


func _on_mutator_cycle_requested() -> void:
	var sm := battle_screen.save_manager
	sm.selected_mutator_id = SaveManager.get_next_mutator_id(sm.selected_mutator_id)
	if sm.auto_save_enabled:
		sm.save_meta_profile()
	HapticsHelper.tap()
	main_menu.refresh_from_save(sm)


func _on_daily_run_requested() -> void:
	open_daily_challenge()


func _start_daily_run_now() -> void:
	if daily_challenge_modal != null:
		daily_challenge_modal.close_modal()
	var d := Time.get_date_dict_from_system(true)  # UTC so all time zones share one Daily seed
	var daily_seed := int(d.get("year", 2026)) * 10000 + int(d.get("month", 1)) * 100 + int(d.get("day", 1))
	var date_key := "%04d-%02d-%02d" % [int(d.get("year", 2026)), int(d.get("month", 1)), int(d.get("day", 1))]
	var mod := SaveManager.get_daily_modifier_for_seed(daily_seed)
	var sm := battle_screen.save_manager
	var saved_heat := sm.selected_heat_level
	var saved_mut := sm.selected_mutator_id
	# Fair Daily comparison: lock Heat to 0 and Challenge to None without overwriting player preferences.
	sm.selected_heat_level = 0
	sm.selected_mutator_id = "none"
	battle_screen.progression_controller.is_daily_run = true
	battle_screen.progression_controller.daily_date_key = date_key
	battle_screen.progression_controller.daily_streak_credited = false
	battle_screen.progression_controller.set_rng_seed(daily_seed)
	battle_screen.combat_controller.set_rng_seed(RunProgressionController.derive_subseed(daily_seed, "combat"))
	battle_screen.slot_machine_panel.set_rng_seed(RunProgressionController.derive_subseed(daily_seed, "slot"))
	battle_screen.shop_manager.set_rng_seed(RunProgressionController.derive_subseed(daily_seed, "shop"))
	RewardGenerator.set_event_rng_seed(RunProgressionController.derive_subseed(daily_seed, "events"))
	main_menu.close_menu()
	battle_screen.progression_controller.start_new_run(
		battle_screen.combat_controller.player_state,
		battle_screen.slot_machine_panel.probability_config,
		false
	)
	sm.selected_heat_level = saved_heat
	sm.selected_mutator_id = saved_mut
	var p := battle_screen.combat_controller.player_state
	var cfg := battle_screen.slot_machine_panel.probability_config
	match String(mod["id"]):
		"wild_fever":
			if cfg != null:
				cfg.add_weight_modifier(&"wild", 8.0)
		"glass_cannon":
			if p != null:
				p.attack += 5
				p.max_hp = maxi(20, p.max_hp - 10)
				p.current_hp = mini(p.current_hp, p.max_hp)
				p.hp_changed.emit(p.current_hp, p.max_hp)
		"golden_jackpot":
			if p != null:
				p.add_gold(40)
			if cfg != null:
				cfg.add_weight_modifier(&"gold", 10.0)
		"cursed_drums":
			if cfg != null:
				cfg.add_weight_modifier(&"skull", 4.0)
	battle_screen.sync_hud_and_arena()
	battle_screen.battle_arena.set_combat_banner("Daily #%d [%s]: %s" % [daily_seed, String(mod["title"]), String(mod["desc"])])
	battle_screen.slot_machine_panel.spin_button.grab_focus()
	battle_screen.maybe_start_tutorial()


func _on_play_new_run() -> void:
	# Phase 2: New Run opens Step 1/2 (Choose Hero -> Run Rules).
	open_character_select()


func _apply_run_seed(seed_val: int) -> void:
	if seed_val != 0:
		battle_screen.progression_controller.set_rng_seed(seed_val)
		battle_screen.combat_controller.set_rng_seed(RunProgressionController.derive_subseed(seed_val, "combat"))
		battle_screen.slot_machine_panel.set_rng_seed(RunProgressionController.derive_subseed(seed_val, "slot"))
		battle_screen.shop_manager.set_rng_seed(RunProgressionController.derive_subseed(seed_val, "shop"))
		RewardGenerator.set_event_rng_seed(RunProgressionController.derive_subseed(seed_val, "events"))
	else:
		battle_screen.progression_controller.run_seed = 0


func _start_new_run_now() -> void:
	var cseed := main_menu.custom_seed_value if main_menu != null else 0
	_start_new_run_with_seed(cseed)


func _start_new_run_with_seed(cseed: int) -> void:
	play_screen_transition()
	battle_screen.progression_controller.is_daily_run = false
	battle_screen.progression_controller.daily_date_key = ""
	battle_screen.progression_controller.daily_streak_credited = false
	_apply_run_seed(cseed)
	main_menu.close_menu()
	battle_screen.progression_controller.start_new_run(
		battle_screen.combat_controller.player_state,
		battle_screen.slot_machine_panel.probability_config,
		true
	)
	battle_screen.slot_machine_panel.spin_button.grab_focus()
	battle_screen.maybe_start_tutorial()


func _on_hub_resume_run() -> void:
	if battle_screen.hub_modal.hub_closed.is_connected(_reopen_menu_after_submodal):
		battle_screen.hub_modal.hub_closed.disconnect(_reopen_menu_after_submodal)
	battle_screen.hub_modal.close_hub()
	_on_continue_run()


func _on_continue_run() -> void:
	var data := battle_screen.save_manager.load_active_run_data()
	if battle_screen.save_manager.apply_active_run(
		data,
		battle_screen.progression_controller,
		battle_screen.combat_controller.player_state,
		battle_screen.inventory_manager,
		battle_screen.relic_manager,
		battle_screen.shop_manager,
		battle_screen.slot_machine_panel.probability_config,
		battle_screen.combat_controller,
		battle_screen.slot_machine_panel
	):
		var has_saved_rng := data.has("battle_state") and data["battle_state"] is Dictionary and (data["battle_state"] as Dictionary).has("slot_rng_state")
		if battle_screen.progression_controller.run_seed != 0 and not has_saved_rng:
			var s := battle_screen.progression_controller.run_seed
			battle_screen.combat_controller.set_rng_seed(RunProgressionController.derive_subseed(s, "combat"))
			battle_screen.slot_machine_panel.set_rng_seed(RunProgressionController.derive_subseed(s, "slot"))
		main_menu.close_menu()
		battle_screen.sync_hud_and_arena()
		battle_screen.slot_machine_panel.spin_button.grab_focus()
		battle_screen.maybe_start_tutorial()
	else:
		if confirm_dialog != null:
			confirm_dialog.ask(
				"Could Not Load Run",
				"Your saved run could not be loaded. The save file was kept intact.",
				Callable(),
				"OK",
				false,
				false
			)
			if battle_screen.modal_stack != null:
				battle_screen.modal_stack.push(confirm_dialog, confirm_dialog.close_dialog)


func _on_menu_hub_requested() -> void:
	main_menu.close_menu()
	battle_screen.open_hub()
	if not battle_screen.hub_modal.hub_closed.is_connected(_reopen_menu_after_submodal):
		battle_screen.hub_modal.hub_closed.connect(_reopen_menu_after_submodal, CONNECT_ONE_SHOT)


func _on_menu_how_to_play() -> void:
	main_menu.close_menu()
	battle_screen.open_guide()
	if not battle_screen.guide_closed.is_connected(_reopen_menu_after_submodal):
		battle_screen.guide_closed.connect(_reopen_menu_after_submodal, CONNECT_ONE_SHOT)


func _reopen_menu_after_submodal() -> void:
	open_main_menu()


func _on_settings_toggle_music() -> void:
	battle_screen.toggle_music()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_toggle_sfx() -> void:
	battle_screen.toggle_sfx_muted()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_cycle_speed() -> void:
	battle_screen.cycle_anim_speed()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_cycle_master_vol() -> void:
	battle_screen.cycle_master_volume()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_toggle_dmg_nums() -> void:
	battle_screen.toggle_damage_numbers()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_toggle_shake() -> void:
	battle_screen.toggle_screen_shake()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_toggle_haptics() -> void:
	battle_screen.toggle_haptics()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_toggle_reduced_motion() -> void:
	battle_screen.toggle_reduced_motion()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_toggle_text_size() -> void:
	battle_screen.toggle_text_size()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_toggle_lever_side() -> void:
	battle_screen.toggle_lever_side()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_cycle_colorblind() -> void:
	battle_screen.cycle_colorblind_mode()
	settings_modal.sync_labels(battle_screen.get_settings_state())


func _on_settings_export_backup() -> void:
	var code := battle_screen.save_manager.export_meta_backup_code()
	if DisplayServer.get_name() != "headless":
		DisplayServer.clipboard_set(code)
	settings_modal.show_status("Backup code copied to clipboard! (%d chars)" % code.length(), true)


func _on_settings_import_backup() -> void:
	var clip := DisplayServer.clipboard_get() if DisplayServer.get_name() != "headless" else ""
	if not battle_screen.save_manager.is_valid_meta_backup_code(clip):
		settings_modal.show_status("Clipboard does not contain a valid SB1: backup code.", false)
		return
	var do_restore := func() -> void:
		if battle_screen.save_manager.import_meta_backup_code(clip):
			main_menu.refresh_from_save(battle_screen.save_manager)
			settings_modal.sync_labels(battle_screen.get_settings_state())
			settings_modal.show_status("Progress restored! Shards & unlocks synced.", true)
		else:
			settings_modal.show_status("Clipboard does not contain a valid SB1: backup code.", false)
	if confirm_dialog != null:
		confirm_dialog.ask(
			"Restore Progress?",
			"Overwrite your Shards, unlocks, and settings with this backup? Current run is not affected.",
			do_restore,
			"Restore",
			true
		)
		if battle_screen.modal_stack != null:
			battle_screen.modal_stack.push(confirm_dialog, confirm_dialog.close_dialog)
	else:
		do_restore.call()


func _on_settings_replay_tutorial() -> void:
	if main_menu.visible:
		if battle_screen.save_manager != null:
			battle_screen.save_manager.tutorial_completed = false
			battle_screen.save_manager.save_meta_profile()
		settings_modal.show_status("Tutorial reset! It will play when you enter combat.", true)
	else:
		settings_modal.close_modal()
		battle_screen.replay_tutorial()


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
	if event.is_action_pressed("ui_cancel"):
		if confirm_dialog != null and confirm_dialog.visible:
			confirm_dialog.close_dialog()
			get_viewport().set_input_as_handled()
		elif run_setup_modal != null and run_setup_modal.visible:
			run_setup_modal.close_modal()
			open_character_select()
			get_viewport().set_input_as_handled()
		elif daily_challenge_modal != null and daily_challenge_modal.visible:
			daily_challenge_modal.close_modal()
			open_main_menu()
			get_viewport().set_input_as_handled()
		elif settings_modal.visible:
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
	# #5: Delegate topmost modal close to centralized ModalStack first
	if battle_screen != null and battle_screen.modal_stack != null and battle_screen.modal_stack.pop_top():
		return
	if settings_modal.visible:
		settings_modal.close_modal()
	elif character_select_modal.visible:
		character_select_modal.close_modal()
		open_main_menu()
	elif battle_screen.tutorial_dimmer != null and battle_screen.tutorial_dimmer.visible:
		battle_screen.dismiss_tutorial()
	elif battle_screen.dungeon_map_view.visible and battle_screen.dungeon_map_view.close_map_button.visible:
		battle_screen.dungeon_map_view.close_map()
	elif battle_screen.hub_modal.visible:
		battle_screen.hub_modal.close_hub()
	elif battle_screen.shop_modal.visible:
		battle_screen.shop_modal.close_shop()
	elif battle_screen.inventory_modal.visible:
		battle_screen.inventory_modal.close_modal()
	elif battle_screen.guide_overlay.visible:
		battle_screen.close_guide()
	elif battle_screen.consumable_confirm_overlay != null and battle_screen.consumable_confirm_overlay.visible:
		battle_screen._close_consumable_confirm()
	elif battle_screen.casino_modal != null and battle_screen.casino_modal.visible:
		battle_screen.casino_modal.cash_out()
	elif not main_menu.visible:
		open_settings(false)
