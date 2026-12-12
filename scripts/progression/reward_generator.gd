class_name RewardGenerator
extends RefCounted


static func generate_combat_rewards(
	enc_type: EncounterNodeData.EncounterType,
	floor_num: int,
	rng: RandomNumberGenerator,
	count: int = 3,
	catalog: ItemCatalog = null,
	relic_mgr: RelicManager = null,
	defeated_enemy: CombatStatsData = null
) -> Array[Dictionary]:
	var tier_bonus := 0
	if enc_type == EncounterNodeData.EncounterType.ELITE:
		tier_bonus = 1
	elif enc_type == EncounterNodeData.EncounterType.BOSS:
		tier_bonus = 2

	var floor_step := maxi(0, floor_num - 1)
	var atk_gain := 1 + tier_bonus + (floor_step / 2)
	var def_gain := 1 + tier_bonus + (floor_step / 2)
	var max_hp_gain := 6 + tier_bonus * 4 + floor_step * 2
	var heal_gain := 14 + tier_bonus * 6 + floor_step * 3
	var crit_gain := 0.04 + float(tier_bonus) * 0.02
	var gold_gain := 15 + tier_bonus * 12 + floor_step * 5
	var weight_gain := 4.0 + float(tier_bonus) * 2.0

	var fav_symbols := [
		{"id": &"sword", "name": "Sword"},
		{"id": &"lightning", "name": "Lightning"},
		{"id": &"diamond", "name": "Diamond"},
		{"id": &"shield", "name": "Shield"},
		{"id": &"heart", "name": "Heart"},
		{"id": &"potion", "name": "Potion"},
		{"id": &"gold", "name": "Gold"},
	]
	var sym_pick: Dictionary = fav_symbols[rng.randi_range(0, fav_symbols.size() - 1)]
	if defeated_enemy != null and not defeated_enemy.preferred_reward_symbol.is_empty():
		for entry in fav_symbols:
			if entry["id"] == defeated_enemy.preferred_reward_symbol:
				sym_pick = entry
				break

	var pool: Array[Dictionary] = [
		{
			"id": &"atk_up",
			"label": "Battle Whetstone (+%d Attack)" % atk_gain,
			"kind": &"attack",
			"amount": atk_gain,
			"cost": 0,
		},
		{
			"id": &"def_up",
			"label": "Iron Plating (+%d Defense)" % def_gain,
			"kind": &"defense",
			"amount": def_gain,
			"cost": 0,
		},
		{
			"id": &"max_hp_up",
			"label": "Vitality Draught (+%d Max HP & Heal)" % max_hp_gain,
			"kind": &"max_hp",
			"amount": max_hp_gain,
			"cost": 0,
		},
		{
			"id": &"heal_now",
			"label": "Crimson Poultice (Heal +%d HP)" % heal_gain,
			"kind": &"heal",
			"amount": heal_gain,
			"cost": 0,
		},
		{
			"id": &"crit_up",
			"label": "Eagle Sigil (+%d%% Crit Chance)" % roundi(crit_gain * 100.0),
			"kind": &"crit",
			"amount": crit_gain,
			"cost": 0,
		},
		{
			"id": &"gold_cache",
			"label": "Plundered Satchel (+%d Gold)" % gold_gain,
			"kind": &"gold",
			"amount": gold_gain,
			"cost": 0,
		},
		{
			"id": &"reel_weight",
			"label": "Loaded Gear (+%.0f %s Reel Weight)" % [weight_gain, sym_pick["name"]],
			"kind": &"symbol_weight",
			"symbol_id": sym_pick["id"],
			"symbol_name": sym_pick["name"],
			"amount": weight_gain,
			"cost": 0,
		},
	]

	var selected: Array[Dictionary] = []
	if catalog != null and count >= 2:
		var min_rar := ItemData.Rarity.COMMON
		if enc_type == EncounterNodeData.EncounterType.ELITE:
			min_rar = ItemData.Rarity.UNCOMMON
		elif enc_type == EncounterNodeData.EncounterType.BOSS:
			min_rar = ItemData.Rarity.RARE
		var dropped: ItemData = null
		if defeated_enemy != null and not defeated_enemy.preferred_loot_ids.is_empty() and rng.randf() < 0.80:
			var pick_id := defeated_enemy.preferred_loot_ids[
				rng.randi_range(0, defeated_enemy.preferred_loot_ids.size() - 1)
			]
			dropped = catalog.get_item(pick_id)
		if dropped == null:
			dropped = catalog.roll_loot_item(rng, min_rar, true)
		if dropped != null:
			selected.append({
				"id": &"item_drop",
				"label": "Item: [%s] %s (%s)" % [
					dropped.get_rarity_name(),
					dropped.display_name,
					dropped.format_stat_summary(),
				],
				"kind": &"item_drop",
				"item": dropped,
				"cost": 0,
			})

	var target := mini(count, pool.size() + selected.size())
	if relic_mgr != null and selected.size() < target:
		var drop_chance := 0.25
		if defeated_enemy != null:
			drop_chance = defeated_enemy.relic_drop_chance
		elif enc_type == EncounterNodeData.EncounterType.ELITE or enc_type == EncounterNodeData.EncounterType.BOSS:
			drop_chance = 1.0
		var offer_relic := (
			enc_type == EncounterNodeData.EncounterType.ELITE
			or enc_type == EncounterNodeData.EncounterType.BOSS
			or rng.randf() < drop_chance
		)
		if offer_relic:
			var min_rel_rar := ItemData.Rarity.RARE if enc_type == EncounterNodeData.EncounterType.BOSS else ItemData.Rarity.UNCOMMON
			var rel := relic_mgr.catalog.roll_unowned_relic(rng, relic_mgr.get_owned_relic_ids(), min_rel_rar)
			if rel != null:
				selected.append({
					"id": &"relic_drop",
					"label": "Relic: [%s] %s" % [rel.get_rarity_name(), rel.display_name],
					"kind": &"relic_drop",
					"relic": rel,
					"cost": 0,
				})
				target = mini(count, pool.size() + selected.size())

	while selected.size() < target and not pool.is_empty():
		var idx := rng.randi_range(0, pool.size() - 1)
		selected.append(pool[idx])
		pool.remove_at(idx)

	return selected


static func build_event_options(
	enc: EncounterNodeData,
	player: CombatantState,
	catalog: ItemCatalog = null,
	rng: RandomNumberGenerator = null,
	relic_mgr: RelicManager = null
) -> Array[Dictionary]:
	var f := maxi(1, enc.floor_number)
	match enc.encounter_type:
		EncounterNodeData.EncounterType.TREASURE:
			var gold_amt := 26 + (f - 1) * 8
			var hp_amt := 10 + (f - 1) * 3
			var opts: Array[Dictionary] = [
				{
					"id": &"chest_gold",
					"label": "Take Coin Coffer (+%d Gold)" % gold_amt,
					"kind": &"gold",
					"amount": gold_amt,
					"cost": 0,
				},
				{
					"id": &"chest_vitality",
					"label": "Claim Blood Chalice (+%d Max HP & Heal)" % hp_amt,
					"kind": &"max_hp",
					"amount": hp_amt,
					"cost": 0,
				},
				{
					"id": &"chest_luck",
					"label": "Attune Diamond Die (+5 Diamond Weight & +1 Luck)",
					"kind": &"luck_diamond",
					"amount": 5.0,
					"cost": 0,
				},
			]
			if relic_mgr != null and rng != null:
				var shrine_relic := relic_mgr.catalog.roll_unowned_relic(rng, relic_mgr.get_owned_relic_ids(), ItemData.Rarity.UNCOMMON)
				if shrine_relic != null:
					opts.append({
						"id": &"chest_relic",
						"label": "Relic Shrine: [%s] %s" % [shrine_relic.get_rarity_name(), shrine_relic.display_name],
						"kind": &"relic_drop",
						"relic": shrine_relic,
						"cost": 0,
					})
					return opts
			if catalog != null and rng != null:
				var vault_item := catalog.roll_loot_item(rng, ItemData.Rarity.UNCOMMON, true)
				if vault_item != null:
					opts.append({
						"id": &"chest_item",
						"label": "Gear Vault: [%s] %s" % [vault_item.get_rarity_name(), vault_item.display_name],
						"kind": &"item_drop",
						"item": vault_item,
						"cost": 0,
					})
			return opts

		EncounterNodeData.EncounterType.REST:
			var rest_heal := maxi(12, roundi(float(player.max_hp) * 0.40)) if player != null else 20
			return [
				{
					"id": &"camp_rest",
					"label": "Rest by Brazier (Heal +%d HP)" % rest_heal,
					"kind": &"heal",
					"amount": rest_heal,
					"cost": 0,
				},
				{
					"id": &"camp_forge",
					"label": "Temper Weapon (+2 Attack)",
					"kind": &"attack",
					"amount": 2,
					"cost": 0,
				},
				{
					"id": &"camp_guard",
					"label": "Reinforce Shield (+2 Defense)",
					"kind": &"defense",
					"amount": 2,
					"cost": 0,
				},
				{
					"id": &"cursed_blood_altar",
					"label": "Blood Altar (-8 Max HP for +3 Attack & -2 Skull Wt)",
					"kind": &"blood_altar",
					"amount": 3,
					"cost": 0,
				},
			]

		EncounterNodeData.EncounterType.MYSTERY:
			var ante := maxi(10, roundi(float(player.gold) * 0.5)) if player != null else 10
			var opts: Array[Dictionary] = [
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

		EncounterNodeData.EncounterType.MERCHANT:
			var heal_cost := 14 + (f - 1) * 3
			var atk_cost := 22 + (f - 1) * 4
			var hp_cost := 20 + (f - 1) * 4
			return [
				{
					"id": &"shop_heal",
					"label": "Field Surgery (Heal +24 HP) [%dG]" % heal_cost,
					"kind": &"heal",
					"amount": 24,
					"cost": heal_cost,
				},
				{
					"id": &"shop_atk",
					"label": "Mercenary Hone (+2 Attack) [%dG]" % atk_cost,
					"kind": &"attack",
					"amount": 2,
					"cost": atk_cost,
				},
				{
					"id": &"shop_armor",
					"label": "Iron Plates (+10 Max HP & Heal) [%dG]" % hp_cost,
					"kind": &"max_hp",
					"amount": 10,
					"cost": hp_cost,
				},
				{
					"id": &"shop_leave",
					"label": "Move On (+5G Scavenged Scrap)",
					"kind": &"gold",
					"amount": 5,
					"cost": 0,
				},
			]

	return []


static func can_afford_option(option: Dictionary, player: CombatantState) -> bool:
	var cost := int(option.get("cost", 0))
	if cost <= 0:
		return true
	return player != null and player.gold >= cost


static func apply_choice_effect(
	option: Dictionary,
	player: CombatantState,
	prob_config: SlotProbabilityConfig,
	inventory: InventoryManager = null,
	relic_mgr: RelicManager = null
) -> String:
	if player == null:
		return ""

	var cost := int(option.get("cost", 0))
	if cost > 0:
		if player.gold < cost:
			return "Not enough Gold."
		player.gold -= cost
		player.gold_changed.emit(player.gold)

	var kind: StringName = option.get("kind", &"")
	match kind:
		&"attack":
			var amt := int(option.get("amount", 1))
			player.attack += amt
			return "Attack increased by +%d (Now %d)." % [amt, player.attack]
		&"defense":
			var amt := int(option.get("amount", 1))
			player.defense += amt
			return "Defense increased by +%d (Now %d)." % [amt, player.defense]
		&"max_hp":
			var amt := int(option.get("amount", 5))
			player.max_hp += amt
			player.hp_changed.emit(player.current_hp, player.max_hp)
			var healed := player.heal(amt)
			return "Max HP +%d and healed %d HP." % [amt, healed]
		&"heal":
			var amt := int(option.get("amount", 10))
			var healed := player.heal(amt)
			return "Recovered +%d HP (%d/%d)." % [healed, player.current_hp, player.max_hp]
		&"crit":
			var amt := float(option.get("amount", 0.04))
			player.crit_chance = clampf(player.crit_chance + amt, 0.0, 0.90)
			return "Crit chance increased to %d%%." % roundi(player.crit_chance * 100.0)
		&"gold":
			var amt := int(option.get("amount", 10))
			player.add_gold(amt)
			return "Collected +%d Gold (Total %dG)." % [amt, player.gold]
		&"symbol_weight":
			var sym_id: StringName = option.get("symbol_id", &"sword")
			var sym_name: String = String(option.get("symbol_name", "Sword"))
			var amt := float(option.get("amount", 4.0))
			if prob_config != null:
				prob_config.add_weight_modifier(sym_id, amt)
			return "%s reel probability boosted (+%.0f weight)." % [sym_name, amt]
		&"luck_diamond":
			var amt := float(option.get("amount", 5.0))
			player.luck += 1
			if prob_config != null:
				prob_config.add_weight_modifier(&"diamond", amt)
				prob_config.set_luck_points(player.luck)
			if relic_mgr != null:
				relic_mgr.notify_external_luck_or_stat_change()
			return "+1 Luck and boosted Diamond reel probability."
		&"blood_altar":
			var atk_gain := int(option.get("amount", 3))
			player.max_hp = maxi(16, player.max_hp - 8)
			player.current_hp = mini(player.current_hp, player.max_hp)
			player.hp_changed.emit(player.current_hp, player.max_hp)
			player.attack += atk_gain
			if prob_config != null:
				prob_config.add_weight_modifier(&"skull", -2.0)
			return "Blood Altar pact: -8 Max HP, +%d Attack, and -2 Skull weight." % atk_gain
		&"cursed_anvil":
			var anvil_atk := int(option.get("amount", 3))
			player.attack += anvil_atk
			if prob_config != null:
				prob_config.add_weight_modifier(&"skull", 2.0)
			return "Cursed Anvil: +%d Attack permanently (+2 Skull weight)." % anvil_atk
		&"mystery_cashout":
			var g_amt := int(option.get("amount", 16))
			player.add_gold(g_amt)
			var h_amt := player.heal(8)
			return "Safe Cashout: +%dG and healed +%d HP." % [g_amt, h_amt]
		&"item_drop":
			var item := option.get("item") as ItemData
			if item != null and inventory != null:
				if inventory.add_item(item):
					return "Collected [%s] %s in Backpack." % [item.get_rarity_name(), item.display_name]
				player.add_gold(item.gold_value)
				return "Backpack full: salvaged %s for +%dG." % [item.display_name, item.gold_value]
		&"relic_drop":
			var rel := option.get("relic") as RelicData
			if rel != null and relic_mgr != null:
				if relic_mgr.add_relic(rel):
					return "Bound Relic: [%s] %s!" % [rel.get_rarity_name(), rel.display_name]
				player.add_gold(rel.gold_value)
				return "Duplicate relic converted to +%dG." % rel.gold_value

	return "Reward claimed."
