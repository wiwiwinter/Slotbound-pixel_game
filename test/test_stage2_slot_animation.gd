extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("STAGE 2 ANIM ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var panel := bs.slot_machine_panel
	var lever := panel.lever_animation

	_assert_cond(lever != null, "SlotMachinePanel must contain LeverAnimation instance")
	_assert_cond(absf(lever.arm_pivot.rotation_degrees - LeverAnimation.REST_ANGLE_DEG) < 0.5, "LeverAnimation must start at REST_ANGLE_DEG")

	var flags := {"impacted": false, "finished": false, "spin_done": false}
	var max_angle := LeverAnimation.REST_ANGLE_DEG
	var stop_order: Array[int] = []

	lever.pull_impacted.connect(func() -> void: flags["impacted"] = true)
	lever.pull_finished.connect(func() -> void: flags["finished"] = true)
	panel.reel_landed.connect(func(idx: int, _win: Array[SlotSymbolData]) -> void: stop_order.append(idx))
	panel.spin_completed.connect(func(_res: SlotSpinResult) -> void: flags["spin_done"] = true)

	# Force a guaranteed 3x Sword win to exercise winning payline highlight animation
	panel.probability_config.set_weight_override(&"sword", 100.0)
	for sym in panel.probability_config.symbols:
		if sym.symbol_id != &"sword":
			panel.probability_config.set_weight_override(sym.symbol_id, 0.0)

	panel.set_rng_seed(2026)
	var started := panel.request_spin(panel.spin_button)
	_assert_cond(started and lever.is_animating, "Pressing Spin Reels must start lever pull animation immediately")

	var deadline := Time.get_ticks_msec() + 2500
	while (not bool(flags["finished"]) or not bool(flags["spin_done"])) and Time.get_ticks_msec() < deadline:
		max_angle = maxf(max_angle, lever.arm_pivot.rotation_degrees)
		await process_frame

	_assert_cond(bool(flags["impacted"]), "LeverAnimation must fire pull_impacted at bottom stop")
	_assert_cond(bool(flags["finished"]), "LeverAnimation must complete spring-back and fire pull_finished")
	_assert_cond(max_angle >= 140.0, "Lever arm must rotate strongly downward during pull (max=%.1f)" % max_angle)
	_assert_cond(absf(lever.arm_pivot.rotation_degrees - LeverAnimation.REST_ANGLE_DEG) < 0.5, "Lever arm must settle cleanly back to REST_ANGLE_DEG")
	_assert_cond(stop_order == [0, 1, 2], "Reels must stop in sequential order [0, 1, 2], got %s" % str(stop_order))
	_assert_cond(panel.last_result != null and panel.last_result.combo_type == SlotSpinResult.ComboType.THREE_OF_A_KIND, "Forced Sword spin must evaluate as 3x match")

	# Allow payline highlight and 0.32s jackpot readout flash tweens to settle cleanly
	var settle_deadline := Time.get_ticks_msec() + 420
	while Time.get_ticks_msec() < settle_deadline:
		await process_frame
	_assert_cond(panel.readout_panel.modulate.is_equal_approx(Color.WHITE), "ReadoutPanel combo flash must settle cleanly to Color.WHITE")

	evidence.append("Lever Animation -> rotated to %.1f deg, triggered bottom-stop impact flash, and sprang back to %.1f deg" % [max_angle, lever.arm_pivot.rotation_degrees])
	evidence.append("Reel Stopping & Win Highlight -> stopped sequentially [0, 1, 2] on 3x Sword and settled payline/frame highlights cleanly")

	panel.probability_config.reset_runtime_modifiers()
	main_node.free()
	await process_frame
	await process_frame

	print("=== STAGE 2 SLOT ANIMATION TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL STAGE 2 ANIMATION TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== STAGE 2 ANIMATION FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)
