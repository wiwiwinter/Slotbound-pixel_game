extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("PHASE 6 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	_test_relic_catalog_and_luck_probabilities()
	_test_symbol_manipulation_rules()
	_test_build_synergies_and_jackpots()
	await _test_live_hold_reroll_and_relic_ui()

	print("=== PHASE 6 RELICS & MANIPULATION TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL PHASE 6 TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== PHASE 6 FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)


func _test_relic_catalog_and_luck_probabilities() -> void:
	var catalog := RelicCatalog.new()
	var all := catalog.get_all_relics()
	_assert_cond(all.size() >= 8, "Expected at least 8 relics in catalog, got %d" % all.size())
	for rel in all:
		_assert_cond(rel.icon != null and not rel.description.is_empty(), "Relic %s missing icon or description" % String(rel.relic_id))

	# Verify Luck modifies actual weighted reel symbol generation across 4,000 rolls
	var cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	cfg.reset_runtime_modifiers()

	var rng_base := RandomNumberGenerator.new()
	rng_base.seed = 60606
	cfg.set_luck_points(3)
	var rare_base := 0
	var skull_base := 0
	for _i in range(4000):
		var s := cfg.roll_symbol(rng_base)
		if s.symbol_id == &"diamond" or s.symbol_id == &"wild":
			rare_base += 1
		elif s.symbol_id == &"skull":
			skull_base += 1

	var rng_lucky := RandomNumberGenerator.new()
	rng_lucky.seed = 60606
	cfg.set_luck_points(9)
	var rare_lucky := 0
	var skull_lucky := 0
	for _i in range(4000):
		var s := cfg.roll_symbol(rng_lucky)
		if s.symbol_id == &"diamond" or s.symbol_id == &"wild":
			rare_lucky += 1
		elif s.symbol_id == &"skull":
			skull_lucky += 1

	_assert_cond(rare_lucky > rare_base + 120, "Luck 9 must generate significantly more Diamond/Wild rolls (%d vs %d)" % [rare_lucky, rare_base])
	_assert_cond(skull_lucky < skull_base - 80, "Luck 9 must generate significantly fewer Skull hazard rolls (%d vs %d)" % [skull_lucky, skull_base])

	cfg.reset_runtime_modifiers()
	evidence.append("RelicCatalog & Luck RNG -> verified 8 relics; Luck 9 shifted 4,000-roll Diamond+Wild (%d -> %d) and Skull (%d -> %d)" % [rare_base, rare_lucky, skull_base, skull_lucky])


func _test_symbol_manipulation_rules() -> void:
	var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	cfg.reset_runtime_modifiers()

	var player := CombatantState.new(p_stats)
	var rm := RelicManager.new()
	rm.bind_targets(player, cfg)
	rm.add_relic(rm.catalog.get_relic(&"bone_totem"))
	rm.add_relic(rm.catalog.get_relic(&"alchemist_alembic"))

	var skull := cfg.get_symbol_by_id(&"skull")
	var sword := cfg.get_symbol_by_id(&"sword")
	var potion := cfg.get_symbol_by_id(&"potion")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77

	# Bone Ward Totem: first payline Skull transmutes into Shield; second Skull in same spin stays Skull
	rm.reset_spin_manipulations()
	var skull_win: Array[SlotSymbolData] = [sword, skull, sword]
	var potion_win: Array[SlotSymbolData] = [sword, potion, sword]
	var w0 := rm.manipulate_rolled_window(0, skull_win, cfg, rng)
	var w1 := rm.manipulate_rolled_window(1, skull_win, cfg, rng)
	_assert_cond(w0[1].symbol_id == &"shield", "Bone Ward Totem must transmute first payline Skull into Shield")
	_assert_cond(w1[1].symbol_id == &"skull", "Bone Ward Totem once-per-spin limit must preserve second Skull")

	# Alchemist Alembic: payline Potion upgrades into Wild (~35%+ chance)
	var upgraded_wilds := 0
	for i in range(40):
		rm.reset_spin_manipulations()
		var wp := rm.manipulate_rolled_window(2, potion_win, cfg, rng)
		if wp[1].symbol_id == &"wild":
			upgraded_wilds += 1
	_assert_cond(upgraded_wilds >= 6, "Alchemist Alembic must upgrade payline Potions into Wilds (got %d/40)" % upgraded_wilds)

	cfg.reset_runtime_modifiers()
	rm.free()
	evidence.append("Symbol Manipulation -> verified Bone Ward Totem (Skull -> Shield once/spin) and Alchemist Alembic (Potion -> Wild %d/40)" % upgraded_wilds)


func _test_build_synergies_and_jackpots() -> void:
	var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var e_stats := load("res://resources/combat/enemy_skullvault_warden.tres") as CombatStatsData
	var cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	cfg.reset_runtime_modifiers()

	var sword := cfg.get_symbol_by_id(&"sword")
	var shield := cfg.get_symbol_by_id(&"shield")
	var diamond := cfg.get_symbol_by_id(&"diamond")
	var rng := RandomNumberGenerator.new()

	# Build A: Baseline Starter on 3x Lightning / 3x Sword
	var base_player := CombatantState.new(p_stats)
	base_player.apply_damage(15, false, true)
	var base_enemy := CombatantState.new(e_stats)
	rng.seed = 999
	var base_spin := SlotComboEvaluator.evaluate_payline([sword, sword, sword])
	var base_rep := SlotCombatResolver.resolve_player_spin(base_spin, base_player, base_enemy, rng, null)

	# Build B: Storm Executioner (Bloodiron Greataxe + Bloodforged Fang + Thunderlord Coil)
	var storm_player := CombatantState.new(p_stats)
	var storm_inv := InventoryManager.new()
	var storm_rm := RelicManager.new()
	storm_inv.bind_targets(storm_player, cfg)
	storm_rm.bind_targets(storm_player, cfg, storm_inv)
	storm_inv.add_item(storm_inv.catalog.get_item(&"reaver_axe"))
	storm_inv.equip_from_backpack(0)
	storm_rm.add_relic(storm_rm.catalog.get_relic(&"blood_fang"))
	storm_rm.add_relic(storm_rm.catalog.get_relic(&"thunder_coil"))
	_assert_cond(storm_rm.has_synergy(&"storm_executioner"), "Storm Executioner synergy must activate")

	storm_player.apply_damage(15, false, true)
	storm_player.add_bonus_crit(1.0)
	var storm_enemy := CombatantState.new(e_stats)
	rng.seed = 999
	var storm_rep := SlotCombatResolver.resolve_player_spin(base_spin, storm_player, storm_enemy, rng, storm_rm)
	_assert_cond(storm_rep.enemy_hp_lost > base_rep.enemy_hp_lost + 10, "Storm Executioner build must deal substantially more damage (%d vs %d)" % [storm_rep.enemy_hp_lost, base_rep.enemy_hp_lost])
	_assert_cond(storm_rep.player_healed >= 5, "Storm Executioner + Bloodforged Fang must heal +5 HP on Critical Hit")

	# Build C: Iron Bastion (Aegis Plate + Bone Ward Totem + Sanctuary Hourglass) -> 3x Shield Bulwark Slam + Thorns reflection
	var tank_player := CombatantState.new(p_stats)
	var tank_inv := InventoryManager.new()
	var tank_rm := RelicManager.new()
	tank_inv.bind_targets(tank_player, cfg)
	tank_rm.bind_targets(tank_player, cfg, tank_inv)
	tank_inv.add_item(tank_inv.catalog.get_item(&"aegis_plate"))
	tank_inv.equip_from_backpack(0)
	tank_rm.add_relic(tank_rm.catalog.get_relic(&"bone_totem"))
	tank_rm.add_relic(tank_rm.catalog.get_relic(&"sanctuary_hourglass"))
	_assert_cond(tank_rm.has_synergy(&"iron_bastion"), "Iron Bastion synergy must activate")

	var tank_enemy := CombatantState.new(e_stats)
	var shield_triple := SlotComboEvaluator.evaluate_payline([shield, shield, shield])
	var slam_rep := SlotCombatResolver.resolve_player_spin(shield_triple, tank_player, tank_enemy, rng, tank_rm)
	_assert_cond(slam_rep.player_block_gained >= 20 and slam_rep.enemy_hp_lost >= 15, "3x Shield Bulwark Slam must grant heavy Block and deal Shield Slam damage")

	var enemy_strike_rep := SlotCombatResolver.resolve_enemy_intent(
		{"label": "Cleave", "damage": 14, "block": 0}, tank_enemy, tank_player, rng, tank_rm
	)
	_assert_cond(enemy_strike_rep.player_hp_lost == 0 and enemy_strike_rep.thorns_damage_to_enemy >= 7, "Iron Bastion must block attack and reflect 50% Thorns damage")

	# Build D: Golden Highroller + Prismatic Crown Super-Jackpot
	var gold_player := CombatantState.new(p_stats)
	gold_player.add_gold(90)
	var gold_inv := InventoryManager.new()
	var gold_rm := RelicManager.new()
	gold_inv.bind_targets(gold_player, cfg)
	gold_rm.bind_targets(gold_player, cfg, gold_inv)
	gold_inv.add_item(gold_inv.catalog.get_item(&"diamond_loupe"))
	gold_inv.equip_from_backpack(0)
	gold_rm.add_relic(gold_rm.catalog.get_relic(&"greed_idol"))
	gold_rm.add_relic(gold_rm.catalog.get_relic(&"prismatic_crown"))
	_assert_cond(gold_rm.has_synergy(&"golden_highroller"), "Golden Highroller synergy must activate")

	var gold_enemy := CombatantState.new(e_stats)
	var diam_triple := SlotComboEvaluator.evaluate_payline([diamond, diamond, diamond])
	var gold_rep := SlotCombatResolver.resolve_player_spin(diam_triple, gold_player, gold_enemy, rng, gold_rm)
	_assert_cond(gold_rep.jackpot_name.begins_with("Prismatic") and gold_rep.player_gold_gained >= 28, "Prismatic Crown + Golden Highroller must trigger Prismatic Jackpot and massive Gold payout")

	cfg.reset_runtime_modifiers()
	storm_inv.free()
	storm_rm.free()
	tank_inv.free()
	tank_rm.free()
	gold_inv.free()
	gold_rm.free()
	evidence.append("Build Synergies & Jackpots -> verified meaningful combat differences across Baseline (%d dmg), Storm Executioner (%d dmg + %d lifesteal), Iron Bastion (%d slam + %d thorns), and Golden Highroller (+%dG)" % [base_rep.enemy_hp_lost, storm_rep.enemy_hp_lost, storm_rep.player_healed, slam_rep.enemy_hp_lost, enemy_strike_rep.thorns_damage_to_enemy, gold_rep.player_gold_gained])


func _test_live_hold_reroll_and_relic_ui() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var panel := bs.slot_machine_panel
	var cc := bs.combat_controller
	var rm := bs.relic_manager

	panel.first_reel_spin_time = 0.04
	panel.reel_stop_stagger = 0.02

	# 1. Verify HoldBtn0..2 and RerollButton meet >=44x44, FOCUS_ALL, and fit inside 360x640
	var new_controls: Array[Button] = [panel.reroll_button]
	new_controls.append_array(panel.hold_buttons)
	for btn in new_controls:
		_assert_cond(btn.size.x >= 44.0 and btn.size.y >= 44.0, "Control %s smaller than 44x44 (%s)" % [btn.name, str(btn.size)])
		_assert_cond(btn.focus_mode == Control.FOCUS_ALL, "Control %s missing FOCUS_ALL" % btn.name)
		var r := btn.get_global_rect()
		_assert_cond(r.position.x >= -0.5 and r.end.x <= 360.5 and r.position.y >= -0.5 and r.end.y <= 640.5, "Control %s overflows 360x640 (%s)" % [btn.name, str(r)])

	# 2. Test Animated Hold Mechanics: Lock Reel 0 and Reel 2, spin ONLY Reel 1!
	var win0_locked := panel.reel_controllers[0].current_window.duplicate()
	var win2_locked := panel.reel_controllers[2].current_window.duplicate()

	panel.hold_buttons[0].pressed.emit()
	panel.hold_buttons[2].pressed.emit()
	await process_frame
	_assert_cond(panel.held_reels == [true, false, true], "Reels 0 and 2 must be staged as Held")
	_assert_cond(panel.hold_buttons[1].disabled, "3rd Hold button must disable when 2 reels are already Held")

	var landed: Array[int] = []
	panel.reel_landed.connect(func(idx: int, _w: Array[SlotSymbolData]) -> void: landed.append(idx))
	panel.spin_button.pressed.emit()
	var deadline := Time.get_ticks_msec() + 3000
	while panel.is_spinning and Time.get_ticks_msec() < deadline:
		await process_frame

	_assert_cond(landed == [1], "Only unheld Reel 1 must spin and land, got " + str(landed))
	_assert_cond(panel.reel_controllers[0].current_window == win0_locked, "Held Reel 0 must preserve its exact symbols")
	_assert_cond(panel.reel_controllers[2].current_window == win2_locked, "Held Reel 2 must preserve its exact symbols")
	_assert_cond(panel.hold_charges == 0 and panel.held_reels == [false, false, false], "Hold charges must commit to 0 and auto-release locks after spin")
	evidence.append("Live Reel Hold -> locked Reels 0 & 2, animated only Reel 1, preserved locked symbols, and committed Hold charges")

	# 3. Test Reroll Mechanics with Gambler's Loaded Die (+2 Rerolls, +4 Block on Reroll, NO enemy attack!)
	rm.add_relic(rm.catalog.get_relic(&"loaded_die"))
	panel.reset_battle_charges(rm.get_max_holds_per_battle(), rm.get_max_rerolls_per_battle())
	_assert_cond(panel.reroll_charges == 3, "Loaded Die must grant 3 total Reroll charges")

	var turn_before := cc.turn_number
	var blk_before := cc.player_state.block
	panel.reroll_button.pressed.emit()
	panel.finish_spin_immediately()
	await process_frame

	_assert_cond(panel.reroll_charges == 2, "Reroll must consume 1 Reroll charge (3 -> 2)")
	_assert_cond(cc.turn_number == turn_before, "Free-Action Reroll must not advance turn or trigger enemy counter-attack")
	_assert_cond(cc.player_state.block >= blk_before + 4, "Loaded Die must grant +4 Block on Reroll")
	evidence.append("Live Tactical Reroll -> consumed 1 Reroll charge, granted +4 Block via Loaded Die, and resolved payline without enemy retaliation")

	# 4. Test Relics & Synergies UI Tab inside InventoryModal
	bs.bottom_equipment_bar.slot_buttons[5].pressed.emit()
	await process_frame
	_assert_cond(bs.inventory_modal.visible, "Bottom Bag button must open InventoryModal")
	_assert_cond(bs.inventory_modal.toggle_relics_button.size.x >= 44.0 and bs.inventory_modal.toggle_relics_button.size.y >= 44.0, "ToggleRelicsButton must meet >=44x44")
	bs.inventory_modal.toggle_relics_button.pressed.emit()
	await process_frame
	_assert_cond(bs.inventory_modal._showing_relics_tab and bs.inventory_modal._bag_buttons.size() == 1, "Relics tab must display collected Loaded Die button")
	_assert_cond(bs.inventory_modal.tooltip_title_label.text.contains("Loaded Die"), "Relics tab tooltip must inspect Gambler's Loaded Die")
	_assert_cond(bs.inventory_modal.tooltip_desc_label.text.contains("Golden Highroller"), "Relics tab must show active Golden Highroller synergy (Luck 5)")
	bs.inventory_modal.close_modal()
	await process_frame
	evidence.append("Live Relics & Synergies Modal -> verified >=44x44 tab toggle, Loaded Die inspection, and active Golden Highroller synergy readout")

	panel.probability_config.reset_runtime_modifiers()
	main_node.free()
	await process_frame
	await process_frame
