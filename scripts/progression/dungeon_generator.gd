class_name DungeonGenerator
extends RefCounted

const NORMAL_ENEMY_PATHS := [
	"res://resources/combat/enemy_dune_raider.tres",
	"res://resources/combat/enemy_ash_cultist.tres",
	"res://resources/combat/enemy_canyon_stalker.tres",
	"res://resources/combat/enemy_venom_scorpion.tres",
	"res://resources/combat/enemy_crypt_boneguard.tres",
	"res://resources/combat/enemy_chain_jailer.tres",
	"res://resources/combat/enemy_gilded_mimic.tres",
	"res://resources/combat/enemy_vault_thief.tres",
	"res://resources/combat/enemy_iron_locksmith.tres",
	"res://resources/combat/enemy_hazard_mage.tres",
	"res://resources/combat/enemy_armored_sentinel.tres",
	"res://resources/combat/enemy_dread_harvester.tres",
]

const ELITE_ENEMY_PATHS := [
	"res://resources/combat/enemy_iron_executioner.tres",
	"res://resources/combat/enemy_gilded_reaver.tres",
	"res://resources/combat/enemy_hexweaver_archon.tres",
	"res://resources/combat/enemy_void_croupier.tres",
	"res://resources/combat/enemy_fog_hunter.tres",
	"res://resources/combat/enemy_abyssal_juggernaut.tres",
]

const BOSS_ENEMY_PATHS := [
	"res://resources/combat/enemy_skullvault_warden.tres",
	"res://resources/combat/enemy_gilded_automaton.tres",
	"res://resources/combat/enemy_croupier_lich.tres",
	"res://resources/combat/enemy_arch_croupier.tres",
	"res://resources/combat/enemy_slotbound_sovereign.tres",
]

const EVENT_SPRITE_PATHS := {
	EncounterNodeData.EncounterType.TREASURE: "res://assets/sprites/events/event_treasure.png",
	EncounterNodeData.EncounterType.MERCHANT: "res://assets/sprites/events/event_merchant.png",
	EncounterNodeData.EncounterType.REST: "res://assets/sprites/events/event_rest.png",
	EncounterNodeData.EncounterType.MYSTERY: "res://assets/sprites/events/event_bone_dealer.png",
}

const MYSTERY_EVENT_SPRITE_PATHS := {
	&"bone_dealer": "res://assets/sprites/events/event_bone_dealer.png",
	&"devils_roulette": "res://assets/sprites/events/event_devils_roulette.png",
	&"alchemist_cauldron": "res://assets/sprites/events/event_alchemist_cauldron.png",
	&"gilded_beggar": "res://assets/sprites/events/event_gilded_beggar.png",
	&"rune_forge": "res://assets/sprites/events/event_rune_forge.png",
	&"clockwork_smith": "res://assets/sprites/events/event_clockwork_smith.png",
	&"cursed_shrine": "res://assets/sprites/events/event_cursed_shrine.png",
	&"cartographer": "res://assets/sprites/events/event_cartographer.png",
	&"hidden_vault": "res://assets/sprites/events/event_hidden_vault.png",
	&"side_relic_sanctum": "res://assets/sprites/events/event_treasure.png",
}

var _normal_pool: Array[CombatStatsData] = []
var _elite_pool: Array[CombatStatsData] = []
var _boss_pool: Array[CombatStatsData] = []
var _event_sprites: Dictionary = {}


func _init() -> void:
	_load_pools()


func _load_pools() -> void:
	for p in NORMAL_ENEMY_PATHS:
		var res := load(p) as CombatStatsData
		if res != null:
			_normal_pool.append(res)
	for p in ELITE_ENEMY_PATHS:
		var res := load(p) as CombatStatsData
		if res != null:
			_elite_pool.append(res)
	for p in BOSS_ENEMY_PATHS:
		var res := load(p) as CombatStatsData
		if res != null:
			_boss_pool.append(res)
	for et in EVENT_SPRITE_PATHS.keys():
		var tex := load(EVENT_SPRITE_PATHS[et]) as Texture2D
		if tex != null:
			_event_sprites[et] = tex


func get_mystery_event_sprite(variant: StringName) -> Texture2D:
	var path: String = String(MYSTERY_EVENT_SPRITE_PATHS.get(variant, ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex != null:
			return tex
	return _event_sprites.get(EncounterNodeData.EncounterType.MYSTERY) as Texture2D


static func compute_difficulty_multiplier(floor_num: int, stage_idx: int) -> float:
	var f := maxi(1, floor_num)
	var floor_factor := (
		1.0 + float(f - 1) * 0.35
		if f <= 3
		else 1.70 + float(f - 3) * 0.22
	)
	var stage_factor := 1.0 + float(maxi(0, stage_idx - 1)) * 0.06
	return floor_factor * stage_factor


func create_opening_encounter(
	floor_num: int,
	total_stages: int,
	rng: RandomNumberGenerator,
	use_default_vanguard: bool = false
) -> EncounterNodeData:
	if use_default_vanguard and not _normal_pool.is_empty():
		return build_encounter_of_type(
			EncounterNodeData.EncounterType.NORMAL, floor_num, 1, total_stages, rng, 0
		)
	return build_encounter_of_type(
		EncounterNodeData.EncounterType.NORMAL, floor_num, 1, total_stages, rng
	)


func generate_stage_choices(
	floor_num: int,
	stage_idx: int,
	total_stages: int,
	rng: RandomNumberGenerator,
	choice_count: int = 2
) -> Array[EncounterNodeData]:
	var choices: Array[EncounterNodeData] = []

	# Opening stage of a new floor offers distinct Normal vanguard enemies.
	if stage_idx <= 1 and not _normal_pool.is_empty():
		var f_normals := filter_pool_for_floor(_normal_pool, floor_num)
		var first_idx := rng.randi_range(0, f_normals.size() - 1)
		choices.append(
			build_encounter_of_type(
				EncounterNodeData.EncounterType.NORMAL, floor_num, 1, total_stages, rng, first_idx
			)
		)
		if choice_count > 1 and f_normals.size() > 1:
			var second_idx := (first_idx + 1) % f_normals.size()
			choices.append(
				build_encounter_of_type(
					EncounterNodeData.EncounterType.NORMAL, floor_num, 1, total_stages, rng, second_idx
				)
			)
		return choices

	# Final stage of every floor is always the Boss encounter.
	if stage_idx >= total_stages:
		choices.append(
			build_encounter_of_type(
				EncounterNodeData.EncounterType.BOSS, floor_num, stage_idx, total_stages, rng
			)
		)
		return choices

	# Pre-boss stage guarantees a recovery/prep option alongside a high-reward option.
	if stage_idx == total_stages - 1:
		var prep_type := (
			EncounterNodeData.EncounterType.REST
			if rng.randf() < 0.6
			else EncounterNodeData.EncounterType.MERCHANT
		)
		var risk_type := (
			EncounterNodeData.EncounterType.ELITE
			if rng.randf() < 0.55
			else EncounterNodeData.EncounterType.TREASURE
		)
		choices.append(build_encounter_of_type(prep_type, floor_num, stage_idx, total_stages, rng))
		if choice_count > 1:
			choices.append(build_encounter_of_type(risk_type, floor_num, stage_idx, total_stages, rng))
		return choices

	var picked_types: Array[int] = []
	var desired := maxi(1, choice_count)
	for _i in range(desired):
		var et := _roll_weighted_type(stage_idx, picked_types, rng)
		picked_types.append(et)
		choices.append(build_encounter_of_type(et, floor_num, stage_idx, total_stages, rng))

	return choices


func _roll_weighted_type(
	stage_idx: int,
	excluded_types: Array[int],
	rng: RandomNumberGenerator
) -> EncounterNodeData.EncounterType:
	var weights := [
		{"type": EncounterNodeData.EncounterType.NORMAL, "w": 38.0},
		{"type": EncounterNodeData.EncounterType.ELITE, "w": 18.0 if stage_idx >= 3 else 0.0},
		{"type": EncounterNodeData.EncounterType.TREASURE, "w": 15.0},
		{"type": EncounterNodeData.EncounterType.MERCHANT, "w": 14.0},
		{"type": EncounterNodeData.EncounterType.REST, "w": 14.0},
		{"type": EncounterNodeData.EncounterType.MYSTERY, "w": 12.0 if stage_idx >= 2 else 0.0},
	]

	var total := 0.0
	for entry in weights:
		if not excluded_types.has(entry["type"]):
			total += float(entry["w"])

	if total <= 0.0:
		return EncounterNodeData.EncounterType.NORMAL

	var roll := rng.randf_range(0.0, total)
	var acc := 0.0
	for entry in weights:
		var w := float(entry["w"])
		if w <= 0.0 or excluded_types.has(entry["type"]):
			continue
		acc += w
		if roll <= acc:
			return entry["type"]

	return EncounterNodeData.EncounterType.NORMAL


func build_encounter_of_type(
	enc_type: EncounterNodeData.EncounterType,
	floor_num: int,
	stage_idx: int,
	total_stages: int,
	rng: RandomNumberGenerator,
	fixed_pool_index: int = -1
) -> EncounterNodeData:
	var node := EncounterNodeData.new()
	node.floor_number = maxi(1, floor_num)
	node.stage_index = maxi(1, stage_idx)
	node.total_stages = maxi(2, total_stages)
	node.encounter_type = enc_type
	node.difficulty_scale = compute_difficulty_multiplier(node.floor_number, node.stage_index)

	match enc_type:
		EncounterNodeData.EncounterType.NORMAL:
			var base := _pick_from_pool(filter_pool_for_floor(_normal_pool, node.floor_number), rng, fixed_pool_index)
			node.enemy_stats = _scale_enemy_stats(base, node.difficulty_scale)
			node.title = node.enemy_stats.display_name
			node.subtitle = "Normal Skirmish"
			var raw_g := rng.randi_range(base.gold_bounty_min, maxi(base.gold_bounty_min, base.gold_bounty_max))
			node.gold_reward = roundi(float(raw_g) * (1.0 + float(node.floor_number - 1) * 0.25))
		EncounterNodeData.EncounterType.ELITE:
			var base := _pick_from_pool(filter_pool_for_floor(_elite_pool, node.floor_number), rng, fixed_pool_index)
			node.enemy_stats = _scale_enemy_stats(base, node.difficulty_scale)
			node.title = node.enemy_stats.display_name
			node.subtitle = "Elite Champion"
			var raw_g := rng.randi_range(base.gold_bounty_min, maxi(base.gold_bounty_min, base.gold_bounty_max))
			node.gold_reward = roundi(float(raw_g) * (1.0 + float(node.floor_number - 1) * 0.25))
		EncounterNodeData.EncounterType.BOSS:
			var boss_scale := 1.0 + float(maxi(0, node.floor_number - 1)) * 0.40 + float(maxi(0, node.floor_number - 2)) * 0.12
			node.difficulty_scale = boss_scale
			var boss_idx := fixed_pool_index
			if boss_idx < 0 and not _boss_pool.is_empty():
				boss_idx = (node.floor_number - 1) % _boss_pool.size()
			var base := _pick_from_pool(_boss_pool, rng, boss_idx)
			node.enemy_stats = _scale_enemy_stats(base, boss_scale)
			node.title = node.enemy_stats.display_name
			node.subtitle = "Floor %d Boss" % node.floor_number
			var raw_g := rng.randi_range(base.gold_bounty_min, maxi(base.gold_bounty_min, base.gold_bounty_max))
			node.gold_reward = roundi(float(raw_g) * (1.0 + float(node.floor_number - 1) * 0.30))
		EncounterNodeData.EncounterType.TREASURE:
			node.title = "Gilded Reliquary"
			node.subtitle = "Claim coins, vitality, or reel luck"
			node.gold_reward = 0
			node.event_sprite = _event_sprites.get(enc_type)
		EncounterNodeData.EncounterType.MERCHANT:
			node.title = "Wandering Broker"
			node.subtitle = "Trade Gold for supplies and upgrades"
			node.gold_reward = 0
			node.event_sprite = _event_sprites.get(enc_type)
		EncounterNodeData.EncounterType.REST:
			node.title = "Sanctuary Brazier"
			node.subtitle = "Recover HP or temper your gear"
			node.gold_reward = 0
			node.event_sprite = _event_sprites.get(enc_type)
		EncounterNodeData.EncounterType.MYSTERY:
			var variants := EncounterNodeData.MYSTERY_VARIANTS
			node.event_variant = variants[rng.randi_range(0, variants.size() - 1)]
			var v_info: Dictionary = EncounterNodeData.MYSTERY_VARIANT_INFO[node.event_variant]
			node.title = String(v_info["title"])
			node.subtitle = String(v_info["subtitle"])
			node.gold_reward = 0
			node.event_sprite = get_mystery_event_sprite(node.event_variant)

	return node


func filter_pool_for_floor(pool: Array[CombatStatsData], floor_num: int) -> Array[CombatStatsData]:
	var f := maxi(1, floor_num)
	var out: Array[CombatStatsData] = []
	for e in pool:
		if e != null and f >= e.min_floor and f <= e.max_floor:
			out.append(e)
	return out if not out.is_empty() else pool


func _pick_from_pool(
	pool: Array[CombatStatsData],
	rng: RandomNumberGenerator,
	fixed_idx: int = -1
) -> CombatStatsData:
	if pool.is_empty():
		return CombatStatsData.new()
	if fixed_idx >= 0 and fixed_idx < pool.size():
		return pool[fixed_idx]
	return pool[rng.randi_range(0, pool.size() - 1)]


func find_enemy_by_unit_id(unit_id: String) -> CombatStatsData:
	if unit_id.is_empty():
		return null
	var target := StringName(unit_id)
	for pool in [_normal_pool, _elite_pool, _boss_pool]:
		for e in pool:
			if e != null and e.unit_id == target:
				return e
	return null


func _scale_enemy_stats(base_stats: CombatStatsData, mult: float) -> CombatStatsData:
	var copy := base_stats.duplicate() as CombatStatsData
	copy.max_hp = maxi(1, roundi(float(base_stats.max_hp) * mult))
	copy.base_attack = maxi(1, roundi(float(base_stats.base_attack) * mult))
	copy.base_defense = maxi(0, roundi(float(base_stats.base_defense) * mult))
	return copy
