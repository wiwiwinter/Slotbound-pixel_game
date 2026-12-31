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
	print("=== DEVIL'S GAMBLE v2.6.0 3-Room Side Area Test Suite ===")
	_test_side_map_generation_and_serialization()
	_test_full_side_area_lifecycle_and_guaranteed_relic()
	_test_side_area_ui_headers()
	_test_side_area_and_v260_save_resume()

	print("=== Side Area Tests: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_side_map_generation_and_serialization() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var gen := DungeonGenerator.new()
	var side := DungeonMapManager.generate_side_area_map(2, rng, gen)

	_check(side.is_side_area, "Side area map sets is_side_area == true")
	_check(side.total_rows == 3 and side.rows.size() == 3, "Side area has exactly 3 rows")
	_check(side.rows[0].size() == 1, "Row 0 has 1 entrance room")
	_check(side.rows[1].size() == 2, "Row 1 has 2 branching rooms")
	_check(side.rows[2].size() == 1, "Row 2 has 1 Relic Sanctum room")
	var r2_node := side.get_node(String(side.rows[2][0]))
	_check(r2_node != null and r2_node.encounter_data != null and r2_node.encounter_data.event_variant == &"side_relic_sanctum", "Row 2 is side_relic_sanctum")

	var restored := DungeonMapData.from_dict(side.to_dict())
	_check(restored.is_side_area and restored.side_area_title == side.side_area_title, "Side area metadata survives to_dict/from_dict")


func _test_full_side_area_lifecycle_and_guaranteed_relic() -> void:
	var prog := RunProgressionController.new()
	var rm := RelicManager.new()
	var inv := InventoryManager.new()
	root.add_child(prog)
	root.add_child(rm)
	root.add_child(inv)

	var player := CombatantState.new(load("res://resources/combat/player_ironclad.tres"))
	var prob := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	inv.bind_targets(player, prob)
	rm.bind_targets(player, prob, inv)
	prog.bind_inventory(inv)
	prog.bind_relic_manager(rm)
	prog.start_new_run(player, prob, true)

	var main_map := prog.current_map
	var main_avail := main_map.get_available_nodes()
	_check(not main_avail.is_empty(), "Main map has Row 1 nodes")

	# Force a fogged Mystery node at Row 1 so braving fog triggers Hidden Passage
	var myst := main_avail[0]
	myst.encounter_type = EncounterNodeData.EncounterType.MYSTERY
	myst.encounter_data.encounter_type = EncounterNodeData.EncounterType.MYSTERY
	myst.encounter_data.event_variant = &"gilded_beggar"
	prog.base_reveal_radius = 0
	prog.select_map_node(myst.node_id, player)
	_check(prog.current_encounter.event_variant == &"hidden_vault", "Entering a fogged ? node reveals Hidden Passage (hidden_vault)")

	# Option 0 enters the 3-room side area
	var enter_note := prog.choose_modal_option(0, player, prob)
	_check(enter_note.contains("Hidden Relic Vault"), "Choosing option 0 enters Hidden Relic Vault")
	_check(prog.is_in_side_area(), "Progression controller reports is_in_side_area == true")
	_check(prog.current_map.total_rows == 3, "Active map is the 3-room side area")

	# Clear Room 1 (combat) + pick reward 0 -> advances to Room 2 path selection
	prog.on_combat_finished(true, {"enemy_name": "Guard", "turns": 2}, player)
	prog.choose_modal_option(0, player, prob)
	_check(prog.is_in_side_area(), "Still in side area after Room 1")
	var r2_choices := prog.current_map.get_available_nodes()
	_check(r2_choices.size() == 2, "Room 2 offers 2 branching rooms")

	# Pick Gilded Alcove (Treasure, lane 1) and take option 0 -> advances to Room 3 path selection
	prog.select_map_node(r2_choices[1].node_id, player)
	prog.choose_modal_option(0, player, prob)
	var r3_choices := prog.current_map.get_available_nodes()
	_check(r3_choices.size() == 1, "Room 3 offers the Relic Sanctum")

	# Enter Room 3 (Relic Sanctum) and claim guaranteed Relic!
	var relics_before := rm.collected_relics.size()
	prog.select_map_node(r3_choices[0].node_id, player)
	_check(prog.current_encounter.event_variant == &"side_relic_sanctum", "Room 3 activates side_relic_sanctum")
	prog.choose_modal_option(0, player, prob)
	_check(rm.collected_relics.size() == relics_before + 1, "Room 3 Relic Sanctum grants a guaranteed Relic")

	# Automatically returned to parent floor map!
	_check(not prog.is_in_side_area(), "Completing Room 3 exits side area back to main floor")
	_check(prog.current_map == main_map, "Parent floor map is restored intact")
	_check(not prog.current_map.get_available_nodes().is_empty(), "Parent floor map still has selectable forward nodes")

	prog.queue_free()
	rm.queue_free()
	inv.queue_free()


func _test_side_area_ui_headers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var gen := DungeonGenerator.new()
	var side := DungeonMapManager.generate_side_area_map(1, rng, gen)

	var map_scene := load("res://scenes/map/dungeon_map.tscn") as PackedScene
	var map_view := map_scene.instantiate() as DungeonMapView
	root.add_child(map_view)
	map_view.open_map(side, true, true)
	_check(map_view.floor_title_label.text.contains("Side Area"), "DungeonMapView shows Side Area header (got: %s)" % map_view.floor_title_label.text)

	var compact_scene := load("res://scenes/map/compact_map.tscn") as PackedScene
	var compact_view := compact_scene.instantiate() as CompactMapView
	root.add_child(compact_view)
	compact_view.bind_map(side, 2, false)
	_check(compact_view.floor_tag.text == "SIDE", "CompactMapView shows SIDE tag (got: %s)" % compact_view.floor_tag.text)

	map_view.queue_free()
	compact_view.queue_free()


func _test_side_area_and_v260_save_resume() -> void:
	var main_packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := main_packed.instantiate() as MainGame
	root.add_child(main_node)
	var bs := main_node.battle_screen
	var tmp_dir := OS.get_environment("TEMP").replace("\\", "/") + "/DEVIL'S GAMBLE_v260_side_save_test"
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	bs.save_manager.save_dir = tmp_dir

	var pc := bs.progression_controller
	var sp := bs.slot_machine_panel
	var cc := bs.combat_controller

	# Enter side area & mutate all v2.6.0 fog/battle state
	_check(pc.enter_side_area(cc.player_state), "Entered side area for save/resume test")
	pc.floor_bonus_reveal_rows = 2
	pc.floor_fog_penalty_rows = 1
	pc.floor_map_revealed = true
	sp.nudge_charges = 0
	sp.no_skull_next_spin = true
	sp.set_cell_hazard(Vector2i(1, 1), &"burn", 2)
	cc.enemy_state.stolen_gold = 12

	var ok_save := bs.save_manager.save_active_run(pc, cc.player_state, bs.inventory_manager, bs.relic_manager, bs.shop_manager, sp.probability_config, cc, sp)
	_check(ok_save, "Audit #4/#5: mid-side-area save_active_run succeeds")

	# Wipe runtime state and restore from disk
	var loaded := bs.save_manager.load_active_run_data()
	pc._parent_floor_map = null
	pc.floor_bonus_reveal_rows = 0
	pc.floor_fog_penalty_rows = 0
	pc.floor_map_revealed = false
	sp.nudge_charges = 1
	sp.no_skull_next_spin = false
	sp.clear_cell_hazards()

	var ok_apply := bs.save_manager.apply_active_run(loaded, pc, cc.player_state, bs.inventory_manager, bs.relic_manager, bs.shop_manager, sp.probability_config, cc, sp)
	_check(ok_apply, "Audit #4/#5: apply_active_run succeeds")
	_check(pc.is_in_side_area(), "Audit #4: Resumed run stays inside 3-room side area")
	_check(pc._parent_floor_map != null and pc._parent_floor_map.is_radial and pc._parent_floor_map.total_rows == 4, "Audit #4: Parent radial floor map restored intact")
	_check(pc.floor_bonus_reveal_rows == 2 and pc.floor_fog_penalty_rows == 1 and pc.floor_map_revealed, "Audit #5: Floor fog flags restored")
	_check(sp.nudge_charges == 0 and sp.no_skull_next_spin, "Audit #5: Nudge charges & Lucky Coin restored")
	_check(cc.enemy_state.stolen_gold == 12, "Audit #5: Vault Thief stolen_gold restored")
	_check(sp.cell_hazards.has(Vector2i(1, 1)) and sp.cell_hazards[Vector2i(1, 1)]["kind"] == &"burn", "Audit #5: Cell hazards restored")

	bs.save_manager.clear_active_run()
	main_node.queue_free()
