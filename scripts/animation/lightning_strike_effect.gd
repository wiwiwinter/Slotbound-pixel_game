class_name LightningStrikeEffect
extends Control

signal impact_reached
signal effect_finished

const LIGHTNING_SHEET := "res://assets/sprites/effects/vfx_lightning_sheet.png"

@onready var main_bolt: Line2D = %MainBolt
@onready var core_bolt: Line2D = %CoreBolt
@onready var fork_bolt: Line2D = %ForkBolt
@onready var impact_flash: ColorRect = %ImpactFlash
@onready var sparks_root: Node2D = %SparksRoot

var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if main_bolt != null:
		main_bolt.visible = false
	if core_bolt != null:
		core_bolt.visible = false
	if fork_bolt != null:
		fork_bolt.visible = false
	if impact_flash != null:
		impact_flash.visible = false


func play_strike(_from_pos: Vector2, to_pos: Vector2, is_high_power: bool = false) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	position = Vector2.ZERO
	modulate = Color.WHITE

	if not is_inside_tree():
		queue_free()
		return

	var sz := Vector2(68, 128) if is_high_power else Vector2(54, 108)
	var bolt := PixelVfxSprite.new()
	# Anchor bottom of the lightning bolt onto the target's feet/center.
	bolt.position = Vector2(roundf(to_pos.x - sz.x * 0.5), roundf(to_pos.y - sz.y * 0.82))
	add_child(bolt)
	var tint := Color(1.0, 0.98, 0.72, 1.0) if is_high_power else Color(0.90, 0.97, 1.0, 1.0)
	bolt.play_sheet(LIGHTNING_SHEET, 5, 16.0, tint, false, sz, true)

	if is_high_power:
		var bolt2 := PixelVfxSprite.new()
		bolt2.position = bolt.position + Vector2(12, -4)
		add_child(bolt2)
		bolt2.play_sheet(LIGHTNING_SHEET, 5, 14.0, Color(0.75, 0.94, 1.0, 0.92), true, sz * 0.88, true)

	_tween = create_tween()
	_tween.tween_interval(0.06)
	_tween.tween_callback(func() -> void: impact_reached.emit())
	_tween.tween_interval(0.30)
	_tween.tween_callback(_finish)


func _finish() -> void:
	effect_finished.emit()
	queue_free()
