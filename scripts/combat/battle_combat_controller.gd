class_name BattleCombatController
extends Node

signal battle_started(player: CombatantState, enemy: CombatantState)
signal turn_updated(turn_number: int, enemy_intent: Dictionary)
signal boss_phase_shifted(phase_info: Dictionary)
signal fever_triggered(turns_left: int)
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
var prob_config: SlotProbabilityConfig = null
var rng := RandomNumberGenerator.new()

var phase: BattlePhase = BattlePhase.PLAYER_READY
var turn_number: int = 1
var current_enemy_intent: Dictionary = {}
var next_intent_preview: Dictionary = {}
var total_damage_dealt: int = 0
var gold_earned_this_battle: int = 0
var fever_turns: int = 0
var _block_stale: bool = false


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


func bind_probability_config(cfg: SlotProbabilityConfig) -> void:
	prob_config = cfg


func start_new_battle(keep_player_gold: bool = true) -> void:
	if player_state == null:
		player_state = CombatantState.new(player_stats)
	else:
		player_state.reset_for_new_battle(keep_player_gold)

	if enemy_state == null:
		enemy_state = CombatantState.new(enemy_stats)
	else:
		enemy_state.reset_for_new_battle(false)

	_begin_initialized_battle()


func start_encounter_battle(target_enemy_stats: CombatStatsData) -> void:
	if player_state == null:
		player_state = CombatantState.new(player_stats)
	else:
		player_state.clear_block()
		player_state.clear_bonus_crit()
		player_state.clear_temp_stat_buffs()
		player_state.clear_all_statuses()

	if target_enemy_stats != null:
		enemy_stats = target_enemy_stats
	enemy_state = CombatantState.new(enemy_stats)

	_begin_initialized_battle()


func _begin_initialized_battle() -> void:
	turn_number = 1
	total_damage_dealt = 0
	gold_earned_this_battle = 0
	fever_turns = 0
	_block_stale = false
	if player_state != null:
		player_state.battle_damage_taken = 0
	phase = BattlePhase.PLAYER_READY
	_sync_cursed_reels_hazard()
	if relic_manager != null and relic_manager.get_battle_start_block() > 0:
		player_state.add_block(relic_manager.get_battle_start_block())
		_block_stale = false
	if enemy_state != null and enemy_state.stats != null:
		if player_state != null and player_state.has_curse(&"all_elites_mutator"):
			enemy_state.max_hp = maxi(enemy_state.max_hp + 5, roundi(float(enemy_state.max_hp) * 1.25))
			enemy_state.current_hp = enemy_state.max_hp
			enemy_state.attack += 2
		if enemy_state.stats.starting_block > 0:
			enemy_state.add_block(enemy_state.stats.starting_block)
		if enemy_state.stats.starting_regen_stacks > 0:
			enemy_state.add_status(&"regen", enemy_state.stats.starting_regen_stacks)
	current_enemy_intent = _build_enemy_intent(turn_number)
	next_intent_preview = _build_enemy_intent(turn_number + 1)

	battle_started.emit(player_state, enemy_state)
	turn_updated.emit(turn_number, current_enemy_intent)


func notify_spin_started() -> void:
	if phase == BattlePhase.PLAYER_READY:
		if _block_stale:
			player_state.clear_block()
			_block_stale = false
		_sync_cursed_reels_hazard()
		phase = BattlePhase.PLAYER_SPINNING


func resolve_reroll_spin(spin_result: SlotSpinResult, is_nudge: bool = false) -> void:
	if phase == BattlePhase.VICTORY or phase == BattlePhase.DEFEAT:
		return

	if not is_nudge and relic_manager != null and relic_manager.get_reroll_block_bonus() > 0:
		player_state.add_block(relic_manager.get_reroll_block_bonus())
		_block_stale = false

	var player_report := SlotCombatResolver.resolve_player_spin(
		spin_result, player_state, enemy_state, rng, relic_manager
	)
	player_report.combat_log_line = ("[Nudge] " if is_nudge else "[Reroll] ") + player_report.combat_log_line
	total_damage_dealt += player_report.enemy_hp_lost
	gold_earned_this_battle += player_report.player_gold_gained

	if not enemy_state.is_alive():
		_clear_cursed_reels_hazard()
		phase = BattlePhase.VICTORY
		round_resolved.emit(spin_result, player_report, null)
		battle_ended.emit(true, _build_battle_summary(true))
		return

	if not player_state.is_alive():
		_clear_cursed_reels_hazard()
		phase = BattlePhase.DEFEAT
		round_resolved.emit(spin_result, player_report, null)
		battle_ended.emit(false, _build_battle_summary(false))
		return

	var was_fever := fever_turns > 0
	if player_state.win_streak >= 3 and fever_turns <= 0:
		fever_turns = 2
		fever_triggered.emit(fever_turns)
	if was_fever:
		# Fever Overdrive grants +1 bonus Ultimate charge and +30% bonus hit damage on winning spins.
		player_state.add_ultimate_charge(1)
		if player_report.enemy_hp_lost > 0 and enemy_state.is_alive():
			var fever_bonus := maxi(2, roundi(float(player_report.enemy_hp_lost) * 0.30))
			var dealt_res: Dictionary = enemy_state.apply_damage(fever_bonus)
			var dealt := int(dealt_res.get("hp_lost", 0))
			player_report.enemy_hp_lost += dealt
			total_damage_dealt += dealt
			player_report.combat_log_line += " | FEVER +%d" % dealt
		fever_turns = maxi(0, fever_turns - 1)

	_check_boss_phase_shift(player_report)
	_sync_cursed_reels_hazard()
	if player_report.player_block_gained > 0:
		_block_stale = false
	phase = BattlePhase.PLAYER_READY
	round_resolved.emit(spin_result, player_report, null)


func resolve_spin_turn(spin_result: SlotSpinResult) -> void:
	if phase == BattlePhase.VICTORY or phase == BattlePhase.DEFEAT:
		return

	if phase == BattlePhase.PLAYER_READY and _block_stale:
		player_state.clear_block()
		_block_stale = false

	var prev_streak := player_state.win_streak
	var player_report := SlotCombatResolver.resolve_player_spin(
		spin_result, player_state, enemy_state, rng, relic_manager
	)
	total_damage_dealt += player_report.enemy_hp_lost
	gold_earned_this_battle += player_report.player_gold_gained

	if not enemy_state.is_alive():
		_clear_cursed_reels_hazard()
		phase = BattlePhase.VICTORY
		round_resolved.emit(spin_result, player_report, null)
		battle_ended.emit(true, _build_battle_summary(true))
		return

	if not player_state.is_alive():
		_clear_cursed_reels_hazard()
		phase = BattlePhase.DEFEAT
		round_resolved.emit(spin_result, player_report, null)
		battle_ended.emit(false, _build_battle_summary(false))
		return

	var was_fever := fever_turns > 0
	var hit_fever_streak := (
		player_state.win_streak >= 3
		or (prev_streak >= 2 and spin_result.is_winning_spin and not spin_result.is_hazard_outcome)
	)
	if hit_fever_streak and fever_turns <= 0:
		fever_turns = 2
		fever_triggered.emit(fever_turns)
	if was_fever:
		# Fever Overdrive grants +1 bonus Ultimate charge and +30% bonus hit damage on winning spins.
		player_state.add_ultimate_charge(1)
		if player_report.enemy_hp_lost > 0 and enemy_state.is_alive():
			var fever_bonus := maxi(2, roundi(float(player_report.enemy_hp_lost) * 0.30))
			var dealt_res: Dictionary = enemy_state.apply_damage(fever_bonus)
			var dealt := int(dealt_res.get("hp_lost", 0))
			player_report.enemy_hp_lost += dealt
			total_damage_dealt += dealt
			player_report.combat_log_line += " | FEVER +%d" % dealt
		fever_turns = maxi(0, fever_turns - 1)

	_check_boss_phase_shift(player_report)

	var enemy_report := SlotCombatResolver.resolve_enemy_intent(
		current_enemy_intent, enemy_state, player_state, rng, relic_manager
	)
	_block_stale = true
	total_damage_dealt += enemy_report.thorns_damage_to_enemy

	# Process end-of-round status ticks (Regen, Bleed, Poison, duration decay) on both combatants.
	if enemy_state.is_alive():
		var enemy_tick := enemy_state.process_turn_end_statuses()
		total_damage_dealt += int(enemy_tick["dot_damage"])
		var esum: String = String(enemy_tick["summary"])
		if not esum.is_empty():
			enemy_report.combat_log_line += " (%s)" % esum

	if player_state.is_alive() and enemy_state.is_alive():
		var player_tick := player_state.process_turn_end_statuses()
		var psum: String = String(player_tick["summary"])
		if not psum.is_empty():
			enemy_report.combat_log_line += " [You: %s]" % psum

	_sync_cursed_reels_hazard()
	round_resolved.emit(spin_result, player_report, enemy_report)

	if not enemy_state.is_alive():
		_clear_cursed_reels_hazard()
		phase = BattlePhase.VICTORY
		battle_ended.emit(true, _build_battle_summary(true))
		return

	if not player_state.is_alive():
		_clear_cursed_reels_hazard()
		phase = BattlePhase.DEFEAT
		battle_ended.emit(false, _build_battle_summary(false))
		return

	_check_boss_phase_shift(null)

	turn_number += 1
	current_enemy_intent = _build_enemy_intent(turn_number)
	next_intent_preview = _build_enemy_intent(turn_number + 1)
	phase = BattlePhase.PLAYER_READY
	turn_updated.emit(turn_number, current_enemy_intent)


func apply_ultimate(report: CombatActionReport) -> bool:
	if report == null:
		return false
	total_damage_dealt += report.enemy_hp_lost
	gold_earned_this_battle += report.player_gold_gained
	if report.player_block_gained > 0:
		_block_stale = false
	if enemy_state != null and not enemy_state.is_alive():
		_clear_cursed_reels_hazard()
		phase = BattlePhase.VICTORY
		battle_ended.emit(true, _build_battle_summary(true))
		return true
	_check_boss_phase_shift(report)
	return false


func _check_boss_phase_shift(player_report: CombatActionReport) -> void:
	if enemy_state == null:
		return
	var shift := enemy_state.check_and_trigger_boss_phase2()
	if bool(shift.get("triggered", false)):
		var hex_stacks := int(shift.get("hex", 0))
		if hex_stacks > 0 and player_state != null and player_state.is_alive():
			player_state.add_status(&"cursed_reels", hex_stacks)
			_sync_cursed_reels_hazard()
		current_enemy_intent = _build_enemy_intent(turn_number)
		next_intent_preview = _build_enemy_intent(turn_number + 1)
		if player_report != null:
			player_report.combat_log_line += " | " + String(shift.get("title", "Phase 2!"))
		boss_phase_shifted.emit(shift)


func _sync_cursed_reels_hazard() -> void:
	if prob_config == null or player_state == null:
		return
	var hex_stacks := player_state.get_status(&"cursed_reels")
	prob_config.set_temporary_hazard_bonus(6.0 if hex_stacks > 0 else 0.0)


func _clear_cursed_reels_hazard() -> void:
	if prob_config != null:
		prob_config.set_temporary_hazard_bonus(0.0)


func _build_enemy_intent(turn_idx: int) -> Dictionary:
	return EnemyBehaviorAI.choose_intent(enemy_state, turn_idx, player_state)


func _build_battle_summary(is_victory: bool) -> Dictionary:
	if is_victory and enemy_state != null and enemy_state.stolen_gold > 0 and player_state != null:
		var recovered := enemy_state.stolen_gold
		enemy_state.stolen_gold = 0
		player_state.add_gold(recovered)
		gold_earned_this_battle += recovered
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
