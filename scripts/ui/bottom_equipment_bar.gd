extends PanelContainer
class_name BottomEquipmentBar

signal slot_selected(slot_index: int, slot_data: Dictionary)

enum ViewState { LOADING, READY, EMPTY, ERROR }

const PROTOTYPE_SLOTS := [
	{
		"slot_type": "Weapon",
		"name": "Rusted Broadsword",
		"icon": "res://assets/sprites/ui/gear_sword.png",
		"occupied": true,
		"note": "Placeholder gear (Stats active in Phase 5)",
	},
	{
		"slot_type": "Armor",
		"name": "Brigandine Coat",
		"icon": "res://assets/sprites/ui/gear_armor.png",
		"occupied": true,
		"note": "Placeholder gear (Stats active in Phase 5)",
	},
	{
		"slot_type": "Helm",
		"name": "Iron Visor",
		"icon": "res://assets/sprites/ui/gear_helm.png",
		"occupied": true,
		"note": "Placeholder gear (Stats active in Phase 5)",
	},
	{
		"slot_type": "Relic",
		"name": "Bone Luck Die",
		"icon": "res://assets/sprites/ui/gear_relic.png",
		"occupied": true,
		"note": "Placeholder relic (Effects active in Phase 6)",
	},
	{
		"slot_type": "Consumable",
		"name": "Crimson Vial x1",
		"icon": "res://assets/sprites/ui/gear_potion.png",
		"occupied": true,
		"note": "Placeholder item (Use active in Phase 5)",
	},
	{
		"slot_type": "Empty",
		"name": "Open Gear Slot",
		"icon": "",
		"occupied": false,
		"note": "Empty state: Collect gear in Phase 5 to equip here",
	},
]

@onready var slots_row: HBoxContainer = %SlotsRow
@onready var inspector_panel: PanelContainer = %InspectorPanel
@onready var capacity_label: Label = %CapacityLabel
@onready var detail_label: Label = %DetailLabel

var slot_buttons: Array[Button] = []
var selected_index: int = 0
var current_state: ViewState = ViewState.READY


func _ready() -> void:
	_apply_styles()
	_setup_buttons()
	select_slot(0)
	set_view_state(ViewState.READY)


func _apply_styles() -> void:
	add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.BORDER_IRON_DARK, 2, 0, 5, 5)
	)
	inspector_panel.add_theme_stylebox_override(
		"panel",
		UIPalette.make_pixel_box(UIPalette.BG_CABINET_RECESSED, UIPalette.BORDER_IRON_DARK, 1, 0, 6, 2)
	)
	capacity_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
	detail_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)


func _setup_buttons() -> void:
	slot_buttons.clear()
	for idx in range(slots_row.get_child_count()):
		var btn := slots_row.get_child(idx) as Button
		slot_buttons.append(btn)
		var entry: Dictionary = PROTOTYPE_SLOTS[idx]
		if entry["occupied"] and not String(entry["icon"]).is_empty():
			btn.icon = load(entry["icon"]) as Texture2D
			btn.text = ""
		else:
			btn.icon = null
			btn.text = "+"
		btn.pressed.connect(func() -> void: select_slot(idx))


func select_slot(index: int) -> void:
	if index < 0 or index >= PROTOTYPE_SLOTS.size():
		return
	selected_index = index
	_refresh_tab_styles()
	var entry: Dictionary = PROTOTYPE_SLOTS[selected_index]
	capacity_label.text = "5/6"
	if entry["occupied"]:
		detail_label.text = "%s: %s [%s]" % [entry["slot_type"], entry["name"], entry["note"]]
	else:
		detail_label.text = "%s" % entry["note"]
	slot_selected.emit(selected_index, entry)


func clear_selection_preview() -> void:
	selected_index = -1
	_refresh_tab_styles()
	detail_label.text = "Tap or Tab+Enter a stone slot to inspect gear."


func _refresh_tab_styles() -> void:
	for idx in range(slot_buttons.size()):
		var btn := slot_buttons[idx]
		var occupied: bool = PROTOTYPE_SLOTS[idx]["occupied"]
		var is_active := idx == selected_index
		if is_active:
			var active_box := UIPalette.make_pixel_box(
				UIPalette.TAB_AMBER_ACTIVE, UIPalette.BORDER_IRON_DARK, 2, 2, 4, 4
			)
			btn.add_theme_stylebox_override("normal", active_box)
			btn.add_theme_stylebox_override("hover", active_box)
			btn.add_theme_color_override("font_color", UIPalette.TAB_AMBER_INK)
		elif occupied:
			btn.add_theme_stylebox_override(
				"normal",
				UIPalette.make_pixel_box(UIPalette.TAB_STONE_IDLE, UIPalette.BORDER_IRON_DARK, 2, 2, 4, 4)
			)
			btn.add_theme_stylebox_override(
				"hover",
				UIPalette.make_pixel_box(UIPalette.TAB_STONE_HOVER, UIPalette.TAB_STONE_BORDER, 2, 2, 4, 4)
			)
			btn.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		else:
			btn.add_theme_stylebox_override(
				"normal",
				UIPalette.make_pixel_box(UIPalette.BG_CABINET_RECESSED, UIPalette.TAB_STONE_BORDER, 1, 2, 4, 4)
			)
			btn.add_theme_stylebox_override(
				"hover",
				UIPalette.make_pixel_box(UIPalette.BG_HUD, UIPalette.FOCUS_GOLD, 1, 2, 4, 4)
			)
			btn.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)


func set_view_state(state: ViewState, message: String = "") -> void:
	current_state = state
	slots_row.visible = state == ViewState.READY
	match state:
		ViewState.READY:
			if selected_index >= 0:
				select_slot(selected_index)
		ViewState.LOADING:
			capacity_label.text = "--/--"
			detail_label.text = message if not message.is_empty() else "Loading equipment loadout..."
		ViewState.EMPTY:
			capacity_label.text = "0/6"
			detail_label.text = message if not message.is_empty() else "No equipment unlocked yet. Defeat enemies in Phase 5."
		ViewState.ERROR:
			capacity_label.text = "ERR"
			detail_label.text = message if not message.is_empty() else "Loadout error. Verify equipment icon assets."
