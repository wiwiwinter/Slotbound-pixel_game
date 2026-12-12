extends Control
class_name MainMenu

signal play_new_run_requested
signal choose_hero_requested
signal daily_run_requested
signal class_cycle_requested
signal heat_cycle_requested
signal continue_run_requested
signal hub_requested
signal settings_requested
signal how_to_play_requested
signal quit_requested

@onready var menu_card: PanelContainer = %MenuCard
@onready var hero_banner: PanelContainer = %HeroBanner
@onready var hero_preview: TextureRect = %HeroPreview
@onready var boss_preview: TextureRect = %BossPreview
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var meta_summary_panel: PanelContainer = %MetaSummaryPanel
@onready var meta_summary_label: Label = %MetaSummaryLabel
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
	class_cycle_button.pressed.connect(func() -> void: class_cycle_requested.emit())
	heat_cycle_button.pressed.connect(func() -> void: heat_cycle_requested.emit())
	daily_run_button.pressed.connect(func() -> void: daily_run_requested.emit())
	continue_button.pressed.connect(func() -> void: continue_run_requested.emit())
	play_button.pressed.connect(func() -> void: play_new_run_requested.emit())
	select_hero_button.pressed.connect(func() -> void: choose_hero_requested.emit())
	hub_button.pressed.connect(func() -> void: hub_requested.emit())
	settings_button.pressed.connect(func() -> void: settings_requested.emit())
	how_to_play_button.pressed.connect(func() -> void: how_to_play_requested.emit())
	quit_button.pressed.connect(func() -> void: quit_requested.emit())


func _apply_styles() -> void:
	UIDesignSystem.style_card(menu_card, UIPalette.FOCUS_GOLD, Color(0.149, 0.118, 0.173, 0.90), 12, 10)
	UIDesignSystem.style_card(hero_banner, UIPalette.BORDER_IRON_DARK, UIPalette.PARCHMENT_LIGHT, 0, 0)
	UIDesignSystem.style_recessed_box(meta_summary_panel, UIPalette.BORDER_IRON_DARK, 8, 4)

	title_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	title_label.add_theme_color_override("font_outline_color", UIPalette.BORDER_IRON_DARK)
	title_label.add_theme_constant_override("outline_size", 5)
	title_label.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.08, 0.9))
	title_label.add_theme_constant_override("shadow_offset_y", 3)
	subtitle_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	meta_summary_label.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	class_summary_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	version_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	version_label.text = "v%s  |  Portrait Mobile" % String(ProjectSettings.get_setting("application/config/version", "1.1.0"))

	play_button.icon = UIDesignSystem.get_ui_icon(&"normal")
	select_hero_button.icon = UIDesignSystem.get_ui_icon(&"elite")
	hub_button.icon = UIDesignSystem.get_ui_icon(&"upgrade")
	daily_run_button.icon = UIDesignSystem.get_ui_icon(&"prism")

	UIDesignSystem.style_button(play_button, &"primary")
	UIDesignSystem.style_button(select_hero_button, &"selected")
	UIDesignSystem.style_button(continue_button, &"amber")
	UIDesignSystem.style_button(hub_button, &"selected")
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
	UIMotion.pop_in(menu_card)
	if continue_button.visible:
		continue_button.grab_focus()
	else:
		play_button.grab_focus()


func close_menu() -> void:
	visible = false


func refresh_from_save(save_manager: SaveManager) -> void:
	var cid := save_manager.selected_class_id if save_manager != null else "ironclad"
	var cdef := HeroClassData.get_class_def(cid)
	class_cycle_button.text = "Hero: %s" % String(cdef["title"])
	class_summary_label.text = String(cdef["summary"])
	class_summary_label.add_theme_color_override("font_color", UIDesignSystem.get_class_accent(String(cdef["id"])))

	var sheet := HeroClassData.get_idle_sheet_texture(String(cdef["id"]))
	if sheet != null and hero_animator != null:
		hero_animator.set_sprite_sheet(sheet, 4)

	if save_manager == null:
		continue_button.visible = false
		meta_summary_label.text = "Soul Shards: 0  |  Runs Logged: 0"
		return

	heat_cycle_button.text = "Heat: %d" % save_manager.selected_heat_level
	heat_cycle_button.tooltip_text = "Difficulty (0 = Normal, 1-5 = Stronger foes & +25% Soul Shards per Heat)"
	daily_run_button.tooltip_text = "Today's fixed-seed dungeon challenge (same dungeon for everyone today)"
	if save_manager.selected_heat_level > 0:
		class_summary_label.text = "%s  |  Heat %d (+%d%% Shards)" % [
			String(cdef["summary"]),
			save_manager.selected_heat_level,
			save_manager.selected_heat_level * 25,
		]

	var has_save := save_manager.has_saved_run()
	continue_button.visible = has_save
	if has_save:
		var run_data := save_manager.load_active_run_data()
		var fl := int(run_data.get("floor_number", 1))
		var st := int(run_data.get("stage_index", 1))
		continue_button.text = "Continue Run (Floor %d, Stage %d/8)" % [fl, st]

	var best_floor := 0
	for h in save_manager.run_history:
		best_floor = maxi(best_floor, int(h.get("floor", 0)))
	if best_floor > 0:
		meta_summary_label.text = "Soul Shards: %d  |  Best Floor: %d  |  Runs: %d" % [
			save_manager.soul_shards,
			best_floor,
			save_manager.run_history.size(),
		]
	else:
		meta_summary_label.text = "Soul Shards: %d  |  Vault Unlocks: %d" % [
			save_manager.soul_shards,
			save_manager.unlocked_equipment.size(),
		]
