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
signal reduced_motion_toggle_requested
signal text_size_toggle_requested
signal lever_side_toggle_requested
signal colorblind_cycle_requested
signal export_backup_requested
signal import_backup_requested
signal replay_tutorial_requested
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

var reduced_motion_btn: Button = null
var text_size_btn: Button = null
var lever_side_btn: Button = null
var colorblind_btn: Button = null
var export_backup_btn: Button = null
var import_backup_btn: Button = null
var replay_tutorial_btn: Button = null
var _confirming_clear: bool = false


func _ready() -> void:
	ModalBackdrop.attach(self, "res://assets/sprites/environment/main_menu_banner_bg.png", 0.72)
	_build_accessibility_row()
	_apply_styles()
	music_btn.pressed.connect(func() -> void: music_toggle_requested.emit())
	sfx_btn.pressed.connect(func() -> void: sfx_toggle_requested.emit())
	master_vol_btn.pressed.connect(func() -> void: master_vol_cycle_requested.emit())
	speed_btn.pressed.connect(func() -> void: speed_cycle_requested.emit())
	dmg_num_btn.pressed.connect(func() -> void: damage_numbers_toggle_requested.emit())
	shake_btn.pressed.connect(func() -> void: shake_toggle_requested.emit())
	haptics_btn.pressed.connect(func() -> void: haptics_toggle_requested.emit())
	reduced_motion_btn.pressed.connect(func() -> void: reduced_motion_toggle_requested.emit())
	text_size_btn.pressed.connect(func() -> void: text_size_toggle_requested.emit())
	lever_side_btn.pressed.connect(func() -> void: lever_side_toggle_requested.emit())
	colorblind_btn.pressed.connect(func() -> void: colorblind_cycle_requested.emit())
	export_backup_btn.pressed.connect(func() -> void: export_backup_requested.emit())
	import_backup_btn.pressed.connect(func() -> void: import_backup_requested.emit())
	replay_tutorial_btn.pressed.connect(func() -> void: replay_tutorial_requested.emit())
	clear_save_btn.pressed.connect(_on_clear_pressed)
	return_to_menu_btn.pressed.connect(func() -> void: return_to_menu_requested.emit())
	close_btn.pressed.connect(close_modal)


func _build_accessibility_row() -> void:
	if haptics_btn == null or haptics_btn.get_parent() == null:
		return
	var parent_row := haptics_btn.get_parent()
	var vbox := parent_row.get_parent()
	if vbox == null:
		return
	var row := HBoxContainer.new()
	row.name = "AccessibilityRow"
	row.add_theme_constant_override("separation", 6)

	reduced_motion_btn = Button.new()
	reduced_motion_btn.name = "ReducedMotionBtn"
	reduced_motion_btn.custom_minimum_size = Vector2(90, 44)
	reduced_motion_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reduced_motion_btn.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	reduced_motion_btn.text = "Motion: Full"
	row.add_child(reduced_motion_btn)

	text_size_btn = Button.new()
	text_size_btn.name = "TextSizeBtn"
	text_size_btn.custom_minimum_size = Vector2(90, 44)
	text_size_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_size_btn.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	text_size_btn.text = "Text: Normal"
	row.add_child(text_size_btn)

	lever_side_btn = Button.new()
	lever_side_btn.name = "LeverSideBtn"
	lever_side_btn.custom_minimum_size = Vector2(88, 44)
	lever_side_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lever_side_btn.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	lever_side_btn.text = "Lever: Right"
	row.add_child(lever_side_btn)

	colorblind_btn = Button.new()
	colorblind_btn.name = "ColorblindBtn"
	colorblind_btn.custom_minimum_size = Vector2(72, 44)
	colorblind_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colorblind_btn.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	colorblind_btn.text = "Palette: Default"

	var row2 := HBoxContainer.new()
	row2.name = "ColorblindRow"
	row2.add_theme_constant_override("separation", 6)
	row2.add_child(colorblind_btn)

	export_backup_btn = Button.new()
	export_backup_btn.name = "ExportBackupBtn"
	export_backup_btn.custom_minimum_size = Vector2(68, 44)
	export_backup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	export_backup_btn.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	export_backup_btn.text = "Copy Save"
	row2.add_child(export_backup_btn)

	import_backup_btn = Button.new()
	import_backup_btn.name = "ImportBackupBtn"
	import_backup_btn.custom_minimum_size = Vector2(68, 44)
	import_backup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	import_backup_btn.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	import_backup_btn.text = "Load Save"
	row2.add_child(import_backup_btn)

	replay_tutorial_btn = Button.new()
	replay_tutorial_btn.name = "ReplayTutorialBtn"
	replay_tutorial_btn.custom_minimum_size = Vector2(64, 44)
	replay_tutorial_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	replay_tutorial_btn.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	replay_tutorial_btn.text = "Tutorial"
	replay_tutorial_btn.tooltip_text = "Replay the 3-step combat tutorial"
	row2.add_child(replay_tutorial_btn)

	vbox.add_child(row)
	vbox.move_child(row, parent_row.get_index() + 1)
	vbox.add_child(row2)
	vbox.move_child(row2, row.get_index() + 1)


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
	for btn in [music_btn, sfx_btn, master_vol_btn, speed_btn, dmg_num_btn, shake_btn, haptics_btn, reduced_motion_btn, text_size_btn, lever_side_btn, colorblind_btn, export_backup_btn, import_backup_btn, replay_tutorial_btn]:
		if btn != null:
			UIDesignSystem.style_button(btn, &"stone")
	UIDesignSystem.style_button(clear_save_btn, &"danger")
	UIDesignSystem.style_button(return_to_menu_btn, &"amber")
	UIDesignSystem.style_button(close_btn, &"primary")
	for btn in [music_btn, sfx_btn, master_vol_btn, speed_btn, dmg_num_btn, shake_btn, haptics_btn, reduced_motion_btn, text_size_btn, lever_side_btn, colorblind_btn, export_backup_btn, import_backup_btn, replay_tutorial_btn, clear_save_btn, return_to_menu_btn, close_btn]:
		if btn != null:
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
	if reduced_motion_btn != null:
		reduced_motion_btn.text = "Motion: Reduced" if bool(state.get("reduced_motion", false)) else "Motion: Full"
	if text_size_btn != null:
		text_size_btn.text = "Text: Large" if bool(state.get("text_scale_large", false)) else "Text: Normal"
	if lever_side_btn != null:
		lever_side_btn.text = "Lever: Left" if bool(state.get("lever_on_left", false)) else "Lever: Right"
	if colorblind_btn != null:
		colorblind_btn.text = "Palette: %s" % UIPalette.get_colorblind_mode_name(int(state.get("colorblind_mode", 0)))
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
