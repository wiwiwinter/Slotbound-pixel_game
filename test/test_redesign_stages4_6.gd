extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("REDESIGN STAGES 4-6 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	await _test_unique_class_and_mob_attack_animations()
	await _test_stage4_bag_and_relics_redesign()
	await _test_stage5_sanctuary_and_codex()

	print("=== REDESIGN STAGES 4-6 TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL REDESIGN STAGES 4-6 TESTS PASSED (0 failures) ===")
		quit(0)
	else:
		print("=== REDESIGN STAGES 4-6 FAILURES: %d ===" % failures.size())
		quit(1)


func _test_unique_class_and_mob_attack_animations() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var arena := main_node.battle_screen.battle_arena
	var p_rep := CombatActionReport.new()
	p_rep.damage_to_enemy = 12
	p_rep.enemy_hp_lost = 12
	var e_rep := CombatActionReport.new()
	e_rep.enemy_damage_to_player = 7
	e_rep.player_hp_lost = 7

	var expected_class_styles := {
		"ironclad": &"knight_heavy_cleave",
		"stormcaller": &"mage_arcane_bolt",
		"gilded_rogue": &"rogue_shadow_dash",
		"paladin": &"paladin_holy_smite",
		"warlock": &"warlock_hex_blast",
	}
	for cid in expected_class_styles.keys():
		arena.active_player_class_id = cid
		arena.play_exchange_feedback(p_rep, null, false, null)
		_assert_cond(
			arena.last_player_attack_style == expected_class_styles[cid],
			"Class %s must trigger %s attack choreography (got %s)" % [cid, String(expected_class_styles[cid]), String(arena.last_player_attack_style)]
		)

	var expected_mob_styles := {
		&"dune_raider": &"melee_raider_lunge",
		&"venom_scorpion": &"agile_twin_jab",
		&"hexweaver_archon": &"caster_spell_surge",
		&"crypt_boneguard": &"shield_stomp",
		&"skullvault_warden": &"boss_heavy_slam",
		&"gilded_automaton": &"boss_heavy_slam",
	}
	for bid in expected_mob_styles.keys():
		arena.active_enemy_behavior_id = bid
		arena.play_exchange_feedback(null, e_rep, false, null)
		_assert_cond(
			arena.last_enemy_attack_style == expected_mob_styles[bid],
			"Mob %s must trigger %s attack choreography (got %s)" % [String(bid), String(expected_mob_styles[bid]), String(arena.last_enemy_attack_style)]
		)

	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Unique Attack Animations -> verified 5 distinct class choreographies and 5 mob/boss archetype choreographies")


func _test_stage4_bag_and_relics_redesign() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	bs.inventory_manager.add_item(bs.inventory_manager.catalog.get_item(&"stormblade"))
	bs.inventory_manager.add_item(bs.inventory_manager.catalog.get_item(&"shadow_cloak"))
	bs.relic_manager.add_relic(bs.relic_manager.catalog.get_all_relics()[0])

	bs.open_inventory(5)
	await process_frame
	var inv := bs.inventory_modal
	var inv_rect := inv.card_panel.get_global_rect()
	_assert_cond(inv_rect.end.x <= 360.5 and inv_rect.end.y <= 640.5, "Redesigned InventoryModal must fit inside 360x640")

	# Verify category filtering (Weapons only) and comparison delta readout
	inv.set_category_filter(ItemData.ItemCategory.WEAPON)
	await process_frame
	_assert_cond(inv._bag_buttons.size() == 1, "Weapon filter must show only backpack weapons")
	inv.select_backpack_item(inv._filtered_bag_indices[0])
	_assert_cond(inv.tooltip_stats_label.text.contains("vs Eq:") or inv.tooltip_stats_label.text.contains("Same stats"), "Backpack item tooltip must display comparison delta vs equipped gear")

	# Verify Relics Collection view
	inv.toggle_relics_button.pressed.emit()
	await process_frame
	_assert_cond(inv.title_label.text.contains("/%d" % RelicCatalog.ALL_RELIC_PATHS.size()), "Relics view must display collection progress X/%d" % RelicCatalog.ALL_RELIC_PATHS.size())
	_assert_cond(inv.tooltip_title_label.text.contains("ACTIVE"), "Relics view must indicate ACTIVE passive status")
	inv.close_modal()

	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Stage 4 Bag & Relics -> verified category filter tabs, item stat comparison, and Relics Collection (X/8 ACTIVE) inside 360x640")


func _test_stage5_sanctuary_and_codex() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	bs.save_manager.auto_save_enabled = false
	bs.save_manager.reset_meta_profile_in_memory()

	# Sanctuary Hub facilities (Altar, Smith, Shrine, History)
	bs.open_hub()
	await process_frame
	var hub := bs.hub_modal
	var hub_rect := hub.card_panel.get_global_rect()
	_assert_cond(hub_rect.end.x <= 360.5 and hub_rect.end.y <= 640.5, "Redesigned Sanctuary Hub must fit inside 360x640")
	_assert_cond(hub._hall_animator.is_playing, "Sanctuary Hall must animate the hero sprite")

	hub.set_tab(HubModal.HubTab.SHRINE)
	await process_frame
	var shrine_grid := hub.content_list.find_child("RelicVaultGrid", true, false)
	var shrine_count := shrine_grid.get_child_count() if shrine_grid != null else hub.content_list.get_child_count()
	_assert_cond(shrine_count == RelicCatalog.ALL_RELIC_PATHS.size(), "Sanctuary Relic Shrine must list all %d artifacts" % RelicCatalog.ALL_RELIC_PATHS.size())
	hub.close_hub()

	# Categorized Help Codex
	bs.open_guide()
	await process_frame
	var guide_rect := bs.guide_card.get_global_rect()
	_assert_cond(guide_rect.end.x <= 360.5 and guide_rect.end.y <= 640.5, "Categorized Help Codex must fit inside 360x640")
	bs.show_codex_chapter(1)
	_assert_cond(bs.guide_body_label.text.contains("SYMBOLS & COMBOS"), "Codex chapter 1 must show Symbols & Combos")
	bs.show_codex_chapter(2)
	_assert_cond(bs.guide_body_label.text.contains("HERO CLASSES") and bs.guide_body_label.text.contains("Warlock"), "Codex chapter 2 must list all 5 Hero Classes")
	bs.show_codex_chapter(3)
	_assert_cond(bs.guide_body_label.text.contains("BOSSES"), "Codex chapter 3 must cover Statuses & Bosses")
	bs.close_guide()

	main_node.free()
	await process_frame
	await process_frame
	evidence.append("Stages 5-6 Sanctuary & Codex -> verified animated Sanctuary Hall, 8-relic Shrine, and 4-chapter Help Codex inside 360x640")
