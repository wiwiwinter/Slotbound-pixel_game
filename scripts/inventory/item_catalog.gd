class_name ItemCatalog
extends RefCounted

const ALL_ITEM_PATHS := [
	"res://resources/items/wpn_rusted_broadsword.tres",
	"res://resources/items/wpn_iron_dagger.tres",
	"res://resources/items/wpn_twin_fangs.tres",
	"res://resources/items/wpn_stormblade.tres",
	"res://resources/items/wpn_sunforged_mace.tres",
	"res://resources/items/wpn_reaver_axe.tres",
	"res://resources/items/wpn_cursed_grimoire.tres",
	"res://resources/items/wpn_excalibur_seven.tres",
	"res://resources/items/wpn_thunderlord_scepter.tres",
	"res://resources/items/arm_brigandine_coat.tres",
	"res://resources/items/arm_leather_jerkin.tres",
	"res://resources/items/arm_shadow_cloak.tres",
	"res://resources/items/arm_gamblers_vest.tres",
	"res://resources/items/arm_thornmail_hauberk.tres",
	"res://resources/items/arm_aegis_plate.tres",
	"res://resources/items/arm_astral_mantle.tres",
	"res://resources/items/arm_sovereign_aegis.tres",
	"res://resources/items/acc_coin_charm.tres",
	"res://resources/items/acc_copper_ring.tres",
	"res://resources/items/acc_ward_signet.tres",
	"res://resources/items/acc_lucky_horseshoe.tres",
	"res://resources/items/acc_crimson_talisman.tres",
	"res://resources/items/acc_vampiric_fang.tres",
	"res://resources/items/acc_diamond_loupe.tres",
	"res://resources/items/acc_croupiers_ring.tres",
	"res://resources/items/acc_crown_of_fortune.tres",
	"res://resources/items/acc_loaded_gauntlets.tres",
	"res://resources/items/acc_clover_signet.tres",
	"res://resources/items/con_crimson_vial.tres",
	"res://resources/items/con_purifying_herbs.tres",
	"res://resources/items/con_emerald_regen_tonic.tres",
	"res://resources/items/con_iron_tonic.tres",
	"res://resources/items/con_loaded_token.tres",
	"res://resources/items/con_berserker_draught.tres",
	"res://resources/items/con_bastion_flask.tres",
	"res://resources/items/con_phoenix_elixir.tres",
	"res://resources/items/con_gamblers_brew.tres",
	"res://resources/items/con_storm_vial.tres",
	"res://resources/items/con_fortune_elixir.tres",
	"res://resources/items/con_void_blood_nectar.tres",
	"res://resources/items/con_elixir_of_destiny.tres",
	"res://resources/items/con_chrono_elixir.tres",
	"res://resources/items/con_map_fragment.tres",
	"res://resources/items/con_reroll_token.tres",
	"res://resources/items/con_hazard_cleanse.tres",
	"res://resources/items/con_lucky_coin.tres",
]

const RARITY_ROLL_WEIGHTS := {
	ItemData.Rarity.COMMON: 42.0,
	ItemData.Rarity.UNCOMMON: 32.0,
	ItemData.Rarity.RARE: 19.0,
	ItemData.Rarity.EPIC: 7.0,
	ItemData.Rarity.LEGENDARY: 2.5,
}

var _items_by_id: Dictionary = {}
var _all_items: Array[ItemData] = []


func _init() -> void:
	for path in ALL_ITEM_PATHS:
		var item := load(path) as ItemData
		if item != null:
			_all_items.append(item)
			_items_by_id[item.item_id] = item


func get_all_items() -> Array[ItemData]:
	return _all_items.duplicate()


func get_item(item_id: StringName) -> ItemData:
	return _items_by_id.get(item_id) as ItemData


func roll_loot_item(
	rng: RandomNumberGenerator,
	min_rarity: int = ItemData.Rarity.COMMON,
	exclude_starter_gear: bool = true,
	legendary_weight_bonus: float = 0.0
) -> ItemData:
	var candidates: Array[ItemData] = []
	for item in _all_items:
		if item.rarity < min_rarity:
			continue
		if exclude_starter_gear and (
			item.item_id == &"rusted_broadsword" or item.item_id == &"brigandine_coat"
		):
			continue
		candidates.append(item)

	if candidates.is_empty():
		return _all_items[0] if not _all_items.is_empty() else null

	var total := 0.0
	for c in candidates:
		total += _rarity_weight(c.rarity, legendary_weight_bonus)

	var roll := rng.randf_range(0.0, total)
	var acc := 0.0
	for c in candidates:
		acc += _rarity_weight(c.rarity, legendary_weight_bonus)
		if roll <= acc:
			return c
	return candidates[0]


func _rarity_weight(rarity: int, legendary_weight_bonus: float) -> float:
	var w := float(RARITY_ROLL_WEIGHTS.get(rarity, 10.0))
	if rarity == ItemData.Rarity.LEGENDARY:
		w += maxf(0.0, legendary_weight_bonus)
	return w


func roll_consumable(rng: RandomNumberGenerator, max_rarity: int = ItemData.Rarity.EPIC) -> ItemData:
	var pool: Array[ItemData] = []
	for item in _all_items:
		if item.is_consumable() and int(item.rarity) <= max_rarity:
			pool.append(item)
	if pool.is_empty():
		return null
	return pool[rng.randi_range(0, pool.size() - 1)]
