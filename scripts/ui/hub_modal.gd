extends ColorRect
class_name HubModal

signal hub_closed
signal save_run_requested
signal resume_run_requested

enum HubTab { UPGRADES, UNLOCKS, SHRINE, HISTORY, DUMMY }

@onready var card_panel: PanelContainer = %HubCard
@onready var hall_hero_sprite: TextureRect = %HallHeroSprite
@onready var hub_title_label: Label = %HubTitleLabel
@onready var shards_label: Label = %ShardsLabel
@onready var facility_hint_label: Label = %FacilityHintLabel
@onready var upgrades_tab_button: Button = %UpgradesTabButton
@onready var unlocks_tab_button: Button = %UnlocksTabButton
@onready var shrine_tab_button: Button = %ShrineTabButton
@onready var history_tab_button: Button = %HistoryTabButton
@onready var content_scroll: ScrollContainer = %ContentScroll
@onready var content_list: VBoxContainer = %ContentList
@onready var empty_history_label: Label = %EmptyHistoryLabel
@onready var feedback_label: Label = %HubFeedbackLabel
@onready var save_run_button: Button = %SaveRunButton
@onready var resume_run_button: Button = %ResumeRunButton
@onready var close_hub_button: Button = %CloseHubButton

var _save_manager: SaveManager = null
var active_tab: HubTab = HubTab.UPGRADES
var _item_buttons: Array[Button] = []
var _hall_animator: CombatantAnimator
var _relic_catalog: RelicCatalog
var _show_maxed_upgrades: bool = false
var _selected_upgrade_id: String = "iron_constitution"
var _tree_inspector_title: Label = null
var _tree_inspector_desc: Label = null
var _tree_upgrade_btn: Button = null
var _altar_confirm_overlay: ColorRect = null
var _last_blessed_uid: String = ""
var dummy_tab_button: Button = null
var _smith_filter: String = "all"
var _history_subtab: String = "ledger"
var _dummy_last_hit: int = 0
var _dummy_best_hit: int = 0
var _dummy_total_dmg: int = 0
var _dummy_hero_anim: CombatantAnimator = null
var _hero_name_label: Label = null
var _hero_role_label: Label = null

const CLASS_ACCENTS := {
	"ironclad": Color("#9EC5FF"),
	"stormcaller": Color("#6FE3FF"),
	"gilded_rogue": Color("#FFD966"),
	"paladin": Color("#FFF0A8"),
	"warlock": Color("#D98CFF"),
}

const SKILL_TREE_LAYOUT := [
	{"id": "iron_constitution", "col": 0, "row": 0, "accent": Color("#4CC970")},
	{"id": "bastion_ward",      "col": 0, "row": 1, "accent": Color("#4CC970")},
	{"id": "mending_grace",     "col": 0, "row": 2, "accent": Color("#4CC970")},
	{"id": "sharpened_edge",    "col": 1, "row": 0, "accent": Color("#58C4DD")},
	{"id": "keen_instinct",     "col": 1, "row": 1, "accent": Color("#58C4DD")},
	{"id": "jackpot_favor",     "col": 1, "row": 2, "accent": Color("#58C4DD")},
	{"id": "starting_purse",    "col": 2, "row": 0, "accent": Color("#F5C14B")},
	{"id": "lucky_coin",        "col": 2, "row": 1, "accent": Color("#F5C14B")},
	{"id": "golden_touch",      "col": 2, "row": 2, "accent": Color("#F5C14B")},
	{"id": "soul_harvester",    "col": 1, "row": 3, "accent": Color("#E879A8")},
]

const UPGRADE_ICON_PATHS := {
	"iron_constitution": "res://assets/sprites/symbols/sym_heart.png",
	"sharpened_edge": "res://assets/sprites/symbols/sym_sword.png",
	"starting_purse": "res://assets/sprites/symbols/sym_gold.png",
	"lucky_coin": "res://assets/sprites/ui/icons/icon_prism.png",
	"bastion_ward": "res://assets/sprites/symbols/sym_shield.png",
	"mending_grace": "res://assets/sprites/symbols/sym_potion.png",
	"keen_instinct": "res://assets/sprites/symbols/sym_lightning.png",
	"golden_touch": "res://assets/sprites/symbols/sym_wild.png",
	"jackpot_favor": "res://assets/sprites/symbols/sym_diamond.png",
	"soul_harvester": "res://assets/sprites/ui/icons/icon_blood_altar.png",
}


class _AltarMasteryBar extends Control:
	var ratio: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(72, 14)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var w := floorf(size.x)
		var h := floorf(size.y)
		if w < 24.0 or h < 10.0:
			return
		# 1. Left diamond-cut arcane/ruby gem socket cap
		var cap_w := 12.0
		var cy := floorf(h * 0.5)
		draw_rect(Rect2(0.0, cy - 6.0, cap_w, 12.0), Color("#140F1C"))
		draw_rect(Rect2(1.0, cy - 5.0, cap_w - 2.0, 10.0), Color("#B88632"))
		draw_rect(Rect2(1.0, cy - 5.0, cap_w - 2.0, 2.0), Color("#FFE27A"))
		draw_rect(Rect2(2.0, cy - 4.0, cap_w - 4.0, 8.0), Color("#241828"))
		# Faceted ruby/gold jewel inside cap
		draw_rect(Rect2(3.0, cy - 3.0, 6.0, 6.0), Color("#C93642") if ratio < 1.0 else Color("#4CC970"))
		draw_rect(Rect2(4.0, cy - 2.0, 4.0, 3.0), Color("#FF7868") if ratio < 1.0 else Color("#8CF5AC"))
		draw_rect(Rect2(4.0, cy - 2.0, 2.0, 2.0), Color("#FFF6D2"))

		# 2. Riveted brass-and-obsidian bar bezel
		var bx := cap_w - 1.0
		var bw := w - bx
		var by := cy - 5.0
		var bh := 10.0
		draw_rect(Rect2(bx, by, bw, bh), Color("#140F1C"))
		draw_rect(Rect2(bx + 1.0, by + 1.0, bw - 2.0, bh - 2.0), Color("#8C6226"))
		draw_rect(Rect2(bx + 1.0, by + 1.0, bw - 2.0, 1.0), Color("#FFD966"))
		# Recessed obsidian trough
		var ix := bx + 2.0
		var iy := by + 2.0
		var iw := bw - 4.0
		var ih := bh - 4.0
		draw_rect(Rect2(ix, iy, iw, ih), Color("#1A1324"))
		draw_rect(Rect2(ix, iy, iw, 1.0), Color("#100B17"))

		# 3. Beveled molten-gold fill
		var fw := floorf(iw * clampf(ratio, 0.0, 1.0))
		if fw >= 2.0:
			var fill_mid := Color("#E8A430") if ratio < 1.0 else Color("#4CC970")
			var fill_hi := Color("#FFE68A") if ratio < 1.0 else Color("#A4F8BC")
			var fill_dk := Color("#9E6218") if ratio < 1.0 else Color("#247A42")
			draw_rect(Rect2(ix, iy, fw, ih), fill_mid)
			draw_rect(Rect2(ix, iy, fw, 2.0), fill_hi)
			draw_rect(Rect2(ix, iy + ih - 1.0, fw, 1.0), fill_dk)
			# Crisp glowing tip pixel
			draw_rect(Rect2(ix + fw - 1.0, iy, 1.0, ih), Color("#FFF8D6"))

		# 4. 6 Subtle vertical brass segment dividers
		for s in range(1, 6):
			var sx := floorf(ix + iw * float(s) / 6.0)
			draw_rect(Rect2(sx, iy, 1.0, ih), Color("#140F1C", 0.55))


class _RankGemsOverlay extends Control:
	var level: int = 0
	var max_level: int = 5
	var accent: Color = Color("#F5C14B")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if max_level <= 0 or size.x < 40.0 or size.y < 24.0:
			return
		var gem_w := 8.0
		var gap := 3.0
		var total_w := float(max_level) * gem_w + float(max_level - 1) * gap
		var x0 := floorf(size.x - total_w - 8.0)
		var y0 := floorf(size.y - 13.0)
		for i in range(max_level):
			var gx := x0 + float(i) * (gem_w + gap)
			var filled := i < level
			# Carved obsidian diamond socket
			draw_rect(Rect2(gx + 2.0, y0, 4.0, 8.0), Color("#100A18"))
			draw_rect(Rect2(gx, y0 + 2.0, 8.0, 4.0), Color("#100A18"))
			if filled:
				# Glowing faceted pixel gem
				var fill_c := Color("#6AE88A") if level >= max_level else accent
				draw_rect(Rect2(gx + 2.0, y0 + 1.0, 4.0, 6.0), fill_c)
				draw_rect(Rect2(gx + 1.0, y0 + 2.0, 6.0, 4.0), fill_c)
				draw_rect(Rect2(gx + 2.0, y0 + 2.0, 2.0, 2.0), Color("#FFF8D6"))
			else:
				# Empty recessed rune gem slot
				draw_rect(Rect2(gx + 2.0, y0 + 1.0, 4.0, 6.0), Color("#2B2338"))
				draw_rect(Rect2(gx + 1.0, y0 + 2.0, 6.0, 4.0), Color("#2B2338"))
				draw_rect(Rect2(gx + 3.0, y0 + 3.0, 2.0, 2.0), Color("#463A59"))


func _ready() -> void:
	ModalBackdrop.attach(self, "res://assets/sprites/environment/sanctuary_rest_bg.png", 0.62)
	_relic_catalog = RelicCatalog.new()
	_hall_animator = CombatantAnimator.new()
	add_child(_hall_animator)
	_hall_animator.bind_sprite(hall_hero_sprite)

	_setup_hero_identity_header()
	_apply_styles()
	if content_scroll != null:
		content_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if empty_history_label != null:
		empty_history_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UIDesignSystem.configure_touch_scroll(content_scroll)
	if content_list != null and content_list.get_parent() == content_scroll:
		content_scroll.remove_child(content_list)
		var pad := MarginContainer.new()
		pad.name = "ContentPad"
		pad.mouse_filter = Control.MOUSE_FILTER_PASS
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.add_theme_constant_override("margin_right", 14)
		pad.add_child(content_list)
		content_scroll.add_child(pad)
	content_list.mouse_filter = Control.MOUSE_FILTER_PASS
	upgrades_tab_button.pressed.connect(func() -> void: set_tab(HubTab.UPGRADES))
	unlocks_tab_button.pressed.connect(func() -> void: set_tab(HubTab.UNLOCKS))
	shrine_tab_button.pressed.connect(func() -> void: set_tab(HubTab.SHRINE))
	history_tab_button.pressed.connect(func() -> void: set_tab(HubTab.HISTORY))
	if history_tab_button != null and history_tab_button.get_parent() != null and dummy_tab_button == null:
		dummy_tab_button = Button.new()
		dummy_tab_button.name = "DummyTabButton"
		dummy_tab_button.custom_minimum_size = Vector2(44, 44)
		dummy_tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dummy_tab_button.focus_mode = Control.FOCUS_ALL
		dummy_tab_button.text = "Dummy"
		dummy_tab_button.tooltip_text = "Proving Grounds Training Dummy"
		dummy_tab_button.add_theme_font_size_override("font_size", 10)
		UIDesignSystem.attach_press_feedback(dummy_tab_button)
		dummy_tab_button.pressed.connect(func() -> void: set_tab(HubTab.DUMMY))
		history_tab_button.get_parent().add_child(dummy_tab_button)
		for tb: Button in [upgrades_tab_button, unlocks_tab_button, shrine_tab_button, history_tab_button, dummy_tab_button]:
			if tb != null:
				tb.custom_minimum_size = Vector2(44, 44)
				tb.clip_text = true
				tb.add_theme_font_size_override("font_size", 10)
		history_tab_button.text = "Log"
	save_run_button.pressed.connect(func() -> void: save_run_requested.emit())
	resume_run_button.pressed.connect(func() -> void: resume_run_requested.emit())
	close_hub_button.pressed.connect(close_hub)


func _setup_hero_identity_header() -> void:
	if hub_title_label == null or hall_hero_sprite == null or shards_label == null:
		return
	var header_row := hub_title_label.get_parent() as HBoxContainer
	if header_row == null or header_row.get_parent() == null:
		return
	var card_vbox := header_row.get_parent()

	# Row 1: Full-width centered Crimson Ribbon ("Sanctuary Hall")
	header_row.remove_child(hub_title_label)
	card_vbox.add_child(hub_title_label)
	card_vbox.move_child(hub_title_label, 0)

	# Row 2: Hero Portrait Crest (left) + Dark-Oak Soul Shard Treasury Pill (right)
	header_row.name = "HeroIdentityStrip"
	header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	header_row.add_theme_constant_override("separation", 8)

	var hero_left_panel := PanelContainer.new()
	hero_left_panel.name = "HeroIdentityPlaque"
	hero_left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIDesignSystem.style_recessed_box(hero_left_panel, UIPalette.BORDER_IRON_DARK, 10, 6)
	var hero_left := HBoxContainer.new()
	hero_left.name = "HeroIdentityLeft"
	hero_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_left.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_left.add_theme_constant_override("separation", 8)
	hero_left_panel.add_child(hero_left)

	var portrait_socket := PanelContainer.new()
	portrait_socket.name = "HeroPortraitSocket"
	portrait_socket.custom_minimum_size = Vector2(44, 44)
	portrait_socket.add_theme_stylebox_override("panel", UIDesignSystem.make_active_gold_socket_box(4, 4))
	header_row.remove_child(hall_hero_sprite)
	hall_hero_sprite.custom_minimum_size = Vector2(36, 36)
	hall_hero_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hall_hero_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hall_hero_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_socket.add_child(hall_hero_sprite)
	hero_left.add_child(portrait_socket)

	var name_vb := VBoxContainer.new()
	name_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	name_vb.add_theme_constant_override("separation", 1)
	_hero_name_label = Label.new()
	_hero_name_label.name = "HeroClassNameLabel"
	_hero_name_label.text = "IRONCLAD"
	_hero_name_label.clip_text = true
	UIDesignSystem.apply_number_font(_hero_name_label, 13)
	_hero_name_label.add_theme_color_override("font_color", Color("#9EC5FF"))
	_hero_name_label.add_theme_color_override("font_outline_color", Color("#140F1C"))
	_hero_name_label.add_theme_constant_override("outline_size", 2)
	name_vb.add_child(_hero_name_label)

	_hero_role_label = Label.new()
	_hero_role_label.name = "HeroClassRoleLabel"
	_hero_role_label.text = "Vanguard Knight"
	_hero_role_label.clip_text = true
	UIDesignSystem.apply_number_font(_hero_role_label, 9)
	_hero_role_label.add_theme_color_override("font_color", Color("#D6C7B2"))
	name_vb.add_child(_hero_role_label)
	hero_left.add_child(name_vb)
	header_row.add_child(hero_left_panel)

	# Dark-Oak & Brass Soul Shard Treasury Pill (pad_h=12, pad_v=6 per Law 3)
	var treasury_pill := PanelContainer.new()
	treasury_pill.name = "ShardTreasuryPill"
	UIDesignSystem.style_recessed_box(treasury_pill, Color("#D8A648"), 12, 6)
	var pill_row := HBoxContainer.new()
	pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pill_row.add_theme_constant_override("separation", 6)
	treasury_pill.add_child(pill_row)

	var shard_ic := TextureRect.new()
	shard_ic.name = "ShardCrystalIcon"
	shard_ic.custom_minimum_size = Vector2(24, 24)
	shard_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shard_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shard_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shard_ic.texture = UIDesignSystem.get_ui_icon(&"prism")
	pill_row.add_child(shard_ic)

	var shard_vb := VBoxContainer.new()
	shard_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	shard_vb.add_theme_constant_override("separation", 0)
	header_row.remove_child(shards_label)
	shards_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	shards_label.text = "0"
	shard_vb.add_child(shards_label)

	var tag_lbl := Label.new()
	tag_lbl.name = "ShardsTagLabel"
	tag_lbl.text = "SHARDS"
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIDesignSystem.apply_number_font(tag_lbl, 8)
	tag_lbl.add_theme_color_override("font_color", Color("#C7D6EE"))
	shard_vb.add_child(tag_lbl)

	pill_row.add_child(shard_vb)
	header_row.add_child(treasury_pill)


func _apply_styles() -> void:
	UIDesignSystem.style_cabinet_panel(card_panel, 10, 8)
	card_panel.custom_minimum_size = Vector2(336, 548)
	card_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hub_title_label.custom_minimum_size = Vector2(0, 32)
	hub_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hub_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hub_title_label.add_theme_color_override("font_color", Color("#FFF4D2"))
	hub_title_label.add_theme_color_override("font_outline_color", Color("#3A0A12"))
	hub_title_label.add_theme_constant_override("outline_size", 3)
	hub_title_label.add_theme_stylebox_override("normal", UIDesignSystem.make_crimson_ribbon_box(24, 2))
	shards_label.add_theme_color_override("font_color", Color("#7CE8FF"))
	shards_label.add_theme_color_override("font_outline_color", Color("#140F1C"))
	shards_label.add_theme_constant_override("outline_size", 2)
	UIDesignSystem.apply_number_font(shards_label, 14)
	facility_hint_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	feedback_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	UIDesignSystem.style_button(save_run_button, &"stone")
	UIDesignSystem.style_button(resume_run_button, &"amber")
	UIDesignSystem.style_button(close_hub_button, &"danger")
	for btn in [upgrades_tab_button, unlocks_tab_button, shrine_tab_button, history_tab_button, save_run_button, resume_run_button, close_hub_button]:
		UIDesignSystem.attach_press_feedback(btn)


func bind_save_manager(sm: SaveManager) -> void:
	if _save_manager != null and _save_manager.meta_changed.is_connected(refresh_view):
		_save_manager.meta_changed.disconnect(refresh_view)
	_save_manager = sm
	if _save_manager != null:
		_save_manager.meta_changed.connect(refresh_view)


func open_hub(initial_tab: HubTab = HubTab.UPGRADES) -> void:
	active_tab = initial_tab
	feedback_label.text = "Permanent upgrades and unlocks persist across all runs."
	feedback_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	visible = true
	refresh_view()
	UIMotion.pop_in(card_panel)
	upgrades_tab_button.grab_focus()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if card_panel != null and not card_panel.get_global_rect().has_point(event.global_position):
			close_hub()
			accept_event()


func close_hub() -> void:
	_close_altar_confirm()
	if not visible:
		return
	visible = false
	hub_closed.emit()


func set_tab(tab: HubTab) -> void:
	active_tab = tab
	refresh_view()


func show_feedback(msg: String, is_positive: bool = true) -> void:
	feedback_label.text = msg
	feedback_label.add_theme_color_override(
		"font_color",
		UIPalette.TEXT_GOLD if is_positive else UIPalette.TEXT_HP
	)
	refresh_view()


func refresh_view() -> void:
	var shards := _save_manager.soul_shards if _save_manager != null else 0
	shards_label.text = "%d" % shards
	resume_run_button.disabled = _save_manager == null or not _save_manager.has_saved_run()

	var cid := _save_manager.selected_class_id if _save_manager != null else "ironclad"
	var cdef := HeroClassData.get_class_def(cid)
	if _hero_name_label != null:
		_hero_name_label.text = String(cdef.get("title", "Ironclad")).to_upper()
		_hero_name_label.add_theme_color_override("font_color", CLASS_ACCENTS.get(cid, Color("#FFF4D2")))
	if _hero_role_label != null:
		var role_txt := String(cdef.get("role", "Vanguard Knight"))
		if _save_manager != null:
			var mtier := _save_manager.get_class_mastery_tier(cid)
			role_txt = "%s · %s" % [role_txt, String(mtier.get("title", "Initiate"))]
		_hero_role_label.text = role_txt
	var sheet := HeroClassData.get_idle_sheet_texture(cid)
	if sheet != null and _hall_animator != null:
		_hall_animator.set_sprite_sheet(sheet, 4)

	# Show live affordable upgrade/unlock indicators on Sanctuary facility tabs.
	var avail_upgs := 0
	var avail_unlocks := 0
	if _save_manager != null:
		for def in SaveManager.UPGRADE_DEFS:
			var uid := String(def["id"])
			if not _save_manager.is_upgrade_maxed(uid) and _save_manager.soul_shards >= _save_manager.get_upgrade_cost(uid):
				avail_upgs += 1
		for def in SaveManager.UNLOCKABLE_EQUIPMENT:
			var iid := String(def["item_id"])
			if not _save_manager.is_equipment_unlocked(iid) and _save_manager.soul_shards >= int(def["cost"]):
				avail_unlocks += 1
	upgrades_tab_button.text = ("Altar • %d" % avail_upgs) if avail_upgs > 0 else "Altar"
	upgrades_tab_button.tooltip_text = "Fortune Altar (%d affordable)" % avail_upgs if avail_upgs > 0 else "Fortune Altar"
	unlocks_tab_button.text = ("Smith • %d" % avail_unlocks) if avail_unlocks > 0 else "Smith"
	unlocks_tab_button.tooltip_text = "Blacksmith Vault (%d affordable)" % avail_unlocks if avail_unlocks > 0 else "Blacksmith Vault"

	match active_tab:
		HubTab.UPGRADES:
			facility_hint_label.text = "Fortune Altar: Permanent stat & reel blessings."
		HubTab.UNLOCKS:
			var ks_name := "None"
			if _save_manager != null and not _save_manager.selected_keepsake_id.is_empty():
				var ks_res := ItemCatalog.new().get_item(StringName(_save_manager.selected_keepsake_id))
				ks_name = ks_res.display_name if ks_res != null else _save_manager.selected_keepsake_id
			facility_hint_label.text = "Blacksmith Vault (Keepsake: %s) - Tap unlocked gear to equip for new runs." % ks_name
		HubTab.SHRINE:
			facility_hint_label.text = "Relic Shrine: Study all %d passive dungeon artifacts." % _relic_catalog.get_all_relics().size()
		HubTab.HISTORY:
			var ach_cnt := _save_manager.unlocked_achievements.size() if _save_manager != null else 0
			facility_hint_label.text = "Chronicle Hall: %d/%d Milestones Unlocked." % [ach_cnt, SaveManager.ACHIEVEMENT_DEFS.size()]
		HubTab.DUMMY:
			facility_hint_label.text = "Proving Grounds: Test %s strikes & Altar bonuses live." % cid.capitalize()

	_style_tab(upgrades_tab_button, active_tab == HubTab.UPGRADES)
	_style_tab(unlocks_tab_button, active_tab == HubTab.UNLOCKS)
	_style_tab(shrine_tab_button, active_tab == HubTab.SHRINE)
	_style_tab(history_tab_button, active_tab == HubTab.HISTORY)
	if dummy_tab_button != null:
		_style_tab(dummy_tab_button, active_tab == HubTab.DUMMY)

	_rebuild_list()


func _style_tab(btn: Button, is_active: bool) -> void:
	UIDesignSystem.style_button(btn, &"amber" if is_active else &"stone")


func _append_upgrade_button(def: Dictionary) -> void:
	var uid := String(def["id"])
	var lv := _save_manager.get_upgrade_level(uid)
	var max_lv := int(def["max_level"])
	var maxed := lv >= max_lv
	var cost := _save_manager.get_upgrade_cost(uid)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 56)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_filter = Control.MOUSE_FILTER_PASS
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var icon_path := String(UPGRADE_ICON_PATHS.get(uid, ""))
	btn.icon = (load(icon_path) as Texture2D) if (not icon_path.is_empty() and ResourceLoader.exists(icon_path)) else UIDesignSystem.get_ui_icon(&"upgrade")
	UIDesignSystem.apply_number_font(btn, 10)
	btn.text = "%s - %s\n%s\n" % [
		String(def["title"]),
		"MAXED" if maxed else ("%d Shards" % cost),
		String(def["desc"]),
	]
	btn.disabled = maxed or _save_manager.soul_shards < cost
	UIDesignSystem.style_button(btn, &"selected" if maxed else &"stone")
	var gems := _RankGemsOverlay.new()
	gems.level = lv
	gems.max_level = max_lv
	gems.accent = Color("#58C4DD") if uid == "soul_harvester" or uid == "jackpot_favor" else Color("#F5C14B")
	btn.add_child(gems)
	btn.pressed.connect(func() -> void: _on_buy_upgrade(uid))
	content_list.add_child(btn)
	_item_buttons.append(btn)


class _SkillTreeCanvas extends Control:
	var col_xs: Array[float] = [48.0, 144.0, 240.0]
	var row_ys: Array[float] = [34.0, 94.0, 154.0, 214.0]

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		# Clean, line-free Altar Shrine header ornament (no connector pipes!)
		var w := size.x
		var y_div := 6.0
		draw_rect(Rect2(10.0, y_div, w - 20.0, 1.0), Color("#4A425E"))
		var mid := floorf(w * 0.5)
		draw_rect(Rect2(mid - 3.0, y_div - 2.0, 6.0, 5.0), Color("#140E1C"))
		draw_rect(Rect2(mid - 2.0, y_div - 1.0, 4.0, 3.0), Color("#C99A44"))


func _get_upgrade_def(uid: String) -> Dictionary:
	for def in SaveManager.UPGRADE_DEFS:
		if String(def["id"]) == uid:
			return def
	return SaveManager.UPGRADE_DEFS[0] if not SaveManager.UPGRADE_DEFS.is_empty() else {}


func _close_altar_confirm() -> void:
	if _altar_confirm_overlay != null and is_instance_valid(_altar_confirm_overlay):
		_altar_confirm_overlay.queue_free()
	_altar_confirm_overlay = null


func _open_altar_confirm(uid: String) -> void:
	_close_altar_confirm()
	if _save_manager == null:
		return
	var def := _get_upgrade_def(uid)
	if def.is_empty():
		return
	_selected_upgrade_id = uid
	var lv := _save_manager.get_upgrade_level(uid)
	var max_lv := int(def["max_level"])
	var maxed := lv >= max_lv
	var cost := _save_manager.get_upgrade_cost(uid)
	var shards := _save_manager.soul_shards
	var can_buy := (not maxed) and shards >= cost

	_altar_confirm_overlay = ColorRect.new()
	_altar_confirm_overlay.name = "AltarConfirmOverlay"
	_altar_confirm_overlay.color = Color(0.04, 0.03, 0.07, 0.72)
	_altar_confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_altar_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_altar_confirm_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_altar_confirm_overlay.add_child(center)

	var card := PanelContainer.new()
	card.name = "AltarConfirmCard"
	card.custom_minimum_size = Vector2(292, 0)
	UIDesignSystem.style_cabinet_panel(card, 12, 10)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	# Crimson ribbon title
	var title_lbl := Label.new()
	title_lbl.custom_minimum_size = Vector2(0, 30)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.text = String(def["title"])
	title_lbl.add_theme_color_override("font_color", Color("#FFF4D2"))
	title_lbl.add_theme_color_override("font_outline_color", Color("#3A0A12"))
	title_lbl.add_theme_constant_override("outline_size", 3)
	title_lbl.add_theme_stylebox_override("normal", UIDesignSystem.make_crimson_ribbon_box(16, 2))
	vb.add_child(title_lbl)

	# Dark-Oak Blessing Detail Well
	var well := PanelContainer.new()
	UIDesignSystem.style_recessed_box(well, UIPalette.BORDER_IRON_DARK, 12, 10)
	vb.add_child(well)

	var well_vb := VBoxContainer.new()
	well_vb.add_theme_constant_override("separation", 6)
	well.add_child(well_vb)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	well_vb.add_child(top_row)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(52, 52)
	icon_frame.add_theme_stylebox_override("panel", UIDesignSystem.make_active_gold_socket_box(4, 4))
	var icon_tr := TextureRect.new()
	var icon_path := String(UPGRADE_ICON_PATHS.get(uid, ""))
	icon_tr.texture = (load(icon_path) as Texture2D) if (not icon_path.is_empty() and ResourceLoader.exists(icon_path)) else UIDesignSystem.get_ui_icon(&"upgrade")
	icon_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_frame.add_child(icon_tr)
	top_row.add_child(icon_frame)

	var meta_vb := VBoxContainer.new()
	meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_vb.add_theme_constant_override("separation", 3)
	top_row.add_child(meta_vb)

	var rank_lbl := Label.new()
	UIDesignSystem.apply_number_font(rank_lbl, 12)
	rank_lbl.text = ("Rank: MAX (%d/%d)" % [lv, max_lv]) if maxed else ("Rank: Lv %d -> %d  (Max %d)" % [lv, lv + 1, max_lv])
	rank_lbl.add_theme_color_override("font_color", Color("#6AE88A") if maxed else Color("#FFD966"))
	meta_vb.add_child(rank_lbl)

	var desc_lbl := Label.new()
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIDesignSystem.apply_number_font(desc_lbl, 10)
	desc_lbl.text = String(def["desc"])
	desc_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	meta_vb.add_child(desc_lbl)

	# Shard balance preview pill (reassures player before spending!)
	var bal_lbl := Label.new()
	bal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIDesignSystem.apply_number_font(bal_lbl, 10)
	if maxed:
		bal_lbl.text = "Fully Blessed — Permanent Mastery Active!"
		bal_lbl.add_theme_color_override("font_color", Color("#6AE88A"))
	elif can_buy:
		bal_lbl.text = "Shards: %d  ->  %d  (-%d)" % [shards, shards - cost, cost]
		bal_lbl.add_theme_color_override("font_color", Color("#8BE8FF"))
	else:
		bal_lbl.text = "Need %d Shards (You have %d)" % [cost, shards]
		bal_lbl.add_theme_color_override("font_color", Color("#F28B82"))
	well_vb.add_child(bal_lbl)

	# Rounded Stone Tablet Action Row: Cancel | Bless
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vb.add_child(btn_row)

	var cancel_btn := Button.new()
	cancel_btn.name = "AltarCancelButton"
	cancel_btn.custom_minimum_size = Vector2(96, 44)
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.text = "Back"
	UIDesignSystem.apply_number_font(cancel_btn, 11)
	UIDesignSystem.style_button(cancel_btn, &"stone")
	UIDesignSystem.attach_press_feedback(cancel_btn)
	cancel_btn.pressed.connect(_close_altar_confirm)
	btn_row.add_child(cancel_btn)

	var confirm_btn := Button.new()
	confirm_btn.name = "AltarConfirmButton"
	confirm_btn.custom_minimum_size = Vector2(140, 44)
	confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_btn.text = "MAXED" if maxed else ("Bless (-%d)" % cost)
	confirm_btn.disabled = not can_buy
	UIDesignSystem.apply_number_font(confirm_btn, 11)
	UIDesignSystem.style_button(confirm_btn, &"emerald" if maxed else (&"primary" if can_buy else &"stone"))
	UIDesignSystem.attach_press_feedback(confirm_btn)
	confirm_btn.pressed.connect(func() -> void:
		_last_blessed_uid = uid
		_close_altar_confirm()
		_on_buy_upgrade(uid)
	)
	btn_row.add_child(confirm_btn)

	UIMotion.pop_in(card)
	if can_buy:
		confirm_btn.grab_focus()
	else:
		cancel_btn.grab_focus()


func _build_sanctuary_skill_tree() -> void:
	var tree_panel := PanelContainer.new()
	tree_panel.name = "SanctuarySkillTree"
	tree_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIDesignSystem.style_grimoire_page(tree_panel, 8, 6)
	content_list.add_child(tree_panel)

	var tree_vb := VBoxContainer.new()
	tree_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_vb.add_theme_constant_override("separation", 5)
	tree_panel.add_child(tree_vb)

	# RPG Altar Mastery Brass-Oak Banner + Beveled Gem Progress Bar
	var total_lv := 0
	var total_max := 0
	for def in SaveManager.UPGRADE_DEFS:
		total_lv += _save_manager.get_upgrade_level(String(def["id"]))
		total_max += int(def["max_level"])

	var mast_panel := PanelContainer.new()
	mast_panel.name = "AltarMasteryBanner"
	UIDesignSystem.style_recessed_box(mast_panel, Color("#D8A648"), 12, 5)
	tree_vb.add_child(mast_panel)

	var mast_row := HBoxContainer.new()
	mast_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mast_row.add_theme_constant_override("separation", 6)
	mast_panel.add_child(mast_row)

	var mast_ic := TextureRect.new()
	mast_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mast_ic.custom_minimum_size = Vector2(16, 16)
	mast_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mast_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mast_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mast_ic.texture = UIDesignSystem.get_ui_icon(&"upgrade")
	mast_row.add_child(mast_ic)

	var mast_lbl := Label.new()
	UIDesignSystem.apply_number_font(mast_lbl, 10)
	mast_lbl.add_theme_color_override("font_color", Color("#FFE082"))
	mast_lbl.add_theme_color_override("font_outline_color", Color("#140F1C"))
	mast_lbl.add_theme_constant_override("outline_size", 2)
	mast_lbl.text = "MASTERY %d/%d" % [total_lv, total_max]
	mast_row.add_child(mast_lbl)

	var mast_bar := _AltarMasteryBar.new()
	mast_bar.name = "AltarMasteryBar"
	mast_bar.ratio = clampf(float(total_lv) / maxf(1.0, float(total_max)), 0.0, 1.0)
	mast_row.add_child(mast_bar)

	# 3 Dark-Oak RPG Discipline Pillar Badges (Vitality | Offense | Fortune)
	var hdr_row := HBoxContainer.new()
	hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_row.add_theme_constant_override("separation", 5)
	var pillars := [
		["VITALITY", Color("#7BE89A"), "res://assets/sprites/symbols/sym_heart.png"],
		["OFFENSE", Color("#7BD8F0"), "res://assets/sprites/symbols/sym_sword.png"],
		["FORTUNE", Color("#FFD966"), "res://assets/sprites/symbols/sym_gold.png"],
	]
	for pdef in pillars:
		var badge := PanelContainer.new()
		badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIDesignSystem.style_recessed_box(badge, UIPalette.BORDER_IRON_DARK, 8, 3)
		var bhb := HBoxContainer.new()
		bhb.alignment = BoxContainer.ALIGNMENT_CENTER
		bhb.add_theme_constant_override("separation", 4)
		badge.add_child(bhb)
		var pic := TextureRect.new()
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.custom_minimum_size = Vector2(12, 12)
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture = load(String(pdef[2])) as Texture2D
		bhb.add_child(pic)
		var bl := Label.new()
		UIDesignSystem.apply_number_font(bl, 9)
		bl.add_theme_color_override("font_color", pdef[1])
		bl.add_theme_color_override("font_outline_color", Color("#140F1C"))
		bl.add_theme_constant_override("outline_size", 2)
		bl.text = String(pdef[0])
		bhb.add_child(bl)
		hdr_row.add_child(badge)
	tree_vb.add_child(hdr_row)

	# Clean, line-free 10-Blessing Shrine Grid (tap any blessing -> Confirm Popover!)
	var graph_center := CenterContainer.new()
	graph_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_vb.add_child(graph_center)

	var canvas := _SkillTreeCanvas.new()
	canvas.name = "SkillTreeCanvas"
	canvas.custom_minimum_size = Vector2(288, 250)
	graph_center.add_child(canvas)

	for node_cfg in SKILL_TREE_LAYOUT:
		var uid := String(node_cfg["id"])
		var def := _get_upgrade_def(uid)
		if def.is_empty():
			continue
		var lv := _save_manager.get_upgrade_level(uid)
		var max_lv := int(def["max_level"])
		var maxed := lv >= max_lv
		var cost := _save_manager.get_upgrade_cost(uid)
		var affordable := (not maxed) and _save_manager.soul_shards >= cost

		var cx := canvas.col_xs[int(node_cfg["col"])]
		var cy := canvas.row_ys[int(node_cfg["row"])]

		var btn := Button.new()
		btn.name = "SkillNode_%s" % uid
		btn.position = Vector2(cx - 22.0, cy - 22.0)
		btn.size = Vector2(44.0, 44.0)
		btn.custom_minimum_size = Vector2(44, 44)
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = true
		var icon_path := String(UPGRADE_ICON_PATHS.get(uid, ""))
		btn.icon = (load(icon_path) as Texture2D) if (not icon_path.is_empty() and ResourceLoader.exists(icon_path)) else UIDesignSystem.get_ui_icon(&"upgrade")
		btn.text = ""
		btn.tooltip_text = "%s (Lv %d/%d) — Tap to inspect & bless" % [String(def["title"]), lv, max_lv]
		var sock_var := &"emerald" if maxed else (&"gold" if affordable else &"stone")
		UIDesignSystem.style_icon_button(btn, sock_var)
		if lv == 0 and not affordable:
			btn.modulate = Color(0.70, 0.68, 0.76, 1.0)
		UIDesignSystem.attach_press_feedback(btn)
		var cap_uid := uid
		btn.pressed.connect(func() -> void: _open_altar_confirm(cap_uid))
		canvas.add_child(btn)
		_item_buttons.append(btn)

		# Golden celebration pop if this blessing was just upgraded!
		if uid == _last_blessed_uid:
			_last_blessed_uid = ""
			btn.pivot_offset = Vector2(22.0, 22.0)
			var pop_tw := btn.create_tween()
			pop_tw.tween_property(btn, "scale", Vector2(1.18, 1.18), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pop_tw.tween_property(btn, "scale", Vector2.ONE, 0.14)

		# Rank pip badge directly below each 44x44 blessing
		var rank_lbl := Label.new()
		rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rank_lbl.position = Vector2(cx - 28.0, cy + 21.0)
		rank_lbl.size = Vector2(56.0, 14.0)
		rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UIDesignSystem.apply_number_font(rank_lbl, 8)
		rank_lbl.text = "MAX" if maxed else ("%d/%d" % [lv, max_lv])
		rank_lbl.add_theme_color_override(
			"font_color",
			Color("#6AE88A") if maxed else (Color("#FFD966") if affordable else Color("#C4BDD0"))
		)
		rank_lbl.add_theme_color_override("font_outline_color", Color("#100A16"))
		rank_lbl.add_theme_constant_override("outline_size", 2)
		canvas.add_child(rank_lbl)

	# Subtle footer prompt inside the Altar
	var tap_hint := Label.new()
	tap_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIDesignSystem.apply_number_font(tap_hint, 9)
	tap_hint.add_theme_color_override("font_color", Color("#C4BDD0"))
	tap_hint.text = "Tap any blessing to inspect & confirm upgrade."
	tree_vb.add_child(tap_hint)


func _rebuild_list() -> void:
	for child in content_list.get_children():
		content_list.remove_child(child)
		child.queue_free()
	_item_buttons.clear()

	if _save_manager == null:
		return

	if active_tab == HubTab.UPGRADES:
		content_scroll.visible = true
		empty_history_label.visible = false
		_build_sanctuary_skill_tree()

	elif active_tab == HubTab.UNLOCKS:
		content_scroll.visible = true
		empty_history_label.visible = false
		_build_smith_forge_view()

	elif active_tab == HubTab.SHRINE:
		content_scroll.visible = true
		empty_history_label.visible = false
		_build_relic_vault_view()

	elif active_tab == HubTab.DUMMY:
		content_scroll.visible = true
		empty_history_label.visible = false
		_append_training_dummy_card()

	else:
		content_scroll.visible = true
		empty_history_label.visible = false
		_build_chronicle_ledger_view()

	# Ensure every dynamically built PanelContainer/Button inside ContentScroll passes touch drags!
	UIDesignSystem.make_scroll_children_pass(content_scroll)


func _item_matches_smith_filter(item_res: ItemData) -> bool:
	if _smith_filter == "all" or item_res == null:
		return true
	match _smith_filter:
		"wpn":
			return item_res.category == ItemData.ItemCategory.WEAPON
		"arm":
			return item_res.category == ItemData.ItemCategory.ARMOR
		"acc":
			return item_res.category == ItemData.ItemCategory.ACCESSORY
		"pot":
			return item_res.category == ItemData.ItemCategory.CONSUMABLE
	return true


func _open_smith_confirm(iid: String) -> void:
	_close_altar_confirm()
	if _save_manager == null:
		return
	var def_found: Dictionary = {}
	for d in SaveManager.UNLOCKABLE_EQUIPMENT:
		if String(d["item_id"]) == iid:
			def_found = d
			break
	if def_found.is_empty():
		return
	var item_cat := ItemCatalog.new()
	var item_res := item_cat.get_item(StringName(iid))
	var unlocked := _save_manager.is_equipment_unlocked(iid)
	var is_keepsake := unlocked and _save_manager.selected_keepsake_id == iid
	var cost := int(def_found["cost"])
	var shards := _save_manager.soul_shards
	var can_forge := (not unlocked) and shards >= cost

	_altar_confirm_overlay = ColorRect.new()
	_altar_confirm_overlay.name = "SmithConfirmOverlay"
	_altar_confirm_overlay.color = Color(0.04, 0.03, 0.07, 0.74)
	_altar_confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_altar_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_altar_confirm_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_altar_confirm_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(296, 0)
	UIDesignSystem.style_cabinet_panel(card, 12, 10)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	var title_lbl := Label.new()
	title_lbl.custom_minimum_size = Vector2(0, 30)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.text = String(def_found["title"])
	title_lbl.add_theme_color_override("font_color", Color("#FFF4D2"))
	title_lbl.add_theme_color_override("font_outline_color", Color("#3A0A12"))
	title_lbl.add_theme_constant_override("outline_size", 3)
	title_lbl.add_theme_stylebox_override("normal", UIDesignSystem.make_crimson_ribbon_box(16, 2))
	vb.add_child(title_lbl)

	var well := PanelContainer.new()
	UIDesignSystem.style_recessed_box(well, UIPalette.BORDER_IRON_DARK, 12, 10)
	vb.add_child(well)
	var well_vb := VBoxContainer.new()
	well_vb.add_theme_constant_override("separation", 6)
	well.add_child(well_vb)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	well_vb.add_child(top_row)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(52, 52)
	icon_frame.add_theme_stylebox_override("panel", UIDesignSystem.make_active_gold_socket_box(4, 4))
	var icon_tr := TextureRect.new()
	icon_tr.texture = item_res.icon if (item_res != null and item_res.icon != null) else UIDesignSystem.get_ui_icon(&"forge")
	icon_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_frame.add_child(icon_tr)
	top_row.add_child(icon_frame)

	var meta_vb := VBoxContainer.new()
	meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_vb.add_theme_constant_override("separation", 3)
	top_row.add_child(meta_vb)

	var rar_lbl := Label.new()
	UIDesignSystem.apply_number_font(rar_lbl, 11)
	rar_lbl.text = ("[%s] %s" % [item_res.get_rarity_name(), item_res.format_stat_summary()]) if item_res != null else String(def_found["desc"])
	rar_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rar_lbl.add_theme_color_override("font_color", item_res.get_rarity_color() if item_res != null else Color("#FFD966"))
	meta_vb.add_child(rar_lbl)

	var desc_lbl := Label.new()
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIDesignSystem.apply_number_font(desc_lbl, 10)
	desc_lbl.text = item_res.description if (item_res != null and not item_res.description.is_empty()) else String(def_found["desc"])
	desc_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	meta_vb.add_child(desc_lbl)

	var bal_lbl := Label.new()
	bal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIDesignSystem.apply_number_font(bal_lbl, 10)
	if is_keepsake:
		bal_lbl.text = "Equipped as Starting Keepsake for New Runs!"
		bal_lbl.add_theme_color_override("font_color", Color("#6AE88A"))
	elif unlocked:
		bal_lbl.text = "Unlocked in Vault — Equip as Starting Keepsake?"
		bal_lbl.add_theme_color_override("font_color", Color("#8BE8FF"))
	elif can_forge:
		bal_lbl.text = "Shards: %d  ->  %d  (-%d)" % [shards, shards - cost, cost]
		bal_lbl.add_theme_color_override("font_color", Color("#FFD966"))
	else:
		bal_lbl.text = "Need %d Shards (You have %d)" % [cost, shards]
		bal_lbl.add_theme_color_override("font_color", Color("#F28B82"))
	well_vb.add_child(bal_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vb.add_child(btn_row)

	var back_btn := Button.new()
	back_btn.custom_minimum_size = Vector2(96, 44)
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_btn.text = "Back"
	UIDesignSystem.apply_number_font(back_btn, 11)
	UIDesignSystem.style_button(back_btn, &"stone")
	UIDesignSystem.attach_press_feedback(back_btn)
	back_btn.pressed.connect(_close_altar_confirm)
	btn_row.add_child(back_btn)

	var act_btn := Button.new()
	act_btn.custom_minimum_size = Vector2(140, 44)
	act_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIDesignSystem.apply_number_font(act_btn, 11)
	if is_keepsake:
		act_btn.text = "Equipped"
		act_btn.disabled = true
		UIDesignSystem.style_button(act_btn, &"emerald")
	elif unlocked:
		act_btn.text = "Equip Keepsake"
		UIDesignSystem.style_button(act_btn, &"primary")
	else:
		act_btn.text = "Forge (-%dS)" % cost
		act_btn.disabled = not can_forge
		UIDesignSystem.style_button(act_btn, &"primary" if can_forge else &"stone")
	UIDesignSystem.attach_press_feedback(act_btn)
	act_btn.pressed.connect(func() -> void:
		_close_altar_confirm()
		_on_smith_item_pressed(iid)
	)
	btn_row.add_child(act_btn)

	UIMotion.pop_in(card)
	(act_btn if not act_btn.disabled else back_btn).grab_focus()


func _build_smith_forge_view() -> void:
	var item_cat := ItemCatalog.new()
	# 1. Active Keepsake Anvil Banner
	var ks_panel := PanelContainer.new()
	ks_panel.name = "KeepsakeAnvilBanner"
	UIDesignSystem.style_recessed_box(ks_panel, UIPalette.BORDER_IRON_DARK, 10, 6)
	var ks_row := HBoxContainer.new()
	ks_row.add_theme_constant_override("separation", 8)
	ks_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ks_panel.add_child(ks_row)

	var ks_item: ItemData = item_cat.get_item(StringName(_save_manager.selected_keepsake_id)) if not _save_manager.selected_keepsake_id.is_empty() else null
	var ks_ic := TextureRect.new()
	ks_ic.custom_minimum_size = Vector2(28, 28)
	ks_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ks_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ks_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ks_ic.texture = ks_item.icon if (ks_item != null and ks_item.icon != null) else UIDesignSystem.get_ui_icon(&"forge")
	ks_row.add_child(ks_ic)

	var ks_lbl := Label.new()
	ks_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ks_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIDesignSystem.apply_number_font(ks_lbl, 10)
	if ks_item != null:
		ks_lbl.text = "Active Keepsake: %s (%s)" % [ks_item.display_name, ks_item.format_stat_summary()]
		ks_lbl.add_theme_color_override("font_color", Color("#FFD966"))
	else:
		ks_lbl.text = "Starting Keepsake: None — Forge & equip gear below!"
		ks_lbl.add_theme_color_override("font_color", Color("#D8E6FF"))
	ks_row.add_child(ks_lbl)
	content_list.add_child(ks_panel)

	# 2. Compact Category Filter Pills (All | Wpn | Arm | Acc | Pot)
	var filt_row := HBoxContainer.new()
	filt_row.name = "SmithFilterRow"
	filt_row.add_theme_constant_override("separation", 4)
	for fpair in [["all", "All"], ["wpn", "Wpn"], ["arm", "Arm"], ["acc", "Acc"], ["pot", "Pot"]]:
		var fid := String(fpair[0])
		var fbtn := Button.new()
		fbtn.custom_minimum_size = Vector2(44, 44)
		fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fbtn.text = String(fpair[1])
		UIDesignSystem.apply_number_font(fbtn, 9)
		UIDesignSystem.style_button(fbtn, &"primary" if _smith_filter == fid else &"stone")
		UIDesignSystem.attach_press_feedback(fbtn)
		fbtn.pressed.connect(func() -> void:
			_smith_filter = fid
			_rebuild_list()
		)
		filt_row.add_child(fbtn)
	content_list.add_child(filt_row)

	# 3. 3-Column Dark-Oak Forged Gear Grid
	var grid := GridContainer.new()
	grid.name = "SmithForgeGrid"
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	content_list.add_child(grid)

	for def in SaveManager.UNLOCKABLE_EQUIPMENT:
		var iid := String(def["item_id"])
		var item_res := item_cat.get_item(StringName(iid))
		if not _item_matches_smith_filter(item_res):
			continue
		var unlocked := _save_manager.is_equipment_unlocked(iid)
		var is_keepsake := unlocked and _save_manager.selected_keepsake_id == iid
		var cost := int(def["cost"])
		var affordable := (not unlocked) and _save_manager.soul_shards >= cost

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(86, 72)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn.expand_icon = true
		btn.icon = item_res.icon if (item_res != null and item_res.icon != null) else UIDesignSystem.get_ui_icon(&"forge")
		UIDesignSystem.apply_number_font(btn, 9)
		var short_name := String(def["title"]).split(" ")[0]
		if is_keepsake:
			btn.text = "%s\nEQUIP" % short_name
		elif unlocked:
			btn.text = "%s\nOWNED" % short_name
		else:
			btn.text = "%s\n%dS" % [short_name, cost]
		btn.clip_text = true
		btn.tooltip_text = item_res.format_full_tooltip() if item_res != null else String(def["desc"])
		LongPressHint.attach(btn, Callable())

		if is_keepsake:
			var eq_box := UIDesignSystem.make_active_gold_socket_box(5, 5)
			btn.add_theme_stylebox_override("normal", eq_box)
			btn.add_theme_stylebox_override("hover", eq_box)
			btn.add_theme_color_override("font_color", Color("#FFF4D2"))
		else:
			var rar_col := item_res.get_rarity_color() if item_res != null else Color.WHITE
			var tint := rar_col.lerp(Color.WHITE, 0.65)
			var oak_n := UIDesignSystem.make_9slice_box("res://assets/sprites/ui/frames/panel_cabinet_wood.png", 12.0, 5, 5, tint)
			var oak_h := UIDesignSystem.make_9slice_box("res://assets/sprites/ui/frames/panel_cabinet_wood.png", 12.0, 5, 5, Color(1.18, 1.12, 1.02, 1.0))
			btn.add_theme_stylebox_override("normal", oak_n)
			btn.add_theme_stylebox_override("hover", oak_h)
			var fcol := Color("#8BE8FF") if unlocked else (Color("#FFD966") if affordable else Color("#F28B82"))
			btn.add_theme_color_override("font_color", fcol)
			btn.add_theme_color_override("font_hover_color", fcol)
		UIDesignSystem.attach_press_feedback(btn)
		var cap_iid := iid
		btn.pressed.connect(func() -> void: _open_smith_confirm(cap_iid))
		grid.add_child(btn)
		_item_buttons.append(btn)


func _open_relic_inspect(rel: RelicData) -> void:
	_close_altar_confirm()
	if rel == null:
		return
	_altar_confirm_overlay = ColorRect.new()
	_altar_confirm_overlay.name = "RelicInspectOverlay"
	_altar_confirm_overlay.color = Color(0.04, 0.03, 0.07, 0.74)
	_altar_confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_altar_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_altar_confirm_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_altar_confirm_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(292, 0)
	UIDesignSystem.style_cabinet_panel(card, 12, 10)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	var title_lbl := Label.new()
	title_lbl.custom_minimum_size = Vector2(0, 30)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.text = rel.display_name
	title_lbl.add_theme_color_override("font_color", Color("#FFF4D2"))
	title_lbl.add_theme_color_override("font_outline_color", Color("#3A0A12"))
	title_lbl.add_theme_constant_override("outline_size", 3)
	title_lbl.add_theme_stylebox_override("normal", UIDesignSystem.make_crimson_ribbon_box(16, 2))
	vb.add_child(title_lbl)

	var well := PanelContainer.new()
	UIDesignSystem.style_recessed_box(well, UIPalette.BORDER_IRON_DARK, 12, 10)
	vb.add_child(well)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	well.add_child(row)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(52, 52)
	icon_frame.add_theme_stylebox_override("panel", UIDesignSystem.make_active_gold_socket_box(4, 4))
	var ic := TextureRect.new()
	ic.texture = rel.icon
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_frame.add_child(ic)
	row.add_child(icon_frame)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 4)
	row.add_child(info_vb)

	var rar_lbl := Label.new()
	UIDesignSystem.apply_number_font(rar_lbl, 11)
	rar_lbl.text = "[%s] Passive Relic" % rel.get_rarity_name()
	rar_lbl.add_theme_color_override("font_color", rel.get_rarity_color())
	info_vb.add_child(rar_lbl)

	var desc_lbl := Label.new()
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIDesignSystem.apply_number_font(desc_lbl, 10)
	desc_lbl.text = rel.description
	desc_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	info_vb.add_child(desc_lbl)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0, 44)
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.text = "Close"
	UIDesignSystem.apply_number_font(close_btn, 11)
	UIDesignSystem.style_button(close_btn, &"stone")
	UIDesignSystem.attach_press_feedback(close_btn)
	close_btn.pressed.connect(_close_altar_confirm)
	vb.add_child(close_btn)

	UIMotion.pop_in(card)
	close_btn.grab_focus()


func _build_relic_vault_view() -> void:
	var vault_panel := PanelContainer.new()
	vault_panel.name = "RelicVaultPanel"
	UIDesignSystem.style_grimoire_page(vault_panel, 10, 8)
	content_list.add_child(vault_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vault_panel.add_child(vb)

	var all_relics := _relic_catalog.get_all_relics()
	var hdr := Label.new()
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIDesignSystem.apply_number_font(hdr, 10)
	hdr.add_theme_color_override("font_color", Color("#FFD966"))
	hdr.text = "Relic Vault (%d Artifacts) — Tap any pedestal to inspect" % all_relics.size()
	vb.add_child(hdr)

	var grid := GridContainer.new()
	grid.name = "RelicVaultGrid"
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)

	for rel in all_relics:
		var slot_vb := VBoxContainer.new()
		slot_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		slot_vb.add_theme_constant_override("separation", 2)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(54, 54)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = true
		btn.icon = rel.icon
		btn.text = ""
		btn.tooltip_text = rel.format_full_tooltip()
		var sock_var := &"gold" if rel.rarity >= ItemData.Rarity.EPIC else (&"emerald" if rel.rarity == ItemData.Rarity.UNCOMMON else &"stone")
		UIDesignSystem.style_icon_button(btn, sock_var)
		UIDesignSystem.attach_press_feedback(btn)
		var cap_rel := rel
		btn.pressed.connect(func() -> void: _open_relic_inspect(cap_rel))
		slot_vb.add_child(btn)

		var rlbl := Label.new()
		rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rlbl.clip_text = true
		rlbl.custom_minimum_size = Vector2(58, 12)
		UIDesignSystem.apply_number_font(rlbl, 8)
		rlbl.text = rel.get_rarity_name().left(4).to_upper()
		rlbl.add_theme_color_override("font_color", rel.get_rarity_color())
		slot_vb.add_child(rlbl)

		grid.add_child(slot_vb)


func _build_chronicle_ledger_view() -> void:
	# Clean 2-button Sub-Tab bar: Ledger (Records + Runs) | Milestones
	var sub_row := HBoxContainer.new()
	sub_row.name = "HistorySubTabRow"
	sub_row.add_theme_constant_override("separation", 6)
	for spair in [["ledger", "Run Ledger"], ["milestones", "Milestones (%d/%d)" % [_save_manager.unlocked_achievements.size(), SaveManager.ACHIEVEMENT_DEFS.size()]]]:
		var sid := String(spair[0])
		var sbtn := Button.new()
		sbtn.custom_minimum_size = Vector2(110, 44)
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.text = String(spair[1])
		UIDesignSystem.apply_number_font(sbtn, 10)
		UIDesignSystem.style_button(sbtn, &"primary" if _history_subtab == sid else &"stone")
		UIDesignSystem.attach_press_feedback(sbtn)
		sbtn.pressed.connect(func() -> void:
			_history_subtab = sid
			_rebuild_list()
		)
		sub_row.add_child(sbtn)
	content_list.add_child(sub_row)

	if _save_manager != null and _save_manager.has_method("get_daily_bounties"):
		var bounties: Array[Dictionary] = _save_manager.get_daily_bounties()
		if not bounties.is_empty():
			var bounty_panel := PanelContainer.new()
			bounty_panel.name = "DailyBountiesPanel"
			bounty_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UIDesignSystem.style_recessed_box(bounty_panel, Color("#D8A648"), 12, 6)
			var bvb := VBoxContainer.new()
			bvb.add_theme_constant_override("separation", 3)
			bounty_panel.add_child(bvb)

			var bhdr := Label.new()
			UIDesignSystem.apply_number_font(bhdr, 10)
			bhdr.add_theme_color_override("font_color", Color("#FFD966"))
			bhdr.text = "Daily Contracts (Today):"
			bvb.add_child(bhdr)

			for b in bounties:
				var is_done := bool(b.get("done", false))
				var reward_amt := int(b.get("reward", 25))
				var blbl := Label.new()
				blbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				UIDesignSystem.apply_number_font(blbl, 9)
				var tag := "[DONE]" if is_done else ("+%d Shards" % reward_amt)
				blbl.text = "%s %s: %s (%s)" % [
					"◆" if is_done else "◇",
					String(b.get("title", "Contract")),
					String(b.get("desc", "")),
					tag,
				]
				blbl.add_theme_color_override("font_color", Color("#6AE88A") if is_done else Color("#E8DEC8"))
				bvb.add_child(blbl)
			content_list.add_child(bounty_panel)

	if _history_subtab == "milestones":
		var done_cnt := _save_manager.unlocked_achievements.size()
		var total_cnt := SaveManager.ACHIEVEMENT_DEFS.size()
		var prog_panel := PanelContainer.new()
		UIDesignSystem.style_grimoire_page(prog_panel, 10, 8)
		var pvb := VBoxContainer.new()
		pvb.add_theme_constant_override("separation", 6)
		prog_panel.add_child(pvb)

		var plbl := Label.new()
		UIDesignSystem.apply_number_font(plbl, 10)
		plbl.add_theme_color_override("font_color", Color("#FFD966"))
		plbl.text = "Sanctuary Milestones: %d / %d Unlocked" % [done_cnt, total_cnt]
		pvb.add_child(plbl)

		for def in SaveManager.ACHIEVEMENT_DEFS:
			var done := _save_manager.is_achievement_unlocked(String(def["id"]))
			var mcard := PanelContainer.new()
			UIDesignSystem.style_recessed_box(mcard, UIPalette.BORDER_IRON_DARK, 10, 6)
			var mlbl := Label.new()
			mlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			UIDesignSystem.apply_number_font(mlbl, 10)
			mlbl.text = "%s %s (+%d Shards)\n%s" % [
				"◆" if done else "◇",
				String(def["title"]),
				int(def["shards"]),
				String(def["desc"]),
			]
			mlbl.add_theme_color_override("font_color", Color("#6AE88A") if done else Color("#E8DEC8"))
			mcard.add_child(mlbl)
			pvb.add_child(mcard)
		content_list.add_child(prog_panel)
		return

	# Default: LEDGER (Class Mastery Tier Banner + 2x3 Engraved Dark-Oak Stat Plaques + Sealed Run Ledger Cards)
	var cid := _save_manager.selected_class_id
	var cdef := HeroClassData.get_class_def(cid)
	var mtier := _save_manager.get_class_mastery_tier(cid)
	var mastery_card := PanelContainer.new()
	mastery_card.name = "ClassMasteryTierBanner"
	mastery_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIDesignSystem.style_recessed_box(mastery_card, Color("#D8A648"), 12, 6)
	var m_lbl := Label.new()
	m_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIDesignSystem.apply_number_font(m_lbl, 9)
	m_lbl.add_theme_color_override("font_color", Color("#FFD966") if int(mtier.get("tier", 0)) > 0 else Color("#DDD5C8"))
	m_lbl.text = "%s Mastery: %s — %s" % [
		String(cdef.get("title", cid.capitalize())),
		String(mtier.get("title", "Initiate")),
		String(mtier.get("desc", "")),
	]
	mastery_card.add_child(m_lbl)
	content_list.add_child(mastery_card)

	var rec := _save_manager.personal_records
	var stat_grid := GridContainer.new()
	stat_grid.name = "RecordsPlaqueGrid"
	stat_grid.columns = 3
	stat_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_grid.add_theme_constant_override("h_separation", 6)
	stat_grid.add_theme_constant_override("v_separation", 6)
	var stat_items := [
		["BEST FLOOR", "F%d" % int(rec.get("best_floor", 0)), Color("#FFD966")],
		["VICTORIES", "%d" % int(rec.get("total_victories", 0)), Color("#6AE88A")],
		["BEST HEAT", "%d" % int(rec.get("best_heat_cleared", 0)), Color("#F28B82")],
		["MAX HIT", "%d" % int(rec.get("biggest_hit", 0)), Color("#FFAF5F")],
		["JACKPOTS", "%d" % int(rec.get("total_jackpots", 0)), Color("#FFD966")],
		["STREAK", "%d" % _save_manager.daily_streak, Color("#8BE8FF")],
	]
	for st in stat_items:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIDesignSystem.style_recessed_box(tile, UIPalette.BORDER_IRON_DARK, 6, 5)
		var tvb := VBoxContainer.new()
		tvb.alignment = BoxContainer.ALIGNMENT_CENTER
		tvb.add_theme_constant_override("separation", 1)
		tile.add_child(tvb)
		var kl := Label.new()
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UIDesignSystem.apply_number_font(kl, 8)
		kl.add_theme_color_override("font_color", Color("#C4BDD0"))
		kl.text = String(st[0])
		tvb.add_child(kl)
		var vl := Label.new()
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UIDesignSystem.apply_number_font(vl, 13)
		vl.add_theme_color_override("font_color", st[2])
		vl.text = String(st[1])
		tvb.add_child(vl)
		stat_grid.add_child(tile)
	content_list.add_child(stat_grid)

	var hist := _save_manager.run_history
	if hist.is_empty():
		empty_history_label.visible = true
		return
	var ledger_page := PanelContainer.new()
	ledger_page.name = "RunLedgerPage"
	UIDesignSystem.style_grimoire_page(ledger_page, 8, 8)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 5)
	ledger_page.add_child(lvb)
	for idx in range(hist.size()):
		var h: Dictionary = hist[idx]
		var is_vic := bool(h.get("is_victory", false))
		var is_end := bool(h.get("endless_mode", false))
		var row_card := PanelContainer.new()
		UIDesignSystem.style_recessed_box(row_card, UIPalette.BORDER_IRON_DARK, 8, 5)
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 8)
		row_card.add_child(rh)

		var seal := Label.new()
		seal.custom_minimum_size = Vector2(54, 0)
		seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UIDesignSystem.apply_number_font(seal, 9)
		seal.text = "ENDLESS" if is_end else ("VICTORY" if is_vic else "FALLEN")
		seal.add_theme_color_override("font_color", Color("#8BE8FF") if is_end else (Color("#FFD966") if is_vic else Color("#F28B82")))
		rh.add_child(seal)

		var rlbl := Label.new()
		rlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UIDesignSystem.apply_number_font(rlbl, 9)
		var best_h := int(h.get("best_hit", 0))
		var hit_txt := (" | Hit %d" % best_h) if best_h > 0 else ""
		rlbl.text = "#%d  F%d (%d/%d) | %dG%s | +%dS" % [
			hist.size() - idx,
			int(h.get("floor", 1)),
			int(h.get("stage", 1)),
			int(h.get("stages_max", 8)),
			int(h.get("gold", 0)),
			hit_txt,
			int(h.get("shards_earned", 0)),
		]
		rlbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		rh.add_child(rlbl)
		lvb.add_child(row_card)
	content_list.add_child(ledger_page)


func _append_training_dummy_card() -> void:
	var card := PanelContainer.new()
	card.name = "TrainingDummyCard"
	UIDesignSystem.style_grimoire_page(card, 10, 8)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	# 1. Visual Proving Grounds Courtyard Stage (Animated Hero vs 16-bit Straw Dummy!)
	var stage_panel := PanelContainer.new()
	stage_panel.custom_minimum_size = Vector2(0, 104)
	UIDesignSystem.style_recessed_box(stage_panel, UIPalette.BORDER_IRON_DARK, 8, 6)
	vb.add_child(stage_panel)

	var stage := Control.new()
	stage.name = "DummyCourtyardStage"
	stage.custom_minimum_size = Vector2(268, 92)
	stage_panel.add_child(stage)

	var hero_tr := TextureRect.new()
	hero_tr.name = "DummyHeroSprite"
	hero_tr.position = Vector2(36.0, 22.0)
	hero_tr.size = Vector2(56.0, 56.0)
	hero_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hero_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var cid := _save_manager.selected_class_id if _save_manager != null else "ironclad"
	var hsheet := HeroClassData.get_idle_sheet_texture(cid)
	if hsheet != null:
		if _dummy_hero_anim != null and is_instance_valid(_dummy_hero_anim):
			_dummy_hero_anim.queue_free()
		_dummy_hero_anim = CombatantAnimator.new()
		stage.add_child(_dummy_hero_anim)
		_dummy_hero_anim.bind_sprite(hero_tr)
		_dummy_hero_anim.set_sprite_sheet(hsheet, 4)
	stage.add_child(hero_tr)

	var dummy_tr := TextureRect.new()
	dummy_tr.name = "StrawDummySprite"
	dummy_tr.position = Vector2(174.0, 18.0)
	dummy_tr.size = Vector2(56.0, 62.0)
	dummy_tr.pivot_offset = Vector2(28.0, 54.0)
	dummy_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dummy_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dummy_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dummy_tr.texture = UIDesignSystem.get_kit_tex("training_dummy.png")
	stage.add_child(dummy_tr)

	# 2. Live Oak Combat Meter (Last Hit | Best Hit | Total Dmg)
	var meter_row := HBoxContainer.new()
	meter_row.add_theme_constant_override("separation", 6)
	vb.add_child(meter_row)

	var last_lbl := Label.new()
	var best_lbl := Label.new()
	var tot_lbl := Label.new()
	for pair in [[last_lbl, "Last: %d" % _dummy_last_hit, Color("#FFD966")], [best_lbl, "Best: %d" % _dummy_best_hit, Color("#FFAF5F")], [tot_lbl, "Total: %d" % _dummy_total_dmg, Color("#8BE8FF")]]:
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIDesignSystem.style_recessed_box(box, UIPalette.BORDER_IRON_DARK, 6, 4)
		var l: Label = pair[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UIDesignSystem.apply_number_font(l, 10)
		l.add_theme_color_override("font_color", pair[2])
		l.text = String(pair[1])
		box.add_child(l)
		meter_row.add_child(box)

	var out_lbl := Label.new()
	out_lbl.name = "DummyReadout"
	out_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	out_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIDesignSystem.apply_number_font(out_lbl, 10)
	out_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	out_lbl.text = "%s (+%d Altar ATK) — Tap Strike or Ultimate!" % [cid.capitalize(), _save_manager.get_upgrade_level("sharpened_edge")]
	vb.add_child(out_lbl)

	var trigger_hit := func(is_ult: bool) -> void:
		var dmg := run_training_dummy_strike(is_ult)
		_dummy_last_hit = dmg
		_dummy_best_hit = maxi(_dummy_best_hit, dmg)
		_dummy_total_dmg += dmg
		last_lbl.text = "Last: %d" % _dummy_last_hit
		best_lbl.text = "Best: %d" % _dummy_best_hit
		tot_lbl.text = "Total: %d" % _dummy_total_dmg
		out_lbl.text = ("ULTIMATE CRIT: %d DMG!" % dmg) if is_ult else ("Strike Hit: %d DMG" % dmg)
		# Hero lunge + Straw Dummy flash & recoil wobble + floating pixel damage number!
		if not UIMotion.reduced_motion and is_inside_tree():
			var htw := hero_tr.create_tween()
			htw.tween_property(hero_tr, "position:x", 56.0, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			htw.tween_property(hero_tr, "position:x", 36.0, 0.14)
			var dtw := dummy_tr.create_tween()
			dummy_tr.modulate = Color(1.8, 1.5, 1.2, 1.0)
			dtw.tween_property(dummy_tr, "rotation_degrees", 14.0 if is_ult else 9.0, 0.06)
			dtw.parallel().tween_property(dummy_tr, "modulate", Color.WHITE, 0.14)
			dtw.tween_property(dummy_tr, "rotation_degrees", -6.0, 0.09)
			dtw.tween_property(dummy_tr, "rotation_degrees", 0.0, 0.09)
			var pop := Label.new()
			pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pop.position = Vector2(182.0, 12.0)
			UIDesignSystem.apply_number_font(pop, 14 if is_ult else 12)
			pop.text = ("-%d!" % dmg) if is_ult else ("-%d" % dmg)
			pop.add_theme_color_override("font_color", Color("#FFD966") if is_ult else Color("#FFF4D2"))
			pop.add_theme_color_override("font_outline_color", Color("#180C14"))
			pop.add_theme_constant_override("outline_size", 3)
			stage.add_child(pop)
			var ptw := pop.create_tween()
			ptw.tween_property(pop, "position:y", -10.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			ptw.parallel().tween_property(pop, "modulate:a", 0.0, 0.45)
			ptw.tween_callback(pop.queue_free)

	# 3. Rounded Stone Action Row: Test Strike | Test Ultimate | Reset
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vb.add_child(row)

	var strike_btn := Button.new()
	strike_btn.name = "DummyStrikeBtn"
	strike_btn.custom_minimum_size = Vector2(96, 44)
	strike_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strike_btn.text = "Strike"
	UIDesignSystem.apply_number_font(strike_btn, 11)
	UIDesignSystem.style_button(strike_btn, &"stone")
	UIDesignSystem.attach_press_feedback(strike_btn)
	strike_btn.pressed.connect(func() -> void: trigger_hit.call(false))
	row.add_child(strike_btn)

	var ult_btn := Button.new()
	ult_btn.name = "DummyUltBtn"
	ult_btn.custom_minimum_size = Vector2(106, 44)
	ult_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ult_btn.text = "Ultimate"
	UIDesignSystem.apply_number_font(ult_btn, 11)
	UIDesignSystem.style_button(ult_btn, &"primary")
	UIDesignSystem.attach_press_feedback(ult_btn)
	ult_btn.pressed.connect(func() -> void: trigger_hit.call(true))
	row.add_child(ult_btn)

	var rst_btn := Button.new()
	rst_btn.name = "DummyResetBtn"
	rst_btn.custom_minimum_size = Vector2(58, 44)
	rst_btn.text = "Reset"
	UIDesignSystem.apply_number_font(rst_btn, 10)
	UIDesignSystem.style_button(rst_btn, &"danger")
	UIDesignSystem.attach_press_feedback(rst_btn)
	rst_btn.pressed.connect(func() -> void:
		_dummy_last_hit = 0
		_dummy_best_hit = 0
		_dummy_total_dmg = 0
		last_lbl.text = "Last: 0"
		best_lbl.text = "Best: 0"
		tot_lbl.text = "Total: 0"
		out_lbl.text = "Combat meter reset."
	)
	row.add_child(rst_btn)

	content_list.add_child(card)


func run_training_dummy_strike(is_ultimate: bool = false) -> int:
	var cid := _save_manager.selected_class_id if _save_manager != null else "ironclad"
	var atk := 6 + (_save_manager.get_upgrade_level("sharpened_edge") if _save_manager != null else 0)
	match cid:
		"gilded_rogue":
			atk += 2
		"stormcaller":
			atk += 1
		"warlock":
			atk += 2
	return roundi(float(atk) * (2.4 if is_ultimate else 1.35))


func _on_buy_upgrade(upgrade_id: String) -> void:
	var res := _save_manager.purchase_upgrade(upgrade_id)
	show_feedback(String(res.get("message", "")), bool(res.get("ok", false)))


func _on_select_skin(skin_id: String) -> void:
	var res := _save_manager.unlock_or_select_skin(skin_id)
	show_feedback(String(res.get("message", "")), bool(res.get("ok", false)))


func _on_unlock_item(item_id: String) -> void:
	var res := _save_manager.unlock_equipment(item_id)
	show_feedback(String(res.get("message", "")), bool(res.get("ok", false)))


func _on_smith_item_pressed(item_id: String) -> void:
	if _save_manager == null:
		return
	if _save_manager.is_equipment_unlocked(item_id):
		var res := _save_manager.set_selected_keepsake(item_id)
		show_feedback(String(res.get("message", "")), bool(res.get("ok", false)))
	else:
		_on_unlock_item(item_id)
