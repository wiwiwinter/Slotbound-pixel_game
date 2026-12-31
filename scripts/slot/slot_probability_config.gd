class_name SlotProbabilityConfig
extends Resource

const BASELINE_LUCK := 3
const HAZARD_WEIGHT_FLOOR := 2.0
const WILD_WEIGHT_CEILING := 18.0
const STANDARD_WEIGHT_CEILING := 120.0

@export var symbols: Array[SlotSymbolData] = []
@export var per_reel_weight_multipliers: Dictionary = {}

# Layered runtime modifiers for run rewards, equipped gear, collected relics, and active Luck.
var _flat_weight_modifiers: Dictionary = {}
var _equipment_weight_modifiers: Dictionary = {}
var _relic_weight_modifiers: Dictionary = {}
var _relic_per_reel_multipliers: Dictionary = {}
var _weight_overrides: Dictionary = {}
var _active_luck_points: int = BASELINE_LUCK
var _temporary_hazard_bonus: float = 0.0

# Player slot-crafting state: permanently banished symbols (max 2, never skull) and per-reel multiplier deltas.
var banished_symbols: Array[StringName] = []
var player_per_reel_mods: Array[Dictionary] = [{}, {}, {}]

# Shared (by reference) with the hero's CombatantState so reels and tooltips can show symbol levels.
var symbol_levels: Dictionary = {}


func bind_symbol_levels(levels: Dictionary) -> void:
	symbol_levels = levels


func get_symbol_level(symbol_id: StringName) -> int:
	return maxi(1, int(symbol_levels.get(symbol_id, 1)))


func get_symbol_by_id(symbol_id: StringName) -> SlotSymbolData:
	for sym in symbols:
		if sym != null and sym.symbol_id == symbol_id:
			return sym
	return null


func set_weight_override(symbol_id: StringName, weight: float) -> void:
	_weight_overrides[symbol_id] = maxf(0.0, weight)


func clear_weight_override(symbol_id: StringName) -> void:
	_weight_overrides.erase(symbol_id)


func add_weight_modifier(symbol_id: StringName, delta: float) -> void:
	var current: float = float(_flat_weight_modifiers.get(symbol_id, 0.0))
	_flat_weight_modifiers[symbol_id] = current + delta


func get_flat_weight_modifiers() -> Dictionary:
	var out: Dictionary = {}
	for k in _flat_weight_modifiers.keys():
		out[String(k)] = float(_flat_weight_modifiers[k])
	return out


func set_flat_weight_modifiers(mods: Dictionary) -> void:
	_flat_weight_modifiers.clear()
	for raw_key in mods.keys():
		_flat_weight_modifiers[StringName(String(raw_key))] = float(mods[raw_key])


func set_equipment_weight_modifiers(bonuses: Dictionary) -> void:
	_equipment_weight_modifiers.clear()
	for raw_key in bonuses.keys():
		_equipment_weight_modifiers[StringName(raw_key)] = float(bonuses[raw_key])


func clear_equipment_weight_modifiers() -> void:
	_equipment_weight_modifiers.clear()


func set_relic_weight_modifiers(bonuses: Dictionary) -> void:
	_relic_weight_modifiers.clear()
	for raw_key in bonuses.keys():
		_relic_weight_modifiers[StringName(raw_key)] = float(bonuses[raw_key])


func clear_relic_weight_modifiers() -> void:
	_relic_weight_modifiers.clear()
	_relic_per_reel_multipliers.clear()


func set_relic_per_reel_multipliers(mults: Dictionary) -> void:
	_relic_per_reel_multipliers.clear()
	for raw_reel in mults.keys():
		var r_idx := int(raw_reel)
		var raw_map: Variant = mults[raw_reel]
		if raw_map is Dictionary:
			var clean_map: Dictionary = {}
			for raw_sym in (raw_map as Dictionary).keys():
				clean_map[StringName(String(raw_sym))] = maxf(0.1, float((raw_map as Dictionary)[raw_sym]))
			_relic_per_reel_multipliers[r_idx] = clean_map


func set_luck_points(luck_pts: int) -> void:
	_active_luck_points = maxi(0, luck_pts)


func get_luck_points() -> int:
	return _active_luck_points


func set_temporary_hazard_bonus(bonus_weight: float) -> void:
	_temporary_hazard_bonus = maxf(0.0, bonus_weight)


func reset_runtime_modifiers() -> void:
	_flat_weight_modifiers.clear()
	_equipment_weight_modifiers.clear()
	_relic_weight_modifiers.clear()
	_relic_per_reel_multipliers.clear()
	_weight_overrides.clear()
	_active_luck_points = BASELINE_LUCK
	_temporary_hazard_bonus = 0.0
	banished_symbols.clear()
	player_per_reel_mods = [{}, {}, {}]


func banish_symbol(sym_id: StringName) -> bool:
	if sym_id == &"" or sym_id == &"skull":
		return false
	if banished_symbols.has(sym_id) or banished_symbols.size() >= 2:
		return false
	banished_symbols.append(sym_id)
	return true


func is_symbol_banished(sym_id: StringName) -> bool:
	return banished_symbols.has(sym_id)


func add_per_reel_modifier(reel_idx: int, sym_id: StringName, mult_delta: float) -> void:
	var idx := clampi(reel_idx, 0, 2)
	while player_per_reel_mods.size() < 3:
		player_per_reel_mods.append({})
	var reel_map: Dictionary = player_per_reel_mods[idx]
	reel_map[sym_id] = float(reel_map.get(sym_id, 0.0)) + mult_delta


func serialize_crafting_state() -> Dictionary:
	var banished_out: Array[String] = []
	for sym_id in banished_symbols:
		banished_out.append(String(sym_id))
	var mods_out: Array = []
	for i in range(3):
		var clean_map: Dictionary = {}
		if i < player_per_reel_mods.size() and player_per_reel_mods[i] is Dictionary:
			var src: Dictionary = player_per_reel_mods[i]
			for k in src.keys():
				clean_map[String(k)] = float(src[k])
		mods_out.append(clean_map)
	return {
		"banished_symbols": banished_out,
		"player_per_reel_mods": mods_out,
	}


func deserialize_crafting_state(data: Dictionary) -> void:
	banished_symbols.clear()
	player_per_reel_mods = [{}, {}, {}]
	if data.is_empty():
		return
	var raw_banished: Variant = data.get("banished_symbols", [])
	if raw_banished is Array:
		for raw_id in (raw_banished as Array):
			banish_symbol(StringName(String(raw_id)))
	var raw_mods: Variant = data.get("player_per_reel_mods", [])
	if raw_mods is Array:
		var arr := raw_mods as Array
		for i in range(mini(3, arr.size())):
			if arr[i] is Dictionary:
				var src: Dictionary = arr[i]
				for raw_k in src.keys():
					player_per_reel_mods[i][StringName(String(raw_k))] = float(src[raw_k])


func get_gear_relic_bonus(symbol_id: StringName) -> float:
	return (
		float(_flat_weight_modifiers.get(symbol_id, 0.0))
		+ float(_equipment_weight_modifiers.get(symbol_id, 0.0))
		+ float(_relic_weight_modifiers.get(symbol_id, 0.0))
	)


func get_luck_weight_delta(sym: SlotSymbolData) -> float:
	if sym == null:
		return 0.0
	var delta_luck := float(_active_luck_points - BASELINE_LUCK)
	if is_zero_approx(delta_luck):
		return 0.0
	if sym.is_hazard:
		return -0.85 * delta_luck
	if sym.is_wild:
		return 0.65 * delta_luck
	if sym.payout_tier >= 3:
		return 0.85 * delta_luck
	if sym.payout_tier == 2:
		return 0.45 * delta_luck
	return 0.0


func get_effective_weight(sym: SlotSymbolData, reel_index: int = -1) -> float:
	if sym == null:
		return 0.0
	if is_symbol_banished(sym.symbol_id):
		return 0.0
	if _weight_overrides.has(sym.symbol_id):
		var ov := float(_weight_overrides[sym.symbol_id])
		if ov <= 0.0:
			return 0.0
		var boosted_ov := ov + float(_flat_weight_modifiers.get(sym.symbol_id, 0.0))
		return maxf(0.0, boosted_ov)

	var weight := sym.base_weight
	weight += float(_flat_weight_modifiers.get(sym.symbol_id, 0.0))
	weight += float(_equipment_weight_modifiers.get(sym.symbol_id, 0.0))
	weight += float(_relic_weight_modifiers.get(sym.symbol_id, 0.0))
	if sym.is_hazard and _temporary_hazard_bonus > 0.0:
		weight += _temporary_hazard_bonus

	var luck_delta := get_luck_weight_delta(sym)
	if not is_zero_approx(luck_delta):
		if sym.is_hazard and weight > 0.0:
			weight = maxf(0.5, weight + luck_delta)
		else:
			weight += luck_delta

	if reel_index >= 0 and per_reel_weight_multipliers.has(reel_index):
		var reel_map: Variant = per_reel_weight_multipliers[reel_index]
		if reel_map is Dictionary and reel_map.has(sym.symbol_id):
			weight *= float(reel_map[sym.symbol_id])
	if reel_index >= 0 and _relic_per_reel_multipliers.has(reel_index):
		var rel_reel_map: Variant = _relic_per_reel_multipliers[reel_index]
		if rel_reel_map is Dictionary and (rel_reel_map as Dictionary).has(sym.symbol_id):
			weight *= float((rel_reel_map as Dictionary)[sym.symbol_id])
	if reel_index >= 0 and reel_index < player_per_reel_mods.size():
		var p_reel_map: Dictionary = player_per_reel_mods[reel_index]
		if p_reel_map.has(sym.symbol_id):
			weight *= maxf(0.0, 1.0 + float(p_reel_map[sym.symbol_id]))

	if sym.is_hazard:
		weight = clampf(weight, HAZARD_WEIGHT_FLOOR, STANDARD_WEIGHT_CEILING)
	elif sym.is_wild:
		weight = clampf(weight, 0.0, WILD_WEIGHT_CEILING)
	else:
		weight = clampf(weight, 0.0, STANDARD_WEIGHT_CEILING)
	return maxf(0.0, weight)


func get_effective_weight_for_reel(sym: SlotSymbolData, reel_idx: int) -> float:
	return get_effective_weight(sym, clampi(reel_idx, 0, 2))


func get_total_weight(reel_index: int = -1) -> float:
	var total := 0.0
	for sym in symbols:
		total += get_effective_weight(sym, reel_index)
	return total


func get_probability_percent(symbol_id: StringName, reel_index: int = -1) -> float:
	var sym := get_symbol_by_id(symbol_id)
	var total := get_total_weight(reel_index)
	if sym == null or total <= 0.0:
		return 0.0
	return (get_effective_weight(sym, reel_index) / total) * 100.0


func roll_symbol(rng: RandomNumberGenerator, reel_index: int = -1) -> SlotSymbolData:
	if symbols.is_empty():
		return null
	var total := get_total_weight(reel_index)
	if total <= 0.0:
		return symbols[0]
	var ticket := rng.randf_range(0.0, total)
	var cumulative := 0.0
	var fallback: SlotSymbolData = null
	for sym in symbols:
		var w := get_effective_weight(sym, reel_index)
		if w <= 0.0:
			continue
		fallback = sym
		cumulative += w
		if ticket <= cumulative:
			return sym
	return fallback if fallback != null else symbols[0]


func roll_reel_window(rng: RandomNumberGenerator, reel_index: int, row_count: int = 3) -> Array[SlotSymbolData]:
	var window: Array[SlotSymbolData] = []
	for _i in range(row_count):
		var picked := roll_symbol(rng, reel_index)
		if picked != null:
			window.append(picked)
	return window
