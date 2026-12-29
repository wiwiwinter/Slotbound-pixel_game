extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("PHASE 10 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	# 1. Verify upgraded pixel-art sprites and new BGM + SFX WAV files load cleanly
	var hero_tex := load("res://assets/sprites/characters/player_knight.png") as Texture2D
	var raider_tex := load("res://assets/sprites/characters/enemy_raider.png") as Texture2D
	var bg_tex := load("res://assets/sprites/environment/canyon_arena_bg.png") as Texture2D
	var bgm_wav := load("res://assets/audio/bgm/dungeon_slots_theme.wav") as AudioStream
	_assert_cond(hero_tex != null and hero_tex.get_size() == Vector2(32, 32), "Upgraded hero sprite must load at 32x32")
	_assert_cond(raider_tex != null and raider_tex.get_size() == Vector2(42, 42), "Upgraded chunky raider sprite must load at 42x42")
	_assert_cond(bg_tex != null and bg_tex.get_size() == Vector2(320, 160), "Upgraded canyon backdrop must load at 320x160")
	_assert_cond(bgm_wav != null, "Looping dungeon_slots_theme.wav must load as AudioStream")

	for sfx_path in [
		"res://assets/audio/sfx/sword_slash.wav",
		"res://assets/audio/sfx/lightning_strike.wav",
		"res://assets/audio/sfx/coin_burst.wav",
		"res://assets/audio/sfx/shop_buy.wav",
	]:
		_assert_cond(load(sfx_path) is AudioStream, "New SFX must load: " + sfx_path)
	evidence.append("Art & Audio Assets -> verified upgraded hero/raider/canyon sprites, looping BGM track, and 4 new combat/shop SFX")

	# 2. Verify live BgmPlayer, Music toggle, expanded SFX hooks, and GuideCard bounds
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var bgm := bs.bgm_player
	var sfx := bs.slot_machine_panel.sfx_hooks
	bs.save_manager.auto_save_enabled = false

	_assert_cond(bgm != null and bgm.is_playing_bgm, "BgmPlayer must start dungeon music on boot when unmuted")
	bs.open_guide()
	await process_frame
	var card_rect := bs.guide_card.get_global_rect()
	_assert_cond(card_rect.end.x <= 360.5 and card_rect.end.y <= 640.5, "GuideCard with 3 settings buttons must stay within 360x640 bounds")
	_assert_cond(bs.music_toggle_button.size.y >= 44.0, "MusicToggleButton must be >=44px tall")

	bs.music_toggle_button.pressed.emit()
	_assert_cond(bgm.muted and not bgm.is_playing_bgm and bs.music_toggle_button.text == "Music: Off", "MusicToggleButton must mute BgmPlayer")
	bs.music_toggle_button.pressed.emit()
	_assert_cond(not bgm.muted and bgm.is_playing_bgm and bs.music_toggle_button.text == "Music: On", "MusicToggleButton must unmute BgmPlayer")
	bs.close_guide()

	# Trigger a Lightning strike and verify lightning_strike SFX cue fires
	sfx.clear_history()
	var cfg := bs.slot_machine_panel.probability_config
	var bolt := cfg.get_symbol_by_id(&"lightning")
	var spin_l := SlotComboEvaluator.evaluate_payline([bolt, bolt, bolt])
	bs.combat_controller.notify_spin_started()
	bs.combat_controller.resolve_spin_turn(spin_l)
	await process_frame
	_assert_cond(sfx.played_history.has(&"lightning_strike"), "3x Lightning attack must fire lightning_strike SFX cue")

	var wait_ms := Time.get_ticks_msec() + 500
	while Time.get_ticks_msec() < wait_ms:
		await process_frame

	cfg.reset_runtime_modifiers()
	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Audio & UI Polish -> verified BgmPlayer start/mute/unmute, lightning_strike SFX cue, and 360x640 GuideCard bounds")

	print("=== PHASE 10 ART, AUDIO & POLISH TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL PHASE 10 TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== PHASE 10 FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)
