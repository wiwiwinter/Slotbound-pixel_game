extends ColorRect
class_name HubModal

signal hub_closed
signal save_run_requested
signal resume_run_requested

enum HubTab { UPGRADES, UNLOCKS, HISTORY }

@onready var card_panel: PanelContainer = %HubCard
@onready var shards_label: Label = %ShardsLabel
@onready var upgrades_tab_button: Button = %UpgradesTabButton
@onready var unlocks_tab_button: Button = %UnlocksTabButton
@onready var history_tab_button: Button = %HistoryTabButton
@onready var content_scroll: ScrollContainer = %ContentScroll
@onready var content_list: VBoxContainer = %ContentList
@onready var empty_history_label: Label = %EmptyHistoryLabel
@onready var feedback_label: Label = %HubFeedbackLabel
@onready var save_run_button: Button = %SaveRunButton
@onready var resume_run_button: Button = %ResumeRunButton
@onready var close_hub_button: Button = %CloseHubButton

var _save_manager: SaveManager = null
var active_tab: HubTab = HubTab.UPGRADES
var _item_buttons: Array[Button] = []


func _ready() -> void:
	_apply_styles()
	upgrades_tab_button.pressed.connect(func() -> void: set_tab(HubTab.UPGRADES))
	unlocks_tab_button.pressed.connect(func() -> void: set_tab(HubTab.UNLOCKS))
	history_tab_button.pressed.connect(func() -> void: set_tab(HubTab.HISTORY))
	save_run_button.pressed.connect(func() -> void: save_run_requested.emit())
	resume_run_button.pressed.connect(func() -> void: resume_run_requested.emit())
	close_hub_button.pressed.connect(close_hub)


func _apply_styles() -> void:
	card_panel.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.FOCUS_GOLD, 2, 0, 10, 8)
	)
	shards_label.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	feedback_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)


func bind_save_manager(sm: SaveManager) -> void:
	if _save_manager != null and _save_manager.meta_changed.is_connected(refresh_view):
		_save_manager.meta_changed.disconnect(refresh_view)
	_save_manager = sm
	if _save_manager != null:
		_save_manager.meta_changed.connect(refresh_view)


func open_hub(initial_tab: HubTab = HubTab.UPGRADES) -> void:
	active_tab = initial_tab
	feedback_label.text = "Permanent upgrades and unlocks persist across all runs."
	feedback_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	visible = true
	refresh_view()
	UIMotion.pop_in(card_panel)
	upgrades_tab_button.grab_focus()


func close_hub() -> void:
	if not visible:
		return
	visible = false
	hub_closed.emit()


func set_tab(tab: HubTab) -> void:
	active_tab = tab
	refresh_view()


func show_feedback(msg: String, is_positive: bool = true) -> void:
	feedback_label.text = msg
	feedback_label.add_theme_color_override(
		"font_color",
		UIPalette.TEXT_GOLD if is_positive else UIPalette.TEXT_HP
	)
	refresh_view()


func refresh_view() -> void:
	var shards := _save_manager.soul_shards if _save_manager != null else 0
	shards_label.text = "%d Shards" % shards
	resume_run_button.disabled = _save_manager == null or not _save_manager.has_saved_run()

	_style_tab(upgrades_tab_button, active_tab == HubTab.UPGRADES)
	_style_tab(unlocks_tab_button, active_tab == HubTab.UNLOCKS)
	_style_tab(history_tab_button, active_tab == HubTab.HISTORY)

	_rebuild_list()


func _style_tab(btn: Button, is_active: bool) -> void:
	if is_active:
		var box := UIPalette.make_pixel_box(UIPalette.TAB_AMBER_ACTIVE, UIPalette.BORDER_IRON_DARK, 2, 2, 4, 4)
		btn.add_theme_stylebox_override("normal", box)
		btn.add_theme_stylebox_override("hover", box)
		btn.add_theme_color_override("font_color", UIPalette.TAB_AMBER_INK)
		btn.add_theme_color_override("font_focus_color", UIPalette.TAB_AMBER_INK)
	else:
		btn.add_theme_stylebox_override(
			"normal",
			UIPalette.make_pixel_box(UIPalette.TAB_STONE_IDLE, UIPalette.BORDER_IRON_DARK, 2, 2, 4, 4)
		)
		btn.add_theme_stylebox_override(
			"hover",
			UIPalette.make_pixel_box(UIPalette.TAB_STONE_HOVER, UIPalette.TAB_STONE_BORDER, 2, 2, 4, 4)
		)
		btn.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		btn.add_theme_color_override("font_focus_color", UIPalette.TEXT_PRIMARY)


func _rebuild_list() -> void:
	for child in content_list.get_children():
		content_list.remove_child(child)
		child.queue_free()
	_item_buttons.clear()

	if _save_manager == null:
		return

	if active_tab == HubTab.UPGRADES:
		content_scroll.visible = true
		empty_history_label.visible = false
		for def in SaveManager.UPGRADE_DEFS:
			var uid := String(def["id"])
			var lv := _save_manager.get_upgrade_level(uid)
			var max_lv := int(def["max_level"])
			var maxed := lv >= max_lv
			var cost := _save_manager.get_upgrade_cost(uid)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(280, 44)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.focus_mode = Control.FOCUS_ALL
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_font_size_override("font_size", 10)
			btn.text = "%s (Lv %d/%d) - %s\n%s" % [
				String(def["title"]),
				lv,
				max_lv,
				"MAXED" if maxed else ("%d Shards" % cost),
				String(def["desc"]),
			]
			btn.disabled = maxed or _save_manager.soul_shards < cost
			btn.pressed.connect(func() -> void: _on_buy_upgrade(uid))
			content_list.add_child(btn)
			_item_buttons.append(btn)

	elif active_tab == HubTab.UNLOCKS:
		content_scroll.visible = true
		empty_history_label.visible = false
		for def in SaveManager.UNLOCKABLE_EQUIPMENT:
			var iid := String(def["item_id"])
			var unlocked := _save_manager.is_equipment_unlocked(iid)
			var cost := int(def["cost"])
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(280, 44)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.focus_mode = Control.FOCUS_ALL
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_font_size_override("font_size", 10)
			btn.text = "%s - %s\n%s" % [
				String(def["title"]),
				"UNLOCKED" if unlocked else ("%d Shards" % cost),
				String(def["desc"]),
			]
			btn.disabled = unlocked or _save_manager.soul_shards < cost
			btn.pressed.connect(func() -> void: _on_unlock_item(iid))
			content_list.add_child(btn)
			_item_buttons.append(btn)

	else:
		var hist := _save_manager.run_history
		content_scroll.visible = not hist.is_empty()
		empty_history_label.visible = hist.is_empty()
		for idx in range(hist.size()):
			var h: Dictionary = hist[idx]
			var panel := PanelContainer.new()
			panel.add_theme_stylebox_override(
				"panel",
				UIPalette.make_pixel_box(UIPalette.BG_CABINET_RECESSED, UIPalette.BORDER_IRON_DARK, 1, 0, 6, 4)
			)
			var lbl := Label.new()
			lbl.add_theme_font_size_override("font_size", 9)
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.text = "Run #%d: Floor %d (Stage %d/%d) | %d Clears | %dG | +%d Shards" % [
				hist.size() - idx,
				int(h.get("floor", 1)),
				int(h.get("stage", 1)),
				int(h.get("stages_max", 8)),
				int(h.get("encounters_cleared", 0)),
				int(h.get("gold", 0)),
				int(h.get("shards_earned", 0)),
			]
			panel.add_child(lbl)
			content_list.add_child(panel)


func _on_buy_upgrade(upgrade_id: String) -> void:
	var res := _save_manager.purchase_upgrade(upgrade_id)
	show_feedback(String(res.get("message", "")), bool(res.get("ok", false)))


func _on_unlock_item(item_id: String) -> void:
	var res := _save_manager.unlock_equipment(item_id)
	show_feedback(String(res.get("message", "")), bool(res.get("ok", false)))
