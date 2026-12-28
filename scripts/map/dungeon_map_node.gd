class_name DungeonMapNode
extends RefCounted

enum NodeState { LOCKED, AVAILABLE, CURRENT, COMPLETED, SPECIAL }

var node_id: String = ""
var row: int = 0
var lane: int = 0
var ring: int = 0
var map_pos: Vector2 = Vector2.ZERO
var encounter_type: EncounterNodeData.EncounterType = EncounterNodeData.EncounterType.NORMAL
var title: String = ""
var subtitle: String = ""
var encounter_data: EncounterNodeData = null
var enemy_unit_id: String = ""
var event_variant: String = ""
var next_node_ids: Array[String] = []
var state: NodeState = NodeState.LOCKED
var is_special: bool = false


func is_selectable() -> bool:
	return state == NodeState.AVAILABLE or state == NodeState.SPECIAL


func to_dict() -> Dictionary:
	var uid := enemy_unit_id
	var evar := event_variant
	if encounter_data != null:
		if uid.is_empty() and encounter_data.enemy_stats != null:
			uid = String(encounter_data.enemy_stats.unit_id)
		if evar.is_empty() and encounter_data.encounter_type == EncounterNodeData.EncounterType.MYSTERY:
			evar = String(encounter_data.event_variant)
	return {
		"node_id": node_id,
		"row": row,
		"lane": lane,
		"ring": ring,
		"map_x": map_pos.x,
		"map_y": map_pos.y,
		"encounter_type": int(encounter_type),
		"title": title,
		"subtitle": subtitle,
		"enemy_unit_id": uid,
		"event_variant": evar,
		"next_node_ids": next_node_ids.duplicate(),
		"state": int(state),
		"is_special": is_special,
	}


static func from_dict(d: Dictionary) -> DungeonMapNode:
	var n := DungeonMapNode.new()
	n.node_id = String(d.get("node_id", ""))
	n.row = int(d.get("row", 0))
	n.lane = int(d.get("lane", 0))
	n.ring = int(d.get("ring", 0))
	n.map_pos = Vector2(float(d.get("map_x", 0.0)), float(d.get("map_y", 0.0)))
	n.encounter_type = int(d.get("encounter_type", 0)) as EncounterNodeData.EncounterType
	n.title = String(d.get("title", ""))
	n.subtitle = String(d.get("subtitle", ""))
	n.enemy_unit_id = String(d.get("enemy_unit_id", ""))
	n.event_variant = String(d.get("event_variant", ""))
	n.state = int(d.get("state", 0)) as NodeState
	n.is_special = bool(d.get("is_special", false))
	var raw_next: Variant = d.get("next_node_ids", [])
	if raw_next is Array:
		for nid in raw_next:
			n.next_node_ids.append(String(nid))
	return n
