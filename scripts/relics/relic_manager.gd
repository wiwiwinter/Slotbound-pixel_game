class_name RelicManager
extends Node

signal relics_changed
signal symbol_manipulated(reel_index: int, note: String)

const BASE_HOLDS_PER_BATTLE := 2
const BASE_REROLLS_PER_BATTLE := 1

const SYNERGY_INFO := {
	&"storm_executioner": {
		"tag": "STORM",
		"name": "Storm Executioner",
		"desc": "Crit Multiplier +0.25x and Critical Hits restore +2 HP.",
		"color": Color("#F5C451"),
	},
	&"iron_bastion": {
		"tag": "IRON",
		"name": "Iron Bastion",
		"desc": "Blocking enemy strikes reflects 50% of blocked damage as Thorns.",
		"color": Color("#7CC4F8"),
	},
	&"golden_highroller": {
		"tag": "GOLD",
		"name": "Golden Highroller",
		"desc": "Winning Pair/3x spins grant +3G and +1 dmg per 10G held (up to +12).",
		"color": Color("#FFD966"),
	},
	&"crimson_alchemist": {
		"tag": "ALCHEMY",
		"name": "Crimson Alchemist",
		"desc": "Healing is +25% stronger and healing spins grant +3 Block.",
		"color": Color("#F07188"),
	},
}

var catalog := RelicCatalog.new()
var collected_relics: Array[RelicData] = []
var awakened_relics: Dictionary = {}  # StringName -> true (Category C #13)
var active_synergies: Array[StringName] = []
var last_spin_manipulations: PackedStringArray = []

var _player: CombatantState
var _prob_config: SlotProbabilityConfig
var _inventory: InventoryManager
var _skull_transmute_used_this_spin: bool = false


func bind_targets(
	player: CombatantState,
	prob_config: SlotProbabilityConfig,
	inventory: InventoryManager = null
) -> void:
	_player = player
	_prob_config = prob_config
	if _inventory != null and _inventory.inventory_changed.is_connected(recalculate_and_sync):
		_inventory.inventory_changed.disconnect(recalculate_and_sync)
	_inventory = inventory
	if _inventory != null:
		_inventory.inventory_changed.connect(recalculate_and_sync)
	recalculate_and_sync()


func reset_for_new_run() -> void:
	collected_relics.clear()
	awakened_relics.clear()
	active_synergies.clear()
	last_spin_manipulations.clear()
	_skull_transmute_used_this_spin = false
	recalculate_and_sync()
	relics_changed.emit()


func has_relic(relic_id: StringName) -> bool:
	for rel in collected_relics:
		if rel != null and rel.relic_id == relic_id:
			return true
	return false


func has_synergy(synergy_id: StringName) -> bool:
	return active_synergies.has(synergy_id)


func get_owned_relic_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for rel in collected_relics:
		if rel != null:
			ids.append(rel.relic_id)
	return ids


func is_relic_awakened(relic_id: StringName) -> bool:
	return bool(awakened_relics.get(relic_id, false))


func awaken_relic(relic_id: StringName) -> bool:
	if not has_relic(relic_id) or is_relic_awakened(relic_id):
		return false
	awakened_relics[relic_id] = true
	recalculate_and_sync()
	relics_changed.emit()
	return true


func add_relic(relic: RelicData) -> bool:
	if relic == null or has_relic(relic.relic_id):
		return false
	collected_relics.append(relic)
	recalculate_and_sync()
	relics_changed.emit()
	return true


func notify_external_luck_or_stat_change() -> void:
	recalculate_and_sync()


func recalculate_and_sync() -> void:
	var total_bonus_luck := 0
	var weight_bonuses: Dictionary = {}
	var per_reel_mults: Dictionary = {}

	for rel in collected_relics:
		if rel == null:
			continue
		var mult := 1.5 if is_relic_awakened(rel.relic_id) else 1.0
		total_bonus_luck += roundi(float(rel.bonus_luck) * mult)
		for raw_key in rel.symbol_weight_bonuses.keys():
			var sym_id := StringName(raw_key)
			weight_bonuses[sym_id] = float(weight_bonuses.get(sym_id, 0.0)) + float(rel.symbol_weight_bonuses[raw_key]) * mult
		for raw_reel in rel.reel_weight_multipliers.keys():
			var r_idx := int(raw_reel)
			var src_map: Variant = rel.reel_weight_multipliers[raw_reel]
			if src_map is Dictionary:
				if not per_reel_mults.has(r_idx):
					per_reel_mults[r_idx] = {}
				var dst_map: Dictionary = per_reel_mults[r_idx]
				for raw_sym in (src_map as Dictionary).keys():
					var s_id := StringName(String(raw_sym))
					var m_val := float((src_map as Dictionary)[raw_sym])
					dst_map[s_id] = float(dst_map.get(s_id, 1.0)) * m_val

	if _player != null:
		_player.apply_relic_luck_bonus(total_bonus_luck)
	if _prob_config != null:
		_prob_config.set_relic_weight_modifiers(weight_bonuses)
		_prob_config.set_relic_per_reel_multipliers(per_reel_mults)
		if _player != null:
			_prob_config.set_luck_points(_player.luck)

	_evaluate_synergies()


func _evaluate_synergies() -> void:
	active_synergies.clear()
	if _player == null:
		return

	# 1. Storm Executioner: offensive gear + crit/fang/coil focus
	var has_offense_gear := _player.equip_attack >= 3 or _player.equip_crit_chance >= 0.06
	if has_offense_gear and (has_relic(&"blood_fang") or has_relic(&"thunder_coil") or _player.crit_chance >= 0.25):
		active_synergies.append(&"storm_executioner")

	# 2. Iron Bastion: heavy armor/ward gear + defensive relics or high defense
	var has_tank_gear := _player.equip_defense >= 3 or _player.equip_max_hp >= 6
	if has_tank_gear and (has_relic(&"bone_totem") or has_relic(&"sanctuary_hourglass") or _player.defense >= 10):
		active_synergies.append(&"iron_bastion")

	# 3. Golden Highroller: elevated Luck >= 5 or greed relic + luck/coin gear
	var has_wealth_gear := false
	if _inventory != null:
		for item in _inventory.equipped:
			if item != null and (item.symbol_weight_bonuses.has("gold") or item.symbol_weight_bonuses.has("diamond")):
				has_wealth_gear = true
				break
	if _player.luck >= 5 or (has_relic(&"greed_idol") and has_wealth_gear):
		active_synergies.append(&"golden_highroller")

	# 4. Crimson Alchemist: alchemy relic or heal-power gear + any relic
	if (has_relic(&"alchemist_alembic") and (_player.equip_heal_power >= 1 or _has_potion_or_heart_gear())) or (_player.equip_heal_power >= 3 and not collected_relics.is_empty()):
		active_synergies.append(&"crimson_alchemist")


func _has_potion_or_heart_gear() -> bool:
	if _inventory == null:
		return false
	for item in _inventory.equipped:
		if item != null and (
			item.symbol_weight_bonuses.has("potion")
			or item.symbol_weight_bonuses.has("heart")
			or item.symbol_weight_bonuses.has(&"potion")
			or item.symbol_weight_bonuses.has(&"heart")
		):
			return true
	return false


func _has_wealth_gear() -> bool:
	if _inventory == null:
		return false
	for item in _inventory.equipped:
		if item != null and (
			item.symbol_weight_bonuses.has("gold")
			or item.symbol_weight_bonuses.has("diamond")
			or item.symbol_weight_bonuses.has(&"gold")
			or item.symbol_weight_bonuses.has(&"diamond")
		):
			return true
	return false


func get_synergy_tag_for_relic(relic_id: StringName) -> Dictionary:
	match relic_id:
		&"blood_fang", &"thunder_coil":
			return _build_synergy_tag(&"storm_executioner")
		&"bone_totem", &"sanctuary_hourglass":
			return _build_synergy_tag(&"iron_bastion")
		&"greed_idol":
			return _build_synergy_tag(&"golden_highroller")
		&"alchemist_alembic":
			return _build_synergy_tag(&"crimson_alchemist")
		_:
			return {}


func get_synergy_tag_for_item(item: ItemData) -> Dictionary:
	if item == null or item.is_consumable():
		return {}
	if (
		item.symbol_weight_bonuses.has("gold")
		or item.symbol_weight_bonuses.has("diamond")
		or item.symbol_weight_bonuses.has(&"gold")
		or item.symbol_weight_bonuses.has(&"diamond")
	):
		return _build_synergy_tag(&"golden_highroller")
	if (
		item.bonus_heal_power > 0
		or item.symbol_weight_bonuses.has("potion")
		or item.symbol_weight_bonuses.has("heart")
		or item.symbol_weight_bonuses.has(&"potion")
		or item.symbol_weight_bonuses.has(&"heart")
	):
		return _build_synergy_tag(&"crimson_alchemist")
	if item.bonus_attack > 0 or item.bonus_crit_chance > 0.0:
		return _build_synergy_tag(&"storm_executioner")
	if item.bonus_defense > 0 or item.bonus_max_hp > 0:
		return _build_synergy_tag(&"iron_bastion")
	return {}


func _build_synergy_tag(synergy_id: StringName) -> Dictionary:
	var info: Dictionary = SYNERGY_INFO.get(synergy_id, {})
	if info.is_empty():
		return {}
	var is_active := has_synergy(synergy_id)
	var req := 2
	var cur := req if is_active else 0
	if not is_active:
		match synergy_id:
			&"storm_executioner":
				var has_gear := _player != null and (_player.equip_attack >= 3 or _player.equip_crit_chance >= 0.06)
				var has_focus := has_relic(&"blood_fang") or has_relic(&"thunder_coil") or (_player != null and _player.crit_chance >= 0.25)
				cur = (1 if has_gear else 0) + (1 if has_focus else 0)
			&"iron_bastion":
				var has_tank := _player != null and (_player.equip_defense >= 3 or _player.equip_max_hp >= 6)
				var has_ward := has_relic(&"bone_totem") or has_relic(&"sanctuary_hourglass") or (_player != null and _player.defense >= 10)
				cur = (1 if has_tank else 0) + (1 if has_ward else 0)
			&"golden_highroller":
				var has_w := _has_wealth_gear()
				var has_g := has_relic(&"greed_idol")
				cur = (1 if has_w else 0) + (1 if has_g else 0)
			&"crimson_alchemist":
				var has_heal_gear := (_player != null and _player.equip_heal_power >= 1) or _has_potion_or_heart_gear()
				var has_alembic := has_relic(&"alchemist_alembic")
				cur = (1 if has_heal_gear else 0) + (1 if has_alembic else 0)
	return {
		"tag": String(info.get("tag", "")),
		"name": String(info.get("name", String(synergy_id))),
		"current": cur,
		"required": req,
		"active": is_active,
		"color": info.get("color", Color("#FFD966")),
	}


var _battle_spin_counter: int = 0


func get_map_reveal_radius_bonus() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null and rel.map_reveal_radius_bonus > 0:
			total += rel.map_reveal_radius_bonus
	return total


func reset_battle_counters() -> void:
	_battle_spin_counter = 0


func reset_spin_manipulations() -> void:
	_skull_transmute_used_this_spin = false
	last_spin_manipulations.clear()


func manipulate_payline(
	windows: Array,
	locked_mask: Array[bool],
	cfg: SlotProbabilityConfig,
	rng: RandomNumberGenerator
) -> void:
	_battle_spin_counter += 1
	if windows.size() < 3 or cfg == null or collected_relics.is_empty():
		return

	# 1. Wild Seed: every Nth spin, turn one unheld/unlocked center reel Wild (G1).
	var best_n := 0
	var seed_name := ""
	for rel in collected_relics:
		if rel != null and rel.wild_every_n_spins > 0:
			if best_n == 0 or rel.wild_every_n_spins < best_n:
				best_n = rel.wild_every_n_spins
				seed_name = rel.display_name
	if best_n > 0 and _battle_spin_counter % best_n == 0:
		var wild_sym := cfg.get_symbol_by_id(&"wild")
		if wild_sym != null:
			var candidates: Array[int] = []
			for i in range(3):
				if i < locked_mask.size() and locked_mask[i]:
					continue
				var w: Array = windows[i]
				if w.size() > 1 and w[1] != null and (w[1] as SlotSymbolData).symbol_id != &"wild":
					candidates.append(i)
			if not candidates.is_empty():
				var pick_idx: int = candidates[rng.randi_range(0, candidates.size() - 1)]
				(windows[pick_idx] as Array)[1] = wild_sym
				var note := "%s: Reel %d -> Wild" % [seed_name, pick_idx + 1]
				last_spin_manipulations.append(note)
				symbol_manipulated.emit(pick_idx, note)

	# 2. Echo Chamber: on a non-hazard Pair, chance (capped at 0.15) to echo odd unheld reel into 3x (G1).
	var echo_chance := 0.0
	var echo_name := ""
	for rel in collected_relics:
		if rel != null and rel.pair_echo_chance > 0.0:
			echo_chance += rel.pair_echo_chance
			echo_name = rel.display_name
	echo_chance = minf(0.15, echo_chance)
	if echo_chance > 0.0:
		var s0: SlotSymbolData = (windows[0] as Array)[1] if (windows[0] as Array).size() > 1 else null
		var s1: SlotSymbolData = (windows[1] as Array)[1] if (windows[1] as Array).size() > 1 else null
		var s2: SlotSymbolData = (windows[2] as Array)[1] if (windows[2] as Array).size() > 1 else null
		if s0 != null and s1 != null and s2 != null:
			var eval := SlotComboEvaluator.evaluate_payline([s0, s1, s2])
			if eval.combo_type == SlotSpinResult.ComboType.PAIR and not eval.is_hazard_outcome and eval.matched_symbol != null:
				var odd_idx := -1
				for i in range(3):
					if not eval.winning_reel_indices.has(i):
						odd_idx = i
						break
				if odd_idx >= 0 and (odd_idx >= locked_mask.size() or not locked_mask[odd_idx]):
					if rng.randf() < echo_chance:
						(windows[odd_idx] as Array)[1] = eval.matched_symbol
						var note := "%s: Echo 3x %s!" % [echo_name, eval.matched_symbol.display_name]
						last_spin_manipulations.append(note)
						symbol_manipulated.emit(odd_idx, note)


func manipulate_rolled_window(
	reel_idx: int,
	window: Array[SlotSymbolData],
	cfg: SlotProbabilityConfig,
	rng: RandomNumberGenerator
) -> Array[SlotSymbolData]:
	if window.size() < 2 or cfg == null or collected_relics.is_empty():
		return window

	var out: Array[SlotSymbolData] = window.duplicate()
	var center: SlotSymbolData = out[1]
	if center == null:
		return out

	# 1. Skull -> Shield transmutation (once per spin)
	if center.symbol_id == &"skull" and not _skull_transmute_used_this_spin:
		for rel in collected_relics:
			if rel != null and not rel.transmute_payline_skull_to.is_empty():
				var target_sym := cfg.get_symbol_by_id(rel.transmute_payline_skull_to)
				if target_sym != null:
					out[1] = target_sym
					_skull_transmute_used_this_spin = true
					var note := "%s: Skull -> %s" % [rel.display_name, target_sym.display_name]
					last_spin_manipulations.append(note)
					symbol_manipulated.emit(reel_idx, note)
					return out

	# 2. Potion -> Wild alchemical upgrade
	if center.symbol_id == &"potion":
		var upgrade_chance := 0.0
		var source_name := ""
		for rel in collected_relics:
			if rel != null and rel.upgrade_potion_to_wild_chance > 0.0:
				upgrade_chance += rel.upgrade_potion_to_wild_chance
				source_name = rel.display_name
		if upgrade_chance > 0.0:
			var luck_bonus := float(maxi(0, (_player.luck if _player != null else 3) - 3)) * 0.04
			if rng.randf() < clampf(upgrade_chance + luck_bonus, 0.0, 0.90):
				var wild_sym := cfg.get_symbol_by_id(&"wild")
				if wild_sym != null:
					out[1] = wild_sym
					var note := "%s: Potion -> Wild" % source_name
					last_spin_manipulations.append(note)
					symbol_manipulated.emit(reel_idx, note)
					return out

	return out


func get_max_holds_per_battle() -> int:
	var total := BASE_HOLDS_PER_BATTLE
	for rel in collected_relics:
		if rel != null:
			total += rel.bonus_holds_per_battle
	return total


func get_max_rerolls_per_battle() -> int:
	var total := BASE_REROLLS_PER_BATTLE
	for rel in collected_relics:
		if rel != null:
			total += rel.bonus_rerolls_per_battle
	return total


func _scaled_relic_int(rel: RelicData, base_val: int) -> int:
	if base_val <= 0:
		return base_val
	return roundi(float(base_val) * 1.5) if is_relic_awakened(rel.relic_id) else base_val


func get_battle_start_block() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += _scaled_relic_int(rel, rel.battle_start_block)
	return total


func get_reroll_block_bonus() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += _scaled_relic_int(rel, rel.reroll_grants_block)
	return total


func get_on_crit_heal() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += _scaled_relic_int(rel, rel.on_crit_heal)
	if has_synergy(&"storm_executioner"):
		total += 2
	return total


func get_heal_block_bonus() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += _scaled_relic_int(rel, rel.heal_grants_block)
	if has_synergy(&"crimson_alchemist"):
		total += 3
	return total


func get_sword_flat_bonus() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += _scaled_relic_int(rel, rel.sword_flat_damage)
	return total


func get_lightning_flat_bonus() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += _scaled_relic_int(rel, rel.lightning_flat_damage)
	return total


func get_extra_gold_on_gold_symbol() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += _scaled_relic_int(rel, rel.extra_gold_on_match)
	return total


func has_gold_scaling_damage() -> bool:
	for rel in collected_relics:
		if rel != null and rel.gold_scaling_damage:
			return true
	return false


func has_super_jackpot() -> bool:
	for rel in collected_relics:
		if rel != null and rel.super_jackpot_bonus:
			return true
	return false


func format_synergies_summary() -> String:
	if active_synergies.is_empty():
		return "Active Synergies: None (Combine matching gear & relics)"
	var lines: PackedStringArray = []
	for syn_id in active_synergies:
		var info: Dictionary = SYNERGY_INFO.get(syn_id, {})
		lines.append("- %s: %s" % [info.get("name", String(syn_id)), info.get("desc", "")])
	return "Active Synergies:\n" + "\n".join(lines)
