extends ColorRect
class_name HubModal

signal hub_closed
signal save_run_requested
signal resume_run_requested

enum HubTab { UPGRADES, UNLOCKS, SHRINE, HISTORY }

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
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.add_theme_constant_override("margin_right", 14)
		pad.add_child(content_list)
		content_scroll.add_child(pad)
	content_list.mouse_filter = Control.MOUSE_FILTER_PASS
	upgrades_tab_button.pressed.connect(func() -> void: set_tab(HubTab.UPGRADES))
	unlocks_tab_button.pressed.connect(func() -> void: set_tab(HubTab.UNLOCKS))
	shrine_tab_button.pressed.connect(func() -> void: set_tab(HubTab.SHRINE))
	history_tab_button.pressed.connect(func() -> void: set_tab(HubTab.HISTORY))
	save_run_button.pressed.connect(func() -> void: save_run_requested.emit())
	resume_run_button.pressed.connect(func() -> void: resume_run_requested.emit())
	close_hub_button.pressed.connect(close_hub)


func _apply_styles() -> void:
	UIDesignSystem.style_cabinet_panel(card_panel, 10, 8)
	hub_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hub_title_label.add_theme_color_override("font_color", Color("#FFF4D2"))
	hub_title_label.add_theme_color_override("font_outline_color", Color("#3A0A12"))
	hub_title_label.add_theme_constant_override("outline_size", 3)
	hub_title_label.add_theme_stylebox_override("normal", UIDesignSystem.make_crimson_ribbon_box(24, 5))
	shards_label.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	UIDesignSystem.apply_number_font(shards_label, 12)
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
	shards_label.text = "%d Shards" % shards
	resume_run_button.disabled = _save_manager == null or not _save_manager.has_saved_run()

	var cid := _save_manager.selected_class_id if _save_manager != null else "ironclad"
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

	_style_tab(upgrades_tab_button, active_tab == HubTab.UPGRADES)
	_style_tab(unlocks_tab_button, active_tab == HubTab.UNLOCKS)
	_style_tab(shrine_tab_button, active_tab == HubTab.SHRINE)
	_style_tab(history_tab_button, active_tab == HubTab.HISTORY)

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
		var active_defs: Array = []
		var maxed_defs: Array = []
		for def in SaveManager.UPGRADE_DEFS:
			var uid_chk := String(def["id"])
			if _save_manager.get_upgrade_level(uid_chk) >= int(def["max_level"]):
				maxed_defs.append(def)
			else:
				active_defs.append(def)
		for def in active_defs:
			_append_upgrade_button(def)
		if not maxed_defs.is_empty():
			var fold_btn := Button.new()
			fold_btn.name = "MaxedFoldButton"
			fold_btn.custom_minimum_size = Vector2(0, 44)
			fold_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fold_btn.add_theme_font_size_override("font_size", 10)
			fold_btn.text = ("%s Maxed (%d)" % ["▾" if _show_maxed_upgrades else "▸", maxed_defs.size()])
			UIDesignSystem.style_button(fold_btn, &"stone")
			UIDesignSystem.attach_press_feedback(fold_btn)
			fold_btn.pressed.connect(func() -> void:
				_show_maxed_upgrades = not _show_maxed_upgrades
				_rebuild_list()
			)
			content_list.add_child(fold_btn)
			if _show_maxed_upgrades:
				for mdef in maxed_defs:
					_append_upgrade_button(mdef)

		# Slot Machine Cabinet Skins section at bottom of Fortune Altar
		var skin_hdr := Label.new()
		skin_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		skin_hdr.add_theme_font_size_override("font_size", 10)
		skin_hdr.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
		skin_hdr.text = "Slot Cabinet Skins (Cosmetic):"
		content_list.add_child(skin_hdr)
		for sdef in SaveManager.CABINET_SKINS:
			var sid := String(sdef["id"])
			var owned := _save_manager.is_skin_unlocked(sid)
			var equipped := _save_manager.selected_skin_id == sid
			var scost := int(sdef["cost"])
			var sbtn := Button.new()
			sbtn.custom_minimum_size = Vector2(0, 44)
			sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sbtn.focus_mode = Control.FOCUS_ALL
			sbtn.mouse_filter = Control.MOUSE_FILTER_PASS
			sbtn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			sbtn.icon = UIDesignSystem.get_ui_icon(&"prism")
			sbtn.add_theme_font_size_override("font_size", 10)
			var tag := "EQUIPPED" if equipped else ("OWNED (Tap: Equip)" if owned else ("%d Shards" % scost))
			sbtn.text = "%s - %s\n%s" % [String(sdef["title"]), tag, String(sdef["desc"])]
			sbtn.disabled = (not owned) and _save_manager.soul_shards < scost
			UIDesignSystem.style_button(sbtn, &"amber" if equipped else (&"selected" if owned else &"stone"))
			sbtn.pressed.connect(func() -> void: _on_select_skin(sid))
			content_list.add_child(sbtn)
			_item_buttons.append(sbtn)

	elif active_tab == HubTab.UNLOCKS:
		content_scroll.visible = true
		empty_history_label.visible = false
		var item_cat := ItemCatalog.new()
		for def in SaveManager.UNLOCKABLE_EQUIPMENT:
			var iid := String(def["item_id"])
			var unlocked := _save_manager.is_equipment_unlocked(iid)
			var cost := int(def["cost"])
			var item_res := item_cat.get_item(StringName(iid))
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(268, 46)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.focus_mode = Control.FOCUS_ALL
			btn.mouse_filter = Control.MOUSE_FILTER_PASS
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.icon = item_res.icon if (item_res != null and item_res.icon != null) else UIDesignSystem.get_ui_icon(&"forge")
			btn.add_theme_font_size_override("font_size", 10)
			var rarity_tag := ("[%s] " % item_res.get_rarity_name()) if item_res != null else ""
			var stats_line := item_res.format_stat_summary() if item_res != null else String(def["desc"])
			var is_keepsake := unlocked and _save_manager.selected_keepsake_id == iid
			var status_str := "KEEPSAKE" if is_keepsake else ("UNLOCKED (Tap: Equip)" if unlocked else ("%d Shards" % cost))
			btn.text = "%s%s - %s\n%s" % [
				rarity_tag,
				String(def["title"]),
				status_str,
				stats_line,
			]
			btn.tooltip_text = item_res.format_full_tooltip() if item_res != null else String(def["desc"])
			LongPressHint.attach(btn, Callable())
			btn.disabled = (not unlocked) and _save_manager.soul_shards < cost
			var is_legendary := item_res != null and item_res.rarity == ItemData.Rarity.LEGENDARY
			# Keep dark-iron background behind Legendary gold text for crisp >8:1 contrast (no yellow-on-gold!)
			UIDesignSystem.style_button(btn, &"amber" if is_keepsake else (&"selected" if unlocked else &"stone"))
			if is_legendary and not unlocked:
				btn.add_theme_color_override("font_color", Color("#FFD86B"))
				btn.add_theme_color_override("font_hover_color", Color("#FFF0A8"))
				btn.add_theme_color_override("font_disabled_color", Color("#B59862"))
			btn.pressed.connect(func() -> void: _on_smith_item_pressed(iid))
			content_list.add_child(btn)
			_item_buttons.append(btn)

	elif active_tab == HubTab.SHRINE:
		content_scroll.visible = true
		empty_history_label.visible = false
		for rel in _relic_catalog.get_all_relics():
			var row := PanelContainer.new()
			row.mouse_filter = Control.MOUSE_FILTER_PASS
			row.tooltip_text = rel.format_full_tooltip()
			LongPressHint.attach(row, Callable())
			UIDesignSystem.style_rarity_card(row, int(rel.rarity), false)
			var hbox := HBoxContainer.new()
			hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hbox.add_theme_constant_override("separation", 6)
			row.add_child(hbox)
			var ic := TextureRect.new()
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ic.custom_minimum_size = Vector2(28, 28)
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.texture = rel.icon
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hbox.add_child(ic)
			var lbl := Label.new()
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl.custom_minimum_size = Vector2(210, 0)
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.add_theme_font_size_override("font_size", 10)
			lbl.add_theme_color_override("font_color", rel.get_rarity_color())
			lbl.text = "[%s] %s\n%s" % [rel.get_rarity_name(), rel.display_name, rel.description]
			hbox.add_child(lbl)
			content_list.add_child(row)

	else:
		var hist := _save_manager.run_history
		content_scroll.visible = true
		empty_history_label.visible = false
		# All-Time Personal Records card at top of Chronicle
		var rec := _save_manager.personal_records
		var rec_panel := PanelContainer.new()
		rec_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIDesignSystem.style_recessed_box(rec_panel, UIPalette.TEXT_MANA, 6, 4)
		var rec_lbl := Label.new()
		rec_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rec_lbl.custom_minimum_size = Vector2(250, 0)
		rec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rec_lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
		rec_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		rec_lbl.text = "All-Time Records:\nBest Floor: F%d  |  Victories: %d  |  Best Heat: %d\nBiggest Single Hit: %d  |  Total Jackpots: %d  |  Daily Streak: %d" % [
			int(rec.get("best_floor", 0)),
			int(rec.get("total_victories", 0)),
			int(rec.get("best_heat_cleared", 0)),
			int(rec.get("biggest_hit", 0)),
			int(rec.get("total_jackpots", 0)),
			_save_manager.daily_streak,
		]
		rec_panel.add_child(rec_lbl)
		content_list.add_child(rec_panel)

		# Milestones banner card at top of Chronicle
		var ms_panel := PanelContainer.new()
		ms_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIDesignSystem.style_recessed_box(ms_panel, UIPalette.FOCUS_GOLD, 6, 4)
		var ms_lbl := Label.new()
		ms_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ms_lbl.custom_minimum_size = Vector2(250, 0)
		ms_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ms_lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
		ms_lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
		var ms_lines: PackedStringArray = ["Milestones (%d/%d):" % [_save_manager.unlocked_achievements.size(), SaveManager.ACHIEVEMENT_DEFS.size()]]
		for def in SaveManager.ACHIEVEMENT_DEFS:
			var done := _save_manager.is_achievement_unlocked(String(def["id"]))
			ms_lines.append("%s %s (+%dS): %s" % ["[DONE]" if done else "[  ]", String(def["title"]), int(def["shards"]), String(def["desc"])])
		ms_lbl.text = "\n".join(ms_lines)
		ms_panel.add_child(ms_lbl)
		content_list.add_child(ms_panel)

		if hist.is_empty():
			empty_history_label.visible = true
		for idx in range(hist.size()):
			var h: Dictionary = hist[idx]
			var panel := PanelContainer.new()
			panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.add_theme_stylebox_override(
				"panel",
				UIPalette.make_pixel_box(UIPalette.BG_CABINET_RECESSED, UIPalette.BORDER_IRON_DARK, 1, 0, 6, 4)
			)
			var lbl := Label.new()
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var tag := "[ENDLESS] " if bool(h.get("endless_mode", false)) else ("[VICTORY] " if bool(h.get("is_victory", false)) else "")
			var best_h := int(h.get("best_hit", 0))
			var hit_txt := (" | Best %d" % best_h) if best_h > 0 else ""
			lbl.text = "%sRun #%d: Floor %d (%d/%d) | %d Clears | %dG%s | +%d Shards" % [
				tag,
				hist.size() - idx,
				int(h.get("floor", 1)),
				int(h.get("stage", 1)),
				int(h.get("stages_max", 8)),
				int(h.get("encounters_cleared", 0)),
				int(h.get("gold", 0)),
				hit_txt,
				int(h.get("shards_earned", 0)),
			]
			panel.add_child(lbl)
			content_list.add_child(panel)
		_append_training_dummy_card()


func _append_training_dummy_card() -> void:
	var card := PanelContainer.new()
	card.name = "TrainingDummyCard"
	UIDesignSystem.style_card(card, UIPalette.FOCUS_GOLD, UIPalette.BG_CABINET_RECESSED, 8, 6)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var hdr := Label.new()
	hdr.text = "TRAINING GROUNDS DUMMY"
	hdr.add_theme_font_size_override("font_size", UIDesignSystem.FONT_CAPTION)
	hdr.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	vb.add_child(hdr)

	var out_lbl := Label.new()
	out_lbl.name = "DummyReadout"
	out_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out_lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	out_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	out_lbl.text = "Test your selected Hero (%s) and Altar bonuses." % _save_manager.selected_class_id.capitalize()
	vb.add_child(out_lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vb.add_child(row)

	var strike_btn := Button.new()
	strike_btn.name = "DummyStrikeBtn"
	strike_btn.custom_minimum_size = Vector2(110, 44)
	strike_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strike_btn.text = "Test Strike"
	UIDesignSystem.style_button(strike_btn, &"amber")
	strike_btn.pressed.connect(func() -> void:
		var dmg := run_training_dummy_strike(false)
		out_lbl.text = "Dummy Strike: %d dmg (%s + Altar +%d ATK)" % [dmg, _save_manager.selected_class_id.capitalize(), _save_manager.get_upgrade_level("sharpened_edge")]
		UIMotion.flash_highlight(card, Color(1.2, 1.15, 0.9, 1.0), 0.14)
	)
	row.add_child(strike_btn)

	var ult_btn := Button.new()
	ult_btn.name = "DummyUltBtn"
	ult_btn.custom_minimum_size = Vector2(110, 44)
	ult_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ult_btn.text = "Test Ultimate"
	UIDesignSystem.style_button(ult_btn, &"primary")
	ult_btn.pressed.connect(func() -> void:
		var dmg := run_training_dummy_strike(true)
		out_lbl.text = "Dummy ULTIMATE CRIT: %d dmg! (%s)" % [dmg, _save_manager.selected_class_id.capitalize()]
		UIMotion.flash_highlight(card, Color(1.3, 1.1, 0.75, 1.0), 0.18)
	)
	row.add_child(ult_btn)
	content_list.add_child(card)
	content_list.move_child(card, 0)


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
