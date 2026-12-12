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
	# Crisp 16-bit stepped lightning flicker: 2 distinct staircase pixel frames -> stepped fade.
	modulate = Color(1.0, 1.0, 1.0, 0.35)
	_tween.tween_interval(0.04)
	_tween.tween_callback(func() -> void:
		modulate = Color(1.30, 1.35, 1.45, 1.0)
		_on_impact(to_pos, is_high_power)
	)
	_tween.tween_interval(0.055)
	_tween.tween_callback(func() -> void:
		_build_bolt_points(from_pos, to_pos, is_high_power, true)
		modulate = Color(0.85, 0.96, 1.15, 0.85)
	)
	_tween.tween_interval(0.055)
	_tween.tween_callback(func() -> void: modulate = Color(0.65, 0.90, 1.0, 0.40))
	_tween.tween_interval(0.05)
	_tween.tween_callback(_finish)


func _build_bolt_points(from_pos: Vector2, to_pos: Vector2, is_high_power: bool, alt_frame: bool = false) -> void:
	# Orthogonal 90-degree staircase pixel lightning snapped to a 4px retro grid (zero diagonal vector anti-aliasing).
	var pts := PackedVector2Array()
	var steps := 6
	var offsets := [0.0, -16.0, 12.0, -12.0, 16.0, -8.0, 0.0] if not alt_frame else [0.0, 12.0, -14.0, 10.0, -12.0, 8.0, 0.0]
	var prev := Vector2(floorf(from_pos.x * 0.25) * 4.0, floorf(from_pos.y * 0.25) * 4.0)
	pts.append(prev)
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var p := from_pos.lerp(to_pos, t)
		p.y += offsets[i] * (1.2 if is_high_power else 0.9)
		var snapped := Vector2(floorf(p.x * 0.25) * 4.0, floorf(p.y * 0.25) * 4.0)
		# Insert orthogonal staircase elbow for authentic chunky pixel-art bolt!
		pts.append(Vector2(snapped.x, prev.y))
		pts.append(snapped)
		prev = snapped

	if main_bolt != null:
		main_bolt.antialiased = false
		main_bolt.points = pts
		main_bolt.width = 6.0 if is_high_power else 4.0
	if core_bolt != null:
		core_bolt.antialiased = false
		core_bolt.points = pts
		core_bolt.width = 2.0
	if fork_bolt != null:
		fork_bolt.antialiased = false
		fork_bolt.visible = is_high_power
		if is_high_power:
			var tx: float = floorf(to_pos.x * 0.25) * 4.0
			var ty: float = floorf(to_pos.y * 0.25) * 4.0
			var fpts := PackedVector2Array([
				Vector2(tx + 8.0, 8.0),
				Vector2(tx + 8.0, floorf(ty * 0.4 * 0.25) * 4.0),
				Vector2(tx - 8.0, floorf(ty * 0.4 * 0.25) * 4.0),
				Vector2(tx - 8.0, floorf(ty * 0.72 * 0.25) * 4.0),
				Vector2(tx, floorf(ty * 0.72 * 0.25) * 4.0),
				Vector2(tx, ty),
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
