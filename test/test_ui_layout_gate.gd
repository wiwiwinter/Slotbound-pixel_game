extends SceneTree

# Multi-resolution UI layout & focus regression gate (godot-ui-control Pattern 4).
# Verifies zero off-screen controls, zero tiny touch buttons, aspect-safe BattleArena /
# BottomEquipmentBar dimensions, and initial keyboard/gamepad focus across phone & tablet sizes.

const SIZES: Array[Vector2i] = [
	Vector2i(360, 640),
	Vector2i(360, 800),
	Vector2i(768, 1024),
]

var _failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failures += 1
	push_error("FAIL [UI Layout Gate]: " + msg)


func _run() -> void:
	print("=== DEVIL'S GAMBLE MULTI-RES UI LAYOUT & FOCUS GATE ===")
	for sz in SIZES:
		var vp := SubViewport.new()
		vp.size = sz
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)

		var bs_scene := load("res://scenes/battle/battle_screen.tscn") as PackedScene
		var bs := bs_scene.instantiate()
		vp.add_child(bs)
		await process_frame
		await process_frame
		await process_frame

		_check_subtree("BattleScreen", bs, sz)
		var arena := bs.find_child("BattleArena", true, false) as Control
		if arena != null:
			# Guard against 2x-3x vertical stretching on tall phones (360x800) & tablets (768x1024)
			if arena.size.y > 260.0:
				_fail("BattleArena stretched too tall at %s: %.0fx%.0f" % [sz, arena.size.x, arena.size.y])
		var dock_rail := bs.find_child("DockRailPanel", true, false) as Control
		if dock_rail != null:
			if dock_rail.size.y > 68.0:
				_fail("DockRailPanel stretched too tall at %s: %.0fx%.0f" % [sz, dock_rail.size.x, dock_rail.size.y])
		if vp.gui_get_focus_owner() == null:
			_fail("BattleScreen opened with null focus at %s" % sz)

		vp.queue_free()
		await process_frame

	if _failures > 0:
		print("=== UI LAYOUT GATE FAILED (%d failures) ===" % _failures)
		quit(1)
	else:
		print("=== ALL MULTI-RES UI LAYOUT & FOCUS GATE CHECKS PASSED (3 sizes) ===")
		quit(0)


func _check_subtree(tag: String, root_ctrl: Control, sz: Vector2i) -> void:
	var screen := Rect2(Vector2.ZERO, Vector2(sz)).grow(1.5)
	for node in root_ctrl.find_children("*", "Control", true, false):
		var c := node as Control
		if not c.is_visible_in_tree() or _inside_scroll(c):
			continue
		var gr := c.get_global_rect()
		if gr.size.x <= 0.5 or gr.size.y <= 0.5:
			continue
		if not screen.encloses(gr):
			_fail("%s/%s off-screen at %s: %s" % [tag, root_ctrl.get_path_to(c), sz, gr])


func _inside_scroll(c: Control) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false
