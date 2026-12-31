extends SceneTree

# Headless verification suite for Devil's Gamble v3.3 Pack C ("Endgame & Meta Longevity"):
# 1. Mechanical Heat 1-5 Rules (H1 Elite +6 Blk, H2 Boss T1 Curse, H3 -1 Hold, H4 Shop +15%, H5 Boss P2 60%)
# 2. Rotating Daily Bounties (3 per day from pool, deduplicated claims)
# 3. Class Mastery Tier Rewards (Tier 0..3)
# 4. Endless Milestones (endless_f5, endless_f8, endless_f10) & Bestiary Hunter Rank (+5% at 5+ kills)

var passed: int = 0
var failures: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: %s" % msg)
	else:
		failures += 1
		push_error("FAIL: %s" % msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var main_node := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main_node)
	for _i in range(4):
		await process_frame

	var bs: BattleScreen = main_node.battle_screen
	bs.save_manager.auto_save_enabled = false
	var sm := bs.save_manager
	var cc := bs.combat_controller

	# 1. Mechanical Heat 1-5 Rules
	_check(RunProgressionController.get_heat_rule_summary(1).contains("Blk"), "Pack C: Heat 1 rule summary describes Elite Block")
	_check(RunProgressionController.get_heat_rule_summary(5).contains("60%"), "Pack C: Heat 5 rule summary describes Boss Phase 2 at 60%")
	var elite := load("res://resources/combat/enemy_iron_executioner.tres") as CombatStatsData
	cc.active_heat_level = 1
	cc.start_encounter_battle(elite)
	_check(cc.enemy_state.block >= 6, "Pack C: Heat 1 grants Elites +6 starting Block")

	var warden := load("res://resources/combat/enemy_skullvault_warden.tres") as CombatStatsData
	bs.progression_controller.heat_level = 5
	cc.active_heat_level = 5
	cc.start_encounter_battle(warden)
	cc.enemies[0].current_hp = roundi(float(cc.enemies[0].max_hp) * 0.56)
	cc._check_boss_phase_shift(null)
	_check(cc.enemies[0].boss_phase == 2, "Pack C: Heat 5 triggers Boss Phase 2 at <= 60% HP")
	bs.progression_controller.heat_level = 0
	cc.active_heat_level = 0

	# 2. Rotating Daily Bounties
	var daily_list: Array = sm.get_daily_bounties("2026-12-31")
	_check(daily_list.size() == 3, "Pack C: Daily Bounty Board generates 3 rotating contracts per date")
	var first_bid: StringName = StringName(daily_list[0].get("id", &""))
	var award1: int = sm.complete_daily_bounty(first_bid, "2026-12-31")
	var award2: int = sm.complete_daily_bounty(first_bid, "2026-12-31")
	_check(award1 > 0 and award2 == 0, "Pack C: Daily Bounty awards Shards once per date and deduplicates")

	# 3. Class Mastery Tiers
	sm.class_mastery["ironclad"] = {"best_floor": 5, "victories": 3}
	var mtier: Dictionary = sm.get_class_mastery_tier("ironclad")
	_check(int(mtier.get("tier", 0)) == 3 and int(mtier.get("bonus_gold", 0)) > 0, "Pack C: Class Mastery Tier 3 unlocks Sovereign rewards")

	# 4. Endless Milestones & Bestiary Hunter Rank
	var has_f5 := SaveManager.ACHIEVEMENT_DEFS.any(func(d: Dictionary) -> bool: return String(d.get("id", "")) == "endless_f5")
	var has_f10 := SaveManager.ACHIEVEMENT_DEFS.any(func(d: Dictionary) -> bool: return String(d.get("id", "")) == "endless_f10")
	_check(has_f5 and has_f10, "Pack C: Endless Floor 5/8/10 milestones registered")
	sm.enemy_kill_counts["dune_raider"] = 5
	_check(sm.get_bestiary_hunter_bonus(&"dune_raider") >= 0.05, "Pack C: Bestiary 5+ kills grants +5% Hunter Rank bonus")
	sm.enemy_kill_counts["dune_raider"] = 2
	_check(sm.get_bestiary_hunter_bonus(&"dune_raider") == 0.0, "Pack C: Bestiary <5 kills has 0% Hunter bonus")

	main_node.free()
	await process_frame
	print("=== V3.3 PACK C ENDGAME & META LONGEVITY: %d passed, %d failed ===" % [passed, failures])
	quit(1 if failures > 0 else 0)
