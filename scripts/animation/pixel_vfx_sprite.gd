class_name PixelVfxSprite
extends TextureRect

signal finished

static var _additive_material: CanvasItemMaterial = null

var _atlas: AtlasTexture = null
var _frame_count: int = 1
var _frame_w: float = 48.0
var _frame_h: float = 48.0
var _frame_time: float = 0.06
var _elapsed: float = 0.0
var _cur_frame: int = 0
var _auto_free: bool = true
var _playing: bool = false
var _loop: bool = false
var _pause_remaining: float = 0.0


static func _get_additive_material() -> CanvasItemMaterial:
	if _additive_material == null:
		_additive_material = CanvasItemMaterial.new()
		_additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _additive_material


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED


func play_sheet(
	sheet_path: String,
	frames: int,
	fps: float = 16.0,
	tint: Color = Color.WHITE,
	p_flip_h: bool = false,
	draw_size: Vector2 = Vector2(56, 56),
	auto_free: bool = true,
	additive: bool = false,
	loop: bool = false
) -> bool:
	if not ResourceLoader.exists(sheet_path):
		return false
	var tex := load(sheet_path) as Texture2D
	if tex == null:
		return false
	_frame_count = maxi(1, frames)
	_frame_w = float(tex.get_width()) / float(_frame_count)
	_frame_h = float(tex.get_height())
	_frame_time = 1.0 / maxf(4.0, fps)
	_elapsed = 0.0
	_cur_frame = 0
	_auto_free = auto_free
	_loop = loop
	_pause_remaining = 0.0
	_playing = true

	_atlas = AtlasTexture.new()
	_atlas.atlas = tex
	_atlas.region = Rect2(0.0, 0.0, _frame_w, _frame_h)
	texture = _atlas
	flip_h = p_flip_h
	modulate = tint
	material = _get_additive_material() if additive else null
	size = draw_size
	custom_minimum_size = draw_size
	pivot_offset = draw_size * 0.5
	set_process(true)
	return true


func pause(sec: float) -> void:
	if sec <= 0.0:
		return
	_pause_remaining = maxf(_pause_remaining, sec)


func _process(delta: float) -> void:
	if not _playing or _atlas == null:
		return
	if _pause_remaining > 0.0:
		_pause_remaining = maxf(0.0, _pause_remaining - delta)
		return
	_elapsed += delta
	var target_frame := int(floorf(_elapsed / _frame_time))
	if target_frame >= _frame_count:
		if _loop:
			target_frame = target_frame % _frame_count
		else:
			_playing = false
			set_process(false)
			finished.emit()
			if _auto_free:
				queue_free()
			return
	if target_frame != _cur_frame:
		_cur_frame = target_frame
		_atlas.region = Rect2(float(_cur_frame) * _frame_w, 0.0, _frame_w, _frame_h)
