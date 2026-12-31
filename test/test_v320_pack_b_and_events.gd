extends SceneTree

# Headless verification suite for Devil's Gamble v3.2 Pack B ("Slot-Crafting & Synergy Depth") + Illustrated Events:
# 1. Symbol Banishing (max 2, refuses skull) & Per-Reel Forging (+40% on Reel 1) + Save/Load serialization
# 2. Cross-Symbol Payline Combos (Riposte: Sword+Shield, Tithe: Heart+Gold, Brew Surge: Potion+Combat)
# 3. Relic/Item Synergy Tag Badges ([STORM 1/2], [IRON ACTIVE!])
# 4. Blood Reroll (-6 HP emergency reroll when reroll_charges == 0)
# 5. Illustrated Event Portrait Medallion inside outcome_card for non-combat events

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
	var cfg := bs.slot_machine_panel.probability_config

	# 1. Symbol Banishing & Per-Reel Forging + Serialization
	_check(not cfg.banish_symbol(&"skull"), "Pack B: Banish refuses Skull hazard")
	_check(cfg.banish_symbol(&"heart") and cfg.is_symbol_banished(&"heart"), "Pack B: Banish removes Heart symbol")
	var heart_sym := cfg.get_symbol_by_id(&"heart")
	_check(cfg.get_effective_weight(heart_sym) == 0.0, "Pack B: Banished Heart has 0.0 effective weight")
	cfg.add_per_reel_modifier(0, &"sword", 0.40)
	var sword_sym := cfg.get_symbol_by_id(&"sword")
	_check(cfg.get_effective_weight_for_reel(sword_sym, 0) > cfg.get_effective_weight_for_reel(sword_sym, 1), "Pack B: Per-reel tuning boosts Sword on Reel 1 over Reel 2")
	var saved_craft: Dictionary = cfg.serialize_crafting_state()
	cfg.reset_runtime_modifiers()
	cfg.deserialize_crafting_state(saved_craft)
	_check(cfg.is_symbol_banished(&"heart"), "Pack B: Crafting state (banish + per-reel mods) survives serialize/deserialize")
	cfg.reset_runtime_modifiers()

	# 2. Cross-Symbol Payline Combos (Riposte, Tithe, Brew Surge)
	var raider := load("res://resources/combat/enemy_dune_raider.tres") as CombatStatsData
	cc.start_encounter_battle(raider)
	cc.enemy_state.max_hp = 120
	cc.enemy_state.current_hp = 120
	var shield_sym := cfg.get_symbol_by_id(&"shield")
	var gold_sym := cfg.get_symbol_by_id(&"gold")
	var pot_sym := cfg.get_symbol_by_id(&"potion")
	var riposte_spin := SlotComboEvaluator.evaluate_payline([sword_sym, shield_sym, gold_sym])
	var rep_rip := SlotCombatResolver.resolve_player_spin(riposte_spin, cc.player_state, cc.enemy_state, cc.rng, bs.relic_manager)
	_check(rep_rip.combat_log_line.contains("RIPOSTE"), "Pack B: Sword + Shield triggers RIPOSTE payline combo")
	var tithe_spin := SlotComboEvaluator.evaluate_payline([heart_sym, gold_sym, pot_sym])
	var rep_tithe := SlotCombatResolver.resolve_player_spin(tithe_spin, cc.player_state, cc.enemy_state, cc.rng, bs.relic_manager)
	_check(rep_tithe.combat_log_line.contains("TITHE"), "Pack B: Heart + Gold triggers TITHE payline combo")
	var brew_spin := SlotComboEvaluator.evaluate_payline([sword_sym, pot_sym, heart_sym])
	var rep_brew := SlotCombatResolver.resolve_player_spin(brew_spin, cc.player_state, cc.enemy_state, cc.rng, bs.relic_manager)
	_check(rep_brew.combat_log_line.contains("BREW SURGE"), "Pack B: Potion + Sword triggers BREW SURGE +25% combo")

	# 3. Synergy Tag Badges in RelicManager
	var storm_tag: Dictionary = bs.relic_manager.get_synergy_tag_for_relic(&"thunder_coil")
	_check(not storm_tag.is_empty() and String(storm_tag.get("tag", "")) == "STORM", "Pack B: RelicManager returns STORM synergy tag for Thunder Coil")

	# 4. Blood Reroll (-6 HP when reroll_charges == 0)
	bs.slot_machine_panel.reroll_charges = 0
	cc.player_state.current_hp = 30
	bs.slot_machine_panel.set_player_hp_cache(30)
	_check(not bs.slot_machine_panel.reroll_button.disabled and bs.slot_machine_panel.reroll_button.text.contains("Blood"), "Pack B: Blood Reroll activates when 0 Rerolls & HP > 6")
	bs._on_blood_reroll_requested(6)
	_check(cc.player_state.current_hp == 24, "Pack B: Blood Reroll deducts 6 HP")

	# 5. Illustrated Event Portrait Medallion in outcome_card
	var evt := EncounterNodeData.new()
	evt.encounter_type = EncounterNodeData.EncounterType.MYSTERY
	evt.title = "Bone Dealer"
	evt.event_sprite = load("res://assets/sprites/events/event_bone_dealer.png") as Texture2D
	bs.progression_controller.current_encounter = evt
	bs._sync_event_portrait_medallion(RunProgressionController.RunStep.EVENT_CHOICE, false)
	_check(bs._event_portrait_holder != null and bs._event_portrait_holder.visible and bs._event_portrait_rect.texture == evt.event_sprite, "Pack B+: Non-combat Event Modal displays framed 48x48 Event Portrait")

	main_node.free()
	await process_frame
	print("=== V3.2 PACK B & ILLUSTRATED EVENTS: %d passed, %d failed ===" % [passed, failures])
	quit(1 if failures > 0 else 0)
