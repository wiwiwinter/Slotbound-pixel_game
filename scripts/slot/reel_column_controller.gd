class_name ReelColumnController
extends PanelContainer

signal reel_ticked(reel_index: int)
signal reel_stopped(reel_index: int, final_window: Array[SlotSymbolData])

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
var _buffer_symbols: Array[SlotSymbolData] = []

var _scroll_offset: float = 0.0
var _stop_queue: Array[SlotSymbolData] = []
var _target_window: Array[SlotSymbolData] = []
var _prob_config: SlotProbabilityConfig
var _rng: RandomNumberGenerator
var _settle_elapsed: float = 0.0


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

	_cells.clear()
	_icons.clear()
	for i in range(4):
		var cell := PanelContainer.new()
		cell.name = "StripCell%d" % i
		_clip_box.add_child(cell)

		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.custom_minimum_size = Vector2(26, 26)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cell.add_child(icon)

		_cells.append(cell)
		_icons.append(icon)

	_apply_idle_cell_styles("none")
	_layout_cells()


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
	state = ReelState.SPINNING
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
	set_process(false)
	_refresh_textures()
	_apply_idle_cell_styles("none")
	_layout_cells()
	reel_stopped.emit(reel_index, current_window.duplicate())


func is_busy() -> bool:
	return state != ReelState.IDLE


func set_payline_highlight(mode: String) -> void:
	_apply_idle_cell_styles(mode)


func _process(delta: float) -> void:
	if state == ReelState.SPINNING:
		_advance_strip(spin_speed_px * delta)
	elif state == ReelState.STOPPING:
		_advance_strip(stop_speed_px * delta)
	elif state == ReelState.SETTLING:
		_settle_elapsed += delta
		if _settle_elapsed >= 0.075:
			_scroll_offset = 0.0
			_layout_cells()
			state = ReelState.IDLE
			set_process(false)
			_apply_idle_cell_styles("none")
			reel_stopped.emit(reel_index, current_window.duplicate())
		else:
			# Subtle 2px mechanical clunk settle snapped to integer pixel grid.
			var t := _settle_elapsed / 0.075
			_scroll_offset = roundf(sin(t * PI) * 2.0)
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


func _layout_cells() -> void:
	if _clip_box == null or _cells.is_empty():
		return
	var w := maxf(32.0, _clip_box.size.x)
	var snapped_offset := roundf(_scroll_offset)
	for i in range(4):
		var y_pos := float(i - 1) * CELL_STRIDE + snapped_offset
		_cells[i].position = Vector2(0.0, y_pos)
		_cells[i].size = Vector2(w, CELL_HEIGHT)


func _apply_spinning_cell_styles() -> void:
	var motion_box := UIPalette.make_pixel_box(UIPalette.REEL_STONE_FACE, Color("#7A776E"), 1, 0, 2, 2)
	for cell in _cells:
		cell.add_theme_stylebox_override("panel", motion_box)


func _apply_idle_cell_styles(highlight_mode: String) -> void:
	for i in range(_cells.size()):
		var is_payline := i == 2
		var bg := Color("#ECE9E1") if is_payline else UIPalette.REEL_STONE_SHADE
		var border := UIPalette.ACCENT_CRIMSON if is_payline else Color("#7A776E")
		var border_px := 1
		if is_payline:
			if highlight_mode == "win":
				bg = Color("#FFF6DC")
				border = UIPalette.FOCUS_GOLD
				border_px = 2
			elif highlight_mode == "hazard":
				bg = Color("#F5D8D8")
				border = UIPalette.ACCENT_CRIMSON
				border_px = 2
		_cells[i].add_theme_stylebox_override(
			"panel",
			UIPalette.make_pixel_box(bg, border, border_px, 0, 2, 2)
		)
