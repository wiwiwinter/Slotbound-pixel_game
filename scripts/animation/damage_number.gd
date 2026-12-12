class_name DamageNumber
extends Control

enum Style { NORMAL, CRITICAL, HEAL, BLOCK, STATUS, GOLD }

@onready var text_label: Label = %TextLabel

var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func launch(
	label_text: String,
	origin_pos: Vector2,
	style: Style = Style.NORMAL,
	lane_index: int = 0
) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	var stagger_y := -float(lane_index) * 14.0
	var stagger_x := float((lane_index % 2) * 2 - 1) * float(lane_index) * 4.0
	position = Vector2(roundf(origin_pos.x + stagger_x - 56.0), roundf(origin_pos.y + stagger_y - 10.0))
	scale = Vector2.ONE
	modulate = Color.WHITE

	if text_label != null:
		text_label.text = label_text
		_apply_style(style)

	if not is_inside_tree():
		queue_free()
		return

	var pop_scale := Vector2(1.32, 1.32) if style == Style.CRITICAL else Vector2(1.12, 1.12)
	var float_dist := 24.0 if style == Style.CRITICAL else 18.0
	var hold_time := 0.52 if style == Style.CRITICAL else 0.40

	pivot_offset = Vector2(56.0, 10.0)
	scale = Vector2(0.75, 0.75)
	_tween = create_tween()
	_tween.tween_property(self, "scale", pop_scale, 0.08) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "position:y", position.y - float_dist * 0.55, 0.14) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.09) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(hold_time)
	_tween.tween_property(self, "position:y", position.y - float_dist, 0.24) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.24)
	_tween.tween_callback(queue_free)


func _apply_style(style: Style) -> void:
	var col := UIPalette.TEXT_PRIMARY
	var font_sz := 11
	match style:
		Style.CRITICAL:
			col = UIPalette.TEXT_GOLD
			font_sz = 13
		Style.HEAL:
			col = Color("#9BE3A8")
			font_sz = 11
		Style.BLOCK:
			col = UIPalette.TEXT_MANA
			font_sz = 10
		Style.STATUS:
			col = UIPalette.TEXT_HP
			font_sz = 10
		Style.GOLD:
			col = UIPalette.TEXT_GOLD
			font_sz = 10
		_:
			col = Color("#FFF4E0")
			font_sz = 11
	text_label.add_theme_font_size_override("font_size", font_sz)
	text_label.add_theme_color_override("font_color", col)
	text_label.add_theme_color_override("font_outline_color", UIPalette.BORDER_IRON_DARK)
	text_label.add_theme_constant_override("outline_size", 3)
