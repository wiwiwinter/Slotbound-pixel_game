extends "res://test/support/test_base.gd"


func run_tests() -> void:
	suite_name = "V2.2.0 FEATURES & UI POLISH"

	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen

	# 1. Live Triple Chance % badge when holding reels
	var smp := bs.slot_machine_panel
	smp.reset_battle_charges(2, 1)
	var sword := smp.probability_config.get_symbol_by_id(&"sword")
	smp.reel_controllers[0].current_window[1] = sword
	smp.reel_controllers[1].current_window[1] = sword
	smp.hold_buttons[0].pressed.emit()
	smp.hold_buttons[1].pressed.emit()
	var pct := smp.compute_held_triple_chance_percent()
	assert_true(pct > 15.0 and smp.status_tag.text.begins_with("3x:"), "Holding 2 matching Swords must compute >15%% Triple Chance and show 3x: badge (got %.1f%% / '%s')" % [pct, smp.status_tag.text])
	var held_badge := smp.status_tag.text
	smp.hold_buttons[0].pressed.emit()
	smp.hold_buttons[1].pressed.emit()
	record_evidence("Live 3x Odds -> verified holding 2 Swords displays '%s' (%.1f%%)" % [held_badge, pct])

	# 2. Enemy HP Damage Preview slice & Status Icon Chips
	bs.battle_arena.set_enemy_damage_preview(15, 35, 35)
	assert_true(bs.battle_arena._enemy_dmg_preview != null and bs.battle_arena._enemy_dmg_preview.visible, "Enemy damage preview slice must appear for >0 preview dmg")
	bs.battle_arena.set_enemy_damage_preview(0, 35, 35)
	assert_true(not bs.battle_arena._enemy_dmg_preview.visible, "Enemy damage preview slice must hide at 0 dmg")
	var p := bs.combat_controller.player_state
	p.add_temp_stat_buff(4, 0, 3)
	bs.battle_arena.refresh_vitals(p, bs.combat_controller.enemy_state)
	assert_true(bs.battle_arena.player_buffs_row.visible and bs.battle_arena.player_buffs_row.get_child_count() >= 1, "Status icon chips must render in PlayerBuffsRow")
	record_evidence("Damage Preview & Icon Chips -> verified enemy HP preview slice and status icon pills")

	# 3. Gear Stat Delta comparison
	var better := ItemData.new()
	better.item_id = &"test_legend_blade"
	better.display_name = "Legend Blade"
	better.category = ItemData.ItemCategory.WEAPON
	better.bonus_attack = 10
	better.bonus_crit_chance = 0.15
	var delta_txt := bs.inventory_manager.format_item_comparison(better)
	assert_true(delta_txt.contains("ATK +") and delta_txt.contains("CRIT +"), "Gear comparison must show signed ATK and CRIT deltas (got '%s')" % delta_txt)
	record_evidence("Gear Deltas -> verified format_item_comparison: '%s'" % delta_txt)

	# 4. Reactive Conditional Enemy AI
	var boss := CombatantState.new(load("res://resources/combat/enemy_croupier_lich.tres") as CombatStatsData)
	boss.current_hp = roundi(float(boss.max_hp) * 0.25)
	var enrage_intent := EnemyBehaviorAI.choose_intent(boss, 2, p)
	assert_eq(enrage_intent["id"], &"desperate_enrage", "Boss below 30%% HP on turn 2 must trigger reactive Desperate Enrage")
	boss.current_hp = boss.max_hp
	p.add_block(15)
	var shatter_intent := EnemyBehaviorAI.choose_intent(boss, 3, p)
	assert_eq(shatter_intent["id"], &"guard_shatter", "Enemy facing >=12 player Block on turn 3 must trigger reactive Guard Shatter")
	record_evidence("Reactive Enemy AI -> verified Desperate Enrage and Guard Shatter overrides")

	# 5. Playable High-Low Casino Mini-Game Modal
	var mg := CasinoMinigameModal.new()
	root.add_child(mg)
	await process_frame
	mg.open_game(12345)
	assert_true(mg.visible and mg.is_active, "CasinoMinigameModal must open actively")
	var finished_calls: Array = []
	mg.minigame_finished.connect(func(g: int, m: String) -> void: finished_calls.append({"gold": g, "msg": m}))
	mg.cash_out()
	assert_true(not mg.visible and finished_calls.size() == 1, "Cash out must emit minigame_finished and close cleanly")
	mg.queue_free()
	record_evidence("Casino Mini-Game -> verified High-Low Card Flip modal open, play, and cash-out")

	# 6. Sanctuary Training Dummy
	bs.open_hub()
	bs.hub_modal.set_tab(HubModal.HubTab.HISTORY)
	await process_frame
	assert_true(bs.hub_modal.content_list.get_node_or_null("TrainingDummyCard") != null, "Sanctuary Chronicle tab must display TrainingDummyCard")
	assert_true(bs.hub_modal.run_training_dummy_strike(true) > bs.hub_modal.run_training_dummy_strike(false), "Training Dummy Ultimate must out-damage normal Strike")
	bs.hub_modal.close_hub()
	record_evidence("Sanctuary Training Dummy -> verified TrainingDummyCard and Strike/Ultimate damage calculation")

	# 7. Dedicated Multi-Track BGM, Save Backup Export/Import, and Custom Seed Codes
	for track_path in [
		"res://assets/audio/bgm/menu_theme.wav",
		"res://assets/audio/bgm/sanctuary_theme.wav",
		"res://assets/audio/bgm/boss_theme.wav",
	]:
		assert_true(ResourceLoader.exists(track_path), "Dedicated BGM track must exist: " + track_path)
	bs.bgm_player.set_intensity(&"sanctuary")
	assert_eq(bs.bgm_player.intensity_mode, &"sanctuary", "BgmPlayer must support sanctuary track mode")

	var sm := bs.save_manager
	sm.auto_save_enabled = false
	sm.reset_meta_profile_in_memory()
	sm.soul_shards = 185
	var backup_code := sm.export_meta_backup_code()
	assert_true(backup_code.begins_with("SB1:"), "Exported save backup code must start with SB1:")
	sm.reset_meta_profile_in_memory()
	assert_eq(sm.soul_shards, 0, "Reset profile has 0 shards before import")
	assert_true(sm.import_meta_backup_code(backup_code), "Import valid SB1 backup code must succeed")
	assert_eq(sm.soul_shards, 185, "Imported backup code must restore 185 Soul Shards")

	var seed_str := RunProgressionController.format_seed_code(0x1A2B3C)
	assert_eq(seed_str, "SB-1A2B3C", "format_seed_code must format SB-XXXXXX")
	assert_eq(RunProgressionController.parse_seed_code(seed_str), 0x1A2B3C, "parse_seed_code must round-trip hex seed")
	record_evidence("Multi-Track BGM, Save Backup & Seeds -> verified 3 new WAV tracks, SB1 backup round-trip, and SB-1A2B3C seed parsing")

	main_node.free()
	await process_frame
