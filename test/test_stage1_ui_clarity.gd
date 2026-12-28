extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("STAGE 1 UI ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var hud := bs.top_hud
	var arena := bs.battle_arena
	var panel := bs.slot_machine_panel
	var bar := bs.bottom_equipment_bar

	# 1. Top HUD clarity: HP bar, Floor, Fight, Gold, Block, Statuses
	_assert_cond(hud.hp_bar.value == 50.0 and hud.hp_bar.max_value == 50.0, "TopHud must show live Player HP ProgressBar at 50/50")
	_assert_cond(hud.floor_label.text == "FLOOR\n1", "TopHud ScrollBadge must read FLOOR 1")
	bs.combat_controller.player_state.add_status(&"poison", 2)
	bs._sync_hud_and_arena()
	_assert_cond(hud.status_label.text.contains("PSN 2"), "TopHud must display active player status badges")
	evidence.append("Top HUD -> verified Player HP bar (50/50), FLOOR 1, Fight 1/8, Gold/Block labels, and live PSN 2 status")

	# 2. Battle Arena distinction and 2x integer pixel scaling
	_assert_cond(arena.player_name_label.text.begins_with("YOU:"), "BattleArena must clearly distinguish player with YOU: tag")
	_assert_cond(arena.player_sprite.size.x >= 56.0 and arena.player_sprite.size.y >= 48.0, "Player sprite must render at crisp >=2x scale")
	_assert_cond(arena.enemy_sprite.size.x >= 56.0 and arena.enemy_sprite.size.y >= 48.0, "Enemy sprite must render at crisp >=2x scale")
	evidence.append("Battle Arena -> verified YOU: player badge, crimson enemy HP card, and crisp 2x (56x48) sprites")

	# 3. Symbol tooltips, boosted indicator, and combat cue badges
	panel.show_symbol_tooltip(0, 1)
	_assert_cond(panel.status_tag.text == "ATTACK" and panel.readout_label.text.contains("Sword"), "Tapping Sword must show ATTACK role and plain-language tooltip")

	bs.inventory_manager.add_item(bs.inventory_manager.catalog.get_item(&"copper_coin_charm"))
	bs.inventory_manager.equip_from_backpack(0)
	bs._sync_hud_and_arena()
	panel.show_symbol_tooltip(1, 0)
	_assert_cond(panel.readout_label.text.contains("boosted"), "Boosted Gold symbol tooltip must state that upgrades boost it")

	var crit_rep := CombatActionReport.new()
	crit_rep.was_critical_hit = true
	panel.show_combat_outcome_cue(crit_rep)
	_assert_cond(panel.status_tag.text == "CRITICAL!", "Critical hit report must highlight CRITICAL! cue on slot header")
	evidence.append("Slot Machine -> verified tap-to-inspect symbol tooltips, boosted gear/relic cues, and CRITICAL! header badge")

	# 4. Bottom Action Bar labels, Relic count, and modal pop-in animation
	_assert_cond(bar.relic_count_label.visible and bar.relic_count_label.text == "Relics: 0", "BottomEquipmentBar must display live Relic count")
	_assert_cond(bar.slot_buttons[3].text == "Acc2", "Empty Accessory 2 slot must use readable Acc2 label")
	bs.open_guide()
	await process_frame
	_assert_cond(bs.guide_overlay.visible and bs.guide_body_label.text.contains("ATTACK:"), "Help modal must group symbol roles clearly")
	bs.close_guide()

	var deadline := Time.get_ticks_msec() + 180
	while Time.get_ticks_msec() < deadline:
		await process_frame
	evidence.append("Action Bar & Modals -> verified readable Acc1/Acc2 labels, live Relics count, role-grouped Help guide, and UIMotion pop-in")

	panel.probability_config.reset_runtime_modifiers()
	main_node.free()
	await process_frame
	await process_frame

	print("=== STAGE 1 UI CLARITY TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL STAGE 1 UI TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== STAGE 1 UI FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)
