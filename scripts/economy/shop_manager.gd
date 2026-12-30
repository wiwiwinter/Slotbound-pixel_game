class_name ShopManager
extends Node

signal shop_updated

const DEFAULT_ECONOMY_PATH := "res://resources/economy/default_economy.tres"

@export var economy_config: EconomyConfig

var rng := RandomNumberGenerator.new()
var current_floor: int = 1
var discount_level: int = 0
var extra_stock_slots: int = 0
var tri_line_unlocked: bool = false
var restocks_this_visit: int = 0
var visit_buys: int = 0
var free_restock_ready: bool = false
var stock_entries: Array[Dictionary] = []

var total_gold_spent: int = 0
var total_gold_earned_from_sales: int = 0
var items_bought_count: int = 0
var items_sold_count: int = 0


func _ready() -> void:
	if economy_config == null:
		economy_config = load(DEFAULT_ECONOMY_PATH) as EconomyConfig
	if economy_config == null:
		economy_config = EconomyConfig.new()
	rng.randomize()


func set_rng_seed(seed_value: int) -> void:
	rng.seed = seed_value


func reset_for_new_run() -> void:
	current_floor = 1
	discount_level = 0
	extra_stock_slots = 0
	tri_line_unlocked = false
	restocks_this_visit = 0
	visit_buys = 0
	free_restock_ready = false
	stock_entries.clear()
	total_gold_spent = 0
	total_gold_earned_from_sales = 0
	items_bought_count = 0
	items_sold_count = 0
	shop_updated.emit()


func get_discount_ratio() -> float:
	if economy_config == null:
		return 0.0
	return float(discount_level) * economy_config.discount_upgrade_step


func get_restock_cost() -> int:
	if free_restock_ready:
		return 0
	if economy_config == null:
		return 12
	return economy_config.compute_restock_price(restocks_this_visit, get_discount_ratio())


func open_merchant_visit(
	floor_num: int,
	inventory: InventoryManager,
	relic_manager: RelicManager
) -> Array[Dictionary]:
	current_floor = maxi(1, floor_num)
	restocks_this_visit = 0
	visit_buys = 0
	free_restock_ready = false
	return _roll_stock(inventory, relic_manager)


func _roll_stock(
	inventory: InventoryManager,
	relic_manager: RelicManager
) -> Array[Dictionary]:
	if economy_config == null:
		economy_config = load(DEFAULT_ECONOMY_PATH) as EconomyConfig
	stock_entries.clear()
	var disc := get_discount_ratio()

	# 1. Randomized equipment & consumables (2 base + extra_stock_slots)
	var item_slots := 2 + extra_stock_slots
	var picked_item_ids: Array[StringName] = []
	if inventory != null and inventory.catalog != null:
		for s_idx in range(item_slots):
			var min_rar := ItemData.Rarity.COMMON
			if current_floor >= 2 and s_idx == 0:
				min_rar = ItemData.Rarity.UNCOMMON
			var chosen := _roll_distinct_item(inventory.catalog, min_rar, picked_item_ids)
			if chosen != null:
				picked_item_ids.append(chosen.item_id)
				var price := economy_config.compute_item_buy_price(chosen, current_floor, disc)
				stock_entries.append({
					"kind": &"item",
					"item": chosen,
					"title": "[%s] %s" % [chosen.get_rarity_name(), chosen.display_name],
					"subtitle": chosen.format_stat_summary(),
					"description": chosen.description,
					"price": price,
					"sold": false,
				})

	# 2. One randomized unowned Relic
	if relic_manager != null and relic_manager.catalog != null:
		var rel := relic_manager.catalog.roll_unowned_relic(
			rng, relic_manager.get_owned_relic_ids(), ItemData.Rarity.COMMON
		)
		if rel != null:
			var rel_price := economy_config.compute_relic_buy_price(rel, current_floor, disc)
			stock_entries.append({
				"kind": &"relic",
				"relic": rel,
				"title": "[Relic] %s" % rel.display_name,
				"subtitle": "%s Passive Relic" % rel.get_rarity_name(),
				"description": rel.description,
				"price": rel_price,
				"sold": false,
			})

	# 3. One randomized Merchant Service or Symbol Forge (Field Surgery, Purge Skulls, Symbol Upgrade, or Reel Calibration)
	var svc_roll := rng.randf()
	if svc_roll < 0.28:
		var heal_cost := economy_config.compute_service_price(
			economy_config.heal_service_base_cost, current_floor, disc
		)
		stock_entries.append({
			"kind": &"service_heal",
			"amount": economy_config.heal_service_amount,
			"title": "[Service] Field Surgery",
			"subtitle": "Heal +%d HP immediately" % economy_config.heal_service_amount,
			"description": "Restore health before facing the deeper chambers of this floor.",
			"price": heal_cost,
			"sold": false,
		})
	elif svc_roll < 0.54:
		var purge_cost := economy_config.compute_service_price(18, current_floor, disc)
		stock_entries.append({
			"kind": &"forge_purge_skull",
			"amount": -4.0,
			"title": "[Forge] Purge Skulls",
			"subtitle": "-4 Skull hazard weight permanently this run",
			"description": "Carve Skull faces off the stone drums to sharply lower curse odds.",
			"price": purge_cost,
			"sold": false,
		})
	elif svc_roll < 0.78:
		var up_syms := [
			{"id": &"sword", "name": "Sword"},
			{"id": &"shield", "name": "Shield"},
			{"id": &"lightning", "name": "Lightning"},
			{"id": &"heart", "name": "Heart"},
			{"id": &"diamond", "name": "Diamond"},
		]
		var up_pick: Dictionary = up_syms[rng.randi_range(0, up_syms.size() - 1)]
		var up_cost := economy_config.compute_service_price(24, current_floor, disc)
		stock_entries.append({
			"kind": &"service_symbol_upgrade",
			"symbol_id": up_pick["id"],
			"symbol_name": up_pick["name"],
			"title": "[Forge] Upgrade %s" % up_pick["name"],
			"subtitle": "+25%% %s symbol power for this run" % up_pick["name"],
			"description": "Engrave golden runes onto %s to raise its level (up to Lv3)." % up_pick["name"],
			"price": up_cost,
			"sold": false,
		})
	else:
		var fav_syms := [
			{"id": &"sword", "name": "Sword"},
			{"id": &"shield", "name": "Shield"},
			{"id": &"lightning", "name": "Lightning"},
			{"id": &"diamond", "name": "Diamond"},
			{"id": &"heart", "name": "Heart"},
		]
		var sym_pick: Dictionary = fav_syms[rng.randi_range(0, fav_syms.size() - 1)]
		var wt_cost := economy_config.compute_service_price(
			economy_config.weight_service_base_cost, current_floor, disc
		)
		stock_entries.append({
			"kind": &"service_weight",
			"symbol_id": sym_pick["id"],
			"symbol_name": sym_pick["name"],
			"amount": economy_config.weight_service_amount,
			"title": "[Service] Tune %s Reel" % sym_pick["name"],
			"subtitle": "+%.0f %s reel weight" % [economy_config.weight_service_amount, sym_pick["name"]],
			"description": "Calibrate the slot drums to land %s more often for this run." % sym_pick["name"],
			"price": wt_cost,
			"sold": false,
		})

	# 4. One Merchant Upgrade (Discount Charter or Expanded Cart) if not maxed
	if discount_level < economy_config.max_discount_tiers:
		var upg_cost := economy_config.compute_service_price(
			economy_config.discount_upgrade_cost, current_floor, 0.0
		)
		stock_entries.append({
			"kind": &"upgrade_discount",
			"title": "[Upgrade] Broker's Charter",
			"subtitle": "-%d%% shop prices for this run" % roundi(economy_config.discount_upgrade_step * 100.0),
			"description": "Permanently lowers all merchant buy, service, and restock prices for this run.",
			"price": upg_cost,
			"sold": false,
		})
	elif extra_stock_slots < economy_config.max_extra_stock_slots:
		var cart_cost := economy_config.compute_service_price(
			economy_config.stock_upgrade_cost, current_floor, disc
		)
		stock_entries.append({
			"kind": &"upgrade_stock",
			"title": "[Upgrade] Expanded Cart",
			"subtitle": "+1 extra item in every shop",
			"description": "Merchants carry an extra piece of gear or consumable on every restock and floor.",
			"price": cart_cost,
			"sold": false,
		})
	elif not tri_line_unlocked:
		var tri_cost := economy_config.compute_service_price(38, current_floor, disc)
		stock_entries.append({
			"kind": &"upgrade_triline",
			"title": "[Upgrade] Tri-Line Prism",
			"subtitle": "Score Top & Bottom reel rows as bonus paylines",
			"description": "Unlocks secondary matches on the Top and Bottom rows for extra damage, Block, and Gold every spin.",
			"price": tri_cost,
			"sold": false,
		})

	# 5. Featured Deal of the Visit (-25% OFF on 1 item/relic to hook spending!)
	for entry in stock_entries:
		var k: StringName = entry.get("kind", &"")
		if k == &"item" or k == &"relic":
			var orig := int(entry.get("price", 0))
			if orig >= 8:
				entry["original_price"] = orig
				entry["price"] = maxi(4, roundi(float(orig) * 0.75))
				entry["is_featured_deal"] = true
			break

	shop_updated.emit()
	return stock_entries


func _roll_distinct_item(
	catalog: ItemCatalog,
	min_rarity: ItemData.Rarity,
	excluded_ids: Array[StringName]
) -> ItemData:
	for _attempt in range(12):
		var item := catalog.roll_loot_item(rng, min_rarity, true)
		if item != null and not excluded_ids.has(item.item_id):
			return item
	return catalog.roll_loot_item(rng, ItemData.Rarity.COMMON, true)


func buy_stock_entry(
	index: int,
	player: CombatantState,
	inventory: InventoryManager,
	relic_manager: RelicManager,
	prob_config: SlotProbabilityConfig
) -> Dictionary:
	if index < 0 or index >= stock_entries.size() or player == null:
		return {"ok": false, "message": "Invalid shop selection.", "cost": 0}
	var entry: Dictionary = stock_entries[index]
	if bool(entry.get("sold", false)):
		return {"ok": false, "message": "Already sold out.", "cost": 0}

	var price := int(entry.get("price", 0))
	if player.gold < price:
		return {"ok": false, "message": "Not enough Gold (%dG needed)." % price, "cost": 0}

	var kind: StringName = entry.get("kind", &"")
	if kind == &"item":
		var check_item := entry.get("item") as ItemData
		if check_item == null or inventory == null:
			return {"ok": false, "message": "Item unavailable.", "cost": 0}
		if inventory.backpack.size() >= inventory.max_backpack_size:
			return {"ok": false, "message": "Backpack full. Sell an item first.", "cost": 0}
	elif kind == &"relic":
		var check_rel := entry.get("relic") as RelicData
		if check_rel == null or relic_manager == null:
			return {"ok": false, "message": "Relic unavailable.", "cost": 0}
		if relic_manager.has_relic(check_rel.relic_id):
			return {"ok": false, "message": "Relic already owned.", "cost": 0}

	var msg := ""
	match kind:
		&"item":
			var item := entry.get("item") as ItemData
			if not inventory.add_item(item):
				return {"ok": false, "message": "Backpack full. Sell an item first.", "cost": 0}
			msg = "Bought %s for %dG." % [item.display_name, price]
		&"relic":
			var rel := entry.get("relic") as RelicData
			if not relic_manager.add_relic(rel):
				return {"ok": false, "message": "Relic already owned.", "cost": 0}
			msg = "Bound Relic %s for %dG." % [rel.display_name, price]
		&"service_heal":
			var healed := player.heal(int(entry.get("amount", 24)))
			msg = "Field Surgery restored +%d HP for %dG." % [healed, price]
		&"service_weight":
			var sid: StringName = entry.get("symbol_id", &"sword")
			var sname: String = String(entry.get("symbol_name", "Sword"))
			var amt := float(entry.get("amount", 5.0))
			if prob_config != null:
				prob_config.add_weight_modifier(sid, amt)
			msg = "Tuned %s reel (+%.0f wt) for %dG." % [sname, amt, price]
		&"service_symbol_upgrade":
			var up_sid: StringName = entry.get("symbol_id", &"sword")
			var up_sname: String = String(entry.get("symbol_name", "Sword"))
			var new_lv := player.upgrade_symbol(up_sid)
			if new_lv > 0:
				msg = "Forged %s to Lv%d (+%d%% power) for %dG!" % [up_sname, new_lv, roundi(float(new_lv - 1) * 25.0), price]
			else:
				if prob_config != null:
					prob_config.add_weight_modifier(up_sid, 6.0)
				msg = "%s already maxed -> +6 %s weight for %dG." % [up_sname, up_sname, price]
		&"upgrade_discount":
			discount_level = mini(economy_config.max_discount_tiers, discount_level + 1)
			_reprice_remaining_stock()
			msg = "Broker's Charter active! Prices reduced by %d%%." % roundi(get_discount_ratio() * 100.0)
		&"forge_purge_skull":
			var delta := float(entry.get("amount", -4.0))
			if prob_config != null:
				prob_config.add_weight_modifier(&"skull", delta)
			msg = "Symbol Forge purged Skulls (%.0f Skull wt) for %dG." % [delta, price]
		&"upgrade_triline":
			tri_line_unlocked = true
			msg = "Tri-Line Prism active! Top & Bottom reel rows now score bonus combos."
		&"upgrade_stock":
			extra_stock_slots = mini(economy_config.max_extra_stock_slots, extra_stock_slots + 1)
			msg = "Expanded Cart active! Future shops carry +%d item." % extra_stock_slots

	player.gold -= price
	player.gold_changed.emit(player.gold)
	total_gold_spent += price
	items_bought_count += 1
	visit_buys += 1
	if visit_buys >= 2 and not free_restock_ready:
		free_restock_ready = true
	entry["sold"] = true

	shop_updated.emit()
	return {"ok": true, "message": msg, "cost": price}


func _reprice_remaining_stock() -> void:
	var disc := get_discount_ratio()
	for entry in stock_entries:
		if bool(entry.get("sold", false)):
			continue
		var kind: StringName = entry.get("kind", &"")
		var base_p := int(entry.get("price", 0))
		if kind == &"item":
			base_p = economy_config.compute_item_buy_price(entry.get("item") as ItemData, current_floor, disc)
		elif kind == &"relic":
			base_p = economy_config.compute_relic_buy_price(entry.get("relic") as RelicData, current_floor, disc)
		elif kind == &"service_heal":
			base_p = economy_config.compute_service_price(economy_config.heal_service_base_cost, current_floor, disc)
		elif kind == &"service_weight":
			base_p = economy_config.compute_service_price(economy_config.weight_service_base_cost, current_floor, disc)
		elif kind == &"service_symbol_upgrade":
			base_p = economy_config.compute_service_price(24, current_floor, disc)
		if bool(entry.get("is_featured_deal", false)):
			entry["original_price"] = base_p
			entry["price"] = maxi(4, roundi(float(base_p) * 0.75))
		else:
			entry["price"] = base_p


func sell_backpack_item(
	backpack_index: int,
	player: CombatantState,
	inventory: InventoryManager
) -> Dictionary:
	if player == null or inventory == null:
		return {"ok": false, "message": "Cannot sell right now.", "earned": 0}
	if backpack_index < 0 or backpack_index >= inventory.backpack.size():
		return {"ok": false, "message": "Select a backpack item to sell.", "earned": 0}

	var item := inventory.backpack[backpack_index]
	var sell_price := economy_config.compute_item_sell_price(item)
	inventory.backpack.remove_at(backpack_index)
	inventory.inventory_changed.emit()

	player.add_gold(sell_price)
	total_gold_earned_from_sales += sell_price
	items_sold_count += 1
	shop_updated.emit()
	return {
		"ok": true,
		"message": "Sold %s for +%dG." % [item.display_name, sell_price],
		"earned": sell_price,
	}


func restock_shop(
	player: CombatantState,
	inventory: InventoryManager,
	relic_manager: RelicManager
) -> Dictionary:
	if player == null:
		return {"ok": false, "message": "No active hero.", "cost": 0}
	var cost := get_restock_cost()
	if player.gold < cost:
		return {"ok": false, "message": "Need %dG to restock." % cost, "cost": 0}

	var was_free := free_restock_ready
	if was_free:
		free_restock_ready = false
		visit_buys = 0
	player.gold -= cost
	player.gold_changed.emit(player.gold)
	total_gold_spent += cost
	restocks_this_visit += 1
	_roll_stock(inventory, relic_manager)
	var r_msg := "Broker's Favor! Free restock!" if was_free else ("Merchant restocked inventory (-%dG)." % cost)
	return {"ok": true, "message": r_msg, "cost": cost}
