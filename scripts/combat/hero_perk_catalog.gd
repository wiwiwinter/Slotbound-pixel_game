class_name HeroPerkCatalog
extends RefCounted

# In-run Hero Level-Up Perks & Devil's Boss Pacts (risk/reward tradeoffs).

const SYMBOL_ENCHANTS := [
	{"id": &"vampiric", "name": "Vampiric", "desc": "+3 HP heal whenever matched"},
	{"id": &"chain_lightning", "name": "Chain Shock", "desc": "+4 bonus piercing shock dmg"},
	{"id": &"gilded", "name": "Gilded", "desc": "+6 Gold whenever matched"},
	{"id": &"warded", "name": "Warded", "desc": "+4 Block whenever matched"},
]

const BOSS_PACTS := [
	{
		"id": &"devils_ledger",
		"title": "Devil's Ledger",
		"desc": "+3 Atk, +15% Crit | Tradeoff: -8 Max HP",
		"atk": 3,
		"def": 0,
		"crit": 0.15,
		"max_hp": -8,
		"heal": 0,
		"gold": 0,
		"hp_cost": 0,
	},
	{
		"id": &"cursed_furnace",
		"title": "Cursed Furnace",
		"desc": "Double Gold from fights | Tradeoff: 1 Burn cell each fight",
		"atk": 1,
		"def": 0,
		"crit": 0.0,
		"max_hp": 0,
		"heal": 0,
		"gold": 25,
		"hp_cost": 0,
		"curses": [&"double_gold_pact", &"start_burn_cell"],
	},
	{
		"id": &"abyssal_eye",
		"title": "Abyssal Eye",
		"desc": "+20% Crit & +2 Atk | Tradeoff: -12 Max HP",
		"atk": 2,
		"def": 0,
		"crit": 0.20,
		"max_hp": -12,
		"heal": 0,
		"gold": 0,
		"hp_cost": 0,
	},
	{
		"id": &"hellfire_die",
		"title": "Hellfire Die",
		"desc": "+40G & +2 Atk | Tradeoff: Lose 6 HP now",
		"atk": 2,
		"def": 0,
		"crit": 0.0,
		"max_hp": 0,
		"heal": 0,
		"gold": 40,
		"hp_cost": 6,
	},
	{
		"id": &"blood_pact_coin",
		"title": "Blood Pact Coin",
		"desc": "+4 Atk, +10% Crit | Tradeoff: -2 Def",
		"atk": 4,
		"def": -2,
		"crit": 0.10,
		"max_hp": 0,
		"heal": 0,
		"gold": 0,
		"hp_cost": 0,
	},
	{
		"id": &"sovereigns_crown",
		"title": "Sovereign's Crown",
		"desc": "+12 Max HP & Heal +15 | Tradeoff: -20G",
		"atk": 0,
		"def": 0,
		"crit": 0.0,
		"max_hp": 12,
		"heal": 15,
		"gold": -20,
		"hp_cost": 0,
	},
]

const CLASS_PERKS := {
	"ironclad": [
		{"id": &"bastion_plate", "title": "Bastion Plate", "desc": "+3 Def & +6 Max HP", "atk": 0, "def": 3, "crit": 0.0, "max_hp": 6, "heal": 6, "gold": 0},
		{"id": &"warhammer_mastery", "title": "Warhammer Mastery", "desc": "+3 Atk", "atk": 3, "def": 0, "crit": 0.0, "max_hp": 0, "heal": 0, "gold": 0},
		{"id": &"thorns_bastion", "title": "Thorns Bastion", "desc": "+2 Def & +4 Thorns retaliation", "atk": 0, "def": 2, "crit": 0.0, "max_hp": 0, "heal": 0, "gold": 0, "perk_flag": &"ironclad_thorns_plate"},
	],
	"gilded_rogue": [
		{"id": &"shadowblade", "title": "Shadowblade", "desc": "+12% Crit & +2 Atk", "atk": 2, "def": 0, "crit": 0.12, "max_hp": 0, "heal": 0, "gold": 0},
		{"id": &"golden_fleece", "title": "Golden Fleece", "desc": "+35 Gold & +1 Atk", "atk": 1, "def": 0, "crit": 0.0, "max_hp": 0, "heal": 0, "gold": 35},
		{"id": &"midas_edge", "title": "Midas Edge", "desc": "+8% Crit & +5G on every Crit", "atk": 0, "def": 0, "crit": 0.08, "max_hp": 0, "heal": 0, "gold": 0, "perk_flag": &"rogue_midas_edge"},
	],
	"stormcaller": [
		{"id": &"overload", "title": "Overload", "desc": "+14% Crit & +2 Atk", "atk": 2, "def": 0, "crit": 0.14, "max_hp": 0, "heal": 0, "gold": 0},
		{"id": &"arcane_conduit", "title": "Arcane Conduit", "desc": "+3 Atk & +8 Max HP", "atk": 3, "def": 0, "crit": 0.0, "max_hp": 8, "heal": 8, "gold": 0},
		{"id": &"static_charge", "title": "Static Charge", "desc": "+10% Crit & +1 Ult Charge on Crit", "atk": 0, "def": 0, "crit": 0.10, "max_hp": 0, "heal": 0, "gold": 0, "perk_flag": &"stormcaller_static_charge"},
	],
	"paladin": [
		{"id": &"sanctified", "title": "Sanctified", "desc": "+14 Max HP & Heal +14", "atk": 0, "def": 0, "crit": 0.0, "max_hp": 14, "heal": 14, "gold": 0},
		{"id": &"zealous_strike", "title": "Zealous Strike", "desc": "+3 Atk & +2 Def", "atk": 3, "def": 2, "crit": 0.0, "max_hp": 0, "heal": 0, "gold": 0},
		{"id": &"radiant_ward", "title": "Radiant Ward", "desc": "+2 Def & Healing grants +4 Block", "atk": 0, "def": 2, "crit": 0.0, "max_hp": 0, "heal": 0, "gold": 0, "perk_flag": &"paladin_radiant_ward"},
	],
	"warlock": [
		{"id": &"soul_harvest", "title": "Soul Harvest", "desc": "+3 Atk & +8 Max HP", "atk": 3, "def": 0, "crit": 0.0, "max_hp": 8, "heal": 8, "gold": 0},
		{"id": &"eldritch_pact", "title": "Eldritch Pact", "desc": "+12% Crit & +2 Atk", "atk": 2, "def": 0, "crit": 0.12, "max_hp": 0, "heal": 0, "gold": 0},
		{"id": &"hex_shield", "title": "Hex Shield", "desc": "+2 Atk & Skull curses grant +5 Block", "atk": 2, "def": 0, "crit": 0.0, "max_hp": 0, "heal": 0, "gold": 0, "perk_flag": &"warlock_hex_shield"},
	],
}


static func pick_random_enchant(rng: RandomNumberGenerator) -> Dictionary:
	return SYMBOL_ENCHANTS[rng.randi_range(0, SYMBOL_ENCHANTS.size() - 1)]


static func get_perks_for_class(class_id: String) -> Array:
	return CLASS_PERKS.get(class_id, CLASS_PERKS["ironclad"])


static func pick_random_pact(rng: RandomNumberGenerator) -> Dictionary:
	if BOSS_PACTS.is_empty():
		return {}
	return BOSS_PACTS[rng.randi_range(0, BOSS_PACTS.size() - 1)]


static func pick_random_perk(class_id: String, rng: RandomNumberGenerator) -> Dictionary:
	var list := get_perks_for_class(class_id)
	if list.is_empty():
		return {}
	return list[rng.randi_range(0, list.size() - 1)]


static func apply_entry(entry: Dictionary, player: CombatantState) -> String:
	if player == null or entry.is_empty():
		return ""
	var d_atk := int(entry.get("atk", 0))
	var d_def := int(entry.get("def", 0))
	var d_crit := float(entry.get("crit", 0.0))
	var d_mhp := int(entry.get("max_hp", 0))
	var d_heal := int(entry.get("heal", 0))
	var d_gold := int(entry.get("gold", 0))
	var hp_cost := int(entry.get("hp_cost", 0))

	if d_atk != 0:
		player.attack = maxi(1, player.attack + d_atk)
	if d_def != 0:
		player.defense = maxi(0, player.defense + d_def)
	if not is_zero_approx(d_crit):
		player.crit_chance = clampf(player.crit_chance + d_crit, 0.0, 0.95)
	if d_mhp != 0:
		player.max_hp = maxi(15, player.max_hp + d_mhp)
		player.current_hp = clampi(player.current_hp + maxi(0, d_mhp), 1, player.max_hp)
	if d_heal > 0:
		player.heal(d_heal)
	if hp_cost > 0:
		player.current_hp = maxi(1, player.current_hp - hp_cost)
	if d_gold > 0:
		player.add_gold(d_gold)
	elif d_gold < 0:
		player.gold = maxi(0, player.gold + d_gold)
	var pflag: StringName = entry.get("perk_flag", &"")
	if not pflag.is_empty():
		player.add_perk(pflag)
	var curses: Array = entry.get("curses", [])
	for c in curses:
		player.add_curse(c as StringName)

	return "%s applied! (%s)" % [String(entry.get("title", "Perk")), String(entry.get("desc", ""))]
