extends PanelContainer
class_name BattleArena

enum ViewState { LOADING, READY, EMPTY, ERROR }

@onready var parchment_frame: PanelContainer = %ParchmentFrame
@onready var crest_panel: PanelContainer = %CrestPanel
@onready var encounter_label: Label = %EncounterLabel
@onready var player_name_label: Label = %PlayerNameLabel
@onready var player_hp_bar: ProgressBar = %PlayerHpBar
@onready var player_hp_text: Label = %PlayerHpText
@onready var enemy_name_label: Label = %EnemyNameLabel
@onready var enemy_hp_bar: ProgressBar = %EnemyHpBar
@onready var enemy_hp_text: Label = %EnemyHpText
@onready var enemy_intent_panel: PanelContainer = %EnemyIntentPanel
@onready var enemy_intent_label: Label = %EnemyIntentLabel
@onready var stage_layer: Control = %StageLayer
@onready var state_overlay: PanelContainer = %ArenaStateOverlay
@onready var state_overlay_label: Label = %ArenaStateLabel

var current_state: ViewState = ViewState.READY


func _ready() -> void:
	_apply_styles()
	configure_placeholder_combatants()
	set_view_state(ViewState.READY)


func _apply_styles() -> void:
	add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.PARCHMENT_LIGHT, UIPalette.BORDER_IRON_DARK, 2, 0, 4, 4)
	)
	parchment_frame.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.PARCHMENT_SHADOW, UIPalette.BORDER_IRON_DARK, 2, 0, 0, 0)
	)
	crest_panel.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.BORDER_IRON_DARK, 2, 0, 8, 2)
	)
	enemy_intent_panel.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.BORDER_IRON_DARK, 1, 0, 4, 2)
	)
	state_overlay.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.BORDER_IRON_LIGHT, 2, 0, 10, 8)
	)

	var player_fill := UIPalette.make_pixel_box(Color("#3C9E56"), UIPalette.BORDER_IRON_DARK, 1, 0, 0, 0)
	player_hp_bar.add_theme_stylebox_override("fill", player_fill)


func configure_placeholder_combatants() -> void:
	encounter_label.text = "Stage 1 (Prototype)"
	player_name_label.text = "Ironclad"
	player_hp_bar.max_value = 50
	player_hp_bar.value = 50
	player_hp_text.text = "50/50"

	enemy_name_label.text = "Dune Raider"
	enemy_hp_bar.max_value = 35
	enemy_hp_bar.value = 35
	enemy_hp_text.text = "35/35"
	enemy_intent_label.text = "Atk 6 (Phase 3)"


func set_view_state(state: ViewState, message: String = "") -> void:
	current_state = state
	stage_layer.visible = state == ViewState.READY
	state_overlay.visible = state != ViewState.READY
	match state:
		ViewState.LOADING:
			state_overlay_label.text = message if not message.is_empty() else "Preparing battlefield..."
		ViewState.EMPTY:
			state_overlay_label.text = message if not message.is_empty() else "No enemy encounter loaded. Select a stage in Phase 4."
		ViewState.ERROR:
			state_overlay_label.text = message if not message.is_empty() else "Arena sprites failed to load. Check assets/sprites/."
