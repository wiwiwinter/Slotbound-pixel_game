class_name RunSetupModal
extends ColorRect

signal back_requested
signal start_run_requested(class_id: String, heat_level: int, mutator_id: String, custom_seed: int)

var selected_class_id: String = "ironclad"
var selected_heat_level: int = 0
var selected_mutator_id: String = "none"
var custom_seed_value: int = 0
var _seed_expanded: bool = false

var card_panel: PanelContainer = null
var back_button: Button = null
var title_label: Label = null
var hero_badge_label: Label = null
var heat_minus_btn: Button = null
var heat_value_label: Label = null
var heat_plus_btn: Button = null
var heat_desc_label: Label = null
var challenge_prev_btn: Button = null
var challenge_value_label: Label = null
var challenge_next_btn: Button = null
var challenge_desc_label: Label = null
var seed_toggle_btn: Button = null
var seed_panel: VBoxContainer = null
var seed_random_btn: Button = null
var seed_paste_btn: Button = null
var seed_status_label: Label = null
var shard_bonus_label: Label = null
var start_run_button: Button = null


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
	card_panel.name = "RunSetupCard"
	card_panel.custom_minimum_size = Vector2(336, 496)
	card_panel.clip_contents = true
	UIDesignSystem.style_cabinet_panel(card_panel, 12, 10)
	center.add_child(card_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card_panel.add_child(vbox)

	# Header Row
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	vbox.add_child(header)

	back_button = Button.new()
	back_button.name = "BackToHeroBtn"
	back_button.custom_minimum_size = Vector2(64, 44)
	back_button.text = "< Back"
	UIDesignSystem.style_button(back_button, &"stone")
	UIDesignSystem.attach_press_feedback(back_button)
	back_button.pressed.connect(func() -> void:
		HapticsHelper.tap()
		close_modal()
		back_requested.emit()
	)
	header.add_child(back_button)

	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 11)
	title_label.add_theme_color_override("font_color", Color("#FFF4D2"))
	title_label.add_theme_color_override("font_outline_color", Color("#3A0A12"))
	title_label.add_theme_constant_override("outline_size", 3)
	title_label.add_theme_stylebox_override("normal", UIDesignSystem.make_crimson_ribbon_box(14, 5))
	title_label.text = "NEW RUN 2/2: RULES"
	header.add_child(title_label)

	hero_badge_label = Label.new()
	hero_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_badge_label.add_theme_font_size_override("font_size", 10)
	hero_badge_label.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	vbox.add_child(hero_badge_label)

	# Section 1: Difficulty (Heat 0..5)
	var heat_box := PanelContainer.new()
	UIDesignSystem.style_recessed_box(heat_box, UIPalette.BORDER_IRON_DARK, 8, 6)
	vbox.add_child(heat_box)

	var heat_v := VBoxContainer.new()
	heat_v.add_theme_constant_override("separation", 4)
	heat_box.add_child(heat_v)

	var heat_hdr := Label.new()
	heat_hdr.text = "DIFFICULTY"
	heat_hdr.add_theme_font_size_override("font_size", 10)
	heat_hdr.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	heat_v.add_child(heat_hdr)

	var heat_row := HBoxContainer.new()
	heat_row.add_theme_constant_override("separation", 8)
	heat_v.add_child(heat_row)

	heat_minus_btn = Button.new()
	heat_minus_btn.name = "HeatMinusBtn"
	heat_minus_btn.custom_minimum_size = Vector2(48, 44)
	heat_minus_btn.text = "-"
	UIDesignSystem.style_button(heat_minus_btn, &"stone")
	UIDesignSystem.attach_press_feedback(heat_minus_btn)
	heat_minus_btn.pressed.connect(func() -> void:
		HapticsHelper.tap()
		set_heat_level(selected_heat_level - 1)
	)
	heat_row.add_child(heat_minus_btn)

	heat_value_label = Label.new()
	heat_value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heat_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heat_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heat_value_label.add_theme_font_size_override("font_size", 11)
	heat_value_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	heat_row.add_child(heat_value_label)

	heat_plus_btn = Button.new()
	heat_plus_btn.name = "HeatPlusBtn"
	heat_plus_btn.custom_minimum_size = Vector2(48, 44)
	heat_plus_btn.text = "+"
	UIDesignSystem.style_button(heat_plus_btn, &"stone")
	UIDesignSystem.attach_press_feedback(heat_plus_btn)
	heat_plus_btn.pressed.connect(func() -> void:
		HapticsHelper.tap()
		set_heat_level(selected_heat_level + 1)
	)
	heat_row.add_child(heat_plus_btn)

	heat_desc_label = Label.new()
	heat_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heat_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heat_desc_label.add_theme_font_size_override("font_size", 10)
	heat_desc_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	heat_v.add_child(heat_desc_label)

	# Section 2: Challenge (Mutators)
	var ch_box := PanelContainer.new()
	UIDesignSystem.style_recessed_box(ch_box, UIPalette.BORDER_IRON_DARK, 8, 6)
	vbox.add_child(ch_box)

	var ch_v := VBoxContainer.new()
	ch_v.add_theme_constant_override("separation", 4)
	ch_box.add_child(ch_v)

	var ch_hdr := Label.new()
	ch_hdr.text = "CHALLENGE"
	ch_hdr.add_theme_font_size_override("font_size", 10)
	ch_hdr.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	ch_v.add_child(ch_hdr)

	var ch_row := HBoxContainer.new()
	ch_row.add_theme_constant_override("separation", 8)
	ch_v.add_child(ch_row)

	challenge_prev_btn = Button.new()
	challenge_prev_btn.name = "ChallengePrevBtn"
	challenge_prev_btn.custom_minimum_size = Vector2(48, 44)
	challenge_prev_btn.text = "<"
	UIDesignSystem.style_button(challenge_prev_btn, &"stone")
	UIDesignSystem.attach_press_feedback(challenge_prev_btn)
	challenge_prev_btn.pressed.connect(func() -> void:
		HapticsHelper.tap()
		_step_mutator(-1)
	)
	ch_row.add_child(challenge_prev_btn)

	challenge_value_label = Label.new()
	challenge_value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	challenge_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	challenge_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	challenge_value_label.add_theme_font_size_override("font_size", 11)
	challenge_value_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	ch_row.add_child(challenge_value_label)

	challenge_next_btn = Button.new()
	challenge_next_btn.name = "ChallengeNextBtn"
	challenge_next_btn.custom_minimum_size = Vector2(48, 44)
	challenge_next_btn.text = ">"
	UIDesignSystem.style_button(challenge_next_btn, &"stone")
	UIDesignSystem.attach_press_feedback(challenge_next_btn)
	challenge_next_btn.pressed.connect(func() -> void:
		HapticsHelper.tap()
		_step_mutator(1)
	)
	ch_row.add_child(challenge_next_btn)

	challenge_desc_label = Label.new()
	challenge_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	challenge_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	challenge_desc_label.add_theme_font_size_override("font_size", 10)
	challenge_desc_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	ch_v.add_child(challenge_desc_label)

	# Section 3: Collapsible Advanced Seed
	seed_toggle_btn = Button.new()
	seed_toggle_btn.name = "SeedToggleBtn"
	seed_toggle_btn.custom_minimum_size = Vector2(0, 44)
	seed_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_toggle_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UIDesignSystem.style_button(seed_toggle_btn, &"stone")
	UIDesignSystem.attach_press_feedback(seed_toggle_btn)
	seed_toggle_btn.pressed.connect(func() -> void:
		HapticsHelper.tap()
		_seed_expanded = not _seed_expanded
		_refresh_seed_ui()
	)
	vbox.add_child(seed_toggle_btn)

	seed_panel = VBoxContainer.new()
	seed_panel.name = "SeedPanel"
	seed_panel.visible = false
	seed_panel.add_theme_constant_override("separation", 4)
	vbox.add_child(seed_panel)

	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 6)
	seed_panel.add_child(seed_row)

	seed_random_btn = Button.new()
	seed_random_btn.name = "SeedRandomBtn"
	seed_random_btn.custom_minimum_size = Vector2(0, 44)
	seed_random_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_random_btn.text = "Random"
	UIDesignSystem.style_button(seed_random_btn, &"selected")
	UIDesignSystem.attach_press_feedback(seed_random_btn)
	seed_random_btn.pressed.connect(func() -> void:
		HapticsHelper.tap()
		set_custom_seed_code("")
	)
	seed_row.add_child(seed_random_btn)

	seed_paste_btn = Button.new()
	seed_paste_btn.name = "SeedPasteBtn"
	seed_paste_btn.custom_minimum_size = Vector2(0, 44)
	seed_paste_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_paste_btn.text = "Paste SB-Code"
	UIDesignSystem.style_button(seed_paste_btn, &"stone")
	UIDesignSystem.attach_press_feedback(seed_paste_btn)
	seed_paste_btn.pressed.connect(_on_paste_seed_pressed)
	seed_row.add_child(seed_paste_btn)

	seed_status_label = Label.new()
	seed_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seed_status_label.add_theme_font_size_override("font_size", 10)
	seed_status_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	seed_panel.add_child(seed_status_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	shard_bonus_label = Label.new()
	shard_bonus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shard_bonus_label.add_theme_font_size_override("font_size", 11)
	shard_bonus_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	vbox.add_child(shard_bonus_label)

	start_run_button = Button.new()
	start_run_button.name = "StartRunBtn"
	start_run_button.custom_minimum_size = Vector2(0, 48)
	start_run_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_run_button.text = "START RUN"
	UIDesignSystem.style_button(start_run_button, &"primary")
	UIDesignSystem.attach_press_feedback(start_run_button)
	start_run_button.pressed.connect(func() -> void:
		HapticsHelper.hit()
		start_run_requested.emit(selected_class_id, selected_heat_level, selected_mutator_id, custom_seed_value)
	)
	vbox.add_child(start_run_button)


func open_modal(class_id: String, heat: int, mutator_id: String) -> void:
	selected_class_id = class_id
	selected_heat_level = clampi(heat, 0, 5)
	selected_mutator_id = mutator_id if not SaveManager.get_mutator_def(mutator_id).is_empty() else "none"
	# Never remember a pasted seed across runs.
	custom_seed_value = 0
	_seed_expanded = false
	_refresh_all()
	visible = true
	UIMotion.pop_in(card_panel)
	start_run_button.grab_focus()


func close_modal() -> void:
	visible = false


func set_heat_level(lv: int) -> void:
	selected_heat_level = clampi(lv, 0, 5)
	_refresh_all()


func set_mutator_id(mid: String) -> void:
	selected_mutator_id = mid if not SaveManager.get_mutator_def(mid).is_empty() else "none"
	_refresh_all()


func _step_mutator(delta: int) -> void:
	var defs := SaveManager.MUTATOR_DEFS
	var idx := 0
	for i in range(defs.size()):
		if String(defs[i]["id"]) == selected_mutator_id:
			idx = i
			break
	var next_idx := posmod(idx + delta, defs.size())
	selected_mutator_id = String(defs[next_idx]["id"])
	_refresh_all()


func set_custom_seed_code(code: String) -> bool:
	var parsed := RunProgressionController.parse_seed_code(code)
	if parsed != 0:
		custom_seed_value = parsed
		_refresh_seed_ui()
		return true
	custom_seed_value = 0
	_refresh_seed_ui()
	return false


func _on_paste_seed_pressed() -> void:
	var clip := DisplayServer.clipboard_get() if DisplayServer.get_name() != "headless" else ""
	if not set_custom_seed_code(clip):
		seed_status_label.text = "No valid SB-XXXXXX code in clipboard."
		seed_status_label.add_theme_color_override("font_color", UIPalette.TEXT_HP)


func _refresh_all() -> void:
	var cdef := HeroClassData.get_class_def(selected_class_id)
	hero_badge_label.text = "Hero: %s" % String(cdef.get("title", "Ironclad"))
	hero_badge_label.add_theme_color_override("font_color", UIDesignSystem.get_class_accent(selected_class_id))

	heat_value_label.text = "HEAT %d" % selected_heat_level
	heat_minus_btn.disabled = selected_heat_level <= 0
	heat_plus_btn.disabled = selected_heat_level >= 5
	var rule_summary := RunProgressionController.get_heat_rule_summary(selected_heat_level)
	if selected_heat_level == 0:
		heat_desc_label.text = "%s - Standard foes" % rule_summary
	else:
		heat_desc_label.text = "+%d%% foe HP & Atk, +%d Skull wt, +%d%% Shards\n%s" % [
			selected_heat_level * 12,
			selected_heat_level,
			selected_heat_level * 25,
			rule_summary,
		]

	var mdef := SaveManager.get_mutator_def(selected_mutator_id)
	var mtitle := String(mdef.get("title", "None"))
	var mdesc := String(mdef.get("desc", "Standard rules."))
	var mbonus := roundi(float(mdef.get("shard_bonus", 0.0)) * 100.0)
	challenge_value_label.text = mtitle
	challenge_value_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD if mbonus > 0 else UIPalette.TEXT_PRIMARY)
	challenge_desc_label.text = mdesc

	var total_bonus := selected_heat_level * 25 + mbonus
	shard_bonus_label.text = "Shard Bonus: +%d%%" % total_bonus
	_refresh_seed_ui()


func _refresh_seed_ui() -> void:
	var arrow := "v" if _seed_expanded else ">"
	var seed_txt := RunProgressionController.format_seed_code(custom_seed_value) if custom_seed_value != 0 else "Random"
	seed_toggle_btn.text = "%s Advanced: Seed (%s)" % [arrow, seed_txt]
	seed_panel.visible = _seed_expanded
	UIDesignSystem.style_button(seed_random_btn, &"selected" if custom_seed_value == 0 else &"stone")
	UIDesignSystem.style_button(seed_paste_btn, &"selected" if custom_seed_value != 0 else &"stone")
	if custom_seed_value != 0:
		seed_status_label.text = "Using seed %s (for this run only)" % seed_txt
		seed_status_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	else:
		seed_status_label.text = "Random dungeon seed"
		seed_status_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
