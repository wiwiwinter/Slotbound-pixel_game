class_name CasinoMinigameModal
extends ColorRect

# Playable 5-second High-Low Card Flip casino mini-game for Mystery (?) encounters (v2.2.0).
signal minigame_finished(gold_won: int, summary_text: String)

const CARD_NAMES := {2: "2", 3: "3", 4: "4", 5: "5", 6: "6", 7: "7", 8: "8", 9: "9", 10: "10", 11: "J", 12: "Q", 13: "K"}
const STREAK_PAYOUTS := [0, 15, 35, 65]
const ENTRY_FEE_GOLD := 20
const BUST_HP_LOSS := 8

var rng := RandomNumberGenerator.new()
var current_card: int = 7
var streak: int = 0
var pot_gold: int = 0
var is_active: bool = false
var last_bust_hp_loss: int = 0
var _staked_player: CombatantState = null

var _card_panel: PanelContainer = null
var _card_label: Label = null
var _status_label: Label = null
var _higher_btn: Button = null
var _lower_btn: Button = null
var _cashout_btn: Button = null


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ModalBackdrop.attach(self, "res://assets/sprites/environment/treasure_shop_bg.png", 0.70)
	_build_ui()


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(316, 336)
	frame.clip_contents = true
	UIDesignSystem.style_cabinet_panel(frame, 12, 10)
	center.add_child(frame)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	frame.add_child(vbox)

	var title := Label.new()
	title.text = "BONE DEALER: HIGH-LOW"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", UIDesignSystem.FONT_BODY)
	title.add_theme_color_override("font_color", Color("#FFF4D2"))
	title.add_theme_color_override("font_outline_color", Color("#3A0A12"))
	title.add_theme_constant_override("outline_size", 3)
	title.add_theme_stylebox_override("normal", UIDesignSystem.make_crimson_ribbon_box(14, 5))
	vbox.add_child(title)

	_card_panel = PanelContainer.new()
	_card_panel.custom_minimum_size = Vector2(96, 84)
	_card_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UIDesignSystem.style_parchment_panel(_card_panel, 8, 8)
	vbox.add_child(_card_panel)

	_card_label = Label.new()
	_card_label.text = "7"
	_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card_label.add_theme_font_size_override("font_size", 30)
	_card_label.add_theme_color_override("font_color", UIPalette.PARCHMENT_INK)
	_card_panel.add_child(_card_label)

	_status_label = Label.new()
	_status_label.text = "Guess if the next card (2-K) is Higher or Lower!"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", UIDesignSystem.FONT_CAPTION)
	_status_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	vbox.add_child(_status_label)

	var guess_row := HBoxContainer.new()
	guess_row.add_theme_constant_override("separation", 8)
	vbox.add_child(guess_row)

	_higher_btn = Button.new()
	_higher_btn.custom_minimum_size = Vector2(120, 44)
	_higher_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_higher_btn.text = "HIGHER"
	UIDesignSystem.style_button(_higher_btn, &"amber")
	_higher_btn.pressed.connect(func() -> void: submit_guess(true))
	guess_row.add_child(_higher_btn)

	_lower_btn = Button.new()
	_lower_btn.custom_minimum_size = Vector2(120, 44)
	_lower_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lower_btn.text = "LOWER"
	UIDesignSystem.style_button(_lower_btn, &"selected")
	_lower_btn.pressed.connect(func() -> void: submit_guess(false))
	guess_row.add_child(_lower_btn)

	_cashout_btn = Button.new()
	_cashout_btn.custom_minimum_size = Vector2(0, 44)
	_cashout_btn.text = "Leave (0G)"
	UIDesignSystem.style_button(_cashout_btn, &"danger")
	_cashout_btn.pressed.connect(cash_out)
	vbox.add_child(_cashout_btn)


func try_enter_with_stake(player: CombatantState, seed_val: int = 0) -> bool:
	if player == null or player.gold < ENTRY_FEE_GOLD:
		return false
	player.gold -= ENTRY_FEE_GOLD
	player.gold_changed.emit(player.gold)
	_staked_player = player
	open_game(seed_val)
	return true


func open_game(seed_val: int = 0) -> void:
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()
	streak = 0
	pot_gold = 0
	last_bust_hp_loss = 0
	is_active = true
	current_card = rng.randi_range(4, 10)
	_refresh_labels("Ante: %dG (Bust -%d HP). Card [%s]: Higher or Lower?" % [ENTRY_FEE_GOLD, BUST_HP_LOSS, String(CARD_NAMES.get(current_card, str(current_card)))])
	visible = true
	UIMotion.pop_in(_card_panel)
	if _higher_btn != null:
		_higher_btn.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		cash_out()
		get_viewport().set_input_as_handled()


func submit_guess(guess_higher: bool) -> bool:
	if not is_active:
		return false
	var next_card := rng.randi_range(2, 13)
	while next_card == current_card:
		next_card = rng.randi_range(2, 13)
	var won := (next_card > current_card) if guess_higher else (next_card < current_card)
	current_card = next_card
	UIMotion.pop_badge(_card_panel)
	if won:
		streak = mini(3, streak + 1)
		pot_gold = STREAK_PAYOUTS[streak]
		if streak >= 3:
			var win_gold := pot_gold
			if _staked_player != null:
				_staked_player.add_gold(win_gold)
			_staked_player = null
			is_active = false
			visible = false
			minigame_finished.emit(win_gold, "High-Low 3x Streak! Won +%dG!" % win_gold)
			return true
		_refresh_labels("WIN! Flipped [%s]. Pot: %dG (Streak %d/3)" % [String(CARD_NAMES.get(current_card, str(current_card))), pot_gold, streak])
		return true
	else:
		is_active = false
		pot_gold = 0
		last_bust_hp_loss = BUST_HP_LOSS
		var actual_hp := 0
		if _staked_player != null:
			actual_hp = mini(maxi(0, _staked_player.current_hp - 1), BUST_HP_LOSS)
			if actual_hp > 0:
				_staked_player.apply_damage(actual_hp, false, true)
		_staked_player = null
		visible = false
		var hp_note := " (-%d HP)" % actual_hp if actual_hp > 0 else ""
		minigame_finished.emit(0, "Bust on [%s]! The House keeps the pot%s." % [String(CARD_NAMES.get(current_card, str(current_card))), hp_note])
		return false


func cash_out() -> void:
	if not is_active:
		visible = false
		return
	var payout := pot_gold
	if _staked_player != null and payout > 0:
		_staked_player.add_gold(payout)
	_staked_player = null
	is_active = false
	visible = false
	var msg := "Cashed out High-Low for +%dG!" % payout if payout > 0 else "Walked away from the table."
	minigame_finished.emit(payout, msg)


func _refresh_labels(msg: String) -> void:
	if _card_label != null:
		_card_label.text = String(CARD_NAMES.get(current_card, str(current_card)))
	if _status_label != null:
		_status_label.text = msg
	if _cashout_btn != null:
		_cashout_btn.text = "Cash Out (+%dG)" % pot_gold if pot_gold > 0 else "Leave Table"
