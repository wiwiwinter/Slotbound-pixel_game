extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("PHASE 8 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	_test_configurable_economy_pricing_and_rewards()
	_test_shop_manager_randomized_stock_and_upgrades()
	await _test_live_shop_modal_buy_sell_restock_and_leave()

	print("=== PHASE 8 SHOP & ECONOMY TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL PHASE 8 TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== PHASE 8 FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)


func _test_configurable_economy_pricing_and_rewards() -> void:
	var eco := load("res://resources/economy/default_economy.tres") as EconomyConfig
	_assert_cond(eco != null, "default_economy.tres must load as EconomyConfig")
	var cat := ItemCatalog.new()
	var item: ItemData = cat.get_all_items()[0]
	_assert_cond(item != null, "Expected at least 1 item in ItemCatalog")

	var f1_price := eco.compute_item_buy_price(item, 1, 0.0)
	var f2_price := eco.compute_item_buy_price(item, 2, 0.0)
	var disc_price := eco.compute_item_buy_price(item, 1, 0.15)
	var sell_price := eco.compute_item_sell_price(item)

	_assert_cond(f2_price > f1_price, "Floor 2 item buy price (%dG) must scale above Floor 1 (%dG)" % [f2_price, f1_price])
	_assert_cond(disc_price < f1_price, "15%% discount price (%dG) must be below full price (%dG)" % [disc_price, f1_price])
	_assert_cond(sell_price > 0 and sell_price < f1_price, "Sell price (%dG) must be positive and below buy price (%dG)" % [sell_price, f1_price])

	# Verify configurable combat bounty multiplier and markup tuning
	var custom_eco := eco.duplicate() as EconomyConfig
	custom_eco.combat_gold_multiplier = 1.5
	custom_eco.item_buy_markup = 2.0
	_assert_cond(custom_eco.compute_combat_bounty(20) == 30, "Custom combat_gold_multiplier=1.5 must scale 20G bounty to 30G")
	_assert_cond(custom_eco.compute_item_buy_price(item, 1, 0.0) > f1_price, "Higher item_buy_markup must raise buy price")
	evidence.append("EconomyConfig -> verified floor scaling (%dG -> %dG), 15%% discount (%dG), sell ratio (%dG), and configurable bounty/markup curves" % [f1_price, f2_price, disc_price, sell_price])


func _test_shop_manager_randomized_stock_and_upgrades() -> void:
	var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var player := CombatantState.new(p_stats)
	player.add_gold(250)

	var cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	cfg.reset_runtime_modifiers()
	var inv := InventoryManager.new()
	var rm := RelicManager.new()
	var sm := ShopManager.new()
	sm.economy_config = load("res://resources/economy/default_economy.tres") as EconomyConfig
	inv.bind_targets(player, cfg)
	rm.bind_targets(player, cfg, inv)

	# Verify randomized stock differs across seeds
	sm.set_rng_seed(101)
	var stock_a := sm.open_merchant_visit(1, inv, rm).duplicate(true)
	sm.set_rng_seed(909)
	var stock_b := sm.open_merchant_visit(1, inv, rm).duplicate(true)
	_assert_cond(stock_a.size() >= 4 and stock_b.size() >= 4, "Shop must generate items, relic, service, and upgrade stock")

	var differs := false
	for i in range(mini(stock_a.size(), stock_b.size())):
		if String(stock_a[i].get("title", "")) != String(stock_b[i].get("title", "")):
			differs = true
			break
	_assert_cond(differs, "Randomized shop inventories must vary across different RNG seeds")

	# Buy Broker's Charter upgrade (discount) and verify remaining prices drop
	var charter_idx := -1
	var first_item_idx := -1
	for i in range(sm.stock_entries.size()):
		if sm.stock_entries[i].get("kind") == &"upgrade_discount":
			charter_idx = i
		elif sm.stock_entries[i].get("kind") == &"item" and first_item_idx == -1:
			first_item_idx = i
	_assert_cond(charter_idx >= 0 and first_item_idx >= 0, "Shop stock must include item and Broker's Charter upgrade")

	var price_before := int(sm.stock_entries[first_item_idx]["price"])
	var upg_res := sm.buy_stock_entry(charter_idx, player, inv, rm, cfg)
	_assert_cond(bool(upg_res["ok"]) and sm.discount_level == 1, "Buying Broker's Charter must activate discount tier 1")
	var price_after := int(sm.stock_entries[first_item_idx]["price"])
	_assert_cond(price_after < price_before, "Broker's Charter must immediately reduce remaining stock prices (%dG -> %dG)" % [price_before, price_after])

	# Buy item, then sell it back from backpack
	var gold_before_buy := player.gold
	var buy_res := sm.buy_stock_entry(first_item_idx, player, inv, rm, cfg)
	_assert_cond(bool(buy_res["ok"]) and player.gold == gold_before_buy - price_after, "Buying item must deduct exact discounted price")
	_assert_cond(inv.backpack.size() == 1, "Purchased item must enter backpack")

	var sell_res := sm.sell_backpack_item(0, player, inv)
	_assert_cond(bool(sell_res["ok"]) and int(sell_res["earned"]) > 0 and inv.backpack.is_empty(), "Selling backpack item must remove item and award Gold")

	# Test restock cost escalation
	var restock_cost_1 := sm.get_restock_cost()
	var r_res := sm.restock_shop(player, inv, rm)
	var restock_cost_2 := sm.get_restock_cost()
	_assert_cond(bool(r_res["ok"]) and restock_cost_2 > restock_cost_1, "Restock must refresh inventory and escalate cost (%dG -> %dG)" % [restock_cost_1, restock_cost_2])

	cfg.reset_runtime_modifiers()
	sm.free()
	rm.free()
	inv.free()
	evidence.append("ShopManager -> verified randomized stock, Broker's Charter discount (%dG -> %dG), buy/sell Gold flow, and escalating restock (%dG -> %dG)" % [price_before, price_after, restock_cost_1, restock_cost_2])


func _test_live_shop_modal_buy_sell_restock_and_leave() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var pc := bs.progression_controller
	var shop := bs.shop_modal
	var player := bs.combat_controller.player_state
	player.add_gold(140)
	bs.shop_manager.set_rng_seed(808)

	# Trigger a live Merchant encounter through RunProgressionController
	var merch := pc.generator.build_encounter_of_type(
		EncounterNodeData.EncounterType.MERCHANT, 1, 4, 8, pc.rng
	)
	pc._enter_encounter(merch, player)
	await process_frame

	_assert_cond(shop.visible, "Entering MERCHANT encounter must open ShopModal")
	_assert_cond(shop.gold_label.text == "140G", "ShopModal must display live player Gold (140G)")
	var vp := bs.get_viewport_rect().size
	var card_rect := shop.card_panel.get_global_rect()
	_assert_cond(card_rect.end.x <= vp.x + 1.0 and card_rect.end.y <= vp.y + 1.0, "ShopCard must fit cleanly within 360x640 portrait viewport")
	_assert_cond(shop.action_button.size.y >= 44.0 and shop.restock_button.size.y >= 44.0 and shop.leave_button.size.y >= 44.0, "Shop action buttons must meet >=44px mobile touch height")

	# Buy first item via UI
	shop.select_entry(0)
	var gold_pre := player.gold
	shop.action_button.pressed.emit()
	await process_frame
	_assert_cond(player.gold < gold_pre and bs.inventory_manager.backpack.size() >= 1, "Buying item in ShopModal must spend Gold and add item to backpack")
	_assert_cond(bs.top_hud.gold_label.text == str(player.gold), "TopHud Gold must sync immediately after shop purchase")

	# Switch to Sell tab and sell the purchased item
	shop.sell_tab_button.pressed.emit()
	await process_frame
	var gold_before_sell := player.gold
	var bag_before_sell := bs.inventory_manager.backpack.size()
	shop.action_button.pressed.emit()
	await process_frame
	_assert_cond(player.gold > gold_before_sell and bs.inventory_manager.backpack.size() == bag_before_sell - 1, "Selling item in ShopModal must earn Gold and reduce backpack count by 1")

	# Restock via UI
	var gold_before_restock := player.gold
	shop.restock_button.pressed.emit()
	await process_frame
	_assert_cond(player.gold < gold_before_restock, "Restock button must deduct restock cost and refresh stock")

	# Leave Shop and verify progression advances to PATH_SELECTION
	shop.leave_button.pressed.emit()
	await process_frame
	_assert_cond(not shop.visible and pc.step == RunProgressionController.RunStep.PATH_SELECTION, "Leaving ShopModal must close shop and advance run to PATH_SELECTION")

	bs.slot_machine_panel.probability_config.reset_runtime_modifiers()
	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Live ShopModal UI -> verified 360x640 bounds, >=44px buttons, Buy, Sell Bag, Restock, TopHud Gold sync, and Leave Shop progression")
