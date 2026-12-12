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
		bs8.save_manager.soul_shards = 35
		bs8.hub_modal.open_hub()
		var wait_hb := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_hb:
			await process_frame
	if args.size() > 3 and args[3] == "menu":
		main_node.battle_screen.save_manager.soul_shards = 42
		main_node.open_main_menu()
		var wait_m := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_m:
			await process_frame
	if args.size() > 3 and args[3] == "settings":
		main_node.open_settings(false)
		var wait_st := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < wait_st:
			await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out)
	print("SAVED ", out, " ", img.get_size())
	main_node.free()
	await process_frame
	quit(0)
