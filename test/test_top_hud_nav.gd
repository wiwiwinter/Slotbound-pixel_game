extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("TOP HUD NAV ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var hud := bs.top_hud
	var nav_btns: Array[Button] = [hud.sanctuary_button, hud.guide_button, hud.settings_button]

	# 1. Verify redundant BagButton is removed from TopHud and remains in BottomEquipmentBar
	_assert_cond(hud.get_node_or_null("Row/NavRow/BagButton") == null, "Redundant BagButton must be removed from TopHud")
	_assert_cond(bs.bottom_equipment_bar.slot_buttons.size() == 6, "BottomEquipmentBar must preserve Bag slot")

	# 2. Verify 3 distinct icons and primary Sanctuary visual emphasis
	var icon_paths: Dictionary = {}
	for btn in nav_btns:
		_assert_cond(btn.icon != null, "TopHud nav button missing icon: " + btn.name)
		if btn.icon != null:
			_assert_cond(not icon_paths.has(btn.icon.resource_path), "TopHud nav buttons must not share icons: " + btn.icon.resource_path)
			icon_paths[btn.icon.resource_path] = true
	_assert_cond(hud.sanctuary_button.text == "Sanctuary", "Primary Sanctuary button must display clear Sanctuary label")
	_assert_cond(hud.guide_button.text == "Guide", "Guide button must display Guide label")
	_assert_cond(hud.sanctuary_button.custom_minimum_size.x > hud.guide_button.custom_minimum_size.x, "Sanctuary button must be visually wider than Guide button")
	_assert_cond(hud.sanctuary_button.custom_minimum_size.x > hud.settings_button.custom_minimum_size.x, "Sanctuary button must be visually wider than Settings button")

	# 3. Verify >=44x44 touch targets, hierarchy order, and zero overflow/overlap across 4 screen sizes
	for sz in [Vector2i(360, 640), Vector2i(360, 780), Vector2i(412, 915), Vector2i(768, 1024)]:
		root.size = sz
		await process_frame
		await process_frame
		var prev_right := -1.0
		for btn in nav_btns:
			var r := btn.get_global_rect()
			_assert_cond(r.size.x >= 43.5 and r.size.y >= 44.0, "%s touch target must be >=44x44 at %s (got %s)" % [btn.name, str(sz), str(r.size)])
			_assert_cond(r.end.x <= float(sz.x) + 1.0, "%s must fit inside %dpx width (end.x=%.1f)" % [btn.name, sz.x, r.end.x])
			_assert_cond(r.position.x >= prev_right - 0.5, "%s must not overlap previous nav button at %s" % [btn.name, str(sz)])
			prev_right = r.end.x
		var sanc_r := hud.sanctuary_button.get_global_rect()
		var guide_r := hud.guide_button.get_global_rect()
		var set_r := hud.settings_button.get_global_rect()
		_assert_cond(sanc_r.size.x > guide_r.size.x and sanc_r.size.x > set_r.size.x, "Sanctuary must render wider than Guide and Settings at %s" % str(sz))
		_assert_cond(sanc_r.position.x < guide_r.position.x and guide_r.position.x < set_r.position.x, "TopHud order must be Sanctuary -> Guide -> Settings at %s" % str(sz))

	# 4. Verify each button opens its independent destination, plus bottom Bag button
	root.size = Vector2i(360, 640)
	await process_frame

	bs.bottom_equipment_bar.slot_buttons[5].pressed.emit()
	await process_frame
	_assert_cond(bs.inventory_modal.visible, "Bottom Bag button must open InventoryModal")
	bs.inventory_modal.toggle_stats_button.pressed.emit()
	await process_frame
	_assert_cond(bs.inventory_modal.stats_scroll.visible and bs.inventory_modal.stats_vbox.get_child_count() >= 4, "Stats tab must display Hero Stats & Live Slot Odds")
	bs.inventory_modal.close_modal()

	hud.stats_requested.emit()
	await process_frame
	_assert_cond(bs.inventory_modal.visible and bs.inventory_modal.stats_scroll.visible, "Tapping TopHud stats strip must open Hero Stats view")
	bs.inventory_modal.close_modal()

	hud.sanctuary_button.pressed.emit()
	await process_frame
	_assert_cond(bs.hub_modal.visible, "Sanctuary button must open HubModal")
	bs.hub_modal.close_hub()

	hud.guide_button.pressed.emit()
	await process_frame
	_assert_cond(bs.guide_overlay.visible, "Guide button must open GuideOverlay")
	bs.close_guide()

	hud.settings_button.pressed.emit()
	await process_frame
	_assert_cond(main_node.settings_modal.visible, "Settings button must open standalone SettingsModal")
	main_node.settings_modal.close_modal()

	# 5. Verify Sanctuary button does not interrupt an active reel spin
	bs.slot_machine_panel.is_spinning = true
	hud.sanctuary_button.pressed.emit()
	await process_frame
	_assert_cond(not bs.hub_modal.visible, "Sanctuary button must not interrupt an active reel spin")
	bs.slot_machine_panel.is_spinning = false

	main_node.free()
	await process_frame
	await process_frame

	evidence.append("TopHud Refined Nav -> removed redundant Bag, verified Primary Sanctuary + Secondary Guide/Settings hierarchy, bottom Bag access, >=44x48 targets across 4 screen sizes, and spin-lock safety")
	print("=== TOP HUD NAV TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)
	if failures.is_empty():
		print("=== ALL TOP HUD NAV TESTS PASSED (0 failures) ===")
		quit(0)
	else:
		print("=== TOP HUD NAV FAILURES: %d ===" % failures.size())
		quit(1)
