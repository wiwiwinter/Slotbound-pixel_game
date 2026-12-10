extends PanelContainer
class_name TopHud

signal guide_requested
signal inventory_requested

enum ViewState { LOADING, READY, EMPTY, ERROR }

@onready var floor_label: Label = %FloorLabel
@onready var gold_label: Label = %GoldLabel
@onready var hp_label: Label = %HpLabel
@onready var block_label: Label = %BlockLabel
@onready var luck_label: Label = %LuckLabel
@onready var wave_label: Label = %WaveLabel
@onready var boss_label: Label = %BossLabel
@onready var state_label: Label = %HudStateLabel
@onready var stats_box: VBoxContainer = %StatsBox
@onready var scroll_badge: PanelContainer = %ScrollBadge
@onready var strip_panel: PanelContainer = %StripPanel
@onready var bag_button: Button = %BagButton
@onready var guide_button: Button = %GuideButton

var current_state: ViewState = ViewState.READY


func _ready() -> void:
	_apply_styles()
	bag_button.pressed.connect(func() -> void: inventory_requested.emit())
	guide_button.pressed.connect(_on_guide_pressed)
	set_prototype_values(1, 0, 50, 50, 0, 3, 1, 10, 4)
	set_view_state(ViewState.READY)


func _apply_styles() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	scroll_badge.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.PARCHMENT_LIGHT, UIPalette.BORDER_IRON_DARK, 2, 0, 4, 3)
	)
	floor_label.add_theme_color_override("font_color", UIPalette.PARCHMENT_INK)
	strip_panel.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.BORDER_IRON_DARK, 2, 0, 6, 3)
	)
	gold_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	hp_label.add_theme_color_override("font_color", UIPalette.TEXT_HP)
	luck_label.add_theme_color_override("font_color", UIPalette.TEXT_MANA)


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
	floor_label.text = "FL\n%d" % floor_num
	gold_label.text = str(gold)
	hp_label.text = "%d/%d" % [hp, max_hp]
	block_label.text = str(block_amt)
	luck_label.text = str(luck_pts)
	wave_label.text = "%d/%d" % [wave_cur, wave_max]
	boss_label.text = "Boss in %d" % boss_waves


func update_combat_stats(gold: int, hp: int, max_hp: int, block_amt: int, luck_pts: int) -> void:
	gold_label.text = str(gold)
	hp_label.text = "%d/%d" % [hp, max_hp]
	block_label.text = str(block_amt)
	luck_label.text = str(luck_pts)


func update_progression_info(floor_num: int, stage_cur: int, stage_max: int) -> void:
	floor_label.text = "FL\n%d" % maxi(1, floor_num)
	wave_label.text = "%d/%d" % [stage_cur, stage_max]
	var rem := maxi(0, stage_max - stage_cur)
	if rem == 0:
		boss_label.text = "Boss Fight!"
	else:
		boss_label.text = "Boss in %d" % rem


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
