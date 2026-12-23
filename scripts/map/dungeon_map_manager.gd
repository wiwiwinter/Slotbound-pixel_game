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
	var map := DungeonMapData.new()
	map.floor_number = maxi(1, floor_num)
	map.total_rows = maxi(3, total_rows)
	map.nodes.clear()
	map.rows.clear()

	for r in range(map.total_rows):
		var stage_idx := r + 1
		var lane_count := _lanes_for_row(r, map.total_rows, rng)
		var row_ids: Array[String] = []
		var used_types: Array[int] = []

		for lane in range(lane_count):
			var nid := "f%d_r%d_l%d" % [map.floor_number, r, lane]
			var enc: EncounterNodeData
			if r == 0:
				enc = generator.create_opening_encounter(
					map.floor_number, map.total_rows, rng, use_default_vanguard
				)
			elif r == map.total_rows - 1:
				enc = generator.build_encounter_of_type(
					EncounterNodeData.EncounterType.BOSS, map.floor_number, stage_idx, map.total_rows, rng
				)
			elif r == map.total_rows - 2:
				var prep_type := EncounterNodeData.EncounterType.REST if lane == 0 else (
					EncounterNodeData.EncounterType.MERCHANT if lane == 1 else EncounterNodeData.EncounterType.ELITE
				)
				enc = generator.build_encounter_of_type(
					prep_type, map.floor_number, stage_idx, map.total_rows, rng
				)
			else:
				var et := _pick_branch_type(stage_idx, lane, used_types, rng)
				used_types.append(int(et))
				enc = generator.build_encounter_of_type(
					et, map.floor_number, stage_idx, map.total_rows, rng
				)

			var node := DungeonMapNode.new()
			node.node_id = nid
			node.row = r
			node.lane = lane
			node.encounter_type = enc.encounter_type
			node.title = enc.title
			node.subtitle = enc.subtitle
			node.encounter_data = enc
			node.is_special = (enc.encounter_type == EncounterNodeData.EncounterType.MYSTERY)
			node.state = DungeonMapNode.NodeState.CURRENT if r == 0 else DungeonMapNode.NodeState.LOCKED

			map.nodes[nid] = node
			row_ids.append(nid)

		map.rows.append(row_ids)

	# Wire forward branching paths with guaranteed reachability (no dead ends, no orphans).
	for r in range(map.total_rows - 1):
		var cur_row: Array = map.rows[r]
		var next_row: Array = map.rows[r + 1]
		var connected_next: Dictionary = {}

		for i in range(cur_row.size()):
			var cur_node := map.get_node(String(cur_row[i]))
			if cur_node == null:
				continue
			if next_row.size() == 1:
				_link(cur_node, String(next_row[0]), connected_next)
			elif cur_row.size() == 1:
				for nid in next_row:
					_link(cur_node, String(nid), connected_next)
			else:
				# Map lane proportionally to next row + optional adjacent branch
				var primary := clampi(roundi(float(i) * float(next_row.size() - 1) / float(maxi(1, cur_row.size() - 1))), 0, next_row.size() - 1)
				_link(cur_node, String(next_row[primary]), connected_next)
				var alt := clampi(primary + (1 if (i == 0 or rng.randf() < 0.5) else -1), 0, next_row.size() - 1)
				if alt != primary and rng.randf() < 0.65:
					_link(cur_node, String(next_row[alt]), connected_next)

		# Ensure every node in next_row has at least 1 incoming path.
		for j in range(next_row.size()):
			var target_id := String(next_row[j])
			if not connected_next.has(target_id):
				var parent_idx := clampi(j, 0, cur_row.size() - 1)
				var parent_node := map.get_node(String(cur_row[parent_idx]))
				if parent_node != null:
					_link(parent_node, target_id, connected_next)

	# Activate Row 0 as CURRENT and its connected Row 1 targets as AVAILABLE / SPECIAL.
	if not map.rows.is_empty() and not map.rows[0].is_empty():
		var start_id := String(map.rows[0][0])
		map.current_node_id = start_id
		map.visited_node_ids = [start_id]
		_refresh_available_children(map)

	return map


static func advance_to_node(map: DungeonMapData, target_node_id: String) -> DungeonMapNode:
	if map == null or not map.can_select_node(target_node_id):
		return null

	var prev := map.get_current_node()
	var target := map.get_node(target_node_id)
	if prev != null:
		prev.state = DungeonMapNode.NodeState.COMPLETED
		# Lock unchosen siblings in target's row
		if target.row < map.rows.size():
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
				enc.event_sprite = generator._event_sprites.get(node.encounter_type)
				node.encounter_data = enc
			else:
				node.encounter_data = generator.build_encounter_of_type(
					node.encounter_type, map.floor_number, stage_idx, map.total_rows, rng
				)
				if not node.title.is_empty():
					node.encounter_data.title = node.title


static func _refresh_available_children(map: DungeonMapData) -> void:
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
	stage_idx: int,
	lane: int,
	used_types: Array[int],
	rng: RandomNumberGenerator
) -> EncounterNodeData.EncounterType:
	# Encourage distinct strategic routes across lanes (Combat / Risk / Support / Mystery).
	var pool: Array = [
		EncounterNodeData.EncounterType.NORMAL,
		EncounterNodeData.EncounterType.TREASURE,
		EncounterNodeData.EncounterType.MERCHANT,
		EncounterNodeData.EncounterType.REST,
		EncounterNodeData.EncounterType.MYSTERY,
	]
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
