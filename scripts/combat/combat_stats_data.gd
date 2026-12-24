class_name CombatStatsData
extends Resource

@export var unit_id: StringName = &""
@export var display_name: String = "Combatant"
@export_range(1, 9999) var max_hp: int = 50
@export_range(0, 999) var base_attack: int = 7
@export_range(0, 999) var base_defense: int = 5
@export_range(0, 999) var base_heal_power: int = 6
@export_range(0.0, 1.0, 0.01) var crit_chance: float = 0.15
@export_range(1.0, 5.0, 0.05) var crit_multiplier: float = 1.5
@export_range(0, 99) var starting_luck: int = 3
@export var sprite: Texture2D

@export_group("AI Behavior & Boss Phases")
@export var behavior_id: StringName = &"skirmisher"
@export var is_boss: bool = false
@export_range(0.1, 0.9, 0.05) var boss_phase2_hp_ratio: float = 0.50
@export var boss_phase2_title: String = "Phase 2: Unchained Rage!"
@export var boss_phase2_attack_bonus: int = 3
@export var boss_phase2_block_gain: int = 10
@export var boss_phase2_regen_gain: int = 0
@export var boss_phase2_hex_stacks: int = 2
@export var starting_block: int = 0
@export var starting_regen_stacks: int = 0
@export var min_damage_threshold: int = 0
@export var refogs_map_on_death: bool = false
@export var min_floor: int = 1
@export var max_floor: int = 99

@export_group("Loot Table")
@export var gold_bounty_min: int = 11
@export var gold_bounty_max: int = 15
@export var preferred_loot_ids: Array[StringName] = []
@export var preferred_reward_symbol: StringName = &"sword"
@export_range(0.0, 1.0, 0.05) var relic_drop_chance: float = 0.25
