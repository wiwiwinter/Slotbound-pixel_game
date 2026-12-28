class_name CriticalHitEffect
extends Control

signal effect_finished

const CRIT_SHEET := "res://assets/sprites/effects/vfx_crit_burst_sheet.png"

@onready var burst_poly: Polygon2D = %BurstPoly
@onready var crit_label: Label = %CritLabel

var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if burst_poly != null:
		burst_poly.visible = false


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

	var burst := PixelVfxSprite.new()
	var sz := Vector2(72, 72)
	burst.position = -sz * 0.5
	add_child(burst)
	move_child(burst, 0)
	burst.play_sheet(CRIT_SHEET, 5, 16.0, Color.WHITE, false, sz, true)

	scale = Vector2(0.75, 0.75)
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2(1.15, 1.15), 0.07) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.06)
	_tween.tween_interval(0.26)
	_tween.tween_property(self, "position:y", position.y - 10.0, 0.16)
	_tween.parallel().tween_property(self, "modulate:a", 0.0, 0.16)
	_tween.tween_callback(_finish)


func _finish() -> void:
	effect_finished.emit()
	queue_free()
