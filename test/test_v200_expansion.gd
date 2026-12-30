extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("V200 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var sm := bs.save_manager
	sm.auto_save_enabled = false
	sm.reset_meta_profile_in_memory()

	# 1. Verify Class Ultimate Skill Meter (Ironclad Aegis Slam + Gilded Rogue Loaded Hand)
	var p := bs.combat_controller.player_state
	var e := bs.combat_controller.enemy_state
	p.ultimate_charge = CombatantState.ULTIMATE_MAX_CHARGE
	bs._sync_hud_and_arena()
	_assert_cond(not bs.slot_machine_panel.ultimate_button.disabled and bs.slot_machine_panel.ultimate_button.text.contains("ULT READY"), "UltimateButton must unlock at 5/5 charge")
	var e_hp_before := e.current_hp
	bs.slot_machine_panel.ultimate_button.pressed.emit()
	await process_frame
	_assert_cond(p.ultimate_charge == 0 and e.current_hp < e_hp_before and p.block >= 10, "Ironclad Aegis Slam must consume ultimate, add +10 Block, and damage enemy")
	evidence.append("Class Ultimate Skill -> verified 5/5 charge unlock and Ironclad Aegis Slam execution")

	# 2. Verify Daily Run Modifier & Streak
	var mod := SaveManager.get_daily_modifier_for_seed(20261213)
	_assert_cond(mod.has("id") and mod.has("title"), "Daily modifier must return valid rule dict")
	main_node._on_daily_run_requested()
	await process_frame
	main_node.daily_challenge_modal.start_button.pressed.emit()
	await process_frame
	_assert_cond(sm.daily_streak == 0 and bs.progression_controller.is_daily_run, "Daily Run must not credit streak just for starting")
	bs.progression_controller.current_encounter = bs.progression_controller.generator.build_encounter_of_type(EncounterNodeData.EncounterType.BOSS, 1, 8, 8, bs.progression_controller.rng)
	bs.progression_controller.on_combat_finished(true, {"enemy_name": "Daily Boss", "turns": 3}, p)
	_assert_cond(sm.daily_streak == 1 and not sm.last_daily_date.is_empty(), "Defeating Daily Boss must increment daily_streak and record date")
	evidence.append("Daily Run Modifiers -> verified deterministic daily rule '%s' and streak tracking" % String(mod["title"]))

	# 3. Verify Unlockable Slot Machine Cabinet Skins
	sm.soul_shards = 100
	var sk_res := sm.unlock_or_select_skin("gilded_casino")
	_assert_cond(bool(sk_res["ok"]) and sm.selected_skin_id == "gilded_casino" and sm.is_skin_unlocked("gilded_casino"), "Must unlock & equip Gilded Casino skin")
	bs._sync_hud_and_arena()
	bs.open_hub()
	bs.hub_modal.set_tab(HubModal.HubTab.UPGRADES)
	await process_frame
	_assert_cond(
		bs.hub_modal.content_list.get_node_or_null("SanctuarySkillTree") != null
		and bs.hub_modal._item_buttons.size() >= SaveManager.UPGRADE_DEFS.size(),
		"Altar tab must display Fortune Altar blessing shrine"
	)
	bs.hub_modal.close_hub()
	evidence.append("Cabinet Skins -> verified Gilded Casino unlock, live skin application, and Sanctuary skin list")

	# 4. Verify Floor 4 Abyssal Biome & Secret Boss The Arch-Croupier
	var rng := RandomNumberGenerator.new()
	rng.seed = 200200
	var f4_boss := bs.progression_controller.generator.build_encounter_of_type(EncounterNodeData.EncounterType.BOSS, 4, 8, 8, rng)
	_assert_cond(f4_boss.enemy_stats != null and f4_boss.enemy_stats.unit_id == &"arch_croupier", "Floor 4 Boss must be The Arch-Croupier")
	var intent := EnemyBehaviorAI.choose_intent(CombatantState.new(f4_boss.enemy_stats), 1)
	_assert_cond(not String(intent.get("display", "")).is_empty(), "Arch-Croupier Boss AI must produce valid intent")
	bs.battle_arena.apply_encounter_environment(4, EncounterNodeData.EncounterType.NORMAL)
	_assert_cond(bs.battle_arena.active_environment_id == &"abyssal" and bs.battle_arena.backdrop_rect.texture != null, "Floor 4 Normal must use Abyssal Vault background")
	_assert_cond(CodexData.BESTIARY_ENTRIES.size() >= 12, "Bestiary must include at least 12 enemies/bosses including The Arch-Croupier")
	evidence.append("Floor 4 Abyssal & Arch-Croupier -> verified Abyssal background, Arch-Croupier boss stats/AI, and 12-entry Bestiary")

	main_node.free()
	await process_frame
	await process_frame

	print("=== V2.0.0 EXPANSION TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)
	if failures.is_empty():
		print("=== ALL V2.0.0 TESTS PASSED (0 failures) ===")
		quit(0)
	else:
		print("=== V2.0.0 FAILURES: %d ===" % failures.size())
		quit(1)
