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
	print("=== DEVIL'S GAMBLE v2.6.0 Fog of War Test Suite ===")
	_test_fog_visibility_and_preview()
	_test_save_resume_and_seed_invariance()
	_test_reduced_motion_reveal()
	_test_gameplay_hooks()

	print("=== Fog of War Tests: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _make_map(seed_val: int) -> DungeonMapData:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var gen := DungeonGenerator.new()
	return DungeonMapManager.generate_floor_map(1, 8, rng, gen, false)


func _test_fog_visibility_and_preview() -> void:
	var scene := load("res://scenes/map/dungeon_map.tscn") as PackedScene
	var view := scene.instantiate() as DungeonMapView
	root.add_child(view)

	var map_data := _make_map(4242)
	view.open_map(map_data, true, true)

	# Radial Fog of War: Center (Ring 0) + immediate neighbors (1 hop) revealed; Ring 2 & Ring 3 (including Hidden Boss!) shrouded in fog.
	var boss_node_found: DungeonMapNode = null
	for r in range(map_data.rows.size()):
		for nid in map_data.rows[r]:
			var node := map_data.get_node(String(nid))
			var nv: MapNodeView = view.node_views.get(String(nid))
			_check(nv != null, "MapNodeView exists for %s" % String(nid))
			if node.encounter_type == EncounterNodeData.EncounterType.BOSS:
				boss_node_found = node
			var hops := map_data.get_min_hops_from_visited(String(nid))
			if hops <= 1:
				_check(view.is_node_revealed(node), "Ring %d nearby node %s must be revealed" % [r, String(nid)])
				if nv != null:
					_check(nv.is_revealed, "MapNodeView for nearby node must be revealed")
			else:
				_check(not view.is_node_revealed(node), "Distant node %s (ring %d) must be hidden in fog" % [String(nid), r])
				if nv != null:
					_check(not nv.is_revealed, "MapNodeView for distant node must be hidden")
					_check(nv.tooltip_text.begins_with("Unknown"), "Hidden node tooltip must say Unknown")
	_check(boss_node_found != null and not view.is_node_revealed(boss_node_found), "Hidden Boss on Ring 3 must NOT be spoiled at floor start")

	# Tapping a hidden node shows Unknown preview and still allows entry if can_enter is true.
	var hidden_id := String(map_data.rows[3][0])
	var hidden_node := map_data.get_node(hidden_id)
	view.encounter_preview.show_node(hidden_node, false, false)
	_check(view.encounter_preview.title_label.text == "Unknown Location", "Hidden preview title must be Unknown Location")
	_check(view.encounter_preview.category_label.text == "SHROUDED IN FOG", "Hidden preview category must say SHROUDED IN FOG")
	_check(not view.encounter_preview.enter_button.visible, "Non-selectable hidden node hides Enter button")

	view.encounter_preview.show_node(hidden_node, true, false)
	_check(view.encounter_preview.enter_button.visible and not view.encounter_preview.enter_button.disabled, "Selectable hidden node still allows walking in")

	view.queue_free()


func _test_save_resume_and_seed_invariance() -> void:
	# Same seed generates identical map structure & node ids.
	var m1 := _make_map(77777)
	var m2 := _make_map(77777)
	_check(m1.rows == m2.rows, "Seeded map rows are invariant with Fog of War")
	_check(m1.nodes.size() == m2.nodes.size(), "Seeded map node count is invariant")

	# Advance mid-floor, serialize, deserialize, and confirm fog matches restored position.
	var next_avail := m1.get_available_nodes()
	_check(not next_avail.is_empty(), "Row 1 has available node")
	DungeonMapManager.advance_to_node(m1, next_avail[0].node_id)
	var next_avail2 := m1.get_available_nodes()
	if not next_avail2.is_empty():
		DungeonMapManager.advance_to_node(m1, next_avail2[0].node_id)

	var saved := m1.to_dict()
	var restored := DungeonMapData.from_dict(saved)

	var scene := load("res://scenes/map/dungeon_map.tscn") as PackedScene
	var view := scene.instantiate() as DungeonMapView
	root.add_child(view)
	view.open_map(restored, true, true)

	# Restored radial map preserves visited path and reveals immediate neighbors of visited nodes.
	var restored_cur := restored.get_current_node()
	_check(restored.is_radial and restored_cur != null and view.is_node_revealed(restored_cur), "Restored radial current node must be revealed")
	var far_hidden := false
	for nid in restored.rows[3]:
		var n3 := restored.get_node(String(nid))
		if n3 != null and restored.get_min_hops_from_visited(n3.node_id) > 1:
			far_hidden = not view.is_node_revealed(n3)
			break
	_check(far_hidden, "Distant outer ring nodes must remain fogged after resume")

	view.queue_free()


func _test_reduced_motion_reveal() -> void:
	var prev_rm := UIMotion.reduced_motion
	UIMotion.reduced_motion = true

	var scene := load("res://scenes/map/dungeon_map.tscn") as PackedScene
	var view := scene.instantiate() as DungeonMapView
	root.add_child(view)
	var m := _make_map(1357)
	view.open_map(m, true, true)

	var avail := m.get_available_nodes()
	DungeonMapManager.advance_to_node(m, avail[0].node_id)
	view.refresh_map(m, true)
	var newly_adj: DungeonMapNode = null
	for nb_id in m.get_current_node().next_node_ids:
		var nb := m.get_node(nb_id)
		if nb != null and nb.ring >= 2:
			newly_adj = nb
			break
	_check(newly_adj != null and view.is_node_revealed(newly_adj), "Moving to Ring 1 reveals adjacent Ring 2 node")
	var nv_adj: MapNodeView = view.node_views.get(newly_adj.node_id) if newly_adj != null else null
	_check(nv_adj != null and nv_adj.is_revealed and nv_adj.modulate.a > 0.5, "Reduced motion reveals node immediately without zero-alpha fade")

	UIMotion.reduced_motion = prev_rm
	view.queue_free()


func _test_gameplay_hooks() -> void:
	# 1. Scout's Lantern relic (+1 reveal radius)
	var rcat := RelicCatalog.new()
	var lantern := rcat.get_relic(&"scouts_lantern")
	_check(lantern != null, "RelicCatalog contains scouts_lantern")
	_check(lantern != null and lantern.map_reveal_radius_bonus == 1, "Scout's Lantern grants +1 reveal radius")

	var rm := RelicManager.new()
	root.add_child(rm)
	rm.add_relic(lantern)
	_check(rm.get_map_reveal_radius_bonus() == 1, "RelicManager sums map_reveal_radius_bonus == 1")

	# 2. Map Fragment consumable (+1 reveal row)
	var icat := ItemCatalog.new()
	var frag := icat.get_item(&"map_fragment")
	_check(frag != null, "ItemCatalog contains map_fragment")
	_check(frag != null and frag.use_reveal_map_rows == 1, "Map Fragment has use_reveal_map_rows == 1")
	_check(frag != null and frag.format_stat_summary().contains("Scout +1 Row"), "Map Fragment summary mentions Scout +1 Row")

	# 3. Cartographer Mystery Event
	_check(EncounterNodeData.MYSTERY_VARIANTS.has(&"cartographer"), "MYSTERY_VARIANTS includes cartographer")
	var enc := EncounterNodeData.new()
	enc.encounter_type = EncounterNodeData.EncounterType.MYSTERY
	enc.event_variant = &"cartographer"
	enc.floor_number = 1
	var player := CombatantState.new()
	player.max_hp = 50
	player.current_hp = 50
	player.gold = 50
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var opts := MysteryEventCatalog.build_options(enc, player, icat, rng, rm)
	_check(opts.size() == 3, "Cartographer event offers 3 options (got %d)" % opts.size())
	_check(StringName(opts[0].get("kind", &"")) == &"reveal_floor_map", "Cartographer option 0 is reveal_floor_map")

	# 4. RunProgressionController fog helpers + Unknown Path +10% Gold bonus
	var prog := RunProgressionController.new()
	root.add_child(prog)
	prog.bind_relic_manager(rm)
	prog.current_map = _make_map(8888)
	_check(prog.get_effective_reveal_radius() == 3, "Effective reveal radius = 2 base + 1 Scout's Lantern == 3")
	prog.grant_floor_map_reveal_rows(1)
	_check(prog.get_effective_reveal_radius() == 4, "Map Fragment adds +1 reveal row (effective == 4)")
	prog.reveal_entire_floor_map()
	var outer_node := prog.current_map.get_node(String(prog.current_map.rows[3][0]))
	_check(prog.is_map_node_revealed(outer_node), "reveal_entire_floor_map reveals outer Ring 3")

	# Test +10% gold bonus when entering a fogged node (simulate radius 0).
	prog.floor_map_revealed = false
	prog.floor_bonus_reveal_rows = 0
	prog.base_reveal_radius = 0
	rm.reset_for_new_run()
	var child_node := prog.current_map.get_available_nodes()[0]
	child_node.encounter_data.gold_reward = 20
	_check(not prog.is_map_node_revealed(child_node), "Child node is fogged when effective radius is 0")
	prog.select_map_node(child_node.node_id, player)
	_check(child_node.encounter_data.gold_reward == 22, "Entering a fogged node grants +10%% gold (20 -> 22, got %d)" % child_node.encounter_data.gold_reward)

	prog.queue_free()
	rm.queue_free()
