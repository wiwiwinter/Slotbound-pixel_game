class_name EncounterNodeData
extends RefCounted

enum EncounterType { NORMAL, ELITE, TREASURE, MERCHANT, REST, BOSS, MYSTERY }

var floor_number: int = 1
var stage_index: int = 1
var total_stages: int = 8
var encounter_type: EncounterType = EncounterType.NORMAL
var title: String = ""
var subtitle: String = ""
var enemy_stats: CombatStatsData = null
var difficulty_scale: float = 1.0
var gold_reward: int = 12
var event_sprite: Texture2D = null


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
