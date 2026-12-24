class_name UIDesignSystem
extends RefCounted

# Centralized 3D-bevel dark-fantasy pixel-art UI design system for SLOTBOUND.

const FONT_BODY := 12
const FONT_CAPTION := 11
const FONT_FLOOR := 10
const FONT_NUMBER_SIZE := 12

static var _number_font: Font = null


static func get_number_font() -> Font:
	if _number_font == null:
		if ResourceLoader.exists("res://assets/fonts/silkscreen.ttf"):
			_number_font = load("res://assets/fonts/silkscreen.ttf") as Font
		if _number_font == null:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Roboto", "Segoe UI", "Arial", "sans-serif"])
			sf.font_weight = 700
			_number_font = sf
	return _number_font


static func apply_number_font(ctrl: Control, size_px: int = -1) -> void:
	if ctrl == null:
		return
	ctrl.add_theme_font_override("font", get_number_font())
	if size_px > 0:
		# Silkscreen is slightly wider per glyph than sans-serif; keep crisp 9-10px floor so nothing clips.
		ctrl.add_theme_font_size_override("font_size", maxi(10, size_px - 1))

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
	box.set_corner_radius_all(2)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v + (2 if pressed else 0)
	box.content_margin_bottom = maxi(2, pad_v - (1 if pressed else 0))
	box.shadow_color = Color(0.03, 0.02, 0.05, 0.65)
	box.shadow_size = 0 if pressed else 2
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
	var box := UIPalette.make_pixel_box(UIPalette.BG_CABINET_RECESSED, border_color, 2, 2, pad_h, pad_v)
	box.border_width_top = 3
	panel.add_theme_stylebox_override("panel", box)


static func style_button(btn: Button, variant: StringName = &"stone") -> void:
	if btn == null:
		return
	var norm_bg := UIPalette.TAB_STONE_IDLE
	var hov_bg := UIPalette.TAB_STONE_HOVER
	var prs_bg := UIPalette.BG_CABINET_RECESSED
	var border := UIPalette.TAB_STONE_BORDER
	var font_col := UIPalette.TEXT_PRIMARY

	match variant:
		&"primary":
			# Gold = primary action everywhere.
			norm_bg = Color("#E8A628")
			hov_bg = Color("#F5BC42")
			prs_bg = Color("#B57B18")
			border = Color("#FFF0A8")
			font_col = Color("#1C1018")
		&"amber":
			norm_bg = UIPalette.TAB_AMBER_ACTIVE
			hov_bg = UIPalette.FOCUS_GOLD
			prs_bg = Color("#B5742C")
			border = UIPalette.BORDER_IRON_DARK
			font_col = UIPalette.TAB_AMBER_INK
		&"selected":
			# Selected state = filled highlight, not another gold border.
			norm_bg = Color("#3D3254")
			hov_bg = Color("#4D4069")
			prs_bg = Color("#2C243D")
			border = Color("#8E7CC3")
			font_col = Color("#FFF4D2")
		&"danger":
			# Red = destructive actions only.
			norm_bg = Color("#7A1E28")
			hov_bg = Color("#962632")
			prs_bg = Color("#54131A")
			border = UIPalette.TEXT_HP
			font_col = UIPalette.TEXT_ON_CRIMSON
		_:
			pass

	var norm := make_3d_pixel_box(norm_bg, border, 8, 5, false)
	var hov := make_3d_pixel_box(hov_bg, border.lightened(0.15), 8, 5, false)
	var prs := make_3d_pixel_box(prs_bg, UIPalette.BORDER_IRON_DARK, 8, 5, true)
	var dis := UIPalette.make_pixel_box(Color("#2A2430"), UIPalette.BORDER_IRON_DARK, 1, 2, 8, 5)
	var foc := make_3d_pixel_box(hov_bg, UIPalette.FOCUS_GOLD, 8, 5, false)

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_stylebox_override("focus", foc)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col)
	btn.add_theme_color_override("font_focus_color", font_col)
	btn.add_theme_color_override("font_pressed_color", font_col)
	btn.add_theme_color_override("font_disabled_color", Color("#7D7584"))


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


static func configure_touch_scroll(scroll: ScrollContainer) -> void:
	if scroll == null:
		return
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.scroll_deadzone = 12
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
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
