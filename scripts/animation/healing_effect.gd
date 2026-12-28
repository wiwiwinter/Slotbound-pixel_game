class_name HealingEffect
extends Control

signal effect_finished

const HEAL_SHEET := "res://assets/sprites/effects/vfx_heal_sheet.png"
const SHIELD_SHEET := "res://assets/sprites/effects/vfx_shield_sheet.png"
const CURSE_SHEET := "res://assets/sprites/effects/vfx_skull_curse_sheet.png"

@onready var aura_ring: ColorRect = %AuraRing
@onready var particles_root: Node2D = %ParticlesRoot

var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if aura_ring != null:
		aura_ring.visible = false


func play_heal(center_pos: Vector2) -> void:
	_play_pixel_sheet(center_pos, HEAL_SHEET, 5, 14.0, Color.WHITE, Vector2(64, 64))


func play_shield(center_pos: Vector2) -> void:
	_play_pixel_sheet(center_pos, SHIELD_SHEET, 5, 15.0, Color.WHITE, Vector2(66, 66))


func play_curse(center_pos: Vector2, tint: Color = Color.WHITE) -> void:
	_play_pixel_sheet(center_pos, CURSE_SHEET, 5, 14.0, tint, Vector2(64, 64))


func _play_pixel_sheet(
	center_pos: Vector2,
	sheet_path: String,
	frames: int,
	fps: float,
	tint: Color,
	sz: Vector2
) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	position = Vector2(roundf(center_pos.x), roundf(center_pos.y))
	modulate = Color.WHITE

	if not is_inside_tree():
		queue_free()
		return

	var spr := PixelVfxSprite.new()
	spr.position = -sz * 0.5
	add_child(spr)
	spr.play_sheet(sheet_path, frames, fps, tint, false, sz, true)

	_tween = create_tween()
	_tween.tween_interval(float(frames) / maxf(4.0, fps) + 0.04)
	_tween.tween_callback(_finish)


func _finish() -> void:
	effect_finished.emit()
	queue_free()
