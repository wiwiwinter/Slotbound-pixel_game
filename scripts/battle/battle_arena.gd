extends PanelContainer
class_name BattleArena

enum ViewState { LOADING, READY, EMPTY, ERROR }

@onready var parchment_frame: PanelContainer = %ParchmentFrame
@onready var crest_panel: PanelContainer = %CrestPanel
@onready var encounter_label: Label = %EncounterLabel
@onready var player_name_label: Label = %PlayerNameLabel
@onready var player_hp_bar: ProgressBar = %PlayerHpBar
@onready var player_hp_text: Label = %PlayerHpText
@onready var player_sprite: TextureRect = %PlayerSprite
@onready var enemy_name_label: Label = %EnemyNameLabel
@onready var enemy_hp_bar: ProgressBar = %EnemyHpBar
@onready var enemy_hp_text: Label = %EnemyHpText
@onready var enemy_sprite: TextureRect = %EnemySprite
@onready var enemy_intent_panel: PanelContainer = %EnemyIntentPanel
@onready var enemy_intent_label: Label = %EnemyIntentLabel
@onready var stage_layer: Control = %StageLayer
@onready var state_overlay: PanelContainer = %ArenaStateOverlay
@onready var state_overlay_label: Label = %ArenaStateLabel

var current_state: ViewState = ViewState.READY
var _feedback_tween: Tween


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
	encounter_label.text = "Turn 1: Spin to engage"
	player_name_label.text = "Ironclad"
	player_hp_bar.max_value = 50
	player_hp_bar.value = 50
	player_hp_text.text = "50/50"

	enemy_name_label.text = "Dune Raider"
	enemy_hp_bar.max_value = 44
	enemy_hp_bar.value = 44
	enemy_hp_text.text = "44/44"
	enemy_intent_label.text = "Next: Strike 7"


func bind_combatants(player: CombatantState, enemy: CombatantState) -> void:
	if player != null:
		player_name_label.text = player.display_name
		if player.stats != null and player.stats.sprite != null:
			player_sprite.texture = player.stats.sprite
	if enemy != null:
		enemy_name_label.text = enemy.display_name
		if enemy.stats != null and enemy.stats.sprite != null:
			enemy_sprite.texture = enemy.stats.sprite
	enemy_sprite.flip_h = true
	player_sprite.modulate = Color.WHITE
	enemy_sprite.modulate = Color.WHITE
	refresh_vitals(player, enemy)


func bind_non_combat_event(encounter: EncounterNodeData, player: CombatantState) -> void:
	if player != null:
		player_name_label.text = player.display_name
		refresh_vitals(player, null)
	if encounter != null:
		enemy_name_label.text = encounter.title
		enemy_hp_bar.max_value = 1
		enemy_hp_bar.value = 1
		enemy_hp_text.text = encounter.get_type_tag()
		enemy_intent_label.text = encounter.get_type_tag()
		if encounter.event_sprite != null:
			enemy_sprite.texture = encounter.event_sprite
		enemy_sprite.flip_h = false
		encounter_label.text = "Stage %d/%d: %s" % [
			encounter.stage_index,
			encounter.total_stages,
			encounter.title,
		]
	player_sprite.modulate = Color.WHITE
	enemy_sprite.modulate = Color.WHITE


func refresh_vitals(player: CombatantState, enemy: CombatantState) -> void:
	if player != null:
		player_hp_bar.max_value = player.max_hp
		player_hp_bar.value = player.current_hp
		if player.block > 0:
			player_hp_text.text = "%d/%d +%dB" % [player.current_hp, player.max_hp, player.block]
		else:
			player_hp_text.text = "%d/%d" % [player.current_hp, player.max_hp]

	if enemy != null:
		enemy_hp_bar.max_value = enemy.max_hp
		enemy_hp_bar.value = enemy.current_hp
		if enemy.block > 0:
			enemy_hp_text.text = "%d/%d +%dB" % [enemy.current_hp, enemy.max_hp, enemy.block]
		else:
			enemy_hp_text.text = "%d/%d" % [enemy.current_hp, enemy.max_hp]


func set_enemy_intent_text(intent_text: String) -> void:
	enemy_intent_label.text = intent_text


func set_combat_banner(banner_text: String) -> void:
	encounter_label.text = banner_text


func play_exchange_feedback(player_report: CombatActionReport, enemy_report: CombatActionReport) -> void:
	if _feedback_tween != null and _feedback_tween.is_valid():
		_feedback_tween.kill()
	player_sprite.modulate = Color.WHITE
	enemy_sprite.modulate = Color.WHITE

	if not is_inside_tree():
		return

	var has_enemy_hit := player_report != null and player_report.enemy_hp_lost > 0
	var has_player_heal := player_report != null and player_report.player_healed > 0
	var has_player_hit := (
		(player_report != null and player_report.player_self_damage > 0)
		or (enemy_report != null and enemy_report.player_hp_lost > 0)
	)

	if not has_enemy_hit and not has_player_heal and not has_player_hit:
		return

	_feedback_tween = create_tween()
	if has_enemy_hit:
		enemy_sprite.modulate = Color(1.0, 0.55, 0.55, 1.0)
		_feedback_tween.tween_property(enemy_sprite, "modulate", Color.WHITE, 0.16)
	if has_player_hit:
		player_sprite.modulate = Color(1.0, 0.55, 0.55, 1.0)
		_feedback_tween.parallel().tween_property(player_sprite, "modulate", Color.WHITE, 0.16)
	elif has_player_heal:
		player_sprite.modulate = Color(0.68, 1.0, 0.75, 1.0)
		_feedback_tween.parallel().tween_property(player_sprite, "modulate", Color.WHITE, 0.16)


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
