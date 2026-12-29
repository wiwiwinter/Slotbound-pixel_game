extends Control
class_name CharacterSelectModal

signal hero_selected(class_id: String)
signal next_step_requested(class_id: String)
signal begin_run_requested(class_id: String)
signal closed

@onready var select_card: PanelContainer = %SelectCard
@onready var header_title: Label = %HeaderTitle
@onready var close_button: Button = %CloseButton
@onready var class_tabs_row: HBoxContainer = %ClassTabsRow
@onready var preview_stage: PanelContainer = %PreviewStage
@onready var class_title_label: Label = %ClassTitleLabel
@onready var difficulty_badge: PanelContainer = %DifficultyBadge
@onready var difficulty_label: Label = %DifficultyLabel
@onready var preview_sprite: TextureRect = %PreviewSprite
@onready var stats_label: Label = %StatsLabel
@onready var details_panel: PanelContainer = %DetailsPanel
@onready var description_label: Label = %DescriptionLabel
@onready var ability_label: Label = %AbilityLabel
@onready var reels_label: Label = %ReelsLabel
@onready var gear_label: Label = %GearLabel
@onready var confirm_select_button: Button = %ConfirmSelectButton
@onready var begin_run_button: Button = %BeginRunButton

var selected_class_id: String = "ironclad"
var preview_animator: CombatantAnimator
var _class_buttons: Dictionary = {}
var _item_catalog: ItemCatalog
var _save_manager: SaveManager = null


func _ready() -> void:
	ModalBackdrop.attach(self, "res://assets/sprites/environment/boss_throne_bg.png", 0.66)
	_item_catalog = ItemCatalog.new()
	preview_animator = CombatantAnimator.new()
	add_child(preview_animator)
	preview_animator.bind_sprite(preview_sprite)

	_apply_styles()
	_build_class_tabs()

	close_button.pressed.connect(func() -> void:
		HapticsHelper.tap()
		close_modal()
		closed.emit()
	)
	confirm_select_button.pressed.connect(func() -> void:
		HapticsHelper.tap()
		hero_selected.emit(selected_class_id)
		close_modal()
	)
	begin_run_button.pressed.connect(func() -> void:
		HapticsHelper.hit()
		close_modal()
		next_step_requested.emit(selected_class_id)
	)

	select_class("ironclad", false)


func _apply_styles() -> void:
	UIDesignSystem.style_cabinet_panel(select_card, 10, 8)
	UIDesignSystem.style_recessed_box(details_panel, UIPalette.BORDER_IRON_DARK, 8, 6)
	details_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	header_title.text = "NEW RUN 1/2: HERO"
	header_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_title.add_theme_color_override("font_color", Color("#FFF4D2"))
	header_title.add_theme_color_override("font_outline_color", Color("#3A0A12"))
	header_title.add_theme_constant_override("outline_size", 3)
	header_title.add_theme_stylebox_override("normal", UIDesignSystem.make_crimson_ribbon_box(14, 5))
	confirm_select_button.visible = false
	begin_run_button.text = "NEXT: RUN RULES"
	description_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	ability_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	reels_label.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	gear_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	stats_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	UIDesignSystem.apply_number_font(stats_label, 10)
	UIDesignSystem.apply_number_font(ability_label, 10)
	UIDesignSystem.apply_number_font(reels_label, 10)
	UIDesignSystem.apply_number_font(gear_label, 10)

	UIDesignSystem.style_button(close_button, &"danger")
	UIDesignSystem.style_button(confirm_select_button, &"stone")
	UIDesignSystem.style_button(begin_run_button, &"primary")
	UIDesignSystem.attach_press_feedback(close_button)
	UIDesignSystem.attach_press_feedback(confirm_select_button)
	UIDesignSystem.attach_press_feedback(begin_run_button)


func _build_class_tabs() -> void:
	for child in class_tabs_row.get_children():
		child.queue_free()
	_class_buttons.clear()

	for entry in HeroClassData.get_all_classes():
		var cid := String(entry["id"])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 44)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 10)
		btn.text = String(entry.get("archetype", entry["title"]))
		btn.pressed.connect(func() -> void:
			HapticsHelper.tap()
			select_class(cid, true)
		)
		UIDesignSystem.attach_press_feedback(btn)
		class_tabs_row.add_child(btn)
		_class_buttons[cid] = btn


func open_modal(current_class_id: String = "ironclad", save_mgr: SaveManager = null) -> void:
	if save_mgr != null:
		_save_manager = save_mgr
	select_class(current_class_id, false)
	visible = true
	UIMotion.pop_in(select_card)
	begin_run_button.grab_focus()


func close_modal() -> void:
	visible = false


func select_class(class_id: String, animate_pick: bool = true) -> void:
	var cdef := HeroClassData.get_class_def(class_id)
	selected_class_id = String(cdef["id"])
	var accent := UIDesignSystem.get_class_accent(selected_class_id)

	UIDesignSystem.style_card(preview_stage, accent, UIPalette.BG_CABINET_RECESSED, 8, 6)
	UIDesignSystem.style_badge(difficulty_badge, difficulty_label, accent)
	class_title_label.add_theme_color_override("font_color", accent)
	var ctitle := String(cdef["title"])
	var carchetype := String(cdef.get("archetype", "Hero"))
	class_title_label.text = ctitle if carchetype.to_lower() == ctitle.to_lower() else "%s (%s)" % [ctitle, carchetype]
	var diff_txt := String(cdef.get("difficulty", "Balanced"))
	if _save_manager != null:
		var cm := _save_manager.get_class_mastery(selected_class_id)
		var bf := int(cm.get("best_floor", 0))
		var wins := int(cm.get("victories", 0))
		if wins > 0:
			diff_txt = "★ Cleared (%dx) | Best F%d" % [wins, bf]
		elif bf > 0:
			diff_txt = "%s | Best F%d" % [diff_txt, bf]
	difficulty_label.text = diff_txt

	var crit_pct := roundi(float(cdef["crit_chance"]) * 100.0)
	stats_label.text = "HP %d | ATK %d | DEF %d | CRIT %d%% | LUCK %d" % [
		int(cdef["max_hp"]),
		int(cdef["attack"]),
		int(cdef["defense"]),
		crit_pct,
		int(cdef["luck"]),
	]
	description_label.text = String(cdef.get("description", ""))
	ability_label.text = "Ability: %s" % String(cdef.get("special_ability", ""))
	reels_label.text = "Reels: %s" % String(cdef.get("slot_bonus_text", ""))

	var gear_names: PackedStringArray = []
	for key in ["starter_weapon", "starter_armor", "starter_acc"]:
		var item_id: StringName = cdef.get(key, &"")
		if not item_id.is_empty():
			var item := _item_catalog.get_item(item_id)
			if item != null:
				gear_names.append(item.display_name)
	if int(cdef.get("starting_gold", 0)) > 0:
		gear_names.append("+%dG" % int(cdef["starting_gold"]))
	gear_label.text = "Kit: %s" % ", ".join(gear_names)

	var sheet := HeroClassData.get_idle_sheet_texture(selected_class_id)
	if sheet != null:
		preview_animator.set_sprite_sheet(sheet, 4)
		if animate_pick:
			preview_animator.set_state(CombatantAnimator.AnimState.VICTORY, 0.55)
			UIMotion.flash_highlight(preview_sprite, accent.lightened(0.4), 0.22)

	for cid in _class_buttons.keys():
		var btn: Button = _class_buttons[cid]
		UIDesignSystem.style_button(btn, &"selected" if cid == selected_class_id else &"stone")


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close_modal()
		closed.emit()
		get_viewport().set_input_as_handled()
