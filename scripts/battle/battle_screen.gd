extends Control
class_name BattleScreen

enum LayoutMode { PORTRAIT_COMPACT, PORTRAIT_TABLET, WIDE_SPLIT }

@onready var combat_controller: BattleCombatController = %BattleCombatController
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

@onready var outcome_overlay: ColorRect = %OutcomeOverlay
@onready var outcome_card: PanelContainer = %OutcomeCard
@onready var outcome_title_label: Label = %OutcomeTitleLabel
@onready var outcome_body_label: Label = %OutcomeBodyLabel
@onready var restart_battle_button: Button = %RestartBattleButton

var current_layout_mode: LayoutMode = LayoutMode.PORTRAIT_COMPACT


func _ready() -> void:
	guide_card.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.FOCUS_GOLD, 2, 0, 10, 10)
	)
	outcome_card.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.FOCUS_GOLD, 2, 0, 10, 10)
	)

	top_hud.guide_requested.connect(open_guide)
	close_guide_button.pressed.connect(close_guide)
	restart_battle_button.pressed.connect(_on_restart_battle_pressed)

	slot_machine_panel.spin_started.connect(_on_slot_spin_started)
	slot_machine_panel.spin_completed.connect(_on_slot_spin_completed)

	combat_controller.battle_started.connect(_on_battle_started)
	combat_controller.turn_updated.connect(_on_turn_updated)
	combat_controller.round_resolved.connect(_on_round_resolved)
	combat_controller.battle_ended.connect(_on_battle_ended)

	resized.connect(_update_responsive_layout)
	_update_responsive_layout()

	# Re-sync initial battle state now that all sibling UI nodes have completed _ready().
	combat_controller.start_new_battle(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if guide_overlay.visible:
			close_guide()
			get_viewport().set_input_as_handled()
		elif outcome_overlay.visible:
			_on_restart_battle_pressed()
			get_viewport().set_input_as_handled()
		elif bottom_equipment_bar.selected_index != -1:
			bottom_equipment_bar.clear_selection_preview()
			get_viewport().set_input_as_handled()


func open_guide() -> void:
	_refresh_guide_odds_text()
	guide_overlay.visible = true
	close_guide_button.grab_focus()


func close_guide() -> void:
	guide_overlay.visible = false
	top_hud.guide_button.grab_focus()


func _on_slot_spin_started() -> void:
	combat_controller.notify_spin_started()
	_sync_hud_and_arena()
	battle_arena.set_combat_banner("Turn %d: Reels spinning..." % combat_controller.turn_number)


func _on_slot_spin_completed(result: SlotSpinResult) -> void:
	combat_controller.resolve_spin_turn(result)


func _on_battle_started(player: CombatantState, enemy: CombatantState) -> void:
	outcome_overlay.visible = false
	slot_machine_panel.set_combat_locked(false)
	battle_arena.bind_combatants(player, enemy)
	_sync_hud_and_arena()
	battle_arena.set_combat_banner("Turn 1: Spin to engage")


func _on_turn_updated(turn_num: int, enemy_intent: Dictionary) -> void:
	battle_arena.set_enemy_intent_text(String(enemy_intent.get("display", "Next: Strike")))
	if turn_num == 1:
		battle_arena.set_combat_banner("Turn 1: Spin to engage")
	_sync_hud_and_arena()


func _on_round_resolved(
	_spin: SlotSpinResult,
	player_report: CombatActionReport,
	enemy_report: CombatActionReport
) -> void:
	_sync_hud_and_arena()
	battle_arena.play_exchange_feedback(player_report, enemy_report)

	if player_report != null and not player_report.sfx_cue.is_empty():
		slot_machine_panel.sfx_hooks.play_cue(player_report.sfx_cue)
	elif enemy_report != null and not enemy_report.sfx_cue.is_empty():
		slot_machine_panel.sfx_hooks.play_cue(enemy_report.sfx_cue)

	var banner_parts: PackedStringArray = []
	if player_report != null and not player_report.combat_log_line.is_empty():
		banner_parts.append("You: " + player_report.combat_log_line)
	if enemy_report != null and not enemy_report.combat_log_line.is_empty():
		banner_parts.append(enemy_report.combat_log_line)
	if not banner_parts.is_empty():
		battle_arena.set_combat_banner("  ||  ".join(banner_parts))


func _on_battle_ended(is_victory: bool, summary: Dictionary) -> void:
	slot_machine_panel.set_combat_locked(true)
	_sync_hud_and_arena()

	var border_col := UIPalette.FOCUS_GOLD if is_victory else UIPalette.ACCENT_CRIMSON
	outcome_card.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, border_col, 2, 0, 10, 10)
	)

	if is_victory:
		slot_machine_panel.sfx_hooks.play_cue(&"battle_victory")
		outcome_title_label.text = "Victory!"
		outcome_title_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
		outcome_body_label.text = (
			"%s defeated in %d turns!\nHP Remaining: %d/%d\nDamage Dealt: %d  |  Gold Earned: +%d"
			% [
				summary.get("enemy_name", "Enemy"),
				int(summary.get("turns", 1)),
				int(summary.get("player_hp", 0)),
				int(summary.get("player_max_hp", 50)),
				int(summary.get("damage_dealt", 0)),
				int(summary.get("gold_earned", 0)),
			]
		)
		restart_battle_button.text = "New Battle"
		battle_arena.set_combat_banner("Victory! %s defeated" % summary.get("enemy_name", "Enemy"))
		battle_arena.set_enemy_intent_text("Defeated")
	else:
		slot_machine_panel.sfx_hooks.play_cue(&"battle_defeat")
		outcome_title_label.text = "Defeat"
		outcome_title_label.add_theme_color_override("font_color", UIPalette.TEXT_HP)
		outcome_body_label.text = (
			"%s fell on Turn %d.\nDamage Dealt: %d\nSpin Shield or Potion before heavy strikes."
			% [
				summary.get("player_name", "Hero"),
				int(summary.get("turns", 1)),
				int(summary.get("damage_dealt", 0)),
			]
		)
		restart_battle_button.text = "Retry Battle"
		battle_arena.set_combat_banner("Defeat! %s fell in battle" % summary.get("player_name", "Hero"))

	outcome_overlay.visible = true
	restart_battle_button.grab_focus()


func _on_restart_battle_pressed() -> void:
	var keep_gold := combat_controller.phase == BattleCombatController.BattlePhase.VICTORY
	outcome_overlay.visible = false
	combat_controller.start_new_battle(keep_gold)
	slot_machine_panel.spin_button.grab_focus()


func _sync_hud_and_arena() -> void:
	var p := combat_controller.player_state
	var e := combat_controller.enemy_state
	if p != null:
		top_hud.update_combat_stats(p.gold, p.current_hp, p.max_hp, p.block, p.luck)
	battle_arena.refresh_vitals(p, e)


func _refresh_guide_odds_text() -> void:
	if guide_body_label == null or slot_machine_panel == null or slot_machine_panel.probability_config == null:
		return
	var cfg := slot_machine_panel.probability_config
	var odds_parts: PackedStringArray = []
	for sym in cfg.symbols:
		if sym != null:
			odds_parts.append("%s %.0f%%" % [sym.display_name, cfg.get_probability_percent(sym.symbol_id)])
	guide_body_label.text = (
		"Symbol Odds:\n"
		+ ", ".join(odds_parts)
		+ "\n\nCombat Outcomes (3x / 2x / Mixed):\n"
		+ "- Sword: Physical strike.  Lightning: High-crit shock (3x = 100% Crit).\n"
		+ "- Diamond: Heavy burst + Gold.  Shield: Defensive Block.\n"
		+ "- Heart: Heal HP.  Potion: Heal + Block + Next-Atk Crit Buff.\n"
		+ "- Gold: Coins + light poke.  Wild: Substitutes / 3x Jackpot.\n"
		+ "- Skull: Piercing self-curse (2x = -5 HP, 3x = -10 HP & breaks Block)."
	)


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
