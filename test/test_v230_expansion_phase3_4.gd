extends SceneTree

# Tests for G1 (Reel-Modifier Relics), G3 Step 2 (Enemy Locked Reel),
# Phase 3 Content Batch (3 relics, 3 enemies, 3 items, 2 mystery events),
# U5 (Bestiary kill persistence), and H4 (Colorblind palette + persistence).

var _failures: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _run() -> void:
	await _test_g1_reel_modifier_relics()
	await _test_g3_enemy_locked_reel()
	await _test_phase3_content_catalogs()
	await _test_phase3_new_enemies_and_events()
	await _test_u5_and_h4_persistence()

	if _failures > 0:
		push_error("test_v230_expansion_phase3_4: %d failures" % _failures)
		quit(1)
	else:
		print("ALL test_v230_expansion_phase3_4 CHECKS PASSED")
		quit(0)


func _test_g1_reel_modifier_relics() -> void:
	var prob_cfg := (load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig).duplicate() as SlotProbabilityConfig
	prob_cfg.reset_runtime_modifiers()
	var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var player := CombatantState.new(p_stats)
	var rm := RelicManager.new()
	rm.bind_targets(player, prob_cfg)

	# 1. Weighted Drum doubles Reel 0 Sword weight without touching Reel 1
	var sword := prob_cfg.get_symbol_by_id(&"sword")
	var base_r0 := prob_cfg.get_effective_weight(sword, 0)
	var base_r1 := prob_cfg.get_effective_weight(sword, 1)
	var drum := rm.catalog.get_relic(&"weighted_drum")
	_check(drum != null, "G1: Weighted Drum relic loads")
	rm.add_relic(drum)
	_check(is_equal_approx(prob_cfg.get_effective_weight(sword, 0), base_r0 * 2.0), "G1: Weighted Drum doubles Reel 1 Sword weight")
	_check(is_equal_approx(prob_cfg.get_effective_weight(sword, 1), base_r1), "G1: Weighted Drum leaves Reel 2 Sword weight unchanged")

	# 2. Wild Seed turns an unheld center reel Wild on every 4th spin
	var rm2 := RelicManager.new()
	rm2.bind_targets(player, prob_cfg)
	rm2.add_relic(rm2.catalog.get_relic(&"wild_seed"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	var shield := prob_cfg.get_symbol_by_id(&"shield")
	var got_wild_on_4 := false
	for spin_i in range(1, 5):
		var wins: Array = [[shield, shield, shield], [shield, shield, shield], [shield, shield, shield]]
		rm2.manipulate_payline(wins, [false, false, false] as Array[bool], prob_cfg, rng)
		if spin_i == 4:
			for w in wins:
				if (w[1] as SlotSymbolData).symbol_id == &"wild":
					got_wild_on_4 = true
	_check(got_wild_on_4, "G1: Wild Seed blooms Wild on 4th spin")

	# 3. Echo Chamber upgrades Pairs to 3x at ~12% over 2,000 seeded spins
	var rm3 := RelicManager.new()
	rm3.bind_targets(player, prob_cfg)
	rm3.add_relic(rm3.catalog.get_relic(&"echo_chamber"))
	var coin := prob_cfg.get_symbol_by_id(&"gold")
	var echoes := 0
	var rng3 := RandomNumberGenerator.new()
	rng3.seed = 20261219
	for _i in range(2000):
		var wins: Array = [[sword, sword, sword], [sword, sword, sword], [coin, coin, coin]]
		rm3.manipulate_payline(wins, [false, false, false] as Array[bool], prob_cfg, rng3)
		if (wins[2][1] as SlotSymbolData).symbol_id == &"sword":
			echoes += 1
	var rate := float(echoes) / 2000.0
	_check(rate > 0.08 and rate < 0.16, "G1: Echo Chamber upgrades Pairs to 3x near 12%% (got %.1f%%)" % (rate * 100.0))
	rm.free()
	rm2.free()
	rm3.free()


func _test_g3_enemy_locked_reel() -> void:
	var panel_scene := load("res://scenes/ui/slot_machine_panel.tscn") as PackedScene
	var panel := panel_scene.instantiate() as SlotMachinePanel
	root.add_child(panel)
	await process_frame
	panel.set_rng_seed(54321)
	panel.reel_stop_stagger = 0.0
	panel.first_reel_spin_time = 0.01

	# Lock Reel 2 (index 1) for 2 spins
	var locked_sym := panel.reel_controllers[1].current_window[1] as SlotSymbolData
	panel.lock_reel_for_spins(1, 2)
	_check(panel.enemy_locked_reel == 1 and panel.enemy_lock_spins_remaining == 2, "G3: Reel 2 locked for 2 spins")
	_check(panel.hold_buttons[1].text == "LOCK(2)", "G3: Hold button shows LOCK(2)")

	panel.request_spin()
	panel.finish_spin_immediately()
	await process_frame
	_check(panel.reel_controllers[1].current_window[1] == locked_sym, "G3: Reel 2 keeps locked symbol on spin 1")
	_check(panel.enemy_lock_spins_remaining == 1, "G3: Lock decrements to 1 after spin 1")

	panel.request_spin()
	panel.finish_spin_immediately()
	await process_frame
	_check(panel.reel_controllers[1].current_window[1] == locked_sym, "G3: Reel 2 keeps locked symbol on spin 2")
	_check(panel.enemy_locked_reel == -1 and panel.enemy_lock_spins_remaining == 0, "G3: Reel 2 unlocks after 2 spins")
	panel.queue_free()
	await process_frame


func _test_phase3_content_catalogs() -> void:
	var rcat := RelicCatalog.new()
	_check(rcat.get_all_relics().size() >= 15, "Phase 3: RelicCatalog has at least 15 relics (got %d)" % rcat.get_all_relics().size())
	for rel in rcat.get_all_relics():
		_check(rel.icon != null and not rel.description.is_empty(), "Phase 3: Relic %s has icon & desc" % String(rel.relic_id))

	var icat := ItemCatalog.new()
	_check(icat.get_all_items().size() >= 39, "Phase 3: ItemCatalog has at least 39 items (got %d)" % icat.get_all_items().size())
	for req_id in [&"loaded_gauntlets", &"clover_signet", &"chrono_elixir"]:
		var it := icat.get_item(req_id)
		_check(it != null and it.icon != null, "Phase 3: Item %s loaded with icon" % String(req_id))

	_check(CodexData.BESTIARY_ENTRIES.size() >= 15, "Phase 3: Bestiary has at least 15 entries")


func _test_phase3_new_enemies_and_events() -> void:
	for entry in [
		["res://resources/combat/enemy_chain_jailer.tres", &"iron_shackle"],
		["res://resources/combat/enemy_gilded_mimic.tres", &"vault_bite"],
		["res://resources/combat/enemy_void_croupier.tres", &"rigged_lock"],
	]:
		var stats := load(String(entry[0])) as CombatStatsData
		_check(stats != null and stats.sprite != null, "Phase 3: Enemy %s loads with sprite" % String(entry[0]))
		var st := CombatantState.new(stats)
		var it1 := EnemyBehaviorAI.choose_intent(st, 1)
		var it2 := EnemyBehaviorAI.choose_intent(st, 2)
		var it3 := EnemyBehaviorAI.choose_intent(st, 3)
		_check(it1["id"] == entry[1], "Phase 3: %s turn 1 intent is %s" % [stats.display_name, String(entry[1])])
		_check(not String(it2["display"]).is_empty() and not String(it3["display"]).is_empty(), "Phase 3: %s has 3-step cycle" % stats.display_name)

	var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var player := CombatantState.new(p_stats)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for mv in [&"clockwork_smith", &"cursed_shrine"]:
		var enc := EncounterNodeData.new()
		enc.encounter_type = EncounterNodeData.EncounterType.MYSTERY
		enc.event_variant = mv
		enc.floor_number = 1
		var opts := RewardGenerator.build_event_options(enc, player, null, rng, null)
		_check(opts.size() >= 2, "Phase 3: Mystery event %s builds options (%d)" % [String(mv), opts.size()])


func _test_u5_and_h4_persistence() -> void:
	# H4 Colorblind palette colors differ from Default
	UIPalette.colorblind_mode = UIPalette.ColorblindMode.OFF
	var def_hp := UIPalette.semantic_color(&"hp")
	UIPalette.colorblind_mode = UIPalette.ColorblindMode.DEUTERANOPIA
	var deu_hp := UIPalette.semantic_color(&"hp")
	UIPalette.colorblind_mode = UIPalette.ColorblindMode.PROTANOPIA
	var pro_hp := UIPalette.semantic_color(&"hp")
	_check(def_hp != deu_hp and deu_hp != pro_hp, "H4: Deuteranopia & Protanopia semantic HP colors are distinct")
	UIPalette.colorblind_mode = UIPalette.ColorblindMode.OFF

	# Save/load round-trip for U5 Bestiary kills & H4 Colorblind mode
	var tmp_dir := ProjectSettings.globalize_path("res://test/.tmp_v230_exp")
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var sm := SaveManager.new()
	sm.save_dir = tmp_dir
	sm.auto_save_enabled = false
	sm.record_enemy_kill("chain_jailer")
	sm.saved_colorblind_mode = UIPalette.ColorblindMode.DEUTERANOPIA
	_check(sm.save_meta_profile(), "U5/H4: save_meta_profile succeeds")

	var sm2 := SaveManager.new()
	sm2.save_dir = tmp_dir
	sm2.auto_save_enabled = false
	_check(sm2.load_meta_profile(), "U5/H4: load_meta_profile succeeds")
	_check(sm2.get_enemy_kill_count("chain_jailer") == 1, "U5: Bestiary kill count persisted for chain_jailer")
	_check(sm2.saved_colorblind_mode == UIPalette.ColorblindMode.DEUTERANOPIA, "H4: saved_colorblind_mode persisted")
	sm.free()
	sm2.free()

	# Clean up temp dir
	var d := DirAccess.open(tmp_dir)
	if d != null:
		d.list_dir_begin()
		var fn := d.get_next()
		while not fn.is_empty():
			if not d.current_is_dir():
				d.remove(fn)
			fn = d.get_next()
		d.list_dir_end()
	DirAccess.remove_absolute(tmp_dir)
