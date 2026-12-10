extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_verification")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("ASSERT FAILED: " + msg)


func _run_verification() -> void:
	# Verify pixel-art project settings
	var vp_w: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var vp_h: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	var tex_filter: int = ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter")
	var orientation: int = ProjectSettings.get_setting("display/window/handheld/orientation")
	_assert_cond(vp_w == 360 and vp_h == 640, "Viewport base size must be 360x640")
	_assert_cond(tex_filter == 0, "Default canvas texture filter must be Nearest (0)")
	_assert_cond(orientation == 1, "Handheld orientation must be Portrait (1)")
	evidence.append("ProjectSettings -> 360x640 portrait, nearest filter (0), orientation=1")

	var packed := load("res://scenes/main/main.tscn") as PackedScene
	_assert_cond(packed != null, "main.tscn failed to load")
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)

	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	_assert_cond(bs != null, "BattleScreen instance missing")
	if bs == null:
		quit(1)
		return

	# 1. Verify compact portrait breakpoint (360x640) and zero horizontal/vertical overflow
	bs._update_responsive_layout()
	await process_frame
	await process_frame

	_assert_cond(bs.current_layout_mode == BattleScreen.LayoutMode.PORTRAIT_COMPACT, "360x640 must select PORTRAIT_COMPACT")
	_check_bounds_and_buttons(bs, 360.0, 640.0, "360x640 portrait")

	# 2. Click-through: TopHud GuideButton -> opens GuideOverlay and focuses CloseGuideButton
	bs.top_hud.guide_button.pressed.emit()
	await process_frame
	_assert_cond(bs.guide_overlay.visible, "GuideButton must open GuideOverlay")
	evidence.append("GuideButton -> opened GuideOverlay modal with zero errors")

	# 3. Click-through: CloseGuideButton -> closes GuideOverlay
	bs.close_guide_button.pressed.emit()
	await process_frame
	_assert_cond(not bs.guide_overlay.visible, "CloseGuideButton must close GuideOverlay")
	evidence.append("CloseGuideButton -> closed GuideOverlay modal and restored HUD state")

	# 4. Keyboard Escape handling on GuideOverlay
	bs.open_guide()
	await process_frame
	var esc_event := InputEventAction.new()
	esc_event.action = "ui_cancel"
	esc_event.pressed = true
	bs._unhandled_input(esc_event)
	await process_frame
	_assert_cond(not bs.guide_overlay.visible, "Escape (ui_cancel) must close GuideOverlay")
	evidence.append("Escape key (ui_cancel) -> closed GuideOverlay modal")

	# 5. Click-through: Mechanical LeverButton & SpinButton
	bs.slot_machine_panel.lever_button.pressed.emit()
	bs.slot_machine_panel.finish_spin_immediately()
	await process_frame
	_assert_cond(bs.slot_machine_panel.spin_count == 1, "LeverButton must execute spin #1")
	_assert_cond(bs.slot_machine_panel.last_result != null, "LeverButton spin must populate last_result")
	evidence.append("LeverButton -> completed spin #1: " + bs.slot_machine_panel.readout_label.text)

	bs.slot_machine_panel.spin_button.pressed.emit()
	bs.slot_machine_panel.finish_spin_immediately()
	await process_frame
	_assert_cond(bs.slot_machine_panel.spin_count == 2, "SpinButton must execute spin #2")
	evidence.append("SpinButton -> completed spin #2: " + bs.slot_machine_panel.readout_label.text)

	# 6. Click-through: All 6 BottomEquipmentBar stone tabs (including Empty slot 5)
	for idx in range(bs.bottom_equipment_bar.slot_buttons.size()):
		var btn := bs.bottom_equipment_bar.slot_buttons[idx]
		btn.pressed.emit()
		await process_frame
		_assert_cond(bs.bottom_equipment_bar.selected_index == idx, "Equipment slot %d must become active" % idx)
		evidence.append("SlotBtn%d -> selected (%s)" % [idx, bs.bottom_equipment_bar.detail_label.text])

	# 7. Verify UI States (LOADING, EMPTY, ERROR, READY) across all 4 data panels
	bs.top_hud.set_view_state(TopHud.ViewState.LOADING)
	bs.battle_arena.set_view_state(BattleArena.ViewState.EMPTY)
	bs.slot_machine_panel.set_view_state(SlotMachinePanel.ViewState.ERROR)
	bs.bottom_equipment_bar.set_view_state(BottomEquipmentBar.ViewState.EMPTY)
	await process_frame
	_assert_cond(bs.top_hud.state_label.visible, "TopHud LOADING state must display state_label")
	_assert_cond(bs.battle_arena.state_overlay.visible, "BattleArena EMPTY state must display overlay")
	_assert_cond(bs.slot_machine_panel.spin_button.disabled, "SlotMachinePanel ERROR state must disable spin button")
	_assert_cond(bs.bottom_equipment_bar.capacity_label.text == "0/6", "BottomEquipmentBar EMPTY state must show 0/6")

	bs.top_hud.set_view_state(TopHud.ViewState.READY)
	bs.battle_arena.set_view_state(BattleArena.ViewState.READY)
	bs.slot_machine_panel.set_view_state(SlotMachinePanel.ViewState.READY)
	bs.bottom_equipment_bar.set_view_state(BottomEquipmentBar.ViewState.READY)
	await process_frame
	evidence.append("UI States -> verified LOADING, EMPTY, ERROR, and READY transitions on all 4 panels")

	# 8. Exercise tall mobile (360x780), 3:4 portrait tablet (768x1024), and 16:9 wide split (960x540)
	for spec in [
		{"win": Vector2i(360, 780), "mode": BattleScreen.LayoutMode.PORTRAIT_COMPACT, "label": "360x780 tall phone"},
		{"win": Vector2i(768, 1024), "mode": BattleScreen.LayoutMode.PORTRAIT_TABLET, "label": "768x1024 portrait tablet"},
		{"win": Vector2i(960, 540), "mode": BattleScreen.LayoutMode.WIDE_SPLIT, "label": "960x540 wide split"},
	]:
		var win_sz: Vector2i = spec["win"]
		DisplayServer.window_set_size(win_sz)
		root.size = win_sz
		await process_frame
		await process_frame
		bs._update_responsive_layout()
		await process_frame
		await process_frame
		var vp_rect := bs.get_viewport_rect().size
		_assert_cond(bs.current_layout_mode == spec["mode"], "%s selected wrong LayoutMode (got %d at canvas %s)" % [spec["label"], bs.current_layout_mode, str(vp_rect)])
		_check_bounds_and_buttons(bs, vp_rect.x, vp_rect.y, spec["label"])

	print("=== PHASE 1 SMOKE & CLICK-THROUGH EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	main_node.free()
	await process_frame
	await process_frame

	if failures.is_empty():
		print("=== ALL PHASE 1 CHECKS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)


func _check_bounds_and_buttons(bs: BattleScreen, max_w: float, max_h: float, label: String) -> void:
	var buttons: Array[Button] = [
		bs.top_hud.guide_button,
		bs.slot_machine_panel.lever_button,
		bs.slot_machine_panel.spin_button,
	]
	buttons.append_array(bs.bottom_equipment_bar.slot_buttons)
	for btn in buttons:
		_assert_cond(btn.size.x >= 44.0 and btn.size.y >= 44.0, "%s button %s smaller than 44x44 (%s)" % [label, btn.name, str(btn.size)])
		_assert_cond(btn.focus_mode == Control.FOCUS_ALL, "%s button %s missing keyboard FOCUS_ALL" % [label, btn.name])
		var rect := btn.get_global_rect()
		_assert_cond(rect.position.x >= -0.5 and rect.end.x <= max_w + 0.5, "%s button %s overflows X (%s vs %f)" % [label, btn.name, str(rect), max_w])
		_assert_cond(rect.position.y >= -0.5 and rect.end.y <= max_h + 0.5, "%s button %s overflows Y (%s vs %f)" % [label, btn.name, str(rect), max_h])
	evidence.append("%s -> all 9 interactive controls >=44x44, keyboard focusable, and inside %.0fx%.0f bounds" % [label, max_w, max_h])
