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
	print("=== DEVIL'S GAMBLE v2.6.0 Map Header Fix, Interaction & Items Test Suite ===")
	_test_map_header_no_overflow()
	_test_nudge_input_lock_and_no_hazard_aging()
	_test_enemy_tap_inspect()
	_test_new_consumables_and_common_gear()

	print("=== Interaction & Items Tests: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_map_header_no_overflow() -> void:
	var scene := load("res://scenes/map/dungeon_map.tscn") as PackedScene
	var view := scene.instantiate() as DungeonMapView
	root.add_child(view)

	var rng := RandomNumberGenerator.new()
	rng.seed = 111
	var gen := DungeonGenerator.new()
	var m := DungeonMapManager.generate_floor_map(11, 8, rng, gen, false)
	view.open_map(m, true, true)

	_check(view.floor_title_label.clip_text, "FloorTitleLabel has clip_text enabled")
	_check(view.map_card.clip_contents, "MapCard has clip_contents enabled")
	var min_w := view.map_card.get_combined_minimum_size().x
	_check(min_w <= 350.0, "Floor 11 long header MapCard min width fits inside 360px viewport (got %.1f)" % min_w)

	view.queue_free()


func _test_nudge_input_lock_and_no_hazard_aging() -> void:
	var packed := load("res://scenes/battle/battle_screen.tscn") as PackedScene
	var bs := packed.instantiate() as BattleScreen
	root.add_child(bs)
	var sp := bs.slot_machine_panel

	_check(sp.nudge_charges == 1, "Battle starts with 1 Nudge charge")
	_check(sp.nudge_button != null, "Nudge button exists on SlotMachinePanel")

	# Audit #3a: Turn-0 Nudge guard right after reset_battle_charges()
	sp.reset_battle_charges(2, 1, 1)
	_check(sp.last_result == null, "reset_battle_charges clears last_result")
	_check(not sp.nudge_reel(0, 1), "Turn-0 Nudge is blocked before first spin")

	# Spin once and finish immediately so last_result is populated
	sp.request_spin(sp.spin_button)
	_check(not sp.nudge_reel(0, 1), "Nudge is input-locked while spinning")
	sp.finish_spin_immediately()

	# Place a 2-turn Burn hazard and a 2-spin lock on Reel 2; confirm Nudge ages NEITHER
	sp.set_cell_hazard(Vector2i(1, 1), &"burn", 2)
	sp.lock_reel_for_spins(2, 2)
	var top_before := sp.reel_controllers[0].current_window[0]
	var nudged := sp.nudge_reel(0, 1)
	_check(nudged, "Post-spin Nudge succeeds when settled")
	_check(sp.nudge_charges == 0, "Nudge consumes 1 charge")
	_check(sp.reel_controllers[0].current_window[1] == top_before, "Nudge down moves Row 0 symbol onto Center Row 1")
	_check(sp.cell_hazards.has(Vector2i(1, 1)) and int(sp.cell_hazards[Vector2i(1, 1)]["turns"]) == 2, "Nudge does not age cell hazards")
	_check(sp.enemy_lock_spins_remaining == 2, "Audit #3b: Nudge does not decrement enemy reel-lock duration")
	_check(sp.is_last_spin_nudge, "Audit #7: Nudge flags is_last_spin_nudge == true")

	# Enemy-locked reel cannot be nudged
	sp.nudge_charges = 1
	_check(not sp.nudge_reel(2, 1), "Enemy-locked reel cannot be nudged")

	bs.queue_free()


func _test_enemy_tap_inspect() -> void:
	var packed := load("res://scenes/battle/battle_screen.tscn") as PackedScene
	var bs := packed.instantiate() as BattleScreen
	root.add_child(bs)

	var player := CombatantState.new(load("res://resources/combat/player_ironclad.tres"))
	var armored := CombatantState.new(load("res://resources/combat/enemy_armored_sentinel.tres"))
	bs.battle_arena.bind_combatants(player, armored)
	var txt_arm := bs.battle_arena._format_enemy_inspect_text()
	_check(txt_arm.contains("Armored Sentinel") and txt_arm.contains("Armor <5"), "Enemy inspect shows Armored Sentinel trait (got: %s)" % txt_arm)

	var thief := CombatantState.new(load("res://resources/combat/enemy_vault_thief.tres"))
	bs.battle_arena.bind_combatants(player, thief)
	var txt_thief := bs.battle_arena._format_enemy_inspect_text()
	_check(txt_thief.contains("Vault Thief") and txt_thief.contains("Steals Gold"), "Enemy inspect shows Vault Thief trait (got: %s)" % txt_thief)

	bs.queue_free()


func _test_new_consumables_and_common_gear() -> void:
	var cat := ItemCatalog.new()
	for iid in [&"reroll_token", &"hazard_cleanse", &"lucky_coin", &"iron_dagger", &"leather_jerkin", &"copper_ring"]:
		_check(cat.get_item(iid) != null, "ItemCatalog loads %s" % String(iid))

	var packed := load("res://scenes/battle/battle_screen.tscn") as PackedScene
	var bs := packed.instantiate() as BattleScreen
	root.add_child(bs)
	var sp := bs.slot_machine_panel

	# Hazard Cleanse clears all grid hazards
	sp.set_cell_hazard(Vector2i(0, 0), &"burn", 2)
	sp.set_cell_hazard(Vector2i(2, 2), &"frost", 2)
	bs._on_item_consumed(cat.get_item(&"hazard_cleanse"), "Cleared")
	_check(sp.cell_hazards.is_empty(), "Hazard Cleanse consumable clears all grid hazards")

	# Lucky Coin guarantees zero Skulls on next spin even with huge Skull weight
	sp.probability_config.add_weight_modifier(&"skull", 40.0)
	bs._on_item_consumed(cat.get_item(&"lucky_coin"), "Lucky Coin")
	_check(sp.no_skull_next_spin, "Lucky Coin arms no_skull_next_spin")
	sp.request_spin(sp.spin_button)
	sp.finish_spin_immediately()
	var found_skull := false
	for rc in sp.reel_controllers:
		for sym in rc.current_window:
			if sym != null and sym.symbol_id == &"skull":
				found_skull = true
	_check(not found_skull, "Lucky Coin guarantees zero Skull symbols on next spin")
	_check(not sp.no_skull_next_spin, "no_skull_next_spin clears after the spin")

	sp.probability_config.reset_runtime_modifiers()
	bs.queue_free()
