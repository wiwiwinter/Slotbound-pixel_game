class_name BiomeCatalog
extends RefCounted

# Centralized 5-floor biome rules + Floor 6+ seeded endless modifiers.

const BIOMES: Array[Dictionary] = [
	{
		"floor": 1,
		"id": &"ochre_badlands",
		"name": "Ochre Badlands",
		"rule_id": &"badlands_gold",
		"rule_title": "Badlands Bounty",
		"rule_desc": "+2G on winning spins",
		"hazard_bias": &"",
		"opening_reel_lock": false,
	},
	{
		"floor": 2,
		"id": &"ashen_crypt",
		"name": "Ashen Crypt",
		"rule_id": &"crypt_bleed",
		"rule_title": "Ashen Curse",
		"rule_desc": "Burn hazards & +1 Bleed on crits",
		"hazard_bias": &"burn",
		"opening_reel_lock": false,
	},
	{
		"floor": 3,
		"id": &"frozen_vault",
		"name": "Frozen Vault",
		"rule_id": &"vault_wealth",
		"rule_title": "Frozen Treasury",
		"rule_desc": "Frost hazards & +20% combat gold",
		"hazard_bias": &"frost",
		"opening_reel_lock": false,
	},
	{
		"floor": 4,
		"id": &"gilded_crypt",
		"name": "Gilded Crypt",
		"rule_id": &"gilded_curse",
		"rule_title": "Gilded Curse",
		"rule_desc": "Curse hazards & guaranteed Elite affixes",
		"hazard_bias": &"curse",
		"opening_reel_lock": false,
	},
	{
		"floor": 5,
		"id": &"void_floor",
		"name": "Void Floor",
		"rule_id": &"abyssal_charge",
		"rule_title": "Void Shackle",
		"rule_desc": "1 reel locked on fight start; Wild +1 Ult",
		"hazard_bias": &"curse",
		"opening_reel_lock": true,
	},
]

const ENDLESS_MODIFIERS: Array[Dictionary] = [
	{
		"id": &"scorching_drums",
		"title": "Scorching Drums",
		"desc": "Fights open with a Burn cell",
		"hazard_kind": &"burn",
		"opening_reel_lock": false,
		"opening_enemy_block": 0,
	},
	{
		"id": &"frostbite_reels",
		"title": "Frostbite Reels",
		"desc": "Fights open with a Frost cell",
		"hazard_kind": &"frost",
		"opening_reel_lock": false,
		"opening_enemy_block": 0,
	},
	{
		"id": &"cursed_ante",
		"title": "Cursed Ante",
		"desc": "Fights open with a Curse cell",
		"hazard_kind": &"curse",
		"opening_reel_lock": false,
		"opening_enemy_block": 0,
	},
	{
		"id": &"void_shackle",
		"title": "Void Shackle",
		"desc": "Fights open with 1 reel locked for 1 spin",
		"hazard_kind": &"",
		"opening_reel_lock": true,
		"opening_enemy_block": 0,
	},
	{
		"id": &"iron_tide",
		"title": "Iron Tide",
		"desc": "Enemies start combat with +6 Block",
		"hazard_kind": &"",
		"opening_reel_lock": false,
		"opening_enemy_block": 6,
	},
]


static func get_biome(floor_num: int) -> Dictionary:
	var idx := clampi(floor_num - 1, 0, BIOMES.size() - 1)
	if floor_num > BIOMES.size():
		idx = (floor_num - 1) % BIOMES.size()
	return BIOMES[idx]


static func get_endless_modifier(floor_num: int, run_seed: int = 0) -> Dictionary:
	if floor_num < 6:
		return {}
	var idx := absi(run_seed * 13 + floor_num * 7) % ENDLESS_MODIFIERS.size()
	return ENDLESS_MODIFIERS[idx]


static func format_floor_header(floor_num: int, run_seed: int = 0) -> String:
	var b := get_biome(floor_num)
	var bname := String(b.get("name", "Dungeon"))
	var emod := get_endless_modifier(floor_num, run_seed)
	if not emod.is_empty():
		return "Floor %d: %s [%s]" % [floor_num, bname, String(emod.get("title", ""))]
	return "Floor %d Map: %s" % [floor_num, bname]
