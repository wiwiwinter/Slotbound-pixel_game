class_name TutorialOverlayController
extends RefCounted

# Self-contained 3-step frosted blur/dimmer tutorial overlay split out of BattleScreen (#10).

var dimmer: ColorRect = null
var banner: PanelContainer = null

var _host: Control = null
var _save_manager: SaveManager = null
var _step: int = 0
var _icon: TextureRect = null
var _title_label: Label = null
var _step_badge: Label = null
var _body_label: Label = null
var _next_btn: Button = null
var _skip_btn: Button = null
var _fade_tween: Tween = null


func attach(host: Control, save_mgr: SaveManager) -> void:
	_host = host
	_save_manager = save_mgr
	_build()


func _build() -> void:
	dimmer = ColorRect.new()
	dimmer.name = "TutorialDimmer"
	dimmer.visible = false
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.04, 0.03, 0.08, 0.68)
	var shader_path := "res://assets/shaders/tutorial_blur_dim.gdshader"
	if ResourceLoader.exists(shader_path):
		var sh := load(shader_path) as Shader
		if sh != null:
			var mat := ShaderMaterial.new()
			mat.shader = sh
			dimmer.material = mat
			dimmer.color = Color(0.04, 0.03, 0.08, 1.0)
	dimmer.gui_input.connect(_on_dimmer_input)

	var center := CenterContainer.new()
	center.name = "TutorialCenter"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dimmer.add_child(center)

	banner = PanelContainer.new()
	banner.name = "TutorialBanner"
	banner.visible = false
	banner.custom_minimum_size = Vector2(304, 0)
	banner.mouse_filter = Control.MOUSE_FILTER_STOP
	UIDesignSystem.style_card(banner, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 12, 10)
	center.add_child(banner)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	banner.add_child(vbox)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(header_row)

	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(20, 20)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	header_row.add_child(_icon)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 11)
	_title_label.add_theme_color_override("font_color", UIPalette.FOCUS_GOLD)
	_title_label.text = "HOW TO PLAY"
	header_row.add_child(_title_label)

	_step_badge = Label.new()
	_step_badge.add_theme_font_size_override("font_size", 10)
	_step_badge.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	_step_badge.text = "1 / 3"
	header_row.add_child(_step_badge)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(0.95, 0.72, 0.25, 0.35)
	vbox.add_child(sep)

	_body_label = Label.new()
	_body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.add_theme_font_size_override("font_size", 10)
	_body_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	vbox.add_child(_body_label)

	var hint_lbl := Label.new()
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 10)
	hint_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	hint_lbl.text = "Tap Next Tip or anywhere outside to continue"
	vbox.add_child(hint_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	_skip_btn = Button.new()
	_skip_btn.custom_minimum_size = Vector2(80, 44)
	_skip_btn.add_theme_font_size_override("font_size", 10)
	_skip_btn.text = "Skip"
	UIDesignSystem.style_button(_skip_btn, &"stone")
	_skip_btn.pressed.connect(dismiss)
	btn_row.add_child(_skip_btn)

	_next_btn = Button.new()
	_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_btn.custom_minimum_size = Vector2(130, 44)
	_next_btn.add_theme_font_size_override("font_size", 10)
	_next_btn.text = "Next Tip"
	UIDesignSystem.style_button(_next_btn, &"amber")
	_next_btn.pressed.connect(advance)
	btn_row.add_child(_next_btn)

	_host.add_child(dimmer)


func _on_dimmer_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		advance()
		dimmer.accept_event()


func maybe_start() -> void:
	if DisplayServer.get_name() != "headless" and _save_manager != null and not _save_manager.tutorial_completed:
		start()


func hide_overlay() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if banner != null:
		banner.visible = false
	if dimmer != null:
		dimmer.visible = false


func get_step() -> int:
	return _step


func start() -> void:
	_step = 1
	_update_banner(true)


func advance() -> void:
	if _step <= 0:
		return
	_step += 1
	if _step > 3:
		dismiss()
	else:
		_update_banner(false)


func dismiss() -> void:
	_step = 0
	hide_overlay()
	if _save_manager != null:
		_save_manager.mark_tutorial_completed()


func _update_banner(is_initial_open: bool = false) -> void:
	if banner == null or _body_label == null:
		return
	match _step:
		1:
			_title_label.text = "SPIN & ATTACK"
			_step_badge.text = "1 / 3"
			_icon.texture = UIDesignSystem.get_ui_icon(&"normal")
			_body_label.text = "Tap Spin Reels or pull the Lever to roll combat symbols and unleash attacks!"
			_next_btn.text = "Next Tip"
		2:
			_title_label.text = "HOLD & REROLL"
			_step_badge.text = "2 / 3"
			_icon.texture = UIDesignSystem.get_ui_icon(&"prism")
			_body_label.text = "Tap Hold 1-3 to lock strong symbols, or tap Reroll for a free re-spin!"
			_next_btn.text = "Next Tip"
		3:
			_title_label.text = "POTIONS & ULTIMATE"
			_step_badge.text = "3 / 3"
			_icon.texture = UIDesignSystem.get_ui_icon(&"heal")
			_body_label.text = "Tap potions on the bottom bar to quick-use, unleash your Class Ultimate when charged, or tap Stats / Map!"
			_next_btn.text = "Let's Play!"
		_:
			hide_overlay()
			return
	var was_hidden := dimmer != null and not dimmer.visible
	if dimmer != null:
		dimmer.visible = true
	banner.visible = true
	if _host != null and _host.is_inside_tree():
		if is_initial_open or was_hidden:
			if _fade_tween != null and _fade_tween.is_valid():
				_fade_tween.kill()
			if dimmer != null:
				dimmer.modulate = Color(1.0, 1.0, 1.0, 0.0)
				_fade_tween = dimmer.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_fade_tween.tween_property(dimmer, "modulate", Color.WHITE, 0.18)
			UIMotion.pop_in(banner)
		else:
			UIMotion.flash_highlight(banner, Color(1.18, 1.14, 1.0, 1.0), 0.14)
