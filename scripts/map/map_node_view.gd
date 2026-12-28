extends Button
class_name MapNodeView

signal node_clicked(map_node: DungeonMapNode)

var map_node: DungeonMapNode = null
var is_revealed: bool = true
var _pulse_tween: Tween
var _tag_label: Label


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_PASS
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	expand_icon = true
	# R3: Hide default button focus outline so only RPG gold brackets mark selection
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	pressed.connect(func() -> void:
		if map_node != null:
			HapticsHelper.tap()
			node_clicked.emit(map_node)
	)
	UIDesignSystem.attach_press_feedback(self)

	_tag_label = Label.new()
	_tag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag_label.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	_tag_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_tag_label.offset_top = -12
	_tag_label.offset_bottom = 2
	add_child(_tag_label)


func bind_node(node: DungeonMapNode, allow_selection: bool = true, revealed: bool = true) -> void:
	map_node = node
	is_revealed = revealed
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	scale = Vector2.ONE
	modulate = Color.WHITE

	if node == null:
		return

	var is_boss := node.encounter_type == EncounterNodeData.EncounterType.BOSS
	var sz := Vector2(58, 54) if (is_boss and revealed) else Vector2(48, 46)
	custom_minimum_size = sz
	size = sz
	pivot_offset = sz * 0.5

	# Allow tapping ANY node to inspect its encounter details & plan your route;
	# actual entry is still gated by allow_selection and node.is_selectable().
	disabled = false
	var can_click := allow_selection and node.is_selectable()
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (can_click or node.state != DungeonMapNode.NodeState.COMPLETED) else Control.CURSOR_ARROW

	if not revealed:
		icon = UIDesignSystem.get_ui_icon(&"prism")
		text = ""
		tooltip_text = "Unknown\nAdvance closer to scout this location."
		var fog_bg := Color("#231D2D") if can_click else Color("#181320")
		var fog_border := Color("#8B7D9E") if can_click else Color("#433952")
		var fog_box := UIPalette.make_pixel_box(fog_bg, fog_border, 2 if can_click else 1, 2, 4, 4)
		var fog_hov := UIPalette.make_pixel_box(fog_bg.lightened(0.12), Color("#A696BA"), 2, 2, 4, 4)
		add_theme_stylebox_override("normal", fog_box)
		add_theme_stylebox_override("hover", fog_hov)
		add_theme_stylebox_override("disabled", fog_box)
		modulate = Color(0.68, 0.66, 0.76, 0.88) if can_click else Color(0.56, 0.54, 0.64, 0.78)
		_set_tag("NEXT" if can_click else "?", Color("#B6A8CC") if can_click else UIPalette.TEXT_MUTED)
		return

	icon = _icon_for_type(node.encounter_type)
	text = ""
	tooltip_text = "%s (%s)\n%s" % [node.title, _type_name(node.encounter_type), node.subtitle]

	match node.state:
		DungeonMapNode.NodeState.COMPLETED:
			var box := UIPalette.make_pixel_box(Color("#2D2534"), Color("#8C7654"), 2, 3, 4, 4)
			add_theme_stylebox_override("normal", box)
			add_theme_stylebox_override("disabled", box)
			modulate = Color(0.80, 0.78, 0.72, 0.85)
			_set_tag("OK", Color("#C9B48C"))
		DungeonMapNode.NodeState.CURRENT:
			var cur_box := UIDesignSystem.make_3d_pixel_box(Color("#4E3524"), UIPalette.FOCUS_GOLD, 4, 4, false)
			add_theme_stylebox_override("normal", cur_box)
			add_theme_stylebox_override("hover", cur_box)
			add_theme_stylebox_override("disabled", cur_box)
			_set_tag("YOU", UIPalette.TEXT_GOLD)
			_start_pulse(Color(1.22, 1.16, 0.92, 1.0))
		DungeonMapNode.NodeState.AVAILABLE:
			var avail_bg := Color("#6E2428") if is_boss else Color("#3D3248")
			var type_border := _accent_for_type(node.encounter_type)
			var avail_box := UIDesignSystem.make_3d_pixel_box(avail_bg, type_border, 4, 4, false)
			add_theme_stylebox_override("normal", avail_box)
			add_theme_stylebox_override("hover", UIDesignSystem.make_3d_pixel_box(avail_bg.lightened(0.15), UIPalette.TEXT_GOLD, 4, 4, false))
			add_theme_stylebox_override("pressed", UIDesignSystem.make_3d_pixel_box(avail_bg.darkened(0.15), UIPalette.BORDER_IRON_DARK, 4, 4, true))
			_set_tag("BOSS" if is_boss else "NEXT", type_border)
			_start_pulse(Color(1.15, 1.12, 0.95, 1.0))
		DungeonMapNode.NodeState.SPECIAL:
			var sp_box := UIDesignSystem.make_3d_pixel_box(Color("#41245A"), Color("#C278FF"), 4, 4, false)
			add_theme_stylebox_override("normal", sp_box)
			add_theme_stylebox_override("hover", UIDesignSystem.make_3d_pixel_box(Color("#543074"), UIPalette.FOCUS_GOLD, 4, 4, false))
			_set_tag("?", Color("#E0B8FF"))
			_start_pulse(Color(1.18, 0.96, 1.25, 1.0))
		_:
			var lock_box := UIPalette.make_pixel_box(Color("#1F1926"), Color("#4A3F58"), 1, 2, 4, 4)
			var lock_hov := UIPalette.make_pixel_box(Color("#2D2538"), Color("#8A7B9E"), 1, 2, 4, 4)
			add_theme_stylebox_override("normal", lock_box)
			add_theme_stylebox_override("hover", lock_hov)
			add_theme_stylebox_override("disabled", lock_box)
			modulate = Color(0.72, 0.70, 0.78, 0.86)
			_set_tag("BOSS" if is_boss else "", UIPalette.TEXT_MUTED)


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
