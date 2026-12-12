class_name UIDesignSystem
extends RefCounted

# Centralized dark-fantasy pixel-art UI design system for SLOTBOUND.
# Provides consistent panel cards, button variants, rarity borders, badges, and tactile feedback.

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


static func style_card(
	panel: PanelContainer,
	border_color: Color = UIPalette.FOCUS_GOLD,
	bg_color: Color = UIPalette.BG_HUD,
	pad_h: int = 10,
	pad_v: int = 8
) -> void:
	if panel == null:
		return
	panel.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(bg_color, border_color, 2, 0, pad_h, pad_v)
	)


static func style_recessed_box(
	panel: PanelContainer,
	border_color: Color = UIPalette.BORDER_IRON_DARK,
	pad_h: int = 8,
	pad_v: int = 5
) -> void:
	if panel == null:
		return
	panel.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_CABINET_RECESSED, border_color, 1, 0, pad_h, pad_v)
	)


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
			norm_bg = UIPalette.ACCENT_CRIMSON
			hov_bg = UIPalette.ACCENT_CRIMSON_HOVER
			prs_bg = UIPalette.ACCENT_CRIMSON_PRESSED
			border = UIPalette.FOCUS_GOLD
			font_col = UIPalette.TEXT_ON_CRIMSON
		&"amber":
			norm_bg = UIPalette.TAB_AMBER_ACTIVE
			hov_bg = UIPalette.FOCUS_GOLD
			prs_bg = Color("#B5742C")
			border = UIPalette.BORDER_IRON_DARK
			font_col = UIPalette.TAB_AMBER_INK
		&"selected":
			norm_bg = UIPalette.BG_CABINET
			hov_bg = Color("#4B3D57")
			prs_bg = UIPalette.BG_CABINET_RECESSED
			border = UIPalette.FOCUS_GOLD
			font_col = UIPalette.TEXT_GOLD
		&"danger":
			norm_bg = Color("#591C24")
			hov_bg = Color("#75242E")
			prs_bg = Color("#401218")
			border = UIPalette.TEXT_HP
			font_col = UIPalette.TEXT_ON_CRIMSON
		_:
			pass

	var norm := UIPalette.make_pixel_box(norm_bg, border, 2, 2, 8, 5)
	var hov := UIPalette.make_pixel_box(hov_bg, border, 2, 2, 8, 5)
	var prs := UIPalette.make_pixel_box(prs_bg, UIPalette.BORDER_IRON_DARK, 2, 2, 8, 5)
	var dis := UIPalette.make_pixel_box(Color("#2A2430"), UIPalette.BORDER_IRON_DARK, 1, 2, 8, 5)
	var foc := UIPalette.make_pixel_box(hov_bg, UIPalette.FOCUS_GOLD, 2, 2, 8, 5)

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
			UIPalette.make_pixel_box(UIPalette.BG_CABINET_RECESSED, accent, 1, 2, 6, 2)
		)
	if label != null:
		label.add_theme_color_override("font_color", accent)


static func get_rarity_color(rarity: int) -> Color:
	return RARITY_COLORS.get(rarity, RARITY_COLORS[0])


static func get_class_accent(class_id: String) -> Color:
	return CLASS_ACCENTS.get(class_id, UIPalette.FOCUS_GOLD)


static func style_rarity_card(panel: PanelContainer, rarity: int, selected: bool = false) -> void:
	if panel == null:
		return
	var col := UIPalette.FOCUS_GOLD if selected else get_rarity_color(rarity)
	var bg := UIPalette.BG_CABINET if selected else UIPalette.BG_CABINET_RECESSED
	panel.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(bg, col, 2 if selected else 1, 0, 6, 4)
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
