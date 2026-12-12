extends Control
class_name DungeonMapView

signal node_selected(map_node: DungeonMapNode)
signal encounter_entered(map_node: DungeonMapNode)
signal closed

const MAP_NODE_SCENE: PackedScene = preload("res://scenes/map/map_node.tscn")
const ROW_SPACING := 68.0
const CANVAS_WIDTH := 304.0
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
var allow_node_selection: bool = true
var node_views: Dictionary = {} # node_id -> MapNodeView
var _node_centers: Dictionary = {} # node_id -> Vector2
var _path_layer: Control


func _ready() -> void:
	UIDesignSystem.style_card(map_card, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 10, 8)
	floor_title_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	legend_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	UIDesignSystem.style_button(close_map_button, &"stone")
	UIDesignSystem.attach_press_feedback(close_map_button)
	UIDesignSystem.configure_touch_scroll(map_scroll)
	close_map_button.pressed.connect(close_map)
	if encounter_preview != null:
		encounter_preview.enter_requested.connect(func(n: DungeonMapNode) -> void:
			visible = false
			encounter_entered.emit(n)
		)

	_path_layer = _MapPathCanvas.new()
	_path_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_canvas.add_child(_path_layer)
	_build_icon_legend()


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
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		lbl.text = String(e[1])
		item_box.add_child(lbl)
		row.add_child(item_box)
	parent_vbox.add_child(row)
	parent_vbox.move_child(row, legend_label.get_index() + 1)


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


func _rebuild_visuals() -> void:
	for nid in node_views.keys():
		var v: Control = node_views[nid]
		if is_instance_valid(v):
			v.queue_free()
	node_views.clear()
	_node_centers.clear()

	if current_map == null:
		return

	var theme_names := ["Ochre Badlands", "Ashen Crypt", "Gilded Vault"]
	var tname: String = theme_names[maxi(0, current_map.floor_number - 1) % theme_names.size()]
	floor_title_label.text = "Floor %d Map: %s" % [current_map.floor_number, tname]

	var total_h := TOP_PAD + BOTTOM_PAD + float(maxi(1, current_map.total_rows - 1)) * ROW_SPACING
	map_canvas.custom_minimum_size = Vector2(CANVAS_WIDTH, total_h)
	_path_layer.custom_minimum_size = Vector2(CANVAS_WIDTH, total_h)

	# Row 0 (Start) is at the bottom; Row N-1 (Boss) is at the top peak!
	for r in range(current_map.rows.size()):
		var row_ids: Array = current_map.rows[r]
		var count := row_ids.size()
		var y_pos := TOP_PAD + float(current_map.total_rows - 1 - r) * ROW_SPACING

		for idx in range(count):
			var nid := String(row_ids[idx])
			var node := current_map.get_node(nid)
			if node == null:
				continue
			var x_frac := 0.5 if count == 1 else (0.18 + 0.64 * (float(idx) / float(count - 1)))
			# Subtle organic pixel-map winding offset per row
			var wind := 10.0 if (r % 2 == 1 and count < 3) else (-8.0 if (r % 2 == 0 and count == 2) else 0.0)
			var center := Vector2(floorf(CANVAS_WIDTH * x_frac + wind), y_pos)
			_node_centers[nid] = center

			var view := MAP_NODE_SCENE.instantiate() as MapNodeView
			map_canvas.add_child(view)
			view.bind_node(node, allow_node_selection)
			view.position = center - view.size * 0.5
			view.node_clicked.connect(func(clicked: DungeonMapNode) -> void:
				node_selected.emit(clicked)
				if encounter_preview != null:
					var can_go := allow_node_selection and clicked.is_selectable()
					encounter_preview.show_node(clicked, can_go)
			)
			node_views[nid] = view

	(_path_layer as _MapPathCanvas).set_graph(current_map, _node_centers)


func _scroll_to_current_row() -> void:
	if current_map == null or not _node_centers.has(current_map.current_node_id):
		return
	var cur_y: float = (_node_centers[current_map.current_node_id] as Vector2).y
	var target_scroll := int(maxf(0.0, cur_y - map_scroll.size.y * 0.62))
	map_scroll.scroll_vertical = target_scroll


class _MapPathCanvas extends Control:
	var _map: DungeonMapData = null
	var _centers: Dictionary = {}

	func set_graph(m: DungeonMapData, c: Dictionary) -> void:
		_map = m
		_centers = c
		queue_redraw()

	func _draw() -> void:
		# Subtle dark-parchment map background grid & border
		draw_rect(Rect2(Vector2.ZERO, size), Color("#231B2B"), true)
		draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), Color("#3B2F45"), false, 2.0)

		if _map == null:
			return
		for nid in _map.nodes.keys():
			var parent_node: DungeonMapNode = _map.nodes[nid]
			if not _centers.has(nid):
				continue
			var p0: Vector2 = _centers[nid]
			for child_id in parent_node.next_node_ids:
				if not _centers.has(child_id):
					continue
				var child_node := _map.get_node(child_id)
				var p1: Vector2 = _centers[child_id]
				var is_visited_edge: bool = _map.visited_node_ids.has(nid) and _map.visited_node_ids.has(child_id)
				var is_available_edge: bool = (String(nid) == _map.current_node_id) and child_node != null and child_node.is_selectable()

				var col := Color("#54465E")
				var width := 2.0
				var dashed := true
				if is_visited_edge:
					col = Color("#D89548")
					width = 3.0
					dashed = false
				elif is_available_edge:
					col = Color("#F5B942")
					width = 3.0
					dashed = true

				_draw_pixel_path(p0, p1, col, width, dashed)

	func _draw_pixel_path(a: Vector2, b: Vector2, col: Color, width: float, dashed: bool) -> void:
		var steps := 10
		for i in range(steps):
			if dashed and i % 2 == 1:
				continue
			var t0 := float(i) / float(steps)
			var t1 := float(i + 1) / float(steps)
			var s0 := a.lerp(b, t0)
			var s1 := a.lerp(b, t1)
			draw_line(s0, s1, col, width, false)
