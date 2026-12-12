extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("STAGE 4/5 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var arena := bs.battle_arena
	var panel := bs.slot_machine_panel
	var cc := bs.combat_controller
	var cfg := panel.probability_config

	# 1. Verify LightningStrikeEffect, CriticalHitEffect, HealingEffect (heal + shield), and JackpotEffect
	var fx_done := {"bolt": false, "crit": false, "heal": false, "shield": false, "jackpot": false}
	var bolt := arena.spawn_lightning_strike(true)
	var crit_fx := arena.spawn_critical_hit()
	var heal_fx := arena.spawn_healing_aura()
	var shield_fx := arena.spawn_shield_aura()
	var jp_fx := arena.spawn_jackpot_celebration("WILD JACKPOT!")

	_assert_cond(bolt != null and crit_fx != null and heal_fx != null and shield_fx != null and jp_fx != null, "All Stage 4 VFX spawners must instantiate cleanly")
	if bolt != null:
		bolt.effect_finished.connect(func() -> void: fx_done["bolt"] = true)
	if crit_fx != null:
		crit_fx.effect_finished.connect(func() -> void: fx_done["crit"] = true)
	if heal_fx != null:
		heal_fx.effect_finished.connect(func() -> void: fx_done["heal"] = true)
	if shield_fx != null:
		shield_fx.effect_finished.connect(func() -> void: fx_done["shield"] = true)
	if jp_fx != null:
		jp_fx.effect_finished.connect(func() -> void: fx_done["jackpot"] = true)

	var vfx_deadline := Time.get_ticks_msec() + 1400
	while not (bool(fx_done["bolt"]) and bool(fx_done["crit"]) and bool(fx_done["heal"]) and bool(fx_done["shield"]) and bool(fx_done["jackpot"])) and Time.get_ticks_msec() < vfx_deadline:
		await process_frame
	_assert_cond(bool(fx_done["bolt"]) and bool(fx_done["crit"]) and bool(fx_done["heal"]) and bool(fx_done["shield"]) and bool(fx_done["jackpot"]), "All Stage 4 VFX scenes must complete and auto-free cleanly")
	evidence.append("Stage 4 VFX Scenes -> verified LightningStrikeEffect, CriticalHitEffect, HealingEffect (heal+shield), and JackpotEffect lifecycle")

	# 2. Live 3x Lightning (guaranteed Crit + lightning cast) and 3x Wild (Jackpot glow + coins)
	var bolt_sym := cfg.get_symbol_by_id(&"lightning")
	var triple_bolt := SlotComboEvaluator.evaluate_payline([bolt_sym, bolt_sym, bolt_sym])
	cc.notify_spin_started()
	cc.resolve_spin_turn(triple_bolt)
	await process_frame
	_assert_cond(panel.status_tag.text == "JACKPOT!" or panel.status_tag.text == "CRITICAL!", "3x Lightning must highlight CRITICAL!/JACKPOT! on slot header")

	cc.start_encounter_battle(load("res://resources/combat/enemy_skullvault_warden.tres") as CombatStatsData)
	var wild_sym := cfg.get_symbol_by_id(&"wild")
	var triple_wild := SlotComboEvaluator.evaluate_payline([wild_sym, wild_sym, wild_sym])
	cc.notify_spin_started()
	cc.resolve_spin_turn(triple_wild)
	await process_frame
	_assert_cond(panel.status_tag.text == "JACKPOT!", "3x Wild must display JACKPOT! header cue")
	_assert_cond(bs.top_hud.gold_label.text.to_int() >= 15, "3x Wild Jackpot must update TopHud Gold counter")
	evidence.append("Live Magic & Jackpot -> verified 3x Lightning electric crit and 3x Wild Jackpot glow + coin payout")

	# 3. Stage 5 Animation Speed & Reduced Screen Shake toggles inside GuideOverlay
	bs.open_guide()
	await process_frame
	_assert_cond(bs.anim_speed_button.size.y >= 44.0 and bs.shake_toggle_button.size.y >= 44.0, "Speed and Shake settings buttons must meet >=44px mobile touch height")
	bs.anim_speed_button.pressed.emit()
	_assert_cond(is_equal_approx(arena.animation_speed_scale, 1.5) and bs.anim_speed_button.text == "Speed: 1.5x", "AnimSpeedButton must cycle to 1.5x")
	bs.anim_speed_button.pressed.emit()
	_assert_cond(is_equal_approx(arena.animation_speed_scale, 2.0) and bs.anim_speed_button.text == "Speed: 2x", "AnimSpeedButton must cycle to 2x")
	bs.shake_toggle_button.pressed.emit()
	_assert_cond(arena.reduced_screen_shake and bs.shake_toggle_button.text == "Shake: Reduced", "ShakeToggleButton must enable reduced_screen_shake")
	bs.close_guide()
	evidence.append("Stage 5 Settings -> verified >=44px Speed (1x -> 1.5x -> 2x) and Shake (On -> Reduced) accessibility toggles")

	# Let remaining combat/HUD tweens settle before freeing
	var settle_deadline := Time.get_ticks_msec() + 950
	while Time.get_ticks_msec() < settle_deadline:
		await process_frame

	cfg.reset_runtime_modifiers()
	main_node.free()
	await process_frame
	await process_frame

	print("=== STAGE 4 & 5 EFFECTS & POLISH TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL STAGE 4 & 5 TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== STAGE 4 & 5 FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)
