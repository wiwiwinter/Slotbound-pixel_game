class_name DungeonMapManager
extends RefCounted

# Generates connected branching 2D dungeon progression graphs and enforces valid route traversal.

static func generate_floor_map(
	floor_num: int,
	total_rows: int,
	rng: RandomNumberGenerator,
	generator: DungeonGenerator,
	use_default_vanguard: bool = true
) -> DungeonMapData:
	# Circular 3-ring free-roam RPG exploration map (19 interconnected rooms, hidden Boss in outer ring).
	var map := DungeonMapData.new()
	map.floor_number = maxi(1, floor_num)
	map.total_rows = 4 # Rings 0..3
	map.is_radial = true
	map.nodes.clear()
	map.rows.clear()

	const CENTER := Vector2(320.0, 320.0)
	var ring_radii := [0.0, 108.0, 198.0, 274.0]
	var ring_counts := [1, 6, 6, 6]
	var boss_outer_idx := rng.randi_range(0, ring_counts[3] - 1)

	# Build guaranteed rich room pools per ring so every floor has fights, elites, shops, rests, treasure, and mystery.
	var ring1_types: Array = [
		EncounterNodeData.EncounterType.NORMAL,
		EncounterNodeData.EncounterType.NORMAL,
		EncounterNodeData.EncounterType.MERCHANT,
		EncounterNodeData.EncounterType.REST,
		EncounterNodeData.EncounterType.MYSTERY,
		EncounterNodeData.EncounterType.TREASURE,
	]
	var ring2_types: Array = [
		EncounterNodeData.EncounterType.NORMAL,
		EncounterNodeData.EncounterType.ELITE,
		EncounterNodeData.EncounterType.ELITE,
		EncounterNodeData.EncounterType.TREASURE,
		EncounterNodeData.EncounterType.REST if map.floor_number <= 1 else EncounterNodeData.EncounterType.MYSTERY,
		EncounterNodeData.EncounterType.REST,
	]
	var ring3_types: Array = [
		EncounterNodeData.EncounterType.ELITE,
		EncounterNodeData.EncounterType.ELITE,
		EncounterNodeData.EncounterType.TREASURE,
		EncounterNodeData.EncounterType.MERCHANT,
		EncounterNodeData.EncounterType.MYSTERY,
		EncounterNodeData.EncounterType.NORMAL,
	]
	_shuffle_with_rng(ring1_types, rng)
	_shuffle_with_rng(ring2_types, rng)
	_shuffle_with_rng(ring3_types, rng)
	var mid_guardian_placed := false

	for ring_idx in range(4):
		var count: int = int(ring_counts[ring_idx])
		var radius: float = float(ring_radii[ring_idx])
		var row_ids: Array[String] = []
		var angle_offset := (PI / 6.0) if (ring_idx % 2 == 0) else 0.0

		for idx in range(count):
			var nid := "f%d_r%d_l%d" % [map.floor_number, ring_idx, idx]
			var enc: EncounterNodeData
			var stage_scale := clampi(ring_idx * 2 + 1, 1, maxi(4, total_rows))
			if ring_idx == 0:
				enc = generator.create_opening_encounter(
					map.floor_number, maxi(4, total_rows), rng, use_default_vanguard
				)
			elif ring_idx == 3 and idx == boss_outer_idx:
				enc = generator.build_encounter_of_type(
					EncounterNodeData.EncounterType.BOSS, map.floor_number, maxi(4, total_rows), maxi(4, total_rows), rng
				)
			else:
				var et: EncounterNodeData.EncounterType
				if ring_idx == 1:
					et = ring1_types[idx % ring1_types.size()]
				elif ring_idx == 2:
					et = ring2_types[idx % ring2_types.size()]
				else:
					et = ring3_types[idx % ring3_types.size()]
				enc = generator.build_encounter_of_type(
					et, map.floor_number, stage_scale, maxi(4, total_rows), rng
				)
				if ring_idx == 2 and et == EncounterNodeData.EncounterType.ELITE and not mid_guardian_placed:
					enc.subtitle = "Mid-Floor Guardian"
					mid_guardian_placed = true

			var pos := CENTER
			if ring_idx > 0:
				var ang := angle_offset + (TAU * float(idx) / float(count)) + rng.randf_range(-0.12, 0.12)
				var rad := radius + rng.randf_range(-10.0, 10.0)
				pos = Vector2(
					floorf(clampf(CENTER.x + cos(ang) * rad, 44.0, 596.0)),
					floorf(clampf(CENTER.y + sin(ang) * rad, 44.0, 596.0))
				)

			var node := DungeonMapNode.new()
			node.node_id = nid
			node.row = ring_idx
			node.lane = idx
			node.ring = ring_idx
			node.map_pos = pos
			node.encounter_type = enc.encounter_type
			node.title = enc.title
			node.subtitle = enc.subtitle
			node.encounter_data = enc
			node.is_special = (enc.encounter_type == EncounterNodeData.EncounterType.MYSTERY)
			node.state = DungeonMapNode.NodeState.CURRENT if ring_idx == 0 else DungeonMapNode.NodeState.LOCKED

			map.nodes[nid] = node
			row_ids.append(nid)

		map.rows.append(row_ids)

	# Wire bidirectional labyrinthine spokes & ring trails so every room is reachable with genuine choices.
	var center_node := map.get_node(String(map.rows[0][0]))
	var r1: Array = map.rows[1]
	var r2: Array = map.rows[2]
	var r3: Array = map.rows[3]

	# Center connects to 4 spokes in Ring 1 (creating N/E/S/W exploration directions)
	var start_spokes := [0, 1, 2, 3, 4, 5]
	_shuffle_with_rng(start_spokes, rng)
	for s_i in range(4):
		_link_bidirectional(map, center_node.node_id, String(r1[int(start_spokes[s_i])]))

	# Ring 1 chords (leave 1-2 gaps for labyrinth feel while keeping all 6 Ring 1 nodes connected)
	for i in range(r1.size()):
		if i != 2 or rng.randf() < 0.45:
			_link_bidirectional(map, String(r1[i]), String(r1[(i + 1) % r1.size()]))

	# Ring 1 -> Ring 2 spokes + Ring 2 partial chords
	for i in range(r2.size()):
		_link_bidirectional(map, String(r1[i]), String(r2[i]))
		if rng.randf() < 0.55:
			_link_bidirectional(map, String(r1[(i + 1) % r1.size()]), String(r2[i]))
		if rng.randf() < 0.50:
			_link_bidirectional(map, String(r2[i]), String(r2[(i + 1) % r2.size()]))

	# Ring 2 -> Ring 3 frontier paths (some dead-end treasure/elite alcoves, Boss tucked on outer ring!)
	for i in range(r3.size()):
		_link_bidirectional(map, String(r2[i]), String(r3[i]))
		if rng.randf() < 0.35:
			_link_bidirectional(map, String(r2[(i + r2.size() - 1) % r2.size()]), String(r3[i]))

	# Guarantee all Ring 1 nodes are reachable from Center
	for i in range(r1.size()):
		if map.get_min_hops_from_visited(String(r1[i])) >= 99:
			_link_bidirectional(map, center_node.node_id, String(r1[i]))

	map.current_node_id = center_node.node_id
	map.visited_node_ids = [center_node.node_id]
	_refresh_available_children(map)
	return map


static func _shuffle_with_rng(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


static func _link_bidirectional(map: DungeonMapData, a_id: String, b_id: String) -> void:
	var a := map.get_node(a_id)
	var b := map.get_node(b_id)
	if a == null or b == null or a_id == b_id:
		return
	if not a.next_node_ids.has(b_id):
		a.next_node_ids.append(b_id)
	if not b.next_node_ids.has(a_id):
		b.next_node_ids.append(a_id)


static func generate_side_area_map(
	floor_num: int,
	rng: RandomNumberGenerator,
	generator: DungeonGenerator
) -> DungeonMapData:
	var map := DungeonMapData.new()
	map.floor_number = maxi(1, floor_num)
	map.total_rows = 3
	map.is_side_area = true
	map.side_area_title = "Hidden Relic Vault"
	map.nodes.clear()
	map.rows.clear()

	# Row 0: Vault Entrance (Normal skirmish)
	var enc0 := generator.build_encounter_of_type(
		EncounterNodeData.EncounterType.NORMAL, map.floor_number, 2, 3, rng
	)
	enc0.subtitle = "Side Vault Entrance"
	var n0 := DungeonMapNode.new()
	n0.node_id = "side_f%d_r0_l0" % map.floor_number
	n0.row = 0
	n0.lane = 0
	n0.encounter_type = enc0.encounter_type
	n0.title = enc0.title
	n0.subtitle = enc0.subtitle
	n0.encounter_data = enc0
	n0.state = DungeonMapNode.NodeState.CURRENT
	map.nodes[n0.node_id] = n0
	map.rows.append([n0.node_id])

	# Row 1: Branching Vault Choice (Lane 0: Elite Guardian, Lane 1: Treasure Alcove)
	var row1_ids: Array[String] = []
	var enc1a := generator.build_encounter_of_type(
		EncounterNodeData.EncounterType.ELITE, map.floor_number, 3, 3, rng
	)
	enc1a.subtitle = "Side Vault Guardian"
	var n1a := DungeonMapNode.new()
	n1a.node_id = "side_f%d_r1_l0" % map.floor_number
	n1a.row = 1
	n1a.lane = 0
	n1a.encounter_type = enc1a.encounter_type
	n1a.title = enc1a.title
	n1a.subtitle = enc1a.subtitle
	n1a.encounter_data = enc1a
	n1a.state = DungeonMapNode.NodeState.LOCKED
	map.nodes[n1a.node_id] = n1a
	row1_ids.append(n1a.node_id)

	var enc1b := generator.build_encounter_of_type(
		EncounterNodeData.EncounterType.TREASURE, map.floor_number, 3, 3, rng
	)
	enc1b.title = "Gilded Alcove"
	enc1b.subtitle = "Side Vault Cache"
	var n1b := DungeonMapNode.new()
	n1b.node_id = "side_f%d_r1_l1" % map.floor_number
	n1b.row = 1
	n1b.lane = 1
	n1b.encounter_type = enc1b.encounter_type
	n1b.title = enc1b.title
	n1b.subtitle = enc1b.subtitle
	n1b.encounter_data = enc1b
	n1b.state = DungeonMapNode.NodeState.LOCKED
	map.nodes[n1b.node_id] = n1b
	row1_ids.append(n1b.node_id)
	map.rows.append(row1_ids)

	# Row 2: Relic Sanctum (Guaranteed Relic Reward!)
	var enc2 := EncounterNodeData.new()
	enc2.floor_number = map.floor_number
	enc2.stage_index = 3
	enc2.total_stages = 3
	enc2.encounter_type = EncounterNodeData.EncounterType.MYSTERY
	enc2.event_variant = &"side_relic_sanctum"
	enc2.title = "Relic Sanctum"
	enc2.subtitle = "Guaranteed Relic Reward"
	enc2.event_sprite = generator._event_sprites.get(EncounterNodeData.EncounterType.TREASURE)
	var n2 := DungeonMapNode.new()
	n2.node_id = "side_f%d_r2_l0" % map.floor_number
	n2.row = 2
	n2.lane = 0
	n2.encounter_type = enc2.encounter_type
	n2.title = enc2.title
	n2.subtitle = enc2.subtitle
	n2.encounter_data = enc2
	n2.is_special = true
	n2.state = DungeonMapNode.NodeState.LOCKED
	map.nodes[n2.node_id] = n2
	map.rows.append([n2.node_id])

	# Connect Room 0 -> both Room 1 branches -> Room 2 Relic Sanctum
	var conn: Dictionary = {}
	_link(n0, n1a.node_id, conn)
	_link(n0, n1b.node_id, conn)
	_link(n1a, n2.node_id, conn)
	_link(n1b, n2.node_id, conn)

	map.current_node_id = n0.node_id
	map.visited_node_ids = [n0.node_id]
	_refresh_available_children(map)
	return map


static func advance_to_node(map: DungeonMapData, target_node_id: String) -> DungeonMapNode:
	if map == null or not map.can_select_node(target_node_id):
		return null

	var prev := map.get_current_node()
	var target := map.get_node(target_node_id)
	if prev != null:
		prev.state = DungeonMapNode.NodeState.COMPLETED
		# In linear/side-area maps, lock unchosen siblings; in radial free-roam maps, keep branches open for backtracking!
		if not map.is_radial and target.row < map.rows.size():
			for sib_id in map.rows[target.row]:
				var sib := map.get_node(String(sib_id))
				if sib != null and sib.node_id != target_node_id and sib.state != DungeonMapNode.NodeState.COMPLETED:
					sib.state = DungeonMapNode.NodeState.LOCKED

	target.state = DungeonMapNode.NodeState.CURRENT
	map.current_node_id = target.node_id
	if not map.visited_node_ids.has(target.node_id):
		map.visited_node_ids.append(target.node_id)

	_refresh_available_children(map)
	return target


static func rebuild_missing_encounters(
	map: DungeonMapData,
	rng: RandomNumberGenerator,
	generator: DungeonGenerator
) -> void:
	if map == null or generator == null:
		return
	for nid in map.nodes.keys():
		var node: DungeonMapNode = map.nodes[nid]
		if node.encounter_data == null:
			var stage_idx := node.row + 1
			var exact_enemy := generator.find_enemy_by_unit_id(node.enemy_unit_id)
			if exact_enemy != null and (
				node.encounter_type == EncounterNodeData.EncounterType.NORMAL
				or node.encounter_type == EncounterNodeData.EncounterType.ELITE
				or node.encounter_type == EncounterNodeData.EncounterType.BOSS
			):
				var enc := EncounterNodeData.new()
				enc.floor_number = maxi(1, map.floor_number)
				enc.stage_index = stage_idx
				enc.total_stages = maxi(2, map.total_rows)
				enc.encounter_type = node.encounter_type
				var scale := (
					1.0 + float(maxi(0, enc.floor_number - 1)) * 0.40
					if node.encounter_type == EncounterNodeData.EncounterType.BOSS
					else DungeonGenerator.compute_difficulty_multiplier(enc.floor_number, stage_idx)
				)
				enc.difficulty_scale = scale
				enc.enemy_stats = generator._scale_enemy_stats(exact_enemy, scale)
				enc.title = enc.enemy_stats.display_name
				enc.subtitle = node.subtitle if not node.subtitle.is_empty() else "Skirmish"
				var base_g := roundi(float(exact_enemy.gold_bounty_min + exact_enemy.gold_bounty_max) * 0.5)
				var f_mult := 0.30 if node.encounter_type == EncounterNodeData.EncounterType.BOSS else 0.25
				enc.gold_reward = roundi(float(base_g) * (1.0 + float(enc.floor_number - 1) * f_mult))
				node.encounter_data = enc
			elif node.encounter_type == EncounterNodeData.EncounterType.MYSTERY and not node.event_variant.is_empty():
				var enc := EncounterNodeData.new()
				enc.floor_number = maxi(1, map.floor_number)
				enc.stage_index = stage_idx
				enc.total_stages = maxi(2, map.total_rows)
				enc.encounter_type = node.encounter_type
				var ev := StringName(node.event_variant)
				enc.event_variant = ev if EncounterNodeData.MYSTERY_VARIANT_INFO.has(ev) else &"bone_dealer"
				var v_info: Dictionary = EncounterNodeData.MYSTERY_VARIANT_INFO[enc.event_variant]
				enc.title = String(v_info["title"])
				enc.subtitle = String(v_info["subtitle"])
				enc.event_sprite = generator.get_mystery_event_sprite(enc.event_variant)
				node.encounter_data = enc
			else:
				node.encounter_data = generator.build_encounter_of_type(
					node.encounter_type, map.floor_number, stage_idx, map.total_rows, rng
				)
				if not node.title.is_empty():
					node.encounter_data.title = node.title


static func _refresh_available_children(map: DungeonMapData) -> void:
	if map.is_radial:
		var origins: Array[String] = map.visited_node_ids.duplicate()
		if not map.current_node_id.is_empty() and not origins.has(map.current_node_id):
			origins.append(map.current_node_id)
		for oid in origins:
			var origin := map.get_node(oid)
			if origin == null:
				continue
			for nid in origin.next_node_ids:
				var child := map.get_node(nid)
				if child != null and child.state == DungeonMapNode.NodeState.LOCKED:
					child.state = DungeonMapNode.NodeState.SPECIAL if child.is_special else DungeonMapNode.NodeState.AVAILABLE
		return
	var cur := map.get_current_node()
	if cur == null:
		return
	for nid in cur.next_node_ids:
		var child := map.get_node(nid)
		if child != null and child.state == DungeonMapNode.NodeState.LOCKED:
			child.state = DungeonMapNode.NodeState.SPECIAL if child.is_special else DungeonMapNode.NodeState.AVAILABLE


static func _link(parent_node: DungeonMapNode, child_id: String, connected_set: Dictionary) -> void:
	if not parent_node.next_node_ids.has(child_id):
		parent_node.next_node_ids.append(child_id)
	connected_set[child_id] = true


static func _lanes_for_row(row_idx: int, total_rows: int, rng: RandomNumberGenerator) -> int:
	if row_idx == 0 or row_idx == total_rows - 1:
		return 1
	if row_idx == total_rows - 2:
		return 2
	return 3 if rng.randf() < 0.55 else 2


static func _pick_branch_type(
	floor_num: int,
	stage_idx: int,
	lane: int,
	used_types: Array[int],
	rng: RandomNumberGenerator
) -> EncounterNodeData.EncounterType:
	# Encourage distinct strategic routes across lanes (Combat / Risk / Support / Mystery).
	# Rest nodes are weighted higher on Floor 1 and leaner on Floor 3+.
	var pool: Array = [
		EncounterNodeData.EncounterType.NORMAL,
		EncounterNodeData.EncounterType.TREASURE,
		EncounterNodeData.EncounterType.MERCHANT,
		EncounterNodeData.EncounterType.MYSTERY,
	]
	if floor_num <= 1:
		pool.append(EncounterNodeData.EncounterType.REST)
		pool.append(EncounterNodeData.EncounterType.REST)
	elif floor_num == 2 or rng.randf() < 0.45:
		pool.append(EncounterNodeData.EncounterType.REST)
	if stage_idx >= 3:
		pool.append(EncounterNodeData.EncounterType.ELITE)

	var candidates: Array = []
	for et in pool:
		if not used_types.has(int(et)):
			candidates.append(et)
	if candidates.is_empty():
		candidates = pool

	# Keep at least one combat lane on early/mid rows so routes feel adventurous.
	if lane == 0 and rng.randf() < 0.55:
		return EncounterNodeData.EncounterType.ELITE if (stage_idx >= 3 and rng.randf() < 0.35) else EncounterNodeData.EncounterType.NORMAL
	return candidates[rng.randi_range(0, candidates.size() - 1)]
