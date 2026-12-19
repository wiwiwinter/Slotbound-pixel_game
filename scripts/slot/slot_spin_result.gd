class_name SlotSpinResult
extends RefCounted

enum ComboType {
	SINGLE_MIX,
	PAIR,
	THREE_OF_A_KIND,
	JACKPOT_WILD,
	HAZARD_PAIR,
	HAZARD_TRIPLE,
}

# 3 columns x 3 rows (row 0 = top, row 1 = active center payline, row 2 = bottom).
var grid: Array = []
var payline: Array[SlotSymbolData] = []
var combo_type: ComboType = ComboType.SINGLE_MIX
var matched_symbol: SlotSymbolData = null
var matched_count: int = 1
var wild_count: int = 0
var winning_reel_indices: Array[int] = []
var is_winning_spin: bool = false
var is_hazard_outcome: bool = false
var wager_active: bool = false
var bonus_line_damage: int = 0
var bonus_line_block: int = 0
var bonus_line_gold: int = 0
var bonus_line_notes: Array[String] = []
var grid_pattern_cells: Array[Vector2i] = []
var grid_pattern_names: PackedStringArray = []
var hazard_bonus_damage: int = 0
var hazard_self_damage: int = 0
var hazard_heal_bonus: int = 0
var hazard_block_bonus: int = 0
var hazard_frost_penalty: float = 0.0
var purified_cells: Array[Vector2i] = []
var hazard_notes: PackedStringArray = []
var summary_text: String = ""


func get_payline_names() -> String:
	var parts: PackedStringArray = []
	for sym in payline:
		if sym != null:
			parts.append(sym.display_name)
	return " | ".join(parts)
