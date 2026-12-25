extends SceneTree


func _initialize() -> void:
	call_deferred("_run_checks")


func _run_checks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2100

	# 1. Symbol Enchanting via RewardGenerator & SlotCombatResolver
	var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var e_stats := load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData
	var player := CombatantState.new(p_stats)
	var enemy := CombatantState.new(e_stats)
	player.current_hp = 20

	var sword_sym := SlotSymbolData.new()
	sword_sym.symbol_id = &"sword"
	sword_sym.display_name = "Sword"

	var spin := SlotSpinResult.new()
	spin.combo_type = SlotSpinResult.ComboType.PAIR
	spin.matched_symbol = sword_sym
	spin.matched_count = 2
	spin.is_winning_spin = true
	spin.payline = [sword_sym, sword_sym, sword_sym]

	var ench_opt := {
		"kind": &"symbol_enchant",
		"symbol_id": &"sword",
		"enchant_id": &"vampiric",
		"label": "Reel Smith: Enchant Sword with Vampiric",
	}
	var msg := RewardGenerator.apply_choice_effect(ench_opt, player, null, null, null)
	if player.get_symbol_enchant(&"sword") != &"vampiric" or msg.is_empty():
		printerr("FAIL: symbol_enchant reward did not apply vampiric to sword")
		quit(1)
		return

	var rep_vamp := SlotCombatResolver.resolve_player_spin(spin, player, enemy, rng, null)
	if rep_vamp.player_healed < 3:
		printerr("FAIL: vampiric enchant did not heal player on winning sword spin")
		quit(1)
		return

	player.set_symbol_enchant(&"sword", &"gilded")
	var rep_gild := SlotCombatResolver.resolve_player_spin(spin, player, enemy, rng, null)
	if rep_gild.player_gold_gained < 5:
		printerr("FAIL: gilded enchant did not grant +5G on sword spin")
		quit(1)
		return

	player.set_symbol_enchant(&"sword", &"warded")
	var rep_ward := SlotCombatResolver.resolve_player_spin(spin, player, enemy, rng, null)
	if rep_ward.player_block_gained < 4:
		printerr("FAIL: warded enchant did not grant +4 Block on sword spin")
		quit(1)
		return

	# 2. Curse Boss Pacts (Cursed Furnace: double gold + start_burn_cell)
	var furnace: Dictionary = {}
	for p in HeroPerkCatalog.BOSS_PACTS:
		if StringName(p["id"]) == &"cursed_furnace":
			furnace = p
			break
	if furnace.is_empty():
		printerr("FAIL: cursed_furnace Boss Pact missing")
		quit(1)
		return
	HeroPerkCatalog.apply_entry(furnace, player)
	if not player.has_curse(&"double_gold_pact") or not player.has_curse(&"start_burn_cell"):
		printerr("FAIL: cursed_furnace did not add double_gold_pact and start_burn_cell curses")
		quit(1)
		return

	# 3. Trigger-based Subclass Perks (Ironclad Thorns Plate & Warlock Hex Shield)
	var p2 := CombatantState.new(p_stats)
	var e2 := CombatantState.new(e_stats)
	p2.add_perk(&"ironclad_thorns_plate")
	var e_hp_before := e2.current_hp
	var e_rep := SlotCombatResolver.resolve_enemy_intent({"damage": 8, "label": "Slash"}, e2, p2, rng, null)
	if e_rep.thorns_damage_to_enemy < 4 or e2.current_hp >= e_hp_before:
		printerr("FAIL: ironclad_thorns_plate did not reflect 4 thorns damage")
		quit(1)
		return
	if p2.battle_damage_taken <= 0:
		printerr("FAIL: battle_damage_taken not tracked on enemy hit")
		quit(1)
		return

	# 4. Challenge Mutators + Event/Flawless Bounties + Run Save/Load persistence
	var sm := SaveManager.new()
	sm.auto_save_enabled = false
	sm.set_save_directory("res://.godot/tmp_test_v2100")
	sm.reset_meta_profile_in_memory()
	root.add_child(sm)

	if SaveManager.get_next_mutator_id("none") != "all_elites":
		printerr("FAIL: mutator cycle did not advance from none to all_elites")
		quit(1)
		return

	sm.selected_mutator_id = "glass_cannon"
	var p3 := CombatantState.new(p_stats)
	sm.apply_meta_bonuses_to_new_run(p3, null, null)
	if not p3.has_curse(&"glass_cannon_mutator"):
		printerr("FAIL: glass_cannon mutator did not attach glass_cannon_mutator curse")
		quit(1)
		return

	var ev1 := sm.record_event_discovery("cursed_dice")
	var ev2 := sm.record_event_discovery("cursed_dice")
	if ev1 != 10 or ev2 != 0:
		printerr("FAIL: event discovery bounty should award 10 once, got %d then %d" % [ev1, ev2])
		quit(1)
		return

	var flaw := sm.award_flawless_boss_bounty()
	if flaw != 15 or sm.flawless_boss_clears != 1:
		printerr("FAIL: flawless boss bounty did not award 15 shards")
		quit(1)
		return

	# Persist enchants, perks, curses across active run save/load
	var pc := RunProgressionController.new()
	root.add_child(pc)
	pc.start_new_run(p3, null, true)
	p3.set_symbol_enchant(&"lightning", &"chain_lightning")
	p3.add_perk(&"stormcaller_static_charge")
	p3.add_curse(&"start_burn_cell")
	if not sm.save_active_run(pc, p3, null, null, null, null):
		printerr("FAIL: save_active_run failed")
		quit(1)
		return

	var loaded := sm.load_active_run_data()
	var p4 := CombatantState.new(p_stats)
	if not sm.apply_active_run(loaded, pc, p4, null, null, null, null):
		printerr("FAIL: apply_active_run failed")
		quit(1)
		return
	if p4.get_symbol_enchant(&"lightning") != &"chain_lightning" or not p4.has_perk(&"stormcaller_static_charge") or not p4.has_curse(&"start_burn_cell"):
		printerr("FAIL: enchants/perks/curses did not survive save/load roundtrip")
		quit(1)
		return
	sm.clear_active_run()

	# 5. Material & Heartbeat SFX cues registered & loadable
	var sfx := SfxHooks.new()
	root.add_child(sfx)
	for cue in [&"potion_cork", &"parchment_rustle", &"blade_draw", &"low_hp_heartbeat"]:
		if not SfxHooks.DEFAULT_CUE_PATHS.has(cue) or not ResourceLoader.exists(String(SfxHooks.DEFAULT_CUE_PATHS[cue])):
			printerr("FAIL: missing SFX cue %s" % String(cue))
			quit(1)
			return

	print("PASS: v2.10.0 complete features verified (enchants, curse pacts, trigger perks, mutators, bounties, save/load, material SFX).")
	quit(0)
