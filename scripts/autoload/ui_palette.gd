class_name UIPalette
extends RefCounted

# Verified WCAG AA color tokens derived from DESIGN.md.
const BG_VOID := Color("#1C1621")
const BG_HUD := Color("#261E2C")
const BG_CABINET := Color("#3A2F42")
const BG_CABINET_RECESSED := Color("#221A28")
const BORDER_IRON_DARK := Color("#120D16")
const BORDER_IRON_LIGHT := Color("#54465E")

const PARCHMENT_LIGHT := Color("#DFD0AE")
const PARCHMENT_SHADOW := Color("#BFA982")
const PARCHMENT_INK := Color("#231914")

const REEL_STONE_FACE := Color("#D4D2CA")
const REEL_STONE_SHADE := Color("#B5B2A8")

const TAB_STONE_IDLE := Color("#465059")
const TAB_STONE_HOVER := Color("#55616B")
const TAB_STONE_BORDER := Color("#78848F")
const TAB_AMBER_ACTIVE := Color("#D89548")
const TAB_AMBER_INK := Color("#1E1724")

const ACCENT_CRIMSON := Color("#8F2424")
const ACCENT_CRIMSON_HOVER := Color("#A82E2E")
const ACCENT_CRIMSON_PRESSED := Color("#6E1A1A")
const FOCUS_GOLD := Color("#F5B942")

const TEXT_PRIMARY := Color("#F2E7CC")

const MAP_BIOME_NAMES: Array[String] = [
	"Ochre Badlands",
	"Ashen Crypt",
	"Gilded Vault",
	"Abyssal Vault",
]

const MAP_BIOME_PALETTES: Array[Dictionary] = [
	{
		"bg": Color("#2B201B"),
		"inner": Color("#352721"),
		"frame": Color("#9E7A48"),
		"landmark": Color("#46352C"),
		"landmark_hi": Color("#614A3D"),
	},
	{
		"bg": Color("#1E1A2B"),
		"inner": Color("#272138"),
		"frame": Color("#6B5B8E"),
		"landmark": Color("#342C4A"),
		"landmark_hi": Color("#4D426E"),
	},
	{
		"bg": Color("#2A1722"),
		"inner": Color("#361C2B"),
		"frame": Color("#D8A23E"),
		"landmark": Color("#4C2436"),
		"landmark_hi": Color("#7A3A48"),
	},
	{
		"bg": Color("#121024"),
		"inner": Color("#1B1636"),
		"frame": Color("#58C4DD"),
		"landmark": Color("#2B224D"),
		"landmark_hi": Color("#84E0FF"),
	},
	{
		"bg": Color("#140D22"),
		"inner": Color("#1E1233"),
		"frame": Color("#B678FF"),
		"landmark": Color("#2F1B4A"),
		"landmark_hi": Color("#D8A6FF"),
	},
]
const TEXT_MUTED := Color("#D4C8B4")
const TEXT_ON_CRIMSON := Color("#FFF6E8")
const TEXT_GOLD := Color("#F5C76B")
const TEXT_HP := Color("#FF8A80")
const TEXT_MANA := Color("#8CCBFF")

# Colorblind-accessible semantic palette (H4).
enum ColorblindMode { OFF, DEUTERANOPIA, PROTANOPIA }
static var colorblind_mode: int = ColorblindMode.OFF


static func get_colorblind_mode_name(mode: int = -1) -> String:
	var m := colorblind_mode if mode < 0 else mode
	match m:
		ColorblindMode.DEUTERANOPIA:
			return "Deuter."
		ColorblindMode.PROTANOPIA:
			return "Protan."
	return "Default"


static func semantic_color(role: StringName) -> Color:
	if colorblind_mode == ColorblindMode.DEUTERANOPIA:
		match role:
			&"hp", &"bleed":
				return Color("#E69F00")
			&"heal", &"poison":
				return Color("#56B4E9")
			&"block":
				return Color("#0072B2")
			&"gold", &"legendary":
				return Color("#F0E442")
			&"epic":
				return Color("#CC79A7")
			&"rare":
				return Color("#56B4E9")
	elif colorblind_mode == ColorblindMode.PROTANOPIA:
		match role:
			&"hp", &"bleed":
				return Color("#F0E442")
			&"heal", &"poison":
				return Color("#56B4E9")
			&"block":
				return Color("#0072B2")
			&"gold", &"legendary":
				return Color("#E69F00")
			&"epic":
				return Color("#CC79A7")
			&"rare":
				return Color("#56B4E9")
	match role:
		&"hp", &"bleed":
			return TEXT_HP
		&"heal", &"poison":
			return Color("#85E09A")
		&"block", &"rare":
			return TEXT_MANA
		&"gold", &"legendary":
			return TEXT_GOLD
		&"epic":
			return Color("#C278FF")
	return TEXT_PRIMARY


static func make_pixel_box(
	bg: Color,
	border_color: Color = BORDER_IRON_DARK,
	border_px: int = 2,
	radius_px: int = 0,
	pad_h: int = 6,
	pad_v: int = 4
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border_color
	box.set_border_width_all(border_px)
	box.set_corner_radius_all(radius_px)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	box.anti_aliasing = false
	return box
