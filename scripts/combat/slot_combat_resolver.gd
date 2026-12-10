class_name SlotCombatResolver
extends RefCounted

const TRIPLE_SCALE := 2.15
const PAIR_SCALE := 1.35
const KICKER_SCALE := 0.40
const MIXED_CHIP_SCALE := 0.38


static func resolve_player_spin(
	spin: SlotSpinResult,
	player: CombatantState,
	enemy: CombatantState,
	rng: RandomNumberGenerator
) -> CombatActionReport:
	var report := CombatActionReport.new()
	if spin == null or player == null or enemy == null or not player.is_alive():
		return report

	if spin.combo_type == SlotSpinResult.ComboType.JACKPOT_WILD:
		return _resolve_wild_jackpot(player, enemy, report)

	if spin.combo_type == SlotSpinResult.ComboType.HAZARD_TRIPLE:
		player.clear_block()
		var doom := player.apply_damage(10, false, true)
		report.player_self_damage = int(doom["hp_lost"])
		report.combat_log_line = "Triple Skull Curse! -%d HP & Guard broken" % report.player_self_damage
		report.sfx_cue = &"skull_omen"
		return report

	var acc := {
		"atk": 0.0,
		"crit_affinity": 0.0,
		"guaranteed_crit": false,
		"block": 0.0,
		"heal": 0.0,
		"gold": 0.0,
		"self_dmg": 0,
		"next_crit_buff": 0.0,
	}

	match spin.combo_type:
		SlotSpinResult.ComboType.THREE_OF_A_KIND:
			_accumulate_symbol(spin.matched_symbol, TRIPLE_SCALE, true, player, acc)
		SlotSpinResult.ComboType.PAIR:
			_accumulate_symbol(spin.matched_symbol, PAIR_SCALE, false, player, acc)
			for idx in range(spin.payline.size()):
				if not spin.winning_reel_indices.has(idx):
					_accumulate_symbol(spin.payline[idx], KICKER_SCALE, false, player, acc)
		SlotSpinResult.ComboType.HAZARD_PAIR:
			acc["self_dmg"] = int(acc["self_dmg"]) + 5
			for idx in range(spin.payline.size()):
				if not spin.winning_reel_indices.has(idx):
					_accumulate_symbol(spin.payline[idx], 0.45, false, player, acc)
		_:
			for sym in spin.payline:
				_accumulate_symbol(sym, MIXED_CHIP_SCALE, false, player, acc)

	var log_parts: PackedStringArray = []

	var self_dmg: int = int(acc["self_dmg"])
	if self_dmg > 0:
		var recoil := player.apply_damage(self_dmg, false, true)
		report.player_self_damage = int(recoil["hp_lost"])
		log_parts.append("Curse -%d HP" % report.player_self_damage)

	if player.is_alive():
		var blk := roundi(float(acc["block"]))
		if blk > 0:
			report.player_block_gained = player.add_block(blk)
			log_parts.append("+%d Blk" % report.player_block_gained)

		var heal_amt := roundi(float(acc["heal"]))
		if heal_amt > 0:
			report.player_healed = player.heal(heal_amt)
			log_parts.append("+%d HP" % report.player_healed)

		var gold_amt := roundi(float(acc["gold"]))
		if gold_amt > 0:
			report.player_gold_gained = player.add_gold(gold_amt)
			log_parts.append("+%dG" % report.player_gold_gained)

		var atk_raw := roundi(float(acc["atk"]))
		if atk_raw > 0 and enemy.is_alive():
			var guaranteed: bool = bool(acc["guaranteed_crit"])
			var eff_crit := 1.0 if guaranteed else player.get_effective_crit_chance(float(acc["crit_affinity"]))
			var is_crit := guaranteed or (eff_crit > 0.0 and rng.randf() < eff_crit)
			player.consume_bonus_crit()

			var final_dmg := maxi(1, roundi(float(acc["atk"]) * (player.crit_multiplier if is_crit else 1.0)))
			var hit := enemy.apply_damage(final_dmg, is_crit, false)
			report.damage_to_enemy = int(hit["incoming"])
			report.enemy_blocked = int(hit["blocked"])
			report.enemy_hp_lost = int(hit["hp_lost"])
			report.was_critical_hit = is_crit

			var prefix := "Crit! " if is_crit else ""
			if report.enemy_blocked > 0:
				log_parts.insert(0, "%s%d dmg (%d blk)" % [prefix, report.enemy_hp_lost, report.enemy_blocked])
			else:
				log_parts.insert(0, "%s%d dmg" % [prefix, report.enemy_hp_lost])

		var next_buff := float(acc["next_crit_buff"])
		if next_buff > 0.0:
			player.add_bonus_crit(next_buff)
			log_parts.append("+Crit Buff")

	report.combat_log_line = " | ".join(log_parts) if not log_parts.is_empty() else "No combat effect"
	report.sfx_cue = _pick_player_sfx(report)
	return report


static func _resolve_wild_jackpot(
	player: CombatantState,
	enemy: CombatantState,
	report: CombatActionReport
) -> CombatActionReport:
	var dmg := maxi(1, roundi(float(player.attack) * 2.2 * player.crit_multiplier))
	player.consume_bonus_crit()
	var hit := enemy.apply_damage(dmg, true, false)
	report.damage_to_enemy = int(hit["incoming"])
	report.enemy_blocked = int(hit["blocked"])
	report.enemy_hp_lost = int(hit["hp_lost"])
	report.was_critical_hit = true
	report.player_block_gained = player.add_block(maxi(1, roundi(float(player.defense) * 1.8)))
	report.player_healed = player.heal(maxi(1, roundi(float(player.heal_power) * 1.5)))
	report.player_gold_gained = player.add_gold(15)
	report.combat_log_line = "Jackpot Crit! %d dmg | +%d Blk | +%d HP | +15G" % [
		report.enemy_hp_lost,
		report.player_block_gained,
		report.player_healed,
	]
	report.sfx_cue = &"combat_crit"
	return report


static func _accumulate_symbol(
	sym: SlotSymbolData,
	scale: float,
	is_triple: bool,
	player: CombatantState,
	acc: Dictionary
) -> void:
	if sym == null:
		return
	match sym.symbol_id:
		&"sword":
			acc["atk"] = float(acc["atk"]) + float(player.attack) * 1.15 * scale
			if is_triple:
				acc["crit_affinity"] = float(acc["crit_affinity"]) + 0.25
		&"lightning":
			acc["atk"] = float(acc["atk"]) + float(player.attack + 1) * 1.10 * scale
			acc["crit_affinity"] = float(acc["crit_affinity"]) + 0.35
			if is_triple:
				acc["guaranteed_crit"] = true
		&"diamond":
			acc["atk"] = float(acc["atk"]) + float(player.attack + 3) * 1.15 * scale
			acc["gold"] = float(acc["gold"]) + 6.0 * scale
			acc["crit_affinity"] = float(acc["crit_affinity"]) + 0.20
		&"shield":
			acc["block"] = float(acc["block"]) + float(player.defense) * 1.30 * scale
		&"heart":
			acc["heal"] = float(acc["heal"]) + float(player.heal_power) * 1.25 * scale
		&"potion":
			acc["heal"] = float(acc["heal"]) + float(player.heal_power) * 0.85 * scale
			acc["block"] = float(acc["block"]) + float(player.defense) * 0.65 * scale
			acc["next_crit_buff"] = float(acc["next_crit_buff"]) + 0.25
		&"gold":
			acc["gold"] = float(acc["gold"]) + 5.0 * scale
			acc["atk"] = float(acc["atk"]) + float(player.attack) * 0.45 * scale
		&"wild":
			acc["atk"] = float(acc["atk"]) + float(player.attack) * 1.10 * scale
			acc["block"] = float(acc["block"]) + float(player.defense) * 0.80 * scale
		&"skull":
			acc["self_dmg"] = int(acc["self_dmg"]) + maxi(2, roundi(2.5 * scale))


static func resolve_enemy_intent(
	intent: Dictionary,
	enemy: CombatantState,
	player: CombatantState,
	rng: RandomNumberGenerator
) -> CombatActionReport:
	var report := CombatActionReport.new()
	if enemy == null or player == null or not enemy.is_alive() or not player.is_alive():
		return report

	# Enemy guard from its previous turn expires at the start of its new action.
	enemy.clear_block()

	var raw_dmg: int = int(intent.get("damage", 0))
	var raw_blk: int = int(intent.get("block", 0))
	var move_name: String = String(intent.get("label", "Strike"))
	var parts: PackedStringArray = []

	if raw_dmg > 0:
		var is_crit := enemy.crit_chance > 0.0 and rng.randf() < enemy.crit_chance
		var scaled_dmg := maxi(1, roundi(float(raw_dmg) * (enemy.crit_multiplier if is_crit else 1.0)))
		var hit := player.apply_damage(scaled_dmg, is_crit, false)
		report.enemy_damage_to_player = int(hit["incoming"])
		report.player_blocked = int(hit["blocked"])
		report.player_hp_lost = int(hit["hp_lost"])
		report.enemy_was_crit = is_crit

		var crit_tag := "Crit! " if is_crit else ""
		if report.player_hp_lost == 0 and report.player_blocked > 0:
			parts.append("%s%s blocked (%d)" % [crit_tag, enemy.display_name, report.player_blocked])
		elif report.player_blocked > 0:
			parts.append("%s%s %s: -%d HP (%d blk)" % [
				crit_tag,
				enemy.display_name,
				move_name,
				report.player_hp_lost,
				report.player_blocked,
			])
		else:
			parts.append("%s%s %s: -%d HP" % [crit_tag, enemy.display_name, move_name, report.player_hp_lost])

	if raw_blk > 0 and enemy.is_alive():
		report.enemy_block_gained = enemy.add_block(raw_blk)
		parts.append("%s +%d Blk" % [enemy.display_name, report.enemy_block_gained])

	report.combat_log_line = " | ".join(parts) if not parts.is_empty() else "%s waits." % enemy.display_name
	if report.player_hp_lost == 0 and report.player_blocked > 0:
		report.sfx_cue = &"combat_block"
	elif report.enemy_was_crit:
		report.sfx_cue = &"combat_crit"
	elif report.player_hp_lost > 0:
		report.sfx_cue = &"combat_hit"
	else:
		report.sfx_cue = &"combat_block"
	return report


static func _pick_player_sfx(report: CombatActionReport) -> StringName:
	if report.was_critical_hit:
		return &"combat_crit"
	if report.damage_to_enemy > 0:
		return &"combat_hit"
	if report.player_self_damage > 0 and report.player_healed == 0 and report.player_block_gained == 0:
		return &"skull_omen"
	if report.player_healed > 0:
		return &"combat_heal"
	if report.player_block_gained > 0:
		return &"combat_block"
	return &"win_pair"
