class_name HeroClassData
extends RefCounted

const CLASSES := [
	{
		"id": "ironclad",
		"title": "Ironclad",
		"archetype": "Knight",
		"role": "Vanguard Knight",
		"difficulty": "Balanced",
		"description": "Steel-clad veteran who anchors the front line with heavy armor, kite shield, and steady broadsword strikes.",
		"special_ability": "Stalwart Vanguard: High HP & Def with boosted Sword & Shield reels.",
		"slot_bonus_text": "+5 Sword, +4 Shield Wt | 2 Holds, 1 Reroll",
		"summary": "50 HP | 9 Atk | 7 Def | +Sword/Shield",
		"idle_sheet": "res://assets/sprites/characters/classes/class_ironclad_idle.png",
		"max_hp": 50,
		"attack": 9,
		"defense": 7,
		"crit_chance": 0.15,
		"luck": 3,
		"starting_gold": 0,
		"bonus_holds": 0,
		"bonus_rerolls": 0,
		"weight_bonuses": {&"sword": 5.0, &"shield": 4.0},
		"starter_weapon": &"rusted_broadsword",
		"starter_armor": &"brigandine_coat",
		"starter_acc": &"",
	},
	{
		"id": "stormcaller",
		"title": "Stormcaller",
		"archetype": "Mage",
		"role": "Arcane Battlemage",
		"difficulty": "Tactical",
		"description": "Arcane scholar channeling stormlight through an orb and staff to chain high-crit Lightning combos.",
		"special_ability": "Arcane Surge: 3 Rerolls per battle and boosted Lightning reel weight.",
		"slot_bonus_text": "+6 Lightning Wt | 1 Hold, 3 Rerolls",
		"summary": "42 HP | 9 Atk | 25% Crit | 3 Rerolls, +Lightning",
		"idle_sheet": "res://assets/sprites/characters/classes/class_stormcaller_idle.png",
		"max_hp": 42,
		"attack": 9,
		"defense": 4,
		"crit_chance": 0.25,
		"luck": 4,
		"starting_gold": 0,
		"bonus_holds": -1,
		"bonus_rerolls": 2,
		"weight_bonuses": {&"lightning": 6.0},
		"starter_weapon": &"stormblade",
		"starter_armor": &"shadow_cloak",
		"starter_acc": &"",
	},
	{
		"id": "gilded_rogue",
		"title": "Gilded Rogue",
		"archetype": "Rogue",
		"role": "High-Roller Gambler",
		"difficulty": "High Crit",
		"description": "Hooded shadowblade with dual daggers who stacks Luck, extra Holds, and Gold wagers for lethal bursts.",
		"special_ability": "Loaded Sleeves: Starts with 25G, 6 Luck, and 3 Holds for precision spins.",
		"slot_bonus_text": "+5 Gold, +4 Diamond Wt | 3 Holds",
		"summary": "46 HP | 6 Luck | +25G | 3 Holds, +Gold/Diamond",
		"idle_sheet": "res://assets/sprites/characters/classes/class_gilded_rogue_idle.png",
		"max_hp": 46,
		"attack": 8,
		"defense": 5,
		"crit_chance": 0.20,
		"luck": 6,
		"starting_gold": 25,
		"bonus_holds": 1,
		"bonus_rerolls": 0,
		"weight_bonuses": {&"gold": 5.0, &"diamond": 4.0},
		"starter_weapon": &"rusted_broadsword",
		"starter_armor": &"shadow_cloak",
		"starter_acc": &"coin_charm",
	},
	{
		"id": "paladin",
		"title": "Paladin",
		"archetype": "Paladin",
		"role": "Sacred Guardian",
		"difficulty": "Guardian",
		"description": "Radiant templar clad in gilded white plate who turns healing and shields into an unbreakable bastion.",
		"special_ability": "Holy Ward: Gains +3 bonus Block whenever you heal or defend.",
		"slot_bonus_text": "+5 Heart, +5 Shield Wt | 2 Holds, 1 Reroll",
		"summary": "54 HP | 7 Atk | 7 Def | +3 Ward Block, +Heart/Shield",
		"idle_sheet": "res://assets/sprites/characters/classes/class_paladin_idle.png",
		"max_hp": 54,
		"attack": 7,
		"defense": 7,
		"crit_chance": 0.12,
		"luck": 3,
		"starting_gold": 5,
		"bonus_holds": 0,
		"bonus_rerolls": 0,
		"weight_bonuses": {&"heart": 5.0, &"shield": 5.0},
		"starter_weapon": &"rusted_broadsword",
		"starter_armor": &"brigandine_coat",
		"starter_acc": &"",
	},
	{
		"id": "warlock",
		"title": "Warlock",
		"archetype": "Warlock",
		"role": "Hexblade Occultist",
		"difficulty": "High Risk",
		"description": "Cursed ritualist wielding dark-violet magic that turns Skull omens into piercing life-drain retaliation.",
		"special_ability": "Blood Pact: Skull curses strike enemy for 7/14 piercing dmg & drain +2 HP.",
		"slot_bonus_text": "+4 Wild, +3 Skull Wt | 2 Holds, 2 Rerolls",
		"summary": "44 HP | 10 Atk | 20% Crit | Skull Retaliation & Drain",
		"idle_sheet": "res://assets/sprites/characters/classes/class_warlock_idle.png",
		"max_hp": 44,
		"attack": 10,
		"defense": 4,
		"crit_chance": 0.20,
		"luck": 4,
		"starting_gold": 0,
		"bonus_holds": 0,
		"bonus_rerolls": 1,
		"weight_bonuses": {&"wild": 4.0, &"skull": 3.0},
		"starter_weapon": &"stormblade",
		"starter_armor": &"shadow_cloak",
		"starter_acc": &"",
	},
]


static func get_all_classes() -> Array:
	return CLASSES


static func get_class_def(class_id: String) -> Dictionary:
	for entry in CLASSES:
		if String(entry["id"]) == class_id:
			return entry
	return CLASSES[0]


static func get_idle_sheet_texture(class_id: String) -> Texture2D:
	var cdef := get_class_def(class_id)
	var p := String(cdef.get("idle_sheet", ""))
	if not p.is_empty() and ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null


static func get_portrait_texture(class_id: String) -> Texture2D:
	var sheet := get_idle_sheet_texture(class_id)
	if sheet == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0.0, 0.0, float(sheet.get_width()) * 0.25, float(sheet.get_height()))
	return atlas


static func get_next_class_id(current_id: String) -> String:
	for idx in range(CLASSES.size()):
		if String(CLASSES[idx]["id"]) == current_id:
			return String(CLASSES[(idx + 1) % CLASSES.size()]["id"])
	return String(CLASSES[0]["id"])


static func apply_class_to_run(
	class_id: String,
	player: CombatantState,
	inventory: InventoryManager,
	prob_config: SlotProbabilityConfig
) -> void:
	var cdef := get_class_def(class_id)
	if player != null:
		player.hero_class_id = String(cdef["id"])
	if String(cdef["id"]) == "ironclad":
		# Preserve default starter loadout while applying Vanguard stats & Sword/Shield reel weights.
		if player != null:
			player.attack = int(cdef["attack"])
			player.defense = int(cdef["defense"])
		if prob_config != null:
			var iwbon: Dictionary = cdef["weight_bonuses"]
			for sid in iwbon.keys():
				prob_config.add_weight_modifier(sid, float(iwbon[sid]))
		return

	if player != null:
		player.display_name = String(cdef["title"])
		player.max_hp = int(cdef["max_hp"])
		player.current_hp = player.max_hp
		player.attack = int(cdef["attack"])
		player.defense = int(cdef["defense"])
		player.crit_chance = float(cdef["crit_chance"])
		player.luck = int(cdef["luck"])
		player.hp_changed.emit(player.current_hp, player.max_hp)
		var g_bonus := int(cdef["starting_gold"])
		if g_bonus > 0:
			player.add_gold(g_bonus)

	if inventory != null:
		var wpn := inventory.catalog.get_item(cdef["starter_weapon"])
		var arm := inventory.catalog.get_item(cdef["starter_armor"])
		if wpn != null:
			inventory.equipped[InventoryManager.EquipSlot.WEAPON] = wpn
		if arm != null:
			inventory.equipped[InventoryManager.EquipSlot.ARMOR] = arm
		var acc_id: StringName = cdef["starter_acc"]
		if not acc_id.is_empty():
			var acc := inventory.catalog.get_item(acc_id)
			if acc != null:
				inventory.equipped[InventoryManager.EquipSlot.ACCESSORY_1] = acc
		inventory.recalculate_and_apply_bonuses()
		inventory.inventory_changed.emit()

	if prob_config != null:
		var wbon: Dictionary = cdef["weight_bonuses"]
		for sid in wbon.keys():
			prob_config.add_weight_modifier(sid, float(wbon[sid]))
		if player != null:
			prob_config.set_luck_points(player.luck)
