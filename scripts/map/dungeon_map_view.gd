extends Control
class_name DungeonMapView

signal node_selected(map_node: DungeonMapNode)
signal encounter_entered(map_node: DungeonMapNode)
signal closed

const MAP_NODE_SCENE: PackedScene = preload("res://scenes/map/map_node.tscn")
const ROW_SPACING := 68.0
const CANVAS_WIDTH := 296.0
const TOP_PAD := 44.0
const BOTTOM_PAD := 48.0

@onready var map_card: PanelContainer = %MapCard
@onready var floor_title_label: Label = %FloorTitleLabel
@onready var close_map_button: Button = %CloseMapButton
@onready var map_scroll: ScrollContainer = %MapScroll
@onready var map_canvas: Control = %MapCanvas
@onready var legend_label: Label = %LegendLabel
@onready var encounter_preview: EncounterPreviewPanel = %EncounterPreviewPanel

var current_map: DungeonMapData = null
var hero_class_id: String = "ironclad"
var allow_node_selection: bool = true
var reveal_radius: int = 2
var bonus_reveal_rows: int = 0
var floor_fully_revealed: bool = false
var run_seed: int = 0
var _pan_dragging: bool = false
var _pan_last_pos: Vector2 = Vector2.ZERO
var node_views: Dictionary = {} # node_id -> MapNodeView
var _node_centers: Dictionary = {} # node_id -> Vector2
var _last_revealed_ids: Dictionary = {} # node_id -> true (for reveal fade animation)
var _last_fog_floor: int = -1
var _path_layer: Control
var _hero_marker: TextureRect = null
var _hero_bob_tween: Tween
var _scroll_tween: Tween
var _fog_overlay: TextureRect = null
var _fog_shader_mat: ShaderMaterial = null
var _selected_preview_id: String = ""
var _jump_boss_button: Button = null
var _jump_me_button: Button = null
var _legend_toggle_button: Button = null
var _legend_row: Control = null


func _ready() -> void:
	UIDesignSystem.style_cabinet_panel(map_card, 10, 8)
	floor_title_label.add_theme_color_override("font_color", Color("#FFE8B0"))
	floor_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	floor_title_label.add_theme_stylebox_override(
		"normal",
		UIDesignSystem.make_9slice_box("res://assets/sprites/ui/frames/btn_stone_normal.png", 8.0, 8, 5)
	)
	floor_title_label.clip_text = true
	floor_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	legend_label.add_theme_color_override("font_color", Color("#D8C6A8"))
	close_map_button.text = "X"
	close_map_button.custom_minimum_size = Vector2(44, 44)
	UIDesignSystem.style_icon_button(close_map_button, &"crimson")
	UIDesignSystem.attach_press_feedback(close_map_button)
	UIDesignSystem.configure_touch_scroll(map_scroll)
	if map_scroll != null:
		map_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		map_scroll.gui_input.connect(_on_map_scroll_gui_input)
	close_map_button.pressed.connect(close_map)
	if encounter_preview != null:
		encounter_preview.enter_requested.connect(_on_preview_enter_requested)
		if encounter_preview.has_signal("closed"):
			encounter_preview.closed.connect(func() -> void:
				_selected_preview_id = ""
				if _path_layer is _MapPathCanvas:
					(_path_layer as _MapPathCanvas).set_selected_node("")
			)

	_path_layer = _MapPathCanvas.new()
	_path_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_canvas.add_child(_path_layer)
	_build_camera_jump_buttons()
	_build_icon_legend()


func _exit_tree() -> void:
	if _hero_bob_tween != null and _hero_bob_tween.is_valid():
		_hero_bob_tween.kill()
		_hero_bob_tween = null
	if _scroll_tween != null and _scroll_tween.is_valid():
		_scroll_tween.kill()
		_scroll_tween = null


func _build_camera_jump_buttons() -> void:
	if close_map_button == null or close_map_button.get_parent() == null:
		return
	var header_row := close_map_button.get_parent()
	_jump_boss_button = Button.new()
	_jump_boss_button.name = "JumpBossButton"
	_jump_boss_button.custom_minimum_size = Vector2(44, 44)
	_jump_boss_button.text = ""
	_jump_boss_button.icon = UIDesignSystem.get_ui_icon(&"boss")
	_jump_boss_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_jump_boss_button.tooltip_text = "Scroll to Floor Boss summit"
	UIDesignSystem.style_icon_button(_jump_boss_button, &"stone")
	UIDesignSystem.attach_press_feedback(_jump_boss_button)
	_jump_boss_button.pressed.connect(_smooth_scroll_to_boss)
	header_row.add_child(_jump_boss_button)
	header_row.move_child(_jump_boss_button, close_map_button.get_index())

	_jump_me_button = Button.new()
	_jump_me_button.name = "JumpMeButton"
	_jump_me_button.custom_minimum_size = Vector2(44, 44)
	_jump_me_button.text = ""
	_jump_me_button.icon = load("res://assets/sprites/ui/icon_swords.png") as Texture2D if ResourceLoader.exists("res://assets/sprites/ui/icon_swords.png") else UIDesignSystem.get_ui_icon(&"normal")
	_jump_me_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_jump_me_button.tooltip_text = "Locate your current position"
	UIDesignSystem.style_icon_button(_jump_me_button, &"gold")
	UIDesignSystem.attach_press_feedback(_jump_me_button)
	_jump_me_button.pressed.connect(func() -> void: _smooth_scroll_to_current_row())
	header_row.add_child(_jump_me_button)
	header_row.move_child(_jump_me_button, close_map_button.get_index())

	_legend_toggle_button = Button.new()
	_legend_toggle_button.name = "LegendToggleButton"
	_legend_toggle_button.custom_minimum_size = Vector2(44, 44)
	_legend_toggle_button.text = ""
	_legend_toggle_button.icon = load("res://assets/sprites/ui/icon_book.png") as Texture2D if ResourceLoader.exists("res://assets/sprites/ui/icon_book.png") else UIDesignSystem.get_ui_icon(&"prism")
	_legend_toggle_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legend_toggle_button.tooltip_text = "Show / Hide map icon legend"
	UIDesignSystem.style_icon_button(_legend_toggle_button, &"stone")
	UIDesignSystem.attach_press_feedback(_legend_toggle_button)
	_legend_toggle_button.pressed.connect(func() -> void:
		if _legend_row != null:
			_legend_row.visible = not _legend_row.visible
			UIDesignSystem.style_icon_button(_legend_toggle_button, &"gold" if _legend_row.visible else &"stone")
	)
	header_row.add_child(_legend_toggle_button)
	header_row.move_child(_legend_toggle_button, close_map_button.get_index())


func _on_preview_enter_requested(n: DungeonMapNode) -> void:
	if n == null:
		return
	if DisplayServer.get_name() == "headless" or UIMotion.reduced_motion or _hero_marker == null or not _node_centers.has(n.node_id) or not is_inside_tree():
		visible = false
		encounter_entered.emit(n)
		return
	if encounter_preview != null:
		encounter_preview.visible = false
	var start_pos := _hero_marker.position
	var target_pos: Vector2 = (_node_centers[n.node_id] as Vector2) - Vector2(12.0, 34.0)
	var mid_pos := (start_pos + target_pos) * 0.5 + Vector2(0.0, -14.0)
	if _hero_bob_tween != null and _hero_bob_tween.is_valid():
		_hero_bob_tween.kill()
	var hop := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(_hero_marker, "position", mid_pos, 0.12)
	hop.tween_property(_hero_marker, "position", target_pos, 0.12).set_ease(Tween.EASE_IN)
	hop.tween_callback(func() -> void: _spawn_landing_dust(_node_centers[n.node_id] as Vector2))
	hop.tween_interval(0.08)
	hop.tween_callback(func() -> void:
		visible = false
		encounter_entered.emit(n)
	)


func _spawn_landing_dust(center: Vector2) -> void:
	if map_canvas == null or UIMotion.reduced_motion:
		return
	for i in range(6):
		var puff := ColorRect.new()
		puff.mouse_filter = Control.MOUSE_FILTER_IGNORE
		puff.size = Vector2(3, 3)
		puff.color = UIPalette.PARCHMENT_LIGHT
		puff.position = center + Vector2(randf_range(-4.0, 4.0), 6.0)
		map_canvas.add_child(puff)
		var dir := Vector2(cos(float(i) * PI / 3.0), sin(float(i) * PI / 3.0) * 0.45)
		var tw := puff.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(puff, "position", puff.position + dir * 16.0, 0.22)
		tw.parallel().tween_property(puff, "modulate:a", 0.0, 0.22)
		tw.tween_callback(puff.queue_free)


func _build_icon_legend() -> void:
	if legend_label == null or legend_label.get_parent() == null:
		return
	var parent_vbox := legend_label.get_parent()
	var row := HFlowContainer.new()
	row.name = "MapIconLegend"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 2)
	var entries := [
		["res://assets/sprites/map/nodes/landmark_combat.png", "Fight"],
		["res://assets/sprites/map/nodes/landmark_elite.png", "Elite"],
		["res://assets/sprites/map/nodes/landmark_treasure.png", "Loot"],
		["res://assets/sprites/map/nodes/landmark_merchant.png", "Shop"],
		["res://assets/sprites/map/nodes/landmark_rest.png", "Rest"],
		["res://assets/sprites/map/nodes/landmark_mystery.png", "?"],
		["res://assets/sprites/map/nodes/landmark_boss.png", "Boss"],
	]
	for e in entries:
		var item_box := HBoxContainer.new()
		item_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_box.add_theme_constant_override("separation", 3)
		var ic := TextureRect.new()
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.custom_minimum_size = Vector2(16, 16)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.texture = load(String(e[0])) as Texture2D if ResourceLoader.exists(String(e[0])) else UIDesignSystem.get_ui_icon(&"normal")
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		item_box.add_child(ic)
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
		lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		lbl.text = String(e[1])
		item_box.add_child(lbl)
		row.add_child(item_box)
	parent_vbox.add_child(row)
	parent_vbox.move_child(row, legend_label.get_index() + 1)
	_legend_row = row
	_legend_row.visible = false


func _gui_input(event: InputEvent) -> void:
	if not visible or not close_map_button.visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if map_card != null and not map_card.get_global_rect().has_point(event.global_position):
			close_map()
			accept_event()


func open_map(map_data: DungeonMapData, selectable: bool = true, show_close: bool = true) -> void:
	current_map = map_data
	allow_node_selection = selectable
	close_map_button.visible = show_close
	if encounter_preview != null:
		encounter_preview.visible = false
	_rebuild_visuals()
	visible = true
	UIMotion.pop_in(map_card)
	call_deferred("_scroll_to_current_row")


func close_map() -> void:
	if _hero_bob_tween != null and _hero_bob_tween.is_valid():
		_hero_bob_tween.kill()
		_hero_bob_tween = null
	if not visible:
		return
	visible = false
	closed.emit()


func refresh_map(map_data: DungeonMapData, selectable: bool = true) -> void:
	current_map = map_data
	allow_node_selection = selectable
	_rebuild_visuals()


func set_hero_class(class_id: String) -> void:
	if not class_id.is_empty():
		hero_class_id = class_id


func _on_map_scroll_gui_input(event: InputEvent) -> void:
	if map_scroll == null or current_map == null or not current_map.is_radial:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pan_dragging = event.pressed
		_pan_last_pos = event.position
	elif event is InputEventMouseMotion and _pan_dragging:
		var delta: Vector2 = event.position - _pan_last_pos
		_pan_last_pos = event.position
		map_scroll.scroll_horizontal = maxi(0, map_scroll.scroll_horizontal - roundi(delta.x))
		map_scroll.scroll_vertical = maxi(0, map_scroll.scroll_vertical - roundi(delta.y))
	elif event is InputEventScreenDrag:
		map_scroll.scroll_horizontal = maxi(0, map_scroll.scroll_horizontal - roundi(event.relative.x))
		map_scroll.scroll_vertical = maxi(0, map_scroll.scroll_vertical - roundi(event.relative.y))


func set_fog_modifiers(extra_rows: int = 0, reveal_all: bool = false) -> void:
	bonus_reveal_rows = maxi(0, extra_rows)
	floor_fully_revealed = reveal_all


func get_effective_reveal_radius() -> int:
	return maxi(0, reveal_radius + bonus_reveal_rows)


func _find_node_row(node_id: String) -> int:
	if current_map == null or node_id.is_empty():
		return 0
	for r in range(current_map.rows.size()):
		var row_ids: Array = current_map.rows[r]
		if row_ids.has(node_id):
			return r
	var n := current_map.get_node(node_id)
	return n.row if n != null else 0


func is_node_revealed(node: DungeonMapNode) -> bool:
	if node == null or current_map == null:
		return false
	if floor_fully_revealed:
		return true
	if node.node_id == current_map.current_node_id:
		return true
	if current_map.visited_node_ids.has(node.node_id):
		return true
	if current_map.is_radial:
		# Radial exploration: Boss is NEVER spoiled in fog; only scouted rooms within hop range are revealed!
		var eff := get_effective_reveal_radius()
		var radial_hops := 0 if eff <= 0 else maxi(1, eff - 1)
		return current_map.get_min_hops_from_visited(node.node_id) <= radial_hops
	if node.encounter_type == EncounterNodeData.EncounterType.BOSS:
		return true
	var cur_row := _find_node_row(current_map.current_node_id)
	var node_row := _find_node_row(node.node_id)
	return node_row <= cur_row + get_effective_reveal_radius()


func _rebuild_visuals() -> void:
	for nid in node_views.keys():
		var v: Control = node_views[nid]
		if is_instance_valid(v):
			v.queue_free()
	node_views.clear()
	_node_centers.clear()

	if current_map == null:
		return

	var had_prev_fog := (_last_fog_floor == current_map.floor_number and not _last_revealed_ids.is_empty())
	if _last_fog_floor != current_map.floor_number:
		_last_revealed_ids.clear()
		_last_fog_floor = current_map.floor_number

	if current_map.is_side_area:
		var sname := current_map.side_area_title if not current_map.side_area_title.is_empty() else "Hidden Vault"
		floor_title_label.text = "F%d Side Area: %s" % [current_map.floor_number, sname]
	else:
		floor_title_label.text = BiomeCatalog.format_floor_header(current_map.floor_number, run_seed)
	floor_title_label.tooltip_text = floor_title_label.text

	if _jump_boss_button != null:
		_jump_boss_button.visible = not current_map.is_radial
	if legend_label != null:
		legend_label.text = (
			"Drag to explore the dungeon. Hunt the hidden Boss!"
			if current_map.is_radial
			else "Tap a glowing NEXT node to inspect & enter."
		)

	var radial_dim := DungeonMapManager.get_radial_canvas_size(maxi(1, current_map.rows.size() - 1))
	var canvas_sz := Vector2(radial_dim, radial_dim) if current_map.is_radial else Vector2(
		CANVAS_WIDTH,
		TOP_PAD + BOTTOM_PAD + float(maxi(1, current_map.total_rows - 1)) * ROW_SPACING
	)
	if map_scroll != null:
		map_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if current_map.is_radial else ScrollContainer.SCROLL_MODE_DISABLED
	map_canvas.custom_minimum_size = canvas_sz
	map_canvas.size = canvas_sz
	_path_layer.custom_minimum_size = canvas_sz

	var revealed_map: Dictionary = {}
	for nid_key in current_map.nodes.keys():
		var mnode: DungeonMapNode = current_map.nodes[nid_key]
		revealed_map[String(nid_key)] = is_node_revealed(mnode)

	for r in range(current_map.rows.size()):
		var row_ids: Array = current_map.rows[r]
		var count := row_ids.size()
		var y_pos := TOP_PAD + float(current_map.total_rows - 1 - r) * ROW_SPACING

		for idx in range(count):
			var nid := String(row_ids[idx])
			var node := current_map.get_node(nid)
			if node == null:
				continue
			var center: Vector2
			if current_map.is_radial and node.map_pos != Vector2.ZERO:
				center = node.map_pos
			else:
				var x_frac := 0.5 if count == 1 else (0.18 + 0.64 * (float(idx) / float(count - 1)))
				var wind := 10.0 if (r % 2 == 1 and count < 3) else (-8.0 if (r % 2 == 0 and count == 2) else 0.0)
				center = Vector2(floorf(CANVAS_WIDTH * x_frac + wind), y_pos)
			_node_centers[nid] = center

			var is_rev := bool(revealed_map.get(nid, false))
			var view := MAP_NODE_SCENE.instantiate() as MapNodeView
			map_canvas.add_child(view)
			view.bind_node(node, allow_node_selection, is_rev)
			view.position = center - view.size * 0.5
			if had_prev_fog and is_rev and not bool(_last_revealed_ids.get(nid, false)) and not UIMotion.reduced_motion and DisplayServer.get_name() != "headless" and is_inside_tree():
				var target_alpha := view.modulate.a
				view.modulate.a = 0.0
				var rev_tw := view.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				rev_tw.tween_property(view, "modulate:a", target_alpha, 0.25)
			view.node_clicked.connect(func(clicked: DungeonMapNode) -> void:
				_selected_preview_id = clicked.node_id
				if _path_layer is _MapPathCanvas:
					(_path_layer as _MapPathCanvas).set_selected_node(_selected_preview_id)
				node_selected.emit(clicked)
				if encounter_preview != null:
					var can_go := allow_node_selection and clicked.is_selectable()
					var clicked_rev := is_node_revealed(clicked)
					var reason := ""
					if not can_go:
						if not allow_node_selection:
							reason = "Finish Battle First"
						elif clicked.state == DungeonMapNode.NodeState.COMPLETED:
							reason = "Already Cleared"
						elif clicked.state == DungeonMapNode.NodeState.CURRENT:
							reason = "Current Location"
						else:
							reason = "Too Far Away"
					encounter_preview.show_node(clicked, can_go, clicked_rev, reason)
			)
			node_views[nid] = view

	_last_revealed_ids = revealed_map.duplicate()
	(_path_layer as _MapPathCanvas).set_graph(current_map, _node_centers, revealed_map, floor_fully_revealed)
	_place_hero_marker()
	_update_warcraft_fog_overlay(canvas_sz, revealed_map)


func _update_warcraft_fog_overlay(canvas_sz: Vector2, revealed_map: Dictionary) -> void:
	if map_canvas == null or current_map == null:
		return
	if _fog_overlay == null or not is_instance_valid(_fog_overlay):
		_fog_overlay = TextureRect.new()
		_fog_overlay.name = "WarcraftFogOverlay"
		_fog_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fog_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_fog_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_fog_overlay.stretch_mode = TextureRect.STRETCH_SCALE
		_fog_overlay.z_index = 0
		var sh := load("res://resources/shaders/map_fog_of_war.gdshader") as Shader
		if sh != null:
			_fog_shader_mat = ShaderMaterial.new()
			_fog_shader_mat.shader = sh
			_fog_overlay.material = _fog_shader_mat
		map_canvas.add_child(_fog_overlay)
	else:
		map_canvas.move_child(_fog_overlay, map_canvas.get_child_count() - 1)

	_fog_overlay.position = Vector2(6.0, 6.0)
	_fog_overlay.size = Vector2(maxf(8.0, canvas_sz.x - 12.0), maxf(8.0, canvas_sz.y - 12.0))
	if floor_fully_revealed:
		_fog_overlay.visible = false
		return
	_fog_overlay.visible = true

	# Collect Warcraft 3-state circular vision emitters:
	# - Active Vision (R): Hero current room (large radius) + reachable/revealed NEXT rooms (medium radius)
	# - Explored Twilight (G): Previously visited rooms (medium-large radius)
	var active_discs: Array[Vector3] = [] # (x, y, radius)
	var explored_discs: Array[Vector3] = []

	var cur_id := current_map.current_node_id
	if not cur_id.is_empty() and _node_centers.has(cur_id):
		var cp: Vector2 = _node_centers[cur_id]
		active_discs.append(Vector3(cp.x, cp.y, 94.0))
		explored_discs.append(Vector3(cp.x, cp.y, 102.0))

	for nid_key in current_map.nodes.keys():
		var sid := String(nid_key)
		if not _node_centers.has(sid):
			continue
		var node: DungeonMapNode = current_map.nodes[nid_key]
		var pos: Vector2 = _node_centers[sid]
		var is_rev := bool(revealed_map.get(sid, false))
		var is_vis := current_map.visited_node_ids.has(sid)
		if is_vis:
			explored_discs.append(Vector3(pos.x, pos.y, 74.0))
		if is_rev and sid != cur_id:
			if node != null and node.is_selectable():
				active_discs.append(Vector3(pos.x, pos.y, 52.0))
				explored_discs.append(Vector3(pos.x, pos.y, 60.0))
			elif not is_vis:
				active_discs.append(Vector3(pos.x, pos.y, 44.0))
				explored_discs.append(Vector3(pos.x, pos.y, 50.0))

	# Build compact RG8 vision mask at 1/4 resolution (~160x160 -> <3ms CPU)
	var step := 4.0
	var mw := maxi(8, ceili(_fog_overlay.size.x / step))
	var mh := maxi(8, ceili(_fog_overlay.size.y / step))
	var img := Image.create_empty(mw, mh, false, Image.FORMAT_RG8)
	var fade_w := 26.0
	for py in range(mh):
		var wy := 6.0 + (float(py) + 0.5) * step
		for px in range(mw):
			var wx := 6.0 + (float(px) + 0.5) * step
			var vis_v := 0.0
			for ad in active_discs:
				var d := Vector2(wx - ad.x, wy - ad.y).length()
				if d < ad.z:
					var t := clampf((ad.z - d) / fade_w, 0.0, 1.0)
					if t > vis_v:
						vis_v = t
			var exp_v := vis_v
			for ed in explored_discs:
				var d2 := Vector2(wx - ed.x, wy - ed.y).length()
				if d2 < ed.z:
					var t2 := clampf((ed.z - d2) / fade_w, 0.0, 1.0)
					if t2 > exp_v:
						exp_v = t2
			img.set_pixel(px, py, Color(vis_v, exp_v, 0.0, 1.0))

	_fog_overlay.texture = ImageTexture.create_from_image(img)
	if _fog_shader_mat != null:
		_fog_shader_mat.set_shader_parameter("map_pixel_size", _fog_overlay.size)
		_fog_shader_mat.set_shader_parameter("reduced_motion", 1.0 if UIMotion.reduced_motion else 0.0)


func _place_hero_marker() -> void:
	if _hero_bob_tween != null and _hero_bob_tween.is_valid():
		_hero_bob_tween.kill()
		_hero_bob_tween = null
	if _hero_marker != null and is_instance_valid(_hero_marker):
		_hero_marker.queue_free()
		_hero_marker = null
	if current_map == null or not _node_centers.has(current_map.current_node_id):
		return
	var cur_pos: Vector2 = _node_centers[current_map.current_node_id]
	_hero_marker = TextureRect.new()
	_hero_marker.name = "HeroMapToken"
	_hero_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_marker.custom_minimum_size = Vector2(32, 32)
	_hero_marker.size = Vector2(32, 32)
	_hero_marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hero_marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var p_tex := HeroClassData.get_portrait_texture(hero_class_id)
	if p_tex == null:
		p_tex = load("res://assets/sprites/characters/player_knight.png") as Texture2D
	_hero_marker.texture = p_tex
	var base_pos := cur_pos - Vector2(16.0, 14.0)
	_hero_marker.position = base_pos
	map_canvas.add_child(_hero_marker)
	if is_inside_tree() and not UIMotion.reduced_motion:
		_hero_bob_tween = _hero_marker.create_tween().set_loops()
		_hero_bob_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_hero_bob_tween.tween_property(_hero_marker, "position:y", base_pos.y - 2.0, 0.55)
		_hero_bob_tween.tween_property(_hero_marker, "position:y", base_pos.y, 0.55)


func _scroll_to_current_row() -> void:
	if current_map == null or not _node_centers.has(current_map.current_node_id):
		return
	var cur_pos: Vector2 = _node_centers[current_map.current_node_id]
	if current_map.is_radial:
		map_scroll.scroll_horizontal = int(maxf(0.0, cur_pos.x - map_scroll.size.x * 0.5))
		map_scroll.scroll_vertical = int(maxf(0.0, cur_pos.y - map_scroll.size.y * 0.5))
	else:
		var target_scroll := int(maxf(0.0, cur_pos.y - map_scroll.size.y * 0.62))
		map_scroll.scroll_vertical = target_scroll


func _smooth_scroll_to_current_row() -> void:
	if current_map == null or not _node_centers.has(current_map.current_node_id):
		return
	var cur_pos: Vector2 = _node_centers[current_map.current_node_id]
	if current_map.is_radial:
		var tx := int(maxf(0.0, cur_pos.x - map_scroll.size.x * 0.5))
		var ty := int(maxf(0.0, cur_pos.y - map_scroll.size.y * 0.5))
		if not is_inside_tree():
			map_scroll.scroll_horizontal = tx
			map_scroll.scroll_vertical = ty
			return
		if _scroll_tween != null and _scroll_tween.is_valid():
			_scroll_tween.kill()
		_scroll_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_scroll_tween.tween_property(map_scroll, "scroll_horizontal", tx, 0.28)
		_scroll_tween.parallel().tween_property(map_scroll, "scroll_vertical", ty, 0.28)
		return
	var target_scroll := int(maxf(0.0, cur_pos.y - map_scroll.size.y * 0.62))
	_tween_scroll_to(target_scroll)


func _smooth_scroll_to_boss() -> void:
	_tween_scroll_to(0)


func _tween_scroll_to(target_y: int) -> void:
	if not is_inside_tree():
		map_scroll.scroll_vertical = target_y
		return
	if _scroll_tween != null and _scroll_tween.is_valid():
		_scroll_tween.kill()
	_scroll_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_scroll_tween.tween_property(map_scroll, "scroll_vertical", target_y, 0.28)


class _MapPathCanvas extends Control:
	const REDRAW_INTERVAL := 1.0 / 15.0  # Throttle parchment redraws to 15 Hz (P3-3)
	var _map: DungeonMapData = null
	var _centers: Dictionary = {}
	var _revealed: Dictionary = {}
	var _floor_revealed: bool = false
	var _selected_id: String = ""
	var _anim_phase: float = 0.0
	var _redraw_accum: float = 0.0
	var _landmark_rng := RandomNumberGenerator.new()

	func _process(delta: float) -> void:
		if UIMotion.reduced_motion:
			return
		if is_visible_in_tree() and _map != null:
			_anim_phase = fmod(_anim_phase + delta * 1.4, 1.0)
			_redraw_accum += delta
			if _redraw_accum >= REDRAW_INTERVAL:
				_redraw_accum = 0.0
				queue_redraw()

	func set_graph(m: DungeonMapData, c: Dictionary, revealed_map: Dictionary = {}, floor_revealed: bool = false) -> void:
		_map = m
		_centers = c
		_revealed = revealed_map
		_floor_revealed = floor_revealed
		queue_redraw()

	func set_selected_node(nid: String) -> void:
		_selected_id = nid
		queue_redraw()

	const FLOOR_PARCHMENT_THEMES := [
		# Floor 1: Ochre Badlands (warm sunlit desert sandstone parchment)
		{
			"bg": Color("#543A26"), "inner": Color("#DEC89A"), "frame": Color("#6E5233"),
			"landmark": Color("#A88B5E"), "landmark_hi": Color("#C9AE7E"),
			"fog_deep": Color("#3E2E20", 0.46), "fog_mid": Color("#6E573E", 0.40), "fog_wisp": Color("#B8A27E", 0.36),
		},
		# Floor 2: Sunken Crypt (weathered ash-grey crypt vellum + slate-violet fog)
		{
			"bg": Color("#3A3542"), "inner": Color("#B8B2AA"), "frame": Color("#4E4759"),
			"landmark": Color("#7A7384"), "landmark_hi": Color("#9E96AA"),
			"fog_deep": Color("#282136", 0.50), "fog_mid": Color("#4D4261", 0.42), "fog_wisp": Color("#8B80A0", 0.36),
		},
		# Floor 3: Frost Citadel (pale glacial ice-parchment + cold frost mist)
		{
			"bg": Color("#2E465C"), "inner": Color("#C2D4E2"), "frame": Color("#466580"),
			"landmark": Color("#7FA0BA"), "landmark_hi": Color("#B0D0E8"),
			"fog_deep": Color("#1E3347", 0.46), "fog_mid": Color("#4B6E8C", 0.40), "fog_wisp": Color("#9EC2DB", 0.38),
		},
		# Floor 4: Gilded Reliquary (rich royal antique-gold parchment + dark amber-velvet fog)
		{
			"bg": Color("#5E431E"), "inner": Color("#E4CA88"), "frame": Color("#8C6426"),
			"landmark": Color("#B89144"), "landmark_hi": Color("#E6C26E"),
			"fog_deep": Color("#3B2814", 0.48), "fog_mid": Color("#735326", 0.40), "fog_wisp": Color("#C9A662", 0.36),
		},
		# Floor 5: Abyssal Rift (charred obsidian-tinted eldritch scroll + deep void mist)
		{
			"bg": Color("#2E203B"), "inner": Color("#9684A3"), "frame": Color("#543A6B"),
			"landmark": Color("#69527A"), "landmark_hi": Color("#9B7CB5"),
			"fog_deep": Color("#1A1026", 0.54), "fog_mid": Color("#422B59", 0.44), "fog_wisp": Color("#7F629C", 0.38),
		},
	]

	const TERRAIN_PATHS := [
		"res://assets/sprites/map/terrain/f1_badlands.png",
		"res://assets/sprites/map/terrain/f2_crypt.png",
		"res://assets/sprites/map/terrain/f3_frost.png",
		"res://assets/sprites/map/terrain/f4_vault.png",
		"res://assets/sprites/map/terrain/f5_abyss.png",
	]
	var _terrain_cache: Dictionary = {}

	func _get_terrain_tex(floor_idx: int) -> Texture2D:
		var idx := clampi(floor_idx, 0, TERRAIN_PATHS.size() - 1)
		var p: String = TERRAIN_PATHS[idx]
		if _terrain_cache.has(p):
			return _terrain_cache[p] as Texture2D
		var tex := load(p) as Texture2D if ResourceLoader.exists(p) else null
		_terrain_cache[p] = tex
		return tex

	func _draw() -> void:
		var floor_idx := maxi(0, (_map.floor_number if _map != null else 1) - 1) % FLOOR_PARCHMENT_THEMES.size()
		var is_parchment := _map != null and _map.is_radial
		# 1. Floor-specific 16-bit seamless RPG overworld terrain (replaces flat tan grid!)
		var pal: Dictionary = UIPalette.MAP_BIOME_PALETTES[floor_idx % UIPalette.MAP_BIOME_PALETTES.size()]
		var ftheme: Dictionary = FLOOR_PARCHMENT_THEMES[floor_idx]
		var bg_col: Color = (ftheme["bg"] as Color) if is_parchment else (pal["bg"] as Color)
		var inner_col: Color = (ftheme["inner"] as Color) if is_parchment else (pal["inner"] as Color)
		var frame_col: Color = (ftheme["frame"] as Color) if is_parchment else (pal["frame"] as Color)
		var landmark_col: Color = (ftheme["landmark"] as Color) if is_parchment else (pal["landmark"] as Color)
		var landmark_hi: Color = (ftheme["landmark_hi"] as Color) if is_parchment else (pal["landmark_hi"] as Color)

		draw_rect(Rect2(Vector2.ZERO, size), bg_col, true)
		var terrain_tex := _get_terrain_tex(floor_idx)
		if terrain_tex != null:
			draw_texture_rect(terrain_tex, Rect2(Vector2(6, 6), size - Vector2(12, 12)), true)
		else:
			draw_rect(Rect2(Vector2(6, 6), size - Vector2(12, 12)), inner_col, true)

		# Decorative pixel landmarks (radial 360-degree pixel cartography anchored to actual Ring 0 node!)
		_landmark_rng.seed = 9001 + (_map.floor_number if _map != null else 1) * 77
		if _map != null and _map.is_radial:
			var center := size * 0.5
			if not _map.rows.is_empty() and not (_map.rows[0] as Array).is_empty():
				var root_id := String((_map.rows[0] as Array)[0])
				if _centers.has(root_id):
					center = _centers[root_id]
			var ring_cnt := maxi(1, _map.rows.size() - 1)
			# Pixelated cardinal crosshairs radiating from starting shrine
			var max_r_px := DungeonMapManager.RADIAL_BASE_RADIUS + float(ring_cnt - 1) * DungeonMapManager.RADIAL_RING_STEP
			var axis_col := Color(frame_col.r, frame_col.g, frame_col.b, 0.14)
			var ax_step := 44.0
			while ax_step <= max_r_px + 12.0:
				draw_rect(Rect2(Vector2(floorf(center.x - 1.0), floorf(center.y - ax_step)), Vector2(2, 4)), axis_col, true)
				draw_rect(Rect2(Vector2(floorf(center.x - 1.0), floorf(center.y + ax_step)), Vector2(2, 4)), axis_col, true)
				draw_rect(Rect2(Vector2(floorf(center.x - ax_step), floorf(center.y - 1.0)), Vector2(4, 2)), axis_col, true)
				draw_rect(Rect2(Vector2(floorf(center.x + ax_step), floorf(center.y - 1.0)), Vector2(4, 2)), axis_col, true)
				ax_step += 12.0
			# Subtle weathered sepia-ink concentric ring tracks (non-distracting behind circular medallions)
			for r_i in range(ring_cnt):
				var r_px := DungeonMapManager.RADIAL_BASE_RADIUS + float(r_i) * DungeonMapManager.RADIAL_RING_STEP
				var ring_alpha := 0.22 if (r_i % 2 == 0) else 0.14
				_draw_pixel_ring(center, r_px, Color(frame_col.r, frame_col.g, frame_col.b, ring_alpha), 2.0, 3)
				# Subtle cardinal pixel studs on each ring
				for card_i in range(8):
					var cang := float(card_i) * (TAU / 8.0)
					var cp := Vector2(floorf(center.x + cos(cang) * r_px), floorf(center.y + sin(cang) * r_px))
					draw_rect(Rect2(cp - Vector2(1, 1), Vector2(3, 3)), Color(landmark_hi.r, landmark_hi.g, landmark_hi.b, 0.32), true)
			# Scattered handcrafted pixel-art biome landmarks & terrain patches (placed clear of node medallions)
			var max_lrad := max_r_px + 28.0
			for _k in range(34 + ring_cnt * 10):
				var lang := _landmark_rng.randf() * TAU
				var lrad := _landmark_rng.randf_range(46.0, max_lrad)
				var lpos := Vector2(floorf(center.x + cos(lang) * lrad), floorf(center.y + sin(lang) * lrad))
				if lpos.x > 22.0 and lpos.x < size.x - 22.0 and lpos.y > 22.0 and lpos.y < size.y - 22.0 and _is_clear_of_nodes(lpos, 38.0):
					_draw_biome_landmark(lpos, floor_idx, landmark_col, landmark_hi, _landmark_rng.randi_range(0, 4))
		else:
			var ly := 64.0
			while ly < size.y - 54.0:
				var side_x := 24.0 if _landmark_rng.randf() < 0.5 else (size.x - 28.0)
				var lpos := Vector2(side_x, ly)
				if _is_clear_of_nodes(lpos, 38.0):
					_draw_biome_landmark(lpos, floor_idx, landmark_col, landmark_hi, _landmark_rng.randi_range(0, 4))
				ly += 48.0

		# R5: Five inset warm-sepia parchment vignette bands toward map edges
		var vig_rgb := Color("#5A3E24") if is_parchment else Color(0.04, 0.03, 0.07)
		for band_i in range(5):
			var inset := 6.0 + float(band_i) * 4.0
			var band_alpha := 0.24 - float(band_i) * 0.045
			if band_alpha > 0.0 and size.x > inset * 2.0 and size.y > inset * 2.0:
				draw_rect(Rect2(Vector2(inset, inset), size - Vector2(inset * 2.0, inset * 2.0)), Color(vig_rgb.r, vig_rgb.g, vig_rgb.b, band_alpha), false, 4.0)

		# Ornate double pixel map border + corner gold rivets
		draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), frame_col, false, 2.0)
		draw_rect(Rect2(Vector2(7, 7), size - Vector2(14, 14)), Color(frame_col, 0.55), false, 1.0)
		for corner in [Vector2(7, 7), Vector2(size.x - 7, 7), Vector2(7, size.y - 7), Vector2(size.x - 7, size.y - 7)]:
			draw_rect(Rect2(corner - Vector2(2, 2), Vector2(4, 4)), Color("#C9943A"), true)

		# Vintage pixel compass rose in bottom-right corner
		_draw_compass_rose(Vector2(size.x - 28, size.y - 28), frame_col)

		if _map == null:
			return

		# 2. Boss Summit Crimson-Gold Pixel Rune Halo behind the Boss node (ONLY when revealed - never spoil hidden Boss!)
		for nid_boss in _map.nodes.keys():
			var bnode: DungeonMapNode = _map.nodes[nid_boss]
			if bnode != null and bnode.encounter_type == EncounterNodeData.EncounterType.BOSS:
				var boss_id := String(nid_boss)
				if bool(_revealed.get(boss_id, false)) and _centers.has(boss_id):
					var bc: Vector2 = _centers[boss_id]
					var pulse := 0.78 + 0.22 * sin(_anim_phase * TAU)
					_draw_pixel_ring(bc, 36.0, Color(0.88, 0.24, 0.28, 0.55 * pulse), 3.0, 2)
					_draw_pixel_orbit_sparks(bc, 42.0, 8, _anim_phase, Color(0.98, 0.74, 0.28, 0.75 * pulse), 3.0)
				break

		# 2b. Pixelated golden rune ring behind current hero node for instant readability.
		if not _map.current_node_id.is_empty() and _centers.has(_map.current_node_id):
			var hc: Vector2 = _centers[_map.current_node_id]
			var hpulse := 0.75 + 0.25 * sin(_anim_phase * TAU)
			_draw_pixel_orbit_sparks(hc + Vector2(0.0, -22.0), 19.0, 6, _anim_phase, Color(1.0, 0.88, 0.46, 0.65 * hpulse), 2.0)

		# 3. Pixel stepping-stone trails + animated marching gold light pulses (Fog-aware, deduplicated undirected edges)
		var unique_edges: Dictionary = {}
		for nid in _map.nodes.keys():
			var parent_node: DungeonMapNode = _map.nodes[nid]
			if not _centers.has(nid):
				continue
			var s_nid := String(nid)
			var parent_rev := bool(_revealed.get(s_nid, true))
			for child_id in parent_node.next_node_ids:
				var s_cid := String(child_id)
				if not _centers.has(s_cid):
					continue
				var child_rev := bool(_revealed.get(s_cid, true))
				var child_node := _map.get_node(s_cid)
				var is_visited_edge: bool = _map.visited_node_ids.has(s_nid) and _map.visited_node_ids.has(s_cid)
				var is_available_edge: bool = (s_nid == _map.current_node_id) and child_node != null and child_node.is_selectable()
				if not (parent_rev and child_rev) and not is_available_edge:
					continue
				var ekey := (s_nid + "|" + s_cid) if s_nid < s_cid else (s_cid + "|" + s_nid)
				var is_selected_edge: bool = (s_cid == _selected_id) or (s_nid == _selected_id)
				var prio := 3 if is_available_edge else (2 if is_visited_edge else (1 if is_selected_edge else 0))
				if not unique_edges.has(ekey) or prio > int(unique_edges[ekey]["prio"]):
					unique_edges[ekey] = {
						"a": s_nid,
						"b": s_cid,
						"visited": is_visited_edge,
						"avail": is_available_edge,
						"selected": is_selected_edge,
						"partial_fog": not (parent_rev and child_rev),
						"prio": prio,
					}
		for ed in unique_edges.values():
			var p0: Vector2 = _centers[String(ed["a"])]
			var p1: Vector2 = _centers[String(ed["b"])]
			var col := Color("#D8B866", 0.74) if is_parchment else Color("#C8A85A", 0.72)
			var dot_sz := 3.0
			if bool(ed["visited"]):
				col = Color("#E6BA52", 0.90) if is_parchment else Color("#F2C45A", 0.88)
			elif bool(ed["avail"]):
				col = Color("#FFD966", 1.0)
			elif bool(ed["selected"]):
				col = Color("#FFE27A", 0.96)
			if bool(ed["partial_fog"]):
				col.a *= 0.45
			_draw_curved_pixel_trail(p0, p1, col, dot_sz, bool(ed["avail"]) and not bool(ed["partial_fog"]))

		# 4. Area-wide Warcraft Circular Bayer-Dithered Fog of War is rendered by WarcraftFogOverlay (z=20)
		# above terrain, landmarks, trails, and unrevealed nodes.

		# 5. Lively ambient biome pixel motes + animated Campfire embers & Treasure sparkles!
		_draw_ambient_pixel_motes(floor_idx)
		if not UIMotion.reduced_motion:
			for nid_life in _map.nodes.keys():
				if not bool(_revealed.get(String(nid_life), false)) or not _centers.has(nid_life):
					continue
				var ln: DungeonMapNode = _map.nodes[nid_life]
				var lc: Vector2 = _centers[nid_life]
				if ln.encounter_type == EncounterNodeData.EncounterType.REST:
					# Rising warm orange campfire embers
					for e_i in range(2):
						var ef := fmod(_anim_phase + float(e_i) * 0.5, 1.0)
						var ex := floorf(lc.x + sin((_anim_phase + float(e_i)) * TAU) * 5.0)
						var ey := floorf(lc.y - 14.0 - ef * 14.0)
						draw_rect(Rect2(ex, ey, 2.0, 2.0), Color(1.0, 0.65, 0.20, 0.85 * (1.0 - ef)), true)
				elif ln.encounter_type == EncounterNodeData.EncounterType.TREASURE and ln.state != DungeonMapNode.NodeState.COMPLETED:
					# Periodic golden glint star on Treasure medallion
					if int(floorf(_anim_phase * 4.0 + lc.x)) % 2 == 0:
						draw_rect(Rect2(floorf(lc.x + 12.0), floorf(lc.y - 16.0), 2.0, 6.0), Color("#FFF4B8", 0.85), true)
						draw_rect(Rect2(floorf(lc.x + 10.0), floorf(lc.y - 14.0), 6.0, 2.0), Color("#FFF4B8", 0.85), true)

		# R1: Selected node golden pixel corner brackets (larger frame ONLY for revealed Boss tiles)
		if not _selected_id.is_empty() and _centers.has(_selected_id):
			var sc: Vector2 = _centers[_selected_id]
			var sel_node := _map.get_node(_selected_id)
			var is_boss_sel := sel_node != null and sel_node.encounter_type == EncounterNodeData.EncounterType.BOSS and bool(_revealed.get(_selected_id, false))
			var expand := 0.0 if UIMotion.reduced_motion else floorf(2.0 * sin(_anim_phase * TAU))
			var rx := (34.0 if is_boss_sel else 29.0) + expand
			var ry := (32.0 if is_boss_sel else 28.0) + expand
			_draw_corner_brackets(sc, rx, ry, 10.0 if is_boss_sel else 9.0, Color("#FFD98A", 0.95))

	func _draw_pixel_ring(center: Vector2, radius: float, col: Color, px_sz: float, dash_mod: int = 2) -> void:
		var circ := TAU * radius
		var count := maxi(24, int(circ / (px_sz * 3.0)))
		for i in range(count):
			if dash_mod > 1 and (i % dash_mod) != 0:
				continue
			var ang := TAU * float(i) / float(count)
			var x := floorf((center.x + cos(ang) * radius) / px_sz) * px_sz
			var y := floorf((center.y + sin(ang) * radius) / px_sz) * px_sz
			draw_rect(Rect2(Vector2(x, y), Vector2(px_sz, px_sz)), col, true)

	func _draw_pixel_orbit_sparks(center: Vector2, radius: float, spark_count: int, phase: float, col: Color, px_sz: float) -> void:
		for i in range(spark_count):
			var ang := phase * TAU + TAU * float(i) / float(spark_count)
			var sx := floorf((center.x + cos(ang) * radius) / 2.0) * 2.0
			var sy := floorf((center.y + sin(ang) * radius) / 2.0) * 2.0
			draw_rect(Rect2(Vector2(sx, sy), Vector2(px_sz, px_sz)), col, true)

	func _is_clear_of_nodes(pos: Vector2, min_dist: float) -> bool:
		var min_d2 := min_dist * min_dist
		for nc_val in _centers.values():
			var nc: Vector2 = nc_val as Vector2
			if pos.distance_squared_to(nc) < min_d2:
				return false
		return true

	func _draw_pixel_cloud_puff(center: Vector2, rx: float, ry: float, col: Color) -> void:
		# Stepped 2px-grid pixel-art rounded cloud silhouette clamped inside map borders
		var cx := floorf(center.x / 2.0) * 2.0
		var cy := floorf(center.y / 2.0) * 2.0
		var rxi := maxf(4.0, floorf(rx / 2.0) * 2.0)
		var ryi := maxf(4.0, floorf(ry / 2.0) * 2.0)
		var bands := [
			[0.58, -ryi, 2.0],
			[0.84, -ryi + 2.0, 2.0],
			[1.00, -ryi + 4.0, maxf(4.0, (ryi - 4.0) * 2.0)],
			[0.84, ryi - 4.0, 2.0],
			[0.56, ryi - 2.0, 2.0],
		]
		var min_x := 10.0
		var max_x := maxf(14.0, size.x - 10.0)
		var min_y := 10.0
		var max_y := maxf(14.0, size.y - 10.0)
		for b in bands:
			var bw := floorf((rxi * float(b[0])) / 2.0) * 2.0
			var bx0 := clampf(cx - bw, min_x, max_x)
			var bx1 := clampf(cx + bw, min_x, max_x)
			var by0 := clampf(cy + float(b[1]), min_y, max_y)
			var by1 := clampf(cy + float(b[1]) + float(b[2]), min_y, max_y)
			if bx1 > bx0 and by1 > by0:
				draw_rect(Rect2(bx0, by0, bx1 - bx0, by1 - by0), col, true)

	func _draw_pixel_fog_cloud(c: Vector2) -> void:
		# 3-tier feathered pixel cloud clusters shrouding unrevealed rooms!
		var is_parchment := _map != null and _map.is_radial
		var drift_x := 0.0 if UIMotion.reduced_motion else floorf(sin(_anim_phase * TAU + c.x * 0.025 + c.y * 0.015) * 4.0)
		var base := Vector2(floorf((c.x + drift_x) / 2.0) * 2.0, floorf(c.y / 2.0) * 2.0)

		var fog_deep: Color
		var fog_mid: Color
		var fog_wisp: Color
		if is_parchment:
			var f_idx := maxi(0, (_map.floor_number if _map != null else 1) - 1) % FLOOR_PARCHMENT_THEMES.size()
			var ftheme: Dictionary = FLOOR_PARCHMENT_THEMES[f_idx]
			fog_deep = ftheme["fog_deep"]
			fog_mid = ftheme["fog_mid"]
			fog_wisp = ftheme["fog_wisp"]
		else:
			fog_deep = Color(0.08, 0.07, 0.16, 0.44)
			fog_mid = Color(0.16, 0.14, 0.28, 0.34)
			fog_wisp = Color(0.32, 0.28, 0.48, 0.24)

		var seed_h := int(absf(c.x * 13.0 + c.y * 7.0)) % 4
		var flip := -1.0 if (seed_h % 2 == 1) else 1.0

		# Tier 1: Wide low-alpha outer feathered halo wisps
		var wisp_col := Color(fog_mid.r, fog_mid.g, fog_mid.b, clampf(fog_wisp.a * 0.72, 0.20, 0.32))
		_draw_pixel_cloud_puff(base + Vector2(-18.0 * flip, -14.0), 26.0, 16.0, wisp_col)
		_draw_pixel_cloud_puff(base + Vector2(20.0 * flip, -8.0), 24.0, 16.0, wisp_col)
		_draw_pixel_cloud_puff(base + Vector2(-14.0 * flip, 14.0), 26.0, 14.0, wisp_col)
		_draw_pixel_cloud_puff(base + Vector2(16.0 * flip, 12.0), 22.0, 14.0, wisp_col)

		# Tier 2: Mid billowing cloud clusters
		var mid_col := Color(fog_deep.r, fog_deep.g, fog_deep.b, clampf(fog_mid.a * 0.96, 0.34, 0.46))
		_draw_pixel_cloud_puff(base + Vector2(-12.0 * flip, -6.0), 22.0, 14.0, mid_col)
		_draw_pixel_cloud_puff(base + Vector2(12.0 * flip, 2.0), 22.0, 14.0, mid_col)
		_draw_pixel_cloud_puff(base + Vector2(0.0, 10.0), 24.0, 12.0, mid_col)

		# Tier 3: Core mist shroud + subtle top cloud-crest highlights
		var deep_col := Color(fog_deep.darkened(0.18).r, fog_deep.darkened(0.18).g, fog_deep.darkened(0.18).b, clampf(fog_deep.a * 1.05, 0.44, 0.58))
		_draw_pixel_cloud_puff(base + Vector2(0.0, 0.0), 20.0, 14.0, deep_col)
		var crest_col := Color(fog_wisp.lightened(0.28).r, fog_wisp.lightened(0.28).g, fog_wisp.lightened(0.28).b, 0.42)
		var hi_x := clampf(base.x - 14.0 * flip, 12.0, maxf(14.0, size.x - 24.0))
		var hi_y := clampf(base.y - 14.0, 12.0, maxf(14.0, size.y - 14.0))
		draw_rect(Rect2(hi_x, hi_y, 10.0, 2.0), crest_col, true)
		var hi2_x := clampf(base.x + 6.0 * flip, 12.0, maxf(14.0, size.x - 20.0))
		var hi2_y := clampf(base.y - 8.0, 12.0, maxf(14.0, size.y - 14.0))
		draw_rect(Rect2(hi2_x, hi2_y, 8.0, 2.0), crest_col, true)

	func _draw_ambient_pixel_motes(floor_idx: int) -> void:
		var mote_col := Color("#F7C86A", 0.38)
		if floor_idx == 1:
			mote_col = Color("#B78CFF", 0.40)
		elif floor_idx == 2:
			mote_col = Color("#A8ECFF", 0.42)
		elif floor_idx == 3:
			mote_col = Color("#FFE082", 0.44)
		elif floor_idx >= 4:
			mote_col = Color("#E09EFF", 0.44)
		var mote_rng := RandomNumberGenerator.new()
		mote_rng.seed = 4242 + floor_idx * 91
		var count := 22 if (_map != null and _map.is_radial) else 10
		for i in range(count):
			var bx := mote_rng.randf_range(16.0, maxf(24.0, size.x - 16.0))
			var by := mote_rng.randf_range(16.0, maxf(24.0, size.y - 16.0))
			var phase_off := mote_rng.randf()
			var drift := 0.0 if UIMotion.reduced_motion else floorf(sin((_anim_phase + phase_off) * TAU) * 5.0)
			var rise := 0.0 if UIMotion.reduced_motion else floorf(fmod(_anim_phase + phase_off, 1.0) * 14.0)
			var mx := floorf((bx + drift) / 2.0) * 2.0
			var my := floorf((by - rise) / 2.0) * 2.0
			var a := mote_col.a * (0.45 + 0.55 * sin((_anim_phase + phase_off) * TAU))
			draw_rect(Rect2(Vector2(mx, my), Vector2(2, 2)), Color(mote_col.r, mote_col.g, mote_col.b, maxf(0.10, a)), true)

	func _draw_corner_brackets(c: Vector2, rx: float, ry: float, arm: float, bcol: Color) -> void:
		var cx := floorf(c.x)
		var cy := floorf(c.y)
		var rxi := floorf(rx)
		var ryi := floorf(ry)
		var ai := floorf(arm)
		draw_rect(Rect2(Vector2(cx - rxi, cy - ryi), Vector2(ai, 2)), bcol, true)
		draw_rect(Rect2(Vector2(cx - rxi, cy - ryi), Vector2(2, ai)), bcol, true)
		draw_rect(Rect2(Vector2(cx + rxi - ai, cy - ryi), Vector2(ai, 2)), bcol, true)
		draw_rect(Rect2(Vector2(cx + rxi - 2, cy - ryi), Vector2(2, ai)), bcol, true)
		draw_rect(Rect2(Vector2(cx - rxi, cy + ryi - 2), Vector2(ai, 2)), bcol, true)
		draw_rect(Rect2(Vector2(cx - rxi, cy + ryi - ai), Vector2(2, ai)), bcol, true)
		draw_rect(Rect2(Vector2(cx + rxi - ai, cy + ryi - 2), Vector2(ai, 2)), bcol, true)
		draw_rect(Rect2(Vector2(cx + rxi - 2, cy + ryi - ai), Vector2(2, ai)), bcol, true)

	const LANDMARK_SETS := [
		["f1_mesa.png", "f1_cactus.png", "f1_ruin.png"],
		["f2_grave.png", "f2_pillar.png", "f2_urn.png"],
		["f3_crystal.png", "f3_pine.png", "f3_obelisk.png"],
		["f4_column.png", "f4_monolith.png", "f4_coins.png"],
		["f5_magma.png", "f5_spire.png", "f5_tablet.png"],
	]
	static var _landmark_cache: Dictionary = {}

	static func _get_landmark_tex(fname: String) -> Texture2D:
		if _landmark_cache.has(fname):
			return _landmark_cache[fname] as Texture2D
		var p := "res://assets/sprites/map/landmarks/" + fname
		var tex: Texture2D = load(p) as Texture2D if ResourceLoader.exists(p) else null
		_landmark_cache[fname] = tex
		return tex

	func _draw_biome_landmark(pos: Vector2, floor_idx: int, col: Color, hi: Color, variant: int = 0) -> void:
		var p := Vector2(floorf(pos.x / 2.0) * 2.0, floorf(pos.y / 2.0) * 2.0)
		var f_i := clampi(floor_idx, 0, LANDMARK_SETS.size() - 1)
		var fset: Array = LANDMARK_SETS[f_i]
		var tex := _get_landmark_tex(String(fset[absi(variant) % fset.size()]))
		if tex != null:
			var tsz := Vector2(tex.get_size())
			var dst := Rect2(Vector2(floorf(p.x - tsz.x * 0.5), floorf(p.y - tsz.y * 0.5)), tsz)
			draw_texture_rect(tex, dst, false, Color(1.0, 1.0, 1.0, 0.80))
			return
		# Fallback if stamp texture missing
		draw_rect(Rect2(p + Vector2(-6, -4), Vector2(12, 8)), Color(col.r, col.g, col.b, 0.45), true)
		draw_rect(Rect2(p + Vector2(-4, -4), Vector2(8, 2)), Color(hi.r, hi.g, hi.b, 0.55), true)

	func _draw_compass_rose(c: Vector2, col: Color) -> void:
		var cx := floorf(c.x)
		var cy := floorf(c.y)
		_draw_pixel_ring(Vector2(cx, cy), 12.0, Color(col, 0.55), 2.0, 1)
		draw_rect(Rect2(Vector2(cx - 1, cy - 14), Vector2(2, 28)), Color(col, 0.75), true)
		draw_rect(Rect2(Vector2(cx - 14, cy - 1), Vector2(28, 2)), Color(col, 0.75), true)
		# Stepped pixel north arrow
		draw_rect(Rect2(Vector2(cx - 1, cy - 16), Vector2(2, 4)), Color("#F5B942", 0.92), true)
		draw_rect(Rect2(Vector2(cx - 3, cy - 12), Vector2(6, 4)), Color("#F5B942", 0.92), true)

	func _draw_curved_pixel_trail(a: Vector2, b: Vector2, col: Color, _dot_sz: float, animate_flow: bool) -> void:
		# Subtle worn dirt/stone trail: delicate low-contrast pebbles that never overpower the landmarks.
		var p_lo := a if (a.x < b.x or (is_equal_approx(a.x, b.x) and a.y <= b.y)) else b
		var p_hi := b if p_lo == a else a
		var mid := (p_lo + p_hi) * 0.5 + Vector2((p_hi.x - p_lo.x) * 0.06, 0.0)
		var dist := a.distance_to(b)
		var stone_count := clampi(int(roundf(dist / 12.0)), 4, 16)
		var is_active := animate_flow or col.a >= 0.95
		var body_col := Color("#A88446", 0.52) if is_active else Color("#6E5438", clampf(col.a * 0.34, 0.18, 0.32))
		var sh_col := Color("#3B2818", 0.30 if is_active else 0.16)

		for i in range(1, stone_count):
			var t := float(i) / float(stone_count)
			var omt := 1.0 - t
			var pt := omt * omt * a + 2.0 * omt * t * mid + t * t * b
			if pt.distance_squared_to(a) < 576.0 or pt.distance_squared_to(b) < 576.0:
				continue
			var snap := Vector2(floorf(pt.x), floorf(pt.y))
			if is_active:
				draw_rect(Rect2(snap.x - 1.0, snap.y + 1.0, 3.0, 1.0), sh_col, true)
				draw_rect(Rect2(snap.x - 1.0, snap.y - 1.0, 3.0, 2.0), body_col, true)
			else:
				draw_rect(Rect2(snap.x - 1.0, snap.y, 2.0, 2.0), body_col, true)

		if animate_flow and not UIMotion.reduced_motion:
			var ft := _anim_phase
			var om := 1.0 - ft
			var spark := om * om * a + 2.0 * om * ft * mid + ft * ft * b
			var sp := Vector2(floorf(spark.x), floorf(spark.y))
			draw_rect(Rect2(sp - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color("#FFD966", 0.90), true)
			draw_rect(Rect2(sp - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), Color("#FFF8CC", 0.95), true)
