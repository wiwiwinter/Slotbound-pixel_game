extends PanelContainer
class_name CompactMapView

signal expand_map_requested

@onready var floor_tag: Label = %CompactFloorTag
@onready var nodes_row: HBoxContainer = %CompactNodesRow
@onready var expand_hint: Label = %CompactExpandHint

var _current_map: DungeonMapData = null
var _reveal_radius: int = 2
var _floor_revealed: bool = false
var _run_seed: int = 0


func _ready() -> void:
	UIDesignSystem.apply_number_font(floor_tag, 10)
	# Textured Dark-Oak recessed Dungeon Compass Strip
	UIDesignSystem.style_recessed_box(self, UIPalette.BORDER_IRON_DARK, 12, 4)
	floor_tag.visible = false
	floor_tag.add_theme_color_override("font_color", Color("#FFD966"))
	# Rounded Beveled Gold Tablet [Map] badge on the right edge (matches Family A buttons!)
	if expand_hint != null:
		UIDesignSystem.apply_number_font(expand_hint, 10)
		expand_hint.add_theme_color_override("font_color", Color("#1C1018"))
		expand_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		expand_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var gold_tex := load("res://assets/sprites/ui/frames/btn_gold_ruby_normal.png") as Texture2D
		if gold_tex != null:
			var gsb := StyleBoxTexture.new()
			gsb.texture = gold_tex
			gsb.texture_margin_left = 8.0
			gsb.texture_margin_right = 8.0
			gsb.texture_margin_top = 10.0
			gsb.texture_margin_bottom = 10.0
			gsb.content_margin_left = 10.0
			gsb.content_margin_right = 10.0
			gsb.content_margin_top = 4.0
			gsb.content_margin_bottom = 4.0
			expand_hint.add_theme_stylebox_override("normal", gsb)
		else:
			var pill_box := UIPalette.make_pixel_box(Color("#E6A832"), Color("#8C5E18"), 1, 0, 8, 2)
			expand_hint.add_theme_stylebox_override("normal", pill_box)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "Tap to open the full 2D Dungeon Map"


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		HapticsHelper.tap()
		expand_map_requested.emit()
		accept_event()


func bind_map(map_data: DungeonMapData, reveal_radius: int = 2, floor_revealed: bool = false, seed_val: int = 0) -> void:
	_current_map = map_data
	_reveal_radius = maxi(0, reveal_radius)
	_floor_revealed = floor_revealed
	_run_seed = seed_val
	_rebuild_strip()


func _find_current_row() -> int:
	if _current_map == null:
		return 0
	for r in range(_current_map.rows.size()):
		var row_ids: Array = _current_map.rows[r]
		if row_ids.has(_current_map.current_node_id):
			return r
	var cur := _current_map.get_current_node()
	return cur.row if cur != null else 0


func _rebuild_strip() -> void:
	for child in nodes_row.get_children():
		nodes_row.remove_child(child)
		child.queue_free()

	if _current_map == null:
		floor_tag.text = "F1 Map"
		return

	floor_tag.text = "SIDE" if _current_map.is_side_area else ("F%d" % _current_map.floor_number)
	var bmod := RunProgressionController.get_biome_modifier(_current_map.floor_number, _run_seed)
	tooltip_text = "Floor %d - %s: %s (Tap for full 2D Map)" % [_current_map.floor_number, String(bmod["title"]), String(bmod["desc"])]

	if _current_map.is_radial:
		# Circular exploration compass strip: Rooms Explored + Hidden Boss status
		var explored := _current_map.visited_node_ids.size()
		var total_rooms := _current_map.nodes.size()
		var radial_hops := maxi(1, _reveal_radius - 1)
		var boss_found := _floor_revealed
		if not boss_found:
			for nid in _current_map.nodes.keys():
				var n: DungeonMapNode = _current_map.nodes[nid]
				if n != null and n.encounter_type == EncounterNodeData.EncounterType.BOSS:
					if _current_map.get_min_hops_from_visited(n.node_id) <= radial_hops:
						boss_found = true
					break
		nodes_row.alignment = BoxContainer.ALIGNMENT_CENTER
		var prog_lbl := Label.new()
		prog_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIDesignSystem.apply_number_font(prog_lbl, 10)
		prog_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		prog_lbl.add_theme_color_override("font_outline_color", Color("#140F1C"))
		prog_lbl.add_theme_constant_override("outline_size", 2)
		prog_lbl.text = "ROOMS %d/%d" % [explored, total_rooms]
		nodes_row.add_child(prog_lbl)

		var sep := Label.new()
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIDesignSystem.apply_number_font(sep, 10)
		sep.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		sep.add_theme_color_override("font_outline_color", Color("#140F1C"))
		sep.add_theme_constant_override("outline_size", 2)
		sep.text = " | "
		nodes_row.add_child(sep)

		var boss_lbl := Label.new()
		boss_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIDesignSystem.apply_number_font(boss_lbl, 10)
		boss_lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD if boss_found else UIPalette.TEXT_HP)
		boss_lbl.add_theme_color_override("font_outline_color", Color("#140F1C"))
		boss_lbl.add_theme_constant_override("outline_size", 2)
		boss_lbl.text = "BOSS: FOUND!" if boss_found else "BOSS: ???"
		nodes_row.add_child(boss_lbl)
		return

	var cur := _current_map.get_current_node()
	var cur_row := _find_current_row()

	for r in range(_current_map.total_rows):
		if r > 0:
			var dash := ColorRect.new()
			dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dash.custom_minimum_size = Vector2(8, 2)
			dash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dash.color = UIPalette.FOCUS_GOLD if r <= cur_row else Color("#54465E")
			nodes_row.add_child(dash)

		var pill := PanelContainer.new()
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var is_boss := r == _current_map.total_rows - 1
		var is_cur := r == cur_row
		var is_done := r < cur_row
		var is_next := r == cur_row + 1
		var is_fogged := (not _floor_revealed) and (not is_boss) and (r > cur_row + _reveal_radius)

		var bg := Color("#1E1826")
		var border := Color("#4B3F57")
		if is_cur:
			bg = Color("#593B22")
			border = UIPalette.FOCUS_GOLD
		elif is_done:
			bg = Color("#2C2434")
			border = Color("#8C7654")
		elif is_next and not is_fogged:
			bg = Color("#3A2E46")
			border = UIPalette.TEXT_GOLD
		elif is_boss:
			bg = Color("#4D1A20")
			border = UIPalette.ACCENT_CRIMSON_HOVER

		pill.add_theme_stylebox_override("panel", UIPalette.make_pixel_box(bg, border, 1, 2, 2, 1))
		var ic := TextureRect.new()
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.custom_minimum_size = Vector2(14, 14)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = UIDesignSystem.get_ui_icon(&"prism") if is_fogged else _pick_row_icon(r, is_boss, is_cur, cur)
		if is_fogged:
			ic.modulate = Color(0.55, 0.52, 0.62, 0.65)
		elif is_done:
			ic.modulate = Color(0.75, 0.72, 0.68, 0.75)
		elif not is_cur and not is_next and not is_boss:
			ic.modulate = Color(0.65, 0.65, 0.70, 0.75)
		pill.add_child(ic)
		nodes_row.add_child(pill)


func _pick_row_icon(row_idx: int, is_boss: bool, is_cur: bool, cur_node: DungeonMapNode) -> Texture2D:
	if is_boss:
		return UIDesignSystem.get_ui_icon(&"boss")
	if is_cur and cur_node != null:
		return _icon_for_type(cur_node.encounter_type)
	if row_idx < _current_map.rows.size():
		var row_ids: Array = _current_map.rows[row_idx]
		# Prefer visited node icon for completed rows, otherwise first node in row
		for nid in row_ids:
			if _current_map.visited_node_ids.has(String(nid)):
				var vn := _current_map.get_node(String(nid))
				if vn != null:
					return _icon_for_type(vn.encounter_type)
		if not row_ids.is_empty():
			var fn := _current_map.get_node(String(row_ids[0]))
			if fn != null:
				return _icon_for_type(fn.encounter_type)
	return UIDesignSystem.get_ui_icon(&"normal")


func _icon_for_type(et: EncounterNodeData.EncounterType) -> Texture2D:
	match et:
		EncounterNodeData.EncounterType.ELITE: return UIDesignSystem.get_ui_icon(&"elite")
		EncounterNodeData.EncounterType.BOSS: return UIDesignSystem.get_ui_icon(&"boss")
		EncounterNodeData.EncounterType.TREASURE: return UIDesignSystem.get_ui_icon(&"treasure")
		EncounterNodeData.EncounterType.MERCHANT: return UIDesignSystem.get_ui_icon(&"merchant")
		EncounterNodeData.EncounterType.REST: return UIDesignSystem.get_ui_icon(&"rest")
		EncounterNodeData.EncounterType.MYSTERY: return UIDesignSystem.get_ui_icon(&"prism")
		_: return UIDesignSystem.get_ui_icon(&"normal")
