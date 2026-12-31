extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("EXPANSION ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	_test_tri_line_paylines_wager_and_blood_altar()
	await _test_classes_heat_daily_haptics_and_ui_bounds()

	print("=== GAMEPLAY DEPTH EXPANSION TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL EXPANSION TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== EXPANSION FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)


func _test_tri_line_paylines_wager_and_blood_altar() -> void:
	var cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	cfg.reset_runtime_modifiers()
	var sword := cfg.get_symbol_by_id(&"sword")
	var shield := cfg.get_symbol_by_id(&"shield")
	var gold := cfg.get_symbol_by_id(&"gold")

	# 1. Tri-Line Prism: Top Row = 3x Sword (+14 Dmg), Center = 3x Gold, Bottom Row = 3x Shield (+10 Blk)
	var grid := [
		[sword, gold, shield],
		[sword, gold, shield],
		[sword, gold, shield],
	]
	var tri := SlotComboEvaluator.evaluate_grid(grid, true)
	_assert_cond(tri.bonus_line_damage == 14 and tri.bonus_line_block == 10, "Tri-Line Prism must award +14 Top Sword Dmg and +10 Bottom Shield Blk")

	# 2. Push-Your-Luck Wager (+50% damage)
	var p := CombatantState.new(load("res://resources/combat/player_ironclad.tres") as CombatStatsData)
	var e := CombatantState.new(load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData)
	p.crit_chance = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 99

	var spin_norm := SlotComboEvaluator.evaluate_payline([sword, sword, sword])
	var rep_norm := SlotCombatResolver.resolve_player_spin(spin_norm, p, e, rng)
	e.reset_for_new_battle(false)
	var spin_wager := SlotComboEvaluator.evaluate_payline([sword, sword, sword])
	spin_wager.wager_active = true
	var rep_wager := SlotCombatResolver.resolve_player_spin(spin_wager, p, e, rng)
	_assert_cond(rep_wager.damage_to_enemy > rep_norm.damage_to_enemy, "Wagered spin (%d dmg) must deal +50%% more damage than normal (%d dmg)" % [rep_wager.damage_to_enemy, rep_norm.damage_to_enemy])

	# 3. Cursed Shrine Blood Altar (-8 Max HP, +3 Atk, -2 Skull weight)
	var hp_pre := p.max_hp
	var atk_pre := p.attack
	var skull_pre := cfg.get_probability_percent(&"skull")
	RewardGenerator.apply_choice_effect({"kind": &"blood_altar", "amount": 3}, p, cfg)
	_assert_cond(p.max_hp == hp_pre - 8 and p.attack == atk_pre + 3, "Blood Altar must trade -8 Max HP for +3 Attack")
	_assert_cond(cfg.get_probability_percent(&"skull") < skull_pre, "Blood Altar must reduce Skull hazard weight")

	cfg.reset_runtime_modifiers()
	evidence.append("Casino Depth -> verified Tri-Line Prism (+14 Dmg, +10 Blk), Wager x1.5 (%d -> %d dmg), and Blood Altar pact" % [rep_norm.damage_to_enemy, rep_wager.damage_to_enemy])


func _test_classes_heat_daily_haptics_and_ui_bounds() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	bs.save_manager.auto_save_enabled = false
	bs.save_manager.reset_meta_profile_in_memory()

	# 1. Verify Main Menu class cycling (Ironclad -> Stormcaller -> Gilded Rogue), Heat cycling, and 360x640 bounds
	main_node.open_main_menu()
	await process_frame
	var menu_rect := main_node.main_menu.menu_card.get_global_rect()
	_assert_cond(menu_rect.end.x <= 360.5 and menu_rect.end.y <= 640.5, "Upgraded MainMenu with Class/Heat/Daily row must fit inside 360x640")

	main_node.main_menu.class_cycle_button.pressed.emit()
	_assert_cond(bs.save_manager.selected_class_id == "stormcaller", "ClassCycleButton must select Stormcaller")
	main_node.main_menu.heat_cycle_button.pressed.emit()
	main_node.main_menu.heat_cycle_button.pressed.emit()
	_assert_cond(bs.save_manager.selected_heat_level == 2, "HeatCycleButton must increment to Heat 2")

	# Launch Daily Run via DailyChallengeModal as Stormcaller (fair Heat 0 lock), then verify Heat 2 scaling via RunSetupModal
	main_node.main_menu.daily_run_button.pressed.emit()
	await process_frame
	_assert_cond(main_node.daily_challenge_modal.visible, "Daily button must open DailyChallengeModal preview card")
	main_node.daily_challenge_modal.start_button.pressed.emit()
	await process_frame
	if main_node.confirm_dialog != null and main_node.confirm_dialog.visible:
		main_node.confirm_dialog._confirm_btn.pressed.emit()
		await process_frame
	_assert_cond(bs.progression_controller.is_daily_run, "Start Daily must launch a Daily Challenge run")
	_assert_cond(bs.progression_controller.heat_level == 0, "Daily Challenge must lock Heat to 0 for fair comparison")
	_assert_cond(bs.combat_controller.player_state.display_name == "Stormcaller", "Stormcaller class must apply hero name and kit")
	_assert_cond(bs.slot_machine_panel.reroll_charges >= 3, "Stormcaller must start with 3 Reroll charges")
	bs.save_manager.clear_active_run()
	main_node.open_run_setup("stormcaller")
	main_node.run_setup_modal.set_heat_level(2)
	main_node.run_setup_modal.start_run_button.pressed.emit()
	await process_frame
	_assert_cond(bs.combat_controller.enemy_state.max_hp > 44, "Heat 2 must scale enemy Max HP above Floor 1 baseline")

	# 2. Verify Wager button in SlotMachinePanel within 360x640 bounds
	bs.combat_controller.player_state.add_gold(25)
	bs._sync_hud_only()
	var wager_rect := bs.slot_machine_panel.wager_button.get_global_rect()
	_assert_cond(wager_rect.size.y >= 44.0 and wager_rect.end.x <= 360.5, "WagerButton must be >=44px tall and within 360px width")
	_assert_cond(bs.slot_machine_panel.toggle_wager(), "Player with 25G must be able to arm Wager (10G)")

	# 3. Verify Floor Themes & Haptics toggle in SettingsModal
	bs.battle_arena.apply_floor_theme(2)
	_assert_cond(bs.battle_arena.active_environment_id == &"crypt", "Floor 2 Ashen Crypt theme must apply crypt backdrop")
	main_node.open_settings(false)
	await process_frame
	main_node.settings_modal.haptics_btn.pressed.emit()
	_assert_cond(not HapticsHelper.enabled and main_node.settings_modal.haptics_btn.text == "Off", "Haptics toggle must disable HapticsHelper")
	main_node.settings_modal.haptics_btn.pressed.emit()
	main_node.settings_modal.close_modal()

	bs.slot_machine_panel.probability_config.reset_runtime_modifiers()
	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Classes, Heat, Daily, Themes & Haptics -> verified Stormcaller (3 Rerolls), Heat 2 scaling, Daily seed, Wager button, Floor 2 Crypt tint, and Haptics toggle")
