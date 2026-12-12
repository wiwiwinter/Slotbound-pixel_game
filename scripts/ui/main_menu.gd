extends Control
class_name MainMenu

signal play_new_run_requested
signal continue_run_requested
signal hub_requested
signal settings_requested
signal how_to_play_requested
signal quit_requested

@onready var menu_card: PanelContainer = %MenuCard
@onready var hero_banner: PanelContainer = %HeroBanner
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var meta_summary_panel: PanelContainer = %MetaSummaryPanel
@onready var meta_summary_label: Label = %MetaSummaryLabel
@onready var continue_button: Button = %ContinueButton
@onready var play_button: Button = %PlayButton
@onready var hub_button: Button = %HubButton
@onready var settings_button: Button = %SettingsButton
@onready var how_to_play_button: Button = %HowToPlayButton
@onready var quit_button: Button = %QuitButton
@onready var version_label: Label = %VersionLabel


func _ready() -> void:
	_apply_styles()
	continue_button.pressed.connect(func() -> void: continue_run_requested.emit())
	play_button.pressed.connect(func() -> void: play_new_run_requested.emit())
	hub_button.pressed.connect(func() -> void: hub_requested.emit())
	settings_button.pressed.connect(func() -> void: settings_requested.emit())
	how_to_play_button.pressed.connect(func() -> void: how_to_play_requested.emit())
	quit_button.pressed.connect(func() -> void: quit_requested.emit())


func _apply_styles() -> void:
	menu_card.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.FOCUS_GOLD, 2, 0, 12, 10)
	)
	hero_banner.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.PARCHMENT_LIGHT, UIPalette.BORDER_IRON_DARK, 2, 0, 0, 0)
	)
	meta_summary_panel.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_CABINET_RECESSED, UIPalette.BORDER_IRON_DARK, 1, 0, 8, 4)
	)
	title_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	title_label.add_theme_color_override("font_outline_color", UIPalette.BORDER_IRON_DARK)
	title_label.add_theme_constant_override("outline_size", 4)
	subtitle_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	meta_summary_label.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	version_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)

	var play_norm := UIPalette.make_pixel_box(UIPalette.ACCENT_CRIMSON, UIPalette.FOCUS_GOLD, 2, 2, 8, 6)
	var play_hov := UIPalette.make_pixel_box(UIPalette.ACCENT_CRIMSON_HOVER, UIPalette.FOCUS_GOLD, 2, 2, 8, 6)
	var play_prs := UIPalette.make_pixel_box(UIPalette.ACCENT_CRIMSON_PRESSED, UIPalette.BORDER_IRON_DARK, 2, 2, 8, 6)
	play_button.add_theme_stylebox_override("normal", play_norm)
	play_button.add_theme_stylebox_override("hover", play_hov)
	play_button.add_theme_stylebox_override("pressed", play_prs)
	play_button.add_theme_color_override("font_color", UIPalette.TEXT_ON_CRIMSON)

	var cont_box := UIPalette.make_pixel_box(UIPalette.TAB_AMBER_ACTIVE, UIPalette.BORDER_IRON_DARK, 2, 2, 8, 6)
	continue_button.add_theme_stylebox_override("normal", cont_box)
	continue_button.add_theme_stylebox_override("hover", cont_box)
	continue_button.add_theme_color_override("font_color", UIPalette.TAB_AMBER_INK)
	continue_button.add_theme_color_override("font_focus_color", UIPalette.TAB_AMBER_INK)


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
	if save_manager == null:
		continue_button.visible = false
		meta_summary_label.text = "Soul Shards: 0  |  Runs Logged: 0"
		return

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
