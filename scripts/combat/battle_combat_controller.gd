class_name BattleCombatController
extends Node

signal battle_started(player: CombatantState, enemy: CombatantState)
signal turn_updated(turn_number: int, enemy_intent: Dictionary)
signal boss_phase_shifted(phase_info: Dictionary)
signal boss_rule_shift_activated(rule_id: StringName, banner_text: String)
signal target_changed(target_index: int)
signal partner_spawned(partner: CombatantState)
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
var enemies: Array[CombatantState] = []
var targeted_enemy_idx: int = 0
var partner_intent: Dictionary = {}
var boss_overclock_active: bool = false
var boss_velvet_drum_active: bool = false
var active_heat_level: int = 0
var hunter_damage_bonus: float = 0.0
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
var _partner_spawned_this_turn: bool = false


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

	enemies = [enemy_state]
	targeted_enemy_idx = 0
	_begin_initialized_battle()


func start_encounter_battle(target_enemy_stats: CombatStatsData, partner_stats: CombatStatsData = null) -> void:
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
	enemies = [enemy_state]
	if partner_stats != null:
		enemies.append(CombatantState.new(partner_stats))
	targeted_enemy_idx = 0

	_begin_initialized_battle()


func has_double_battle() -> bool:
	return enemies.size() >= 2


func get_partner_state() -> CombatantState:
	return enemies[1] if enemies.size() >= 2 else null


func are_all_enemies_defeated() -> bool:
	if enemies.is_empty():
		return enemy_state == null or not enemy_state.is_alive()
	for e in enemies:
		if e != null and e.is_alive():
			return false
	return true


func set_target_enemy(idx: int) -> void:
	if idx < 0 or idx >= enemies.size():
		return
	if enemies[idx] == null or not enemies[idx].is_alive():
		return
	targeted_enemy_idx = idx
	enemy_state = enemies[idx]
	target_changed.emit(targeted_enemy_idx)


func _ensure_living_target() -> void:
	if enemies.is_empty():
		return
	if targeted_enemy_idx >= 0 and targeted_enemy_idx < enemies.size() and enemies[targeted_enemy_idx].is_alive():
		enemy_state = enemies[targeted_enemy_idx]
		return
	for i in range(enemies.size()):
		if enemies[i] != null and enemies[i].is_alive():
			targeted_enemy_idx = i
			enemy_state = enemies[i]
			target_changed.emit(i)
			return


func spawn_mid_battle_partner(partner_stats: CombatStatsData) -> CombatantState:
	if partner_stats == null or enemies.size() >= 2:
		return null
	var partner := CombatantState.new(partner_stats)
	enemies.append(partner)
	_partner_spawned_this_turn = true
	partner_intent = EnemyBehaviorAI.choose_intent(partner, turn_number, player_state)
	partner_spawned.emit(partner)
	return partner


func _begin_initialized_battle() -> void:
	turn_number = 1
	total_damage_dealt = 0
	gold_earned_this_battle = 0
	fever_turns = 0
	boss_overclock_active = false
	boss_velvet_drum_active = false
	_block_stale = false
	_partner_spawned_this_turn = false
	partner_intent = {}
	if enemies.size() >= 2 and enemies[1] != null:
		partner_intent = EnemyBehaviorAI.choose_intent(enemies[1], turn_number, player_state)
	if player_state != null:
		player_state.battle_damage_taken = 0
		player_state.fever_turns = 0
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
		if active_heat_level >= 1 and not enemy_state.stats.is_boss and enemy_state.stats.relic_drop_chance >= 0.99:
			enemy_state.add_block(6)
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

	_ensure_living_target()
	if fever_turns > 0 and not player_state.is_in_fever():
		player_state.fever_turns = fever_turns
	var pre_fever_turns := player_state.fever_turns
	var was_fever := player_state.is_in_fever()
	var pre_target_hp := enemy_state.current_hp if enemy_state != null else 0
	var player_report := SlotCombatResolver.resolve_player_spin(
		spin_result, player_state, enemy_state, rng, relic_manager
	)
	player_report.combat_log_line = ("[Nudge] " if is_nudge else "[Reroll] ") + player_report.combat_log_line
	if hunter_damage_bonus > 0.0 and player_report.enemy_hp_lost > 0 and enemy_state != null and enemy_state.is_alive():
		var hunter_extra := maxi(1, roundi(float(player_report.enemy_hp_lost) * hunter_damage_bonus))
		var h_res: Dictionary = enemy_state.apply_damage(hunter_extra, false, true)
		var h_lost := int(h_res.get("hp_lost", 0))
		player_report.enemy_hp_lost += h_lost
		player_report.damage_to_enemy += int(h_res.get("incoming", 0))
		if h_lost > 0:
			player_report.combat_log_line += " | Hunter +%d" % h_lost
	_apply_companion_and_sigil_spin_hooks(spin_result, player_report)
	if enemies.size() >= 2:
		var other_idx := 1 if targeted_enemy_idx == 0 else 0
		var other: CombatantState = enemies[other_idx]
		if other != null and other.is_alive():
			if player_report.is_aoe_hit and player_report.damage_to_enemy > 0:
				var aoe_raw := maxi(4, roundi(float(player_report.damage_to_enemy) * 0.70))
				var aoe_res: Dictionary = other.apply_damage(aoe_raw)
				player_report.enemy_hp_lost += int(aoe_res.get("hp_lost", 0))
			elif not enemy_state.is_alive():
				var excess := player_report.damage_to_enemy - pre_target_hp - player_report.enemy_blocked
				if excess > 0:
					var sp_res: Dictionary = other.apply_damage(excess, false, true)
					var sp_lost := int(sp_res.get("hp_lost", 0))
					player_report.overkill_splash_damage = sp_lost
					player_report.enemy_hp_lost += sp_lost
	total_damage_dealt += player_report.enemy_hp_lost
	gold_earned_this_battle += player_report.player_gold_gained
	_ensure_living_target()

	if are_all_enemies_defeated():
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

	if was_fever and player_state.fever_turns == pre_fever_turns:
		player_state.fever_turns = maxi(0, pre_fever_turns - 1)
	fever_turns = player_state.fever_turns
	if not was_fever and player_state.is_in_fever():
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
			_ensure_living_target()
			if are_all_enemies_defeated():
				_clear_cursed_reels_hazard()
				phase = BattlePhase.VICTORY
				round_resolved.emit(spin_result, player_report, null)
				battle_ended.emit(true, _build_battle_summary(true))
				return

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

	_ensure_living_target()
	if fever_turns > 0 and not player_state.is_in_fever():
		player_state.fever_turns = fever_turns
	var pre_fever_turns := player_state.fever_turns
	var was_fever := player_state.is_in_fever()
	var pre_target_hp := enemy_state.current_hp if enemy_state != null else 0
	var player_report := SlotCombatResolver.resolve_player_spin(
		spin_result, player_state, enemy_state, rng, relic_manager
	)
	if hunter_damage_bonus > 0.0 and player_report.enemy_hp_lost > 0 and enemy_state != null and enemy_state.is_alive():
		var hunter_extra := maxi(1, roundi(float(player_report.enemy_hp_lost) * hunter_damage_bonus))
		var h_res: Dictionary = enemy_state.apply_damage(hunter_extra, false, true)
		var h_lost := int(h_res.get("hp_lost", 0))
		player_report.enemy_hp_lost += h_lost
		player_report.damage_to_enemy += int(h_res.get("incoming", 0))
		if h_lost > 0:
			player_report.combat_log_line += " | Hunter +%d" % h_lost

	# Milestone 3: F2 Boss High-Roller Overclock (3x combos deal +100% bonus dmg!)
	if boss_overclock_active and spin_result.combo_type == SlotSpinResult.ComboType.THREE_OF_A_KIND and player_report.enemy_hp_lost > 0 and enemy_state.is_alive():
		var oc_res: Dictionary = enemy_state.apply_damage(player_report.enemy_hp_lost)
		var oc_lost := int(oc_res.get("hp_lost", 0))
		player_report.enemy_hp_lost += oc_lost
		player_report.damage_to_enemy += int(oc_res.get("incoming", 0))
		player_report.combat_log_line += " | OVERCLOCK +%d!" % oc_lost

	# Milestone 5 & 6: Companion + Arcane Sigil Combat Triggers
	_apply_companion_and_sigil_spin_hooks(spin_result, player_report)

	# Milestone 2: AoE Cleave / Chain Lightning / Rotting Burst hits BOTH enemies + Overkill Splash!
	if enemies.size() >= 2:
		var other_idx := 1 if targeted_enemy_idx == 0 else 0
		var other: CombatantState = enemies[other_idx]
		if other != null and other.is_alive():
			if player_report.is_aoe_hit and player_report.damage_to_enemy > 0:
				var aoe_raw := maxi(4, roundi(float(player_report.damage_to_enemy) * 0.70))
				var aoe_res: Dictionary = other.apply_damage(aoe_raw)
				var aoe_lost := int(aoe_res.get("hp_lost", 0))
				player_report.enemy_hp_lost += aoe_lost
				player_report.combat_log_line += " | AoE %s -%d" % [other.display_name, aoe_lost]
			elif not enemy_state.is_alive():
				var excess := player_report.damage_to_enemy - pre_target_hp - player_report.enemy_blocked
				if excess > 0:
					var sp_res: Dictionary = other.apply_damage(excess, false, true)
					var sp_lost := int(sp_res.get("hp_lost", 0))
					player_report.overkill_splash_damage = sp_lost
					player_report.enemy_hp_lost += sp_lost
					player_report.combat_log_line += " | SPLASH %s -%d!" % [other.display_name, sp_lost]

	total_damage_dealt += player_report.enemy_hp_lost
	gold_earned_this_battle += player_report.player_gold_gained
	_ensure_living_target()

	if are_all_enemies_defeated():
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

	if was_fever and player_state.fever_turns == pre_fever_turns:
		player_state.fever_turns = maxi(0, pre_fever_turns - 1)
	fever_turns = player_state.fever_turns
	if not was_fever and player_state.is_in_fever():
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
			_ensure_living_target()
			if are_all_enemies_defeated():
				_clear_cursed_reels_hazard()
				phase = BattlePhase.VICTORY
				round_resolved.emit(spin_result, player_report, null)
				battle_ended.emit(true, _build_battle_summary(true))
				return

	_check_boss_phase_shift(player_report)

	var primary_attacker: CombatantState = enemies[0] if not enemies.is_empty() else enemy_state
	var enemy_report: CombatActionReport = null
	if primary_attacker != null and primary_attacker.is_alive():
		enemy_report = SlotCombatResolver.resolve_enemy_intent(
			current_enemy_intent, primary_attacker, player_state, rng, relic_manager
		)
	else:
		enemy_report = CombatActionReport.new()
	# Milestone 2: Second enemy in Double Battle takes its turn right after Enemy 1!
	if enemies.size() >= 2 and enemies[1] != null and enemies[1].is_alive() and player_state.is_alive() and not _partner_spawned_this_turn:
		var p_rep := SlotCombatResolver.resolve_enemy_intent(
			partner_intent, enemies[1], player_state, rng, relic_manager
		)
		enemy_report.enemy_damage_to_player += p_rep.enemy_damage_to_player
		enemy_report.player_blocked += p_rep.player_blocked
		enemy_report.player_hp_lost += p_rep.player_hp_lost
		enemy_report.thorns_damage_to_enemy += p_rep.thorns_damage_to_enemy
		enemy_report.bonus_holds_restored += p_rep.bonus_holds_restored
		enemy_report.enemy_was_crit = enemy_report.enemy_was_crit or p_rep.enemy_was_crit
		if enemy_report.lock_reel_index < 0 and p_rep.lock_reel_index >= 0:
			enemy_report.lock_reel_index = p_rep.lock_reel_index
			enemy_report.lock_reel_spins = p_rep.lock_reel_spins
		if enemy_report.corrupt_cell_kind.is_empty() and not p_rep.corrupt_cell_kind.is_empty():
			enemy_report.corrupt_cell_kind = p_rep.corrupt_cell_kind
			enemy_report.corrupt_cell_turns = p_rep.corrupt_cell_turns
		if enemy_report.sfx_cue.is_empty() and not p_rep.sfx_cue.is_empty():
			enemy_report.sfx_cue = p_rep.sfx_cue
		if not p_rep.combat_log_line.is_empty():
			enemy_report.combat_log_line = (enemy_report.combat_log_line + " | " + p_rep.combat_log_line) if not enemy_report.combat_log_line.is_empty() else p_rep.combat_log_line

	_block_stale = true
	total_damage_dealt += enemy_report.thorns_damage_to_enemy

	# Process end-of-round status ticks (Regen, Bleed, Poison, duration decay) on all living combatants.
	for e_unit in enemies:
		if e_unit != null and e_unit.is_alive():
			var enemy_tick := e_unit.process_turn_end_statuses()
			total_damage_dealt += int(enemy_tick["dot_damage"])
			var esum: String = String(enemy_tick["summary"])
			if not esum.is_empty():
				enemy_report.combat_log_line += " (%s: %s)" % [e_unit.display_name, esum]

	_ensure_living_target()
	if player_state.is_alive() and not are_all_enemies_defeated():
		var player_tick := player_state.process_turn_end_statuses()
		var psum: String = String(player_tick["summary"])
		if not psum.is_empty():
			enemy_report.combat_log_line += " [You: %s]" % psum

	_sync_cursed_reels_hazard()
	round_resolved.emit(spin_result, player_report, enemy_report)

	if are_all_enemies_defeated():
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
	_partner_spawned_this_turn = false
	# Milestone 5: Shield Squire grants +4 Block every 2nd turn!
	if player_state != null and player_state.active_companion_id == "shield_squire" and turn_number % 2 == 0:
		if _block_stale:
			player_state.clear_block()
		player_state.add_block(4)
		_block_stale = false
	current_enemy_intent = _build_enemy_intent(turn_number)
	next_intent_preview = _build_enemy_intent(turn_number + 1)
	if enemies.size() >= 2 and enemies[1] != null and enemies[1].is_alive():
		partner_intent = EnemyBehaviorAI.choose_intent(enemies[1], turn_number, player_state)
	else:
		partner_intent = {}
	phase = BattlePhase.PLAYER_READY
	turn_updated.emit(turn_number, current_enemy_intent)


func apply_ultimate(report: CombatActionReport) -> bool:
	if report == null:
		return false
	# Class Ultimates splash 65% damage onto the second enemy in Double Battles!
	if enemies.size() >= 2 and report.damage_to_enemy > 0:
		var other_idx := 1 if targeted_enemy_idx == 0 else 0
		var other: CombatantState = enemies[other_idx]
		if other != null and other.is_alive():
			var ult_aoe := maxi(4, roundi(float(report.damage_to_enemy) * 0.65))
			var ures: Dictionary = other.apply_damage(ult_aoe)
			report.enemy_hp_lost += int(ures.get("hp_lost", 0))
	total_damage_dealt += report.enemy_hp_lost
	gold_earned_this_battle += report.player_gold_gained
	if report.player_block_gained > 0:
		_block_stale = false
	_ensure_living_target()
	if are_all_enemies_defeated():
		_clear_cursed_reels_hazard()
		phase = BattlePhase.VICTORY
		battle_ended.emit(true, _build_battle_summary(true))
		return true
	_check_boss_phase_shift(report)
	return false


func _apply_companion_and_sigil_spin_hooks(spin: SlotSpinResult, report: CombatActionReport) -> void:
	if player_state == null or spin == null:
		return
	var sword_cnt := 0
	var heart_cnt := 0
	var bolt_cnt := 0
	for sym in spin.payline:
		if sym == null:
			continue
		if sym.symbol_id == &"sword":
			sword_cnt += 1
		elif sym.symbol_id == &"heart":
			heart_cnt += 1
		elif sym.symbol_id == &"lightning":
			bolt_cnt += 1
	# Companion: Ember Imp adds +4 piercing fire damage when Lightning lands!
	if player_state.active_companion_id == "ember_imp" and bolt_cnt > 0 and enemy_state != null and enemy_state.is_alive():
		var imp_res: Dictionary = enemy_state.apply_damage(4, false, true)
		var imp_lost := int(imp_res.get("hp_lost", 0))
		report.enemy_hp_lost += imp_lost
		report.damage_to_enemy += int(imp_res.get("incoming", 0))
		report.companion_callout = "Ember Imp +%d!" % imp_lost
		report.combat_log_line += " | Imp +%d" % imp_lost
	# Arcane Sigil: Midas Edge (Sword grants +3G each)
	if player_state.active_sigils.has("midas_edge") and sword_cnt > 0:
		var bonus_g := sword_cnt * 3
		player_state.add_gold(bonus_g)
		report.player_gold_gained += bonus_g
		report.combat_log_line += " | Midas +%dG" % bonus_g
	# Arcane Sigil: Blood Chalice (Heart deals 5 piercing dmg each)
	if player_state.active_sigils.has("blood_chalice") and heart_cnt > 0 and enemy_state != null and enemy_state.is_alive():
		var bc_res: Dictionary = enemy_state.apply_damage(heart_cnt * 5, false, true)
		var bc_lost := int(bc_res.get("hp_lost", 0))
		report.enemy_hp_lost += bc_lost
		report.damage_to_enemy += int(bc_res.get("incoming", 0))
		report.combat_log_line += " | Blood Chalice -%d" % bc_lost


func _check_boss_phase_shift(player_report: CombatActionReport) -> void:
	var primary: CombatantState = enemies[0] if not enemies.is_empty() else enemy_state
	if primary == null:
		return
	var shift: Dictionary
	if active_heat_level >= 5 and primary.stats != null and primary.stats.is_boss and primary.boss_phase == 1:
		var orig_ratio: float = primary.stats.boss_phase2_hp_ratio
		primary.stats.boss_phase2_hp_ratio = maxf(orig_ratio, 0.60)
		shift = primary.check_and_trigger_boss_phase2()
		primary.stats.boss_phase2_hp_ratio = orig_ratio
	else:
		shift = primary.check_and_trigger_boss_phase2()
	if bool(shift.get("triggered", false)):
		var hex_stacks := int(shift.get("hex", 0))
		if hex_stacks > 0 and player_state != null and player_state.is_alive():
			player_state.add_status(&"cursed_reels", hex_stacks)
			_sync_cursed_reels_hazard()
		# Milestone 3: Unique Boss Phase-2 Dramatic Rule Shifts!
		var uid: StringName = primary.stats.unit_id if primary.stats != null else &""
		if uid == &"skullvault_warden" and enemies.size() == 1:
			var sq_stats := load("res://resources/combat/enemy_crypt_boneguard.tres") as CombatStatsData
			if sq_stats != null:
				var sq_copy := sq_stats.duplicate() as CombatStatsData
				sq_copy.display_name = "Boneguard Squire"
				sq_copy.max_hp = 18
				sq_copy.base_attack = 5
				spawn_mid_battle_partner(sq_copy)
				boss_rule_shift_activated.emit(&"summon_squire", "PHASE 2: SUMMONED BONEGUARD SQUIRE!")
		elif uid == &"gilded_automaton":
			boss_overclock_active = true
			boss_rule_shift_activated.emit(&"overclock", "PHASE 2: HIGH-ROLLER OVERCLOCK (3x = 2x DMG)!")
		elif primary.stats != null and primary.stats.is_boss:
			boss_velvet_drum_active = true
			boss_rule_shift_activated.emit(&"velvet_drum", "PHASE 2: CURSED VELVET DRUM (REEL 3 HIDDEN)!")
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
	var primary: CombatantState = enemies[0] if (not enemies.is_empty() and enemies[0] != null and enemies[0].is_alive()) else enemy_state
	var intent := EnemyBehaviorAI.choose_intent(primary, turn_idx, player_state)
	if boss_overclock_active and int(intent.get("damage", 0)) > 0:
		intent["damage"] = roundi(float(int(intent["damage"])) * 1.25)
	return intent


func _build_battle_summary(is_victory: bool) -> Dictionary:
	if is_victory and player_state != null:
		for e_unit in enemies:
			if e_unit != null and e_unit.stolen_gold > 0:
				var recovered := e_unit.stolen_gold
				e_unit.stolen_gold = 0
				player_state.add_gold(recovered)
				gold_earned_this_battle += recovered
		# Companion: Treasure Hound grants +20% Gold bonus on victory!
		if player_state.active_companion_id == "treasure_hound" and gold_earned_this_battle > 0:
			var hound_bonus := maxi(2, roundi(float(gold_earned_this_battle) * 0.20))
			player_state.add_gold(hound_bonus)
			gold_earned_this_battle += hound_bonus
	return {
		"is_victory": is_victory,
		"turns": turn_number,
		"damage_dealt": total_damage_dealt,
		"gold_earned": gold_earned_this_battle,
		"player_hp": player_state.current_hp,
		"player_max_hp": player_state.max_hp,
		"enemy_name": enemy_state.display_name if enemy_state != null else "Foe",
		"player_name": player_state.display_name,
	}
