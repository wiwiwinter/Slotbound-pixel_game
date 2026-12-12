class_name HealingEffect
extends Control

signal effect_finished

@onready var aura_ring: ColorRect = %AuraRing
@onready var particles_root: Node2D = %ParticlesRoot

var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func play_heal(center_pos: Vector2) -> void:
	_play_aura(center_pos, Color("#9BE3A8"), Color(0.55, 1.0, 0.65, 0.45), true)


func play_shield(center_pos: Vector2) -> void:
	_play_aura(center_pos, UIPalette.TEXT_MANA, Color(0.45, 0.78, 1.0, 0.50), false)


func _play_aura(center_pos: Vector2, spark_color: Color, ring_color: Color, rise_up: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	position = Vector2(roundf(center_pos.x), roundf(center_pos.y))
	modulate = Color.WHITE
	if aura_ring != null:
		aura_ring.color = ring_color
		aura_ring.scale = Vector2(0.75, 0.75)

	if not is_inside_tree():
		queue_free()
		return

	if particles_root != null:
		for idx in range(8):
			var p := ColorRect.new()
			p.size = Vector2(4.0, 4.0) if idx % 2 == 0 else Vector2(3.0, 3.0)
			p.color = spark_color if idx % 2 == 0 else UIPalette.TEXT_GOLD
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var start_x := -20.0 + float(idx) * 5.5
			var start_y := 12.0 if rise_up else (-14.0 + float(idx % 4) * 9.0)
			p.position = Vector2(start_x, start_y)
			particles_root.add_child(p)

			var target := (
				Vector2(start_x + (3.0 if idx % 2 == 0 else -3.0), start_y - 30.0)
				if rise_up
				else Vector2(start_x * 1.45, start_y * 1.25)
			)
			var ptw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			ptw.tween_property(p, "position", target, 0.34)
			ptw.parallel().tween_property(p, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.34)

	_tween = create_tween()
	if aura_ring != null:
		_tween.tween_property(aura_ring, "scale", Vector2(1.25, 1.25), 0.16) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(aura_ring, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.32)
	else:
		_tween.tween_interval(0.32)
	_tween.tween_callback(_finish)


func _finish() -> void:
	effect_finished.emit()
	queue_free()
