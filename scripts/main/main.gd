extends Control
class_name MainGame

@onready var screen_host: Control = %ScreenHost
@onready var battle_screen: BattleScreen = %BattleScreen


func _ready() -> void:
	# MainGame hosts active screens so future dungeon, shop, and hub phases swap cleanly.
	assert(screen_host != null, "ScreenHost container must exist in main.tscn")
	assert(battle_screen != null, "BattleScreen prototype must exist in main.tscn")
