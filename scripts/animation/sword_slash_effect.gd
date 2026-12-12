class_name SwordSlashEffect
extends Control

signal impact_reached
signal effect_finished

@onready var outer_arc: Polygon2D = %OuterArc
@onready var core_arc: Polygon2D = %CoreArc
@onready var flash_core: ColorRect = %FlashCore
@onready var sparks_root: Node2D = %SparksRoot

var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func play_slash(
	from_pos: Vector2,
	to_pos: Vector2,
	is_crit: bool = false,
	accent_color: Color = Color(0.95, 0.96, 1.0, 1.0)
) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	position = _snap2(from_pos)
	scale = Vector2(0.8, 0.8) if not is_crit else Vector2(1.1, 1.1)
	rotation_degrees = -28.0
	modulate = Color.WHITE

	if outer_arc != null:
		outer_arc.antialiased = false
		outer_arc.color = Color(1.0, 0.78, 0.25, 0.98) if is_crit else accent_color
	if core_arc != null:
		core_arc.antialiased = false
		core_arc.color = Color(1.0, 0.98, 0.90, 1.0)
	if flash_core != null:
		flash_core.visible = false

	if not is_inside_tree():
		queue_free()
		return

	# Authentic 3-step quantized pixel-art slash travel (crisp 16-bit frame snaps, no smooth glide).
	var mid_pos := _snap2(from_pos.lerp(to_pos, 0.52) + Vector2(0.0, -4.0))
	var end_pos := _snap2(to_pos)
	var peak_scale := Vector2(1.4, 1.3) if is_crit else Vector2(1.15, 1.05)

	_tween = create_tween()
	_tween.tween_callback(func() -> void: _spawn_pixel_trail_chunk(is_crit))
	_tween.tween_interval(0.035)
	_tween.tween_callback(func() -> void:
		position = mid_pos
		rotation_degrees = 0.0
		scale = peak_scale * 0.92
		_spawn_pixel_trail_chunk(is_crit)
	)
	_tween.tween_interval(0.04)
	_tween.tween_callback(func() -> void:
		position = end_pos
		rotation_degrees = 26.0
		scale = peak_scale
		_on_impact(is_crit)
	)
	_tween.tween_interval(0.055)
	_tween.tween_callback(func() -> void: modulate = Color(1.0, 1.0, 1.0, 0.55))
	_tween.tween_interval(0.055)
	_tween.tween_callback(func() -> void: modulate = Color(1.0, 1.0, 1.0, 0.20))
	_tween.tween_interval(0.045)
	_tween.tween_callback(_finish)


func _snap2(v: Vector2) -> Vector2:
	return Vector2(floorf(v.x * 0.5) * 2.0, floorf(v.y * 0.5) * 2.0)


func _spawn_pixel_trail_chunk(is_crit: bool) -> void:
	if sparks_root == null or not is_inside_tree():
		return
	var col := UIPalette.FOCUS_GOLD if is_crit else Color(0.92, 0.96, 1.0, 0.9)
	for i in range(3):
		var blk := ColorRect.new()
		var sz := 4.0 if (is_crit or i == 0) else 2.0
		blk.size = Vector2(sz, sz)
		blk.position = Vector2(float(i - 1) * 4.0, float(i - 1) * -4.0)
		blk.color = col
		blk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sparks_root.add_child(blk)
		var btw := create_tween()
		btw.tween_interval(0.06)
		btw.tween_callback(func() -> void:
			if is_instance_valid(blk):
				blk.modulate.a = 0.4
		)
		btw.tween_interval(0.05)
		btw.tween_callback(func() -> void:
			if is_instance_valid(blk):
				blk.queue_free()
		)


func _on_impact(is_crit: bool) -> void:
	impact_reached.emit()
	if flash_core != null:
		flash_core.visible = true
		flash_core.color = Color(1.0, 0.95, 0.62, 1.0) if is_crit else Color(1.0, 1.0, 1.0, 0.95)
	_spawn_pixel_sparks(10 if is_crit else 6, is_crit)


func _spawn_pixel_sparks(count: int, is_crit: bool) -> void:
	if sparks_root == null or not is_inside_tree():
		return
	var spark_col := UIPalette.FOCUS_GOLD if is_crit else Color(0.98, 0.95, 0.85, 1.0)
	for idx in range(count):
		var spark := ColorRect.new()
		var sz := 4.0 if (is_crit and idx % 2 == 0) else 3.0
		spark.size = Vector2(sz, sz)
		spark.position = Vector2(-sz * 0.5, -sz * 0.5)
		spark.color = spark_col if idx % 2 == 0 else Color.WHITE
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sparks_root.add_child(spark)

		var angle := (TAU / float(count)) * float(idx) + 0.25
		var dist := (26.0 if is_crit else 18.0) + float(idx % 3) * 5.0
		var target := Vector2(cos(angle), sin(angle)) * dist
		var stw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		stw.tween_property(spark, "position", target, 0.16)
		stw.parallel().tween_property(spark, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.16)


func _finish() -> void:
	effect_finished.emit()
	queue_free()
