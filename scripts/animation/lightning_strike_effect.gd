class_name LightningStrikeEffect
extends Control

signal impact_reached
signal effect_finished

@onready var main_bolt: Line2D = %MainBolt
@onready var core_bolt: Line2D = %CoreBolt
@onready var fork_bolt: Line2D = %ForkBolt
@onready var impact_flash: ColorRect = %ImpactFlash
@onready var sparks_root: Node2D = %SparksRoot

var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func play_strike(from_pos: Vector2, to_pos: Vector2, is_high_power: bool = false) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	position = Vector2.ZERO
	modulate = Color.WHITE
	_build_bolt_points(from_pos, to_pos, is_high_power)

	if impact_flash != null:
		impact_flash.position = to_pos - Vector2(18.0, 18.0)
		impact_flash.size = Vector2(36.0, 36.0) if is_high_power else Vector2(26.0, 26.0)
		impact_flash.visible = false

	if not is_inside_tree():
		queue_free()
		return

	_tween = create_tween()
	# Rapid electric flicker -> full bright discharge -> crisp fade.
	modulate = Color(1.0, 1.0, 1.0, 0.25)
	_tween.tween_property(self, "modulate", Color(1.25, 1.30, 1.40, 1.0), 0.045)
	_tween.tween_callback(func() -> void: _on_impact(to_pos, is_high_power))
	_tween.tween_property(self, "modulate", Color(0.75, 0.92, 1.0, 0.70), 0.05)
	_tween.tween_property(self, "modulate", Color(1.30, 1.35, 1.45, 1.0), 0.045)
	_tween.tween_property(self, "modulate", Color(0.55, 0.85, 1.0, 0.0), 0.16)
	_tween.tween_callback(_finish)


func _build_bolt_points(from_pos: Vector2, to_pos: Vector2, is_high_power: bool) -> void:
	var pts := PackedVector2Array()
	var steps := 6
	var offsets := [0.0, -14.0, 12.0, -10.0, 14.0, -6.0, 0.0]
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var p := from_pos.lerp(to_pos, t)
		p.y += offsets[i] * (1.25 if is_high_power else 0.90)
		pts.append(Vector2(roundf(p.x), roundf(p.y)))

	if main_bolt != null:
		main_bolt.points = pts
		main_bolt.width = 7.0 if is_high_power else 5.0
	if core_bolt != null:
		core_bolt.points = pts
		core_bolt.width = 3.0 if is_high_power else 2.0
	if fork_bolt != null:
		fork_bolt.visible = is_high_power
		if is_high_power:
			var sky_start := Vector2(roundf(to_pos.x + 10.0), 8.0)
			var fpts := PackedVector2Array([
				sky_start,
				Vector2(roundf(to_pos.x - 10.0), roundf(to_pos.y * 0.40)),
				Vector2(roundf(to_pos.x + 8.0), roundf(to_pos.y * 0.72)),
				Vector2(roundf(to_pos.x), roundf(to_pos.y)),
			])
			fork_bolt.points = fpts


func _on_impact(to_pos: Vector2, is_high_power: bool) -> void:
	impact_reached.emit()
	if impact_flash != null:
		impact_flash.visible = true
	if sparks_root == null or not is_inside_tree():
		return
	var count := 12 if is_high_power else 7
	for idx in range(count):
		var spark := ColorRect.new()
		var sz := 4.0 if (is_high_power and idx % 2 == 0) else 3.0
		spark.size = Vector2(sz, sz)
		spark.position = to_pos - Vector2(sz * 0.5, sz * 0.5)
		spark.color = Color("#8CCBFF") if idx % 2 == 0 else Color("#E6FAFF")
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sparks_root.add_child(spark)

		var angle := (TAU / float(count)) * float(idx)
		var dist := (28.0 if is_high_power else 18.0) + float(idx % 3) * 5.0
		var target := to_pos + Vector2(cos(angle), sin(angle)) * dist
		var stw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		stw.tween_property(spark, "position", target, 0.18)
		stw.parallel().tween_property(spark, "modulate", Color(0.6, 0.9, 1.0, 0.0), 0.18)


func _finish() -> void:
	effect_finished.emit()
	queue_free()
