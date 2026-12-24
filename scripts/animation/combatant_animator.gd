class_name CombatantAnimator
extends Node

# Reusable multi-frame pixel-art animation controller with smooth state management.
# Drives both playable hero classes and all enemy/boss idle & action loops.

enum AnimState { IDLE, ATTACK, CAST, HURT, VICTORY, DEFEAT }

const DEFAULT_FRAME_COUNT := 4
const IDLE_FRAME_TIME := 0.24
const ACTION_FRAME_TIME := 0.10
const FX_SHADER_PATH := "res://assets/shaders/combatant_fx.gdshader"

var target_sprite: TextureRect
var sheet_texture: Texture2D
var action_sheet_texture: Texture2D = null
var atlas_texture: AtlasTexture
var frame_count: int = 1
var frame_size: Vector2 = Vector2.ZERO
var current_frame: int = 0
var current_state: AnimState = AnimState.IDLE
var speed_scale: float = 1.0
var is_playing: bool = false

var _frame_timer: float = 0.0
var _return_timer: float = 0.0
var _fx_material: ShaderMaterial = null
var _flash_tween: Tween = null
var _dissolve_tween: Tween = null
var _recoil_tween: Tween = null
var _squash_tween: Tween = null
var _fx_flash: float = 0.0
var _fx_dissolve: float = 0.0
var _fx_phase2: float = 0.0
var _fx_outline: Color = Color(0.0, 0.0, 0.0, 0.0)


func bind_sprite(sprite: TextureRect) -> void:
	target_sprite = sprite


func _ensure_fx_material() -> ShaderMaterial:
	if _fx_material == null:
		var sh := load(FX_SHADER_PATH) as Shader
		if sh != null:
			_fx_material = ShaderMaterial.new()
			_fx_material.shader = sh
	return _fx_material


func _sync_fx_material() -> void:
	if target_sprite == null:
		return
	var any_active := (_fx_flash > 0.001) or (_fx_dissolve > 0.001) or (_fx_phase2 > 0.001) or (_fx_outline.a > 0.01)
	if not any_active:
		if target_sprite.material == _fx_material:
			target_sprite.material = null
		return
	var mat := _ensure_fx_material()
	if mat == null:
		return
	mat.set_shader_parameter("flash", _fx_flash)
	mat.set_shader_parameter("dissolve", _fx_dissolve)
	mat.set_shader_parameter("phase2_tint", _fx_phase2)
	mat.set_shader_parameter("outline_color", _fx_outline)
	if target_sprite.material != mat:
		target_sprite.material = mat


func reset_fx() -> void:
	for tw in [_flash_tween, _dissolve_tween, _recoil_tween, _squash_tween]:
		if tw != null and tw.is_valid():
			tw.kill()
	_flash_tween = null
	_dissolve_tween = null
	_recoil_tween = null
	_squash_tween = null
	_fx_flash = 0.0
	_fx_dissolve = 0.0
	_fx_phase2 = 0.0
	_fx_outline = Color(0.0, 0.0, 0.0, 0.0)
	_sync_fx_material()


func set_boss_phase2_tint(enabled: bool) -> void:
	_fx_phase2 = 1.0 if enabled else 0.0
	_sync_fx_material()


func set_affix_outline(color: Color) -> void:
	_fx_outline = color
	_sync_fx_material()


func play_hit_flash(color: Color = Color.WHITE, duration: float = 0.12) -> void:
	if target_sprite == null:
		return
	var mat := _ensure_fx_material()
	if mat == null:
		return
	mat.set_shader_parameter("flash_color", color)
	_fx_flash = 1.0
	_sync_fx_material()
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		_fx_flash = 0.0
		_sync_fx_material()
		return
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(v: float) -> void:
		_fx_flash = v
		_sync_fx_material()
	, 1.0, 0.0, maxf(0.04, duration))


func play_recoil(direction_x: float = 1.0, duration: float = 0.12) -> void:
	if target_sprite == null or UIMotion.reduced_motion or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if _recoil_tween != null and _recoil_tween.is_valid():
		_recoil_tween.kill()
	var half := maxf(0.03, duration * 0.5)
	_recoil_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_recoil_tween.tween_property(target_sprite, "position:x", signf(direction_x) * 3.0, half)
	_recoil_tween.tween_property(target_sprite, "position:x", 0.0, half)


func play_attack_squash(duration: float = 0.08) -> void:
	if target_sprite == null or UIMotion.reduced_motion or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	var half := maxf(0.03, duration * 0.5)
	_squash_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(target_sprite, "scale", Vector2(1.10, 0.90), half)
	_squash_tween.tween_property(target_sprite, "scale", Vector2.ONE, half)


func play_death_dissolve(duration: float = 0.50, shadow_node: Control = null) -> void:
	if target_sprite == null:
		return
	if UIMotion.reduced_motion:
		target_sprite.modulate = Color(0.75, 0.70, 0.75, 0.35)
		if shadow_node != null:
			shadow_node.modulate.a = 0.25
		return
	if _dissolve_tween != null and _dissolve_tween.is_valid():
		_dissolve_tween.kill()
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		_fx_dissolve = 1.0
		_sync_fx_material()
		if shadow_node != null:
			shadow_node.modulate.a = 0.0
		return
	_dissolve_tween = create_tween()
	_dissolve_tween.tween_method(func(v: float) -> void:
		_fx_dissolve = v
		_sync_fx_material()
	, 0.0, 1.0, maxf(0.15, duration))
	if shadow_node != null:
		_dissolve_tween.tween_property(shadow_node, "modulate:a", 0.0, 0.14)


func set_sprite_sheet(sheet: Texture2D, num_frames: int = DEFAULT_FRAME_COUNT) -> void:
	sheet_texture = sheet
	action_sheet_texture = null
	current_frame = 0
	_frame_timer = 0.0
	_return_timer = 0.0
	current_state = AnimState.IDLE

	if sheet_texture == null or target_sprite == null:
		frame_count = 1
		is_playing = false
		return

	frame_count = maxi(1, num_frames)
	var tex_size := sheet_texture.get_size()
	frame_size = Vector2(floor(tex_size.x / float(frame_count)), tex_size.y)

	if frame_count <= 1:
		target_sprite.texture = sheet_texture
		is_playing = false
		return

	atlas_texture = AtlasTexture.new()
	atlas_texture.atlas = sheet_texture
	atlas_texture.region = Rect2(Vector2.ZERO, frame_size)
	target_sprite.texture = atlas_texture
	is_playing = true


func set_action_sheet(sheet: Texture2D) -> void:
	action_sheet_texture = sheet


func set_static_texture(tex: Texture2D) -> void:
	sheet_texture = tex
	action_sheet_texture = null
	atlas_texture = null
	frame_count = 1
	frame_size = tex.get_size() if tex != null else Vector2.ZERO
	current_frame = 0
	is_playing = false
	if target_sprite != null:
		target_sprite.texture = tex


func set_state(new_state: AnimState, auto_return_sec: float = 0.0) -> void:
	current_state = new_state
	_return_timer = auto_return_sec
	if atlas_texture != null:
		if new_state in [AnimState.ATTACK, AnimState.CAST, AnimState.HURT] and action_sheet_texture != null:
			atlas_texture.atlas = action_sheet_texture
		elif sheet_texture != null:
			atlas_texture.atlas = sheet_texture
	if new_state == AnimState.DEFEAT:
		is_playing = false
		_apply_frame(mini(frame_count - 1, 1))
	elif new_state == AnimState.HURT and action_sheet_texture != null:
		is_playing = false
		_apply_frame(mini(frame_count - 1, 3))
	elif new_state in [AnimState.ATTACK, AnimState.CAST] and action_sheet_texture != null:
		current_frame = 0
		_frame_timer = 0.0
		_apply_frame(0)
		is_playing = true
	elif frame_count > 1:
		is_playing = true


func _process(delta: float) -> void:
	var scaled_dt := delta * clampf(speed_scale, 0.5, 3.0)
	if _return_timer > 0.0:
		_return_timer -= scaled_dt
		if _return_timer <= 0.0:
			_return_timer = 0.0
			current_state = AnimState.IDLE
			if atlas_texture != null and sheet_texture != null:
				atlas_texture.atlas = sheet_texture
			if frame_count > 1:
				is_playing = true

	if not is_playing or atlas_texture == null or frame_count <= 1:
		return

	var step_time := IDLE_FRAME_TIME
	if current_state in [AnimState.ATTACK, AnimState.CAST, AnimState.VICTORY]:
		step_time = ACTION_FRAME_TIME
	elif current_state == AnimState.HURT:
		step_time = 0.12

	_frame_timer += scaled_dt
	if _frame_timer >= step_time:
		_frame_timer = fmod(_frame_timer, step_time)
		if current_state in [AnimState.ATTACK, AnimState.CAST] and action_sheet_texture != null:
			current_frame = (current_frame + 1) % mini(frame_count, 3)
		else:
			current_frame = (current_frame + 1) % frame_count
		_apply_frame(current_frame)


func _apply_frame(idx: int) -> void:
	if atlas_texture == null:
		return
	var clamped := clampi(idx, 0, frame_count - 1)
	atlas_texture.region = Rect2(Vector2(float(clamped) * frame_size.x, 0.0), frame_size)


static func get_enemy_idle_sheet(static_tex: Texture2D) -> Texture2D:
	if static_tex == null:
		return null
	var src_path := static_tex.resource_path
	if src_path.is_empty():
		return null
	var fname := src_path.get_file().replace(".png", "_idle.png")
	var idle_path := "res://assets/sprites/characters/idle/" + fname
	if ResourceLoader.exists(idle_path):
		return load(idle_path) as Texture2D
	return null


static func get_enemy_action_sheet(static_tex: Texture2D) -> Texture2D:
	if static_tex == null:
		return null
	var src_path := static_tex.resource_path
	if src_path.is_empty():
		return null
	var fname := src_path.get_file().replace(".png", "_action.png")
	var action_path := "res://assets/sprites/characters/action/" + fname
	if ResourceLoader.exists(action_path):
		return load(action_path) as Texture2D
	return null
