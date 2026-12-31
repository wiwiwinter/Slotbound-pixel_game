extends PanelContainer
class_name SlotMachinePanel

signal spin_started
signal reroll_started
signal blood_reroll_requested(hp_cost: int)
signal reel_landed(reel_index: int, window: Array[SlotSymbolData])
signal spin_completed(result: SlotSpinResult)
signal hold_toggled(reel_index: int, is_held: bool)
signal ultimate_requested

enum ViewState { LOADING, READY, EMPTY, ERROR }

const SlotMachineOverlays = preload("res://scripts/ui/slot_machine_overlays.gd")
const MAX_SIMULTANEOUS_HOLDS := 2
const WAGER_GOLD_COST := 10
const BLOOD_REROLL_HP_COST := 6

@export var probability_config: SlotProbabilityConfig
@export var first_reel_spin_time: float = 0.22
@export var reel_stop_stagger: float = 0.09

@onready var header_bar: PanelContainer = %CabinetHeader
@onready var charges_tag: Label = %ReelsTag
@onready var ultimate_button: Button = %UltimateButton
@onready var status_tag: Label = %CostTag
@onready var reel_well: PanelContainer = %ReelWell
@onready var reel_controllers: Array[ReelColumnController] = [%ReelCol0, %ReelCol1, %ReelCol2]
@onready var hold_row: HBoxContainer = %HoldRow
@onready var hold_buttons: Array[Button] = [%HoldBtn0, %HoldBtn1, %HoldBtn2]
@onready var lever_button: Button = %LeverButton
@onready var lever_animation: LeverAnimation = %LeverAnimation
@onready var spin_button: Button = %SpinButton
@onready var wager_button: Button = %WagerButton
@onready var reroll_button: Button = %RerollButton
@onready var readout_panel: PanelContainer = %ReadoutPanel
@onready var readout_label: Label = %ReadoutLabel
@onready var sfx_hooks: SfxHooks = %SfxHooks

var current_state: ViewState = ViewState.READY
var rng := RandomNumberGenerator.new()
var relic_manager: RelicManager = null

var is_spinning: bool = false
var combat_locked: bool = false
var is_last_spin_reroll: bool = false
var is_last_spin_nudge: bool = false
var wager_armed: bool = false
var multi_line_enabled: bool = false
var _player_gold_cache: int = 0
var _player_hp_cache: int = 50
var spin_count: int = 0
var last_result: SlotSpinResult = null

var held_reels: Array[bool] = [false, false, false]
var hold_charges: int = 2
var reroll_charges: int = 1
var nudge_charges: int = 1
var nudge_armed: bool = false
var no_skull_next_spin: bool = false
var last_spin_had_near_miss_tension: bool = false
var free_wager_available: bool = false

var _pending_windows: Array = []
var _spinning_queue: Array[int] = []
var _current_leading_reel: int = -1
var _focus_restore_target: Control = null
var _next_stop_reel_idx: int = -1
var _stop_delay_remaining: float = 0.0
var _combo_flash_tween: Tween
var _ult_pulse_tween: Tween
var _was_ult_ready: bool = false
var _lever_drag_start_y: float = -1.0
var _reel_swipe_start_y: float = -1.0
var nudge_button: Button = null
var _ult_meter_display: SlotMachineOverlays.UltimateMeterDisplay = null
var _spin_glint_fx: SlotMachineOverlays.SpinGlintFx = null
var _payline_overlay: SlotMachineOverlays.PaylineBarOverlay = null
var _payline_pulse_tween: Tween


func _ready() -> void:
	set_process(false)
	if probability_config == null:
		probability_config = load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	rng.randomize()
	_apply_styles()
	_connect_signals()
	_initialize_reels()
	reset_battle_charges(2, 1)
	set_view_state(ViewState.READY)


func bind_relic_manager(rm: RelicManager) -> void:
	relic_manager = rm


func set_lever_on_left(on_left: bool) -> void:
	if lever_button == null or lever_button.get_parent() == null:
		return
	var body_row := lever_button.get_parent()
	body_row.move_child(lever_button, 0 if on_left else body_row.get_child_count() - 1)


func _apply_styles() -> void:
	# Clean 9-slice weathered iron & antique brass Slot Machine Chassis (zero black boxes, zero mockup ghosts!)
	var chassis_tex := UIDesignSystem.get_kit_tex("slot_cabinet_chassis.png")
	if chassis_tex != null:
		var ch_sb := StyleBoxTexture.new()
		ch_sb.texture = chassis_tex
		ch_sb.texture_margin_left = 10.0
		ch_sb.texture_margin_right = 10.0
		ch_sb.texture_margin_top = 10.0
		ch_sb.texture_margin_bottom = 10.0
		ch_sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		ch_sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		ch_sb.content_margin_left = 14.0
		ch_sb.content_margin_right = 14.0
		ch_sb.content_margin_top = 8.0
		ch_sb.content_margin_bottom = 9.0
		add_theme_stylebox_override("panel", ch_sb)
	else:
		UIDesignSystem.style_cabinet_panel(self, 6, 4)

	# Clean recessed dark-iron header well holding HOLD/REROLL, Hero Medallion, and 5-Gem Ult Tray
	var hdr_sb := UIPalette.make_pixel_box(Color("#1A141E"), Color("#8C6834"), 2, 0, 6, 2)
	header_bar.add_theme_stylebox_override("panel", hdr_sb)
	var body_row := get_node_or_null("CabinetVBox/MachineBodyRow") as HBoxContainer
	if body_row != null:
		body_row.add_theme_constant_override("separation", 4)
	if lever_button != null:
		lever_button.custom_minimum_size = Vector2(44, 122)
		lever_button.text = ""
		lever_button.tooltip_text = ""
	# Clean antique-brass framed recessed reel bay (exact symmetry, zero leftover mockup ghosts!)
	var well_sb := UIPalette.make_pixel_box(Color("#181216"), Color("#A67A36"), 3, 0, 6, 4)
	well_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	reel_well.add_theme_stylebox_override("panel", well_sb)
	var well_row := reel_well.get_node_or_null("WellRow") as HBoxContainer
	if well_row != null:
		well_row.add_theme_constant_override("separation", 5)
	# Replace plain ASCII '<' '>' labels with zero-width placeholders; _PaylineBarOverlay draws sculpted brass diamonds.
	for mark_name in ["WellRow/LeftPaylineMark", "WellRow/RightPaylineMark"]:
		var mk := reel_well.get_node_or_null(mark_name) as Label
		if mk != null:
			mk.text = ""
			mk.custom_minimum_size = Vector2(0, 0)
			mk.visible = false
	if reel_well != null and _payline_overlay == null:
		_payline_overlay = SlotMachineOverlays.PaylineBarOverlay.new()
		_payline_overlay.name = "PaylineBarOverlay"
		reel_well.add_child(_payline_overlay)
	_refresh_reel_column_borders()

	readout_panel.custom_minimum_size = Vector2(0, 20)
	var readout_sb := UIPalette.make_pixel_box(Color("#15101A"), Color("#6E5328"), 1, 0, 6, 2)
	readout_panel.add_theme_stylebox_override("panel", readout_sb)
	if readout_label != null:
		readout_label.add_theme_color_override("font_color", Color("#F4E8C6"))
		readout_label.add_theme_color_override("font_outline_color", Color("#140F1C"))
		readout_label.add_theme_constant_override("outline_size", 2)
	# Order bottom action bar to match mockup: [ BET ] [ SPIN REELS ] [ REROLL ] [ NUDGE ]
	if wager_button != null and spin_button != null and wager_button.get_parent() == spin_button.get_parent():
		var action_row := wager_button.get_parent() as HBoxContainer
		if action_row != null:
			action_row.add_theme_constant_override("separation", 4)
		wager_button.custom_minimum_size = Vector2(56, 44)
		spin_button.custom_minimum_size = Vector2(96, 44)
		reroll_button.custom_minimum_size = Vector2(64, 44)
		wager_button.get_parent().move_child(wager_button, 0)
		wager_button.get_parent().move_child(spin_button, 1)
	_apply_lever_button_styles()
	charges_tag.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	status_tag.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	UIDesignSystem.apply_number_font(charges_tag, 11)
	UIDesignSystem.apply_number_font(ultimate_button, 11)
	UIDesignSystem.apply_number_font(wager_button, 10)
	UIDesignSystem.apply_number_font(reroll_button, 10)
	UIDesignSystem.apply_number_font(readout_label, 10)
	_style_deck_plate_button(spin_button, "btn_deck_spin.png", Color("#1C1018"), false)
	spin_button.add_theme_font_size_override("font_size", 12)
	_style_deck_plate_button(wager_button, "btn_deck_bet.png", Color("#F0E6D2"), false)
	_style_deck_plate_button(reroll_button, "btn_deck_reroll.png", Color("#F0E6D2"), false)
	UIDesignSystem.attach_press_feedback(spin_button)
	UIDesignSystem.attach_press_feedback(reroll_button)
	UIDesignSystem.attach_press_feedback(wager_button)
	for hb in hold_buttons:
		UIDesignSystem.attach_press_feedback(hb)


func _style_deck_plate_button(btn: Button, tex_name: String, _font_col: Color, gold_glow: bool) -> void:
	if btn == null:
		return
	var variant := &"stone"
	if tex_name == "btn_deck_spin.png":
		variant = &"primary"
	elif gold_glow:
		variant = &"selected" if tex_name == "btn_deck_nudge.png" else &"amber"
	UIDesignSystem.style_button(btn, variant)
	for st_name in ["normal", "hover", "focus", "pressed", "disabled"]:
		var sb := btn.get_theme_stylebox(st_name)
		if sb != null:
			var dup := sb.duplicate()
			dup.content_margin_left = 6.0
			dup.content_margin_right = 6.0
			btn.add_theme_stylebox_override(st_name, dup)
	if tex_name == "btn_deck_spin.png":
		btn.add_theme_color_override("font_disabled_color", Color("#2A1B14"))


func _apply_lever_button_styles() -> void:
	# Transparent hit target so the painted 3-frame brass mechanical lever mounts directly onto the chassis wall!
	var empty_lv := StyleBoxEmpty.new()
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		lever_button.add_theme_stylebox_override(state_name, empty_lv)


func _connect_signals() -> void:
	lever_button.pressed.connect(func() -> void: request_spin(lever_button))
	lever_button.gui_input.connect(_on_lever_gui_input)
	spin_button.pressed.connect(func() -> void: request_spin(spin_button))
	wager_button.pressed.connect(toggle_wager)
	reroll_button.pressed.connect(func() -> void: request_reroll(reroll_button))
	if ultimate_button != null:
		UIDesignSystem.attach_press_feedback(ultimate_button)
		if _ult_meter_display == null:
			_ult_meter_display = SlotMachineOverlays.UltimateMeterDisplay.new()
			_ult_meter_display.name = "UltimateMeterDisplay"
			ultimate_button.add_child(_ult_meter_display)
		ultimate_button.pressed.connect(func() -> void:
			if not is_spinning and not combat_locked:
				ultimate_requested.emit()
		)
	if spin_button != null and _spin_glint_fx == null:
		_spin_glint_fx = SlotMachineOverlays.SpinGlintFx.new()
		_spin_glint_fx.name = "SpinGlintFx"
		spin_button.add_child(_spin_glint_fx)
	_start_payline_marker_pulse()
	if lever_animation != null:
		lever_animation.pull_impacted.connect(_on_lever_pull_impacted)
	if reel_well != null:
		reel_well.gui_input.connect(_on_reel_well_gui_input)
	_ensure_nudge_button()
	for idx in range(hold_buttons.size()):
		hold_buttons[idx].pressed.connect(func() -> void: toggle_reel_hold(idx))
	for idx in range(reel_controllers.size()):
		var rc := reel_controllers[idx]
		rc.reel_index = idx
		rc.reel_ticked.connect(_on_reel_ticked)
		rc.reel_stopped.connect(_on_single_reel_stopped)
		rc.symbol_tapped.connect(_on_reel_symbol_tapped)


func _ensure_nudge_button() -> void:
	if nudge_button != null or reroll_button == null or reroll_button.get_parent() == null:
		return
	nudge_button = Button.new()
	nudge_button.name = "NudgeButton"
	nudge_button.custom_minimum_size = Vector2(54, 44)
	UIDesignSystem.apply_number_font(nudge_button, 10)
	nudge_button.text = "Nudge 1"
	nudge_button.tooltip_text = "Arm Nudge: tap top or bottom symbol of a reel to pull it onto the center line"
	_style_deck_plate_button(nudge_button, "btn_deck_nudge.png", Color("#F0E6D2"), false)
	UIDesignSystem.attach_press_feedback(nudge_button)
	nudge_button.pressed.connect(toggle_nudge_mode)
	reroll_button.get_parent().add_child(nudge_button)


func _on_reel_well_gui_input(event: InputEvent) -> void:
	if is_spinning or combat_locked or current_state != ViewState.READY:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_reel_swipe_start_y = mb.position.y
			else:
				if _reel_swipe_start_y >= 0.0 and (mb.position.y - _reel_swipe_start_y) >= 26.0:
					request_spin(spin_button)
				_reel_swipe_start_y = -1.0
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_reel_swipe_start_y = st.position.y
		else:
			if _reel_swipe_start_y >= 0.0 and (st.position.y - _reel_swipe_start_y) >= 26.0:
				request_spin(spin_button)
			_reel_swipe_start_y = -1.0


func _initialize_reels() -> void:
	if probability_config == null or probability_config.symbols.size() < 9:
		set_view_state(ViewState.ERROR, "Symbol definitions missing in probability_config.")
		return
	var initial_ids := [
		[&"shield", &"sword", &"potion"],
		[&"gold", &"wild", &"heart"],
		[&"diamond", &"lightning", &"skull"],
	]
	for col_idx in range(3):
		var win: Array[SlotSymbolData] = []
		for row_idx in range(3):
			var sym := probability_config.get_symbol_by_id(initial_ids[col_idx][row_idx])
			win.append(sym if sym != null else probability_config.symbols[0])
		reel_controllers[col_idx].setup_initial_window(win, probability_config, rng)


func refresh_symbol_boost_indicators() -> void:
	for rc in reel_controllers:
		rc.refresh_boost_indicators()


func show_symbol_tooltip(reel_idx: int, row_idx: int = 1) -> void:
	if reel_idx < 0 or reel_idx >= reel_controllers.size():
		return
	var win := reel_controllers[reel_idx].current_window
	if row_idx < 0 or row_idx >= win.size():
		return
	var sym := win[row_idx]
	if sym == null:
		return
	status_tag.text = SymbolGuide.get_role(sym.symbol_id)
	status_tag.add_theme_color_override("font_color", SymbolGuide.get_role_color(status_tag.text))
	readout_label.text = SymbolGuide.describe(sym, probability_config)
	readout_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)


func _on_reel_symbol_tapped(reel_idx: int, row_idx: int, _symbol: SlotSymbolData) -> void:
	if is_spinning:
		return
	if nudge_armed and nudge_charges > 0 and last_result != null:
		var dir := 1 if row_idx == 0 else -1
		if nudge_reel(reel_idx, dir):
			return
	# Tap a reel to toggle Hold (with lock badge) and show symbol info in readout.
	if not combat_locked and current_state == ViewState.READY:
		toggle_reel_hold(reel_idx)
	show_symbol_tooltip(reel_idx, row_idx)
	sfx_hooks.play_cue(&"reel_tick", 1.12)


func show_combat_outcome_cue(player_report: CombatActionReport) -> void:
	if player_report == null:
		return
	if not player_report.jackpot_name.is_empty():
		status_tag.text = "JACKPOT!"
		status_tag.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	elif player_report.was_critical_hit:
		status_tag.text = "CRITICAL!"
		status_tag.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	elif player_report.player_self_damage > 0:
		status_tag.text = "CURSED!"
		status_tag.add_theme_color_override("font_color", UIPalette.TEXT_HP)
	elif player_report.player_healed > 0:
		status_tag.text = "HEALED"
		status_tag.add_theme_color_override("font_color", Color("#9BE3A8"))
	elif player_report.player_block_gained > 0 and player_report.enemy_hp_lost == 0:
		status_tag.text = "DEFENDED"
		status_tag.add_theme_color_override("font_color", UIPalette.TEXT_MANA)


func set_animation_speed(speed_mult: float) -> void:
	var s := clampf(speed_mult, 0.5, 3.0)
	first_reel_spin_time = 0.22 / s
	reel_stop_stagger = 0.09 / s
	for rc in reel_controllers:
		rc.spin_speed_px = 560.0 * s
		rc.stop_speed_px = 460.0 * s


func play_jackpot_glow() -> void:
	if not is_inside_tree():
		return
	if _combo_flash_tween != null and _combo_flash_tween.is_valid():
		_combo_flash_tween.kill()
	var gold_glow := Color(1.30, 1.22, 0.85, 1.0)
	reel_well.modulate = gold_glow
	header_bar.modulate = gold_glow
	readout_panel.modulate = gold_glow
	_combo_flash_tween = create_tween()
	_combo_flash_tween.tween_property(reel_well, "modulate", Color.WHITE, 0.32)
	_combo_flash_tween.parallel().tween_property(header_bar, "modulate", Color.WHITE, 0.32)
	_combo_flash_tween.parallel().tween_property(readout_panel, "modulate", Color.WHITE, 0.32)


func _exit_tree() -> void:
	if _ult_pulse_tween != null and _ult_pulse_tween.is_valid():
		_ult_pulse_tween.kill()
		_ult_pulse_tween = null
	if _combo_flash_tween != null and _combo_flash_tween.is_valid():
		_combo_flash_tween.kill()
		_combo_flash_tween = null
	if _payline_pulse_tween != null and _payline_pulse_tween.is_valid():
		_payline_pulse_tween.kill()
		_payline_pulse_tween = null


func _start_payline_marker_pulse() -> void:
	if UIMotion.reduced_motion or not is_inside_tree():
		return
	var left_mark := get_node_or_null("CabinetVBox/MachineBodyRow/ReelWell/WellRow/LeftPaylineMark") as Label
	var right_mark := get_node_or_null("CabinetVBox/MachineBodyRow/ReelWell/WellRow/RightPaylineMark") as Label
	if left_mark == null or right_mark == null:
		return
	left_mark.add_theme_color_override("font_color", UIPalette.FOCUS_GOLD)
	right_mark.add_theme_color_override("font_color", UIPalette.FOCUS_GOLD)
	if _payline_pulse_tween != null and _payline_pulse_tween.is_valid():
		_payline_pulse_tween.kill()
	_payline_pulse_tween = create_tween().set_loops()
	_payline_pulse_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_payline_pulse_tween.tween_property(left_mark, "modulate", Color(1.0, 0.92, 0.55, 1.0), 0.75)
	_payline_pulse_tween.parallel().tween_property(right_mark, "modulate", Color(1.0, 0.92, 0.55, 1.0), 0.75)
	_payline_pulse_tween.tween_property(left_mark, "modulate", Color(0.65, 0.56, 0.36, 0.75), 0.75)
	_payline_pulse_tween.parallel().tween_property(right_mark, "modulate", Color(0.65, 0.56, 0.36, 0.75), 0.75)


func update_ultimate_button(charge: int, max_charge: int, class_id: String = "ironclad") -> void:
	if ultimate_button == null:
		return
	var clamped := clampi(charge, 0, max_charge)
	var ready := clamped >= max_charge and not is_spinning and not combat_locked
	ultimate_button.disabled = not ready
	ultimate_button.pivot_offset = ultimate_button.size * 0.5
	if ready:
		ultimate_button.custom_minimum_size = Vector2(174, 44)
		# Keep "ULT READY" in .text for test/accessibility compatibility, rendered transparent so 5 glowing cut gems & medallion stay 100% unobstructed!
		ultimate_button.text = "ULT READY"
		var empty_ready := StyleBoxEmpty.new()
		ultimate_button.add_theme_stylebox_override("normal", empty_ready)
		ultimate_button.add_theme_stylebox_override("hover", empty_ready)
		ultimate_button.add_theme_stylebox_override("pressed", empty_ready)
		ultimate_button.add_theme_stylebox_override("focus", empty_ready)
		ultimate_button.add_theme_color_override("font_color", Color(0.0, 0.0, 0.0, 0.0))
		ultimate_button.add_theme_color_override("font_hover_color", Color(0.0, 0.0, 0.0, 0.0))
		ultimate_button.add_theme_color_override("font_pressed_color", Color(0.0, 0.0, 0.0, 0.0))
		ultimate_button.add_theme_color_override("font_focus_color", Color(0.0, 0.0, 0.0, 0.0))
		if _ult_meter_display != null:
			var sh := load("res://resources/shaders/ult_shimmer.gdshader") as Shader
			if sh != null:
				if not (_ult_meter_display.material is ShaderMaterial):
					var sm := ShaderMaterial.new()
					sm.shader = sh
					_ult_meter_display.material = sm
				(_ult_meter_display.material as ShaderMaterial).set_shader_parameter("active", 1.0)
				(_ult_meter_display.material as ShaderMaterial).set_shader_parameter("reduced_motion", 1.0 if UIMotion.reduced_motion else 0.0)
		if status_tag != null:
			status_tag.visible = false
		if not _was_ult_ready and is_inside_tree():
			sfx_hooks.play_cue(&"relic_chime", 1.25)
		if not UIMotion.reduced_motion and (_ult_pulse_tween == null or not _ult_pulse_tween.is_valid()) and is_inside_tree():
			_ult_pulse_tween = ultimate_button.create_tween().set_loops()
			_ult_pulse_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_ult_pulse_tween.tween_property(ultimate_button, "modulate", Color(1.14, 1.12, 1.02, 1.0), 0.55)
			_ult_pulse_tween.tween_property(ultimate_button, "modulate", Color.WHITE, 0.55)
		elif UIMotion.reduced_motion and _ult_pulse_tween != null and _ult_pulse_tween.is_valid():
			_ult_pulse_tween.kill()
			_ult_pulse_tween = null
			ultimate_button.modulate = Color.WHITE
	else:
		if _ult_meter_display != null and _ult_meter_display.material is ShaderMaterial:
			(_ult_meter_display.material as ShaderMaterial).set_shader_parameter("active", 0.0)
		if _ult_pulse_tween != null and _ult_pulse_tween.is_valid():
			_ult_pulse_tween.kill()
			_ult_pulse_tween = null
		ultimate_button.modulate = Color.WHITE
		ultimate_button.scale = Vector2.ONE
		ultimate_button.custom_minimum_size = Vector2(174, 44)
		ultimate_button.text = ""
		var empty_ult := StyleBoxEmpty.new()
		ultimate_button.add_theme_stylebox_override("normal", empty_ult)
		ultimate_button.add_theme_stylebox_override("disabled", empty_ult)
		if status_tag != null:
			status_tag.visible = false
	if _ult_meter_display != null:
		_ult_meter_display.set_meter(clamped, max_charge, class_id, ready)
	_was_ult_ready = ready
	var ult_tips := {
		"ironclad": "Aegis Slam: +10 Block & deal Attack+Block dmg",
		"gilded_rogue": "Loaded Hand: +15G, +1 Hold, +1 Reroll, +40% Crit (2t)",
		"stormcaller": "Arcane Tempest: Sure Crit Lightning (2.2x Atk) + 2 Vuln",
		"paladin": "Divine Light: Heal +20 HP, Cleanse 3, +10 Block",
		"warlock": "Soul Detonate: Heavy piercing shadow dmg per status + 6 HP drain",
	}
	ultimate_button.tooltip_text = "Class Ultimate (%d/%d)\n%s" % [charge, max_charge, String(ult_tips.get(class_id, "Class Limit Break"))]


func apply_cabinet_skin(skin_id: String) -> void:
	var bg := UIPalette.BG_CABINET
	var border := UIPalette.BORDER_IRON_DARK
	var hdr_bg := UIPalette.BG_HUD
	var well_bg := UIPalette.BG_CABINET_RECESSED
	match skin_id:
		"gilded_casino":
			bg = Color("#3A2B18")
			border = Color("#F5C14B")
			hdr_bg = Color("#4A361C")
			well_bg = Color("#241A0E")
		"blood_velvet":
			bg = Color("#3E1622")
			border = Color("#D64B5E")
			hdr_bg = Color("#2C0F18")
			well_bg = Color("#1F0A11")
		"arcane_sapphire":
			bg = Color("#192842")
			border = Color("#58C4DD")
			hdr_bg = Color("#121D33")
			well_bg = Color("#0D1526")
		"crypt_bone":
			bg = Color("#2E2A33")
			border = Color("#D8CEBE")
			hdr_bg = Color("#221E26")
			well_bg = Color("#17141A")
	var chassis_tex := UIDesignSystem.get_kit_tex("slot_cabinet_chassis.png")
	if chassis_tex != null:
		var skin_tint := Color.WHITE
		match skin_id:
			"gilded_casino":
				skin_tint = Color(1.12, 1.04, 0.86, 1.0)
			"blood_velvet":
				skin_tint = Color(1.12, 0.86, 0.88, 1.0)
			"arcane_sapphire":
				skin_tint = Color(0.86, 0.96, 1.14, 1.0)
			"crypt_bone":
				skin_tint = Color(1.04, 1.02, 1.00, 1.0)
		var ch_sb := StyleBoxTexture.new()
		ch_sb.texture = chassis_tex
		ch_sb.texture_margin_left = 10.0
		ch_sb.texture_margin_right = 10.0
		ch_sb.texture_margin_top = 10.0
		ch_sb.texture_margin_bottom = 10.0
		ch_sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		ch_sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		ch_sb.modulate_color = skin_tint
		ch_sb.content_margin_left = 14.0
		ch_sb.content_margin_right = 14.0
		ch_sb.content_margin_top = 8.0
		ch_sb.content_margin_bottom = 9.0
		add_theme_stylebox_override("panel", ch_sb)
		return
	add_theme_stylebox_override("panel", UIPalette.make_pixel_box(bg, border, 2, 0, 6, 4))
	header_bar.add_theme_stylebox_override("panel", UIPalette.make_pixel_box(hdr_bg, border, 2, 0, 6, 2))
	reel_well.add_theme_stylebox_override("panel", UIPalette.make_pixel_box(well_bg, border, 2, 0, 4, 4))


func update_player_gold_for_wager(gold: int) -> void:
	_player_gold_cache = gold
	if wager_armed and not free_wager_available and _player_gold_cache < WAGER_GOLD_COST:
		wager_armed = false
	_refresh_manipulation_controls()


func toggle_wager() -> bool:
	if is_spinning or combat_locked or current_state != ViewState.READY:
		return wager_armed
	if not wager_armed and not free_wager_available and _player_gold_cache < WAGER_GOLD_COST:
		return false
	wager_armed = not wager_armed
	HapticsHelper.tap()
	sfx_hooks.play_cue(&"reel_tick", 1.18 if wager_armed else 0.90)
	_refresh_manipulation_controls()
	return wager_armed


func update_fever_indicator(fever_turns: int, streak: int, needed: int) -> void:
	if is_spinning or status_tag == null:
		return
	if status_tag.text.contains("CRITICAL") or status_tag.text.contains("JACKPOT"):
		return
	if fever_turns > 0:
		var full_pips := "■".repeat(maxi(1, needed))
		status_tag.text = "[%s] FEVER %dT!" % [full_pips, fever_turns]
		status_tag.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	elif streak > 0 and (status_tag.text == "Ready" or status_tag.text.contains("HOT") or status_tag.text.contains("Streak")):
		var filled := mini(streak, maxi(1, needed))
		var empty := maxi(0, needed - filled)
		var pips := "■".repeat(filled) + "□".repeat(empty)
		status_tag.text = "[%s] HOT %d/%d" % [pips, streak, needed]
		status_tag.add_theme_color_override("font_color", Color("#F5A642"))


func set_rng_seed(seed_value: int) -> void:
	rng.seed = seed_value


var enemy_locked_reel: int = -1
var enemy_lock_spins_remaining: int = 0
var active_sabotage: StringName = &""
var cell_hazards: Dictionary = {}  # Vector2i(col, row) -> {"kind": StringName, "turns": int}
var pattern_floor_scale: float = 1.0


func reset_battle_charges(max_holds: int = 2, max_rerolls: int = 1, max_nudges: int = 1) -> void:
	held_reels = [false, false, false]
	clear_enemy_reel_lock()
	clear_enemy_sabotage()
	clear_cell_hazards()
	if relic_manager != null:
		relic_manager.reset_battle_counters()
	hold_charges = maxi(0, max_holds)
	reroll_charges = maxi(0, max_rerolls)
	nudge_charges = maxi(0, max_nudges)
	nudge_armed = false
	no_skull_next_spin = false
	last_result = null
	is_last_spin_nudge = false
	_refresh_manipulation_controls()


func arm_no_skull_next_spin() -> void:
	no_skull_next_spin = true
	if readout_label != null:
		readout_label.text = "Lucky Coin active: Next spin has NO Skulls!"


func toggle_nudge_mode() -> void:
	if is_spinning or combat_locked or current_state != ViewState.READY or nudge_charges <= 0 or last_result == null:
		nudge_armed = false
		_refresh_manipulation_controls()
		return
	nudge_armed = not nudge_armed
	if readout_label != null:
		readout_label.text = "NUDGE ARMED: Tap top/bottom cell of any reel to shift it!" if nudge_armed else "Nudge cancelled."
	_refresh_manipulation_controls()


func nudge_reel(reel_idx: int, direction: int) -> bool:
	if is_spinning or combat_locked or current_state != ViewState.READY:
		return false
	if nudge_charges <= 0 or last_result == null or probability_config == null:
		return false
	if reel_idx < 0 or reel_idx >= reel_controllers.size():
		return false
	if reel_idx == enemy_locked_reel and enemy_lock_spins_remaining > 0:
		return false

	var rc := reel_controllers[reel_idx]
	if rc.current_window.size() < 3:
		return false
	var w := rc.current_window
	var rotated: Array[SlotSymbolData] = []
	if direction >= 0:
		# Nudge down: top symbol (row 0) moves onto center payline (row 1)
		rotated = [w[2], w[0], w[1]]
	else:
		# Nudge up: bottom symbol (row 2) moves onto center payline (row 1)
		rotated = [w[1], w[2], w[0]]

	nudge_charges = maxi(0, nudge_charges - 1)
	nudge_armed = false
	is_last_spin_reroll = true  # Never double-age cell hazards on Nudge
	is_last_spin_nudge = true
	rc.setup_initial_window(rotated, probability_config, rng)
	sfx_hooks.play_cue(&"reel_stop", 1.20)
	_finalize_spin()
	return true


func set_cell_hazard(cell: Vector2i, kind: StringName, turns: int) -> void:
	if cell.x < 0 or cell.x > 2 or cell.y < 0 or cell.y > 2 or turns <= 0 or kind.is_empty():
		return
	cell_hazards[cell] = {"kind": kind, "turns": turns}
	_sync_reel_cell_hazards()


func corrupt_random_cell(kind: StringName, turns: int) -> Vector2i:
	if kind.is_empty() or turns <= 0:
		return Vector2i(-1, -1)
	var candidates: Array[Vector2i] = []
	for c in range(3):
		for r in range(3):
			var pos := Vector2i(c, r)
			if not cell_hazards.has(pos):
				candidates.append(pos)
	var pick := candidates[rng.randi_range(0, candidates.size() - 1)] if not candidates.is_empty() else Vector2i(rng.randi_range(0, 2), rng.randi_range(0, 2))
	set_cell_hazard(pick, kind, turns)
	return pick


func clear_cell_hazards() -> void:
	cell_hazards.clear()
	for rc in reel_controllers:
		rc.set_pattern_rows([])
	_sync_reel_cell_hazards()


func _sync_reel_cell_hazards() -> void:
	for c in range(reel_controllers.size()):
		var row_map: Dictionary = {}
		for r in range(3):
			var pos := Vector2i(c, r)
			if cell_hazards.has(pos):
				row_map[r] = cell_hazards[pos]["kind"]
		reel_controllers[c].set_row_hazards(row_map)


func lock_reel_for_spins(reel_idx: int, spins: int) -> void:
	if reel_idx < 0 or reel_idx >= reel_controllers.size() or spins <= 0:
		return
	enemy_locked_reel = reel_idx
	enemy_lock_spins_remaining = spins
	held_reels[reel_idx] = false
	readout_label.text = "Reel %d locked for %d spin%s!" % [reel_idx + 1, spins, "s" if spins > 1 else ""]
	_refresh_manipulation_controls()


func clear_enemy_reel_lock() -> void:
	enemy_locked_reel = -1
	enemy_lock_spins_remaining = 0


func set_enemy_sabotage(kind: StringName) -> void:
	for rc in reel_controllers:
		if rc != null:
			rc.set_velvet_blindfold(false)
	active_sabotage = kind
	match kind:
		&"velvet_blindfold":
			if reel_controllers.size() >= 3 and reel_controllers[2] != null:
				reel_controllers[2].set_velvet_blindfold(true)
			if status_tag != null:
				status_tag.text = "BLINDFOLD: Reel 3 Hidden!"
				status_tag.add_theme_color_override("font_color", UIPalette.TEXT_HP)
		&"mimic_coin":
			if status_tag != null:
				status_tag.text = "MIMIC COIN: Gold Traps -3 HP!"
				status_tag.add_theme_color_override("font_color", UIPalette.TEXT_HP)
		&"overheated_drum":
			if status_tag != null:
				status_tag.text = "OVERHEATED: Center x1.5!"
				status_tag.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
		_:
			active_sabotage = &""


func clear_enemy_sabotage() -> void:
	set_enemy_sabotage(&"")


func grant_bonus_holds(amount: int) -> void:
	if amount > 0:
		hold_charges += amount
		_refresh_manipulation_controls()


func grant_bonus_rerolls(amount: int) -> void:
	if amount > 0:
		reroll_charges += amount
		_refresh_manipulation_controls()


func drain_hold_charges(amount: int) -> int:
	if amount <= 0 or hold_charges <= 0:
		return 0
	var drained := mini(amount, hold_charges)
	hold_charges = maxi(0, hold_charges - drained)
	# Unstage rightmost held reels if remaining hold_charges are below staged count.
	for idx in range(held_reels.size() - 1, -1, -1):
		if get_staged_hold_count() <= hold_charges:
			break
		if held_reels[idx]:
			held_reels[idx] = false
	_refresh_manipulation_controls()
	return drained


func get_staged_hold_count() -> int:
	var c := 0
	for h in held_reels:
		if h:
			c += 1
	return c


func toggle_reel_hold(reel_idx: int) -> bool:
	if reel_idx < 0 or reel_idx >= held_reels.size():
		return false
	if is_spinning or combat_locked or current_state != ViewState.READY:
		return held_reels[reel_idx]

	if held_reels[reel_idx]:
		held_reels[reel_idx] = false
		sfx_hooks.play_cue(&"reel_tick", 0.90)
	else:
		var staged := get_staged_hold_count()
		if staged >= MAX_SIMULTANEOUS_HOLDS or staged >= hold_charges:
			return false
		held_reels[reel_idx] = true
		sfx_hooks.play_cue(&"reel_stop", 1.15)

	_refresh_manipulation_controls()
	hold_toggled.emit(reel_idx, held_reels[reel_idx])
	return held_reels[reel_idx]


func _on_lever_gui_input(event: InputEvent) -> void:
	if is_spinning or combat_locked or current_state != ViewState.READY:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		_lever_drag_start_y = st.position.y if st.pressed else -1.0
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _lever_drag_start_y >= 0.0 and (sd.position.y - _lever_drag_start_y) >= 18.0:
			_lever_drag_start_y = -1.0
			request_spin(lever_button)


func request_spin(source_control: Control = null) -> bool:
	return _start_spin_sequence(source_control, false)


func set_player_hp_cache(hp: int) -> void:
	_player_hp_cache = maxi(0, hp)
	_refresh_manipulation_controls()


func request_reroll(source_control: Control = null) -> bool:
	if reroll_charges <= 0:
		if (
			_player_hp_cache > BLOOD_REROLL_HP_COST
			and not is_spinning
			and not combat_locked
			and current_state == ViewState.READY
			and get_staged_hold_count() < reel_controllers.size()
			and probability_config != null
			and probability_config.get_total_weight() > 0.0
		):
			blood_reroll_requested.emit(BLOOD_REROLL_HP_COST)
			return _start_spin_sequence(source_control, true)
		return false
	return _start_spin_sequence(source_control, true)


func _start_spin_sequence(source_control: Control, as_reroll: bool) -> bool:
	if is_spinning or combat_locked or current_state != ViewState.READY or probability_config == null:
		return false
	if probability_config.get_total_weight() <= 0.0:
		set_view_state(ViewState.EMPTY, "All symbol weights are zero. Adjust probabilities.")
		return false

	var staged_holds := get_staged_hold_count()
	if staged_holds >= reel_controllers.size():
		return false

	_focus_restore_target = source_control if (source_control != null and source_control.has_focus()) else null
	is_spinning = true
	is_last_spin_reroll = as_reroll
	is_last_spin_nudge = false
	last_spin_had_near_miss_tension = false
	spin_count += 1
	_pending_windows.clear()
	_spinning_queue.clear()

	if as_reroll:
		reroll_charges = maxi(0, reroll_charges - 1)
	hold_charges = maxi(0, hold_charges - staged_holds)

	if relic_manager != null:
		relic_manager.reset_spin_manipulations()

	_set_all_controls_disabled(true)
	lever_button.text = "..."
	spin_button.text = "Rerolling..." if as_reroll else "Spinning..."
	status_tag.text = "Reroll!" if as_reroll else ("Spin #%d" % spin_count)
	status_tag.add_theme_color_override("font_color", UIPalette.TEXT_GOLD if as_reroll else UIPalette.TEXT_MUTED)
	readout_label.text = "Rerolling unheld reels..." if as_reroll else "Reels spinning..."
	_update_charges_label(0)

	sfx_hooks.play_cue(&"lever_pull", 1.15 if as_reroll else 1.0)
	if lever_animation != null:
		lever_animation.play_pull_animation(as_reroll)
	UIMotion.cabinet_kick(self, 3.0)
	_set_combo_frame_highlight("none")
	if as_reroll:
		reroll_started.emit()
	else:
		spin_started.emit()

	var effective_locked: Array[bool] = [false, false, false]
	for col_idx in range(reel_controllers.size()):
		var is_enemy_locked := (col_idx == enemy_locked_reel and enemy_lock_spins_remaining > 0)
		if held_reels[col_idx] or is_enemy_locked:
			effective_locked[col_idx] = true
			_pending_windows.append(reel_controllers[col_idx].current_window.duplicate())
		else:
			var target_win := probability_config.roll_reel_window(rng, col_idx, 3)
			if no_skull_next_spin:
				for wi in range(target_win.size()):
					if target_win[wi] != null and target_win[wi].symbol_id == &"skull":
						var safe_sym := probability_config.get_symbol_by_id(&"gold")
						for _attempt in range(6):
							var cand := probability_config.roll_symbol(rng, col_idx)
							if cand != null and cand.symbol_id != &"skull":
								safe_sym = cand
								break
						if safe_sym != null:
							target_win[wi] = safe_sym
			if relic_manager != null:
				target_win = relic_manager.manipulate_rolled_window(col_idx, target_win, probability_config, rng)
			_pending_windows.append(target_win)

	if no_skull_next_spin and not as_reroll:
		no_skull_next_spin = false

	if relic_manager != null:
		relic_manager.manipulate_payline(_pending_windows, effective_locked, probability_config, rng)

	for col_idx in range(reel_controllers.size()):
		if not effective_locked[col_idx]:
			reel_controllers[col_idx].start_spin(_pending_windows[col_idx], probability_config, rng)
			_spinning_queue.append(col_idx)

	if _spinning_queue.is_empty():
		_finalize_spin()
		return true

	_current_leading_reel = _spinning_queue[0]
	_next_stop_reel_idx = _spinning_queue[0]
	_stop_delay_remaining = maxf(0.01, first_reel_spin_time)
	set_process(true)
	return true


func _process(delta: float) -> void:
	if _next_stop_reel_idx < 0 or _next_stop_reel_idx >= reel_controllers.size():
		set_process(false)
		return
	_stop_delay_remaining -= delta
	if _stop_delay_remaining <= 0.0:
		var idx := _next_stop_reel_idx
		_next_stop_reel_idx = -1
		set_process(false)
		reel_controllers[idx].begin_stopping()


func finish_spin_immediately() -> void:
	if not is_spinning:
		return
	_next_stop_reel_idx = -1
	set_process(false)
	for rc in reel_controllers:
		if rc.is_busy():
			rc.force_instant_stop()


func _on_lever_pull_impacted() -> void:
	HapticsHelper.hit()
	# Subtle mechanical cabinet thump when the lever hits bottom stop.
	if not is_inside_tree() or reel_well == null:
		return
	reel_well.pivot_offset = reel_well.size * 0.5
	reel_well.scale = Vector2(1.01, 0.98)
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(reel_well, "scale", Vector2.ONE, 0.11)


func _on_reel_ticked(reel_idx: int) -> void:
	if reel_idx == _current_leading_reel:
		sfx_hooks.play_cue(&"reel_tick", 0.96 + float(reel_idx) * 0.05)


func _on_single_reel_stopped(reel_idx: int, final_window: Array[SlotSymbolData]) -> void:
	HapticsHelper.tap()
	var center_sym: SlotSymbolData = final_window[1] if final_window.size() > 1 else null
	var chime_boost := 0.0
	if center_sym != null and (center_sym.symbol_id == &"wild" or center_sym.symbol_id == &"diamond"):
		chime_boost = 0.10
	elif reel_idx > 0 and center_sym != null:
		var r0_win := reel_controllers[0].current_window
		if r0_win.size() > 1 and r0_win[1] != null and r0_win[1].symbol_id == center_sym.symbol_id:
			chime_boost = 0.08
	sfx_hooks.play_cue(&"reel_stop", 0.95 + float(reel_idx) * 0.18 + chime_boost)
	reel_landed.emit(reel_idx, final_window)

	var pos_in_queue := _spinning_queue.find(reel_idx)
	if pos_in_queue >= 0 and pos_in_queue + 1 < _spinning_queue.size():
		var next_idx := _spinning_queue[pos_in_queue + 1]
		_current_leading_reel = next_idx
		if reel_controllers[next_idx].state == ReelColumnController.ReelState.SPINNING:
			if reel_stop_stagger <= 0.0:
				reel_controllers[next_idx].begin_stopping()
			else:
				var extra_tension := 0.0
				if next_idx == 2 and _is_first_two_reels_matching():
					last_spin_had_near_miss_tension = true
					extra_tension = minf(0.28, reel_stop_stagger * 1.5)
					_set_combo_frame_highlight("win")
					readout_label.text = "JACKPOT TENSION! Reel 3..."
					sfx_hooks.play_cue(&"win_pair", 1.25)
					HapticsHelper.hit()
				_next_stop_reel_idx = next_idx
				_stop_delay_remaining = reel_stop_stagger + extra_tension
				set_process(true)
			return

	# Check whether all spinning reels are now IDLE before finalizing.
	for idx in _spinning_queue:
		if reel_controllers[idx].is_busy():
			return
	_finalize_spin()


func _is_first_two_reels_matching() -> bool:
	if reel_controllers.size() < 2:
		return false
	var w0 := reel_controllers[0].current_window
	var w1 := reel_controllers[1].current_window
	if w0.size() < 2 or w1.size() < 2:
		return false
	var s0: SlotSymbolData = w0[1]
	var s1: SlotSymbolData = w1[1]
	if s0 == null or s1 == null:
		return false
	if s0.symbol_id == &"skull" or s1.symbol_id == &"skull":
		return false
	return s0.symbol_id == s1.symbol_id or s0.symbol_id == &"wild" or s1.symbol_id == &"wild"


func _finalize_spin() -> void:
	var final_grid: Array = []
	for rc in reel_controllers:
		final_grid.append(rc.current_window.duplicate())

	var sym_lvls: Dictionary = probability_config.symbol_levels if probability_config != null else {}
	last_result = SlotComboEvaluator.evaluate_grid(final_grid, multi_line_enabled, cell_hazards, pattern_floor_scale, sym_lvls)
	last_result.wager_active = wager_armed and not is_last_spin_reroll
	if not is_last_spin_reroll:
		wager_armed = false
	for pcell in last_result.purified_cells:
		cell_hazards.erase(pcell)
	if not is_last_spin_reroll:
		var expired: Array[Vector2i] = []
		for k in cell_hazards.keys():
			var h: Dictionary = cell_hazards[k]
			h["turns"] = int(h.get("turns", 1)) - 1
			if int(h["turns"]) <= 0:
				expired.append(k as Vector2i)
		for ek in expired:
			cell_hazards.erase(ek)
	_sync_reel_cell_hazards()
	if relic_manager != null and not relic_manager.last_spin_manipulations.is_empty():
		last_result.summary_text += " (%s)" % ", ".join(relic_manager.last_spin_manipulations)

	held_reels = [false, false, false]
	if not is_last_spin_reroll and enemy_lock_spins_remaining > 0:
		enemy_lock_spins_remaining -= 1
		if enemy_lock_spins_remaining <= 0:
			enemy_locked_reel = -1
	_apply_result_presentation(last_result)

	is_spinning = false
	lever_button.text = "Pull"
	spin_button.text = "Spin Reels"
	_refresh_manipulation_controls()

	if _focus_restore_target != null and is_instance_valid(_focus_restore_target):
		if _focus_restore_target is BaseButton and not (_focus_restore_target as BaseButton).disabled:
			_focus_restore_target.grab_focus()
		elif not spin_button.disabled:
			spin_button.grab_focus()
	_focus_restore_target = null

	spin_completed.emit(last_result)


func _apply_result_presentation(result: SlotSpinResult) -> void:
	for col_idx in range(reel_controllers.size()):
		var p_rows: Array[int] = []
		for pcell in result.grid_pattern_cells:
			if pcell.x == col_idx:
				p_rows.append(pcell.y)
		reel_controllers[col_idx].set_pattern_rows(p_rows)
		var mode := "none"
		if result.winning_reel_indices.has(col_idx):
			mode = "hazard" if result.is_hazard_outcome else "win"
		reel_controllers[col_idx].play_payline_highlight_animation(mode)

	readout_label.text = result.summary_text
	if result.is_winning_spin and not result.is_hazard_outcome and reel_well != null:
		UIMotion.flash_highlight(reel_well, Color(1.32, 1.20, 0.80, 1.0), 0.24)

	match result.combo_type:
		SlotSpinResult.ComboType.JACKPOT_WILD, SlotSpinResult.ComboType.THREE_OF_A_KIND:
			status_tag.text = "3x Match!"
			status_tag.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
			_set_combo_frame_highlight("win")
			sfx_hooks.play_cue(&"win_triple")
			HapticsHelper.jackpot(get_tree() if is_inside_tree() else null)
		SlotSpinResult.ComboType.PAIR:
			status_tag.text = "Pair Match"
			status_tag.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
			_set_combo_frame_highlight("win")
			sfx_hooks.play_cue(&"win_pair")
			HapticsHelper.win(get_tree() if is_inside_tree() else null)
		SlotSpinResult.ComboType.HAZARD_TRIPLE, SlotSpinResult.ComboType.HAZARD_PAIR:
			status_tag.text = "Skull Omen"
			status_tag.add_theme_color_override("font_color", UIPalette.TEXT_HP)
			_set_combo_frame_highlight("hazard")
			sfx_hooks.play_cue(&"skull_omen")
			HapticsHelper.heavy()
		_:
			status_tag.text = "No Match"
			status_tag.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
			_set_combo_frame_highlight("none")


func _set_combo_frame_highlight(mode: String) -> void:
	if _combo_flash_tween != null and _combo_flash_tween.is_valid():
		_combo_flash_tween.kill()
	var well_border := UIPalette.BORDER_IRON_DARK
	var readout_border := UIPalette.BORDER_IRON_DARK
	if mode == "win":
		well_border = UIPalette.FOCUS_GOLD
		readout_border = UIPalette.FOCUS_GOLD
	elif mode == "hazard":
		well_border = UIPalette.ACCENT_CRIMSON_HOVER
		readout_border = UIPalette.ACCENT_CRIMSON_HOVER
	if mode != "none" and is_inside_tree():
		var flash := Color(1.22, 1.18, 1.0, 1.0) if mode == "win" else Color(1.22, 0.82, 0.82, 1.0)
		readout_panel.modulate = flash
		header_bar.modulate = flash
		_combo_flash_tween = create_tween()
		_combo_flash_tween.tween_property(readout_panel, "modulate", Color.WHITE, 0.22)
		_combo_flash_tween.parallel().tween_property(header_bar, "modulate", Color.WHITE, 0.22)
	else:
		readout_panel.modulate = Color.WHITE
		header_bar.modulate = Color.WHITE


func _refresh_reel_column_borders() -> void:
	for idx in range(reel_controllers.size()):
		var is_enemy_locked := (idx == enemy_locked_reel and enemy_lock_spins_remaining > 0)
		if is_enemy_locked:
			reel_controllers[idx].add_theme_stylebox_override(
				"panel",
				UIPalette.make_pixel_box(Color(0, 0, 0, 0), UIPalette.TEXT_HP, 2, 0, 0, 0)
			)
		elif held_reels[idx]:
			reel_controllers[idx].add_theme_stylebox_override(
				"panel",
				UIPalette.make_pixel_box(Color(0, 0, 0, 0), UIPalette.FOCUS_GOLD, 2, 0, 0, 0)
			)
		else:
			# Crisp antique-brass bezel framing each 2.5D curved parchment drum
			reel_controllers[idx].add_theme_stylebox_override(
				"panel",
				UIPalette.make_pixel_box(Color(0, 0, 0, 0), Color("#7D5C2B"), 2, 0, 0, 0)
			)
		if is_enemy_locked:
			reel_controllers[idx].set_hold_badge("LOCK %d" % enemy_lock_spins_remaining, true)
		elif held_reels[idx]:
			reel_controllers[idx].set_hold_badge("HELD", false)
		else:
			reel_controllers[idx].set_hold_badge("", false)


func _update_charges_label(staged_holds: int) -> void:
	var avail_holds := maxi(0, hold_charges - staged_holds)
	charges_tag.text = "HOLD: %d" % avail_holds


func compute_held_triple_chance_percent() -> float:
	if probability_config == null or reel_controllers.size() < 3:
		return 0.0
	var held_syms: Array[SlotSymbolData] = []
	for idx in range(mini(3, held_reels.size())):
		if held_reels[idx]:
			var win: Array = reel_controllers[idx].current_window
			var s: SlotSymbolData = win[1] as SlotSymbolData if win.size() > 1 else null
			if s != null:
				held_syms.append(s)
	if held_syms.is_empty():
		return 0.0
	for s in held_syms:
		if s.is_hazard:
			return 0.0
	var p_wild := probability_config.get_probability_percent(&"wild") / 100.0
	if held_syms.size() == 1:
		var s0 := held_syms[0]
		if s0.is_wild:
			var p_skull := probability_config.get_probability_percent(&"skull") / 100.0
			return clampf((1.0 - p_skull) * 18.0, 0.0, 100.0)
		var p_match := (probability_config.get_probability_percent(s0.symbol_id) / 100.0) + p_wild
		return clampf(p_match * p_match * 100.0, 0.0, 100.0)
	if held_syms.size() == 2:
		var a := held_syms[0]
		var b := held_syms[1]
		if a.is_wild and b.is_wild:
			var p_skull := probability_config.get_probability_percent(&"skull") / 100.0
			return clampf((1.0 - p_skull) * 100.0, 0.0, 100.0)
		if a.is_wild or b.is_wild or a.symbol_id == b.symbol_id:
			var target_id: StringName = b.symbol_id if a.is_wild else a.symbol_id
			var p_match := (probability_config.get_probability_percent(target_id) / 100.0) + p_wild
			return clampf(p_match * 100.0, 0.0, 100.0)
	return 0.0


func _refresh_manipulation_controls() -> void:
	var locked := current_state != ViewState.READY or is_spinning or combat_locked
	var staged := get_staged_hold_count()
	_update_charges_label(staged)
	_refresh_reel_column_borders()

	if status_tag != null:
		if staged > 0:
			var pct := compute_held_triple_chance_percent()
			status_tag.text = "3x: %.0f%%" % pct if pct >= 0.5 else "3x: 0%"
			status_tag.add_theme_color_override("font_color", UIPalette.FOCUS_GOLD if pct >= 10.0 else UIPalette.TEXT_MUTED)
			if readout_label != null and not is_spinning and last_result == null:
				readout_label.text = "Holding %d reel(s) - Tap Spin!" % staged
		elif wager_armed:
			status_tag.text = "BET x1.5"
			status_tag.add_theme_color_override("font_color", UIPalette.FOCUS_GOLD)
		elif nudge_armed:
			status_tag.text = "NUDGE"
			status_tag.add_theme_color_override("font_color", UIPalette.FOCUS_GOLD)
			if readout_label != null:
				readout_label.text = "NUDGE: Tap top or bottom of a reel!"
		elif status_tag.text.begins_with("3x:") or status_tag.text == "BET x1.5" or status_tag.text == "NUDGE":
			status_tag.text = "Ready"
			status_tag.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)

	lever_button.disabled = locked
	spin_button.disabled = locked
	if _spin_glint_fx != null:
		_spin_glint_fx.set_active(not locked)
	wager_button.disabled = locked or (not wager_armed and not free_wager_available and _player_gold_cache < WAGER_GOLD_COST)
	wager_button.text = "BET ON" if wager_armed else ("BET 0G" if free_wager_available else "Bet 10G")
	_style_deck_plate_button(wager_button, "btn_deck_bet.png", Color("#FFE89A") if (wager_armed or free_wager_available) else Color("#F0E6D2"), wager_armed or free_wager_available)
	var can_blood_reroll := reroll_charges <= 0 and _player_hp_cache > BLOOD_REROLL_HP_COST
	reroll_button.disabled = locked or (reroll_charges <= 0 and not can_blood_reroll)
	if can_blood_reroll:
		reroll_button.text = "Blood -%dHP" % BLOOD_REROLL_HP_COST
		UIDesignSystem.style_button(reroll_button, &"danger")
	else:
		reroll_button.text = "Reroll %d" % reroll_charges
		_style_deck_plate_button(reroll_button, "btn_deck_reroll.png", Color("#F0E6D2"), false)
	if nudge_button != null:
		nudge_button.disabled = locked or nudge_charges <= 0 or last_result == null
		nudge_button.text = ("Nudge*" if nudge_armed else "Nudge %d" % nudge_charges)
		_style_deck_plate_button(nudge_button, "btn_deck_nudge.png", Color("#FFE89A") if nudge_armed else Color("#F0E6D2"), nudge_armed)

	for idx in range(hold_buttons.size()):
		var btn := hold_buttons[idx]
		var is_enemy_locked := (idx == enemy_locked_reel and enemy_lock_spins_remaining > 0)
		var is_held := held_reels[idx]
		if is_enemy_locked:
			btn.text = "LOCK(%d)" % enemy_lock_spins_remaining
			btn.disabled = true
			UIDesignSystem.style_button(btn, &"danger")
		else:
			btn.text = ("Held %d" % (idx + 1)) if is_held else ("Hold %d" % (idx + 1))
			var enemy_locks := 1 if (enemy_locked_reel >= 0 and enemy_lock_spins_remaining > 0) else 0
			var can_stage_more := (staged + enemy_locks) < MAX_SIMULTANEOUS_HOLDS and staged < hold_charges
			btn.disabled = locked or (not is_held and not can_stage_more)
			UIDesignSystem.style_button(btn, &"amber" if is_held else &"stone")


func _set_all_controls_disabled(disabled_flag: bool) -> void:
	lever_button.disabled = disabled_flag
	spin_button.disabled = disabled_flag
	wager_button.disabled = disabled_flag
	reroll_button.disabled = disabled_flag
	if nudge_button != null:
		nudge_button.disabled = disabled_flag
	for btn in hold_buttons:
		btn.disabled = disabled_flag


func set_combat_locked(locked: bool) -> void:
	combat_locked = locked
	_refresh_manipulation_controls()


func set_view_state(state: ViewState, message: String = "") -> void:
	current_state = state
	reel_well.visible = state == ViewState.READY
	# Tap-a-reel replaces the dedicated HoldRow so the BattleArena gets ~48px more height.
	hold_row.visible = false
	_refresh_manipulation_controls()
	match state:
		ViewState.READY:
			if last_result == null:
				status_tag.text = "Ready"
				readout_label.text = "Tap a reel to Hold, or press Spin!"
			else:
				readout_label.text = last_result.summary_text
		ViewState.LOADING:
			status_tag.text = "Loading"
			readout_label.text = message if not message.is_empty() else "Loading reel symbol strips..."
		ViewState.EMPTY:
			status_tag.text = "Empty"
			readout_label.text = message if not message.is_empty() else "No symbols configured in probability table."
		ViewState.ERROR:
			status_tag.text = "Error"
			readout_label.text = message if not message.is_empty() else "Reel configuration error. Verify resources/symbols/."
