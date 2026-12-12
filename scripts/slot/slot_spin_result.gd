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
var summary_text: String = ""


func get_payline_names() -> String:
	var parts: PackedStringArray = []
	for sym in payline:
		if sym != null:
			parts.append(sym.display_name)
	return " | ".join(parts)
