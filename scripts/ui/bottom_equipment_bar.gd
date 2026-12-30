extends PanelContainer
class_name BottomEquipmentBar

signal slot_selected(slot_index: int, slot_data: Dictionary)
signal inventory_drawer_requested(preferred_slot: int)
signal quick_use_consumable_requested(item: ItemData)

enum ViewState { LOADING, READY, EMPTY, ERROR }

const EMPTY_GLYPHS := ["Wpn", "Arm", "Acc1", "Acc2", "Item", "Bag"]
const BAG_ICON_PATH := "res://assets/sprites/ui/icon_bag.png"

@onready var slots_row: HBoxContainer = %SlotsRow
@onready var inspector_panel: PanelContainer = %InspectorPanel
@onready var capacity_label: Label = %CapacityLabel
@onready var relic_count_label: Label = %RelicCountLabel
@onready var detail_label: Label = %DetailLabel
@onready var bag_count_badge: Label = %BagCountBadge

var slot_buttons: Array[Button] = []
var selected_index: int = 0
var current_state: ViewState = ViewState.READY

var _inventory: InventoryManager = null
var _relic_manager: RelicManager = null
var _bag_icon: Texture2D = null
var _last_tapped_index: int = -1


func _ready() -> void:
	_bag_icon = load(BAG_ICON_PATH) as Texture2D
	_apply_styles()
	_setup_buttons()
	if inspector_panel != null:
		inspector_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		inspector_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		inspector_panel.tooltip_text = "Tap to open full item details in Loadout"
		inspector_panel.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				inventory_drawer_requested.emit(maxi(0, selected_index))
		)
	refresh_from_inventory()
	select_slot(0, false)
	set_view_state(ViewState.READY)


func bind_inventory(inventory: InventoryManager) -> void:
	if _inventory != null and _inventory.inventory_changed.is_connected(_on_inventory_changed):
		_inventory.inventory_changed.disconnect(_on_inventory_changed)
	_inventory = inventory
	if _inventory != null:
		_inventory.inventory_changed.connect(_on_inventory_changed)
	refresh_from_inventory()


func bind_relic_manager(rm: RelicManager) -> void:
	if _relic_manager != null and _relic_manager.relics_changed.is_connected(_on_inventory_changed):
		_relic_manager.relics_changed.disconnect(_on_inventory_changed)
	_relic_manager = rm
	if _relic_manager != null:
		_relic_manager.relics_changed.connect(_on_inventory_changed)
	refresh_from_inventory()


func _on_inventory_changed() -> void:
	refresh_from_inventory()


func _apply_styles() -> void:
	# Keep BottomEquipmentBar outer container transparent so equip_dock_bar.png wraps ONLY the 58px SlotsRow at 1:1 native aspect (zero 152% stretch!)
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var dock_tex := UIDesignSystem.get_kit_tex("equip_dock_bar.png")
	if dock_tex != null and slots_row != null and slots_row.get_parent() != null and not (slots_row.get_parent() is PanelContainer and slots_row.get_parent().name == "DockRailPanel"):
		var parent_box := slots_row.get_parent()
		var idx := slots_row.get_index()
		parent_box.remove_child(slots_row)
		var rail := PanelContainer.new()
		rail.name = "DockRailPanel"
		rail.custom_minimum_size = Vector2(0, 60)
		var dsb := StyleBoxTexture.new()
		dsb.texture = dock_tex
		dsb.texture_margin_left = 10.0
		dsb.texture_margin_right = 10.0
		dsb.texture_margin_top = 8.0
		dsb.texture_margin_bottom = 8.0
		dsb.content_margin_left = 7.0
		dsb.content_margin_right = 7.0
		dsb.content_margin_top = 6.0
		dsb.content_margin_bottom = 6.0
		rail.add_theme_stylebox_override("panel", dsb)
		rail.add_child(slots_row)
		parent_box.add_child(rail)
		parent_box.move_child(rail, idx)
	elif dock_tex == null:
		UIDesignSystem.style_cabinet_panel(self, 5, 5)
	if slots_row != null:
		slots_row.add_theme_constant_override("separation", 6)
	var scrim := StyleBoxFlat.new()
	scrim.bg_color = Color(0.08, 0.06, 0.11, 0.90)
	scrim.border_width_top = 1
	scrim.border_color = Color("#4A3828")
	scrim.content_margin_left = 6.0
	scrim.content_margin_right = 6.0
	scrim.content_margin_top = 2.0
	scrim.content_margin_bottom = 2.0
	inspector_panel.custom_minimum_size = Vector2(0, 20)
	inspector_panel.add_theme_stylebox_override("panel", scrim)
	capacity_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	relic_count_label.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	detail_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	UIDesignSystem.apply_number_font(capacity_label, 10)
	UIDesignSystem.apply_number_font(relic_count_label, 10)
	relic_count_label.custom_minimum_size = Vector2(72, 0)
	UIDesignSystem.apply_number_font(detail_label, 10)
	if bag_count_badge != null:
		UIDesignSystem.apply_number_font(bag_count_badge, 10)


func _setup_buttons() -> void:
	slot_buttons.clear()
	for idx in range(slots_row.get_child_count()):
		var btn := slots_row.get_child(idx) as Button
		slot_buttons.append(btn)
		UIDesignSystem.attach_press_feedback(btn)
		LongPressHint.attach(btn, Callable())
		btn.pressed.connect(func() -> void: _on_slot_button_pressed(idx))


func _on_slot_button_pressed(idx: int) -> void:
	var is_repeat_tap := (idx == _last_tapped_index)
	_last_tapped_index = idx
	select_slot(idx, true)
	if idx == InventoryManager.EquipSlot.CONSUMABLE and _inventory != null:
		var belt_item := _inventory.get_equipped_item(InventoryManager.EquipSlot.CONSUMABLE)
		if belt_item != null and belt_item.is_consumable():
			quick_use_consumable_requested.emit(belt_item)
			return
	if is_repeat_tap or idx == InventoryManager.EQUIP_SLOT_COUNT:
		inventory_drawer_requested.emit(idx)


func refresh_from_inventory() -> void:
	if slot_buttons.is_empty():
		return
	for idx in range(slot_buttons.size()):
		var btn := slot_buttons[idx]
		if idx < InventoryManager.EQUIP_SLOT_COUNT:
			var item := _inventory.get_equipped_item(idx) if _inventory != null else null
			if item != null:
				btn.icon = item.icon
				btn.text = ""
				btn.tooltip_text = item.format_full_tooltip()
			else:
				btn.icon = null
				btn.text = EMPTY_GLYPHS[idx]
				btn.tooltip_text = "%s Slot (Empty)\nOpen Bag to equip gear." % InventoryManager.SLOT_TITLES[idx]
		else:
			var bag_count := _inventory.backpack.size() if _inventory != null else 0
			btn.icon = _bag_icon
			btn.text = ""
			if bag_count_badge != null:
				bag_count_badge.text = str(bag_count)
				bag_count_badge.visible = bag_count > 0
			btn.tooltip_text = "Backpack (%d/%d items)\nTap Bag to open inventory and manage gear." % [
				bag_count,
				_inventory.max_backpack_size if _inventory != null else 12,
			]

	if current_state == ViewState.READY:
		_update_inspector_text()
		_refresh_tab_styles()


func select_slot(index: int, emit_sig: bool = true) -> void:
	if index < 0 or index >= slot_buttons.size():
		return
	selected_index = index
	_refresh_tab_styles()
	var info := _update_inspector_text()
	if emit_sig:
		slot_selected.emit(selected_index, info)


func clear_selection_preview() -> void:
	selected_index = -1
	_last_tapped_index = -1
	_refresh_tab_styles()
	detail_label.text = "Tap a stone slot to inspect gear, or tap Bag to equip items."


func _update_inspector_text() -> Dictionary:
	var eq_count := _inventory.get_occupied_equip_count() if _inventory != null else 0
	var bag_count := _inventory.backpack.size() if _inventory != null else 0
	var rel_count := _relic_manager.collected_relics.size() if _relic_manager != null else 0
	capacity_label.text = "%d/5" % eq_count
	relic_count_label.text = "Relics: %d" % rel_count
	relic_count_label.visible = true

	if selected_index < 0:
		detail_label.text = "Tap a stone slot to inspect gear, or tap Bag to equip items."
		return {}

	if selected_index == 5:
		var bag_note := "Backpack: %d/%d stored (Tap Bag to open inventory)" % [
			bag_count,
			_inventory.max_backpack_size if _inventory != null else 12,
		]
		detail_label.text = bag_note
		return {"slot_type": "Backpack", "occupied": bag_count > 0, "note": bag_note}

	var slot_title: String = InventoryManager.SLOT_TITLES[selected_index]
	var item := _inventory.get_equipped_item(selected_index) if _inventory != null else null
	if item != null:
		var text := "[%s] %s: %s" % [
			item.get_rarity_name(),
			item.display_name,
			item.format_stat_summary(),
		]
		detail_label.text = text
		return {
			"slot_type": slot_title,
			"name": item.display_name,
			"occupied": true,
			"item": item,
			"note": text,
		}

	var empty_text := "%s: Empty slot (Open Bag to equip)" % slot_title
	detail_label.text = empty_text
	return {"slot_type": slot_title, "name": "Empty", "occupied": false, "note": empty_text}


func _refresh_tab_styles() -> void:
	for idx in range(slot_buttons.size()):
		var btn := slot_buttons[idx]
		var is_active := idx == selected_index
		var occupied := false
		var rarity_border := UIPalette.BORDER_IRON_DARK

		if idx < InventoryManager.EQUIP_SLOT_COUNT:
			var item := _inventory.get_equipped_item(idx) if _inventory != null else null
			occupied = item != null
			if item != null and item.rarity > ItemData.Rarity.COMMON:
				rarity_border = item.get_rarity_color()
		else:
			occupied = _inventory != null and not _inventory.backpack.is_empty()

		# Circular antique-bronze medallion frame for SlotBtn5 (Bag)
		if idx == InventoryManager.EQUIP_SLOT_COUNT:
			var bag_norm := UIDesignSystem.make_round_bronze_socket_box(8, 8, Color(1.18, 1.12, 0.92, 1.0) if is_active else Color.WHITE)
			var bag_hov := UIDesignSystem.make_round_bronze_socket_box(8, 8, Color(1.22, 1.16, 0.96, 1.0))
			var bag_prs := UIDesignSystem.make_round_bronze_socket_box(8, 8, Color(0.92, 0.88, 0.84, 1.0))
			btn.add_theme_stylebox_override("normal", bag_norm)
			btn.add_theme_stylebox_override("hover", bag_hov)
			btn.add_theme_stylebox_override("pressed", bag_prs)
			btn.add_theme_stylebox_override("focus", bag_hov)
			btn.add_theme_color_override("font_color", UIPalette.TAB_AMBER_INK if is_active else UIPalette.TEXT_PRIMARY)
			continue

		# Clean riveted filigree socket boxes inside the blank modular equipment rail
		if is_active:
			var active_box := UIDesignSystem.make_active_gold_socket_box(3, 3)
			btn.add_theme_stylebox_override("normal", active_box)
			btn.add_theme_stylebox_override("hover", active_box)
			btn.add_theme_stylebox_override("pressed", active_box)
			btn.add_theme_stylebox_override("focus", active_box)
			btn.add_theme_color_override("font_color", UIPalette.TAB_AMBER_INK)
		elif occupied:
			var tint := Color.WHITE
			if rarity_border != UIPalette.BORDER_IRON_DARK:
				tint = rarity_border.lerp(Color.WHITE, 0.35)
			var occ_sb := UIDesignSystem.make_socket_box(3, 3, tint)
			var hov_sb := UIDesignSystem.make_socket_box(3, 3, Color(1.18, 1.12, 0.96, 1.0))
			btn.add_theme_stylebox_override("normal", occ_sb)
			btn.add_theme_stylebox_override("hover", hov_sb)
			btn.add_theme_stylebox_override("pressed", hov_sb)
			btn.add_theme_stylebox_override("focus", hov_sb)
			btn.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		else:
			var empty_sb := UIDesignSystem.make_socket_box(3, 3, Color(0.84, 0.82, 0.88, 1.0))
			var hov_sb := UIDesignSystem.make_socket_box(3, 3, Color(1.06, 1.02, 0.92, 1.0))
			btn.add_theme_stylebox_override("normal", empty_sb)
			btn.add_theme_stylebox_override("hover", hov_sb)
			btn.add_theme_stylebox_override("pressed", hov_sb)
			btn.add_theme_stylebox_override("focus", hov_sb)
			btn.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)


func set_view_state(state: ViewState, message: String = "") -> void:
	current_state = state
	slots_row.visible = state == ViewState.READY
	match state:
		ViewState.READY:
			refresh_from_inventory()
		ViewState.LOADING:
			capacity_label.text = "--/--"
			relic_count_label.visible = false
			detail_label.text = message if not message.is_empty() else "Loading equipment loadout..."
		ViewState.EMPTY:
			capacity_label.text = "0/6"
			relic_count_label.visible = false
			detail_label.text = message if not message.is_empty() else "No equipment unlocked yet."
		ViewState.ERROR:
			capacity_label.text = "ERR"
			relic_count_label.visible = false
			detail_label.text = message if not message.is_empty() else "Loadout error. Verify item assets."
