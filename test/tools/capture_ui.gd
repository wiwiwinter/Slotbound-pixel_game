extends SceneTree

# Dev tool: renders main.tscn at a given window size and saves a PNG.
# Usage: godot --path . -s res://test/tools/capture_ui.gd -- <width> <height> <out_png>


func _init() -> void:
	call_deferred("_capture")


func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	var w := int(args[0]) if args.size() > 0 else 360
	var h := int(args[1]) if args.size() > 1 else 640
	var out := args[2] if args.size() > 2 else "user://capture.png"
	root.size = Vector2i(w, h)
	DisplayServer.window_set_size(Vector2i(w, h))
	var main_node := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main_node)
	for _i in range(20):
		await process_frame
	if args.size() > 3 and args[3] == "status":
		var bs: BattleScreen = main_node.battle_screen
		bs.combat_controller.player_state.add_status(&"poison", 2)
		bs.combat_controller.enemy_state.add_status(&"bleed", 3)
		bs._sync_hud_and_arena()
		for _i in range(4):
			await process_frame
	if args.size() > 3 and args[3] == "duo_battle":
		var bs_d: BattleScreen = main_node.battle_screen
		var e1 := load("res://resources/combat/enemy_crypt_boneguard.tres") as CombatStatsData
		var e2 := load("res://resources/combat/enemy_ash_cultist.tres") as CombatStatsData
		bs_d.combat_controller.player_state.active_companion_id = "ember_imp"
		bs_d.combat_controller.start_encounter_battle(e1, e2)
		bs_d.slot_machine_panel.set_enemy_sabotage(&"velvet_blindfold")
		bs_d._sync_hud_and_arena()
		for _i in range(6):
			await process_frame
	if args.size() > 3 and args[3] == "tip":
		var bs2: BattleScreen = main_node.battle_screen
		bs2.slot_machine_panel.show_symbol_tooltip(1)
		for _i in range(4):
			await process_frame
	if args.size() > 3 and args[3] == "spin":
		var bs3: BattleScreen = main_node.battle_screen
		bs3.slot_machine_panel.request_spin(bs3.slot_machine_panel.lever_button)
		var wait_ms := Time.get_ticks_msec() + 195
		while Time.get_ticks_msec() < wait_ms:
			await process_frame
	if args.size() > 3 and args[3] == "slash":
		var bs4: BattleScreen = main_node.battle_screen
		var cfg := bs4.slot_machine_panel.probability_config
		var sword := cfg.get_symbol_by_id(&"sword")
		var spin_res := SlotComboEvaluator.evaluate_payline([sword, sword, sword])
		bs4.combat_controller.player_state.crit_chance = 1.0
		bs4.combat_controller.notify_spin_started()
		bs4.combat_controller.resolve_spin_turn(spin_res)
		var wait_s := Time.get_ticks_msec() + 145
		while Time.get_ticks_msec() < wait_s:
			await process_frame
	if args.size() > 3 and args[3] == "lightning":
		var bs5: BattleScreen = main_node.battle_screen
		var cfg5 := bs5.slot_machine_panel.probability_config
		var bolt := cfg5.get_symbol_by_id(&"lightning")
		var spin_l := SlotComboEvaluator.evaluate_payline([bolt, bolt, bolt])
		bs5.combat_controller.notify_spin_started()
		bs5.combat_controller.resolve_spin_turn(spin_l)
		var wait_l := Time.get_ticks_msec() + 140
		while Time.get_ticks_msec() < wait_l:
			await process_frame
	if args.size() > 3 and args[3] == "jackpot":
		var bs6: BattleScreen = main_node.battle_screen
		var cfg6 := bs6.slot_machine_panel.probability_config
		var wild := cfg6.get_symbol_by_id(&"wild")
		var spin_j := SlotComboEvaluator.evaluate_payline([wild, wild, wild])
		bs6.combat_controller.notify_spin_started()
		bs6.combat_controller.resolve_spin_turn(spin_j)
		var wait_j := Time.get_ticks_msec() + 160
		while Time.get_ticks_msec() < wait_j:
			await process_frame
	if args.size() > 3 and args[3] == "shop":
		var bs7: BattleScreen = main_node.battle_screen
		bs7.combat_controller.player_state.add_gold(85)
		bs7.shop_manager.set_rng_seed(808)
		bs7.shop_modal.open_shop(1, "Wandering Broker")
		var wait_sh := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_sh:
			await process_frame
	if args.size() > 3 and args[3] == "hub":
		var bs8: BattleScreen = main_node.battle_screen
		bs8.save_manager.auto_save_enabled = false
		bs8.save_manager.soul_shards = 220
		bs8.save_manager.purchase_upgrade("iron_constitution")
		bs8.save_manager.purchase_upgrade("bastion_ward")
		bs8.save_manager.purchase_upgrade("sharpened_edge")
		bs8.save_manager.purchase_upgrade("keen_instinct")
		bs8.hub_modal.open_hub()
		var wait_hb := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_hb:
			await process_frame
	if args.size() > 3 and args[3] == "hub_confirm":
		var bs_hc: BattleScreen = main_node.battle_screen
		bs_hc.save_manager.auto_save_enabled = false
		bs_hc.save_manager.soul_shards = 165
		bs_hc.hub_modal.open_hub()
		bs_hc.hub_modal._open_altar_confirm("soul_harvester")
		var wait_hc := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_hc:
			await process_frame
	if args.size() > 3 and args[3] == "hub_smith":
		var bs_hs: BattleScreen = main_node.battle_screen
		bs_hs.save_manager.auto_save_enabled = false
		bs_hs.save_manager.selected_class_id = "warlock"
		bs_hs.save_manager.soul_shards = 548
		bs_hs.hub_modal._smith_filter = "wpn"
		bs_hs.hub_modal.open_hub(HubModal.HubTab.UNLOCKS)
		var wait_hs := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_hs:
			await process_frame
	if args.size() > 3 and args[3] == "hub_shrine":
		var bs_hr: BattleScreen = main_node.battle_screen
		bs_hr.save_manager.auto_save_enabled = false
		bs_hr.hub_modal.open_hub(HubModal.HubTab.SHRINE)
		var wait_hr := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_hr:
			await process_frame
	if args.size() > 3 and args[3] == "hub_log":
		var bs_hl: BattleScreen = main_node.battle_screen
		bs_hl.save_manager.auto_save_enabled = false
		bs_hl.save_manager.record_run_result({
			"floor": 1,
			"stage": 5,
			"stages_max": 8,
			"encounters_cleared": 4,
			"gold": 62,
			"best_hit": 34,
			"is_victory": false,
			"shards_earned": 18,
		})
		bs_hl.hub_modal.open_hub(HubModal.HubTab.HISTORY)
		var wait_hl := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_hl:
			await process_frame
	if args.size() > 3 and args[3] == "hub_dummy":
		var bs_hd: BattleScreen = main_node.battle_screen
		bs_hd.save_manager.auto_save_enabled = false
		bs_hd.hub_modal.open_hub(HubModal.HubTab.DUMMY)
		var wait_hd := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_hd:
			await process_frame
	if args.size() > 3 and args[3] == "codex":
		var bs_cx: BattleScreen = main_node.battle_screen
		bs_cx.open_guide()
		var wait_cx := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_cx:
			await process_frame
	if args.size() > 3 and args[3] == "codex_symbols":
		var bs_cs: BattleScreen = main_node.battle_screen
		bs_cs.open_guide()
		bs_cs.show_codex_chapter(1)
		var wait_cs := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_cs:
			await process_frame
	if args.size() > 3 and args[3] == "codex_classes":
		var bs_cc: BattleScreen = main_node.battle_screen
		bs_cc.save_manager.auto_save_enabled = false
		bs_cc.save_manager.selected_class_id = "warlock"
		bs_cc.open_guide()
		bs_cc.show_codex_chapter(2)
		var wait_cc := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_cc:
			await process_frame
	if args.size() > 3 and args[3] == "codex_bosses":
		var bs_cb: BattleScreen = main_node.battle_screen
		bs_cb.save_manager.auto_save_enabled = false
		bs_cb.save_manager.record_enemy_kill("skullvault_warden")
		bs_cb.open_guide()
		bs_cb.show_codex_chapter(3)
		var wait_cb := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_cb:
			await process_frame
	if args.size() > 3 and args[3] == "menu":
		main_node.battle_screen.save_manager.soul_shards = 42
		main_node.open_main_menu()
		var wait_m := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_m:
			await process_frame
	if args.size() > 3 and args[3] == "settings":
		main_node.open_settings(true)
		var wait_st := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_st:
			await process_frame
	if args.size() > 3 and args[3] == "inventory":
		var bs9: BattleScreen = main_node.battle_screen
		bs9.inventory_modal.open_modal(0)
		var wait_inv := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_inv:
			await process_frame
	if args.size() > 3 and args[3] == "inventory_stats":
		var bs9s: BattleScreen = main_node.battle_screen
		bs9s.inventory_modal.open_modal(0)
		bs9s.inventory_modal._on_toggle_stats_pressed()
		var wait_invs := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_invs:
			await process_frame
	if args.size() > 3 and args[3] == "inventory_relics":
		var bs9r: BattleScreen = main_node.battle_screen
		bs9r.inventory_modal.open_modal(0)
		bs9r.inventory_modal._on_toggle_relics_pressed()
		var wait_invr := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_invr:
			await process_frame
	if args.size() > 3 and args[3] == "map":
		var bs10: BattleScreen = main_node.battle_screen
		bs10.dungeon_map_view.open_map(bs10.progression_controller.current_map, true, true)
		var wait_mp := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_mp:
			await process_frame
	if args.size() > 3 and args[3] == "map_preview":
		var bs10b: BattleScreen = main_node.battle_screen
		var dmap := bs10b.progression_controller.current_map
		bs10b.dungeon_map_view.open_map(dmap, true, true)
		var avail := dmap.get_available_nodes()
		if not avail.is_empty():
			bs10b.dungeon_map_view.encounter_preview.show_node(avail[0], true, true)
		var wait_mp2 := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_mp2:
			await process_frame
	if args.size() > 3 and args[3] == "reward":
		var bs11: BattleScreen = main_node.battle_screen
		bs11.progression_controller.set_rng_seed(2026)
		bs11.progression_controller.on_combat_finished(
			true,
			{"enemy_name": "Dune Raider", "turns": 3},
			bs11.combat_controller.player_state
		)
		var wait_rw := Time.get_ticks_msec() + 220
		while Time.get_ticks_msec() < wait_rw:
			await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out)
	print("SAVED ", out, " ", img.get_size())
	main_node.free()
	await process_frame
	quit(0)
