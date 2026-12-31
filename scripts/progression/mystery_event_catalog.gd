class_name MysteryEventCatalog
extends RefCounted

# Self-contained Mystery (?) event builder & effect resolver split out of RewardGenerator (#11).


static func build_options(
	enc: EncounterNodeData,
	player: CombatantState,
	catalog: ItemCatalog,
	rng: RandomNumberGenerator,
	relic_mgr: RelicManager
) -> Array[Dictionary]:
	var f := maxi(1, enc.floor_number)
	var variant := enc.event_variant
	var use_rng := rng if rng != null else RewardGenerator.get_event_rng()

	match variant:
		&"devils_roulette":
			var hp_bet := maxi(6, roundi(float(player.max_hp) * 0.16)) if player != null else 8
			var gold_win := 45 + (f - 1) * 14
			var rare_item := catalog.roll_loot_item(use_rng, ItemData.Rarity.RARE, true, 6.0) if catalog != null else null
			var opts: Array[Dictionary] = [
				{
					"id": &"roulette_gold",
					"label": "Bet Red (-%d HP): 60%% win +%dG" % [hp_bet, gold_win],
					"kind": &"roulette_gamble",
					"hp_cost": hp_bet,
					"win_chance": 0.60,
					"gold_reward": gold_win,
					"cost": 0,
				},
			]
			if rare_item != null:
				opts.append({
					"id": &"roulette_item",
					"label": "Bet Black (-%d HP): 55%% win [%s] %s" % [hp_bet + 2, rare_item.get_rarity_name(), rare_item.display_name],
					"kind": &"roulette_gamble",
					"hp_cost": hp_bet + 2,
					"win_chance": 0.55,
					"item": rare_item,
					"cost": 0,
				})
			opts.append({
				"id": &"roulette_walk",
				"label": "Walk Away (+12 Gold)",
				"kind": &"gold",
				"amount": 12,
				"cost": 0,
			})
			return opts

		&"alchemist_cauldron":
			var pot := catalog.roll_consumable(use_rng, ItemData.Rarity.EPIC) if catalog != null else null
			var opts: Array[Dictionary] = []
			if pot != null:
				opts.append({
					"id": &"cauldron_bottle",
					"label": "Bottle Brew: [%s] %s" % [pot.get_rarity_name(), pot.display_name],
					"kind": &"item_drop",
					"item": pot,
					"cost": 0,
				})
			opts.append({
				"id": &"cauldron_gulp",
				"label": "Drink Straight (65%% +8 Max HP & +2 Atk, 35%% -8 HP)",
				"kind": &"cauldron_gulp",
				"cost": 0,
			})
			opts.append({
				"id": &"cauldron_skimmings",
				"label": "Skim Safe Tonic (Heal +18 HP)",
				"kind": &"heal",
				"amount": 18,
				"cost": 0,
			})
			return opts

		&"gilded_beggar":
			var gift_cost := 15 + (f - 1) * 5
			var big_cost := 30 + (f - 1) * 8
			var opts: Array[Dictionary] = [
				{
					"id": &"beggar_small",
					"label": "Donate %dG (+1 Luck, +4 Wild Wt, Heal +12 HP)" % gift_cost,
					"kind": &"beggar_blessing",
					"luck_gain": 1,
					"wild_wt": 4.0,
					"heal_amt": 12,
					"cost": gift_cost,
				},
			]
			var cand := RewardGenerator.pick_upgrade_candidate(player, use_rng)
			if not cand.is_empty():
				opts.append(RewardGenerator.make_symbol_upgrade_option(cand, "Generous Offering", big_cost))
			opts.append({
				"id": &"beggar_pass",
				"label": "Share Bread (Heal +10 HP & +6 Gold)",
				"kind": &"mystery_cashout",
				"amount": 6,
				"heal_amount": 10,
				"cost": 0,
			})
			return opts

		&"rune_forge":
			var opts: Array[Dictionary] = []
			var c1 := RewardGenerator.pick_upgrade_candidate(player, use_rng)
			if not c1.is_empty():
				opts.append(RewardGenerator.make_symbol_upgrade_option(c1, "Blood Inscribe", 0, 6))
				var c2 := RewardGenerator.pick_upgrade_candidate(player, use_rng, c1["symbol_id"])
				if not c2.is_empty():
					opts.append(RewardGenerator.make_symbol_upgrade_option(c2, "Gild Rune", 20 + (f - 1) * 5, 0))
			opts.append({
				"id": &"forge_leave",
				"label": "Gather Rune Dust (+14 Gold & -2 Skull Wt)",
				"kind": &"forge_dust",
				"amount": 14,
				"cost": 0,
			})
			return opts

		&"clockwork_smith":
			var opts: Array[Dictionary] = []
			if player != null:
				var cand := RewardGenerator.pick_upgrade_candidate(player, use_rng)
				if not cand.is_empty():
					opts.append(RewardGenerator.make_symbol_upgrade_option(cand, "Calibrate Drum", 16 + (f - 1) * 4, 0))
			var temper_cost := 14 + (f - 1) * 3
			opts.append({
				"id": &"smith_temper",
				"label": "Oil the Gears (+2 Attack & +1 Defense) [%dG]" % temper_cost,
				"kind": &"attack",
				"amount": 2,
				"def_amount": 1,
				"cost": temper_cost,
			})
			opts.append({
				"id": &"smith_scrap",
				"label": "Salvage Brass Cogs (+18 Gold)",
				"kind": &"gold",
				"amount": 18,
				"cost": 0,
			})
			return opts

		&"cursed_shrine":
			var opts: Array[Dictionary] = []
			if relic_mgr != null:
				var shrine_rel := relic_mgr.catalog.roll_unowned_relic(use_rng, relic_mgr.get_owned_relic_ids(), ItemData.Rarity.RARE)
				if shrine_rel != null:
					var tithe := 22 + (f - 1) * 6
					opts.append({
						"id": &"shrine_relic",
						"label": "Claim Offering (%dG): [%s] %s" % [tithe, shrine_rel.get_rarity_name(), shrine_rel.display_name],
						"kind": &"relic_drop",
						"relic": shrine_rel,
						"cost": tithe,
					})
			opts.append({
				"id": &"shrine_blood",
				"label": "Blood Pact (-8 Max HP for +3 Attack & -2 Skull Wt)",
				"kind": &"blood_altar",
				"amount": 3,
				"cost": 0,
			})
			opts.append({
				"id": &"shrine_rest",
				"label": "Pray in Silence (Heal +16 HP)",
				"kind": &"heal",
				"amount": 16,
				"cost": 0,
			})
			return opts

		&"cartographer":
			var chart_cost := 18 + (f - 1) * 5
			var opts: Array[Dictionary] = [
				{
					"id": &"cartographer_chart",
					"label": "Buy Full Floor Chart (%dG): Reveal entire floor & +1 Luck" % chart_cost,
					"kind": &"reveal_floor_map",
					"luck_gain": 1,
					"cost": chart_cost,
				},
			]
			var frag := catalog.get_item(&"map_fragment") if catalog != null else null
			if frag != null:
				opts.append({
					"id": &"cartographer_fragment",
					"label": "Take Torn Chart: [Common] Map Fragment (+1 Scout Row)",
					"kind": &"item_drop",
					"item": frag,
					"cost": 0,
				})
			opts.append({
				"id": &"cartographer_sketch",
				"label": "Sketch Safe Route (+10 Gold)",
				"kind": &"gold",
				"amount": 10,
				"cost": 0,
			})
			return opts

		&"hidden_vault":
			return [
				{
					"id": &"vault_enter",
					"label": "Enter Hidden Vault (3-Room Side Area -> Guaranteed Relic!)",
					"kind": &"enter_side_area",
					"cost": 0,
				},
				{
					"id": &"vault_threshold",
					"label": "Loot the Threshold (+15 Gold)",
					"kind": &"gold",
					"amount": 15,
					"cost": 0,
				},
				{
					"id": &"vault_rest",
					"label": "Catch Your Breath (Heal +14 HP)",
					"kind": &"heal",
					"amount": 14,
					"cost": 0,
				},
			]

		&"side_relic_sanctum":
			var opts: Array[Dictionary] = []
			if relic_mgr != null:
				var owned := relic_mgr.get_owned_relic_ids()
				var r1 := relic_mgr.catalog.roll_unowned_relic(use_rng, owned, ItemData.Rarity.UNCOMMON)
				if r1 != null:
					opts.append({
						"id": &"sanctum_relic_1",
						"label": "Claim Relic: [%s] %s" % [r1.get_rarity_name(), r1.display_name],
						"kind": &"relic_drop",
						"relic": r1,
						"cost": 0,
					})
					var owned2 := owned.duplicate()
					owned2.append(r1.relic_id)
					var r2 := relic_mgr.catalog.roll_unowned_relic(use_rng, owned2, ItemData.Rarity.RARE)
					if r2 != null:
						opts.append({
							"id": &"sanctum_relic_2",
							"label": "Claim Relic: [%s] %s" % [r2.get_rarity_name(), r2.display_name],
							"kind": &"relic_drop",
							"relic": r2,
							"cost": 0,
						})
			opts.append({
				"id": &"sanctum_gold",
				"label": "Vault Tribute (+45 Gold & Heal +16 HP)",
				"kind": &"mystery_cashout",
				"amount": 45,
				"heal_amount": 16,
				"cost": 0,
			})
			return opts

		_:
			var ante := maxi(10, roundi(float(player.gold) * 0.5)) if player != null else 10
			var opts: Array[Dictionary] = [
				{
					"id": &"mystery_high_low",
					"label": "High-Low Cards (%dG Ante: Win up to 65G, Bust -%d HP)" % [CasinoMinigameModal.ENTRY_FEE_GOLD, CasinoMinigameModal.BUST_HP_LOSS],
					"kind": &"high_low_cards",
					"cost": CasinoMinigameModal.ENTRY_FEE_GOLD,
				},
				{
					"id": &"mystery_cursed_anvil",
					"label": "Cursed Anvil (+3 Attack permanently, +2 Skull Wt)",
					"kind": &"cursed_anvil",
					"amount": 3,
					"cost": 0,
				},
				{
					"id": &"mystery_cashout",
					"label": "Safe Cashout (+16 Gold & Heal +8 HP)",
					"kind": &"mystery_cashout",
					"amount": 16,
					"cost": 0,
				},
			]
			if relic_mgr != null and rng != null:
				var gamble_rel := relic_mgr.catalog.roll_unowned_relic(rng, relic_mgr.get_owned_relic_ids(), ItemData.Rarity.RARE)
				if gamble_rel != null:
					opts.insert(0, {
						"id": &"mystery_bone_dealer",
						"label": "Bone Dealer Ante (%dG): [%s] %s" % [ante, gamble_rel.get_rarity_name(), gamble_rel.display_name],
						"kind": &"relic_drop",
						"relic": gamble_rel,
						"cost": ante,
					})
			return opts


static func apply_effect(
	kind: StringName,
	option: Dictionary,
	player: CombatantState,
	prob_config: SlotProbabilityConfig,
	inventory: InventoryManager,
	relic_mgr: RelicManager
) -> String:
	match kind:
		&"cursed_anvil":
			var anvil_atk := int(option.get("amount", 3))
			player.attack += anvil_atk
			if prob_config != null:
				prob_config.add_weight_modifier(&"skull", 2.0)
			return "Cursed Anvil: +%d Attack permanently (+2 Skull weight)." % anvil_atk
		&"mystery_cashout":
			var g_amt := int(option.get("amount", 16))
			player.add_gold(g_amt)
			var h_amt := player.heal(int(option.get("heal_amount", 8)))
			return "Safe Cashout: +%dG and healed +%d HP." % [g_amt, h_amt]
		&"roulette_gamble":
			var hp_bet := int(option.get("hp_cost", 8))
			var safe_dmg := mini(maxi(0, player.current_hp - 1), hp_bet)
			if safe_dmg > 0:
				player.apply_damage(safe_dmg, false, true)
			var chance := float(option.get("win_chance", 0.55))
			if RewardGenerator.get_event_rng().randf() < chance:
				var win_item := option.get("item") as ItemData
				if win_item != null and inventory != null:
					if inventory.add_item(win_item):
						return "Roulette WIN! Paid %d HP -> Claimed [%s] %s!" % [safe_dmg, win_item.get_rarity_name(), win_item.display_name]
					var win_salvage := RewardGenerator.compute_salvage_gold(win_item)
					player.add_gold(win_salvage)
					return "Roulette WIN! Backpack full -> +%dG." % win_salvage
				var win_gold := int(option.get("gold_reward", 45))
				player.add_gold(win_gold)
				return "Roulette WIN! Paid %d HP -> Won +%dG!" % [safe_dmg, win_gold]
			return "Roulette MISS! Lost %d HP to the House." % safe_dmg
		&"cauldron_gulp":
			if RewardGenerator.get_event_rng().randf() < 0.65:
				player.max_hp += 8
				player.hp_changed.emit(player.current_hp, player.max_hp)
				player.heal(8)
				player.attack += 2
				return "Cauldron surge! +8 Max HP & +2 Attack permanently!"
			var hurt := mini(maxi(0, player.current_hp - 1), 8)
			if hurt > 0:
				player.apply_damage(hurt, false, true)
			return "Bitter brew! Took %d HP recoil." % hurt
		&"beggar_blessing":
			var luck_g := int(option.get("luck_gain", 1))
			var w_wt := float(option.get("wild_wt", 4.0))
			var h_amt := int(option.get("heal_amt", 12))
			player.luck += luck_g
			if prob_config != null:
				prob_config.set_luck_points(player.luck)
				prob_config.add_weight_modifier(&"wild", w_wt)
			if relic_mgr != null:
				relic_mgr.notify_external_luck_or_stat_change()
			var healed := player.heal(h_amt)
			return "Beggar's Blessing! +%d Luck, +%.0f Wild Wt, +%d HP." % [luck_g, w_wt, healed]
		&"forge_dust":
			var dust_g := int(option.get("amount", 14))
			player.add_gold(dust_g)
			if prob_config != null:
				prob_config.add_weight_modifier(&"skull", -2.0)
			return "Gathered Rune Dust: +%dG and -2 Skull weight." % dust_g
		&"reveal_floor_map":
			var luck_add := int(option.get("luck_gain", 1))
			if luck_add > 0:
				player.luck += luck_add
				if prob_config != null:
					prob_config.set_luck_points(player.luck)
				if relic_mgr != null:
					relic_mgr.notify_external_luck_or_stat_change()
			return "Cartographer's Chart: Entire floor fog lifted (+%d Luck)!" % luck_add
	return ""
