class_name RelicData
extends Resource

@export var relic_id: StringName = &""
@export var display_name: String = ""
@export var rarity: ItemData.Rarity = ItemData.Rarity.UNCOMMON
@export var icon: Texture2D
@export_multiline var description: String = ""

@export_group("Luck & Slot Manipulation")
@export var bonus_luck: int = 0
@export var bonus_holds_per_battle: int = 0
@export var bonus_rerolls_per_battle: int = 0
@export var symbol_weight_bonuses: Dictionary = {}
@export var transmute_payline_skull_to: StringName = &""
@export_range(0.0, 1.0, 0.05) var upgrade_potion_to_wild_chance: float = 0.0
@export var reel_weight_multipliers: Dictionary = {}
@export var wild_every_n_spins: int = 0
@export_range(0.0, 0.15, 0.01) var pair_echo_chance: float = 0.0

@export_group("Passive Combat Abilities")
@export var battle_start_block: int = 0
@export var reroll_grants_block: int = 0
@export var on_crit_heal: int = 0
@export var heal_grants_block: int = 0
@export var sword_flat_damage: int = 0
@export var lightning_flat_damage: int = 0
@export var extra_gold_on_match: int = 0
@export var gold_scaling_damage: bool = false
@export var super_jackpot_bonus: bool = false
@export var map_reveal_radius_bonus: int = 0

@export_group("Economy")
@export var gold_value: int = 35


func get_rarity_name() -> String:
	match rarity:
		ItemData.Rarity.COMMON:
			return "Common"
		ItemData.Rarity.UNCOMMON:
			return "Uncommon"
		ItemData.Rarity.RARE:
			return "Rare"
		ItemData.Rarity.EPIC:
			return "Epic"
		ItemData.Rarity.LEGENDARY:
			return "Legendary"
	return "Relic"


func get_rarity_color() -> Color:
	match rarity:
		ItemData.Rarity.UNCOMMON:
			return UIPalette.semantic_color(&"heal")
		ItemData.Rarity.RARE:
			return UIPalette.semantic_color(&"rare")
		ItemData.Rarity.EPIC:
			return UIPalette.semantic_color(&"epic")
		ItemData.Rarity.LEGENDARY:
			return UIPalette.semantic_color(&"legendary")
	return UIPalette.TEXT_PRIMARY


func format_full_tooltip() -> String:
	return "[%s Relic] %s\n%s" % [get_rarity_name(), display_name, description]
