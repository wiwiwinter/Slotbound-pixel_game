class_name RelicManager
extends Node

signal relics_changed
signal symbol_manipulated(reel_index: int, note: String)

const BASE_HOLDS_PER_BATTLE := 2
const BASE_REROLLS_PER_BATTLE := 1

const SYNERGY_INFO := {
	&"storm_executioner": {
		"name": "Storm Executioner",
		"desc": "Crit Multiplier +0.25x and Critical Hits restore +2 HP.",
	},
	&"iron_bastion": {
		"name": "Iron Bastion",
		"desc": "Blocking enemy strikes reflects 50% of blocked damage as Thorns.",
	},
	&"golden_highroller": {
		"name": "Golden Highroller",
		"desc": "Winning Pair/3x spins grant +3G and +1 dmg per 10G held (up to +12).",
	},
	&"crimson_alchemist": {
		"name": "Crimson Alchemist",
		"desc": "Healing is +25% stronger and healing spins grant +3 Block.",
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
		if item != null and (item.symbol_weight_bonuses.has("potion") or item.symbol_weight_bonuses.has("heart")):
			return true
	return false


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


func get_battle_start_block() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += rel.battle_start_block
	return total


func get_reroll_block_bonus() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += rel.reroll_grants_block
	return total


func get_on_crit_heal() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += rel.on_crit_heal
	if has_synergy(&"storm_executioner"):
		total += 2
	return total


func get_heal_block_bonus() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += rel.heal_grants_block
	if has_synergy(&"crimson_alchemist"):
		total += 3
	return total


func get_sword_flat_bonus() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += rel.sword_flat_damage
	return total


func get_lightning_flat_bonus() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += rel.lightning_flat_damage
	return total


func get_extra_gold_on_gold_symbol() -> int:
	var total := 0
	for rel in collected_relics:
		if rel != null:
			total += rel.extra_gold_on_match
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
