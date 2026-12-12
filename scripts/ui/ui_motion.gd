class_name UIMotion
extends RefCounted

# Short open transitions for modal cards and highlights: responsive without delaying gameplay.
const OPEN_TIME := 0.14


static func pop_in(card: Control) -> void:
	if card == null or not card.is_inside_tree():
		return
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.94, 0.94)
	card.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tw := card.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2.ONE, OPEN_TIME)
	tw.parallel().tween_property(card, "modulate", Color.WHITE, OPEN_TIME)


static func slide_fade_in(card: Control, offset_y: float = 8.0) -> void:
	if card == null or not card.is_inside_tree():
		return
	var target_pos := card.position
	card.position = target_pos + Vector2(0.0, offset_y)
	card.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tw := card.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "position", target_pos, OPEN_TIME)
	tw.parallel().tween_property(card, "modulate", Color.WHITE, OPEN_TIME)


static func flash_highlight(node: CanvasItem, tint: Color = Color(1.3, 1.2, 0.9, 1.0), duration: float = 0.18) -> void:
	if node == null or not node.is_inside_tree():
		return
	node.modulate = tint
	var tw := node.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "modulate", Color.WHITE, duration)
