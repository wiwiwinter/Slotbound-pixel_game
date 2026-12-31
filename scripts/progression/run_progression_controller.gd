class_name RunProgressionController
extends Node

signal run_started(floor_num: int, stage_idx: int, total_stages: int)
signal floor_started(floor_number: int)
signal map_updated(map_data: DungeonMapData)
signal high_low_minigame_requested
signal encounter_activated(encounter: EncounterNodeData)
signal merchant_shop_opened(encounter: EncounterNodeData)
signal modal_choices_ready(step: int, title: String, body: String, button_entries: Array)
signal run_defeated(summary: Dictionary)
signal run_victory(summary: Dictionary)

enum RunStep { IN_COMBAT, EVENT_CHOICE, REWARD_SELECTION, PATH_SELECTION, RUN_DEFEAT, ENDLESS_CHOICE, RUN_VICTORY }

const HEAT_STAT_STEP := 0.12

@export var stages_per_floor: int = 8

var generator := DungeonGenerator.new()
var rng := RandomNumberGenerator.new()

var step: RunStep = RunStep.IN_COMBAT
var floor_number: int = 1
var stage_index: int = 1
var encounters_cleared: int = 0
var heat_level: int = 0
var active_class_id: String = "ironclad"
var active_mutator_id: String = "none"
var is_daily_run: bool = false
var run_seed: int = 0
var daily_date_key: String = ""
var daily_streak_credited: bool = false
var endless_mode: bool = false
var run_stats := RunStats.new()
var current_encounter: EncounterNodeData = null
var current_map: DungeonMapData = null
var _parent_floor_map: DungeonMapData = null
var _parent_stage_index: int = 1
var floor_bonus_reveal_rows: int = 0
var floor_fog_penalty_rows: int = 0
var floor_map_revealed: bool = false
var base_reveal_radius: int = 2

var _pending_options: Array = []
var _pending_path_nodes: Array[EncounterNodeData] = []
var _inventory: InventoryManager = null
var _relic_manager: RelicManager = null
var _shop_manager: ShopManager = null
var _save_manager: SaveManager = null


func bind_inventory(inventory: InventoryManager) -> void:
	_inventory = inventory


func bind_relic_manager(rm: RelicManager) -> void:
	_relic_manager = rm


func bind_shop_manager(sm: ShopManager) -> void:
	_shop_manager = sm


func bind_save_manager(svm: SaveManager) -> void:
	_save_manager = svm


func _ready() -> void:
	rng.randomize()


static func get_heat_rule_summary(heat_lv: int) -> String:
	match clampi(heat_lv, 0, 5):
		1:
			return "H1: Elites start +6 Blk"
		2:
			return "H2: Bosses curse 1 cell T1"
		3:
			return "H3: -1 Start Hold (min 1)"
		4:
			return "H4: Shop prices +15%"
		5:
			return "H5: Boss Phase 2 at 60% HP"
		_:
			return "Standard Dungeon"


static func get_active_heat_rules_text(heat_lv: int) -> String:
	var lv := clampi(heat_lv, 0, 5)
	if lv <= 0:
		return get_heat_rule_summary(0)
	var parts: PackedStringArray = []
	for tier in range(1, lv + 1):
		parts.append(get_heat_rule_summary(tier))
	return " | ".join(parts)


static func get_biome_modifier(target_floor: int, seed_val: int = 0) -> Dictionary:
	var b := BiomeCatalog.get_biome(target_floor)
	var emod := BiomeCatalog.get_endless_modifier(target_floor, seed_val)
	if not emod.is_empty():
		return {
			"id": emod["id"],
			"title": "%s | %s" % [String(b["rule_title"]), String(emod["title"])],
			"desc": "%s; %s" % [String(b["rule_desc"]), String(emod["desc"])],
		}
	return {"id": b["rule_id"], "title": String(b["rule_title"]), "desc": String(b["rule_desc"])}


static func roll_duo_partner_stats(encounter: EncounterNodeData, rng_ref: RandomNumberGenerator) -> CombatStatsData:
	if encounter == null or encounter.floor_number < 2:
		return null
	if encounter.encounter_type != EncounterNodeData.EncounterType.NORMAL and encounter.encounter_type != EncounterNodeData.EncounterType.ELITE:
		return null
	var chance := 0.50 if encounter.encounter_type == EncounterNodeData.EncounterType.ELITE else 0.35
	if rng_ref != null and rng_ref.randf() >= chance:
		return null
	var duo_paths := [
		"res://resources/combat/enemy_ash_cultist.tres",
		"res://resources/combat/enemy_chain_jailer.tres",
		"res://resources/combat/enemy_canyon_stalker.tres",
	]
	var pick_idx := rng_ref.randi_range(0, duo_paths.size() - 1) if rng_ref != null else 0
	var base_res := load(String(duo_paths[pick_idx])) as CombatStatsData
	if base_res == null:
		return null
	var partner := base_res.duplicate() as CombatStatsData
	partner.max_hp = maxi(16, roundi(float(partner.max_hp) * 0.65))
	partner.base_attack = maxi(4, roundi(float(partner.base_attack) * 0.80))
	return partner


static func format_seed_code(seed_val: int) -> String:
	return "SB-%06X" % (absi(seed_val) % 0x1000000)


static func parse_seed_code(code: String) -> int:
	var c := code.strip_edges().to_upper()
	if not c.begins_with("SB-"):
		return 0
	c = c.substr(3)
	if c.length() != 6 or not c.is_valid_hex_number():
		return 0
	return c.hex_to_int()


static func derive_subseed(base_seed: int, tag: String) -> int:
	return hash("%d:%s" % [base_seed, tag])


func set_rng_seed(seed_value: int) -> void:
	run_seed = seed_value
	rng.seed = derive_subseed(seed_value, "rewards")


func _make_floor_map_rng(target_floor: int) -> RandomNumberGenerator:
	if run_seed != 0:
		var floor_rng := RandomNumberGenerator.new()
		floor_rng.seed = derive_subseed(run_seed, "floor:%d" % target_floor)
		return floor_rng
	return rng


func get_stages_until_boss() -> int:
	return maxi(0, stages_per_floor - stage_index)


func start_new_run(
	player: CombatantState,
	prob_config: SlotProbabilityConfig,
	use_default_vanguard: bool = true
) -> void:
	floor_number = 1
	stage_index = 1
	encounters_cleared = 0
	endless_mode = false
	floor_bonus_reveal_rows = 0
	floor_fog_penalty_rows = 0
	floor_map_revealed = false
	_parent_floor_map = null
	_parent_stage_index = 1
	run_stats.reset()
	_pending_options.clear()
	_pending_path_nodes.clear()

	if player != null:
		player.reset_for_new_battle(false)
	if prob_config != null:
		prob_config.reset_runtime_modifiers()
		if player != null:
			prob_config.bind_symbol_levels(player.symbol_levels)
	if _inventory != null:
		_inventory.reset_to_starter_loadout()
	if _relic_manager != null:
		_relic_manager.reset_for_new_run()
	if _shop_manager != null:
		_shop_manager.reset_for_new_run()
	if _save_manager != null:
		active_class_id = _save_manager.selected_class_id
		heat_level = _save_manager.selected_heat_level
		active_mutator_id = _save_manager.selected_mutator_id
	else:
		active_mutator_id = "none"
	if _shop_manager != null:
		_shop_manager.heat_price_multiplier = 1.15 if heat_level >= 4 else 1.0
	HeroClassData.apply_class_to_run(active_class_id, player, _inventory, prob_config)
	if _save_manager != null:
		_save_manager.apply_meta_bonuses_to_new_run(player, prob_config, _inventory)
	if heat_level > 0 and prob_config != null:
		prob_config.add_weight_modifier(&"skull", float(heat_level))

	run_started.emit(floor_number, stage_index, stages_per_floor)
	floor_started.emit(floor_number)
	var floor_rng := _make_floor_map_rng(floor_number)
	current_map = DungeonMapManager.generate_floor_map(
		floor_number, stages_per_floor, floor_rng, generator, use_default_vanguard
	)
	map_updated.emit(current_map)
	var start_node := current_map.get_current_node()
	var opening := start_node.encounter_data if (start_node != null and start_node.encounter_data != null) else generator.create_opening_encounter(
		floor_number, stages_per_floor, floor_rng, use_default_vanguard
	)
	_enter_encounter(opening, player)


func on_combat_finished(
	is_victory: bool,
	battle_summary: Dictionary,
	player: CombatantState
) -> void:
	if not is_victory:
		step = RunStep.RUN_DEFEAT
		var fail_summary := battle_summary.duplicate()
		fail_summary["floor_number"] = floor_number
		fail_summary["stage_index"] = stage_index
		fail_summary["stages_per_floor"] = stages_per_floor
		fail_summary["encounters_cleared"] = encounters_cleared
		fail_summary["gold"] = player.gold if player != null else 0
		fail_summary["endless_mode"] = endless_mode
		fail_summary["class_id"] = active_class_id
		fail_summary["heat_level"] = heat_level
		fail_summary["mutator_id"] = active_mutator_id
		fail_summary["is_daily_run"] = is_daily_run
		fail_summary["is_victory"] = false
		fail_summary.merge(run_stats.to_dict(), true)
		if is_daily_run and not daily_streak_credited and encounters_cleared > 0 and _save_manager != null and not daily_date_key.is_empty():
			daily_streak_credited = true
			_save_manager.record_daily_run_started(daily_date_key)
		if _save_manager != null:
			fail_summary["shards_earned"] = _save_manager.record_run_result(fail_summary)
		run_defeated.emit(fail_summary)
		return

	encounters_cleared += 1
	var raw_bounty := current_encounter.gold_reward if current_encounter != null else 12
	var bounty := (
		_shop_manager.economy_config.compute_combat_bounty(raw_bounty)
		if (_shop_manager != null and _shop_manager.economy_config != null)
		else raw_bounty
	)
	if floor_number == 3:
		bounty = roundi(float(bounty) * 1.20)
	if player != null and bounty > 0:
		player.add_gold(bounty)

	var enc_type := (
		current_encounter.encounter_type
		if current_encounter != null
		else EncounterNodeData.EncounterType.NORMAL
	)
	var cat := _inventory.catalog if _inventory != null else null
	var defeated_stats := current_encounter.enemy_stats if current_encounter != null else null
	if defeated_stats != null and defeated_stats.refogs_map_on_death:
		refog_floor_map()
	if is_daily_run and not daily_streak_credited and enc_type == EncounterNodeData.EncounterType.BOSS and _save_manager != null and not daily_date_key.is_empty():
		daily_streak_credited = true
		_save_manager.record_daily_run_started(daily_date_key)
	_pending_options = RewardGenerator.generate_combat_rewards(
		enc_type, floor_number, rng, 3, cat, _relic_manager, defeated_stats, player
	)
	# Milestone 6: Optional Devil's Double-or-Nothing Loot Gamble (50/50)!
	if enc_type != EncounterNodeData.EncounterType.BOSS:
		_pending_options.append({
			"kind": "devils_loot_gamble",
			"label": "Devil's Gamble (50/50): Win +%dG & +6 HP, or 0G!" % (bounty * 2),
			"bounty": bounty,
		})
	step = RunStep.REWARD_SELECTION

	var enemy_title := String(battle_summary.get("enemy_name", "Enemy"))
	var title := "Victory! +%d Gold" % bounty
	var body := "%s defeated in %d turns.\nChoose 1 reward before advancing:" % [
		enemy_title,
		int(battle_summary.get("turns", 1)),
	]
	modal_choices_ready.emit(step, title, body, _format_option_entries(_pending_options, player))


func choose_modal_option(
	option_index: int,
	player: CombatantState,
	prob_config: SlotProbabilityConfig
) -> String:
	if step == RunStep.REWARD_SELECTION:
		if option_index < 0 or option_index >= _pending_options.size():
			return ""
		var opt: Dictionary = _pending_options[option_index]
		var note := ""
		if String(opt.get("kind", "")) == "devils_loot_gamble":
			var b_amt := maxi(8, int(opt.get("bounty", 12)))
			if rng.randf() < 0.50:
				var win_g := b_amt * 2
				if player != null:
					player.add_gold(win_g)
					player.heal(6)
				note = "DEVIL'S GAMBLE WON! +%dG & +6 HP!" % win_g
			else:
				note = "Devil's Gamble Bust! Skull claims the bonus wager."
		else:
			note = RewardGenerator.apply_choice_effect(opt, player, prob_config, _inventory, _relic_manager)
		var cleared_floor3_boss := (
			current_encounter != null
			and current_encounter.encounter_type == EncounterNodeData.EncounterType.BOSS
			and floor_number == 3
			and not endless_mode
		)
		if cleared_floor3_boss:
			_offer_endless_or_cashout(note, player)
		else:
			_advance_to_path_selection(note, player)
		return note

	if step == RunStep.ENDLESS_CHOICE:
		if option_index == 0:
			step = RunStep.RUN_VICTORY
			var win_summary := {
				"floor_number": floor_number,
				"stage_index": stage_index,
				"stages_per_floor": stages_per_floor,
				"encounters_cleared": encounters_cleared,
				"gold": player.gold if player != null else 0,
				"endless_mode": false,
				"class_id": active_class_id,
				"heat_level": heat_level,
				"mutator_id": active_mutator_id,
				"is_daily_run": is_daily_run,
				"is_victory": true,
			}
			win_summary.merge(run_stats.to_dict(), true)
			if is_daily_run and not daily_streak_credited and _save_manager != null and not daily_date_key.is_empty():
				daily_streak_credited = true
				_save_manager.record_daily_run_started(daily_date_key)
			if _save_manager != null:
				win_summary["shards_earned"] = _save_manager.record_run_result(win_summary)
			run_victory.emit(win_summary)
			return "Run Victory cashed out!"
		else:
			endless_mode = true
			if player != null:
				player.heal(maxi(12, roundi(float(player.max_hp) * 0.30)))
			_advance_to_path_selection("DOUBLE-OR-NOTHING ENDLESS ACTIVATED! (2x Soul Shards & Boosted Legendaries)", player)
			return "Entered Endless Mode!"

	if step == RunStep.EVENT_CHOICE:
		if option_index < 0 or option_index >= _pending_options.size():
			return ""
		var opt: Dictionary = _pending_options[option_index]
		if not RewardGenerator.can_afford_option(opt, player):
			return "Not enough Gold."
		if StringName(opt.get("kind", &"")) == &"high_low_cards":
			high_low_minigame_requested.emit()
			return "Entering High-Low Card Table..."
		if StringName(opt.get("kind", &"")) == &"enter_side_area" and not is_in_side_area():
			if enter_side_area(player):
				return "Entering Hidden Relic Vault..."
		var note := RewardGenerator.apply_choice_effect(opt, player, prob_config, _inventory, _relic_manager)
		if StringName(opt.get("kind", &"")) == &"reveal_floor_map":
			reveal_entire_floor_map()
		encounters_cleared += 1
		_advance_to_path_selection(note, player)
		return note

	if step == RunStep.PATH_SELECTION:
		if option_index < 0 or option_index >= _pending_path_nodes.size():
			return ""
		var target_node := _pending_path_nodes[option_index]
		if current_map != null and target_node.stage_index > 1:
			var avail := current_map.get_available_nodes()
			if option_index < avail.size():
				var adv := DungeonMapManager.advance_to_node(current_map, avail[option_index].node_id)
				if adv != null:
					map_updated.emit(current_map)
					if adv.encounter_data != null:
						target_node = adv.encounter_data
		_enter_encounter(target_node, player)
		return target_node.title

	return ""


func finish_high_low_minigame(summary_text: String, player: CombatantState) -> void:
	encounters_cleared += 1
	_advance_to_path_selection(summary_text, player)


func get_effective_reveal_radius() -> int:
	var relic_bonus := _relic_manager.get_map_reveal_radius_bonus() if _relic_manager != null else 0
	return maxi(0, base_reveal_radius + floor_bonus_reveal_rows + relic_bonus - floor_fog_penalty_rows)


func grant_floor_map_reveal_rows(rows: int = 1) -> void:
	floor_bonus_reveal_rows += maxi(0, rows)
	if current_map != null:
		map_updated.emit(current_map)


func reveal_entire_floor_map() -> void:
	floor_map_revealed = true
	if current_map != null:
		map_updated.emit(current_map)


func refog_floor_map() -> void:
	floor_map_revealed = false
	floor_bonus_reveal_rows = 0
	floor_fog_penalty_rows = maxi(1, floor_fog_penalty_rows)
	if current_map != null:
		map_updated.emit(current_map)


func is_map_node_revealed(node: DungeonMapNode) -> bool:
	if node == null or current_map == null:
		return true
	if floor_map_revealed:
		return true
	if node.node_id == current_map.current_node_id or current_map.visited_node_ids.has(node.node_id):
		return true
	if current_map.is_radial:
		var eff := get_effective_reveal_radius()
		var hop_limit := 0 if eff <= 0 else maxi(1, eff - 1)
		return current_map.get_min_hops_from_visited(node.node_id) <= hop_limit
	if node.encounter_type == EncounterNodeData.EncounterType.BOSS:
		return true
	var cur_row := 0
	var node_row := node.row
	for r in range(current_map.rows.size()):
		var r_ids: Array = current_map.rows[r]
		if r_ids.has(current_map.current_node_id):
			cur_row = r
		if r_ids.has(node.node_id):
			node_row = r
	return node_row <= cur_row + get_effective_reveal_radius()


func is_in_side_area() -> bool:
	return current_map != null and current_map.is_side_area


func enter_side_area(player: CombatantState) -> bool:
	if current_map == null or is_in_side_area():
		return false
	_parent_floor_map = current_map
	_parent_stage_index = stage_index
	current_map = DungeonMapManager.generate_side_area_map(floor_number, rng, generator)
	stage_index = 1
	map_updated.emit(current_map)
	var start_node := current_map.get_current_node()
	if start_node != null and start_node.encounter_data != null:
		_enter_encounter(start_node.encounter_data, player)
		return true
	return false


func select_map_node(node_id: String, player: CombatantState) -> String:
	if current_map == null or not current_map.can_select_node(node_id):
		return ""
	var target_node := current_map.get_node(node_id)
	var entered_while_fogged := target_node != null and not is_map_node_revealed(target_node)
	var adv := DungeonMapManager.advance_to_node(current_map, node_id)
	if adv == null:
		return ""
	DungeonMapManager.rebuild_missing_encounters(current_map, rng, generator)
	if entered_while_fogged and adv.encounter_data != null:
		if adv.encounter_data.encounter_type == EncounterNodeData.EncounterType.MYSTERY and not is_in_side_area():
			adv.encounter_data.event_variant = &"hidden_vault"
			var hv: Dictionary = EncounterNodeData.MYSTERY_VARIANT_INFO[&"hidden_vault"]
			adv.encounter_data.title = String(hv["title"])
			adv.encounter_data.subtitle = String(hv["subtitle"])
		if adv.encounter_data.gold_reward > 0:
			adv.encounter_data.gold_reward = maxi(adv.encounter_data.gold_reward + 1, roundi(float(adv.encounter_data.gold_reward) * 1.10))
		elif player != null:
			player.add_gold(5)
	map_updated.emit(current_map)
	if adv.encounter_data != null:
		_enter_encounter(adv.encounter_data, player)
		return adv.encounter_data.title
	return adv.title


func finish_merchant_visit(summary_note: String, player: CombatantState) -> void:
	if step != RunStep.EVENT_CHOICE:
		return
	encounters_cleared += 1
	_advance_to_path_selection(summary_note, player)


func _offer_endless_or_cashout(last_effect_note: String, _player: CombatantState) -> void:
	step = RunStep.ENDLESS_CHOICE
	var prefix := (last_effect_note + "\n\n") if not last_effect_note.is_empty() else ""
	var title := "THE HOUSE HAS FALLEN!"
	var body := (
		prefix
		+ "You defeated The Croupier Lich on Floor 3!\n"
		+ "Cash out your Victory (+30 bonus Shards) or risk it all in Double-or-Nothing Endless (Floor 4+, 2x Shards & boosted Legendary drops):"
	)
	var entries := [
		{"label": "Cash Out Victory (+30 Bonus Soul Shards & Finish Run)", "enabled": true},
		{"label": "Double-or-Nothing Endless (Floor 4+, 2x Shards, +30% HP Heal)", "enabled": true},
	]
	modal_choices_ready.emit(step, title, body, entries)


func _advance_to_path_selection(last_effect_note: String, player: CombatantState) -> void:
	var cleared_boss := (
		current_encounter != null
		and current_encounter.encounter_type == EncounterNodeData.EncounterType.BOSS
	)
	if cleared_boss:
		floor_number += 1
		stage_index = 1
		floor_bonus_reveal_rows = 0
		floor_fog_penalty_rows = 0
		floor_map_revealed = false
		floor_started.emit(floor_number)
		if player != null:
			# Grant a modest floor-clear recovery before entering the deeper floor.
			player.heal(maxi(8, roundi(float(player.max_hp) * 0.20)))
		var next_floor_rng := _make_floor_map_rng(floor_number)
		current_map = DungeonMapManager.generate_floor_map(
			floor_number, stages_per_floor, next_floor_rng, generator, false
		)
		map_updated.emit(current_map)
		var opening_node := current_map.get_current_node()
		if opening_node != null and opening_node.encounter_data != null:
			_pending_path_nodes = [opening_node.encounter_data]
		else:
			_pending_path_nodes = generator.generate_stage_choices(floor_number, stage_index, stages_per_floor, rng, 2)
	elif is_in_side_area() and current_map.get_available_nodes().is_empty():
		# Completed Room 3 of the Hidden Relic Vault -> return to the main floor map!
		if _parent_floor_map != null:
			current_map = _parent_floor_map
			_parent_floor_map = null
			stage_index = mini(stages_per_floor, _parent_stage_index + 1)
			map_updated.emit(current_map)
		_pending_path_nodes.clear()
		if current_map != null:
			for mnode in current_map.get_available_nodes():
				if mnode.encounter_data != null:
					_pending_path_nodes.append(mnode.encounter_data)
		if _pending_path_nodes.is_empty():
			_pending_path_nodes = generator.generate_stage_choices(
				floor_number, stage_index, stages_per_floor, rng, 2
			)
	else:
		var max_rows := current_map.total_rows if is_in_side_area() else stages_per_floor
		stage_index = mini(max_rows, stage_index + 1)
		_pending_path_nodes.clear()
		if current_map != null:
			for mnode in current_map.get_available_nodes():
				if mnode.encounter_data != null:
					_pending_path_nodes.append(mnode.encounter_data)
		if _pending_path_nodes.is_empty():
			_pending_path_nodes = generator.generate_stage_choices(
				floor_number, stage_index, stages_per_floor, rng, 2
			)
	step = RunStep.PATH_SELECTION

	var title := "Floor %d - Stage %d/%d" % [floor_number, stage_index, stages_per_floor]
	if stage_index == stages_per_floor:
		title = "Floor %d Boss Gate (%d/%d)" % [floor_number, stage_index, stages_per_floor]

	var prefix := (last_effect_note + "\n\n") if not last_effect_note.is_empty() else ""
	var nodes: PackedStringArray = []
	for s in range(1, stages_per_floor + 1):
		if s < stage_index:
			nodes.append("[x]")
		elif s == stage_index:
			nodes.append("[BOSS]" if s == stages_per_floor else "[>]")
		elif s == stages_per_floor:
			nodes.append("[B]")
		else:
			nodes.append("[.]")
	var map_line := "Map: " + "-".join(nodes)
	var body := prefix + map_line + "\nSelect your next dungeon encounter:"

	var entries: Array = []
	for node in _pending_path_nodes:
		entries.append({
			"label": node.get_choice_button_label(),
			"enabled": true,
		})
	modal_choices_ready.emit(step, title, body, entries)


func resume_from_saved_state(
	saved_step: int,
	saved_enc_type: int,
	saved_node_id: String,
	saved_map: Dictionary,
	player: CombatantState
) -> void:
	# Restore map FIRST so node lookups and encounter data are available before entering.
	if not saved_map.is_empty():
		current_map = DungeonMapData.from_dict(saved_map)
		DungeonMapManager.rebuild_missing_encounters(current_map, rng, generator)
		map_updated.emit(current_map)
	else:
		current_map = null

	var resume_node: EncounterNodeData = null
	if current_map != null:
		var mnode: DungeonMapNode = (
			current_map.get_node(saved_node_id)
			if not saved_node_id.is_empty()
			else current_map.get_current_node()
		)
		if mnode != null and mnode.encounter_data != null:
			var ed := mnode.encounter_data
			var matches_pos := (ed.floor_number == floor_number and ed.stage_index == stage_index)
			var matches_type := (saved_enc_type < 0 or int(ed.encounter_type) == saved_enc_type)
			if matches_pos and matches_type:
				resume_node = ed

	if resume_node == null:
		var fallback_type: EncounterNodeData.EncounterType = (
			saved_enc_type as EncounterNodeData.EncounterType
			if saved_enc_type >= 0
			else (
				EncounterNodeData.EncounterType.BOSS
				if stage_index >= stages_per_floor
				else EncounterNodeData.EncounterType.NORMAL
			)
		)
		resume_node = generator.build_encounter_of_type(
			fallback_type,
			floor_number,
			stage_index,
			stages_per_floor,
			rng
		)

	match saved_step:
		RunStep.REWARD_SELECTION:
			current_encounter = resume_node
			var cat := _inventory.catalog if _inventory != null else null
			var defeated_stats := current_encounter.enemy_stats if current_encounter != null else null
			_pending_options = RewardGenerator.generate_combat_rewards(
				current_encounter.encounter_type, floor_number, rng, 3, cat, _relic_manager, defeated_stats, player
			)
			step = RunStep.REWARD_SELECTION
			modal_choices_ready.emit(
				step,
				"Victory! Choose Your Reward",
				"Resumed on reward selection.\nChoose 1 reward before advancing:",
				_format_option_entries(_pending_options, player)
			)
		RunStep.ENDLESS_CHOICE:
			current_encounter = resume_node
			_offer_endless_or_cashout("", player)
		RunStep.PATH_SELECTION:
			current_encounter = resume_node
			_pending_path_nodes.clear()
			if current_map != null:
				for avail_node in current_map.get_available_nodes():
					if avail_node.encounter_data != null:
						_pending_path_nodes.append(avail_node.encounter_data)
			if _pending_path_nodes.is_empty():
				_pending_path_nodes = generator.generate_stage_choices(
					floor_number, stage_index, stages_per_floor, rng, 2
				)
			step = RunStep.PATH_SELECTION
			var entries: Array = []
			for pnode in _pending_path_nodes:
				entries.append({"label": pnode.get_choice_button_label(), "enabled": true})
			modal_choices_ready.emit(
				step,
				"Floor %d - Stage %d/%d" % [floor_number, stage_index, stages_per_floor],
				"Resumed on path selection.\nSelect your next dungeon encounter:",
				entries
			)
		_:
			_enter_encounter(resume_node, player)


func _enter_encounter(node: EncounterNodeData, player: CombatantState) -> void:
	current_encounter = node
	floor_number = node.floor_number
	stage_index = node.stage_index

	if node.is_combat_encounter():
		if node.base_enemy_stats == null and node.enemy_stats != null:
			node.base_enemy_stats = node.enemy_stats
		if node.base_enemy_stats != null:
			var scaled := node.base_enemy_stats.duplicate() as CombatStatsData
			if heat_level > 0:
				var heat_mult := 1.0 + float(heat_level) * HEAT_STAT_STEP
				scaled.max_hp = maxi(10, roundi(float(scaled.max_hp) * heat_mult))
				scaled.base_attack = maxi(2, roundi(float(scaled.base_attack) * heat_mult))
			# G2: Deterministic Elite Affixes (zero RNG draws so Daily Run seeds stay stable)
			if node.encounter_type == EncounterNodeData.EncounterType.ELITE:
				if node.affix_id.is_empty():
					var aff_idx := (node.floor_number * 7 + node.stage_index) % EncounterNodeData.ELITE_AFFIXES.size()
					node.affix_id = EncounterNodeData.ELITE_AFFIXES[aff_idx]
				match node.affix_id:
					&"bulwark":
						scaled.max_hp = roundi(float(scaled.max_hp) * 1.30)
						scaled.display_name = "Bulwark " + node.base_enemy_stats.display_name
					&"brutal":
						scaled.base_attack = roundi(float(scaled.base_attack) * 1.25)
						scaled.display_name = "Brutal " + node.base_enemy_stats.display_name
					&"warded":
						scaled.starting_block = 10 + 3 * node.floor_number
						scaled.display_name = "Warded " + node.base_enemy_stats.display_name
					&"mending":
						scaled.starting_regen_stacks = 2
						scaled.display_name = "Mending " + node.base_enemy_stats.display_name
					&"smoldering":
						scaled.display_name = "Smoldering " + node.base_enemy_stats.display_name
					&"glacial":
						scaled.display_name = "Glacial " + node.base_enemy_stats.display_name
					&"shrouded":
						scaled.display_name = "Shrouded " + node.base_enemy_stats.display_name
			node.enemy_stats = scaled
		step = RunStep.IN_COMBAT
		encounter_activated.emit(node)
		return

	step = RunStep.EVENT_CHOICE
	encounter_activated.emit(node)
	if node.encounter_type == EncounterNodeData.EncounterType.MERCHANT and _shop_manager != null:
		merchant_shop_opened.emit(node)
		return
	var cat := _inventory.catalog if _inventory != null else null
	_pending_options = RewardGenerator.build_event_options(node, player, cat, rng, _relic_manager)
	var title := "%s (%s)" % [node.title, node.get_type_tag()]
	var gold_line := "Current Gold: %dG\n" % (player.gold if player != null else 0)
	var body := gold_line + node.subtitle + ":"
	modal_choices_ready.emit(step, title, body, _format_option_entries(_pending_options, player))


func _format_option_entries(options: Array, player: CombatantState) -> Array:
	var entries: Array = []
	for opt in options:
		var lbl := String(opt.get("label", "Option"))
		if opt.get("kind", &"") == &"item_drop":
			var diff_str := _format_equip_diff_vs_equipped(opt.get("item") as ItemData)
			if not diff_str.is_empty() and not lbl.contains(diff_str):
				lbl = "%s %s" % [lbl, diff_str]
		var meta := _extract_option_card_meta(opt, lbl)
		entries.append({
			"label": lbl,
			"enabled": RewardGenerator.can_afford_option(opt, player),
			"title": String(meta["title"]),
			"pros": String(meta["pros"]),
			"cons": String(meta["cons"]),
			"icon": meta["icon"],
			"rarity": int(meta["rarity"]),
		})
	return entries


func _format_equip_diff_vs_equipped(item: ItemData) -> String:
	if item == null or item.is_consumable() or _inventory == null:
		return ""
	var slot_idx := _inventory.resolve_target_slot_for_item(item)
	if slot_idx < 0:
		return ""
	var cur := _inventory.get_equipped_item(slot_idx)
	if cur == null:
		return "(Empty Slot!)"
	var diffs: PackedStringArray = []
	var d_atk := item.bonus_attack - cur.bonus_attack
	if d_atk != 0:
		diffs.append("%+d Atk" % d_atk)
	var d_def := item.bonus_defense - cur.bonus_defense
	if d_def != 0:
		diffs.append("%+d Def" % d_def)
	var d_hp := item.bonus_max_hp - cur.bonus_max_hp
	if d_hp != 0:
		diffs.append("%+d HP" % d_hp)
	var d_heal := item.bonus_heal_power - cur.bonus_heal_power
	if d_heal != 0:
		diffs.append("%+d Heal" % d_heal)
	var d_crit := roundi((item.bonus_crit_chance - cur.bonus_crit_chance) * 100.0)
	if d_crit != 0:
		diffs.append("%+d%% Crit" % d_crit)
	if diffs.is_empty():
		return "(Same vs Eq)"
	return "(%s vs Eq)" % ", ".join(diffs)


func _load_symbol_icon(sym_id_raw: Variant, fallback_ui_id: StringName = &"upgrade") -> Texture2D:
	var sid := String(sym_id_raw).to_lower().strip_edges()
	if not sid.is_empty():
		var sym_path := "res://assets/sprites/symbols/sym_%s.png" % sid
		if ResourceLoader.exists(sym_path):
			return load(sym_path) as Texture2D
	return UIDesignSystem.get_ui_icon(fallback_ui_id)


func _extract_option_card_meta(opt: Dictionary, label_text: String) -> Dictionary:
	var kind: StringName = opt.get("kind", &"")
	var cost := int(opt.get("cost", 0))
	var title := ""
	var pros := ""
	var cons := ("-%dG" % cost) if cost > 0 else ""
	var icon: Texture2D = null
	var rarity := 0

	match kind:
		&"attack":
			var amt := int(opt.get("amount", 1))
			title = "Whetstone"
			pros = "+%d Atk" % amt
			icon = _load_symbol_icon("sword", &"normal")
			rarity = 0 if amt <= 1 else (1 if amt == 2 else 2)
		&"defense":
			var amt := int(opt.get("amount", 1))
			title = "Iron Plating"
			pros = "+%d Def" % amt
			icon = _load_symbol_icon("shield", &"forge")
			rarity = 0 if amt <= 1 else (1 if amt == 2 else 2)
		&"max_hp":
			var amt := int(opt.get("amount", 6))
			title = "Vitality"
			pros = "+%d Max HP" % amt
			icon = _load_symbol_icon("heart", &"heal")
			rarity = 1
		&"heal":
			var amt := int(opt.get("amount", 14))
			title = "Poultice"
			pros = "+%d HP" % amt
			icon = _load_symbol_icon("potion", &"heal")
			rarity = 0
		&"crit":
			var pct := roundi(float(opt.get("amount", 0.04)) * 100.0)
			title = "Eagle Sigil"
			pros = "+%d%% Crit" % pct
			icon = _load_symbol_icon("diamond", &"upgrade")
			rarity = 1
		&"gold":
			var amt := int(opt.get("amount", 15))
			title = "Gold Cache"
			pros = "+%dG" % amt
			icon = _load_symbol_icon("gold", &"treasure")
			rarity = 1
		&"symbol_weight":
			var sname := String(opt.get("symbol_name", "Reel"))
			var sid := String(opt.get("symbol_id", sname))
			var amt := float(opt.get("amount", 4.0))
			title = "%s Gear" % sname
			pros = "+%.0f %s Wt" % [amt, sname]
			icon = _load_symbol_icon(sid, &"upgrade")
			rarity = 1
		&"item_drop":
			var item := opt.get("item") as ItemData
			if item != null:
				title = item.display_name
				pros = item.format_stat_summary().replace("Use: Heal ", "").replace("Use: ", "")
				if pros.is_empty():
					pros = "%s Gear" % item.get_rarity_name()
				var diff_str := _format_equip_diff_vs_equipped(item)
				if not diff_str.is_empty():
					pros = "%s\n%s" % [pros, diff_str]
				icon = item.icon if item.icon != null else _load_symbol_icon("sword", &"forge")
				rarity = clampi(int(item.rarity), 0, 4)
			else:
				title = "Gear Drop"
				pros = "+1 Item"
				icon = _load_symbol_icon("sword", &"forge")
		&"relic_drop":
			var rel := opt.get("relic") as RelicData
			if rel != null:
				title = rel.display_name
				pros = rel.description
				icon = rel.icon if rel.icon != null else UIDesignSystem.get_ui_icon(&"prism")
				rarity = clampi(int(rel.rarity), 0, 4)
			else:
				title = "Relic"
				pros = "+Passive"
				icon = UIDesignSystem.get_ui_icon(&"prism")
				rarity = 2
		&"symbol_upgrade":
			var sname := String(opt.get("symbol_name", "Symbol"))
			var sid := String(opt.get("symbol_id", sname))
			var hp_cost := int(opt.get("hp_cost", 0))
			title = "%s Lv+" % sname
			pros = "+25% Power"
			if hp_cost > 0:
				cons = "-%d Max HP" % hp_cost
			icon = _load_symbol_icon(sid, &"upgrade")
			rarity = 2
		&"symbol_enchant":
			var sname := String(opt.get("symbol_name", "Reel"))
			var ename := String(opt.get("enchant_name", "Rune"))
			var sid := String(opt.get("symbol_id", sname))
			title = "%s %s" % [ename, sname]
			var p_open := label_text.find("(")
			var p_close := label_text.rfind(")")
			pros = label_text.substr(p_open + 1, p_close - p_open - 1) if (p_open >= 0 and p_close > p_open) else "+Enchant"
			icon = UIDesignSystem.get_ui_icon(&"prism")
			rarity = 3
		&"hero_perk":
			var entry: Dictionary = opt.get("entry", {})
			title = String(entry.get("title", "Class Perk"))
			pros = String(entry.get("desc", "+Perk"))
			icon = UIDesignSystem.get_ui_icon(&"elite")
			rarity = 3
		&"boss_pact":
			var entry: Dictionary = opt.get("entry", {})
			title = String(entry.get("title", "Devil's Pact"))
			var desc := String(entry.get("desc", ""))
			if desc.contains("| Tradeoff:"):
				var parts := desc.split("| Tradeoff:")
				pros = parts[0].strip_edges()
				cons = parts[1].strip_edges().replace("Lose ", "-").replace(" now", "")
			else:
				pros = desc
			icon = UIDesignSystem.get_ui_icon(&"blood_altar")
			rarity = 4
		&"blood_altar":
			var amt := int(opt.get("amount", 3))
			title = "Blood Altar"
			pros = "+%d Atk, -2 Skull" % amt
			cons = "-8 Max HP"
			icon = UIDesignSystem.get_ui_icon(&"blood_altar")
			rarity = 3
		&"luck_diamond":
			title = "Diamond Die"
			pros = "+5 Dia Wt, +1 Luck"
			icon = UIDesignSystem.get_ui_icon(&"prism")
			rarity = 2
		_:
			var p_open := label_text.find("(")
			var p_close := label_text.rfind(")")
			if p_open > 0 and p_close > p_open:
				title = label_text.substr(0, p_open).strip_edges()
				pros = label_text.substr(p_open + 1, p_close - p_open - 1).strip_edges()
			else:
				title = label_text
				pros = ""
			icon = UIDesignSystem.get_ui_icon(&"upgrade")

	return {
		"title": title,
		"pros": pros,
		"cons": cons,
		"icon": icon,
		"rarity": rarity,
	}
