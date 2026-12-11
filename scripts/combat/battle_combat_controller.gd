class_name BattleCombatController
extends Node

signal battle_started(player: CombatantState, enemy: CombatantState)
signal turn_updated(turn_number: int, enemy_intent: Dictionary)
signal round_resolved(
	spin: SlotSpinResult,
	player_report: CombatActionReport,
	enemy_report: CombatActionReport
)
signal battle_ended(is_victory: bool, summary: Dictionary)

enum BattlePhase { PLAYER_READY, PLAYER_SPINNING, VICTORY, DEFEAT }

@export var player_stats: CombatStatsData
@export var enemy_stats: CombatStatsData

var player_state: CombatantState
var enemy_state: CombatantState
var relic_manager: RelicManager = null
var rng := RandomNumberGenerator.new()

var phase: BattlePhase = BattlePhase.PLAYER_READY
var turn_number: int = 1
var current_enemy_intent: Dictionary = {}
var total_damage_dealt: int = 0
var gold_earned_this_battle: int = 0


func _ready() -> void:
	if player_stats == null:
		player_stats = load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	if enemy_stats == null:
		enemy_stats = load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData
	rng.randomize()
	player_state = CombatantState.new(player_stats)
	enemy_state = CombatantState.new(enemy_stats)
	start_new_battle(false)


func set_rng_seed(seed_value: int) -> void:
	rng.seed = seed_value


func bind_relic_manager(rm: RelicManager) -> void:
	relic_manager = rm


func start_new_battle(keep_player_gold: bool = true) -> void:
	if player_state == null:
		player_state = CombatantState.new(player_stats)
	else:
		player_state.reset_for_new_battle(keep_player_gold)

	if enemy_state == null:
		enemy_state = CombatantState.new(enemy_stats)
	else:
		enemy_state.reset_for_new_battle(false)

	turn_number = 1
	total_damage_dealt = 0
	gold_earned_this_battle = 0
	phase = BattlePhase.PLAYER_READY
	if relic_manager != null and relic_manager.get_battle_start_block() > 0:
		player_state.add_block(relic_manager.get_battle_start_block())
	current_enemy_intent = _build_enemy_intent(turn_number)

	battle_started.emit(player_state, enemy_state)
	turn_updated.emit(turn_number, current_enemy_intent)


func start_encounter_battle(target_enemy_stats: CombatStatsData) -> void:
	if player_state == null:
		player_state = CombatantState.new(player_stats)
	else:
		# Preserve ongoing run HP, stats, and Gold across dungeon stages; clear only turn-scoped guard/buffs.
		player_state.clear_block()
		player_state.consume_bonus_crit()

	if target_enemy_stats != null:
		enemy_stats = target_enemy_stats
	enemy_state = CombatantState.new(enemy_stats)

	turn_number = 1
	total_damage_dealt = 0
	gold_earned_this_battle = 0
	phase = BattlePhase.PLAYER_READY
	if relic_manager != null and relic_manager.get_battle_start_block() > 0:
		player_state.add_block(relic_manager.get_battle_start_block())
	current_enemy_intent = _build_enemy_intent(turn_number)

	battle_started.emit(player_state, enemy_state)
	turn_updated.emit(turn_number, current_enemy_intent)


func notify_spin_started() -> void:
	if phase == BattlePhase.PLAYER_READY:
		# Expired player guard from the prior round clears as a new spin begins.
		player_state.clear_block()
		phase = BattlePhase.PLAYER_SPINNING


func resolve_reroll_spin(spin_result: SlotSpinResult) -> void:
	if phase == BattlePhase.VICTORY or phase == BattlePhase.DEFEAT:
		return

	if relic_manager != null and relic_manager.get_reroll_block_bonus() > 0:
		player_state.add_block(relic_manager.get_reroll_block_bonus())

	var player_report := SlotCombatResolver.resolve_player_spin(
		spin_result, player_state, enemy_state, rng, relic_manager
	)
	player_report.combat_log_line = "[Reroll] " + player_report.combat_log_line
	total_damage_dealt += player_report.enemy_hp_lost
	gold_earned_this_battle += player_report.player_gold_gained

	if not enemy_state.is_alive():
		phase = BattlePhase.VICTORY
		round_resolved.emit(spin_result, player_report, null)
		battle_ended.emit(true, _build_battle_summary(true))
		return

	if not player_state.is_alive():
		phase = BattlePhase.DEFEAT
		round_resolved.emit(spin_result, player_report, null)
		battle_ended.emit(false, _build_battle_summary(false))
		return

	phase = BattlePhase.PLAYER_READY
	round_resolved.emit(spin_result, player_report, null)


func resolve_spin_turn(spin_result: SlotSpinResult) -> void:
	if phase == BattlePhase.VICTORY or phase == BattlePhase.DEFEAT:
		return

	# Ensure stale player block is cleared even if resolve_spin_turn is called directly in tests.
	if phase == BattlePhase.PLAYER_READY:
		player_state.clear_block()

	var player_report := SlotCombatResolver.resolve_player_spin(
		spin_result, player_state, enemy_state, rng, relic_manager
	)
	total_damage_dealt += player_report.enemy_hp_lost
	gold_earned_this_battle += player_report.player_gold_gained

	if not enemy_state.is_alive():
		phase = BattlePhase.VICTORY
		round_resolved.emit(spin_result, player_report, null)
		battle_ended.emit(true, _build_battle_summary(true))
		return

	if not player_state.is_alive():
		phase = BattlePhase.DEFEAT
		round_resolved.emit(spin_result, player_report, null)
		battle_ended.emit(false, _build_battle_summary(false))
		return

	var enemy_report := SlotCombatResolver.resolve_enemy_intent(
		current_enemy_intent, enemy_state, player_state, rng, relic_manager
	)
	total_damage_dealt += enemy_report.thorns_damage_to_enemy
	round_resolved.emit(spin_result, player_report, enemy_report)

	if not enemy_state.is_alive():
		phase = BattlePhase.VICTORY
		battle_ended.emit(true, _build_battle_summary(true))
		return

	if not player_state.is_alive():
		phase = BattlePhase.DEFEAT
		battle_ended.emit(false, _build_battle_summary(false))
		return

	turn_number += 1
	current_enemy_intent = _build_enemy_intent(turn_number)
	phase = BattlePhase.PLAYER_READY
	turn_updated.emit(turn_number, current_enemy_intent)


func _build_enemy_intent(turn_idx: int) -> Dictionary:
	var base_atk := enemy_state.attack if enemy_state != null else 7
	var base_def := enemy_state.defense if enemy_state != null else 4
	var pattern_step := (turn_idx - 1) % 3
	match pattern_step:
		0:
			return {
				"id": &"strike",
				"label": "Strike",
				"damage": base_atk,
				"block": 0,
				"display": "Next: Strike %d" % base_atk,
			}
		1:
			var bash_dmg := maxi(1, base_atk - 2)
			var bash_blk := maxi(2, base_def)
			return {
				"id": &"guard_bash",
				"label": "Bash",
				"damage": bash_dmg,
				"block": bash_blk,
				"display": "Next: Bash %d +%d Blk" % [bash_dmg, bash_blk],
			}
		_:
			var heavy_dmg := roundi(float(base_atk) * 1.5)
			return {
				"id": &"heavy_cleave",
				"label": "Cleave",
				"damage": heavy_dmg,
				"block": 0,
				"display": "Next: Cleave %d" % heavy_dmg,
			}


func _build_battle_summary(is_victory: bool) -> Dictionary:
	return {
		"is_victory": is_victory,
		"turns": turn_number,
		"damage_dealt": total_damage_dealt,
		"gold_earned": gold_earned_this_battle,
		"player_hp": player_state.current_hp,
		"player_max_hp": player_state.max_hp,
		"enemy_name": enemy_state.display_name,
		"player_name": player_state.display_name,
	}
