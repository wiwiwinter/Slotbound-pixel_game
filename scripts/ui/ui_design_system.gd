class_name UIDesignSystem
extends RefCounted

# Centralized 3D-bevel dark-fantasy pixel-art UI design system for Devil's Gamble.

const FONT_BODY := 12
const FONT_CAPTION := 11
const FONT_FLOOR := 10
const FONT_NUMBER_SIZE := 12

static var _number_font: Font = null
static var _frame_tex_cache: Dictionary = {}


static func _get_frame_tex(path: String) -> Texture2D:
	if _frame_tex_cache.has(path):
		return _frame_tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		_frame_tex_cache[path] = tex
		return tex
	return null


static func make_9slice_box(
	tex_path: String,
	slice_px: float = 12.0,
	pad_h: int = 8,
	pad_v: int = 5,
	modulate_col: Color = Color.WHITE
) -> StyleBox:
	var tex := _get_frame_tex(tex_path)
	if tex == null:
		return make_3d_pixel_box(UIPalette.BG_HUD, UIPalette.FOCUS_GOLD, pad_h, pad_v, false)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = slice_px
	sb.texture_margin_right = slice_px
	sb.texture_margin_top = slice_px
	sb.texture_margin_bottom = slice_px
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.modulate_color = modulate_col
	return sb


static func style_parchment_panel(panel: PanelContainer, pad_h: int = 4, pad_v: int = 3) -> void:
	if panel == null:
		return
	panel.add_theme_stylebox_override("panel", make_9slice_box("res://assets/sprites/ui/frames/panel_parchment_scroll.png", 12.0, pad_h, pad_v))


static func style_grimoire_page(panel: PanelContainer, pad_h: int = 10, pad_v: int = 8) -> void:
	if panel == null:
		return
	panel.add_theme_stylebox_override("panel", make_9slice_box("res://assets/sprites/ui/frames/panel_grimoire_page.png", 12.0, pad_h, pad_v))


static func style_cabinet_panel(panel: PanelContainer, pad_h: int = 10, pad_v: int = 8) -> void:
	if panel == null:
		return
	var chassis_tex := get_kit_tex("slot_cabinet_chassis.png")
	if chassis_tex != null:
		var csb := StyleBoxTexture.new()
		csb.texture = chassis_tex
		csb.texture_margin_left = 10.0
		csb.texture_margin_right = 10.0
		csb.texture_margin_top = 10.0
		csb.texture_margin_bottom = 10.0
		csb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		csb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		csb.content_margin_left = float(pad_h)
		csb.content_margin_right = float(pad_h)
		csb.content_margin_top = float(pad_v)
		csb.content_margin_bottom = float(pad_v)
		panel.add_theme_stylebox_override("panel", csb)
	else:
		panel.add_theme_stylebox_override("panel", make_9slice_box("res://assets/sprites/ui/frames/panel_cabinet_wood.png", 12.0, pad_h, pad_v))


static func make_socket_box(pad_h: int = 4, pad_v: int = 4, modulate_col: Color = Color.WHITE) -> StyleBox:
	return make_9slice_box("res://assets/sprites/ui/frames/socket_stone_empty.png", 12.0, pad_h, pad_v, modulate_col)


static func get_kit_tex(filename: String) -> Texture2D:
	return _get_frame_tex("res://assets/sprites/ui/kit/" + filename)


static func make_crimson_ribbon_box(pad_h: int = 16, pad_v: int = 2) -> StyleBox:
	var tex := get_kit_tex("ribbon_crimson_banner.png")
	if tex == null:
		return make_3d_pixel_box(Color("#8F1D2C"), Color("#E6A832"), pad_h, pad_v, false)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 28.0
	sb.texture_margin_right = 28.0
	sb.texture_margin_top = 6.0
	sb.texture_margin_bottom = 14.0
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v + 9
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return sb


static func make_active_gold_socket_box(pad_h: int = 4, pad_v: int = 4) -> StyleBox:
	return make_9slice_box("res://assets/sprites/ui/frames/socket_gold_active.png", 10.0, pad_h, pad_v)


static func make_round_bronze_socket_box(pad_h: int = 8, pad_v: int = 8, modulate_col: Color = Color.WHITE) -> StyleBox:
	var tex := _get_frame_tex("res://assets/sprites/ui/frames/socket_round_bronze.png")
	if tex == null:
		return make_socket_box(pad_h, pad_v, modulate_col)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 0.0
	sb.texture_margin_right = 0.0
	sb.texture_margin_top = 0.0
	sb.texture_margin_bottom = 0.0
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.modulate_color = modulate_col
	return sb


static func attach_ornate_hp_bar(bar: ProgressBar, is_enemy: bool = false) -> NinePatchRect:
	if bar == null:
		return null
	var existing := bar.get_node_or_null("OrnateHpBezel") as NinePatchRect
	if existing != null:
		existing.modulate = Color(1.06, 0.86, 0.88, 1.0) if is_enemy else Color.WHITE
		return existing
	var bezel_tex := get_kit_tex("hp_bar_bezel.png")
	if bezel_tex == null:
		return null
	var bezel := NinePatchRect.new()
	bezel.name = "OrnateHpBezel"
	bezel.texture = bezel_tex
	bezel.draw_center = false
	bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bezel.patch_margin_left = 8
	bezel.patch_margin_right = 10
	bezel.patch_margin_top = 4
	bezel.patch_margin_bottom = 4
	bezel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bezel.modulate = Color(1.06, 0.86, 0.88, 1.0) if is_enemy else Color.WHITE
	bar.add_child(bezel)
	return bezel


static func get_number_font() -> Font:
	if _number_font == null:
		if ResourceLoader.exists("res://assets/fonts/jersey10.ttf"):
			_number_font = load("res://assets/fonts/jersey10.ttf") as Font
		if _number_font == null:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Roboto", "Segoe UI", "Arial", "sans-serif"])
			sf.font_weight = 700
			_number_font = sf
	return _number_font


static func style_modal_card(panel: PanelContainer, title_label: Label = null, pad_h: int = 12, pad_v: int = 10) -> void:
	if panel != null:
		style_cabinet_panel(panel, pad_h, pad_v)
	if title_label != null:
		title_label.custom_minimum_size = Vector2(0, 32)
		title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title_label.add_theme_stylebox_override("normal", make_crimson_ribbon_box(16, 2))
		title_label.add_theme_color_override("font_color", Color("#FFF3D6"))
		title_label.add_theme_color_override("font_outline_color", Color("#3A0A12"))
		title_label.add_theme_constant_override("outline_size", 3)
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func apply_number_font(ctrl: Control, size_px: int = -1) -> void:
	if ctrl == null:
		return
	ctrl.add_theme_font_override("font", get_number_font())
	if size_px > 0:
		ctrl.add_theme_font_size_override("font_size", maxi(13, size_px + 3))

const RARITY_BADGES := {
	0: "C",
	1: "U",
	2: "R",
	3: "E",
	4: "L*",
}

const RARITY_COLORS := {
	0: Color("#9AA3AD"), # Common (Steel)
	1: Color("#4CC970"), # Uncommon (Emerald)
	2: Color("#58C4DD"), # Rare (Arcane Cyan)
	3: Color("#C278FF"), # Epic (Amethyst)
	4: Color("#F5B942"), # Legendary / Mythic (Gold)
}

const CLASS_ACCENTS := {
	"ironclad": Color("#5B8FD9"),
	"stormcaller": Color("#58C4DD"),
	"gilded_rogue": Color("#C84B6E"),
	"paladin": Color("#F5C76B"),
	"warlock": Color("#A855F7"),
}

const UI_ICON_PATHS := {
	&"normal": "res://assets/sprites/ui/icons/icon_normal_combat.png",
	&"elite": "res://assets/sprites/ui/icons/icon_elite_combat.png",
	&"boss": "res://assets/sprites/ui/icons/icon_boss_combat.png",
	&"treasure": "res://assets/sprites/ui/icons/icon_treasure.png",
	&"merchant": "res://assets/sprites/ui/icons/icon_merchant.png",
	&"rest": "res://assets/sprites/ui/icons/icon_rest.png",
	&"blood_altar": "res://assets/sprites/ui/icons/icon_blood_altar.png",
	&"forge": "res://assets/sprites/ui/icons/icon_forge.png",
	&"prism": "res://assets/sprites/ui/icons/icon_prism.png",
	&"upgrade": "res://assets/sprites/ui/icons/icon_upgrade.png",
	&"heal": "res://assets/sprites/ui/icons/icon_heal.png",
}


static func get_ui_icon(icon_id: StringName) -> Texture2D:
	var p := String(UI_ICON_PATHS.get(icon_id, ""))
	if not p.is_empty() and ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null


static func make_3d_pixel_box(
	bg: Color,
	border_color: Color,
	pad_h: int = 8,
	pad_v: int = 5,
	pressed: bool = false
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border_color
	box.border_width_left = 2
	box.border_width_right = 2
	box.border_width_top = 2
	box.border_width_bottom = 2 if pressed else 4
	box.set_corner_radius_all(0)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v + (2 if pressed else 0)
	box.content_margin_bottom = maxi(2, pad_v - (1 if pressed else 0))
	box.shadow_color = Color(0.03, 0.02, 0.05, 0.72)
	box.shadow_size = 0
	box.shadow_offset = Vector2(0, 0 if pressed else 2)
	box.anti_aliasing = false
	return box


static func style_card(
	panel: PanelContainer,
	border_color: Color = UIPalette.FOCUS_GOLD,
	bg_color: Color = UIPalette.BG_HUD,
	pad_h: int = 10,
	pad_v: int = 8
) -> void:
	if panel == null:
		return
	var tex := _get_frame_tex("res://assets/sprites/ui/frames/panel_ornate_card.png")
	if tex != null and border_color == UIPalette.FOCUS_GOLD:
		panel.add_theme_stylebox_override(
			"panel",
			make_9slice_box("res://assets/sprites/ui/frames/panel_ornate_card.png", 12.0, pad_h, pad_v)
		)
		return
	var box := make_3d_pixel_box(bg_color, border_color, pad_h, pad_v, false)
	box.shadow_size = 4
	box.shadow_offset = Vector2(0, 4)
	panel.add_theme_stylebox_override("panel", box)


static func style_recessed_box(
	panel: PanelContainer,
	border_color: Color = UIPalette.BORDER_IRON_DARK,
	pad_h: int = 8,
	pad_v: int = 5
) -> void:
	if panel == null:
		return
	var tex_path := "res://assets/sprites/ui/frames/panel_recessed_well.png"
	if border_color != UIPalette.BORDER_IRON_DARK:
		# Pick textured Brass-Oak or Crimson-Oak instead of falling back to flat solid purple!
		if border_color.r > 0.72 and border_color.g < 0.58 and border_color.b < 0.58:
			tex_path = "res://assets/sprites/ui/frames/panel_recessed_well_crimson.png"
		else:
			tex_path = "res://assets/sprites/ui/frames/panel_recessed_well_gold.png"
	if _get_frame_tex(tex_path) != null:
		panel.add_theme_stylebox_override(
			"panel",
			make_9slice_box(tex_path, 12.0, pad_h, pad_v)
		)
		return
	var box := UIPalette.make_pixel_box(UIPalette.BG_CABINET_RECESSED, border_color, 2, 2, pad_h, pad_v)
	box.border_width_top = 3
	panel.add_theme_stylebox_override("panel", box)


static func _make_plaque_9slice(tex_path: String, pad_h: int, pad_v: int, modulate_col: Color, side_slice: float = 8.0) -> StyleBox:
	var tex := _get_frame_tex(tex_path)
	if tex == null:
		return make_3d_pixel_box(UIPalette.BG_HUD, UIPalette.FOCUS_GOLD, pad_h, pad_v, false)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = side_slice
	sb.texture_margin_right = side_slice
	sb.texture_margin_top = 10.0
	sb.texture_margin_bottom = 10.0
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.modulate_color = modulate_col
	return sb


static func style_button(btn: Button, variant: StringName = &"stone") -> void:
	if btn == null:
		return
	var base_tex := "res://assets/sprites/ui/frames/btn_stone_normal.png"
	var hov_tex := "res://assets/sprites/ui/frames/btn_stone_hover.png"
	var prs_tex := "res://assets/sprites/ui/frames/btn_stone_pressed.png"
	var font_col := UIPalette.TEXT_PRIMARY
	var plaque_pad_h := 10
	var side_slice := 8.0

	match variant:
		&"menu_plaque":
			base_tex = "res://assets/sprites/ui/frames/btn_hex_stone_normal.png"
			hov_tex = "res://assets/sprites/ui/frames/btn_hex_stone_hover.png"
			prs_tex = "res://assets/sprites/ui/frames/btn_hex_stone_pressed.png"
			font_col = UIPalette.TEXT_PRIMARY
			plaque_pad_h = 12
			side_slice = 16.0
		&"menu_plaque_gold":
			base_tex = "res://assets/sprites/ui/frames/btn_hex_gold_normal.png"
			hov_tex = "res://assets/sprites/ui/frames/btn_hex_gold_hover.png"
			prs_tex = "res://assets/sprites/ui/frames/btn_hex_gold_pressed.png"
			font_col = Color("#1C1018")
			plaque_pad_h = 12
			side_slice = 16.0
		&"primary", &"amber":
			base_tex = "res://assets/sprites/ui/frames/btn_gold_ruby_normal.png"
			hov_tex = "res://assets/sprites/ui/frames/btn_gold_ruby_hover.png"
			prs_tex = "res://assets/sprites/ui/frames/btn_gold_ruby_pressed.png"
			font_col = Color("#1C1018")
		&"selected", &"arcane":
			base_tex = "res://assets/sprites/ui/frames/btn_cyan_diamond_normal.png"
			hov_tex = "res://assets/sprites/ui/frames/btn_cyan_diamond_hover.png"
			prs_tex = "res://assets/sprites/ui/frames/btn_cyan_diamond_pressed.png"
			font_col = Color("#FFF4D2")
		&"emerald":
			base_tex = "res://assets/sprites/ui/frames/btn_emerald_bronze_normal.png"
			hov_tex = "res://assets/sprites/ui/frames/btn_emerald_bronze_hover.png"
			prs_tex = "res://assets/sprites/ui/frames/btn_emerald_bronze_pressed.png"
			font_col = Color("#E6FFF0")
		&"danger":
			base_tex = "res://assets/sprites/ui/frames/btn_crimson_iron_normal.png"
			hov_tex = "res://assets/sprites/ui/frames/btn_crimson_iron_hover.png"
			prs_tex = "res://assets/sprites/ui/frames/btn_crimson_iron_pressed.png"
			font_col = UIPalette.TEXT_ON_CRIMSON
		_:
			pass

	var norm: StyleBox = _make_plaque_9slice(base_tex, plaque_pad_h, 5, Color.WHITE, side_slice)
	var hov: StyleBox = _make_plaque_9slice(hov_tex, plaque_pad_h, 5, Color.WHITE, side_slice)
	var prs: StyleBox = _make_plaque_9slice(prs_tex, plaque_pad_h, 6, Color.WHITE, side_slice)
	var dis: StyleBox = _make_plaque_9slice("res://assets/sprites/ui/frames/btn_stone_normal.png", plaque_pad_h, 5, Color(0.56, 0.54, 0.60, 0.82), 8.0)
	var foc: StyleBox = _make_plaque_9slice(hov_tex, plaque_pad_h, 5, Color.WHITE, side_slice)

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_stylebox_override("focus", foc)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col)
	btn.add_theme_color_override("font_focus_color", font_col)
	btn.add_theme_color_override("font_pressed_color", font_col)
	btn.add_theme_color_override("font_disabled_color", Color("#C4BDD0"))


static func style_icon_button(btn: Button, variant: StringName = &"stone") -> void:
	# Family B — Compact 44..48px square/round icon buttons (never uses wide 16px gem-end-cap plaques).
	if btn == null:
		return
	var tex_path := "res://assets/sprites/ui/frames/socket_stone_empty.png"
	var font_col := UIPalette.TEXT_PRIMARY
	var slice_px := 10.0
	var pad := 6
	match variant:
		&"gold", &"primary", &"amber":
			tex_path = "res://assets/sprites/ui/frames/socket_gold_active.png"
			font_col = Color("#FFF4D2")
		&"crimson", &"danger":
			tex_path = "res://assets/sprites/ui/frames/socket_crimson_square.png"
			font_col = UIPalette.TEXT_ON_CRIMSON
		&"emerald":
			tex_path = "res://assets/sprites/ui/frames/socket_emerald_square.png"
			font_col = Color("#E6FFF0")
		&"round":
			tex_path = "res://assets/sprites/ui/frames/socket_round_bronze.png"
			font_col = Color("#FFF4D2")
			slice_px = 0.0
			pad = 8
		_:
			pass
	var norm: StyleBox = make_round_bronze_socket_box(pad, pad, Color.WHITE) if variant == &"round" else make_9slice_box(tex_path, slice_px, pad, pad, Color.WHITE)
	var hov: StyleBox = make_round_bronze_socket_box(pad, pad, Color(1.14, 1.10, 1.04, 1.0)) if variant == &"round" else make_9slice_box(tex_path, slice_px, pad, pad, Color(1.14, 1.10, 1.04, 1.0))
	var prs: StyleBox = make_round_bronze_socket_box(pad, pad, Color(0.84, 0.80, 0.76, 1.0)) if variant == &"round" else make_9slice_box(tex_path, slice_px, pad, pad, Color(0.84, 0.80, 0.76, 1.0))
	var dis: StyleBox = make_round_bronze_socket_box(pad, pad, Color(0.56, 0.54, 0.60, 0.80)) if variant == &"round" else make_9slice_box(tex_path, slice_px, pad, pad, Color(0.56, 0.54, 0.60, 0.80))
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_stylebox_override("focus", hov)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col)
	btn.add_theme_color_override("font_focus_color", font_col)
	btn.add_theme_color_override("font_pressed_color", font_col)
	btn.add_theme_color_override("font_disabled_color", Color("#C4BDD0"))


static func style_badge(panel: PanelContainer, label: Label, accent: Color) -> void:
	if panel != null:
		panel.add_theme_stylebox_override(
			"panel",
			make_3d_pixel_box(UIPalette.BG_CABINET_RECESSED, accent, 6, 2, false)
		)
	if label != null:
		label.add_theme_color_override("font_color", accent)


static func get_rarity_color(rarity: int) -> Color:
	match rarity:
		1:
			return UIPalette.semantic_color(&"heal")
		2:
			return UIPalette.semantic_color(&"rare")
		3:
			return UIPalette.semantic_color(&"epic")
		4:
			return UIPalette.semantic_color(&"legendary")
	return RARITY_COLORS.get(rarity, RARITY_COLORS[0])


static var _legendary_shine_mat: ShaderMaterial = null


static func apply_legendary_shine(icon_rect: TextureRect, is_legendary: bool) -> void:
	if icon_rect == null:
		return
	if not is_legendary or UIMotion.reduced_motion:
		if icon_rect.material == _legendary_shine_mat:
			icon_rect.material = null
		return
	if _legendary_shine_mat == null:
		var sh := load("res://assets/shaders/legendary_shine.gdshader") as Shader
		if sh != null:
			_legendary_shine_mat = ShaderMaterial.new()
			_legendary_shine_mat.shader = sh
	if _legendary_shine_mat != null:
		icon_rect.material = _legendary_shine_mat


static func apply_text_scale_recursive(node: Node, is_large: bool) -> void:
	if node == null:
		return
	if node is Control:
		var ctrl := node as Control
		if ctrl is Label or ctrl is Button or ctrl is RichTextLabel:
			if ctrl.has_theme_font_size_override("font_size") or ctrl.has_meta("_base_font_size"):
				var base_sz: int = int(ctrl.get_meta("_base_font_size")) if ctrl.has_meta("_base_font_size") else ctrl.get_theme_font_size("font_size")
				if not ctrl.has_meta("_base_font_size"):
					ctrl.set_meta("_base_font_size", base_sz)
				ctrl.add_theme_font_size_override("font_size", base_sz + (2 if is_large else 0))
	for child in node.get_children():
		apply_text_scale_recursive(child, is_large)


static func get_class_accent(class_id: String) -> Color:
	return CLASS_ACCENTS.get(class_id, UIPalette.FOCUS_GOLD)


static func style_rarity_card(panel: PanelContainer, rarity: int, selected: bool = false) -> void:
	if panel == null:
		return
	var col := UIPalette.FOCUS_GOLD if selected else get_rarity_color(rarity)
	var bg := UIPalette.BG_CABINET if selected else UIPalette.BG_CABINET_RECESSED
	panel.add_theme_stylebox_override(
		"panel",
		make_3d_pixel_box(bg, col, 6, 4, false)
	)


static func make_scroll_children_pass(root_node: Node) -> void:
	if root_node == null:
		return
	for child in root_node.get_children():
		if child is ScrollBar:
			continue
		if child is Control:
			var ctrl := child as Control
			if ctrl.mouse_filter == Control.MOUSE_FILTER_STOP:
				ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
		make_scroll_children_pass(child)


static func configure_touch_scroll(scroll: ScrollContainer) -> void:
	if scroll == null:
		return
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.scroll_deadzone = 8
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	make_scroll_children_pass(scroll)
	if not scroll.has_meta("_ds_scroll_pass_hooked"):
		scroll.set_meta("_ds_scroll_pass_hooked", true)
		scroll.child_entered_tree.connect(func(_c: Node) -> void:
			if is_instance_valid(scroll):
				make_scroll_children_pass.call_deferred(scroll)
		)
	var vbar := scroll.get_v_scroll_bar()
	if vbar != null:
		vbar.custom_minimum_size = Vector2(8, 0)
		vbar.add_theme_stylebox_override(
			"scroll",
			UIPalette.make_pixel_box(UIPalette.BG_CABINET_RECESSED, UIPalette.BORDER_IRON_DARK, 1, 2, 1, 1)
		)
		vbar.add_theme_stylebox_override(
			"grabber",
			UIPalette.make_pixel_box(UIPalette.FOCUS_GOLD, UIPalette.BORDER_IRON_DARK, 1, 2, 1, 1)
		)
		vbar.add_theme_stylebox_override(
			"grabber_highlight",
			UIPalette.make_pixel_box(UIPalette.TEXT_GOLD, UIPalette.BORDER_IRON_DARK, 1, 2, 1, 1)
		)


static func attach_press_feedback(btn: Button) -> void:
	if btn == null or btn.has_meta("_ds_press_bound"):
		return
	btn.set_meta("_ds_press_bound", true)
	btn.button_down.connect(func() -> void:
		if not btn.is_inside_tree():
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(0.96, 0.96), 0.05)
	)
	btn.button_up.connect(func() -> void:
		if not btn.is_inside_tree():
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.08)
	)
