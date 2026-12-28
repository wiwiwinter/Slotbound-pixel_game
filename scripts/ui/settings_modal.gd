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
	_rebuild_clean_switch_layout()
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
	export_backup_btn.text = "Back up progress"
	row2.add_child(export_backup_btn)

	import_backup_btn = Button.new()
	import_backup_btn.name = "ImportBackupBtn"
	import_backup_btn.custom_minimum_size = Vector2(68, 44)
	import_backup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	import_backup_btn.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	import_backup_btn.text = "Restore progress"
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


func _rebuild_clean_switch_layout() -> void:
	if card_panel == null or title_label == null:
		return
	var card_vbox := title_label.get_parent() as VBoxContainer
	if card_vbox == null:
		return
	# Detach all functional buttons so we can place them in clean labeled switch rows.
	var all_btns: Array[Button] = [
		music_btn, sfx_btn, master_vol_btn,
		speed_btn, dmg_num_btn, shake_btn, haptics_btn,
		reduced_motion_btn, text_size_btn, lever_side_btn, colorblind_btn,
		export_backup_btn, import_backup_btn, replay_tutorial_btn,
		clear_save_btn, return_to_menu_btn, close_btn,
	]
	for b in all_btns:
		if b != null and b.get_parent() != null:
			b.get_parent().remove_child(b)
	for lbl in [audio_section_label, gameplay_section_label, save_section_label, status_label]:
		if lbl != null and lbl.get_parent() != null:
			lbl.get_parent().remove_child(lbl)
	# Remove old uneven row containers.
	for child in card_vbox.get_children():
		if child != title_label:
			card_vbox.remove_child(child)
			child.queue_free()

	var scroll := ScrollContainer.new()
	scroll.name = "SettingsScroll"
	scroll.custom_minimum_size = Vector2(296, 360)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UIDesignSystem.configure_touch_scroll(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 14)
	var list := VBoxContainer.new()
	list.name = "SettingsList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	pad.add_child(list)
	scroll.add_child(pad)
	card_vbox.add_child(scroll)

	# 1. Audio
	audio_section_label.text = "Audio"
	list.add_child(audio_section_label)
	_add_switch_row(list, "Music", music_btn)
	_add_switch_row(list, "Sound effects", sfx_btn)
	_add_switch_row(list, "Master volume", master_vol_btn)

	# 2. Display
	gameplay_section_label.text = "Display"
	list.add_child(gameplay_section_label)
	_add_switch_row(list, "Spin speed", speed_btn)
	_add_switch_row(list, "Damage numbers", dmg_num_btn)
	_add_switch_row(list, "Screen shake", shake_btn)
	_add_switch_row(list, "Vibration", haptics_btn)

	# 3. Accessibility
	var acc_hdr := Label.new()
	acc_hdr.add_theme_font_size_override("font_size", 10)
	acc_hdr.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	acc_hdr.text = "Accessibility"
	list.add_child(acc_hdr)
	_add_switch_row(list, "Reduced motion", reduced_motion_btn)
	_add_switch_row(list, "Text size", text_size_btn)
	_add_switch_row(list, "Lever side", lever_side_btn)
	_add_switch_row(list, "Colorblind palette", colorblind_btn)

	# 4. Data
	save_section_label.text = "Save Data"
	list.add_child(save_section_label)
	var backup_hint := Label.new()
	backup_hint.name = "BackupScopeHint"
	backup_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	backup_hint.add_theme_font_size_override("font_size", 10)
	backup_hint.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	backup_hint.text = "Includes Shards, unlocks and settings. Does not include the current run."
	list.add_child(backup_hint)
	var data_row := HBoxContainer.new()
	data_row.add_theme_constant_override("separation", 6)
	for db in [export_backup_btn, import_backup_btn]:
		if db != null:
			db.custom_minimum_size = Vector2(0, 44)
			db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			data_row.add_child(db)
	list.add_child(data_row)
	if replay_tutorial_btn != null:
		replay_tutorial_btn.custom_minimum_size = Vector2(0, 44)
		replay_tutorial_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(replay_tutorial_btn)
	if return_to_menu_btn != null:
		return_to_menu_btn.custom_minimum_size = Vector2(0, 44)
		return_to_menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(return_to_menu_btn)
	if clear_save_btn != null:
		clear_save_btn.custom_minimum_size = Vector2(0, 44)
		clear_save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(clear_save_btn)

	if status_label != null:
		card_vbox.add_child(status_label)
	if close_btn != null:
		close_btn.custom_minimum_size = Vector2(0, 44)
		close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_vbox.add_child(close_btn)


func _add_switch_row(parent_vbox: VBoxContainer, caption: String, btn: Button) -> void:
	if parent_vbox == null or btn == null:
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	lbl.text = caption
	row.add_child(lbl)
	btn.custom_minimum_size = Vector2(104, 44)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	UIDesignSystem.apply_number_font(btn, 11)
	row.add_child(btn)
	parent_vbox.add_child(row)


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
	UIDesignSystem.style_button(return_to_menu_btn, &"stone")
	UIDesignSystem.style_button(close_btn, &"stone")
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
	music_btn.text = "Off" if bool(state.get("music_muted", false)) else "On"
	sfx_btn.text = "Off" if bool(state.get("sfx_muted", false)) else "On"
	master_vol_btn.text = "%d%%" % int(state.get("master_volume_pct", 100))
	var spd := String(state.get("speed_label", "Speed: 1x"))
	speed_btn.text = spd.replace("Speed: ", "")
	dmg_num_btn.text = "On" if bool(state.get("show_damage_numbers", true)) else "Off"
	shake_btn.text = "Reduced" if bool(state.get("reduced_shake", false)) else "On"
	haptics_btn.text = "On" if bool(state.get("haptics_enabled", true)) else "Off"
	if reduced_motion_btn != null:
		reduced_motion_btn.text = "On" if bool(state.get("reduced_motion", false)) else "Off"
	if text_size_btn != null:
		text_size_btn.text = "Large" if bool(state.get("text_scale_large", false)) else "Normal"
	if lever_side_btn != null:
		lever_side_btn.text = "Left" if bool(state.get("lever_on_left", false)) else "Right"
	if colorblind_btn != null:
		colorblind_btn.text = UIPalette.get_colorblind_mode_name(int(state.get("colorblind_mode", 0)))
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
