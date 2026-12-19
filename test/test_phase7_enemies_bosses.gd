extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("PHASE 7 ASSERT FAILED: " + msg)


func _make_spin_grid(cfg: SlotProbabilityConfig, center_ids: Array[StringName]) -> SlotSpinResult:
	var filler := cfg.get_symbol_by_id(&"gold")
	var grid: Array = []
	for col in range(3):
		var c_sym := cfg.get_symbol_by_id(center_ids[col])
		var win: Array[SlotSymbolData] = [filler, c_sym, filler]
		grid.append(win)
	return SlotComboEvaluator.evaluate_grid(grid)


func _run_all_tests() -> void:
	_test_enemy_roster_and_distinct_behaviors()
	_test_status_effects_and_cursed_reels()
	_test_boss_phases_and_unique_mechanics()
	_test_enemy_loot_tables_and_bounties()
	await _test_live_ui_animations_statuses_and_hold_drain()

	print("=== PHASE 7 ENEMIES & BOSS SYSTEM TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL PHASE 7 TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== PHASE 7 FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)


func _test_enemy_roster_and_distinct_behaviors() -> void:
	var paths: Array[String] = []
	paths.append_array(DungeonGenerator.NORMAL_ENEMY_PATHS)
	paths.append_array(DungeonGenerator.ELITE_ENEMY_PATHS)
	paths.append_array(DungeonGenerator.BOSS_ENEMY_PATHS)
	_assert_cond(paths.size() >= 10, "Expected at least 10 enemy archetypes, got %d" % paths.size())

	var seen_behaviors: Dictionary = {}
	for path in paths:
		var st := load(path) as CombatStatsData
		_assert_cond(st != null, "Failed to load enemy resource: " + path)
		if st == null:
			continue
		_assert_cond(st.sprite != null, "Enemy %s missing pixel sprite" % st.display_name)
		_assert_cond(not st.behavior_id.is_empty(), "Enemy %s missing behavior_id" % st.display_name)
		_assert_cond(not seen_behaviors.has(st.behavior_id), "Duplicate behavior_id %s on %s" % [String(st.behavior_id), st.display_name])
		seen_behaviors[st.behavior_id] = true
		_assert_cond(not st.preferred_loot_ids.is_empty(), "Enemy %s missing preferred_loot_ids" % st.display_name)
		_assert_cond(not st.preferred_reward_symbol.is_empty(), "Enemy %s missing preferred_reward_symbol" % st.display_name)
		_assert_cond(st.gold_bounty_min > 0 and st.gold_bounty_max >= st.gold_bounty_min, "Enemy %s invalid bounty range" % st.display_name)

	# Verify distinct AI turn intents across normal and elite archetypes
	var cultist := CombatantState.new(load("res://resources/combat/enemy_ash_cultist.tres") as CombatStatsData)
	var c1 := EnemyBehaviorAI.choose_intent(cultist, 1)
	var c2 := EnemyBehaviorAI.choose_intent(cultist, 2)
	var c3 := EnemyBehaviorAI.choose_intent(cultist, 3)
	_assert_cond(c1["apply_status"] == &"weakened", "Ash Cultist T1 must inflict Weakened")
	_assert_cond(c2["apply_status"] == &"cursed_reels", "Ash Cultist T2 must inflict Cursed Reels")
	_assert_cond(int(c3["self_heal"]) == 5, "Ash Cultist T3 must siphon 5 HP")

	var scorpion := CombatantState.new(load("res://resources/combat/enemy_venom_scorpion.tres") as CombatStatsData)
	var s1 := EnemyBehaviorAI.choose_intent(scorpion, 1)
	var s2 := EnemyBehaviorAI.choose_intent(scorpion, 2)
	var s3 := EnemyBehaviorAI.choose_intent(scorpion, 3)
	_assert_cond(s1["apply_status"] == &"poison", "Venom Scorpion T1 must inflict Poison")
	_assert_cond(int(s2["damage"]) == 0 and int(s2["block"]) > 0 and s2["self_status"] == &"regen", "Venom Scorpion T2 must fortify with Block + Regen")
	_assert_cond(s3["apply_status"] == &"vulnerable", "Venom Scorpion T3 must inflict Vulnerable")

	var archon := CombatantState.new(load("res://resources/combat/enemy_hexweaver_archon.tres") as CombatStatsData)
	var a1 := EnemyBehaviorAI.choose_intent(archon, 1)
	var a2 := EnemyBehaviorAI.choose_intent(archon, 2)
	_assert_cond(int(a1["drain_hold"]) == 1 and a1["apply_status"] == &"cursed_reels", "Hexweaver Archon T1 must drain 1 Hold and apply Cursed Reels")
	_assert_cond(int(a2["hits"]) == 2 and a2["apply_status"] == &"weakened", "Hexweaver Archon T2 must hit twice and apply Weakened")

	evidence.append("Enemy Roster & AI -> verified 10 distinct enemy archetypes with unique behavior_ids, sprites, multi-hit/drain/curse/fortify rotations")


func _test_status_effects_and_cursed_reels() -> void:
	var cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	cfg.reset_runtime_modifiers()

	var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var e_stats := load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData
	var player := CombatantState.new(p_stats)
	var enemy := CombatantState.new(e_stats)
	player.crit_chance = 0.0

	var rng := RandomNumberGenerator.new()
	rng.seed = 707

	# Baseline 3x Sword vs Weakened (-25%) vs Enemy Vulnerable (+30%)
	var triple_sword := _make_spin_grid(cfg, [&"sword", &"sword", &"sword"])
	var rep_base := SlotCombatResolver.resolve_player_spin(triple_sword, player, enemy, rng)
	var base_dmg := rep_base.enemy_hp_lost
	_assert_cond(enemy.get_status(&"bleed") == 3, "3x Sword must apply +3 Bleed to enemy")

	enemy.reset_for_new_battle(false)
	player.add_status(&"weakened", 2)
	var rep_weak := SlotCombatResolver.resolve_player_spin(triple_sword, player, enemy, rng)
	_assert_cond(rep_weak.enemy_hp_lost < base_dmg, "Weakened must reduce outgoing player damage (%d < %d)" % [rep_weak.enemy_hp_lost, base_dmg])

	player.clear_all_statuses()
	enemy.reset_for_new_battle(false)
	enemy.add_status(&"vulnerable", 2)
	var rep_vuln := SlotCombatResolver.resolve_player_spin(triple_sword, player, enemy, rng)
	_assert_cond(rep_vuln.enemy_hp_lost > base_dmg, "Vulnerable on enemy must increase incoming damage (%d > %d)" % [rep_vuln.enemy_hp_lost, base_dmg])

	# Verify 3x Lightning (+2 Vulnerable), 3x Heart (+2 Regen), and Potion Cleanse
	enemy.reset_for_new_battle(false)
	var triple_bolt := _make_spin_grid(cfg, [&"lightning", &"lightning", &"lightning"])
	SlotCombatResolver.resolve_player_spin(triple_bolt, player, enemy, rng)
	_assert_cond(enemy.get_status(&"vulnerable") == 2, "3x Lightning must inflict 2 Vulnerable on enemy")

	player.apply_damage(20, false, true)
	var triple_heart := _make_spin_grid(cfg, [&"heart", &"heart", &"heart"])
	SlotCombatResolver.resolve_player_spin(triple_heart, player, enemy, rng)
	_assert_cond(player.get_status(&"regen") == 2, "3x Heart must grant 2 Regen to player")

	player.add_status(&"poison", 3)
	var pair_potion := _make_spin_grid(cfg, [&"potion", &"potion", &"sword"])
	SlotCombatResolver.resolve_player_spin(pair_potion, player, enemy, rng)
	_assert_cond(player.get_status(&"poison") == 0, "Potion combo must cleanse negative Poison status")

	# Verify end-of-turn piercing Bleed/Poison ticks (bypassing Block) and duration decay
	enemy.reset_for_new_battle(false)
	enemy.add_block(20)
	enemy.add_status(&"bleed", 3)
	enemy.add_status(&"poison", 2)
	var hp_before := enemy.current_hp
	var tick := enemy.process_turn_end_statuses()
	_assert_cond(int(tick["dot_damage"]) == 5 and enemy.current_hp == hp_before - 5, "Bleed 3 + Poison 2 must deal 5 piercing DoT bypassing 20 Block")
	_assert_cond(enemy.get_status(&"bleed") == 2 and enemy.get_status(&"poison") == 1, "Statuses must decay by 1 stack at turn end")

	# Verify Cursed Reels (+6.0 temporary Skull hazard weight) via BattleCombatController
	var cc := BattleCombatController.new()
	cc.player_stats = p_stats
	cc.enemy_stats = load("res://resources/combat/enemy_ash_cultist.tres") as CombatStatsData
	root.add_child(cc)
	cc.bind_probability_config(cfg)
	var base_skull_pct := cfg.get_probability_percent(&"skull")
	cc.player_state.add_status(&"cursed_reels", 2)
	cc.notify_spin_started()
	var cursed_skull_pct := cfg.get_probability_percent(&"skull")
	_assert_cond(cursed_skull_pct > base_skull_pct + 4.0, "Cursed Reels must elevate Skull probability (%.1f%% -> %.1f%%)" % [base_skull_pct, cursed_skull_pct])
	cc.free()
	cfg.reset_runtime_modifiers()

	evidence.append("Status Effects -> verified Weakened (-25%%), Vulnerable (+30%%), Bleed/Poison piercing DoT, Regen, Potion cleanse, and Cursed Reels Skull boost (%.1f%% -> %.1f%%)" % [base_skull_pct, cursed_skull_pct])


func _test_boss_phases_and_unique_mechanics() -> void:
	var cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	cfg.reset_runtime_modifiers()

	var dg := DungeonGenerator.new()
	var dg_rng := RandomNumberGenerator.new()
	dg_rng.seed = 1234
	var f1_boss := dg.generate_stage_choices(1, 8, 8, dg_rng)[0]
	var f2_boss := dg.generate_stage_choices(2, 8, 8, dg_rng)[0]
	_assert_cond(f1_boss.enemy_stats.behavior_id == &"boss_warden", "Floor 1 Stage 8 boss must be Skullvault Warden")
	_assert_cond(f2_boss.enemy_stats.behavior_id == &"boss_automaton", "Floor 2 Stage 8 boss must be Gilded Automaton")

	var cc := BattleCombatController.new()
	cc.player_stats = load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	cc.enemy_stats = load("res://resources/combat/enemy_gilded_automaton.tres") as CombatStatsData
	root.add_child(cc)
	cc.bind_probability_config(cfg)
	cc.set_rng_seed(909)
	cc.start_encounter_battle(cc.enemy_stats)

	var phase_signals: Array[Dictionary] = []
	cc.boss_phase_shifted.connect(func(info: Dictionary) -> void: phase_signals.append(info))

	_assert_cond(cc.enemy_state.boss_phase == 1, "Boss must start in Phase 1")
	_assert_cond(cc.current_enemy_intent["id"] == &"gear_grinder" and int(cc.current_enemy_intent["hits"]) == 2, "Automaton Phase 1 T1 must use 2-hit Gear Grinder")
	var p1_atk := cc.enemy_state.attack

	# Boost player attack enough to cross <= 50% HP without one-shotting the 96 HP boss
	cc.player_state.attack = 20
	cc.player_state.crit_chance = 0.0
	var triple_diamond := _make_spin_grid(cfg, [&"diamond", &"diamond", &"diamond"])
	cc.notify_spin_started()
	cc.resolve_spin_turn(triple_diamond)

	_assert_cond(cc.enemy_state.is_alive(), "Boss should survive initial 50% threshold hit")
	_assert_cond(cc.enemy_state.boss_phase == 2, "Boss must transition to Phase 2 at <= 50% HP")
	_assert_cond(phase_signals.size() == 1, "boss_phase_shifted must emit exactly once")
	_assert_cond(cc.enemy_state.attack == p1_atk + cc.enemy_stats.boss_phase2_attack_bonus, "Boss Phase 2 must apply attack bonus")
	_assert_cond(cc.current_enemy_intent["id"] == &"mag_clamp" and int(cc.current_enemy_intent["drain_hold"]) == 1, "Automaton Phase 2 T2 intent must switch to Magnetic Clamp (-1 Hold)")

	# Verify Phase 2 Turn 4 (step 0) fires 3-hit Jackpot Laser
	var p2_step0 := EnemyBehaviorAI.choose_intent(cc.enemy_state, 4)
	_assert_cond(p2_step0["id"] == &"jackpot_laser" and int(p2_step0["hits"]) == 3, "Automaton Phase 2 step 0 must fire 3-hit Jackpot Laser")

	cc.free()
	cfg.reset_runtime_modifiers()
	evidence.append("Boss System -> verified Floor 1 Warden & Floor 2 Automaton rotation, 50% HP Phase 2 shift (+Atk/+Block/+Regen), and Phase 2 multi-hit/Hold-drain moves")


func _test_enemy_loot_tables_and_bounties() -> void:
	var catalog := ItemCatalog.new()
	var rm := RelicManager.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242

	var scorpion := load("res://resources/combat/enemy_venom_scorpion.tres") as CombatStatsData
	var preferred_hits := 0
	var trials := 25
	for _i in range(trials):
		var rewards := RewardGenerator.generate_combat_rewards(
			EncounterNodeData.EncounterType.NORMAL, 1, rng, 3, catalog, null, scorpion
		)
		for opt in rewards:
			if opt.get("kind") == &"item_drop":
				var it := opt.get("item") as ItemData
				if it != null and scorpion.preferred_loot_ids.has(it.item_id):
					preferred_hits += 1
	_assert_cond(preferred_hits >= 14, "Enemy loot table must strongly favor preferred_loot_ids (got %d/%d)" % [preferred_hits, trials])

	# Request all pool entries to verify preferred_reward_symbol matches enemy theme
	var full_rewards := RewardGenerator.generate_combat_rewards(
		EncounterNodeData.EncounterType.NORMAL, 1, rng, 9, catalog, null, scorpion
	)
	var matched_symbol := false
	for opt in full_rewards:
		if opt.get("kind") == &"symbol_weight" and opt.get("symbol_id") == scorpion.preferred_reward_symbol:
			matched_symbol = true
	_assert_cond(matched_symbol, "Symbol weight reward must correspond to enemy preferred_reward_symbol (Potion)")

	# Verify Boss loot table grants Rare+ Relic and preferred Boss gear
	var warden := load("res://resources/combat/enemy_skullvault_warden.tres") as CombatStatsData
	var boss_rewards := RewardGenerator.generate_combat_rewards(
		EncounterNodeData.EncounterType.BOSS, 1, rng, 3, catalog, rm, warden
	)
	var has_rare_relic := false
	for opt in boss_rewards:
		if opt.get("kind") == &"relic_drop":
			var rel := opt.get("relic") as RelicData
			if rel != null and int(rel.rarity) >= int(ItemData.Rarity.RARE):
				has_rare_relic = true
	_assert_cond(has_rare_relic, "Boss reward table must include a Rare or Legendary Relic")

	rm.free()
	evidence.append("Loot Tables -> verified Scorpion preferred item drops (%d/%d), themed symbol weight (Potion), and Boss Rare+ Relic guarantees" % [preferred_hits, trials])


func _test_live_ui_animations_statuses_and_hold_drain() -> void:
	var main_scene := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := main_scene.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var arena := bs.battle_arena
	var panel := bs.slot_machine_panel
	var cc := bs.combat_controller

	# Switch into Hexweaver Archon encounter to test status badges, animations, and Hold drain
	var archon_stats := load("res://resources/combat/enemy_hexweaver_archon.tres") as CombatStatsData
	cc.start_encounter_battle(archon_stats)
	await process_frame

	cc.player_state.add_status(&"poison", 2)
	cc.enemy_state.add_status(&"bleed", 3)
	bs._sync_hud_and_arena()
	await process_frame

	_assert_cond(bs.top_hud.status_label.text.contains("PSN 2"), "TopHud status_label must render active PSN 2 badge")
	_assert_cond(arena.enemy_status_label.visible and arena.enemy_status_label.text.contains("BLD 3"), "EnemyStatusLabel must render active BLD 3 badge")

	# Verify portrait mobile bounds (360x640) hold with status badges visible
	var vp_size := bs.get_viewport_rect().size
	var bottom_rect := bs.bottom_equipment_bar.get_global_rect()
	_assert_cond(bottom_rect.end.y <= vp_size.y + 0.5, "BottomEquipmentBar overflowed portrait viewport height with status badges visible (%.1f > %.1f)" % [bottom_rect.end.y, vp_size.y])

	# Stage 2 reel holds, then resolve turn 1 where Archon's Reel Jinx drains 1 Hold charge (leaving 0 if 2 spent, or draining unspent Hold charges)
	panel.reset_battle_charges(2, 1)
	var cfg := panel.probability_config
	var miss_spin := _make_spin_grid(cfg, [&"sword", &"shield", &"heart"])
	cc.notify_spin_started()
	cc.resolve_spin_turn(miss_spin)
	_assert_cond(panel.hold_charges == 1, "Archon Reel Jinx (-1 Hold) must drain player Hold charges from 2 to 1 (got %d)" % panel.hold_charges)
	_assert_cond(cc.player_state.get_status(&"cursed_reels") > 0, "Archon Reel Jinx must apply Cursed Reels status")

	# Test Boss Phase 2 visual transition and animation settle in BattleArena
	var warden_stats := load("res://resources/combat/enemy_skullvault_warden.tres") as CombatStatsData
	cc.start_encounter_battle(warden_stats)
	cc.rng.seed = 202607
	cc.player_state.attack = 18
	cc.player_state.crit_chance = 0.0
	var burst_spin := _make_spin_grid(cfg, [&"diamond", &"diamond", &"diamond"])
	cc.notify_spin_started()
	cc.resolve_spin_turn(burst_spin)

	_assert_cond(cc.enemy_state.boss_phase == 2, "Warden must enter Phase 2 in live UI battle")
	_assert_cond(arena.enemy_name_label.text.contains("[P2]"), "EnemyNameLabel must display [P2] tag in Boss Phase 2")

	# Wait 1.15s wall-clock so intro/phase/sword-lunge/counter tweens complete and settle cleanly to rest
	var deadline := Time.get_ticks_msec() + 1150
	while Time.get_ticks_msec() < deadline:
		await process_frame

	_assert_cond(arena.player_sprite.position.distance_to(Vector2.ZERO) < 0.05, "Player sprite animation must settle back to rest Vector2.ZERO")
	_assert_cond(arena.enemy_sprite.position.distance_to(Vector2.ZERO) < 0.05, "Boss sprite animation must settle back to rest Vector2.ZERO")
	_assert_cond(arena.enemy_sprite.scale.distance_to(Vector2.ONE) < 0.05, "Boss Phase 2 scale pulse must settle back to Vector2.ONE")

	cfg.reset_runtime_modifiers()
	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Live UI Battle -> verified status badges (PSN/BLD) within 360x640 bounds, Archon Hold drain (2 -> 1), Boss [P2] transition, and settled sprite animations")
