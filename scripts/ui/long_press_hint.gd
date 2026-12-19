class_name LongPressHint
extends Node

# Touch-friendly long-press tooltip (0.45s hold, cancelled on >8px scroll drag) (U3).
const HOLD_SECONDS := 0.45
const DRAG_CANCEL_PX := 8.0

var _target: Control = null
var _provider: Callable = Callable()
var _timer: Timer = null
var _popup: PanelContainer = null
var _popup_label: Label = null
var _pressing: bool = false
var _press_pos: Vector2 = Vector2.ZERO


static func attach(control: Control, text_provider: Callable) -> LongPressHint:
	if control == null:
		return null
	var existing := control.get_node_or_null("LongPressHint") as LongPressHint
	if existing != null:
		existing._provider = text_provider
		return existing
	var hint := LongPressHint.new()
	hint.name = "LongPressHint"
	hint._target = control
	hint._provider = text_provider
	control.add_child(hint)
	return hint


func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = HOLD_SECONDS
	_timer.timeout.connect(_on_hold_timeout)
	add_child(_timer)
	if _target != null:
		_target.gui_input.connect(_on_target_gui_input)


func _on_target_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_pressing = true
			_press_pos = mb.global_position
			_timer.start(HOLD_SECONDS)
		else:
			_cancel_and_hide()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_pressing = true
			_press_pos = st.position
			_timer.start(HOLD_SECONDS)
		else:
			_cancel_and_hide()
	elif _pressing and (event is InputEventMouseMotion or event is InputEventScreenDrag):
		var cur_pos: Vector2 = (event as InputEventMouseMotion).global_position if event is InputEventMouseMotion else (event as InputEventScreenDrag).position
		if cur_pos.distance_to(_press_pos) > DRAG_CANCEL_PX:
			_cancel_and_hide()


func _on_hold_timeout() -> void:
	if not _pressing or _target == null or not _target.is_visible_in_tree():
		return
	var txt := String(_provider.call()) if _provider.is_valid() else _target.tooltip_text
	if txt.strip_edges().is_empty():
		return
	_show_popup(txt)


func _show_popup(txt: String) -> void:
	if _popup == null:
		_popup = PanelContainer.new()
		_popup.name = "LongPressPopup"
		_popup.top_level = true
		_popup.z_index = 60
		_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_popup.custom_minimum_size = Vector2(220, 0)
		UIDesignSystem.style_card(_popup, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 8, 6)
		_popup_label = Label.new()
		_popup_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_popup_label.add_theme_font_size_override("font_size", UIDesignSystem.FONT_CAPTION)
		_popup_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		_popup.add_child(_popup_label)
		add_child(_popup)
	_popup_label.text = txt
	_popup.visible = true
	var vp := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(360, 640)
	var rect := _target.get_global_rect()
	var px := clampf(rect.position.x, 8.0, maxf(8.0, vp.x - 228.0))
	var py := clampf(rect.position.y - 68.0, 8.0, maxf(8.0, vp.y - 80.0))
	_popup.global_position = Vector2(px, py)


func is_popup_visible() -> bool:
	return _popup != null and _popup.visible


func _cancel_and_hide() -> void:
	_pressing = false
	if _timer != null:
		_timer.stop()
	if _popup != null:
		_popup.visible = false
