class_name CombatantAnimator
extends Node

# Reusable multi-frame pixel-art animation controller with smooth state management.
# Drives both playable hero classes and all enemy/boss idle & action loops.

enum AnimState { IDLE, ATTACK, CAST, HURT, VICTORY, DEFEAT }

const DEFAULT_FRAME_COUNT := 4
const IDLE_FRAME_TIME := 0.24
const ACTION_FRAME_TIME := 0.10

var target_sprite: TextureRect
var sheet_texture: Texture2D
var atlas_texture: AtlasTexture
var frame_count: int = 1
var frame_size: Vector2 = Vector2.ZERO
var current_frame: int = 0
var current_state: AnimState = AnimState.IDLE
var speed_scale: float = 1.0
var is_playing: bool = false

var _frame_timer: float = 0.0
var _return_timer: float = 0.0


func bind_sprite(sprite: TextureRect) -> void:
	target_sprite = sprite


func set_sprite_sheet(sheet: Texture2D, num_frames: int = DEFAULT_FRAME_COUNT) -> void:
	sheet_texture = sheet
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


func set_static_texture(tex: Texture2D) -> void:
	sheet_texture = tex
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
	if new_state == AnimState.DEFEAT:
		is_playing = false
		_apply_frame(mini(frame_count - 1, 1))
	elif frame_count > 1:
		is_playing = true


func _process(delta: float) -> void:
	if not is_playing or atlas_texture == null or frame_count <= 1:
		return

	var scaled_dt := delta * clampf(speed_scale, 0.5, 3.0)
	if _return_timer > 0.0:
		_return_timer -= scaled_dt
		if _return_timer <= 0.0:
			_return_timer = 0.0
			current_state = AnimState.IDLE

	var step_time := IDLE_FRAME_TIME
	if current_state in [AnimState.ATTACK, AnimState.CAST, AnimState.VICTORY]:
		step_time = ACTION_FRAME_TIME
	elif current_state == AnimState.HURT:
		step_time = 0.12

	_frame_timer += scaled_dt
	if _frame_timer >= step_time:
		_frame_timer = fmod(_frame_timer, step_time)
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
