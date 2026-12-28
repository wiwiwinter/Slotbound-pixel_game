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

	var target := Vector2(roundf(to_pos.x), roundf(to_pos.y))
	var flip := to_pos.x < from_pos.x
	position = target
	scale = Vector2.ONE
	rotation_degrees = 0.0
	modulate = Color.WHITE

	if not is_inside_tree():
		queue_free()
		return

	var tint := Color(1.0, 0.86, 0.34, 1.0) if is_crit else accent_color
	var sz := Vector2(72, 72) if is_crit else Vector2(58, 58)

	var slash1 := PixelVfxSprite.new()
	slash1.position = -sz * 0.5
	add_child(slash1)
	slash1.play_sheet(SLASH_SHEET, 6, 18.0, tint, flip, sz, true)

	if is_crit:
		# X-cross secondary pixel slash on Crits for dramatic 16-bit impact.
		var slash2 := PixelVfxSprite.new()
		slash2.position = -sz * 0.5 + Vector2(2, -2)
		add_child(slash2)
		slash2.play_sheet(SLASH_SHEET, 6, 16.0, Color(1.0, 0.98, 0.85, 1.0), not flip, sz, true)

	_tween = create_tween()
	_tween.tween_interval(0.08)
	_tween.tween_callback(func() -> void: impact_reached.emit())
	_tween.tween_interval(0.28)
	_tween.tween_callback(_finish)


func _finish() -> void:
	effect_finished.emit()
	queue_free()
