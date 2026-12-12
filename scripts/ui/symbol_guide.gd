class_name SymbolGuide
extends RefCounted

# Plain-language rules per symbol, shared by the reel tooltip and the Guide modal.
const ROLE_ATTACK := "ATTACK"
const ROLE_DEFENSE := "DEFENSE"
const ROLE_HEAL := "HEAL"
const ROLE_GOLD := "GOLD"
const ROLE_WILD := "WILD"
const ROLE_HAZARD := "HAZARD"

const ENTRIES := {
	&"sword": {"role": ROLE_ATTACK, "text": "Physical hit scaled by Attack. 3x adds 3 Bleed."},
	&"lightning": {"role": ROLE_ATTACK, "text": "Shock hit, high crit chance. 3x is a sure Crit + 2 Vulnerable."},
	&"diamond": {"role": ROLE_ATTACK, "text": "Heaviest hit, also pays Gold."},
	&"shield": {"role": ROLE_DEFENSE, "text": "Gain Block that absorbs the next enemy hit."},
	&"heart": {"role": ROLE_HEAL, "text": "Restore HP. 3x adds 2 Regen."},
	&"potion": {"role": ROLE_HEAL, "text": "Heal, small Block, next hit +Crit, cleanse 1 debuff."},
	&"gold": {"role": ROLE_GOLD, "text": "Earn coins plus a light poke."},
	&"wild": {"role": ROLE_WILD, "text": "Counts as any symbol except Skull. 3x Wild is a Jackpot."},
	&"skull": {"role": ROLE_HAZARD, "text": "Bad luck. 2x costs 5 HP, 3x costs 10 HP and breaks Block."},
}

const ROLE_ORDER := [ROLE_ATTACK, ROLE_DEFENSE, ROLE_HEAL, ROLE_GOLD, ROLE_WILD, ROLE_HAZARD]


static func get_role(symbol_id: StringName) -> String:
	return String(ENTRIES.get(symbol_id, {}).get("role", ""))


static func get_rule_text(symbol_id: StringName) -> String:
	return String(ENTRIES.get(symbol_id, {}).get("text", ""))


static func get_role_color(role: String) -> Color:
	match role:
		ROLE_ATTACK:
			return UIPalette.TEXT_HP
		ROLE_DEFENSE:
			return UIPalette.TEXT_MANA
		ROLE_HEAL:
			return Color("#9BE3A8")
		ROLE_GOLD, ROLE_WILD:
			return UIPalette.TEXT_GOLD
		ROLE_HAZARD:
			return UIPalette.TEXT_MUTED
	return UIPalette.TEXT_PRIMARY


static func describe(sym: SlotSymbolData, cfg: SlotProbabilityConfig) -> String:
	if sym == null:
		return ""
	var line := "%s (%s): %s" % [sym.display_name, get_role(sym.symbol_id), get_rule_text(sym.symbol_id)]
	if cfg != null:
		var lvl := cfg.get_symbol_level(sym.symbol_id)
		if lvl > 1:
			line += "  Lv%d (+%d%% power)" % [lvl, roundi(float(lvl - 1) * 25.0)]
		line += "  Odds %.0f%%" % cfg.get_probability_percent(sym.symbol_id)
		var bonus := cfg.get_gear_relic_bonus(sym.symbol_id)
		if bonus > 0.05:
			line += " (+ boosted by your upgrades)"
		elif bonus < -0.05:
			line += " (reduced)"
	return line


static func build_paytable_text(cfg: SlotProbabilityConfig) -> String:
	var lines: PackedStringArray = []
	for role in ROLE_ORDER:
		var names: PackedStringArray = []
		for sid in ENTRIES.keys():
			if get_role(sid) != role:
				continue
			var sym := cfg.get_symbol_by_id(sid) if cfg != null else null
			var nm := sym.display_name if sym != null else String(sid).capitalize()
			if cfg != null and cfg.get_gear_relic_bonus(sid) > 0.05:
				nm += "+"
			names.append(nm)
		lines.append("%s: %s" % [role, ", ".join(names)])
	return "\n".join(lines)
