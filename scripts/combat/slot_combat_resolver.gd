class_name SlotCombatResolver
extends RefCounted

const TRIPLE_SCALE := 2.15
const PAIR_SCALE := 1.35
const KICKER_SCALE := 0.40
const MIXED_CHIP_SCALE := 0.38


static func get_hot_hand_multiplier(win_streak: int) -> float:
	if win_streak >= 4:
		return 1.60
	if win_streak == 3:
		return 1.35
	if win_streak == 2:
		return 1.15
	return 1.0


static func resolve_player_spin(
	spin: SlotSpinResult,
	player: CombatantState,
	enemy: CombatantState,
	rng: RandomNumberGenerator,
	relic_mgr: RelicManager = null
) -> CombatActionReport:
	var report := CombatActionReport.new()
	if spin == null or player == null or enemy == null or not player.is_alive():
		return report

	if spin.combo_type == SlotSpinResult.ComboType.JACKPOT_WILD:
		return _resolve_wild_jackpot(spin, player, enemy, report, relic_mgr)

	if spin.combo_type == SlotSpinResult.ComboType.HAZARD_TRIPLE:
		player.clear_block()
		player.win_streak = 0
		var skull_raw := roundi(10.0 * (1.5 if spin.wager_active else 1.0))
		var doom := player.apply_damage(skull_raw, false, true)
		report.player_self_damage = int(doom["hp_lost"])
		if player.hero_class_id == "warlock" and enemy != null and enemy.is_alive():
			var hex_hit := enemy.apply_damage(14, false, true)
			report.damage_to_enemy = int(hex_hit["incoming"])
			report.enemy_hp_lost = int(hex_hit["hp_lost"])
			var siphon := player.heal(2)
			report.player_healed += siphon
			report.combat_log_line = "Blood Pact! -%d HP -> Hex %d dmg (+%d HP)" % [report.player_self_damage, report.enemy_hp_lost, siphon]
		else:
			var wager_tag := " (WAGER x1.5!)" if spin.wager_active else ""
			report.combat_log_line = "Triple Skull Curse!%s -%d HP & Guard broken" % [wager_tag, report.player_self_damage]
		report.sfx_cue = &"skull_omen"
		return report

	var acc := {
		"atk": 0.0,
		"crit_affinity": 0.0,
		"guaranteed_crit": false,
		"ignore_enemy_block": false,
		"block": 0.0,
		"heal": 0.0,
		"gold": 0.0,
		"self_dmg": 0,
		"next_crit_buff": 0.0,
		"touched_sword": false,
		"touched_lightning": false,
		"touched_gold": false,
	}

	match spin.combo_type:
		SlotSpinResult.ComboType.THREE_OF_A_KIND:
			report.breakdown.append("3x x%.2f" % TRIPLE_SCALE)
			_accumulate_symbol(spin.matched_symbol, TRIPLE_SCALE, true, player, acc)
			_apply_special_triple_jackpot(spin.matched_symbol, player, acc, report)
		SlotSpinResult.ComboType.PAIR:
			report.breakdown.append("Pair x%.2f" % PAIR_SCALE)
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

	_apply_relic_and_synergy_modifiers(spin, player, acc, report, relic_mgr)

	# Apply Tri-Line Prism off-center row bonuses and Push-Your-Luck Wager (+50%) multiplier.
	if spin.bonus_line_damage > 0:
		acc["atk"] = float(acc["atk"]) + float(spin.bonus_line_damage)
	if spin.bonus_line_block > 0:
		acc["block"] = float(acc["block"]) + float(spin.bonus_line_block)
	if spin.bonus_line_gold > 0:
		acc["gold"] = float(acc["gold"]) + float(spin.bonus_line_gold)
	if spin.wager_active:
		report.breakdown.append("Wager x1.5")
		acc["atk"] = float(acc["atk"]) * 1.5
		acc["block"] = float(acc["block"]) * 1.5
		acc["heal"] = float(acc["heal"]) * 1.5
		if int(acc["self_dmg"]) > 0:
			acc["self_dmg"] = roundi(float(acc["self_dmg"]) * 1.5)

	if spin.hazard_bonus_damage > 0:
		acc["atk"] = float(acc["atk"]) + float(spin.hazard_bonus_damage)
	if spin.hazard_block_bonus > 0:
		acc["block"] = float(acc["block"]) + float(spin.hazard_block_bonus)
	if spin.hazard_heal_bonus > 0:
		acc["heal"] = float(acc["heal"]) + float(spin.hazard_heal_bonus)
	if spin.hazard_self_damage > 0:
		acc["self_dmg"] = int(acc["self_dmg"]) + spin.hazard_self_damage
	if spin.hazard_frost_penalty > 0.0:
		var frost_mult := maxf(0.70, 1.0 - spin.hazard_frost_penalty)
		acc["atk"] = float(acc["atk"]) * frost_mult
		report.breakdown.append("Frost x%.2f" % frost_mult)

	# Class passives for Paladin (Holy Ward) and Warlock (Blood Pact on Hazard Pair).
	if player.hero_class_id == "paladin" and (float(acc["heal"]) > 0.0 or float(acc["block"]) > 0.0):
		acc["block"] = float(acc["block"]) + 3.0
	if player.hero_class_id == "warlock" and int(acc["self_dmg"]) > 0:
		acc["atk"] = float(acc["atk"]) + 7.0
		acc["ignore_enemy_block"] = true
		acc["heal"] = float(acc["heal"]) + 2.0

	var was_fever := player.is_in_fever()
	if was_fever:
		report.breakdown.append("Fever x1.25")
		acc["atk"] = float(acc["atk"]) * 1.25
		acc["gold"] = float(acc["gold"]) + 5.0
		player.fever_turns = maxi(0, player.fever_turns - 1)

	var hot_mult := get_hot_hand_multiplier(player.win_streak)
	if hot_mult > 1.0:
		report.breakdown.append("Hot x%.2f" % hot_mult)
		acc["atk"] = float(acc["atk"]) * hot_mult
		acc["block"] = float(acc["block"]) * hot_mult
		acc["heal"] = float(acc["heal"]) * hot_mult

	# Elemental & Status Combos (Category A #4)
	var status_combo_tags: PackedStringArray = []
	if bool(acc["touched_lightning"]) and enemy.get_status(&"vulnerable") > 0:
		acc["atk"] = float(acc["atk"]) + 6.0
		status_combo_tags.append("CHAIN SHOCK +6!")
	if float(acc["block"]) > 0.0 and (player.get_status(&"bleed") > 0 or player.get_status(&"poison") > 0):
		acc["heal"] = float(acc["heal"]) + 4.0
		status_combo_tags.append("CAUTERIZE +4HP!")

	# Cross-Symbol Payline Combos (non-triple, non-jackpot spins)
	if spin.combo_type != SlotSpinResult.ComboType.THREE_OF_A_KIND and spin.combo_type != SlotSpinResult.ComboType.JACKPOT_WILD:
		var payline_ids: Dictionary = {}
		for sym in spin.payline:
			if sym != null:
				payline_ids[sym.symbol_id] = true
		if payline_ids.has(&"sword") and payline_ids.has(&"shield"):
			acc["atk"] = float(acc["atk"]) + 4.0
			acc["block"] = float(acc["block"]) + 4.0
			status_combo_tags.append("RIPOSTE! +4 Dmg/+4 Blk")
			if report.reaction_callout.is_empty():
				report.reaction_callout = "RIPOSTE! +4/+4"
		if payline_ids.has(&"heart") and payline_ids.has(&"gold"):
			acc["heal"] = float(acc["heal"]) + 3.0
			acc["gold"] = float(acc["gold"]) + 5.0
			status_combo_tags.append("TITHE! +3HP/+5G")
			if report.reaction_callout.is_empty():
				report.reaction_callout = "TITHE! +3HP/+5G"
		if payline_ids.has(&"potion") and (payline_ids.has(&"sword") or payline_ids.has(&"lightning") or payline_ids.has(&"shield")):
			acc["atk"] = float(roundi(float(acc["atk"]) * 1.25))
			acc["block"] = float(roundi(float(acc["block"]) * 1.25))
			status_combo_tags.append("BREW SURGE +25%!")

	var log_parts: PackedStringArray = []
	if was_fever:
		log_parts.append("FEVER x1.25!")
	if hot_mult > 1.0:
		log_parts.append("HOT HAND x%.2f!" % hot_mult)
	for tag in status_combo_tags:
		log_parts.append(tag)
	if spin.wager_active:
		log_parts.append("WAGER x1.5!")
	if not report.jackpot_name.is_empty():
		log_parts.append(report.jackpot_name)

	var self_dmg: int = int(acc["self_dmg"])
	if self_dmg > 0:
		var recoil := player.apply_damage(self_dmg, false, true)
		report.player_self_damage = int(recoil["hp_lost"])
		log_parts.append("Curse -%d HP" % report.player_self_damage)

	if player.is_alive():
		var heal_raw := roundi(float(acc["heal"]))
		var overheal := 0
		if heal_raw > 0:
			var missing := maxi(0, player.max_hp - player.current_hp)
			overheal = maxi(0, heal_raw - missing)
			report.player_healed = player.heal(heal_raw)
			if report.player_healed > 0:
				log_parts.append("+%d HP" % report.player_healed)
			if relic_mgr != null:
				var heal_blk := relic_mgr.get_heal_block_bonus()
				if heal_blk > 0:
					acc["block"] = float(acc["block"]) + float(heal_blk)

		# Lifeblood Surge 3x Heart converts overheal 1:1 into bonus Block.
		if spin.combo_type == SlotSpinResult.ComboType.THREE_OF_A_KIND and spin.matched_symbol != null and spin.matched_symbol.symbol_id == &"heart":
			acc["block"] = float(acc["block"]) + float(maxi(5, overheal))

		var blk := roundi(float(acc["block"]))
		if blk > 0:
			report.player_block_gained = player.add_block(blk)
			log_parts.append("+%d Blk" % report.player_block_gained)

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

			var crit_mult := player.crit_multiplier
			if is_crit and relic_mgr != null and relic_mgr.has_synergy(&"storm_executioner"):
				crit_mult += 0.25

			var status_mult := player.get_outgoing_damage_multiplier() * enemy.get_incoming_damage_multiplier()
			var final_dmg := maxi(1, roundi(float(acc["atk"]) * status_mult * (crit_mult if is_crit else 1.0)))
			var hit := enemy.apply_damage(final_dmg, is_crit, bool(acc["ignore_enemy_block"]))
			report.damage_to_enemy = int(hit["incoming"])
			report.enemy_blocked = int(hit["blocked"])
			report.enemy_hp_lost = int(hit["hp_lost"])
			report.was_critical_hit = is_crit

			var prefix := "Crit! " if is_crit else ""
			if report.enemy_blocked > 0:
				log_parts.insert(0, "%s%d dmg (%d blk)" % [prefix, report.enemy_hp_lost, report.enemy_blocked])
			else:
				log_parts.insert(0, "%s%d dmg" % [prefix, report.enemy_hp_lost])

			if is_crit and relic_mgr != null:
				var crit_heal := relic_mgr.get_on_crit_heal()
				if crit_heal > 0:
					var drained := player.heal(crit_heal)
					report.player_healed += drained
					if drained > 0:
						log_parts.append("Drain +%d HP" % drained)

		# Apply post-hit status effects from player 3x combos and Potion cleanse
		var had_vuln_before := enemy.get_status(&"vulnerable") > 0
		if spin.combo_type == SlotSpinResult.ComboType.THREE_OF_A_KIND and spin.matched_symbol != null:
			match spin.matched_symbol.symbol_id:
				&"sword":
					report.is_aoe_hit = true
					if enemy.is_alive():
						enemy.add_status(&"bleed", 3)
						log_parts.append("+3 Bleed")
				&"lightning":
					report.is_aoe_hit = true
					if enemy.is_alive():
						enemy.add_status(&"vulnerable", 2)
						log_parts.append("+2 Vuln")
				&"heart":
					player.add_status(&"regen", 2)
					log_parts.append("+2 Regen")

		if spin.matched_symbol != null and spin.matched_symbol.symbol_id == &"potion" and spin.is_winning_spin:
			if player.cleanse_negative_status(1) > 0:
				log_parts.append("Cleansed!")

		# Elemental Reaction 1 — Shatter Shock: Lightning vs pre-existing Vulnerable enemy deals +8 piercing & STUNS 1 turn!
		if bool(acc["touched_lightning"]) and had_vuln_before and enemy.is_alive() and enemy.get_status(&"vulnerable") > 0:
			var shat := enemy.apply_damage(8, false, true)
			var shat_lost := int(shat["hp_lost"])
			report.damage_to_enemy += int(shat["incoming"])
			report.enemy_hp_lost += shat_lost
			enemy.statuses[&"vulnerable"] = maxi(0, enemy.get_status(&"vulnerable") - 1)
			if enemy.statuses[&"vulnerable"] <= 0:
				enemy.statuses.erase(&"vulnerable")
			enemy.add_status(&"stun", 1)
			report.reaction_callout = "SHATTER SHOCK! +%d & STUN" % shat_lost
			report.sfx_cue = &"lightning_strike"
			log_parts.append("SHATTER SHOCK +%d (STUN!)" % shat_lost)

		# Elemental Reaction 2 — Rotting Burst (Necrosis): Bleed + Poison triggers 2.5x piercing AoE detonation!
		if enemy.is_alive() and enemy.get_status(&"bleed") > 0 and enemy.get_status(&"poison") > 0:
			var bld_s := enemy.get_status(&"bleed")
			var psn_s := enemy.get_status(&"poison")
			var burst_dmg := maxi(10, roundi(float(bld_s + psn_s) * 2.5))
			var nec := enemy.apply_damage(burst_dmg, false, true)
			var nec_lost := int(nec["hp_lost"])
			report.damage_to_enemy += int(nec["incoming"])
			report.enemy_hp_lost += nec_lost
			report.is_aoe_hit = true
			enemy.statuses.erase(&"bleed")
			enemy.statuses.erase(&"poison")
			enemy.statuses_changed.emit()
			report.reaction_callout = "ROTTING BURST! +%d" % nec_lost
			log_parts.append("NECROSIS +%d!" % nec_lost)

		var next_buff := float(acc["next_crit_buff"])
		if next_buff > 0.0:
			player.add_bonus_crit(next_buff)
			log_parts.append("+Crit Buff")

		# Vampire Fang relic: +2 HP heal on any 3-of-a-Kind combo.
		if (
			spin.combo_type == SlotSpinResult.ComboType.THREE_OF_A_KIND
			and relic_mgr != null
			and relic_mgr.has_relic(&"vampire_fang")
		):
			var fang_heal := player.heal(2)
			report.player_healed += fang_heal
			if fang_heal > 0:
				log_parts.append("Fang +%d HP" % fang_heal)

		# Symbol Enchant triggers (Reel Smith enchants on matched payline symbols).
		if not player.symbol_enchants.is_empty():
			var seen_syms: Dictionary = {}
			for sym in spin.payline:
				if sym == null or seen_syms.has(sym.symbol_id):
					continue
				seen_syms[sym.symbol_id] = true
				var ench := player.get_symbol_enchant(sym.symbol_id)
				match ench:
					&"vampiric":
						var vh := player.heal(3)
						report.player_healed += vh
						if vh > 0:
							log_parts.append("Vamp +%d HP" % vh)
					&"chain_lightning":
						if enemy != null and enemy.is_alive():
							var ch_hit := enemy.apply_damage(4, false, true)
							var ch_lost := int(ch_hit["hp_lost"])
							report.enemy_hp_lost += ch_lost
							log_parts.append("Shock +%d" % ch_lost)
					&"gilded":
						player.add_gold(6)
						report.player_gold_gained += 6
						log_parts.append("Gilded +6G")
					&"warded":
						player.add_block(4)
						report.player_block_gained += 4
						log_parts.append("Warded +4 Blk")

		# Trigger-based Subclass Perks & Run Mutators.
		if report.was_critical_hit:
			if player.has_perk(&"rogue_midas_edge"):
				player.add_gold(5)
				report.player_gold_gained += 5
				log_parts.append("Midas +5G")
			if player.has_perk(&"stormcaller_static_charge"):
				player.add_ultimate_charge(1)
				log_parts.append("Static +1 Ult")
		if report.player_healed > 0 and player.has_perk(&"paladin_radiant_ward"):
			player.add_block(4)
			report.player_block_gained += 4
			log_parts.append("Radiant +4 Blk")
		if report.player_gold_gained > 0 and player.has_curse(&"double_gold_pact"):
			var bonus_g := report.player_gold_gained
			player.add_gold(bonus_g)
			report.player_gold_gained += bonus_g
			log_parts.append("Furnace x2G")
		if player.has_curse(&"vampire_reels_mutator") and report.enemy_hp_lost > 0:
			var vr_h := player.heal(3)
			report.player_healed += vr_h
			if vr_h > 0:
				log_parts.append("Vampire +%d HP" % vr_h)
		if player.has_curse(&"glass_cannon_mutator") and report.enemy_hp_lost > 0 and enemy != null and enemy.is_alive():
			var gc_extra := maxi(1, roundi(float(report.enemy_hp_lost) * 0.50))
			var gc_hit := enemy.apply_damage(gc_extra, false, true)
			report.enemy_hp_lost += int(gc_hit["hp_lost"])
			log_parts.append("Glass +%d" % int(gc_hit["hp_lost"]))

	if report.player_self_damage > 0 and player.has_perk(&"warlock_hex_shield"):
		player.add_block(5)
		report.player_block_gained += 5
		log_parts.append("Hex Shield +5 Blk")

	# Update Fever Mode streak (3 consecutive winning spins, or 2 with Fever Chalice relic).
	if spin.is_winning_spin and spin.combo_type != SlotSpinResult.ComboType.HAZARD_PAIR and spin.combo_type != SlotSpinResult.ComboType.HAZARD_TRIPLE:
		player.win_streak += 1
		var fever_req := 2 if (relic_mgr != null and relic_mgr.has_relic(&"fever_chalice")) else 3
		if player.win_streak >= fever_req and not player.is_in_fever():
			player.fever_turns = 2
			player.win_streak = 0
			log_parts.append("FEVER MODE! (2T)")
	else:
		player.win_streak = 0

	report.combat_log_line = " | ".join(log_parts) if not log_parts.is_empty() else "No combat effect"
	report.sfx_cue = _pick_player_sfx(report)
	return report


static func _apply_special_triple_jackpot(
	sym: SlotSymbolData,
	player: CombatantState,
	acc: Dictionary,
	report: CombatActionReport
) -> void:
	if sym == null:
		return
	match sym.symbol_id:
		&"sword":
			acc["ignore_enemy_block"] = true
			acc["atk"] = float(acc["atk"]) + 4.0
			report.jackpot_name = "Cleave Jackpot!"
		&"lightning":
			acc["guaranteed_crit"] = true
			acc["next_crit_buff"] = float(acc["next_crit_buff"]) + 0.30
			report.jackpot_name = "Tempest Jackpot!"
		&"diamond":
			acc["gold"] = float(acc["gold"]) + 10.0
			acc["block"] = float(acc["block"]) + 6.0
			report.jackpot_name = "Vault Jackpot!"
		&"shield":
			var slam_dmg := float(player.defense) * 1.30 * TRIPLE_SCALE * 0.85
			acc["atk"] = float(acc["atk"]) + slam_dmg
			report.jackpot_name = "Bulwark Slam!"
		&"heart":
			report.jackpot_name = "Lifeblood Surge!"
		&"potion":
			report.bonus_holds_restored = 1
			acc["next_crit_buff"] = float(acc["next_crit_buff"]) + 0.15
			report.jackpot_name = "Elixir Jackpot (+1 Hold)!"
		&"gold":
			acc["gold"] = float(acc["gold"]) + 8.0
			acc["atk"] = float(acc["atk"]) + 7.0
			report.jackpot_name = "Coin Avalanche!"


static func _apply_relic_and_synergy_modifiers(
	spin: SlotSpinResult,
	player: CombatantState,
	acc: Dictionary,
	report: CombatActionReport,
	relic_mgr: RelicManager
) -> void:
	if relic_mgr == null:
		return

	if bool(acc["touched_sword"]):
		acc["atk"] = float(acc["atk"]) + float(relic_mgr.get_sword_flat_bonus())
	if bool(acc["touched_lightning"]):
		acc["atk"] = float(acc["atk"]) + float(relic_mgr.get_lightning_flat_bonus())
	if bool(acc["touched_gold"]):
		acc["gold"] = float(acc["gold"]) + float(relic_mgr.get_extra_gold_on_gold_symbol())

	if relic_mgr.has_gold_scaling_damage() and (bool(acc["touched_gold"]) or float(acc["atk"]) > 0.0):
		@warning_ignore("integer_division")
		acc["atk"] = float(acc["atk"]) + float(mini(10, player.gold / 8))

	if relic_mgr.has_synergy(&"golden_highroller") and spin.is_winning_spin:
		acc["gold"] = float(acc["gold"]) + 3.0
		if float(acc["atk"]) > 0.0:
			@warning_ignore("integer_division")
			acc["atk"] = float(acc["atk"]) + float(mini(12, player.gold / 10))

	if relic_mgr.has_synergy(&"crimson_alchemist") and float(acc["heal"]) > 0.0:
		acc["heal"] = float(acc["heal"]) * 1.25

	if spin.combo_type == SlotSpinResult.ComboType.THREE_OF_A_KIND and relic_mgr.has_super_jackpot():
		acc["atk"] = float(acc["atk"]) + 8.0
		acc["block"] = float(acc["block"]) + 6.0
		acc["gold"] = float(acc["gold"]) + 5.0
		report.jackpot_name = "Prismatic " + (report.jackpot_name if not report.jackpot_name.is_empty() else "Jackpot!")


static func _resolve_wild_jackpot(
	spin: SlotSpinResult,
	player: CombatantState,
	enemy: CombatantState,
	report: CombatActionReport,
	relic_mgr: RelicManager = null
) -> CombatActionReport:
	var crit_mult := player.crit_multiplier
	if relic_mgr != null and relic_mgr.has_synergy(&"storm_executioner"):
		crit_mult += 0.25

	var dmg_f := float(player.attack) * 2.2 * crit_mult
	var blk_f := float(player.defense) * 1.8
	var heal_f := float(player.heal_power) * 1.5
	var gold_amt := 15

	if relic_mgr != null:
		if relic_mgr.has_super_jackpot():
			dmg_f += 8.0
			blk_f += 6.0
			gold_amt += 5
		if relic_mgr.has_synergy(&"golden_highroller"):
			gold_amt += 3
			@warning_ignore("integer_division")
			dmg_f += float(mini(12, player.gold / 10))
		if relic_mgr.has_synergy(&"crimson_alchemist"):
			heal_f *= 1.25
			blk_f += 3.0

	if spin != null:
		dmg_f += float(spin.bonus_line_damage)
		blk_f += float(spin.bonus_line_block)
		gold_amt += spin.bonus_line_gold
		if spin.wager_active:
			dmg_f *= 1.5
			blk_f *= 1.5
			heal_f *= 1.5

	var was_fever := player.is_in_fever()
	if was_fever:
		dmg_f *= 1.25
		gold_amt += 5
		player.fever_turns = maxi(0, player.fever_turns - 1)

	var dmg := maxi(1, roundi(dmg_f))
	var blk := maxi(1, roundi(blk_f))
	var heal_amt := maxi(1, roundi(heal_f))

	player.consume_bonus_crit()
	var hit := enemy.apply_damage(dmg, true, true)
	report.damage_to_enemy = int(hit["incoming"])
	report.enemy_blocked = int(hit["blocked"])
	report.enemy_hp_lost = int(hit["hp_lost"])
	report.was_critical_hit = true
	report.player_block_gained = player.add_block(blk)
	report.player_healed = player.heal(heal_amt)
	if relic_mgr != null and relic_mgr.get_on_crit_heal() > 0:
		report.player_healed += player.heal(relic_mgr.get_on_crit_heal())
	report.player_gold_gained = player.add_gold(gold_amt)
	report.jackpot_name = "Devil's Grand Jackpot!"

	# Shared Fever streak increment on winning Jackpot.
	player.win_streak += 1
	var fever_req := 2 if (relic_mgr != null and relic_mgr.has_relic(&"fever_chalice")) else 3
	if player.win_streak >= fever_req and not player.is_in_fever():
		player.fever_turns = 2
		player.win_streak = 0

	var prefix := ""
	if was_fever:
		prefix += "FEVER x1.25! | "
	if spin != null and spin.wager_active:
		prefix += "WAGER x1.5! | "
	report.combat_log_line = "%sJackpot Crit! %d dmg | +%d Blk | +%d HP | +%dG" % [
		prefix,
		report.enemy_hp_lost,
		report.player_block_gained,
		report.player_healed,
		report.player_gold_gained,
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
	scale *= player.get_symbol_power_mult(sym.symbol_id)
	match sym.symbol_id:
		&"sword":
			acc["atk"] = float(acc["atk"]) + float(player.attack) * 1.15 * scale
			acc["touched_sword"] = true
			if is_triple:
				acc["crit_affinity"] = float(acc["crit_affinity"]) + 0.25
		&"lightning":
			acc["atk"] = float(acc["atk"]) + float(player.attack + 1) * 1.10 * scale
			acc["crit_affinity"] = float(acc["crit_affinity"]) + 0.35
			acc["touched_lightning"] = true
			if is_triple:
				acc["guaranteed_crit"] = true
		&"diamond":
			acc["atk"] = float(acc["atk"]) + float(player.attack + 3) * 1.15 * scale
			acc["gold"] = float(acc["gold"]) + 6.0 * scale
			acc["crit_affinity"] = float(acc["crit_affinity"]) + 0.20
			acc["touched_gold"] = true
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
			acc["touched_gold"] = true
		&"wild":
			acc["atk"] = float(acc["atk"]) + float(player.attack) * 1.10 * scale
			acc["block"] = float(acc["block"]) + float(player.defense) * 0.80 * scale
		&"skull":
			acc["self_dmg"] = int(acc["self_dmg"]) + maxi(2, roundi(2.5 * scale))


static func resolve_enemy_intent(
	intent: Dictionary,
	enemy: CombatantState,
	player: CombatantState,
	rng: RandomNumberGenerator,
	relic_mgr: RelicManager = null
) -> CombatActionReport:
	var report := CombatActionReport.new()
	if enemy == null or player == null or not enemy.is_alive() or not player.is_alive():
		return report

	# Stunned enemy skips its entire action and loses 1 Stun stack!
	if enemy.get_status(&"stun") > 0:
		enemy.statuses[&"stun"] = maxi(0, enemy.get_status(&"stun") - 1)
		if enemy.statuses[&"stun"] <= 0:
			enemy.statuses.erase(&"stun")
		enemy.statuses_changed.emit()
		report.combat_log_line = "%s is STUNNED and misses its turn!" % enemy.display_name
		return report

	enemy.clear_block()

	var raw_dmg: int = int(intent.get("damage", 0))
	var hits: int = maxi(1, int(intent.get("hits", 1)))
	var raw_blk: int = int(intent.get("block", 0))
	var raw_self_heal: int = int(intent.get("self_heal", 0))
	var status_to_player: StringName = intent.get("apply_status", &"")
	var status_stacks: int = int(intent.get("status_stacks", 0))
	var self_status: StringName = intent.get("self_status", &"")
	var self_status_stacks: int = int(intent.get("self_status_stacks", 0))
	var drain_hold: int = int(intent.get("drain_hold", 0))
	var lock_reel: int = int(intent.get("lock_reel", -1))
	var lock_reel_spins: int = int(intent.get("lock_reel_spins", 0))
	var steal_block: int = int(intent.get("steal_block", 0))
	var steal_gold: int = int(intent.get("steal_gold", 0))
	var corrupt_kind: StringName = intent.get("corrupt_cell", &"")
	var corrupt_turns: int = int(intent.get("corrupt_turns", 0))
	var move_name: String = String(intent.get("label", "Strike"))
	var parts: PackedStringArray = []

	if raw_dmg > 0:
		var total_incoming := 0
		var total_blocked := 0
		var total_hp_lost := 0
		var any_crit := false
		var status_mult := enemy.get_outgoing_damage_multiplier() * player.get_incoming_damage_multiplier()
		if player.has_curse(&"glass_cannon_mutator"):
			status_mult *= 1.50

		for _h in range(hits):
			if not player.is_alive():
				break
			var is_crit := enemy.crit_chance > 0.0 and rng.randf() < enemy.crit_chance
			if is_crit:
				any_crit = true
			var scaled_dmg := maxi(1, roundi(float(raw_dmg) * status_mult * (enemy.crit_multiplier if is_crit else 1.0)))
			var hit := player.apply_damage(scaled_dmg, is_crit, false)
			total_incoming += int(hit["incoming"])
			total_blocked += int(hit["blocked"])
			total_hp_lost += int(hit["hp_lost"])

		player.battle_damage_taken += total_hp_lost
		report.enemy_damage_to_player = total_incoming
		report.player_blocked = total_blocked
		report.player_hp_lost = total_hp_lost
		report.enemy_was_crit = any_crit

		var crit_tag := "Crit! " if any_crit else ""
		var hit_tag := (" x%d" % hits) if hits > 1 else ""
		if report.player_hp_lost == 0 and report.player_blocked > 0:
			parts.append("%s%s%s blocked (%d)" % [crit_tag, enemy.display_name, hit_tag, report.player_blocked])
		elif report.player_blocked > 0:
			parts.append("%s%s %s%s: -%d HP (%d blk)" % [
				crit_tag,
				enemy.display_name,
				move_name,
				hit_tag,
				report.player_hp_lost,
				report.player_blocked,
			])
		else:
			parts.append("%s%s %s%s: -%d HP" % [crit_tag, enemy.display_name, move_name, hit_tag, report.player_hp_lost])

		# Iron Bastion Synergy: reflect 50% of blocked damage as piercing Thorns!
		if report.player_blocked > 0 and relic_mgr != null and relic_mgr.has_synergy(&"iron_bastion") and enemy.is_alive():
			var thorns := maxi(1, roundi(float(report.player_blocked) * 0.50))
			var th_hit := enemy.apply_damage(thorns, false, true)
			report.thorns_damage_to_enemy += int(th_hit["hp_lost"])
			parts.append("Thorns %d dmg" % int(th_hit["hp_lost"]))

		# Ironclad Trigger Perk: Thorns Plate reflects 4 piercing damage whenever struck.
		if total_incoming > 0 and player.has_perk(&"ironclad_thorns_plate") and enemy.is_alive():
			var plate_hit := enemy.apply_damage(4, false, true)
			var plate_dmg := int(plate_hit["hp_lost"])
			if plate_dmg > 0:
				report.thorns_damage_to_enemy += plate_dmg
				parts.append("Plate Thorns %d" % plate_dmg)

	if raw_blk > 0 and enemy.is_alive():
		report.enemy_block_gained = enemy.add_block(raw_blk)
		parts.append("+%d Blk" % report.enemy_block_gained)

	if raw_self_heal > 0 and enemy.is_alive():
		var eh := enemy.heal(raw_self_heal)
		if eh > 0:
			parts.append("+%d Enemy HP" % eh)

	if not status_to_player.is_empty() and status_stacks > 0 and player.is_alive() and enemy.is_alive():
		player.add_status(status_to_player, status_stacks)
		var badge: String = CombatantState.STATUS_BADGE_LABELS.get(status_to_player, String(status_to_player).to_upper())
		parts.append("+%d %s" % [status_stacks, badge])

	if not self_status.is_empty() and self_status_stacks > 0 and enemy.is_alive():
		enemy.add_status(self_status, self_status_stacks)
		var sbadge: String = CombatantState.STATUS_BADGE_LABELS.get(self_status, String(self_status).to_upper())
		parts.append("Enemy +%d %s" % [self_status_stacks, sbadge])

	if drain_hold > 0 and player.is_alive() and enemy.is_alive():
		report.bonus_holds_restored = -drain_hold
		parts.append("-%d Hold" % drain_hold)

	if lock_reel >= 0 and lock_reel_spins > 0 and player.is_alive() and enemy.is_alive():
		report.lock_reel_index = lock_reel
		report.lock_reel_spins = lock_reel_spins
		parts.append("Lock R%d (%d)" % [lock_reel + 1, lock_reel_spins])

	if steal_block > 0 and player.is_alive() and enemy.is_alive() and player.block > 0:
		var stolen := mini(steal_block, player.block)
		player.block = maxi(0, player.block - stolen)
		enemy.add_block(stolen)
		parts.append("Stole %d Blk" % stolen)

	if steal_gold > 0 and player.is_alive() and enemy.is_alive() and player.gold > 0:
		var taken := mini(steal_gold, player.gold)
		player.gold = maxi(0, player.gold - taken)
		player.gold_changed.emit(player.gold)
		enemy.stolen_gold += taken
		parts.append("Stole %dG" % taken)

	if not corrupt_kind.is_empty() and corrupt_turns > 0 and player.is_alive() and enemy.is_alive():
		report.corrupt_cell_kind = corrupt_kind
		report.corrupt_cell_turns = corrupt_turns
		parts.append("%s Cell (%dT)" % [String(corrupt_kind).capitalize(), corrupt_turns])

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


static func resolve_class_ultimate(player: CombatantState, enemy: CombatantState) -> Dictionary:
	var rep := CombatActionReport.new()
	var msg := ""
	var sfx: StringName = &"combat_crit"
	var sfx_pitch := 1.0
	var bonus_holds := 0
	var bonus_rerolls := 0
	var coins_vfx := 0

	match player.hero_class_id:
		"ironclad":
			var b := player.add_block(10)
			rep.player_block_gained = b
			if enemy != null and enemy.is_alive():
				var hit := enemy.apply_damage(player.attack + player.block, true, false)
				rep.damage_to_enemy = int(hit["incoming"])
				rep.enemy_hp_lost = int(hit["hp_lost"])
				rep.was_critical_hit = true
			msg = "ULTIMATE: Aegis Slam! +%d Blk, %d Crit dmg!" % [b, rep.enemy_hp_lost]
		"gilded_rogue":
			player.add_gold(15)
			bonus_holds = 1
			bonus_rerolls = 1
			player.add_bonus_crit(0.40, 2)
			rep.player_gold_gained = 15
			coins_vfx = 15
			msg = "ULTIMATE: Loaded Hand! +15G, +1 Hold, +1 Reroll, +40% Crit (2t)!"
			sfx = &"coin_burst"
		"stormcaller":
			if enemy != null and enemy.is_alive():
				var dmg := maxi(8, roundi(float(player.attack) * 2.2))
				var hit := enemy.apply_damage(dmg, true, true)
				enemy.add_status(&"vulnerable", 2)
				rep.damage_to_enemy = int(hit["incoming"])
				rep.enemy_hp_lost = int(hit["hp_lost"])
				rep.was_critical_hit = true
			msg = "ULTIMATE: Arcane Tempest! %d Crit Lightning + 2 Vuln!" % rep.enemy_hp_lost
			sfx = &"lightning_strike"
			sfx_pitch = 1.15
		"paladin":
			var h := player.heal(20)
			var cl := player.cleanse_negative_status(3)
			var b := player.add_block(10)
			rep.player_healed = h
			rep.player_block_gained = b
			msg = "ULTIMATE: Divine Light! +%d HP, +%d Blk, Cleansed %d!" % [h, b, cl]
			sfx = &"combat_heal"
		"warlock":
			var st_count := player.statuses.size() + (enemy.statuses.size() if enemy != null else 0)
			var dmg := 14 + st_count * 6
			var h := player.heal(6)
			rep.player_healed = h
			if enemy != null and enemy.is_alive():
				var hit := enemy.apply_damage(dmg, true, true)
				rep.damage_to_enemy = int(hit["incoming"])
				rep.enemy_hp_lost = int(hit["hp_lost"])
				rep.was_critical_hit = true
			msg = "ULTIMATE: Soul Detonate! %d Shadow dmg & +%d HP drain!" % [rep.enemy_hp_lost, h]
			sfx = &"skull_omen"
			sfx_pitch = 1.15
		_:
			if enemy != null and enemy.is_alive():
				var hit := enemy.apply_damage(player.attack * 2, true, false)
				rep.damage_to_enemy = int(hit["incoming"])
				rep.enemy_hp_lost = int(hit["hp_lost"])
			msg = "ULTIMATE: Power Strike! %d dmg!" % rep.enemy_hp_lost

	return {
		"report": rep,
		"msg": msg,
		"sfx": sfx,
		"sfx_pitch": sfx_pitch,
		"bonus_holds": bonus_holds,
		"bonus_rerolls": bonus_rerolls,
		"coins_vfx": coins_vfx,
	}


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
