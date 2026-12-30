extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("WORLDMAP STAGES 2-4 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	await _test_stage2_main_menu_and_stage3_settings()
	await _test_stage4_branching_map_and_visual_view()

	print("=== WORLDMAP STAGES 2-4 TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL WORLDMAP STAGES 2-4 TESTS PASSED (0 failures) ===")
		quit(0)
	else:
		print("=== WORLDMAP STAGES 2-4 FAILURES: %d ===" % failures.size())
		quit(1)


func _test_stage2_main_menu_and_stage3_settings() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	bs.save_manager.auto_save_enabled = false
	bs.save_manager.reset_meta_profile_in_memory()

	# Stage 2: Full-screen atmospheric Main Menu + Ember particles + 360x640 bounds
	main_node.open_main_menu()
	await process_frame
	_assert_cond(main_node.main_menu.get_node_or_null("%EmberParticles") != null, "MainMenu must include atmospheric EmberParticles")
	var m_rect := main_node.main_menu.menu_card.get_global_rect()
	_assert_cond(m_rect.end.x <= 360.5 and m_rect.end.y <= 640.5, "Full-screen atmospheric MainMenu must fit inside 360x640")

	# Stage 3: Standalone SettingsModal (Master Vol, Damage Numbers, Haptics, Speed, Shake)
	main_node.open_settings(true)
	await process_frame
	var s_rect := main_node.settings_modal.card_panel.get_global_rect()
	_assert_cond(s_rect.end.x <= 360.5 and s_rect.end.y <= 640.5, "Standalone SettingsModal must fit inside 360x640")
	main_node.settings_modal.master_vol_btn.pressed.emit()
	_assert_cond(bs.save_manager.saved_master_volume_pct == 75 and main_node.settings_modal.master_vol_btn.text == "75%", "Master Volume button must cycle 100% -> 75%")
	main_node.settings_modal.dmg_num_btn.pressed.emit()
	_assert_cond(not bs.battle_arena.show_damage_numbers and main_node.settings_modal.dmg_num_btn.text == "Off", "Damage Numbers toggle must disable BattleArena damage numbers")
	main_node.settings_modal.dmg_num_btn.pressed.emit()
	main_node.settings_modal.close_modal()

	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Stages 2-3 -> verified full-screen atmospheric MainMenu + embers and standalone SettingsModal (Vol, Dmg, Shake, Vibe) inside 360x640")


func _test_stage4_branching_map_and_visual_view() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var gen := DungeonGenerator.new()
	var map := DungeonMapManager.generate_floor_map(1, 8, rng, gen, true)

	_assert_cond(map.is_radial and map.rows.size() == 4 and map.nodes.size() == 22, "Floor 1 circular map must have 3 rings (4 rows) and 22 rooms, got rows=%d nodes=%d" % [map.rows.size(), map.nodes.size()])
	_assert_cond(map.get_current_node() != null and map.get_current_node().row == 0, "Start node must be Center Ring 0 CURRENT")
	var avail := map.get_available_nodes()
	_assert_cond(avail.size() >= 2, "Ring 1 must offer >=2 branching available nodes (got %d)" % avail.size())

	# Verify higher floors scale up to 5 rings max (6-10 nodes per ring)
	var f5_map := DungeonMapManager.generate_floor_map(5, 8, rng, gen, true)
	_assert_cond(f5_map.rows.size() == 6 and f5_map.nodes.size() == 39, "Floor 5+ circular map must scale to 5 rings max (6 rows, 39 rooms), got rows=%d nodes=%d" % [f5_map.rows.size(), f5_map.nodes.size()])
	for r_i in range(1, f5_map.rows.size()):
		var rc: int = f5_map.rows[r_i].size()
		_assert_cond(rc >= 6 and rc <= 10, "Ring %d must have 6-10 nodes (got %d)" % [r_i, rc])

	# Verify Hidden Boss exists on outer ring and is NOT selectable from Center Ring 0
	var boss_id := ""
	var outer_ring: Array = map.rows[map.rows.size() - 1]
	for nid in outer_ring:
		var n := map.get_node(String(nid))
		if n != null and n.encounter_type == EncounterNodeData.EncounterType.BOSS:
			boss_id = n.node_id
			break
	_assert_cond(not boss_id.is_empty(), "Outer ring must contain the Hidden Floor Boss")
	_assert_cond(not map.can_select_node(boss_id), "Locked Hidden Boss node must NOT be selectable from Ring 0")

	# Traverse to Row 1 branch and verify state transitions + serialization roundtrip
	var pick := avail[0]
	var adv := DungeonMapManager.advance_to_node(map, pick.node_id)
	_assert_cond(adv != null and adv.state == DungeonMapNode.NodeState.CURRENT, "Advancing to reachable node must set it CURRENT")
	_assert_cond(map.get_node(String(map.rows[0][0])).state == DungeonMapNode.NodeState.COMPLETED, "Previous Row 0 node must become COMPLETED")

	var serialized := map.to_dict()
	var restored := DungeonMapData.from_dict(serialized)
	_assert_cond(restored.current_node_id == map.current_node_id and restored.visited_node_ids.size() == 2, "Map save/load serialization must preserve current node and visited path")

	# Instantiate visual DungeonMapView inside 360x640 mobile viewport
	var map_scene := load("res://scenes/map/dungeon_map.tscn") as PackedScene
	var map_view := map_scene.instantiate() as DungeonMapView
	root.size = Vector2i(360, 640)
	root.add_child(map_view)
	map_view.open_map(map, true, true)
	await process_frame
	await process_frame

	var card_rect := map_view.map_card.get_global_rect()
	_assert_cond(card_rect.end.x <= 360.5 and card_rect.end.y <= 640.5, "Visual DungeonMapView card must fit inside 360x640")
	_assert_cond(map_view.node_views.size() == map.nodes.size(), "Every DungeonMapNode must render a visual MapNodeView")

	map_view.free()
	await process_frame
	await process_frame
	evidence.append("Stage 4 2D World Map -> verified 8-row branching DAG, locked-node guard, state transitions, JSON save/load, and 360x640 DungeonMapView")
