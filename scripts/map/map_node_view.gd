extends Button
class_name MapNodeView

signal node_clicked(map_node: DungeonMapNode)

var map_node: DungeonMapNode = null
var node_data: DungeonMapNode:
	get:
		return map_node
var is_revealed: bool = true
var _pulse_tween: Tween
var _tag_label: Label
var _frame_backdrop: _SpikedMedallionFrame = null
var _visual_state: int = _VisualState.LOCKED
var _is_boss_visual: bool = false
var _can_click_visual: bool = false
var _aura_phase: float = 0.0
var _redraw_accum: float = 0.0

enum _VisualState { LOCKED, COMPLETED, AVAILABLE, CURRENT, SPECIAL, BOSS_AVAILABLE }

const AURA_REDRAW_INTERVAL := 1.0 / 15.0


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_PASS
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	expand_icon = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# R3: Hide default button focus outline so only RPG gold brackets mark selection
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	pressed.connect(func() -> void:
		if map_node != null:
			HapticsHelper.tap()
			node_clicked.emit(map_node)
	)
	UIDesignSystem.attach_press_feedback(self)

	_frame_backdrop = _SpikedMedallionFrame.new()
	_frame_backdrop.name = "SpikedFrameBackdrop"
	_frame_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame_backdrop.show_behind_parent = true
	_frame_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_frame_backdrop)

	_tag_label = Label.new()
	_tag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag_label.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	_tag_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_tag_label.offset_top = -10
	_tag_label.offset_bottom = 4
	add_child(_tag_label)


func _process(delta: float) -> void:
	if UIMotion.reduced_motion:
		return
	if not _has_pulsing_aura() or not is_visible_in_tree():
		return
	_aura_phase = fmod(_aura_phase + delta * 1.6, 1.0)
	_redraw_accum += delta
	if _redraw_accum >= AURA_REDRAW_INTERVAL:
		_redraw_accum = 0.0
		if _frame_backdrop != null:
			_frame_backdrop.set_phase(_aura_phase)


func _has_pulsing_aura() -> bool:
	return _visual_state == _VisualState.AVAILABLE \
		or _visual_state == _VisualState.CURRENT \
		or _visual_state == _VisualState.SPECIAL \
		or _visual_state == _VisualState.BOSS_AVAILABLE


func _make_padded_empty_style(pad: float) -> StyleBoxEmpty:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func bind_node(node: DungeonMapNode, allow_selection: bool = true, revealed: bool = true) -> void:
	map_node = node
	is_revealed = revealed
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	scale = Vector2.ONE
	modulate = Color.WHITE
	_aura_phase = 0.0

	if node == null:
		return

	var is_boss := node.encounter_type == EncounterNodeData.EncounterType.BOSS
	_is_boss_visual = is_boss and revealed
	var sz := Vector2(66, 66) if _is_boss_visual else Vector2(54, 54)
	custom_minimum_size = sz
	size = sz
	pivot_offset = sz * 0.5

	# Allow tapping ANY node to inspect its encounter details & plan your route;
	# actual entry is still gated by allow_selection and node.is_selectable().
	disabled = false
	var can_click := allow_selection and node.is_selectable()
	_can_click_visual = can_click
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (can_click or node.state != DungeonMapNode.NodeState.COMPLETED) else Control.CURSOR_ARROW

	var pad := 3.0 if _is_boss_visual else 3.0
	var empty_sb := _make_padded_empty_style(pad)
	add_theme_stylebox_override("normal", empty_sb)
	add_theme_stylebox_override("hover", empty_sb)
	add_theme_stylebox_override("pressed", empty_sb)
	add_theme_stylebox_override("disabled", empty_sb)

	# Zero text under nodes (details shown cleanly on tap in EncounterPreviewPanel).
	_set_tag("", UIPalette.TEXT_MUTED)

	if not revealed:
		icon = _medallion_for_type(EncounterNodeData.EncounterType.MYSTERY, true)
		text = ""
		tooltip_text = "Unknown\nAdvance closer to scout this location."
		if can_click:
			_visual_state = _VisualState.AVAILABLE
			modulate = Color(0.96, 0.92, 0.86, 0.98)
		else:
			_visual_state = _VisualState.LOCKED
			modulate = Color(0.74, 0.72, 0.76, 0.90)
		_sync_frame_backdrop()
		queue_redraw()
		return

	text = ""
	tooltip_text = "%s (%s)\n%s" % [node.title, _type_name(node.encounter_type), node.subtitle]

	match node.state:
		DungeonMapNode.NodeState.COMPLETED:
			_visual_state = _VisualState.COMPLETED
			icon = _start_waypoint_tex(true) if node.row == 0 else _medallion_for_type(node.encounter_type, false)
			modulate = Color(0.84, 0.86, 0.84, 0.96)
		DungeonMapNode.NodeState.CURRENT:
			_visual_state = _VisualState.CURRENT
			# HeroMapToken stands atop the 16-bit isometric runic stone waypoint pedestal!
			icon = _start_waypoint_tex(false)
			modulate = Color.WHITE
		DungeonMapNode.NodeState.AVAILABLE:
			_visual_state = _VisualState.BOSS_AVAILABLE if is_boss else _VisualState.AVAILABLE
			icon = _medallion_for_type(node.encounter_type, false)
			_start_pulse(Color(1.08, 1.05, 0.98, 1.0))
		DungeonMapNode.NodeState.SPECIAL:
			_visual_state = _VisualState.SPECIAL
			icon = _medallion_for_type(node.encounter_type, false)
			_start_pulse(Color(1.08, 0.98, 1.12, 1.0))
		_:
			_visual_state = _VisualState.LOCKED
			icon = _medallion_for_type(node.encounter_type, false)
			modulate = Color(0.76, 0.74, 0.78, 0.92)

	_sync_frame_backdrop()
	queue_redraw()


func _sync_frame_backdrop() -> void:
	if _frame_backdrop == null:
		return
	var accent := _accent_for_type(map_node.encounter_type) if (map_node != null and is_revealed) else UIPalette.FOCUS_GOLD
	_frame_backdrop.configure(_visual_state, _is_boss_visual, accent, _aura_phase)


func _draw() -> void:
	if map_node == null:
		return
	if _visual_state == _VisualState.COMPLETED:
		# Planted Emerald & Gold conquered pennant at bottom-right of cleared landmark
		# (Row 0 starting plinth uses landmark_start_cleared.png which already carries its own emerald banner)
		if map_node.row > 0:
			_draw_conquered_flag(Vector2(floorf(size.x - 13.0), floorf(size.y - 17.0)))
	elif _can_click_visual and (_visual_state == _VisualState.AVAILABLE or _visual_state == _VisualState.BOSS_AVAILABLE or _visual_state == _VisualState.SPECIAL):
		# Subtle bobbing golden/violet pixel chevron above reachable landmarks (replaces noisy NEXT text!)
		var bob := 0.0 if UIMotion.reduced_motion else floorf(sin(_aura_phase * TAU) * 2.0)
		var col := Color("#E0B8FF") if _visual_state == _VisualState.SPECIAL else (Color("#FF7868") if _visual_state == _VisualState.BOSS_AVAILABLE else Color("#FFE27A"))
		var cx := floorf(size.x * 0.5)
		var py := floorf(2.0 + bob)
		draw_rect(Rect2(cx - 5.0, py, 10.0, 2.0), Color("#140F1C"), true)
		draw_rect(Rect2(cx - 4.0, py + 2.0, 8.0, 2.0), Color("#140F1C"), true)
		draw_rect(Rect2(cx - 2.0, py + 4.0, 4.0, 2.0), Color("#140F1C"), true)
		draw_rect(Rect2(cx - 4.0, py + 1.0, 8.0, 1.0), Color("#FFF6C8"), true)
		draw_rect(Rect2(cx - 3.0, py + 2.0, 6.0, 1.0), col, true)
		draw_rect(Rect2(cx - 1.0, py + 3.0, 2.0, 2.0), col, true)
	elif _visual_state == _VisualState.LOCKED and not is_revealed:
		_draw_padlock_emblem(Vector2(floorf(size.x * 0.5), floorf(size.y * 0.5 + 4.0)), false)


func _draw_conquered_flag(origin: Vector2) -> void:
	var ox := floorf(origin.x)
	var oy := floorf(origin.y)
	# Pole + gold finial
	draw_rect(Rect2(ox - 1, oy - 1, 4, 15), Color("#140F1C"), true)
	draw_rect(Rect2(ox, oy, 2, 13), Color("#D9B46C"), true)
	draw_rect(Rect2(ox, oy, 1, 2), Color("#FFF4B8"), true)
	# Emerald victory pennant with gold trim
	draw_rect(Rect2(ox + 2, oy, 10, 8), Color("#140F1C"), true)
	draw_rect(Rect2(ox + 2, oy + 1, 8, 6), Color("#2BA85E"), true)
	draw_rect(Rect2(ox + 2, oy + 1, 8, 2), Color("#5EE896"), true)
	draw_rect(Rect2(ox + 4, oy + 3, 4, 2), Color("#FFE27A"), true)


func _draw_pixel_crown_badge(center: Vector2) -> void:
	# Bright emerald & gold 16-bit pixel crown centered on the completed medallion
	var ox := floorf(center.x) - 8.0
	var oy := floorf(center.y) - 6.0
	var outline := Color("#16100C")
	var gold_dark := Color("#B87B1E")
	var gold_mid := Color("#F5C242")
	var gold_hi := Color("#FFF2A6")
	var em_dark := Color("#1D7A46")
	var em_bright := Color("#4BE88A")

	# Dark pixel outline silhouette
	draw_rect(Rect2(ox + 1, oy + 2, 14, 10), outline, true)
	draw_rect(Rect2(ox + 0, oy + 1, 4, 8), outline, true)
	draw_rect(Rect2(ox + 6, oy + 0, 4, 8), outline, true)
	draw_rect(Rect2(ox + 12, oy + 1, 4, 8), outline, true)

	# Crown base band
	draw_rect(Rect2(ox + 2, oy + 8, 12, 3), gold_dark, true)
	draw_rect(Rect2(ox + 2, oy + 6, 12, 2), gold_mid, true)
	draw_rect(Rect2(ox + 3, oy + 6, 10, 1), gold_hi, true)

	# Three golden crown prongs
	draw_rect(Rect2(ox + 1, oy + 2, 2, 5), gold_mid, true)
	draw_rect(Rect2(ox + 1, oy + 2, 1, 2), gold_hi, true)
	draw_rect(Rect2(ox + 7, oy + 1, 2, 6), gold_mid, true)
	draw_rect(Rect2(ox + 7, oy + 1, 1, 3), gold_hi, true)
	draw_rect(Rect2(ox + 13, oy + 2, 2, 5), gold_mid, true)
	draw_rect(Rect2(ox + 13, oy + 2, 1, 2), gold_hi, true)

	# Mid bridge connecting prongs
	draw_rect(Rect2(ox + 3, oy + 5, 4, 2), gold_mid, true)
	draw_rect(Rect2(ox + 9, oy + 5, 4, 2), gold_mid, true)

	# Emerald gems (center large jewel + 2 flanking gems)
	draw_rect(Rect2(ox + 7, oy + 7, 2, 3), em_dark, true)
	draw_rect(Rect2(ox + 7, oy + 7, 2, 2), em_bright, true)
	draw_rect(Rect2(ox + 3, oy + 8, 2, 2), em_bright, true)
	draw_rect(Rect2(ox + 11, oy + 8, 2, 2), em_bright, true)


func _draw_padlock_emblem(center: Vector2, compact: bool) -> void:
	var lock_tex := UIDesignSystem.get_kit_tex("icon_hold_lock.png")
	if lock_tex != null:
		var lsz := Vector2(12, 12) if compact else Vector2(14, 14)
		var pos := Vector2(floorf(center.x - lsz.x * 0.5), floorf(center.y - lsz.y * 0.5))
		# Crisp dark-iron backing plate so the padlock pops over any medallion
		draw_rect(Rect2(pos - Vector2(2, 2), lsz + Vector2(4, 4)), Color("#141018", 0.94), true)
		draw_rect(Rect2(pos - Vector2(1, 1), lsz + Vector2(2, 2)), Color("#3B3444", 0.92), true)
		draw_texture_rect(lock_tex, Rect2(pos, lsz), false, Color(0.95, 0.93, 0.90, 1.0))
		return

	# Procedural crisp pixel padlock fallback
	var ox := floorf(center.x) - 5.0
	var oy := floorf(center.y) - 6.0
	var iron_out := Color("#120E16")
	var iron_mid := Color("#5A5566")
	var iron_hi := Color("#9A94A8")
	var keyhole := Color("#18131E")
	draw_rect(Rect2(ox + 2, oy + 0, 6, 5), iron_out, true)
	draw_rect(Rect2(ox + 3, oy + 1, 4, 4), iron_hi, true)
	draw_rect(Rect2(ox + 4, oy + 2, 2, 3), iron_out, true)
	draw_rect(Rect2(ox + 0, oy + 4, 10, 8), iron_out, true)
	draw_rect(Rect2(ox + 1, oy + 5, 8, 6), iron_mid, true)
	draw_rect(Rect2(ox + 1, oy + 5, 8, 1), iron_hi, true)
	draw_rect(Rect2(ox + 4, oy + 7, 2, 3), keyhole, true)


class _SpikedMedallionFrame extends Control:
	var _state: int = _VisualState.LOCKED
	var _is_boss: bool = false
	var _accent: Color = UIPalette.FOCUS_GOLD
	var _phase: float = 0.0

	func configure(state: int, is_boss: bool, accent: Color, phase: float) -> void:
		_state = state
		_is_boss = is_boss
		_accent = accent
		_phase = phase
		queue_redraw()

	func set_phase(phase: float) -> void:
		_phase = phase
		queue_redraw()

	func _draw() -> void:
		var cx := floorf(size.x * 0.5)
		var ground_y := floorf(size.y - 9.0)
		var rx := 22.0 if _is_boss else 18.0
		var ry := 9.0 if _is_boss else 7.0
		var pulse := 0.85 if UIMotion.reduced_motion else (0.72 + 0.28 * sin(_phase * TAU))

		# 1. Grounded elliptical pixel drop shadow anchoring the landmark onto the terrain
		_draw_pixel_ellipse(Vector2(cx, ground_y + 1.0), rx + 3.0, ry + 2.0, Color(0.03, 0.02, 0.05, 0.52))

		# 2. Current Hero Location: subtle warm runic aura beneath the isometric stone waypoint pedestal
		if _state == _VisualState.CURRENT:
			_draw_pixel_ellipse(Vector2(cx, ground_y), rx + 3.0, ry + 2.0, Color("#D98626", 0.32 * pulse))
			_draw_pixel_ellipse_ring(Vector2(cx, ground_y), rx + 2.0, ry + 1.0, Color("#FFE07A", 0.82 * pulse))
			return

		# 3. Reachable Landmarks: flat pulsing ground-level compass ring beneath the structure (zero cog teeth!)
		var is_active := _state == _VisualState.AVAILABLE \
			or _state == _VisualState.SPECIAL \
			or _state == _VisualState.BOSS_AVAILABLE
		if is_active:
			var ring_col := Color("#FFE07A", 0.90 * pulse)
			var glow_col := Color("#D98626", 0.44 * pulse)
			if _state == _VisualState.SPECIAL:
				ring_col = Color("#D69BFF", 0.90 * pulse)
				glow_col = Color("#7A34C4", 0.44 * pulse)
			elif _state == _VisualState.BOSS_AVAILABLE or _is_boss:
				ring_col = Color("#FF6A4D", 0.95 * pulse)
				glow_col = Color("#B81E24", 0.50 * pulse)
			_draw_pixel_ellipse(Vector2(cx, ground_y), rx + 4.0, ry + 3.0, glow_col)
			_draw_pixel_ellipse_ring(Vector2(cx, ground_y), rx + 2.0, ry + 1.0, ring_col)

	func _draw_pixel_ellipse(center: Vector2, rx: float, ry: float, col: Color) -> void:
		var ryi := maxi(1, int(floorf(ry)))
		for dy in range(-ryi, ryi + 1):
			var ny := float(dy) / maxf(1.0, ry)
			var span := floorf(rx * sqrt(maxf(0.0, 1.0 - ny * ny)))
			if span >= 1.0:
				draw_rect(Rect2(floorf(center.x - span), floorf(center.y + float(dy)), span * 2.0, 1.0), col, true)

	func _draw_pixel_ellipse_ring(center: Vector2, rx: float, ry: float, col: Color) -> void:
		var steps := 28
		for i in range(steps):
			var ang := TAU * float(i) / float(steps)
			var px := floorf(center.x + cos(ang) * rx)
			var py := floorf(center.y + sin(ang) * ry)
			draw_rect(Rect2(px, py, 2.0, 2.0), col, true)


func _set_tag(txt: String, col: Color) -> void:
	if _tag_label == null:
		return
	_tag_label.text = txt
	_tag_label.visible = not txt.is_empty()
	_tag_label.add_theme_color_override("font_color", col)
	_tag_label.add_theme_color_override("font_outline_color", UIPalette.BORDER_IRON_DARK)
	_tag_label.add_theme_constant_override("outline_size", 3)


func _start_pulse(peak_mod: Color) -> void:
	if not is_inside_tree() or UIMotion.reduced_motion:
		return
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(self, "modulate", peak_mod, 0.55)
	_pulse_tween.tween_property(self, "modulate", Color.WHITE, 0.55)


func _accent_for_type(et: EncounterNodeData.EncounterType) -> Color:
	# R4: Per-type border accent for available RPG map nodes
	match et:
		EncounterNodeData.EncounterType.NORMAL:
			return UIPalette.PARCHMENT_LIGHT
		EncounterNodeData.EncounterType.ELITE:
			return Color("#F28C38")
		EncounterNodeData.EncounterType.BOSS:
			return Color("#E04A4A")
		EncounterNodeData.EncounterType.TREASURE:
			return UIPalette.FOCUS_GOLD
		EncounterNodeData.EncounterType.MERCHANT:
			return Color("#56C271")
		EncounterNodeData.EncounterType.REST:
			return UIPalette.TEXT_MANA
		EncounterNodeData.EncounterType.MYSTERY:
			return Color("#C278FF")
		_:
			return UIPalette.FOCUS_GOLD


func _start_waypoint_tex(cleared: bool = false) -> Texture2D:
	var p := "res://assets/sprites/map/nodes/landmark_start_cleared.png" if cleared else "res://assets/sprites/map/nodes/landmark_start.png"
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	var fallback := "res://assets/sprites/map/nodes/landmark_start.png"
	if ResourceLoader.exists(fallback):
		return load(fallback) as Texture2D
	return _medallion_for_type(EncounterNodeData.EncounterType.NORMAL, false)


func _medallion_for_type(et: EncounterNodeData.EncounterType, fogged: bool = false) -> Texture2D:
	if fogged:
		var myst_path := "res://assets/sprites/map/nodes/landmark_mystery.png"
		if ResourceLoader.exists(myst_path):
			return load(myst_path) as Texture2D
		return UIDesignSystem.get_ui_icon(&"prism")
	var key := "combat"
	match et:
		EncounterNodeData.EncounterType.NORMAL: key = "combat"
		EncounterNodeData.EncounterType.ELITE: key = "elite"
		EncounterNodeData.EncounterType.BOSS: key = "boss"
		EncounterNodeData.EncounterType.TREASURE: key = "treasure"
		EncounterNodeData.EncounterType.MERCHANT: key = "merchant"
		EncounterNodeData.EncounterType.REST: key = "rest"
		EncounterNodeData.EncounterType.MYSTERY: key = "mystery"
	var lpath := "res://assets/sprites/map/nodes/landmark_%s.png" % key
	if ResourceLoader.exists(lpath):
		return load(lpath) as Texture2D
	return _icon_for_type(et)


func _icon_for_type(et: EncounterNodeData.EncounterType) -> Texture2D:
	match et:
		EncounterNodeData.EncounterType.NORMAL:
			return UIDesignSystem.get_ui_icon(&"normal")
		EncounterNodeData.EncounterType.ELITE:
			return UIDesignSystem.get_ui_icon(&"elite")
		EncounterNodeData.EncounterType.BOSS:
			return UIDesignSystem.get_ui_icon(&"boss")
		EncounterNodeData.EncounterType.TREASURE:
			return UIDesignSystem.get_ui_icon(&"treasure")
		EncounterNodeData.EncounterType.MERCHANT:
			return UIDesignSystem.get_ui_icon(&"merchant")
		EncounterNodeData.EncounterType.REST:
			return UIDesignSystem.get_ui_icon(&"rest")
		EncounterNodeData.EncounterType.MYSTERY:
			return UIDesignSystem.get_ui_icon(&"prism")
	return UIDesignSystem.get_ui_icon(&"normal")


func _type_name(et: EncounterNodeData.EncounterType) -> String:
	match et:
		EncounterNodeData.EncounterType.NORMAL: return "Combat"
		EncounterNodeData.EncounterType.ELITE: return "Elite"
		EncounterNodeData.EncounterType.BOSS: return "Floor Boss"
		EncounterNodeData.EncounterType.TREASURE: return "Treasure"
		EncounterNodeData.EncounterType.MERCHANT: return "Merchant"
		EncounterNodeData.EncounterType.REST: return "Rest Area"
		EncounterNodeData.EncounterType.MYSTERY: return "Mystery Event"
	return "Encounter"
