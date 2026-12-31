extends ColorRect
class_name InventoryModal

signal closed
signal action_performed(feedback_text: String)

enum SelectionSource { NONE, EQUIPPED, BACKPACK, RELIC }

@onready var card_panel: PanelContainer = %InventoryCard
@onready var title_label: Label = %TitleLabel
@onready var bag_count_label: Label = %BagCountLabel
@onready var toggle_stats_button: Button = %ToggleStatsButton
@onready var toggle_relics_button: Button = %ToggleRelicsButton
@onready var equip_section_label: Label = %EquipSectionLabel
@onready var equipped_row: HBoxContainer = %EquippedRow
@onready var bag_section_label: Label = %BagSectionLabel
@onready var filter_row: HBoxContainer = %FilterRow
@onready var empty_bag_label: Label = %EmptyBagLabel
@onready var bag_scroll: ScrollContainer = %BagScroll
@onready var bag_grid: GridContainer = %BagGrid
@onready var stats_scroll: ScrollContainer = %StatsScroll
@onready var stats_vbox: VBoxContainer = %StatsVBox

@onready var tooltip_panel: PanelContainer = %TooltipPanel
@onready var tooltip_title_label: Label = %TooltipTitleLabel
@onready var tooltip_stats_label: Label = %TooltipStatsLabel
@onready var tooltip_desc_label: Label = %TooltipDescLabel

@onready var primary_button: Button = %PrimaryActionButton
@onready var secondary_button: Button = %SecondaryActionButton
@onready var close_button: Button = %CloseInventoryButton

var _inventory: InventoryManager = null
var _relic_manager: RelicManager = null
var _player_state: CombatantState = null
var _prob_config: SlotProbabilityConfig = null
var _progression: RunProgressionController = null
var _save_manager: SaveManager = null
var _equip_buttons: Array[Button] = []
var _bag_buttons: Array[Button] = []

var _sel_source: SelectionSource = SelectionSource.EQUIPPED
var _sel_index: int = 0
var _preferred_accessory_slot: int = -1
var _can_use_consumables: bool = true
var _showing_relics_tab: bool = false
var _showing_stats_tab: bool = false
var _active_category_filter: int = -1
var _filter_buttons: Dictionary = {}
var _filtered_bag_indices: Array[int] = []
var _bag_tab_button: Button = null
var _bag_tray_panel: PanelContainer = null


func _ready() -> void:
	ModalBackdrop.attach(self, "res://assets/sprites/environment/vault_arena_bg.png", 0.70)
	_setup_pack_ribbon_and_tabs()
	_apply_styles()
	if card_panel != null:
		card_panel.custom_minimum_size = Vector2(336, 540)
		card_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		card_panel.clip_contents = true
	if title_label != null:
		title_label.clip_text = true
		title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for wrap_lbl in [tooltip_title_label, tooltip_stats_label, tooltip_desc_label, bag_section_label, empty_bag_label]:
		if wrap_lbl != null:
			wrap_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			wrap_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			wrap_lbl.custom_minimum_size.x = 0.0
	# Place detail card directly under the equipped row (avoids empty gap at bottom).
	if tooltip_panel != null and equipped_row != null and tooltip_panel.get_parent() == equipped_row.get_parent():
		tooltip_panel.custom_minimum_size = Vector2(0, 82)
		tooltip_panel.clip_contents = true
		tooltip_panel.get_parent().move_child(tooltip_panel, equipped_row.get_index() + 1)
	UIDesignSystem.configure_touch_scroll(bag_scroll)
	if bag_scroll != null:
		bag_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if bag_scroll.get_parent() != null and _bag_tray_panel == null:
			var b_parent := bag_scroll.get_parent()
			var b_idx := bag_scroll.get_index()
			b_parent.remove_child(bag_scroll)
			_bag_tray_panel = PanelContainer.new()
			_bag_tray_panel.name = "PackGridTray"
			_bag_tray_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_bag_tray_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
			UIDesignSystem.style_grimoire_page(_bag_tray_panel, 8, 8)
			_bag_tray_panel.add_child(bag_scroll)
			b_parent.add_child(_bag_tray_panel)
			b_parent.move_child(_bag_tray_panel, b_idx)
	if empty_bag_label != null:
		empty_bag_label.size_flags_vertical = Control.SIZE_SHRINK_END
		empty_bag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if stats_scroll != null:
		stats_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UIDesignSystem.configure_touch_scroll(stats_scroll)
		if stats_vbox != null and stats_vbox.get_parent() == stats_scroll:
			stats_scroll.remove_child(stats_vbox)
			var spad := MarginContainer.new()
			spad.name = "StatsPad"
			spad.mouse_filter = Control.MOUSE_FILTER_PASS
			spad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			spad.add_theme_constant_override("margin_right", 14)
			spad.add_child(stats_vbox)
			stats_scroll.add_child(spad)
	bag_grid.columns = 4
	bag_grid.add_theme_constant_override("h_separation", 6)
	bag_grid.add_theme_constant_override("v_separation", 6)
	bag_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_setup_equip_buttons()
	_setup_filter_buttons()
	if _bag_tab_button != null:
		_bag_tab_button.pressed.connect(_on_bag_tab_pressed)
	if toggle_stats_button != null:
		toggle_stats_button.tooltip_text = ""
		toggle_stats_button.pressed.connect(_on_toggle_stats_pressed)
	toggle_relics_button.tooltip_text = ""
	toggle_relics_button.pressed.connect(_on_toggle_relics_pressed)
	primary_button.pressed.connect(_on_primary_pressed)
	secondary_button.pressed.connect(_on_secondary_pressed)
	close_button.pressed.connect(close_modal)


func _setup_pack_ribbon_and_tabs() -> void:
	if title_label == null or toggle_relics_button == null:
		return
	var header_row := title_label.get_parent() as HBoxContainer
	if header_row == null or header_row.get_parent() == null:
		return
	var card_vbox := header_row.get_parent()

	# Row 1: Full-width centered Crimson Ribbon ("Adventurer's Pack")
	header_row.remove_child(title_label)
	card_vbox.add_child(title_label)
	card_vbox.move_child(title_label, 0)

	# Row 2: Fixed 3-Tab Bar (Bag | Stats | Relics) — never jumps positions!
	header_row.name = "PackTabsRow"
	header_row.add_theme_constant_override("separation", 4)
	if bag_count_label != null:
		bag_count_label.visible = false

	_bag_tab_button = Button.new()
	_bag_tab_button.name = "BagTabButton"
	_bag_tab_button.custom_minimum_size = Vector2(44, 44)
	_bag_tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_tab_button.clip_text = true
	_bag_tab_button.text = "Bag 0/12"
	UIDesignSystem.apply_number_font(_bag_tab_button, 10)
	UIDesignSystem.attach_press_feedback(_bag_tab_button)
	header_row.add_child(_bag_tab_button)
	header_row.move_child(_bag_tab_button, 0)

	for tb in [toggle_stats_button, toggle_relics_button]:
		if tb != null:
			tb.custom_minimum_size = Vector2(44, 44)
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tb.clip_text = true
			UIDesignSystem.apply_number_font(tb, 10)


func _on_bag_tab_pressed() -> void:
	_showing_stats_tab = false
	_showing_relics_tab = false
	_sel_source = SelectionSource.EQUIPPED
	_sel_index = 0
	refresh_view()
	if _bag_tab_button != null:
		_bag_tab_button.grab_focus()


func _setup_filter_buttons() -> void:
	if filter_row == null:
		return
	for c in filter_row.get_children():
		c.queue_free()
	_filter_buttons.clear()
	var filters := [
		{"id": -1, "label": "All", "icon": &"", "tex": "", "tip": "All items"},
		{"id": ItemData.ItemCategory.WEAPON, "label": "", "icon": &"normal", "tex": "", "tip": "Weapons"},
		{"id": ItemData.ItemCategory.ARMOR, "label": "", "icon": &"", "tex": "res://assets/sprites/ui/icon_shield.png", "tip": "Armor"},
		{"id": ItemData.ItemCategory.ACCESSORY, "label": "", "icon": &"prism", "tex": "", "tip": "Accessories"},
		{"id": ItemData.ItemCategory.CONSUMABLE, "label": "", "icon": &"heal", "tex": "", "tip": "Consumables"},
	]
	for entry in filters:
		var fid := int(entry["id"])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 44)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 10)
		btn.text = String(entry["label"])
		btn.tooltip_text = String(entry["tip"])
		var tex_path: String = String(entry.get("tex", ""))
		var icon_id: StringName = entry["icon"]
		if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
			btn.icon = load(tex_path) as Texture2D
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		elif not icon_id.is_empty():
			btn.icon = UIDesignSystem.get_ui_icon(icon_id)
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	UIDesignSystem.style_cabinet_panel(card_panel, 10, 8)
	if title_label != null:
		title_label.custom_minimum_size = Vector2(0, 32)
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title_label.add_theme_color_override("font_color", Color("#FFF4D2"))
		title_label.add_theme_color_override("font_outline_color", Color("#3A0A12"))
		title_label.add_theme_constant_override("outline_size", 3)
		title_label.add_theme_stylebox_override("normal", UIDesignSystem.make_crimson_ribbon_box(20, 2))
	UIDesignSystem.style_recessed_box(tooltip_panel, UIPalette.BORDER_IRON_DARK, 12, 6)
	bag_count_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	UIDesignSystem.apply_number_font(bag_count_label, 11)
	tooltip_stats_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	UIDesignSystem.apply_number_font(tooltip_stats_label, 11)
	tooltip_desc_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	if _bag_tab_button != null:
		UIDesignSystem.style_button(_bag_tab_button, &"primary")
	if toggle_stats_button != null:
		UIDesignSystem.style_button(toggle_stats_button, &"stone")
	UIDesignSystem.apply_number_font(toggle_relics_button, 10)
	UIDesignSystem.style_button(toggle_relics_button, &"stone")
	UIDesignSystem.style_button(primary_button, &"primary")
	UIDesignSystem.style_button(secondary_button, &"amber")
	UIDesignSystem.style_button(close_button, &"danger")
	for btn in [_bag_tab_button, toggle_stats_button, toggle_relics_button, primary_button, secondary_button, close_button]:
		if btn != null:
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


func bind_stats_sources(
	player: CombatantState,
	prob_config: SlotProbabilityConfig,
	progression: RunProgressionController = null,
	save_manager: SaveManager = null
) -> void:
	_player_state = player
	_prob_config = prob_config
	_progression = progression
	_save_manager = save_manager


func open_stats_modal() -> void:
	open_modal(0, false, false, true)


func open_modal(
	focus_slot_idx: int = 0,
	allow_consumable_use: bool = true,
	open_relics: bool = false,
	open_stats: bool = false
) -> void:
	_showing_stats_tab = open_stats
	_showing_relics_tab = open_relics and not open_stats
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


func _on_toggle_stats_pressed() -> void:
	_showing_stats_tab = not _showing_stats_tab
	if _showing_stats_tab:
		_showing_relics_tab = false
	else:
		_sel_source = SelectionSource.EQUIPPED
		_sel_index = 0
	refresh_view()
	if toggle_stats_button != null:
		toggle_stats_button.grab_focus()


func _on_toggle_relics_pressed() -> void:
	_showing_stats_tab = false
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


func _make_empty_bag_socket() -> PanelContainer:
	var sock := PanelContainer.new()
	sock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sock.custom_minimum_size = Vector2(62, 50)
	sock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sock.add_theme_stylebox_override("panel", UIDesignSystem.make_9slice_box("res://assets/sprites/ui/frames/socket_stone_empty.png", 8.0, 4, 4))
	var dot := Label.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dot.add_theme_font_size_override("font_size", 10)
	dot.add_theme_color_override("font_color", Color("#4B4058"))
	dot.text = "·"
	sock.add_child(dot)
	return sock


func _make_locked_relic_pedestal(rel: RelicData) -> PanelContainer:
	var sock := PanelContainer.new()
	sock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sock.custom_minimum_size = Vector2(62, 50)
	sock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sock.add_theme_stylebox_override("panel", UIDesignSystem.make_9slice_box("res://assets/sprites/ui/frames/socket_stone_empty.png", 8.0, 6, 6))
	var ic := TextureRect.new()
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture = rel.icon if (rel != null and rel.icon != null) else UIDesignSystem.get_ui_icon(&"prism")
	ic.modulate = Color(0.10, 0.09, 0.14, 0.85)
	sock.add_child(ic)
	return sock


func refresh_view() -> void:
	if _inventory == null or _equip_buttons.is_empty():
		return

	var relic_count := _relic_manager.collected_relics.size() if _relic_manager != null else 0
	var total_relics := _relic_manager.catalog.get_all_relics().size() if (_relic_manager != null and _relic_manager.catalog != null) else 16
	bag_count_label.text = "Bag %d/%d" % [_inventory.backpack.size(), _inventory.max_backpack_size]

	# Keep the 3 fixed spatial tabs synced on every view
	if _bag_tab_button != null:
		_bag_tab_button.text = "Bag %d/%d" % [_inventory.backpack.size(), _inventory.max_backpack_size]
		UIDesignSystem.style_button(_bag_tab_button, &"primary" if (not _showing_stats_tab and not _showing_relics_tab) else &"stone")
	if toggle_stats_button != null:
		toggle_stats_button.text = "Stats"
		UIDesignSystem.style_button(toggle_stats_button, &"primary" if _showing_stats_tab else &"stone")
	toggle_relics_button.text = "Relics %d/%d" % [relic_count, total_relics]
	UIDesignSystem.style_button(toggle_relics_button, &"primary" if _showing_relics_tab else &"stone")

	for child in bag_grid.get_children():
		bag_grid.remove_child(child)
		child.free()
	_bag_buttons.clear()

	if _showing_stats_tab:
		title_label.text = "Hero Stats"
		equip_section_label.visible = false
		equipped_row.visible = false
		bag_section_label.visible = false
		if filter_row != null:
			filter_row.visible = false
		empty_bag_label.visible = false
		bag_scroll.visible = false
		if _bag_tray_panel != null:
			_bag_tray_panel.visible = false
		tooltip_panel.visible = false
		primary_button.visible = false
		secondary_button.visible = false
		if stats_scroll != null:
			stats_scroll.visible = true
			_rebuild_stats_panel()
			UIDesignSystem.make_scroll_children_pass(stats_scroll)
		return

	if stats_scroll != null:
		stats_scroll.visible = false
	if _bag_tray_panel != null:
		_bag_tray_panel.visible = true
	bag_section_label.visible = true
	tooltip_panel.visible = true

	if _showing_relics_tab:
		title_label.text = "Relic Vault (%d/%d)" % [relic_count, total_relics]
		equip_section_label.visible = false
		equipped_row.visible = false
		if filter_row != null:
			filter_row.visible = false
		bag_section_label.text = "Bound Artifacts (%d/%d):" % [relic_count, total_relics]

		empty_bag_label.visible = false
		bag_scroll.visible = true

		var owned_ids: Dictionary = {}
		if _relic_manager != null:
			for r_idx in range(_relic_manager.collected_relics.size()):
				var rel := _relic_manager.collected_relics[r_idx]
				owned_ids[rel.relic_id] = true
				var btn := Button.new()
				btn.name = "RelicBtn%d" % r_idx
				btn.custom_minimum_size = Vector2(62, 50)
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				btn.focus_mode = Control.FOCUS_ALL
				btn.mouse_filter = Control.MOUSE_FILTER_PASS
				btn.icon = rel.icon
				btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				btn.expand_icon = true
				btn.tooltip_text = rel.format_full_tooltip()
				LongPressHint.attach(btn, Callable())
				btn.pressed.connect(func() -> void: select_relic_item(r_idx))
				bag_grid.add_child(btn)
				_bag_buttons.append(btn)
			# Fill remaining pedestals with shadowed ??? silhouettes (eliminates empty brick void!)
			if _relic_manager.catalog != null:
				for all_rel in _relic_manager.catalog.get_all_relics():
					if not owned_ids.has(all_rel.relic_id):
						bag_grid.add_child(_make_locked_relic_pedestal(all_rel))

		_sel_source = SelectionSource.RELIC
		if _sel_index >= relic_count:
			_sel_index = maxi(0, relic_count - 1)
		_update_selection_visuals_and_tooltip()
		UIDesignSystem.make_scroll_children_pass(bag_scroll)
		return

	title_label.text = "Adventurer's Pack"
	equip_section_label.visible = true
	equipped_row.visible = true
	if filter_row != null:
		filter_row.visible = true
		for fid in _filter_buttons.keys():
			UIDesignSystem.style_button(_filter_buttons[fid], &"selected" if fid == _active_category_filter else &"stone")
	bag_section_label.text = "Backpack Slots (%d/%d):" % [_inventory.backpack.size(), _inventory.max_backpack_size]
	empty_bag_label.text = "No matching items in backpack." if _active_category_filter != -1 else "Win battles or open chests to fill your backpack."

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
		LongPressHint.attach(btn, Callable())

	_filtered_bag_indices.clear()
	for b_idx in range(_inventory.backpack.size()):
		var item := _inventory.backpack[b_idx]
		if _active_category_filter != -1 and int(item.category) != _active_category_filter:
			continue
		_filtered_bag_indices.append(b_idx)
		var btn := Button.new()
		btn.name = "BagItemBtn%d" % b_idx
		btn.custom_minimum_size = Vector2(62, 50)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		btn.icon = item.icon
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = true
		btn.tooltip_text = item.format_full_tooltip()
		LongPressHint.attach(btn, Callable())
		btn.pressed.connect(func() -> void: select_backpack_item(b_idx))
		bag_grid.add_child(btn)
		_bag_buttons.append(btn)

	# Pad with carved empty backpack sockets so the pack ALWAYS looks like a 12-slot RPG inventory!
	var target_slots := _inventory.max_backpack_size if _active_category_filter == -1 else maxi(8, _filtered_bag_indices.size())
	var empty_needed := maxi(0, target_slots - _filtered_bag_indices.size())
	for _s in range(empty_needed):
		bag_grid.add_child(_make_empty_bag_socket())

	empty_bag_label.visible = false
	bag_scroll.visible = true

	if _sel_source == SelectionSource.BACKPACK:
		if _inventory.backpack.is_empty():
			_sel_source = SelectionSource.EQUIPPED
			_sel_index = 0
		elif _sel_index >= _inventory.backpack.size():
			_sel_index = _inventory.backpack.size() - 1

	_update_selection_visuals_and_tooltip()
	UIDesignSystem.make_scroll_children_pass(bag_scroll)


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
	var delta_color := UIPalette.TEXT_GOLD
	if _sel_source == SelectionSource.BACKPACK and not item.is_consumable():
		var cmp := _format_comparison_delta(item)
		if not cmp.is_empty():
			stat_line += "  |  " + cmp
			var net := _compute_net_stat_delta(item)
			if net > 0:
				delta_color = Color("#6AE88A")
			elif net < 0:
				delta_color = Color("#FF6B7A")
	tooltip_stats_label.text = stat_line
	tooltip_stats_label.add_theme_color_override("font_color", delta_color)
	tooltip_desc_label.text = "%s  (%s)" % [item.description, location_note]


func _compute_net_stat_delta(item: ItemData) -> int:
	if _inventory == null or item == null:
		return 0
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
		return 1
	return (item.bonus_attack - eq.bonus_attack) + (item.bonus_defense - eq.bonus_defense) + (item.bonus_max_hp - eq.bonus_max_hp)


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
		var box := UIDesignSystem.make_active_gold_socket_box(4, 4)
		btn.add_theme_stylebox_override("normal", box)
		btn.add_theme_stylebox_override("hover", box)
		btn.add_theme_color_override("font_color", Color("#FFF4D2"))
		btn.add_theme_color_override("font_focus_color", Color("#FFF4D2"))
	elif item != null:
		var border := item.get_rarity_color() if item.rarity > ItemData.Rarity.COMMON else UIPalette.BORDER_IRON_DARK
		var tint := border.lerp(Color.WHITE, 0.50) if border != UIPalette.BORDER_IRON_DARK else Color.WHITE
		btn.add_theme_stylebox_override("normal", UIDesignSystem.make_socket_box(4, 4, tint))
		btn.add_theme_stylebox_override("hover", UIDesignSystem.make_socket_box(4, 4, Color(1.16, 1.12, 1.02, 1.0)))
		btn.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	else:
		btn.add_theme_stylebox_override("normal", UIDesignSystem.make_socket_box(4, 4, Color(0.86, 0.86, 0.92, 1.0)))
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


func _rebuild_stats_panel() -> void:
	if stats_vbox == null:
		return
	for child in stats_vbox.get_children():
		stats_vbox.remove_child(child)
		child.free()

	if _player_state == null:
		var fallback := Label.new()
		fallback.text = "Start a run to inspect Hero Stats."
		fallback.add_theme_font_size_override("font_size", 10)
		stats_vbox.add_child(fallback)
		return

	# 1. Hero Class Banner
	var cid := _save_manager.selected_class_id if _save_manager != null else "ironclad"
	var cdef := HeroClassData.get_class_def(cid)
	var accent := UIDesignSystem.get_class_accent(cid)
	var banner := PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_PASS
	UIDesignSystem.style_recessed_box(banner, accent, 8, 6)
	var bhbox := HBoxContainer.new()
	bhbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bhbox.add_theme_constant_override("separation", 8)
	banner.add_child(bhbox)

	var portrait_frame := PanelContainer.new()
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.custom_minimum_size = Vector2(44, 44)
	portrait_frame.add_theme_stylebox_override("panel", UIDesignSystem.make_active_gold_socket_box(4, 4))
	var portrait := TextureRect.new()
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.custom_minimum_size = Vector2(36, 36)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var sheet := HeroClassData.get_idle_sheet_texture(cid)
	if sheet != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(0, 0, sheet.get_width() / 4.0, sheet.get_height())
		portrait.texture = atlas
	portrait_frame.add_child(portrait)
	bhbox.add_child(portrait_frame)

	var binfo := VBoxContainer.new()
	binfo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	binfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	binfo.add_theme_constant_override("separation", 2)
	bhbox.add_child(binfo)

	var floor_txt := ""
	if _progression != null:
		floor_txt = "  |  Floor %d (%d/%d)" % [
			_progression.floor_number,
			_progression.stage_index,
			_progression.stages_per_floor,
		]
	var heat_lv := _save_manager.selected_heat_level if _save_manager != null else 0
	var heat_txt := ("  |  Heat %d" % heat_lv) if heat_lv > 0 else ""

	var cname := Label.new()
	cname.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cname.text = "%s%s%s" % [String(cdef.get("name", "Hero")), floor_txt, heat_txt]
	cname.add_theme_font_size_override("font_size", 11)
	cname.add_theme_color_override("font_color", accent)
	cname.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	binfo.add_child(cname)

	var cpassive := Label.new()
	cpassive.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cpassive.text = String(cdef.get("passive_desc", cdef.get("tagline", "")))
	cpassive.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	cpassive.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	cpassive.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	binfo.add_child(cpassive)
	stats_vbox.add_child(banner)

	# 2. Core Combat Stats Grid (2 columns)
	var grid := GridContainer.new()
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 5)
	stats_vbox.add_child(grid)

	var crit_pct := roundi(_player_state.crit_chance * 100.0)
	var bonus_crit_pct := roundi(_player_state.bonus_crit_chance * 100.0)
	var crit_turns := _player_state.bonus_crit_turns
	var crit_val := ("%d%% (+%d%% %dt)" % [crit_pct, bonus_crit_pct, crit_turns]) if (bonus_crit_pct > 0 and crit_turns > 0) else ("%d%%" % crit_pct)

	grid.add_child(_make_stat_tile("HP", "%d / %d" % [_player_state.current_hp, _player_state.max_hp], UIPalette.TEXT_HP))
	grid.add_child(_make_stat_tile("Attack", str(_player_state.attack), Color("#FF9B6B")))
	grid.add_child(_make_stat_tile("Defense", str(_player_state.defense), UIPalette.TEXT_MANA))
	grid.add_child(_make_stat_tile("Crit Chance", crit_val, UIPalette.TEXT_GOLD))
	grid.add_child(_make_stat_tile("Heal Power", str(_player_state.heal_power), Color("#85E09A")))
	grid.add_child(_make_stat_tile("Luck", "%d pts" % _player_state.luck, Color("#C278FF")))
	grid.add_child(_make_stat_tile("Block", str(_player_state.block), UIPalette.TEXT_MANA))
	grid.add_child(_make_stat_tile("Gold", "%d G" % _player_state.gold, UIPalette.TEXT_GOLD))

	# 3. Active Statuses & Synergies
	var status_box := PanelContainer.new()
	status_box.mouse_filter = Control.MOUSE_FILTER_PASS
	UIDesignSystem.style_recessed_box(status_box, UIPalette.BORDER_IRON_DARK, 8, 5)
	var svbox := VBoxContainer.new()
	svbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	svbox.add_theme_constant_override("separation", 2)
	status_box.add_child(svbox)

	var badges := _player_state.format_status_badges()
	var st_lbl := Label.new()
	st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	st_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st_lbl.text = "Statuses: %s" % (badges if not badges.is_empty() else "None active")
	st_lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD if not badges.is_empty() else UIPalette.TEXT_MUTED)
	svbox.add_child(st_lbl)

	var syn_txt := _relic_manager.format_synergies_summary() if _relic_manager != null else ""
	var syn_lbl := Label.new()
	syn_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	syn_lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	syn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	syn_lbl.text = syn_txt if not syn_txt.is_empty() else "Synergies: None active yet"
	syn_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MANA if not syn_txt.is_empty() else UIPalette.TEXT_MUTED)
	svbox.add_child(syn_lbl)

	var up_syms_txt := _player_state.format_symbol_levels()
	if not up_syms_txt.is_empty():
		var sym_lv_lbl := Label.new()
		sym_lv_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sym_lv_lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
		sym_lv_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sym_lv_lbl.text = "Upgraded Reels: " + up_syms_txt
		sym_lv_lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
		svbox.add_child(sym_lv_lbl)

	# Active Companion, Arcane Sigils, Symbol Enchants & Floor Biome (Pack A Tactical Clarity)
	var comp_names := {
		"ember_imp": "Ember Imp (+4 fire dmg on Bolt)",
		"shield_squire": "Shield Squire (+4 Blk / 2T)",
		"treasure_hound": "Treasure Hound (+20%G, +1 Scout)",
	}
	var comp_lbl := Label.new()
	comp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	comp_lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	comp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var comp_id := _player_state.active_companion_id
	comp_lbl.text = "Companion: %s" % (String(comp_names.get(comp_id, comp_id.capitalize())) if not comp_id.is_empty() else "None (Hire at Shop)")
	comp_lbl.add_theme_color_override("font_color", Color("#9BE3A8") if not comp_id.is_empty() else UIPalette.TEXT_MUTED)
	svbox.add_child(comp_lbl)

	if not _player_state.active_sigils.is_empty():
		var sig_names := {
			"midas_edge": "Midas Edge (+3G/Sword)",
			"blood_chalice": "Blood Chalice (5 dmg/Heart)",
			"exorcism_seal": "Exorcism Seal (-3 Skull wt)",
		}
		var sig_parts: PackedStringArray = []
		for sid in _player_state.active_sigils:
			sig_parts.append(String(sig_names.get(sid, sid.capitalize())))
		var sig_lbl := Label.new()
		sig_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sig_lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
		sig_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sig_lbl.text = "Arcane Sigils: " + ", ".join(sig_parts)
		sig_lbl.add_theme_color_override("font_color", Color("#C278FF"))
		svbox.add_child(sig_lbl)

	if not _player_state.symbol_enchants.is_empty():
		var ench_parts: PackedStringArray = []
		for sym_k in _player_state.symbol_enchants.keys():
			ench_parts.append("%s: %s" % [String(sym_k).capitalize(), String(_player_state.symbol_enchants[sym_k]).capitalize()])
		var ench_lbl := Label.new()
		ench_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ench_lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
		ench_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ench_lbl.text = "Reel Enchants: " + ", ".join(ench_parts)
		ench_lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
		svbox.add_child(ench_lbl)

	var cur_floor := _progression.floor_number if _progression != null else 1
	var biome_info := BiomeCatalog.get_biome(cur_floor)
	var biome_lbl := Label.new()
	biome_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	biome_lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	biome_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	biome_lbl.text = "Floor %d Biome: %s — %s" % [cur_floor, String(biome_info.get("name", "")), String(biome_info.get("rule_desc", ""))]
	biome_lbl.add_theme_color_override("font_color", Color("#FFD966"))
	svbox.add_child(biome_lbl)

	# Pack B: Unified Machine Inspector (Banished Symbols & Per-Reel Forging)
	if _prob_config != null:
		var ban_list: Variant = _prob_config.get("banished_symbols")
		if ban_list is Array and not (ban_list as Array).is_empty():
			var bnames: PackedStringArray = []
			for b in (ban_list as Array):
				bnames.append(String(b).capitalize())
			var ban_lbl := Label.new()
			ban_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ban_lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
			ban_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ban_lbl.text = "Banished Reels: " + ", ".join(bnames)
			ban_lbl.add_theme_color_override("font_color", UIPalette.TEXT_HP)
			svbox.add_child(ban_lbl)
		var rmods: Variant = _prob_config.get("player_per_reel_mods")
		if rmods is Array:
			var rparts: PackedStringArray = []
			for r_i in range((rmods as Array).size()):
				var rd: Variant = (rmods as Array)[r_i]
				if rd is Dictionary:
					for sk in (rd as Dictionary).keys():
						var mv := float((rd as Dictionary)[sk])
						if absf(mv) > 0.01:
							rparts.append("R%d +%d%% %s" % [r_i + 1, roundi(mv * 100.0), String(sk).capitalize()])
			if not rparts.is_empty():
				var rm_lbl := Label.new()
				rm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				rm_lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
				rm_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				rm_lbl.text = "Reel Tuning: " + ", ".join(rparts)
				rm_lbl.add_theme_color_override("font_color", Color("#7CC4FF"))
				svbox.add_child(rm_lbl)
	stats_vbox.add_child(status_box)

	# 4. Live Slot Machine Odds (all 9 symbols)
	if _prob_config != null:
		var odds_hdr := Label.new()
		odds_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		odds_hdr.text = "Live Slot Machine Odds:"
		odds_hdr.add_theme_font_size_override("font_size", 10)
		odds_hdr.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
		stats_vbox.add_child(odds_hdr)

		var odds_grid := GridContainer.new()
		odds_grid.mouse_filter = Control.MOUSE_FILTER_PASS
		odds_grid.columns = 3
		odds_grid.add_theme_constant_override("h_separation", 4)
		odds_grid.add_theme_constant_override("v_separation", 4)
		stats_vbox.add_child(odds_grid)

		for sym in _prob_config.symbols:
			if sym == null:
				continue
			var pct := _prob_config.get_probability_percent(sym.symbol_id)
			var boosted := _prob_config.get_effective_weight(sym) > sym.base_weight + 0.05
			var cell := PanelContainer.new()
			cell.mouse_filter = Control.MOUSE_FILTER_PASS
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UIDesignSystem.style_recessed_box(
				cell,
				UIPalette.FOCUS_GOLD if boosted else UIPalette.BORDER_IRON_DARK,
				4,
				3
			)
			var ch := HBoxContainer.new()
			ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ch.add_theme_constant_override("separation", 4)
			cell.add_child(ch)

			var ic := TextureRect.new()
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ic.custom_minimum_size = Vector2(16, 16)
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.texture = sym.icon
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ch.add_child(ic)

			var lbl := Label.new()
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UIDesignSystem.apply_number_font(lbl, 10)
			var short_name := "Bolt" if sym.symbol_id == &"lightning" else ("Gem" if sym.symbol_id == &"diamond" else sym.display_name)
			lbl.text = "%s\n%.0f%%%s" % [short_name, pct, "+" if boosted else ""]
			lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD if boosted else UIPalette.TEXT_PRIMARY)
			ch.add_child(lbl)
			odds_grid.add_child(cell)


func _make_stat_tile(caption: String, value_text: String, val_color: Color) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIDesignSystem.style_recessed_box(tile, UIPalette.BORDER_IRON_DARK, 7, 4)
	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 4)
	tile.add_child(hbox)

	var cap := Label.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap.text = caption
	cap.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	cap.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	hbox.add_child(cap)

	var val := Label.new()
	val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	val.text = value_text
	UIDesignSystem.apply_number_font(val, 10)
	val.add_theme_color_override("font_color", val_color)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hbox.add_child(val)
	return tile
