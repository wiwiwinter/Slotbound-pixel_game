class_name InventoryManager
extends Node

signal inventory_changed
signal item_consumed(item: ItemData, summary_text: String)

enum EquipSlot {
	WEAPON = 0,
	ARMOR = 1,
	ACCESSORY_1 = 2,
	ACCESSORY_2 = 3,
	CONSUMABLE = 4,
}

const EQUIP_SLOT_COUNT := 5
const SLOT_TITLES := ["Weapon", "Armor", "Accessory 1", "Accessory 2", "Consumable"]

@export var max_backpack_size: int = 12

var catalog := ItemCatalog.new()
var equipped: Array[ItemData] = [null, null, null, null, null]
var backpack: Array[ItemData] = []

var _player: CombatantState
var _prob_config: SlotProbabilityConfig


func bind_targets(player: CombatantState, prob_config: SlotProbabilityConfig) -> void:
	_player = player
	_prob_config = prob_config
	recalculate_and_apply_bonuses()


func reset_to_starter_loadout() -> void:
	equipped = [null, null, null, null, null]
	backpack.clear()

	var starter_wpn := catalog.get_item(&"rusted_broadsword")
	var starter_arm := catalog.get_item(&"brigandine_coat")
	var starter_vial := catalog.get_item(&"crimson_vial")
	var starter_charm := catalog.get_item(&"coin_charm")

	equipped[EquipSlot.WEAPON] = starter_wpn
	equipped[EquipSlot.ARMOR] = starter_arm
	equipped[EquipSlot.CONSUMABLE] = starter_vial
	if starter_charm != null:
		backpack.append(starter_charm)

	recalculate_and_apply_bonuses()
	inventory_changed.emit()


func get_occupied_equip_count() -> int:
	var count := 0
	for item in equipped:
		if item != null:
			count += 1
	return count


func get_equipped_item(slot_idx: int) -> ItemData:
	if slot_idx < 0 or slot_idx >= equipped.size():
		return null
	return equipped[slot_idx]


func add_item(item: ItemData) -> bool:
	if item == null or backpack.size() >= max_backpack_size:
		return false
	backpack.append(item)
	inventory_changed.emit()
	return true


func resolve_target_slot_for_item(item: ItemData, preferred_slot: int = -1) -> int:
	if item == null:
		return -1
	match item.category:
		ItemData.ItemCategory.WEAPON:
			return EquipSlot.WEAPON
		ItemData.ItemCategory.ARMOR:
			return EquipSlot.ARMOR
		ItemData.ItemCategory.CONSUMABLE:
			return EquipSlot.CONSUMABLE
		ItemData.ItemCategory.ACCESSORY:
			if preferred_slot == EquipSlot.ACCESSORY_1 or preferred_slot == EquipSlot.ACCESSORY_2:
				return preferred_slot
			if equipped[EquipSlot.ACCESSORY_1] == null:
				return EquipSlot.ACCESSORY_1
			if equipped[EquipSlot.ACCESSORY_2] == null:
				return EquipSlot.ACCESSORY_2
			return EquipSlot.ACCESSORY_1
	return -1


func equip_from_backpack(bag_index: int, preferred_slot: int = -1) -> bool:
	if bag_index < 0 or bag_index >= backpack.size():
		return false
	var incoming := backpack[bag_index]
	var target_slot := resolve_target_slot_for_item(incoming, preferred_slot)
	if target_slot < 0:
		return false

	backpack.remove_at(bag_index)
	var displaced := equipped[target_slot]
	if displaced != null:
		backpack.insert(mini(bag_index, backpack.size()), displaced)

	equipped[target_slot] = incoming
	recalculate_and_apply_bonuses()
	inventory_changed.emit()
	return true


func unequip_slot(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= equipped.size():
		return false
	var item := equipped[slot_idx]
	if item == null or backpack.size() >= max_backpack_size:
		return false

	equipped[slot_idx] = null
	backpack.append(item)
	recalculate_and_apply_bonuses()
	inventory_changed.emit()
	return true


func use_equipped_consumable() -> String:
	var item := equipped[EquipSlot.CONSUMABLE]
	if item == null or not item.is_consumable():
		return ""
	var summary := _apply_consumable_effects(item)
	if summary.is_empty():
		return ""
	equipped[EquipSlot.CONSUMABLE] = null
	item_consumed.emit(item, summary)
	inventory_changed.emit()
	return summary


func use_backpack_consumable(bag_index: int) -> String:
	if bag_index < 0 or bag_index >= backpack.size():
		return ""
	var item := backpack[bag_index]
	if item == null or not item.is_consumable():
		return ""
	var summary := _apply_consumable_effects(item)
	if summary.is_empty():
		return ""
	backpack.remove_at(bag_index)
	item_consumed.emit(item, summary)
	inventory_changed.emit()
	return summary


func _apply_consumable_effects(item: ItemData) -> String:
	if _player == null or not _player.is_alive():
		return ""
	var parts: PackedStringArray = []
	if item.use_heal > 0:
		var healed := _player.heal(item.use_heal)
		parts.append("+%d HP" % healed)
	if item.use_block > 0:
		var blk := _player.add_block(item.use_block)
		parts.append("+%d Blk" % blk)
	if item.use_bonus_crit > 0.0:
		var turns := maxi(1, item.use_crit_turns)
		_player.add_bonus_crit(item.use_bonus_crit, turns)
		parts.append("+%d%% Crit (%dt)" % [roundi(item.use_bonus_crit * 100.0), turns])
	if item.use_bonus_attack > 0 or item.use_bonus_defense > 0:
		var s_turns := maxi(1, item.use_stat_buff_turns)
		_player.add_temp_stat_buff(item.use_bonus_attack, item.use_bonus_defense, s_turns)
		if item.use_bonus_attack > 0:
			parts.append("+%d Atk (%dt)" % [item.use_bonus_attack, s_turns])
		if item.use_bonus_defense > 0:
			parts.append("+%d Def (%dt)" % [item.use_bonus_defense, s_turns])
	if item.use_regen_stacks > 0:
		_player.add_status(&"regen", item.use_regen_stacks)
		parts.append("+%d Regen" % item.use_regen_stacks)
	if item.use_cleanse_debuffs > 0:
		var cleared := _player.cleanse_negative_status(item.use_cleanse_debuffs)
		parts.append("Cleansed %d" % cleared if cleared > 0 else "Purified")
	if item.use_hold_charges > 0:
		parts.append("+%d Hold" % item.use_hold_charges)
	if item.use_reroll_charges > 0:
		parts.append("+%d Reroll" % item.use_reroll_charges)
	if item.use_reveal_map_rows > 0:
		parts.append("Scout +%d Row" % item.use_reveal_map_rows)
	if item.use_clear_grid_hazards:
		parts.append("Cleared Grid Hazards")
	if item.use_no_skull_next_spin:
		parts.append("No Skull Next Spin")

	var detail := ", ".join(parts) if not parts.is_empty() else "Activated"
	return "Used %s (%s)" % [item.display_name, detail]


const SET_DEFS := [
	{
		"id": &"stormcaller_set",
		"name": "Stormcaller Set (2pc)",
		"keywords": ["storm", "thunder", "lightning", "tempest"],
		"desc": "+12% Crit Chance",
		"crit": 0.12,
		"atk": 0,
		"hp": 0,
	},
	{
		"id": &"gilded_sovereign_set",
		"name": "Gilded Sovereign Set (2pc)",
		"keywords": ["gold", "gilded", "crown", "sovereign", "midas"],
		"desc": "+4 Attack, +6 Max HP",
		"crit": 0.0,
		"atk": 4,
		"hp": 6,
	},
	{
		"id": &"blood_oath_set",
		"name": "Blood Oath Set (2pc)",
		"keywords": ["blood", "crimson", "vampire", "cursed"],
		"desc": "+3 Attack, +12 Max HP",
		"crit": 0.0,
		"atk": 3,
		"hp": 12,
	},
]


func format_item_comparison(candidate: ItemData) -> String:
	if candidate == null or candidate.is_consumable():
		return ""
	var slot_idx := 0
	match candidate.category:
		ItemData.ItemCategory.WEAPON:
			slot_idx = 0
		ItemData.ItemCategory.ARMOR:
			slot_idx = 1
		ItemData.ItemCategory.ACCESSORY:
			slot_idx = 2
		_:
			return ""
	var cur := equipped[slot_idx]
	var d_atk := candidate.bonus_attack - (cur.bonus_attack if cur != null else 0)
	var d_def := candidate.bonus_defense - (cur.bonus_defense if cur != null else 0)
	var d_hp := candidate.bonus_max_hp - (cur.bonus_max_hp if cur != null else 0)
	var d_crit := roundi((candidate.bonus_crit_chance - (cur.bonus_crit_chance if cur != null else 0.0)) * 100.0)
	var parts: PackedStringArray = []
	if d_atk != 0:
		parts.append("ATK %+d" % d_atk)
	if d_def != 0:
		parts.append("DEF %+d" % d_def)
	if d_hp != 0:
		parts.append("HP %+d" % d_hp)
	if d_crit != 0:
		parts.append("CRIT %+d%%" % d_crit)
	return ("Delta: " + ", ".join(parts)) if not parts.is_empty() else "Same stats as equipped"


func get_active_set_bonuses() -> Array[Dictionary]:
	var active: Array[Dictionary] = []
	for sdef in SET_DEFS:
		var matches := 0
		var kws: Array = sdef["keywords"]
		for idx in range(EQUIP_SLOT_COUNT):
			var it := equipped[idx]
			if it == null or it.is_consumable():
				continue
			var hay := (String(it.item_id) + " " + it.display_name).to_lower()
			var matched := false
			for kw in kws:
				if hay.contains(String(kw)):
					matched = true
					break
			if matched:
				matches += 1
		if matches >= 2:
			active.append(sdef)
	return active


func recalculate_and_apply_bonuses() -> void:
	var total_atk := 0
	var total_def := 0
	var total_hp := 0
	var total_heal := 0
	var total_crit := 0.0
	var weight_bonuses: Dictionary = {}

	for idx in range(EQUIP_SLOT_COUNT):
		var item := equipped[idx]
		if item == null or item.is_consumable():
			continue
		total_atk += item.bonus_attack
		total_def += item.bonus_defense
		total_hp += item.bonus_max_hp
		total_heal += item.bonus_heal_power
		total_crit += item.bonus_crit_chance
		for raw_key in item.symbol_weight_bonuses.keys():
			var sym_id := StringName(raw_key)
			weight_bonuses[sym_id] = float(weight_bonuses.get(sym_id, 0.0)) + float(item.symbol_weight_bonuses[raw_key])

	for sdef in get_active_set_bonuses():
		total_atk += int(sdef.get("atk", 0))
		total_hp += int(sdef.get("hp", 0))
		total_crit += float(sdef.get("crit", 0.0))

	if _player != null:
		_player.apply_equipment_bonuses(total_atk, total_def, total_hp, total_heal, total_crit)
	if _prob_config != null:
		_prob_config.set_equipment_weight_modifiers(weight_bonuses)
