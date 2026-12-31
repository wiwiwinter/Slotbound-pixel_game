class_name CodexViewHelper
extends RefCounted

# Illustrated RPG Grimoire builders for all 5 Codex chapters:
# 0: Odds, 1: Symbols, 2: Classes, 3: Bosses, 4: Bestiary.

const SYMBOL_CODEX_INFO := [
	{"id": "sword", "name": "Sword", "role": "ATTACK", "role_color": Color("#FF8A7A"), "icon": "res://assets/sprites/symbols/sym_sword.png", "desc": "Physical strike. 3x = Cleave (+3 Bleed)."},
	{"id": "lightning", "name": "Lightning", "role": "CRIT", "role_color": Color("#6FE3FF"), "icon": "res://assets/sprites/symbols/sym_lightning.png", "desc": "High-crit shock. 3x = Crit + 2 Vulnerable."},
	{"id": "diamond", "name": "Diamond", "role": "BURST", "role_color": Color("#9BD4FF"), "icon": "res://assets/sprites/symbols/sym_diamond.png", "desc": "Heavy piercing burst + bonus Gold."},
	{"id": "shield", "name": "Shield", "role": "DEFENSE", "role_color": Color("#9EC5FF"), "icon": "res://assets/sprites/symbols/sym_shield.png", "desc": "Grants Block to absorb enemy attacks."},
	{"id": "gold", "name": "Gold", "role": "TREASURE", "role_color": Color("#FFD966"), "icon": "res://assets/sprites/symbols/sym_gold.png", "desc": "Earns Gold coins for Merchant & wagers."},
	{"id": "heart", "name": "Heart", "role": "HEAL", "role_color": Color("#6AE88A"), "icon": "res://assets/sprites/symbols/sym_heart.png", "desc": "Restores Hero HP. 3x = Major Heal."},
	{"id": "potion", "name": "Potion", "role": "CLEANSE", "role_color": Color("#7CE8B5"), "icon": "res://assets/sprites/symbols/sym_potion.png", "desc": "Heals HP and cleanses active debuffs."},
	{"id": "wild", "name": "Wild", "role": "JACKPOT", "role_color": Color("#FFD966"), "icon": "res://assets/sprites/symbols/sym_wild.png", "desc": "Matches any non-Skull. 3x = Grand Jackpot!"},
	{"id": "skull", "name": "Skull", "role": "HAZARD", "role_color": Color("#F28B82"), "icon": "res://assets/sprites/symbols/sym_skull.png", "desc": "Self-curse (-5/-10 HP). Warlock turns Skulls into damage!"},
]

const CLASS_ACCENTS := {
	"ironclad": Color("#9EC5FF"),
	"stormcaller": Color("#6FE3FF"),
	"gilded_rogue": Color("#FFD966"),
	"paladin": Color("#FFF0A8"),
	"warlock": Color("#D98CFF"),
}


class _PixelMeterBar extends Control:
	var ratio: float = 0.0
	var fill_color: Color = Color("#58C4DD")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(60, 10)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _draw() -> void:
		var w := floorf(size.x)
		var h := floorf(size.y)
		if w < 6.0 or h < 4.0:
			return
		# 1px obsidian outline + dark recessed trough
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#140F1C"))
		draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color("#201829"))
		draw_rect(Rect2(1.0, 1.0, w - 2.0, 1.0), Color("#120D19"))
		var inner_w := w - 2.0
		var fill_w := floorf(inner_w * clampf(ratio, 0.0, 1.0))
		if fill_w >= 2.0:
			draw_rect(Rect2(1.0, 1.0, fill_w, h - 2.0), fill_color)
			# Crisp top bevel highlight & bottom shadow
			draw_rect(Rect2(1.0, 1.0, fill_w, 2.0), fill_color.lightened(0.28))
			draw_rect(Rect2(1.0, h - 2.0, fill_w, 1.0), fill_color.darkened(0.32))


static func _clear_children(container: Node) -> void:
	if container == null:
		return
	for c in container.get_children():
		container.remove_child(c)
		c.free()


static func _make_icon_socket(tex: Texture2D, socket_size: int = 28, gold_trim: bool = false, silhouette: bool = false) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size = Vector2(socket_size, socket_size)
	if gold_trim:
		frame.add_theme_stylebox_override("panel", UIDesignSystem.make_active_gold_socket_box(3, 3))
	else:
		frame.add_theme_stylebox_override("panel", UIPalette.make_pixel_box(Color("#1A1324"), Color("#564666"), 1, 2, 2, 2))
	var ic := TextureRect.new()
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.texture = tex
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if silhouette:
		ic.modulate = Color(0.08, 0.08, 0.12, 0.92)
	frame.add_child(ic)
	return frame


static func _make_section_header(title: String) -> Label:
	var hdr := Label.new()
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIDesignSystem.apply_number_font(hdr, 10)
	hdr.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	hdr.add_theme_color_override("font_outline_color", Color("#140F1C"))
	hdr.add_theme_constant_override("outline_size", 2)
	hdr.text = title
	return hdr


static func rebuild_bestiary_list(bestiary_vbox: VBoxContainer, save_manager: SaveManager) -> void:
	if bestiary_vbox == null:
		return
	_clear_children(bestiary_vbox)
	var total_discovered := 0
	for entry in CodexData.BESTIARY_ENTRIES:
		var uid := String(entry["id"])
		var kills := save_manager.get_enemy_kill_count(uid) if save_manager != null else 0
		if kills > 0:
			total_discovered += 1
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		var is_boss := String(entry["tier"]).begins_with("Boss")
		var border := UIPalette.semantic_color(&"hp") if is_boss else (UIPalette.FOCUS_GOLD if kills > 0 else UIPalette.BORDER_IRON_DARK)
		UIDesignSystem.style_recessed_box(card, border, 8, 5)
		var hbox := HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		hbox.add_theme_constant_override("separation", 8)
		card.add_child(hbox)

		var tex := load(String(entry["sprite"])) as Texture2D
		hbox.add_child(_make_icon_socket(tex, 34, is_boss and kills > 0, kills == 0))

		var info_vb := VBoxContainer.new()
		info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		hbox.add_child(info_vb)

		var top_row := HBoxContainer.new()
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_theme_constant_override("separation", 4)
		info_vb.add_child(top_row)

		var title_lbl := Label.new()
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.clip_text = true
		UIDesignSystem.apply_number_font(title_lbl, 10)
		if kills == 0:
			title_lbl.text = "[%s] ???" % String(entry["tier"])
			title_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		else:
			title_lbl.text = "[%s] %s" % [String(entry["tier"]), String(entry["name"])]
			title_lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD if is_boss else UIPalette.TEXT_PRIMARY)
		top_row.add_child(title_lbl)

		var slay_lbl := Label.new()
		slay_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIDesignSystem.apply_number_font(slay_lbl, 9)
		slay_lbl.text = "Slain: %d" % kills if kills > 0 else "Unmet"
		slay_lbl.add_theme_color_override("font_color", Color("#6AE88A") if kills > 0 else UIPalette.TEXT_MUTED)
		top_row.add_child(slay_lbl)

		var desc_lbl := Label.new()
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 9)
		desc_lbl.text = String(entry["desc"]) if kills > 0 else "Defeat in the dungeon to unlock Bestiary entry."
		desc_lbl.add_theme_color_override("font_color", Color("#DDD5C8") if kills > 0 else UIPalette.TEXT_MUTED)
		info_vb.add_child(desc_lbl)

		if kills > 0:
			var hunter_lbl := Label.new()
			hunter_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UIDesignSystem.apply_number_font(hunter_lbl, 8)
			if kills >= 5:
				hunter_lbl.text = "Hunter Rank: +5% Dmg!"
				hunter_lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
			else:
				hunter_lbl.text = "Hunter: %d/5 kills" % kills
				hunter_lbl.add_theme_color_override("font_color", Color("#8BE8FF"))
			info_vb.add_child(hunter_lbl)

		bestiary_vbox.add_child(card)

	var hdr := _make_section_header("Bestiary Discovered: %d / %d" % [total_discovered, CodexData.BESTIARY_ENTRIES.size()])
	bestiary_vbox.add_child(hdr)
	bestiary_vbox.move_child(hdr, 0)


static func rebuild_symbols_view(cards_vbox: VBoxContainer, cfg: SlotProbabilityConfig) -> void:
	if cards_vbox == null:
		return
	_clear_children(cards_vbox)
	cards_vbox.add_child(_make_section_header("REEL SYMBOLS & COMBOS"))

	for info in SYMBOL_CODEX_INFO:
		var sid := StringName(String(info["id"]))
		var sym: SlotSymbolData = cfg.get_symbol_by_id(sid) if cfg != null else null
		var tex: Texture2D = sym.icon if (sym != null and sym.icon != null) else (load(String(info["icon"])) as Texture2D)
		var is_wild := String(info["id"]) == "wild"
		var is_hazard := String(info["id"]) == "skull"
		var border := UIPalette.semantic_color(&"hp") if is_hazard else (UIPalette.FOCUS_GOLD if is_wild else UIPalette.BORDER_IRON_DARK)

		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		UIDesignSystem.style_recessed_box(card, border, 8, 5)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		row.add_child(_make_icon_socket(tex, 30, is_wild, false))

		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		row.add_child(vb)

		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_theme_constant_override("separation", 6)
		vb.add_child(top)

		var nm := Label.new()
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIDesignSystem.apply_number_font(nm, 10)
		nm.text = String(info["name"])
		nm.add_theme_color_override("font_color", UIPalette.TEXT_HP if is_hazard else (UIPalette.TEXT_GOLD if is_wild else UIPalette.TEXT_PRIMARY))
		top.add_child(nm)

		var role_lbl := Label.new()
		role_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIDesignSystem.apply_number_font(role_lbl, 8)
		role_lbl.text = "[%s]" % String(info["role"])
		role_lbl.add_theme_color_override("font_color", info["role_color"])
		top.add_child(role_lbl)

		var desc := Label.new()
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 9)
		desc.text = String(info["desc"])
		desc.add_theme_color_override("font_color", Color("#DDD5C8"))
		vb.add_child(desc)

		cards_vbox.add_child(card)

	var extra := PanelContainer.new()
	extra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIDesignSystem.style_recessed_box(extra, UIPalette.BORDER_IRON_DARK, 12, 6)
	var extra_lbl := Label.new()
	extra_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	extra_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	extra_lbl.add_theme_font_size_override("font_size", 9)
	extra_lbl.add_theme_color_override("font_color", Color("#D8E6FF"))
	extra_lbl.text = "Reel Smith Enchants: Vampiric, Chain Lightning, Gilded, Warded.\nGrid Hazards: Burn (+dmg/self-dmg), Frost (-power), Curse (+Skull)."
	extra.add_child(extra_lbl)
	cards_vbox.add_child(extra)


static func rebuild_classes_view(cards_vbox: VBoxContainer, save_manager: SaveManager) -> void:
	if cards_vbox == null:
		return
	_clear_children(cards_vbox)
	cards_vbox.add_child(_make_section_header("HERO CLASSES & PERKS"))

	var active_cid := save_manager.selected_class_id if save_manager != null else "ironclad"
	for cdef in HeroClassData.get_all_classes():
		var cid := String(cdef["id"])
		var is_active := cid == active_cid
		var accent: Color = CLASS_ACCENTS.get(cid, UIPalette.TEXT_GOLD)

		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		UIDesignSystem.style_recessed_box(card, accent if is_active else UIPalette.BORDER_IRON_DARK, 8, 6)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var portrait := HeroClassData.get_portrait_texture(cid)
		row.add_child(_make_icon_socket(portrait, 40, is_active, false))

		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		row.add_child(vb)

		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_theme_constant_override("separation", 4)
		vb.add_child(top)

		var nm := Label.new()
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIDesignSystem.apply_number_font(nm, 11)
		nm.text = String(cdef["title"]).to_upper()
		nm.add_theme_color_override("font_color", accent)
		top.add_child(nm)

		var tag := Label.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIDesignSystem.apply_number_font(tag, 8)
		tag.text = "[ACTIVE]" if is_active else String(cdef["role"])
		tag.add_theme_color_override("font_color", Color("#6AE88A") if is_active else Color("#D6C7B2"))
		top.add_child(tag)

		var stats := Label.new()
		stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIDesignSystem.apply_number_font(stats, 9)
		stats.text = "HP %d · ATK %d · DEF %d · CRIT %d%%" % [
			int(cdef["max_hp"]), int(cdef["attack"]), int(cdef["defense"]), roundi(float(cdef["crit_chance"]) * 100.0)
		]
		stats.add_theme_color_override("font_color", Color("#FFD966"))
		vb.add_child(stats)

		var perk := Label.new()
		perk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		perk.add_theme_font_size_override("font_size", 9)
		perk.text = String(cdef["special_ability"])
		perk.add_theme_color_override("font_color", Color("#EFE8DC"))
		vb.add_child(perk)

		var bias := Label.new()
		bias.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bias.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bias.add_theme_font_size_override("font_size", 8)
		bias.text = "Reels: %s" % String(cdef["slot_bonus_text"])
		bias.add_theme_color_override("font_color", Color("#9BC5E8"))
		vb.add_child(bias)

		cards_vbox.add_child(card)


static func rebuild_bosses_view(cards_vbox: VBoxContainer, save_manager: SaveManager) -> void:
	if cards_vbox == null:
		return
	_clear_children(cards_vbox)
	cards_vbox.add_child(_make_section_header("FLOOR BOSSES & COMBAT"))

	for entry in CodexData.BESTIARY_ENTRIES:
		if not String(entry["tier"]).begins_with("Boss"):
			continue
		var uid := String(entry["id"])
		var kills := save_manager.get_enemy_kill_count(uid) if save_manager != null else 0
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		UIDesignSystem.style_recessed_box(card, UIPalette.semantic_color(&"hp"), 8, 6)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var tex := load(String(entry["sprite"])) as Texture2D
		row.add_child(_make_icon_socket(tex, 38, kills > 0, kills == 0))

		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		row.add_child(vb)

		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_theme_constant_override("separation", 4)
		vb.add_child(top)

		var nm := Label.new()
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.clip_text = true
		UIDesignSystem.apply_number_font(nm, 10)
		nm.text = String(entry["name"]) if kills > 0 else "??? (Undiscovered Boss)"
		nm.add_theme_color_override("font_color", UIPalette.TEXT_GOLD if kills > 0 else UIPalette.TEXT_MUTED)
		top.add_child(nm)

		var badge := Label.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIDesignSystem.apply_number_font(badge, 8)
		badge.text = "[%s]" % String(entry["tier"])
		badge.add_theme_color_override("font_color", Color("#FF8A7A"))
		top.add_child(badge)

		var desc := Label.new()
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 9)
		desc.text = String(entry["desc"]) if kills > 0 else "Phase 2 enrages at <=50% HP. Defeat this Boss to unlock its dossier."
		desc.add_theme_color_override("font_color", Color("#EFE8DC") if kills > 0 else UIPalette.TEXT_MUTED)
		vb.add_child(desc)

		cards_vbox.add_child(card)

	var rules := PanelContainer.new()
	rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIDesignSystem.style_recessed_box(rules, UIPalette.BORDER_IRON_DARK, 12, 6)
	var rules_lbl := Label.new()
	rules_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules_lbl.add_theme_font_size_override("font_size", 9)
	rules_lbl.add_theme_color_override("font_color", Color("#D8E6FF"))
	rules_lbl.text = (
		"Combo Fever: 3 winning spins ignite +30% dmg & +1 Ult charge.\n"
		+ "Statuses: BLD/PSN (DoT), WKN (-25% Atk), VLN (+30% Taken), RGN (Heal), HEX (+Skull).\n"
		+ "Heat 0..5: +%d%% foes & +25%% Shards per Heat." % roundi(RunProgressionController.HEAT_STAT_STEP * 100.0)
	)
	rules.add_child(rules_lbl)
	cards_vbox.add_child(rules)


static func format_live_odds_text(
	cfg: SlotProbabilityConfig,
	player: CombatantState,
	relic_manager: RelicManager
) -> String:
	if cfg == null:
		return ""
	var odds_parts: PackedStringArray = []
	for sym in cfg.symbols:
		if sym != null:
			odds_parts.append("%s %.0f%%" % [sym.display_name, cfg.get_probability_percent(sym.symbol_id)])
	var stats_line := ""
	if player != null:
		var syn_count := relic_manager.active_synergies.size() if relic_manager != null else 0
		var rel_count := relic_manager.collected_relics.size() if relic_manager != null else 0
		stats_line = "Hero: %d Atk | %d Def | %d%% Crit | %d Luck | %d Relics (%d Syn)\n\n" % [
			player.attack,
			player.defense,
			roundi(player.crit_chance * 100.0),
			player.luck,
			rel_count,
			syn_count,
		]
	return (
		stats_line
		+ "Symbol Roles (+ = boosted by gear/relics):\n"
		+ SymbolGuide.build_paytable_text(cfg)
		+ "\n\nLive Odds:\n"
		+ ", ".join(odds_parts)
		+ "\n\n"
		+ ComboOdds.format_summary(cfg)
		+ "\n\nTip: Tap any symbol on the reels to inspect its effect."
	)


static func rebuild_odds_view(
	odds_vbox: VBoxContainer,
	cfg: SlotProbabilityConfig,
	player: CombatantState,
	relic_manager: RelicManager
) -> void:
	if odds_vbox == null or cfg == null:
		return
	_clear_children(odds_vbox)

	if player != null:
		var syn_count := relic_manager.active_synergies.size() if relic_manager != null else 0
		var rel_count := relic_manager.collected_relics.size() if relic_manager != null else 0
		var stat_card := PanelContainer.new()
		stat_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIDesignSystem.style_recessed_box(stat_card, Color("#D8A648"), 12, 6)
		var stat_lbl := Label.new()
		stat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UIDesignSystem.apply_number_font(stat_lbl, 10)
		stat_lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
		stat_lbl.text = "%d Atk · %d Def · %d%% Crit · %d Luck · %d Relics (%d Syn)" % [
			player.attack, player.defense, roundi(player.crit_chance * 100.0), player.luck, rel_count, syn_count
		]
		stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stat_card.add_child(stat_lbl)
		odds_vbox.add_child(stat_card)

	var flat_mods := cfg.get_flat_weight_modifiers()
	for sym in cfg.symbols:
		if sym == null:
			continue
		var pct := cfg.get_probability_percent(sym.symbol_id)
		var boosted := float(flat_mods.get(String(sym.symbol_id), 0.0)) > 0.01 or float(cfg._equipment_weight_modifiers.get(sym.symbol_id, 0.0)) > 0.01 or float(cfg._relic_weight_modifiers.get(sym.symbol_id, 0.0)) > 0.01
		var border := UIPalette.semantic_color(&"hp") if sym.is_hazard else (Color("#D8A648") if (sym.is_wild or boosted) else UIPalette.BORDER_IRON_DARK)

		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		UIDesignSystem.style_recessed_box(card, border, 8, 4)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 6)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(row)

		row.add_child(_make_icon_socket(sym.icon, 24, sym.is_wild or boosted, false))

		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)

		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_theme_constant_override("separation", 4)
		col.add_child(top)

		var name_lbl := Label.new()
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIDesignSystem.apply_number_font(name_lbl, 10)
		name_lbl.add_theme_color_override("font_color", UIPalette.TEXT_HP if sym.is_hazard else (UIPalette.TEXT_GOLD if sym.is_wild else UIPalette.TEXT_PRIMARY))
		name_lbl.text = sym.display_name
		top.add_child(name_lbl)

		if boosted:
			var boost_lbl := Label.new()
			boost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UIDesignSystem.apply_number_font(boost_lbl, 8)
			boost_lbl.add_theme_color_override("font_color", Color("#FFD966"))
			boost_lbl.text = "+BOOST"
			top.add_child(boost_lbl)

		var pct_lbl := Label.new()
		pct_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pct_lbl.custom_minimum_size = Vector2(36, 0)
		pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UIDesignSystem.apply_number_font(pct_lbl, 10)
		pct_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		pct_lbl.text = "%.0f%%" % pct
		top.add_child(pct_lbl)

		var meter := _PixelMeterBar.new()
		meter.ratio = clampf(pct / 30.0, 0.0, 1.0)
		meter.fill_color = UIPalette.TEXT_HP if sym.is_hazard else (UIPalette.FOCUS_GOLD if (sym.is_wild or boosted) else Color("#58C4DD"))
		col.add_child(meter)

		odds_vbox.add_child(card)

	var combo_panel := PanelContainer.new()
	combo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIDesignSystem.style_recessed_box(combo_panel, UIPalette.BORDER_IRON_DARK, 12, 6)
	var combo_lbl := Label.new()
	combo_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIDesignSystem.apply_number_font(combo_lbl, 10)
	combo_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	combo_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	combo_lbl.text = ComboOdds.format_summary(cfg)
	combo_panel.add_child(combo_lbl)
	odds_vbox.add_child(combo_panel)
