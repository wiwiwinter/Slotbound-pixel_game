extends Control
class_name BattleScreen

enum LayoutMode { PORTRAIT_COMPACT, PORTRAIT_TABLET, WIDE_SPLIT }

@onready var outer_margin: MarginContainer = %OuterMargin
@onready var portrait_stack: VBoxContainer = %PortraitStack
@onready var split_row: HBoxContainer = %SplitRow
@onready var split_left_col: VBoxContainer = %SplitLeftCol
@onready var split_right_col: VBoxContainer = %SplitRightCol

@onready var top_hud: TopHud = %TopHud
@onready var battle_arena: BattleArena = %BattleArena
@onready var slot_machine_panel: SlotMachinePanel = %SlotMachinePanel
@onready var bottom_equipment_bar: BottomEquipmentBar = %BottomEquipmentBar

@onready var guide_overlay: ColorRect = %GuideOverlay
@onready var guide_card: PanelContainer = %GuideCard
@onready var guide_body_label: Label = %GuideBodyLabel
@onready var close_guide_button: Button = %CloseGuideButton

var current_layout_mode: LayoutMode = LayoutMode.PORTRAIT_COMPACT


func _ready() -> void:
	guide_card.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.FOCUS_GOLD, 2, 0, 10, 10)
	)
	top_hud.guide_requested.connect(open_guide)
	close_guide_button.pressed.connect(close_guide)
	resized.connect(_update_responsive_layout)
	_update_responsive_layout()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if guide_overlay.visible:
			close_guide()
			get_viewport().set_input_as_handled()
		elif bottom_equipment_bar.selected_index != -1:
			bottom_equipment_bar.clear_selection_preview()
			get_viewport().set_input_as_handled()


func open_guide() -> void:
	_refresh_guide_odds_text()
	guide_overlay.visible = true
	close_guide_button.grab_focus()


func _refresh_guide_odds_text() -> void:
	if guide_body_label == null or slot_machine_panel == null or slot_machine_panel.probability_config == null:
		return
	var cfg := slot_machine_panel.probability_config
	var odds_parts: PackedStringArray = []
	for sym in cfg.symbols:
		if sym != null:
			odds_parts.append("%s %.0f%%" % [sym.display_name, cfg.get_probability_percent(sym.symbol_id)])
	guide_body_label.text = (
		"Configured Symbol Odds:\n"
		+ ", ".join(odds_parts)
		+ "\n\nCombinations (Center Payline):\n"
		+ "- 3x Match or Wild Jackpot: All 3 reels match.\n"
		+ "- Pair Match: Any 2 matching reels (highest tier wins).\n"
		+ "- Wild: Substitutes for any non-hazard symbol.\n"
		+ "- Skull Omen: 2x or 3x literal Skulls trigger a hazard."
	)


func close_guide() -> void:
	guide_overlay.visible = false
	top_hud.guide_button.grab_focus()


func _update_responsive_layout() -> void:
	var w := size.x if size.x > 0.0 else 360.0
	if w >= 640.0:
		_apply_layout_mode(LayoutMode.WIDE_SPLIT, w)
	elif w >= 430.0:
		_apply_layout_mode(LayoutMode.PORTRAIT_TABLET, w)
	else:
		_apply_layout_mode(LayoutMode.PORTRAIT_COMPACT, w)


func _apply_layout_mode(mode: LayoutMode, viewport_w: float) -> void:
	current_layout_mode = mode
	if mode == LayoutMode.WIDE_SPLIT:
		var side_pad := maxi(12, int((viewport_w - 860.0) * 0.5))
		_set_margins(side_pad, 10, side_pad, 10)
		if slot_machine_panel.get_parent() != split_left_col:
			_reparent_control(slot_machine_panel, split_left_col)
			_reparent_control(bottom_equipment_bar, split_left_col)
			_reparent_control(top_hud, split_right_col)
			_reparent_control(battle_arena, split_right_col)
		portrait_stack.visible = false
		split_row.visible = true
	else:
		var side_pad := 6
		if mode == LayoutMode.PORTRAIT_TABLET:
			side_pad = maxi(16, int((viewport_w - 410.0) * 0.5))
		_set_margins(side_pad, 6, side_pad, 6)
		if top_hud.get_parent() != portrait_stack:
			_reparent_control(top_hud, portrait_stack)
			_reparent_control(battle_arena, portrait_stack)
			_reparent_control(slot_machine_panel, portrait_stack)
			_reparent_control(bottom_equipment_bar, portrait_stack)
		split_row.visible = false
		portrait_stack.visible = true


func _reparent_control(ctrl: Control, target_parent: Node) -> void:
	if ctrl.get_parent() != null:
		ctrl.get_parent().remove_child(ctrl)
	target_parent.add_child(ctrl)


func _set_margins(left: int, top: int, right: int, bottom: int) -> void:
	outer_margin.add_theme_constant_override("margin_left", left)
	outer_margin.add_theme_constant_override("margin_top", top)
	outer_margin.add_theme_constant_override("margin_right", right)
	outer_margin.add_theme_constant_override("margin_bottom", bottom)
