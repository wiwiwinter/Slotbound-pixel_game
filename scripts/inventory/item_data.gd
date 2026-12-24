class_name ItemData
extends Resource

enum ItemCategory { WEAPON, ARMOR, ACCESSORY, CONSUMABLE }
enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }

@export var item_id: StringName = &""
@export var display_name: String = ""
@export var category: ItemCategory = ItemCategory.WEAPON
@export var rarity: Rarity = Rarity.COMMON
@export var icon: Texture2D
@export_multiline var description: String = ""

@export_group("Equipment Stat Bonuses")
@export var bonus_attack: int = 0
@export var bonus_defense: int = 0
@export var bonus_max_hp: int = 0
@export var bonus_heal_power: int = 0
@export_range(0.0, 1.0, 0.01) var bonus_crit_chance: float = 0.0

@export_group("Slot Machine Probability Bonuses")
@export var symbol_weight_bonuses: Dictionary = {}

@export_group("Consumable Battle Effects")
@export var use_heal: int = 0
@export var use_block: int = 0
@export_range(0.0, 1.0, 0.01) var use_bonus_crit: float = 0.0
@export var use_crit_turns: int = 2
@export var use_bonus_attack: int = 0
@export var use_bonus_defense: int = 0
@export var use_stat_buff_turns: int = 3
@export var use_regen_stacks: int = 0
@export var use_cleanse_debuffs: int = 0
@export var use_hold_charges: int = 0
@export var use_reroll_charges: int = 0
@export var use_reveal_map_rows: int = 0
@export var use_clear_grid_hazards: bool = false
@export var use_no_skull_next_spin: bool = false

@export_group("Economy")
@export var gold_value: int = 15


func is_consumable() -> bool:
	return category == ItemCategory.CONSUMABLE


func get_rarity_name() -> String:
	match rarity:
		Rarity.COMMON:
			return "Common"
		Rarity.UNCOMMON:
			return "Uncommon"
		Rarity.RARE:
			return "Rare"
		Rarity.EPIC:
			return "Epic"
		Rarity.LEGENDARY:
			return "Legendary"
	return "Common"


func get_category_name() -> String:
	match category:
		ItemCategory.WEAPON:
			return "Weapon"
		ItemCategory.ARMOR:
			return "Armor"
		ItemCategory.ACCESSORY:
			return "Accessory"
		ItemCategory.CONSUMABLE:
			return "Consumable"
	return "Item"


func get_rarity_color() -> Color:
	match rarity:
		Rarity.UNCOMMON:
			return UIPalette.semantic_color(&"heal")
		Rarity.RARE:
			return UIPalette.semantic_color(&"rare")
		Rarity.EPIC:
			return UIPalette.semantic_color(&"epic")
		Rarity.LEGENDARY:
			return UIPalette.semantic_color(&"legendary")
	return UIPalette.TEXT_PRIMARY


func format_stat_summary() -> String:
	var parts: PackedStringArray = []
	if is_consumable():
		if use_heal > 0:
			parts.append("Heal +%d HP" % use_heal)
		if use_block > 0:
			parts.append("+%d Blk" % use_block)
		if use_bonus_crit > 0.0:
			parts.append("+%d%% Crit (%dt)" % [roundi(use_bonus_crit * 100.0), maxi(1, use_crit_turns)])
		if use_bonus_attack > 0:
			parts.append("+%d Atk (%dt)" % [use_bonus_attack, maxi(1, use_stat_buff_turns)])
		if use_bonus_defense > 0:
			parts.append("+%d Def (%dt)" % [use_bonus_defense, maxi(1, use_stat_buff_turns)])
		if use_regen_stacks > 0:
			parts.append("+%d Regen" % use_regen_stacks)
		if use_cleanse_debuffs > 0:
			parts.append("Cleanse %d" % use_cleanse_debuffs)
		if use_hold_charges > 0:
			parts.append("+%d Hold" % use_hold_charges)
		if use_reroll_charges > 0:
			parts.append("+%d Reroll" % use_reroll_charges)
		if use_reveal_map_rows > 0:
			parts.append("Scout +%d Row" % use_reveal_map_rows)
		if use_clear_grid_hazards:
			parts.append("Clear Grid Hazards")
		if use_no_skull_next_spin:
			parts.append("No Skull Next Spin")
		return "Use: " + (", ".join(parts) if not parts.is_empty() else "Consumable")

	if bonus_attack != 0:
		parts.append("+%d Atk" % bonus_attack)
	if bonus_defense != 0:
		parts.append("+%d Def" % bonus_defense)
	if bonus_max_hp != 0:
		parts.append("+%d Max HP" % bonus_max_hp)
	if bonus_heal_power != 0:
		parts.append("+%d Heal" % bonus_heal_power)
	if bonus_crit_chance > 0.0:
		parts.append("+%d%% Crit" % roundi(bonus_crit_chance * 100.0))

	for raw_key in symbol_weight_bonuses.keys():
		var w := float(symbol_weight_bonuses[raw_key])
		if absf(w) > 0.01:
			var sym_label := String(raw_key).capitalize()
			parts.append("+%.0f %s Wt" % [w, sym_label])

	return ", ".join(parts) if not parts.is_empty() else "Standard gear"


func format_full_tooltip() -> String:
	var header := "[%s] %s (%s)" % [get_rarity_name(), display_name, get_category_name()]
	var stats_line := format_stat_summary()
	if description.is_empty():
		return "%s\n%s" % [header, stats_line]
	return "%s\n%s\n%s" % [header, stats_line, description]
