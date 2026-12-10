class_name SlotProbabilityConfig
extends Resource

@export var symbols: Array[SlotSymbolData] = []
@export var per_reel_weight_multipliers: Dictionary = {}

# Runtime weight adjustments for run progression rewards and equipped items.
var _flat_weight_modifiers: Dictionary = {}
var _equipment_weight_modifiers: Dictionary = {}
var _weight_overrides: Dictionary = {}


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


func set_equipment_weight_modifiers(bonuses: Dictionary) -> void:
	_equipment_weight_modifiers.clear()
	for raw_key in bonuses.keys():
		var sym_id := StringName(raw_key)
		_equipment_weight_modifiers[sym_id] = float(bonuses[raw_key])


func clear_equipment_weight_modifiers() -> void:
	_equipment_weight_modifiers.clear()


func reset_runtime_modifiers() -> void:
	_flat_weight_modifiers.clear()
	_equipment_weight_modifiers.clear()
	_weight_overrides.clear()


func get_effective_weight(sym: SlotSymbolData, reel_index: int = -1) -> float:
	if sym == null:
		return 0.0
	var weight := sym.base_weight
	if _weight_overrides.has(sym.symbol_id):
		weight = float(_weight_overrides[sym.symbol_id])
	if _flat_weight_modifiers.has(sym.symbol_id):
		weight += float(_flat_weight_modifiers[sym.symbol_id])
	if _equipment_weight_modifiers.has(sym.symbol_id):
		weight += float(_equipment_weight_modifiers[sym.symbol_id])
	if reel_index >= 0 and per_reel_weight_multipliers.has(reel_index):
		var reel_map: Variant = per_reel_weight_multipliers[reel_index]
		if reel_map is Dictionary and reel_map.has(sym.symbol_id):
			weight *= float(reel_map[sym.symbol_id])
	return maxf(0.0, weight)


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
