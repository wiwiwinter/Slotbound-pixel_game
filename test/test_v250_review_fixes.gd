extends SceneTree

# Verification suite for all Wave 1-3 fixes from the v2.4.0 improvement review.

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
	await _test_wave1_burn_xcross_and_reroll_aging()
	await _test_wave1_backup_full_restore_and_clamping()
	await _test_wave2_floor_pools_elite_drops_and_scaling()
	await _test_wave2_high_low_stake()
	await _test_wave3_long_press_and_version_sync()

	if _failures > 0:
		push_error("test_v250_review_fixes: %d failures" % _failures)
		quit(1)
	else:
		print("ALL test_v250_review_fixes CHECKS PASSED")
		quit(0)


func _test_wave1_burn_xcross_and_reroll_aging() -> void:
	var cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	var sw := cfg.get_symbol_by_id(&"sword")
	var sh := cfg.get_symbol_by_id(&"shield")
	var wd := cfg.get_symbol_by_id(&"wild")

	# #1: Burn cell is pure -3 HP hazard (0 bonus dmg)
	var g_burn := [[sw, sw, sh], [sh, sw, sh], [sh, sh, sh]]
	var r_burn := SlotComboEvaluator.evaluate_grid(g_burn, false, {Vector2i(1, 1): {"kind": &"burn", "turns": 2}})
	_check(r_burn.hazard_bonus_damage == 0 and r_burn.hazard_self_damage == 3, "Issue #1: Burn cell deals -3 HP and 0 bonus dmg")

	var ht := cfg.get_symbol_by_id(&"heart")
	var lt := cfg.get_symbol_by_id(&"lightning")
	var gd := cfg.get_symbol_by_id(&"gold")

	# #4: Mixed-symbol X-Cross with center Wild pays both diagonals (without column flush)
	var g_mixed_x := [
		[sw, ht, sh],
		[lt, wd, gd],
		[sh, lt, sw],
	]
	var r_mx := SlotComboEvaluator.evaluate_grid(g_mixed_x, true)
	_check(r_mx.grid_pattern_names.has("X-Cross"), "Issue #4: Mixed Wild X-Cross detected")
	_check(r_mx.bonus_line_damage == 7 and r_mx.bonus_line_block == 6, "Issue #4: Mixed X-Cross pays both Sword (+7 Dmg) and Shield (+6 Blk)")

	# #3: Reroll does NOT consume a cell-hazard turn
	var panel_scene := load("res://scenes/ui/slot_machine_panel.tscn") as PackedScene
	var panel := panel_scene.instantiate() as SlotMachinePanel
	root.add_child(panel)
	await process_frame
	panel.set_rng_seed(777)
	panel.reel_stop_stagger = 0.0
	panel.first_reel_spin_time = 0.01
	panel.reset_battle_charges(2, 2)
	panel.set_cell_hazard(Vector2i(0, 0), &"frost", 2)

	panel.request_reroll()
	panel.finish_spin_immediately()
	await process_frame
	_check(int(panel.cell_hazards.get(Vector2i(0, 0), {}).get("turns", 0)) == 2, "Issue #3: Reroll preserves 2-turn Frost hazard")

	panel.request_spin()
	panel.finish_spin_immediately()
	await process_frame
	_check(int(panel.cell_hazards.get(Vector2i(0, 0), {}).get("turns", 0)) == 1, "Issue #3: Real spin ages Frost hazard from 2 -> 1")
	panel.queue_free()
	await process_frame


func _test_wave1_backup_full_restore_and_clamping() -> void:
	var sm1 := SaveManager.new()
	sm1.auto_save_enabled = false
	sm1.soul_shards = 120
	sm1.unlocked_equipment = ["stormblade"]
	sm1.selected_keepsake_id = "stormblade"
	sm1.unlocked_skins = ["classic", "gilded_casino"]
	sm1.selected_skin_id = "gilded_casino"
	sm1.completed_bounties = ["bounty_jackpots"]
	sm1.daily_streak = 4
	sm1.class_mastery = {"warlock": {"best_floor": 3, "victories": 2}}
	var code := sm1.export_meta_backup_code()

	var sm2 := SaveManager.new()
	sm2.auto_save_enabled = false
	_check(sm2.import_meta_backup_code(code), "Issue #2: Valid SB1 code imports cleanly")
	_check(sm2.selected_skin_id == "gilded_casino" and sm2.unlocked_skins.has("gilded_casino"), "Issue #2: Skins preserved on restore")
	_check(sm2.completed_bounties.has("bounty_jackpots"), "Issue #2: Bounties preserved on restore")
	_check(sm2.selected_keepsake_id == "stormblade", "Issue #2: Keepsake preserved on restore")
	_check(sm2.daily_streak == 4, "Issue #2: Daily streak preserved on restore")
	_check(int(sm2.class_mastery.get("warlock", {}).get("victories", 0)) == 2, "Issue #2: Class mastery preserved on restore")

	# Tampered backup clamping check
	var tampered := {
		"version": SaveManager.CURRENT_META_VERSION,
		"soul_shards": 9999999,
		"permanent_upgrades": {"iron_constitution": 99},
	}
	var bad_code := "SB1:" + Marshalls.utf8_to_base64(JSON.stringify(tampered))
	var sm3 := SaveManager.new()
	sm3.auto_save_enabled = false
	_check(sm3.import_meta_backup_code(bad_code), "Issue #2: Tampered SB1 imports with clamping")
	_check(sm3.soul_shards == SaveManager.MAX_SOUL_SHARDS_CAP, "Issue #2: Tampered shards clamped to %d" % SaveManager.MAX_SOUL_SHARDS_CAP)
	_check(sm3.get_upgrade_level("iron_constitution") == 5, "Issue #2: Tampered upgrade rank clamped to max_level 5 (got %d)" % sm3.get_upgrade_level("iron_constitution"))
	sm1.free()
	sm2.free()
	sm3.free()


func _test_wave2_floor_pools_elite_drops_and_scaling() -> void:
	var gen := DungeonGenerator.new()
	var f1_elites := gen.filter_pool_for_floor(gen._elite_pool, 1)
	var f3_normals := gen.filter_pool_for_floor(gen._normal_pool, 3)
	var f1_has_vc := false
	for e in f1_elites:
		if e.unit_id == &"void_croupier":
			f1_has_vc = true
	var f3_has_raider := false
	for e in f3_normals:
		if e.unit_id == &"dune_raider":
			f3_has_raider = true
	_check(not f1_has_vc, "Issue #5: Void Croupier excluded from Floor 1 elites")
	_check(not f3_has_raider, "Issue #5: Dune Raider excluded from Floor 3 normals")

	for p in DungeonGenerator.ELITE_ENEMY_PATHS:
		var es := load(p) as CombatStatsData
		_check(is_equal_approx(es.relic_drop_chance, 1.0), "Issue #6: Elite %s has relic_drop_chance 1.0" % String(es.unit_id))

	# Pattern scaling check (Floor 3 = 1.5x, Sword Lv3 = 1.5x -> 8 * 2.25 = 18)
	var cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	var sw := cfg.get_symbol_by_id(&"sword")
	var sh := cfg.get_symbol_by_id(&"shield")
	var g_diag := [[sw, sh, sh], [sh, sw, sh], [sh, sh, sw]]
	var r_scaled := SlotComboEvaluator.evaluate_grid(g_diag, true, {}, 1.5, {&"sword": 3})
	_check(r_scaled.bonus_line_damage == 18, "Wave 2: Scaled Diag Sword (1.5x floor * 1.5x Lv3) = 18 Dmg (got %d)" % r_scaled.bonus_line_damage)


func _test_wave2_high_low_stake() -> void:
	var p := CombatantState.new(load("res://resources/combat/player_ironclad.tres") as CombatStatsData)
	p.gold = 10
	var mg := CasinoMinigameModal.new()
	root.add_child(mg)
	await process_frame
	_check(not mg.try_enter_with_stake(p, 123), "Wave 2: High-Low refuses entry below 20G ante")
	p.gold = 25
	_check(mg.try_enter_with_stake(p, 123) and p.gold == 5, "Wave 2: High-Low deducts 20G ante on entry")
	# Force a guaranteed bust by guessing lower when current_card == 2, or trying wrong direction
	mg.current_card = 13
	mg.submit_guess(true)  # next_card in 2..12 < 13 -> guaranteed bust
	_check(mg.last_bust_hp_loss == CasinoMinigameModal.BUST_HP_LOSS and p.current_hp == p.max_hp - 8, "Wave 2: High-Low bust costs 8 HP")
	mg.queue_free()
	await process_frame


func _test_wave3_long_press_and_version_sync() -> void:
	var belt := (load("res://scenes/ui/bottom_equipment_bar.tscn") as PackedScene).instantiate() as BottomEquipmentBar
	root.add_child(belt)
	await process_frame
	_check(belt.slot_buttons[0].get_node_or_null("LongPressHint") != null, "Issue #8: BottomEquipmentBar buttons have LongPressHint")
	belt.queue_free()

	var inv_modal := (load("res://scenes/ui/inventory_modal.tscn") as PackedScene).instantiate() as InventoryModal
	var inv_mgr := InventoryManager.new()
	inv_mgr.add_item(inv_mgr.catalog.get_item(&"coin_charm"))
	root.add_child(inv_mgr)
	root.add_child(inv_modal)
	await process_frame
	inv_modal.bind_inventory(inv_mgr)
	inv_modal.refresh_view()
	_check(inv_modal._bag_buttons.size() > 0 and inv_modal._bag_buttons[0].get_node_or_null("LongPressHint") != null, "Issue #8: InventoryModal bag buttons have LongPressHint")
	inv_modal.queue_free()
	inv_mgr.queue_free()
	await process_frame

	var ver := String(ProjectSettings.get_setting("application/config/version", ""))
	var rm_txt := FileAccess.get_file_as_string("res://README.md")
	var rc_txt := FileAccess.get_file_as_string("res://RELEASE_CHECKLIST.md")
	_check(rm_txt.contains("Version: `%s`" % ver), "Issue #7: README.md synced to %s" % ver)
	_check(rc_txt.contains("`v%s`" % ver), "Issue #7: RELEASE_CHECKLIST.md synced to %s" % ver)
