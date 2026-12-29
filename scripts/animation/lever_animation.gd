class_name LeverAnimation
extends Control

signal pull_impacted
signal pull_finished

const REST_ANGLE_DEG := 18.0
const ANTICIPATION_ANGLE_DEG := 4.0
const PULL_ANGLE_DEG := 152.0
const OVERDRIVE_ANGLE_DEG := 160.0

const BRACKET_CENTER_Y := 46.0
const REST_KNOB_Y := 8.0
const ANTICIPATION_KNOB_Y := 4.0
const PULL_KNOB_Y := 68.0
const OVERDRIVE_KNOB_Y := 72.0

@onready var arm_pivot: Control = %ArmPivot
@onready var stem_outline: ColorRect = %StemOutline
@onready var knob_group: Control = %KnobGroup
@onready var knob_highlight: ColorRect = %KnobHighlight
@onready var impact_flash: ColorRect = %ImpactFlash

var is_animating: bool = false
var _tween: Tween
var _mount_rect: TextureRect = null
var _knob_rect: TextureRect = null
var _shaft_canvas: _LeverShaftCanvas = null


class _LeverShaftCanvas extends Control:
	var pivot_pt: Vector2 = Vector2(13.0, 46.0)
	var knob_center: Vector2 = Vector2(31.0, 14.0)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func set_knob_center(pt: Vector2) -> void:
		knob_center = pt
		queue_redraw()

	func _draw() -> void:
		# Smoothly foreshortened antique-brass pixel rod from stationary pivot to moving red sphere knob!
		var delta := knob_center - pivot_pt
		var dist := maxf(4.0, delta.length())
		var steps := maxi(8, int(dist / 2.0))
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var p := pivot_pt.lerp(knob_center, t)
			var sx := floorf(p.x)
			var sy := floorf(p.y)
			draw_rect(Rect2(sx - 3.0, sy - 3.0, 6.0, 6.0), Color("#140F1C"), true)
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var p := pivot_pt.lerp(knob_center, t)
			var sx := floorf(p.x)
			var sy := floorf(p.y)
			draw_rect(Rect2(sx - 2.0, sy - 2.0, 4.0, 4.0), Color("#B88438"), true)
			draw_rect(Rect2(sx - 2.0, sy - 2.0, 2.0, 2.0), Color("#FFE48F"), true)
			draw_rect(Rect2(sx + 1.0, sy + 1.0, 1.0, 1.0), Color("#5E3D16"), true)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mount_tex := UIDesignSystem.get_kit_tex("lever_mount.png")
	var knob_tex := UIDesignSystem.get_kit_tex("lever_knob.png")
	if mount_tex != null and knob_tex != null:
		for child in get_children():
			if child is CanvasItem and child != impact_flash:
				(child as CanvasItem).visible = false
		_mount_rect = TextureRect.new()
		_mount_rect.name = "ArticulatedLeverMount"
		_mount_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mount_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_mount_rect.texture = mount_tex
		_mount_rect.position = Vector2(0.0, 18.0)
		_mount_rect.size = Vector2(24.0, 56.0)
		add_child(_mount_rect)

		_shaft_canvas = _LeverShaftCanvas.new()
		_shaft_canvas.name = "ArticulatedLeverShaft"
		add_child(_shaft_canvas)

		_knob_rect = TextureRect.new()
		_knob_rect.name = "ArticulatedLeverKnob"
		_knob_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_knob_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_knob_rect.texture = knob_tex
		_knob_rect.size = Vector2(18.0, 18.0)
		_knob_rect.pivot_offset = Vector2(9.0, 9.0)
		add_child(_knob_rect)
	reset_to_rest()


func reset_to_rest() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	is_animating = false
	_apply_lever_pose(REST_KNOB_Y, REST_ANGLE_DEG, Vector2.ONE)
	if impact_flash != null:
		impact_flash.visible = false
		impact_flash.modulate = Color(1.0, 1.0, 1.0, 0.0)


func play_pull_animation(is_reroll: bool = false) -> void:
	if knob_group == null or stem_outline == null:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()

	is_animating = true
	_apply_lever_pose(REST_KNOB_Y, REST_ANGLE_DEG, Vector2.ONE)
	if impact_flash != null:
		impact_flash.visible = false
		impact_flash.modulate = Color(1.0, 1.0, 1.0, 0.0)
	if knob_highlight != null:
		knob_highlight.color = UIPalette.FOCUS_GOLD if is_reroll else Color(1.0, 0.72, 0.76, 1.0)

	if not is_inside_tree():
		reset_to_rest()
		return

	_tween = create_tween()
	_tween.tween_method(_step_anticipation, 0.0, 1.0, 0.055) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_step_pull, 0.0, 1.0, 0.135) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_trigger_impact_flash)
	_tween.tween_method(_step_overdrive, 0.0, 1.0, 0.045) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_step_recoil, 0.0, 1.0, 0.19) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_on_pull_complete)


func _step_anticipation(t: float) -> void:
	var y := lerpf(REST_KNOB_Y, ANTICIPATION_KNOB_Y, t)
	var ang := lerpf(REST_ANGLE_DEG, ANTICIPATION_ANGLE_DEG, t)
	_apply_lever_pose(y, ang, Vector2(0.95, 1.06))


func _step_pull(t: float) -> void:
	var y := lerpf(ANTICIPATION_KNOB_Y, PULL_KNOB_Y, t)
	var ang := lerpf(ANTICIPATION_ANGLE_DEG, PULL_ANGLE_DEG, t)
	var depth_pop := 1.0 + sin(t * PI) * 0.14
	_apply_lever_pose(y, ang, Vector2(depth_pop, depth_pop))


func _step_overdrive(t: float) -> void:
	var y := lerpf(PULL_KNOB_Y, OVERDRIVE_KNOB_Y, t)
	var ang := lerpf(PULL_ANGLE_DEG, OVERDRIVE_ANGLE_DEG, t)
	_apply_lever_pose(y, ang, Vector2(1.12, 0.88))


func _step_recoil(t: float) -> void:
	var y := lerpf(OVERDRIVE_KNOB_Y, REST_KNOB_Y, t)
	var ang := lerpf(OVERDRIVE_ANGLE_DEG, REST_ANGLE_DEG, t)
	var depth_pop := 1.0 + sin(t * PI) * 0.10
	_apply_lever_pose(y, ang, Vector2(depth_pop, depth_pop))


func _apply_lever_pose(knob_y: float, angle_deg: float, knob_scale: Vector2) -> void:
	if _shaft_canvas != null and _knob_rect != null:
		# Smooth arc from upper-right rest (31, 14) outward through mid-pull (36, 46) down to (30, 78)
		var t := clampf((knob_y - REST_KNOB_Y) / maxf(1.0, OVERDRIVE_KNOB_Y - REST_KNOB_Y), -0.1, 1.05)
		var arc_x := 29.0 + sin(clampf(t, 0.0, 1.0) * PI) * 7.0
		var arc_y := lerpf(15.0, 76.0, t)
		var k_center := Vector2(arc_x, arc_y)
		_shaft_canvas.set_knob_center(k_center)
		_knob_rect.position = k_center - Vector2(9.0, 9.0)
		_knob_rect.scale = knob_scale
	if arm_pivot != null:
		arm_pivot.rotation_degrees = angle_deg
	if knob_group != null:
		knob_group.position.y = roundf(knob_y)
		knob_group.scale = knob_scale
	if stem_outline != null:
		var knob_center_y := roundf(knob_y) + 8.0
		var top_y := minf(knob_center_y, BRACKET_CENTER_Y - 4.0)
		var bot_y := maxf(knob_center_y, BRACKET_CENTER_Y + 4.0)
		stem_outline.position.y = top_y
		stem_outline.size.y = maxf(8.0, bot_y - top_y)


func _trigger_impact_flash() -> void:
	pull_impacted.emit()
	if impact_flash == null or not is_inside_tree():
		return
	impact_flash.visible = true
	impact_flash.modulate = Color(1.0, 0.92, 0.62, 0.95)
	var flash_tw := create_tween()
	flash_tw.tween_property(impact_flash, "modulate", Color(1.0, 0.92, 0.62, 0.0), 0.12)
	flash_tw.tween_callback(func() -> void: impact_flash.visible = false)


func _on_pull_complete() -> void:
	is_animating = false
	_apply_lever_pose(REST_KNOB_Y, REST_ANGLE_DEG, Vector2.ONE)
	pull_finished.emit()
