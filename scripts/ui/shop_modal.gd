extends ColorRect
class_name ShopModal

signal shop_closed(summary_note: String)
signal transaction_completed(feedback_text: String)

enum ShopMode { BUY, SELL }

@onready var card_panel: PanelContainer = %ShopCard
@onready var title_label: Label = %ShopTitleLabel
@onready var discount_label: Label = %ShopDiscountLabel
@onready var gold_label: Label = %ShopGoldLabel
@onready var buy_tab_button: Button = %BuyTabButton
@onready var sell_tab_button: Button = %SellTabButton
@onready var list_scroll: ScrollContainer = %ListScroll
@onready var stock_list: VBoxContainer = %StockList
@onready var empty_list_label: Label = %EmptyListLabel
@onready var tooltip_panel: PanelContainer = %ShopTooltipPanel
@onready var tip_title_label: Label = %TipTitleLabel
@onready var tip_stats_label: Label = %TipStatsLabel
@onready var tip_desc_label: Label = %TipDescLabel
@onready var feedback_label: Label = %ShopFeedbackLabel
@onready var action_button: Button = %ActionButton
@onready var restock_button: Button = %RestockButton
@onready var leave_button: Button = %LeaveButton

var _shop_manager: ShopManager = null
var _player: CombatantState = null
var _inventory: InventoryManager = null
var _relic_manager: RelicManager = null
var _prob_config: SlotProbabilityConfig = null

var mode: ShopMode = ShopMode.BUY
var selected_index: int = 0
var _pending_companion_confirm_index: int = -1
var _entry_buttons: Array[Button] = []
var _stock_grid: GridContainer = null
var _storefront_banner: PanelContainer = null
var _broker_bark_label: Label = null
var _favor_label: Label = null
var _last_action_note: String = "Visited the Wandering Broker."


func _ready() -> void:
	ModalBackdrop.attach(self, "res://assets/sprites/environment/treasure_shop_bg.png", 0.62)
	_apply_styles()
	if list_scroll != null:
		list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if empty_list_label != null:
		empty_list_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UIDesignSystem.configure_touch_scroll(list_scroll)
	if stock_list != null and stock_list.get_parent() == list_scroll:
		list_scroll.remove_child(stock_list)
		var pad := MarginContainer.new()
		pad.name = "StockPad"
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.add_theme_constant_override("margin_right", 14)
		pad.add_child(stock_list)
		list_scroll.add_child(pad)
	stock_list.mouse_filter = Control.MOUSE_FILTER_PASS
	buy_tab_button.pressed.connect(func() -> void: set_mode(ShopMode.BUY))
	sell_tab_button.pressed.connect(func() -> void: set_mode(ShopMode.SELL))
	action_button.pressed.connect(_on_action_pressed)
	restock_button.pressed.connect(_on_restock_pressed)
	leave_button.pressed.connect(close_shop)


func _apply_styles() -> void:
	# Carved warm dark-oak & riveted antique-brass merchant frame (matches UI Art Direction Sheet 1 Right)
	UIDesignSystem.style_cabinet_panel(card_panel, 10, 8)
	if card_panel != null:
		card_panel.custom_minimum_size = Vector2(336, 514)
	_ensure_storefront_banner()
	UIDesignSystem.style_recessed_box(tooltip_panel, UIPalette.BORDER_IRON_DARK, 10, 6)
	if tooltip_panel != null:
		tooltip_panel.custom_minimum_size = Vector2(0, 70)
	# Painted royal crimson & gold forked ribbon banner behind WANDERING BROKER title
	if title_label != null:
		title_label.custom_minimum_size = Vector2(0, 32)
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title_label.add_theme_color_override("font_color", Color("#FFF4D2"))
		title_label.add_theme_color_override("font_outline_color", Color("#3A0A12"))
		title_label.add_theme_constant_override("outline_size", 3)
		title_label.add_theme_stylebox_override("normal", UIDesignSystem.make_crimson_ribbon_box(24, 2))
	# Recessed dark-iron brass coin pill for Gold display
	gold_label.add_theme_color_override("font_color", Color("#FFD966"))
	UIDesignSystem.apply_number_font(gold_label, 11)
	gold_label.add_theme_stylebox_override(
		"normal",
		UIDesignSystem.make_9slice_box("res://assets/sprites/ui/frames/panel_recessed_well.png", 12.0, 12, 6)
	)
	discount_label.add_theme_color_override("font_color", Color("#9BE3A8"))
	UIDesignSystem.apply_number_font(discount_label, 10)
	tip_stats_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	UIDesignSystem.apply_number_font(tip_stats_label, 10)
	tip_desc_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	feedback_label.add_theme_color_override("font_color", Color("#D8C6A8"))
	UIDesignSystem.apply_number_font(sell_tab_button, 10)
	UIDesignSystem.apply_number_font(action_button, 10)
	UIDesignSystem.apply_number_font(restock_button, 10)
	UIDesignSystem.style_button(action_button, &"primary")
	UIDesignSystem.style_button(restock_button, &"stone")
	UIDesignSystem.style_button(leave_button, &"danger")
	for btn in [buy_tab_button, sell_tab_button, action_button, restock_button, leave_button]:
		UIDesignSystem.attach_press_feedback(btn)


func bind_systems(
	shop_mgr: ShopManager,
	player: CombatantState,
	inventory: InventoryManager,
	relic_mgr: RelicManager,
	prob_cfg: SlotProbabilityConfig
) -> void:
	_shop_manager = shop_mgr
	_player = player
	_inventory = inventory
	_relic_manager = relic_mgr
	_prob_config = prob_cfg


func open_shop(floor_num: int, shop_title: String = "Wandering Broker") -> void:
	if _shop_manager != null:
		_shop_manager.open_merchant_visit(floor_num, _inventory, _relic_manager, _prob_config)
	title_label.text = shop_title
	mode = ShopMode.BUY
	selected_index = 0
	_last_action_note = "Visited %s." % shop_title
	feedback_label.text = "Buy gear, relics, upgrades, or sell spare backpack items."
	_set_broker_bark("\"Finest wares on Floor %d, traveler...\"" % maxi(1, floor_num))
	visible = true
	refresh_view()
	UIMotion.pop_in(card_panel)
	if not _entry_buttons.is_empty():
		_entry_buttons[0].grab_focus()
	else:
		leave_button.grab_focus()


func close_shop() -> void:
	_pending_companion_confirm_index = -1
	if not visible:
		return
	visible = false
	shop_closed.emit(_last_action_note)


func set_mode(new_mode: ShopMode) -> void:
	mode = new_mode
	selected_index = 0
	_pending_companion_confirm_index = -1
	refresh_view()


func select_entry(idx: int) -> void:
	if idx != _pending_companion_confirm_index:
		_pending_companion_confirm_index = -1
	selected_index = idx
	_refresh_selection_visuals()
	_refresh_tooltip_and_actions()


func refresh_view() -> void:
	_pending_companion_confirm_index = -1
	var gold := _player.gold if _player != null else 0
	gold_label.text = "%dG" % gold

	var disc_pct := roundi(_shop_manager.get_discount_ratio() * 100.0) if _shop_manager != null else 0
	discount_label.visible = disc_pct > 0
	discount_label.text = "-%d%% Off" % disc_pct

	var bag_count := _inventory.backpack.size() if _inventory != null else 0
	sell_tab_button.text = "Sell Bag (%d)" % bag_count
	_style_mode_tab(buy_tab_button, mode == ShopMode.BUY)
	_style_mode_tab(sell_tab_button, mode == ShopMode.SELL)

	_rebuild_entry_buttons()
	_refresh_selection_visuals()
	_refresh_tooltip_and_actions()


func _style_mode_tab(btn: Button, is_active: bool) -> void:
	UIDesignSystem.style_button(btn, &"primary" if is_active else &"stone")


func _rebuild_entry_buttons() -> void:
	for child in stock_list.get_children():
		stock_list.remove_child(child)
		child.queue_free()
	_entry_buttons.clear()

	# 3-column grid of sculpted dark-iron item cards (icon on top, gold price underneath; full details in tooltip strip)
	_stock_grid = GridContainer.new()
	_stock_grid.name = "StockGrid3Col"
	_stock_grid.columns = 3
	_stock_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stock_grid.add_theme_constant_override("h_separation", 6)
	_stock_grid.add_theme_constant_override("v_separation", 6)
	stock_list.add_child(_stock_grid)

	if mode == ShopMode.BUY:
		var entries := _shop_manager.stock_entries if _shop_manager != null else []
		list_scroll.visible = not entries.is_empty()
		empty_list_label.visible = entries.is_empty()
		for idx in range(entries.size()):
			var entry: Dictionary = entries[idx]
			var is_sold := bool(entry.get("sold", false))
			var price := int(entry.get("price", 0))
			var is_deal := bool(entry.get("is_featured_deal", false)) and not is_sold
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(84, 72)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.focus_mode = Control.FOCUS_ALL
			btn.mouse_filter = Control.MOUSE_FILTER_PASS
			btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			btn.expand_icon = true
			btn.icon = _resolve_shop_entry_icon(entry)
			UIDesignSystem.apply_number_font(btn, 9)
			var tag := _build_card_micro_tag(entry)
			if is_sold:
				btn.text = "SOLD"
			elif is_deal:
				btn.text = "%s\n%dG (-25%%)" % [tag, price]
			else:
				btn.text = "%s\n%dG" % [tag, price]
			btn.clip_text = true
			if is_deal:
				var deal_badge := Label.new()
				deal_badge.name = "DealBadge"
				deal_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
				deal_badge.position = Vector2(4.0, 2.0)
				deal_badge.size = Vector2(36.0, 13.0)
				deal_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				UIDesignSystem.apply_number_font(deal_badge, 8)
				deal_badge.text = "HOT!"
				deal_badge.add_theme_color_override("font_color", Color("#FFF4D2"))
				var db_sb := StyleBoxFlat.new()
				db_sb.bg_color = Color("#B82538")
				db_sb.border_color = Color("#FFD966")
				db_sb.set_border_width_all(1)
				deal_badge.add_theme_stylebox_override("normal", db_sb)
				btn.add_child(deal_badge)
			var e_item := entry.get("item") as ItemData
			var e_rel := entry.get("relic") as RelicData
			var syn_badge := _format_entry_synergy_badge(entry)
			if e_item != null:
				btn.tooltip_text = e_item.format_full_tooltip()
			elif e_rel != null:
				btn.tooltip_text = e_rel.format_full_tooltip()
			else:
				btn.tooltip_text = String(entry.get("description", entry.get("title", "")))
			if not syn_badge.is_empty():
				btn.tooltip_text += "\nSynergy: " + syn_badge
			LongPressHint.attach(btn, Callable())
			var capture_idx := idx
			btn.pressed.connect(func() -> void: select_entry(capture_idx))
			_stock_grid.add_child(btn)
			_entry_buttons.append(btn)
	else:
		var bag := _inventory.backpack if _inventory != null else []
		list_scroll.visible = not bag.is_empty()
		empty_list_label.visible = bag.is_empty()
		for idx in range(bag.size()):
			var item := bag[idx]
			var sell_val := (
				_shop_manager.economy_config.compute_item_sell_price(item)
				if (_shop_manager != null and _shop_manager.economy_config != null)
				else maxi(4, item.gold_value / 2)
			)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(84, 70)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.focus_mode = Control.FOCUS_ALL
			btn.mouse_filter = Control.MOUSE_FILTER_PASS
			btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			btn.expand_icon = true
			btn.icon = item.icon
			UIDesignSystem.apply_number_font(btn, 10)
			btn.text = "+%dG" % sell_val
			btn.clip_text = true
			btn.tooltip_text = item.format_full_tooltip()
			LongPressHint.attach(btn, Callable())
			var capture_idx := idx
			btn.pressed.connect(func() -> void: select_entry(capture_idx))
			_stock_grid.add_child(btn)
			_entry_buttons.append(btn)

	if _entry_buttons.is_empty():
		selected_index = -1
	else:
		selected_index = clampi(selected_index, 0, _entry_buttons.size() - 1)
	UIDesignSystem.make_scroll_children_pass(list_scroll)


func _resolve_shop_entry_icon(entry: Dictionary) -> Texture2D:
	var kind := String(entry.get("kind", ""))
	if kind == "item":
		var it := entry.get("item") as ItemData
		if it != null and it.icon != null:
			return it.icon
		return UIDesignSystem.get_ui_icon(&"merchant")
	if kind == "relic":
		var rel := entry.get("relic") as RelicData
		if rel != null and rel.icon != null:
			return rel.icon
		return UIDesignSystem.get_ui_icon(&"upgrade")
	if kind == "service_banish_symbol" or kind == "forge_purge_skull":
		return UIDesignSystem.get_ui_icon(&"forge")
	if kind == "service_reel_tune" or kind == "service_symbol_upgrade" or kind == "service_weight":
		return UIDesignSystem.get_ui_icon(&"upgrade")
	if kind == "service_heal":
		return UIDesignSystem.get_ui_icon(&"heal")
	if kind == "service":
		var sid := String(entry.get("service_id", ""))
		if sid == "purge_skulls":
			return UIDesignSystem.get_ui_icon(&"forge")
		if sid == "heal":
			return UIDesignSystem.get_ui_icon(&"heal")
		return UIDesignSystem.get_ui_icon(&"upgrade")
	if kind == "upgrade":
		var uid := String(entry.get("upgrade_id", ""))
		if uid == "tri_line_prism":
			return UIDesignSystem.get_ui_icon(&"prism")
		return UIDesignSystem.get_ui_icon(&"merchant")
	return UIDesignSystem.get_ui_icon(&"merchant")


func _refresh_selection_visuals() -> void:
	for idx in range(_entry_buttons.size()):
		var btn := _entry_buttons[idx]
		var is_sel := idx == selected_index
		var is_sold := (
			mode == ShopMode.BUY
			and _shop_manager != null
			and idx < _shop_manager.stock_entries.size()
			and bool(_shop_manager.stock_entries[idx].get("sold", false))
		)
		if is_sel:
			var sel_box := UIDesignSystem.make_active_gold_socket_box(6, 5)
			btn.add_theme_stylebox_override("normal", sel_box)
			btn.add_theme_stylebox_override("hover", sel_box)
			btn.add_theme_color_override("font_color", Color("#FFF4D2"))
			btn.add_theme_color_override("font_focus_color", Color("#FFF4D2"))
			btn.add_theme_color_override("font_hover_color", Color("#FFF4D2"))
		elif is_sold:
			var sold_box := UIDesignSystem.make_9slice_box("res://assets/sprites/ui/frames/panel_recessed_well.png", 12.0, 6, 5, Color(0.62, 0.58, 0.56, 0.85))
			btn.add_theme_stylebox_override("normal", sold_box)
			btn.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
			btn.add_theme_color_override("font_focus_color", UIPalette.TEXT_MUTED)
		else:
			var rarity_border := UIPalette.BORDER_IRON_DARK
			var font_col := Color("#FFE28A")
			var gold := _player.gold if _player != null else 0
			var cant_afford := false
			if mode == ShopMode.BUY and _shop_manager != null and idx < _shop_manager.stock_entries.size():
				var ent: Dictionary = _shop_manager.stock_entries[idx]
				cant_afford = gold < int(ent.get("price", 0))
				var it := ent.get("item") as ItemData
				var rel := ent.get("relic") as RelicData
				if it != null and it.rarity >= ItemData.Rarity.UNCOMMON:
					rarity_border = it.get_rarity_color()
					font_col = it.get_rarity_color().lightened(0.25)
				elif rel != null:
					rarity_border = rel.get_rarity_color()
					font_col = rel.get_rarity_color().lightened(0.25)
			elif mode == ShopMode.SELL and _inventory != null and idx < _inventory.backpack.size():
				var b_it := _inventory.backpack[idx]
				if b_it != null and b_it.rarity >= ItemData.Rarity.UNCOMMON:
					rarity_border = b_it.get_rarity_color()
					font_col = b_it.get_rarity_color().lightened(0.25)
			if cant_afford:
				font_col = Color("#F28B82")
			# Dark-Oak Tavern Card textured with seamless dark oak planks
			var tint := rarity_border.lerp(Color.WHITE, 0.68) if rarity_border != UIPalette.BORDER_IRON_DARK else Color.WHITE
			var oak_norm := UIDesignSystem.make_9slice_box("res://assets/sprites/ui/frames/panel_cabinet_wood.png", 12.0, 6, 5, tint)
			var oak_hov := UIDesignSystem.make_9slice_box("res://assets/sprites/ui/frames/panel_cabinet_wood.png", 12.0, 6, 5, Color(1.18, 1.12, 1.02, 1.0))
			btn.add_theme_stylebox_override("normal", oak_norm)
			btn.add_theme_stylebox_override("hover", oak_hov)
			btn.add_theme_color_override("font_color", font_col)
			btn.add_theme_color_override("font_focus_color", font_col)


func _refresh_tooltip_and_actions() -> void:
	var gold := _player.gold if _player != null else 0
	var restock_cost := _shop_manager.get_restock_cost() if _shop_manager != null else 12
	var is_free_restock := _shop_manager != null and _shop_manager.free_restock_ready
	restock_button.visible = (mode == ShopMode.BUY)
	restock_button.text = "FREE Restock!" if is_free_restock else ("Restock (%dG)" % restock_cost)
	restock_button.disabled = gold < restock_cost
	UIDesignSystem.style_button(restock_button, &"emerald" if is_free_restock else &"stone")
	if _favor_label != null and _shop_manager != null:
		if _shop_manager.free_restock_ready:
			_favor_label.text = "★ BROKER'S FAVOR: FREE RESTOCK READY! ★"
			_favor_label.add_theme_color_override("font_color", Color("#6AE88A"))
		else:
			var pips := "◆ ◇" if _shop_manager.visit_buys >= 1 else "◇ ◇"
			_favor_label.text = "Favor %s  •  Buy %d more for FREE Restock" % [pips, maxi(1, 2 - _shop_manager.visit_buys)]
			_favor_label.add_theme_color_override("font_color", Color("#FFD966"))

	if mode == ShopMode.BUY:
		if _shop_manager == null or selected_index < 0 or selected_index >= _shop_manager.stock_entries.size():
			tip_title_label.text = "No stock selected"
			tip_stats_label.text = ""
			tip_desc_label.text = ""
			action_button.text = "Buy"
			action_button.disabled = true
			return

		var entry: Dictionary = _shop_manager.stock_entries[selected_index]
		var price := int(entry.get("price", 0))
		var is_sold := bool(entry.get("sold", false))
		tip_title_label.text = String(entry.get("title", "Item"))
		var stats_txt := String(entry.get("subtitle", ""))
		var shop_item := entry.get("item") as ItemData
		if shop_item != null and not shop_item.is_consumable() and _inventory != null:
			var diff_line := _format_shop_equip_diff(shop_item)
			if not diff_line.is_empty():
				stats_txt += "  |  " + diff_line
		var syn_badge := _format_entry_synergy_badge(entry)
		if not syn_badge.is_empty():
			stats_txt = (stats_txt + "  " + syn_badge) if not stats_txt.is_empty() else syn_badge
		tip_stats_label.text = stats_txt
		tip_desc_label.text = String(entry.get("description", ""))

		if is_sold:
			action_button.text = "Sold"
			action_button.disabled = true
			UIDesignSystem.style_button(action_button, &"primary")
		elif gold < price:
			action_button.text = "Need %dG" % price
			action_button.disabled = true
			UIDesignSystem.style_button(action_button, &"primary")
		elif _pending_companion_confirm_index == selected_index and _is_companion_replace_offer(selected_index):
			var refund := _shop_manager.get_companion_trade_in_refund(price)
			action_button.text = "Swap (+%dG)?" % refund
			action_button.disabled = false
			UIDesignSystem.style_button(action_button, &"danger")
		else:
			action_button.text = "Buy (%dG)" % price
			action_button.disabled = false
			UIDesignSystem.style_button(action_button, &"primary")
	else:
		UIDesignSystem.style_button(action_button, &"primary")
		if _inventory == null or selected_index < 0 or selected_index >= _inventory.backpack.size():
			tip_title_label.text = "Backpack Empty"
			tip_stats_label.text = ""
			tip_desc_label.text = "Switch to Buy Stock or Leave Shop to continue your run."
			action_button.text = "Sell"
			action_button.disabled = true
			return

		var item := _inventory.backpack[selected_index]
		var sell_val := _shop_manager.economy_config.compute_item_sell_price(item)
		tip_title_label.text = "[%s] %s" % [item.get_rarity_name(), item.display_name]
		tip_stats_label.text = item.format_stat_summary()
		tip_desc_label.text = item.description
		action_button.text = "Sell (+%dG)" % sell_val
		action_button.disabled = false


func _format_shop_equip_diff(shop_item: ItemData) -> String:
	if _inventory == null or shop_item == null:
		return ""
	var slot_idx := _inventory.resolve_target_slot_for_item(shop_item)
	if slot_idx < 0:
		return ""
	var cur := _inventory.get_equipped_item(slot_idx)
	if cur == null:
		return "New slot!"
	var diffs: PackedStringArray = []
	var d_atk := shop_item.bonus_attack - cur.bonus_attack
	if d_atk != 0:
		diffs.append("%+d Atk" % d_atk)
	var d_def := shop_item.bonus_defense - cur.bonus_defense
	if d_def != 0:
		diffs.append("%+d Def" % d_def)
	var d_hp := shop_item.bonus_max_hp - cur.bonus_max_hp
	if d_hp != 0:
		diffs.append("%+d HP" % d_hp)
	var d_heal := shop_item.bonus_heal_power - cur.bonus_heal_power
	if d_heal != 0:
		diffs.append("%+d Heal" % d_heal)
	var d_crit := roundi((shop_item.bonus_crit_chance - cur.bonus_crit_chance) * 100.0)
	if d_crit != 0:
		diffs.append("%+d%% Crit" % d_crit)
	return ("vs Eq: " + ", ".join(diffs)) if not diffs.is_empty() else "Same stats"


func _is_companion_replace_offer(idx: int) -> bool:
	if mode != ShopMode.BUY or _shop_manager == null or _player == null:
		return false
	if idx < 0 or idx >= _shop_manager.stock_entries.size():
		return false
	var entry: Dictionary = _shop_manager.stock_entries[idx]
	if bool(entry.get("sold", false)):
		return false
	if entry.get("kind", &"") != &"companion":
		return false
	var old_cid := _player.active_companion_id
	var new_cid := String(entry.get("companion_id", ""))
	return not old_cid.is_empty() and old_cid != new_cid


func _on_action_pressed() -> void:
	if _shop_manager == null:
		return
	if mode == ShopMode.BUY and _is_companion_replace_offer(selected_index):
		var entry: Dictionary = _shop_manager.stock_entries[selected_index]
		var price := int(entry.get("price", 0))
		if _player != null and _player.gold >= price and _pending_companion_confirm_index != selected_index:
			_pending_companion_confirm_index = selected_index
			var refund := _shop_manager.get_companion_trade_in_refund(price)
			var old_name := ShopManager.get_companion_display_name(_player.active_companion_id)
			feedback_label.text = "Tap again to replace %s (+%dG refund)" % [old_name, refund]
			feedback_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
			_set_broker_bark("\"Trade in %s for +%dG?\"" % [old_name, refund])
			_refresh_tooltip_and_actions()
			return
	_pending_companion_confirm_index = -1
	var res: Dictionary = {}
	if mode == ShopMode.BUY:
		res = _shop_manager.buy_stock_entry(
			selected_index, _player, _inventory, _relic_manager, _prob_config
		)
	else:
		res = _shop_manager.sell_backpack_item(selected_index, _player, _inventory)

	var msg := String(res.get("message", ""))
	feedback_label.text = msg
	if bool(res.get("ok", false)):
		_last_action_note = msg
		feedback_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
		_set_broker_bark("\"A shrewd bargain!\" " if mode == ShopMode.BUY else "\"I'll take that off your hands.\"")
		transaction_completed.emit(msg)
	else:
		feedback_label.add_theme_color_override("font_color", UIPalette.TEXT_HP)
		_set_broker_bark("\"Coin talks, traveler...\"")
	refresh_view()


func _on_restock_pressed() -> void:
	if _shop_manager == null:
		return
	var res := _shop_manager.restock_shop(_player, _inventory, _relic_manager, _prob_config)
	var msg := String(res.get("message", ""))
	feedback_label.text = msg
	if bool(res.get("ok", false)):
		_last_action_note = msg
		feedback_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
		_set_broker_bark("\"Fresh crates just arrived!\"")
		mode = ShopMode.BUY
		selected_index = 0
		transaction_completed.emit(msg)
	else:
		feedback_label.add_theme_color_override("font_color", UIPalette.TEXT_HP)
		_set_broker_bark("\"Not enough coin for a fresh crate.\"")
	refresh_view()


func _ensure_storefront_banner() -> void:
	if _storefront_banner != null or card_panel == null:
		return
	var main_vb := card_panel.get_child(0) as VBoxContainer if card_panel.get_child_count() > 0 else null
	if main_vb == null:
		return
	var tex := UIDesignSystem.get_kit_tex("shop_storefront_banner.png")
	if tex == null:
		return
	_storefront_banner = PanelContainer.new()
	_storefront_banner.name = "StorefrontBanner"
	_storefront_banner.custom_minimum_size = Vector2(0, 96)
	_storefront_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#120C18")
	sb.border_color = Color("#C99A44")
	sb.set_border_width_all(1)
	sb.set_content_margin_all(0)
	_storefront_banner.add_theme_stylebox_override("panel", sb)

	var tr := TextureRect.new()
	tr.name = "StorefrontArt"
	tr.texture = tex
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.custom_minimum_size = Vector2(0, 94)
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_storefront_banner.add_child(tr)

	_broker_bark_label = Label.new()
	_broker_bark_label.name = "BrokerBarkLabel"
	_broker_bark_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_broker_bark_label.offset_top = -18.0
	_broker_bark_label.offset_bottom = -2.0
	_broker_bark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_broker_bark_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIDesignSystem.apply_number_font(_broker_bark_label, 9)
	_broker_bark_label.add_theme_color_override("font_color", Color("#FFF3D0"))
	_broker_bark_label.add_theme_color_override("font_outline_color", Color("#180C10"))
	_broker_bark_label.add_theme_constant_override("outline_size", 2)
	_broker_bark_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_broker_bark_label.text = "\"Finest wares in the dungeon...\""
	tr.add_child(_broker_bark_label)

	main_vb.add_child(_storefront_banner)
	# Place storefront diorama right below header row (index 1), above Buy/Sell counter tabs
	main_vb.move_child(_storefront_banner, mini(1, main_vb.get_child_count() - 1))

	# Broker's Favor loyalty stamp bar right beneath the counter ledge
	_favor_label = Label.new()
	_favor_label.name = "BrokerFavorLabel"
	_favor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIDesignSystem.apply_number_font(_favor_label, 9)
	_favor_label.add_theme_color_override("font_color", Color("#FFD966"))
	_favor_label.add_theme_color_override("font_outline_color", Color("#140D12"))
	_favor_label.add_theme_constant_override("outline_size", 2)
	_favor_label.text = "Favor ◇ ◇  •  Buy 2 for FREE Restock"
	main_vb.add_child(_favor_label)
	main_vb.move_child(_favor_label, mini(2, main_vb.get_child_count() - 1))


func _build_card_micro_tag(entry: Dictionary) -> String:
	var kind: StringName = entry.get("kind", &"")
	if kind == &"item":
		var it := entry.get("item") as ItemData
		if it != null:
			if it.is_consumable():
				return "USE"
			if it.bonus_attack > 0:
				return "+%d Atk" % it.bonus_attack
			if it.bonus_defense > 0:
				return "+%d Def" % it.bonus_defense
			if it.bonus_max_hp > 0:
				return "+%d HP" % it.bonus_max_hp
			if it.bonus_crit_chance > 0.0:
				return "+%d%% Crit" % roundi(it.bonus_crit_chance * 100.0)
		return "GEAR"
	if kind == &"relic":
		var rel_badge := _format_entry_synergy_badge(entry)
		if not rel_badge.is_empty():
			return rel_badge
		return "RELIC"
	if kind == &"service_heal":
		return "HEAL"
	if kind == &"service_weight":
		return "TUNE"
	if kind == &"service_symbol_upgrade":
		return "UPG"
	if kind == &"service_banish_symbol":
		return "BANISH"
	if kind == &"service_reel_tune":
		return "R1 TUNE"
	return "PERK"


func _format_entry_synergy_badge(entry: Dictionary) -> String:
	if _relic_manager == null:
		return ""
	var tag_info: Dictionary = {}
	var kind: StringName = entry.get("kind", &"")
	if kind == &"item":
		var it := entry.get("item") as ItemData
		if it != null:
			tag_info = _relic_manager.get_synergy_tag_for_item(it)
	elif kind == &"relic":
		var rel := entry.get("relic") as RelicData
		if rel != null:
			tag_info = _relic_manager.get_synergy_tag_for_relic(rel.relic_id)
	if tag_info.is_empty():
		return ""
	var short_tag := String(tag_info.get("tag", ""))
	if short_tag.is_empty():
		return ""
	if bool(tag_info.get("active", false)):
		return "[%s ACTIVE!]" % short_tag
	return "[%s %d/%d]" % [short_tag, int(tag_info.get("current", 0)), int(tag_info.get("required", 2))]


func _set_broker_bark(line: String) -> void:
	if _broker_bark_label != null:
		_broker_bark_label.text = line
