extends PanelContainer
class_name SlotMachinePanel

signal spin_started
signal reel_landed(reel_index: int, window: Array[SlotSymbolData])
signal spin_completed(result: SlotSpinResult)

enum ViewState { LOADING, READY, EMPTY, ERROR }

@export var probability_config: SlotProbabilityConfig
@export var first_reel_spin_time: float = 0.18
@export var reel_stop_stagger: float = 0.06

@onready var header_bar: PanelContainer = %CabinetHeader
@onready var status_tag: Label = %CostTag
@onready var reel_well: PanelContainer = %ReelWell
@onready var reel_controllers: Array[ReelColumnController] = [%ReelCol0, %ReelCol1, %ReelCol2]
@onready var lever_button: Button = %LeverButton
@onready var spin_button: Button = %SpinButton
@onready var readout_panel: PanelContainer = %ReadoutPanel
@onready var readout_label: Label = %ReadoutLabel
@onready var sfx_hooks: SfxHooks = %SfxHooks

var current_state: ViewState = ViewState.READY
var rng := RandomNumberGenerator.new()
var is_spinning: bool = false
var combat_locked: bool = false
var spin_count: int = 0
var last_result: SlotSpinResult = null

var _pending_windows: Array = []
var _reels_stopped_count: int = 0
var _focus_restore_target: Control = null
var _next_stop_reel_idx: int = -1
var _stop_delay_remaining: float = 0.0


func _ready() -> void:
	set_process(false)
	if probability_config == null:
		probability_config = load("res://resources/slot/default_probabilities.tres") as SlotProbabilityConfig
	rng.randomize()
	_apply_styles()
	_connect_signals()
	_initialize_reels()
	set_view_state(ViewState.READY)


func _apply_styles() -> void:
	add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_CABINET, UIPalette.BORDER_IRON_DARK, 2, 0, 6, 5)
	)
	header_bar.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.BORDER_IRON_DARK, 2, 0, 6, 2)
	)
	reel_well.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_CABINET_RECESSED, UIPalette.BORDER_IRON_DARK, 2, 0, 4, 4)
	)
	for col in reel_controllers:
		col.add_theme_stylebox_override(
			"panel",
			UIPalette.make_pixel_box(UIPalette.REEL_STONE_FACE, UIPalette.BORDER_IRON_DARK, 2, 0, 3, 3)
		)

	var spin_normal := UIPalette.make_pixel_box(UIPalette.ACCENT_CRIMSON, UIPalette.BORDER_IRON_DARK, 2, 2, 8, 6)
	var spin_hover := UIPalette.make_pixel_box(UIPalette.ACCENT_CRIMSON_HOVER, UIPalette.FOCUS_GOLD, 2, 2, 8, 6)
	var spin_pressed := UIPalette.make_pixel_box(UIPalette.ACCENT_CRIMSON_PRESSED, UIPalette.BORDER_IRON_DARK, 2, 2, 8, 6)
	spin_button.add_theme_stylebox_override("normal", spin_normal)
	spin_button.add_theme_stylebox_override("hover", spin_hover)
	spin_button.add_theme_stylebox_override("pressed", spin_pressed)
	spin_button.add_theme_color_override("font_color", UIPalette.TEXT_ON_CRIMSON)

	readout_panel.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_CABINET_RECESSED, UIPalette.BORDER_IRON_DARK, 1, 0, 6, 3)
	)
	status_tag.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)


func _connect_signals() -> void:
	lever_button.pressed.connect(func() -> void: request_spin(lever_button))
	spin_button.pressed.connect(func() -> void: request_spin(spin_button))
	for idx in range(reel_controllers.size()):
		var rc := reel_controllers[idx]
		rc.reel_index = idx
		rc.reel_ticked.connect(_on_reel_ticked)
		rc.reel_stopped.connect(_on_single_reel_stopped)


func _initialize_reels() -> void:
	if probability_config == null or probability_config.symbols.size() < 9:
		set_view_state(ViewState.ERROR, "Symbol definitions missing in probability_config.")
		return
	# Display all 9 initial symbols cleanly before the player's first spin.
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


func set_rng_seed(seed_value: int) -> void:
	rng.seed = seed_value


func request_spin(source_control: Control = null) -> bool:
	if is_spinning or combat_locked or current_state != ViewState.READY or probability_config == null:
		return false
	if probability_config.get_total_weight() <= 0.0:
		set_view_state(ViewState.EMPTY, "All symbol weights are zero. Adjust probabilities.")
		return false

	_focus_restore_target = source_control if (source_control != null and source_control.has_focus()) else null
	is_spinning = true
	spin_count += 1
	_reels_stopped_count = 0
	_pending_windows.clear()

	lever_button.disabled = true
	lever_button.text = "..."
	spin_button.disabled = true
	spin_button.text = "Spinning..."
	status_tag.text = "Spin #%d" % spin_count
	status_tag.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	readout_label.text = "Reels spinning..."

	sfx_hooks.play_cue(&"lever_pull")
	spin_started.emit()

	for col_idx in range(reel_controllers.size()):
		var target_win := probability_config.roll_reel_window(rng, col_idx, 3)
		_pending_windows.append(target_win)
		reel_controllers[col_idx].start_spin(target_win, probability_config, rng)

	# Trigger Reel 0 stop after initial spin burst; subsequent reels chain causally after each stop.
	_next_stop_reel_idx = 0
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


func _on_reel_ticked(reel_idx: int) -> void:
	# Play subtle pitch-varied tick only from the leading active reel to avoid audio clutter.
	if reel_idx == _reels_stopped_count:
		sfx_hooks.play_cue(&"reel_tick", 0.96 + float(reel_idx) * 0.05)


func _on_single_reel_stopped(reel_idx: int, final_window: Array[SlotSymbolData]) -> void:
	_reels_stopped_count += 1
	sfx_hooks.play_cue(&"reel_stop", 0.95 + float(reel_idx) * 0.08)
	reel_landed.emit(reel_idx, final_window)

	if _reels_stopped_count >= reel_controllers.size():
		_finalize_spin()
	else:
		var next_idx := reel_idx + 1
		if next_idx < reel_controllers.size() and reel_controllers[next_idx].state == ReelColumnController.ReelState.SPINNING:
			if reel_stop_stagger <= 0.0:
				reel_controllers[next_idx].begin_stopping()
			else:
				_next_stop_reel_idx = next_idx
				_stop_delay_remaining = reel_stop_stagger
				set_process(true)


func _finalize_spin() -> void:
	var final_grid: Array = []
	for rc in reel_controllers:
		final_grid.append(rc.current_window.duplicate())

	last_result = SlotComboEvaluator.evaluate_grid(final_grid)
	_apply_result_presentation(last_result)

	is_spinning = false
	var should_disable := current_state != ViewState.READY or combat_locked
	lever_button.disabled = should_disable
	lever_button.text = "Pull"
	spin_button.disabled = should_disable
	spin_button.text = "Spin Reels"

	if _focus_restore_target != null and not _focus_restore_target.disabled:
		_focus_restore_target.grab_focus()
	_focus_restore_target = null

	spin_completed.emit(last_result)


func _apply_result_presentation(result: SlotSpinResult) -> void:
	for col_idx in range(reel_controllers.size()):
		var mode := "none"
		if result.winning_reel_indices.has(col_idx):
			mode = "hazard" if result.is_hazard_outcome else "win"
		reel_controllers[col_idx].set_payline_highlight(mode)

	readout_label.text = result.summary_text

	match result.combo_type:
		SlotSpinResult.ComboType.JACKPOT_WILD, SlotSpinResult.ComboType.THREE_OF_A_KIND:
			status_tag.text = "3x Match!"
			status_tag.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
			sfx_hooks.play_cue(&"win_triple")
		SlotSpinResult.ComboType.PAIR:
			status_tag.text = "Pair Match"
			status_tag.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
			sfx_hooks.play_cue(&"win_pair")
		SlotSpinResult.ComboType.HAZARD_TRIPLE, SlotSpinResult.ComboType.HAZARD_PAIR:
			status_tag.text = "Skull Omen"
			status_tag.add_theme_color_override("font_color", UIPalette.TEXT_HP)
			sfx_hooks.play_cue(&"skull_omen")
		_:
			status_tag.text = "No Match"
			status_tag.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)


func set_combat_locked(locked: bool) -> void:
	combat_locked = locked
	var should_disable := current_state != ViewState.READY or is_spinning or combat_locked
	lever_button.disabled = should_disable
	spin_button.disabled = should_disable


func set_view_state(state: ViewState, message: String = "") -> void:
	current_state = state
	reel_well.visible = state == ViewState.READY
	lever_button.disabled = state != ViewState.READY or is_spinning or combat_locked
	spin_button.disabled = state != ViewState.READY or is_spinning or combat_locked
	match state:
		ViewState.READY:
			if last_result == null:
				status_tag.text = "Ready"
				readout_label.text = "Tap Spin Reels or Pull lever to roll the payline."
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
