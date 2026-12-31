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
	print("=== DEVIL'S GAMBLE v2.6.0 Biomes & Floor Scaling Test Suite ===")
	_test_biome_catalog_and_palettes()
	_test_gentler_post_floor3_scaling()
	_test_floor6_seeded_endless_modifiers()
	_test_stage4_miniboss_and_rest_weighting()
	_test_opening_biome_and_affix_rules()

	print("=== Biomes & Scaling Tests: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_biome_catalog_and_palettes() -> void:
	_check(BiomeCatalog.BIOMES.size() == 5, "BiomeCatalog defines 5 biomes")
	_check(UIPalette.MAP_BIOME_PALETTES.size() == 5, "UIPalette defines 5 map biome palettes")
	_check(BiomeCatalog.get_biome(1)["hazard_bias"] == &"", "Floor 1 has no hazard bias")
	_check(BiomeCatalog.get_biome(2)["hazard_bias"] == &"burn", "Floor 2 biases Burn cells")
	_check(BiomeCatalog.get_biome(3)["hazard_bias"] == &"frost", "Floor 3 biases Frost cells")
	_check(BiomeCatalog.get_biome(4)["hazard_bias"] == &"curse", "Floor 4 biases Curse cells")
	_check(bool(BiomeCatalog.get_biome(5)["opening_reel_lock"]), "Floor 5 Void Floor locks 1 reel at combat start")


func _test_gentler_post_floor3_scaling() -> void:
	var f3s8 := DungeonGenerator.compute_difficulty_multiplier(3, 8)
	var f4s1 := DungeonGenerator.compute_difficulty_multiplier(4, 1)
	var f5s1 := DungeonGenerator.compute_difficulty_multiplier(5, 1)
	_check(absf(f3s8 - 2.414) < 0.01, "Floor 3 Stage 8 scaling stays ~2.414x (got %.3f)" % f3s8)
	_check(absf(f4s1 - 1.92) < 0.01, "Floor 4 Stage 1 uses gentler +0.22 curve (1.92x, got %.3f)" % f4s1)
	_check(absf(f5s1 - 2.14) < 0.01, "Floor 5 Stage 1 uses gentler +0.22 curve (2.14x, got %.3f)" % f5s1)


func _test_floor6_seeded_endless_modifiers() -> void:
	_check(BiomeCatalog.get_endless_modifier(5, 1234).is_empty(), "No endless modifier on Floor 5")
	var m6a := BiomeCatalog.get_endless_modifier(6, 1234)
	var m6b := BiomeCatalog.get_endless_modifier(6, 1234)
	_check(not m6a.is_empty(), "Floor 6 returns a seeded endless modifier")
	_check(m6a["id"] == m6b["id"], "Floor 6 endless modifier is deterministic for same seed")
	var hdr := BiomeCatalog.format_floor_header(6, 1234)
	_check(hdr.contains("[" + String(m6a["title"]) + "]"), "Floor 6 header displays endless modifier title")


func _test_stage4_miniboss_and_rest_weighting() -> void:
	var gen := DungeonGenerator.new()
	var f1_rests := 0
	var f4_rests := 0
	for s in range(1, 35):
		var r1 := RandomNumberGenerator.new()
		r1.seed = s * 101
		var m1 := DungeonMapManager.generate_floor_map(1, 8, r1, gen, false)
		if s == 1:
			var found_guardian := false
			for r2_id in m1.rows[2]:
				var r2_n := m1.get_node(String(r2_id))
				if r2_n != null and r2_n.encounter_type == EncounterNodeData.EncounterType.ELITE and r2_n.subtitle == "Mid-Floor Guardian":
					found_guardian = true
					break
			_check(found_guardian, "Ring 2 contains a guaranteed Elite Mid-Floor Guardian mini-boss")
		for nid in m1.nodes.keys():
			var n: DungeonMapNode = m1.nodes[nid]
			if n.row > 0 and n.row < 6 and n.encounter_type == EncounterNodeData.EncounterType.REST:
				f1_rests += 1

		var r4 := RandomNumberGenerator.new()
		r4.seed = s * 101
		var m4 := DungeonMapManager.generate_floor_map(4, 8, r4, gen, false)
		for nid in m4.nodes.keys():
			var n: DungeonMapNode = m4.nodes[nid]
			if n.row > 0 and n.row < 6 and n.encounter_type == EncounterNodeData.EncounterType.REST:
				f4_rests += 1

	_check(f1_rests > f4_rests, "Floor 1 spawns more mid-floor Rest nodes than Floor 4 (F1=%d vs F4=%d)" % [f1_rests, f4_rests])


func _test_opening_biome_and_affix_rules() -> void:
	_check(EncounterNodeData.ELITE_AFFIXES.has(&"smoldering"), "ELITE_AFFIXES includes smoldering")
	_check(EncounterNodeData.ELITE_AFFIXES.has(&"glacial"), "ELITE_AFFIXES includes glacial")
	_check(EncounterNodeData.ELITE_AFFIXES.has(&"shrouded"), "ELITE_AFFIXES includes shrouded")

	var packed := load("res://scenes/battle/battle_screen.tscn") as PackedScene
	var bs := packed.instantiate() as BattleScreen
	root.add_child(bs)

	# Test Smoldering affix places a Burn cell on combat start
	var enc_smolder := EncounterNodeData.new()
	enc_smolder.floor_number = 1
	enc_smolder.stage_index = 4
	enc_smolder.encounter_type = EncounterNodeData.EncounterType.ELITE
	enc_smolder.affix_id = &"smoldering"
	bs.slot_machine_panel.clear_cell_hazards()
	bs._apply_opening_biome_and_affix_rules(enc_smolder)
	var has_burn := false
	for h in bs.slot_machine_panel.cell_hazards.values():
		if h is Dictionary and h.get("kind") == &"burn":
			has_burn = true
	_check(has_burn, "Smoldering Elite affix places a Burn cell on combat start")

	# Test Floor 5 Void Floor locks 1 reel for 1 spin on combat start
	var enc_f5 := EncounterNodeData.new()
	enc_f5.floor_number = 5
	enc_f5.stage_index = 2
	enc_f5.encounter_type = EncounterNodeData.EncounterType.NORMAL
	bs.slot_machine_panel.clear_enemy_reel_lock()
	bs._apply_opening_biome_and_affix_rules(enc_f5)
	_check(bs.slot_machine_panel.enemy_locked_reel >= 0 and bs.slot_machine_panel.enemy_lock_spins_remaining == 1, "Floor 5 Void Floor locks 1 reel at combat start")

	bs.queue_free()
