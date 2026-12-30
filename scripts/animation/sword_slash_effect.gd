class_name SwordSlashEffect
extends Control

signal impact_reached
signal effect_finished

const SLASH_SHEET := "res://assets/sprites/effects/vfx_slash_sheet.png"

@onready var outer_arc: Polygon2D = %OuterArc
@onready var core_arc: Polygon2D = %CoreArc
@onready var flash_core: ColorRect = %FlashCore
@onready var sparks_root: Node2D = %SparksRoot

var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Hide legacy vector polygons so crisp pixel-art sprite sheets drive the visual.
	if outer_arc != null:
		outer_arc.visible = false
	if core_arc != null:
		core_arc.visible = false
	if flash_core != null:
		flash_core.visible = false


func play_slash(
	from_pos: Vector2,
	to_pos: Vector2,
	is_crit: bool = false,
	accent_color: Color = Color(0.95, 0.96, 1.0, 1.0)
) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	var delta_v := to_pos - from_pos
	var has_dir := delta_v.length_squared() > 1.0
	var dir := delta_v.normalized() if has_dir else Vector2.RIGHT
	var anchor := to_pos - dir * 8.0
	position = Vector2(roundf(anchor.x), roundf(anchor.y))
	rotation = dir.angle()
	scale = Vector2(1.0, -1.0 if dir.x < 0.0 else 1.0)
	modulate = Color.WHITE

	if not is_inside_tree():
		queue_free()
		return

	var tint := Color(1.0, 0.88, 0.42, 1.0) if is_crit else accent_color
	var sz := Vector2(76, 76) if is_crit else Vector2(64, 64)

	# Primary opaque crescent slash preserves the #140F1C dark inner cutout for bold contrast.
	var slash1 := PixelVfxSprite.new()
	slash1.position = -sz * 0.5
	add_child(slash1)
	slash1.play_sheet(SLASH_SHEET, 6, 18.0, tint, false, sz, true, false)

	# Additive gleam overlay boosts the hot core along the strike vector.
	var gleam := PixelVfxSprite.new()
	gleam.position = -sz * 0.5
	add_child(gleam)
	gleam.play_sheet(SLASH_SHEET, 6, 18.0, Color(tint.r, tint.g, tint.b, 0.42), false, sz, true, true)

	if is_crit:
		# X-cross secondary additive pixel slash on Crits for dramatic 16-bit impact.
		var slash2 := PixelVfxSprite.new()
		slash2.position = -sz * 0.5 + Vector2(2, -2)
		slash2.scale = Vector2(1.0, -1.0)
		add_child(slash2)
		slash2.play_sheet(SLASH_SHEET, 6, 16.0, Color(1.0, 0.98, 0.85, 0.92), false, sz, true, true)

	_tween = create_tween()
	_tween.tween_interval(0.08)
	_tween.tween_callback(func() -> void: impact_reached.emit())
	_tween.tween_interval(0.28)
	_tween.tween_callback(_finish)


func _finish() -> void:
	effect_finished.emit()
	queue_free()
