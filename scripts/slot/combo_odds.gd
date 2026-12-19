class_name ComboOdds
extends RefCounted

# Exact 729-combination combo probability calculator using live per-reel weights (U2).


static func compute(cfg: SlotProbabilityConfig) -> Dictionary:
	var odds := {
		"mixed": 0.0,
		"pair": 0.0,
		"triple": 0.0,
		"hazard_pair": 0.0,
		"hazard_triple": 0.0,
		"wild_jackpot": 0.0,
	}
	if cfg == null or cfg.symbols.is_empty():
		return odds
	var tw0 := cfg.get_total_weight(0)
	var tw1 := cfg.get_total_weight(1)
	var tw2 := cfg.get_total_weight(2)
	if tw0 <= 0.0 or tw1 <= 0.0 or tw2 <= 0.0:
		return odds

	for s0 in cfg.symbols:
		var p0 := cfg.get_effective_weight(s0, 0) / tw0
		if p0 <= 0.0:
			continue
		for s1 in cfg.symbols:
			var p1 := cfg.get_effective_weight(s1, 1) / tw1
			if p1 <= 0.0:
				continue
			for s2 in cfg.symbols:
				var p2 := cfg.get_effective_weight(s2, 2) / tw2
				if p2 <= 0.0:
					continue
				var prob := p0 * p1 * p2
				var res := SlotComboEvaluator.evaluate_payline([s0, s1, s2])
				match res.combo_type:
					SlotSpinResult.ComboType.JACKPOT_WILD:
						odds["wild_jackpot"] += prob
					SlotSpinResult.ComboType.HAZARD_TRIPLE:
						odds["hazard_triple"] += prob
					SlotSpinResult.ComboType.HAZARD_PAIR:
						odds["hazard_pair"] += prob
					SlotSpinResult.ComboType.THREE_OF_A_KIND:
						odds["triple"] += prob
					SlotSpinResult.ComboType.PAIR:
						odds["pair"] += prob
					_:
						odds["mixed"] += prob
	return odds


static func format_summary(cfg: SlotProbabilityConfig) -> String:
	var o := compute(cfg)
	return (
		"Combo Odds (Live): Pair %.1f%% | 3x %.2f%% | Wild 3x %.3f%% | Skull 2x/3x %.2f%%/%.2f%% | Mixed %.1f%%"
		% [
			float(o["pair"]) * 100.0,
			float(o["triple"]) * 100.0,
			float(o["wild_jackpot"]) * 100.0,
			float(o["hazard_pair"]) * 100.0,
			float(o["hazard_triple"]) * 100.0,
			float(o["mixed"]) * 100.0,
		]
	)
