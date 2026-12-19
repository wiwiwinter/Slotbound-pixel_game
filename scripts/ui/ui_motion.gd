class_name UIMotion
extends RefCounted

# Short open transitions and tactile UI micro-animations, all honoring reduced_motion.
const OPEN_TIME := 0.14
static var reduced_motion: bool = false


static func pop_in(card: Control) -> void:
	if card == null or not card.is_inside_tree():
		return
	if reduced_motion:
		card.scale = Vector2.ONE
		card.modulate = Color.WHITE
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
	if reduced_motion:
		card.modulate = Color.WHITE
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
	if reduced_motion:
		node.modulate = Color.WHITE
		return
	node.modulate = tint
	var tw := node.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "modulate", Color.WHITE, duration)


static func pop_badge(badge: Control) -> void:
	if badge == null or not badge.is_inside_tree():
		return
	if reduced_motion:
		badge.scale = Vector2.ONE
		return
	badge.pivot_offset = badge.size * 0.5
	badge.scale = Vector2(1.28, 1.28)
	var tw := badge.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(badge, "scale", Vector2.ONE, 0.18)


static func cabinet_kick(node: Control, kick_y: float = 3.0) -> void:
	if node == null or not node.is_inside_tree() or reduced_motion:
		return
	var base_y := node.position.y
	var tw := node.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position:y", base_y + kick_y, 0.06)
	tw.tween_property(node, "position:y", base_y, 0.12)


static func animate_counter(
	label: Label,
	from_val: int,
	to_val: int,
	fmt: String = "%d",
	duration: float = 0.28
) -> void:
	if label == null:
		return
	if reduced_motion or not label.is_inside_tree() or DisplayServer.get_name() == "headless" or from_val == to_val:
		label.text = fmt % to_val
		return
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2(1.20, 1.20)
	var tw := label.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(label):
			label.text = fmt % roundi(v)
	, float(from_val), float(to_val), duration)
	tw.parallel().tween_property(label, "scale", Vector2.ONE, duration)


static func attach_ghost_bar(bar: ProgressBar) -> ProgressBar:
	if bar == null:
		return null
	var existing := bar.get_node_or_null("GhostTrailBar") as ProgressBar
	if existing != null:
		return existing
	var ghost := ProgressBar.new()
	ghost.name = "GhostTrailBar"
	ghost.show_behind_parent = true
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.show_percentage = false
	ghost.set_anchors_preset(Control.PRESET_FULL_RECT)
	ghost.max_value = bar.max_value
	ghost.value = bar.value
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#FFF1A8")
	ghost.add_theme_stylebox_override("background", bg)
	ghost.add_theme_stylebox_override("fill", fill)
	bar.add_child(ghost)
	return ghost


static func update_ghost_bar(ghost: ProgressBar, target_val: float, max_val: float) -> void:
	if ghost == null:
		return
	ghost.max_value = maxf(1.0, max_val)
	if reduced_motion or not ghost.is_inside_tree() or target_val >= ghost.value:
		ghost.value = target_val
		return
	var tw := ghost.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.14)
	tw.tween_property(ghost, "value", target_val, 0.34)


static func attach_rarity_shimmer(card: Control, rarity: int) -> void:
	if card == null or rarity < 2 or reduced_motion or not card.is_inside_tree():
		return
	var peak := Color(1.08, 1.12, 1.18, 1.0) if rarity == 2 else (Color(1.14, 1.05, 1.20, 1.0) if rarity == 3 else Color(1.22, 1.16, 0.94, 1.0))
	var tw := card.create_tween().set_loops()
	tw.tween_property(card, "modulate", peak, 0.85)
	tw.tween_property(card, "modulate", Color.WHITE, 0.85)
