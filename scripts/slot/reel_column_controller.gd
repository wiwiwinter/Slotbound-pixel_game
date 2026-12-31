class_name ReelColumnController
extends PanelContainer

signal reel_ticked(reel_index: int)
signal reel_stopped(reel_index: int, final_window: Array[SlotSymbolData])
signal symbol_tapped(reel_index: int, row_index: int, symbol: SlotSymbolData)

enum ReelState { IDLE, SPINNING, STOPPING, SETTLING }

const CELL_HEIGHT := 36.0
const CELL_GAP := 2.0
const CELL_STRIDE := 38.0
const VIEWPORT_HEIGHT := 112.0

@export var reel_index: int = 0
@export var spin_speed_px: float = 560.0
@export var stop_speed_px: float = 460.0

var state: ReelState = ReelState.IDLE
var current_window: Array[SlotSymbolData] = []

var _clip_box: Control
var _cells: Array[PanelContainer] = []
var _icons: Array[TextureRect] = []
var _boost_badges: Array[Label] = []
var _hazard_badges: Array[Label] = []
var _cell_overlays: Array[Control] = []
var _row_hazards: Dictionary = {}
var _pattern_rows: Array[int] = []
var _spin_streak_overlay: Control
var _drum_top_shade: ColorRect
var _drum_bottom_shade: ColorRect
var _hold_badge: Label = null
var _hold_lock_icon: TextureRect = null
var _blindfold_curtain: PanelContainer = null
var _buffer_symbols: Array[SlotSymbolData] = []

var _scroll_offset: float = 0.0
var _stop_queue: Array[SlotSymbolData] = []
var _target_window: Array[SlotSymbolData] = []
var _prob_config: SlotProbabilityConfig
var _rng: RandomNumberGenerator
var _spin_elapsed: float = 0.0
var _settle_elapsed: float = 0.0
var _highlight_tween: Tween


func _ready() -> void:
	set_process(false)
	_build_reel_strip_nodes()


func _build_reel_strip_nodes() -> void:
	for child in get_children():
		child.queue_free()

	_clip_box = Control.new()
	_clip_box.name = "ReelViewport"
	_clip_box.clip_contents = true
	_clip_box.custom_minimum_size = Vector2(0, VIEWPORT_HEIGHT)
	_clip_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clip_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_clip_box)
	_clip_box.resized.connect(_layout_cells)

	# Continuous curved 2.5D aged-parchment cylinder drum backdrop + cylindrical drum shader
	var drum_tex := UIDesignSystem.get_kit_tex("reel_parchment_drum.png")
	if drum_tex != null:
		var drum_bg := TextureRect.new()
		drum_bg.name = "ParchmentDrumBg"
		drum_bg.texture = drum_tex
		drum_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		drum_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		drum_bg.stretch_mode = TextureRect.STRETCH_SCALE
		drum_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		drum_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var drum_sh := load("res://resources/shaders/reel_drum_3d.gdshader") as Shader
		if drum_sh != null:
			var dmat := ShaderMaterial.new()
			dmat.shader = drum_sh
			drum_bg.material = dmat
		_clip_box.add_child(drum_bg)

	_cells.clear()
	_icons.clear()
	_boost_badges.clear()
	_cell_overlays.clear()
	for i in range(4):
		var cell := PanelContainer.new()
		cell.name = "StripCell%d" % i
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.gui_input.connect(func(ev: InputEvent) -> void: _on_cell_gui_input(i, ev))
		_clip_box.add_child(cell)

		var cell_layer := Control.new()
		cell_layer.name = "CellLayer"
		cell_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(cell_layer)

		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.custom_minimum_size = Vector2(26, 26)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell_layer.add_child(icon)

		var fx_ov := _CellArtOverlay.new()
		fx_ov.name = "CellArtOverlay"
		fx_ov.set_anchors_preset(Control.PRESET_FULL_RECT)
		fx_ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell_layer.add_child(fx_ov)
		_cell_overlays.append(fx_ov)

		var boost_badge := Label.new()
		boost_badge.name = "BoostBadge"
		boost_badge.text = "+"
		boost_badge.visible = false
		boost_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		boost_badge.offset_left = -28.0
		boost_badge.offset_top = -2.0
		boost_badge.offset_right = 0.0
		boost_badge.offset_bottom = 12.0
		boost_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		boost_badge.add_theme_font_size_override("font_size", 10)
		boost_badge.add_theme_color_override("font_color", UIPalette.FOCUS_GOLD)
		boost_badge.add_theme_color_override("font_outline_color", UIPalette.BORDER_IRON_DARK)
		boost_badge.add_theme_constant_override("outline_size", 2)
		boost_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell_layer.add_child(boost_badge)

		var haz_badge := Label.new()
		haz_badge.name = "HazardBadge"
		haz_badge.text = ""
		haz_badge.visible = false
		haz_badge.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		haz_badge.offset_left = 2.0
		haz_badge.offset_top = -12.0
		haz_badge.offset_right = 32.0
		haz_badge.offset_bottom = 0.0
		haz_badge.add_theme_font_size_override("font_size", 10)
		haz_badge.add_theme_color_override("font_outline_color", UIPalette.BORDER_IRON_DARK)
		haz_badge.add_theme_constant_override("outline_size", 2)
		haz_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell_layer.add_child(haz_badge)

		_cells.append(cell)
		_icons.append(icon)
		_boost_badges.append(boost_badge)
		_hazard_badges.append(haz_badge)

	# Cylindrical drum shadow bands at top/bottom give the reel window rich 3D parchment-drum depth.
	_drum_top_shade = ColorRect.new()
	_drum_top_shade.name = "DrumTopShade"
	_drum_top_shade.color = Color(0.08, 0.05, 0.10, 0.42)
	_drum_top_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip_box.add_child(_drum_top_shade)

	_drum_bottom_shade = ColorRect.new()
	_drum_bottom_shade.name = "DrumBottomShade"
	_drum_bottom_shade.color = Color(0.08, 0.05, 0.10, 0.42)
	_drum_bottom_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip_box.add_child(_drum_bottom_shade)

	# Vertical pixel speed-streaks shown while the reel whips downward.
	_spin_streak_overlay = Control.new()
	_spin_streak_overlay.name = "SpinStreakOverlay"
	_spin_streak_overlay.visible = false
	_spin_streak_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip_box.add_child(_spin_streak_overlay)
	for s_idx in range(3):
		var streak := ColorRect.new()
		streak.color = Color(1.0, 0.96, 0.88, 0.34 if s_idx == 1 else 0.20)
		streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_spin_streak_overlay.add_child(streak)

	_apply_idle_cell_styles("none")
	_hold_badge = Label.new()
	_hold_badge.name = "HoldBadge"
	_hold_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hold_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hold_badge.visible = false
	UIDesignSystem.apply_number_font(_hold_badge, 10)
	_clip_box.add_child(_hold_badge)
	_hold_lock_icon = TextureRect.new()
	_hold_lock_icon.name = "HoldLockIcon"
	_hold_lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold_lock_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hold_lock_icon.texture = UIDesignSystem.get_kit_tex("icon_hold_lock.png")
	_hold_lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hold_lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hold_lock_icon.size = Vector2(14.0, 14.0)
	_hold_lock_icon.visible = false
	_clip_box.add_child(_hold_lock_icon)

	_blindfold_curtain = PanelContainer.new()
	_blindfold_curtain.name = "VelvetBlindfoldCurtain"
	_blindfold_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blindfold_curtain.visible = false
	_blindfold_curtain.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(Color("#4A1424"), Color("#D8A648"), 2, 0, 2, 2)
	)
	var blindfold_lbl := Label.new()
	blindfold_lbl.name = "BlindfoldLabel"
	blindfold_lbl.text = "?"
	blindfold_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blindfold_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	blindfold_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	blindfold_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	blindfold_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIDesignSystem.apply_number_font(blindfold_lbl, 28)
	blindfold_lbl.add_theme_color_override("font_color", Color("#F5C85B"))
	blindfold_lbl.add_theme_color_override("font_outline_color", Color("#1C0A12"))
	blindfold_lbl.add_theme_constant_override("outline_size", 2)
	_blindfold_curtain.add_child(blindfold_lbl)
	_clip_box.add_child(_blindfold_curtain)

	_layout_cells()


func set_velvet_blindfold(active: bool) -> void:
	if _blindfold_curtain != null:
		_blindfold_curtain.visible = active


func set_hold_badge(badge_text: String, is_enemy_lock: bool = false) -> void:
	if _hold_badge == null:
		return
	if badge_text.is_empty():
		_hold_badge.visible = false
		if _hold_lock_icon != null:
			_hold_lock_icon.visible = false
		return
	var cw := maxf(48.0, _clip_box.size.x)
	if not is_enemy_lock and _hold_lock_icon != null and _hold_lock_icon.texture != null:
		# Crisp top-right antique-brass padlock badge (keeps top reel symbol 100% readable!)
		_hold_badge.visible = false
		_hold_lock_icon.visible = true
		_hold_lock_icon.position = Vector2(cw - 17.0, 3.0)
		return
	if _hold_lock_icon != null:
		_hold_lock_icon.visible = false
	_hold_badge.text = badge_text
	_hold_badge.visible = true
	var bg := Color("#8A1C28") if is_enemy_lock else Color("#E8A628")
	var fg := Color("#FFF5F5") if is_enemy_lock else Color("#1C1018")
	var brd := Color("#FF6B7A") if is_enemy_lock else Color("#FFF0A8")
	_hold_badge.add_theme_color_override("font_color", fg)
	_hold_badge.add_theme_stylebox_override("normal", UIPalette.make_pixel_box(bg, brd, 1, 1, 4, 1))
	_hold_badge.position = Vector2(cw - 44.0, 2.0)
	_hold_badge.size = Vector2(42.0, 15.0)


func setup_initial_window(
	window: Array[SlotSymbolData],
	config: SlotProbabilityConfig,
	rng: RandomNumberGenerator
) -> void:
	_prob_config = config
	_rng = rng
	current_window = window.duplicate()
	while current_window.size() < 3 and config != null and not config.symbols.is_empty():
		current_window.append(config.symbols[0])

	var lead_sym := config.roll_symbol(rng, reel_index) if config != null else current_window[0]
	_buffer_symbols = [lead_sym, current_window[0], current_window[1], current_window[2]]
	_scroll_offset = 0.0
	state = ReelState.IDLE
	if _spin_streak_overlay != null:
		_spin_streak_overlay.visible = false
	set_process(false)
	_refresh_textures()
	_apply_idle_cell_styles("none")
	_layout_cells()


func start_spin(
	target_window: Array[SlotSymbolData],
	config: SlotProbabilityConfig,
	rng: RandomNumberGenerator
) -> void:
	_prob_config = config
	_rng = rng
	_target_window = target_window.duplicate()
	var lead_sym := config.roll_symbol(rng, reel_index) if config != null else _target_window[0]
	# Queue bottom -> center -> top -> lead so 4 continuous downward shifts land [top, center, bottom] seamlessly.
	_stop_queue = [_target_window[2], _target_window[1], _target_window[0], lead_sym]
	_spin_elapsed = 0.0
	if _highlight_tween != null and _highlight_tween.is_valid():
		_highlight_tween.kill()
	if _icons.size() > 2:
		_icons[2].scale = Vector2.ONE
		_icons[2].modulate = Color.WHITE
	state = ReelState.SPINNING
	if _spin_streak_overlay != null:
		_spin_streak_overlay.visible = true
	_apply_spinning_cell_styles()
	set_process(true)


func begin_stopping() -> void:
	if state == ReelState.SPINNING:
		state = ReelState.STOPPING


func force_instant_stop() -> void:
	if state == ReelState.IDLE:
		return
	current_window = _target_window.duplicate()
	var lead_sym := _prob_config.roll_symbol(_rng, reel_index) if _prob_config != null else current_window[0]
	_buffer_symbols = [lead_sym, current_window[0], current_window[1], current_window[2]]
	_scroll_offset = 0.0
	state = ReelState.IDLE
	if _spin_streak_overlay != null:
		_spin_streak_overlay.visible = false
	set_process(false)
	_refresh_textures()
	_apply_idle_cell_styles("none")
	_layout_cells()
	set_velvet_blindfold(false)
	reel_stopped.emit(reel_index, current_window.duplicate())


func is_busy() -> bool:
	return state != ReelState.IDLE


func set_payline_highlight(mode: String) -> void:
	_apply_idle_cell_styles(mode)


func set_row_hazards(hazards: Dictionary) -> void:
	_row_hazards = hazards.duplicate()
	for i in range(_cell_overlays.size()):
		var ov := _cell_overlays[i] as _CellArtOverlay
		if ov != null:
			var r_idx := i - 1
			var hk: StringName = _row_hazards.get(r_idx, &"") if (r_idx >= 0 and r_idx <= 2) else &""
			ov.set_hazard(hk)
	if state == ReelState.IDLE:
		_apply_idle_cell_styles("none")


func set_pattern_rows(rows: Array[int]) -> void:
	_pattern_rows = rows.duplicate()
	if state == ReelState.IDLE:
		_apply_idle_cell_styles("none")


func play_payline_highlight_animation(mode: String) -> void:
	set_payline_highlight(mode)
	if mode == "none" or _icons.size() <= 2 or not is_inside_tree():
		return
	if _highlight_tween != null and _highlight_tween.is_valid():
		_highlight_tween.kill()
	var center_icon := _icons[2]
	center_icon.pivot_offset = center_icon.size * 0.5
	var flash_col := Color(1.25, 1.18, 0.85, 1.0) if mode == "win" else Color(1.25, 0.72, 0.72, 1.0)
	_highlight_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_highlight_tween.tween_property(center_icon, "scale", Vector2(1.20, 1.20), 0.09)
	_highlight_tween.parallel().tween_property(center_icon, "modulate", flash_col, 0.09)
	_highlight_tween.tween_property(center_icon, "scale", Vector2.ONE, 0.14)
	_highlight_tween.parallel().tween_property(center_icon, "modulate", Color.WHITE, 0.14)


func refresh_boost_indicators() -> void:
	_refresh_textures()


var _last_tap_msec: int = -1000


func _on_cell_gui_input(cell_idx: int, event: InputEvent) -> void:
	if state != ReelState.IDLE:
		return
	var tapped := false
	if event is InputEventScreenTouch and event.pressed:
		tapped = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Avoid double-toggling Hold on Android where emulate_mouse_from_touch fires both ScreenTouch + emulated MouseButton.
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			tapped = true
	if not tapped:
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_tap_msec < 120:
		return
	_last_tap_msec = now_ms
	if cell_idx >= 1 and cell_idx < _buffer_symbols.size():
		var sym := _buffer_symbols[cell_idx]
		if sym != null:
			symbol_tapped.emit(reel_index, cell_idx - 1, sym)


func _process(delta: float) -> void:
	if state == ReelState.SPINNING:
		_spin_elapsed += delta
		var ramp := clampf(_spin_elapsed / 0.09, 0.35, 1.0)
		_advance_strip(spin_speed_px * ramp * delta)
		_animate_spin_streaks()
	elif state == ReelState.STOPPING:
		_advance_strip(stop_speed_px * delta)
		_animate_spin_streaks()
	elif state == ReelState.SETTLING:
		if _spin_streak_overlay != null:
			_spin_streak_overlay.visible = false
		_settle_elapsed += delta
		if _settle_elapsed >= 0.105:
			_scroll_offset = 0.0
			_layout_cells()
			state = ReelState.IDLE
			set_process(false)
			_apply_idle_cell_styles("none")
			_play_stop_lock_pop()
			set_velvet_blindfold(false)
			reel_stopped.emit(reel_index, current_window.duplicate())
		else:
			# Weighted 3px downward clunk with a 1px mechanical rebound snapped to integer pixels.
			var t := _settle_elapsed / 0.105
			if t < 0.65:
				_scroll_offset = roundf(sin((t / 0.65) * PI) * 3.0)
			else:
				_scroll_offset = -roundf(sin(((t - 0.65) / 0.35) * PI) * 1.0)
			_layout_cells()


func _advance_strip(step_px: float) -> void:
	_scroll_offset += step_px
	while _scroll_offset >= CELL_STRIDE:
		_scroll_offset -= CELL_STRIDE
		_shift_symbols_down()
		reel_ticked.emit(reel_index)
		if state == ReelState.STOPPING and _stop_queue.is_empty():
			# Final symbol just entered buffer[1]; lock onto exact 0.0 alignment and settle.
			_scroll_offset = 0.0
			current_window = [_buffer_symbols[1], _buffer_symbols[2], _buffer_symbols[3]]
			_settle_elapsed = 0.0
			state = ReelState.SETTLING
			break
	_layout_cells()


func _shift_symbols_down() -> void:
	_buffer_symbols[3] = _buffer_symbols[2]
	_buffer_symbols[2] = _buffer_symbols[1]
	_buffer_symbols[1] = _buffer_symbols[0]

	if state == ReelState.STOPPING and not _stop_queue.is_empty():
		_buffer_symbols[0] = _stop_queue.pop_front()
	else:
		_buffer_symbols[0] = (
			_prob_config.roll_symbol(_rng, reel_index)
			if _prob_config != null
			else _buffer_symbols[1]
		)
	_refresh_textures()


func _refresh_textures() -> void:
	for i in range(mini(_icons.size(), _buffer_symbols.size())):
		var sym := _buffer_symbols[i]
		_icons[i].texture = sym.icon if sym != null else null
		var boosted := sym != null and _prob_config != null and _prob_config.get_gear_relic_bonus(sym.symbol_id) > 0.05
		var sym_level := _prob_config.get_symbol_level(sym.symbol_id) if (sym != null and _prob_config != null) else 1
		if i < _boost_badges.size():
			_boost_badges[i].visible = boosted or sym_level > 1
			if sym_level > 1:
				_boost_badges[i].text = ("Lv%d+" % sym_level) if boosted else ("Lv%d" % sym_level)
			else:
				_boost_badges[i].text = "+"
		if i < _cells.size():
			_cells[i].tooltip_text = SymbolGuide.describe(sym, _prob_config) if sym != null else ""
		if i < _cell_overlays.size():
			var ov := _cell_overlays[i] as _CellArtOverlay
			if ov != null:
				ov.set_symbol_id(sym.symbol_id if sym != null else &"")


func _layout_cells() -> void:
	if _clip_box == null or _cells.is_empty():
		return
	var w := maxf(32.0, _clip_box.size.x)
	var snapped_offset := roundf(_scroll_offset)
	for i in range(4):
		var y_pos := float(i - 1) * CELL_STRIDE + snapped_offset
		_cells[i].position = Vector2(0.0, y_pos)
		_cells[i].size = Vector2(w, CELL_HEIGHT)
	if _drum_top_shade != null:
		_drum_top_shade.position = Vector2.ZERO
		_drum_top_shade.size = Vector2(w, 16.0)
	if _drum_bottom_shade != null:
		_drum_bottom_shade.position = Vector2(0.0, VIEWPORT_HEIGHT - 16.0)
		_drum_bottom_shade.size = Vector2(w, 16.0)
	if _spin_streak_overlay != null:
		_spin_streak_overlay.position = Vector2.ZERO
		_spin_streak_overlay.size = Vector2(w, VIEWPORT_HEIGHT)
	if _blindfold_curtain != null:
		_blindfold_curtain.position = Vector2.ZERO
		_blindfold_curtain.size = Vector2(w, VIEWPORT_HEIGHT)


func _animate_spin_streaks() -> void:
	if _spin_streak_overlay == null or not _spin_streak_overlay.visible:
		return
	var w := maxf(32.0, _clip_box.size.x)
	var phase := fmod(_scroll_offset * 2.5, VIEWPORT_HEIGHT)
	var xs := [w * 0.22, w * 0.50, w * 0.78]
	for idx in range(_spin_streak_overlay.get_child_count()):
		var bar := _spin_streak_overlay.get_child(idx) as ColorRect
		var y_off := fmod(phase + float(idx) * 37.0, VIEWPORT_HEIGHT - 24.0)
		bar.position = Vector2(roundf(xs[idx] - 1.0), roundf(y_off))
		bar.size = Vector2(2.0, 26.0)


func _play_stop_lock_pop() -> void:
	if _icons.size() <= 2 or not is_inside_tree():
		return
	var center_icon := _icons[2]
	center_icon.pivot_offset = center_icon.size * 0.5
	center_icon.scale = Vector2(1.12, 0.90)
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(center_icon, "scale", Vector2.ONE, 0.08)


func _apply_spinning_cell_styles() -> void:
	var motion_box := StyleBoxFlat.new()
	motion_box.bg_color = Color(0.95, 0.89, 0.76, 0.14)
	motion_box.anti_aliasing = false
	for cell in _cells:
		cell.add_theme_stylebox_override("panel", motion_box)


func _apply_idle_cell_styles(highlight_mode: String) -> void:
	for i in range(_cells.size()):
		var row := i - 1
		var is_payline := i == 2
		var bg := Color(1.0, 0.96, 0.86, 0.16) if is_payline else Color(0.18, 0.13, 0.09, 0.08)
		var border := Color(0.78, 0.58, 0.24, 0.55) if is_payline else Color(0.38, 0.28, 0.18, 0.22)
		var border_px := 1
		if is_payline:
			if highlight_mode == "win":
				bg = Color(1.0, 0.94, 0.68, 0.42)
				border = UIPalette.FOCUS_GOLD
				border_px = 2
			elif highlight_mode == "hazard":
				bg = Color(0.92, 0.35, 0.35, 0.35)
				border = UIPalette.ACCENT_CRIMSON
				border_px = 2
		if row >= 0 and _pattern_rows.has(row):
			bg = Color(1.0, 0.94, 0.72, 0.36)
			border = UIPalette.FOCUS_GOLD
			border_px = 2
		var haz_kind: StringName = _row_hazards.get(row, &"") if row >= 0 else &""
		if i < _hazard_badges.size():
			var hb := _hazard_badges[i]
			match haz_kind:
				&"burn":
					bg = Color("#F8D4B8")
					border = Color("#E86A24")
					border_px = 2
					hb.text = "BRN"
					hb.add_theme_color_override("font_color", Color("#FF8A38"))
					hb.visible = true
				&"frost":
					bg = Color("#CBEBF8")
					border = Color("#38B6E8")
					border_px = 2
					hb.text = "FRZ"
					hb.add_theme_color_override("font_color", Color("#7CE0FF"))
					hb.visible = true
				&"curse":
					bg = Color("#DEC8F2")
					border = Color("#9B4DE0")
					border_px = 2
					hb.text = "HEX"
					hb.add_theme_color_override("font_color", Color("#D294FF"))
					hb.visible = true
				_:
					hb.visible = false
		_cells[i].add_theme_stylebox_override(
			"panel",
			UIPalette.make_pixel_box(bg, border, border_px, 0, 2, 2)
		)


class _CellArtOverlay extends Control:
	var _symbol_id: StringName = &""
	var _hazard_kind: StringName = &""
	var _frame_idx: int = 0
	var _accum: float = 0.0

	func set_symbol_id(sid: StringName) -> void:
		if _symbol_id != sid:
			_symbol_id = sid
			queue_redraw()

	func set_hazard(hk: StringName) -> void:
		if _hazard_kind != hk:
			_hazard_kind = hk
			set_process(not hk.is_empty() and not UIMotion.reduced_motion)
			queue_redraw()

	func _process(delta: float) -> void:
		if UIMotion.reduced_motion or _hazard_kind.is_empty():
			set_process(false)
			return
		_accum += delta
		if _accum >= 0.22:
			_accum = 0.0
			_frame_idx = (_frame_idx + 1) % 3
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 10.0 or h < 10.0:
			return
		# Subtle non-color-only corner cues for Skull (pixel ticks) and Wild (pixel sparkles)
		if _symbol_id == &"skull":
			var sc := Color("#4D1A20", 0.45)
			var wi := floorf(w)
			var hi := floorf(h)
			draw_rect(Rect2(2, 2, 4, 1), sc, true)
			draw_rect(Rect2(2, 2, 1, 4), sc, true)
			draw_rect(Rect2(wi - 6, 2, 4, 1), sc, true)
			draw_rect(Rect2(wi - 3, 2, 1, 4), sc, true)
			draw_rect(Rect2(2, hi - 3, 4, 1), sc, true)
			draw_rect(Rect2(2, hi - 6, 1, 4), sc, true)
			draw_rect(Rect2(wi - 6, hi - 3, 4, 1), sc, true)
			draw_rect(Rect2(wi - 3, hi - 6, 1, 4), sc, true)
		elif _symbol_id == &"wild":
			var wc := Color("#F2C45A", 0.55)
			for pt in [Vector2(4, 4), Vector2(floorf(w) - 4, 4), Vector2(4, floorf(h) - 4), Vector2(floorf(w) - 4, floorf(h) - 4)]:
				draw_rect(Rect2(pt.x, pt.y - 2, 1, 5), wc, true)
				draw_rect(Rect2(pt.x - 2, pt.y, 5, 1), wc, true)

		# 3-frame pixel hazard overlays (Burn flames, Frost icicles, Curse glyphs)
		if _hazard_kind.is_empty():
			return
		var f := 0 if UIMotion.reduced_motion else _frame_idx
		match _hazard_kind:
			&"burn":
				var dy := floorf(float(f) * 2.0)
				draw_rect(Rect2(Vector2(3, h - 7 - dy), Vector2(3, 4)), Color("#F27248", 0.92), true)
				draw_rect(Rect2(Vector2(w - 6, h - 6 - (2.0 - dy)), Vector2(3, 4)), Color("#FFD98A", 0.90), true)
				draw_rect(Rect2(Vector2(floorf(w * 0.5) - 1, h - 5 - floorf(dy * 0.5)), Vector2(3, 3)), Color("#D64242", 0.85), true)
			&"frost":
				var ic := Color("#84E0FF", 0.92)
				var wi := floorf(w)
				# Stepped pixel frost corner icicles (zero vector triangles)
				draw_rect(Rect2(2, 2, 6, 2), ic, true)
				draw_rect(Rect2(2, 4, 4, 2), ic, true)
				draw_rect(Rect2(2, 6, 2, 2), ic, true)
				draw_rect(Rect2(wi - 8, 2, 6, 2), ic, true)
				draw_rect(Rect2(wi - 6, 4, 4, 2), ic, true)
				draw_rect(Rect2(wi - 4, 6, 2, 2), ic, true)
				if f == 1:
					draw_rect(Rect2(Vector2(wi - 7, floorf(h) - 7), Vector2(3, 3)), Color("#D6F6FF", 0.85), true)
			&"curse":
				var cc := Color("#9E56E0", 0.90)
				var pulse := 1.0 if f == 1 else 0.0
				draw_rect(Rect2(Vector2(3, 3), Vector2(3 + pulse, 3 + pulse)), cc, true)
				draw_rect(Rect2(Vector2(w - 6 - pulse, h - 6 - pulse), Vector2(3 + pulse, 3 + pulse)), Color("#E0B8FF", 0.85), true)
