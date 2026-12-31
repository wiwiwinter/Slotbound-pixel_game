extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("[FAIL] ", msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== DEVIL'S GAMBLE v2.6.0 New Mobs Test Suite ===")
	_test_catalog_and_bestiary_registration()
	_test_vault_thief_steal_and_drop()
	_test_iron_locksmith_reel_locks()
	_test_hazard_mage_cell_corruption()
	_test_armored_sentinel_damage_threshold()
	_test_fog_hunter_refog_on_death()

	print("=== New Mobs Tests: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_catalog_and_bestiary_registration() -> void:
	var gen := DungeonGenerator.new()
	var expected_ids := ["vault_thief", "iron_locksmith", "hazard_mage", "armored_sentinel", "fog_hunter"]
	for uid in expected_ids:
		var found := gen.find_enemy_by_unit_id(uid)
		_check(found != null, "DungeonGenerator registers enemy %s" % uid)
		var in_bestiary := false
		for entry in CodexData.BESTIARY_ENTRIES:
			if String(entry.get("id", "")) == uid:
				in_bestiary = true
				break
		_check(in_bestiary, "CodexData.BESTIARY_ENTRIES includes %s" % uid)

	var fog_stats := gen.find_enemy_by_unit_id("fog_hunter")
	_check(fog_stats != null and is_equal_approx(fog_stats.relic_drop_chance, 1.0), "Fog Hunter Elite has relic_drop_chance == 1.0")


func _test_vault_thief_steal_and_drop() -> void:
	var thief_stats := load("res://resources/combat/enemy_vault_thief.tres") as CombatStatsData
	var player_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var ctrl := BattleCombatController.new()
	ctrl.player_stats = player_stats
	root.add_child(ctrl)
	ctrl.start_encounter_battle(thief_stats)
	ctrl.player_state.gold = 30

	var intent0 := EnemyBehaviorAI.choose_intent(ctrl.enemy_state, 1, ctrl.player_state)
	_check(int(intent0.get("steal_gold", 0)) == 6, "Vault Thief turn 1 intent steals 6G")

	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var rep := SlotCombatResolver.resolve_enemy_intent(intent0, ctrl.enemy_state, ctrl.player_state, rng)
	_check(ctrl.player_state.gold == 24, "Vault Thief stole 6G from player (30 -> 24, got %d)" % ctrl.player_state.gold)
	_check(ctrl.enemy_state.stolen_gold == 6, "Vault Thief tracks 6 stolen_gold")
	_check(rep.combat_log_line.contains("Stole 6G"), "Enemy turn log mentions Stole 6G")

	# Killing the Thief refunds every stolen coin!
	ctrl.enemy_state.current_hp = 0
	var summary := ctrl._build_battle_summary(true)
	_check(ctrl.player_state.gold == 30, "Killing Vault Thief refunds stolen 6G (24 -> 30, got %d)" % ctrl.player_state.gold)
	_check(ctrl.enemy_state.stolen_gold == 0, "Vault Thief stolen_gold resets to 0 after refund")
	_check(int(summary.get("gold_earned", 0)) >= 6, "Battle summary includes refunded gold")

	ctrl.queue_free()


func _test_iron_locksmith_reel_locks() -> void:
	var stats := load("res://resources/combat/enemy_iron_locksmith.tres") as CombatStatsData
	var enemy := CombatantState.new(stats)
	var i1 := EnemyBehaviorAI.choose_intent(enemy, 1)
	var i3 := EnemyBehaviorAI.choose_intent(enemy, 3)
	_check(int(i1.get("lock_reel", -1)) == 1 and int(i1.get("lock_reel_spins", 0)) == 2, "Iron Locksmith turn 1 locks Reel 2 for 2 spins")
	_check(int(i3.get("lock_reel", -1)) == 0 and int(i3.get("lock_reel_spins", 0)) == 2, "Iron Locksmith turn 3 locks Reel 1 for 2 spins")


func _test_hazard_mage_cell_corruption() -> void:
	var stats := load("res://resources/combat/enemy_hazard_mage.tres") as CombatStatsData
	var enemy := CombatantState.new(stats)
	var i1 := EnemyBehaviorAI.choose_intent(enemy, 1)
	var i2 := EnemyBehaviorAI.choose_intent(enemy, 2)
	var i3 := EnemyBehaviorAI.choose_intent(enemy, 3)
	_check(i1.get("corrupt_cell", &"") == &"burn" and int(i1.get("corrupt_turns", 0)) == 2, "Hazard Mage turn 1 places Burn (2T)")
	_check(i2.get("corrupt_cell", &"") == &"frost" and int(i2.get("corrupt_turns", 0)) == 2, "Hazard Mage turn 2 places Frost (2T)")
	_check(i3.get("corrupt_cell", &"") == &"burn" and int(i3.get("corrupt_turns", 0)) == 3, "Hazard Mage turn 3 places Burn (3T)")


func _test_armored_sentinel_damage_threshold() -> void:
	var stats := load("res://resources/combat/enemy_armored_sentinel.tres") as CombatStatsData
	var enemy := CombatantState.new(stats)
	enemy.block = 0
	var hp0 := enemy.current_hp

	var hit4 := enemy.apply_damage(4, false, false)
	_check(int(hit4.get("hp_lost", -1)) == 0 and enemy.current_hp == hp0, "Armored Sentinel deflects direct damage under 5")

	var hit5 := enemy.apply_damage(5, false, false)
	_check(int(hit5.get("hp_lost", -1)) == 5 and enemy.current_hp == hp0 - 5, "Armored Sentinel takes damage of 5 or more")

	var dot3 := enemy.apply_damage(3, false, true)
	_check(int(dot3.get("hp_lost", -1)) == 3 and enemy.current_hp == hp0 - 8, "Piercing DoT still damages Armored Sentinel")


func _test_fog_hunter_refog_on_death() -> void:
	var prog := RunProgressionController.new()
	root.add_child(prog)
	var player := CombatantState.new(load("res://resources/combat/player_ironclad.tres"))
	var prob := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	prog.start_new_run(player, prob, true)
	prog.reveal_entire_floor_map()
	prog.grant_floor_map_reveal_rows(2)
	_check(prog.floor_map_revealed, "Floor map starts fully revealed before Fog Hunter dies")

	var fog_stats := load("res://resources/combat/enemy_fog_hunter.tres") as CombatStatsData
	var enc := EncounterNodeData.new()
	enc.encounter_type = EncounterNodeData.EncounterType.ELITE
	enc.enemy_stats = fog_stats
	enc.gold_reward = 25
	prog.current_encounter = enc

	prog.on_combat_finished(true, {"enemy_name": "Fog Hunter", "turns": 3}, player)
	_check(not prog.floor_map_revealed, "Fog Hunter death clears floor_map_revealed")
	_check(prog.floor_bonus_reveal_rows == 0, "Fog Hunter death clears floor_bonus_reveal_rows")
	_check(prog.get_effective_reveal_radius() == 1, "Fog Hunter death reduces effective reveal radius from 2 -> 1 (got %d)" % prog.get_effective_reveal_radius())

	prog.queue_free()
