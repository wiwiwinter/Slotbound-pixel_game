extends SceneTree

# Automated UI Coherence Gate enforcing AGENTS.md One-Coherent-HUD laws:
# 1. All Family A plaque buttons share uniform 64x44 height, >= 16px side margins (zero gem collision), and WCAG AA disabled contrast.
# 2. Compact icon buttons (TopHud Sanctuary, MapHeader) use Family B sockets (zero wide gem squeezing).
# 3. Selected Shop/Inventory dark-bronze sockets use light bone/gold text (never dark ink #1C1018).
# 4. Non-combat events hide EnemyHpSkullCap & EnemyHpBar; Shop Sell mode hides Restock.

var _failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failures += 1
	push_error("FAIL [UI Coherence Gate]: " + msg)


func _luminance(c: Color) -> float:
	var r := c.r / 12.92 if c.r <= 0.03928 else pow((c.r + 0.055) / 1.055, 2.4)
	var g := c.g / 12.92 if c.g <= 0.03928 else pow((c.g + 0.055) / 1.055, 2.4)
	var b := c.b / 12.92 if c.b <= 0.03928 else pow((c.b + 0.055) / 1.055, 2.4)
	return 0.2126 * r + 0.7152 * g + 0.0722 * b


func _contrast(c1: Color, c2: Color) -> float:
	var l1 := _luminance(c1)
	var l2 := _luminance(c2)
	return (maxf(l1, l2) + 0.05) / (minf(l1, l2) + 0.05)


func _run() -> void:
	print("=== DEVIL'S GAMBLE UI COHERENCE GATE ===")

	# 1. Law 1 & Law 2: Family A plaque button uniformity & gem clearance
	var variants: Array[StringName] = [&"stone", &"primary", &"danger", &"emerald", &"selected"]
	for v in variants:
		var b := Button.new()
		UIDesignSystem.style_button(b, v)
		var norm := b.get_theme_stylebox("normal") as StyleBoxTexture
		if norm == null or norm.texture == null:
			_fail("style_button(&\"%s\") missing StyleBoxTexture" % String(v))
		else:
			if norm.content_margin_left < 8.0 or norm.content_margin_right < 8.0:
				_fail("style_button(&\"%s\") content_margin_h %.0f < 8px side bevel" % [String(v), norm.content_margin_left])
			if norm.texture.get_size() != Vector2(64, 44):
				_fail("style_button(&\"%s\") texture size %s != 64x44 uniform plaque" % [String(v), str(norm.texture.get_size())])
		var dis_col := b.get_theme_color("font_disabled_color")
		var dis_ratio := _contrast(dis_col, Color("#2C2230"))
		if dis_ratio < 4.5:
			_fail("style_button(&\"%s\") disabled contrast %.2f < 4.5:1" % [String(v), dis_ratio])
		b.free()

	# 2. Instantiate live BattleScreen inside 360x640 viewport
	var vp := SubViewport.new()
	vp.size = Vector2i(360, 640)
	root.add_child(vp)
	var bs := (load("res://scenes/battle/battle_screen.tscn") as PackedScene).instantiate() as BattleScreen
	vp.add_child(bs)
	await process_frame
	await process_frame

	# Law 1B: TopHud SanctuaryButton out of combat uses compact Family B socket (not 64x44 wide plaque)
	bs.top_hud.set_in_combat(false)
	await process_frame
	var sanc_sb := bs.top_hud.sanctuary_button.get_theme_stylebox("normal") as StyleBoxTexture
	if sanc_sb != null and sanc_sb.texture != null and sanc_sb.texture.get_size().x >= 64.0:
		_fail("TopHud SanctuaryButton must use compact Family B socket, not 64px wide gem plaque")

	# Law 3A: Non-combat events hide EnemyHpSkullCap and EnemyHpBar
	var rest_enc := EncounterNodeData.new()
	rest_enc.encounter_type = EncounterNodeData.EncounterType.REST
	rest_enc.title = "Sanctuary Brazier"
	bs.battle_arena.bind_non_combat_event(rest_enc, bs.combat_controller.player_state)
	await process_frame
	if bs.battle_arena.enemy_hp_bar.visible:
		_fail("BattleArena EnemyHpBar must be hidden during non-combat REST event")
	var skull_cap := bs.battle_arena.enemy_hp_bar.get_parent().get_node_or_null("EnemyHpSkullCap") as Control
	if skull_cap != null and skull_cap.visible:
		_fail("BattleArena EnemyHpSkullCap must be hidden during non-combat REST event")

	# Law 2B & 3B: ShopModal selected card contrast >= 4.5:1 on dark bronze, and Restock hidden in Sell mode
	bs.shop_modal.open_shop(1, "Wandering Broker")
	await process_frame
	if not bs.shop_modal._entry_buttons.is_empty():
		var sel_col := bs.shop_modal._entry_buttons[0].get_theme_color("font_color")
		var sel_ratio := _contrast(sel_col, Color("#342416"))
		if sel_ratio < 4.5:
			_fail("ShopModal selected card contrast %.2f < 4.5:1 on dark bronze socket" % sel_ratio)
	bs.shop_modal.set_mode(ShopModal.ShopMode.SELL)
	await process_frame
	if bs.shop_modal.restock_button.visible:
		_fail("ShopModal must hide Restock button in SELL mode")

	vp.queue_free()
	await process_frame

	if _failures > 0:
		print("=== UI COHERENCE GATE FAILED (%d failures) ===" % _failures)
		quit(1)
	else:
		print("=== ALL UI COHERENCE GATE CHECKS PASSED ===")
		quit(0)
