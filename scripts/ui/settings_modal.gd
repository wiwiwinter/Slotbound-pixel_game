extends ColorRect
class_name SettingsModal

signal closed
signal music_toggle_requested
signal sfx_toggle_requested
signal speed_cycle_requested
signal shake_toggle_requested
signal haptics_toggle_requested
signal clear_run_save_requested
signal return_to_menu_requested

@onready var card_panel: PanelContainer = %SettingsCard
@onready var audio_section_label: Label = %AudioSectionLabel
@onready var gameplay_section_label: Label = %GameplaySectionLabel
@onready var save_section_label: Label = %SaveSectionLabel
@onready var music_btn: Button = %MusicBtn
@onready var sfx_btn: Button = %SfxBtn
@onready var speed_btn: Button = %SpeedBtn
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
	speed_btn.pressed.connect(func() -> void: speed_cycle_requested.emit())
	shake_btn.pressed.connect(func() -> void: shake_toggle_requested.emit())
	haptics_btn.pressed.connect(func() -> void: haptics_toggle_requested.emit())
	clear_save_btn.pressed.connect(_on_clear_pressed)
	return_to_menu_btn.pressed.connect(func() -> void: return_to_menu_requested.emit())
	close_btn.pressed.connect(close_modal)


func _apply_styles() -> void:
	UIDesignSystem.style_card(card_panel, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 12, 10)
	for lbl in [audio_section_label, gameplay_section_label, save_section_label]:
		lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	status_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	UIDesignSystem.style_button(music_btn, &"stone")
	UIDesignSystem.style_button(sfx_btn, &"stone")
	UIDesignSystem.style_button(speed_btn, &"stone")
	UIDesignSystem.style_button(shake_btn, &"stone")
	UIDesignSystem.style_button(haptics_btn, &"stone")
	UIDesignSystem.style_button(clear_save_btn, &"danger")
	UIDesignSystem.style_button(return_to_menu_btn, &"amber")
	UIDesignSystem.style_button(close_btn, &"primary")
	for btn in [music_btn, sfx_btn, speed_btn, shake_btn, haptics_btn, clear_save_btn, return_to_menu_btn, close_btn]:
		UIDesignSystem.attach_press_feedback(btn)


func open_modal(show_return_to_menu: bool, state: Dictionary) -> void:
	_confirming_clear = false
	clear_save_btn.text = "Clear Active Run Save"
	return_to_menu_btn.visible = show_return_to_menu
	status_label.text = "All preferences save automatically."
	status_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	sync_labels(state)
	visible = true
	UIMotion.pop_in(card_panel)
	music_btn.grab_focus()


func close_modal() -> void:
	if not visible:
		return
	_confirming_clear = false
	visible = false
	closed.emit()


func sync_labels(state: Dictionary) -> void:
	var music_muted := bool(state.get("music_muted", false))
	var sfx_muted := bool(state.get("sfx_muted", false))
	var speed_text := String(state.get("speed_label", "Speed: 1x"))
	var reduced_shake := bool(state.get("reduced_shake", false))
	var haptics_on := bool(state.get("haptics_enabled", true))
	var has_run_save := bool(state.get("has_run_save", false))

	music_btn.text = "Music: Off" if music_muted else "Music: On"
	sfx_btn.text = "SFX: Off" if sfx_muted else "SFX: On"
	speed_btn.text = speed_text
	shake_btn.text = "Shake: Reduced" if reduced_shake else "Shake: On"
	haptics_btn.text = "Vibe: On" if haptics_on else "Vibe: Off"
	clear_save_btn.disabled = not has_run_save
	if not has_run_save:
		_confirming_clear = false
		clear_save_btn.text = "No Active Run Save"
	elif not _confirming_clear:
		clear_save_btn.text = "Clear Active Run Save"


func show_status(msg: String) -> void:
	status_label.text = msg
	status_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)


func _on_clear_pressed() -> void:
	if not _confirming_clear:
		_confirming_clear = true
		clear_save_btn.text = "Tap Again to Confirm Clear"
		status_label.text = "Tap again to delete the active run save. Permanent upgrades stay safe."
		status_label.add_theme_color_override("font_color", UIPalette.TEXT_HP)
		return
	_confirming_clear = false
	clear_run_save_requested.emit()
