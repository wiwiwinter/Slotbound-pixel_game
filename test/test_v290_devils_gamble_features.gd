extends SceneTree

var passed: int = 0
var failed: int = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("V290 ASSERT FAILED: " + msg)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=== Devil's Gamble v2.9.0 Features & RPG UI Test Suite ===")
	await _test_rename_and_rpg_ui_kit()
	await _test_hero_perks_and_boss_pacts()
	await _test_combo_fever_overdrive()
	await _test_bestiary_discovery_bounties()
	await _test_dynamic_bgm_intensity()
	print("=== v2.9.0 Tests: %d passed, %d failed ===" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _test_rename_and_rpg_ui_kit() -> void:
	var app_name := String(ProjectSettings.get_setting("application/config/name", ""))
	_check(app_name == "Devil's Gamble", "Project config/name must be Devil's Gamble (got: %s)" % app_name)
	var sb := UIDesignSystem.make_9slice_box("res://assets/sprites/ui/frames/panel_ornate_card.png", 6.0, 8, 6)
	_check(sb is StyleBoxTexture, "make_9slice_box must return StyleBoxTexture for ornate RPG frame")

	var menu_scene := load("res://scenes/ui/main_menu.tscn") as PackedScene
	var menu := menu_scene.instantiate() as MainMenu
	root.add_child(menu)
	await process_frame
	_check(menu.title_label.text == "DEVIL'S GAMBLE", "MainMenu title must read DEVIL'S GAMBLE")
	var backdrop := menu.get_node_or_null("FullBackdrop") as TextureRect
	_check(backdrop != null and backdrop.texture != null, "MainMenu must render full-bleed gothic archway backdrop")
	menu.free()
	await process_frame

func _test_hero_perks_and_boss_pacts() -> void:
	for cid in ["ironclad", "gilded_rogue", "stormcaller", "paladin", "warlock"]:
		var perks := HeroPerkCatalog.get_perks_for_class(cid)
		_check(perks.size() == 3, "Class %s must define 3 level-up perks" % cid)
	_check(HeroPerkCatalog.BOSS_PACTS.size() >= 4, "Must define at least 4 Devil's Boss Pacts")

	var stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var p := CombatantState.new(stats)
	var base_atk := p.attack
	var base_mhp := p.max_hp
	var ledger: Dictionary = HeroPerkCatalog.BOSS_PACTS[0]
	var msg: String = RewardGenerator.apply_choice_effect({"kind": &"boss_pact", "entry": ledger}, p, null)
	_check(p.attack == base_atk + 3 and p.max_hp == base_mhp - 8, "Devil's Ledger pact must apply +3 Atk and -8 Max HP tradeoff")
	_check(msg.contains("Devil's Ledger"), "Boss pact feedback must name Devil's Ledger")

	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var boss_rewards := RewardGenerator.generate_combat_rewards(EncounterNodeData.EncounterType.BOSS, 2, rng, 3, null, null, null, p)
	var has_pact := false
	for r in boss_rewards:
		if r.get("kind") == &"boss_pact":
			has_pact = true
	_check(has_pact, "Boss victory rewards must include a Devil's Pact option")

func _test_combo_fever_overdrive() -> void:
	var ctrl := BattleCombatController.new()
	root.add_child(ctrl)
	await process_frame
	var fever_box := [false]
	ctrl.fever_triggered.connect(func(_t: int) -> void: fever_box[0] = true)
	ctrl.player_state.win_streak = 3
	var sword := load("res://resources/symbols/sword.tres") as SlotSymbolData
	var spin := SlotComboEvaluator.evaluate_payline([sword, sword, sword])
	ctrl.enemy_state.max_hp = 200
	ctrl.enemy_state.current_hp = 200
	ctrl.phase = BattleCombatController.BattlePhase.PLAYER_SPINNING
	ctrl.resolve_spin_turn(spin)
	_check(fever_box[0] and ctrl.fever_turns == 2, "3-win streak must ignite Fever Overdrive for 2 turns")
	var ult_before := ctrl.player_state.ultimate_charge
	ctrl.phase = BattleCombatController.BattlePhase.PLAYER_SPINNING
	ctrl.resolve_spin_turn(spin)
	_check(ctrl.player_state.ultimate_charge >= ult_before + 1 or ctrl.player_state.ultimate_charge == CombatantState.ULTIMATE_MAX_CHARGE, "Fever Overdrive must grant +1 bonus Ultimate charge")
	_check(ctrl.fever_turns == 1, "Fever Overdrive must decrement from 2 -> 1 after a turn")
	ctrl.free()
	await process_frame

func _test_bestiary_discovery_bounties() -> void:
	var sm := SaveManager.new()
	sm.auto_save_enabled = false
	sm.reset_meta_profile_in_memory()
	var b1 := sm.record_enemy_kill_with_bounty("dread_harvester", false, false)
	var b2 := sm.record_enemy_kill_with_bounty("dread_harvester", false, false)
	var b_elite := sm.record_enemy_kill_with_bounty("abyssal_juggernaut", false, true)
	var b_boss := sm.record_enemy_kill_with_bounty("slotbound_sovereign", true, false)
	_check(b1 == 5 and b2 == 0, "Normal first kill awards +5 Shards, repeat kill awards 0")
	_check(b_elite == 10, "Elite first kill awards +10 Shards")
	_check(b_boss == 20, "Boss first kill awards +20 Shards")
	_check(sm.soul_shards == 35, "Total discovery bounties must add +35 Shards (got %d)" % sm.soul_shards)
	sm.free()

func _test_dynamic_bgm_intensity() -> void:
	var bgm := BgmPlayer.new()
	root.add_child(bgm)
	await process_frame
	bgm.set_intensity(&"fever")
	_check(is_equal_approx(bgm._player.pitch_scale, 1.14), "Fever BGM intensity must set pitch_scale 1.14")
	bgm.set_intensity(&"low_hp")
	_check(is_equal_approx(bgm._player.pitch_scale, 1.05), "Low-HP BGM intensity must set pitch_scale 1.05")
	bgm.free()
	await process_frame
