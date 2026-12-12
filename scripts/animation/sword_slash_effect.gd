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

	position = from_pos
	scale = Vector2(0.75, 0.75) if not is_crit else Vector2(1.05, 1.05)
	rotation_degrees = -24.0
	modulate = Color.WHITE

	if outer_arc != null:
		outer_arc.color = Color(1.0, 0.78, 0.25, 0.95) if is_crit else accent_color
	if core_arc != null:
		core_arc.color = Color(1.0, 0.98, 0.90, 1.0)
	if flash_core != null:
		flash_core.visible = false

	if not is_inside_tree():
		queue_free()
		return

	var peak_scale := Vector2(1.42, 1.32) if is_crit else Vector2(1.12, 1.06)
	_tween = create_tween()
	# Travel swiftly from knight blade into the enemy with an expanding arc sweep.
	_tween.tween_property(self, "position", to_pos, 0.11) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "rotation_degrees", 28.0, 0.11) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "scale", peak_scale, 0.11) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void: _on_impact(is_crit))
	_tween.tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.15) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_finish)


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
