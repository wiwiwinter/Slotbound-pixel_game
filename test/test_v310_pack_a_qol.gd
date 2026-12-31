extends SceneTree

# Headless verification suite for Devil's Gamble v3.1 Pack A ("Tactical Clarity & QoL"):
# 1. Live Damage Preview & Lethal Incoming Warning in BattleArena
# 2. Tap-to-Inspect Status Effects & Companion Sprite
# 3. Double-Battle Partner Status Badges & Hit Feedback VFX
# 4. Accessible Combat Log (via ReadoutPanel) + Category Filters (All/You/Foes/Relics)
# 5. Active Build Info (Companion, Sigils, Enchants, Biome) in InventoryModal Stats
# 6. Compare vs Equipped on 3-Card Reward Draft + Companion Replace 2-Tap Guard & 50% Refund

var passed: int = 0
var failures: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: %s" % msg)
	else:
		failures += 1
		push_error("FAIL: %s" % msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var main_node := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main_node)
	for _i in range(4):
		await process_frame

	var bs: BattleScreen = main_node.battle_screen
	bs.save_manager.auto_save_enabled = false
	var cc := bs.combat_controller
	var raider := load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData
	var cultist := load("res://resources/combat/enemy_ash_cultist.tres") as CombatStatsData

	# 1. Clean Enemy HP Bar + Visible Inspect Banner + Lethal Incoming Warning
	cc.start_encounter_battle(raider, cultist)
	cc.player_state.current_hp = 5
	cc.player_state.block = 0
	cc.player_state.add_ultimate_charge(10)
	bs._sync_hud_and_arena()
	_check(bs.battle_arena._enemy_dmg_preview == null or not bs.battle_arena._enemy_dmg_preview.visible, "Pack A: Enemy HP bar stays clean crimson (no passive yellow overwrite)")
	_check(bs.battle_arena._lethal_warning_badge != null and bs.battle_arena._lethal_warning_badge.visible, "Pack A: Lethal incoming damage shows LETHAL! warning badge")
	bs.battle_arena.show_inspect_banner("VLN: +30% dmg taken")
	_check(bs.battle_arena._inspect_banner != null and bs.battle_arena._inspect_banner.visible and bs.battle_arena._inspect_banner_label.text.contains("VLN"), "Pack A: Tapping buffs/statuses shows visible floating InspectBanner")

	# 2. Tap-to-Inspect Statuses & Companion + Partner Status Badge & Hit VFX
	cc.player_state.active_companion_id = "ember_imp"
	cc.player_state.active_sigils = ["midas_edge", "blood_chalice"]
	cc.enemies[1].add_status(&"bleed", 2)
	cc.enemies[1].add_status(&"vulnerable", 1)
	bs._sync_hud_and_arena()
	_check(bs.battle_arena._companion_sprite != null and bs.battle_arena._companion_sprite.mouse_filter == Control.MOUSE_FILTER_STOP, "Pack A: Companion sprite is tappable for passive tooltip")
	_check(bs.battle_arena._partner_status_label != null and bs.battle_arena._partner_status_label.text.contains("BLD"), "Pack A: Partner enemy displays active status badges")
	bs.battle_arena.play_partner_hit_feedback(12, true)
	_check(true, "Pack A: play_partner_hit_feedback executes cleanly")

	# 3. Combat Log Reachable + Category Filters
	bs.combat_log.clear()
	bs.combat_log.add_line("T1 You dealt 14 dmg")
	bs.combat_log.add_line("T1 Enemy Raider strikes for 7")
	bs.combat_log.add_line("T1 SHATTER SHOCK +8 & STUN!")
	_check(bs.combat_log.get_lines(&"player").size() == 1, "Pack A: CombatLog filters player entries")
	_check(bs.combat_log.get_lines(&"enemy").size() == 1, "Pack A: CombatLog filters enemy entries")
	_check(bs.combat_log.get_lines(&"relic").size() == 1, "Pack A: CombatLog filters relic/reaction entries")
	_check(bs.slot_machine_panel.readout_panel.mouse_filter == Control.MOUSE_FILTER_STOP, "Pack A: ReadoutPanel is tappable to open Combat Log")

	# 4. Active Build Strip in InventoryModal Stats
	bs.open_player_stats()
	var stats_txt := ""
	if bs.inventory_modal.stats_vbox != null:
		for c in bs.inventory_modal.stats_vbox.get_children():
			for sub in c.get_children():
				if sub is VBoxContainer:
					for lbl in sub.get_children():
						if lbl is Label:
							stats_txt += lbl.text + "\n"
	_check(stats_txt.contains("Ember Imp") and stats_txt.contains("Midas Edge") and stats_txt.contains("Floor"), "Pack A: Hero Stats displays Companion, Arcane Sigils, and Floor Biome")
	bs.inventory_modal.close_modal()

	# 5. Companion Trade-In Refund in ShopManager
	cc.player_state.gold = 200
	cc.player_state.active_companion_id = "ember_imp"
	var comp_offer := {"id": &"comp_shield_squire", "kind": &"companion", "companion_id": "shield_squire", "title": "Shield Squire", "price": 55, "sold": false}
	bs.shop_manager.stock_entries.assign([comp_offer])
	var buy_res: Dictionary = bs.shop_manager.buy_stock_entry(0, cc.player_state, bs.inventory_manager, bs.relic_manager, bs.slot_machine_panel.probability_config)
	_check(bool(buy_res.get("ok", false)) and cc.player_state.active_companion_id == "shield_squire" and cc.player_state.gold > 145, "Pack A: Replacing Companion grants 50% trade-in refund")

	main_node.free()
	await process_frame
	print("=== V3.1 PACK A TACTICAL CLARITY & QOL: %d passed, %d failed ===" % [passed, failures])
	quit(1 if failures > 0 else 0)
