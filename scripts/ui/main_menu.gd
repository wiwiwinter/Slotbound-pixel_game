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
var _last_input_was_touch: bool = false
var custom_seed_value: int = 0
var seed_button: Button = null
var mutator_button: Button = null
var _torch_fx: _TitleTorchFlicker = null
var _hero_showcase_panel: PanelContainer = null
var _hero_showcase_name: Label = null
var _adventure_row: HBoxContainer = null
var _town_dock_row: HBoxContainer = null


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
		var ly := floorf(h * 0.46)
		for tx: float in [32.0, w - 34.0]:
			var cx := floorf(tx)
			var r_out := floorf(22.0 * flick)
			var r_in := floorf(11.0 * flick)
			var outer_c := Color(1.0, 0.56, 0.16, 0.16 * flick)
			var inner_c := Color(1.0, 0.80, 0.30, 0.26 * flick)
			# Stepped pixel-art torch glow (zero smooth draw_circle)
			draw_rect(Rect2(cx - r_out, ly - r_out * 0.65, r_out * 2.0, r_out * 1.3), outer_c, true)
			draw_rect(Rect2(cx - r_out * 0.65, ly - r_out, r_out * 1.3, r_out * 2.0), outer_c, true)
			draw_rect(Rect2(cx - r_in, ly - r_in * 0.65, r_in * 2.0, r_in * 1.3), inner_c, true)
			draw_rect(Rect2(cx - r_in * 0.65, ly - r_in, r_in * 1.3, r_in * 2.0), inner_c, true)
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
	_rebuild_clean_menu_layout()
	if boss_preview != null and not boss_preview.visible and boss_animator != null:
		boss_animator.set_process(false)
	UIDesignSystem.configure_touch_scroll(menu_scroll)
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
	call_deferred("_focus_primary_button")


func _focus_primary_button() -> void:
	if not visible:
		return
	if continue_button != null and continue_button.visible and not continue_button.disabled:
		continue_button.grab_focus()
	elif play_button != null and play_button.visible:
		play_button.grab_focus()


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


func _rebuild_clean_menu_layout() -> void:
	# Welcoming RPG Title Screen:
	# Gothic Archway + Sculpted Logo -> Animated Hero Campfire Vignette -> 1 Primary Hero CTA ->
	# 2-col Adventure Row (New Run | Daily) -> 3-col RPG Town Dock (Sanctuary | Codex | Settings) -> Exit.
	if class_cycle_button != null:
		class_cycle_button.visible = false
	if heat_cycle_button != null:
		heat_cycle_button.visible = false
	if class_summary_label != null:
		class_summary_label.visible = false
	if select_hero_button != null:
		select_hero_button.visible = false
	if mode_caption_label != null:
		mode_caption_label.visible = false

	var menu_vbox := play_button.get_parent() as VBoxContainer
	if menu_vbox == null:
		return
	menu_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_vbox.add_theme_constant_override("separation", 9)
	if menu_card != null:
		menu_card.size_flags_vertical = Control.SIZE_EXPAND_FILL

	for legacy_name in ["FeatureRow", "SecondaryRow"]:
		var leg := menu_vbox.get_node_or_null(legacy_name)
		if leg != null:
			leg.visible = false

	# 1. Live Hero Campfire Vignette Card (animated Hero sprite + Class + Meta Shards/Records)
	if _hero_showcase_panel == null:
		_hero_showcase_panel = PanelContainer.new()
		_hero_showcase_panel.name = "HeroShowcasePanel"
		_hero_showcase_panel.custom_minimum_size = Vector2(316, 76)
		_hero_showcase_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		UIDesignSystem.style_cabinet_panel(_hero_showcase_panel, 12, 8)
		var hrow := HBoxContainer.new()
		hrow.add_theme_constant_override("separation", 12)
		hrow.alignment = BoxContainer.ALIGNMENT_CENTER
		_hero_showcase_panel.add_child(hrow)

		if hero_preview != null and hero_preview.get_parent() != null:
			hero_preview.get_parent().remove_child(hero_preview)
			hero_preview.visible = true
			hero_preview.custom_minimum_size = Vector2(56, 56)
			hero_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			hero_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hero_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			hrow.add_child(hero_preview)
		if boss_preview != null:
			boss_preview.visible = false

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vb.add_theme_constant_override("separation", 3)
		hrow.add_child(info_vb)

		_hero_showcase_name = Label.new()
		_hero_showcase_name.name = "HeroShowcaseName"
		UIDesignSystem.apply_number_font(_hero_showcase_name, 14)
		_hero_showcase_name.add_theme_color_override("font_color", Color("#FFD966"))
		_hero_showcase_name.add_theme_color_override("font_outline_color", Color("#140D12"))
		_hero_showcase_name.add_theme_constant_override("outline_size", 2)
		_hero_showcase_name.text = "Ironclad"
		info_vb.add_child(_hero_showcase_name)

		if meta_summary_label != null and meta_summary_label.get_parent() != null:
			meta_summary_label.get_parent().remove_child(meta_summary_label)
			meta_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			meta_summary_label.add_theme_color_override("font_color", Color("#D8E6FF"))
			UIDesignSystem.apply_number_font(meta_summary_label, 11)
			info_vb.add_child(meta_summary_label)
		if meta_summary_panel != null:
			meta_summary_panel.visible = false
		menu_vbox.add_child(_hero_showcase_panel)

	# 2. Primary Hero CTA (Continue Run or Play New Run) + 2-column Adventure Row (New Run | Daily)
	if continue_button != null:
		if continue_button.get_parent() != menu_vbox:
			continue_button.get_parent().remove_child(continue_button)
			menu_vbox.add_child(continue_button)
		continue_button.custom_minimum_size = Vector2(316, 56)
		continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		UIDesignSystem.apply_number_font(continue_button, 12)

	if _adventure_row == null:
		_adventure_row = HBoxContainer.new()
		_adventure_row.name = "AdventureRow"
		_adventure_row.custom_minimum_size = Vector2(316, 50)
		_adventure_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_adventure_row.add_theme_constant_override("separation", 8)
		menu_vbox.add_child(_adventure_row)

	for abtn: Button in [play_button, daily_run_button]:
		if abtn != null:
			if abtn.get_parent() != _adventure_row:
				abtn.get_parent().remove_child(abtn)
				_adventure_row.add_child(abtn)
			abtn.custom_minimum_size = Vector2(154, 50)
			abtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UIDesignSystem.apply_number_font(abtn, 12)

	# 3. Compact 3-column RPG Town Dock (Sanctuary | Codex | Settings)
	if _town_dock_row == null:
		_town_dock_row = HBoxContainer.new()
		_town_dock_row.name = "TownDockRow"
		_town_dock_row.custom_minimum_size = Vector2(316, 48)
		_town_dock_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_town_dock_row.add_theme_constant_override("separation", 6)
		menu_vbox.add_child(_town_dock_row)

	if hub_button != null:
		hub_button.text = "SANCTUARY"
	if how_to_play_button != null:
		how_to_play_button.text = "CODEX"
	if settings_button != null:
		settings_button.text = "SETTINGS"
	for tbtn: Button in [hub_button, how_to_play_button, settings_button]:
		if tbtn != null:
			if tbtn.get_parent() != _town_dock_row:
				tbtn.get_parent().remove_child(tbtn)
				_town_dock_row.add_child(tbtn)
			tbtn.custom_minimum_size = Vector2(100, 48)
			tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UIDesignSystem.apply_number_font(tbtn, 11)

	if quit_button != null:
		if quit_button.get_parent() != menu_vbox:
			quit_button.get_parent().remove_child(quit_button)
			menu_vbox.add_child(quit_button)
		quit_button.text = "EXIT"
		quit_button.custom_minimum_size = Vector2(156, 46)
		quit_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		UIDesignSystem.apply_number_font(quit_button, 11)

	# Top & bottom gold filigree dividers
	var fil_top_tex := UIDesignSystem.get_kit_tex("menu_filigree_top.png")
	var fil_top: TextureRect = menu_vbox.get_node_or_null("MenuFiligreeTop") as TextureRect
	if fil_top_tex != null and fil_top == null:
		fil_top = TextureRect.new()
		fil_top.name = "MenuFiligreeTop"
		fil_top.texture = fil_top_tex
		fil_top.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fil_top.custom_minimum_size = Vector2(160, 12)
		fil_top.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fil_top.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fil_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		menu_vbox.add_child(fil_top)

	var fil_bot_tex := UIDesignSystem.get_kit_tex("menu_filigree_bot.png")
	var fil_bot: TextureRect = menu_vbox.get_node_or_null("MenuFiligreeBot") as TextureRect
	if fil_bot_tex != null and fil_bot == null:
		fil_bot = TextureRect.new()
		fil_bot.name = "MenuFiligreeBot"
		fil_bot.texture = fil_bot_tex
		fil_bot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fil_bot.custom_minimum_size = Vector2(160, 12)
		fil_bot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fil_bot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fil_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		menu_vbox.add_child(fil_bot)

	var ordered: Array[Control] = [
		hero_banner,
		fil_top,
		_hero_showcase_panel,
		continue_button,
		_adventure_row,
		_town_dock_row,
		quit_button,
		fil_bot,
		version_label,
	]
	var slot_i := 0
	for ctrl in ordered:
		if ctrl != null and ctrl.get_parent() == menu_vbox:
			menu_vbox.move_child(ctrl, slot_i)
			slot_i += 1

	var old_cmr := meta_summary_panel.get_node_or_null("ModeVBox/ClassModeRow") if meta_summary_panel != null else null
	if old_cmr != null:
		old_cmr.visible = false


func set_custom_seed_code(code: String) -> bool:
	var parsed := RunProgressionController.parse_seed_code(code)
	custom_seed_value = parsed
	return parsed != 0


func _on_play_button_pressed() -> void:
	play_new_run_requested.emit()


func _apply_styles() -> void:
	# Full-bleed gothic stone archway behind sculpted golden logo & single-column carved plaques.
	var empty_card := StyleBoxEmpty.new()
	empty_card.content_margin_left = 8.0
	empty_card.content_margin_right = 8.0
	empty_card.content_margin_top = 4.0
	empty_card.content_margin_bottom = 4.0
	menu_card.add_theme_stylebox_override("panel", empty_card)
	var empty_banner := StyleBoxEmpty.new()
	empty_banner.content_margin_left = 0.0
	empty_banner.content_margin_right = 0.0
	empty_banner.content_margin_top = 2.0
	empty_banner.content_margin_bottom = 2.0
	hero_banner.add_theme_stylebox_override("panel", empty_banner)
	var logo_tex := UIDesignSystem.get_kit_tex("title_logo.png")
	if logo_tex != null and hero_banner != null and hero_banner.get_node_or_null("PaintedTitleLogo") == null:
		var logo_rect := TextureRect.new()
		logo_rect.name = "PaintedTitleLogo"
		logo_rect.texture = logo_tex
		logo_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		logo_rect.custom_minimum_size = Vector2(256, 120)
		logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hero_banner.add_child(logo_rect)
		title_label.visible = false
		subtitle_label.visible = false
	if _torch_fx == null:
		_torch_fx = _TitleTorchFlicker.new()
		_torch_fx.name = "TitleTorchFlicker"
		add_child(_torch_fx)
		move_child(_torch_fx, 2)
	UIDesignSystem.style_recessed_box(meta_summary_panel, UIPalette.BORDER_IRON_DARK, 8, 4)

	title_label.add_theme_font_size_override("font_size", 24)
	title_label.add_theme_color_override("font_color", Color("#FFD966"))
	title_label.add_theme_color_override("font_outline_color", Color("#1A0E14"))
	title_label.add_theme_constant_override("outline_size", 6)
	title_label.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.06, 0.95))
	title_label.add_theme_constant_override("shadow_offset_y", 3)
	subtitle_label.add_theme_color_override("font_color", Color("#F0E0BC"))
	subtitle_label.add_theme_color_override("font_outline_color", Color("#140D12"))
	subtitle_label.add_theme_constant_override("outline_size", 3)
	mode_caption_label.add_theme_color_override("font_color", Color("#E8D8B8"))
	mode_caption_label.add_theme_color_override("font_outline_color", Color("#140D12"))
	mode_caption_label.add_theme_constant_override("outline_size", 3)
	mode_caption_label.custom_minimum_size = Vector2(0, 22)
	class_summary_label.custom_minimum_size = Vector2(0, 30)
	meta_summary_label.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	UIDesignSystem.apply_number_font(meta_summary_label, 10)
	UIDesignSystem.apply_number_font(mode_caption_label, 10)
	UIDesignSystem.apply_number_font(class_summary_label, 10)
	UIDesignSystem.apply_number_font(heat_cycle_button, 10)
	UIDesignSystem.apply_number_font(daily_run_button, 10)
	UIDesignSystem.apply_number_font(continue_button, 10)
	class_summary_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	version_label.add_theme_color_override("font_color", Color("#D8C8A8"))
	version_label.add_theme_color_override("font_outline_color", Color("#140D12"))
	version_label.add_theme_constant_override("outline_size", 3)
	# M8: Clean player-facing version string synced from project.godot
	version_label.text = "v%s" % String(ProjectSettings.get_setting("application/config/version", "3.0.0"))

	# Clean centered plaque labels matching UI Art Direction Sheet 1 Left (no cluttered side icons)
	play_button.icon = null
	select_hero_button.icon = UIDesignSystem.get_ui_icon(&"elite")
	hub_button.icon = null
	daily_run_button.icon = null
	settings_button.icon = null
	how_to_play_button.icon = null

	UIDesignSystem.style_button(play_button, &"primary")
	UIDesignSystem.style_button(select_hero_button, &"stone")
	UIDesignSystem.style_button(continue_button, &"primary")
	UIDesignSystem.style_button(hub_button, &"emerald")
	UIDesignSystem.style_button(class_cycle_button, &"stone")
	UIDesignSystem.style_button(heat_cycle_button, &"stone")
	UIDesignSystem.style_button(daily_run_button, &"stone")
	UIDesignSystem.style_button(settings_button, &"stone")
	UIDesignSystem.style_button(how_to_play_button, &"stone")
	UIDesignSystem.style_button(quit_button, &"stone")

	for btn in [play_button, select_hero_button, continue_button, hub_button, class_cycle_button, heat_cycle_button, daily_run_button, settings_button, how_to_play_button, quit_button]:
		UIDesignSystem.attach_press_feedback(btn)


func open_menu(save_manager: SaveManager) -> void:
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


func refresh_from_save(save_manager: SaveManager) -> void:
	var cid := save_manager.selected_class_id if save_manager != null else "ironclad"
	var cdef := HeroClassData.get_class_def(cid)
	class_cycle_button.text = "Next: %s" % String(cdef["title"])
	class_cycle_button.tooltip_text = "Next run hero (does not change an active saved run)"
	class_summary_label.text = String(cdef["summary"])
	class_summary_label.add_theme_color_override("font_color", UIDesignSystem.get_class_accent(String(cdef["id"])))

	var sheet := HeroClassData.get_idle_sheet_texture(String(cdef["id"]))
	if sheet != null and hero_animator != null:
		hero_animator.set_sprite_sheet(sheet, 4)
	if _hero_showcase_name != null:
		_hero_showcase_name.text = "%s · %s" % [String(cdef["title"]), String(cdef.get("role", "Adventurer"))]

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

	var utc_d := Time.get_date_dict_from_system(true)
	var daily_seed := int(utc_d.get("year", 2026)) * 10000 + int(utc_d.get("month", 1)) * 100 + int(utc_d.get("day", 1))
	var today_key := "%04d-%02d-%02d" % [int(utc_d.get("year", 2026)), int(utc_d.get("month", 1)), int(utc_d.get("day", 1))]
	var today_mod := SaveManager.get_daily_modifier_for_seed(daily_seed)
	var daily_done := save_manager.last_daily_date == today_key
	daily_run_button.text = ("DAILY #%d" % save_manager.daily_streak) if (daily_done and save_manager.daily_streak > 0) else ("DAILY (DONE)" if daily_done else "DAILY RUN")
	mode_caption_label.text = "Today: %s | Streak: %d" % [String(today_mod.get("title", "Standard")), save_manager.daily_streak]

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
		var saved_is_daily := bool(run_data.get("is_daily_run", false))
		var saved_daily_key := String(run_data.get("daily_date_key", ""))
		var saved_seed := int(run_data.get("run_seed", 0))
		var seed_part := ""
		if saved_is_daily and not saved_daily_key.is_empty():
			seed_part = " | Daily %s" % saved_daily_key
		elif not saved_is_daily and saved_seed != 0:
			seed_part = " | %s" % RunProgressionController.format_seed_code(saved_seed)
		continue_button.text = "Continue (Floor %d, Stage %d/%d)\n%s%s" % [fl, st, total_st, hero_name, seed_part]
		continue_button.tooltip_text = "Resume saved run on Floor %d Stage %d/%d as %s%s" % [fl, st, total_st, hero_name, seed_part]
		UIDesignSystem.style_button(continue_button, &"primary")
		play_button.text = "NEW RUN"
		play_button.tooltip_text = "Start a fresh run (replaces active saved run)"
		UIDesignSystem.style_button(play_button, &"stone")
	else:
		play_button.text = "PLAY NEW RUN"
		play_button.tooltip_text = "Begin a new dungeon run"
		UIDesignSystem.style_button(play_button, &"primary")

	var best_floor := int(save_manager.personal_records.get("best_floor", 0))
	for h in save_manager.run_history:
		best_floor = maxi(best_floor, int(h.get("floor", 0)))
	if save_manager.run_history.is_empty() and best_floor == 0:
		meta_summary_label.text = "Shards: %d | No runs yet" % save_manager.soul_shards
	else:
		meta_summary_label.text = "Shards: %d | Best: F%d | Runs: %d" % [
			save_manager.soul_shards,
			best_floor,
			save_manager.run_history.size(),
		]
