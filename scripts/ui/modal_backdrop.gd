class_name ModalBackdrop
extends Control

# Integer-scaled pixel-art modal background with crisp nearest filtering and dim overlay.
var _texture: Texture2D = null
var _dim_alpha: float = 0.65
var _dim_color: Color = Color(0.05, 0.04, 0.09, 1.0)


static func attach(modal: Control, texture_path: String, dim_alpha: float = 0.65) -> ModalBackdrop:
	if modal == null:
		return null
	var existing := modal.get_node_or_null("ModalBackdrop") as ModalBackdrop
	if existing != null:
		existing.configure(texture_path, dim_alpha)
		return existing

	var backdrop := ModalBackdrop.new()
	backdrop.name = "ModalBackdrop"
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.clip_contents = true
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.configure(texture_path, dim_alpha)

	# Prevent double-darkening if modal is a ColorRect or has a Dimmer ColorRect child.
	if modal is ColorRect:
		(modal as ColorRect).color = Color(0.0, 0.0, 0.0, 0.0)
	var dimmer := modal.get_node_or_null("Dimmer")
	if dimmer is ColorRect:
		(dimmer as ColorRect).color = Color(0.0, 0.0, 0.0, 0.0)

	modal.add_child(backdrop)
	modal.move_child(backdrop, 0)
	return backdrop


func configure(texture_path: String, dim_alpha: float = 0.65) -> void:
	_dim_alpha = clampf(dim_alpha, 0.0, 0.95)
	if not texture_path.is_empty() and ResourceLoader.exists(texture_path):
		_texture = load(texture_path) as Texture2D
	else:
		_texture = null
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), _dim_color, true)
	if _texture != null:
		var tex_sz := _texture.get_size()
		if tex_sz.x > 0.0 and tex_sz.y > 0.0:
			# Whole-number integer scale so pixel art stays crisp with zero fractional shimmering.
			var scale_int := maxi(1, ceili(maxf(size.x / tex_sz.x, size.y / tex_sz.y)))
			var draw_sz := tex_sz * float(scale_int)
			var offset := Vector2(floorf((size.x - draw_sz.x) * 0.5), floorf((size.y - draw_sz.y) * 0.5))
			draw_texture_rect(_texture, Rect2(offset, draw_sz), false)
	if _dim_alpha > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(_dim_color.r, _dim_color.g, _dim_color.b, _dim_alpha), true)
