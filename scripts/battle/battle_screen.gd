extends Control
class_name BattleScreen

signal settings_menu_requested
signal guide_closed
signal hub_resume_run_requested

enum LayoutMode { PORTRAIT_COMPACT, PORTRAIT_TABLET, WIDE_SPLIT }

const CODEX_DATA = preload("res://scripts/ui/codex_data.gd")

@export var progression_enabled: bool = true

@onready var combat_controller: BattleCombatController = %BattleCombatController
@onready var progression_controller: RunProgressionController = %RunProgressionController
@onready var inventory_manager: InventoryManager = %InventoryManager
@onready var relic_manager: RelicManager = %RelicManager
@onready var shop_manager: ShopManager = %ShopManager
@onready var save_manager: SaveManager = %SaveManager
@onready var bgm_player: BgmPlayer = %BgmPlayer
@onready var outer_margin: MarginContainer = %OuterMargin
@onready var portrait_stack: VBoxContainer = %PortraitStack
@onready var split_row: HBoxContainer = %SplitRow
@onready var split_left_col: VBoxContainer = %SplitLeftCol
@onready var split_right_col: VBoxContainer = %SplitRightCol

@onready var top_hud: TopHud = %TopHud
@onready var compact_map_view: CompactMapView = %CompactMapView
@onready var battle_arena: BattleArena = %BattleArena
@onready var slot_machine_panel: SlotMachinePanel = %SlotMachinePanel
@onready var bottom_equipment_bar: BottomEquipmentBar = %BottomEquipmentBar

@onready var guide_overlay: ColorRect = %GuideOverlay
@onready var guide_card: PanelContainer = %GuideCard
@onready var codex_tabs_row: HBoxContainer = %CodexTabsRow
@onready var guide_body_label: Label = %GuideBodyLabel
@onready var anim_speed_button: Button = %AnimSpeedButton
@onready var shake_toggle_button: Button = %ShakeToggleButton
@onready var music_toggle_button: Button = %MusicToggleButton
@onready var open_hub_button: Button = %OpenHubButton
@onready var open_settings_button: Button = %OpenSettingsButton
@onready var close_guide_button: Button = %CloseGuideButton

@onready var outcome_overlay: ColorRect = %OutcomeOverlay
@onready var outcome_card: PanelContainer = %OutcomeCard
@onready var outcome_title_label: Label = %OutcomeTitleLabel
@onready var outcome_body_label: Label = %OutcomeBodyLabel
@onready var choice_buttons_box: VBoxContainer = %ChoiceButtonsBox
@onready var restart_battle_button: Button = %RestartBattleButton
@onready var inventory_modal: InventoryModal = %InventoryModal
@onready var shop_modal: ShopModal = %ShopModal
@onready var hub_modal: HubModal = %HubModal
@onready var dungeon_map_view: DungeonMapView = %DungeonMapView

var current_layout_mode: LayoutMode = LayoutMode.PORTRAIT_COMPACT
var _active_codex_chapter: int = 0
var _codex_tab_buttons: Array[Button] = []
var choice_buttons: Array[Button] = []
var _reward_cards_row: HBoxContainer = null
var _reward_card_slots: Array[Dictionary] = []
var _reward_draft_active: bool = false
var _reward_highlighted_idx: int = -1
var consumable_confirm_overlay: ColorRect = null
var _consumable_confirm_card: PanelContainer = null
var _consumable_confirm_icon: TextureRect = null
var _consumable_confirm_title: Label = null
var _consumable_confirm_stats: Label = null
var _consumable_confirm_desc: Label = null
var copy_seed_button: Button = null
var _last_run_seed_code: String = ""
var _run_summary_box: VBoxContainer = null
var _rs_hero_tex: TextureRect = null
var _rs_foe_tex: TextureRect = null
var _rs_headline_lbl: Label = null
var _rs_subline_lbl: Label = null
var _rs_seed_lbl: Label = null
var _rs_tile_labels: Array[Label] = []
var _rs_sanctuary_btn: Button = null
var _rs_menu_btn: Button = null
var _reopen_outcome_after_hub: bool = false
var _last_run_shards_gained: int = 0
var consumable_confirm_use_button: Button = null
var consumable_confirm_cancel_button: Button = null
var bestiary_scroll: ScrollContainer = null
var bestiary_vbox: VBoxContainer = null
var casino_modal: CasinoMinigameModal = null
var _coin_tex: Texture2D = null
var tutorial_dimmer: ColorRect = null
var tutorial_banner: PanelContainer = null
var _tutorial_ctrl: TutorialOverlayController = null
var _tutorial_step: int:
	get:
		return _tutorial_ctrl.get_step() if _tutorial_ctrl != null else 0
var combat_log := CombatLog.new()
var combat_log_overlay: ColorRect = null
var _combat_log_label: Label = null
var modal_stack: ModalStack = null
var _speed_index: int = 0
const SPEED_OPTIONS := [1.0, 1.5, 2.0]
const SPEED_LABELS := ["Speed: 1x", "Speed: 1.5x", "Speed: 2x"]


func _ready() -> void:
	ModalBackdrop.attach(guide_overlay, "res://assets/sprites/environment/crypt_arena_bg.png", 0.72)
	var guide_title := guide_card.find_child("TitleLabel", true, false) as Label if guide_card != null else null
	UIDesignSystem.style_modal_card(guide_card, guide_title, 10, 10)
	if guide_card != null:
		guide_card.custom_minimum_size = Vector2(336, 512)
		guide_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		guide_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_coin_tex = load("res://assets/sprites/ui/icon_coin.png") as Texture2D
	_setup_codex_tabs()
	_setup_bestiary_container()
	casino_modal = CasinoMinigameModal.new()
	casino_modal.name = "CasinoMinigameModal"
	add_child(casino_modal)
	casino_modal.minigame_finished.connect(_on_high_low_minigame_finished)
	UIDesignSystem.style_modal_card(outcome_card, outcome_title_label, 10, 10)
	call_deferred("_ensure_initial_battle_focus")

	choice_buttons.clear()
	if outcome_title_label != null:
		UIDesignSystem.apply_number_font(outcome_title_label, 12)
		outcome_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		outcome_title_label.add_theme_color_override("font_color", Color("#FFF4D2"))
		outcome_title_label.add_theme_color_override("font_outline_color", Color("#3A0A12"))
		outcome_title_label.add_theme_constant_override("outline_size", 3)
		outcome_title_label.add_theme_stylebox_override("normal", UIDesignSystem.make_crimson_ribbon_box(22, 6))
	if outcome_body_label != null:
		UIDesignSystem.apply_number_font(outcome_body_label, 10)
		outcome_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		outcome_body_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if outcome_card != null:
		UIDesignSystem.style_cabinet_panel(outcome_card, 12, 10)
	for idx in range(choice_buttons_box.get_child_count()):
		var btn := choice_buttons_box.get_child(idx) as Button
		UIDesignSystem.apply_number_font(btn, 10)
		choice_buttons.append(btn)
		btn.pressed.connect(func() -> void: _on_progression_choice_pressed(idx))

	top_hud.guide_requested.connect(open_guide)
	top_hud.sanctuary_requested.connect(_on_top_hud_sanctuary_requested)
	top_hud.settings_requested.connect(func() -> void: settings_menu_requested.emit())
	top_hud.stats_requested.connect(open_player_stats)
	anim_speed_button.pressed.connect(_on_cycle_anim_speed)
	shake_toggle_button.pressed.connect(_on_toggle_screen_shake)
	music_toggle_button.pressed.connect(_on_toggle_music)
	open_hub_button.pressed.connect(open_hub)
	open_settings_button.pressed.connect(_on_open_settings_pressed)
	close_guide_button.pressed.connect(close_guide)
	restart_battle_button.pressed.connect(_on_restart_battle_pressed)

	bottom_equipment_bar.bind_inventory(inventory_manager)
	bottom_equipment_bar.bind_relic_manager(relic_manager)
	bottom_equipment_bar.inventory_drawer_requested.connect(open_inventory)
	bottom_equipment_bar.quick_use_consumable_requested.connect(_on_quick_use_consumable_requested)
	_build_consumable_confirm_modal()
	_build_tutorial_banner()
	_build_combat_log_modal()
	if battle_arena != null and battle_arena.crest_panel != null:
		battle_arena.crest_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		battle_arena.crest_panel.tooltip_text = "Tap to open Combat Log (last 30 lines)"
		battle_arena.crest_panel.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (ev as InputEventMouseButton).pressed:
				open_combat_log()
		)
	if slot_machine_panel != null and slot_machine_panel.readout_panel != null:
		slot_machine_panel.readout_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		slot_machine_panel.readout_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot_machine_panel.readout_panel.tooltip_text = "Tap to open Combat Log (last 30 actions)"
		slot_machine_panel.readout_panel.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (ev as InputEventMouseButton).pressed:
				open_combat_log()
		)
	modal_stack = ModalStack.new()
	modal_stack.name = "ModalStack"
	add_child(modal_stack)

	inventory_modal.bind_inventory(inventory_manager)
	inventory_modal.bind_relic_manager(relic_manager)
	inventory_modal.bind_stats_sources(
		combat_controller.player_state,
		slot_machine_panel.probability_config,
		progression_controller,
		save_manager
	)
	inventory_modal.closed.connect(_on_inventory_modal_closed)
	inventory_modal.action_performed.connect(_on_inventory_action_performed)

	inventory_manager.bind_targets(
		combat_controller.player_state,
		slot_machine_panel.probability_config
	)
	inventory_manager.inventory_changed.connect(_sync_hud_and_arena)
	inventory_manager.item_consumed.connect(_on_item_consumed)

	relic_manager.bind_targets(
		combat_controller.player_state,
		slot_machine_panel.probability_config,
		inventory_manager
	)
	relic_manager.relics_changed.connect(_on_relics_changed)

	slot_machine_panel.bind_relic_manager(relic_manager)
	slot_machine_panel.reroll_started.connect(_on_slot_reroll_started)
	slot_machine_panel.blood_reroll_requested.connect(_on_blood_reroll_requested)
	combat_controller.bind_relic_manager(relic_manager)
	combat_controller.bind_probability_config(slot_machine_panel.probability_config)

	progression_controller.bind_inventory(inventory_manager)
	progression_controller.bind_relic_manager(relic_manager)
	progression_controller.bind_shop_manager(shop_manager)
	progression_controller.bind_save_manager(save_manager)

	hub_modal.bind_save_manager(save_manager)
	hub_modal.save_run_requested.connect(_on_hub_save_run_requested)
	hub_modal.resume_run_requested.connect(_on_hub_resume_run_requested)
	hub_modal.hub_closed.connect(_on_hub_closed)
	_apply_saved_settings()

	shop_modal.bind_systems(
		shop_manager,
		combat_controller.player_state,
		inventory_manager,
		relic_manager,
		slot_machine_panel.probability_config
	)
	shop_modal.transaction_completed.connect(_on_shop_transaction)
	shop_modal.shop_closed.connect(_on_shop_closed)

	slot_machine_panel.spin_started.connect(_on_slot_spin_started)
	slot_machine_panel.spin_completed.connect(_on_slot_spin_completed)
	slot_machine_panel.ultimate_requested.connect(_on_ultimate_requested)

	combat_controller.battle_started.connect(_on_battle_started)
	combat_controller.turn_updated.connect(_on_turn_updated)
	combat_controller.boss_phase_shifted.connect(_on_boss_phase_shifted)
	combat_controller.boss_rule_shift_activated.connect(_on_boss_rule_shift_activated)
	combat_controller.partner_spawned.connect(func(_p: CombatantState) -> void: _sync_hud_and_arena())
	battle_arena.enemy_targeted.connect(func(idx: int) -> void:
		combat_controller.set_target_enemy(idx)
		_sync_hud_and_arena()
	)
	combat_controller.fever_triggered.connect(_on_fever_triggered)
	combat_controller.round_resolved.connect(_on_round_resolved)
	combat_controller.battle_ended.connect(_on_battle_ended)

	progression_controller.run_started.connect(_on_run_started)
	progression_controller.floor_started.connect(func(fl: int) -> void:
		if battle_arena != null and DisplayServer.get_name() != "headless":
			battle_arena.show_floor_title_card(fl, progression_controller.run_seed)
	)
	progression_controller.map_updated.connect(_on_progression_map_updated)
	progression_controller.high_low_minigame_requested.connect(_on_high_low_minigame_requested)
	progression_controller.encounter_activated.connect(_on_encounter_activated)
	compact_map_view.expand_map_requested.connect(func() -> void: open_full_map(false))
	dungeon_map_view.encounter_entered.connect(_on_map_encounter_entered)
	progression_controller.merchant_shop_opened.connect(_on_merchant_shop_opened)
	progression_controller.modal_choices_ready.connect(_on_modal_choices_ready)
	progression_controller.run_defeated.connect(_on_run_defeated)
	progression_controller.run_victory.connect(_on_run_victory)

	resized.connect(_update_responsive_layout)
	_update_responsive_layout()

	if progression_enabled:
		progression_controller.start_new_run(
			combat_controller.player_state,
			slot_machine_panel.probability_config,
			true
		)
	else:
		combat_controller.start_new_battle(false)
		inventory_manager.reset_to_starter_loadout()
		relic_manager.reset_for_new_run()


func set_progression_enabled(enabled: bool) -> void:
	progression_enabled = enabled
	outcome_overlay.visible = false
	choice_buttons_box.visible = false
	if progression_enabled:
		progression_controller.start_new_run(
			combat_controller.player_state,
			slot_machine_panel.probability_config,
			true
		)
	else:
		top_hud.update_progression_info(1, 1, 8)
		combat_controller.start_new_battle(false)
		inventory_manager.reset_to_starter_loadout()
		relic_manager.reset_for_new_run()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if modal_stack != null and modal_stack.pop_top():
			get_viewport().set_input_as_handled()
		elif tutorial_dimmer != null and tutorial_dimmer.visible:
			dismiss_tutorial()
			get_viewport().set_input_as_handled()
		elif consumable_confirm_overlay != null and consumable_confirm_overlay.visible:
			close_consumable_confirm()
			get_viewport().set_input_as_handled()
		elif dungeon_map_view.visible and dungeon_map_view.close_map_button.visible:
			dungeon_map_view.close_map()
			get_viewport().set_input_as_handled()
		elif hub_modal.visible:
			hub_modal.close_hub()
			get_viewport().set_input_as_handled()
		elif shop_modal.visible:
			shop_modal.close_shop()
			get_viewport().set_input_as_handled()
		elif inventory_modal.visible:
			inventory_modal.close_modal()
			get_viewport().set_input_as_handled()
		elif guide_overlay.visible:
			close_guide()
			get_viewport().set_input_as_handled()
		elif outcome_overlay.visible and restart_battle_button.visible:
			_on_restart_battle_pressed()
			get_viewport().set_input_as_handled()
		elif bottom_equipment_bar.selected_index != -1:
			bottom_equipment_bar.clear_selection_preview()
			get_viewport().set_input_as_handled()


func open_inventory(preferred_slot: int = 0) -> void:
	if slot_machine_panel.is_spinning:
		return
	inventory_modal.bind_stats_sources(
		combat_controller.player_state,
		slot_machine_panel.probability_config,
		progression_controller,
		save_manager
	)
	var can_use := (
		combat_controller.player_state != null
		and combat_controller.player_state.is_alive()
	)
	inventory_modal.open_modal(preferred_slot, can_use)


func open_player_stats() -> void:
	if slot_machine_panel.is_spinning:
		return
	inventory_modal.bind_stats_sources(
		combat_controller.player_state,
		slot_machine_panel.probability_config,
		progression_controller,
		save_manager
	)
	inventory_modal.open_stats_modal()


func _build_consumable_confirm_modal() -> void:
	consumable_confirm_overlay = ColorRect.new()
	consumable_confirm_overlay.name = "ConsumableConfirmOverlay"
	consumable_confirm_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	consumable_confirm_overlay.color = Color(0.05, 0.04, 0.07, 0.84)
	consumable_confirm_overlay.visible = false
	consumable_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	consumable_confirm_overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if _consumable_confirm_card != null and not _consumable_confirm_card.get_global_rect().has_point(ev.global_position):
				close_consumable_confirm()
	)
	add_child(consumable_confirm_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	consumable_confirm_overlay.add_child(center)

	_consumable_confirm_card = PanelContainer.new()
	_consumable_confirm_card.custom_minimum_size = Vector2(296, 0)
	UIDesignSystem.style_card(_consumable_confirm_card, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 12, 10)
	center.add_child(_consumable_confirm_card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_consumable_confirm_card.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header.alignment = BoxContainer.ALIGNMENT_BEGIN
	vbox.add_child(header)

	_consumable_confirm_icon = TextureRect.new()
	_consumable_confirm_icon.custom_minimum_size = Vector2(40, 40)
	_consumable_confirm_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_consumable_confirm_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_consumable_confirm_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(_consumable_confirm_icon)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	header.add_child(title_box)

	var prompt_lbl := Label.new()
	prompt_lbl.text = "Use Consumable?"
	prompt_lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	prompt_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	title_box.add_child(prompt_lbl)

	_consumable_confirm_title = Label.new()
	_consumable_confirm_title.add_theme_font_size_override("font_size", 12)
	_consumable_confirm_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_box.add_child(_consumable_confirm_title)

	_consumable_confirm_stats = Label.new()
	_consumable_confirm_stats.add_theme_font_size_override("font_size", 10)
	_consumable_confirm_stats.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	_consumable_confirm_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_consumable_confirm_stats)

	_consumable_confirm_desc = Label.new()
	_consumable_confirm_desc.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	_consumable_confirm_desc.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	_consumable_confirm_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_consumable_confirm_desc)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(btn_row)

	consumable_confirm_use_button = Button.new()
	consumable_confirm_use_button.custom_minimum_size = Vector2(124, 44)
	consumable_confirm_use_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	consumable_confirm_use_button.text = "Use Now"
	UIDesignSystem.style_button(consumable_confirm_use_button, &"primary")
	UIDesignSystem.attach_press_feedback(consumable_confirm_use_button)
	consumable_confirm_use_button.pressed.connect(_on_confirm_use_consumable)
	btn_row.add_child(consumable_confirm_use_button)

	consumable_confirm_cancel_button = Button.new()
	consumable_confirm_cancel_button.custom_minimum_size = Vector2(104, 44)
	consumable_confirm_cancel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	consumable_confirm_cancel_button.text = "Cancel"
	UIDesignSystem.style_button(consumable_confirm_cancel_button, &"stone")
	UIDesignSystem.attach_press_feedback(consumable_confirm_cancel_button)
	consumable_confirm_cancel_button.pressed.connect(close_consumable_confirm)
	btn_row.add_child(consumable_confirm_cancel_button)


func _on_quick_use_consumable_requested(item: ItemData) -> void:
	if item == null or not item.is_consumable():
		return
	if slot_machine_panel.is_spinning or combat_controller.player_state == null or not combat_controller.player_state.is_alive():
		return
	if consumable_confirm_overlay == null:
		return
	_consumable_confirm_icon.texture = item.icon
	_consumable_confirm_title.text = "[%s] %s" % [item.get_rarity_name(), item.display_name]
	_consumable_confirm_title.add_theme_color_override("font_color", item.get_rarity_color())
	_consumable_confirm_stats.text = item.format_stat_summary()
	_consumable_confirm_desc.text = item.description
	consumable_confirm_overlay.visible = true
	UIMotion.pop_in(_consumable_confirm_card)
	consumable_confirm_use_button.grab_focus()


func _on_confirm_use_consumable() -> void:
	close_consumable_confirm()
	if slot_machine_panel.is_spinning or combat_controller.player_state == null or not combat_controller.player_state.is_alive():
		return
	var summary := inventory_manager.use_equipped_consumable()
	if not summary.is_empty():
		_sync_hud_and_arena()


func close_consumable_confirm() -> void:
	if consumable_confirm_overlay != null:
		consumable_confirm_overlay.visible = false
	slot_machine_panel.spin_button.grab_focus()


func _on_inventory_modal_closed() -> void:
	_sync_hud_and_arena()
	if bottom_equipment_bar.slot_buttons.size() > 5:
		bottom_equipment_bar.slot_buttons[5].grab_focus()
	else:
		slot_machine_panel.spin_button.grab_focus()


func _on_inventory_action_performed(feedback_text: String) -> void:
	if feedback_text.contains("Equipped"):
		slot_machine_panel.sfx_hooks.play_cue(&"blade_draw")
	else:
		slot_machine_panel.sfx_hooks.play_cue(&"win_pair")
	if not feedback_text.is_empty() and not outcome_overlay.visible:
		battle_arena.set_combat_banner(feedback_text)
	_sync_hud_and_arena()


func _on_item_consumed(item: ItemData, summary_text: String) -> void:
	if item != null:
		if item.use_hold_charges > 0:
			slot_machine_panel.grant_bonus_holds(item.use_hold_charges)
		if item.use_reroll_charges > 0:
			slot_machine_panel.grant_bonus_rerolls(item.use_reroll_charges)
		if item.use_reveal_map_rows > 0 and progression_controller != null:
			progression_controller.grant_floor_map_reveal_rows(item.use_reveal_map_rows)
		if item.use_clear_grid_hazards:
			slot_machine_panel.clear_cell_hazards()
		if item.use_no_skull_next_spin:
			slot_machine_panel.arm_no_skull_next_spin()
	slot_machine_panel.sfx_hooks.play_cue(&"potion_cork")
	slot_machine_panel.sfx_hooks.play_cue(&"potion_gulp")
	battle_arena.set_combat_banner(summary_text)
	_sync_hud_and_arena()
	if _tutorial_ctrl != null and _tutorial_ctrl.get_step() == 3:
		dismiss_tutorial()


func open_guide() -> void:
	slot_machine_panel.sfx_hooks.play_cue(&"parchment_rustle")
	show_codex_chapter(0)
	guide_overlay.visible = true
	guide_overlay.move_to_front()
	UIMotion.pop_in(guide_card)
	close_guide_button.grab_focus()


func close_guide() -> void:
	guide_overlay.visible = false
	if top_hud != null and top_hud.menu_button != null and top_hud.menu_button.visible:
		top_hud.menu_button.grab_focus()
	elif slot_machine_panel != null and slot_machine_panel.spin_button != null:
		slot_machine_panel.spin_button.grab_focus()
	guide_closed.emit()


func _on_top_hud_sanctuary_requested() -> void:
	# Do not interrupt an active reel spin; open Sanctuary safely as a non-destructive overlay.
	if slot_machine_panel != null and slot_machine_panel.is_spinning:
		return
	open_hub()


func open_hub() -> void:
	guide_overlay.visible = false
	hub_modal.open_hub()


func _on_hub_closed() -> void:
	_sync_hud_and_arena()
	if _reopen_outcome_after_hub:
		_reopen_outcome_after_hub = false
		if _rs_tile_labels.size() >= 4 and save_manager != null:
			_rs_tile_labels[3].text = "+%d Shards\nTotal: %d" % [_last_run_shards_gained, save_manager.soul_shards]
		outcome_overlay.visible = true
		restart_battle_button.grab_focus()
		return
	if top_hud != null and top_hud.menu_button != null and top_hud.menu_button.visible:
		top_hud.menu_button.grab_focus()
	elif slot_machine_panel != null and slot_machine_panel.spin_button != null:
		slot_machine_panel.spin_button.grab_focus()


func _on_hub_save_run_requested() -> void:
	var ok := save_manager.save_active_run(
		progression_controller,
		combat_controller.player_state,
		inventory_manager,
		relic_manager,
		shop_manager,
		slot_machine_panel.probability_config,
		combat_controller,
		slot_machine_panel
	)
	hub_modal.show_feedback(
		"Run progress saved to disk." if ok else "Could not save run right now.",
		ok
	)


func _on_hub_resume_run_requested() -> void:
	if hub_resume_run_requested.get_connections().size() > 0:
		hub_resume_run_requested.emit()
		return
	var data := save_manager.load_active_run_data()
	var ok := save_manager.apply_active_run(
		data,
		progression_controller,
		combat_controller.player_state,
		inventory_manager,
		relic_manager,
		shop_manager,
		slot_machine_panel.probability_config,
		combat_controller,
		slot_machine_panel
	)
	if ok:
		hub_modal.close_hub()
		_sync_hud_and_arena()
		battle_arena.set_combat_banner("Resumed Floor %d, Stage %d/%d" % [
			progression_controller.floor_number,
			progression_controller.stage_index,
			progression_controller.stages_per_floor,
		])
	else:
		hub_modal.show_feedback("No saved run found to resume.", false)


func _apply_saved_settings() -> void:
	if save_manager == null:
		return
	_speed_index = clampi(save_manager.saved_speed_index, 0, SPEED_OPTIONS.size() - 1)
	var spd: float = SPEED_OPTIONS[_speed_index]
	battle_arena.animation_speed_scale = spd
	slot_machine_panel.set_animation_speed(spd)
	anim_speed_button.text = SPEED_LABELS[_speed_index]

	battle_arena.reduced_screen_shake = save_manager.saved_reduced_shake
	shake_toggle_button.text = "Shake: Reduced" if battle_arena.reduced_screen_shake else "Shake: On"

	if bgm_player != null:
		bgm_player.set_muted(save_manager.saved_music_muted)
	music_toggle_button.text = "Music: Off" if save_manager.saved_music_muted else "Music: On"
	if slot_machine_panel != null and slot_machine_panel.sfx_hooks != null:
		slot_machine_panel.sfx_hooks.muted = save_manager.saved_sfx_muted
	HapticsHelper.enabled = save_manager.saved_haptics_enabled
	UIMotion.reduced_motion = save_manager.saved_reduced_motion
	if UIMotion.reduced_motion:
		battle_arena.reduced_screen_shake = true
	if slot_machine_panel != null:
		slot_machine_panel.set_lever_on_left(save_manager.saved_lever_on_left)
	UIPalette.colorblind_mode = save_manager.saved_colorblind_mode
	if top_hud != null:
		top_hud.refresh_palette()
	_apply_text_scale(save_manager.saved_text_scale_large)


func _apply_text_scale(is_large: bool) -> void:
	var th := load("res://resources/themes/dark_fantasy_theme.tres") as Theme
	if th != null:
		th.default_font_size = 14 if is_large else UIDesignSystem.FONT_BODY
	if is_inside_tree() and get_tree() != null and get_tree().root != null:
		UIDesignSystem.apply_text_scale_recursive(get_tree().root, is_large)


func toggle_reduced_motion() -> bool:
	UIMotion.reduced_motion = not UIMotion.reduced_motion
	if UIMotion.reduced_motion:
		battle_arena.reduced_screen_shake = true
	if save_manager != null:
		save_manager.saved_reduced_motion = UIMotion.reduced_motion
		if save_manager.auto_save_enabled:
			save_manager.save_meta_profile()
	return UIMotion.reduced_motion


func toggle_text_size() -> bool:
	var next_large := not (save_manager.saved_text_scale_large if save_manager != null else false)
	if save_manager != null:
		save_manager.saved_text_scale_large = next_large
		if save_manager.auto_save_enabled:
			save_manager.save_meta_profile()
	_apply_text_scale(next_large)
	return next_large


func toggle_lever_side() -> bool:
	var next_left := not (save_manager.saved_lever_on_left if save_manager != null else false)
	if save_manager != null:
		save_manager.saved_lever_on_left = next_left
		if save_manager.auto_save_enabled:
			save_manager.save_meta_profile()
	if slot_machine_panel != null:
		slot_machine_panel.set_lever_on_left(next_left)
	return next_left


func toggle_haptics() -> bool:
	HapticsHelper.enabled = not HapticsHelper.enabled
	if save_manager != null:
		save_manager.saved_haptics_enabled = HapticsHelper.enabled
		if save_manager.auto_save_enabled:
			save_manager.save_meta_profile()
	if HapticsHelper.enabled:
		HapticsHelper.tap()
	return HapticsHelper.enabled


func _on_open_settings_pressed() -> void:
	guide_overlay.visible = false
	settings_menu_requested.emit()


func toggle_sfx_muted() -> bool:
	var sfx := slot_machine_panel.sfx_hooks
	sfx.muted = not sfx.muted
	if save_manager != null:
		save_manager.saved_sfx_muted = sfx.muted
		if save_manager.auto_save_enabled:
			save_manager.save_meta_profile()
	if not sfx.muted:
		sfx.play_cue(&"reel_tick", 1.05)
	return sfx.muted


func cycle_master_volume() -> int:
	var levels := [100, 75, 50, 25]
	var cur := save_manager.saved_master_volume_pct if save_manager != null else 100
	var idx := levels.find(cur)
	var next_pct: int = levels[(idx + 1) % levels.size()]
	if save_manager != null:
		save_manager.saved_master_volume_pct = next_pct
		if save_manager.auto_save_enabled:
			save_manager.save_meta_profile()
	if AudioServer.get_bus_count() > 0:
		AudioServer.set_bus_volume_db(0, linear_to_db(float(next_pct) / 100.0))
	slot_machine_panel.sfx_hooks.play_cue(&"reel_tick", 1.0)
	return next_pct


func toggle_damage_numbers() -> bool:
	battle_arena.show_damage_numbers = not battle_arena.show_damage_numbers
	if save_manager != null:
		save_manager.saved_show_damage_numbers = battle_arena.show_damage_numbers
		if save_manager.auto_save_enabled:
			save_manager.save_meta_profile()
	slot_machine_panel.sfx_hooks.play_cue(&"reel_tick", 1.0)
	return battle_arena.show_damage_numbers


func cycle_colorblind_mode() -> int:
	UIPalette.colorblind_mode = (UIPalette.colorblind_mode + 1) % 3
	if save_manager != null:
		save_manager.saved_colorblind_mode = UIPalette.colorblind_mode
		if save_manager.auto_save_enabled:
			save_manager.save_meta_profile()
	if top_hud != null:
		top_hud.refresh_palette()
	_sync_hud_and_arena()
	return UIPalette.colorblind_mode


func get_settings_state() -> Dictionary:
	var run_line := ""
	if progression_controller != null:
		var cdef := HeroClassData.get_class_def(progression_controller.active_class_id)
		var hero_n := String(cdef.get("title", "Hero"))
		if progression_controller.is_daily_run and not progression_controller.daily_date_key.is_empty():
			run_line = "%s | Daily %s" % [hero_n, progression_controller.daily_date_key]
		else:
			var mdef := SaveManager.get_mutator_def(progression_controller.active_mutator_id)
			var mtitle := String(mdef.get("title", "None"))
			var seed_part := (" | %s" % RunProgressionController.format_seed_code(progression_controller.run_seed)) if progression_controller.run_seed != 0 else ""
			var mod_part := (" | %s" % mtitle) if progression_controller.active_mutator_id != "none" else ""
			run_line = "%s | Heat %d%s%s" % [hero_n, progression_controller.heat_level, mod_part, seed_part]
	return {
		"music_muted": bgm_player.muted if bgm_player != null else false,
		"sfx_muted": slot_machine_panel.sfx_hooks.muted if slot_machine_panel != null else false,
		"master_volume_pct": save_manager.saved_master_volume_pct if save_manager != null else 100,
		"speed_label": SPEED_LABELS[_speed_index],
		"show_damage_numbers": battle_arena.show_damage_numbers,
		"reduced_shake": battle_arena.reduced_screen_shake,
		"haptics_enabled": HapticsHelper.enabled,
		"reduced_motion": UIMotion.reduced_motion,
		"text_scale_large": save_manager.saved_text_scale_large if save_manager != null else false,
		"lever_on_left": save_manager.saved_lever_on_left if save_manager != null else false,
		"colorblind_mode": UIPalette.colorblind_mode,
		"has_run_save": save_manager.has_saved_run() if save_manager != null else false,
		"run_summary_line": run_line,
	}


func auto_save_current_state() -> bool:
	if save_manager == null or not save_manager.auto_save_enabled:
		return false
	save_manager.save_meta_profile()
	if combat_controller.player_state != null and combat_controller.player_state.is_alive():
		return save_manager.save_active_run(
			progression_controller,
			combat_controller.player_state,
			inventory_manager,
			relic_manager,
			shop_manager,
			slot_machine_panel.probability_config,
			combat_controller,
			slot_machine_panel
		)
	return false


func _on_cycle_anim_speed() -> void:
	_speed_index = (_speed_index + 1) % SPEED_OPTIONS.size()
	var spd: float = SPEED_OPTIONS[_speed_index]
	battle_arena.animation_speed_scale = spd
	slot_machine_panel.set_animation_speed(spd)
	anim_speed_button.text = SPEED_LABELS[_speed_index]
	if save_manager != null:
		save_manager.saved_speed_index = _speed_index
		if save_manager.auto_save_enabled:
			save_manager.save_meta_profile()
	slot_machine_panel.sfx_hooks.play_cue(&"reel_tick", 1.1)


func _on_toggle_screen_shake() -> void:
	battle_arena.reduced_screen_shake = not battle_arena.reduced_screen_shake
	shake_toggle_button.text = "Shake: Reduced" if battle_arena.reduced_screen_shake else "Shake: On"
	if save_manager != null:
		save_manager.saved_reduced_shake = battle_arena.reduced_screen_shake
		if save_manager.auto_save_enabled:
			save_manager.save_meta_profile()
	slot_machine_panel.sfx_hooks.play_cue(&"reel_tick", 0.95)


func _on_toggle_music() -> void:
	var next_muted := not (bgm_player.muted if bgm_player != null else false)
	if bgm_player != null:
		bgm_player.set_muted(next_muted)
	music_toggle_button.text = "Music: Off" if next_muted else "Music: On"
	if save_manager != null:
		save_manager.saved_music_muted = next_muted
		if save_manager.auto_save_enabled:
			save_manager.save_meta_profile()
	slot_machine_panel.sfx_hooks.play_cue(&"reel_tick", 1.0)


func _on_slot_spin_started() -> void:
	if slot_machine_panel.wager_armed and combat_controller.player_state != null:
		if slot_machine_panel.free_wager_available:
			slot_machine_panel.free_wager_available = false
		elif combat_controller.player_state.gold >= SlotMachinePanel.WAGER_GOLD_COST:
			combat_controller.player_state.gold -= SlotMachinePanel.WAGER_GOLD_COST
			combat_controller.player_state.gold_changed.emit(combat_controller.player_state.gold)
		else:
			slot_machine_panel.wager_armed = false
	combat_controller.notify_spin_started()
	if _tutorial_ctrl != null and (_tutorial_ctrl.get_step() == 1 or _tutorial_ctrl.get_step() == 2):
		advance_tutorial_step()
	_sync_hud_and_arena()
	battle_arena.set_combat_banner(
		"Turn %d: WAGER Spin!" % combat_controller.turn_number
		if slot_machine_panel.wager_armed
		else "Turn %d: Reels spinning..." % combat_controller.turn_number
	)


func _on_slot_reroll_started() -> void:
	if _tutorial_ctrl != null and _tutorial_ctrl.get_step() == 2:
		advance_tutorial_step()
	_sync_hud_and_arena()
	battle_arena.set_combat_banner("Turn %d: Tactical Reroll!" % combat_controller.turn_number)


func _on_slot_spin_completed(result: SlotSpinResult) -> void:
	if slot_machine_panel.is_last_spin_reroll:
		combat_controller.resolve_reroll_spin(result, slot_machine_panel.is_last_spin_nudge)
	else:
		combat_controller.resolve_spin_turn(result)


func _on_relics_changed() -> void:
	_sync_hud_and_arena()


func _on_run_started(floor_num: int, stage_idx: int, total_stages: int) -> void:
	shop_modal.visible = false
	battle_arena.apply_floor_theme(floor_num)
	top_hud.update_progression_info(floor_num, stage_idx, total_stages)


func _on_merchant_shop_opened(encounter: EncounterNodeData) -> void:
	outcome_overlay.visible = false
	_sync_hud_only()
	shop_modal.open_shop(
		encounter.floor_number if encounter != null else 1,
		encounter.title if encounter != null else "Wandering Broker"
	)


func _on_shop_transaction(feedback_text: String) -> void:
	slot_machine_panel.sfx_hooks.play_cue(&"shop_buy")
	if not feedback_text.is_empty():
		battle_arena.set_combat_banner(feedback_text)
	_sync_hud_and_arena()


func _on_shop_closed(summary_note: String) -> void:
	_sync_hud_and_arena()
	progression_controller.finish_merchant_visit(summary_note, combat_controller.player_state)


func _on_encounter_activated(encounter: EncounterNodeData) -> void:
	if slot_machine_panel != null:
		slot_machine_panel.pattern_floor_scale = 1.0 + float(maxi(0, encounter.floor_number - 1)) * 0.25
	battle_arena.apply_encounter_environment(encounter.floor_number, encounter.encounter_type)
	top_hud.update_progression_info(
		encounter.floor_number,
		encounter.stage_index,
		encounter.total_stages
	)
	top_hud.set_in_combat(encounter.is_combat_encounter())
	if encounter.is_combat_encounter():
		outcome_overlay.visible = false
		choice_buttons_box.visible = false
		slot_machine_panel.set_combat_locked(false)
		var duo_partner := RunProgressionController.roll_duo_partner_stats(encounter, progression_controller.rng) if progression_controller != null else null
		combat_controller.start_encounter_battle(encounter.enemy_stats, duo_partner)
		_apply_opening_biome_and_affix_rules(encounter)
		if encounter.encounter_type == EncounterNodeData.EncounterType.BOSS:
			slot_machine_panel.sfx_hooks.play_cue(&"boss_roar")
			battle_arena.play_boss_intro_banner(encounter.title, encounter.floor_number)
		battle_arena.set_combat_banner(
			"Stage %d/%d (%s): %s" % [
				encounter.stage_index,
				encounter.total_stages,
				encounter.get_type_tag(),
				encounter.title,
			]
		)
	else:
		slot_machine_panel.set_combat_locked(true)
		battle_arena.bind_non_combat_event(encounter, combat_controller.player_state)
		if save_manager != null and encounter.encounter_type == EncounterNodeData.EncounterType.MYSTERY and not encounter.event_variant.is_empty():
			var ev_bounty := save_manager.record_event_discovery(String(encounter.event_variant))
			if ev_bounty > 0 and battle_arena != null:
				battle_arena.show_relic_trigger_toast("Event Discovered! +%d Shards" % ev_bounty, UIDesignSystem.get_ui_icon(&"treasure"))
		if save_manager != null and progression_controller != null and progression_controller.is_in_side_area():
			var va_bounty := save_manager.record_event_discovery("side_area_vault")
			if va_bounty > 0 and battle_arena != null:
				battle_arena.show_relic_trigger_toast("Side Vault Found! +%d Shards" % va_bounty, UIDesignSystem.get_ui_icon(&"treasure"))
		_sync_hud_only()


func _apply_opening_biome_and_affix_rules(encounter: EncounterNodeData) -> void:
	if encounter == null or slot_machine_panel == null:
		return
	var f := maxi(1, encounter.floor_number)
	var b := BiomeCatalog.get_biome(f)
	var seed_val := progression_controller.run_seed if progression_controller != null else 0
	var emod := BiomeCatalog.get_endless_modifier(f, seed_val)

	# 1. Hazard-interacting Elite affixes
	match encounter.affix_id:
		&"smoldering":
			slot_machine_panel.corrupt_random_cell(&"burn", 2)
		&"glacial":
			slot_machine_panel.corrupt_random_cell(&"frost", 2)
		&"shrouded":
			slot_machine_panel.corrupt_random_cell(&"curse", 2)

	# 2. Biome hazard bias (Floors 2-5: Elite/Boss or even stages open with biome hazard)
	var bias: StringName = b.get("hazard_bias", &"")
	if not bias.is_empty() and (encounter.encounter_type != EncounterNodeData.EncounterType.NORMAL or encounter.stage_index % 2 == 0):
		slot_machine_panel.corrupt_random_cell(bias, 2)

	# 3. Floor 5 Void Floor & Floor 6+ Void Shackle: 1 reel locked for 1 spin at combat start
	var lock_opening := bool(b.get("opening_reel_lock", false)) or bool(emod.get("opening_reel_lock", false))
	if lock_opening:
		var reel_idx := encounter.stage_index % 3
		slot_machine_panel.lock_reel_for_spins(reel_idx, 1)

	# 4. Floor 6+ seeded endless modifier hazards / opening enemy block
	if not emod.is_empty():
		var e_haz: StringName = emod.get("hazard_kind", &"")
		if not e_haz.is_empty():
			slot_machine_panel.corrupt_random_cell(e_haz, 2)
		var e_blk := int(emod.get("opening_enemy_block", 0))
		if e_blk > 0 and combat_controller != null and combat_controller.enemy_state != null:
			combat_controller.enemy_state.add_block(e_blk)

	# 4b. Pack C Heat 2+: Bosses corrupt 1 cell (Curse, 2T) on Turn 1 + Endless Milestones
	var h_lv := progression_controller.heat_level if progression_controller != null else 0
	if h_lv >= 2 and encounter.encounter_type == EncounterNodeData.EncounterType.BOSS:
		slot_machine_panel.corrupt_random_cell(&"curse", 2)
	if save_manager != null:
		if f >= 5:
			_try_award_milestone(&"endless_f5")
			if save_manager.has_method("complete_daily_bounty"):
				save_manager.complete_daily_bounty(&"daily_endless")
		if f >= 8:
			_try_award_milestone(&"endless_f8")
		if f >= 10:
			_try_award_milestone(&"endless_f10")
		if f >= 3 and save_manager.has_method("complete_daily_bounty"):
			save_manager.complete_daily_bounty(&"daily_floor3")

	# 5. Boss Pact / Mutator opening Burn cell curses
	if combat_controller != null and combat_controller.player_state != null:
		var ps := combat_controller.player_state
		if ps.has_curse(&"start_burn_cell") or ps.has_curse(&"double_hazard_mutator"):
			slot_machine_panel.corrupt_random_cell(&"burn", 2)


func _on_modal_choices_ready(
	step: int,
	title: String,
	body: String,
	button_entries: Array
) -> void:
	_sync_hud_only()
	outcome_title_label.text = title
	outcome_title_label.add_theme_color_override("font_color", Color("#FFF4D2"))
	outcome_body_label.text = body

	restart_battle_button.visible = false
	if copy_seed_button != null:
		copy_seed_button.visible = false
	if _run_summary_box != null:
		_run_summary_box.visible = false
	if outcome_body_label != null:
		outcome_body_label.visible = true
	choice_buttons_box.visible = true

	var first_focus_btn: Button = null
	var use_3card_draft := (
		step == RunProgressionController.RunStep.REWARD_SELECTION
		and button_entries.size() >= 3
		and choice_buttons.size() >= 3
	)
	_sync_event_portrait_medallion(step, use_3card_draft)
	if use_3card_draft:
		first_focus_btn = _present_reward_3card_draft(button_entries)
	else:
		_restore_vertical_choice_buttons()
		UIDesignSystem.style_cabinet_panel(outcome_card, 12, 10)
		if outcome_card != null:
			outcome_card.custom_minimum_size = Vector2(324, 296)
		if outcome_body_label != null:
			outcome_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for idx in range(choice_buttons.size()):
			var btn := choice_buttons[idx]
			if idx < button_entries.size():
				var entry: Dictionary = button_entries[idx]
				var lbl_text := String(entry.get("label", "Select"))
				btn.visible = true
				btn.text = lbl_text
				btn.icon = _resolve_progression_choice_icon(lbl_text)
				btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
				btn.disabled = not bool(entry.get("enabled", true))
				var variant := &"primary" if (lbl_text.contains("[Boss]") or lbl_text.contains("Blood Altar")) else (&"amber" if lbl_text.contains("[Treasure]") or lbl_text.contains("[Merchant]") else &"stone")
				UIDesignSystem.style_button(btn, variant)
				_apply_reward_rarity_border(btn, lbl_text)
				UIDesignSystem.attach_press_feedback(btn)
				if first_focus_btn == null and not btn.disabled:
					first_focus_btn = btn
			else:
				btn.visible = false

	outcome_overlay.visible = true
	UIMotion.pop_in(outcome_card)
	if first_focus_btn != null:
		first_focus_btn.grab_focus()
		if use_3card_draft:
			var f_idx := choice_buttons.find(first_focus_btn)
			if f_idx >= 0:
				_set_reward_card_highlight(f_idx)

	if step == RunProgressionController.RunStep.PATH_SELECTION and progression_controller.current_map != null and progression_controller.stage_index > 1:
		_sync_map_fog_state()
		dungeon_map_view.open_map(progression_controller.current_map, true, false)

	if step == RunProgressionController.RunStep.REWARD_SELECTION:
		slot_machine_panel.sfx_hooks.play_cue(&"battle_victory")


func _ensure_reward_cards_row() -> void:
	if _reward_cards_row != null:
		return
	_reward_cards_row = HBoxContainer.new()
	_reward_cards_row.name = "RewardCardsRow"
	_reward_cards_row.visible = false
	_reward_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_reward_cards_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reward_cards_row.add_theme_constant_override("separation", 6)
	choice_buttons_box.add_child(_reward_cards_row)

	_reward_card_slots.clear()
	for idx in range(3):
		var card := PanelContainer.new()
		card.name = "RewardDraftCard%d" % idx
		card.custom_minimum_size = Vector2(104, 212)
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.clip_contents = true
		card.mouse_filter = Control.MOUSE_FILTER_PASS

		var vbox := VBoxContainer.new()
		vbox.name = "CardInnerVBox"
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.add_theme_constant_override("separation", 5)
		card.add_child(vbox)

		# 1. Compact Title Plate
		var title_plate := PanelContainer.new()
		title_plate.name = "TitlePlate"
		title_plate.custom_minimum_size = Vector2(0, 32)
		title_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_plate.add_theme_stylebox_override(
			"panel",
			UIPalette.make_pixel_box(Color("#140E1C"), Color("#5C4A6B"), 1, 0, 3, 2)
		)
		var title_lbl := Label.new()
		title_lbl.name = "CardTitleLabel"
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.max_lines_visible = 2
		title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.add_theme_font_override("font", UIDesignSystem.get_number_font())
		title_lbl.add_theme_font_size_override("font_size", 12)
		title_plate.add_child(title_lbl)
		vbox.add_child(title_plate)

		# 2. 44x44 Circular Gold-Framed Icon Medallion
		var med_center := CenterContainer.new()
		med_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var medallion := PanelContainer.new()
		medallion.name = "IconMedallion"
		medallion.custom_minimum_size = Vector2(44, 44)
		medallion.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		medallion.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		medallion.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon_rect := TextureRect.new()
		icon_rect.name = "CardIcon"
		icon_rect.custom_minimum_size = Vector2(32, 32)
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		medallion.add_child(icon_rect)
		med_center.add_child(medallion)
		vbox.add_child(med_center)

		# 3. Pros & Cons Lines
		var stats_box := VBoxContainer.new()
		stats_box.name = "StatsBox"
		stats_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		stats_box.alignment = BoxContainer.ALIGNMENT_CENTER
		stats_box.add_theme_constant_override("separation", 2)
		stats_box.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var pros_lbl := Label.new()
		pros_lbl.name = "ProsLabel"
		pros_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pros_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pros_lbl.max_lines_visible = 5
		pros_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		pros_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pros_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pros_lbl.add_theme_font_override("font", UIDesignSystem.get_number_font())
		pros_lbl.add_theme_font_size_override("font_size", 10)
		stats_box.add_child(pros_lbl)

		var cons_lbl := Label.new()
		cons_lbl.name = "ConsLabel"
		cons_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cons_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cons_lbl.max_lines_visible = 2
		cons_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cons_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cons_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cons_lbl.add_theme_font_override("font", UIDesignSystem.get_number_font())
		cons_lbl.add_theme_font_size_override("font_size", 11)
		cons_lbl.add_theme_color_override("font_color", Color("#FF6E7A"))
		stats_box.add_child(cons_lbl)
		vbox.add_child(stats_box)

		# 4. Button Host (bottom of card)
		var btn_host := VBoxContainer.new()
		btn_host.name = "ButtonHost"
		btn_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_child(btn_host)

		var card_idx := idx
		card.mouse_entered.connect(func() -> void:
			if _reward_draft_active:
				_set_reward_card_highlight(card_idx)
		)

		_reward_cards_row.add_child(card)
		_reward_card_slots.append({
			"card": card,
			"title_lbl": title_lbl,
			"medallion": medallion,
			"icon_rect": icon_rect,
			"pros_lbl": pros_lbl,
			"cons_lbl": cons_lbl,
			"btn_host": btn_host,
			"rarity": 0,
		})

	for idx in range(mini(3, choice_buttons.size())):
		var btn := choice_buttons[idx]
		var card_idx := idx
		btn.focus_entered.connect(func() -> void:
			if _reward_draft_active:
				_set_reward_card_highlight(card_idx)
		)
		btn.mouse_entered.connect(func() -> void:
			if _reward_draft_active:
				_set_reward_card_highlight(card_idx)
		)


func _make_reward_card_box(rarity: int, highlighted: bool) -> StyleBox:
	if highlighted:
		var gold_tex := "res://assets/sprites/ui/frames/panel_recessed_well_gold.png"
		if ResourceLoader.exists(gold_tex):
			return UIDesignSystem.make_9slice_box(gold_tex, 12.0, 6, 6)
	var base_tex := "res://assets/sprites/ui/frames/panel_recessed_well_crimson.png" if rarity >= 4 else "res://assets/sprites/ui/frames/panel_recessed_well.png"
	if ResourceLoader.exists(base_tex):
		return UIDesignSystem.make_9slice_box(base_tex, 12.0, 6, 6)
	var box := StyleBoxFlat.new()
	var rar_col := UIDesignSystem.get_rarity_color(rarity)
	box.bg_color = Color("#241914") if highlighted else Color("#18131E")
	box.border_color = Color("#FFD859") if highlighted else rar_col.darkened(0.18)
	box.set_border_width_all(2)
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box


func _make_medallion_box(rarity: int, highlighted: bool) -> StyleBox:
	var sock_tex := "res://assets/sprites/ui/frames/socket_gold_active.png" if highlighted else "res://assets/sprites/ui/frames/socket_stone_empty.png"
	if ResourceLoader.exists(sock_tex):
		return UIDesignSystem.make_9slice_box(sock_tex, 8.0, 5, 5)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#191124") if not highlighted else Color("#342416")
	box.border_color = Color("#FFD859") if highlighted else UIDesignSystem.get_rarity_color(rarity)
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	box.content_margin_left = 5
	box.content_margin_right = 5
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	return box


func _set_reward_card_highlight(active_idx: int) -> void:
	_reward_highlighted_idx = active_idx
	for i in range(_reward_card_slots.size()):
		var slot: Dictionary = _reward_card_slots[i]
		var is_hi := (i == active_idx)
		var rar := int(slot["rarity"])
		(slot["card"] as PanelContainer).add_theme_stylebox_override("panel", _make_reward_card_box(rar, is_hi))
		(slot["medallion"] as PanelContainer).add_theme_stylebox_override("panel", _make_medallion_box(rar, is_hi))
		if i < choice_buttons.size():
			UIDesignSystem.style_button(choice_buttons[i], &"primary" if is_hi else &"stone")


func _present_reward_3card_draft(button_entries: Array) -> Button:
	_ensure_reward_cards_row()
	_reward_draft_active = true
	UIDesignSystem.style_cabinet_panel(outcome_card, 10, 10)
	if outcome_card != null:
		outcome_card.custom_minimum_size = Vector2(344, 0)
	if outcome_body_label != null:
		outcome_body_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	_reward_cards_row.visible = true
	choice_buttons_box.move_child(_reward_cards_row, 0)
	var first_focus_btn: Button = null

	for idx in range(3):
		var entry: Dictionary = button_entries[idx]
		var slot: Dictionary = _reward_card_slots[idx]
		var lbl_text := String(entry.get("label", "Option"))
		var card_title := String(entry.get("title", ""))
		if card_title.is_empty():
			card_title = lbl_text
		var pros := String(entry.get("pros", ""))
		var cons := String(entry.get("cons", ""))
		var rarity := clampi(int(entry.get("rarity", 0)), 0, 4)
		var icon_val = entry.get("icon", null)
		var icon_tex: Texture2D = null
		if icon_val is Texture2D:
			icon_tex = icon_val as Texture2D
		elif icon_val is String and not String(icon_val).is_empty() and ResourceLoader.exists(String(icon_val)):
			icon_tex = load(String(icon_val)) as Texture2D
		if icon_tex == null:
			icon_tex = _resolve_progression_choice_icon(lbl_text)

		slot["rarity"] = rarity
		var title_lbl := slot["title_lbl"] as Label
		title_lbl.text = card_title
		title_lbl.add_theme_color_override("font_color", Color("#FFF4D2") if rarity == 0 else UIDesignSystem.get_rarity_color(rarity))

		var icon_rect := slot["icon_rect"] as TextureRect
		icon_rect.texture = icon_tex
		UIDesignSystem.apply_legendary_shine(icon_rect, rarity >= 4)

		var pros_lbl := slot["pros_lbl"] as Label
		pros_lbl.text = pros
		pros_lbl.visible = not pros.is_empty()
		var is_gold_pro := pros.contains("G") or pros.contains("Gold") or rarity >= 4
		pros_lbl.add_theme_color_override("font_color", Color("#F5C76B") if is_gold_pro else Color("#7CE89B"))

		var cons_lbl := slot["cons_lbl"] as Label
		cons_lbl.text = cons
		cons_lbl.visible = not cons.is_empty()

		var btn := choice_buttons[idx]
		var btn_host := slot["btn_host"] as Control
		if btn.get_parent() != btn_host:
			_reparent_control(btn, btn_host)
		btn.visible = true
		btn.text = "CHOOSE"
		btn.tooltip_text = String(entry.get("label", ""))
		btn.icon = null
		btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.custom_minimum_size = Vector2(92, 44)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_ALL
		btn.clip_text = true
		btn.autowrap_mode = TextServer.AUTOWRAP_OFF
		btn.disabled = not bool(entry.get("enabled", true))
		UIDesignSystem.style_button(btn, &"stone")
		UIDesignSystem.attach_press_feedback(btn)
		if first_focus_btn == null and not btn.disabled:
			first_focus_btn = btn

	for idx in range(3, choice_buttons.size()):
		var extra_btn := choice_buttons[idx]
		if extra_btn.get_parent() != choice_buttons_box:
			_reparent_control(extra_btn, choice_buttons_box)
		if idx < button_entries.size():
			var e_extra: Dictionary = button_entries[idx]
			extra_btn.visible = true
			extra_btn.text = String(e_extra.get("label", "Option"))
			extra_btn.icon = load("res://assets/sprites/symbols/sym_wild.png") as Texture2D if extra_btn.text.contains("Gamble") else _resolve_progression_choice_icon(extra_btn.text)
			extra_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
			extra_btn.custom_minimum_size = Vector2(308, 44)
			extra_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			extra_btn.clip_text = false
			extra_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			extra_btn.disabled = not bool(e_extra.get("enabled", true))
			UIDesignSystem.style_button(extra_btn, &"danger" if extra_btn.text.contains("Gamble") else &"stone")
			UIDesignSystem.attach_press_feedback(extra_btn)
		else:
			extra_btn.visible = false

	# Wire left/right gamepad & keyboard focus across the 3 cards
	for idx in range(3):
		var b := choice_buttons[idx]
		b.focus_neighbor_left = b.get_path_to(choice_buttons[(idx + 2) % 3])
		b.focus_neighbor_right = b.get_path_to(choice_buttons[(idx + 1) % 3])

	_set_reward_card_highlight(0)
	return first_focus_btn


func _restore_vertical_choice_buttons() -> void:
	_reward_draft_active = false
	_reward_highlighted_idx = -1
	if _reward_cards_row != null:
		_reward_cards_row.visible = false
	for idx in range(choice_buttons.size()):
		var btn := choice_buttons[idx]
		if btn.get_parent() != choice_buttons_box:
			_reparent_control(btn, choice_buttons_box)
		choice_buttons_box.move_child(btn, idx)
		btn.custom_minimum_size = Vector2(308, 54)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_constant_override("h_separation", 10)
		UIDesignSystem.apply_number_font(btn, 11)
		btn.clip_text = false
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.focus_mode = Control.FOCUS_ALL
		btn.focus_neighbor_left = NodePath("")
		btn.focus_neighbor_right = NodePath("")
	if outcome_card != null:
		outcome_card.custom_minimum_size = Vector2(334, 0)


func _resolve_progression_choice_icon(label_text: String) -> Texture2D:
	var low := label_text.to_lower()
	if low.contains("blood altar"):
		return UIDesignSystem.get_ui_icon(&"blood_altar")
	if low.contains("[boss]") or low.contains("warden") or low.contains("automaton"):
		return UIDesignSystem.get_ui_icon(&"boss")
	if low.contains("[elite]"):
		return UIDesignSystem.get_ui_icon(&"elite")
	if low.contains("[treasure]") or low.contains("chest"):
		return UIDesignSystem.get_ui_icon(&"treasure")
	if low.contains("[merchant]") or low.contains("shop") or low.contains("gold"):
		return UIDesignSystem.get_ui_icon(&"merchant")
	if low.contains("[rest]") or low.contains("brazier") or low.contains("campfire"):
		return UIDesignSystem.get_ui_icon(&"rest")
	if low.contains("heal") or low.contains("mend") or low.contains("hp"):
		return UIDesignSystem.get_ui_icon(&"heal")
	if low.contains("purge") or low.contains("forge") or low.contains("gear") or low.contains("weapon") or low.contains("armor"):
		return UIDesignSystem.get_ui_icon(&"forge")
	if low.contains("prism") or low.contains("relic"):
		return UIDesignSystem.get_ui_icon(&"prism")
	if low.contains("[fight]") or low.contains("battle") or low.contains("attack"):
		return UIDesignSystem.get_ui_icon(&"normal")
	return UIDesignSystem.get_ui_icon(&"upgrade")


func _apply_reward_rarity_border(btn: Button, label_text: String) -> void:
	if btn == null:
		return
	if label_text.contains("[Uncommon]") or label_text.contains("Reel Upgrade") or label_text.contains("Study the Reels"):
		UIDesignSystem.style_button(btn, &"emerald")
		return
	var accent: Color = Color.TRANSPARENT
	if label_text.contains("[Legendary]"):
		accent = Color("#FFD86B")
	elif label_text.contains("[Epic]"):
		accent = Color("#D294FF")
	elif label_text.contains("[Rare]") or label_text.contains("Relic:"):
		accent = UIPalette.TEXT_MANA
	if accent == Color.TRANSPARENT:
		return
	btn.add_theme_color_override("font_color", accent)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)


func _sync_map_fog_state() -> void:
	if progression_controller == null:
		return
	var eff := progression_controller.get_effective_reveal_radius()
	if combat_controller != null and combat_controller.player_state != null and combat_controller.player_state.active_companion_id == "treasure_hound":
		eff += 1
	var all_rev := progression_controller.floor_map_revealed
	if dungeon_map_view != null:
		dungeon_map_view.set_hero_class(progression_controller.active_class_id)
		dungeon_map_view.run_seed = progression_controller.run_seed
		dungeon_map_view.reveal_radius = eff
		dungeon_map_view.set_fog_modifiers(0, all_rev)


func open_full_map(selectable: bool = false) -> void:
	if progression_controller == null or progression_controller.current_map == null:
		return
	slot_machine_panel.sfx_hooks.play_cue(&"parchment_rustle")
	_sync_map_fog_state()
	dungeon_map_view.open_map(progression_controller.current_map, selectable, not selectable)


func _on_progression_map_updated(map_data: DungeonMapData) -> void:
	_sync_map_fog_state()
	if compact_map_view != null:
		var rad := progression_controller.get_effective_reveal_radius() if progression_controller != null else 2
		var all_rev := progression_controller.floor_map_revealed if progression_controller != null else false
		var rseed := progression_controller.run_seed if progression_controller != null else 0
		compact_map_view.bind_map(map_data, rad, all_rev, rseed)
	if dungeon_map_view != null and dungeon_map_view.visible:
		dungeon_map_view.refresh_map(map_data, dungeon_map_view.allow_node_selection)


func _on_map_encounter_entered(map_node: DungeonMapNode) -> void:
	if map_node == null:
		return
	outcome_overlay.visible = false
	dungeon_map_view.visible = false
	progression_controller.select_map_node(map_node.node_id, combat_controller.player_state)


func _on_high_low_minigame_requested() -> void:
	if casino_modal == null or combat_controller.player_state == null:
		return
	outcome_overlay.visible = false
	var s := progression_controller.run_seed + progression_controller.encounters_cleared * 31 if progression_controller.run_seed != 0 else 0
	if not casino_modal.try_enter_with_stake(combat_controller.player_state, s):
		progression_controller.finish_high_low_minigame("Not enough Gold for High-Low ante.", combat_controller.player_state)
	_sync_hud_only()


func _on_high_low_minigame_finished(_gold_won: int, summary_text: String) -> void:
	_sync_hud_only()
	progression_controller.finish_high_low_minigame(summary_text, combat_controller.player_state)


func _on_progression_choice_pressed(option_index: int) -> void:
	dungeon_map_view.visible = false
	slot_machine_panel.sfx_hooks.play_cue(&"win_pair")
	progression_controller.choose_modal_option(
		option_index,
		combat_controller.player_state,
		slot_machine_panel.probability_config
	)
	_sync_hud_only()
	if not outcome_overlay.visible and not slot_machine_panel.spin_button.disabled:
		slot_machine_panel.spin_button.grab_focus()


func _ensure_copy_seed_button() -> void:
	if copy_seed_button != null or restart_battle_button == null or restart_battle_button.get_parent() == null:
		return
	copy_seed_button = Button.new()
	copy_seed_button.name = "CopySeedButton"
	copy_seed_button.custom_minimum_size = Vector2(0, 44)
	copy_seed_button.add_theme_font_size_override("font_size", 11)
	copy_seed_button.visible = false
	UIDesignSystem.style_button(copy_seed_button, &"stone")
	UIDesignSystem.attach_press_feedback(copy_seed_button)
	copy_seed_button.pressed.connect(func() -> void:
		if not _last_run_seed_code.is_empty():
			if DisplayServer.get_name() != "headless":
				DisplayServer.clipboard_set(_last_run_seed_code)
			copy_seed_button.text = "Seed Copied! (%s)" % _last_run_seed_code
	)
	restart_battle_button.get_parent().add_child(copy_seed_button)


func replay_tutorial() -> void:
	if save_manager != null:
		save_manager.tutorial_completed = false
		save_manager.save_meta_profile()
	if _tutorial_ctrl != null:
		_tutorial_ctrl.start_tutorial()


func _ensure_run_summary_view() -> void:
	if _run_summary_box != null or outcome_body_label == null or outcome_body_label.get_parent() == null:
		return
	var host := outcome_body_label.get_parent() as VBoxContainer
	if host == null:
		return
	_run_summary_box = VBoxContainer.new()
	_run_summary_box.name = "RunSummaryBox"
	_run_summary_box.visible = false
	_run_summary_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_run_summary_box.add_theme_constant_override("separation", 8)

	# 1. Hero vs Killer / Trophy Visual Banner
	var stage_box := PanelContainer.new()
	stage_box.name = "RunSummaryStage"
	UIDesignSystem.style_recessed_box(stage_box, UIPalette.BORDER_IRON_DARK, 8, 6)
	var shbox := HBoxContainer.new()
	shbox.add_theme_constant_override("separation", 8)
	shbox.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_box.add_child(shbox)

	_rs_hero_tex = TextureRect.new()
	_rs_hero_tex.custom_minimum_size = Vector2(44, 44)
	_rs_hero_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rs_hero_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rs_hero_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shbox.add_child(_rs_hero_tex)

	var mid_v := VBoxContainer.new()
	mid_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_v.add_theme_constant_override("separation", 3)
	_rs_headline_lbl = Label.new()
	_rs_headline_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rs_headline_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rs_headline_lbl.add_theme_font_size_override("font_size", 11)
	mid_v.add_child(_rs_headline_lbl)

	_rs_subline_lbl = Label.new()
	_rs_subline_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rs_subline_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rs_subline_lbl.add_theme_font_size_override("font_size", 10)
	_rs_subline_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	mid_v.add_child(_rs_subline_lbl)

	_rs_seed_lbl = Label.new()
	_rs_seed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rs_seed_lbl.add_theme_font_size_override("font_size", 10)
	_rs_seed_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	mid_v.add_child(_rs_seed_lbl)
	shbox.add_child(mid_v)

	_rs_foe_tex = TextureRect.new()
	_rs_foe_tex.custom_minimum_size = Vector2(44, 44)
	_rs_foe_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rs_foe_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rs_foe_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shbox.add_child(_rs_foe_tex)

	_run_summary_box.add_child(stage_box)

	# 2. 2x2 Visual Stat Tiles
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_rs_tile_labels.clear()
	var tile_specs := [
		{"icon": &"normal", "col": UIPalette.TEXT_PRIMARY},
		{"icon": &"elite", "col": UIPalette.TEXT_HP},
		{"icon": &"treasure", "col": UIPalette.TEXT_GOLD},
		{"icon": &"prism", "col": UIPalette.TEXT_MANA},
	]
	for spec in tile_specs:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIDesignSystem.style_recessed_box(tile, UIPalette.BORDER_IRON_DARK, 6, 5)
		var th := HBoxContainer.new()
		th.add_theme_constant_override("separation", 5)
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(18, 18)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = UIDesignSystem.get_ui_icon(spec["icon"])
		th.add_child(ic)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", spec["col"])
		th.add_child(lbl)
		tile.add_child(th)
		grid.add_child(tile)
		_rs_tile_labels.append(lbl)
	_run_summary_box.add_child(grid)

	# 3. Secondary Quick Actions: Sanctuary + Menu
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	_rs_sanctuary_btn = Button.new()
	_rs_sanctuary_btn.name = "RunSummarySanctuaryBtn"
	_rs_sanctuary_btn.custom_minimum_size = Vector2(0, 44)
	_rs_sanctuary_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rs_sanctuary_btn.text = "Sanctuary"
	_rs_sanctuary_btn.icon = UIDesignSystem.get_ui_icon(&"upgrade")
	UIDesignSystem.style_button(_rs_sanctuary_btn, &"stone")
	UIDesignSystem.attach_press_feedback(_rs_sanctuary_btn)
	_rs_sanctuary_btn.pressed.connect(func() -> void:
		_reopen_outcome_after_hub = true
		outcome_overlay.visible = false
		open_hub()
	)
	act_row.add_child(_rs_sanctuary_btn)

	_rs_menu_btn = Button.new()
	_rs_menu_btn.name = "RunSummaryMenuBtn"
	_rs_menu_btn.custom_minimum_size = Vector2(0, 44)
	_rs_menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rs_menu_btn.text = "Settings"
	UIDesignSystem.style_button(_rs_menu_btn, &"stone")
	UIDesignSystem.attach_press_feedback(_rs_menu_btn)
	_rs_menu_btn.pressed.connect(func() -> void:
		settings_menu_requested.emit()
	)
	act_row.add_child(_rs_menu_btn)
	_run_summary_box.add_child(act_row)

	host.add_child(_run_summary_box)
	host.move_child(_run_summary_box, outcome_body_label.get_index() + 1)


func _populate_run_summary_ui(is_victory: bool, summary: Dictionary, seed_display: String, relic_cnt: int) -> void:
	_ensure_run_summary_view()
	if _run_summary_box == null:
		return
	outcome_card.custom_minimum_size = Vector2(336, 348)
	outcome_body_label.visible = false
	_run_summary_box.visible = true

	var cid := progression_controller.active_class_id if progression_controller != null else "ironclad"
	var hero_tex: Texture2D = HeroClassData.get_portrait_texture(cid)
	if hero_tex == null and battle_arena != null and battle_arena.player_sprite != null:
		hero_tex = battle_arena.player_sprite.texture
	_rs_hero_tex.texture = hero_tex
	_rs_hero_tex.modulate = Color.WHITE if is_victory else Color(0.68, 0.56, 0.62, 0.90)

	if is_victory:
		_rs_foe_tex.texture = UIDesignSystem.get_ui_icon(&"treasure")
		_rs_foe_tex.modulate = Color.WHITE
		_rs_headline_lbl.text = "HOUSE BROKEN!"
		_rs_headline_lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
		_rs_subline_lbl.text = "Conquered Floor %d!" % int(summary.get("floor_number", 3))
	else:
		var killer_name := String(summary.get("enemy_name", combat_controller.enemy_state.display_name if (combat_controller != null and combat_controller.enemy_state != null) else "Dungeon Foe"))
		var foe_tex: Texture2D = battle_arena.enemy_sprite.texture if (battle_arena != null and battle_arena.enemy_sprite != null) else null
		_rs_foe_tex.texture = foe_tex if foe_tex != null else UIDesignSystem.get_ui_icon(&"boss")
		_rs_foe_tex.modulate = Color.WHITE
		_rs_headline_lbl.text = "FALLEN ON FLOOR %d" % int(summary.get("floor_number", 1))
		_rs_headline_lbl.add_theme_color_override("font_color", UIPalette.TEXT_HP)
		_rs_subline_lbl.text = "Slain by %s (T%d)" % [killer_name, int(summary.get("turns", 1))]

	_rs_seed_lbl.text = seed_display

	var gold_end := int(summary.get("gold", combat_controller.player_state.gold if combat_controller.player_state != null else 0))
	var shards_gained := int(summary.get("shards_earned", 0))
	_last_run_shards_gained = shards_gained
	var shards_total := save_manager.soul_shards if save_manager != null else shards_gained
	if _rs_tile_labels.size() >= 4:
		_rs_tile_labels[0].text = "Best Hit: %d\nCrits: %d | JPs: %d" % [int(summary.get("best_hit", 0)), int(summary.get("crits", 0)), int(summary.get("jackpots", 0))]
		_rs_tile_labels[1].text = "Rooms: %d\nSlain: %d" % [int(summary.get("encounters_cleared", 0)), int(summary.get("enemies_slain", 0))]
		_rs_tile_labels[2].text = "Gold: %dG\nRelics: %d" % [gold_end, relic_cnt]
		_rs_tile_labels[3].text = "+%d Shards\nTotal: %d" % [shards_gained, shards_total]

	UIDesignSystem.style_button(restart_battle_button, &"primary")


func _on_run_defeated(summary: Dictionary) -> void:
	slot_machine_panel.set_combat_locked(true)
	_sync_hud_and_arena()
	slot_machine_panel.sfx_hooks.play_cue(&"battle_defeat")

	UIDesignSystem.style_card(outcome_card, UIPalette.ACCENT_CRIMSON, UIPalette.BG_HUD, 10, 10)
	var is_daily := progression_controller != null and progression_controller.is_daily_run
	var seed_val := progression_controller.run_seed if progression_controller != null else 0
	_last_run_seed_code = "" if is_daily else (RunProgressionController.format_seed_code(seed_val) if seed_val != 0 else "")
	var seed_display := ("Daily %s" % progression_controller.daily_date_key) if (is_daily and not progression_controller.daily_date_key.is_empty()) else (_last_run_seed_code if not _last_run_seed_code.is_empty() else "Random")
	var relic_cnt := relic_manager.collected_relics.size() if relic_manager != null else 0
	outcome_title_label.text = "Defeat (Endless)" if bool(summary.get("endless_mode", false)) else "Defeat"
	outcome_title_label.add_theme_color_override("font_color", UIPalette.TEXT_HP)
	outcome_body_label.text = (
		"Fell on Floor %d, Stage %d/%d (Turn %d).\nEncounters: %d  |  Gold: %dG  |  Relics: %d\nSeed: %s\n%s\nEarned +%d Soul Shards (Total: %d)"
		% [
			int(summary.get("floor_number", 1)),
			int(summary.get("stage_index", 1)),
			int(summary.get("stages_per_floor", 8)),
			int(summary.get("turns", 1)),
			int(summary.get("encounters_cleared", 0)),
			combat_controller.player_state.gold if combat_controller.player_state != null else 0,
			relic_cnt,
			seed_display,
			RunStats.format_summary_lines(summary),
			int(summary.get("shards_earned", 0)),
			save_manager.soul_shards if save_manager != null else 0,
		]
	)
	_populate_run_summary_ui(false, summary, seed_display, relic_cnt)
	choice_buttons_box.visible = false
	restart_battle_button.visible = true
	restart_battle_button.text = "NEW RUN"
	_ensure_copy_seed_button()
	if copy_seed_button != null:
		copy_seed_button.text = "Copy Seed (%s)" % _last_run_seed_code
		copy_seed_button.visible = not _last_run_seed_code.is_empty()
	battle_arena.set_combat_banner("Run Ended on Floor %d" % int(summary.get("floor_number", 1)))
	outcome_overlay.visible = true
	UIMotion.pop_in(outcome_card)
	restart_battle_button.grab_focus()


func _on_run_victory(summary: Dictionary) -> void:
	slot_machine_panel.set_combat_locked(true)
	_sync_hud_and_arena()
	slot_machine_panel.sfx_hooks.play_cue(&"battle_victory")

	var is_daily := progression_controller != null and progression_controller.is_daily_run
	var seed_val := progression_controller.run_seed if progression_controller != null else 0
	_last_run_seed_code = "" if is_daily else (RunProgressionController.format_seed_code(seed_val) if seed_val != 0 else "")
	var seed_display := ("Daily %s" % progression_controller.daily_date_key) if (is_daily and not progression_controller.daily_date_key.is_empty()) else (_last_run_seed_code if not _last_run_seed_code.is_empty() else "Random")
	var relic_cnt := relic_manager.collected_relics.size() if relic_manager != null else 0
	UIDesignSystem.style_card(outcome_card, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 10, 10)
	outcome_title_label.text = "RUN VICTORY!"
	outcome_title_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	outcome_body_label.text = (
		"Conquered Floor %d and broke the House!\nEncounters: %d  |  Gold: %dG  |  Relics: %d\nSeed: %s\n%s\nEarned +%d Soul Shards (Total: %d)"
		% [
			int(summary.get("floor_number", 3)),
			int(summary.get("encounters_cleared", 0)),
			int(summary.get("gold", 0)),
			relic_cnt,
			seed_display,
			RunStats.format_summary_lines(summary),
			int(summary.get("shards_earned", 0)),
			save_manager.soul_shards if save_manager != null else 0,
		]
	)
	_populate_run_summary_ui(true, summary, seed_display, relic_cnt)
	choice_buttons_box.visible = false
	restart_battle_button.visible = true
	restart_battle_button.text = "NEW RUN"
	_ensure_copy_seed_button()
	if copy_seed_button != null:
		copy_seed_button.text = "Copy Seed (%s)" % _last_run_seed_code
		copy_seed_button.visible = not _last_run_seed_code.is_empty()
	battle_arena.set_combat_banner("Victory! The Croupier Lich defeated!")
	outcome_overlay.visible = true
	UIMotion.pop_in(outcome_card)
	restart_battle_button.grab_focus()


func _on_battle_started(player: CombatantState, enemy: CombatantState) -> void:
	combat_log.clear()
	outcome_overlay.visible = false
	slot_machine_panel.set_combat_locked(false)
	var cdef := HeroClassData.get_class_def(progression_controller.active_class_id)
	var cur_heat := progression_controller.heat_level if progression_controller != null else 0
	combat_controller.active_heat_level = cur_heat
	if save_manager != null and enemy != null and enemy.stats != null:
		combat_controller.hunter_damage_bonus = save_manager.get_bestiary_hunter_bonus(enemy.stats.unit_id)
	else:
		combat_controller.hunter_damage_bonus = 0.0
	if shop_manager != null:
		shop_manager.heat_price_multiplier = 1.15 if cur_heat >= 4 else 1.0
	var h3_hold_penalty := 1 if cur_heat >= 3 else 0
	slot_machine_panel.reset_battle_charges(
		maxi(1, relic_manager.get_max_holds_per_battle() + int(cdef.get("bonus_holds", 0)) - h3_hold_penalty),
		maxi(1, relic_manager.get_max_rerolls_per_battle() + int(cdef.get("bonus_rerolls", 0)))
	)
	var affix_id: StringName = (
		progression_controller.current_encounter.affix_id
		if (progression_controller != null and progression_controller.current_encounter != null)
		else &""
	)
	battle_arena.bind_combatants(player, enemy, affix_id)
	if player != null:
		player.win_streak = 0
		player.fever_turns = 0
	slot_machine_panel.free_wager_available = relic_manager != null and relic_manager.has_relic(&"double_down_token")
	if bgm_player != null:
		var is_boss_fight := enemy != null and enemy.stats != null and enemy.stats.is_boss
		bgm_player.set_intensity(&"boss" if is_boss_fight else &"normal")
	_sync_hud_and_arena()
	if not progression_enabled:
		battle_arena.set_combat_banner("Turn 1: Spin to engage")


func _on_turn_updated(turn_num: int, enemy_intent: Dictionary) -> void:
	var next_disp := String(combat_controller.next_intent_preview.get("display", ""))
	battle_arena.set_enemy_intent_text(String(enemy_intent.get("display", "Next: Strike")), next_disp)
	# Milestone 3 & 4: Boss Velvet Drum & Floor 2+ Elite Slot-Sabotage triggers!
	if slot_machine_panel != null:
		if combat_controller.boss_velvet_drum_active and turn_num % 2 == 0:
			slot_machine_panel.set_enemy_sabotage(&"velvet_blindfold")
		elif progression_controller != null and progression_controller.floor_number >= 2 and progression_controller.current_encounter != null and progression_controller.current_encounter.encounter_type == EncounterNodeData.EncounterType.ELITE and turn_num > 1 and turn_num % 3 == 0:
			var sab_kinds: Array[StringName] = [&"velvet_blindfold", &"mimic_coin", &"overheated_drum"]
			slot_machine_panel.set_enemy_sabotage(sab_kinds[turn_num % sab_kinds.size()])
	if turn_num == 1 and not progression_enabled:
		battle_arena.set_combat_banner("Turn 1: Spin to engage")
	_sync_hud_and_arena()


func _on_boss_rule_shift_activated(rule_id: StringName, banner_text: String) -> void:
	if battle_arena != null:
		battle_arena.show_relic_trigger_toast(banner_text, UIDesignSystem.get_ui_icon(&"boss"))
	if rule_id == &"velvet_drum" and slot_machine_panel != null:
		slot_machine_panel.set_enemy_sabotage(&"velvet_blindfold")
	_sync_hud_and_arena()


func _on_boss_phase_shifted(phase_info: Dictionary) -> void:
	slot_machine_panel.sfx_hooks.play_cue(&"skull_omen", 0.88)
	if bgm_player != null:
		bgm_player.set_intensity(&"overdrive")
	var next_disp := String(combat_controller.next_intent_preview.get("display", ""))
	battle_arena.set_enemy_intent_text(
		String(combat_controller.current_enemy_intent.get("display", "Next: Strike")),
		next_disp
	)
	_sync_hud_and_arena()
	battle_arena.play_boss_phase_transition(String(phase_info.get("title", "Boss Phase 2!")))
	battle_arena.play_impact_flash(Color(0.95, 0.22, 0.28, 0.30), 0.28)


func _on_round_resolved(
	spin: SlotSpinResult,
	player_report: CombatActionReport,
	enemy_report: CombatActionReport
) -> void:
	if player_report != null and (player_report.was_critical_hit or not player_report.jackpot_name.is_empty()):
		var flash_col := Color(1.0, 0.86, 0.35, 0.26) if not player_report.jackpot_name.is_empty() else Color(0.98, 0.72, 0.25, 0.18)
		battle_arena.play_impact_flash(flash_col, 0.22)
	if player_report != null and player_report.bonus_holds_restored > 0:
		slot_machine_panel.grant_bonus_holds(player_report.bonus_holds_restored)
	if enemy_report != null and enemy_report.bonus_holds_restored < 0:
		slot_machine_panel.drain_hold_charges(-enemy_report.bonus_holds_restored)
	if enemy_report != null and enemy_report.lock_reel_index >= 0 and enemy_report.lock_reel_spins > 0:
		slot_machine_panel.lock_reel_for_spins(enemy_report.lock_reel_index, enemy_report.lock_reel_spins)
	if enemy_report != null and not enemy_report.corrupt_cell_kind.is_empty() and enemy_report.corrupt_cell_turns > 0:
		slot_machine_panel.corrupt_random_cell(enemy_report.corrupt_cell_kind, enemy_report.corrupt_cell_turns)
	if (
		combat_controller != null
		and combat_controller.has_double_battle()
		and player_report != null
		and player_report.enemy_hp_lost > 0
		and (player_report.is_aoe_hit or player_report.overkill_splash_damage > 0 or combat_controller.targeted_enemy_idx == 1)
	):
		var partner_dmg := player_report.overkill_splash_damage if player_report.overkill_splash_damage > 0 else maxi(4, roundi(float(player_report.enemy_hp_lost) * (1.0 if combat_controller.targeted_enemy_idx == 1 else 0.55)))
		battle_arena.play_partner_hit_feedback(partner_dmg, player_report.was_critical_hit)
	_sync_hud_and_arena()
	slot_machine_panel.show_combat_outcome_cue(player_report)
	if (
		(player_report != null and not player_report.jackpot_name.is_empty())
		or (spin != null and spin.combo_type == SlotSpinResult.ComboType.JACKPOT_WILD)
	):
		slot_machine_panel.play_jackpot_glow()
	var enemy_defeated := combat_controller.are_all_enemies_defeated()
	if combat_controller.player_state != null and combat_controller.player_state.is_alive():
		combat_controller.player_state.add_ultimate_charge(1)
		# Floor Biome Modifiers (Category B #9) - use base biome rule_id so Endless Floor 6+ keeps biome bonuses
		if progression_enabled and progression_controller != null:
			var base_rule_id: StringName = BiomeCatalog.get_biome(progression_controller.floor_number).get("rule_id", &"")
			match base_rule_id:
				&"badlands_gold":
					if spin != null and spin.is_winning_spin:
						combat_controller.player_state.add_gold(2)
				&"crypt_bleed":
					if player_report != null and player_report.was_critical_hit and combat_controller.enemy_state != null and combat_controller.enemy_state.is_alive():
						combat_controller.enemy_state.add_status(&"bleed", 1)
				&"abyssal_charge":
					if spin != null:
						for sym in spin.payline:
							if sym != null and sym.is_wild:
								combat_controller.player_state.add_ultimate_charge(1)
								break
	if progression_controller != null and progression_controller.run_stats != null:
		progression_controller.run_stats.record_round(spin, player_report, enemy_report, enemy_defeated)
	battle_arena.play_exchange_feedback(player_report, enemy_report, enemy_defeated, spin)

	if spin != null and spin.matched_symbol != null and spin.matched_symbol.symbol_id == &"lightning" and player_report != null and player_report.damage_to_enemy > 0:
		slot_machine_panel.sfx_hooks.play_cue(&"lightning_strike", 1.05)
	elif player_report != null and player_report.damage_to_enemy > 0 and not player_report.was_critical_hit:
		var cid := combat_controller.player_state.hero_class_id if combat_controller.player_state != null else "ironclad"
		match cid:
			"gilded_rogue":
				slot_machine_panel.sfx_hooks.play_cue(&"sword_slash", 1.32)
			"stormcaller":
				slot_machine_panel.sfx_hooks.play_cue(&"lightning_strike", 1.15)
			"paladin":
				slot_machine_panel.sfx_hooks.play_cue(&"sword_slash", 1.18)
			"warlock":
				slot_machine_panel.sfx_hooks.play_cue(&"skull_omen", 0.92)
			_:
				slot_machine_panel.sfx_hooks.play_cue(&"sword_slash", 0.92)
	elif player_report != null and not player_report.sfx_cue.is_empty():
		slot_machine_panel.sfx_hooks.play_cue(player_report.sfx_cue)
	elif enemy_report != null and not enemy_report.sfx_cue.is_empty():
		slot_machine_panel.sfx_hooks.play_cue(enemy_report.sfx_cue)

	# Live Relic, Elemental Reaction, Companion & Sabotage Trigger Popups + Fever Ignite SFX
	if player_report != null and not player_report.reaction_callout.is_empty():
		battle_arena.show_relic_trigger_toast(player_report.reaction_callout, UIDesignSystem.get_ui_icon(&"prism"))
		if save_manager != null and (player_report.reaction_callout.contains("SHATTER") or player_report.reaction_callout.contains("RIPOSTE")):
			save_manager.complete_daily_bounty(&"daily_reaction")
	if player_report != null and not player_report.companion_callout.is_empty():
		battle_arena.show_relic_trigger_toast(player_report.companion_callout, UIDesignSystem.get_ui_icon(&"forge"))
	if slot_machine_panel != null and not slot_machine_panel.active_sabotage.is_empty():
		if slot_machine_panel.active_sabotage == &"mimic_coin" and spin != null and combat_controller.player_state != null:
			for sym in spin.payline:
				if sym != null and sym.symbol_id == &"gold":
					combat_controller.player_state.apply_damage(3, false, true)
					battle_arena.show_relic_trigger_toast("Mimic Coin Trap! -3 HP", UIDesignSystem.get_ui_icon(&"blood_altar"))
					_sync_hud_only()
					break
		slot_machine_panel.clear_enemy_sabotage()
	if player_report != null and not player_report.combat_log_line.is_empty():
		var clog := player_report.combat_log_line
		if clog.contains("FEVER MODE!"):
			slot_machine_panel.sfx_hooks.play_cue(&"fever_ignite")
		if clog.contains("Fang +"):
			_emit_relic_trigger_callout(&"vampire_fang", "Vampire Fang! +2 HP")
		elif clog.contains("Drain +"):
			_emit_relic_trigger_callout(&"storm_capacitor", "Crit Drain!")
		elif clog.contains("Prismatic "):
			_emit_relic_trigger_callout(&"prismatic_crown", "Prismatic Jackpot!")
	if enemy_report != null and enemy_report.thorns_damage_to_enemy > 0:
		_emit_relic_trigger_callout(&"iron_bastion", "Iron Bastion Thorns %d!" % enemy_report.thorns_damage_to_enemy)

	# Adaptive BGM on Fever Mode + Low-HP heartbeat + Milestone unlocks
	if combat_controller.player_state != null and combat_controller.player_state.is_in_fever():
		if bgm_player != null:
			bgm_player.set_intensity(&"overdrive")
		_try_award_milestone("fever_master")
	elif combat_controller.player_state != null and combat_controller.player_state.is_alive():
		var hp_ratio := float(combat_controller.player_state.current_hp) / float(maxi(1, combat_controller.player_state.max_hp))
		if hp_ratio <= 0.30:
			slot_machine_panel.sfx_hooks.play_cue(&"low_hp_heartbeat")
			if bgm_player != null:
				bgm_player.set_intensity(&"low_hp")
	if save_manager != null and player_report != null:
		_check_combat_milestones(player_report, spin, enemy_defeated)
		if progression_controller != null and progression_controller.run_stats != null:
			var live_summary := progression_controller.run_stats.to_dict()
			live_summary["floor_number"] = progression_controller.floor_number
			var b_shards := save_manager.evaluate_bounties_for_run(live_summary)
			if b_shards > 0:
				battle_arena.show_relic_trigger_toast("Bounty Complete! +%d Shards" % b_shards, UIDesignSystem.get_ui_icon(&"treasure"))
				if save_manager.auto_save_enabled:
					save_manager.save_meta_profile()

	if player_report != null and player_report.player_gold_gained > 0:
		slot_machine_panel.sfx_hooks.play_cue(&"coin_burst")
		play_flying_coins_to_hud(player_report.player_gold_gained)

	var banner_parts: PackedStringArray = []
	if player_report != null and not player_report.combat_log_line.is_empty():
		var bd_suffix := (" [%s]" % " | ".join(player_report.breakdown)) if not player_report.breakdown.is_empty() else ""
		var p_line := "T%d You: %s%s" % [combat_controller.turn_number, player_report.combat_log_line, bd_suffix]
		combat_log.add_line(p_line)
		banner_parts.append("You: " + player_report.combat_log_line)
	if enemy_report != null and not enemy_report.combat_log_line.is_empty():
		var e_line := "T%d %s" % [combat_controller.turn_number, enemy_report.combat_log_line]
		combat_log.add_line(e_line)
		banner_parts.append(enemy_report.combat_log_line)
	if not banner_parts.is_empty():
		battle_arena.set_combat_banner("  ||  ".join(banner_parts))


func _check_combat_milestones(
	player_report: CombatActionReport,
	spin: SlotSpinResult,
	enemy_defeated: bool
) -> void:
	if save_manager == null or player_report == null:
		return
	if player_report.damage_to_enemy >= 45:
		_try_award_milestone("high_roller_100")
	if spin != null and spin.combo_type == SlotSpinResult.ComboType.JACKPOT_WILD:
		_try_award_milestone("wild_jackpot")
	var primary_e: CombatantState = combat_controller.enemies[0] if (combat_controller != null and not combat_controller.enemies.is_empty()) else (combat_controller.enemy_state if combat_controller != null else null)
	if enemy_defeated and primary_e != null and primary_e.stats != null and primary_e.stats.is_boss:
		_try_award_milestone("first_boss")
		if primary_e.stats.unit_id == &"croupier_lich":
			_try_award_milestone("floor3_victor")
		if progression_controller != null and progression_controller.heat_level >= 3:
			_try_award_milestone("heat3_clear")


func _try_award_milestone(ach_id: String) -> void:
	if save_manager == null:
		return
	var bonus := save_manager.unlock_achievement(ach_id)
	if bonus <= 0:
		return
	var title := "Milestone Unlocked"
	for def in SaveManager.ACHIEVEMENT_DEFS:
		if String(def["id"]) == ach_id:
			title = String(def["title"])
			break
	show_milestone_toast(title, bonus)


func show_milestone_toast(title: String, shards: int) -> void:
	if not is_inside_tree():
		return
	var toast := PanelContainer.new()
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIDesignSystem.style_card(toast, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 10, 6)
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	lbl.text = "MILESTONE: %s (+%d Shards!)" % [title, shards]
	toast.add_child(lbl)
	add_child(toast)
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.position = Vector2((size.x - 240.0) * 0.5, -40.0)
	toast.custom_minimum_size = Vector2(240.0, 32.0)
	var tw := toast.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(toast, "position:y", 10.0, 0.16)
	tw.tween_interval(1.9)
	tw.tween_property(toast, "modulate:a", 0.0, 0.20)
	tw.tween_callback(toast.queue_free)


func _on_fever_triggered(turns_left: int) -> void:
	if battle_arena != null:
		battle_arena.show_relic_trigger_toast("FEVER OVERDRIVE! (%dt)" % turns_left, UIDesignSystem.get_ui_icon(&"prism"))
	if bgm_player != null:
		bgm_player.set_intensity(&"fever")
	if slot_machine_panel != null:
		slot_machine_panel.play_jackpot_glow()


func _on_battle_ended(is_victory: bool, summary: Dictionary) -> void:
	slot_machine_panel.set_combat_locked(true)
	if is_victory and combat_controller != null and save_manager != null:
		var defeated_list: Array[CombatantState] = combat_controller.enemies if not combat_controller.enemies.is_empty() else ([combat_controller.enemy_state] if combat_controller.enemy_state != null else [])
		if defeated_list.size() >= 2:
			save_manager.complete_daily_bounty(&"daily_duo_win")
		var primary_e: CombatantState = defeated_list[0] if not defeated_list.is_empty() else null
		for foe in defeated_list:
			if foe != null and foe.stats != null:
				var is_el := (not foe.stats.is_boss) and foe.stats.relic_drop_chance >= 0.99
				var bounty := save_manager.record_enemy_kill_with_bounty(String(foe.stats.unit_id), foe.stats.is_boss, is_el)
				if is_el:
					save_manager.complete_daily_bounty(&"daily_elite")
				if bounty > 0 and battle_arena != null:
					battle_arena.show_relic_trigger_toast("Bestiary New! +%d Shards" % bounty, UIDesignSystem.get_ui_icon(&"treasure"))
		if primary_e != null and primary_e.stats != null and primary_e.stats.is_boss and combat_controller.player_state != null and combat_controller.player_state.battle_damage_taken == 0:
			var flaw := save_manager.award_flawless_boss_bounty()
			if flaw > 0 and battle_arena != null:
				battle_arena.show_relic_trigger_toast("Flawless Boss! +%d Shards" % flaw, UIDesignSystem.get_ui_icon(&"prism"))
	_sync_hud_and_arena()

	if progression_enabled:
		progression_controller.on_combat_finished(
			is_victory,
			summary,
			combat_controller.player_state
		)
		return

	if is_victory:
		UIDesignSystem.style_card(outcome_card, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 10, 10)
	else:
		outcome_card.add_theme_stylebox_override(
			"panel",
			UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.ACCENT_CRIMSON, 2, 0, 10, 10)
		)
	choice_buttons_box.visible = false
	restart_battle_button.visible = true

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
	UIMotion.pop_in(outcome_card)
	restart_battle_button.grab_focus()


func _on_restart_battle_pressed() -> void:
	outcome_overlay.visible = false
	if progression_enabled:
		progression_controller.is_daily_run = false
		progression_controller.daily_date_key = ""
		progression_controller.daily_streak_credited = false
		progression_controller.run_seed = 0
		progression_controller.start_new_run(
			combat_controller.player_state,
			slot_machine_panel.probability_config,
			false
		)
	else:
		var keep_gold := combat_controller.phase == BattleCombatController.BattlePhase.VICTORY
		combat_controller.start_new_battle(keep_gold)
	slot_machine_panel.spin_button.grab_focus()


func _on_blood_reroll_requested(hp_cost: int) -> void:
	if combat_controller == null or combat_controller.player_state == null:
		return
	var ps := combat_controller.player_state
	if ps.current_hp > hp_cost:
		ps.apply_damage(hp_cost, false, true)
		HapticsHelper.heavy()
		if battle_arena != null:
			battle_arena.play_impact_flash(Color(0.85, 0.14, 0.22, 0.28), 0.20)
			battle_arena.show_inspect_banner("BLOOD REROLL! Sacrificed -%d HP for an emergency spin." % hp_cost)
		if combat_log != null:
			combat_log.add_line("T%d Blood Reroll (-%d HP)" % [combat_controller.turn_number, hp_cost], &"player")
		_sync_hud_only()


var _event_portrait_holder: CenterContainer = null
var _event_portrait_rect: TextureRect = null


func _sync_event_portrait_medallion(step: int, use_3card_draft: bool) -> void:
	var enc := progression_controller.current_encounter if progression_controller != null else null
	var show_portrait: bool = (
		not use_3card_draft
		and step == RunProgressionController.RunStep.EVENT_CHOICE
		and enc != null
		and enc.event_sprite != null
	)
	if _event_portrait_holder == null and show_portrait and outcome_body_label != null and outcome_body_label.get_parent() != null:
		_event_portrait_holder = CenterContainer.new()
		_event_portrait_holder.name = "EventPortraitMedallion"
		var frame := PanelContainer.new()
		frame.custom_minimum_size = Vector2(64, 64)
		UIDesignSystem.style_recessed_box(frame, UIPalette.FOCUS_GOLD, 6, 6)
		_event_portrait_rect = TextureRect.new()
		_event_portrait_rect.custom_minimum_size = Vector2(48, 48)
		_event_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_event_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_event_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		frame.add_child(_event_portrait_rect)
		_event_portrait_holder.add_child(frame)
		var parent_box := outcome_body_label.get_parent()
		parent_box.add_child(_event_portrait_holder)
		parent_box.move_child(_event_portrait_holder, outcome_body_label.get_index())
	if _event_portrait_holder != null:
		_event_portrait_holder.visible = show_portrait
		if show_portrait and _event_portrait_rect != null:
			_event_portrait_rect.texture = enc.event_sprite


func _sync_hud_only() -> void:
	if combat_controller != null and combat_controller.player_state != null and slot_machine_panel != null:
		slot_machine_panel.set_player_hp_cache(combat_controller.player_state.current_hp)
	var p := combat_controller.player_state
	if p != null:
		top_hud.update_combat_stats(p.gold, p.current_hp, p.max_hp, p.block, p.luck)
		top_hud.update_player_statuses(p)
		slot_machine_panel.update_player_gold_for_wager(p.gold)
		var fever_req := 2 if (relic_manager != null and relic_manager.has_relic(&"fever_chalice")) else 3
		slot_machine_panel.update_fever_indicator(p.fever_turns, p.win_streak, fever_req)
		top_hud.set_hero_portrait(p.hero_class_id)
		slot_machine_panel.update_ultimate_button(p.ultimate_charge, CombatantState.ULTIMATE_MAX_CHARGE, p.hero_class_id)
		var is_low_hp := p.is_alive() and (float(p.current_hp) / float(maxi(1, p.max_hp)) <= 0.30)
		var e_st := combat_controller.enemy_state.statuses if (combat_controller != null and combat_controller.enemy_state != null) else {}
		battle_arena.set_arena_mood(p.is_in_fever(), is_low_hp, p.statuses, e_st)
	if save_manager != null:
		slot_machine_panel.apply_cabinet_skin(save_manager.selected_skin_id)
	slot_machine_panel.multi_line_enabled = shop_manager != null and shop_manager.tri_line_unlocked


func _on_ultimate_requested() -> void:
	var p := combat_controller.player_state
	var e := combat_controller.enemy_state
	if p == null or not p.is_alive() or not p.is_ultimate_ready() or slot_machine_panel.is_spinning:
		return
	p.consume_ultimate()
	var res := SlotCombatResolver.resolve_class_ultimate(p, e)
	var rep := res["report"] as CombatActionReport
	var msg := String(res["msg"])
	if int(res["bonus_holds"]) > 0:
		slot_machine_panel.grant_bonus_holds(int(res["bonus_holds"]))
	if int(res["bonus_rerolls"]) > 0:
		slot_machine_panel.grant_bonus_rerolls(int(res["bonus_rerolls"]))
	if int(res["coins_vfx"]) > 0:
		play_flying_coins_to_hud(int(res["coins_vfx"]))
	slot_machine_panel.sfx_hooks.play_cue(res["sfx"], float(res["sfx_pitch"]))
	battle_arena.show_relic_trigger_toast(msg.left(28), UIDesignSystem.get_ui_icon(&"prism"))
	battle_arena.set_combat_banner(msg)
	combat_log.add_line("T%d %s" % [combat_controller.turn_number, msg])
	var had_duo := combat_controller.has_double_battle()
	var killed := combat_controller.apply_ultimate(rep)
	if progression_controller != null and progression_controller.run_stats != null:
		progression_controller.run_stats.record_round(null, rep, null, killed)
	_check_combat_milestones(rep, null, killed)
	battle_arena.play_class_ultimate_vfx(p.hero_class_id)
	battle_arena.play_exchange_feedback(rep, null, killed, null)
	if had_duo and rep.damage_to_enemy > 0:
		battle_arena.play_partner_hit_feedback(maxi(4, roundi(float(rep.damage_to_enemy) * 0.65)), false)
	_sync_hud_and_arena()


func sync_hud_and_arena() -> void:
	_sync_hud_and_arena()


func toggle_music() -> void:
	_on_toggle_music()


func cycle_anim_speed() -> void:
	_on_cycle_anim_speed()


func toggle_screen_shake() -> void:
	_on_toggle_screen_shake()


func _sync_hud_and_arena() -> void:
	_sync_hud_only()
	slot_machine_panel.refresh_symbol_boost_indicators()
	if not progression_enabled or progression_controller.step == RunProgressionController.RunStep.IN_COMBAT:
		var primary_enemy: CombatantState = combat_controller.enemies[0] if not combat_controller.enemies.is_empty() else combat_controller.enemy_state
		battle_arena.refresh_vitals(combat_controller.player_state, primary_enemy)
		battle_arena.bind_partner_enemy(
			combat_controller.get_partner_state(),
			String(combat_controller.partner_intent.get("display", "")),
			combat_controller.targeted_enemy_idx
		)
		# Pack A: Keep enemy HP bar clean crimson (no passive yellow bar overwrite) & show Lethal Incoming Warning
		var ps := combat_controller.player_state
		battle_arena.set_enemy_damage_preview(0, 1, 1)
		if ps != null and ps.is_alive():
			var total_in := 0
			if primary_enemy != null and primary_enemy.is_alive():
				var e1_dmg := int(combat_controller.current_enemy_intent.get("damage", 0))
				var e1_hits := maxi(1, int(combat_controller.current_enemy_intent.get("hits", 1)))
				total_in += e1_dmg * e1_hits
			var partner_st := combat_controller.get_partner_state()
			if partner_st != null and partner_st.is_alive():
				var e2_dmg := int(combat_controller.partner_intent.get("damage", 0))
				var e2_hits := maxi(1, int(combat_controller.partner_intent.get("hits", 1)))
				total_in += e2_dmg * e2_hits
			var is_lethal := total_in > 0 and total_in >= (ps.current_hp + ps.block)
			battle_arena.set_lethal_incoming_warning(is_lethal, total_in)
	else:
		battle_arena.refresh_vitals(combat_controller.player_state, null)
		battle_arena.bind_partner_enemy(null)
		battle_arena.set_lethal_incoming_warning(false, 0)
	if combat_controller != null and combat_controller.player_state != null:
		battle_arena.bind_companion(combat_controller.player_state.active_companion_id)


func _setup_codex_tabs() -> void:
	if codex_tabs_row == null:
		return
	for c in codex_tabs_row.get_children():
		c.queue_free()
	_codex_tab_buttons.clear()
	for idx in range(CODEX_DATA.CHAPTER_TITLES.size()):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(44, 44)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size", 10)
		btn.text = CODEX_DATA.CHAPTER_TITLES[idx]
		btn.pressed.connect(func() -> void: show_codex_chapter(idx))
		UIDesignSystem.attach_press_feedback(btn)
		codex_tabs_row.add_child(btn)
		_codex_tab_buttons.append(btn)


func show_codex_chapter(chapter_idx: int) -> void:
	_active_codex_chapter = clampi(chapter_idx, 0, CODEX_DATA.CHAPTER_TITLES.size() - 1)
	for i in range(_codex_tab_buttons.size()):
		UIDesignSystem.style_button(_codex_tab_buttons[i], &"selected" if i == _active_codex_chapter else &"stone")
	var is_bestiary := _active_codex_chapter == 4
	var is_odds := _active_codex_chapter == 0
	var is_cards := _active_codex_chapter in [1, 2, 3]
	var odds_scroll := guide_card.find_child("OddsScroll", true, false) as ScrollContainer if guide_card != null else null
	var cards_scroll := guide_card.find_child("CodexCardsScroll", true, false) as ScrollContainer if guide_card != null else null
	var cards_vbox := guide_card.find_child("CodexCardsVBox", true, false) as VBoxContainer if guide_card != null else null
	if bestiary_scroll != null:
		bestiary_scroll.visible = is_bestiary
	if odds_scroll != null:
		odds_scroll.visible = is_odds
	if cards_scroll != null:
		cards_scroll.visible = is_cards
	if guide_body_label != null:
		guide_body_label.visible = (not is_bestiary) and (not is_odds) and (not is_cards)
	if is_bestiary:
		_rebuild_bestiary_list()
	elif is_odds:
		_refresh_guide_odds_text()
	else:
		# Keep guide_body_label.text synced for headless Codex text assertions.
		if guide_body_label != null:
			guide_body_label.text = CODEX_DATA.get_chapter_text(_active_codex_chapter)
		if cards_vbox != null:
			if _active_codex_chapter == 1:
				var cfg := slot_machine_panel.probability_config if slot_machine_panel != null else null
				CodexViewHelper.rebuild_symbols_view(cards_vbox, cfg)
			elif _active_codex_chapter == 2:
				CodexViewHelper.rebuild_classes_view(cards_vbox, save_manager)
			elif _active_codex_chapter == 3:
				CodexViewHelper.rebuild_bosses_view(cards_vbox, save_manager)
	if guide_card != null:
		var gp := guide_card.find_child("GrimoirePagePanel", true, false)
		if gp != null:
			UIDesignSystem.make_scroll_children_pass(gp)


func _setup_bestiary_container() -> void:
	if guide_body_label == null or guide_body_label.get_parent() == null:
		return
	var parent_vbox := guide_body_label.get_parent()
	# Hide duplicate Speed/Shake/Music row inside Codex (lives in Settings now).
	var dup_row := parent_vbox.get_node_or_null("SettingsRow") as Control
	if dup_row != null:
		dup_row.visible = false
	# Unify Close Codex button onto Rounded Beveled Stone Tablet (fixes flat grey bar!)
	if close_guide_button != null:
		close_guide_button.custom_minimum_size = Vector2(0, 44)
		close_guide_button.text = "Close Codex (Esc)"
		UIDesignSystem.style_button(close_guide_button, &"stone")
		UIDesignSystem.attach_press_feedback(close_guide_button)

	# Recessed dark-vellum Grimoire Page wrapping all Codex content (zero noisy bricks behind bars/text)
	var page_panel := PanelContainer.new()
	page_panel.name = "GrimoirePagePanel"
	page_panel.custom_minimum_size = Vector2(288, 260)
	page_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UIDesignSystem.style_grimoire_page(page_panel, 10, 8)

	var insert_idx := guide_body_label.get_index()
	parent_vbox.remove_child(guide_body_label)
	parent_vbox.add_child(page_panel)
	parent_vbox.move_child(page_panel, insert_idx)

	var page_vb := VBoxContainer.new()
	page_vb.name = "GrimoirePageVBox"
	page_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_panel.add_child(page_vb)

	guide_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	guide_body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIDesignSystem.apply_number_font(guide_body_label, 10)
	page_vb.add_child(guide_body_label)

	var odds_scroll := ScrollContainer.new()
	odds_scroll.name = "OddsScroll"
	odds_scroll.custom_minimum_size = Vector2(268, 220)
	odds_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	odds_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	odds_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	odds_scroll.visible = false
	UIDesignSystem.configure_touch_scroll(odds_scroll)
	var odds_pad := MarginContainer.new()
	odds_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	odds_pad.add_theme_constant_override("margin_right", 10)
	var odds_vbox := VBoxContainer.new()
	odds_vbox.name = "OddsVBox"
	odds_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	odds_vbox.add_theme_constant_override("separation", 5)
	odds_pad.add_child(odds_vbox)
	odds_scroll.add_child(odds_pad)
	page_vb.add_child(odds_scroll)

	var cards_scroll := ScrollContainer.new()
	cards_scroll.name = "CodexCardsScroll"
	cards_scroll.custom_minimum_size = Vector2(268, 220)
	cards_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cards_scroll.visible = false
	UIDesignSystem.configure_touch_scroll(cards_scroll)
	var cards_pad := MarginContainer.new()
	cards_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_pad.add_theme_constant_override("margin_right", 10)
	var cards_vbox := VBoxContainer.new()
	cards_vbox.name = "CodexCardsVBox"
	cards_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_vbox.add_theme_constant_override("separation", 6)
	cards_pad.add_child(cards_vbox)
	cards_scroll.add_child(cards_pad)
	page_vb.add_child(cards_scroll)

	bestiary_scroll = ScrollContainer.new()
	bestiary_scroll.name = "BestiaryScroll"
	bestiary_scroll.custom_minimum_size = Vector2(268, 220)
	bestiary_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bestiary_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bestiary_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bestiary_scroll.visible = false
	UIDesignSystem.configure_touch_scroll(bestiary_scroll)
	var bestiary_pad := MarginContainer.new()
	bestiary_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bestiary_pad.add_theme_constant_override("margin_right", 10)
	bestiary_vbox = VBoxContainer.new()
	bestiary_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bestiary_vbox.add_theme_constant_override("separation", 6)
	bestiary_pad.add_child(bestiary_vbox)
	bestiary_scroll.add_child(bestiary_pad)
	page_vb.add_child(bestiary_scroll)


func _rebuild_bestiary_list() -> void:
	CodexViewHelper.rebuild_bestiary_list(bestiary_vbox, save_manager)


func _emit_relic_trigger_callout(relic_or_syn_id: StringName, text: String) -> void:
	var tex: Texture2D = null
	if relic_manager != null and relic_manager.catalog != null:
		var rel := relic_manager.catalog.get_relic(relic_or_syn_id)
		if rel != null:
			tex = rel.icon
	if tex == null:
		tex = UIDesignSystem.get_ui_icon(&"prism")
	slot_machine_panel.sfx_hooks.play_cue(&"relic_chime")
	battle_arena.show_relic_trigger_toast(text, tex)


func _build_combat_log_modal() -> void:
	combat_log_overlay = ColorRect.new()
	combat_log_overlay.name = "CombatLogOverlay"
	combat_log_overlay.visible = false
	combat_log_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	combat_log_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	combat_log_overlay.color = Color(0.05, 0.04, 0.09, 0.78)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	combat_log_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(328, 390)
	UIDesignSystem.style_cabinet_panel(card, 12, 10)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var title := Label.new()
	title.text = "COMBAT LOG (LAST 30)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", UIDesignSystem.FONT_BODY)
	title.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	vbox.add_child(title)

	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 4)
	vbox.add_child(filter_row)
	var filter_defs := [
		{"id": &"all", "label": "All"},
		{"id": &"player", "label": "You"},
		{"id": &"enemy", "label": "Foes"},
		{"id": &"relic", "label": "Relics"},
	]
	_combat_log_filter_btns.clear()
	for fdef in filter_defs:
		var fid: StringName = fdef["id"]
		var fbtn := Button.new()
		fbtn.custom_minimum_size = Vector2(44, 44)
		fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fbtn.text = String(fdef["label"])
		fbtn.add_theme_font_size_override("font_size", 10)
		UIDesignSystem.style_button(fbtn, &"selected" if fid == &"all" else &"stone")
		UIDesignSystem.attach_press_feedback(fbtn)
		fbtn.pressed.connect(func() -> void: _set_combat_log_filter(fid))
		filter_row.add_child(fbtn)
		_combat_log_filter_btns[fid] = fbtn

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_combat_log_label = Label.new()
	_combat_log_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_combat_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_combat_log_label.add_theme_font_size_override("font_size", UIDesignSystem.FONT_CAPTION)
	_combat_log_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	scroll.add_child(_combat_log_label)
	UIDesignSystem.configure_touch_scroll(scroll)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0, 44)
	close_btn.text = "Close Log"
	UIDesignSystem.style_button(close_btn, &"primary")
	close_btn.pressed.connect(close_combat_log)
	vbox.add_child(close_btn)

	add_child(combat_log_overlay)


var _combat_log_filter: StringName = &"all"
var _combat_log_filter_btns: Dictionary = {}


func _set_combat_log_filter(filter_id: StringName) -> void:
	_combat_log_filter = filter_id
	for fid in _combat_log_filter_btns.keys():
		UIDesignSystem.style_button(_combat_log_filter_btns[fid], &"selected" if fid == filter_id else &"stone")
	if _combat_log_label != null:
		_combat_log_label.text = combat_log.get_formatted_text(_combat_log_filter)


func open_combat_log() -> void:
	if combat_log_overlay == null:
		return
	_set_combat_log_filter(_combat_log_filter)
	combat_log_overlay.visible = true
	if modal_stack != null:
		modal_stack.push(combat_log_overlay, close_combat_log)


func close_combat_log() -> void:
	if combat_log_overlay != null:
		combat_log_overlay.visible = false
	if modal_stack != null:
		modal_stack.remove(combat_log_overlay)


func _build_tutorial_banner() -> void:
	_tutorial_ctrl = TutorialOverlayController.new()
	_tutorial_ctrl.attach(self, save_manager)
	tutorial_dimmer = _tutorial_ctrl.dimmer
	tutorial_banner = _tutorial_ctrl.banner


func maybe_start_tutorial() -> void:
	if _tutorial_ctrl != null:
		_tutorial_ctrl.maybe_start()


func hide_tutorial_overlay() -> void:
	if _tutorial_ctrl != null:
		_tutorial_ctrl.hide_overlay()


func start_tutorial() -> void:
	if _tutorial_ctrl != null:
		_tutorial_ctrl.start()


func advance_tutorial_step() -> void:
	if _tutorial_ctrl != null:
		_tutorial_ctrl.advance()


func dismiss_tutorial() -> void:
	if _tutorial_ctrl != null:
		_tutorial_ctrl.dismiss()


func play_flying_coins_to_hud(gold_amount: int) -> void:
	if not is_inside_tree() or _coin_tex == null or top_hud == null or battle_arena == null:
		return
	if battle_arena.reduced_screen_shake:
		return
	var coin_count := clampi(maxi(3, gold_amount / 4), 3, 7)
	var origin := battle_arena.get_global_rect().get_center()
	var target := top_hud.gold_label.get_global_rect().get_center()
	for i in range(coin_count):
		var coin := TextureRect.new()
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coin.texture = _coin_tex
		coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		coin.custom_minimum_size = Vector2(12, 12)
		coin.size = Vector2(12, 12)
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin.global_position = origin + Vector2(randf_range(-24.0, 24.0), randf_range(-14.0, 14.0))
		add_child(coin)
		var tw := coin.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw.tween_interval(float(i) * 0.045)
		tw.tween_property(coin, "global_position", target, 0.34 / maxf(0.5, battle_arena.animation_speed_scale))
		tw.parallel().tween_property(coin, "scale", Vector2(0.75, 0.75), 0.34 / maxf(0.5, battle_arena.animation_speed_scale))
		tw.tween_callback(coin.queue_free)


func _refresh_guide_odds_text() -> void:
	if guide_body_label == null or slot_machine_panel == null or slot_machine_panel.probability_config == null:
		return
	guide_body_label.text = CodexViewHelper.format_live_odds_text(
		slot_machine_panel.probability_config,
		combat_controller.player_state,
		relic_manager
	)
	var odds_vbox := guide_card.find_child("OddsVBox", true, false) as VBoxContainer if guide_card != null else null
	if odds_vbox != null:
		CodexViewHelper.rebuild_odds_view(
			odds_vbox,
			slot_machine_panel.probability_config,
			combat_controller.player_state,
			relic_manager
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
	var viewport_h := size.y if size.y > 0.0 else 640.0
	var safe_pads := _compute_mobile_safe_insets()
	var top_pad := maxi(6, int(safe_pads.x))
	var bottom_pad := maxi(6, int(safe_pads.y))
	if mode == LayoutMode.WIDE_SPLIT:
		var side_pad := maxi(12, int((viewport_w - 860.0) * 0.5))
		# Prevent BattleArena from stretching vertically to 900px on tall tablets!
		var split_v_pad := maxi(10, int(maxf(0.0, (viewport_h - 620.0) * 0.35)))
		_set_margins(side_pad, maxi(split_v_pad, top_pad), side_pad, maxi(split_v_pad, bottom_pad))
		if slot_machine_panel.get_parent() != split_left_col:
			_reparent_control(slot_machine_panel, split_left_col)
			_reparent_control(bottom_equipment_bar, split_left_col)
			_reparent_control(top_hud, split_right_col)
			_reparent_control(compact_map_view, split_right_col)
			_reparent_control(battle_arena, split_right_col)
		battle_arena.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		battle_arena.custom_minimum_size = Vector2(0, 220)
		portrait_stack.visible = false
		split_row.visible = true
		call_deferred("_ensure_initial_battle_focus")
	else:
		var side_pad := 6
		if mode == LayoutMode.PORTRAIT_TABLET:
			side_pad = maxi(16, int((viewport_w - 410.0) * 0.5))
		# On tall 20:9 phones (e.g. 360x800), cap BattleArena near 2:1 aspect by balancing extra height into vertical margins
		var extra_h := maxf(0.0, viewport_h - 680.0)
		var v_top := top_pad + int(extra_h * 0.45)
		var v_bot := bottom_pad + int(extra_h * 0.55)
		_set_margins(side_pad, v_top, side_pad, v_bot)
		if top_hud.get_parent() != portrait_stack:
			_reparent_control(top_hud, portrait_stack)
			_reparent_control(compact_map_view, portrait_stack)
			_reparent_control(battle_arena, portrait_stack)
			_reparent_control(slot_machine_panel, portrait_stack)
			_reparent_control(bottom_equipment_bar, portrait_stack)
		battle_arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
		battle_arena.custom_minimum_size = Vector2(0, 148)
		split_row.visible = false
		portrait_stack.visible = true


func _compute_mobile_safe_insets() -> Vector2:
	# Respect Android display cutouts and gesture navigation bars on mobile devices.
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var win_size := DisplayServer.window_get_size()
	if win_size.y <= 0:
		return Vector2.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var scale_y := size.y / float(win_size.y) if size.y > 0.0 else 1.0
	var top_inset := maxf(0.0, float(safe.position.y) * scale_y)
	var bottom_inset := maxf(0.0, float(win_size.y - (safe.position.y + safe.size.y)) * scale_y)
	return Vector2(clampf(top_inset, 0.0, 48.0), clampf(bottom_inset, 0.0, 36.0))


func _reparent_control(ctrl: Control, target_parent: Node) -> void:
	if ctrl.get_parent() != null:
		ctrl.get_parent().remove_child(ctrl)
	target_parent.add_child(ctrl)


func _set_margins(left: int, top: int, right: int, bottom: int) -> void:
	outer_margin.add_theme_constant_override("margin_left", left)
	outer_margin.add_theme_constant_override("margin_top", top)
	outer_margin.add_theme_constant_override("margin_right", right)
	outer_margin.add_theme_constant_override("margin_bottom", bottom)


func _ensure_initial_battle_focus() -> void:
	if not visible or (modal_stack != null and modal_stack.has_open_modal()):
		return
	if slot_machine_panel != null and slot_machine_panel.spin_button != null and slot_machine_panel.spin_button.is_visible_in_tree():
		slot_machine_panel.spin_button.grab_focus()
