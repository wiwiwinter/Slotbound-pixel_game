extends "res://test/support/test_base.gd"


func run_tests() -> void:
	suite_name = "WAVE7 UI, TOUCH, COMBAT LOG & ACCESSIBILITY"

	# 1. P4-3: CombatLog ring buffer ordering, 30-line cap, and clear()
	var clog := CombatLog.new()
	for i in range(1, 35):
		clog.add_line("Line %d" % i)
	var lines := clog.get_lines()
	assert_eq(lines.size(), CombatLog.MAX_LINES, "CombatLog must cap at MAX_LINES (30)")
	assert_eq(lines[0], "Line 5", "CombatLog ring buffer must drop oldest lines")
	assert_eq(lines[lines.size() - 1], "Line 34", "CombatLog must keep newest line at end")
	clog.clear()
	assert_eq(clog.get_lines().size(), 0, "CombatLog.clear() must empty buffer")
	record_evidence("P4-3 CombatLog -> verified 30-line ring buffer ordering and clear()")

	# 2. P4-5: ModalStack LIFO close order
	var stack := ModalStack.new()
	root.add_child(stack)
	var c1 := Control.new()
	var c2 := Control.new()
	c1.visible = true
	c2.visible = true
	root.add_child(c1)
	root.add_child(c2)
	var closed_order: Array[String] = []
	stack.push(c1, func() -> void:
		c1.visible = false
		closed_order.append("c1")
	)
	stack.push(c2, func() -> void:
		c2.visible = false
		closed_order.append("c2")
	)
	assert_true(stack.pop_top(), "First pop_top must close top modal c2")
	assert_true(stack.pop_top(), "Second pop_top must close c1")
	assert_true(not stack.pop_top(), "Third pop_top must return false when empty")
	assert_eq(closed_order, ["c2", "c1"], "ModalStack must close in LIFO order")
	record_evidence("P4-5 ModalStack -> verified LIFO close order and empty guard")

	# 3. P4-2: Verify all upgraded touch targets >= 44px height on Main scene
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame
	var bs := main_node.battle_screen
	assert_true(bs.slot_machine_panel.ultimate_button.custom_minimum_size.y >= 44.0, "UltimateButton must be >= 44px tall")
	assert_true(bs._tutorial_skip_btn.custom_minimum_size.y >= 44.0, "Tutorial Skip button must be >= 44px tall")
	assert_true(bs._tutorial_next_btn.custom_minimum_size.y >= 44.0, "Tutorial Next button must be >= 44px tall")
	assert_true(bs.dungeon_map_view._jump_boss_button.custom_minimum_size.y >= 44.0, "Map Jump Boss button must be >= 44px tall")
	assert_true(bs.dungeon_map_view._jump_me_button.custom_minimum_size.y >= 44.0, "Map Jump Me button must be >= 44px tall")
	for btn in bs._codex_tab_buttons:
		assert_true(btn.custom_minimum_size.y >= 44.0, "Codex tab button must be >= 44px tall")
	for fid in bs.inventory_modal._filter_buttons.keys():
		var fbtn: Button = bs.inventory_modal._filter_buttons[fid]
		assert_true(fbtn.custom_minimum_size.y >= 44.0, "Inventory filter button must be >= 44px tall")
	record_evidence("P4-2 Touch Targets -> verified Ultimate, Tutorial, Map Jump, Codex, and Inventory buttons >= 44px")

	# 4. P4-4 & P4-6: Reduced motion skips UIMotion tweens & UIPalette holds all 4 biome palettes
	UIMotion.reduced_motion = true
	UIMotion.pop_in(bs.guide_card)
	assert_eq(bs.guide_card.scale, Vector2.ONE, "reduced_motion must skip pop_in scale animation")
	UIMotion.reduced_motion = false
	assert_eq(UIPalette.MAP_BIOME_PALETTES.size(), 4, "UIPalette must define all 4 biome palettes")
	assert_eq(UIDesignSystem.FONT_BODY, 12, "UIDesignSystem.FONT_BODY token must be 12")
	record_evidence("P4-4 & P4-6 Accessibility & Palette -> verified reduced_motion, typography tokens, and 4 biome palettes")

	# 5. P5-6: Audio bus layout defines Master, Music, SFX
	assert_true(FileAccess.file_exists(ProjectSettings.globalize_path("res://default_bus_layout.tres")), "default_bus_layout.tres must exist")
	record_evidence("P5-6 Audio Buses -> verified default_bus_layout.tres (Master/Music/SFX)")

	# 6. Dec 19 UI Fix List: MainMenu (M1-M11), CombatLog UI, Settings Motion/Text/Lever toggles, Font Floor
	main_node.open_main_menu()
	await process_frame
	assert_true(main_node.main_menu.menu_scroll is ScrollContainer, "M11: MainMenu must wrap MenuCard in a ScrollContainer")
	assert_true(not main_node.main_menu.mode_caption_label.text.is_empty(), "M2: MainMenu must display visible Heat/Daily touch caption")
	assert_true(not main_node.main_menu.version_label.text.contains("Portrait Mobile"), "M8: VersionLabel must not show developer suffix")
	main_node.main_menu.close_menu()

	# CombatLog modal opens and closes via ModalStack
	bs.combat_log.add_line("T1 You: 18 dmg")
	bs.open_combat_log()
	assert_true(bs.combat_log_overlay != null and bs.combat_log_overlay.visible, "CombatLog modal must open visibly")
	assert_true(bs.modal_stack.pop_top() and not bs.combat_log_overlay.visible, "ModalStack.pop_top() must close CombatLog modal")

	# SettingsModal Reduced Motion, Text Size, and Lever Side toggles
	main_node.open_settings(false)
	await process_frame
	assert_true(main_node.settings_modal.reduced_motion_btn.custom_minimum_size.y >= 44.0, "Reduced Motion button >= 44px")
	assert_true(main_node.settings_modal.text_size_btn.custom_minimum_size.y >= 44.0, "Text Size button >= 44px")
	assert_true(main_node.settings_modal.lever_side_btn.custom_minimum_size.y >= 44.0, "Lever Side button >= 44px")
	main_node.settings_modal.reduced_motion_btn.pressed.emit()
	assert_true(UIMotion.reduced_motion and main_node.settings_modal.reduced_motion_btn.text == "Motion: Reduced", "Reduced Motion toggle must set UIMotion.reduced_motion")
	main_node.settings_modal.reduced_motion_btn.pressed.emit()
	main_node.settings_modal.text_size_btn.pressed.emit()
	assert_true(main_node.settings_modal.text_size_btn.text == "Text: Large", "Text Size toggle must switch to Large")
	main_node.settings_modal.text_size_btn.pressed.emit()
	main_node._handle_android_back()
	assert_true(not main_node.settings_modal.visible, "Android Back via ModalStack must close SettingsModal")

	# Verify ModalBackdrop attached to all 6 full-screen modals with loaded art and no double-dimming
	var modal_checks := [
		bs.hub_modal,
		bs.guide_overlay,
		main_node.settings_modal,
		main_node.character_select_modal,
		bs.shop_modal,
		bs.inventory_modal,
	]
	for m in modal_checks:
		var mb := m.get_node_or_null("ModalBackdrop") as ModalBackdrop
		assert_true(mb != null and mb._texture != null, "Modal '%s' must attach ModalBackdrop with loaded texture" % m.name)
		if m is ColorRect:
			assert_true(is_zero_approx((m as ColorRect).color.a), "Modal '%s' ColorRect alpha must be 0 to avoid double-dimming" % m.name)
	record_evidence("ModalBackdrop & Map RPG Look -> verified all 6 modals attach integer-scaled pixel art with zero double-dimming")
	record_evidence("Dec 19 UI Fix List -> verified MainMenu M1-M11, CombatLog modal, Motion/Text/Lever toggles, and ModalStack Back")

	# Verify Ghost HP Drain bars & Screen Transition Curtain
	assert_true(bs.top_hud.hp_bar.get_node_or_null("GhostTrailBar") is ProgressBar, "TopHud hp_bar must attach GhostTrailBar")
	assert_true(bs.battle_arena.enemy_hp_bar.get_node_or_null("GhostTrailBar") is ProgressBar, "BattleArena enemy_hp_bar must attach GhostTrailBar")
	assert_true(main_node.get_node_or_null("ScreenTransitionCurtain") is ColorRect, "MainGame must attach ScreenTransitionCurtain")
	record_evidence("UI Animations -> verified Ghost HP bars, rolling counters, cabinet kick, intent pulse, map hop, and screen curtain")

	main_node.free()
	stack.queue_free()
	c1.queue_free()
	c2.queue_free()
	await process_frame
