extends "res://test/support/test_base.gd"


func run_tests() -> void:
	suite_name = "V2.1.0 STATIC UI & A-F IMPROVEMENTS"

	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen

	# 1. Static Non-Rescaling UI: extreme long text must NOT change panel sizes!
	var top_before := bs.top_hud.size
	var arena_before := bs.battle_arena.size
	var slot_before := bs.slot_machine_panel.size
	var bot_before := bs.bottom_equipment_bar.size

	bs.slot_machine_panel.readout_label.text = "MEGA SUPER JACKPOT CRIT! FEVER x1.25! WAGER x1.5! HOT HAND x1.60! +999 DMG +500 BLK +1200G!"
	bs.bottom_equipment_bar.detail_label.text = "[Legendary] Excalibur of Infinite Sevens: +12 Atk, +25% Crit, +10 Wild Wt, Extremely Long Flavor Description That Must Never Push Layout!"
	bs.battle_arena.set_combat_banner("Turn 99: FEVER x1.25! WAGER x1.5! NECROSIS +10! CHAIN SHOCK +6! You dealt 999 damage || Enemy struck for 42!")
	bs.top_hud.gold_label.text = "99999"
	bs.top_hud.hp_label.text = "999/999"
	await process_frame
	await process_frame

	assert_true(bs.top_hud.size.is_equal_approx(top_before), "TopHud must NOT rescale when long HP/Gold text is set")
	assert_true(bs.battle_arena.size.is_equal_approx(arena_before), "BattleArena must NOT rescale when long combat banner is set")
	assert_true(bs.slot_machine_panel.size.is_equal_approx(slot_before), "SlotMachinePanel must NOT rescale when long readout text is set")
	assert_true(bs.bottom_equipment_bar.size.is_equal_approx(bot_before), "BottomEquipmentBar must NOT rescale when long item description is set")
	record_evidence("Static UI Lock -> verified TopHud, BattleArena, SlotPanel, and BottomBar stay pixel-identical under 120-char text")

	# 2. Category A: Hot Hand streak multiplier & Elemental/Status Combos
	assert_eq(SlotCombatResolver.get_hot_hand_multiplier(1), 1.0, "Hot Hand at streak 1 = 1.0x")
	assert_eq(SlotCombatResolver.get_hot_hand_multiplier(2), 1.15, "Hot Hand at streak 2 = 1.15x")
	assert_eq(SlotCombatResolver.get_hot_hand_multiplier(3), 1.35, "Hot Hand at streak 3 = 1.35x")
	assert_eq(SlotCombatResolver.get_hot_hand_multiplier(4), 1.60, "Hot Hand at streak 4+ = 1.60x")

	var prob_cfg := bs.slot_machine_panel.probability_config
	var sym_l := prob_cfg.get_symbol_by_id(&"lightning")
	var sym_sh := prob_cfg.get_symbol_by_id(&"shield")
	var p := CombatantState.new(load("res://resources/combat/player_ironclad.tres") as CombatStatsData)
	var e := CombatantState.new(load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	p.current_hp = 30
	p.add_status(&"bleed", 2)
	e.max_hp = 100
	e.current_hp = 100
	e.add_status(&"vulnerable", 2)
	e.add_status(&"bleed", 2)
	e.add_status(&"poison", 2)
	var combo_spin := SlotComboEvaluator.evaluate_payline([sym_l, sym_l, sym_sh])
	var rep := SlotCombatResolver.resolve_player_spin(combo_spin, p, e, rng, null)
	assert_true(rep.combat_log_line.contains("CHAIN SHOCK +6!"), "Vulnerable + Lightning must trigger Chain Shock")
	assert_true(rep.combat_log_line.contains("CAUTERIZE +4HP!"), "Bleed + Shield must trigger Cauterize heal")
	assert_true(rep.combat_log_line.contains("NECROSIS +10!"), "Enemy Bleed + Poison must trigger Necrosis Burst")
	record_evidence("Category A -> verified Hot Hand (1.15/1.35/1.60x) and Chain Shock + Cauterize + Necrosis status combos")

	# 3. Category B: Floor Biome Modifiers
	assert_eq(RunProgressionController.get_biome_modifier(1)["id"], &"badlands_gold", "Floor 1 biome modifier")
	assert_eq(RunProgressionController.get_biome_modifier(2)["id"], &"crypt_bleed", "Floor 2 biome modifier")
	assert_eq(RunProgressionController.get_biome_modifier(3)["id"], &"vault_wealth", "Floor 3 biome modifier")
	assert_eq(RunProgressionController.get_biome_modifier(4)["id"], &"gilded_curse", "Floor 4 biome modifier")
	assert_eq(RunProgressionController.get_biome_modifier(5)["id"], &"abyssal_charge", "Floor 5 biome modifier")
	record_evidence("Category B -> verified all 4 Floor Biome Modifiers")

	# 4. Category C: 2-Piece Equipment Set Bonuses & Relic Awakening (+)
	var inv := bs.inventory_manager
	var storm_w := ItemData.new()
	storm_w.item_id = &"test_storm_blade"
	storm_w.display_name = "Storm Blade"
	storm_w.category = ItemData.ItemCategory.WEAPON
	var storm_a := ItemData.new()
	storm_a.item_id = &"test_thunder_cloak"
	storm_a.display_name = "Thunder Cloak"
	storm_a.category = ItemData.ItemCategory.ARMOR
	inv.equipped[0] = storm_w
	inv.equipped[1] = storm_a
	inv.recalculate_and_apply_bonuses()
	var sets := inv.get_active_set_bonuses()
	assert_true(sets.size() >= 1 and sets[0]["id"] == &"stormcaller_set", "2 Storm items must activate Stormcaller Set (2pc)")

	var rm := bs.relic_manager
	rm.reset_for_new_run()
	var coil := rm.catalog.get_relic(&"thunder_coil")
	assert_true(rm.add_relic(coil), "Add thunder_coil relic")
	assert_true(rm.awaken_relic(&"thunder_coil"), "Awaken thunder_coil relic to +")
	assert_true(rm.is_relic_awakened(&"thunder_coil"), "thunder_coil must report awakened")
	assert_true(not rm.awaken_relic(&"thunder_coil"), "Cannot awaken same relic twice")
	record_evidence("Category C -> verified Stormcaller 2pc Set Bonus and Relic Awakening (+)")

	# 5. Category D: Sanctuary Bounty Board Contracts
	var sm := bs.save_manager
	sm.auto_save_enabled = false
	sm.reset_meta_profile_in_memory()
	var b_shards := sm.evaluate_bounties_for_run({"jackpots": 2, "best_hit": 55, "floor_number": 2})
	assert_eq(b_shards, 50, "Completing all 3 Bounties must award +50 Soul Shards")
	assert_eq(sm.evaluate_bounties_for_run({"jackpots": 3, "best_hit": 60, "floor_number": 3}), 0, "Completed bounties must not pay twice")
	record_evidence("Category D -> verified Sanctuary Bounty Board (+50 Shards across 3 contracts, deduplicated)")

	# 6. Categories E & F: Kill-Cam Shatter & One-Handed Lever Swap
	UIMotion.reduced_motion = false
	bs.battle_arena.reduced_screen_shake = false
	var vfx_before := bs.battle_arena.vfx_layer.get_child_count()
	bs.battle_arena.play_kill_cam_shatter(true)
	assert_true(bs.battle_arena.vfx_layer.get_child_count() >= vfx_before + 10, "Kill-Cam shatter must spawn pixel shards on VfxLayer")
	bs.slot_machine_panel.set_lever_on_left(true)
	var body_row := bs.slot_machine_panel.lever_button.get_parent()
	assert_eq(bs.slot_machine_panel.lever_button.get_index(), 0, "set_lever_on_left(true) must move LeverButton to left (index 0)")
	bs.slot_machine_panel.set_lever_on_left(false)
	assert_eq(bs.slot_machine_panel.lever_button.get_index(), body_row.get_child_count() - 1, "set_lever_on_left(false) must restore LeverButton to right")
	record_evidence("Categories E & F -> verified Kill-Cam pixel shatter and One-Handed Lever Swap")

	main_node.free()
	await process_frame
