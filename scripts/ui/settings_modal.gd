extends ColorRect
class_name SettingsModal

signal closed
signal music_toggle_requested
signal sfx_toggle_requested
signal master_vol_cycle_requested
signal speed_cycle_requested
signal damage_numbers_toggle_requested
signal shake_toggle_requested
signal haptics_toggle_requested
signal clear_run_save_requested
signal return_to_menu_requested

@onready var card_panel: PanelContainer = %SettingsCard
@onready var title_label: Label = %TitleLabel
@onready var audio_section_label: Label = %AudioSectionLabel
@onready var gameplay_section_label: Label = %GameplaySectionLabel
@onready var save_section_label: Label = %SaveSectionLabel
@onready var music_btn: Button = %MusicBtn
@onready var sfx_btn: Button = %SfxBtn
@onready var master_vol_btn: Button = %MasterVolBtn
@onready var speed_btn: Button = %SpeedBtn
@onready var dmg_num_btn: Button = %DmgNumBtn
@onready var shake_btn: Button = %ShakeBtn
@onready var haptics_btn: Button = %HapticsBtn
@onready var clear_save_btn: Button = %ClearSaveBtn
@onready var return_to_menu_btn: Button = %ReturnToMenuBtn
@onready var status_label: Label = %SettingsStatusLabel
@onready var close_btn: Button = %CloseSettingsBtn

var _confirming_clear: bool = false


func _ready() -> void:
	_apply_styles()
	music_btn.pressed.connect(func() -> void: music_toggle_requested.emit())
	sfx_btn.pressed.connect(func() -> void: sfx_toggle_requested.emit())
	master_vol_btn.pressed.connect(func() -> void: master_vol_cycle_requested.emit())
	speed_btn.pressed.connect(func() -> void: speed_cycle_requested.emit())
	dmg_num_btn.pressed.connect(func() -> void: damage_numbers_toggle_requested.emit())
	shake_btn.pressed.connect(func() -> void: shake_toggle_requested.emit())
	haptics_btn.pressed.connect(func() -> void: haptics_toggle_requested.emit())
	clear_save_btn.pressed.connect(_on_clear_pressed)
	return_to_menu_btn.pressed.connect(func() -> void: return_to_menu_requested.emit())
	close_btn.pressed.connect(close_modal)


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if card_panel != null and not card_panel.get_global_rect().has_point(event.global_position):
			close_modal()
			accept_event()


func _apply_styles() -> void:
	UIDesignSystem.style_card(card_panel, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 12, 10)
	title_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	for lbl in [audio_section_label, gameplay_section_label, save_section_label]:
		lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	status_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	for btn in [music_btn, sfx_btn, master_vol_btn, speed_btn, dmg_num_btn, shake_btn, haptics_btn]:
		UIDesignSystem.style_button(btn, &"stone")
	UIDesignSystem.style_button(clear_save_btn, &"danger")
	UIDesignSystem.style_button(return_to_menu_btn, &"amber")
	UIDesignSystem.style_button(close_btn, &"primary")
	for btn in [music_btn, sfx_btn, master_vol_btn, speed_btn, dmg_num_btn, shake_btn, haptics_btn, clear_save_btn, return_to_menu_btn, close_btn]:
		UIDesignSystem.attach_press_feedback(btn)


func open_modal(show_return_to_menu: bool, state: Dictionary) -> void:
	_confirming_clear = false
	clear_save_btn.text = "Clear Active Run Save"
	return_to_menu_btn.visible = show_return_to_menu
	title_label.text = "Pause & Settings" if show_return_to_menu else "Settings"
	status_label.text = "All preferences save automatically."
	status_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	sync_labels(state)
	visible = true
	UIMotion.pop_in(card_panel)
	music_btn.grab_focus()


func close_modal() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func sync_labels(state: Dictionary) -> void:
	music_btn.text = "Music: Off" if bool(state.get("music_muted", false)) else "Music: On"
	sfx_btn.text = "SFX: Off" if bool(state.get("sfx_muted", false)) else "SFX: On"
	master_vol_btn.text = "Vol: %d%%" % int(state.get("master_volume_pct", 100))
	speed_btn.text = String(state.get("speed_label", "Speed: 1x"))
	dmg_num_btn.text = "Dmg: On" if bool(state.get("show_damage_numbers", true)) else "Dmg: Off"
	shake_btn.text = "Shake: Reduced" if bool(state.get("reduced_shake", false)) else "Shake: On"
	haptics_btn.text = "Vibe: On" if bool(state.get("haptics_enabled", true)) else "Vibe: Off"
	var has_save := bool(state.get("has_run_save", false))
	clear_save_btn.disabled = not has_save
	if not has_save:
		_confirming_clear = false
		clear_save_btn.text = "No Active Run Save"
	elif not _confirming_clear:
		clear_save_btn.text = "Clear Active Run Save"


func show_status(msg: String, is_positive: bool = true) -> void:
	status_label.text = msg
	status_label.add_theme_color_override(
		"font_color",
		UIPalette.TEXT_GOLD if is_positive else UIPalette.TEXT_HP
	)


func _on_clear_pressed() -> void:
	if not _confirming_clear:
		_confirming_clear = true
		clear_save_btn.text = "Tap Again to Confirm Clear"
		show_status("Deletes active run only. Permanent Sanctuary unlocks stay safe.", false)
		return
	_confirming_clear = false
	clear_run_save_requested.emit()
