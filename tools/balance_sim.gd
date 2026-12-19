extends SceneTree

# Headless balance & combo-odds simulation tool (P3-4 & P5-4).
# Usage: godot --headless --path . --script res://tools/balance_sim.gd

func _init() -> void:
	call_deferred("_run_sim")


func _run_sim() -> void:
	var prob_cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	prob_cfg.reset_runtime_modifiers()

	# 1. Exact 729-triple combo odds table at base weights
	var total_w := prob_cfg.get_total_weight(-1)
	var odds := {
		"mixed": 0.0,
		"pair": 0.0,
		"triple": 0.0,
		"hazard_pair": 0.0,
		"hazard_triple": 0.0,
		"wild_jackpot": 0.0,
	}
	for s0 in prob_cfg.symbols:
		var p0 := prob_cfg.get_effective_weight(s0, -1) / total_w
		for s1 in prob_cfg.symbols:
			var p1 := prob_cfg.get_effective_weight(s1, -1) / total_w
			for s2 in prob_cfg.symbols:
				var p2 := prob_cfg.get_effective_weight(s2, -1) / total_w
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

	print("=== EXACT BASE COMBO ODDS (729 triples) ===")
	for k in odds.keys():
		print("  %-14s: %.2f%%" % [k, float(odds[k]) * 100.0])

	# 2. Seeded 200-fight simulation per Hero Class at Heat 0 and Heat 3
	var enemy_base := load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261217
	print("=== 200-FIGHT SIM PER CLASS (Floor 1 Raider) ===")
	for class_id in ["ironclad", "gilded_rogue", "stormcaller", "paladin", "warlock"]:
		for heat in [0, 3]:
			var wins := 0
			var total_turns := 0
			var total_hp_lost := 0
			for _f in range(200):
				var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
				var p := CombatantState.new(p_stats)
				HeroClassData.apply_class_to_run(class_id, p, null, prob_cfg)
				var e_copy := enemy_base.duplicate() as CombatStatsData
				if heat > 0:
					var hm := 1.0 + float(heat) * 0.12
					e_copy.max_hp = roundi(float(e_copy.max_hp) * hm)
					e_copy.base_attack = roundi(float(e_copy.base_attack) * hm)
				var e := CombatantState.new(e_copy)
				var start_hp := p.current_hp
				var turns := 0
				while p.is_alive() and e.is_alive() and turns < 30:
					turns += 1
					var payline: Array[SlotSymbolData] = []
					for _r in range(3):
						payline.append(prob_cfg.roll_symbol(rng, _r))
					var spin := SlotComboEvaluator.evaluate_payline(payline)
					SlotCombatResolver.resolve_player_spin(spin, p, e, rng, null)
					if e.is_alive() and p.is_alive():
						var intent := EnemyBehaviorAI.choose_intent(e, turns)
						SlotCombatResolver.resolve_enemy_intent(intent, e, p, rng, null)
						e.process_turn_end_statuses()
						p.process_turn_end_statuses()
						p.clear_block()
				if not e.is_alive() and p.is_alive():
					wins += 1
				total_turns += turns
				total_hp_lost += maxi(0, start_hp - p.current_hp)
			print("  %-13s Heat %d -> WinRate: %5.1f%% | AvgTurns: %4.1f | AvgHPLost: %4.1f" % [
				class_id, heat, float(wins) * 0.5, float(total_turns) / 200.0, float(total_hp_lost) / 200.0
			])
	call_deferred("quit", 0)
