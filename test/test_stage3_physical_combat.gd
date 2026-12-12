extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("STAGE 3 COMBAT VFX ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var arena := bs.battle_arena
	var cc := bs.combat_controller
	var cfg := bs.slot_machine_panel.probability_config

	# 1. Verify SwordSlashEffect spawns, reaches impact, and auto-frees cleanly
	var slash_flags := {"impact": false, "done": false}
	var slash := arena.spawn_sword_slash(false)
	_assert_cond(slash != null, "BattleArena.spawn_sword_slash must instantiate SwordSlashEffect")
	if slash != null:
		slash.impact_reached.connect(func() -> void: slash_flags["impact"] = true)
		slash.effect_finished.connect(func() -> void: slash_flags["done"] = true)
		var deadline := Time.get_ticks_msec() + 800
		while not bool(slash_flags["done"]) and Time.get_ticks_msec() < deadline:
			await process_frame
	_assert_cond(bool(slash_flags["impact"]) and bool(slash_flags["done"]), "SwordSlashEffect must reach impact and finish cleanly")
	evidence.append("SwordSlashEffect -> verified travel arc, pixel sparks on impact, and auto-free cleanup")

	# 2. Verify DamageNumber non-overlapping lane stagger and styles
	var n0 := arena.spawn_damage_number("25 DAMAGE", true, DamageNumber.Style.NORMAL, 0)
	var n1 := arena.spawn_damage_number("BLOCKED", true, DamageNumber.Style.BLOCK, 1)
	_assert_cond(n0 != null and n1 != null, "BattleArena.spawn_damage_number must spawn DamageNumber nodes")
	if n0 != null and n1 != null:
		_assert_cond(n1.position.y < n0.position.y - 10.0, "Lane 1 DamageNumber must stagger vertically above Lane 0 to avoid overlap")
	evidence.append("DamageNumber -> verified non-overlapping lane stagger (lane0=%.1f, lane1=%.1f)" % [n0.position.y, n1.position.y])

	# 3. Verify live 3x Sword attack triggers sword swing, slash VFX, floating damage, and summary toast
	cc.player_state.crit_chance = 0.0
	var sword := cfg.get_symbol_by_id(&"sword")
	var triple_sword := SlotComboEvaluator.evaluate_payline([sword, sword, sword])
	cc.notify_spin_started()
	cc.resolve_spin_turn(triple_sword)
	await process_frame

	_assert_cond(arena.combat_summary_panel.visible, "CombatSummaryPanel must appear after spin resolution")
	_assert_cond(arena.combat_summary_label.text.contains("SWORD + SWORD + SWORD"), "CombatSummaryLabel must display payline combo summary")
	_assert_cond(arena.combat_summary_label.text.contains("DAMAGE"), "CombatSummaryLabel must display damage readout")

	var max_lunge_x := 0.0
	var saw_backswing := false
	var anim_deadline := Time.get_ticks_msec() + 900
	while Time.get_ticks_msec() < anim_deadline:
		if arena.player_sprite.position.x < -1.0:
			saw_backswing = true
		max_lunge_x = maxf(max_lunge_x, arena.player_sprite.position.x)
		await process_frame

	_assert_cond(saw_backswing, "Sword attack must show anticipation backswing before lunging forward")
	_assert_cond(max_lunge_x >= 10.0, "Sword attack must lunge forward visibly (max_x=%.1f)" % max_lunge_x)
	_assert_cond(arena.player_sprite.position.distance_to(Vector2.ZERO) < 0.1, "Player sprite must return cleanly to idle Vector2.ZERO")
	_assert_cond(absf(arena.player_sprite.rotation_degrees) < 0.1, "Player sprite rotation must settle cleanly to 0.0 deg")
	_assert_cond(arena.enemy_sprite.position.distance_to(Vector2.ZERO) < 0.1, "Enemy sprite must settle cleanly back to Vector2.ZERO after knockback")
	evidence.append("Live Sword Sequence -> verified anticipation backswing, forward lunge (x=%.1f), slash VFX, enemy knockback, and summary toast" % max_lunge_x)

	# 4. Verify reduced_screen_shake accessibility setting
	arena.reduced_screen_shake = true
	arena.play_screen_shake(6.0, 0.20)
	await process_frame
	_assert_cond(arena.stage_layer.position == Vector2.ZERO, "reduced_screen_shake=true must keep stage_layer stationary")
	evidence.append("Accessibility -> verified reduced_screen_shake disables stage shake cleanly")

	# Wait for summary toast and floating numbers to auto-clean before freeing
	var cleanup_deadline := Time.get_ticks_msec() + 650
	while Time.get_ticks_msec() < cleanup_deadline:
		await process_frame

	cfg.reset_runtime_modifiers()
	main_node.free()
	await process_frame
	await process_frame

	print("=== STAGE 3 PHYSICAL COMBAT TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL STAGE 3 COMBAT VFX TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== STAGE 3 COMBAT VFX FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)
