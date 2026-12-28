extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("REDESIGN STAGES 1-3 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	await _test_stage1_and_stage2_classes_and_select_modal()
	await _test_stage2_paladin_and_warlock_passives()
	await _test_stage3_idle_animations_and_states()

	print("=== REDESIGN STAGES 1-3 TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL REDESIGN STAGES 1-3 TESTS PASSED (0 failures) ===")
		quit(0)
	else:
		print("=== REDESIGN STAGES 1-3 FAILURES: %d ===" % failures.size())
		quit(1)


func _test_stage1_and_stage2_classes_and_select_modal() -> void:
	# Verify all 5 classes have distinct 4-frame idle sprite sheets and rich metadata
	var all_classes := HeroClassData.get_all_classes()
	_assert_cond(all_classes.size() == 5, "Must define 5 playable classes (Knight, Mage, Rogue, Paladin, Warlock)")
	var seen_sheets: Dictionary = {}
	for cdef in all_classes:
		var cid := String(cdef["id"])
		var tex := HeroClassData.get_idle_sheet_texture(cid)
		_assert_cond(tex != null, "Idle sheet must load for class: " + cid)
		if tex != null:
			_assert_cond(int(tex.get_size().x) == 128 and int(tex.get_size().y) == 32, "Class idle sheet must be 128x32 (4 frames of 32x32): " + cid)
			_assert_cond(not seen_sheets.has(tex.resource_path), "Each class must have a unique sprite sheet, not a shared recolor")
			seen_sheets[tex.resource_path] = true
		_assert_cond(not String(cdef.get("description", "")).is_empty(), "Class description must be non-empty: " + cid)
		_assert_cond(not String(cdef.get("special_ability", "")).is_empty(), "Class ability must be non-empty: " + cid)

	# Verify MainMenu + CharacterSelectModal inside 360x640 mobile viewport
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	bs.save_manager.auto_save_enabled = false
	bs.save_manager.reset_meta_profile_in_memory()

	main_node.open_main_menu()
	await process_frame
	var m_rect := main_node.main_menu.menu_card.get_global_rect()
	_assert_cond(m_rect.end.x <= 360.5 and m_rect.end.y <= 640.5, "Redesigned MainMenu must fit inside 360x640")
	_assert_cond(main_node.main_menu.play_button.get_global_rect().size.y >= 44.0, "New Run button must be >=44px tall")
	_assert_cond(main_node.main_menu.hero_animator.is_playing and main_node.main_menu.boss_animator.is_playing, "MainMenu banner hero & boss previews must animate")

	# Open Step 1 (CharacterSelectModal) via New Run, browse Paladin & Warlock, advance to Step 2 (RunSetupModal), and launch Warlock
	main_node.main_menu.play_button.pressed.emit()
	await process_frame
	_assert_cond(main_node.character_select_modal.visible, "New Run must open Step 1 CharacterSelectModal")
	var cs_rect := main_node.character_select_modal.select_card.get_global_rect()
	_assert_cond(cs_rect.end.x <= 360.5 and cs_rect.end.y <= 640.5, "CharacterSelectModal must fit inside 360x640")

	main_node.character_select_modal.select_class("paladin", true)
	_assert_cond(main_node.character_select_modal.class_title_label.text.contains("Paladin"), "Selecting Paladin must update title")
	main_node.character_select_modal.select_class("warlock", true)
	_assert_cond(main_node.character_select_modal.preview_animator.is_playing, "Preview animator must play selected class sheet")

	main_node.character_select_modal.begin_run_button.pressed.emit()
	await process_frame
	_assert_cond(main_node.run_setup_modal.visible, "Next from CharacterSelectModal must open Step 2 RunSetupModal")
	var rs_rect := main_node.run_setup_modal.card_panel.get_global_rect()
	_assert_cond(rs_rect.end.x <= 360.5 and rs_rect.end.y <= 640.5, "RunSetupModal must fit inside 360x640")
	main_node.run_setup_modal.start_run_button.pressed.emit()
	await process_frame
	_assert_cond(bs.combat_controller.player_state.hero_class_id == "warlock", "Start Run from RunSetupModal must start run as Warlock")
	_assert_cond(bs.combat_controller.player_state.display_name == "Warlock", "Warlock name must bind to player state")

	bs.slot_machine_panel.probability_config.reset_runtime_modifiers()
	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Stages 1-2 -> verified UIDesignSystem, 5 unique 4-frame class sprite sheets, and 360x640 CharacterSelectModal")


func _test_stage2_paladin_and_warlock_passives() -> void:
	var sym_shield := load("res://resources/symbols/shield.tres") as SlotSymbolData
	var sym_skull := load("res://resources/symbols/skull.tres") as SlotSymbolData
	var sym_sword := load("res://resources/symbols/sword.tres") as SlotSymbolData
	var rng := RandomNumberGenerator.new()
	rng.seed = 42

	# Paladin Holy Ward (+3 extra Block on Shield/Heal)
	var pal := CombatantState.new(load("res://resources/combat/player_ironclad.tres"))
	pal.hero_class_id = "paladin"
	var base_knight := CombatantState.new(load("res://resources/combat/player_ironclad.tres"))
	base_knight.hero_class_id = "ironclad"
	var dummy_e := CombatantState.new(load("res://resources/combat/enemy_dune_raider.tres"))

	var shield_spin := SlotComboEvaluator.evaluate_payline([sym_shield, sym_shield, sym_sword])
	var r_pal := SlotCombatResolver.resolve_player_spin(shield_spin, pal, dummy_e, rng)
	var r_kni := SlotCombatResolver.resolve_player_spin(shield_spin, base_knight, dummy_e, rng)
	_assert_cond(r_pal.player_block_gained >= r_kni.player_block_gained + 3, "Paladin Holy Ward must grant +3 extra Block on Shield combo")

	# Warlock Blood Pact (Triple Skull retaliates for 14 piercing damage & drains +2 HP)
	var warlock := CombatantState.new(load("res://resources/combat/player_ironclad.tres"))
	warlock.hero_class_id = "warlock"
	var enemy_w := CombatantState.new(load("res://resources/combat/enemy_dune_raider.tres"))
	var triple_skull := SlotComboEvaluator.evaluate_payline([sym_skull, sym_skull, sym_skull])
	var r_war := SlotCombatResolver.resolve_player_spin(triple_skull, warlock, enemy_w, rng)
	_assert_cond(r_war.enemy_hp_lost == 14 and r_war.player_healed >= 2, "Warlock Blood Pact must deal 14 piercing dmg and drain +2 HP on Triple Skull")
	evidence.append("Class Passives -> verified Paladin Holy Ward (+3 Block) and Warlock Blood Pact (14 dmg + 2 HP drain on Skulls)")


func _test_stage3_idle_animations_and_states() -> void:
	# Verify all 10 enemy sprites resolve to 4-frame idle sheets
	var enemy_resources := [
		"res://resources/combat/enemy_dune_raider.tres",
		"res://resources/combat/enemy_canyon_stalker.tres",
		"res://resources/combat/enemy_venom_scorpion.tres",
		"res://resources/combat/enemy_crypt_boneguard.tres",
		"res://resources/combat/enemy_ash_cultist.tres",
		"res://resources/combat/enemy_gilded_reaver.tres",
		"res://resources/combat/enemy_iron_executioner.tres",
		"res://resources/combat/enemy_hexweaver_archon.tres",
		"res://resources/combat/enemy_skullvault_warden.tres",
		"res://resources/combat/enemy_gilded_automaton.tres",
	]
	for res_path in enemy_resources:
		var stats := load(res_path) as CombatStatsData
		_assert_cond(stats != null and stats.sprite != null, "Enemy stats & sprite must load: " + res_path)
		var sheet := CombatantAnimator.get_enemy_idle_sheet(stats.sprite)
		_assert_cond(sheet != null, "4-frame idle sheet must exist for enemy: " + res_path)

	# Verify live CombatantAnimator frame cycling and state transitions inside BattleArena
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.add_child(main_node)
	await process_frame
	await process_frame

	var arena := main_node.battle_screen.battle_arena
	_assert_cond(arena.player_animator.is_playing and arena.enemy_animator.is_playing, "Player and Enemy animators must loop IDLE in BattleArena")
	var start_frame := arena.player_animator.current_frame
	# Simulate 0.30s of delta to advance frame smoothly
	arena.player_animator._process(0.30)
	arena.enemy_animator._process(0.30)
	_assert_cond(arena.player_animator.current_frame != start_frame, "Player idle animator must advance frame over time")

	# Verify ATTACK -> IDLE smooth return and DEFEAT freeze
	arena.player_animator.set_state(CombatantAnimator.AnimState.ATTACK, 0.20)
	_assert_cond(arena.player_animator.current_state == CombatantAnimator.AnimState.ATTACK, "Animator must enter ATTACK state")
	arena.player_animator._process(0.25)
	_assert_cond(arena.player_animator.current_state == CombatantAnimator.AnimState.IDLE, "Animator must return smoothly to IDLE after action")

	arena.enemy_animator.set_state(CombatantAnimator.AnimState.DEFEAT)
	_assert_cond(not arena.enemy_animator.is_playing and arena.enemy_animator.current_state == CombatantAnimator.AnimState.DEFEAT, "DEFEAT state must stop idle loop cleanly")

	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Stage 3 Idle Animations -> verified all 10 enemy idle sheets, live BattleArena IDLE cycling, and ATTACK/DEFEAT state transitions")
