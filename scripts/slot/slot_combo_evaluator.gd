class_name SlotComboEvaluator
extends RefCounted


static func evaluate_grid(
	reel_windows: Array,
	multi_line_enabled: bool = false,
	cell_hazards: Dictionary = {},
	pattern_scale: float = 1.0,
	symbol_levels: Dictionary = {}
) -> SlotSpinResult:
	var payline: Array[SlotSymbolData] = []
	for col_idx in range(mini(3, reel_windows.size())):
		var col: Array = reel_windows[col_idx]
		if col.size() > 1 and col[1] is SlotSymbolData:
			payline.append(col[1])
	var res := evaluate_payline(payline)
	res.grid = reel_windows.duplicate(true)

	if multi_line_enabled and reel_windows.size() >= 3:
		for row_idx in [0, 2]:
			var sub_line: Array[SlotSymbolData] = []
			for col_idx in range(3):
				var col: Array = reel_windows[col_idx]
				if col.size() > row_idx and col[row_idx] is SlotSymbolData:
					sub_line.append(col[row_idx])
			if sub_line.size() == 3:
				var sub_res := evaluate_payline(sub_line)
				if sub_res.is_winning_spin and sub_res.matched_symbol != null:
					var is_triple := sub_res.matched_count >= 3
					var tag := "Top" if row_idx == 0 else "Bot"
					_award_grid_bonus(res, sub_res.matched_symbol, tag, 14 if is_triple else 6, 10 if is_triple else 5, 14 if is_triple else 6, pattern_scale, symbol_levels)

	# 3x3 Grid Patterns (unlocked via Tri-Line Prism): Diagonals / X-Cross, Vertical Column Flushes, and 4-Corners.
	if reel_windows.size() >= 3 and _grid_is_complete(reel_windows):
		if multi_line_enabled:
			var diag_a := _eval_pattern_cells(reel_windows, [Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2)])
			var diag_b := _eval_pattern_cells(reel_windows, [Vector2i(0, 2), Vector2i(1, 1), Vector2i(2, 0)])
			if diag_a != null and diag_b != null:
				res.grid_pattern_names.append("X-Cross")
				_add_unique_cells(res.grid_pattern_cells, [Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2), Vector2i(0, 2), Vector2i(2, 0)])
				if diag_a.symbol_id == diag_b.symbol_id:
					_award_grid_bonus(res, diag_a, "X-Cross", 14, 12, 18, pattern_scale, symbol_levels)
				else:
					_award_grid_bonus(res, diag_a, "X-Diag \\", 7, 6, 9, pattern_scale, symbol_levels)
					_award_grid_bonus(res, diag_b, "X-Diag /", 7, 6, 9, pattern_scale, symbol_levels)
			else:
				if diag_a != null:
					res.grid_pattern_names.append("Diag \\")
					_add_unique_cells(res.grid_pattern_cells, [Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2)])
					_award_grid_bonus(res, diag_a, "Diag \\", 8, 7, 10, pattern_scale, symbol_levels)
				if diag_b != null:
					res.grid_pattern_names.append("Diag /")
					_add_unique_cells(res.grid_pattern_cells, [Vector2i(0, 2), Vector2i(1, 1), Vector2i(2, 0)])
					_award_grid_bonus(res, diag_b, "Diag /", 8, 7, 10, pattern_scale, symbol_levels)

			for col_idx in range(3):
				var col_cells: Array[Vector2i] = [Vector2i(col_idx, 0), Vector2i(col_idx, 1), Vector2i(col_idx, 2)]
				var col_sym := _eval_pattern_cells(reel_windows, col_cells)
				if col_sym != null:
					var cname := "Col %d Flush" % (col_idx + 1)
					res.grid_pattern_names.append(cname)
					_add_unique_cells(res.grid_pattern_cells, col_cells)
					_award_grid_bonus(res, col_sym, cname, 7, 6, 9, pattern_scale, symbol_levels)

			var corner_cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2)]
			var corner_sym := _eval_pattern_cells(reel_windows, corner_cells)
			if corner_sym != null:
				res.grid_pattern_names.append("4-Corners")
				_add_unique_cells(res.grid_pattern_cells, corner_cells)
				_award_grid_bonus(res, corner_sym, "4-Corners", 12, 10, 15, pattern_scale, symbol_levels)

		if not cell_hazards.is_empty():
			_evaluate_cell_hazards(res, reel_windows, cell_hazards)

	if not res.bonus_line_notes.is_empty():
		var prefix := " | Tri-Line: " if multi_line_enabled else " | Grid: "
		res.summary_text += prefix + ", ".join(res.bonus_line_notes)
	if not res.hazard_notes.is_empty():
		res.summary_text += " | " + ", ".join(res.hazard_notes)

	return res


static func _grid_is_complete(reel_windows: Array) -> bool:
	for c in range(3):
		var col: Array = reel_windows[c]
		if col.size() < 3:
			return false
		for r in range(3):
			if not (col[r] is SlotSymbolData):
				return false
	return true


static func _eval_pattern_cells(reel_windows: Array, cells: Array[Vector2i]) -> SlotSymbolData:
	var target: SlotSymbolData = null
	var any_wild: SlotSymbolData = null
	for cell in cells:
		var sym := (reel_windows[cell.x] as Array)[cell.y] as SlotSymbolData
		if sym == null or sym.is_hazard:
			return null
		if sym.is_wild:
			any_wild = sym
			continue
		if target == null:
			target = sym
		elif sym.symbol_id != target.symbol_id:
			return null
	if target != null:
		if any_wild != null and not target.allows_wild_match:
			return null
		return target
	return any_wild


static func _add_unique_cells(dst: Array[Vector2i], src: Array[Vector2i]) -> void:
	for c in src:
		if not dst.has(c):
			dst.append(c)


static func _award_grid_bonus(
	res: SlotSpinResult,
	sym: SlotSymbolData,
	tag: String,
	dmg_amt: int,
	blk_amt: int,
	gold_amt: int,
	pattern_scale: float = 1.0,
	symbol_levels: Dictionary = {}
) -> void:
	var sym_lvl := maxi(1, int(symbol_levels.get(sym.symbol_id, 1)))
	var mult := maxf(0.5, pattern_scale) * (1.0 + 0.25 * float(sym_lvl - 1))
	match sym.symbol_id:
		&"shield", &"heart", &"potion":
			var b := maxi(1, roundi(float(blk_amt) * mult))
			res.bonus_line_block += b
			res.bonus_line_notes.append("%s +%d Blk" % [tag, b])
		&"gold":
			var g := maxi(1, roundi(float(gold_amt) * mult))
			res.bonus_line_gold += g
			res.bonus_line_notes.append("%s +%dG" % [tag, g])
		_:
			var d := maxi(1, roundi(float(dmg_amt) * mult))
			res.bonus_line_damage += d
			res.bonus_line_notes.append("%s +%d Dmg" % [tag, d])


static func _evaluate_cell_hazards(
	res: SlotSpinResult,
	reel_windows: Array,
	cell_hazards: Dictionary
) -> void:
	for raw_cell in cell_hazards.keys():
		if not (raw_cell is Vector2i):
			continue
		var cell := raw_cell as Vector2i
		if cell.x < 0 or cell.x > 2 or cell.y < 0 or cell.y > 2:
			continue
		var entry: Variant = cell_hazards[raw_cell]
		var kind: StringName = StringName(entry.get("kind", &"")) if entry is Dictionary else StringName(String(entry))
		var sym := (reel_windows[cell.x] as Array)[cell.y] as SlotSymbolData
		if sym == null:
			continue
		var active_cell := (cell.y == 1) or res.grid_pattern_cells.has(cell)
		match kind:
			&"burn":
				if active_cell and not sym.is_hazard:
					res.hazard_self_damage += 3
					res.hazard_notes.append("Burn Cell -3 HP")
			&"frost":
				if cell.y == 1:
					if sym.symbol_id == &"heart" or sym.symbol_id == &"potion":
						res.hazard_block_bonus += 3
						res.hazard_notes.append("Frost +3 Blk")
					else:
						res.hazard_frost_penalty = minf(0.30, res.hazard_frost_penalty + 0.15)
						res.hazard_notes.append("Frozen -15%")
			&"curse":
				if sym.is_wild or sym.symbol_id == &"heart":
					res.purified_cells.append(cell)
					res.hazard_heal_bonus += 3
					res.hazard_notes.append("Purified +3 HP")
				elif sym.is_hazard:
					res.hazard_self_damage += 2
					res.hazard_notes.append("Cursed Skull -2 HP")


static func evaluate_payline(payline: Array[SlotSymbolData]) -> SlotSpinResult:
	var res := SlotSpinResult.new()
	res.payline = payline.duplicate()
	if payline.size() < 3:
		res.summary_text = "Incomplete spin."
		return res

	var wild_indices: Array[int] = []
	var wild_sym: SlotSymbolData = null
	var literal_positions: Dictionary = {}
	var symbol_lookup: Dictionary = {}

	for idx in range(3):
		var sym := payline[idx]
		if sym == null:
			continue
		if sym.is_wild:
			wild_indices.append(idx)
			wild_sym = sym
		else:
			if not literal_positions.has(sym.symbol_id):
				literal_positions[sym.symbol_id] = []
				symbol_lookup[sym.symbol_id] = sym
			(literal_positions[sym.symbol_id] as Array).append(idx)

	res.wild_count = wild_indices.size()

	# 1. Pure Triple Wild Jackpot
	if wild_indices.size() == 3:
		res.combo_type = SlotSpinResult.ComboType.JACKPOT_WILD
		res.matched_symbol = wild_sym
		res.matched_count = 3
		res.winning_reel_indices = [0, 1, 2]
		res.is_winning_spin = true
		res.summary_text = "Wild Jackpot! 3x Wild [%s]" % res.get_payline_names()
		return res

	# 2. Three-of-a-Kind (natural or Wild-assisted for symbols that allow Wild substitution)
	var best_triple_sym: SlotSymbolData = null
	for sym_id in literal_positions.keys():
		var sym: SlotSymbolData = symbol_lookup[sym_id]
		var idxs: Array = literal_positions[sym_id]
		var eff_count := idxs.size() + (wild_indices.size() if sym.allows_wild_match else 0)
		if eff_count >= 3 and not sym.is_hazard:
			if best_triple_sym == null or sym.payout_tier > best_triple_sym.payout_tier:
				best_triple_sym = sym

	if best_triple_sym != null:
		res.combo_type = SlotSpinResult.ComboType.THREE_OF_A_KIND
		res.matched_symbol = best_triple_sym
		res.matched_count = 3
		res.winning_reel_indices = [0, 1, 2]
		res.is_winning_spin = true
		var wild_note := " (Wild)" if res.wild_count > 0 else ""
		res.summary_text = "Triple %s!%s [%s]" % [
			best_triple_sym.display_name,
			wild_note,
			res.get_payline_names(),
		]
		return res

	# 3. Literal Hazard Triple (Wild never substitutes into hazard symbols)
	for sym_id in literal_positions.keys():
		var sym: SlotSymbolData = symbol_lookup[sym_id]
		var idxs: Array = literal_positions[sym_id]
		if sym.is_hazard and idxs.size() == 3:
			res.combo_type = SlotSpinResult.ComboType.HAZARD_TRIPLE
			res.matched_symbol = sym
			res.matched_count = 3
			res.winning_reel_indices = [0, 1, 2]
			res.is_hazard_outcome = true
			res.summary_text = "Cursed Triple %s! [%s]" % [sym.display_name, res.get_payline_names()]
			return res

	# 4. Beneficial Pair (natural pair, Wild + non-hazard symbol, or 2x Wild beside a hazard)
	var best_pair_sym: SlotSymbolData = null
	var best_pair_reels: Array[int] = []

	if wild_indices.size() == 2 and wild_sym != null:
		best_pair_sym = wild_sym
		best_pair_reels.assign(wild_indices)

	for sym_id in literal_positions.keys():
		var sym: SlotSymbolData = symbol_lookup[sym_id]
		if sym.is_hazard:
			continue
		var idxs: Array = literal_positions[sym_id]
		var combined: Array[int] = []
		for i in idxs:
			combined.append(int(i))
		if sym.allows_wild_match:
			for wi in wild_indices:
				if combined.size() < 2:
					combined.append(wi)
		combined.sort()
		if combined.size() == 2:
			if _is_better_candidate(sym, combined[0], best_pair_sym, best_pair_reels):
				best_pair_sym = sym
				best_pair_reels = combined

	if best_pair_sym != null:
		res.combo_type = SlotSpinResult.ComboType.PAIR
		res.matched_symbol = best_pair_sym
		res.matched_count = 2
		res.winning_reel_indices = best_pair_reels
		res.is_winning_spin = true
		var wild_used := res.wild_count > 0 and not best_pair_sym.is_wild
		var wild_tag := " (Wild)" if wild_used else ""
		res.summary_text = "2x %s%s [%s]" % [
			best_pair_sym.display_name,
			wild_tag,
			res.get_payline_names(),
		]
		return res

	# 5. Literal Hazard Pair
	for sym_id in literal_positions.keys():
		var sym: SlotSymbolData = symbol_lookup[sym_id]
		var idxs: Array = literal_positions[sym_id]
		if sym.is_hazard and idxs.size() == 2:
			res.combo_type = SlotSpinResult.ComboType.HAZARD_PAIR
			res.matched_symbol = sym
			res.matched_count = 2
			for i in idxs:
				res.winning_reel_indices.append(int(i))
			res.is_hazard_outcome = true
			res.summary_text = "Omen: 2x %s [%s]" % [sym.display_name, res.get_payline_names()]
			return res

	# 6. Mixed single symbols (no combination)
	res.combo_type = SlotSpinResult.ComboType.SINGLE_MIX
	res.matched_symbol = payline[0]
	res.matched_count = 1
	res.summary_text = "Mixed Line [%s]" % res.get_payline_names()
	return res


static func _is_better_candidate(
	candidate: SlotSymbolData,
	first_reel: int,
	current_best: SlotSymbolData,
	current_reels: Array[int]
) -> bool:
	if current_best == null:
		return true
	if candidate.payout_tier != current_best.payout_tier:
		return candidate.payout_tier > current_best.payout_tier
	if not is_equal_approx(candidate.base_weight, current_best.base_weight):
		# Rarer symbol (lower weight) wins same-tier tie.
		return candidate.base_weight < current_best.base_weight
	var best_first := current_reels[0] if not current_reels.is_empty() else 99
	return first_reel < best_first
