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
	UIDesignSystem.style_button(close_map_button, &"danger")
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
	UIDesignSystem.style_button(_jump_boss_button, &"stone")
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
	UIDesignSystem.style_button(_jump_me_button, &"amber")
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
	UIDesignSystem.style_button(_legend_toggle_button, &"stone")
	UIDesignSystem.attach_press_feedback(_legend_toggle_button)
	_legend_toggle_button.pressed.connect(func() -> void:
		if _legend_row != null:
			_legend_row.visible = not _legend_row.visible
			UIDesignSystem.style_button(_legend_toggle_button, &"selected" if _legend_row.visible else &"stone")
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
		[&"normal", "Fight"],
		[&"elite", "Elite"],
		[&"treasure", "Loot"],
		[&"merchant", "Shop"],
		[&"rest", "Rest"],
		[&"prism", "?"],
		[&"boss", "Boss"],
	]
	for e in entries:
		var item_box := HBoxContainer.new()
		item_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_box.add_theme_constant_override("separation", 2)
		var ic := TextureRect.new()
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.custom_minimum_size = Vector2(10, 10)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.texture = UIDesignSystem.get_ui_icon(e[0])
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
					encounter_preview.show_node(clicked, can_go, clicked_rev)
			)
			node_views[nid] = view

	_last_revealed_ids = revealed_map.duplicate()
	(_path_layer as _MapPathCanvas).set_graph(current_map, _node_centers, revealed_map, floor_fully_revealed)
	_place_hero_marker()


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
	var base_pos := cur_pos - Vector2(16.0, 26.0)
	_hero_marker.position = base_pos
	map_canvas.add_child(_hero_marker)
	if is_inside_tree():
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

	func _draw() -> void:
		var floor_idx := maxi(0, (_map.floor_number if _map != null else 1) - 1) % FLOOR_PARCHMENT_THEMES.size()
		var is_parchment := _map != null and _map.is_radial
		# 1. Floor-specific illustrated parchment theme (changes per floor 1..5!)
		var pal: Dictionary = UIPalette.MAP_BIOME_PALETTES[floor_idx % UIPalette.MAP_BIOME_PALETTES.size()]
		var ftheme: Dictionary = FLOOR_PARCHMENT_THEMES[floor_idx]
		var bg_col: Color = (ftheme["bg"] as Color) if is_parchment else (pal["bg"] as Color)
		var inner_col: Color = (ftheme["inner"] as Color) if is_parchment else (pal["inner"] as Color)
		var frame_col: Color = (ftheme["frame"] as Color) if is_parchment else (pal["frame"] as Color)
		var landmark_col: Color = (ftheme["landmark"] as Color) if is_parchment else (pal["landmark"] as Color)
		var landmark_hi: Color = (ftheme["landmark_hi"] as Color) if is_parchment else (pal["landmark_hi"] as Color)

		draw_rect(Rect2(Vector2.ZERO, size), bg_col, true)
		draw_rect(Rect2(Vector2(6, 6), size - Vector2(12, 12)), inner_col, true)

		# Pixelated aged-parchment grain (radial) or stone mortar (linear)
		var tile_col := Color("#EADAB6", 0.35) if is_parchment else Color(frame_col.r, frame_col.g, frame_col.b, 0.08)
		var mortar_dark := Color("#B89E6E", 0.24) if is_parchment else Color(0.02, 0.02, 0.04, 0.14)
		var ty := 12.0
		var row_parity := 0
		while ty < size.y - 14.0:
			var tx := 12.0 + (16.0 if (row_parity % 2 == 1) else 0.0)
			while tx < size.x - 18.0:
				draw_rect(Rect2(Vector2(tx, ty), Vector2(30, 2)), mortar_dark, true)
				draw_rect(Rect2(Vector2(tx, ty + 2.0), Vector2(2, 26)), mortar_dark, true)
				draw_rect(Rect2(Vector2(tx + 2.0, ty + 2.0), Vector2(4, 2)), tile_col, true)
				tx += 32.0
			ty += 28.0
			row_parity += 1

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
			# Scattered handcrafted pixel-art biome landmarks (placed away from center shrine)
			var max_lrad := max_r_px + 28.0
			for _k in range(26 + ring_cnt * 8):
				var lang := _landmark_rng.randf() * TAU
				var lrad := _landmark_rng.randf_range(54.0, max_lrad)
				var lpos := Vector2(floorf(center.x + cos(lang) * lrad), floorf(center.y + sin(lang) * lrad))
				if lpos.x > 20.0 and lpos.x < size.x - 20.0 and lpos.y > 20.0 and lpos.y < size.y - 20.0:
					_draw_biome_landmark(lpos, floor_idx, landmark_col, landmark_hi, _landmark_rng.randi_range(0, 2))
		else:
			var ly := 64.0
			while ly < size.y - 54.0:
				var side_x := 22.0 if _landmark_rng.randf() < 0.5 else (size.x - 26.0)
				_draw_biome_landmark(Vector2(side_x, ly), floor_idx, landmark_col, landmark_hi, _landmark_rng.randi_range(0, 2))
				ly += 54.0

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

		# 3. Pixel stepping-stone trails + animated marching gold light pulses (Fog-aware)
		for nid in _map.nodes.keys():
			var parent_node: DungeonMapNode = _map.nodes[nid]
			if not _centers.has(nid):
				continue
			var parent_rev := bool(_revealed.get(String(nid), true))
			var p0: Vector2 = _centers[nid]
			for child_id in parent_node.next_node_ids:
				if not _centers.has(child_id):
					continue
				var child_rev := bool(_revealed.get(String(child_id), true))
				var child_node := _map.get_node(child_id)
				var is_visited_edge: bool = _map.visited_node_ids.has(nid) and _map.visited_node_ids.has(child_id)
				var is_available_edge: bool = (String(nid) == _map.current_node_id) and child_node != null and child_node.is_selectable()
				# Do not draw dotted trails into unrevealed fogged rooms (prevents fog spoilers & visual clutter)
				if not (parent_rev and child_rev) and not is_available_edge:
					continue
				var p1: Vector2 = _centers[child_id]
				var is_selected_edge: bool = (String(child_id) == _selected_id) or (String(nid) == _selected_id)

				var col := Color("#5A3E24", 0.24) if is_parchment else Color("#5A4B6B", 0.35)
				var dot_sz := 2.0
				if is_visited_edge:
					col = Color("#8C5E22", 0.42) if is_parchment else Color("#FFCE6B", 0.55)
					dot_sz = 2.0
				elif is_available_edge:
					col = Color("#C9821E", 0.72) if is_parchment else Color("#FFE27A", 0.80)
					dot_sz = 3.0
				elif is_selected_edge:
					col = Color("#9E5B16", 0.58) if is_parchment else Color("#FFD98A", 0.70)
					dot_sz = 2.0

				var partial_fog := not (parent_rev and child_rev)
				if partial_fog:
					col.a *= 0.38
				_draw_curved_pixel_trail(p0, p1, col, dot_sz, is_available_edge and not partial_fog)

		# 4. Pixelated Fog-of-War shroud (dithered pixel mist clouds on radial maps; row bands on linear maps)
		if not _floor_revealed:
			if _map.is_radial:
				for nid_mist in _map.nodes.keys():
					if not bool(_revealed.get(String(nid_mist), true)) and _centers.has(nid_mist):
						_draw_pixel_fog_cloud(_centers[nid_mist])
			else:
				var lowest_hidden_y := -1.0
				var highest_hidden_y := 99999.0
				for nid_fog in _map.nodes.keys():
					if not bool(_revealed.get(String(nid_fog), true)) and _centers.has(nid_fog):
						var ny: float = (_centers[nid_fog] as Vector2).y
						lowest_hidden_y = maxf(lowest_hidden_y, ny)
						highest_hidden_y = minf(highest_hidden_y, ny)
				if lowest_hidden_y > 0.0:
					var top_y := maxf(6.0, highest_hidden_y - 32.0)
					var bot_y := minf(size.y - 6.0, lowest_hidden_y + 28.0)
					if bot_y > top_y:
						draw_rect(Rect2(Vector2(6, top_y), Vector2(size.x - 12, bot_y - top_y)), Color(0.05, 0.04, 0.09, 0.44), true)
						for f_i in range(3):
							var strip_y := bot_y + float(f_i) * 10.0
							var strip_a := 0.28 - float(f_i) * 0.09
							if strip_y + 10.0 < size.y - 6.0 and strip_a > 0.0:
								draw_rect(Rect2(Vector2(6, strip_y), Vector2(size.x - 12, 10.0)), Color(0.05, 0.04, 0.09, strip_a), true)
						for t_i in range(2):
							var t_y := top_y - float(t_i + 1) * 10.0
							var t_a := 0.24 - float(t_i) * 0.10
							if t_y > 6.0 and t_a > 0.0:
								draw_rect(Rect2(Vector2(6, t_y), Vector2(size.x - 12, 10.0)), Color(0.05, 0.04, 0.09, t_a), true)
						for nid_mist in _map.nodes.keys():
							if not bool(_revealed.get(String(nid_mist), true)) and _centers.has(nid_mist):
								_draw_pixel_fog_cloud(_centers[nid_mist])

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

	func _draw_pixel_fog_cloud(c: Vector2) -> void:
		# Floor-specific animated Fog of War clouds shrouding unrevealed '?' rooms!
		var is_parchment := _map != null and _map.is_radial
		var drift_x := 0.0 if UIMotion.reduced_motion else floorf(sin(_anim_phase * TAU + c.x * 0.025) * 4.0)
		var cx := floorf((c.x + drift_x) / 4.0) * 4.0
		var cy := floorf(c.y / 4.0) * 4.0
		if is_parchment:
			var f_idx := maxi(0, (_map.floor_number if _map != null else 1) - 1) % FLOOR_PARCHMENT_THEMES.size()
			var ftheme: Dictionary = FLOOR_PARCHMENT_THEMES[f_idx]
			var fog_deep: Color = ftheme["fog_deep"]
			var fog_mid: Color = ftheme["fog_mid"]
			var fog_wisp: Color = ftheme["fog_wisp"]
			# Outer billowing fog bank around the '?' medallion
			for dy in range(-32, 33, 4):
				for dx in range(-32, 33, 4):
					var d2 := float(dx * dx + dy * dy)
					if d2 > 1024.0:
						continue
					if d2 > 576.0 and (((dx + dy) / 4) & 1) != 0:
						continue
					var px_x := cx + float(dx)
					var px_y := cy + float(dy)
					if px_x >= 10.0 and px_x <= size.x - 14.0 and px_y >= 10.0 and px_y <= size.y - 14.0:
						var col := fog_deep if d2 < 400.0 else (fog_mid if dy > 0 else fog_wisp)
						draw_rect(Rect2(Vector2(px_x, px_y), Vector2(4, 4)), col, true)
			return
		var mist_c := Color(0.06, 0.05, 0.12, 0.26)
		for dy in range(-28, 29, 4):
			for dx in range(-28, 29, 4):
				var d2 := float(dx * dx + dy * dy)
				if d2 > 784.0:
					continue
				# Checkerboard dither on outer ring so mist feathers naturally into the stone floor
				if d2 > 400.0 and (((dx + dy) / 4) & 1) != 0:
					continue
				var px_x := cx + float(dx)
				var px_y := cy + float(dy)
				if px_x >= 10.0 and px_x <= size.x - 14.0 and px_y >= 10.0 and px_y <= size.y - 14.0:
					draw_rect(Rect2(Vector2(px_x, px_y), Vector2(4, 4)), mist_c, true)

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

	func _draw_biome_landmark(pos: Vector2, floor_idx: int, col: Color, hi: Color, variant: int = 0) -> void:
		var p := Vector2(floorf(pos.x / 2.0) * 2.0, floorf(pos.y / 2.0) * 2.0)
		var sh := Color(0.04, 0.03, 0.06, 0.35)
		if floor_idx == 0:
			if variant == 0:
				# Pixel sandstone mesa (stepped layers + sunlit crest)
				draw_rect(Rect2(p + Vector2(-12, 6), Vector2(24, 4)), sh, true)
				draw_rect(Rect2(p + Vector2(-10, 2), Vector2(20, 6)), col, true)
				draw_rect(Rect2(p + Vector2(-8, -2), Vector2(16, 4)), col, true)
				draw_rect(Rect2(p + Vector2(-6, -6), Vector2(12, 4)), col.lightened(0.08), true)
				draw_rect(Rect2(p + Vector2(-6, -6), Vector2(12, 2)), hi, true)
			elif variant == 1:
				# Tiny pixel desert cactus
				var c_col := Color("#4C784A", 0.85)
				var c_hi := Color("#74A868", 0.85)
				draw_rect(Rect2(p + Vector2(-4, 6), Vector2(8, 2)), sh, true)
				draw_rect(Rect2(p + Vector2(-2, -6), Vector2(4, 12)), c_col, true)
				draw_rect(Rect2(p + Vector2(-6, -2), Vector2(4, 2)), c_col, true)
				draw_rect(Rect2(p + Vector2(-6, -4), Vector2(2, 2)), c_hi, true)
				draw_rect(Rect2(p + Vector2(2, 0), Vector2(4, 2)), c_col, true)
				draw_rect(Rect2(p + Vector2(4, -2), Vector2(2, 2)), c_hi, true)
				draw_rect(Rect2(p + Vector2(-2, -6), Vector2(2, 6)), c_hi, true)
			else:
				# Scattered canyon rocks & warm ember pebble
				draw_rect(Rect2(p + Vector2(-8, 2), Vector2(8, 4)), col, true)
				draw_rect(Rect2(p + Vector2(-6, 0), Vector2(4, 2)), hi, true)
				draw_rect(Rect2(p + Vector2(2, 4), Vector2(6, 2)), col, true)
				draw_rect(Rect2(p + Vector2(4, 2), Vector2(2, 2)), Color("#F5B942", 0.55), true)
		elif floor_idx == 1:
			if variant == 0:
				# Pixel arched crypt gravestone
				draw_rect(Rect2(p + Vector2(-6, 6), Vector2(12, 4)), sh, true)
				draw_rect(Rect2(p + Vector2(-6, -4), Vector2(12, 12)), col, true)
				draw_rect(Rect2(p + Vector2(-4, -8), Vector2(8, 4)), col, true)
				draw_rect(Rect2(p + Vector2(-4, -8), Vector2(8, 2)), hi, true)
				draw_rect(Rect2(p + Vector2(-2, -2), Vector2(4, 2)), Color("#9B72E8", 0.72), true)
			else:
				# Cracked pixel crypt pillar + violet rune spark
				draw_rect(Rect2(p + Vector2(-4, -8), Vector2(8, 16)), col, true)
				draw_rect(Rect2(p + Vector2(-6, -10), Vector2(12, 2)), hi, true)
				draw_rect(Rect2(p + Vector2(-6, 6), Vector2(12, 2)), sh, true)
				draw_rect(Rect2(p + Vector2(-2, -4), Vector2(2, 4)), Color("#B88CFF", 0.65), true)
		elif floor_idx == 2:
			# Stepped pixel frost crystal spire
			draw_rect(Rect2(p + Vector2(-6, 6), Vector2(12, 4)), sh, true)
			draw_rect(Rect2(p + Vector2(-6, 0), Vector2(12, 6)), col, true)
			draw_rect(Rect2(p + Vector2(-4, -6), Vector2(8, 6)), col.lightened(0.12), true)
			draw_rect(Rect2(p + Vector2(-2, -10), Vector2(4, 4)), hi, true)
			draw_rect(Rect2(p + Vector2(-2, -8), Vector2(2, 10)), Color("#B8F4FF", 0.75), true)
		elif floor_idx == 3:
			# Pixel gilded reliquary pillar & gold glint
			draw_rect(Rect2(p + Vector2(-6, 6), Vector2(12, 4)), sh, true)
			draw_rect(Rect2(p + Vector2(-4, -6), Vector2(8, 12)), col, true)
			draw_rect(Rect2(p + Vector2(-6, -8), Vector2(12, 2)), Color("#F5B942", 0.80), true)
			draw_rect(Rect2(p + Vector2(-6, 4), Vector2(12, 2)), Color("#F5B942", 0.65), true)
			draw_rect(Rect2(p + Vector2(-2, -4), Vector2(2, 6)), hi, true)
		else:
			# Pixel void obsidian monolith + floating violet/gold eye
			draw_rect(Rect2(p + Vector2(-6, 8), Vector2(12, 4)), sh, true)
			draw_rect(Rect2(p + Vector2(-6, -8), Vector2(12, 16)), col, true)
			draw_rect(Rect2(p + Vector2(-4, -10), Vector2(8, 2)), hi, true)
			draw_rect(Rect2(p + Vector2(-4, -2), Vector2(8, 4)), Color("#B87CFF", 0.65), true)
			draw_rect(Rect2(p + Vector2(-2, -2), Vector2(4, 2)), Color("#F5B942", 0.85), true)

	func _draw_compass_rose(c: Vector2, col: Color) -> void:
		var cx := floorf(c.x)
		var cy := floorf(c.y)
		_draw_pixel_ring(Vector2(cx, cy), 12.0, Color(col, 0.55), 2.0, 1)
		draw_rect(Rect2(Vector2(cx - 1, cy - 14), Vector2(2, 28)), Color(col, 0.75), true)
		draw_rect(Rect2(Vector2(cx - 14, cy - 1), Vector2(28, 2)), Color(col, 0.75), true)
		# Stepped pixel north arrow
		draw_rect(Rect2(Vector2(cx - 1, cy - 16), Vector2(2, 4)), Color("#F5B942", 0.92), true)
		draw_rect(Rect2(Vector2(cx - 3, cy - 12), Vector2(6, 4)), Color("#F5B942", 0.92), true)

	func _draw_curved_pixel_trail(a: Vector2, b: Vector2, col: Color, dot_sz: float, animate_flow: bool) -> void:
		var mid := (a + b) * 0.5 + Vector2((b.x - a.x) * 0.12, 0.0)
		var steps := 11
		var sz := floorf(maxf(2.0, dot_sz))
		for i in range(1, steps):
			var t := float(i) / float(steps)
			var omt := 1.0 - t
			var pt := omt * omt * a + 2.0 * omt * t * mid + t * t * b
			var snap := Vector2(floorf(pt.x / 2.0) * 2.0, floorf(pt.y / 2.0) * 2.0)
			draw_rect(Rect2(snap - Vector2(sz * 0.5, sz * 0.5) + Vector2(1, 1), Vector2(sz, sz)), Color(0.03, 0.02, 0.05, col.a * 0.65), true)
			draw_rect(Rect2(snap - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), col, true)
		if animate_flow:
			# Marching bright gold pixel spark traveling from current node toward available destination
			var ft := _anim_phase
			var om := 1.0 - ft
			var spark := om * om * a + 2.0 * om * ft * mid + ft * ft * b
			var sp := Vector2(floorf(spark.x / 2.0) * 2.0, floorf(spark.y / 2.0) * 2.0)
			draw_rect(Rect2(sp - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color("#FFF4B8"), true)
