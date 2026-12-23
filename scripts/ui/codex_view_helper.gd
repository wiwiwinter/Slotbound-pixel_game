class_name CodexViewHelper
extends RefCounted

# Bestiary list builder & live Codex odds formatter split out of BattleScreen (#10).


static func rebuild_bestiary_list(bestiary_vbox: VBoxContainer, save_manager: SaveManager) -> void:
	if bestiary_vbox == null:
		return
	for c in bestiary_vbox.get_children():
		bestiary_vbox.remove_child(c)
		c.free()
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
		UIDesignSystem.style_recessed_box(card, border, 6, 4)
		var hbox := HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_theme_constant_override("separation", 6)
		card.add_child(hbox)
		var ic := TextureRect.new()
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.custom_minimum_size = Vector2(28, 28)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.texture = load(String(entry["sprite"])) as Texture2D
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if kills == 0:
			ic.modulate = Color(0.08, 0.08, 0.12, 0.92)
		hbox.add_child(ic)
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
		if kills == 0:
			lbl.text = "[%s] ???  (Unmet)\nDefeat in the dungeon to unlock Bestiary entry." % String(entry["tier"])
			lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		else:
			lbl.text = "[%s] %s  (Slain: %d)\n%s" % [
				String(entry["tier"]),
				String(entry["name"]),
				kills,
				String(entry["desc"]),
			]
			lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD if is_boss else UIPalette.TEXT_PRIMARY)
		hbox.add_child(lbl)
		bestiary_vbox.add_child(card)

	var hdr := Label.new()
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_theme_font_size_override("font_size", 10)
	hdr.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	hdr.text = "Bestiary Discovered: %d / %d" % [total_discovered, CodexData.BESTIARY_ENTRIES.size()]
	bestiary_vbox.add_child(hdr)
	bestiary_vbox.move_child(hdr, 0)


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
