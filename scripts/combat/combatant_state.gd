class_name CombatantState
extends RefCounted

signal hp_changed(current_hp: int, max_hp: int)
signal block_changed(current_block: int)
signal gold_changed(current_gold: int)
signal statuses_changed
signal boss_phase_changed(new_phase: int, phase_title: String)
signal damaged(incoming: int, blocked: int, hp_lost: int, is_crit: bool)
signal healed(amount_restored: int)
signal defeated

const STATUS_BADGE_LABELS := {
	&"bleed": "BLD",
	&"poison": "PSN",
	&"weakened": "WKN",
	&"vulnerable": "VLN",
	&"regen": "RGN",
	&"cursed_reels": "HEX",
}

const NEGATIVE_STATUS_IDS: Array[StringName] = [
	&"cursed_reels",
	&"poison",
	&"bleed",
	&"vulnerable",
	&"weakened",
]

var stats: CombatStatsData
var hero_class_id: String = "ironclad"
var display_name: String = "Combatant"
var max_hp: int = 50
var current_hp: int = 50
var block: int = 0
var attack: int = 7
var defense: int = 5
var heal_power: int = 6
var crit_chance: float = 0.15
var crit_multiplier: float = 1.5
var luck: int = 3
var gold: int = 0
var bonus_crit_chance: float = 0.0

var equip_attack: int = 0
var equip_defense: int = 0
var equip_max_hp: int = 0
var equip_heal_power: int = 0
var equip_crit_chance: float = 0.0
var relic_bonus_luck: int = 0

var statuses: Dictionary = {}
var boss_phase: int = 1
var win_streak: int = 0
var fever_turns: int = 0


func is_in_fever() -> bool:
	return fever_turns > 0


func _init(source_stats: CombatStatsData = null) -> void:
	if source_stats != null:
		load_from_stats(source_stats)


func load_from_stats(source_stats: CombatStatsData) -> void:
	stats = source_stats
	display_name = source_stats.display_name
	max_hp = maxi(1, source_stats.max_hp)
	current_hp = max_hp
	block = 0
	attack = maxi(0, source_stats.base_attack)
	defense = maxi(0, source_stats.base_defense)
	heal_power = maxi(0, source_stats.base_heal_power)
	crit_chance = clampf(source_stats.crit_chance, 0.0, 1.0)
	crit_multiplier = maxf(1.0, source_stats.crit_multiplier)
	luck = maxi(0, source_stats.starting_luck)
	bonus_crit_chance = 0.0
	equip_attack = 0
	equip_defense = 0
	equip_max_hp = 0
	equip_heal_power = 0
	equip_crit_chance = 0.0
	relic_bonus_luck = 0
	statuses.clear()
	boss_phase = 1


func reset_for_new_battle(keep_gold: bool = true) -> void:
	if stats != null:
		var saved_gold := gold if keep_gold else 0
		load_from_stats(stats)
		gold = saved_gold
	else:
		current_hp = max_hp
		block = 0
		bonus_crit_chance = 0.0
		statuses.clear()
		boss_phase = 1
		if not keep_gold:
			gold = 0
	hp_changed.emit(current_hp, max_hp)
	block_changed.emit(block)
	gold_changed.emit(gold)
	statuses_changed.emit()


func is_alive() -> bool:
	return current_hp > 0


func add_status(status_id: StringName, stacks: int) -> void:
	if stacks <= 0 or not is_alive():
		return
	statuses[status_id] = int(statuses.get(status_id, 0)) + stacks
	statuses_changed.emit()


func get_status(status_id: StringName) -> int:
	return int(statuses.get(status_id, 0))


func has_any_status() -> bool:
	return not statuses.is_empty()


func clear_all_statuses() -> void:
	if not statuses.is_empty():
		statuses.clear()
		statuses_changed.emit()


func cleanse_negative_status(max_to_remove: int = 1) -> int:
	var removed := 0
	for sid in NEGATIVE_STATUS_IDS:
		if removed >= max_to_remove:
			break
		if statuses.has(sid):
			statuses.erase(sid)
			removed += 1
	if removed > 0:
		statuses_changed.emit()
	return removed


func get_outgoing_damage_multiplier() -> float:
	return 0.75 if get_status(&"weakened") > 0 else 1.0


func get_incoming_damage_multiplier() -> float:
	return 1.30 if get_status(&"vulnerable") > 0 else 1.0


func process_turn_end_statuses() -> Dictionary:
	if statuses.is_empty() or not is_alive():
		return {"healed": 0, "dot_damage": 0, "summary": ""}

	var healed_amt := 0
	var dot_amt := 0
	var notes: PackedStringArray = []

	var rgn := get_status(&"regen")
	if rgn > 0 and is_alive():
		healed_amt = heal(rgn)
		if healed_amt > 0:
			notes.append("Regen +%d HP" % healed_amt)

	var bld := get_status(&"bleed")
	if bld > 0 and is_alive():
		var hit := apply_damage(bld, false, true)
		var lost := int(hit["hp_lost"])
		dot_amt += lost
		if lost > 0:
			notes.append("Bleed -%d" % lost)

	var psn := get_status(&"poison")
	if psn > 0 and is_alive():
		var hit := apply_damage(psn, false, true)
		var lost := int(hit["hp_lost"])
		dot_amt += lost
		if lost > 0:
			notes.append("Poison -%d" % lost)

	for key in statuses.keys():
		var rem := int(statuses[key]) - 1
		if rem <= 0:
			statuses.erase(key)
		else:
			statuses[key] = rem

	statuses_changed.emit()
	return {
		"healed": healed_amt,
		"dot_damage": dot_amt,
		"summary": ", ".join(notes),
	}


func format_status_badges() -> String:
	if statuses.is_empty():
		return ""
	var parts: PackedStringArray = []
	for sid in STATUS_BADGE_LABELS.keys():
		var val := get_status(sid)
		if val > 0:
			parts.append("%s %d" % [STATUS_BADGE_LABELS[sid], val])
	return " ".join(parts)


func check_and_trigger_boss_phase2() -> Dictionary:
	if not is_alive() or stats == null or not stats.is_boss or boss_phase >= 2:
		return {"triggered": false}

	var threshold := float(max_hp) * stats.boss_phase2_hp_ratio
	if float(current_hp) > threshold:
		return {"triggered": false}

	boss_phase = 2
	attack += stats.boss_phase2_attack_bonus
	if stats.boss_phase2_block_gain > 0:
		add_block(stats.boss_phase2_block_gain)
	if stats.boss_phase2_regen_gain > 0:
		add_status(&"regen", stats.boss_phase2_regen_gain)
	cleanse_negative_status(1)

	boss_phase_changed.emit(boss_phase, stats.boss_phase2_title)
	return {
		"triggered": true,
		"title": stats.boss_phase2_title,
		"atk_bonus": stats.boss_phase2_attack_bonus,
		"block": stats.boss_phase2_block_gain,
	}


func apply_equipment_bonuses(
	new_atk: int,
	new_def: int,
	new_max_hp: int,
	new_heal: int,
	new_crit: float
) -> void:
	attack = maxi(0, attack + (new_atk - equip_attack))
	defense = maxi(0, defense + (new_def - equip_defense))
	heal_power = maxi(0, heal_power + (new_heal - equip_heal_power))
	crit_chance = clampf(crit_chance + (new_crit - equip_crit_chance), 0.0, 0.95)

	var hp_delta := new_max_hp - equip_max_hp
	if hp_delta != 0:
		max_hp = maxi(1, max_hp + hp_delta)
		if is_alive():
			if hp_delta > 0:
				current_hp = mini(max_hp, current_hp + hp_delta)
			else:
				current_hp = clampi(current_hp + hp_delta, 1, max_hp)
		hp_changed.emit(current_hp, max_hp)

	equip_attack = new_atk
	equip_defense = new_def
	equip_max_hp = new_max_hp
	equip_heal_power = new_heal
	equip_crit_chance = new_crit


func apply_relic_luck_bonus(new_bonus_luck: int) -> void:
	luck = maxi(0, luck + (new_bonus_luck - relic_bonus_luck))
	relic_bonus_luck = new_bonus_luck


func get_effective_crit_chance(extra_affinity: float = 0.0) -> float:
	var luck_crit := float(maxi(0, luck - 3)) * 0.015
	return clampf(crit_chance + bonus_crit_chance + luck_crit + extra_affinity, 0.0, 1.0)


func consume_bonus_crit() -> void:
	bonus_crit_chance = 0.0


func add_bonus_crit(amount: float) -> void:
	bonus_crit_chance = clampf(bonus_crit_chance + amount, 0.0, 1.0)


func add_block(amount: int) -> int:
	if amount <= 0 or not is_alive():
		return 0
	block += amount
	block_changed.emit(block)
	return amount


func clear_block() -> void:
	if block != 0:
		block = 0
		block_changed.emit(block)


func add_gold(amount: int) -> int:
	if amount <= 0:
		return 0
	gold += amount
	gold_changed.emit(gold)
	return amount


func apply_damage(incoming_damage: int, is_crit: bool = false, ignore_block: bool = false) -> Dictionary:
	var raw := maxi(0, incoming_damage)
	if raw == 0 or not is_alive():
		return {"incoming": 0, "blocked": 0, "hp_lost": 0, "is_crit": is_crit}

	var blocked := 0
	if not ignore_block and block > 0:
		blocked = mini(block, raw)
		block -= blocked
		block_changed.emit(block)

	var remaining := raw - blocked
	var prev_hp := current_hp
	current_hp = maxi(0, current_hp - remaining)
	var hp_lost := prev_hp - current_hp

	if hp_lost > 0:
		hp_changed.emit(current_hp, max_hp)
	damaged.emit(raw, blocked, hp_lost, is_crit)

	if current_hp == 0 and prev_hp > 0:
		defeated.emit()

	return {
		"incoming": raw,
		"blocked": blocked,
		"hp_lost": hp_lost,
		"is_crit": is_crit,
	}


func heal(amount: int) -> int:
	var raw := maxi(0, amount)
	if raw == 0 or not is_alive():
		return 0
	var prev_hp := current_hp
	current_hp = mini(max_hp, current_hp + raw)
	var restored := current_hp - prev_hp
	if restored > 0:
		hp_changed.emit(current_hp, max_hp)
	healed.emit(restored)
	return restored
