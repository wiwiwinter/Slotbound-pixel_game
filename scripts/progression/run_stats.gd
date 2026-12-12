class_name RunStats
extends RefCounted

# Per-run highlight tracker shown on the Victory / Defeat summary and stored in run history.

var spins: int = 0
var best_hit: int = 0
var jackpots: int = 0
var crits: int = 0
var kills: int = 0
var damage_dealt: int = 0
var damage_taken: int = 0
var gold_earned: int = 0


func reset() -> void:
	spins = 0
	best_hit = 0
	jackpots = 0
	crits = 0
	kills = 0
	damage_dealt = 0
	damage_taken = 0
	gold_earned = 0


func record_round(
	spin: SlotSpinResult,
	player_report: CombatActionReport,
	enemy_report: CombatActionReport,
	enemy_defeated: bool
) -> void:
	spins += 1
	if player_report != null:
		best_hit = maxi(best_hit, player_report.damage_to_enemy)
		damage_dealt += player_report.enemy_hp_lost
		gold_earned += player_report.player_gold_gained
		if player_report.was_critical_hit:
			crits += 1
		if not player_report.jackpot_name.is_empty():
			jackpots += 1
		elif spin != null and spin.combo_type == SlotSpinResult.ComboType.JACKPOT_WILD:
			jackpots += 1
	if enemy_report != null:
		damage_taken += enemy_report.player_hp_lost
	if enemy_defeated:
		kills += 1


func to_dict() -> Dictionary:
	return {
		"spins": spins,
		"best_hit": best_hit,
		"jackpots": jackpots,
		"crits": crits,
		"kills": kills,
		"damage_dealt": damage_dealt,
		"damage_taken": damage_taken,
		"gold_earned": gold_earned,
	}


func from_dict(data: Dictionary) -> void:
	spins = maxi(0, int(data.get("spins", 0)))
	best_hit = maxi(0, int(data.get("best_hit", 0)))
	jackpots = maxi(0, int(data.get("jackpots", 0)))
	crits = maxi(0, int(data.get("crits", 0)))
	kills = maxi(0, int(data.get("kills", 0)))
	damage_dealt = maxi(0, int(data.get("damage_dealt", 0)))
	damage_taken = maxi(0, int(data.get("damage_taken", 0)))
	gold_earned = maxi(0, int(data.get("gold_earned", 0)))


static func format_summary_lines(data: Dictionary) -> String:
	return (
		"Biggest Hit: %d  |  Jackpots: %d  |  Crits: %d\nEnemies Slain: %d  |  Spins: %d\nDamage Dealt: %d  |  Damage Taken: %d"
		% [
			int(data.get("best_hit", 0)),
			int(data.get("jackpots", 0)),
			int(data.get("crits", 0)),
			int(data.get("kills", 0)),
			int(data.get("spins", 0)),
			int(data.get("damage_dealt", 0)),
			int(data.get("damage_taken", 0)),
		]
	)
