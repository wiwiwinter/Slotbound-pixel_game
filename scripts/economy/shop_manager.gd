class_name ShopManager
extends Node

signal shop_updated

const DEFAULT_ECONOMY_PATH := "res://resources/economy/default_economy.tres"

@export var economy_config: EconomyConfig

var rng := RandomNumberGenerator.new()
var current_floor: int = 1
var discount_level: int = 0
var extra_stock_slots: int = 0
var heat_price_multiplier: float = 1.0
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
	heat_price_multiplier = 1.0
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
	var base := 12 if economy_config == null else economy_config.compute_restock_price(restocks_this_visit, get_discount_ratio())
	if heat_price_multiplier > 1.0:
		return maxi(1, roundi(float(base) * heat_price_multiplier))
	return base


static func get_companion_display_name(companion_id: String) -> String:
	match companion_id:
		"ember_imp":
			return "Ember Imp"
		"shield_squire":
			return "Shield Squire"
		"treasure_hound":
			return "Treasure Hound"
		_:
			return companion_id.replace("_", " ").capitalize() if not companion_id.is_empty() else "Companion"


func get_companion_trade_in_refund(offer_price: int = 0) -> int:
	var ref_price := offer_price
	if ref_price <= 0 and economy_config != null:
		ref_price = economy_config.compute_service_price(35, current_floor, get_discount_ratio())
	if ref_price <= 0:
		ref_price = 35
	return maxi(1, roundi(float(ref_price) * 0.5))


func open_merchant_visit(
	floor_num: int,
	inventory: InventoryManager,
	relic_manager: RelicManager,
	prob_config: SlotProbabilityConfig = null
) -> Array[Dictionary]:
	current_floor = maxi(1, floor_num)
	restocks_this_visit = 0
	visit_buys = 0
	free_restock_ready = false
	return _roll_stock(inventory, relic_manager, prob_config)


func _roll_stock(
	inventory: InventoryManager,
	relic_manager: RelicManager,
	prob_config: SlotProbabilityConfig = null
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

	# 3b. Symbol Banish or Per-Reel Forge Offer (when supported by SlotProbabilityConfig)
	var effective_prob_cfg := prob_config
	if effective_prob_cfg == null and relic_manager != null:
		effective_prob_cfg = relic_manager.get("_prob_config") as SlotProbabilityConfig
	if effective_prob_cfg != null:
		var can_banish := false
		var banished_list: Array = []
		if effective_prob_cfg.has_method("banish_symbol"):
			var raw_banished: Variant = effective_prob_cfg.get("banished_symbols")
			if raw_banished is Array:
				banished_list = raw_banished as Array
				can_banish = banished_list.size() < 2
			else:
				can_banish = true
		var banish_candidates: Array[Dictionary] = []
		if can_banish:
			var banish_pool := [
				{"id": &"heart", "name": "Heart"},
				{"id": &"shield", "name": "Shield"},
				{"id": &"gold", "name": "Gold"},
				{"id": &"potion", "name": "Potion"},
			]
			for entry_b in banish_pool:
				var bid: StringName = entry_b["id"]
				if not banished_list.has(bid) and not banished_list.has(String(bid)):
					banish_candidates.append(entry_b)
			can_banish = not banish_candidates.is_empty()
		var can_reel_tune := effective_prob_cfg.has_method("add_per_reel_modifier")
		if can_banish or can_reel_tune:
			var offer_banish := can_banish and (not can_reel_tune or rng.randf() < 0.50)
			if offer_banish:
				var b_pick: Dictionary = banish_candidates[rng.randi_range(0, banish_candidates.size() - 1)]
				var b_cost := economy_config.compute_service_price(32, current_floor, disc)
				stock_entries.append({
					"kind": &"service_banish_symbol",
					"symbol_id": b_pick["id"],
					"symbol_name": b_pick["name"],
					"title": "Banish %s" % b_pick["name"],
					"subtitle": "Remove from reels",
					"description": "Permanently banishes %s from all reels this run (max 2)." % b_pick["name"],
					"price": b_cost,
					"sold": false,
				})
			elif can_reel_tune:
				var tune_pool := [
					{"id": &"sword", "name": "Sword"},
					{"id": &"lightning", "name": "Lightning"},
					{"id": &"shield", "name": "Shield"},
					{"id": &"diamond", "name": "Diamond"},
				]
				var t_pick: Dictionary = tune_pool[rng.randi_range(0, tune_pool.size() - 1)]
				var t_cost := economy_config.compute_service_price(24, current_floor, disc)
				stock_entries.append({
					"kind": &"service_reel_tune",
					"symbol_id": t_pick["id"],
					"symbol_name": t_pick["name"],
					"reel_index": 0,
					"bonus": 0.40,
					"title": "Tune R1: %s" % t_pick["name"],
					"subtitle": "+40% on Reel 1",
					"description": "Boosts %s odds by +40%% on Reel 1 for easier Holds." % t_pick["name"],
					"price": t_cost,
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
			"subtitle": "Unlock Top/Bot rows + Diagonals, X-Cross & Flushes",
			"description": "Expands your center-row machine to also score Top & Bottom rows, Diagonals, X-Cross, Column Flushes, and 4-Corners every spin!",
			"price": tri_cost,
			"sold": false,
		})

	# 4b. Milestone 5 & 6: Camp Companion Hire OR Arcane Sigil Scroll (alternating RPG specialty!)
	if rng.randf() < 0.50:
		var comps := [
			{"id": "ember_imp", "name": "Ember Imp", "sub": "+4 fire dmg on Lightning", "desc": "Recruit an Ember Imp ally that stands beside you and adds +4 piercing fire damage whenever Lightning lands."},
			{"id": "shield_squire", "name": "Shield Squire", "sub": "+4 Block every 2nd turn", "desc": "Recruit a Shield Squire ally who automatically fortifies you for +4 Block every 2nd combat turn."},
			{"id": "treasure_hound", "name": "Treasure Hound", "sub": "+20% Gold & +1 Map Scout", "desc": "Recruit a Treasure Hound ally that boosts battle Gold by +20% and expands map scouting radius by +1."},
		]
		var cpick: Dictionary = comps[rng.randi_range(0, comps.size() - 1)]
		var comp_cost := economy_config.compute_service_price(35, current_floor, disc)
		stock_entries.append({
			"kind": &"companion",
			"companion_id": String(cpick["id"]),
			"title": "[Ally] %s" % String(cpick["name"]),
			"subtitle": String(cpick["sub"]),
			"description": String(cpick["desc"]),
			"price": comp_cost,
			"sold": false,
		})
	else:
		var sigils := [
			{"id": "midas_edge", "name": "Midas Edge Sigil", "sub": "Swords grant +3G each", "desc": "Permanent run sigil: every Sword symbol on the center payline also earns +3 Gold."},
			{"id": "blood_chalice", "name": "Blood Chalice Sigil", "sub": "Hearts deal 5 piercing dmg", "desc": "Permanent run sigil: every Heart symbol on the center payline also deals 5 piercing damage."},
			{"id": "exorcism_seal", "name": "Exorcism Seal", "sub": "-3 Skull weight permanently", "desc": "Permanent run sigil: banishes Skull omens (-3 Skull reel weight for the rest of the run)."},
		]
		var spick: Dictionary = sigils[rng.randi_range(0, sigils.size() - 1)]
		var sig_cost := economy_config.compute_service_price(30, current_floor, disc)
		stock_entries.append({
			"kind": &"sigil_scroll",
			"sigil_id": String(spick["id"]),
			"title": "[Sigil] %s" % String(spick["name"]),
			"subtitle": String(spick["sub"]),
			"description": String(spick["desc"]),
			"price": sig_cost,
			"sold": false,
		})

	if heat_price_multiplier > 1.0:
		for entry in stock_entries:
			var base_price := int(entry.get("price", 0))
			entry["price"] = maxi(1, roundi(float(base_price) * heat_price_multiplier))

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
		&"service_banish_symbol":
			var ban_sid: StringName = entry.get("symbol_id", &"heart")
			var ban_sname: String = String(entry.get("symbol_name", "Heart"))
			if prob_config != null and prob_config.has_method("banish_symbol"):
				prob_config.call("banish_symbol", ban_sid)
			msg = "Banished %s from all reels for %dG!" % [ban_sname, price]
		&"service_reel_tune":
			var rt_sid: StringName = entry.get("symbol_id", &"sword")
			var rt_sname: String = String(entry.get("symbol_name", "Sword"))
			if prob_config != null and prob_config.has_method("add_per_reel_modifier"):
				prob_config.call("add_per_reel_modifier", 0, rt_sid, 0.40)
			msg = "Tuned Reel 1: +40%% %s odds for %dG!" % [rt_sname, price]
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
			msg = "Tri-Line Prism active! Top/Bot rows & 3x3 Grid Patterns now score bonus combos."
		&"upgrade_stock":
			extra_stock_slots = mini(economy_config.max_extra_stock_slots, extra_stock_slots + 1)
			msg = "Expanded Cart active! Future shops carry +%d item." % extra_stock_slots
		&"companion":
			var cid := String(entry.get("companion_id", "ember_imp"))
			var old_cid := player.active_companion_id
			var new_name := String(entry.get("title", "Companion")).replace("[Ally] ", "")
			player.active_companion_id = cid
			if not old_cid.is_empty() and old_cid != cid:
				var refund := get_companion_trade_in_refund(price)
				player.gold += refund
				var old_name := get_companion_display_name(old_cid)
				msg = "Recruited %s! Replaced %s (+%dG trade-in)." % [new_name, old_name, refund]
			else:
				msg = "Recruited %s! They now fight beside you." % new_name
		&"sigil_scroll":
			var sid := String(entry.get("sigil_id", "midas_edge"))
			if not player.active_sigils.has(sid):
				player.active_sigils.append(sid)
			if sid == "exorcism_seal" and prob_config != null:
				prob_config.add_weight_modifier(&"skull", -3.0)
			msg = "Inscribed %s for this run!" % String(entry.get("title", "Sigil")).replace("[Sigil] ", "")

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
		elif kind == &"service_banish_symbol":
			base_p = economy_config.compute_service_price(32, current_floor, disc)
		elif kind == &"service_reel_tune":
			base_p = economy_config.compute_service_price(24, current_floor, disc)
		elif kind == &"forge_purge_skull":
			base_p = economy_config.compute_service_price(18, current_floor, disc)
		elif kind == &"upgrade_stock":
			base_p = economy_config.compute_service_price(economy_config.stock_upgrade_cost, current_floor, disc)
		elif kind == &"upgrade_triline":
			base_p = economy_config.compute_service_price(38, current_floor, disc)
		elif kind == &"companion":
			base_p = economy_config.compute_service_price(35, current_floor, disc)
		elif kind == &"sigil_scroll":
			base_p = economy_config.compute_service_price(30, current_floor, disc)
		if heat_price_multiplier > 1.0:
			base_p = maxi(1, roundi(float(base_p) * heat_price_multiplier))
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
	relic_manager: RelicManager,
	prob_config: SlotProbabilityConfig = null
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
	_roll_stock(inventory, relic_manager, prob_config)
	var r_msg := "Broker's Favor! Free restock!" if was_free else ("Merchant restocked inventory (-%dG)." % cost)
	return {"ok": true, "message": r_msg, "cost": cost}
