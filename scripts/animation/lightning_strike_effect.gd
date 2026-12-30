class_name LightningStrikeEffect
extends Control

signal impact_reached
signal effect_finished

const LIGHTNING_SHEET := "res://assets/sprites/effects/vfx_lightning_sheet.png"
const SHOCKWAVE_SHEET := "res://assets/sprites/effects/vfx_shockwave_sheet.png"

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


func play_strike(from_pos: Vector2, to_pos: Vector2, is_high_power: bool = false) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	var delta_v := to_pos - from_pos
	var has_dir := delta_v.length_squared() > 1.0
	var dist := maxf(56.0, delta_v.length()) if has_dir else 120.0
	var angle := delta_v.angle() if has_dir else 0.0

	position = Vector2(roundf(from_pos.x), roundf(from_pos.y))
	rotation = angle
	scale = Vector2.ONE
	modulate = Color.WHITE

	if not is_inside_tree():
		queue_free()
		return

	var beam_w := clampf(dist + 26.0, 96.0, 260.0)
	var beam_h := 56.0 if is_high_power else 46.0
	var sz := Vector2(beam_w, beam_h)

	var bolt := PixelVfxSprite.new()
	bolt.position = Vector2(-12.0, -beam_h * 0.5)
	add_child(bolt)
	bolt.stretch_mode = TextureRect.STRETCH_SCALE
	var tint := Color(1.0, 0.98, 0.78, 1.0) if is_high_power else Color(0.90, 0.98, 1.0, 1.0)
	bolt.play_sheet(LIGHTNING_SHEET, 6, 18.0, tint, false, sz, true, false)

	# Additive inner glow pass so the cyan-white beam pops against dark arenas.
	var glow := PixelVfxSprite.new()
	glow.position = bolt.position
	add_child(glow)
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.play_sheet(LIGHTNING_SHEET, 6, 18.0, Color(0.68, 0.94, 1.0, 0.55), false, sz, true, true)

	if is_high_power:
		var bolt2 := PixelVfxSprite.new()
		bolt2.position = Vector2(-12.0, -beam_h * 0.44 - 3.0)
		add_child(bolt2)
		bolt2.stretch_mode = TextureRect.STRETCH_SCALE
		bolt2.play_sheet(LIGHTNING_SHEET, 6, 16.0, Color(0.75, 0.95, 1.0, 0.85), false, Vector2(beam_w, beam_h * 0.88), true, true)

		# Horizontal elliptical ground shockwave anchored under target feet.
		var shock_sz := Vector2(76, 38)
		var shock := PixelVfxSprite.new()
		var local_foot := Vector2(dist, 0.0) + Vector2(0.0, 14.0).rotated(-angle)
		shock.position = local_foot - shock_sz * 0.5
		shock.rotation = -angle
		add_child(shock)
		shock.play_sheet(SHOCKWAVE_SHEET, 6, 16.0, Color(0.72, 0.95, 1.0, 1.0), false, shock_sz, true, true)

	_tween = create_tween()
	_tween.tween_interval(0.06)
	_tween.tween_callback(func() -> void: impact_reached.emit())
	_tween.tween_interval(0.30)
	_tween.tween_callback(_finish)


func _finish() -> void:
	effect_finished.emit()
	queue_free()
