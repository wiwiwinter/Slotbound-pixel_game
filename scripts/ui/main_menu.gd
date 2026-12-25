extends Control
class_name MainMenu

signal play_new_run_requested
signal choose_hero_requested
signal daily_run_requested
signal class_cycle_requested
signal heat_cycle_requested
signal mutator_cycle_requested
signal continue_run_requested
signal hub_requested
signal settings_requested
signal how_to_play_requested
signal quit_requested

@onready var menu_scroll: ScrollContainer = %MenuScroll
@onready var ember_particles: CPUParticles2D = %EmberParticles
@onready var menu_card: PanelContainer = %MenuCard
@onready var hero_banner: PanelContainer = %HeroBanner
@onready var hero_preview: TextureRect = %HeroPreview
@onready var boss_preview: TextureRect = %BossPreview
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var meta_summary_panel: PanelContainer = %MetaSummaryPanel
@onready var meta_summary_label: Label = %MetaSummaryLabel
@onready var mode_caption_label: Label = %ModeCaptionLabel
@onready var class_cycle_button: Button = %ClassCycleButton
@onready var heat_cycle_button: Button = %HeatCycleButton
@onready var daily_run_button: Button = %DailyRunButton
@onready var class_summary_label: Label = %ClassSummaryLabel
@onready var continue_button: Button = %ContinueButton
@onready var play_button: Button = %PlayButton
@onready var select_hero_button: Button = %SelectHeroButton
@onready var hub_button: Button = %HubButton
@onready var settings_button: Button = %SettingsButton
@onready var how_to_play_button: Button = %HowToPlayButton
@onready var quit_button: Button = %QuitButton
@onready var version_label: Label = %VersionLabel

var hero_animator: CombatantAnimator
var boss_animator: CombatantAnimator
var _has_active_save: bool = false
var _new_run_confirm_armed: bool = false
var _last_input_was_touch: bool = false
var custom_seed_value: int = 0
var seed_button: Button = null
var mutator_button: Button = null
var _torch_fx: _TitleTorchFlicker = null


class _TitleTorchFlicker extends Control:
	var _t: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		set_process(not UIMotion.reduced_motion)

	func _process(delta: float) -> void:
		if UIMotion.reduced_motion:
			set_process(false)
			queue_redraw()
			return
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 120.0 or h < 60.0:
			return
		var flick := 0.78 + 0.22 * sin(_t * 9.5) * cos(_t * 4.3)
		var ly := floorf(h * 0.42)
		for tx: float in [13.0, w - 13.0]:
			draw_circle(Vector2(tx, ly), 22.0 * flick, Color(1.0, 0.56, 0.16, 0.14 * flick))
			draw_circle(Vector2(tx, ly), 11.0 * flick, Color(1.0, 0.80, 0.30, 0.22 * flick))
			if not UIMotion.reduced_motion:
				var sp_y: float = ly - 8.0 - fmod(_t * 14.0 + tx * 0.1, 18.0)
				var sp_x: float = tx + (2.0 if int(floorf(_t * 5.0 + tx)) % 2 == 0 else -2.0)
				draw_rect(Rect2(floorf(sp_x), floorf(sp_y), 2.0, 2.0), Color(1.0, 0.88, 0.42, 0.85))


func _ready() -> void:
	hero_animator = CombatantAnimator.new()
	add_child(hero_animator)
	hero_animator.bind_sprite(hero_preview)

	boss_animator = CombatantAnimator.new()
	add_child(boss_animator)
	boss_animator.bind_sprite(boss_preview)
	var boss_sheet := CombatantAnimator.get_enemy_idle_sheet(boss_preview.texture)
	if boss_sheet != null:
		boss_animator.set_sprite_sheet(boss_sheet, 4)

	_apply_styles()
	_build_seed_button()
	# M7: Hide Exit button on mobile builds where OS handles app switching
	if OS.has_feature("mobile"):
		quit_button.visible = false

	# M6: Anchor embers dynamically to bottom edge across tall phones
	resized.connect(_sync_ember_bounds)
	_sync_ember_bounds()

	class_cycle_button.pressed.connect(func() -> void: class_cycle_requested.emit())
	heat_cycle_button.pressed.connect(func() -> void: heat_cycle_requested.emit())
	daily_run_button.pressed.connect(func() -> void: daily_run_requested.emit())
	continue_button.pressed.connect(func() -> void: continue_run_requested.emit())
	play_button.pressed.connect(_on_play_button_pressed)
	select_hero_button.pressed.connect(func() -> void: choose_hero_requested.emit())
	hub_button.pressed.connect(func() -> void: hub_requested.emit())
	settings_button.pressed.connect(func() -> void: settings_requested.emit())
	how_to_play_button.pressed.connect(func() -> void: how_to_play_requested.emit())
	quit_button.pressed.connect(func() -> void: quit_requested.emit())


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_last_input_was_touch = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_last_input_was_touch = false


func _sync_ember_bounds() -> void:
	if ember_particles == null:
		return
	var vp := size if size.x > 0.0 and size.y > 0.0 else Vector2(360.0, 640.0)
	ember_particles.position = Vector2(vp.x * 0.5, vp.y - 16.0)
	ember_particles.emission_rect_extents = Vector2(vp.x * 0.5, 24.0)
	ember_particles.emitting = not UIMotion.reduced_motion


func _build_seed_button() -> void:
	if version_label == null or version_label.get_parent() == null:
		return
	var parent_vbox := version_label.get_parent()
	var util_row := HBoxContainer.new()
	util_row.name = "SeedMutatorRow"
	util_row.add_theme_constant_override("separation", 6)

	mutator_button = Button.new()
	mutator_button.name = "MutatorButton"
	mutator_button.custom_minimum_size = Vector2(0, 44)
	mutator_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mutator_button.clip_text = true
	mutator_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIDesignSystem.apply_number_font(mutator_button, 10)
	mutator_button.text = "Mod: None"
	UIDesignSystem.style_button(mutator_button, &"stone")
	UIDesignSystem.attach_press_feedback(mutator_button)
	mutator_button.pressed.connect(func() -> void: mutator_cycle_requested.emit())
	util_row.add_child(mutator_button)

	seed_button = Button.new()
	seed_button.name = "SeedButton"
	seed_button.custom_minimum_size = Vector2(0, 44)
	seed_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_button.clip_text = true
	seed_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIDesignSystem.apply_number_font(seed_button, 10)
	seed_button.text = "Seed: Random"
	UIDesignSystem.style_button(seed_button, &"stone")
	UIDesignSystem.attach_press_feedback(seed_button)
	seed_button.pressed.connect(_on_seed_button_pressed)
	util_row.add_child(seed_button)

	parent_vbox.add_child(util_row)
	parent_vbox.move_child(util_row, version_label.get_index())


func set_custom_seed_code(code: String) -> bool:
	var parsed := RunProgressionController.parse_seed_code(code)
	if parsed != 0:
		custom_seed_value = parsed
		if seed_button != null:
			seed_button.text = "Seed: %s" % RunProgressionController.format_seed_code(parsed)
			seed_button.tooltip_text = "Custom seed active (tap to clear)"
			UIDesignSystem.style_button(seed_button, &"selected")
		return true
	custom_seed_value = 0
	if seed_button != null:
		seed_button.text = "Seed: Random"
		seed_button.tooltip_text = "Tap to paste SB-XXXXXX seed from clipboard"
		UIDesignSystem.style_button(seed_button, &"stone")
	return false


func _on_seed_button_pressed() -> void:
	if custom_seed_value != 0:
		set_custom_seed_code("")
		return
	var clip := DisplayServer.clipboard_get() if DisplayServer.get_name() != "headless" else ""
	if not set_custom_seed_code(clip):
		if seed_button != null:
			seed_button.text = "No SB- Seed"


func _on_play_button_pressed() -> void:
	# M4: Warn before replacing an active saved run
	if _has_active_save and not _new_run_confirm_armed:
		_new_run_confirm_armed = true
		play_button.text = "Replace Save? Tap Again"
		UIDesignSystem.style_button(play_button, &"danger")
		return
	_new_run_confirm_armed = false
	play_new_run_requested.emit()


func _apply_styles() -> void:
	UIDesignSystem.style_card(menu_card, UIPalette.FOCUS_GOLD, Color(0.149, 0.118, 0.173, 0.90), 12, 10)
	UIDesignSystem.style_card(hero_banner, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 2, 2)
	if hero_banner != null and hero_banner.get_node_or_null("TitleGateBg") == null and ResourceLoader.exists("res://assets/sprites/ui/frames/title_gate_bg.png"):
		var gate_bg := TextureRect.new()
		gate_bg.name = "TitleGateBg"
		gate_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gate_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gate_bg.texture = load("res://assets/sprites/ui/frames/title_gate_bg.png") as Texture2D
		gate_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gate_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		hero_banner.add_child(gate_bg)
		hero_banner.move_child(gate_bg, 0)
	if hero_banner != null and _torch_fx == null:
		_torch_fx = _TitleTorchFlicker.new()
		_torch_fx.name = "TitleTorchFlicker"
		hero_banner.add_child(_torch_fx)
	UIDesignSystem.style_recessed_box(meta_summary_panel, UIPalette.BORDER_IRON_DARK, 8, 6)

	title_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	title_label.add_theme_color_override("font_outline_color", UIPalette.BORDER_IRON_DARK)
	title_label.add_theme_constant_override("outline_size", 5)
	title_label.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.08, 0.9))
	title_label.add_theme_constant_override("shadow_offset_y", 3)
	subtitle_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	mode_caption_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	mode_caption_label.custom_minimum_size = Vector2(0, 28)
	class_summary_label.custom_minimum_size = Vector2(0, 30)
	meta_summary_label.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	UIDesignSystem.apply_number_font(meta_summary_label, 10)
	UIDesignSystem.apply_number_font(mode_caption_label, 10)
	UIDesignSystem.apply_number_font(class_summary_label, 10)
	UIDesignSystem.apply_number_font(heat_cycle_button, 10)
	UIDesignSystem.apply_number_font(daily_run_button, 10)
	UIDesignSystem.apply_number_font(continue_button, 10)
	class_summary_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	version_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	# M8: Clean player-facing version string synced from project.godot
	version_label.text = "v%s" % String(ProjectSettings.get_setting("application/config/version", "2.10.0"))

	play_button.icon = UIDesignSystem.get_ui_icon(&"normal")
	select_hero_button.icon = UIDesignSystem.get_ui_icon(&"elite")
	hub_button.icon = UIDesignSystem.get_ui_icon(&"upgrade")
	daily_run_button.icon = UIDesignSystem.get_ui_icon(&"prism")
	settings_button.icon = load("res://assets/sprites/ui/icons/icon_settings_gear.png") as Texture2D if ResourceLoader.exists("res://assets/sprites/ui/icons/icon_settings_gear.png") else null
	how_to_play_button.icon = load("res://assets/sprites/ui/icons/icon_guide_book.png") as Texture2D if ResourceLoader.exists("res://assets/sprites/ui/icons/icon_guide_book.png") else null

	UIDesignSystem.style_button(play_button, &"primary")
	UIDesignSystem.style_button(select_hero_button, &"stone")
	UIDesignSystem.style_button(continue_button, &"primary")
	UIDesignSystem.style_button(hub_button, &"stone")
	UIDesignSystem.style_button(class_cycle_button, &"stone")
	UIDesignSystem.style_button(heat_cycle_button, &"stone")
	UIDesignSystem.style_button(daily_run_button, &"stone")
	UIDesignSystem.style_button(settings_button, &"stone")
	UIDesignSystem.style_button(how_to_play_button, &"stone")
	UIDesignSystem.style_button(quit_button, &"stone")

	for btn in [play_button, select_hero_button, continue_button, hub_button, class_cycle_button, heat_cycle_button, daily_run_button, settings_button, how_to_play_button, quit_button]:
		UIDesignSystem.attach_press_feedback(btn)


func open_menu(save_manager: SaveManager) -> void:
	_new_run_confirm_armed = false
	refresh_from_save(save_manager)
	visible = true
	_sync_ember_bounds()
	UIMotion.pop_in(menu_card)
	# M10: Skip auto focus ring on touch devices
	if not _last_input_was_touch and not OS.has_feature("mobile"):
		if continue_button.visible:
			continue_button.grab_focus()
		else:
			play_button.grab_focus()


func close_menu() -> void:
	visible = false
	_new_run_confirm_armed = false


func refresh_from_save(save_manager: SaveManager) -> void:
	_new_run_confirm_armed = false
	var cid := save_manager.selected_class_id if save_manager != null else "ironclad"
	var cdef := HeroClassData.get_class_def(cid)
	class_cycle_button.text = "Next: %s" % String(cdef["title"])
	class_cycle_button.tooltip_text = "Next run hero (does not change an active saved run)"
	class_summary_label.text = String(cdef["summary"])
	class_summary_label.add_theme_color_override("font_color", UIDesignSystem.get_class_accent(String(cdef["id"])))

	var sheet := HeroClassData.get_idle_sheet_texture(String(cdef["id"]))
	if sheet != null and hero_animator != null:
		hero_animator.set_sprite_sheet(sheet, 4)

	if save_manager == null:
		_has_active_save = false
		continue_button.visible = false
		play_button.text = "NEW RUN"
		UIDesignSystem.style_button(play_button, &"primary")
		mode_caption_label.text = "Heat 0: Standard foes | Daily Run: Available"
		meta_summary_label.text = "Soul Shards: 0  |  Best Floor: 0  |  Runs: 0"
		return

	var heat := save_manager.selected_heat_level
	heat_cycle_button.text = "Heat: %d" % heat
	heat_cycle_button.tooltip_text = "Difficulty (0 = Normal, 1-5 = Stronger foes & +25% Soul Shards per Heat)"
	if mutator_button != null:
		var mdef := SaveManager.get_mutator_def(save_manager.selected_mutator_id)
		var mtitle := String(mdef.get("title", "None"))
		var short_title := mtitle.split(" ")[0] if mtitle.length() > 10 else mtitle
		var mbonus := roundi(float(mdef.get("shard_bonus", 0.0)) * 100.0)
		mutator_button.text = ("%s +%d%%" % [short_title, mbonus]) if mbonus > 0 else "Mod: None"
		mutator_button.tooltip_text = String(mdef.get("desc", "Standard rules."))
		UIDesignSystem.style_button(mutator_button, &"selected" if mbonus > 0 else &"stone")
	daily_run_button.tooltip_text = "Today's UTC fixed-seed dungeon challenge (same dungeon for everyone)"

	# M2: Visible touch caption explaining Heat and Daily Run status
	var utc_d := Time.get_date_dict_from_system(true)
	var today_key := "%04d-%02d-%02d" % [int(utc_d.get("year", 2026)), int(utc_d.get("month", 1)), int(utc_d.get("day", 1))]
	var daily_done := save_manager.last_daily_date == today_key
	if daily_done:
		daily_run_button.text = ("OK #%d" % save_manager.daily_streak) if save_manager.daily_streak > 0 else "OK"
	else:
		daily_run_button.text = "Daily"
	var heat_desc := "Standard foes" if heat == 0 else "+%d%% foes, +%d%% Shards" % [heat * 12, heat * 25]
	var daily_desc := "Done (Streak %d)" % save_manager.daily_streak if daily_done else "Available"
	mode_caption_label.text = "Heat %d: %s  |  Daily: %s" % [heat, heat_desc, daily_desc]

	# M4 & M9: Continue primary vs NEW RUN secondary with overwrite guard, plus dynamic stage total
	_has_active_save = save_manager.has_saved_run()
	continue_button.visible = _has_active_save
	if _has_active_save:
		var run_data := save_manager.load_active_run_data()
		var fl := int(run_data.get("floor_number", 1))
		var st := int(run_data.get("stage_index", 1))
		var total_st := int(run_data.get("stages_per_floor", 8))
		var saved_cls := HeroClassData.get_class_def(String(run_data.get("class_id", run_data.get("active_class_id", cid))))
		var hero_name := String(saved_cls.get("title", "Hero"))
		var saved_seed := int(run_data.get("run_seed", 0))
		var seed_part := (" | %s" % RunProgressionController.format_seed_code(saved_seed)) if saved_seed != 0 else ""
		continue_button.text = "Continue (Floor %d, Stage %d/%d)\n%s%s" % [fl, st, total_st, hero_name, seed_part]
		continue_button.tooltip_text = "Resume saved run on Floor %d Stage %d/%d as %s%s" % [fl, st, total_st, hero_name, seed_part]
		UIDesignSystem.style_button(continue_button, &"primary")
		play_button.text = "NEW RUN (Replaces Save)"
		UIDesignSystem.style_button(play_button, &"stone")
	else:
		play_button.text = "NEW RUN"
		UIDesignSystem.style_button(play_button, &"primary")

	# M9: Stable stats line regardless of profile age
	var best_floor := int(save_manager.personal_records.get("best_floor", 0))
	for h in save_manager.run_history:
		best_floor = maxi(best_floor, int(h.get("floor", 0)))
	meta_summary_label.text = "Shards: %d | Best: F%d | Runs: %d" % [
		save_manager.soul_shards,
		best_floor,
		save_manager.run_history.size(),
	]
