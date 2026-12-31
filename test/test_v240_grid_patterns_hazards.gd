extends SceneTree

# Tests for #2: 3x3 Grid Patterns (Diagonals, X-Cross, Column Flush, 4-Corners)
# and Corrupted Reel Cells (Burn, Frost, Curse + purification, decay, and visual badges).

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
	await _test_grid_patterns()
	await _test_corrupted_cells_combat()
	await _test_live_panel_cell_hazards()

	if _failures > 0:
		push_error("test_v240_grid_patterns_hazards: %d failures" % _failures)
		quit(1)
	else:
		print("ALL test_v240_grid_patterns_hazards CHECKS PASSED")
		quit(0)


func _test_grid_patterns() -> void:
	var cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	var sw := cfg.get_symbol_by_id(&"sword")
	var sh := cfg.get_symbol_by_id(&"shield")
	var gd := cfg.get_symbol_by_id(&"gold")
	var ht := cfg.get_symbol_by_id(&"heart")
	var lt := cfg.get_symbol_by_id(&"lightning")

	# 1. Diagonal \ (0,0)-(1,1)-(2,2)
	var g_diag := [
		[sw, sh, gd],
		[ht, sw, lt],
		[gd, ht, sw],
	]
	var r_diag_off := SlotComboEvaluator.evaluate_grid(g_diag, false)
	_check(r_diag_off.grid_pattern_names.is_empty(), "Center-Row-Only default: Diagonal ignored without Tri-Line Prism")
	var r_diag := SlotComboEvaluator.evaluate_grid(g_diag, true)
	_check(r_diag.grid_pattern_names.has("Diag \\"), "Grid: Diagonal \\ detected")
	_check(r_diag.bonus_line_damage == 8, "Grid: Diagonal \\ Sword awards +8 Dmg (got %d)" % r_diag.bonus_line_damage)

	# 2. X-Cross + 4-Corners (both diagonals + all 4 corners = Sword)
	var g_x := [
		[sw, sh, sw],
		[ht, sw, lt],
		[sw, ht, sw],
	]
	var r_x := SlotComboEvaluator.evaluate_grid(g_x, true)
	_check(r_x.grid_pattern_names.has("X-Cross"), "Grid: X-Cross detected when both diagonals match")
	_check(r_x.grid_pattern_names.has("4-Corners"), "Grid: 4-Corners detected")
	_check(r_x.bonus_line_damage == 38, "Grid: Top/Bot Pairs (+12) + X-Cross (+14) + 4-Corners (+12) = 38 Dmg (got %d)" % r_x.bonus_line_damage)

	# 3. Vertical Column Flush (Col 1 all Gold)
	var g_col := [
		[gd, gd, gd],
		[sw, sh, ht],
		[lt, sw, sh],
	]
	var r_col := SlotComboEvaluator.evaluate_grid(g_col, true)
	_check(r_col.grid_pattern_names.has("Col 1 Flush"), "Grid: Col 1 Flush detected")
	_check(r_col.bonus_line_gold == 9, "Grid: Col 1 Gold Flush awards +9G (got %d)" % r_col.bonus_line_gold)


func _test_corrupted_cells_combat() -> void:
	var cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	var sw := cfg.get_symbol_by_id(&"sword")
	var sh := cfg.get_symbol_by_id(&"shield")
	var ht := cfg.get_symbol_by_id(&"heart")
	var sk := cfg.get_symbol_by_id(&"skull")

	# Burn on center payline cell (1,1): pure hazard (-3 self HP, 0 bonus dmg)
	var g_burn := [[sw, sw, sh], [sh, sw, sh], [sh, sh, sh]]
	var r_burn := SlotComboEvaluator.evaluate_grid(g_burn, false, {Vector2i(1, 1): {"kind": &"burn", "turns": 2}})
	_check(r_burn.hazard_bonus_damage == 0 and r_burn.hazard_self_damage == 3, "Hazard Burn: 0 bonus Dmg / -3 self HP")

	# Frost on center Sword (0,1): -15% penalty; Frost on center Heart (1,1): +3 Blk
	var g_frost := [[sh, sw, sh], [sh, ht, sh], [sh, sh, sh]]
	var r_frost := SlotComboEvaluator.evaluate_grid(g_frost, false, {
		Vector2i(0, 1): {"kind": &"frost", "turns": 2},
		Vector2i(1, 1): {"kind": &"frost", "turns": 2},
	})
	_check(is_equal_approx(r_frost.hazard_frost_penalty, 0.15) and r_frost.hazard_block_bonus == 3, "Hazard Frost: -15%% on Sword, +3 Blk on Heart")

	# Curse on (0,1) with Heart purifies & heals +3 HP; Curse on (2,1) with Skull deals -2 self HP
	var g_curse := [[sh, ht, sh], [sh, sw, sh], [sh, sk, sh]]
	var r_curse := SlotComboEvaluator.evaluate_grid(g_curse, false, {
		Vector2i(0, 1): {"kind": &"curse", "turns": 2},
		Vector2i(2, 1): {"kind": &"curse", "turns": 2},
	})
	_check(r_curse.purified_cells.has(Vector2i(0, 1)) and r_curse.hazard_heal_bonus == 3, "Hazard Curse: Heart purifies cell & heals +3 HP")
	_check(r_curse.hazard_self_damage == 2, "Hazard Curse: Skull on cursed cell deals -2 extra HP")

	# Combat resolver applies hazard damage & self-damage
	var p := CombatantState.new(load("res://resources/combat/player_ironclad.tres") as CombatStatsData)
	var e := CombatantState.new(load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData)
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	var rep := SlotCombatResolver.resolve_player_spin(r_burn, p, e, rng, null)
	_check(rep.player_self_damage >= 2 and rep.damage_to_enemy > 0, "CombatResolver applies Burn cell self-dmg and bonus dmg")


func _test_live_panel_cell_hazards() -> void:
	var panel_scene := load("res://scenes/ui/slot_machine_panel.tscn") as PackedScene
	var panel := panel_scene.instantiate() as SlotMachinePanel
	root.add_child(panel)
	await process_frame
	panel.set_rng_seed(999)
	panel.reel_stop_stagger = 0.0
	panel.first_reel_spin_time = 0.01

	panel.set_cell_hazard(Vector2i(1, 1), &"burn", 2)
	_check(panel.cell_hazards.has(Vector2i(1, 1)), "Panel: Burn cell set at (1,1)")
	_check(panel.reel_controllers[1]._hazard_badges[2].visible and panel.reel_controllers[1]._hazard_badges[2].text == "BRN", "Panel: Reel 2 center shows BRN badge")

	panel.request_spin()
	panel.finish_spin_immediately()
	await process_frame
	_check(int(panel.cell_hazards[Vector2i(1, 1)]["turns"]) == 1, "Panel: Burn cell decays from 2 -> 1 after spin")

	panel.request_spin()
	panel.finish_spin_immediately()
	await process_frame
	_check(not panel.cell_hazards.has(Vector2i(1, 1)), "Panel: Burn cell expires after 2 spins")
	panel.queue_free()
	await process_frame
