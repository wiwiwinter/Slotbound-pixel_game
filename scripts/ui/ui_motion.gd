class_name UIMotion
extends RefCounted

# Short open transition for modal cards: fade plus slight scale so panels feel placed, not popped.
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
