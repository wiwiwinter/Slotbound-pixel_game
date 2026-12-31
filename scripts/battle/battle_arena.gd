extends PanelContainer
class_name BattleArena

signal enemy_targeted(index: int)

enum ViewState { LOADING, READY, EMPTY, ERROR }

const BattleArenaFx = preload("res://scripts/battle/battle_arena_fx.gd")
const ProceduralRpgHpBar = preload("res://scripts/ui/procedural_rpg_hp_bar.gd")
const SWORD_SLASH_SCENE: PackedScene = preload("res://scenes/effects/sword_slash_effect.tscn")
const LIGHTNING_STRIKE_SCENE: PackedScene = preload("res://scenes/effects/lightning_strike_effect.tscn")
const CRITICAL_HIT_SCENE: PackedScene = preload("res://scenes/effects/critical_hit_effect.tscn")
const HEALING_EFFECT_SCENE: PackedScene = preload("res://scenes/effects/healing_effect.tscn")
const JACKPOT_EFFECT_SCENE: PackedScene = preload("res://scenes/effects/jackpot_effect.tscn")
const DAMAGE_NUMBER_SCENE: PackedScene = preload("res://scenes/effects/damage_number.tscn")
const FIRE_CHAIN_SHEET := "res://assets/sprites/effects/vfx_fire_chain_sheet.png"
const SHOCKWAVE_SHEET := "res://assets/sprites/effects/vfx_shockwave_sheet.png"

const PLAYER_ACCENT := Color("#3C9E56")
const SPRITE_SCALE := 2

@onready var parchment_frame: PanelContainer = %ParchmentFrame
@onready var backdrop_rect: TextureRect = $ParchmentFrame/Backdrop
@onready var crest_panel: PanelContainer = %CrestPanel
@onready var encounter_label: Label = %EncounterLabel
@onready var player_buffs_row: HFlowContainer = %PlayerBuffsRow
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
@onready var enemy_intent_icon: TextureRect = %Icon
@onready var enemy_intent_label: Label = %EnemyIntentLabel
@onready var stage_layer: Control = %StageLayer
@onready var vfx_layer: Control = %VfxLayer
@onready var combat_summary_panel: PanelContainer = %CombatSummaryPanel
@onready var combat_summary_label: Label = %CombatSummaryLabel
@onready var state_overlay: PanelContainer = %ArenaStateOverlay
@onready var state_overlay_label: Label = %ArenaStateLabel

const BG_PATHS := {
	&"badlands": "res://assets/sprites/environment/canyon_arena_bg.png",
	&"crypt": "res://assets/sprites/environment/crypt_arena_bg.png",
	&"frozen_vault": "res://assets/sprites/environment/frozen_vault_arena_bg.png",
	&"vault": "res://assets/sprites/environment/vault_arena_bg.png",
	&"abyssal": "res://assets/sprites/environment/abyssal_arena_bg.png",
	&"boss": "res://assets/sprites/environment/boss_throne_bg.png",
	&"rest": "res://assets/sprites/environment/sanctuary_rest_bg.png",
	&"alcove": "res://assets/sprites/environment/treasure_shop_bg.png",
}

var current_state: ViewState = ViewState.READY
var reduced_screen_shake: bool = false
var _bg_cache: Dictionary = {}
var _ambient_motes: CPUParticles2D = null
var active_environment_id: StringName = &"badlands"
var show_damage_numbers: bool = true
var animation_speed_scale: float = 1.0
var player_animator: CombatantAnimator
var enemy_animator: CombatantAnimator
var active_player_class_id: String = "ironclad"
var active_enemy_behavior_id: StringName = &"dune_raider"
var last_player_attack_style: StringName = &""
var last_enemy_attack_style: StringName = &""

var _intro_tween: Tween
var _feedback_tween: Tween
var _phase_tween: Tween
var _shake_tween: Tween
var _summary_tween: Tween
var _intent_pulse_tween: Tween
var _proc_enemy_hp_bar: Control = null
var _enemy_dmg_preview: ColorRect = null
var _boss_phase2_styled: bool = false
var _player_shadow: Control = null
var _enemy_shadow: Control = null
var _torch_layer: BattleArenaFx.ArenaTorchLayer = null
var _atmosphere_layer: BattleArenaFx.ArenaAtmosphereLayer = null
var _partner_container: Control = null
var _partner_sprite: TextureRect = null
var _partner_hp_bar: ProceduralRpgHpBar = null
var _partner_hp_label: Label = null
var _partner_status_label: Label = null
var _partner_intent_label: Label = null
var _partner_hit_tween: Tween = null
var _bound_partner: CombatantState = null
var _target_reticle: Control = null
var _companion_sprite: TextureRect = null
var _companion_bob_tween: Tween = null
var _last_companion_id: String = ""
var _lethal_warning_badge: PanelContainer = null
var _lethal_warning_label: Label = null
var _lethal_warning_active: bool = false


func _ready() -> void:
	player_animator = CombatantAnimator.new()
	add_child(player_animator)
	player_animator.bind_sprite(player_sprite)

	enemy_animator = CombatantAnimator.new()
	add_child(enemy_animator)
	enemy_animator.bind_sprite(enemy_sprite)

	if enemy_hp_text != null:
		UIDesignSystem.apply_number_font(enemy_hp_text, 11)
	if enemy_intent_label != null:
		UIDesignSystem.apply_number_font(enemy_intent_label, 10)
	if encounter_label != null:
		UIDesignSystem.apply_number_font(encounter_label, 10)
	_apply_styles()
	if enemy_hp_bar != null:
		enemy_hp_bar.custom_minimum_size = Vector2(maxf(enemy_hp_bar.custom_minimum_size.x, 96.0), 14.0)
		enemy_hp_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
		enemy_hp_bar.add_theme_stylebox_override("fill", StyleBoxEmpty.new())
		_proc_enemy_hp_bar = ProceduralRpgHpBar.new()
		_proc_enemy_hp_bar.name = "ProceduralEnemyHpBar"
		_proc_enemy_hp_bar.is_enemy = true
		_proc_enemy_hp_bar.segment_count = 5
		enemy_hp_bar.add_child(_proc_enemy_hp_bar)
	_init_enemy_damage_preview()
	if backdrop_rect != null:
		backdrop_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_setup_ambient_motes()
	if stage_layer != null:
		_torch_layer = BattleArenaFx.ArenaTorchLayer.new()
		_torch_layer.name = "ArenaTorchLayer"
		_torch_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_torch_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		stage_layer.add_child(_torch_layer)
		stage_layer.move_child(_torch_layer, 0)
		_atmosphere_layer = BattleArenaFx.ArenaAtmosphereLayer.new()
		_atmosphere_layer.name = "ArenaAtmosphereLayer"
		_atmosphere_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_atmosphere_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stage_layer.add_child(_atmosphere_layer)
	configure_placeholder_combatants()
	var default_p := HeroClassData.get_idle_sheet_texture("ironclad")
	if default_p != null:
		player_animator.set_sprite_sheet(default_p, 4)
	var default_e := CombatantAnimator.get_enemy_idle_sheet(enemy_sprite.texture)
	if default_e != null:
		enemy_animator.set_sprite_sheet(default_e, 4)
	_player_shadow = _create_ground_shadow(player_sprite_slot)
	_enemy_shadow = _create_ground_shadow(enemy_sprite_slot)
	_fit_sprite(player_sprite, player_sprite_slot)
	_fit_sprite(enemy_sprite, enemy_sprite_slot)
	if enemy_intent_panel != null:
		enemy_intent_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		enemy_intent_panel.gui_input.connect(_on_enemy_intent_panel_input)
		LongPressHint.attach(enemy_intent_panel, func() -> String:
			var cur := enemy_intent_label.text if enemy_intent_label != null else "Unknown"
			if not _next_intent_preview_text.is_empty():
				return "Now: %s\nThen: %s" % [cur, _next_intent_preview_text]
			return "Enemy Intent: %s" % cur
		)
	if enemy_sprite_slot != null:
		enemy_sprite_slot.mouse_filter = Control.MOUSE_FILTER_STOP
		enemy_sprite_slot.gui_input.connect(_on_enemy_sprite_slot_input)
		LongPressHint.attach(enemy_sprite_slot, func() -> String:
			return _format_enemy_inspect_text()
		)
	if enemy_status_label != null:
		enemy_status_label.mouse_filter = Control.MOUSE_FILTER_STOP
		enemy_status_label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		enemy_status_label.gui_input.connect(_on_enemy_status_label_input)
	set_view_state(ViewState.READY)


var _next_intent_preview_text: String = ""
var _bound_enemy: CombatantState = null
var _inspect_banner: PanelContainer = null
var _inspect_banner_label: Label = null
var _inspect_banner_tween: Tween = null


func show_inspect_banner(text: String) -> void:
	set_combat_banner(text)
	if vfx_layer == null or text.strip_edges().is_empty():
		return
	if not is_instance_valid(_inspect_banner) or not is_instance_valid(_inspect_banner_label):
		_inspect_banner = PanelContainer.new()
		_inspect_banner.name = "InspectBanner"
		_inspect_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_inspect_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_inspect_banner.offset_left = 8.0
		_inspect_banner.offset_top = 4.0
		_inspect_banner.offset_right = -8.0
		_inspect_banner.add_theme_stylebox_override(
			"panel",
			UIPalette.make_pixel_box(Color("#161120"), UIPalette.FOCUS_GOLD, 1, 0, 6, 3)
		)
		_inspect_banner_label = Label.new()
		_inspect_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_inspect_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_inspect_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UIDesignSystem.apply_number_font(_inspect_banner_label, 9)
		_inspect_banner_label.add_theme_color_override("font_color", Color("#FFF4D2"))
		_inspect_banner.add_child(_inspect_banner_label)
		vfx_layer.add_child(_inspect_banner)
	_inspect_banner_label.text = text
	_inspect_banner.visible = true
	_inspect_banner.modulate = Color.WHITE
	if _inspect_banner_tween != null and _inspect_banner_tween.is_valid():
		_inspect_banner_tween.kill()
	if is_inside_tree():
		_inspect_banner_tween = create_tween()
		_inspect_banner_tween.tween_interval(2.8)
		_inspect_banner_tween.tween_property(_inspect_banner, "modulate:a", 0.0, 0.25)
		_inspect_banner_tween.tween_callback(func() -> void:
			if is_instance_valid(_inspect_banner):
				_inspect_banner.visible = false
		)


func _on_enemy_intent_panel_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (event as InputEventMouseButton).pressed:
		var intent_txt := enemy_intent_label.text if enemy_intent_label != null else "Unknown"
		if not _next_intent_preview_text.is_empty():
			show_inspect_banner("Intent: %s | Then: %s" % [intent_txt, _next_intent_preview_text])
		else:
			show_inspect_banner("Enemy Intent: %s (acts after your spin)" % intent_txt)


func _on_enemy_sprite_slot_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (event as InputEventMouseButton).pressed:
		HapticsHelper.tap()
		enemy_targeted.emit(0)
		show_inspect_banner(_format_enemy_inspect_text())


func _on_enemy_status_label_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (event as InputEventMouseButton).pressed:
		if _bound_enemy == null:
			return
		var parts: PackedStringArray = []
		for sid in CombatantState.STATUS_BADGE_LABELS.keys():
			if _bound_enemy.get_status(sid) > 0:
				parts.append(_describe_status(sid))
		if not parts.is_empty():
			HapticsHelper.tap()
			show_inspect_banner(" | ".join(parts))


func _describe_status(status_id: StringName) -> String:
	match status_id:
		&"vulnerable":
			return "VLN: +30% dmg taken (Lightning triggers SHATTER SHOCK + STUN)"
		&"weakened":
			return "WKN: -25% dmg dealt"
		&"bleed":
			return "BLD: Piercing dmg/turn (Bleed+Poison = ROTTING BURST)"
		&"poison":
			return "PSN: Piercing dmg/turn (Bleed+Poison = ROTTING BURST)"
		&"regen":
			return "RGN: Heals HP/turn"
		&"cursed_reels":
			return "HEX: +Skull weight"
		&"stun":
			return "STUN: Skips next turn"
		&"atk":
			return "ATK+: Temporary bonus Attack power"
		&"def":
			return "DEF+: Temporary bonus Defense/Block"
		&"crit":
			return "CRIT+: Temporary bonus Critical Hit chance"
	return String(status_id).to_upper()


func _describe_companion(companion_id: String) -> String:
	match companion_id:
		"ember_imp":
			return "Ember Imp: +4 piercing fire dmg when Lightning lands"
		"shield_squire":
			return "Shield Squire: +4 Block every 2nd turn"
		"treasure_hound":
			return "Treasure Hound: +20% Gold & +1 Map Scout Radius"
	return companion_id.capitalize()


func _ensure_partner_nodes() -> void:
	if _partner_container != null or stage_layer == null:
		return
	_partner_container = Control.new()
	_partner_container.name = "PartnerEnemySlot"
	_partner_container.visible = false
	_partner_container.custom_minimum_size = Vector2(68, 72)
	_partner_container.size = Vector2(68, 72)
	_partner_container.mouse_filter = Control.MOUSE_FILTER_STOP
	_partner_container.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_partner_container.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (ev as InputEventMouseButton).pressed:
			HapticsHelper.tap()
			enemy_targeted.emit(1)
	)
	stage_layer.add_child(_partner_container)

	_partner_intent_label = Label.new()
	_partner_intent_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_partner_intent_label.position = Vector2(-6, -24)
	_partner_intent_label.size = Vector2(80, 14)
	_partner_intent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIDesignSystem.apply_number_font(_partner_intent_label, 8)
	_partner_intent_label.add_theme_color_override("font_color", Color("#FFD966"))
	_partner_intent_label.add_theme_color_override("font_outline_color", Color("#140F1C"))
	_partner_intent_label.add_theme_constant_override("outline_size", 2)
	_partner_container.add_child(_partner_intent_label)

	_partner_hp_label = Label.new()
	_partner_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_partner_hp_label.position = Vector2(0, -12)
	_partner_hp_label.size = Vector2(68, 12)
	_partner_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIDesignSystem.apply_number_font(_partner_hp_label, 8)
	_partner_hp_label.add_theme_color_override("font_color", Color("#FFF4D2"))
	_partner_hp_label.add_theme_color_override("font_outline_color", Color("#140F1C"))
	_partner_hp_label.add_theme_constant_override("outline_size", 2)
	_partner_container.add_child(_partner_hp_label)

	var hp_holder := Control.new()
	hp_holder.name = "PartnerHpHolder"
	hp_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_holder.position = Vector2(4, 0)
	hp_holder.size = Vector2(60, 14)
	_partner_container.add_child(hp_holder)

	_partner_hp_bar = ProceduralRpgHpBar.new()
	_partner_hp_bar.name = "PartnerHpBar"
	_partner_hp_bar.is_enemy = true
	_partner_hp_bar.segment_count = 4
	hp_holder.add_child(_partner_hp_bar)

	_partner_status_label = Label.new()
	_partner_status_label.name = "PartnerStatusLabel"
	_partner_status_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_partner_status_label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_partner_status_label.position = Vector2(-4, 14)
	_partner_status_label.size = Vector2(76, 11)
	_partner_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIDesignSystem.apply_number_font(_partner_status_label, 8)
	_partner_status_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	_partner_status_label.add_theme_color_override("font_outline_color", Color("#140F1C"))
	_partner_status_label.add_theme_constant_override("outline_size", 2)
	_partner_status_label.visible = false
	_partner_status_label.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (ev as InputEventMouseButton).pressed:
			if _bound_partner == null:
				return
			var parts: PackedStringArray = []
			for sid in CombatantState.STATUS_BADGE_LABELS.keys():
				if _bound_partner.get_status(sid) > 0:
					parts.append(_describe_status(sid))
			if not parts.is_empty():
				HapticsHelper.tap()
				set_combat_banner(" | ".join(parts))
	)
	_partner_container.add_child(_partner_status_label)

	_partner_sprite = TextureRect.new()
	_partner_sprite.name = "PartnerSprite"
	_partner_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_partner_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_partner_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_partner_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_partner_sprite.position = Vector2(12, 24)
	_partner_sprite.size = Vector2(44, 44)
	_partner_container.add_child(_partner_sprite)

	_target_reticle = Label.new()
	_target_reticle.name = "TargetReticle"
	_target_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_reticle.visible = false
	_target_reticle.text = "v"
	UIDesignSystem.apply_number_font(_target_reticle, 11)
	_target_reticle.add_theme_color_override("font_color", Color("#FFE066"))
	_target_reticle.add_theme_color_override("font_outline_color", Color("#140F1C"))
	_target_reticle.add_theme_constant_override("outline_size", 3)
	stage_layer.add_child(_target_reticle)


func bind_partner_enemy(partner: CombatantState, intent_txt: String = "", target_idx: int = 0) -> void:
	_ensure_partner_nodes()
	if _partner_container == null:
		return
	var active := partner != null and partner.is_alive()
	_bound_partner = partner if active else null
	_partner_container.visible = active
	if _target_reticle != null:
		_target_reticle.visible = active
	if not active:
		if _partner_status_label != null:
			_partner_status_label.text = ""
			_partner_status_label.visible = false
		return
	var st_w := stage_layer.size.x if stage_layer.size.x > 10.0 else 334.0
	var st_h := stage_layer.size.y if stage_layer.size.y > 10.0 else 150.0
	var partner_x := clampf(st_w * 0.40, 128.0, 152.0)
	var partner_y := maxf(44.0, st_h - 74.0)
	_partner_container.position = Vector2(partner_x, partner_y)
	if _partner_sprite != null and partner.stats != null and partner.stats.sprite != null:
		_partner_sprite.texture = partner.stats.sprite
	if _partner_hp_bar != null:
		_partner_hp_bar.set_hp_values(partner.current_hp, partner.max_hp, false)
	if _partner_hp_label != null:
		_partner_hp_label.text = "%d/%d" % [partner.current_hp, partner.max_hp]
	if _partner_status_label != null:
		var p_badges := partner.format_status_badges()
		_partner_status_label.text = p_badges
		_partner_status_label.visible = not p_badges.is_empty()
	if _partner_intent_label != null:
		_partner_intent_label.text = intent_txt.replace("Next: ", "")
	if _target_reticle != null:
		if target_idx == 1:
			_target_reticle.position = _partner_container.position + Vector2(30.0, -35.0)
		elif enemy_sprite_slot != null and stage_layer != null:
			var rel := enemy_sprite_slot.global_position - stage_layer.global_position
			_target_reticle.position = rel + Vector2(enemy_sprite_slot.size.x * 0.5 - 4.0, -14.0)
	if enemy_sprite != null and _bound_enemy != null:
		enemy_sprite.modulate = Color(0.45, 0.42, 0.48, 0.45) if not _bound_enemy.is_alive() else Color.WHITE


func play_partner_hit_feedback(dmg: int, is_crit: bool = false) -> void:
	if _partner_container == null or _partner_sprite == null or not _partner_container.visible or not is_inside_tree():
		return
	if _partner_hit_tween != null and _partner_hit_tween.is_valid():
		_partner_hit_tween.kill()
	var base_x := 12.0
	_partner_sprite.position.x = base_x
	_partner_sprite.modulate = Color(1.6, 0.45, 0.45, 1.0) if is_crit else Color(2.4, 2.4, 2.4, 1.0)
	if not UIMotion.reduced_motion:
		_partner_hit_tween = _partner_sprite.create_tween()
		_partner_hit_tween.tween_property(_partner_sprite, "position:x", base_x + 6.0, _dur(0.05))
		_partner_hit_tween.parallel().tween_property(_partner_sprite, "modulate", Color(1.0, 0.42, 0.42, 1.0), _dur(0.05))
		_partner_hit_tween.tween_property(_partner_sprite, "position:x", base_x - 4.0, _dur(0.05))
		_partner_hit_tween.tween_property(_partner_sprite, "position:x", base_x, _dur(0.07))
		_partner_hit_tween.parallel().tween_property(_partner_sprite, "modulate", Color.WHITE, _dur(0.09))
	else:
		_partner_sprite.modulate = Color.WHITE
	if show_damage_numbers and vfx_layer != null and dmg > 0:
		var num := DAMAGE_NUMBER_SCENE.instantiate() as DamageNumber
		vfx_layer.add_child(num)
		var vfx_origin := vfx_layer.get_global_rect().position
		var p_rect := _partner_sprite.get_global_rect()
		var center := (p_rect.position - vfx_origin) + p_rect.size * 0.5
		var lbl_txt := "%d CRIT!" % dmg if is_crit else "%d" % dmg
		var style := DamageNumber.Style.CRITICAL if is_crit else DamageNumber.Style.NORMAL
		num.launch(lbl_txt, Vector2(center.x, center.y - 14.0), style, 0)


func bind_companion(companion_id: String) -> void:
	if stage_layer == null:
		return
	if _companion_sprite == null:
		_companion_sprite = TextureRect.new()
		_companion_sprite.name = "CompanionSprite"
		_companion_sprite.mouse_filter = Control.MOUSE_FILTER_STOP
		_companion_sprite.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_companion_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_companion_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_companion_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_companion_sprite.size = Vector2(28, 28)
		_companion_sprite.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (ev as InputEventMouseButton).pressed:
				if not _last_companion_id.is_empty():
					HapticsHelper.tap()
					show_inspect_banner(_describe_companion(_last_companion_id))
		)
		stage_layer.add_child(_companion_sprite)
	if companion_id.is_empty():
		if _companion_bob_tween != null and _companion_bob_tween.is_valid():
			_companion_bob_tween.kill()
			_companion_bob_tween = null
		_companion_sprite.visible = false
		_last_companion_id = ""
		return
	var tex_path := "res://assets/sprites/characters/companions/comp_%s.png" % companion_id
	if not ResourceLoader.exists(tex_path):
		_companion_sprite.visible = false
		return
	_companion_sprite.visible = true
	if _last_companion_id != companion_id:
		_last_companion_id = companion_id
		_companion_sprite.texture = load(tex_path) as Texture2D
		var base_p := Vector2(18.0, maxf(54.0, (stage_layer.size.y if stage_layer.size.y > 10.0 else 150.0) - 44.0))
		if player_sprite_slot != null and player_sprite_slot.position.y > 4.0:
			base_p = player_sprite_slot.position + Vector2(-24.0, player_sprite_slot.size.y - 26.0)
		_companion_sprite.position = base_p
		if _companion_bob_tween != null and _companion_bob_tween.is_valid():
			_companion_bob_tween.kill()
		if is_inside_tree() and not UIMotion.reduced_motion:
			_companion_bob_tween = _companion_sprite.create_tween().set_loops()
			_companion_bob_tween.tween_property(_companion_sprite, "position:y", base_p.y - 3.0, 0.55)
			_companion_bob_tween.tween_property(_companion_sprite, "position:y", base_p.y, 0.55)


func _format_enemy_inspect_text() -> String:
	if _bound_enemy == null:
		return enemy_name_label.text if enemy_name_label != null else "Enemy"
	var traits: PackedStringArray = []
	if _bound_enemy.stats != null:
		if _bound_enemy.stats.is_boss:
			traits.append("Boss")
		if _bound_enemy.stats.min_damage_threshold > 0:
			traits.append("Armor <%d" % _bound_enemy.stats.min_damage_threshold)
		if _bound_enemy.stats.refogs_map_on_death:
			traits.append("Re-fogs Map")
		if _bound_enemy.stats.behavior_id == &"vault_thief":
			traits.append("Steals Gold")
	var trait_str := (" [" + ", ".join(traits) + "]") if not traits.is_empty() else ""
	var intent_txt := enemy_intent_label.text if enemy_intent_label != null else ""
	return "%s%s | HP %d/%d Atk %d Def %d | %s" % [
		_bound_enemy.display_name, trait_str, _bound_enemy.current_hp, _bound_enemy.max_hp, _bound_enemy.attack, _bound_enemy.defense, intent_txt
	]


func _init_enemy_damage_preview() -> void:
	if enemy_hp_bar == null:
		return
	_enemy_dmg_preview = ColorRect.new()
	_enemy_dmg_preview.name = "DamagePreviewSlice"
	_enemy_dmg_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_dmg_preview.visible = false
	_enemy_dmg_preview.color = Color(0.98, 0.78, 0.28, 0.75)
	enemy_hp_bar.add_child(_enemy_dmg_preview)


func set_enemy_damage_preview(preview_dmg: int, cur_hp: int, max_hp: int) -> void:
	if _proc_enemy_hp_bar != null:
		_proc_enemy_hp_bar.set_damage_preview(preview_dmg, cur_hp, max_hp)
		if _enemy_dmg_preview != null:
			_enemy_dmg_preview.color = Color(0.98, 0.78, 0.28, 0.0)
			_enemy_dmg_preview.visible = (preview_dmg > 0 and cur_hp > 0 and max_hp > 0)
		return
	if _enemy_dmg_preview == null or enemy_hp_bar == null:
		return
	if preview_dmg <= 0 or cur_hp <= 0 or max_hp <= 0:
		_enemy_dmg_preview.visible = false
		return
	var bar_w := enemy_hp_bar.size.x
	var bar_h := enemy_hp_bar.size.y
	if bar_w <= 1.0:
		bar_w = enemy_hp_bar.custom_minimum_size.x
	if bar_h <= 1.0:
		bar_h = enemy_hp_bar.custom_minimum_size.y
	var cur_frac := clampf(float(cur_hp) / float(max_hp), 0.0, 1.0)
	var after_frac := clampf(float(maxi(0, cur_hp - preview_dmg)) / float(max_hp), 0.0, 1.0)
	_enemy_dmg_preview.position = Vector2(bar_w * after_frac, 0.0)
	_enemy_dmg_preview.size = Vector2(maxf(2.0, bar_w * (cur_frac - after_frac)), bar_h)
	_enemy_dmg_preview.visible = true


func set_lethal_incoming_warning(is_lethal: bool, total_incoming: int) -> void:
	_lethal_warning_active = is_lethal and total_incoming > 0
	if stage_layer == null:
		return
	if _lethal_warning_badge == null and _lethal_warning_active:
		_lethal_warning_badge = PanelContainer.new()
		_lethal_warning_badge.name = "LethalWarningBadge"
		_lethal_warning_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lethal_warning_badge.add_theme_stylebox_override(
			"panel",
			UIPalette.make_pixel_box(Color("#4A1018"), UIPalette.FOCUS_GOLD, 1, 0, 5, 1)
		)
		_lethal_warning_label = Label.new()
		_lethal_warning_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lethal_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UIDesignSystem.apply_number_font(_lethal_warning_label, 9)
		_lethal_warning_label.add_theme_color_override("font_color", Color("#FFF4D2"))
		_lethal_warning_label.add_theme_color_override("font_outline_color", Color("#140F1C"))
		_lethal_warning_label.add_theme_constant_override("outline_size", 2)
		_lethal_warning_badge.add_child(_lethal_warning_label)
		stage_layer.add_child(_lethal_warning_badge)
	if _lethal_warning_badge != null:
		_lethal_warning_badge.visible = _lethal_warning_active
		if _lethal_warning_active and _lethal_warning_label != null:
			_lethal_warning_label.text = "LETHAL! (%d)" % total_incoming
			var st_w := stage_layer.size.x if stage_layer.size.x > 10.0 else 334.0
			var st_h := stage_layer.size.y if stage_layer.size.y > 10.0 else 150.0
			var badge_w := 82.0
			var bx := 8.0
			var by := 20.0
			if player_sprite_slot != null:
				var rel := player_sprite_slot.global_position - stage_layer.global_position
				bx = clampf(rel.x + (player_sprite_slot.size.x - badge_w) * 0.5, 4.0, maxf(4.0, st_w - badge_w - 4.0))
				by = clampf(rel.y - 20.0, 4.0, maxf(4.0, st_h - 22.0))
			_lethal_warning_badge.position = Vector2(bx, by)
	if enemy_intent_panel != null and _lethal_warning_active:
		enemy_intent_panel.add_theme_stylebox_override(
			"panel",
			UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.ACCENT_CRIMSON_HOVER, 2, 0, 4, 2)
		)


func show_floor_title_card(floor_num: int, run_seed: int = 0) -> void:
	if not is_inside_tree() or vfx_layer == null:
		return
	var existing := vfx_layer.get_node_or_null("FloorTitleCard")
	if existing != null:
		existing.queue_free()
	var bname := String(BiomeCatalog.get_biome(floor_num).get("name", "Dungeon"))
	var bmod := RunProgressionController.get_biome_modifier(floor_num, run_seed)
	var card := PanelContainer.new()
	card.name = "FloorTitleCard"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(240, 0)
	UIDesignSystem.style_card(card, UIPalette.FOCUS_GOLD, Color(0.11, 0.08, 0.16, 0.94), 10, 8)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	card.add_child(vb)
	var l1 := Label.new()
	l1.text = "FLOOR %d - %s" % [floor_num, bname.to_upper()]
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l1.add_theme_font_size_override("font_size", UIDesignSystem.FONT_BODY)
	l1.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	vb.add_child(l1)
	var l2 := Label.new()
	l2.text = "%s: %s" % [String(bmod["title"]), String(bmod["desc"])]
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l2.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	l2.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	vb.add_child(l2)
	vfx_layer.add_child(card)
	card.position = Vector2(maxf(8.0, (vfx_layer.size.x - 240.0) * 0.5), 34.0)
	UIMotion.pop_in(card)
	var hold_sec := 0.8 if UIMotion.reduced_motion else 1.4
	var tw := card.create_tween()
	tw.tween_interval(hold_sec)
	tw.tween_property(card, "modulate:a", 0.0, 0.22)
	tw.tween_callback(card.queue_free)


func play_kill_cam_shatter(is_boss_or_elite: bool = true) -> void:
	if not is_inside_tree() or vfx_layer == null or enemy_sprite == null:
		return
	if UIMotion.reduced_motion or reduced_screen_shake:
		return
	var origin := enemy_sprite.get_global_rect().get_center() - vfx_layer.get_global_rect().position
	var count := 14 if is_boss_or_elite else 8
	for i in range(count):
		var shard := ColorRect.new()
		shard.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shard.size = Vector2(4, 4)
		shard.color = UIPalette.FOCUS_GOLD if (i % 2 == 0) else UIPalette.ACCENT_CRIMSON_HOVER
		shard.position = origin - Vector2(2, 2)
		vfx_layer.add_child(shard)
		var angle := (TAU / float(count)) * float(i) + randf_range(-0.2, 0.2)
		var dist := randf_range(26.0, 56.0)
		var target := origin + Vector2(cos(angle), sin(angle)) * dist
		var tw := shard.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(shard, "position", target, 0.34)
		tw.parallel().tween_property(shard, "modulate:a", 0.0, 0.34)
		tw.tween_callback(shard.queue_free)


func _apply_styles() -> void:
	# Replace bright lavender/cream border with the painted weathered bronze corner-bracketed arena frame!
	var arena_frame_tex := UIDesignSystem.get_kit_tex("arena_bronze_frame.png")
	if arena_frame_tex != null:
		var outer_sb := StyleBoxEmpty.new()
		outer_sb.content_margin_left = 4.0
		outer_sb.content_margin_right = 4.0
		outer_sb.content_margin_top = 4.0
		outer_sb.content_margin_bottom = 4.0
		add_theme_stylebox_override("panel", outer_sb)
		parchment_frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		if get_node_or_null("ArenaBronzeFrameOverlay") == null:
			var frame_ov := NinePatchRect.new()
			frame_ov.name = "ArenaBronzeFrameOverlay"
			frame_ov.texture = arena_frame_tex
			frame_ov.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			frame_ov.patch_margin_left = 10
			frame_ov.patch_margin_right = 10
			frame_ov.patch_margin_top = 10
			frame_ov.patch_margin_bottom = 10
			frame_ov.draw_center = false
			frame_ov.set_anchors_preset(Control.PRESET_FULL_RECT)
			frame_ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(frame_ov)
	else:
		add_theme_stylebox_override(
			"panel",
			UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.FOCUS_GOLD, 2, 0, 4, 4)
		)
		parchment_frame.add_theme_stylebox_override(
			"panel",
			UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.BORDER_IRON_DARK, 2, 0, 0, 0)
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
	var sh := slot.get_node_or_null("GroundShadow")
	if sh is _OvalShadow:
		(sh as _OvalShadow).sync_to_sprite(sprite)


func _set_enemy_card_boss_style(is_phase2: bool) -> void:
	_boss_phase2_styled = is_phase2
	if enemy_animator != null:
		enemy_animator.set_boss_phase2_tint(is_phase2)
	enemy_hud_card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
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


func _create_ground_shadow(slot: Control) -> Control:
	if slot == null:
		return null
	var sh := _OvalShadow.new()
	sh.name = "GroundShadow"
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.set_anchors_preset(Control.PRESET_FULL_RECT)
	slot.add_child(sh)
	slot.move_child(sh, 0)
	return sh


static func get_affix_outline_color(affix_id: StringName) -> Color:
	match affix_id:
		&"brutal", &"bulwark":
			return Color(0.95, 0.28, 0.28, 0.92)  # Red = damage / bruiser
		&"warded", &"mending":
			return Color(0.32, 0.72, 0.98, 0.92)  # Blue = control / sustain
		&"smoldering", &"glacial", &"shrouded":
			return Color(0.76, 0.42, 0.98, 0.92)  # Purple = hazard / curse
	return Color(0.0, 0.0, 0.0, 0.0)


func _enemy_hit_flash_color(is_lightning: bool = false) -> Color:
	if is_lightning:
		return Color(0.65, 0.92, 1.0, 1.0)
	if active_enemy_behavior_id == &"crypt_boneguard" or active_enemy_behavior_id == &"armored_sentinel":
		return Color(1.0, 0.25, 0.25, 1.0)
	return Color.WHITE


func bind_combatants(player: CombatantState, enemy: CombatantState, affix_id: StringName = &"") -> void:
	_bound_enemy = enemy
	set_lethal_incoming_warning(false, 0)
	_kill_arena_tweens()
	_reset_sprite_transforms(false)
	_clear_active_vfx()
	if player_animator != null:
		player_animator.reset_fx()
	if enemy_animator != null:
		enemy_animator.reset_fx()
	if _player_shadow != null:
		_player_shadow.modulate = Color.WHITE
	if _enemy_shadow != null:
		_enemy_shadow.modulate = Color.WHITE
	if player != null:
		active_player_class_id = player.hero_class_id
		player_name_label.text = "YOU: %s" % player.display_name
		var class_sheet := HeroClassData.get_idle_sheet_texture(player.hero_class_id)
		if class_sheet != null and player_animator != null:
			player_animator.set_sprite_sheet(class_sheet, 4)
		elif player.stats != null and player.stats.sprite != null:
			if player_animator != null:
				player_animator.set_static_texture(player.stats.sprite)
			else:
				player_sprite.texture = player.stats.sprite
		var p_accent := UIDesignSystem.get_class_accent(player.hero_class_id)
		player_hud_card.visible = false
		player_hud_card.add_theme_stylebox_override(
			"panel",
			UIPalette.make_pixel_box(UIPalette.BG_HUD, p_accent, 2, 0, 5, 1)
		)
	if crest_panel != null:
		crest_panel.visible = false
	if enemy_hud_card != null:
		enemy_hud_card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	if enemy_name_label != null:
		enemy_name_label.visible = true
		enemy_name_label.add_theme_color_override("font_outline_color", Color("#140F1C"))
		enemy_name_label.add_theme_constant_override("outline_size", 3)
	if enemy_hp_bar != null:
		enemy_hp_bar.visible = true
		var skull_cap := enemy_hp_bar.get_parent().get_node_or_null("EnemyHpSkullCap") as Control if enemy_hp_bar.get_parent() != null else null
		if skull_cap != null:
			skull_cap.visible = true
	if enemy_hp_text != null:
		enemy_hp_text.visible = true
		enemy_hp_text.add_theme_color_override("font_outline_color", Color("#140F1C"))
		enemy_hp_text.add_theme_constant_override("outline_size", 3)
	if enemy_intent_panel != null:
		enemy_intent_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		if enemy_intent_label != null:
			enemy_intent_label.add_theme_color_override("font_outline_color", Color("#140F1C"))
			enemy_intent_label.add_theme_constant_override("outline_size", 3)
	if enemy != null:
		active_enemy_behavior_id = enemy.stats.behavior_id if enemy.stats != null else &"dune_raider"
		enemy_name_label.text = enemy.display_name
		var is_boss := enemy.stats != null and enemy.stats.is_boss
		var is_elite := not is_boss and (not affix_id.is_empty() or (enemy.stats != null and enemy.stats.relic_drop_chance >= 0.99))
		if parchment_frame != null:
			if is_boss:
				parchment_frame.add_theme_stylebox_override("panel", UIPalette.make_pixel_box(Color("#1A1320"), Color("#D93848"), 3, 0, 3, 3))
			elif is_elite:
				parchment_frame.add_theme_stylebox_override("panel", UIPalette.make_pixel_box(Color("#1A1320"), Color("#9E62F0"), 3, 0, 3, 3))
			else:
				UIDesignSystem.style_card(parchment_frame, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 4, 4)
		if enemy.stats != null and enemy.stats.sprite != null:
			var e_sheet := CombatantAnimator.get_enemy_idle_sheet(enemy.stats.sprite)
			if e_sheet != null and enemy_animator != null:
				enemy_animator.set_sprite_sheet(e_sheet, 4)
				var e_act := CombatantAnimator.get_enemy_action_sheet(enemy.stats.sprite)
				if e_act != null:
					enemy_animator.set_action_sheet(e_act)
			elif enemy_animator != null:
				enemy_animator.set_static_texture(enemy.stats.sprite)
			else:
				enemy_sprite.texture = enemy.stats.sprite
	player_sprite.flip_h = false
	enemy_sprite.flip_h = false
	if enemy_animator != null and enemy != null:
		enemy_animator.set_boss_phase2_tint(enemy.boss_phase >= 2)
		enemy_animator.set_affix_outline(get_affix_outline_color(affix_id))
	_fit_sprite(player_sprite, player_sprite_slot)
	_fit_sprite(enemy_sprite, enemy_sprite_slot)
	refresh_vitals(player, enemy)
	play_enemy_intro_animation()


func bind_non_combat_event(encounter: EncounterNodeData, player: CombatantState) -> void:
	_bound_enemy = null
	set_lethal_incoming_warning(false, 0)
	_kill_arena_tweens()
	_reset_sprite_transforms(false)
	_clear_active_vfx()
	_set_enemy_card_boss_style(false)
	enemy_status_label.text = ""
	enemy_status_label.visible = false
	if player != null:
		active_player_class_id = player.hero_class_id
		player_name_label.text = "YOU: %s" % player.display_name
	if encounter != null:
		enemy_name_label.text = encounter.title
		if enemy_hp_bar != null:
			enemy_hp_bar.visible = false
			var skull_cap := enemy_hp_bar.get_parent().get_node_or_null("EnemyHpSkullCap") as Control if enemy_hp_bar.get_parent() != null else null
			if skull_cap != null:
				skull_cap.visible = false
		if enemy_hp_text != null:
			enemy_hp_text.visible = false
			enemy_hp_text.text = encounter.get_type_tag()
		enemy_intent_label.text = encounter.get_type_tag()
		if encounter.event_sprite != null:
			if enemy_animator != null:
				enemy_animator.set_static_texture(encounter.event_sprite)
			else:
				enemy_sprite.texture = encounter.event_sprite
		player_sprite.flip_h = false
		enemy_sprite.flip_h = false
		_fit_sprite(enemy_sprite, enemy_sprite_slot)
		encounter_label.text = "Stage %d/%d: %s" % [
			encounter.stage_index,
			encounter.total_stages,
			encounter.title,
		]


func refresh_vitals(player: CombatantState, enemy: CombatantState) -> void:
	_refresh_player_buff_pills(player)
	if enemy != null:
		enemy_hp_bar.max_value = enemy.max_hp
		enemy_hp_bar.value = enemy.current_hp
		if _proc_enemy_hp_bar != null:
			_proc_enemy_hp_bar.set_hp_values(float(enemy.current_hp), float(maxi(1, enemy.max_hp)), is_inside_tree())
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


func _refresh_player_buff_pills(player: CombatantState) -> void:
	if player_buffs_row == null:
		return
	for child in player_buffs_row.get_children():
		player_buffs_row.remove_child(child)
		child.free()
	if player == null:
		player_buffs_row.visible = false
		return

	var pills: Array[Dictionary] = []
	if player.temp_attack_bonus > 0 and player.temp_stat_turns > 0:
		pills.append({
			"id": &"atk",
			"text": "ATK+%d (%dt)" % [player.temp_attack_bonus, player.temp_stat_turns],
			"bg": Color("#5A2318"),
			"fg": Color("#FF9B6B"),
		})
	if player.temp_defense_bonus > 0 and player.temp_stat_turns > 0:
		pills.append({
			"id": &"def",
			"text": "DEF+%d (%dt)" % [player.temp_defense_bonus, player.temp_stat_turns],
			"bg": Color("#1A344D"),
			"fg": UIPalette.TEXT_MANA,
		})
	if player.bonus_crit_chance > 0.0 and player.bonus_crit_turns > 0:
		pills.append({
			"id": &"crit",
			"text": "CRIT+%d%% (%dt)" % [roundi(player.bonus_crit_chance * 100.0), player.bonus_crit_turns],
			"bg": Color("#4D3A14"),
			"fg": UIPalette.TEXT_GOLD,
		})
	for sid in CombatantState.STATUS_BADGE_LABELS.keys():
		var stacks := player.get_status(sid)
		if stacks <= 0:
			continue
		var code: String = CombatantState.STATUS_BADGE_LABELS[sid]
		var is_regen: bool = (sid == &"regen")
		pills.append({
			"id": sid,
			"text": "%s %dt" % [code, stacks],
			"bg": Color("#1A4228") if is_regen else Color("#4D1820"),
			"fg": Color("#85E09A") if is_regen else UIPalette.TEXT_HP,
		})

	player_buffs_row.visible = not pills.is_empty()
	for entry in pills:
		var pill := PanelContainer.new()
		pill.mouse_filter = Control.MOUSE_FILTER_STOP
		pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var sid_copy: StringName = entry["id"]
		pill.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (ev as InputEventMouseButton).pressed:
				HapticsHelper.tap()
				show_inspect_banner(_describe_status(sid_copy))
		)
		pill.add_theme_stylebox_override(
			"panel",
			UIPalette.make_pixel_box(entry["bg"], entry["fg"], 1, 0, 4, 1)
		)
		var hrow := HBoxContainer.new()
		hrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hrow.add_theme_constant_override("separation", 2)
		var icon_id: StringName = &"normal"
		var txt_s := String(entry["text"])
		if txt_s.begins_with("DEF"):
			icon_id = &"forge"
		elif txt_s.begins_with("CRIT"):
			icon_id = &"prism"
		elif txt_s.begins_with("RGN"):
			icon_id = &"heal"
		elif not txt_s.begins_with("ATK"):
			icon_id = &"elite"
		var ic := TextureRect.new()
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.custom_minimum_size = Vector2(10, 10)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.texture = UIDesignSystem.get_ui_icon(icon_id)
		hrow.add_child(ic)
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
		lbl.add_theme_color_override("font_color", entry["fg"])
		lbl.text = txt_s
		hrow.add_child(lbl)
		pill.add_child(hrow)
		player_buffs_row.add_child(pill)
		UIMotion.pop_badge(pill)


func set_enemy_intent_text(intent_text: String, next_intent_text: String = "") -> void:
	enemy_intent_label.text = intent_text
	_next_intent_preview_text = next_intent_text
	if enemy_intent_panel != null:
		enemy_intent_panel.tooltip_text = (
			"Now: %s\nThen: %s" % [intent_text, next_intent_text]
			if not next_intent_text.is_empty()
			else "Now: %s" % intent_text
		)
	var is_danger := intent_text.begins_with("P2:") or intent_text.contains("Cleave") or intent_text.contains("Cataclysm") or intent_text.contains("Ruin") or intent_text.contains("Meltdown")
	if enemy_intent_icon != null:
		var low := intent_text.to_lower()
		if is_danger or low.contains("boss"):
			enemy_intent_icon.texture = UIDesignSystem.get_ui_icon(&"boss")
		elif low.contains("hex") or low.contains("psn") or low.contains("vln") or low.contains("wkn") or low.contains("shackle") or low.contains("jinx"):
			enemy_intent_icon.texture = UIDesignSystem.get_ui_icon(&"elite")
		elif low.contains("heal") or low.contains("siphon") or low.contains("regen"):
			enemy_intent_icon.texture = UIDesignSystem.get_ui_icon(&"heal")
		elif low.contains("blk") or low.contains("plating") or low.contains("fortify"):
			enemy_intent_icon.texture = UIDesignSystem.get_ui_icon(&"forge")
		else:
			enemy_intent_icon.texture = UIDesignSystem.get_ui_icon(&"normal")
	if enemy_intent_panel != null:
		var border := UIPalette.ACCENT_CRIMSON_HOVER if is_danger else UIPalette.BORDER_IRON_LIGHT
		enemy_intent_panel.add_theme_stylebox_override(
			"panel",
			UIPalette.make_pixel_box(UIPalette.BG_HUD, border, 2 if is_danger else 1, 0, 4, 2)
		)
		if _intent_pulse_tween != null and _intent_pulse_tween.is_valid():
			_intent_pulse_tween.kill()
			_intent_pulse_tween = null
		enemy_intent_panel.modulate = Color.WHITE
		if is_danger and is_inside_tree() and not UIMotion.reduced_motion:
			_intent_pulse_tween = create_tween().set_loops()
			_intent_pulse_tween.tween_property(enemy_intent_panel, "modulate", Color(1.26, 0.92, 0.92, 1.0), 0.45)
			_intent_pulse_tween.tween_property(enemy_intent_panel, "modulate", Color.WHITE, 0.45)


func set_combat_banner(banner_text: String) -> void:
	encounter_label.text = banner_text


func play_impact_flash(tint: Color = Color(1.0, 0.85, 0.35, 0.24), duration: float = 0.22) -> void:
	if not is_inside_tree() or vfx_layer == null or UIMotion.reduced_motion:
		return
	var flash := ColorRect.new()
	flash.name = "ImpactFlash"
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = tint
	vfx_layer.add_child(flash)
	var tw := flash.create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, duration)
	tw.tween_callback(flash.queue_free)


func _setup_ambient_motes() -> void:
	if stage_layer == null:
		return
	_ambient_motes = CPUParticles2D.new()
	_ambient_motes.name = "AmbientMotes"
	_ambient_motes.position = Vector2(174.0, 92.0)
	_ambient_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ambient_motes.emission_rect_extents = Vector2(160.0, 62.0)
	_ambient_motes.amount = 14
	_ambient_motes.lifetime = 3.2
	_ambient_motes.direction = Vector2(0.0, -1.0)
	_ambient_motes.spread = 35.0
	_ambient_motes.gravity = Vector2(0.0, -4.0)
	_ambient_motes.initial_velocity_min = 4.0
	_ambient_motes.initial_velocity_max = 12.0
	_ambient_motes.scale_amount_min = 2.0
	_ambient_motes.scale_amount_max = 3.0
	_ambient_motes.color = Color(0.95, 0.86, 0.68, 0.45)
	stage_layer.add_child(_ambient_motes)
	stage_layer.move_child(_ambient_motes, 0)


func _load_bg_texture(env_id: StringName) -> Texture2D:
	if _bg_cache.has(env_id):
		return _bg_cache[env_id] as Texture2D
	var path: String = String(BG_PATHS.get(env_id, BG_PATHS[&"badlands"]))
	var tex := load(path) as Texture2D
	if tex != null:
		_bg_cache[env_id] = tex
	return tex


func apply_floor_theme(floor_num: int) -> void:
	apply_encounter_environment(floor_num, EncounterNodeData.EncounterType.NORMAL)


func apply_encounter_environment(
	floor_num: int,
	enc_type: EncounterNodeData.EncounterType = EncounterNodeData.EncounterType.NORMAL
) -> void:
	if _torch_layer != null:
		_torch_layer.set_biome_floor(floor_num)
	if _atmosphere_layer != null:
		_atmosphere_layer.set_biome_floor(floor_num)
	if backdrop_rect == null:
		return
	var env_id: StringName = &"badlands"
	var tint := Color.WHITE
	var mote_color := Color(0.95, 0.86, 0.68, 0.45)

	match enc_type:
		EncounterNodeData.EncounterType.BOSS:
			env_id = &"boss"
			var f_mod := maxi(0, floor_num - 1) % 3
			tint = Color.WHITE if f_mod == 0 else (Color(0.92, 0.96, 1.06, 1.0) if f_mod == 1 else Color(1.06, 0.92, 0.82, 1.0))
			mote_color = Color(1.0, 0.42, 0.32, 0.65)
		EncounterNodeData.EncounterType.REST:
			env_id = &"rest"
			mote_color = Color(1.0, 0.72, 0.30, 0.65)
		EncounterNodeData.EncounterType.TREASURE, EncounterNodeData.EncounterType.MERCHANT, EncounterNodeData.EncounterType.MYSTERY:
			env_id = &"alcove"
			mote_color = Color(0.98, 0.84, 0.38, 0.55)
		_:
			var theme_idx := maxi(0, floor_num - 1) % 5
			match theme_idx:
				0:
					env_id = &"badlands"
					mote_color = Color(0.95, 0.84, 0.62, 0.42)
				1:
					env_id = &"crypt"
					mote_color = Color(0.76, 0.60, 1.0, 0.52)
				2:
					env_id = &"frozen_vault"
					mote_color = Color(0.62, 0.90, 1.0, 0.56)
				3:
					env_id = &"vault"
					mote_color = Color(1.0, 0.85, 0.42, 0.55)
				_:
					env_id = &"abyssal"
					mote_color = Color(0.68, 0.48, 1.0, 0.62)
			if enc_type == EncounterNodeData.EncounterType.ELITE:
				tint = Color(1.06, 0.88, 0.90, 1.0)

	active_environment_id = env_id
	var tex := _load_bg_texture(env_id)
	if tex != null:
		backdrop_rect.texture = tex
	backdrop_rect.modulate = tint
	if _ambient_motes != null:
		_ambient_motes.color = mote_color
		_ambient_motes.emitting = not reduced_screen_shake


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
	HapticsHelper.heavy()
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
	if not show_damage_numbers or vfx_layer == null or not is_inside_tree():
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


func spawn_curse_vfx(on_enemy: bool = false, tint: Color = Color.WHITE) -> HealingEffect:
	if vfx_layer == null or not is_inside_tree():
		return null
	var fx := HEALING_EFFECT_SCENE.instantiate() as HealingEffect
	vfx_layer.add_child(fx)
	fx.play_curse(_get_combatant_vfx_center(on_enemy), tint)
	return fx


func spawn_dust_puff(on_enemy: bool = false, flip_h: bool = false) -> PixelVfxSprite:
	if vfx_layer == null or not is_inside_tree() or UIMotion.reduced_motion:
		return null
	var dust := PixelVfxSprite.new()
	var sz := Vector2(48, 24)
	var foot := _get_combatant_vfx_center(on_enemy) + Vector2(0.0, 22.0)
	dust.position = Vector2(roundf(foot.x - sz.x * 0.5), roundf(foot.y - sz.y * 0.5))
	vfx_layer.add_child(dust)
	dust.play_sheet("res://assets/sprites/effects/vfx_dust_puff_sheet.png", 4, 14.0, Color.WHITE, flip_h, sz, true)
	return dust


func spawn_enemy_slash(accent_color: Color = Color(1.0, 0.42, 0.42, 1.0), is_heavy: bool = false) -> SwordSlashEffect:
	if vfx_layer == null or not is_inside_tree():
		return null
	var slash := SWORD_SLASH_SCENE.instantiate() as SwordSlashEffect
	vfx_layer.add_child(slash)
	var start_pos := _get_combatant_vfx_center(true) + Vector2(-18.0, -4.0)
	var end_pos := _get_combatant_vfx_center(false) + Vector2(6.0, 0.0)
	slash.play_slash(start_pos, end_pos, is_heavy, accent_color)
	return slash


func spawn_shockwave(
	on_enemy: bool = true,
	tint: Color = Color(1.0, 0.86, 0.42, 1.0),
	draw_size: Vector2 = Vector2(76, 38)
) -> PixelVfxSprite:
	if vfx_layer == null or not is_inside_tree():
		return null
	var wave := PixelVfxSprite.new()
	var foot := _get_combatant_vfx_center(on_enemy) + Vector2(0.0, 18.0)
	wave.position = Vector2(roundf(foot.x - draw_size.x * 0.5), roundf(foot.y - draw_size.y * 0.5))
	vfx_layer.add_child(wave)
	wave.play_sheet(SHOCKWAVE_SHEET, 6, 16.0, tint, false, draw_size, true, true)
	return wave


func spawn_fire_chain(from_enemy: bool = false, tint: Color = Color.WHITE) -> PixelVfxSprite:
	if vfx_layer == null or not is_inside_tree():
		return null
	var start_p := _get_combatant_vfx_center(from_enemy)
	var end_p := _get_combatant_vfx_center(not from_enemy)
	var delta_v := end_p - start_p
	var dist := clampf(delta_v.length() + 20.0, 96.0, 240.0)
	var chain_sz := Vector2(dist, 48.0)
	var chain := PixelVfxSprite.new()
	var mid := (start_p + end_p) * 0.5
	chain.position = mid - chain_sz * 0.5
	chain.rotation = delta_v.angle() if delta_v.length_squared() > 1.0 else 0.0
	vfx_layer.add_child(chain)
	chain.stretch_mode = TextureRect.STRETCH_SCALE
	chain.play_sheet(FIRE_CHAIN_SHEET, 6, 16.0, tint, false, chain_sz, true, true)
	return chain


func play_micro_hit_stop(
	duration_sec: float = 0.05,
	punch_dir: Vector2 = Vector2.RIGHT,
	flash_tint: Color = Color(1.0, 1.0, 1.0, 0.24)
) -> void:
	if not is_inside_tree() or UIMotion.reduced_motion or reduced_screen_shake:
		return
	var stop_sec := clampf(duration_sec, 0.04, 0.06)
	if vfx_layer != null:
		_pause_vfx_tree(vfx_layer, stop_sec)
	play_impact_flash(flash_tint, 0.045)
	if stage_layer != null:
		if _shake_tween != null and _shake_tween.is_valid():
			_shake_tween.kill()
		var dir := punch_dir.normalized() if punch_dir.length_squared() > 0.01 else Vector2.RIGHT
		stage_layer.position = dir * 3.5
		_shake_tween = create_tween()
		_shake_tween.tween_interval(stop_sec)
		_shake_tween.tween_property(stage_layer, "position", Vector2.ZERO, 0.06)


func _pause_vfx_tree(node: Node, sec: float) -> void:
	if node is PixelVfxSprite:
		(node as PixelVfxSprite).pause(sec)
	for child in node.get_children():
		_pause_vfx_tree(child, sec)


func spawn_pixel_projectile(from_enemy: bool = false, tint: Color = Color("#7CE0FF")) -> PixelVfxSprite:
	if vfx_layer == null or not is_inside_tree() or UIMotion.reduced_motion:
		return null
	var orb := PixelVfxSprite.new()
	var sz := Vector2(30, 30)
	var start_p := _get_combatant_vfx_center(from_enemy) + Vector2(-12.0 if from_enemy else 12.0, -4.0)
	var end_p := _get_combatant_vfx_center(not from_enemy)
	orb.position = start_p - sz * 0.5
	vfx_layer.add_child(orb)
	orb.play_sheet("res://assets/sprites/effects/vfx_projectile_sheet.png", 4, 18.0, tint, from_enemy, sz, false)
	var tw := orb.create_tween()
	tw.tween_property(orb, "position", end_p - sz * 0.5, _dur(0.18))
	tw.tween_callback(orb.queue_free)
	return orb


func play_class_ultimate_vfx(class_id: String) -> void:
	if vfx_layer == null or not is_inside_tree():
		return
	play_impact_flash(UIDesignSystem.get_class_accent(class_id), _dur(0.24))
	play_screen_shake(5.0, _dur(0.22))
	match class_id:
		"ironclad":
			spawn_shield_aura()
			spawn_dust_puff(false, false)
			spawn_fire_chain(false, Color(1.0, 0.78, 0.42, 1.0))
			spawn_shockwave(true, Color(1.0, 0.72, 0.30, 1.0), Vector2(88, 44))
			spawn_sword_slash(true)
			spawn_critical_hit()
			play_micro_hit_stop(0.055, Vector2.RIGHT, Color(1.0, 0.94, 0.72, 0.26))
		"gilded_rogue":
			spawn_coin_burst()
			spawn_dust_puff(false, false)
			spawn_fire_chain(false, Color(1.0, 0.88, 0.38, 1.0))
			spawn_shockwave(true, Color(1.0, 0.90, 0.42, 1.0), Vector2(80, 40))
			spawn_sword_slash(true)
			play_micro_hit_stop(0.05, Vector2.RIGHT, Color(1.0, 0.96, 0.70, 0.24))
		"stormcaller":
			spawn_lightning_strike(true)
			spawn_pixel_projectile(false, Color("#7CE0FF"))
			spawn_shockwave(true, Color(0.62, 0.94, 1.0, 1.0), Vector2(88, 44))
			spawn_critical_hit()
			play_micro_hit_stop(0.05, Vector2.RIGHT, Color(0.75, 0.96, 1.0, 0.26))
		"paladin":
			spawn_healing_aura()
			spawn_shield_aura()
			spawn_fire_chain(false, Color(1.0, 0.95, 0.62, 1.0))
			spawn_shockwave(true, Color(1.0, 0.92, 0.55, 1.0), Vector2(84, 42))
			play_micro_hit_stop(0.05, Vector2.RIGHT, Color(1.0, 0.98, 0.78, 0.24))
		"warlock":
			spawn_curse_vfx(true, Color("#D882FF"))
			spawn_fire_chain(false, Color(0.86, 0.45, 1.0, 1.0))
			spawn_shockwave(true, Color(0.82, 0.48, 1.0, 1.0), Vector2(84, 42))
			spawn_pixel_projectile(false, Color("#C278FF"))
			spawn_critical_hit()
			play_micro_hit_stop(0.055, Vector2.RIGHT, Color(0.92, 0.70, 1.0, 0.24))
		_:
			spawn_fire_chain(false, Color.WHITE)
			spawn_shockwave(true, Color(1.0, 0.84, 0.42, 1.0), Vector2(80, 40))
			spawn_sword_slash(true)
			play_micro_hit_stop(0.05, Vector2.RIGHT)


func set_arena_mood(
	is_fever: bool,
	is_low_hp: bool,
	player_statuses: Dictionary = {},
	enemy_statuses: Dictionary = {}
) -> void:
	if _atmosphere_layer != null:
		_atmosphere_layer.set_mood(is_fever, is_low_hp, player_statuses, enemy_statuses)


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
	if _phase_tween != null and _phase_tween.is_valid():
		_phase_tween.kill()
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

	if player_animator != null:
		player_animator.speed_scale = animation_speed_scale
		if enemy_defeated:
			player_animator.set_state(CombatantAnimator.AnimState.VICTORY, 0.8)
		elif is_lightning or has_player_heal:
			player_animator.set_state(CombatantAnimator.AnimState.CAST, _dur(0.45))
		elif has_player_strike:
			player_animator.set_state(CombatantAnimator.AnimState.ATTACK, _dur(0.45))
		elif has_player_hit:
			player_animator.set_state(CombatantAnimator.AnimState.HURT, _dur(0.35))
	if enemy_animator != null:
		enemy_animator.speed_scale = animation_speed_scale
		if enemy_defeated:
			enemy_animator.set_state(CombatantAnimator.AnimState.DEFEAT)
		elif has_enemy_hit:
			enemy_animator.set_state(CombatantAnimator.AnimState.HURT, _dur(0.35))
		elif has_enemy_strike:
			enemy_animator.set_state(CombatantAnimator.AnimState.ATTACK, _dur(0.40))
		elif has_enemy_cast:
			enemy_animator.set_state(CombatantAnimator.AnimState.CAST, _dur(0.40))

	_spawn_exchange_floating_numbers(player_report, enemy_report)
	if has_player_heal:
		spawn_healing_aura()
	if has_player_block or (enemy_report != null and enemy_report.player_blocked > 0):
		spawn_shield_aura()
	if player_report != null and player_report.player_self_damage > 0:
		spawn_curse_vfx(false, Color("#E066FF"))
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

	# 1. Player attack sequence: distinct choreography per class (or Lightning cast).
	if has_player_strike:
		spawn_dust_puff(false, false)
		if active_player_class_id == "stormcaller" or active_player_class_id == "warlock":
			spawn_pixel_projectile(false, UIDesignSystem.get_class_accent(active_player_class_id))
		if player_animator != null:
			player_animator.play_attack_squash(_dur(0.08))
		_queue_class_attack_animation(is_lightning, is_high_power_lightning, is_crit)

		# Enemy impact flash + controlled critical hit-stop + knockback + screen shake.
		if has_enemy_hit or enemy_defeated:
			var flash_col := _enemy_hit_flash_color(is_lightning)
			_feedback_tween.tween_callback(func() -> void:
				spawn_dust_puff(true, true)
				if enemy_animator != null:
					enemy_animator.play_hit_flash(flash_col, _dur(0.12))
					if not enemy_defeated:
						enemy_animator.play_recoil(1.0, _dur(0.12))
				enemy_sprite.modulate = Color(0.75, 1.5, 2.2, 1.0) if is_lightning else Color(2.4, 2.4, 2.4, 1.0)
				if is_crit:
					HapticsHelper.heavy()
					spawn_critical_hit()
					spawn_shockwave(true, Color(1.0, 0.88, 0.40, 1.0), Vector2(76, 38))
					play_micro_hit_stop(0.055, Vector2.RIGHT, Color(1.0, 1.0, 1.0, 0.28))
					play_screen_shake(5.0, _dur(0.20))
				elif player_report.damage_to_enemy >= 18 or is_high_power_lightning:
					HapticsHelper.hit()
					play_micro_hit_stop(0.045, Vector2.RIGHT, Color(0.95, 0.98, 1.0, 0.22))
					play_screen_shake(3.0, _dur(0.14))
				else:
					HapticsHelper.hit()
			)
			if is_crit:
				_feedback_tween.tween_interval(_dur(0.055))
			if enemy_defeated:
				_feedback_tween.tween_callback(func() -> void:
					if enemy_animator != null:
						enemy_animator.play_death_dissolve(_dur(0.50), _enemy_shadow)
				)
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

	# 3. Enemy counter-attack: distinct choreography per mob/boss archetype + player hit knockback.
	if has_enemy_strike:
		_queue_enemy_attack_animation(has_player_hit)
	elif has_enemy_cast:
		last_enemy_attack_style = &"enemy_cast"
		var cast_tint := Color(1.3, 0.85, 0.55, 1.0) if active_enemy_behavior_id == &"ash_cultist" else Color(0.85, 0.78, 1.35, 1.0)
		_feedback_tween.tween_property(enemy_sprite, "position", Vector2(0.0, -7.0), _dur(0.08))
		_feedback_tween.parallel().tween_property(enemy_sprite, "modulate", cast_tint, _dur(0.08))
		_feedback_tween.tween_property(enemy_sprite, "position", Vector2.ZERO, _dur(0.10))
		_feedback_tween.parallel().tween_property(enemy_sprite, "modulate", Color.WHITE, _dur(0.10))
	elif has_player_hit:
		player_sprite.modulate = Color(1.0, 0.52, 0.52, 1.0)
		_feedback_tween.tween_property(player_sprite, "position", Vector2(-6.0, 0.0), _dur(0.06))
		_feedback_tween.tween_property(player_sprite, "position", Vector2.ZERO, _dur(0.10))
		_feedback_tween.parallel().tween_property(player_sprite, "modulate", Color.WHITE, _dur(0.12))


func _queue_class_attack_animation(is_lightning: bool, is_high_power_lightning: bool, is_crit: bool) -> void:
	if is_lightning or active_player_class_id == "stormcaller":
		last_player_attack_style = &"mage_arcane_bolt"
		_feedback_tween.tween_property(player_sprite, "position", Vector2(0.0, -7.0), _dur(0.07)) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_feedback_tween.parallel().tween_property(player_sprite, "modulate", Color(0.72, 1.05, 1.45, 1.0), _dur(0.07))
		_feedback_tween.tween_callback(func() -> void: spawn_lightning_strike(is_high_power_lightning or is_crit))
		_feedback_tween.tween_interval(_dur(0.06))
		return

	match active_player_class_id:
		"gilded_rogue":
			# Shadow-dash vanish -> stepped pixel ghost afterimage -> blink strike
			last_player_attack_style = &"rogue_shadow_dash"
			_feedback_tween.tween_callback(func() -> void: _spawn_pixel_afterimage(player_sprite, Color(0.65, 0.35, 0.85, 0.55)))
			_feedback_tween.tween_property(player_sprite, "modulate", Color(0.55, 0.35, 0.75, 0.35), _dur(0.05))
			_feedback_tween.parallel().tween_property(player_sprite, "position", Vector2(-6.0, -2.0), _dur(0.05))
			_feedback_tween.tween_callback(func() -> void:
				_spawn_pixel_afterimage(player_sprite, Color(0.95, 0.35, 0.55, 0.50))
				spawn_sword_slash(is_crit)
			)
			_feedback_tween.tween_property(player_sprite, "position", Vector2(28.0, 0.0), _dur(0.06)) \
				.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_feedback_tween.parallel().tween_property(player_sprite, "modulate", Color(1.35, 0.85, 0.95, 1.0), _dur(0.06))
			_feedback_tween.parallel().tween_property(player_sprite, "rotation_degrees", 16.0, _dur(0.06))
		"paladin":
			# Radiant golden lift -> pixel afterimage -> sacred smite lunge + golden slash
			last_player_attack_style = &"paladin_holy_smite"
			_feedback_tween.tween_callback(func() -> void: _spawn_pixel_afterimage(player_sprite, Color(1.0, 0.88, 0.40, 0.50)))
			_feedback_tween.tween_property(player_sprite, "position", Vector2(-4.0, -5.0), _dur(0.07)) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_feedback_tween.parallel().tween_property(player_sprite, "modulate", Color(1.42, 1.30, 0.72, 1.0), _dur(0.07))
			_feedback_tween.tween_callback(func() -> void: spawn_sword_slash(true))
			_feedback_tween.tween_property(player_sprite, "position", Vector2(20.0, 0.0), _dur(0.08)) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_feedback_tween.parallel().tween_property(player_sprite, "rotation_degrees", 10.0, _dur(0.08))
		"warlock":
			# Levitating void-crimson hex chant -> dark curse bolt
			last_player_attack_style = &"warlock_hex_blast"
			_feedback_tween.tween_property(player_sprite, "position", Vector2(-3.0, -6.0), _dur(0.07)) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_feedback_tween.parallel().tween_property(player_sprite, "modulate", Color(1.30, 0.50, 1.45, 1.0), _dur(0.07))
			_feedback_tween.tween_callback(func() -> void: spawn_lightning_strike(is_crit))
			_feedback_tween.tween_interval(_dur(0.06))
		_:
			# Knight (Ironclad): Heavy broadsword windup -> crushing cleave lunge
			last_player_attack_style = &"knight_heavy_cleave"
			_feedback_tween.tween_property(player_sprite, "position", Vector2(-8.0, 0.0), _dur(0.065)) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_feedback_tween.parallel().tween_property(player_sprite, "rotation_degrees", -10.0, _dur(0.065))
			_feedback_tween.parallel().tween_property(player_sprite, "scale", Vector2(0.94, 1.06), _dur(0.065))
			_feedback_tween.tween_callback(func() -> void: spawn_sword_slash(is_crit))
			_feedback_tween.tween_property(player_sprite, "position", Vector2(18.0, 0.0), _dur(0.08)) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_feedback_tween.parallel().tween_property(player_sprite, "rotation_degrees", 12.0, _dur(0.08))
			_feedback_tween.parallel().tween_property(player_sprite, "scale", Vector2(1.06, 0.95), _dur(0.08))


func _spawn_pixel_afterimage(src_sprite: TextureRect, tint: Color) -> void:
	if vfx_layer == null or src_sprite == null or src_sprite.texture == null or not is_inside_tree():
		return
	var ghost := TextureRect.new()
	ghost.texture = src_sprite.texture
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ghost.flip_h = src_sprite.flip_h
	ghost.size = src_sprite.size
	ghost.position = src_sprite.get_global_rect().position - vfx_layer.get_global_rect().position
	ghost.modulate = tint
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vfx_layer.add_child(ghost)
	var gtw := ghost.create_tween()
	gtw.tween_interval(0.05)
	gtw.tween_property(ghost, "modulate:a", tint.a * 0.45, 0.0)
	gtw.tween_interval(0.05)
	gtw.tween_callback(ghost.queue_free)


func _queue_enemy_attack_animation(has_player_hit: bool) -> void:
	match active_enemy_behavior_id:
		&"venom_scorpion", &"canyon_stalker":
			# Agile twin-jab double-hop
			last_enemy_attack_style = &"agile_twin_jab"
			var tint := Color(0.70, 1.35, 0.72, 1.0) if active_enemy_behavior_id == &"venom_scorpion" else Color(1.25, 0.95, 0.75, 1.0)
			var slash_col := Color(0.55, 1.0, 0.58, 1.0) if active_enemy_behavior_id == &"venom_scorpion" else Color(1.0, 0.84, 0.52, 1.0)
			_feedback_tween.tween_callback(func() -> void: spawn_dust_puff(true, true))
			_feedback_tween.tween_property(enemy_sprite, "position", Vector2(-14.0, -3.0), _dur(0.05))
			_feedback_tween.parallel().tween_property(enemy_sprite, "modulate", tint, _dur(0.05))
			_feedback_tween.tween_property(enemy_sprite, "position", Vector2(-5.0, 0.0), _dur(0.04))
			_feedback_tween.tween_callback(func() -> void: spawn_enemy_slash(slash_col, false))
			_feedback_tween.tween_property(enemy_sprite, "position", Vector2(-20.0, -2.0), _dur(0.05))
		&"ash_cultist", &"hexweaver_archon":
			# Floating arcane caster blast
			last_enemy_attack_style = &"caster_spell_surge"
			var c_tint := Color(1.4, 0.82, 0.48, 1.0) if active_enemy_behavior_id == &"ash_cultist" else Color(0.88, 0.75, 1.45, 1.0)
			var orb_col := Color("#FF8C38") if active_enemy_behavior_id == &"ash_cultist" else Color("#C478FF")
			_feedback_tween.tween_property(enemy_sprite, "position", Vector2(0.0, -8.0), _dur(0.07))
			_feedback_tween.parallel().tween_property(enemy_sprite, "modulate", c_tint, _dur(0.07))
			_feedback_tween.tween_callback(func() -> void:
				spawn_pixel_projectile(true, orb_col)
				spawn_curse_vfx(false, orb_col)
			)
			_feedback_tween.tween_property(enemy_sprite, "position", Vector2(-10.0, -4.0), _dur(0.06))
		&"crypt_boneguard":
			# Armored shield-stomp slam
			last_enemy_attack_style = &"shield_stomp"
			_feedback_tween.tween_property(enemy_sprite, "position", Vector2(4.0, -5.0), _dur(0.06))
			_feedback_tween.tween_callback(func() -> void:
				spawn_dust_puff(true, true)
				spawn_enemy_slash(Color(0.86, 0.92, 1.0, 1.0), true)
				spawn_shockwave(false, Color(0.82, 0.90, 1.0, 1.0), Vector2(72, 36))
			)
			_feedback_tween.tween_property(enemy_sprite, "position", Vector2(-16.0, 0.0), _dur(0.07)) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		&"skullvault_warden", &"gilded_automaton", &"boss_warden", &"boss_automaton", &"boss_croupier":
			# Boss intimidation swell + crimson/gold/emerald heavy slam + fiery chain & shockwave
			last_enemy_attack_style = &"boss_heavy_slam"
			var b_tint := Color(0.68, 1.45, 0.95, 1.0) if active_enemy_behavior_id == &"boss_croupier" else (Color(1.45, 0.65, 0.65, 1.0) if (active_enemy_behavior_id == &"skullvault_warden" or active_enemy_behavior_id == &"boss_warden") else Color(1.45, 1.25, 0.60, 1.0))
			var vfx_col := Color(0.45, 1.0, 0.72, 1.0) if active_enemy_behavior_id == &"boss_croupier" else (Color(1.0, 0.36, 0.36, 1.0) if (active_enemy_behavior_id == &"skullvault_warden" or active_enemy_behavior_id == &"boss_warden") else Color(1.0, 0.84, 0.36, 1.0))
			_feedback_tween.tween_property(enemy_sprite, "scale", Vector2(1.14, 1.14), _dur(0.07))
			_feedback_tween.parallel().tween_property(enemy_sprite, "modulate", b_tint, _dur(0.07))
			_feedback_tween.tween_callback(func() -> void:
				spawn_dust_puff(true, true)
				spawn_fire_chain(true, vfx_col)
				spawn_enemy_slash(vfx_col, true)
				spawn_shockwave(false, vfx_col, Vector2(88, 44))
			)
			_feedback_tween.tween_property(enemy_sprite, "position", Vector2(-22.0, 0.0), _dur(0.08)) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_:
			# Melee raider overhead windup -> forward slash lunge
			last_enemy_attack_style = &"melee_raider_lunge"
			_feedback_tween.tween_property(enemy_sprite, "position", Vector2(6.0, 0.0), _dur(0.05))
			_feedback_tween.parallel().tween_property(enemy_sprite, "rotation_degrees", 8.0, _dur(0.05))
			_feedback_tween.tween_callback(func() -> void:
				spawn_dust_puff(true, true)
				spawn_enemy_slash(Color(1.0, 0.56, 0.44, 1.0), false)
			)
			_feedback_tween.tween_property(enemy_sprite, "position", Vector2(-16.0, 0.0), _dur(0.08)) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_feedback_tween.parallel().tween_property(enemy_sprite, "rotation_degrees", -8.0, _dur(0.08))

	if has_player_hit:
		var is_boss_slam := last_enemy_attack_style == &"boss_heavy_slam"
		var is_heavy_stomp := last_enemy_attack_style == &"shield_stomp"
		var shake_amt := 4.5 if is_boss_slam else (3.2 if is_heavy_stomp else 2.5)
		_feedback_tween.tween_callback(func() -> void:
			spawn_dust_puff(false, false)
			if player_animator != null:
				player_animator.play_hit_flash(Color(1.0, 0.35, 0.35, 1.0), _dur(0.12))
				player_animator.play_recoil(-1.0, _dur(0.12))
			player_sprite.modulate = Color(1.0, 0.52, 0.52, 1.0)
			if is_boss_slam:
				HapticsHelper.heavy()
				play_micro_hit_stop(0.055, Vector2.LEFT, Color(1.0, 0.72, 0.72, 0.28))
			elif is_heavy_stomp:
				HapticsHelper.hit()
				play_micro_hit_stop(0.042, Vector2.LEFT, Color(1.0, 0.85, 0.85, 0.20))
			play_screen_shake(shake_amt, _dur(0.12))
		)
		if is_boss_slam:
			_feedback_tween.tween_interval(_dur(0.05))
		_feedback_tween.tween_property(player_sprite, "position", Vector2(-8.0, 0.0), _dur(0.06))
		_feedback_tween.parallel().tween_property(enemy_sprite, "position", Vector2.ZERO, _dur(0.10))
		_feedback_tween.parallel().tween_property(enemy_sprite, "rotation_degrees", 0.0, _dur(0.10))
		_feedback_tween.parallel().tween_property(enemy_sprite, "scale", Vector2.ONE, _dur(0.10))
		_feedback_tween.parallel().tween_property(enemy_sprite, "modulate", Color.WHITE, _dur(0.10))
		_feedback_tween.tween_property(player_sprite, "position", Vector2.ZERO, _dur(0.10))
		_feedback_tween.parallel().tween_property(player_sprite, "modulate", Color.WHITE, _dur(0.12))
	else:
		_feedback_tween.tween_property(enemy_sprite, "position", Vector2.ZERO, _dur(0.10))
		_feedback_tween.parallel().tween_property(enemy_sprite, "rotation_degrees", 0.0, _dur(0.10))
		_feedback_tween.parallel().tween_property(enemy_sprite, "scale", Vector2.ONE, _dur(0.10))
		_feedback_tween.parallel().tween_property(enemy_sprite, "modulate", Color.WHITE, _dur(0.10))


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
	if _inspect_banner_tween != null and _inspect_banner_tween.is_valid():
		_inspect_banner_tween.kill()
		_inspect_banner_tween = null
	if vfx_layer == null:
		return
	for child in vfx_layer.get_children():
		if child.name == "InspectBanner":
			child.visible = false
		elif child.name != "SummaryAnchor":
			child.queue_free()


func _kill_arena_tweens() -> void:
	for tw in [_intro_tween, _feedback_tween, _phase_tween, _shake_tween, _summary_tween, _partner_hit_tween, _intent_pulse_tween, _companion_bob_tween, _inspect_banner_tween]:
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


func play_boss_intro_banner(boss_name: String, floor_num: int) -> void:
	if vfx_layer == null or not is_inside_tree():
		return
	var banner := PanelContainer.new()
	banner.name = "BossIntroBanner"
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIDesignSystem.style_card(banner, UIPalette.ACCENT_CRIMSON_HOVER, Color(0.14, 0.05, 0.08, 0.96), 12, 6)
	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 2)
	banner.add_child(vbox)

	var sub := Label.new()
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	sub.add_theme_color_override("font_color", UIPalette.TEXT_HP)
	sub.text = "FLOOR %d BOSS ENCOUNTER" % maxi(1, floor_num)
	vbox.add_child(sub)

	var title := Label.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	title.text = boss_name.to_upper()
	vbox.add_child(title)

	banner.custom_minimum_size = Vector2(248, 44)
	vfx_layer.add_child(banner)
	var cx := (vfx_layer.size.x - 248.0) * 0.5
	var cy := maxf(24.0, (vfx_layer.size.y - 44.0) * 0.42)
	banner.position = Vector2(cx, cy - 16.0)
	banner.modulate = Color(1, 1, 1, 0)
	var spd := maxf(0.5, animation_speed_scale)
	var tw := banner.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "position:y", cy, 0.16 / spd)
	tw.parallel().tween_property(banner, "modulate:a", 1.0, 0.14 / spd)
	tw.tween_interval(1.15 / spd)
	tw.tween_property(banner, "modulate:a", 0.0, 0.22 / spd)
	tw.tween_callback(banner.queue_free)


func show_relic_trigger_toast(title: String, icon_tex: Texture2D = null) -> void:
	if vfx_layer == null or not is_inside_tree() or title.is_empty():
		return
	var pill := PanelContainer.new()
	pill.name = "RelicTriggerToast"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(Color("#2B1F3D"), UIPalette.FOCUS_GOLD, 2, 0, 6, 3)
	)
	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 4)
	pill.add_child(hbox)

	if icon_tex != null:
		var ic := TextureRect.new()
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.custom_minimum_size = Vector2(14, 14)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.texture = icon_tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hbox.add_child(ic)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", UIDesignSystem.FONT_FLOOR)
	lbl.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	lbl.text = title
	hbox.add_child(lbl)

	vfx_layer.add_child(pill)
	var start_pos := Vector2(12.0, 32.0)
	pill.position = start_pos
	var spd := maxf(0.5, animation_speed_scale)
	var tw := pill.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(pill, "position:y", start_pos.y - 14.0, 0.22 / spd)
	tw.tween_interval(0.85 / spd)
	tw.tween_property(pill, "modulate:a", 0.0, 0.20 / spd)
	tw.tween_callback(pill.queue_free)


class _OvalShadow extends Control:
	var _foot_cx_frac: float = 0.5
	var _foot_w_frac: float = 0.55
	var _foot_y_frac: float = 0.96

	func sync_to_sprite(sprite: TextureRect) -> void:
		_foot_cx_frac = 0.5
		_foot_w_frac = 0.55
		_foot_y_frac = 0.96
		if sprite != null and sprite.texture != null:
			var img: Image = sprite.texture.get_image()
			if img != null and img.get_width() > 0 and img.get_height() > 0:
				var w := img.get_width()
				var h := img.get_height()
				var max_y := -1
				for y in range(h - 1, -1, -1):
					for x in range(w):
						if img.get_pixel(x, y).a > 0.2:
							max_y = y
							break
					if max_y >= 0:
						break
				if max_y >= 0:
					var band_top := maxi(0, max_y - maxi(2, int(h * 0.22)))
					var min_x := w
					var max_x := -1
					for y in range(band_top, max_y + 1):
						for x in range(w):
							if img.get_pixel(x, y).a > 0.2:
								min_x = mini(min_x, x)
								max_x = maxi(max_x, x)
					if max_x >= min_x:
						var cx := (float(min_x + max_x) * 0.5 + 0.5) / float(w)
						if sprite.flip_h:
							cx = 1.0 - cx
						_foot_cx_frac = clampf(cx, 0.25, 0.75)
						_foot_w_frac = clampf(float(max_x - min_x + 1) / float(w) * 1.08, 0.36, 0.78)
						_foot_y_frac = clampf(float(max_y + 1) / float(h), 0.75, 1.0)
		queue_redraw()

	func _draw() -> void:
		var cx := floorf(size.x * _foot_cx_frac)
		var cy := floorf(size.y * _foot_y_frac)
		var sw := floorf(clampf(size.x * _foot_w_frac, 18.0, 44.0) * 0.5) * 2.0
		var col_outer := Color(0.06, 0.04, 0.09, 0.30)
		var col_inner := Color(0.04, 0.03, 0.07, 0.44)
		# Crisp 3-row pixel-art oval shadow anchored right under the feet
		draw_rect(Rect2(cx - sw * 0.5 + 4.0, cy - 3.0, maxf(8.0, sw - 8.0), 6.0), col_outer, true)
		draw_rect(Rect2(cx - sw * 0.5, cy - 1.0, sw, 2.0), col_outer, true)
		draw_rect(Rect2(cx - sw * 0.5 + 6.0, cy - 1.0, maxf(6.0, sw - 12.0), 2.0), col_inner, true)
