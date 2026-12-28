class_name DailyChallengeModal
extends ColorRect

signal back_requested
signal start_daily_requested

var card_panel: PanelContainer = null
var date_label: Label = null
var rule_title_label: Label = null
var rule_desc_label: Label = null
var fair_note_label: Label = null
var streak_label: Label = null
var back_button: Button = null
var start_button: Button = null


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ModalBackdrop.attach(self, "res://assets/sprites/environment/boss_throne_bg.png", 0.68)
	_build_ui()


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	card_panel = PanelContainer.new()
	card_panel.name = "DailyChallengeCard"
	card_panel.custom_minimum_size = Vector2(328, 336)
	card_panel.clip_contents = true
	UIDesignSystem.style_card(card_panel, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 12, 10)
	center.add_child(card_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card_panel.add_child(vbox)

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	title.text = "DAILY CHALLENGE"
	vbox.add_child(title)

	date_label = Label.new()
	date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	date_label.add_theme_font_size_override("font_size", 10)
	date_label.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	vbox.add_child(date_label)

	var rule_box := PanelContainer.new()
	UIDesignSystem.style_recessed_box(rule_box, UIPalette.BORDER_IRON_DARK, 10, 8)
	vbox.add_child(rule_box)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	rule_box.add_child(rv)

	var rhdr := Label.new()
	rhdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rhdr.add_theme_font_size_override("font_size", 10)
	rhdr.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	rhdr.text = "TODAY'S HOUSE RULE"
	rv.add_child(rhdr)

	rule_title_label = Label.new()
	rule_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rule_title_label.add_theme_font_size_override("font_size", 11)
	rule_title_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	rv.add_child(rule_title_label)

	rule_desc_label = Label.new()
	rule_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rule_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rule_desc_label.add_theme_font_size_override("font_size", 10)
	rule_desc_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	rv.add_child(rule_desc_label)

	fair_note_label = Label.new()
	fair_note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fair_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fair_note_label.add_theme_font_size_override("font_size", 10)
	fair_note_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	fair_note_label.text = "Locked to Heat 0 & Standard rules so everyone plays the same seeded dungeon."
	vbox.add_child(fair_note_label)

	streak_label = Label.new()
	streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	streak_label.add_theme_font_size_override("font_size", 10)
	streak_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	vbox.add_child(streak_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	back_button = Button.new()
	back_button.name = "DailyBackBtn"
	back_button.custom_minimum_size = Vector2(96, 46)
	back_button.text = "Back"
	UIDesignSystem.style_button(back_button, &"stone")
	UIDesignSystem.attach_press_feedback(back_button)
	back_button.pressed.connect(func() -> void:
		HapticsHelper.tap()
		close_modal()
		back_requested.emit()
	)
	btn_row.add_child(back_button)

	start_button = Button.new()
	start_button.name = "StartDailyBtn"
	start_button.custom_minimum_size = Vector2(0, 46)
	start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_button.text = "START DAILY"
	UIDesignSystem.style_button(start_button, &"primary")
	UIDesignSystem.attach_press_feedback(start_button)
	start_button.pressed.connect(func() -> void:
		HapticsHelper.hit()
		start_daily_requested.emit()
	)
	btn_row.add_child(start_button)


func open_modal(save_manager: SaveManager) -> void:
	var d := Time.get_date_dict_from_system(true)
	var daily_seed := int(d.get("year", 2026)) * 10000 + int(d.get("month", 1)) * 100 + int(d.get("day", 1))
	var date_key := "%04d-%02d-%02d" % [int(d.get("year", 2026)), int(d.get("month", 1)), int(d.get("day", 1))]
	var mod := SaveManager.get_daily_modifier_for_seed(daily_seed)
	var streak := save_manager.daily_streak if save_manager != null else 0
	var done := save_manager != null and save_manager.last_daily_date == date_key

	date_label.text = "UTC %s" % date_key
	rule_title_label.text = String(mod.get("title", "Standard"))
	rule_desc_label.text = String(mod.get("desc", ""))
	streak_label.text = ("Daily Streak: %d | Completed Today" % streak) if done else ("Daily Streak: %d | Available Today" % streak)
	start_button.text = "REPLAY DAILY" if done else "START DAILY"

	visible = true
	UIMotion.pop_in(card_panel)
	start_button.grab_focus()


func close_modal() -> void:
	visible = false
