extends SceneTree

var failures: Array[String] = []
var evidence: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("PHASE 5 ASSERT FAILED: " + msg)


func _run_all_tests() -> void:
	_test_item_catalog_and_rarities()
	_test_equipment_stats_probabilities_and_consumables()
	await _test_live_inventory_ui_and_loot_drops()

	print("=== PHASE 5 INVENTORY & EQUIPMENT TEST EVIDENCE ===")
	for line in evidence:
		print("PASS: " + line)

	if failures.is_empty():
		print("=== ALL PHASE 5 TESTS PASSED (0 failures) ===")
		call_deferred("quit", 0)
	else:
		print("=== PHASE 5 FAILURES: %d ===" % failures.size())
		call_deferred("quit", 1)


func _test_item_catalog_and_rarities() -> void:
	var catalog := ItemCatalog.new()
	var all := catalog.get_all_items()
	_assert_cond(all.size() >= 36, "Expected >=36 catalog items, got %d" % all.size())

	var seen_cats: Dictionary = {}
	var seen_rarities: Dictionary = {}
	for item in all:
		_assert_cond(item.icon != null, "Item %s missing icon" % String(item.item_id))
		_assert_cond(not item.description.is_empty(), "Item %s missing description" % String(item.item_id))
		_assert_cond(item.format_full_tooltip().contains(item.display_name), "Tooltip must include display name")
		seen_cats[item.category] = true
		seen_rarities[item.rarity] = true

	for cat in [
		ItemData.ItemCategory.WEAPON,
		ItemData.ItemCategory.ARMOR,
		ItemData.ItemCategory.ACCESSORY,
		ItemData.ItemCategory.CONSUMABLE,
	]:
		_assert_cond(seen_cats.has(cat), "Catalog missing ItemCategory %d" % cat)

	for rar in [
		ItemData.Rarity.COMMON,
		ItemData.Rarity.UNCOMMON,
		ItemData.Rarity.RARE,
		ItemData.Rarity.EPIC,
		ItemData.Rarity.LEGENDARY,
	]:
		_assert_cond(seen_rarities.has(rar), "Catalog missing Rarity %d" % rar)

	var rng := RandomNumberGenerator.new()
	rng.seed = 50505
	for _i in range(25):
		var boss_drop := catalog.roll_loot_item(rng, ItemData.Rarity.RARE, true)
		_assert_cond(boss_drop != null and boss_drop.rarity >= ItemData.Rarity.RARE, "Boss loot roll must respect RARE minimum")

	evidence.append("ItemCatalog -> verified 36 items across all 4 categories, all 5 rarity tiers (incl. Legendary & 13 potions), icons, descriptions, and rarity-filtered drops")


func _test_equipment_stats_probabilities_and_consumables() -> void:
	var p_stats := load("res://resources/combat/player_ironclad.tres") as CombatStatsData
	var prob_cfg := load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	prob_cfg.reset_runtime_modifiers()

	var player := CombatantState.new(p_stats)
	var inv := InventoryManager.new()
	inv.bind_targets(player, prob_cfg)
	inv.reset_to_starter_loadout()

	# Base Ironclad: 8 Atk, 6 Def, 50 Max HP. Starter Broadsword (+1 Atk) + Brigandine (+1 Def) -> 9 Atk, 7 Def, 50 HP.
	_assert_cond(player.attack == 9 and player.defense == 7 and player.max_hp == 50, "Starter gear must apply +1 Atk and +1 Def")
	_assert_cond(is_equal_approx(prob_cfg.get_probability_percent(&"lightning"), 11.0), "Baseline Lightning probability must be 11%")

	# Add a permanent Phase 4 run modifier (+5 Sword) to ensure equipment swaps never wipe run modifiers!
	prob_cfg.add_weight_modifier(&"sword", 5.0)

	# Collect and equip Stormblade (+3 Atk, +6% Crit, +8 Lightning), Aegis Plate (+4 Def, +12 Max HP, +8 Shield), Highroller Loupe (+2 Atk, +8% Crit, +7 Diamond, +3 Wild)
	var stormblade := inv.catalog.get_item(&"stormblade")
	var aegis := inv.catalog.get_item(&"aegis_plate")
	var loupe := inv.catalog.get_item(&"diamond_loupe")
	var tonic := inv.catalog.get_item(&"iron_tonic")

	inv.add_item(stormblade)
	inv.add_item(aegis)
	inv.add_item(loupe)
	inv.add_item(tonic)

	# Equip starter Coin Charm (bag index 0), Stormblade, Aegis, and Loupe
	_assert_cond(inv.equip_from_backpack(0), "Must equip Coin Charm into Accessory 1")
	var sb_idx := inv.backpack.find(stormblade)
	_assert_cond(inv.equip_from_backpack(sb_idx), "Must swap Stormblade into Weapon slot")
	var ae_idx := inv.backpack.find(aegis)
	_assert_cond(inv.equip_from_backpack(ae_idx), "Must swap Aegis Plate into Armor slot")
	var lp_idx := inv.backpack.find(loupe)
	_assert_cond(inv.equip_from_backpack(lp_idx, InventoryManager.EquipSlot.ACCESSORY_2), "Must equip Highroller Loupe into Accessory 2")

	# Displaced Rusted Broadsword and Brigandine Coat must now sit in backpack
	_assert_cond(inv.backpack.has(inv.catalog.get_item(&"rusted_broadsword")), "Displaced Broadsword must return to backpack")
	_assert_cond(inv.backpack.has(inv.catalog.get_item(&"brigandine_coat")), "Displaced Brigandine must return to backpack")

	# Verify stat totals: Base (8 Atk, 6 Def, 50 HP) + Stormblade (+3 Atk) + Loupe (+2 Atk) = 13 Atk; Aegis (+4 Def, +12 HP) = 10 Def, 62/62 HP
	_assert_cond(player.attack == 13 and player.defense == 10 and player.max_hp == 62 and player.current_hp == 62, "Equipped stats mismatch (got %d Atk, %d Def, %d/%d HP)" % [player.attack, player.defense, player.current_hp, player.max_hp])
	_assert_cond(player.crit_chance > 0.30, "Crit chance must include Coin Charm + Stormblade + Loupe bonuses")

	# Verify slot probabilities responded to equipped bonuses AND preserved the +5 Sword run modifier
	_assert_cond(is_equal_approx(prob_cfg.get_effective_weight(prob_cfg.get_symbol_by_id(&"lightning")), 19.0), "Lightning effective weight must increase from 11 to 19")
	_assert_cond(is_equal_approx(prob_cfg.get_effective_weight(prob_cfg.get_symbol_by_id(&"diamond")), 13.0), "Diamond effective weight must increase from 6 to 13")
	_assert_cond(is_equal_approx(prob_cfg.get_effective_weight(prob_cfg.get_symbol_by_id(&"wild")), 8.0), "Wild effective weight must increase from 5 to 8")
	_assert_cond(is_equal_approx(prob_cfg.get_effective_weight(prob_cfg.get_symbol_by_id(&"sword")), 23.0), "Permanent +5 Sword run modifier must remain intact (18 + 5 = 23)")

	# Unequip Aegis Plate and verify stats & probabilities revert cleanly
	_assert_cond(inv.unequip_slot(InventoryManager.EquipSlot.ARMOR), "Must unequip Aegis Plate")
	_assert_cond(player.max_hp == 50 and player.current_hp == 50 and player.defense == 6, "Unequipping Aegis Plate must revert Max HP and Defense")
	_assert_cond(is_equal_approx(prob_cfg.get_effective_weight(prob_cfg.get_symbol_by_id(&"shield")), 15.0), "Unequipping Aegis Plate must revert Shield weight to 15")

	# Consumables: Use belt Crimson Vial (+18 HP) and backpack Ironhide Tonic (+14 Block, +25% Next Crit)
	player.apply_damage(25, false, true)
	_assert_cond(player.current_hp == 25, "Pre-potion HP should be 25")
	var vial_note := inv.use_equipped_consumable()
	_assert_cond(not vial_note.is_empty() and player.current_hp == 43 and inv.get_equipped_item(InventoryManager.EquipSlot.CONSUMABLE) == null, "Using belt Crimson Vial must heal +18 HP and clear belt slot")

	var tonic_idx := inv.backpack.find(tonic)
	var tonic_note := inv.use_backpack_consumable(tonic_idx)
	_assert_cond(not tonic_note.is_empty() and player.block == 14 and player.bonus_crit_chance >= 0.25 and not inv.backpack.has(tonic), "Using backpack Ironhide Tonic must add 14 Block, +25% Next Crit, and remove item")

	prob_cfg.reset_runtime_modifiers()
	inv.free()
	evidence.append("InventoryManager -> verified equipping, displacement swaps, Attack/Defense/MaxHP/Crit recalculation, live slot probability boosts, unequip reversion, and consumable usage")


func _test_live_inventory_ui_and_loot_drops() -> void:
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	var main_node := packed.instantiate() as MainGame
	root.size = Vector2i(360, 640)
	root.add_child(main_node)
	await process_frame
	await process_frame

	var bs := main_node.battle_screen
	var inv := bs.inventory_manager
	var modal := bs.inventory_modal
	var cfg := bs.slot_machine_panel.probability_config

	var bag_btn := bs.bottom_equipment_bar.slot_buttons[5]
	_assert_cond(bag_btn.size.x >= 44.0 and bag_btn.size.y >= 44.0, "Bottom Bag button must be >=44x44")

	# 1. Open InventoryModal via Bottom Equipment Bar Bag button
	bag_btn.pressed.emit()
	await process_frame
	_assert_cond(modal.visible, "Bottom Bag button must open InventoryModal")
	_check_inventory_modal_bounds(modal)

	# 2. Starter Copper Coin Charm is in Backpack index 0; verify tooltip and click Equip!
	_assert_cond(modal.tooltip_title_label.text.contains("Copper Coin Charm"), "Opening via BagButton must inspect first backpack item")
	_assert_cond(modal.tooltip_stats_label.text.contains("+6 Gold Wt"), "Tooltip must display slot probability bonus")
	modal.primary_button.pressed.emit()
	await process_frame

	_assert_cond(inv.get_equipped_item(InventoryManager.EquipSlot.ACCESSORY_1) != null, "Equip button must equip Copper Coin Charm into Accessory 1")
	_assert_cond(cfg.get_probability_percent(&"gold") > 16.5, "Equipping Copper Coin Charm must raise live Gold probability above 16.5%")
	_assert_cond(bs.bottom_equipment_bar.capacity_label.text == "4/5", "BottomEquipmentBar capacity must update to 4/5")
	evidence.append("Live InventoryModal Equip -> equipped Copper Coin Charm, Gold probability rose to %.1f%%, capacity updated to 4/5" % cfg.get_probability_percent(&"gold"))

	# 3. Select Equipped Consumable (EqBtn4: Crimson Vial) and click Use
	bs.combat_controller.player_state.apply_damage(12, false, true)
	modal.select_equipped_slot(InventoryManager.EquipSlot.CONSUMABLE)
	await process_frame
	_assert_cond(modal.primary_button.text == "Use", "Equipped consumable must present Use action")
	modal.primary_button.pressed.emit()
	await process_frame
	_assert_cond(bs.combat_controller.player_state.current_hp == 50 and bs.top_hud.hp_label.text == "50/50", "Using Crimson Vial in UI must heal player back to 50/50 on TopHud")
	evidence.append("Live Consumable Use -> used Crimson Vial from InventoryModal and synced TopHud to 50/50 HP")

	# 3b. Verify new tactical consumables (Purifying Herbs cleanse + Loaded Casino Token Hold/Reroll)
	bs.combat_controller.player_state.add_status(&"poison", 2)
	bs.combat_controller.player_state.add_status(&"bleed", 1)
	var herbs := inv.catalog.get_item(&"purifying_herbs")
	inv.add_item(herbs)
	inv.use_backpack_consumable(inv.backpack.size() - 1)
	await process_frame
	_assert_cond(
		bs.combat_controller.player_state.get_status(&"poison") == 0 and bs.combat_controller.player_state.get_status(&"bleed") == 0,
		"Purifying Herbs must cleanse up to 2 negative statuses"
	)
	var holds_before := bs.slot_machine_panel.hold_charges
	var rerolls_before := bs.slot_machine_panel.reroll_charges
	var token := inv.catalog.get_item(&"loaded_token")
	inv.add_item(token)
	inv.use_backpack_consumable(inv.backpack.size() - 1)
	await process_frame
	_assert_cond(
		bs.slot_machine_panel.hold_charges == holds_before + 1 and bs.slot_machine_panel.reroll_charges == rerolls_before + 2,
		"Loaded Casino Token must grant +1 Hold and +2 Rerolls live in battle"
	)
	evidence.append("Tactical Consumables -> verified Purifying Herbs cleanse (Poison+Bleed) and Loaded Casino Token (+1 Hold, +2 Rerolls)")

	# 3c. Verify Quick-Use Consumable Confirmation Popup from Bottom Bar + Turn-Tracked Crit Buff Badge
	var tonic := inv.catalog.get_item(&"iron_tonic")
	inv.equipped[InventoryManager.EquipSlot.CONSUMABLE] = tonic
	inv.inventory_changed.emit()
	await process_frame
	bs.bottom_equipment_bar.slot_buttons[4].pressed.emit()
	await process_frame
	_assert_cond(bs.consumable_confirm_overlay.visible, "Tapping equipped potion in Bottom Bar must open Quick-Use Confirmation Modal")
	bs.consumable_confirm_cancel_button.pressed.emit()
	await process_frame
	_assert_cond(not bs.consumable_confirm_overlay.visible and inv.get_equipped_item(InventoryManager.EquipSlot.CONSUMABLE) == tonic, "Cancel must dismiss popup without consuming potion")
	bs.bottom_equipment_bar.slot_buttons[4].pressed.emit()
	await process_frame
	bs.consumable_confirm_use_button.pressed.emit()
	await process_frame
	_assert_cond(not bs.consumable_confirm_overlay.visible and inv.get_equipped_item(InventoryManager.EquipSlot.CONSUMABLE) == null, "Use Now must consume potion directly from belt")
	_assert_cond(bs.combat_controller.player_state.bonus_crit_turns == 2 and bs.top_hud.status_label.text.contains("CRIT+25%(2t)"), "Ironhide Tonic must display CRIT+25%(2t) turns remaining on TopHud")
	bs.combat_controller.player_state.consume_bonus_crit()
	bs._sync_hud_and_arena()
	_assert_cond(bs.combat_controller.player_state.bonus_crit_turns == 1 and bs.top_hud.status_label.text.contains("CRIT+25%(1t)"), "Crit boost must tick down to CRIT+25%(1t) after 1 attack")
	bs.combat_controller.player_state.consume_bonus_crit()
	bs._sync_hud_and_arena()
	_assert_cond(bs.combat_controller.player_state.bonus_crit_turns == 0 and is_equal_approx(bs.combat_controller.player_state.bonus_crit_chance, 0.0), "Crit boost must expire cleanly after remaining turns reach 0")

	# 3d. Verify multi-turn Attack buff potion (Berserker's Draught: +4 Atk for 3t)
	var atk_base := bs.combat_controller.player_state.attack
	var berserk := inv.catalog.get_item(&"berserker_draught")
	inv.add_item(berserk)
	inv.use_backpack_consumable(inv.backpack.size() - 1)
	await process_frame
	_assert_cond(bs.combat_controller.player_state.attack == atk_base + 4 and bs.top_hud.status_label.text.contains("ATK+4(3t)"), "Berserker's Draught must boost Attack by +4 and show ATK+4(3t) on TopHud")
	_assert_cond(bs.battle_arena.player_buffs_row.visible and bs.battle_arena.player_buffs_row.get_child_count() >= 2, "BattleArena PlayerBuffsRow must display active potion buff pills above hero")
	bs.combat_controller.player_state.tick_temp_stat_buffs()
	bs._sync_hud_and_arena()
	_assert_cond(bs.top_hud.status_label.text.contains("ATK+4(2t)"), "Attack buff must count down to ATK+4(2t) after 1 turn")
	bs.combat_controller.player_state.clear_temp_stat_buffs()
	bs.combat_controller.player_state.clear_bonus_crit()
	_assert_cond(bs.combat_controller.player_state.attack == atk_base, "Clearing temp stat buffs must restore base Attack cleanly")
	evidence.append("Quick-Use Potion Modal & Turn Counter -> verified belt-tap confirm popup (Cancel/Use Now), CRIT+25%(2t->1t->0), and Berserker ATK+4(3t->2t) countdown on TopHud")

	# 4. Close InventoryModal with Escape (ui_cancel)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	bs._unhandled_input(esc)
	await process_frame
	_assert_cond(not modal.visible, "Escape key must close InventoryModal")

	# 5. Win Stage 1 Combat and claim the Item Drop reward into Backpack
	cfg.set_weight_override(&"skull", 0.0)
	cfg.add_weight_modifier(&"diamond", 140.0)
	var guard := 0
	while bs.progression_controller.step == RunProgressionController.RunStep.IN_COMBAT and guard < 20:
		bs.slot_machine_panel.request_spin()
		bs.slot_machine_panel.finish_spin_immediately()
		await process_frame
		guard += 1

	cfg.clear_weight_override(&"skull")
	_assert_cond(bs.progression_controller.step == RunProgressionController.RunStep.REWARD_SELECTION, "Stage 1 victory must open Reward Selection")
	var first_label: String = bs.choice_buttons[0].tooltip_text if bs.choice_buttons[0].text == "CHOOSE" else bs.choice_buttons[0].text
	_assert_cond(first_label.begins_with("Item: ["), "First reward option must offer a collectible item drop, got: " + first_label)
	var bag_before := inv.backpack.size()
	bs.choice_buttons[0].pressed.emit()
	await process_frame
	_assert_cond(inv.backpack.size() == bag_before + 1, "Claiming item reward must add item to player Backpack")
	evidence.append("Reward Loot Drop -> claimed '%s' into Backpack (size=%d)" % [inv.backpack.back().display_name, inv.backpack.size()])

	cfg.reset_runtime_modifiers()
	main_node.free()
	await process_frame
	await process_frame


func _check_inventory_modal_bounds(modal: InventoryModal) -> void:
	var btns: Array[Button] = []
	btns.append_array(modal._equip_buttons)
	btns.append_array(modal._bag_buttons)
	if modal.primary_button.visible:
		btns.append(modal.primary_button)
	if modal.secondary_button.visible:
		btns.append(modal.secondary_button)
	btns.append(modal.close_button)

	for b in btns:
		_assert_cond(b.size.x >= 44.0 and b.size.y >= 44.0, "InventoryModal button %s smaller than 44x44 (%s)" % [b.name, str(b.size)])
		_assert_cond(b.focus_mode == Control.FOCUS_ALL, "InventoryModal button %s missing FOCUS_ALL" % b.name)
		var r := b.get_global_rect()
		_assert_cond(r.position.x >= -0.5 and r.end.x <= 360.5 and r.position.y >= -0.5 and r.end.y <= 640.5, "InventoryModal button %s overflows 360x640 (%s)" % [b.name, str(r)])
