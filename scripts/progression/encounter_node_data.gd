class_name EncounterNodeData
extends RefCounted

enum EncounterType { NORMAL, ELITE, TREASURE, MERCHANT, REST, BOSS, MYSTERY }

const MYSTERY_VARIANTS: Array[StringName] = [
	&"bone_dealer",
	&"devils_roulette",
	&"alchemist_cauldron",
	&"gilded_beggar",
	&"rune_forge",
	&"clockwork_smith",
	&"cursed_shrine",
	&"cartographer",
	&"hidden_vault",
]

const MYSTERY_VARIANT_INFO := {
	&"bone_dealer": {"title": "Bone Dealer's Table", "subtitle": "High-stakes gamble, Cursed Anvil, or safe cashout"},
	&"devils_roulette": {"title": "Devil's Roulette", "subtitle": "Bet HP on red or black for gold or loot"},
	&"alchemist_cauldron": {"title": "Alchemist's Cauldron", "subtitle": "Brew a potion or gulp the mystery draught"},
	&"gilded_beggar": {"title": "Gilded Beggar", "subtitle": "Gift gold for a blessing or pass by"},
	&"rune_forge": {"title": "Whispering Rune Forge", "subtitle": "Upgrade a reel symbol at a price"},
	&"clockwork_smith": {"title": "Clockwork Smith", "subtitle": "Recalibrate a drum symbol or temper your blade"},
	&"cursed_shrine": {"title": "Cursed Vault Shrine", "subtitle": "Trade vitality for relics or claim a modest tithe"},
	&"cartographer": {"title": "Blind Cartographer", "subtitle": "Purchase a complete floor chart or claim a Map Fragment"},
	&"hidden_vault": {"title": "Hidden Passage", "subtitle": "A fog-shrouded doorway leading to a 3-room Relic Vault"},
	&"side_relic_sanctum": {"title": "Relic Sanctum", "subtitle": "Claim a guaranteed dungeon Relic before returning to the floor"},
}

var floor_number: int = 1
var stage_index: int = 1
var total_stages: int = 8
var encounter_type: EncounterType = EncounterType.NORMAL
var title: String = ""
var subtitle: String = ""
const ELITE_AFFIXES: Array[StringName] = [&"bulwark", &"brutal", &"warded", &"mending", &"smoldering", &"glacial", &"shrouded"]

var enemy_stats: CombatStatsData = null
var base_enemy_stats: CombatStatsData = null
var affix_id: StringName = &""
var difficulty_scale: float = 1.0
var gold_reward: int = 12
var event_sprite: Texture2D = null
var event_variant: StringName = &"bone_dealer"


func is_combat_encounter() -> bool:
	return (
		encounter_type == EncounterType.NORMAL
		or encounter_type == EncounterType.ELITE
		or encounter_type == EncounterType.BOSS
	)


func get_type_tag() -> String:
	match encounter_type:
		EncounterType.NORMAL:
			return "Normal"
		EncounterType.ELITE:
			return "Elite"
		EncounterType.TREASURE:
			return "Treasure"
		EncounterType.MERCHANT:
			return "Merchant"
		EncounterType.REST:
			return "Rest"
		EncounterType.BOSS:
			return "Boss"
		EncounterType.MYSTERY:
			return "Mystery"
	return "Encounter"


func get_choice_button_label() -> String:
	if is_combat_encounter() and enemy_stats != null:
		return "[%s] %s (%d HP, %d Atk)" % [
			get_type_tag(),
			title,
			enemy_stats.max_hp,
			enemy_stats.base_attack,
		]
	return "[%s] %s: %s" % [get_type_tag(), title, subtitle]
