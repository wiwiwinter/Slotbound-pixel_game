class_name SlotComboEvaluator
extends RefCounted


static func evaluate_grid(reel_windows: Array, multi_line_enabled: bool = false) -> SlotSpinResult:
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
					match sub_res.matched_symbol.symbol_id:
						&"shield", &"heart", &"potion":
							var blk := 10 if is_triple else 5
							res.bonus_line_block += blk
							res.bonus_line_notes.append("%s +%d Blk" % [tag, blk])
						&"gold":
							var gld := 14 if is_triple else 6
							res.bonus_line_gold += gld
							res.bonus_line_notes.append("%s +%dG" % [tag, gld])
						_:
							var dmg := 14 if is_triple else 6
							res.bonus_line_damage += dmg
							res.bonus_line_notes.append("%s +%d Dmg" % [tag, dmg])
		if not res.bonus_line_notes.is_empty():
			res.summary_text += " | Tri-Line: " + ", ".join(res.bonus_line_notes)

	return res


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
