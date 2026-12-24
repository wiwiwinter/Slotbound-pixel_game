extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("WORLDMAP STAGES 5-8 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	await _test_stages5_6_compact_map_and_post_battle_selection()
	await _test_stage7_sanctuary_upgrade_badges_and_multires()

	print("=== WORLDMAP STAGES 5-8 TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL WORLDMAP STAGES 5-8 TESTS PASSED (0 failures) ===")
		quit(0)
	else:
		print("=== WORLDMAP STAGES 5-8 FAILURES: %d ===" % failures.size())
		quit(1)


func _test_stages5_6_compact_map_and_post_battle_selection() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	bs.save_manager.auto_save_enabled = false
	bs.save_manager.reset_meta_profile_in_memory()

	# Stage 5: CompactMapView visible below TopHud and within 360x640 bounds
	_assert_cond(bs.compact_map_view.visible, "CompactMapView must be visible in BattleScreen")
	var cmap_rect := bs.compact_map_view.get_global_rect()
	_assert_cond(cmap_rect.end.x <= 360.5 and cmap_rect.size.y <= 34.0, "CompactMapView must fit compactly within 360px width")

	# Tapping CompactMapView expands full DungeonMapView in read-only inspect mode
	bs.compact_map_view.expand_map_requested.emit()
	await process_frame
	_assert_cond(bs.dungeon_map_view.visible and bs.dungeon_map_view.close_map_button.visible, "Expanding CompactMapView must open DungeonMapView with Close button")
	bs.dungeon_map_view.close_map()
	await process_frame
	_assert_cond(not bs.dungeon_map_view.visible, "Closing DungeonMapView must hide overlay")

	# Stage 6: Simulate post-battle PATH_SELECTION opening DungeonMapView -> EncounterPreviewPanel -> Enter Encounter
	var pc := bs.progression_controller
	var p := bs.combat_controller.player_state
	pc._advance_to_path_selection("Victory!", p)
	await process_frame
	_assert_cond(bs.dungeon_map_view.visible, "PATH_SELECTION on Stage 2+ must open interactive DungeonMapView")

	var avail := pc.current_map.get_available_nodes()
	_assert_cond(not avail.is_empty(), "Current map must expose available Row 1 nodes")
	var target_node := avail[0]
	var node_view: MapNodeView = bs.dungeon_map_view.node_views.get(target_node.node_id)
	_assert_cond(node_view != null, "Available node must have a rendered MapNodeView")
	node_view.pressed.emit()
	await process_frame
	_assert_cond(bs.dungeon_map_view.encounter_preview.visible, "Tapping an available map node must open EncounterPreviewPanel")
	_assert_cond(bs.dungeon_map_view.encounter_preview.enter_button.visible, "EncounterPreviewPanel must show Enter Encounter button")

	# Enter Encounter transitions cleanly into the chosen node
	bs.dungeon_map_view.encounter_preview.enter_button.pressed.emit()
	await process_frame
	_assert_cond(not bs.dungeon_map_view.visible, "Entering encounter must close DungeonMapView")
	_assert_cond(pc.current_map.current_node_id == target_node.node_id, "RunProgressionController must advance current_map to the selected node")

	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Stages 5-6 -> verified CompactMapView, expandable DungeonMapView, EncounterPreviewPanel, and live route selection")


func _test_stage7_sanctuary_upgrade_badges_and_multires() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	bs.save_manager.auto_save_enabled = false
	bs.save_manager.reset_meta_profile_in_memory()
	bs.save_manager.soul_shards = 30

	bs.open_hub()
	await process_frame
	_assert_cond(bs.hub_modal.upgrades_tab_button.text.contains("•"), "Sanctuary Altar tab must display affordable upgrade indicator when Shards >= cost")
	_assert_cond(bs.hub_modal.unlocks_tab_button.text.contains("•"), "Sanctuary Smith tab must display affordable unlock indicator when Shards >= cost")
	bs.hub_modal.close_hub()

	# Stage 8: Multi-resolution bounds check across mobile & tablet sizes
	for sz in [Vector2i(360, 640), Vector2i(360, 780), Vector2i(412, 915), Vector2i(768, 1024)]:
		root.size = sz
		await process_frame
		await process_frame
		var cm := bs.compact_map_view.get_global_rect()
		_assert_cond(cm.end.x <= float(sz.x) + 1.0, "CompactMapView must stay within viewport width at %s" % str(sz))

	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Stages 7-8 -> verified Sanctuary affordable upgrade badges and multi-resolution CompactMapView bounds across 4 screen sizes")
