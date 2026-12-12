extends ColorRect
class_name InventoryModal

signal closed
signal action_performed(feedback_text: String)

enum SelectionSource { NONE, EQUIPPED, BACKPACK, RELIC }

@onready var card_panel: PanelContainer = %InventoryCard
@onready var title_label: Label = %TitleLabel
@onready var bag_count_label: Label = %BagCountLabel
@onready var toggle_relics_button: Button = %ToggleRelicsButton
@onready var equip_section_label: Label = %EquipSectionLabel
@onready var equipped_row: HBoxContainer = %EquippedRow
@onready var bag_section_label: Label = %BagSectionLabel
@onready var filter_row: HBoxContainer = %FilterRow
@onready var empty_bag_label: Label = %EmptyBagLabel
@onready var bag_scroll: ScrollContainer = %BagScroll
@onready var bag_grid: GridContainer = %BagGrid

@onready var tooltip_panel: PanelContainer = %TooltipPanel
@onready var tooltip_title_label: Label = %TooltipTitleLabel
@onready var tooltip_stats_label: Label = %TooltipStatsLabel
@onready var tooltip_desc_label: Label = %TooltipDescLabel

@onready var primary_button: Button = %PrimaryActionButton
@onready var secondary_button: Button = %SecondaryActionButton
@onready var close_button: Button = %CloseInventoryButton

var _inventory: InventoryManager = null
var _relic_manager: RelicManager = null
var _equip_buttons: Array[Button] = []
var _bag_buttons: Array[Button] = []

var _sel_source: SelectionSource = SelectionSource.EQUIPPED
var _sel_index: int = 0
var _preferred_accessory_slot: int = -1
var _can_use_consumables: bool = true
var _showing_relics_tab: bool = false
var _active_category_filter: int = -1
var _filter_buttons: Dictionary = {}
var _filtered_bag_indices: Array[int] = []


func _ready() -> void:
	_apply_styles()
	UIDesignSystem.configure_touch_scroll(bag_scroll)
	bag_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_setup_equip_buttons()
	_setup_filter_buttons()
	toggle_relics_button.pressed.connect(_on_toggle_relics_pressed)
	primary_button.pressed.connect(_on_primary_pressed)
	secondary_button.pressed.connect(_on_secondary_pressed)
	close_button.pressed.connect(close_modal)


func _setup_filter_buttons() -> void:
	if filter_row == null:
		return
	for c in filter_row.get_children():
		c.queue_free()
	_filter_buttons.clear()
	var filters := [
		{"id": -1, "label": "All"},
		{"id": ItemData.ItemCategory.WEAPON, "label": "Wpn"},
		{"id": ItemData.ItemCategory.ARMOR, "label": "Arm"},
		{"id": ItemData.ItemCategory.ACCESSORY, "label": "Acc"},
		{"id": ItemData.ItemCategory.CONSUMABLE, "label": "Item"},
	]
	for entry in filters:
		var fid := int(entry["id"])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 32)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 10)
		btn.text = String(entry["label"])
		btn.pressed.connect(func() -> void:
			set_category_filter(fid)
		)
		UIDesignSystem.attach_press_feedback(btn)
		filter_row.add_child(btn)
		_filter_buttons[fid] = btn


func set_category_filter(category_id: int) -> void:
	_active_category_filter = category_id
	refresh_view()


func _apply_styles() -> void:
	UIDesignSystem.style_card(card_panel, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 10, 8)
	UIDesignSystem.style_recessed_box(tooltip_panel, UIPalette.BORDER_IRON_DARK, 8, 6)
	bag_count_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	tooltip_stats_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	tooltip_desc_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	UIDesignSystem.style_button(toggle_relics_button, &"selected")
	UIDesignSystem.style_button(primary_button, &"primary")
	UIDesignSystem.style_button(secondary_button, &"amber")
	UIDesignSystem.style_button(close_button, &"stone")
	for btn in [toggle_relics_button, primary_button, secondary_button, close_button]:
		UIDesignSystem.attach_press_feedback(btn)


func _setup_equip_buttons() -> void:
	_equip_buttons.clear()
	for idx in range(equipped_row.get_child_count()):
		var btn := equipped_row.get_child(idx) as Button
		_equip_buttons.append(btn)
		btn.pressed.connect(func() -> void: select_equipped_slot(idx))


func bind_inventory(inventory: InventoryManager) -> void:
	if _inventory != null and _inventory.inventory_changed.is_connected(refresh_view):
		_inventory.inventory_changed.disconnect(refresh_view)
	_inventory = inventory
	if _inventory != null:
		_inventory.inventory_changed.connect(refresh_view)


func bind_relic_manager(rm: RelicManager) -> void:
	if _relic_manager != null and _relic_manager.relics_changed.is_connected(refresh_view):
		_relic_manager.relics_changed.disconnect(refresh_view)
	_relic_manager = rm
	if _relic_manager != null:
		_relic_manager.relics_changed.connect(refresh_view)


func open_modal(focus_slot_idx: int = 0, allow_consumable_use: bool = true, open_relics: bool = false) -> void:
	_showing_relics_tab = open_relics
	_can_use_consumables = allow_consumable_use
	_preferred_accessory_slot = (
		focus_slot_idx
		if (focus_slot_idx == InventoryManager.EquipSlot.ACCESSORY_1 or focus_slot_idx == InventoryManager.EquipSlot.ACCESSORY_2)
		else -1
	)

	if _showing_relics_tab:
		_sel_source = SelectionSource.RELIC
		_sel_index = 0
	elif focus_slot_idx >= InventoryManager.EQUIP_SLOT_COUNT and _inventory != null and not _inventory.backpack.is_empty():
		_sel_source = SelectionSource.BACKPACK
		_sel_index = 0
	else:
		_sel_source = SelectionSource.EQUIPPED
		_sel_index = clampi(focus_slot_idx, 0, InventoryManager.EQUIP_SLOT_COUNT - 1)

	visible = true
	refresh_view()
	UIMotion.pop_in(card_panel)

	if _showing_relics_tab:
		if not _bag_buttons.is_empty():
			_bag_buttons[0].grab_focus()
		else:
			toggle_relics_button.grab_focus()
	elif _sel_source == SelectionSource.BACKPACK and _sel_index < _bag_buttons.size():
		_bag_buttons[_sel_index].grab_focus()
	elif _sel_index < _equip_buttons.size():
		_equip_buttons[_sel_index].grab_focus()
	else:
		close_button.grab_focus()


func _on_toggle_relics_pressed() -> void:
	_showing_relics_tab = not _showing_relics_tab
	if _showing_relics_tab:
		_sel_source = SelectionSource.RELIC
		_sel_index = 0
	else:
		_sel_source = SelectionSource.EQUIPPED
		_sel_index = 0
	refresh_view()
	toggle_relics_button.grab_focus()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if card_panel != null and not card_panel.get_global_rect().has_point(event.global_position):
			close_modal()
			accept_event()


func close_modal() -> void:
	visible = false
	closed.emit()


func select_equipped_slot(slot_idx: int) -> void:
	_sel_source = SelectionSource.EQUIPPED
	_sel_index = clampi(slot_idx, 0, InventoryManager.EQUIP_SLOT_COUNT - 1)
	if slot_idx == InventoryManager.EquipSlot.ACCESSORY_1 or slot_idx == InventoryManager.EquipSlot.ACCESSORY_2:
		_preferred_accessory_slot = slot_idx
	_update_selection_visuals_and_tooltip()


func select_backpack_item(bag_idx: int) -> void:
	if _inventory == null or bag_idx < 0 or bag_idx >= _inventory.backpack.size():
		return
	_sel_source = SelectionSource.BACKPACK
	_sel_index = bag_idx
	_update_selection_visuals_and_tooltip()


func select_relic_item(rel_idx: int) -> void:
	if _relic_manager == null or rel_idx < 0 or rel_idx >= _relic_manager.collected_relics.size():
		return
	_sel_source = SelectionSource.RELIC
	_sel_index = rel_idx
	_update_selection_visuals_and_tooltip()


func refresh_view() -> void:
	if _inventory == null or _equip_buttons.is_empty():
		return

	var relic_count := _relic_manager.collected_relics.size() if _relic_manager != null else 0
	bag_count_label.text = "Bag %d/%d" % [_inventory.backpack.size(), _inventory.max_backpack_size]

	for child in bag_grid.get_children():
		bag_grid.remove_child(child)
		child.free()
	_bag_buttons.clear()

	if _showing_relics_tab:
		var total_relics := _relic_manager.catalog.get_all_relics().size() if _relic_manager != null else 12
		title_label.text = "Relics Collection (%d/%d)" % [relic_count, total_relics]
		toggle_relics_button.text = "Gear & Bag"
		equip_section_label.visible = false
		equipped_row.visible = false
		if filter_row != null:
			filter_row.visible = false
		bag_section_label.text = "Bound Artifacts (%d / %d Discovered):" % [relic_count, total_relics]

		var has_relics := relic_count > 0
		empty_bag_label.visible = not has_relics
		empty_bag_label.text = "No relics bound yet. Defeat Elites, Bosses, or visit Relic Shrines."
		bag_scroll.visible = has_relics

		if _relic_manager != null:
			for r_idx in range(_relic_manager.collected_relics.size()):
				var rel := _relic_manager.collected_relics[r_idx]
				var btn := Button.new()
				btn.name = "RelicBtn%d" % r_idx
				btn.custom_minimum_size = Vector2(68, 46)
				btn.focus_mode = Control.FOCUS_ALL
				btn.mouse_filter = Control.MOUSE_FILTER_PASS
				btn.icon = rel.icon
				btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				btn.expand_icon = true
				btn.tooltip_text = rel.format_full_tooltip()
				btn.pressed.connect(func() -> void: select_relic_item(r_idx))
				bag_grid.add_child(btn)
				_bag_buttons.append(btn)

		_sel_source = SelectionSource.RELIC
		if _sel_index >= relic_count:
			_sel_index = maxi(0, relic_count - 1)
		_update_selection_visuals_and_tooltip()
		return

	title_label.text = "Loadout & Bag"
	toggle_relics_button.text = "Relics (%d)" % relic_count
	equip_section_label.visible = true
	equipped_row.visible = true
	if filter_row != null:
		filter_row.visible = true
		for fid in _filter_buttons.keys():
			UIDesignSystem.style_button(_filter_buttons[fid], &"selected" if fid == _active_category_filter else &"stone")
	bag_section_label.text = "Backpack Items:"
	empty_bag_label.text = "No matching items in backpack." if _active_category_filter != -1 else "Backpack is empty. Win battles or open chests to collect gear."

	var short_tags := ["W", "A", "R1", "R2", "C"]
	for idx in range(_equip_buttons.size()):
		var btn := _equip_buttons[idx]
		var item := _inventory.get_equipped_item(idx)
		if item != null:
			btn.icon = item.icon
			btn.text = ""
			btn.tooltip_text = item.format_full_tooltip()
		else:
			btn.icon = null
			btn.text = short_tags[idx]
			btn.tooltip_text = "%s (Empty)" % InventoryManager.SLOT_TITLES[idx]

	_filtered_bag_indices.clear()
	for b_idx in range(_inventory.backpack.size()):
		var item := _inventory.backpack[b_idx]
		if _active_category_filter != -1 and int(item.category) != _active_category_filter:
			continue
		_filtered_bag_indices.append(b_idx)
		var btn := Button.new()
		btn.name = "BagItemBtn%d" % b_idx
		btn.custom_minimum_size = Vector2(68, 46)
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		btn.icon = item.icon
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = true
		btn.tooltip_text = item.format_full_tooltip()
		btn.pressed.connect(func() -> void: select_backpack_item(b_idx))
		bag_grid.add_child(btn)
		_bag_buttons.append(btn)

	var has_bag_items := not _filtered_bag_indices.is_empty()
	empty_bag_label.visible = not has_bag_items
	bag_scroll.visible = has_bag_items

	if _sel_source == SelectionSource.BACKPACK:
		if _inventory.backpack.is_empty():
			_sel_source = SelectionSource.EQUIPPED
			_sel_index = 0
		elif _sel_index >= _inventory.backpack.size():
			_sel_index = _inventory.backpack.size() - 1

	_update_selection_visuals_and_tooltip()


func _update_selection_visuals_and_tooltip() -> void:
	if _inventory == null:
		return

	if _showing_relics_tab:
		primary_button.visible = false
		secondary_button.visible = false
		var syn_text := _relic_manager.format_synergies_summary() if _relic_manager != null else ""
		if _relic_manager != null and not _relic_manager.collected_relics.is_empty():
			for r_idx in range(_bag_buttons.size()):
				var rel := _relic_manager.collected_relics[r_idx]
				var border := rel.get_rarity_color()
				var active := r_idx == _sel_index
				if active:
					var box := UIPalette.make_pixel_box(UIPalette.TAB_AMBER_ACTIVE, UIPalette.BORDER_IRON_DARK, 2, 2, 4, 4)
					_bag_buttons[r_idx].add_theme_stylebox_override("normal", box)
					_bag_buttons[r_idx].add_theme_stylebox_override("hover", box)
				else:
					_bag_buttons[r_idx].add_theme_stylebox_override(
						"normal",
						UIPalette.make_pixel_box(UIPalette.TAB_STONE_IDLE, border, 2, 2, 4, 4)
					)
			var cur_rel := _relic_manager.collected_relics[clampi(_sel_index, 0, _relic_manager.collected_relics.size() - 1)]
			tooltip_title_label.text = "[%s Relic | ACTIVE] %s" % [cur_rel.get_rarity_name(), cur_rel.display_name]
			tooltip_title_label.add_theme_color_override("font_color", cur_rel.get_rarity_color())
			tooltip_stats_label.text = cur_rel.description
			tooltip_desc_label.text = syn_text
			if _sel_index < _bag_buttons.size():
				UIMotion.flash_highlight(_bag_buttons[_sel_index], Color(1.25, 1.18, 0.9, 1.0), 0.14)
		else:
			tooltip_title_label.text = "Passive Relics & Build Synergies"
			tooltip_title_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
			tooltip_stats_label.text = "Relics activate automatically once collected."
			tooltip_desc_label.text = syn_text
		return

	for idx in range(_equip_buttons.size()):
		var item := _inventory.get_equipped_item(idx)
		var active := (_sel_source == SelectionSource.EQUIPPED and _sel_index == idx)
		_style_slot_button(_equip_buttons[idx], item, active)

	for vis_idx in range(_bag_buttons.size()):
		var real_idx := _filtered_bag_indices[vis_idx] if vis_idx < _filtered_bag_indices.size() else vis_idx
		var item := _inventory.backpack[real_idx]
		var active := (_sel_source == SelectionSource.BACKPACK and _sel_index == real_idx)
		_style_slot_button(_bag_buttons[vis_idx], item, active)

	primary_button.visible = false
	secondary_button.visible = false

	if _sel_source == SelectionSource.EQUIPPED:
		var slot_title: String = InventoryManager.SLOT_TITLES[_sel_index]
		var eq_item := _inventory.get_equipped_item(_sel_index)
		if eq_item == null:
			tooltip_title_label.text = "%s Slot (Empty)" % slot_title
			tooltip_title_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
			tooltip_stats_label.text = "No bonuses active"
			tooltip_desc_label.text = "Select a matching item from your Backpack below and tap Equip."
			return

		_populate_item_tooltip(eq_item, "Equipped in " + slot_title)
		if eq_item.is_consumable():
			primary_button.visible = true
			primary_button.text = "Use"
			primary_button.disabled = not _can_use_consumables
			secondary_button.visible = true
			secondary_button.text = "Unequip"
			secondary_button.disabled = _inventory.backpack.size() >= _inventory.max_backpack_size
		else:
			primary_button.visible = true
			primary_button.text = "Unequip"
			primary_button.disabled = _inventory.backpack.size() >= _inventory.max_backpack_size

	elif _sel_source == SelectionSource.BACKPACK and _sel_index < _inventory.backpack.size():
		var bag_item := _inventory.backpack[_sel_index]
		_populate_item_tooltip(bag_item, "Stored in Backpack")
		if bag_item.is_consumable():
			primary_button.visible = true
			primary_button.text = "Use"
			primary_button.disabled = not _can_use_consumables
			secondary_button.visible = true
			secondary_button.text = "Equip"
			secondary_button.disabled = false
		else:
			primary_button.visible = true
			primary_button.text = "Equip"
			primary_button.disabled = false


func _populate_item_tooltip(item: ItemData, location_note: String) -> void:
	tooltip_title_label.text = "[%s] %s (%s)" % [
		item.get_rarity_name(),
		item.display_name,
		item.get_category_name(),
	]
	tooltip_title_label.add_theme_color_override("font_color", item.get_rarity_color())
	var stat_line := item.format_stat_summary()
	if _sel_source == SelectionSource.BACKPACK and not item.is_consumable():
		var cmp := _format_comparison_delta(item)
		if not cmp.is_empty():
			stat_line += "  |  " + cmp
	tooltip_stats_label.text = stat_line
	tooltip_desc_label.text = "%s  (%s)" % [item.description, location_note]


func _format_comparison_delta(item: ItemData) -> String:
	if _inventory == null or item == null:
		return ""
	var slot_idx := InventoryManager.EquipSlot.WEAPON
	match item.category:
		ItemData.ItemCategory.ARMOR:
			slot_idx = InventoryManager.EquipSlot.ARMOR
		ItemData.ItemCategory.ACCESSORY:
			slot_idx = _preferred_accessory_slot if _preferred_accessory_slot != -1 else InventoryManager.EquipSlot.ACCESSORY_1
		_:
			slot_idx = InventoryManager.EquipSlot.WEAPON
	var eq := _inventory.get_equipped_item(slot_idx)
	if eq == null:
		return "vs Empty"
	var parts: PackedStringArray = []
	var d_atk := item.bonus_attack - eq.bonus_attack
	var d_def := item.bonus_defense - eq.bonus_defense
	var d_hp := item.bonus_max_hp - eq.bonus_max_hp
	if d_atk != 0:
		parts.append("%+d ATK" % d_atk)
	if d_def != 0:
		parts.append("%+d DEF" % d_def)
	if d_hp != 0:
		parts.append("%+d HP" % d_hp)
	return ("vs Eq: " + ", ".join(parts)) if not parts.is_empty() else "Same stats"


func _style_slot_button(btn: Button, item: ItemData, is_selected: bool) -> void:
	if is_selected:
		var box := UIPalette.make_pixel_box(UIPalette.TAB_AMBER_ACTIVE, UIPalette.BORDER_IRON_DARK, 2, 2, 4, 4)
		btn.add_theme_stylebox_override("normal", box)
		btn.add_theme_stylebox_override("hover", box)
		btn.add_theme_color_override("font_color", UIPalette.TAB_AMBER_INK)
	elif item != null:
		var border := item.get_rarity_color() if item.rarity > ItemData.Rarity.COMMON else UIPalette.BORDER_IRON_DARK
		btn.add_theme_stylebox_override(
			"normal",
			UIPalette.make_pixel_box(UIPalette.TAB_STONE_IDLE, border, 2, 2, 4, 4)
		)
		btn.add_theme_stylebox_override(
			"hover",
			UIPalette.make_pixel_box(UIPalette.TAB_STONE_HOVER, UIPalette.FOCUS_GOLD, 2, 2, 4, 4)
		)
		btn.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	else:
		btn.add_theme_stylebox_override(
			"normal",
			UIPalette.make_pixel_box(UIPalette.BG_CABINET_RECESSED, UIPalette.TAB_STONE_BORDER, 1, 2, 4, 4)
		)
		btn.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)


func _on_primary_pressed() -> void:
	if _inventory == null or _showing_relics_tab:
		return
	if _sel_source == SelectionSource.EQUIPPED:
		var item := _inventory.get_equipped_item(_sel_index)
		if item == null:
			return
		if item.is_consumable():
			var note := _inventory.use_equipped_consumable()
			if not note.is_empty():
				action_performed.emit(note)
		else:
			var name_str := item.display_name
			if _inventory.unequip_slot(_sel_index):
				action_performed.emit("Unequipped %s." % name_str)
	elif _sel_source == SelectionSource.BACKPACK and _sel_index < _inventory.backpack.size():
		var item := _inventory.backpack[_sel_index]
		if item.is_consumable():
			var note := _inventory.use_backpack_consumable(_sel_index)
			if not note.is_empty():
				action_performed.emit(note)
		else:
			var target_slot := _inventory.resolve_target_slot_for_item(item, _preferred_accessory_slot)
			if _inventory.equip_from_backpack(_sel_index, _preferred_accessory_slot):
				_sel_source = SelectionSource.EQUIPPED
				_sel_index = target_slot
				refresh_view()
				action_performed.emit("Equipped %s." % item.display_name)
	_restore_valid_focus()


func _on_secondary_pressed() -> void:
	if _inventory == null or _showing_relics_tab:
		return
	if _sel_source == SelectionSource.EQUIPPED:
		var item := _inventory.get_equipped_item(_sel_index)
		if item != null and _inventory.unequip_slot(_sel_index):
			action_performed.emit("Unequipped %s." % item.display_name)
	elif _sel_source == SelectionSource.BACKPACK and _sel_index < _inventory.backpack.size():
		var item := _inventory.backpack[_sel_index]
		if _inventory.equip_from_backpack(_sel_index, InventoryManager.EquipSlot.CONSUMABLE):
			_sel_source = SelectionSource.EQUIPPED
			_sel_index = InventoryManager.EquipSlot.CONSUMABLE
			refresh_view()
			action_performed.emit("Equipped %s to belt." % item.display_name)
	_restore_valid_focus()


func _restore_valid_focus() -> void:
	if not visible:
		return
	if primary_button.visible and not primary_button.disabled:
		primary_button.grab_focus()
	else:
		close_button.grab_focus()
