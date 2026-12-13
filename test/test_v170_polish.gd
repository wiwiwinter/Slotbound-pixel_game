extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("V170 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var sm := bs.save_manager
	sm.auto_save_enabled = false
	sm.reset_meta_profile_in_memory()

	# 1. Verify 4 new retro SFX cues are registered and playable
	var sfx := bs.slot_machine_panel.sfx_hooks
	for cue in [&"potion_gulp", &"relic_chime", &"boss_roar", &"fever_ignite"]:
		_assert_cond(sfx._streams.has(cue), "Missing WAV stream for SFX cue: " + String(cue))
		sfx.play_cue(cue)
	evidence.append("New Retro SFX -> verified potion_gulp, relic_chime, boss_roar, and fever_ignite loaded & playable")

	# 2. Verify Per-Class Mastery & All-Time Personal Records
	sm.selected_class_id = "gilded_rogue"
	sm.selected_heat_level = 2
	sm.record_run_result({
		"floor_number": 3,
		"stage_index": 8,
		"stages_per_floor": 8,
		"encounters_cleared": 24,
		"gold": 140,
		"is_victory": true,
		"best_hit": 88,
		"jackpots": 3,
		"class_id": "gilded_rogue",
	})
	_assert_cond(int(sm.personal_records["best_floor"]) == 3 and int(sm.personal_records["biggest_hit"]) == 88 and int(sm.personal_records["total_victories"]) == 1, "Personal records must track Best Floor, Biggest Hit, and Victories")
	var cm := sm.get_class_mastery("gilded_rogue")
	_assert_cond(int(cm["best_floor"]) == 3 and int(cm["victories"]) == 1, "Class mastery must record Gilded Rogue Floor 3 victory")

	main_node.character_select_modal.open_modal("gilded_rogue", sm)
	await process_frame
	_assert_cond(main_node.character_select_modal.difficulty_label.text.contains("Cleared"), "CharacterSelectModal must display Cleared mastery badge for Gilded Rogue")
	main_node.character_select_modal.close_modal()

	bs.open_hub()
	bs.hub_modal.set_tab(HubModal.HubTab.HISTORY)
	await process_frame
	_assert_cond(bs.hub_modal.content_list.get_child_count() >= 3, "Chronicle Hall must render All-Time Records + Milestones + Run History")
	bs.hub_modal.close_hub()
	evidence.append("Class Mastery & Records -> verified All-Time Records card and CharacterSelect Cleared badge")

	# 3. Verify Boss Intro Banner & Relic Trigger Toast
	bs.battle_arena.play_boss_intro_banner("The Croupier Lich", 3)
	bs.battle_arena.show_relic_trigger_toast("Vampire Fang! +2 HP", UIDesignSystem.get_ui_icon(&"prism"))
	await process_frame
	_assert_cond(bs.battle_arena.vfx_layer.get_node_or_null("BossIntroBanner") != null, "BossIntroBanner must spawn on VfxLayer")
	_assert_cond(bs.battle_arena.vfx_layer.get_node_or_null("RelicTriggerToast") != null, "RelicTriggerToast must spawn on VfxLayer")
	evidence.append("Boss Intro & Relic Callouts -> verified BossIntroBanner and RelicTriggerToast spawn cleanly")

	# 4. Verify 3-Step First-Run Guided Tutorial with Dim/Blur Backdrop (never overlaps Main Menu)
	_assert_cond(not sm.tutorial_completed, "Tutorial must start incomplete on fresh profile")
	main_node.open_main_menu()
	await process_frame
	_assert_cond(bs.tutorial_dimmer != null and not bs.tutorial_dimmer.visible and bs.tutorial_dimmer.z_index == 0, "Tutorial dimmer must stay hidden on Main Menu and never override sibling menus")
	main_node.main_menu.close_menu()
	bs.start_tutorial()
	await process_frame
	_assert_cond(bs.tutorial_dimmer.visible and bs.tutorial_banner.visible and bs._tutorial_step == 1, "Tutorial must open dimmer + banner on Step 1")
	_assert_cond(bs.tutorial_dimmer.material is ShaderMaterial, "Tutorial dimmer must apply blur/dim ShaderMaterial")
	bs.advance_tutorial_step()
	_assert_cond(bs._tutorial_step == 2 and bs.tutorial_dimmer.visible, "Tutorial must advance to Step 2 with dimmer active")
	bs.advance_tutorial_step()
	_assert_cond(bs._tutorial_step == 3 and bs.tutorial_dimmer.visible, "Tutorial must advance to Step 3 with dimmer active")
	bs.advance_tutorial_step()
	_assert_cond(not bs.tutorial_banner.visible and not bs.tutorial_dimmer.visible and sm.tutorial_completed, "Completing Step 3 must hide tutorial + dimmer and persist tutorial_completed")
	evidence.append("3-Step Tutorial -> verified Main Menu stays clear, dimmed/blurred backdrop, Step 1 -> 2 -> 3 progression, and persistent completion")

	main_node.free()
	await process_frame
	await process_frame

	print("=== V1.7.0 POLISH TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)
	if failures.is_empty():
		print("=== ALL V1.7.0 TESTS PASSED (0 failures) ===")
		quit(0)
	else:
		print("=== V1.7.0 FAILURES: %d ===" % failures.size())
		quit(1)
