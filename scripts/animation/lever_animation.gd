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

const FRAME_COUNT := 12
const FRAME_W := 48.0
const FRAME_H := 108.0

var is_animating: bool = false
var _tween: Tween
var _sheet_rect: TextureRect = null
var _sheet_atlas: AtlasTexture = null
var _current_frame: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sheet_tex := UIDesignSystem.get_kit_tex("lever_anim_sheet.png")
	if sheet_tex != null:
		for child in get_children():
			if child is CanvasItem:
				(child as CanvasItem).visible = false
		_sheet_atlas = AtlasTexture.new()
		_sheet_atlas.atlas = sheet_tex
		_sheet_atlas.region = Rect2(0.0, 0.0, FRAME_W, FRAME_H)

		_sheet_rect = TextureRect.new()
		_sheet_rect.name = "LeverAnimSprite"
		_sheet_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sheet_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sheet_rect.texture = _sheet_atlas
		_sheet_rect.position = Vector2(2.0, 4.0)
		_sheet_rect.size = Vector2(FRAME_W, FRAME_H)
		add_child(_sheet_rect)
	reset_to_rest()


func _set_frame(frame_idx: int) -> void:
	var clamped := clampi(frame_idx, 0, FRAME_COUNT - 1)
	if clamped == _current_frame and _sheet_atlas != null:
		return
	_current_frame = clamped
	if _sheet_atlas != null:
		_sheet_atlas.region = Rect2(float(clamped) * FRAME_W, 0.0, FRAME_W, FRAME_H)


func reset_to_rest() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	is_animating = false
	_set_frame(0)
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
	_set_frame(0)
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
	_tween.tween_method(_step_pull, 0.0, 1.0, 0.145) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_trigger_impact_flash)
	_tween.tween_method(_step_overdrive, 0.0, 1.0, 0.05) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_step_recoil, 0.0, 1.0, 0.19) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_on_pull_complete)


func _step_anticipation(t: float) -> void:
	_set_frame(1 if t >= 0.35 else 0)
	var y := lerpf(REST_KNOB_Y, ANTICIPATION_KNOB_Y, t)
	var ang := lerpf(REST_ANGLE_DEG, ANTICIPATION_ANGLE_DEG, t)
	_apply_lever_pose(y, ang, Vector2(0.95, 1.06))


func _step_pull(t: float) -> void:
	# Smoothly step through frames 2 -> 3 -> 4 -> 5 -> 6 (true 2D perspective pull arc)
	var f := clampi(2 + int(floorf(t * 4.99)), 2, 6)
	_set_frame(f)
	var y := lerpf(ANTICIPATION_KNOB_Y, PULL_KNOB_Y, t)
	var ang := lerpf(ANTICIPATION_ANGLE_DEG, PULL_ANGLE_DEG, t)
	var depth_pop := 1.0 + sin(t * PI) * 0.14
	_apply_lever_pose(y, ang, Vector2(depth_pop, depth_pop))


func _step_overdrive(t: float) -> void:
	_set_frame(7)
	var y := lerpf(PULL_KNOB_Y, OVERDRIVE_KNOB_Y, t)
	var ang := lerpf(PULL_ANGLE_DEG, OVERDRIVE_ANGLE_DEG, t)
	_apply_lever_pose(y, ang, Vector2(1.12, 0.88))


func _step_recoil(t: float) -> void:
	# Smooth mechanical spring-back: 8 -> 9 -> 10 -> 11 (overshoot) -> 0 (rest)
	var seq := [8, 9, 10, 11, 0]
	var idx := clampi(int(floorf(t * float(seq.size() - 0.01))), 0, seq.size() - 1)
	_set_frame(int(seq[idx]))
	var y := lerpf(OVERDRIVE_KNOB_Y, REST_KNOB_Y, t)
	var ang := lerpf(OVERDRIVE_ANGLE_DEG, REST_ANGLE_DEG, t)
	var depth_pop := 1.0 + sin(t * PI) * 0.10
	_apply_lever_pose(y, ang, Vector2(depth_pop, depth_pop))


func _apply_lever_pose(knob_y: float, angle_deg: float, knob_scale: Vector2) -> void:
	# Keep hidden legacy pivot synced for headless animation tests while LeverAnimSprite renders crisp pixel frames.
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
	_set_frame(7)
	if _sheet_rect != null and is_inside_tree() and not UIMotion.reduced_motion:
		_sheet_rect.modulate = Color(1.18, 1.12, 0.96, 1.0)
		var glint_tw := create_tween()
		glint_tw.tween_property(_sheet_rect, "modulate", Color.WHITE, 0.14)


func _on_pull_complete() -> void:
	is_animating = false
	_set_frame(0)
	_apply_lever_pose(REST_KNOB_Y, REST_ANGLE_DEG, Vector2.ONE)
	pull_finished.emit()
