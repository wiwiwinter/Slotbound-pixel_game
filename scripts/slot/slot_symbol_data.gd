class_name SlotSymbolData
extends Resource

enum Category { OFFENSE, DEFENSE, RECOVERY, ECONOMY, ARCANE, ALCHEMY, HAZARD, JACKPOT, WILD }

@export var symbol_id: StringName = &""
@export var display_name: String = ""
@export var category: Category = Category.OFFENSE
@export_range(0.0, 1000.0, 0.1) var base_weight: float = 10.0
@export var payout_tier: int = 1
@export var is_wild: bool = false
@export var is_hazard: bool = false
@export var allows_wild_match: bool = true
@export var icon: Texture2D
@export_multiline var summary: String = ""
