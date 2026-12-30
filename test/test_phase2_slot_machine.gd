extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("PHASE 2 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	var cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	_assert_cond(cfg != null, "default_probabilities.tres must load")
	if cfg == null:
		quit(1)
		return

	_test_symbol_definitions(cfg)
	_test_probability_configuration(cfg)
	_test_combination_evaluator(cfg)
	await _test_animated_reels_and_ui()

	print("=== PHASE 2 SLOT MACHINE TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL PHASE 2 TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== PHASE 2 FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)


func _test_symbol_definitions(cfg: SlotProbabilityConfig) -> void:
	var required_ids: Array[StringName] = [
		&"sword", &"shield", &"heart", &"gold", &"lightning",
		&"potion", &"skull", &"diamond", &"wild",
	]
	_assert_cond(cfg.symbols.size() == 9, "Expected 9 initial symbols, got %d" % cfg.symbols.size())
	for id in required_ids:
		var sym := cfg.get_symbol_by_id(id)
		_assert_cond(sym != null, "Missing symbol definition: " + String(id))
		if sym != null:
			_assert_cond(sym.icon != null, "Symbol %s missing Texture2D icon" % String(id))
			_assert_cond(sym.base_weight > 0.0, "Symbol %s must have positive default weight" % String(id))
	_assert_cond(is_equal_approx(cfg.get_total_weight(), 100.0), "Default weights should sum to 100.0")
	evidence.append("Symbol definitions -> all 9 required symbols loaded with icons and weights summing to 100.0")


func _test_probability_configuration(cfg: SlotProbabilityConfig) -> void:
	cfg.reset_runtime_modifiers()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261210

	var counts: Dictionary = {}
	var trials := 4000
	for _i in range(trials):
		var s := cfg.roll_symbol(rng)
		counts[s.symbol_id] = int(counts.get(s.symbol_id, 0)) + 1

	var sword_ratio := float(counts.get(&"sword", 0)) / float(trials)
	var wild_ratio := float(counts.get(&"wild", 0)) / float(trials)
	_assert_cond(absf(sword_ratio - 0.18) < 0.03, "Sword empirical frequency %.3f outside 0.18 +/- 0.03" % sword_ratio)
	_assert_cond(absf(wild_ratio - 0.05) < 0.02, "Wild empirical frequency %.3f outside 0.05 +/- 0.02" % wild_ratio)

	# Test weight override (0% sword, boosted diamond)
	cfg.set_weight_override(&"sword", 0.0)
	cfg.add_weight_modifier(&"diamond", 94.0)
	for _i in range(300):
		var picked := cfg.roll_symbol(rng)
		_assert_cond(picked.symbol_id != &"sword", "Zero-weight symbol Sword must never roll")
	_assert_cond(cfg.get_probability_percent(&"diamond") > 50.0, "Boosted Diamond probability must exceed 50%")

	cfg.reset_runtime_modifiers()
	_assert_cond(is_equal_approx(cfg.get_probability_percent(&"sword"), 18.0), "Reset must restore Sword to 18%")
	evidence.append("Configurable probabilities -> verified 4,000-roll distribution, zero-weight exclusion, runtime boosts, and reset")


func _test_combination_evaluator(cfg: SlotProbabilityConfig) -> void:
	var sword := cfg.get_symbol_by_id(&"sword")
	var shield := cfg.get_symbol_by_id(&"shield")
	var heart := cfg.get_symbol_by_id(&"heart")
	var gold := cfg.get_symbol_by_id(&"gold")
	var potion := cfg.get_symbol_by_id(&"potion")
	var skull := cfg.get_symbol_by_id(&"skull")
	var diamond := cfg.get_symbol_by_id(&"diamond")
	var wild := cfg.get_symbol_by_id(&"wild")

	# 1. Natural triple
	var r1 := SlotComboEvaluator.evaluate_payline([sword, sword, sword])
	_assert_cond(r1.combo_type == SlotSpinResult.ComboType.THREE_OF_A_KIND and r1.matched_symbol == sword and r1.is_winning_spin, "3x Sword failed")

	# 2. Wild-assisted triple
	var r2 := SlotComboEvaluator.evaluate_payline([diamond, wild, diamond])
	_assert_cond(r2.combo_type == SlotSpinResult.ComboType.THREE_OF_A_KIND and r2.matched_symbol == diamond and r2.wild_count == 1, "Diamond+Wild+Diamond failed")

	# 3. Pure Wild Jackpot
	var r3 := SlotComboEvaluator.evaluate_payline([wild, wild, wild])
	_assert_cond(r3.combo_type == SlotSpinResult.ComboType.JACKPOT_WILD and r3.matched_count == 3 and r3.is_winning_spin, "3x Wild Jackpot failed")

	# 4. Split natural pair
	var r4 := SlotComboEvaluator.evaluate_payline([heart, potion, heart])
	_assert_cond(r4.combo_type == SlotSpinResult.ComboType.PAIR and r4.matched_symbol == heart and r4.winning_reel_indices == [0, 2], "Split Heart pair failed")

	# 5. Wild highest-tier pair selection (Diamond tier 3 > Sword tier 1)
	var r5 := SlotComboEvaluator.evaluate_payline([sword, wild, diamond])
	_assert_cond(r5.combo_type == SlotSpinResult.ComboType.PAIR and r5.matched_symbol == diamond and r5.winning_reel_indices == [1, 2], "Wild highest-tier pair tie-break failed")

	# 6. Hazard triple
	var r6 := SlotComboEvaluator.evaluate_payline([skull, skull, skull])
	_assert_cond(r6.combo_type == SlotSpinResult.ComboType.HAZARD_TRIPLE and r6.is_hazard_outcome and not r6.is_winning_spin, "3x Skull hazard failed")

	# 7. Hazard + Wild must NOT escalate to Hazard Triple
	var r7 := SlotComboEvaluator.evaluate_payline([skull, skull, wild])
	_assert_cond(r7.combo_type == SlotSpinResult.ComboType.HAZARD_PAIR and r7.winning_reel_indices == [0, 1], "2x Skull + Wild must remain Hazard Pair")

	# 8. Skull + 2x Wild forms beneficial Wild Pair
	var r8 := SlotComboEvaluator.evaluate_payline([skull, wild, wild])
	_assert_cond(r8.combo_type == SlotSpinResult.ComboType.PAIR and r8.matched_symbol == wild and r8.is_winning_spin, "Skull + 2x Wild must form Wild Pair")

	# 9. Mixed line (no match)
	var r9 := SlotComboEvaluator.evaluate_payline([sword, shield, gold])
	_assert_cond(r9.combo_type == SlotSpinResult.ComboType.SINGLE_MIX and not r9.is_winning_spin and r9.winning_reel_indices.is_empty(), "Mixed line failed")

	evidence.append("Combo evaluator -> verified all 9 combination classes (Natural 3x, Wild 3x, Wild Jackpot, Split Pair, Highest-Tier Wild Pair, 3x Skull, 2x Skull+Wild safety, Skull+2xWild, Mixed Line)")


func _test_animated_reels_and_ui() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var panel := bs.slot_machine_panel
	panel.set_rng_seed(777)
	# Use crisp fast timings so full frame-by-frame animation and sequential stop complete in ~0.45s.
	panel.first_reel_spin_time = 0.04
	panel.reel_stop_stagger = 0.02

	var landed_order: Array[int] = []
	var completed_results: Array[SlotSpinResult] = []
	panel.reel_landed.connect(func(idx: int, _win: Array[SlotSymbolData]) -> void: landed_order.append(idx))
	panel.spin_completed.connect(func(res: SlotSpinResult) -> void: completed_results.append(res))

	# Click SpinButton and let real _process(delta) animate all 3 reels to sequential stop!
	panel.sfx_hooks.clear_history()
	panel.spin_button.pressed.emit()
	_assert_cond(panel.is_spinning, "SpinButton must enter spinning state")
	_assert_cond(panel.spin_button.disabled and panel.lever_button.disabled, "Controls must disable while reels spin")

	var deadline_ms := Time.get_ticks_msec() + 3500
	while panel.is_spinning and Time.get_ticks_msec() < deadline_ms:
		await process_frame

	_assert_cond(not panel.is_spinning, "Animated spin must finish within frame budget")
	_assert_cond(landed_order == [0, 1, 2], "Reels must stop sequentially [0, 1, 2], got " + str(landed_order))
	_assert_cond(completed_results.size() == 1, "spin_completed must emit once")
	_assert_cond(panel.last_result != null and panel.last_result.payline.size() == 3, "Spin must generate 3 payline symbols")
	_assert_cond(panel.readout_label.text == panel.last_result.summary_text, "ReadoutLabel must display evaluated result")
	_assert_cond(not panel.spin_button.disabled and not panel.lever_button.disabled, "Controls must re-enable after spin")

	var cues := panel.sfx_hooks.played_history
	_assert_cond(cues.has(&"lever_pull"), "SFX hook lever_pull must fire")
	_assert_cond(cues.has(&"reel_tick"), "SFX hook reel_tick must fire during animation")
	var stop_cues := 0
	for c in cues:
		if c == &"reel_stop":
			stop_cues += 1
	_assert_cond(stop_cues == 3, "SFX hook reel_stop must fire 3 times (once per reel), got %d" % stop_cues)
	evidence.append("Animated SpinButton spin -> sequential stop order %s, result '%s', SFX cues=%s" % [str(landed_order), panel.last_result.summary_text, str(cues)])

	# Click LeverButton for a second animated spin
	landed_order.clear()
	panel.lever_button.pressed.emit()
	deadline_ms = Time.get_ticks_msec() + 3500
	while panel.is_spinning and Time.get_ticks_msec() < deadline_ms:
		await process_frame
	_assert_cond(landed_order == [0, 1, 2] and panel.spin_count == 2, "LeverButton animated spin #2 must complete sequentially")
	evidence.append("Animated LeverButton spin -> sequential stop order %s, result '%s'" % [str(landed_order), panel.last_result.summary_text])

	# Verify Paytable & Odds Guide modal reflects live configured percentages
	bs.top_hud.guide_button.pressed.emit()
	await process_frame
	_assert_cond(bs.guide_overlay.visible, "GuideButton must open Paytable & Odds modal")
	var sw_pct := roundi(panel.probability_config.get_probability_percent(&"sword"))
	var wd_pct := roundi(panel.probability_config.get_probability_percent(&"wild"))
	_assert_cond(bs.guide_body_label.text.contains("Sword %d%%" % sw_pct) and bs.guide_body_label.text.contains("Wild %d%%" % wd_pct), "Guide modal must display live configured symbol odds")
	bs.close_guide_button.pressed.emit()
	await process_frame
	evidence.append("Guide modal -> verified dynamic configured symbol probabilities rendered cleanly")

	completed_results.clear()
	main_node.free()
	await process_frame
	await process_frame
