class_name CombatActionReport
extends RefCounted

var damage_to_enemy: int = 0
var enemy_blocked: int = 0
var enemy_hp_lost: int = 0
var was_critical_hit: bool = false

var player_healed: int = 0
var player_block_gained: int = 0
var player_gold_gained: int = 0
var player_self_damage: int = 0

var enemy_damage_to_player: int = 0
var player_blocked: int = 0
var player_hp_lost: int = 0
var enemy_was_crit: bool = false
var enemy_block_gained: int = 0

var jackpot_name: String = ""
var bonus_holds_restored: int = 0
var lock_reel_index: int = -1
var lock_reel_spins: int = 0
var corrupt_cell_kind: StringName = &""
var corrupt_cell_turns: int = 0
var thorns_damage_to_enemy: int = 0

var combat_log_line: String = ""
var breakdown: PackedStringArray = []
var sfx_cue: StringName = &""
var reaction_callout: String = ""
var is_aoe_hit: bool = false
var overkill_splash_damage: int = 0
var sabotage_kind: StringName = &""
var companion_callout: String = ""
