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
	print("=== DEVIL'S GAMBLE v2.7.0 Art Phases 2-4 Test Suite ===")
	_test_palette_and_legendary_shine()
	_test_all_enemies_have_sprites_and_idle_sheets()
	_test_dedicated_mystery_event_sprites()
	_test_reel_overlays_and_arena_torches()

	print("=== Art Phases 2-4 Tests: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_palette_and_legendary_shine() -> void:
	_check(FileAccess.file_exists("res://assets/art/palette.gpl"), "Shared palette.gpl exists")
	var sh := load("res://assets/shaders/legendary_shine.gdshader") as Shader
	_check(sh != null, "legendary_shine.gdshader loads cleanly")

	var tr := TextureRect.new()
	var prev_rm := UIMotion.reduced_motion
	UIMotion.reduced_motion = false
	UIDesignSystem.apply_legendary_shine(tr, true)
	_check(tr.material is ShaderMaterial, "apply_legendary_shine attaches ShaderMaterial for Legendary")
	UIDesignSystem.apply_legendary_shine(tr, false)
	_check(tr.material == null, "apply_legendary_shine clears material for non-Legendary")
	UIMotion.reduced_motion = true
	UIDesignSystem.apply_legendary_shine(tr, true)
	_check(tr.material == null, "apply_legendary_shine respects UIMotion.reduced_motion")
	UIMotion.reduced_motion = prev_rm
	tr.free()


func _test_all_enemies_have_sprites_and_idle_sheets() -> void:
	var all_paths: Array = []
	all_paths.append_array(DungeonGenerator.NORMAL_ENEMY_PATHS)
	all_paths.append_array(DungeonGenerator.ELITE_ENEMY_PATHS)
	all_paths.append_array(DungeonGenerator.BOSS_ENEMY_PATHS)

	for p in all_paths:
		var stats := load(String(p)) as CombatStatsData
		_check(stats != null and stats.sprite != null, "Enemy %s loads static sprite" % String(p).get_file())
		if stats != null and stats.sprite != null:
			var idle := CombatantAnimator.get_enemy_idle_sheet(stats.sprite)
			_check(idle != null, "Enemy %s resolves 4-frame idle sheet" % String(stats.unit_id))
			if idle != null:
				_check(int(idle.get_size().x) % 4 == 0, "Idle sheet for %s width is divisible by 4" % String(stats.unit_id))
			var act := CombatantAnimator.get_enemy_action_sheet(stats.sprite)
			_check(act != null, "Enemy %s resolves 4-frame action sheet" % String(stats.unit_id))
			if act != null:
				_check(int(act.get_size().x) % 4 == 0, "Action sheet for %s width is divisible by 4" % String(stats.unit_id))


func _test_dedicated_mystery_event_sprites() -> void:
	var gen := DungeonGenerator.new()
	var seen_paths: Dictionary = {}
	for v in EncounterNodeData.MYSTERY_VARIANTS:
		var tex := gen.get_mystery_event_sprite(v)
		_check(tex != null, "Mystery variant %s resolves dedicated sprite" % String(v))
		if tex != null:
			seen_paths[tex.resource_path] = true
	_check(seen_paths.size() == EncounterNodeData.MYSTERY_VARIANTS.size(), "All %d Mystery variants have distinct sprites (got %d)" % [EncounterNodeData.MYSTERY_VARIANTS.size(), seen_paths.size()])


func _test_reel_overlays_and_arena_torches() -> void:
	var packed := load("res://scenes/battle/battle_screen.tscn") as PackedScene
	var bs := packed.instantiate() as BattleScreen
	root.add_child(bs)

	var rc0 := bs.slot_machine_panel.reel_controllers[0]
	_check(rc0._cell_overlays.size() == 4, "ReelColumnController builds 4 _CellArtOverlay nodes")
	rc0.set_row_hazards({1: &"burn"})
	_check(rc0._cell_overlays[2]._hazard_kind == &"burn", "Center row overlay tracks Burn hazard")

	_check(bs.battle_arena._torch_layer != null, "BattleArena builds flickering _ArenaTorchLayer")
	bs.battle_arena.apply_floor_theme(3)
	_check(bs.battle_arena._torch_layer._floor_num == 3, "Arena torch layer tracks biome floor 3")
	_check(bs.battle_arena._parallax_rect != null and bs.battle_arena._parallax_rect.texture != null, "BattleArena loads Floor 3 parallax layer")
	for fl in range(1, 6):
		bs.battle_arena.apply_floor_theme(fl)
		_check(bs.battle_arena._parallax_rect.texture != null, "Floor %d parallax backdrop loads cleanly" % fl)

	# Verify CombatantAnimator swaps to action sheet on ATTACK/HURT and back to idle on IDLE
	var enemy := CombatantState.new(load("res://resources/combat/enemy_dune_raider.tres"))
	var player := CombatantState.new(load("res://resources/combat/player_ironclad.tres"))
	bs.battle_arena.bind_combatants(player, enemy, &"")
	var ea := bs.battle_arena.enemy_animator
	_check(ea.action_sheet_texture != null, "Enemy animator binds action_sheet_texture")
	ea.set_state(CombatantAnimator.AnimState.ATTACK, 0.3)
	_check(ea.atlas_texture.atlas == ea.action_sheet_texture, "ATTACK state swaps atlas to action_sheet_texture")
	ea.set_state(CombatantAnimator.AnimState.HURT, 0.2)
	_check(ea.atlas_texture.atlas == ea.action_sheet_texture, "HURT state uses action_sheet_texture frame 3")
	ea.set_state(CombatantAnimator.AnimState.IDLE)
	_check(ea.atlas_texture.atlas == ea.sheet_texture, "IDLE state restores idle sheet_texture")

	bs.queue_free()
