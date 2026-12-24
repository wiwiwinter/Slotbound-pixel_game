class_name RelicCatalog
extends RefCounted

const ALL_RELIC_PATHS := [
	"res://resources/relics/relic_blood_fang.tres",
	"res://resources/relics/relic_thunder_coil.tres",
	"res://resources/relics/relic_greed_idol.tres",
	"res://resources/relics/relic_bone_totem.tres",
	"res://resources/relics/relic_alembic.tres",
	"res://resources/relics/relic_hourglass.tres",
	"res://resources/relics/relic_loaded_die.tres",
	"res://resources/relics/relic_prismatic_crown.tres",
	"res://resources/relics/relic_double_down.tres",
	"res://resources/relics/relic_fever_chalice.tres",
	"res://resources/relics/relic_croupier_magnet.tres",
	"res://resources/relics/relic_vampire_fang.tres",
	"res://resources/relics/relic_weighted_drum.tres",
	"res://resources/relics/relic_wild_seed.tres",
	"res://resources/relics/relic_echo_chamber.tres",
	"res://resources/relics/relic_scouts_lantern.tres",
]

var _all_relics: Array[RelicData] = []
var _by_id: Dictionary = {}


func _init() -> void:
	for path in ALL_RELIC_PATHS:
		var rel := load(path) as RelicData
		if rel != null:
			_all_relics.append(rel)
			_by_id[rel.relic_id] = rel


func get_all_relics() -> Array[RelicData]:
	return _all_relics.duplicate()


func get_relic(relic_id: StringName) -> RelicData:
	return _by_id.get(relic_id) as RelicData


func roll_unowned_relic(
	rng: RandomNumberGenerator,
	owned_ids: Array[StringName],
	min_rarity: int = ItemData.Rarity.UNCOMMON
) -> RelicData:
	var pool: Array[RelicData] = []
	for rel in _all_relics:
		if not owned_ids.has(rel.relic_id) and rel.rarity >= min_rarity:
			pool.append(rel)

	if pool.is_empty():
		for rel in _all_relics:
			if not owned_ids.has(rel.relic_id):
				pool.append(rel)

	if pool.is_empty():
		return null

	return pool[rng.randi_range(0, pool.size() - 1)]
