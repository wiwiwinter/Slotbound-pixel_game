extends PanelContainer
class_name TopHud

signal guide_requested
signal sanctuary_requested
signal settings_requested
signal stats_requested

enum ViewState { LOADING, READY, EMPTY, ERROR }

const HP_FILL_OK := Color("#3C9E56")
const HP_FILL_LOW := Color("#B83535")

@onready var floor_label: Label = %FloorLabel
@onready var gold_label: Label = %GoldLabel
@onready var hp_label: Label = %HpLabel
@onready var hp_caption: Label = %HpCaption
@onready var hp_bar: ProgressBar = %HudHpBar
@onready var block_label: Label = %BlockLabel
@onready var status_label: Label = %HudStatusLabel
@onready var wave_label: Label = %WaveLabel
@onready var boss_label: Label = %BossLabel
@onready var state_label: Label = %HudStateLabel
@onready var stats_box: VBoxContainer = %StatsBox
@onready var scroll_badge: PanelContainer = %ScrollBadge
@onready var strip_panel: PanelContainer = %StripPanel
@onready var sanctuary_button: Button = %SanctuaryButton
@onready var guide_button: Button = %GuideButton
@onready var settings_button: Button = %SettingsButton

var current_state: ViewState = ViewState.READY
var luck_points: int = 3
var _hp_low_style: bool = false
var _last_gold: int = -1
var _hp_bar_tween: Tween
var _hp_ghost_bar: ProgressBar = null
var _gold_pop_tween: Tween
var _sanctuary_glow_tween: Tween
var _hp_low_pulse_tween: Tween
var menu_button: Button = null
var _menu_popup: PopupPanel = null
var _in_combat: bool = false
var _hero_portrait: TextureRect = null


class _SegmentedHpOverlay extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 20.0 or h < 6.0:
			return
		# Crisp 1px top specular highlight + 10-segment pixel dividers matching 16-bit RPG HP bars
		draw_rect(Rect2(2.0, 2.0, maxf(0.0, w - 4.0), 1.0), Color(1.0, 1.0, 1.0, 0.24), true)
		var segs := 10
		for i in range(1, segs):
			var sx := floorf(w * (float(i) / float(segs)))
			draw_rect(Rect2(sx, 1.0, 1.0, h - 2.0), Color(0.08, 0.05, 0.11, 0.55), true)


func _ready() -> void:
	_apply_styles()
	_hp_ghost_bar = UIMotion.attach_ghost_bar(hp_bar)
	if hp_bar != null:
		var seg_ov := _SegmentedHpOverlay.new()
		seg_ov.name = "SegmentedHpOverlay"
		hp_bar.add_child(seg_ov)
	_build_hero_portrait_crest()
	_build_collapsed_menu_button()
	sanctuary_button.pressed.connect(func() -> void: sanctuary_requested.emit())
	guide_button.pressed.connect(_on_guide_pressed)
	settings_button.pressed.connect(func() -> void: settings_requested.emit())
	strip_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	strip_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	strip_panel.tooltip_text = "Tap to view full Hero Stats & Live Reel Odds"
	strip_panel.gui_input.connect(_on_strip_panel_gui_input)
	status_label.visible = false
	_add_stats_cue_label()
	_start_sanctuary_idle_glow()
	set_prototype_values(1, 0, 50, 50, 0, 3, 1, 8, 7)
	set_view_state(ViewState.READY)


func _exit_tree() -> void:
	if _sanctuary_glow_tween != null and _sanctuary_glow_tween.is_valid():
		_sanctuary_glow_tween.kill()
		_sanctuary_glow_tween = null
	if _hp_low_pulse_tween != null and _hp_low_pulse_tween.is_valid():
		_hp_low_pulse_tween.kill()
		_hp_low_pulse_tween = null


func _apply_styles() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	UIDesignSystem.style_parchment_panel(scroll_badge, 3, 3)
	floor_label.add_theme_color_override("font_color", UIPalette.PARCHMENT_INK)
	UIDesignSystem.apply_number_font(floor_label, 10)
	UIDesignSystem.style_card(strip_panel, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 5, 3)
	_style_primary_sanctuary_button(sanctuary_button)
	_style_secondary_nav_button(guide_button, Color("#2E343D"), Color("#8A7F6E"), Color("#D2CBBF"))
	_style_secondary_nav_button(settings_button, Color("#292434"), Color("#6B7282"), Color("#C6CBD6"))
	for nav_btn in [sanctuary_button, guide_button, settings_button]:
		UIDesignSystem.attach_press_feedback(nav_btn)
	hp_caption.add_theme_color_override("font_color", UIPalette.semantic_color(&"hp"))
	hp_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	gold_label.add_theme_color_override("font_color", UIPalette.semantic_color(&"gold"))
	block_label.add_theme_color_override("font_color", UIPalette.semantic_color(&"block"))
	UIDesignSystem.apply_number_font(hp_label, 10)
	UIDesignSystem.apply_number_font(gold_label, 10)
	UIDesignSystem.apply_number_font(block_label, 10)
	UIDesignSystem.apply_number_font(wave_label, 10)
	UIDesignSystem.apply_number_font(boss_label, 10)
	_set_hp_fill(false)
	for caption_path in [
		"Row/StripPanel/StatsBox/TopStats/GoldGroup/GoldCaption",
		"Row/StripPanel/StatsBox/TopStats/BlockGroup/BlockCaption",
		"Row/StripPanel/StatsBox/BottomStats/WaveGroup/WaveCaption",
	]:
		(get_node(caption_path) as Label).add_theme_color_override("font_color", UIPalette.TEXT_MUTED)


func _style_primary_sanctuary_button(btn: Button) -> void:
	if btn == null:
		return
	var bg := Color("#234D3C")
	var border := Color("#F5C14B")
	var norm := UIDesignSystem.make_3d_pixel_box(bg, border, 3, 4, false)
	var hov := UIDesignSystem.make_3d_pixel_box(bg.lightened(0.16), border.lightened(0.14), 3, 4, false)
	var prs := UIDesignSystem.make_3d_pixel_box(bg.darkened(0.16), UIPalette.BORDER_IRON_DARK, 3, 4, true)
	var foc := UIDesignSystem.make_3d_pixel_box(bg.lightened(0.16), UIPalette.FOCUS_GOLD, 3, 4, false)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("focus", foc)
	btn.add_theme_color_override("font_color", Color("#FFF0C2"))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", UIPalette.TEXT_GOLD)


func _style_secondary_nav_button(btn: Button, bg: Color, border: Color, font_col: Color) -> void:
	if btn == null:
		return
	var norm := UIDesignSystem.make_3d_pixel_box(bg, border, 2, 4, false)
	var hov := UIDesignSystem.make_3d_pixel_box(bg.lightened(0.12), border.lightened(0.16), 2, 4, false)
	var prs := UIDesignSystem.make_3d_pixel_box(bg.darkened(0.16), UIPalette.BORDER_IRON_DARK, 2, 4, true)
	var foc := UIDesignSystem.make_3d_pixel_box(bg.lightened(0.12), UIPalette.FOCUS_GOLD, 2, 4, false)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("focus", foc)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", UIPalette.TEXT_GOLD)


func set_in_combat(in_combat: bool) -> void:
	_in_combat = in_combat
	if sanctuary_button != null:
		sanctuary_button.visible = not in_combat


func _build_hero_portrait_crest() -> void:
	if hp_caption == null or hp_caption.get_parent() == null or _hero_portrait != null:
		return
	var hp_row := hp_caption.get_parent()
	_hero_portrait = TextureRect.new()
	_hero_portrait.name = "HeroPortraitCrest"
	_hero_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_portrait.custom_minimum_size = Vector2(16, 16)
	_hero_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hero_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hp_row.add_child(_hero_portrait)
	hp_row.move_child(_hero_portrait, 0)
	set_hero_portrait("ironclad")


func set_hero_portrait(class_id: String) -> void:
	if _hero_portrait == null:
		return
	var sheet := HeroClassData.get_idle_sheet_texture(class_id)
	if sheet != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(0, 0, sheet.get_width() / 4.0, sheet.get_height())
		_hero_portrait.texture = atlas


func _build_collapsed_menu_button() -> void:
	if guide_button == null or settings_button == null or guide_button.get_parent() == null:
		return
	# Collapse Guide + Settings visually into one calm Menu button (legacy buttons stay wired for tests).
	guide_button.visible = false
	settings_button.visible = false
	var row := guide_button.get_parent()
	menu_button = Button.new()
	menu_button.name = "HudMenuButton"
	menu_button.custom_minimum_size = Vector2(46, 48)
	menu_button.focus_mode = Control.FOCUS_ALL
	menu_button.add_theme_font_size_override("font_size", 10)
	menu_button.text = "Menu"
	menu_button.tooltip_text = "Open Guide & Codex or Settings"
	menu_button.icon = load("res://assets/sprites/ui/icon_settings_gear.png") as Texture2D if ResourceLoader.exists("res://assets/sprites/ui/icon_settings_gear.png") else null
	menu_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	_style_secondary_nav_button(menu_button, Color("#292434"), Color("#6B7282"), Color("#D6DCE6"))
	UIDesignSystem.attach_press_feedback(menu_button)
	menu_button.pressed.connect(_open_hud_menu_popup)
	row.add_child(menu_button)

	_menu_popup = PopupPanel.new()
	_menu_popup.name = "HudMenuPopup"
	_menu_popup.add_theme_stylebox_override("panel", UIDesignSystem.make_3d_pixel_box(UIPalette.BG_HUD, UIPalette.FOCUS_GOLD, 6, 6, false))
	var pop_vb := VBoxContainer.new()
	pop_vb.add_theme_constant_override("separation", 6)
	var g_btn := Button.new()
	g_btn.custom_minimum_size = Vector2(148, 44)
	g_btn.text = "Guide & Codex"
	g_btn.icon = load("res://assets/sprites/ui/icon_book.png") as Texture2D if ResourceLoader.exists("res://assets/sprites/ui/icon_book.png") else null
	UIDesignSystem.style_button(g_btn, &"stone")
	UIDesignSystem.attach_press_feedback(g_btn)
	g_btn.pressed.connect(func() -> void:
		_menu_popup.hide()
		_on_guide_pressed()
	)
	var s_btn := Button.new()
	s_btn.custom_minimum_size = Vector2(148, 44)
	s_btn.text = "Settings"
	s_btn.icon = load("res://assets/sprites/ui/icon_settings_gear.png") as Texture2D if ResourceLoader.exists("res://assets/sprites/ui/icon_settings_gear.png") else null
	UIDesignSystem.style_button(s_btn, &"stone")
	UIDesignSystem.attach_press_feedback(s_btn)
	s_btn.pressed.connect(func() -> void:
		_menu_popup.hide()
		settings_requested.emit()
	)
	pop_vb.add_child(g_btn)
	pop_vb.add_child(s_btn)
	_menu_popup.add_child(pop_vb)
	add_child(_menu_popup)


func _open_hud_menu_popup() -> void:
	if _menu_popup == null or menu_button == null:
		return
	var rect := menu_button.get_global_rect()
	var px := int(maxf(6.0, rect.end.x - 164.0))
	var py := int(rect.end.y + 4.0)
	_menu_popup.popup(Rect2i(px, py, 164, 108))


func _start_sanctuary_idle_glow() -> void:
	if sanctuary_button == null or not is_inside_tree():
		return
	if _sanctuary_glow_tween != null and _sanctuary_glow_tween.is_valid():
		_sanctuary_glow_tween.kill()
	_sanctuary_glow_tween = sanctuary_button.create_tween().set_loops()
	_sanctuary_glow_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sanctuary_glow_tween.tween_property(sanctuary_button, "modulate", Color(1.10, 1.07, 0.94, 1.0), 1.35)
	_sanctuary_glow_tween.tween_property(sanctuary_button, "modulate", Color.WHITE, 1.35)


func refresh_palette() -> void:
	if hp_caption != null:
		hp_caption.add_theme_color_override("font_color", UIPalette.semantic_color(&"hp"))
	if gold_label != null:
		gold_label.add_theme_color_override("font_color", UIPalette.semantic_color(&"gold"))
	if block_label != null:
		block_label.add_theme_color_override("font_color", UIPalette.semantic_color(&"block"))
	_set_hp_fill(_hp_low_style)


func _set_hp_fill(is_low: bool) -> void:
	_hp_low_style = is_low
	var fill_col: Color = (
		UIPalette.semantic_color(&"hp")
		if (is_low and UIPalette.colorblind_mode != UIPalette.ColorblindMode.OFF)
		else (HP_FILL_LOW if is_low else (UIPalette.semantic_color(&"heal") if UIPalette.colorblind_mode != UIPalette.ColorblindMode.OFF else HP_FILL_OK))
	)
	hp_bar.add_theme_stylebox_override(
		"fill",
		UIPalette.make_pixel_box(fill_col, UIPalette.BORDER_IRON_DARK, 1, 0, 0, 0)
	)
	if _hp_low_pulse_tween != null and _hp_low_pulse_tween.is_valid():
		_hp_low_pulse_tween.kill()
		_hp_low_pulse_tween = null
	if is_low and is_inside_tree() and not UIMotion.reduced_motion:
		_hp_low_pulse_tween = hp_bar.create_tween().set_loops()
		_hp_low_pulse_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_hp_low_pulse_tween.tween_property(hp_bar, "modulate", Color(1.30, 0.88, 0.88, 1.0), 0.45)
		_hp_low_pulse_tween.tween_property(hp_bar, "modulate", Color.WHITE, 0.45)
	else:
		hp_bar.modulate = Color.WHITE


func set_prototype_values(
	floor_num: int,
	gold: int,
	hp: int,
	max_hp: int,
	block_amt: int,
	luck_pts: int,
	wave_cur: int,
	wave_max: int,
	boss_waves: int
) -> void:
	floor_label.text = "FLOOR\n%d" % floor_num
	update_combat_stats(gold, hp, max_hp, block_amt, luck_pts)
	wave_label.text = "%d/%d" % [wave_cur, wave_max]
	boss_label.text = "Boss in %d" % boss_waves


func update_combat_stats(gold: int, hp: int, max_hp: int, block_amt: int, luck_pts: int) -> void:
	if _last_gold >= 0 and gold != _last_gold and is_inside_tree():
		UIMotion.animate_counter(gold_label, _last_gold, gold, "%d", 0.26)
	else:
		gold_label.text = str(gold)
	_last_gold = gold

	hp_label.text = "%d/%d" % [hp, max_hp]
	hp_bar.max_value = maxi(1, max_hp)
	if is_inside_tree() and not is_equal_approx(hp_bar.value, float(hp)) and not UIMotion.reduced_motion:
		if _hp_bar_tween != null and _hp_bar_tween.is_valid():
			_hp_bar_tween.kill()
		_hp_bar_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_hp_bar_tween.tween_property(hp_bar, "value", float(hp), 0.16)
	else:
		hp_bar.value = hp
	UIMotion.update_ghost_bar(_hp_ghost_bar, float(hp), float(maxi(1, max_hp)))
	var is_low := max_hp > 0 and float(hp) <= float(max_hp) * 0.30
	if is_low != _hp_low_style:
		_set_hp_fill(is_low)
	block_label.text = str(block_amt)
	luck_points = luck_pts


# Player status effects live in the HUD next to HP so the arena stays focused on the enemy.
func update_player_statuses(player: CombatantState) -> void:
	var badges := player.format_status_badges() if player != null else ""
	status_label.text = badges
	status_label.tooltip_text = badges
	if badges.is_empty():
		return
	var has_debuff: bool = false
	for sid in CombatantState.NEGATIVE_STATUS_IDS:
		if player.get_status(sid) > 0:
			has_debuff = true
			break
	status_label.add_theme_color_override("font_color", UIPalette.semantic_color(&"hp") if has_debuff else UIPalette.semantic_color(&"gold"))


func update_progression_info(floor_num: int, stage_cur: int, stage_max: int) -> void:
	floor_label.text = "FLOOR\n%d" % maxi(1, floor_num)
	wave_label.text = "%d/%d" % [stage_cur, stage_max]
	var rem := maxi(0, stage_max - stage_cur)
	if rem == 0:
		boss_label.text = "Boss Fight!"
		boss_label.add_theme_color_override("font_color", UIPalette.semantic_color(&"hp"))
	else:
		boss_label.text = "Boss in %d" % rem
		boss_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)


func set_view_state(state: ViewState, message: String = "") -> void:
	current_state = state
	var show_stats := state == ViewState.READY
	stats_box.visible = show_stats
	state_label.visible = not show_stats
	match state:
		ViewState.LOADING:
			state_label.text = message if not message.is_empty() else "Loading run state..."
		ViewState.EMPTY:
			state_label.text = message if not message.is_empty() else "No active run. Start a battle to populate HUD."
		ViewState.ERROR:
			state_label.text = message if not message.is_empty() else "HUD data unavailable. Reload battle scene."


func _add_stats_cue_label() -> void:
	var top_stats := get_node_or_null("Row/StripPanel/StatsBox/TopStats") as HBoxContainer
	if top_stats == null:
		return
	var cue := Label.new()
	cue.name = "StatsCueLabel"
	cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cue.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	cue.add_theme_color_override("font_color", Color("#C4B38A"))
	cue.text = "Stats ▸"
	top_stats.add_child(cue)


func _on_guide_pressed() -> void:
	guide_requested.emit()


func _on_strip_panel_gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed):
		UIMotion.flash_highlight(strip_panel, Color(1.18, 1.14, 1.0, 1.0), 0.14)
		stats_requested.emit()
