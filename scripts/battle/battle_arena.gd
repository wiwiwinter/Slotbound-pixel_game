extends PanelContainer
class_name BattleArena

enum ViewState { LOADING, READY, EMPTY, ERROR }

const SWORD_SLASH_SCENE: PackedScene = preload("res://scenes/effects/sword_slash_effect.tscn")
const LIGHTNING_STRIKE_SCENE: PackedScene = preload("res://scenes/effects/lightning_strike_effect.tscn")
const CRITICAL_HIT_SCENE: PackedScene = preload("res://scenes/effects/critical_hit_effect.tscn")
const HEALING_EFFECT_SCENE: PackedScene = preload("res://scenes/effects/healing_effect.tscn")
const JACKPOT_EFFECT_SCENE: PackedScene = preload("res://scenes/effects/jackpot_effect.tscn")
const DAMAGE_NUMBER_SCENE: PackedScene = preload("res://scenes/effects/damage_number.tscn")

const PLAYER_ACCENT := Color("#3C9E56")
const SPRITE_SCALE := 2

@onready var parchment_frame: PanelContainer = %ParchmentFrame
@onready var crest_panel: PanelContainer = %CrestPanel
@onready var encounter_label: Label = %EncounterLabel
@onready var player_hud_card: PanelContainer = %PlayerHudCard
@onready var player_name_label: Label = %PlayerNameLabel
@onready var player_sprite_slot: Control = %PlayerSpriteSlot
@onready var player_sprite: TextureRect = %PlayerSprite
@onready var enemy_hud_card: PanelContainer = %EnemyHudCard
@onready var enemy_name_label: Label = %EnemyNameLabel
@onready var enemy_hp_bar: ProgressBar = %EnemyHpBar
@onready var enemy_hp_text: Label = %EnemyHpText
@onready var enemy_status_label: Label = %EnemyStatusLabel
@onready var enemy_sprite_slot: Control = %EnemySpriteSlot
@onready var enemy_sprite: TextureRect = %EnemySprite
@onready var enemy_intent_panel: PanelContainer = %EnemyIntentPanel
@onready var enemy_intent_label: Label = %EnemyIntentLabel
@onready var stage_layer: Control = %StageLayer
@onready var vfx_layer: Control = %VfxLayer
@onready var combat_summary_panel: PanelContainer = %CombatSummaryPanel
@onready var combat_summary_label: Label = %CombatSummaryLabel
@onready var state_overlay: PanelContainer = %ArenaStateOverlay
@onready var state_overlay_label: Label = %ArenaStateLabel

var current_state: ViewState = ViewState.READY
var reduced_screen_shake: bool = false
var animation_speed_scale: float = 1.0

var _intro_tween: Tween
var _feedback_tween: Tween
var _phase_tween: Tween
var _shake_tween: Tween
var _summary_tween: Tween
var _boss_phase2_styled: bool = false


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
	player_hud_card.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, PLAYER_ACCENT, 2, 0, 5, 1)
	)
	player_name_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	_set_enemy_card_boss_style(false)
	enemy_intent_panel.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.BORDER_IRON_DARK, 1, 0, 4, 2)
	)
	combat_summary_panel.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.FOCUS_GOLD, 2, 0, 8, 3)
	)
	combat_summary_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	state_overlay.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.BORDER_IRON_LIGHT, 2, 0, 10, 8)
	)
	enemy_status_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)


func _fit_sprite(sprite: TextureRect, slot: Control) -> void:
	# Exact 2x integer scale keeps every art pixel the same size on screen.
	if sprite.texture == null:
		return
	var px := Vector2(sprite.texture.get_size()) * SPRITE_SCALE
	slot.custom_minimum_size = px
	sprite.size = px
	sprite.pivot_offset = px * 0.5


func _set_enemy_card_boss_style(is_phase2: bool) -> void:
	_boss_phase2_styled = is_phase2
	var border_col := UIPalette.FOCUS_GOLD if is_phase2 else UIPalette.ACCENT_CRIMSON
	enemy_hud_card.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, border_col, 2, 0, 5, 2)
	)
	enemy_name_label.add_theme_color_override(
		"font_color",
		UIPalette.TEXT_GOLD if is_phase2 else UIPalette.TEXT_HP
	)


func configure_placeholder_combatants() -> void:
	encounter_label.text = "Turn 1: Spin to engage"
	player_name_label.text = "YOU: Ironclad"

	enemy_name_label.text = "Dune Raider"
	enemy_hp_bar.max_value = 44
	enemy_hp_bar.value = 44
	enemy_hp_text.text = "44/44"
	enemy_status_label.text = ""
	enemy_status_label.visible = false
	enemy_intent_label.text = "Next: Strike 7"


func bind_combatants(player: CombatantState, enemy: CombatantState) -> void:
	_kill_arena_tweens()
	_reset_sprite_transforms(false)
	_clear_active_vfx()
	if player != null:
		player_name_label.text = "YOU: %s" % player.display_name
		if player.stats != null and player.stats.sprite != null:
			player_sprite.texture = player.stats.sprite
	if enemy != null:
		enemy_name_label.text = enemy.display_name
		if enemy.stats != null and enemy.stats.sprite != null:
			enemy_sprite.texture = enemy.stats.sprite
	enemy_sprite.flip_h = true
	_fit_sprite(player_sprite, player_sprite_slot)
	_fit_sprite(enemy_sprite, enemy_sprite_slot)
	refresh_vitals(player, enemy)
	play_enemy_intro_animation()


func bind_non_combat_event(encounter: EncounterNodeData, player: CombatantState) -> void:
	_kill_arena_tweens()
	_reset_sprite_transforms(false)
	_clear_active_vfx()
	_set_enemy_card_boss_style(false)
	enemy_status_label.text = ""
	enemy_status_label.visible = false
	if player != null:
		player_name_label.text = "YOU: %s" % player.display_name
	if encounter != null:
		enemy_name_label.text = encounter.title
		enemy_hp_bar.max_value = 1
		enemy_hp_bar.value = 1
		enemy_hp_text.text = encounter.get_type_tag()
		enemy_intent_label.text = encounter.get_type_tag()
		if encounter.event_sprite != null:
			enemy_sprite.texture = encounter.event_sprite
		enemy_sprite.flip_h = false
		_fit_sprite(enemy_sprite, enemy_sprite_slot)
		encounter_label.text = "Stage %d/%d: %s" % [
			encounter.stage_index,
			encounter.total_stages,
			encounter.title,
		]


func refresh_vitals(_player: CombatantState, enemy: CombatantState) -> void:
	if enemy != null:
		enemy_hp_bar.max_value = enemy.max_hp
		enemy_hp_bar.value = enemy.current_hp
		if enemy.block > 0:
			enemy_hp_text.text = "%d/%d +%dB" % [enemy.current_hp, enemy.max_hp, enemy.block]
		else:
			enemy_hp_text.text = "%d/%d" % [enemy.current_hp, enemy.max_hp]

		var is_p2 := enemy.boss_phase >= 2
		if is_p2 != _boss_phase2_styled:
			_set_enemy_card_boss_style(is_p2)
		enemy_name_label.text = ("%s [P2]" % enemy.display_name) if is_p2 else enemy.display_name

		var e_badges := enemy.format_status_badges()
		enemy_status_label.text = e_badges
		enemy_status_label.visible = not e_badges.is_empty()


func set_enemy_intent_text(intent_text: String) -> void:
	enemy_intent_label.text = intent_text


func set_combat_banner(banner_text: String) -> void:
	encounter_label.text = banner_text


func play_enemy_intro_animation() -> void:
	if not is_inside_tree():
		return
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	enemy_sprite.position = Vector2(14.0, 0.0)
	enemy_sprite.modulate = Color(1.0, 1.0, 1.0, 0.35)
	_intro_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_property(enemy_sprite, "position", Vector2.ZERO, 0.16)
	_intro_tween.parallel().tween_property(enemy_sprite, "modulate", Color.WHITE, 0.16)


func play_boss_phase_transition(phase_title: String) -> void:
	_set_enemy_card_boss_style(true)
	if not phase_title.is_empty():
		encounter_label.text = phase_title
	if not is_inside_tree():
		return
	if _phase_tween != null and _phase_tween.is_valid():
		_phase_tween.kill()
	play_screen_shake(4.0, 0.24)
	spawn_damage_number("PHASE 2!", true, DamageNumber.Style.CRITICAL, 0)
	enemy_sprite.scale = Vector2(1.22, 1.22)
	enemy_sprite.modulate = Color(1.0, 0.82, 0.38, 1.0)
	enemy_sprite.position = Vector2(-4.0, 0.0)
	_phase_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_phase_tween.tween_property(enemy_sprite, "position", Vector2(4.0, 0.0), 0.08)
	_phase_tween.tween_property(enemy_sprite, "position", Vector2.ZERO, 0.10)
	_phase_tween.parallel().tween_property(enemy_sprite, "scale", Vector2.ONE, 0.22)
	_phase_tween.parallel().tween_property(enemy_sprite, "modulate", Color.WHITE, 0.22)


func _get_combatant_vfx_center(is_enemy: bool) -> Vector2:
	var target_sprite := enemy_sprite if is_enemy else player_sprite
	if vfx_layer == null or target_sprite == null:
		return Vector2(240.0 if is_enemy else 90.0, 110.0)
	var vfx_origin := vfx_layer.get_global_rect().position
	var sprite_rect := target_sprite.get_global_rect()
	return (sprite_rect.position - vfx_origin) + sprite_rect.size * 0.5


func spawn_damage_number(
	label_text: String,
	on_enemy: bool,
	style: DamageNumber.Style = DamageNumber.Style.NORMAL,
	lane_index: int = 0
) -> DamageNumber:
	if vfx_layer == null or not is_inside_tree():
		return null
	var num := DAMAGE_NUMBER_SCENE.instantiate() as DamageNumber
	vfx_layer.add_child(num)
	var center := _get_combatant_vfx_center(on_enemy)
	num.launch(label_text, Vector2(center.x, center.y - 16.0), style, lane_index)
	return num


func _dur(base_sec: float) -> float:
	return base_sec / clampf(animation_speed_scale, 0.5, 3.0)


func spawn_sword_slash(is_crit: bool = false) -> SwordSlashEffect:
	if vfx_layer == null or not is_inside_tree():
		return null
	var slash := SWORD_SLASH_SCENE.instantiate() as SwordSlashEffect
	vfx_layer.add_child(slash)
	var start_pos := _get_combatant_vfx_center(false) + Vector2(20.0, -4.0)
	var end_pos := _get_combatant_vfx_center(true) + Vector2(-4.0, 0.0)
	slash.play_slash(start_pos, end_pos, is_crit)
	return slash


func spawn_lightning_strike(is_high_power: bool = false) -> LightningStrikeEffect:
	if vfx_layer == null or not is_inside_tree():
		return null
	var bolt := LIGHTNING_STRIKE_SCENE.instantiate() as LightningStrikeEffect
	vfx_layer.add_child(bolt)
	var start_pos := _get_combatant_vfx_center(false) + Vector2(14.0, -10.0)
	var end_pos := _get_combatant_vfx_center(true)
	bolt.play_strike(start_pos, end_pos, is_high_power)
	return bolt


func spawn_critical_hit() -> CriticalHitEffect:
	if vfx_layer == null or not is_inside_tree():
		return null
	var crit_fx := CRITICAL_HIT_SCENE.instantiate() as CriticalHitEffect
	vfx_layer.add_child(crit_fx)
	crit_fx.play_crit(_get_combatant_vfx_center(true) + Vector2(0.0, -8.0))
	return crit_fx


func spawn_healing_aura() -> HealingEffect:
	if vfx_layer == null or not is_inside_tree():
		return null
	var fx := HEALING_EFFECT_SCENE.instantiate() as HealingEffect
	vfx_layer.add_child(fx)
	fx.play_heal(_get_combatant_vfx_center(false))
	return fx


func spawn_shield_aura() -> HealingEffect:
	if vfx_layer == null or not is_inside_tree():
		return null
	var fx := HEALING_EFFECT_SCENE.instantiate() as HealingEffect
	vfx_layer.add_child(fx)
	fx.play_shield(_get_combatant_vfx_center(false))
	return fx


func spawn_jackpot_celebration(_title: String = "JACKPOT!") -> JackpotEffect:
	if vfx_layer == null or not is_inside_tree():
		return null
	var fx := JACKPOT_EFFECT_SCENE.instantiate() as JackpotEffect
	vfx_layer.add_child(fx)
	var mid := (_get_combatant_vfx_center(false) + _get_combatant_vfx_center(true)) * 0.5
	fx.play_jackpot(Vector2(mid.x, mid.y - 26.0), "JACKPOT!")
	return fx


func spawn_coin_burst() -> JackpotEffect:
	if vfx_layer == null or not is_inside_tree():
		return null
	var fx := JACKPOT_EFFECT_SCENE.instantiate() as JackpotEffect
	vfx_layer.add_child(fx)
	fx.play_coin_burst(_get_combatant_vfx_center(false) + Vector2(10.0, -12.0))
	return fx


func play_screen_shake(strength_px: float = 3.0, duration: float = 0.16) -> void:
	if reduced_screen_shake or not is_inside_tree() or stage_layer == null:
		return
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	stage_layer.position = Vector2.ZERO
	var step := maxf(0.025, duration / 5.0)
	_shake_tween = create_tween()
	_shake_tween.tween_property(stage_layer, "position", Vector2(-strength_px, strength_px * 0.4), step)
	_shake_tween.tween_property(stage_layer, "position", Vector2(strength_px, -strength_px * 0.4), step)
	_shake_tween.tween_property(stage_layer, "position", Vector2(-strength_px * 0.6, 0.0), step)
	_shake_tween.tween_property(stage_layer, "position", Vector2(strength_px * 0.4, 0.0), step)
	_shake_tween.tween_property(stage_layer, "position", Vector2.ZERO, step)


func show_combat_summary(spin_result: SlotSpinResult, player_report: CombatActionReport) -> void:
	if combat_summary_panel == null or combat_summary_label == null or not is_inside_tree():
		return
	if player_report == null:
		return

	var line1 := ""
	if spin_result != null and spin_result.payline.size() == 3:
		var names: PackedStringArray = []
		for sym in spin_result.payline:
			names.append(sym.display_name.to_upper() if sym != null else "?")
		line1 = " + ".join(names)

	var line2 := ""
	if not player_report.jackpot_name.is_empty():
		line2 = "%s  (%d DAMAGE)" % [player_report.jackpot_name.to_upper(), player_report.damage_to_enemy]
	elif player_report.was_critical_hit and player_report.damage_to_enemy > 0:
		line2 = "CRITICAL!  %d DAMAGE" % player_report.damage_to_enemy
	elif player_report.damage_to_enemy > 0:
		line2 = "%d DAMAGE" % player_report.damage_to_enemy
	elif player_report.player_healed > 0:
		line2 = "HEALED +%d HP" % player_report.player_healed
	elif player_report.player_block_gained > 0:
		line2 = "DEFENDED +%d BLOCK" % player_report.player_block_gained
	elif player_report.player_self_damage > 0:
		line2 = "CURSED -%d HP" % player_report.player_self_damage
	else:
		return

	combat_summary_label.text = (line1 + "\n" + line2) if not line1.is_empty() else line2
	var border_col := UIPalette.FOCUS_GOLD if (player_report.was_critical_hit or not player_report.jackpot_name.is_empty()) else UIPalette.BORDER_IRON_LIGHT
	combat_summary_panel.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, border_col, 2, 0, 8, 3)
	)
	if _summary_tween != null and _summary_tween.is_valid():
		_summary_tween.kill()
	combat_summary_panel.visible = true
	combat_summary_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_summary_tween = create_tween()
	_summary_tween.tween_property(combat_summary_panel, "modulate", Color.WHITE, 0.10)
	_summary_tween.tween_interval(0.95)
	_summary_tween.tween_property(combat_summary_panel, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.18)
	_summary_tween.tween_callback(func() -> void: combat_summary_panel.visible = false)


func play_exchange_feedback(
	player_report: CombatActionReport,
	enemy_report: CombatActionReport,
	enemy_defeated: bool = false,
	spin_result: SlotSpinResult = null
) -> void:
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	if _feedback_tween != null and _feedback_tween.is_valid():
		_feedback_tween.kill()
	_reset_sprite_transforms(false)

	if not is_inside_tree():
		if enemy_defeated:
			enemy_sprite.modulate = Color(0.75, 0.70, 0.75, 0.35)
		return

	var has_player_strike: bool = player_report != null and (
		player_report.enemy_hp_lost > 0 or player_report.damage_to_enemy > 0
	)
	var has_enemy_hit: bool = player_report != null and (
		player_report.enemy_hp_lost > 0 or player_report.enemy_blocked > 0
	)
	var is_crit: bool = player_report != null and player_report.was_critical_hit
	var has_player_heal: bool = player_report != null and player_report.player_healed > 0
	var has_player_block: bool = player_report != null and player_report.player_block_gained > 0
	var has_player_hit: bool = (
		(player_report != null and player_report.player_self_damage > 0)
		or (enemy_report != null and enemy_report.player_hp_lost > 0)
	)
	var has_enemy_strike: bool = enemy_report != null and not enemy_defeated and (
		enemy_report.enemy_damage_to_player > 0 or enemy_report.player_hp_lost > 0
	)
	var has_enemy_cast: bool = enemy_report != null and not enemy_defeated and not has_enemy_strike

	show_combat_summary(spin_result, player_report)

	if (
		not has_player_strike
		and not has_enemy_hit
		and not has_player_heal
		and not has_player_block
		and not has_player_hit
		and not has_enemy_strike
		and not has_enemy_cast
		and not enemy_defeated
	):
		return

	var is_lightning: bool = (
		spin_result != null
		and spin_result.matched_symbol != null
		and spin_result.matched_symbol.symbol_id == &"lightning"
	)
	var is_high_power_lightning: bool = is_lightning and spin_result.matched_count >= 3
	var is_jackpot: bool = (
		(player_report != null and not player_report.jackpot_name.is_empty())
		or (spin_result != null and spin_result.combo_type == SlotSpinResult.ComboType.JACKPOT_WILD)
	)

	_spawn_exchange_floating_numbers(player_report, enemy_report)
	if has_player_heal:
		spawn_healing_aura()
	if has_player_block or (enemy_report != null and enemy_report.player_blocked > 0):
		spawn_shield_aura()
	if is_jackpot:
		var jp_title := (
			player_report.jackpot_name
			if (player_report != null and not player_report.jackpot_name.is_empty())
			else "JACKPOT!"
		)
		spawn_jackpot_celebration(jp_title)
	elif player_report != null and player_report.player_gold_gained > 0:
		spawn_coin_burst()

	_feedback_tween = create_tween()

	# 1. Player attack sequence: Lightning magic cast OR physical sword swing.
	if has_player_strike:
		if is_lightning:
			# Electric energy gather pose -> lightning discharge -> cyan shock reaction.
			_feedback_tween.tween_property(player_sprite, "position", Vector2(0.0, -5.0), _dur(0.07)) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_feedback_tween.parallel().tween_property(player_sprite, "modulate", Color(0.75, 0.96, 1.35, 1.0), _dur(0.07))
			_feedback_tween.tween_callback(func() -> void: spawn_lightning_strike(is_high_power_lightning))
			_feedback_tween.tween_interval(_dur(0.06))
		else:
			# Sword anticipation backswing -> forward sword lunge + slash arc.
			_feedback_tween.tween_property(player_sprite, "position", Vector2(-8.0, 0.0), _dur(0.065)) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_feedback_tween.parallel().tween_property(player_sprite, "rotation_degrees", -10.0, _dur(0.065))
			_feedback_tween.parallel().tween_property(player_sprite, "scale", Vector2(0.94, 1.06), _dur(0.065))

			_feedback_tween.tween_callback(func() -> void: spawn_sword_slash(is_crit))
			_feedback_tween.tween_property(player_sprite, "position", Vector2(18.0, 0.0), _dur(0.08)) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_feedback_tween.parallel().tween_property(player_sprite, "rotation_degrees", 12.0, _dur(0.08))
			_feedback_tween.parallel().tween_property(player_sprite, "scale", Vector2(1.06, 0.95), _dur(0.08))

		# Enemy impact flash + controlled critical hit-stop + knockback + screen shake.
		if has_enemy_hit or enemy_defeated:
			_feedback_tween.tween_callback(func() -> void:
				enemy_sprite.modulate = Color(0.75, 1.5, 2.2, 1.0) if is_lightning else Color(2.0, 2.0, 2.0, 1.0)
				if is_crit:
					spawn_critical_hit()
					play_screen_shake(5.0, _dur(0.20))
				elif player_report.damage_to_enemy >= 18 or is_high_power_lightning:
					play_screen_shake(3.0, _dur(0.14))
			)
			if is_crit:
				_feedback_tween.tween_interval(_dur(0.055))
			if enemy_defeated:
				_feedback_tween.tween_property(enemy_sprite, "position", Vector2(12.0, 8.0), _dur(0.18)) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_feedback_tween.parallel().tween_property(enemy_sprite, "rotation_degrees", 24.0, _dur(0.18))
				_feedback_tween.parallel().tween_property(
					enemy_sprite, "modulate", Color(0.75, 0.70, 0.75, 0.30), _dur(0.18)
				)
			else:
				var hit_tint := Color(0.65, 0.90, 1.25, 1.0) if is_lightning else Color(1.0, 0.50, 0.50, 1.0)
				_feedback_tween.tween_property(enemy_sprite, "position", Vector2(12.0, 0.0), _dur(0.07)) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_feedback_tween.parallel().tween_property(enemy_sprite, "rotation_degrees", 10.0, _dur(0.07))
				_feedback_tween.parallel().tween_property(enemy_sprite, "modulate", hit_tint, _dur(0.07))
				_feedback_tween.tween_property(enemy_sprite, "position", Vector2.ZERO, _dur(0.11))
				_feedback_tween.parallel().tween_property(enemy_sprite, "rotation_degrees", 0.0, _dur(0.11))
				_feedback_tween.parallel().tween_property(enemy_sprite, "modulate", Color.WHITE, _dur(0.11))

		_feedback_tween.parallel().tween_property(player_sprite, "position", Vector2.ZERO, _dur(0.12)) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_feedback_tween.parallel().tween_property(player_sprite, "rotation_degrees", 0.0, _dur(0.12))
		_feedback_tween.parallel().tween_property(player_sprite, "scale", Vector2.ONE, _dur(0.12))
		_feedback_tween.parallel().tween_property(player_sprite, "modulate", Color.WHITE, _dur(0.12))

	# 2. Player heal / defensive flash when not attacking.
	if not has_player_strike:
		if has_player_heal:
			player_sprite.modulate = Color(0.68, 1.0, 0.75, 1.0)
			_feedback_tween.tween_property(player_sprite, "modulate", Color.WHITE, 0.18)
		elif has_player_block:
			player_sprite.modulate = Color(0.72, 0.90, 1.0, 1.0)
			_feedback_tween.tween_property(player_sprite, "modulate", Color.WHITE, 0.18)

	# 3. Enemy counter-attack lunge or cast/fortify hop + player hit knockback.
	if has_enemy_strike:
		_feedback_tween.tween_property(enemy_sprite, "position", Vector2(6.0, 0.0), 0.05)
		_feedback_tween.tween_property(enemy_sprite, "position", Vector2(-16.0, 0.0), 0.08) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if has_player_hit:
			_feedback_tween.tween_callback(func() -> void:
				player_sprite.modulate = Color(1.0, 0.52, 0.52, 1.0)
				play_screen_shake(2.5, 0.12)
			)
			_feedback_tween.tween_property(player_sprite, "position", Vector2(-8.0, 0.0), 0.06)
			_feedback_tween.parallel().tween_property(enemy_sprite, "position", Vector2.ZERO, 0.10)
			_feedback_tween.tween_property(player_sprite, "position", Vector2.ZERO, 0.10)
			_feedback_tween.parallel().tween_property(player_sprite, "modulate", Color.WHITE, 0.12)
		else:
			_feedback_tween.tween_property(enemy_sprite, "position", Vector2.ZERO, 0.10)
	elif has_enemy_cast:
		_feedback_tween.tween_property(enemy_sprite, "position", Vector2(0.0, -7.0), 0.08)
		_feedback_tween.tween_property(enemy_sprite, "position", Vector2.ZERO, 0.10)
	elif has_player_hit:
		player_sprite.modulate = Color(1.0, 0.52, 0.52, 1.0)
		_feedback_tween.tween_property(player_sprite, "position", Vector2(-6.0, 0.0), 0.06)
		_feedback_tween.tween_property(player_sprite, "position", Vector2.ZERO, 0.10)
		_feedback_tween.parallel().tween_property(player_sprite, "modulate", Color.WHITE, 0.12)


func _spawn_exchange_floating_numbers(
	player_report: CombatActionReport,
	enemy_report: CombatActionReport
) -> void:
	var enemy_lane := 0
	var player_lane := 0

	if player_report != null:
		if player_report.enemy_hp_lost > 0:
			var dmg_txt := (
				"%d CRITICAL!" % player_report.enemy_hp_lost
				if player_report.was_critical_hit
				else "%d DAMAGE" % player_report.enemy_hp_lost
			)
			var dmg_style := DamageNumber.Style.CRITICAL if player_report.was_critical_hit else DamageNumber.Style.NORMAL
			spawn_damage_number(dmg_txt, true, dmg_style, enemy_lane)
			enemy_lane += 1
		elif player_report.enemy_blocked > 0:
			spawn_damage_number("BLOCKED", true, DamageNumber.Style.BLOCK, enemy_lane)
			enemy_lane += 1

		if player_report.player_healed > 0:
			spawn_damage_number("+%d HP" % player_report.player_healed, false, DamageNumber.Style.HEAL, player_lane)
			player_lane += 1
		if player_report.player_block_gained > 0:
			spawn_damage_number("+%d BLOCK" % player_report.player_block_gained, false, DamageNumber.Style.BLOCK, player_lane)
			player_lane += 1
		if player_report.player_gold_gained > 0:
			spawn_damage_number("+%dG" % player_report.player_gold_gained, false, DamageNumber.Style.GOLD, player_lane)
			player_lane += 1
		if player_report.player_self_damage > 0:
			spawn_damage_number("-%d CURSE" % player_report.player_self_damage, false, DamageNumber.Style.STATUS, player_lane)
			player_lane += 1

	if enemy_report != null:
		if enemy_report.player_hp_lost > 0:
			spawn_damage_number("-%d HP" % enemy_report.player_hp_lost, false, DamageNumber.Style.STATUS, player_lane)
			player_lane += 1
		elif enemy_report.player_blocked > 0:
			spawn_damage_number("BLOCKED", false, DamageNumber.Style.BLOCK, player_lane)
			player_lane += 1
		if enemy_report.thorns_damage_to_enemy > 0:
			spawn_damage_number("%d THORNS" % enemy_report.thorns_damage_to_enemy, true, DamageNumber.Style.NORMAL, enemy_lane)
			enemy_lane += 1


func _clear_active_vfx() -> void:
	if combat_summary_panel != null:
		combat_summary_panel.visible = false
	if vfx_layer == null:
		return
	for child in vfx_layer.get_children():
		if child.name != "SummaryAnchor":
			child.queue_free()


func _kill_arena_tweens() -> void:
	for tw in [_intro_tween, _feedback_tween, _phase_tween, _shake_tween, _summary_tween]:
		if tw != null and tw.is_valid():
			tw.kill()
	if stage_layer != null:
		stage_layer.position = Vector2.ZERO


func _reset_sprite_transforms(keep_dead_fade: bool) -> void:
	player_sprite.position = Vector2.ZERO
	player_sprite.rotation_degrees = 0.0
	player_sprite.scale = Vector2.ONE
	player_sprite.modulate = Color.WHITE
	enemy_sprite.position = Vector2.ZERO
	enemy_sprite.rotation_degrees = 0.0
	enemy_sprite.scale = Vector2.ONE
	if not keep_dead_fade:
		enemy_sprite.modulate = Color.WHITE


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
