extends "res://test/support/test_base.gd"


func run_tests() -> void:
	suite_name = "WAVE5 COMBAT, SHOP & BALANCE FIXES"
	var prob_cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	prob_cfg.reset_runtime_modifiers()
	var sym_wild := prob_cfg.get_symbol_by_id(&"wild")
	var sym_skull := prob_cfg.get_symbol_by_id(&"skull")
	var sym_sword := prob_cfg.get_symbol_by_id(&"sword")

	# 1. P5-1: Hourglass battle_start_block and Loaded Die reroll_grants_block survive until enemy attacks
	var bcc := BattleCombatController.new()
	var rm := RelicManager.new()
	root.add_child(bcc)
	root.add_child(rm)
	await process_frame
	bcc.bind_relic_manager(rm)
	bcc.bind_probability_config(prob_cfg)
	var hourglass := rm.catalog.get_relic(&"sanctuary_hourglass")
	var loaded_die := rm.catalog.get_relic(&"loaded_die")
	assert_true(hourglass != null and loaded_die != null, "Hourglass and Loaded Die relics must exist")
	rm.add_relic(hourglass)
	bcc.start_new_battle(false)
	assert_eq(bcc.player_state.block, hourglass.battle_start_block, "Hourglass must grant battle_start_block at battle start")
	bcc.notify_spin_started()
	assert_eq(bcc.player_state.block, hourglass.battle_start_block, "First spin must NOT wipe Hourglass battle_start_block before enemy attacks")

	# Loaded Die: Reroll adds block, next spin keeps that block through the enemy attack
	rm.add_relic(loaded_die)
	var hp_before := bcc.player_state.current_hp
	bcc.player_state.clear_block()
	var sword_spin := SlotComboEvaluator.evaluate_payline([sym_sword, sym_sword, sym_sword])
	bcc.resolve_reroll_spin(sword_spin)
	assert_true(bcc.player_state.block >= loaded_die.reroll_grants_block, "Reroll with Loaded Die must grant reroll_grants_block")
	bcc.notify_spin_started()
	assert_true(bcc.player_state.block >= loaded_die.reroll_grants_block, "Spin after Reroll must NOT wipe Loaded Die block")
	bcc.current_enemy_intent = {"kind": &"attack", "damage": 4, "hits": 1, "label": "Attack 4"}
	bcc.resolve_spin_turn(SlotComboEvaluator.evaluate_payline([sym_sword, sym_wild, sym_sword]))
	assert_eq(bcc.player_state.current_hp, hp_before, "4 Block from Loaded Die must absorb 4 enemy attack damage")
	record_evidence("P5-1 Block Persistence -> verified Hourglass and Loaded Die Block survive through enemy attack")

	# 2. P1-1 & P5-3: Wild Jackpot wager x1.5 + streak increment; Triple Skull resets streak & wager x1.5 self-damage
	var p1 := CombatantState.new(load("res://resources/combat/player_ironclad.tres") as CombatStatsData)
	var e1 := CombatantState.new(load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData)
	var e2 := CombatantState.new(load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var wild_normal := SlotComboEvaluator.evaluate_payline([sym_wild, sym_wild, sym_wild])
	wild_normal.wager_active = false
	var rep_norm := SlotCombatResolver.resolve_player_spin(wild_normal, p1, e1, rng, null)
	assert_eq(p1.win_streak, 1, "Wild Jackpot must increment win_streak")

	var p2 := CombatantState.new(load("res://resources/combat/player_ironclad.tres") as CombatStatsData)
	var wild_wager := SlotComboEvaluator.evaluate_payline([sym_wild, sym_wild, sym_wild])
	wild_wager.wager_active = true
	var rep_wag := SlotCombatResolver.resolve_player_spin(wild_wager, p2, e2, rng, null)
	assert_true(rep_wag.damage_to_enemy >= roundi(float(rep_norm.damage_to_enemy) * 1.45), "Wild Jackpot with Wager must deal ~1.5x damage")

	p1.win_streak = 2
	var skull_triple := SlotComboEvaluator.evaluate_payline([sym_skull, sym_skull, sym_skull])
	skull_triple.wager_active = true
	var rep_skull := SlotCombatResolver.resolve_player_spin(skull_triple, p1, e1, rng, null)
	assert_eq(p1.win_streak, 0, "Triple Skull must reset win_streak to 0")
	assert_eq(rep_skull.player_self_damage, 15, "Wagered Triple Skull must amplify self-damage to 15 (10 x 1.5)")
	record_evidence("P1-1 & P5-3 Resolver -> verified Wild Jackpot wager/streak and Triple Skull streak-reset + wager risk")

	# 3. P1-2: Shop refuses duplicate relic BEFORE deducting gold
	var shop := ShopManager.new()
	var inv := InventoryManager.new()
	root.add_child(shop)
	root.add_child(inv)
	await process_frame
	shop.stock_entries = [{
		"kind": &"relic",
		"relic": hourglass,
		"price": 30,
		"sold": false,
		"label": "Hourglass",
	}]
	p1.gold = 50
	var dup_res := shop.buy_stock_entry(0, p1, inv, rm, prob_cfg)
	assert_true(not bool(dup_res["ok"]), "Shop must refuse buying an already-owned relic")
	assert_eq(p1.gold, 50, "Refused duplicate relic must NOT deduct player gold")
	assert_true(not bool(shop.stock_entries[0]["sold"]), "Refused duplicate relic must NOT mark entry sold")
	record_evidence("P1-2 Shop Guard -> verified duplicate relic purchase refused with gold intact")

	# 4. P1-3: Full-backpack salvage equals EconomyConfig sell price (55%)
	var sample_item: ItemData = inv.catalog.get_item(&"rusted_broadsword")
	assert_true(sample_item != null, "Sample item rusted_broadsword must exist in catalog")
	assert_eq(
		RewardGenerator.compute_salvage_gold(sample_item),
		shop.economy_config.compute_item_sell_price(sample_item),
		"Full-backpack salvage gold must match 55% shop sell price"
	)
	record_evidence("P1-3 Salvage Parity -> verified salvage gold matches EconomyConfig sell price (55%)")

	# 5. P1-4: Reel weight floors & ceilings after 50 weight boosts / purges
	prob_cfg.reset_runtime_modifiers()
	for _i in range(50):
		prob_cfg.add_weight_modifier(&"wild", 5.0)
		prob_cfg.add_weight_modifier(&"skull", -5.0)
	assert_true(prob_cfg.get_effective_weight(sym_wild, -1) <= SlotProbabilityConfig.WILD_WEIGHT_CEILING + 0.01, "Wild weight must stay capped at WILD_WEIGHT_CEILING")
	assert_true(prob_cfg.get_effective_weight(sym_skull, -1) >= SlotProbabilityConfig.HAZARD_WEIGHT_FLOOR - 0.01, "Skull weight must stay at or above HAZARD_WEIGHT_FLOOR")
	prob_cfg.reset_runtime_modifiers()
	record_evidence("P1-4 Weight Caps -> verified Wild ceiling (<=18) and Skull floor (>=2) after 50 modifiers")

	# 6. P1-6: Calling _enter_encounter twice at Heat 3 does NOT compound HP scaling
	var pc := RunProgressionController.new()
	root.add_child(pc)
	await process_frame
	pc.heat_level = 3
	var node := pc.generator.build_encounter_of_type(EncounterNodeData.EncounterType.NORMAL, 1, 2, 8, rng)
	var base_hp := node.enemy_stats.max_hp
	pc._enter_encounter(node, p1)
	var hp_once := node.enemy_stats.max_hp
	pc._enter_encounter(node, p1)
	var hp_twice := node.enemy_stats.max_hp
	assert_eq(hp_once, hp_twice, "Calling _enter_encounter twice at Heat 3 must not compound HP scaling")
	assert_true(hp_once > base_hp, "Heat 3 must scale enemy HP above base")
	record_evidence("P1-6 Heat Scaling -> verified idempotent Heat 3 scaling (%d -> %d, not compounded)" % [base_hp, hp_twice])

	# 7. P5-2: Killing Boss with Ultimate routes through apply_ultimate and updates total_damage_dealt
	var lich := load("res://resources/combat/enemy_croupier_lich.tres") as CombatStatsData
	bcc.start_encounter_battle(lich)
	bcc.total_damage_dealt = 20
	bcc.enemy_state.current_hp = 5
	var ult_rep := CombatActionReport.new()
	var ult_hit := bcc.enemy_state.apply_damage(15, true, true)
	ult_rep.damage_to_enemy = int(ult_hit["incoming"])
	ult_rep.enemy_hp_lost = int(ult_hit["hp_lost"])
	var captured_summary: Array = []
	bcc.battle_ended.connect(func(_v: bool, s: Dictionary) -> void: captured_summary.append(s), CONNECT_ONE_SHOT)
	assert_true(bcc.apply_ultimate(ult_rep), "apply_ultimate must return true on killing blow")
	assert_eq(bcc.phase, BattleCombatController.BattlePhase.VICTORY, "Killing enemy via apply_ultimate must set VICTORY")
	assert_true(not captured_summary.is_empty() and int(captured_summary[0]["damage_dealt"]) == 25, "Battle summary must include prior + Ultimate damage (20 + 5 = 25)")
	record_evidence("P5-2 Ultimate Kill -> verified apply_ultimate updates cumulative damage and emits full summary")

	for n in [bcc, rm, shop, inv, pc]:
		n.queue_free()
	await process_frame
