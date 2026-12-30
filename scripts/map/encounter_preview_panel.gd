extends PanelContainer
class_name EncounterPreviewPanel

signal enter_requested(map_node: DungeonMapNode)
signal back_requested

@onready var preview_icon: TextureRect = %PreviewIcon
@onready var title_label: Label = %PreviewTitleLabel
@onready var category_label: Label = %PreviewCategoryLabel
@onready var difficulty_label: Label = %PreviewDifficultyLabel
@onready var rewards_label: Label = %PreviewRewardsLabel
@onready var desc_label: Label = %PreviewDescLabel
@onready var enter_button: Button = %EnterEncounterButton
@onready var back_button: Button = %BackToMapButton

var current_node: DungeonMapNode = null


func _ready() -> void:
	UIDesignSystem.apply_number_font(title_label, 11)
	UIDesignSystem.apply_number_font(difficulty_label, 10)
	UIDesignSystem.apply_number_font(rewards_label, 10)
	if desc_label != null:
		desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UIDesignSystem.style_card(self, UIPalette.FOCUS_GOLD, UIPalette.BG_HUD, 10, 8)
	title_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	category_label.add_theme_color_override("font_color", UIPalette.TEXT_MANA)
	rewards_label.add_theme_color_override("font_color", Color("#9BE3A8"))
	desc_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	UIDesignSystem.style_button(enter_button, &"primary")
	UIDesignSystem.style_button(back_button, &"stone")
	enter_button.add_theme_font_size_override("font_size", 11)
	back_button.add_theme_font_size_override("font_size", 11)
	UIDesignSystem.attach_press_feedback(enter_button)
	UIDesignSystem.attach_press_feedback(back_button)

	enter_button.pressed.connect(func() -> void:
		if current_node != null:
			HapticsHelper.hit()
			visible = false
			enter_requested.emit(current_node)
	)
	back_button.pressed.connect(func() -> void:
		HapticsHelper.tap()
		visible = false
		back_requested.emit()
	)


func show_node(node: DungeonMapNode, can_enter: bool = true, revealed: bool = true, lock_reason: String = "") -> void:
	current_node = node
	if node == null:
		visible = false
		return

	if not revealed:
		title_label.text = "Unknown Location"
		category_label.text = "SHROUDED IN FOG"
		difficulty_label.text = "Difficulty: Unknown"
		difficulty_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		rewards_label.text = "Bonus: +10% Gold if entered while fogged"
		desc_label.text = "Thick dungeon fog hides what waits here. Advance closer or use a Map Fragment to scout ahead."
		preview_icon.texture = UIDesignSystem.get_ui_icon(&"prism")
		enter_button.visible = can_enter
		enter_button.disabled = not can_enter
		if can_enter:
			enter_button.text = "Enter Unknown"
			UIDesignSystem.style_button(enter_button, &"primary")
		visible = true
		UIMotion.pop_in(self)
		if can_enter:
			enter_button.grab_focus()
		else:
			back_button.grab_focus()
		return

	title_label.text = node.title
	var enc := node.encounter_data
	var et := node.encounter_type

	match et:
		EncounterNodeData.EncounterType.BOSS:
			category_label.text = "FLOOR BOSS ENCOUNTER"
			difficulty_label.text = "Difficulty: BOSS DANGER"
			difficulty_label.add_theme_color_override("font_color", UIPalette.TEXT_HP)
			rewards_label.text = "Rewards: Guaranteed Rare+ Relic, High Gold, Next Floor"
			desc_label.text = "A multi-phase guardian awaits at the summit. Prepare your holds and heals."
			preview_icon.texture = enc.enemy_stats.sprite if (enc != null and enc.enemy_stats != null and enc.enemy_stats.sprite != null) else UIDesignSystem.get_ui_icon(&"boss")
		EncounterNodeData.EncounterType.ELITE:
			category_label.text = "ELITE COMBAT"
			difficulty_label.text = "Difficulty: High Risk"
			difficulty_label.add_theme_color_override("font_color", UIPalette.TEXT_HP)
			rewards_label.text = "Rewards: Relic Drop Chance, Rare Gear, Bonus Gold"
			desc_label.text = "A fierce dungeon champion wielding status curses and heavy strikes."
			preview_icon.texture = enc.enemy_stats.sprite if (enc != null and enc.enemy_stats != null and enc.enemy_stats.sprite != null) else UIDesignSystem.get_ui_icon(&"elite")
		EncounterNodeData.EncounterType.TREASURE:
			category_label.text = "TREASURE VAULT"
			difficulty_label.text = "Difficulty: Safe"
			difficulty_label.add_theme_color_override("font_color", Color("#9BE3A8"))
			rewards_label.text = "Rewards: Gold Coffer, Max HP, Equipment or Relic Shrine"
			desc_label.text = "An unguarded gilded reliquary hidden off the main dungeon trail."
			preview_icon.texture = UIDesignSystem.get_ui_icon(&"treasure")
		EncounterNodeData.EncounterType.MERCHANT:
			category_label.text = "WANDERING BROKER"
			difficulty_label.text = "Difficulty: Safe"
			difficulty_label.add_theme_color_override("font_color", Color("#9BE3A8"))
			rewards_label.text = "Services: Buy/Sell Gear, Relics, Skull Forge, Tri-Line Prism"
			desc_label.text = "Trade your earned Gold for permanent run upgrades and reel calibration."
			preview_icon.texture = UIDesignSystem.get_ui_icon(&"merchant")
		EncounterNodeData.EncounterType.REST:
			category_label.text = "REST SITE"
			difficulty_label.text = "Difficulty: Safe / Risk"
			difficulty_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
			rewards_label.text = "Choices: Heal 40% HP, +2 Atk, +2 Def, or Blood Altar Pact"
			desc_label.text = "A warm ember brazier to mend wounds, sharpen steel, or strike a dark pact."
			preview_icon.texture = UIDesignSystem.get_ui_icon(&"rest")
		EncounterNodeData.EncounterType.MYSTERY:
			category_label.text = "MYSTERY GAMBLE (?)"
			difficulty_label.text = "Difficulty: High Stakes"
			difficulty_label.add_theme_color_override("font_color", Color("#C278FF"))
			rewards_label.text = "Choices: Bone Dealer Relic Ante, Cursed Anvil (+3 Atk), or Cashout"
			desc_label.text = "A shadowy casino table offering dangerous trades and rare fortunes."
			preview_icon.texture = UIDesignSystem.get_ui_icon(&"prism")
		_:
			category_label.text = "COMBAT SKIRMISH"
			difficulty_label.text = "Difficulty: Normal"
			difficulty_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
			rewards_label.text = "Rewards: Gold Bounty, Gear Drop, Reel Weight Upgrade"
			desc_label.text = node.subtitle if not node.subtitle.is_empty() else "Defeat this foe to advance deeper into the dungeon."
			preview_icon.texture = enc.enemy_stats.sprite if (enc != null and enc.enemy_stats != null and enc.enemy_stats.sprite != null) else UIDesignSystem.get_ui_icon(&"normal")

	if enc != null and enc.is_combat_encounter() and enc.enemy_stats != null:
		title_label.text = "%s (%d HP | %d Atk)" % [node.title, enc.enemy_stats.max_hp, enc.enemy_stats.base_attack]

	var action_label := "Engage Battle" if (enc != null and enc.is_combat_encounter()) else "Enter Location"
	_apply_enter_button_state(can_enter, action_label, lock_reason)
	visible = true
	UIMotion.pop_in(self)
	if can_enter:
		enter_button.grab_focus()
	else:
		back_button.grab_focus()


func _apply_enter_button_state(can_enter: bool, active_label: String, lock_reason: String) -> void:
	enter_button.visible = true
	enter_button.disabled = not can_enter
	if can_enter:
		enter_button.text = active_label
		UIDesignSystem.style_button(enter_button, &"primary")
	else:
		enter_button.text = lock_reason if not lock_reason.is_empty() else "Unavailable"
		UIDesignSystem.style_button(enter_button, &"stone")
