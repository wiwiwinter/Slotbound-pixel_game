class_name DungeonMapData
extends RefCounted

var floor_number: int = 1
var total_rows: int = 8
var is_side_area: bool = false
var is_radial: bool = false
var side_area_title: String = ""
var nodes: Dictionary = {} # String node_id -> DungeonMapNode
var rows: Array = [] # Array of Array[String]
var current_node_id: String = ""
var visited_node_ids: Array[String] = []


func get_node(node_id: String) -> DungeonMapNode:
	return nodes.get(node_id) as DungeonMapNode


func get_current_node() -> DungeonMapNode:
	return get_node(current_node_id)


func get_available_nodes() -> Array[DungeonMapNode]:
	var out: Array[DungeonMapNode] = []
	if is_radial:
		for nid in nodes.keys():
			var n: DungeonMapNode = nodes[nid]
			if n != null and n.is_selectable():
				out.append(n)
		return out
	var cur := get_current_node()
	if cur == null:
		return out
	for nid in cur.next_node_ids:
		var child := get_node(nid)
		if child != null and child.is_selectable():
			out.append(child)
	return out


func can_select_node(node_id: String) -> bool:
	var target := get_node(node_id)
	if target == null or not target.is_selectable():
		return false
	if is_radial:
		return true
	var cur := get_current_node()
	if cur == null:
		return false
	return cur.next_node_ids.has(node_id)


func get_min_hops_from_visited(target_node_id: String) -> int:
	if target_node_id.is_empty() or not nodes.has(target_node_id):
		return 99
	if visited_node_ids.has(target_node_id) or target_node_id == current_node_id:
		return 0
	var dist: Dictionary = {}
	var queue: Array[String] = []
	for vid in visited_node_ids:
		if nodes.has(vid) and not dist.has(vid):
			dist[vid] = 0
			queue.append(vid)
	if not current_node_id.is_empty() and nodes.has(current_node_id) and not dist.has(current_node_id):
		dist[current_node_id] = 0
		queue.append(current_node_id)
	var head := 0
	while head < queue.size():
		var cur_id := queue[head]
		head += 1
		var cur_d: int = int(dist[cur_id])
		var cur_n := get_node(cur_id)
		if cur_n == null:
			continue
		for nb_id in cur_n.next_node_ids:
			if not dist.has(nb_id) and nodes.has(nb_id):
				var nd := cur_d + 1
				if nb_id == target_node_id:
					return nd
				dist[nb_id] = nd
				queue.append(nb_id)
	return 99


func to_dict() -> Dictionary:
	var nodes_arr: Array = []
	for nid in nodes.keys():
		var n: DungeonMapNode = nodes[nid]
		nodes_arr.append(n.to_dict())
	return {
		"floor_number": floor_number,
		"total_rows": total_rows,
		"is_side_area": is_side_area,
		"is_radial": is_radial,
		"side_area_title": side_area_title,
		"current_node_id": current_node_id,
		"visited_node_ids": visited_node_ids.duplicate(),
		"rows": rows.duplicate(true),
		"nodes": nodes_arr,
	}


static func from_dict(d: Dictionary) -> DungeonMapData:
	var m := DungeonMapData.new()
	m.floor_number = maxi(1, int(d.get("floor_number", 1)))
	m.total_rows = maxi(2, int(d.get("total_rows", 8)))
	m.is_side_area = bool(d.get("is_side_area", false))
	m.is_radial = bool(d.get("is_radial", false))
	m.side_area_title = String(d.get("side_area_title", ""))
	m.current_node_id = String(d.get("current_node_id", ""))
	var raw_vis: Variant = d.get("visited_node_ids", [])
	if raw_vis is Array:
		for v in raw_vis:
			m.visited_node_ids.append(String(v))
	var raw_rows: Variant = d.get("rows", [])
	if raw_rows is Array:
		m.rows = raw_rows.duplicate(true)
	var raw_nodes: Variant = d.get("nodes", [])
	if raw_nodes is Array:
		for entry in raw_nodes:
			if entry is Dictionary:
				var node := DungeonMapNode.from_dict(entry)
				m.nodes[node.node_id] = node
	return m
