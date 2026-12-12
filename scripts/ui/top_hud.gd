extends PanelContainer
class_name TopHud

signal guide_requested
signal inventory_requested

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
@onready var bag_button: Button = %BagButton
@onready var guide_button: Button = %GuideButton

var current_state: ViewState = ViewState.READY
var luck_points: int = 3
var _hp_low_style: bool = false
var _last_gold: int = -1
var _hp_bar_tween: Tween
var _gold_pop_tween: Tween


func _ready() -> void:
	_apply_styles()
	bag_button.pressed.connect(func() -> void: inventory_requested.emit())
	guide_button.pressed.connect(_on_guide_pressed)
	set_prototype_values(1, 0, 50, 50, 0, 3, 1, 8, 7)
	set_view_state(ViewState.READY)


func _apply_styles() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	scroll_badge.add_theme_stylebox_override(
		"panel",
		UIDesignSystem.make_3d_pixel_box(UIPalette.PARCHMENT_LIGHT, UIPalette.BORDER_IRON_DARK, 3, 3, false)
	)
	floor_label.add_theme_color_override("font_color", UIPalette.PARCHMENT_INK)
	strip_panel.add_theme_stylebox_override(
		"panel",
		UIDesignSystem.make_3d_pixel_box(UIPalette.BG_HUD, UIPalette.BORDER_IRON_DARK, 6, 3, false)
	)
	UIDesignSystem.style_button(bag_button, &"stone")
	UIDesignSystem.style_button(guide_button, &"stone")
	UIDesignSystem.attach_press_feedback(bag_button)
	UIDesignSystem.attach_press_feedback(guide_button)
	hp_caption.add_theme_color_override("font_color", UIPalette.TEXT_HP)
	hp_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	gold_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	block_label.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	_set_hp_fill(false)
	for caption_path in [
		"Row/StripPanel/StatsBox/TopStats/GoldGroup/GoldCaption",
		"Row/StripPanel/StatsBox/TopStats/BlockGroup/BlockCaption",
		"Row/StripPanel/StatsBox/BottomStats/WaveGroup/WaveCaption",
	]:
		(get_node(caption_path) as Label).add_theme_color_override("font_color", UIPalette.TEXT_MUTED)


func _set_hp_fill(is_low: bool) -> void:
	_hp_low_style = is_low
	hp_bar.add_theme_stylebox_override(
		"fill",
		UIPalette.make_pixel_box(HP_FILL_LOW if is_low else HP_FILL_OK, UIPalette.BORDER_IRON_DARK, 1, 0, 0, 0)
	)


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
	gold_label.text = str(gold)
	if _last_gold >= 0 and gold > _last_gold and is_inside_tree():
		if _gold_pop_tween != null and _gold_pop_tween.is_valid():
			_gold_pop_tween.kill()
		gold_label.pivot_offset = gold_label.size * 0.5
		gold_label.scale = Vector2(1.24, 1.24)
		_gold_pop_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_gold_pop_tween.tween_property(gold_label, "scale", Vector2.ONE, 0.16)
	_last_gold = gold

	hp_label.text = "%d/%d" % [hp, max_hp]
	hp_bar.max_value = maxi(1, max_hp)
	if is_inside_tree() and not is_equal_approx(hp_bar.value, float(hp)):
		if _hp_bar_tween != null and _hp_bar_tween.is_valid():
			_hp_bar_tween.kill()
		_hp_bar_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_hp_bar_tween.tween_property(hp_bar, "value", float(hp), 0.16)
	else:
		hp_bar.value = hp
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
	status_label.add_theme_color_override("font_color", UIPalette.TEXT_HP if has_debuff else UIPalette.TEXT_GOLD)


func update_progression_info(floor_num: int, stage_cur: int, stage_max: int) -> void:
	floor_label.text = "FLOOR\n%d" % maxi(1, floor_num)
	wave_label.text = "%d/%d" % [stage_cur, stage_max]
	var rem := maxi(0, stage_max - stage_cur)
	if rem == 0:
		boss_label.text = "Boss Fight!"
		boss_label.add_theme_color_override("font_color", UIPalette.TEXT_HP)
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


func _on_guide_pressed() -> void:
	guide_requested.emit()
