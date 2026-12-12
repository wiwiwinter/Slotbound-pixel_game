class_name CriticalHitEffect
extends Control

signal effect_finished

@onready var burst_poly: Polygon2D = %BurstPoly
@onready var crit_label: Label = %CritLabel

var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func play_crit(target_pos: Vector2) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	position = Vector2(roundf(target_pos.x), roundf(target_pos.y))
	modulate = Color.WHITE

	if crit_label != null:
		crit_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
		crit_label.add_theme_color_override("font_outline_color", UIPalette.ACCENT_CRIMSON_PRESSED)
		crit_label.add_theme_constant_override("outline_size", 4)

	if not is_inside_tree():
		queue_free()
		return

	scale = Vector2(0.55, 0.55)
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2(1.22, 1.22), 0.08) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.08)
	if burst_poly != null:
		_tween.parallel().tween_property(burst_poly, "modulate", Color(1.0, 0.9, 0.5, 0.0), 0.22)
	_tween.tween_interval(0.32)
	_tween.tween_property(self, "position:y", position.y - 12.0, 0.20)
	_tween.parallel().tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.20)
	_tween.tween_callback(_finish)


func _finish() -> void:
	effect_finished.emit()
	queue_free()
