class_name ConfirmDialog
extends ColorRect

signal cancelled

var _card: PanelContainer = null
var _title_label: Label = null
var _body_label: Label = null
var _cancel_btn: Button = null
var _confirm_btn: Button = null
var _on_confirm: Callable = Callable()


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.05, 0.03, 0.08, 0.80)
	_build_ui()


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(316, 196)
	_card.clip_contents = true
	UIDesignSystem.style_card(_card, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 12, 10)
	center.add_child(_card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_card.add_child(vbox)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 12)
	_title_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	vbox.add_child(_title_label)

	_body_label = Label.new()
	_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_label.add_theme_font_size_override("font_size", 10)
	_body_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	vbox.add_child(_body_label)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	_cancel_btn = Button.new()
	_cancel_btn.name = "CancelConfirmBtn"
	_cancel_btn.custom_minimum_size = Vector2(0, 44)
	_cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel_btn.text = "Cancel"
	UIDesignSystem.style_button(_cancel_btn, &"stone")
	UIDesignSystem.attach_press_feedback(_cancel_btn)
	_cancel_btn.pressed.connect(close_dialog)
	btn_row.add_child(_cancel_btn)

	_confirm_btn = Button.new()
	_confirm_btn.name = "AcceptConfirmBtn"
	_confirm_btn.custom_minimum_size = Vector2(0, 44)
	_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_btn.text = "Confirm"
	UIDesignSystem.style_button(_confirm_btn, &"danger")
	UIDesignSystem.attach_press_feedback(_confirm_btn)
	_confirm_btn.pressed.connect(_on_confirm_pressed)
	btn_row.add_child(_confirm_btn)


func ask(
	title: String,
	body: String,
	on_confirm: Callable,
	confirm_label: String = "Confirm",
	is_danger: bool = true,
	show_cancel: bool = true
) -> void:
	_on_confirm = on_confirm
	_title_label.text = title
	_body_label.text = body
	_confirm_btn.text = confirm_label
	_cancel_btn.visible = show_cancel
	UIDesignSystem.style_button(_confirm_btn, &"danger" if is_danger else &"primary")
	visible = true
	UIMotion.pop_in(_card)
	if show_cancel:
		_cancel_btn.grab_focus()
	else:
		_confirm_btn.grab_focus()


func close_dialog() -> void:
	if not visible:
		return
	visible = false
	_on_confirm = Callable()
	cancelled.emit()


func _on_confirm_pressed() -> void:
	var cb := _on_confirm
	visible = false
	_on_confirm = Callable()
	if cb.is_valid():
		cb.call()
