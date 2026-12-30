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
var resume_btn: Button = null
var pause_top_box: VBoxContainer = null
var run_info_label: Label = null
var _run_info_pill: PanelContainer = null
var _volume_gauge: Control = null
var _tab_buttons: Array[Button] = []
var _tab_pages: Array[VBoxContainer] = []
var _active_tab: int = 0
var _confirming_clear: bool = false


class _PixelVolumeBar extends Control:
	var volume_pct: int = 100

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(46, 16)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var segs := 4
		var gap := 2.0
		var seg_w := floorf((size.x - gap * float(segs - 1)) / float(segs))
		var h := floorf(size.y)
		if seg_w < 4.0 or h < 6.0:
			return
		var filled := clampi(roundi(float(volume_pct) / 25.0), 0, segs)
		for i in range(segs):
			var x := float(i) * (seg_w + gap)
			draw_rect(Rect2(x, 0.0, seg_w, h), Color("#140F1C"))
			if i < filled:
				var c := Color("#4CC970") if i < 3 else Color("#F5C14B")
				draw_rect(Rect2(x + 1.0, 1.0, seg_w - 2.0, h - 2.0), c)
				draw_rect(Rect2(x + 1.0, 1.0, seg_w - 2.0, 2.0), c.lightened(0.28))
			else:
				draw_rect(Rect2(x + 1.0, 1.0, seg_w - 2.0, h - 2.0), Color("#251D30"))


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
	for lbl in [audio_section_label, gameplay_section_label, save_section_label]:
		if lbl != null:
			if lbl.get_parent() != null:
				lbl.get_parent().remove_child(lbl)
			lbl.queue_free()
	if status_label != null and status_label.get_parent() != null:
		status_label.get_parent().remove_child(status_label)
	# Remove old uneven row containers.
	for child in card_vbox.get_children():
		if child != title_label:
			card_vbox.remove_child(child)
			child.queue_free()

	# Run status pill (shown under Crimson Ribbon when paused in battle)
	_run_info_pill = PanelContainer.new()
	_run_info_pill.name = "RunInfoPill"
	_run_info_pill.visible = false
	UIDesignSystem.style_recessed_box(_run_info_pill, UIPalette.BORDER_IRON_DARK, 12, 5)
	run_info_label = Label.new()
	run_info_label.name = "RunInfoLabel"
	run_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	run_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIDesignSystem.apply_number_font(run_info_label, 10)
	run_info_label.add_theme_color_override("font_color", Color("#7CE8FF"))
	_run_info_pill.add_child(run_info_label)
	card_vbox.add_child(_run_info_pill)

	# 4 Category Tabs: Audio | Display | Access | Save
	var tab_row := HBoxContainer.new()
	tab_row.name = "SettingsTabsRow"
	tab_row.add_theme_constant_override("separation", 4)
	_tab_buttons.clear()
	_tab_pages.clear()
	var tab_names := ["Audio", "Display", "Access", "Save"]
	for i in range(tab_names.size()):
		var tb := Button.new()
		tb.name = "SettingsTab%d" % i
		tb.custom_minimum_size = Vector2(44, 44)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.clip_text = true
		tb.text = tab_names[i]
		UIDesignSystem.style_button(tb, &"primary" if i == 0 else &"stone")
		UIDesignSystem.attach_press_feedback(tb)
		var idx := i
		tb.pressed.connect(func() -> void:
			HapticsHelper.tap()
			select_tab(idx)
		)
		tab_row.add_child(tb)
		_tab_buttons.append(tb)
	card_vbox.add_child(tab_row)

	var pages_host := VBoxContainer.new()
	pages_host.name = "SettingsPagesHost"
	pages_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages_host.add_theme_constant_override("separation", 6)
	card_vbox.add_child(pages_host)

	# Tab 0: Audio
	var audio_page := VBoxContainer.new()
	audio_page.name = "AudioPage"
	audio_page.add_theme_constant_override("separation", 6)
	_add_switch_row(audio_page, "Music", music_btn)
	_add_switch_row(audio_page, "Sound effects", sfx_btn)
	_add_volume_row(audio_page, "Master vol", master_vol_btn)
	pages_host.add_child(audio_page)
	_tab_pages.append(audio_page)

	# Tab 1: Display
	var display_page := VBoxContainer.new()
	display_page.name = "DisplayPage"
	display_page.add_theme_constant_override("separation", 6)
	_add_switch_row(display_page, "Spin speed", speed_btn)
	_add_switch_row(display_page, "Damage numbers", dmg_num_btn)
	_add_switch_row(display_page, "Screen shake", shake_btn)
	_add_switch_row(display_page, "Vibration", haptics_btn)
	pages_host.add_child(display_page)
	_tab_pages.append(display_page)

	# Tab 2: Accessibility (Colorblind mode removed per user preference)
	var access_page := VBoxContainer.new()
	access_page.name = "AccessPage"
	access_page.add_theme_constant_override("separation", 6)
	_add_switch_row(access_page, "Reduced motion", reduced_motion_btn)
	_add_switch_row(access_page, "Text size", text_size_btn)
	_add_switch_row(access_page, "Lever side", lever_side_btn)
	if colorblind_btn != null:
		colorblind_btn.visible = false
	pages_host.add_child(access_page)
	_tab_pages.append(access_page)

	# Tab 3: Save Data
	var save_page := VBoxContainer.new()
	save_page.name = "SavePage"
	save_page.add_theme_constant_override("separation", 6)
	var hint_card := PanelContainer.new()
	UIDesignSystem.style_recessed_box(hint_card, UIPalette.BORDER_IRON_DARK, 12, 6)
	var backup_hint := Label.new()
	backup_hint.name = "BackupScopeHint"
	backup_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	backup_hint.add_theme_font_size_override("font_size", 10)
	backup_hint.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	backup_hint.text = "Includes Shards, unlocks and settings. Does not include the current run."
	hint_card.add_child(backup_hint)
	save_page.add_child(hint_card)
	var data_row := HBoxContainer.new()
	data_row.add_theme_constant_override("separation", 6)
	for db in [export_backup_btn, import_backup_btn]:
		if db != null:
			db.custom_minimum_size = Vector2(0, 44)
			db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			data_row.add_child(db)
	save_page.add_child(data_row)
	if replay_tutorial_btn != null:
		replay_tutorial_btn.custom_minimum_size = Vector2(0, 44)
		replay_tutorial_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		save_page.add_child(replay_tutorial_btn)
	var save_spacer := Control.new()
	save_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	save_page.add_child(save_spacer)
	if clear_save_btn != null:
		clear_save_btn.custom_minimum_size = Vector2(0, 44)
		clear_save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		save_page.add_child(clear_save_btn)
	pages_host.add_child(save_page)
	_tab_pages.append(save_page)

	if status_label != null:
		card_vbox.add_child(status_label)

	# Classic RPG Footer: RESUME + SAVE & QUIT at the bottom when paused in battle
	pause_top_box = VBoxContainer.new()
	pause_top_box.name = "PauseTopBox"
	pause_top_box.visible = false
	pause_top_box.add_theme_constant_override("separation", 6)
	var pause_row := HBoxContainer.new()
	pause_row.add_theme_constant_override("separation", 8)
	resume_btn = Button.new()
	resume_btn.name = "ResumeBattleBtn"
	resume_btn.custom_minimum_size = Vector2(0, 44)
	resume_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resume_btn.text = "RESUME"
	UIDesignSystem.style_button(resume_btn, &"primary")
	UIDesignSystem.attach_press_feedback(resume_btn)
	resume_btn.pressed.connect(close_modal)
	pause_row.add_child(resume_btn)
	if return_to_menu_btn != null:
		return_to_menu_btn.custom_minimum_size = Vector2(0, 44)
		return_to_menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return_to_menu_btn.text = "SAVE & QUIT"
		pause_row.add_child(return_to_menu_btn)
	pause_top_box.add_child(pause_row)
	card_vbox.add_child(pause_top_box)

	if close_btn != null:
		close_btn.custom_minimum_size = Vector2(0, 44)
		close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		close_btn.text = "Close" if OS.has_feature("mobile") else "Close (Esc)"
		card_vbox.add_child(close_btn)
	select_tab(0)


func select_tab(tab_idx: int) -> void:
	_active_tab = clampi(tab_idx, 0, maxi(0, _tab_pages.size() - 1))
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == _active_tab)
	for i in range(_tab_buttons.size()):
		UIDesignSystem.style_button(_tab_buttons[i], &"primary" if i == _active_tab else &"stone")


func _add_switch_row(parent_vbox: VBoxContainer, caption: String, btn: Button) -> void:
	if parent_vbox == null or btn == null:
		return
	var card := PanelContainer.new()
	UIDesignSystem.style_recessed_box(card, UIPalette.BORDER_IRON_DARK, 12, 3)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(row)
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIDesignSystem.apply_number_font(lbl, 11)
	lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	lbl.text = caption
	row.add_child(lbl)
	btn.custom_minimum_size = Vector2(84, 44)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	UIDesignSystem.apply_number_font(btn, 10)
	row.add_child(btn)
	parent_vbox.add_child(card)


func _add_volume_row(parent_vbox: VBoxContainer, caption: String, btn: Button) -> void:
	if parent_vbox == null or btn == null:
		return
	var card := PanelContainer.new()
	UIDesignSystem.style_recessed_box(card, UIPalette.BORDER_IRON_DARK, 12, 3)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(row)
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIDesignSystem.apply_number_font(lbl, 11)
	lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	lbl.text = caption
	row.add_child(lbl)
	_volume_gauge = _PixelVolumeBar.new()
	row.add_child(_volume_gauge)
	btn.custom_minimum_size = Vector2(64, 44)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	UIDesignSystem.apply_number_font(btn, 10)
	row.add_child(btn)
	parent_vbox.add_child(card)


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if card_panel != null and not card_panel.get_global_rect().has_point(event.global_position):
			close_modal()
			accept_event()


func _apply_styles() -> void:
	# Clean dark-iron & antique-brass 9-slice frame (matches Battle Screen, replaces raw tiled brown planks!)
	var chassis_tex := UIDesignSystem.get_kit_tex("slot_cabinet_chassis.png")
	if chassis_tex != null:
		var csb := StyleBoxTexture.new()
		csb.texture = chassis_tex
		csb.texture_margin_left = 10.0
		csb.texture_margin_right = 10.0
		csb.texture_margin_top = 10.0
		csb.texture_margin_bottom = 10.0
		csb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		csb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		csb.content_margin_left = 12.0
		csb.content_margin_right = 12.0
		csb.content_margin_top = 12.0
		csb.content_margin_bottom = 12.0
		card_panel.add_theme_stylebox_override("panel", csb)
	else:
		UIDesignSystem.style_cabinet_panel(card_panel, 12, 10)
	card_panel.custom_minimum_size = Vector2(316, 430)
	card_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.custom_minimum_size = Vector2(0, 32)
	title_label.add_theme_color_override("font_color", Color("#FFF4D2"))
	title_label.add_theme_color_override("font_outline_color", Color("#3A0A12"))
	title_label.add_theme_constant_override("outline_size", 3)
	title_label.add_theme_stylebox_override("normal", UIDesignSystem.make_crimson_ribbon_box(16, 2))
	# Wrap the shared pages_host container in a recessed Dark-Vellum Grimoire Page (zero stretched wood!)
	if not _tab_pages.is_empty():
		var host := _tab_pages[0].get_parent()
		if host != null and host.get_parent() != null and not (host.get_parent() is PanelContainer and host.get_parent().name == "SettingsPagesTray"):
			var h_parent := host.get_parent()
			var h_idx := host.get_index()
			h_parent.remove_child(host)
			var tray := PanelContainer.new()
			tray.name = "SettingsPagesTray"
			tray.size_flags_vertical = Control.SIZE_EXPAND_FILL
			UIDesignSystem.style_grimoire_page(tray, 8, 8)
			tray.add_child(host)
			h_parent.add_child(tray)
			h_parent.move_child(tray, h_idx)
	select_tab(_active_tab)
	for lbl in [audio_section_label, gameplay_section_label, save_section_label]:
		if is_instance_valid(lbl):
			lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	status_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	for btn in [music_btn, sfx_btn, master_vol_btn, speed_btn, dmg_num_btn, shake_btn, haptics_btn, reduced_motion_btn, text_size_btn, lever_side_btn, colorblind_btn, export_backup_btn, import_backup_btn, replay_tutorial_btn]:
		if btn != null:
			UIDesignSystem.style_button(btn, &"stone")
	UIDesignSystem.style_button(clear_save_btn, &"danger")
	UIDesignSystem.style_button(return_to_menu_btn, &"stone")
	UIDesignSystem.style_button(close_btn, &"danger")
	for btn in [music_btn, sfx_btn, master_vol_btn, speed_btn, dmg_num_btn, shake_btn, haptics_btn, reduced_motion_btn, text_size_btn, lever_side_btn, colorblind_btn, export_backup_btn, import_backup_btn, replay_tutorial_btn, clear_save_btn, return_to_menu_btn, close_btn]:
		if btn != null:
			UIDesignSystem.attach_press_feedback(btn)


func open_modal(show_return_to_menu: bool, state: Dictionary) -> void:
	_confirming_clear = false
	clear_save_btn.text = "Clear Active Run Save"
	if pause_top_box != null:
		pause_top_box.visible = show_return_to_menu
	return_to_menu_btn.visible = show_return_to_menu
	if close_btn != null:
		close_btn.visible = not show_return_to_menu
	if run_info_label != null:
		var rline := String(state.get("run_summary_line", ""))
		run_info_label.text = rline
		var show_info := show_return_to_menu and not rline.is_empty()
		run_info_label.visible = show_info
		if _run_info_pill != null:
			_run_info_pill.visible = show_info
	title_label.text = "Pause & Settings" if show_return_to_menu else "Settings"
	status_label.text = "All preferences save automatically."
	status_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	sync_labels(state)
	select_tab(0)
	visible = true
	UIMotion.pop_in(card_panel)
	if show_return_to_menu and resume_btn != null:
		resume_btn.grab_focus()
	else:
		music_btn.grab_focus()


func close_modal() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func sync_labels(state: Dictionary) -> void:
	var music_on := not bool(state.get("music_muted", false))
	var sfx_on := not bool(state.get("sfx_muted", false))
	var vol_pct := int(state.get("master_volume_pct", 100))
	var dmg_on := bool(state.get("show_damage_numbers", true))
	var shake_on := not bool(state.get("reduced_shake", false))
	var haptics_on := bool(state.get("haptics_enabled", true))
	var red_motion := bool(state.get("reduced_motion", false))

	music_btn.text = "On" if music_on else "Off"
	UIDesignSystem.style_button(music_btn, &"emerald" if music_on else &"stone")
	sfx_btn.text = "On" if sfx_on else "Off"
	UIDesignSystem.style_button(sfx_btn, &"emerald" if sfx_on else &"stone")
	master_vol_btn.text = "%d%%" % vol_pct
	UIDesignSystem.style_button(master_vol_btn, &"emerald" if vol_pct > 0 else &"stone")
	if _volume_gauge != null and _volume_gauge is _PixelVolumeBar:
		(_volume_gauge as _PixelVolumeBar).volume_pct = vol_pct
		_volume_gauge.queue_redraw()
	var spd := String(state.get("speed_label", "Speed: 1x"))
	speed_btn.text = spd.replace("Speed: ", "")
	dmg_num_btn.text = "On" if dmg_on else "Off"
	UIDesignSystem.style_button(dmg_num_btn, &"emerald" if dmg_on else &"stone")
	shake_btn.text = "On" if shake_on else "Reduced"
	UIDesignSystem.style_button(shake_btn, &"emerald" if shake_on else &"stone")
	haptics_btn.text = "On" if haptics_on else "Off"
	UIDesignSystem.style_button(haptics_btn, &"emerald" if haptics_on else &"stone")
	if reduced_motion_btn != null:
		reduced_motion_btn.text = "On" if red_motion else "Off"
		UIDesignSystem.style_button(reduced_motion_btn, &"emerald" if red_motion else &"stone")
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
