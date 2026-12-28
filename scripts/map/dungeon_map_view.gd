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
	UIDesignSystem.style_card(map_card, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 10, 8)
	floor_title_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	floor_title_label.clip_text = true
	floor_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	legend_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	UIDesignSystem.style_button(close_map_button, &"stone")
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
	_hero_marker.custom_minimum_size = Vector2(36, 36)
	_hero_marker.size = Vector2(36, 36)
	_hero_marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hero_marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var p_tex := HeroClassData.get_portrait_texture(hero_class_id)
	if p_tex == null:
		p_tex = load("res://assets/sprites/characters/player_knight.png") as Texture2D
	_hero_marker.texture = p_tex
	var base_pos := cur_pos - Vector2(18.0, 44.0)
	_hero_marker.position = base_pos
	map_canvas.add_child(_hero_marker)
	if is_inside_tree():
		_hero_bob_tween = _hero_marker.create_tween().set_loops()
		_hero_bob_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_hero_bob_tween.tween_property(_hero_marker, "position:y", base_pos.y - 4.0, 0.55)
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

	func _draw() -> void:
		var floor_idx := maxi(0, (_map.floor_number if _map != null else 1) - 1) % UIPalette.MAP_BIOME_PALETTES.size()
		# 1. Biome-themed illustrated dark-fantasy parchment backdrop from UIPalette (P4-6)
		var pal: Dictionary = UIPalette.MAP_BIOME_PALETTES[floor_idx]
		var bg_col: Color = pal["bg"]
		var inner_col: Color = pal["inner"]
		var frame_col: Color = pal["frame"]
		var landmark_col: Color = pal["landmark"]
		var landmark_hi: Color = pal["landmark_hi"]

		draw_rect(Rect2(Vector2.ZERO, size), bg_col, true)
		draw_rect(Rect2(Vector2(6, 6), size - Vector2(12, 12)), inner_col, true)
		# Subtle horizontal parchment/flagstone grain bands
		var band_y := 24.0
		while band_y < size.y - 12.0:
			draw_line(Vector2(10, band_y), Vector2(size.x - 10, band_y), Color(1, 1, 1, 0.03), 1.0)
			band_y += 28.0

		# Decorative pixel landmarks (radial 360-degree cartography rings + landmarks on circular maps)
		_landmark_rng.seed = 9001 + (_map.floor_number if _map != null else 1) * 77
		if _map != null and _map.is_radial:
			var center := Vector2(320.0, 320.0)
			var ring_cnt := maxi(1, _map.rows.size() - 1)
			for r_i in range(ring_cnt):
				var r_px := DungeonMapManager.RADIAL_BASE_RADIUS + float(r_i) * DungeonMapManager.RADIAL_RING_STEP
				draw_arc(center, r_px, 0.0, TAU, 64, Color(frame_col.r, frame_col.g, frame_col.b, 0.22), 2.0, false)
			var max_lrad := DungeonMapManager.RADIAL_BASE_RADIUS + float(ring_cnt - 1) * DungeonMapManager.RADIAL_RING_STEP + 24.0
			for _k in range(18 + ring_cnt * 6):
				var lang := _landmark_rng.randf() * TAU
				var lrad := _landmark_rng.randf_range(58.0, max_lrad)
				_draw_biome_landmark(center + Vector2(cos(lang), sin(lang)) * lrad, floor_idx, landmark_col, landmark_hi)
		else:
			var ly := 64.0
			while ly < size.y - 54.0:
				var side_x := 22.0 if _landmark_rng.randf() < 0.5 else (size.x - 26.0)
				_draw_biome_landmark(Vector2(side_x, ly), floor_idx, landmark_col, landmark_hi)
				ly += 54.0

		# R5: Five inset dark-parchment vignette bands toward map edges
		for band_i in range(5):
			var inset := 6.0 + float(band_i) * 4.0
			var band_alpha := 0.22 - float(band_i) * 0.04
			if band_alpha > 0.0 and size.x > inset * 2.0 and size.y > inset * 2.0:
				draw_rect(Rect2(Vector2(inset, inset), size - Vector2(inset * 2.0, inset * 2.0)), Color(0.04, 0.03, 0.07, band_alpha), false, 4.0)

		# Ornate double map border + corner gold rivets
		draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), frame_col, false, 2.0)
		draw_rect(Rect2(Vector2(7, 7), size - Vector2(14, 14)), Color(frame_col, 0.45), false, 1.0)
		for corner in [Vector2(7, 7), Vector2(size.x - 7, 7), Vector2(7, size.y - 7), Vector2(size.x - 7, size.y - 7)]:
			draw_rect(Rect2(corner - Vector2(2, 2), Vector2(4, 4)), Color("#F5B942"), true)

		# Vintage pixel compass rose in bottom-left corner
		_draw_compass_rose(Vector2(28, size.y - 28), frame_col)

		if _map == null:
			return

		# 2. Boss Summit Crimson-Gold Rune Halo behind the Boss node (ONLY when revealed - never spoil hidden Boss!)
		for nid_boss in _map.nodes.keys():
			var bnode: DungeonMapNode = _map.nodes[nid_boss]
			if bnode != null and bnode.encounter_type == EncounterNodeData.EncounterType.BOSS:
				var boss_id := String(nid_boss)
				if bool(_revealed.get(boss_id, false)) and _centers.has(boss_id):
					var bc: Vector2 = _centers[boss_id]
					var pulse := 0.8 + 0.2 * sin(_anim_phase * TAU)
					draw_arc(bc, 36.0, 0.0, TAU, 24, Color(0.86, 0.24, 0.28, 0.45 * pulse), 2.0)
					draw_arc(bc, 42.0, 0.0, TAU, 24, Color(0.96, 0.72, 0.26, 0.28 * pulse), 1.5)
				break

		# 2b. Soft golden glow behind current hero node for instant readability.
		if not _map.current_node_id.is_empty() and _centers.has(_map.current_node_id):
			var hc: Vector2 = _centers[_map.current_node_id]
			var hpulse := 0.80 + 0.20 * sin(_anim_phase * TAU)
			draw_circle(hc + Vector2(0.0, -24.0), 20.0, Color(0.98, 0.80, 0.34, 0.16 * hpulse))
			draw_arc(hc + Vector2(0.0, -24.0), 18.0, 0.0, TAU, 18, Color(1.0, 0.88, 0.48, 0.40 * hpulse), 1.5)

		# 3. Curved stepping-stone trails + animated marching gold light pulses (Fog-aware)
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
				if not parent_rev and not child_rev:
					continue
				var child_node := _map.get_node(child_id)
				var p1: Vector2 = _centers[child_id]
				var is_visited_edge: bool = _map.visited_node_ids.has(nid) and _map.visited_node_ids.has(child_id)
				var is_available_edge: bool = (String(nid) == _map.current_node_id) and child_node != null and child_node.is_selectable()
				var is_selected_edge: bool = (String(child_id) == _selected_id) or (String(nid) == _selected_id)

				var col := Color("#4A3D58", 0.55)
				var dot_sz := 2.0
				if is_visited_edge:
					col = Color("#FFCE6B")
					dot_sz = 3.5
				elif is_available_edge:
					col = Color("#FFE27A")
					dot_sz = 3.5
				elif is_selected_edge:
					# R2: Selected trails glow gold instead of blue
					col = Color("#FFD98A")
					dot_sz = 3.0

				var partial_fog := not (parent_rev and child_rev)
				if partial_fog:
					col.a *= 0.35
				_draw_curved_pixel_trail(p0, p1, col, dot_sz, is_available_edge and not partial_fog)

		# 4. Fog-of-War shroud (radial maps use localized mist clouds so center stays crisp; linear maps use row bands)
		if not _floor_revealed:
			if _map.is_radial:
				for nid_mist in _map.nodes.keys():
					if not bool(_revealed.get(String(nid_mist), true)) and _centers.has(nid_mist):
						var mc: Vector2 = _centers[nid_mist]
						draw_circle(mc, 38.0, Color(0.04, 0.03, 0.08, 0.30))
						draw_circle(mc, 24.0, Color(0.04, 0.03, 0.08, 0.22))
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
						# Main fog shroud
						draw_rect(Rect2(Vector2(6, top_y), Vector2(size.x - 12, bot_y - top_y)), Color(0.05, 0.04, 0.09, 0.44), true)
						# Soft feathered bottom edge fading toward hero visibility
						for f_i in range(3):
							var strip_y := bot_y + float(f_i) * 10.0
							var strip_a := 0.28 - float(f_i) * 0.09
							if strip_y + 10.0 < size.y - 6.0 and strip_a > 0.0:
								draw_rect(Rect2(Vector2(6, strip_y), Vector2(size.x - 12, 10.0)), Color(0.05, 0.04, 0.09, strip_a), true)
						# Soft feathered top edge before the visible Boss summit
						for t_i in range(2):
							var t_y := top_y - float(t_i + 1) * 10.0
							var t_a := 0.24 - float(t_i) * 0.10
							if t_y > 6.0 and t_a > 0.0:
								draw_rect(Rect2(Vector2(6, t_y), Vector2(size.x - 12, 10.0)), Color(0.05, 0.04, 0.09, t_a), true)
						# Soft dark mist rings around hidden nodes for atmosphere
						for nid_mist in _map.nodes.keys():
							if not bool(_revealed.get(String(nid_mist), true)) and _centers.has(nid_mist):
								var mc: Vector2 = _centers[nid_mist]
								draw_circle(mc, 34.0, Color(0.04, 0.03, 0.08, 0.22))
								draw_circle(mc, 22.0, Color(0.04, 0.03, 0.08, 0.18))

		# R1: Selected node golden corner brackets (pulse gently, static under Reduced motion; larger frame ONLY for revealed Boss tiles)
		if not _selected_id.is_empty() and _centers.has(_selected_id):
			var sc: Vector2 = _centers[_selected_id]
			var sel_node := _map.get_node(_selected_id)
			var is_boss_sel := sel_node != null and sel_node.encounter_type == EncounterNodeData.EncounterType.BOSS and bool(_revealed.get(_selected_id, false))
			var expand := 0.0 if UIMotion.reduced_motion else (2.0 * sin(_anim_phase * TAU))
			var rx := (34.0 if is_boss_sel else 29.0) + expand
			var ry := (32.0 if is_boss_sel else 28.0) + expand
			_draw_corner_brackets(sc, rx, ry, 10.0 if is_boss_sel else 9.0, Color("#FFD98A", 0.95))

	func _draw_corner_brackets(c: Vector2, rx: float, ry: float, arm: float, bcol: Color) -> void:
		draw_line(c + Vector2(-rx, -ry), c + Vector2(-rx + arm, -ry), bcol, 2.5)
		draw_line(c + Vector2(-rx, -ry), c + Vector2(-rx, -ry + arm), bcol, 2.5)
		draw_line(c + Vector2(rx, -ry), c + Vector2(rx - arm, -ry), bcol, 2.5)
		draw_line(c + Vector2(rx, -ry), c + Vector2(rx, -ry + arm), bcol, 2.5)
		draw_line(c + Vector2(-rx, ry), c + Vector2(-rx + arm, ry), bcol, 2.5)
		draw_line(c + Vector2(-rx, ry), c + Vector2(-rx, ry - arm), bcol, 2.5)
		draw_line(c + Vector2(rx, ry), c + Vector2(rx - arm, ry), bcol, 2.5)
		draw_line(c + Vector2(rx, ry), c + Vector2(rx, ry - arm), bcol, 2.5)

	func _draw_biome_landmark(pos: Vector2, floor_idx: int, col: Color, hi: Color) -> void:
		if floor_idx == 0:
			# Desert rocky mesa / mountain silhouette
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(-12, 8), pos + Vector2(-4, -6), pos + Vector2(6, -6), pos + Vector2(14, 8)
			]), col)
			draw_line(pos + Vector2(-4, -6), pos + Vector2(6, -6), hi, 2.0)
		elif floor_idx == 1:
			# Ancient crypt obelisk & rune
			draw_rect(Rect2(pos + Vector2(-5, -10), Vector2(10, 18)), col, true)
			draw_rect(Rect2(pos + Vector2(-2, -6), Vector2(4, 4)), Color("#9B72E8", 0.55), true)
		elif floor_idx == 2:
			# Frozen vault crystal spire
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(0, -11), pos + Vector2(7, 2), pos + Vector2(3, 10), pos + Vector2(-3, 10), pos + Vector2(-7, 2)
			]), col)
			draw_line(pos + Vector2(0, -11), pos + Vector2(0, 8), Color("#84E0FF", 0.55), 1.5)
		elif floor_idx == 3:
			# Gilded crypt diamond banner
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(0, -10), pos + Vector2(8, 0), pos + Vector2(0, 10), pos + Vector2(-8, 0)
			]), col)
			draw_rect(Rect2(pos - Vector2(2, 2), Vector2(4, 4)), Color("#F5B942", 0.55), true)
		else:
			# Void floor obsidian monolith & violet rift eye
			draw_rect(Rect2(pos + Vector2(-6, -10), Vector2(12, 20)), col, true)
			draw_arc(pos, 5.0, 0.0, TAU, 12, Color("#D8A6FF", 0.65), 1.5)
			draw_rect(Rect2(pos - Vector2(1.5, 1.5), Vector2(3, 3)), Color("#F5B942", 0.75), true)

	func _draw_compass_rose(c: Vector2, col: Color) -> void:
		draw_arc(c, 12.0, 0.0, TAU, 16, Color(col, 0.55), 1.5)
		draw_line(c + Vector2(0, -14), c + Vector2(0, 14), Color(col, 0.7), 1.5)
		draw_line(c + Vector2(-14, 0), c + Vector2(14, 0), Color(col, 0.7), 1.5)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(0, -14), c + Vector2(3, -3), c + Vector2(-3, -3)
		]), Color("#F5B942", 0.85))

	func _draw_curved_pixel_trail(a: Vector2, b: Vector2, col: Color, dot_sz: float, animate_flow: bool) -> void:
		var mid := (a + b) * 0.5 + Vector2((b.x - a.x) * 0.12, 0.0)
		var steps := 11
		for i in range(1, steps):
			var t := float(i) / float(steps)
			var omt := 1.0 - t
			var pt := omt * omt * a + 2.0 * omt * t * mid + t * t * b
			var snap := Vector2(floorf(pt.x), floorf(pt.y))
			draw_rect(Rect2(snap - Vector2(dot_sz * 0.5, dot_sz * 0.5), Vector2(dot_sz, dot_sz)), col, true)
		if animate_flow:
			# Marching bright gold spark traveling from current node toward available destination
			var ft := _anim_phase
			var om := 1.0 - ft
			var spark := om * om * a + 2.0 * om * ft * mid + ft * ft * b
			draw_rect(Rect2(spark - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color("#FFF4B8"), true)
