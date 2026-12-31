class_name SaveManager
extends Node

signal meta_changed
signal run_save_changed(has_save: bool)

const META_FILE_NAME := "meta_profile.json"
const RUN_FILE_NAME := "active_run.json"
const MAX_HISTORY_ENTRIES := 12
const CURRENT_META_VERSION := 2
const CURRENT_RUN_VERSION := 2
const UNKNOWN_ITEM_GOLD_COMPENSATION := 15
const UNKNOWN_RELIC_GOLD_COMPENSATION := 30
const MAX_SOUL_SHARDS_CAP := 99999

# Sanctuary Bounty Board Run Contracts (Category D #19)
const BOUNTY_DEFS := [
	{"id": "bounty_jackpots", "title": "Jackpot Hunter", "desc": "Land 2+ Jackpots in a single run.", "reward": 15},
	{"id": "bounty_big_hit", "title": "Heavy Hitter", "desc": "Deal 45+ damage in a single hit.", "reward": 15},
	{"id": "bounty_floor2", "title": "Crypt Delver", "desc": "Reach Floor 2 or deeper in a run.", "reward": 20},
]

const DAILY_BOUNTY_POOL: Array[Dictionary] = [
	{"id": "daily_duo_win", "title": "Twin Slayers", "desc": "Win a Double Battle", "reward": 25},
	{"id": "daily_reaction", "title": "Elemental Tactician", "desc": "Trigger Shatter Shock or Riposte", "reward": 25},
	{"id": "daily_elite", "title": "Elite Executioner", "desc": "Defeat an Elite foe", "reward": 25},
	{"id": "daily_floor3", "title": "Deep Descent", "desc": "Reach Floor 3", "reward": 25},
	{"id": "daily_shop_spend", "title": "High Spender", "desc": "Spend 50G at a Merchant", "reward": 25},
	{"id": "daily_endless", "title": "Abyssal Climber", "desc": "Reach Endless Floor 5", "reward": 25},
]

const UPGRADE_DEFS := [
	{
		"id": "iron_constitution",
		"title": "Iron Constitution",
		"desc": "+5 Starting Max HP per rank.",
		"max_level": 5,
		"base_cost": 12,
		"cost_step": 8,
	},
	{
		"id": "sharpened_edge",
		"title": "Sharpened Edge",
		"desc": "+1 Starting Attack per rank.",
		"max_level": 4,
		"base_cost": 15,
		"cost_step": 10,
	},
	{
		"id": "starting_purse",
		"title": "Starting Purse",
		"desc": "+15 Starting Gold per rank.",
		"max_level": 4,
		"base_cost": 10,
		"cost_step": 8,
	},
	{
		"id": "lucky_coin",
		"title": "Lucky Coin",
		"desc": "+1 Starting Luck per rank.",
		"max_level": 3,
		"base_cost": 18,
		"cost_step": 12,
	},
	{
		"id": "bastion_ward",
		"title": "Bastion Ward",
		"desc": "+1 Starting Defense per rank.",
		"max_level": 4,
		"base_cost": 14,
		"cost_step": 10,
	},
	{
		"id": "mending_grace",
		"title": "Mending Grace",
		"desc": "+2 Starting Heal Power per rank.",
		"max_level": 3,
		"base_cost": 14,
		"cost_step": 10,
	},
	{
		"id": "keen_instinct",
		"title": "Keen Instinct",
		"desc": "+3% Starting Crit Chance per rank.",
		"max_level": 4,
		"base_cost": 16,
		"cost_step": 12,
	},
	{
		"id": "golden_touch",
		"title": "Golden Touch",
		"desc": "+3 Wild Symbol Weight per rank.",
		"max_level": 3,
		"base_cost": 20,
		"cost_step": 14,
	},
	{
		"id": "jackpot_favor",
		"title": "Jackpot Favor",
		"desc": "+4 Diamond Symbol Weight per rank.",
		"max_level": 3,
		"base_cost": 18,
		"cost_step": 12,
	},
	{
		"id": "soul_harvester",
		"title": "Soul Harvester",
		"desc": "+15% Soul Shards earned from runs per rank.",
		"max_level": 3,
		"base_cost": 22,
		"cost_step": 16,
	},
]

const UNLOCKABLE_EQUIPMENT := [
	{
		"item_id": "twin_fangs",
		"title": "Twin Fang Daggers",
		"desc": "Uncommon Rogue blades with high Crit and Sword reel weight.",
		"cost": 10,
	},
	{
		"item_id": "gamblers_vest",
		"title": "Gambler's Coat",
		"desc": "Uncommon velvet coat boosting Gold and Wild reel odds.",
		"cost": 10,
	},
	{
		"item_id": "lucky_horseshoe",
		"title": "Lucky Horseshoe",
		"desc": "Uncommon charm raising Crit chance and Wild symbol weight.",
		"cost": 10,
	},
	{
		"item_id": "loaded_token",
		"title": "Loaded Casino Token",
		"desc": "Uncommon battle chip granting +1 Hold and +2 Rerolls.",
		"cost": 10,
	},
	{
		"item_id": "berserker_draught",
		"title": "Berserker's Draught",
		"desc": "Uncommon rage potion: +4 Attack and +15% Crit for 3 turns.",
		"cost": 11,
	},
	{
		"item_id": "bastion_flask",
		"title": "Bastion Stoneskin Flask",
		"desc": "Uncommon guard potion: +16 Block and +3 Defense for 3 turns.",
		"cost": 11,
	},
	{
		"item_id": "phoenix_elixir",
		"title": "Sunfire Elixir",
		"desc": "Rare brew restoring 32 HP and +10 defensive Block.",
		"cost": 12,
	},
	{
		"item_id": "storm_vial",
		"title": "Bottled Storm Vial",
		"desc": "Rare lightning potion: +3 Atk & +35% Crit (2t), +1 Reroll.",
		"cost": 15,
	},
	{
		"item_id": "fortune_elixir",
		"title": "Liquid Luck Elixir",
		"desc": "Rare casino elixir: +2 Hold, +2 Rerolls, +25% Crit (2t).",
		"cost": 16,
	},
	{
		"item_id": "void_blood_nectar",
		"title": "Voidblood Nectar",
		"desc": "Epic royal potion: +24 HP, Cleanse 2, +6 Atk & +3 Def (3t).",
		"cost": 24,
	},
	{
		"item_id": "stormblade",
		"title": "Stormblade Rapier",
		"desc": "Rare Lightning rapier with Crit and heavy Lightning weight.",
		"cost": 14,
	},
	{
		"item_id": "gamblers_brew",
		"title": "Gambler's Surge Brew",
		"desc": "Rare tonic granting +12 Block, +45% Next Crit, and +1 Reroll.",
		"cost": 14,
	},
	{
		"item_id": "sunforged_mace",
		"title": "Sunforged Mace",
		"desc": "Rare Paladin mace empowering Healing, Heart, and Shield reels.",
		"cost": 15,
	},
	{
		"item_id": "aegis_plate",
		"title": "Aegis Bastion Plate",
		"desc": "Rare heavy armor with +12 Max HP and Shield reel focus.",
		"cost": 16,
	},
	{
		"item_id": "thornmail_hauberk",
		"title": "Thornmail Hauberk",
		"desc": "Rare spiked armor pairing Attack, Defense, and Shield weight.",
		"cost": 16,
	},
	{
		"item_id": "vampiric_fang",
		"title": "Vampiric Fang",
		"desc": "Rare crimson trinket boosting Attack, Healing, Heart, and Potion.",
		"cost": 16,
	},
	{
		"item_id": "reaver_axe",
		"title": "Bloodiron Greataxe",
		"desc": "Epic high-damage greataxe with Crit and Sword reel weight.",
		"cost": 24,
	},
	{
		"item_id": "cursed_grimoire",
		"title": "Cursed Grimoire",
		"desc": "Epic arcane tome stacking +6 Atk, Lightning, and Wild reels.",
		"cost": 26,
	},
	{
		"item_id": "astral_mantle",
		"title": "Astral Mantle",
		"desc": "Epic starwoven cloak boosting Crit, Lightning, and Diamond.",
		"cost": 28,
	},
	{
		"item_id": "croupiers_ring",
		"title": "Croupier's Signet",
		"desc": "Epic casino signet stacking Wild and Diamond jackpot odds.",
		"cost": 30,
	},
	{
		"item_id": "elixir_of_destiny",
		"title": "Elixir of Destiny",
		"desc": "Legendary golden chalice: +45 HP, +20 Blk, +60% Crit, Cleanse 3, +2 Hold & Reroll.",
		"cost": 36,
	},
	{
		"item_id": "sovereign_aegis",
		"title": "Sovereign's Golden Aegis",
		"desc": "Legendary sanctuary plate turning Shield & Heart spins into an immortal wall.",
		"cost": 44,
	},
	{
		"item_id": "excalibur_seven",
		"title": "Excalibur of Sevens",
		"desc": "Legendary runeblade with +9 Atk, +12% Crit, Sword & Wild jackpot weight.",
		"cost": 45,
	},
	{
		"item_id": "thunderlord_scepter",
		"title": "Thunderlord's Scepter",
		"desc": "Legendary storm scepter stacking +8 Atk, Lightning & Diamond jackpots.",
		"cost": 45,
	},
	{
		"item_id": "crown_of_fortune",
		"title": "Crown of Infinite Fortune",
		"desc": "Legendary casino diadem warping reels toward Wild, Diamond & Gold.",
		"cost": 48,
	},
]

const ACHIEVEMENT_DEFS := [
	{"id": "first_boss", "title": "Vault Breaker", "desc": "Defeat any Floor Boss", "shards": 25},
	{"id": "floor3_victor", "title": "House Breaker", "desc": "Defeat Floor 3 Boss The Croupier Lich", "shards": 60},
	{"id": "fever_master", "title": "Hot Streak", "desc": "Trigger Fever Mode in combat", "shards": 20},
	{"id": "high_roller_100", "title": "Century Strike", "desc": "Deal 45+ damage in a single spin", "shards": 30},
	{"id": "wild_jackpot", "title": "Grand Jackpot", "desc": "Land a 3x Wild Jackpot", "shards": 40},
	{"id": "heat3_clear", "title": "Trial by Fire", "desc": "Defeat a Boss on Heat 3 or higher", "shards": 50},
	{"id": "endless_f5", "title": "Abyssal Walker", "desc": "Reach Floor 5", "shards": 30},
	{"id": "endless_f8", "title": "Void Defier", "desc": "Reach Floor 8", "shards": 50},
	{"id": "endless_f10", "title": "Sovereign of Chance", "desc": "Reach Floor 10", "shards": 80},
]

const CABINET_SKINS := [
	{"id": "classic", "title": "Iron Dungeon (Classic)", "desc": "Original weathered iron & stone casino frame.", "cost": 0},
	{"id": "gilded_casino", "title": "Gilded Casino", "desc": "Gleaming antique gold trim & mahogany cabinet.", "cost": 25},
	{"id": "blood_velvet", "title": "Blood Velvet", "desc": "Crimson royal parlor drapes & ruby steel trim.", "cost": 30},
	{"id": "arcane_sapphire", "title": "Arcane Sapphire", "desc": "Runic midnight-blue frame with cyan glow.", "cost": 35},
	{"id": "crypt_bone", "title": "Crypt Bone", "desc": "Bleached ivory & obsidian necromancer drums.", "cost": 40},
]

const DAILY_MODIFIERS := [
	{"id": "wild_fever", "title": "Wild Fever", "desc": "+8 Wild reel weight all run!"},
	{"id": "glass_cannon", "title": "Glass Cannon", "desc": "+5 Attack, -10 Max HP!"},
	{"id": "golden_jackpot", "title": "Golden Jackpot", "desc": "+40 Starting Gold & +10 Gold reel weight!"},
	{"id": "cursed_drums", "title": "Cursed Drums", "desc": "+4 Skull weight, +50% Soul Shards!"},
]

const MUTATOR_DEFS := [
	{"id": "none", "title": "None", "desc": "Standard rules.", "shard_bonus": 0.0, "curse": &""},
	{"id": "all_elites", "title": "All Elites", "desc": "Foes +25% HP & +2 Atk (+40% Shards)", "shard_bonus": 0.40, "curse": &"all_elites_mutator"},
	{"id": "glass_cannon", "title": "Glass Cannon", "desc": "Deal +50% & take +50% dmg (+35% Shards)", "shard_bonus": 0.35, "curse": &"glass_cannon_mutator"},
	{"id": "vampire_reels", "title": "Vampire Reels", "desc": "+3 HP on win, Skulls +3 dmg (+30% Shards)", "shard_bonus": 0.30, "curse": &"vampire_reels_mutator"},
	{"id": "double_hazard", "title": "Burned Drums", "desc": "Start fights with Burn cell (+45% Shards)", "shard_bonus": 0.45, "curse": &"double_hazard_mutator"},
]

var save_dir: String = "user://devils_gamble_saves"
var auto_save_enabled: bool = true

# Permanent meta-progression state (persisted in meta_profile.json)
var soul_shards: int = 0
var permanent_upgrades: Dictionary = {
	"iron_constitution": 0,
	"sharpened_edge": 0,
	"starting_purse": 0,
	"lucky_coin": 0,
	"bastion_ward": 0,
	"mending_grace": 0,
	"keen_instinct": 0,
	"golden_touch": 0,
	"jackpot_favor": 0,
	"soul_harvester": 0,
}
var unlocked_equipment: Array[String] = [
	"rusted_broadsword",
	"brigandine_coat",
	"crimson_vial",
]
var run_history: Array[Dictionary] = []
var saved_speed_index: int = 0
var saved_reduced_shake: bool = false
var saved_music_muted: bool = false
var saved_sfx_muted: bool = false
var saved_haptics_enabled: bool = true
var saved_master_volume_pct: int = 100
var saved_show_damage_numbers: bool = true
var selected_class_id: String = "ironclad"
var selected_heat_level: int = 0
var selected_mutator_id: String = "none"
var selected_keepsake_id: String = ""
var enemy_kill_counts: Dictionary = {}
var discovered_events: Array[String] = []
var flawless_boss_clears: int = 0
var unlocked_achievements: Array[String] = []
var personal_records: Dictionary = {
	"best_floor": 0,
	"biggest_hit": 0,
	"total_jackpots": 0,
	"total_victories": 0,
	"best_heat_cleared": 0,
}
var class_mastery: Dictionary = {} # class_id -> {"best_floor": int, "victories": int}
var tutorial_completed: bool = false
var unlocked_skins: Array[String] = ["classic"]
var selected_skin_id: String = "classic"
var daily_streak: int = 0
var last_daily_date: String = ""
var completed_bounties: Array[String] = []
var daily_bounties_done: Dictionary = {} # date_key -> Array[String] of completed daily bounty ids
var saved_lever_on_left: bool = false
var saved_reduced_motion: bool = false
var saved_text_scale_large: bool = false
var saved_colorblind_mode: int = 0


func is_achievement_unlocked(ach_id: String) -> bool:
	return unlocked_achievements.has(ach_id)


func unlock_achievement(ach_id: String) -> int:
	if unlocked_achievements.has(ach_id):
		return 0
	for def in ACHIEVEMENT_DEFS:
		if String(def["id"]) == ach_id:
			unlocked_achievements.append(ach_id)
			var bonus := int(def["shards"])
			soul_shards += bonus
			if auto_save_enabled:
				save_meta_profile()
			meta_changed.emit()
			return bonus
	return 0


func _ready() -> void:
	load_meta_profile()


func set_save_directory(dir_path: String) -> void:
	save_dir = dir_path


func get_meta_path() -> String:
	return save_dir.path_join(META_FILE_NAME)


func get_run_path() -> String:
	return save_dir.path_join(RUN_FILE_NAME)


func _ensure_save_dir() -> bool:
	var err := DirAccess.make_dir_recursive_absolute(save_dir)
	return err == OK


func reset_meta_profile_in_memory() -> void:
	soul_shards = 0
	permanent_upgrades = {
		"iron_constitution": 0,
		"sharpened_edge": 0,
		"starting_purse": 0,
		"lucky_coin": 0,
		"bastion_ward": 0,
		"mending_grace": 0,
		"keen_instinct": 0,
		"golden_touch": 0,
		"jackpot_favor": 0,
		"soul_harvester": 0,
	}
	unlocked_equipment = [
		"rusted_broadsword",
		"brigandine_coat",
		"crimson_vial",
	]
	run_history.clear()
	saved_speed_index = 0
	saved_reduced_shake = false
	saved_music_muted = false
	saved_sfx_muted = false
	saved_haptics_enabled = true
	saved_master_volume_pct = 100
	saved_show_damage_numbers = true
	selected_class_id = "ironclad"
	selected_heat_level = 0
	selected_mutator_id = "none"
	selected_keepsake_id = ""
	enemy_kill_counts.clear()
	discovered_events.clear()
	flawless_boss_clears = 0
	unlocked_achievements.clear()
	personal_records = {
		"best_floor": 0,
		"biggest_hit": 0,
		"total_jackpots": 0,
		"total_victories": 0,
		"best_heat_cleared": 0,
	}
	class_mastery.clear()
	tutorial_completed = false
	unlocked_skins = ["classic"]
	selected_skin_id = "classic"
	daily_streak = 0
	last_daily_date = ""
	completed_bounties.clear()
	daily_bounties_done.clear()
	saved_lever_on_left = false
	saved_reduced_motion = false
	saved_text_scale_large = false
	saved_colorblind_mode = 0
	meta_changed.emit()


func _build_meta_payload() -> Dictionary:
	return {
		"version": CURRENT_META_VERSION,
		"soul_shards": clampi(soul_shards, 0, MAX_SOUL_SHARDS_CAP),
		"permanent_upgrades": permanent_upgrades.duplicate(),
		"unlocked_equipment": unlocked_equipment.duplicate(),
		"selected_keepsake_id": selected_keepsake_id,
		"enemy_kill_counts": enemy_kill_counts.duplicate(),
		"discovered_events": discovered_events.duplicate(),
		"flawless_boss_clears": flawless_boss_clears,
		"personal_records": personal_records.duplicate(),
		"class_mastery": class_mastery.duplicate(true),
		"tutorial_completed": tutorial_completed,
		"unlocked_skins": unlocked_skins.duplicate(),
		"selected_skin_id": selected_skin_id,
		"daily_streak": daily_streak,
		"last_daily_date": last_daily_date,
		"unlocked_achievements": unlocked_achievements.duplicate(),
		"completed_bounties": completed_bounties.duplicate(),
		"daily_bounties_done": daily_bounties_done.duplicate(true),
		"run_history": run_history.duplicate(true),
		"settings": {
			"speed_index": saved_speed_index,
			"reduced_shake": saved_reduced_shake,
			"music_muted": saved_music_muted,
			"sfx_muted": saved_sfx_muted,
			"haptics_enabled": saved_haptics_enabled,
			"master_volume_pct": saved_master_volume_pct,
			"show_damage_numbers": saved_show_damage_numbers,
			"lever_on_left": saved_lever_on_left,
			"reduced_motion": saved_reduced_motion,
			"text_scale_large": saved_text_scale_large,
			"colorblind_mode": saved_colorblind_mode,
			"class_id": selected_class_id,
			"heat_level": selected_heat_level,
			"mutator_id": selected_mutator_id,
		},
	}


func _get_upgrade_max_level(upgrade_id: String) -> int:
	for def in UPGRADE_DEFS:
		if String(def.get("id", "")) == upgrade_id:
			return int(def.get("max_level", 10))
	return 10


func save_meta_profile() -> bool:
	if not _ensure_save_dir():
		return false
	return JsonStore.write_json_safe(get_meta_path(), _build_meta_payload())


func load_meta_profile() -> bool:
	var raw_data := JsonStore.read_json_safe(get_meta_path())
	if raw_data.is_empty():
		return false
	return _apply_meta_dictionary(raw_data)


func _apply_meta_dictionary(raw_data: Dictionary) -> bool:
	var from_version := int(raw_data.get("version", 0))
	if from_version > CURRENT_META_VERSION:
		push_warning("SaveManager: refusing meta profile with unsupported future version %d (max %d)" % [from_version, CURRENT_META_VERSION])
		return false
	var data := _migrate_meta(raw_data, from_version)

	soul_shards = clampi(int(data.get("soul_shards", 0)), 0, MAX_SOUL_SHARDS_CAP)
	unlocked_achievements.clear()
	var raw_ach: Variant = data.get("unlocked_achievements", [])
	if raw_ach is Array:
		for a in raw_ach:
			var sid := String(a)
			if not sid.is_empty() and not unlocked_achievements.has(sid):
				unlocked_achievements.append(sid)
	completed_bounties.clear()
	var raw_bnt: Variant = data.get("completed_bounties", [])
	if raw_bnt is Array:
		for b in raw_bnt:
			var bid := String(b)
			if not bid.is_empty() and not completed_bounties.has(bid):
				completed_bounties.append(bid)
	daily_bounties_done.clear()
	var raw_db: Variant = data.get("daily_bounties_done", {})
	if raw_db is Dictionary:
		for dk in (raw_db as Dictionary).keys():
			var arr: Variant = (raw_db as Dictionary)[dk]
			if arr is Array:
				var clean: Array[String] = []
				for dbid in arr:
					var sbid := String(dbid)
					if not sbid.is_empty() and not clean.has(sbid):
						clean.append(sbid)
				if not clean.is_empty():
					daily_bounties_done[String(dk)] = clean

	var raw_upg: Variant = data.get("permanent_upgrades", {})
	if raw_upg is Dictionary:
		for key in permanent_upgrades.keys():
			permanent_upgrades[key] = clampi(int(raw_upg.get(key, 0)), 0, _get_upgrade_max_level(String(key)))

	var raw_unlocks: Variant = data.get("unlocked_equipment", [])
	if raw_unlocks is Array:
		unlocked_equipment.clear()
		for entry in raw_unlocks:
			var s := String(entry)
			if not s.is_empty() and not unlocked_equipment.has(s):
				unlocked_equipment.append(s)

	var raw_ks := String(data.get("selected_keepsake_id", ""))
	selected_keepsake_id = raw_ks if (not raw_ks.is_empty() and unlocked_equipment.has(raw_ks)) else ""

	enemy_kill_counts.clear()
	var raw_kills: Variant = data.get("enemy_kill_counts", {})
	if raw_kills is Dictionary:
		for k in (raw_kills as Dictionary).keys():
			var cnt := maxi(0, int((raw_kills as Dictionary)[k]))
			if cnt > 0:
				enemy_kill_counts[String(k)] = cnt

	discovered_events.clear()
	var raw_ev: Variant = data.get("discovered_events", [])
	if raw_ev is Array:
		for ev in raw_ev:
			var eid := String(ev)
			if not eid.is_empty() and not discovered_events.has(eid):
				discovered_events.append(eid)
	flawless_boss_clears = maxi(0, int(data.get("flawless_boss_clears", 0)))

	var raw_rec: Variant = data.get("personal_records", {})
	if raw_rec is Dictionary:
		for rk in personal_records.keys():
			personal_records[rk] = maxi(0, int((raw_rec as Dictionary).get(rk, 0)))

	class_mastery.clear()
	var raw_cm: Variant = data.get("class_mastery", {})
	if raw_cm is Dictionary:
		for cid in (raw_cm as Dictionary).keys():
			var entry: Variant = (raw_cm as Dictionary)[cid]
			if entry is Dictionary:
				class_mastery[String(cid)] = {
					"best_floor": maxi(0, int((entry as Dictionary).get("best_floor", 0))),
					"victories": maxi(0, int((entry as Dictionary).get("victories", 0))),
				}
	tutorial_completed = bool(data.get("tutorial_completed", false))
	unlocked_skins = ["classic"]
	var raw_skins: Variant = data.get("unlocked_skins", [])
	if raw_skins is Array:
		for sk in raw_skins:
			var sid := String(sk)
			if not sid.is_empty() and not unlocked_skins.has(sid):
				unlocked_skins.append(sid)
	var sel_sk := String(data.get("selected_skin_id", "classic"))
	selected_skin_id = sel_sk if unlocked_skins.has(sel_sk) else "classic"
	daily_streak = maxi(0, int(data.get("daily_streak", 0)))
	last_daily_date = String(data.get("last_daily_date", ""))

	var raw_hist: Variant = data.get("run_history", [])
	run_history.clear()
	if raw_hist is Array:
		for h in raw_hist:
			if h is Dictionary:
				run_history.append(h.duplicate(true))

	var raw_settings: Variant = data.get("settings", {})
	if raw_settings is Dictionary:
		saved_speed_index = clampi(int(raw_settings.get("speed_index", 0)), 0, 2)
		saved_reduced_shake = bool(raw_settings.get("reduced_shake", false))
		saved_master_volume_pct = clampi(int(raw_settings.get("master_volume_pct", 100)), 25, 100)
		saved_show_damage_numbers = bool(raw_settings.get("show_damage_numbers", true))
		saved_music_muted = bool(raw_settings.get("music_muted", false))
		saved_sfx_muted = bool(raw_settings.get("sfx_muted", false))
		saved_haptics_enabled = bool(raw_settings.get("haptics_enabled", true))
		selected_class_id = String(raw_settings.get("class_id", "ironclad"))
		saved_lever_on_left = bool(raw_settings.get("lever_on_left", false))
		saved_reduced_motion = bool(raw_settings.get("reduced_motion", false))
		saved_text_scale_large = bool(raw_settings.get("text_scale_large", false))
		saved_colorblind_mode = clampi(int(raw_settings.get("colorblind_mode", 0)), 0, 2)
		selected_heat_level = clampi(int(raw_settings.get("heat_level", 0)), 0, 5)
		var raw_mut := String(raw_settings.get("mutator_id", "none"))
		selected_mutator_id = raw_mut if not get_mutator_def(raw_mut).is_empty() else "none"

	meta_changed.emit()
	return true


func get_upgrade_level(upgrade_id: String) -> int:
	return int(permanent_upgrades.get(upgrade_id, 0))


func get_upgrade_cost(upgrade_id: String) -> int:
	for def in UPGRADE_DEFS:
		if String(def["id"]) == upgrade_id:
			var lv := get_upgrade_level(upgrade_id)
			return int(def["base_cost"]) + lv * int(def["cost_step"])
	return 999


func is_upgrade_maxed(upgrade_id: String) -> bool:
	for def in UPGRADE_DEFS:
		if String(def["id"]) == upgrade_id:
			return get_upgrade_level(upgrade_id) >= int(def["max_level"])
	return true


func purchase_upgrade(upgrade_id: String) -> Dictionary:
	for def in UPGRADE_DEFS:
		if String(def["id"]) != upgrade_id:
			continue
		if is_upgrade_maxed(upgrade_id):
			return {"ok": false, "message": "%s is already maxed." % String(def["title"])}
		var cost := get_upgrade_cost(upgrade_id)
		if soul_shards < cost:
			return {"ok": false, "message": "Need %d Shards for %s." % [cost, String(def["title"])]}
		soul_shards -= cost
		permanent_upgrades[upgrade_id] = get_upgrade_level(upgrade_id) + 1
		if auto_save_enabled:
			save_meta_profile()
		meta_changed.emit()
		return {
			"ok": true,
			"message": "Upgraded %s to Lv %d!" % [String(def["title"]), get_upgrade_level(upgrade_id)],
		}
	return {"ok": false, "message": "Unknown upgrade."}


func is_equipment_unlocked(item_id: String) -> bool:
	return unlocked_equipment.has(item_id)


func set_selected_keepsake(item_id: String) -> Dictionary:
	if item_id.is_empty() or item_id == selected_keepsake_id:
		selected_keepsake_id = ""
		if auto_save_enabled:
			save_meta_profile()
		meta_changed.emit()
		return {"ok": true, "message": "Cleared Starting Keepsake."}
	if not is_equipment_unlocked(item_id):
		return {"ok": false, "message": "Unlock this item in the Blacksmith Vault first."}
	selected_keepsake_id = item_id
	if auto_save_enabled:
		save_meta_profile()
	meta_changed.emit()
	var title := item_id
	for def in UNLOCKABLE_EQUIPMENT:
		if String(def["item_id"]) == item_id:
			title = String(def["title"])
			break
	return {"ok": true, "message": "Starting Keepsake set: %s!" % title}


func record_enemy_kill(unit_id: String) -> void:
	if unit_id.is_empty():
		return
	enemy_kill_counts[unit_id] = int(enemy_kill_counts.get(unit_id, 0)) + 1
	if auto_save_enabled:
		save_meta_profile()


func record_enemy_kill_with_bounty(unit_id: String, is_boss: bool = false, is_elite: bool = false) -> int:
	if unit_id.is_empty():
		return 0
	var prev := int(enemy_kill_counts.get(unit_id, 0))
	enemy_kill_counts[unit_id] = prev + 1
	var bounty := 0
	if prev == 0:
		bounty = 20 if is_boss else (10 if is_elite else 5)
		soul_shards += bounty
		meta_changed.emit()
	if auto_save_enabled:
		save_meta_profile()
	return bounty


func get_enemy_kill_count(unit_id: String) -> int:
	return int(enemy_kill_counts.get(unit_id, 0))


func get_bestiary_hunter_bonus(enemy_id: StringName) -> float:
	return 0.05 if get_enemy_kill_count(String(enemy_id)) >= 5 else 0.0


static func get_mutator_def(mutator_id: String) -> Dictionary:
	for m in MUTATOR_DEFS:
		if String(m["id"]) == mutator_id:
			return m
	return {}


static func get_next_mutator_id(current_id: String) -> String:
	for i in range(MUTATOR_DEFS.size()):
		if String(MUTATOR_DEFS[i]["id"]) == current_id:
			return String(MUTATOR_DEFS[(i + 1) % MUTATOR_DEFS.size()]["id"])
	return "none"


func record_event_discovery(event_id: String) -> int:
	if event_id.is_empty() or discovered_events.has(event_id):
		return 0
	discovered_events.append(event_id)
	var bounty := 10
	soul_shards += bounty
	if auto_save_enabled:
		save_meta_profile()
	meta_changed.emit()
	return bounty


func award_flawless_boss_bounty() -> int:
	flawless_boss_clears += 1
	var bounty := 15
	soul_shards += bounty
	if auto_save_enabled:
		save_meta_profile()
	meta_changed.emit()
	return bounty


func get_class_mastery(class_id: String) -> Dictionary:
	return class_mastery.get(class_id, {"best_floor": 0, "victories": 0})


func get_class_mastery_tier(class_id: String) -> Dictionary:
	var cm: Dictionary = class_mastery.get(class_id, {})
	var best_floor := int(cm.get("best_floor", 0))
	var victories := int(cm.get("victories", 0))
	if victories >= 3 or best_floor >= 5:
		return {"tier": 3, "title": "Sovereign III", "bonus_luck": 1, "bonus_hp": 4, "bonus_gold": 15, "desc": "+1 Luck, +4 HP, +15G Start"}
	if victories >= 1:
		return {"tier": 2, "title": "Champion II", "bonus_luck": 1, "bonus_hp": 4, "bonus_gold": 0, "desc": "+1 Luck, +4 Max HP"}
	if best_floor >= 2:
		return {"tier": 1, "title": "Veteran I", "bonus_luck": 1, "bonus_hp": 0, "bonus_gold": 0, "desc": "+1 Starting Luck"}
	return {"tier": 0, "title": "Initiate", "bonus_luck": 0, "bonus_hp": 0, "bonus_gold": 0, "desc": "Reach Floor 2 for Tier I"}


func get_daily_bounties(date_key: String = "") -> Array[Dictionary]:
	var dk := date_key if not date_key.is_empty() else Time.get_date_string_from_system()
	var pool: Array[Dictionary] = DAILY_BOUNTY_POOL.duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(dk.hash())
	var picked: Array[Dictionary] = []
	var done_list: Array = daily_bounties_done.get(dk, [])
	var count := mini(3, pool.size())
	for _i in range(count):
		var idx := rng.randi_range(0, pool.size() - 1)
		var entry: Dictionary = pool[idx]
		pool.remove_at(idx)
		entry["done"] = done_list.has(String(entry["id"]))
		picked.append(entry)
	return picked


func complete_daily_bounty(bounty_id: StringName, date_key: String = "") -> int:
	var bid := String(bounty_id)
	if bid.is_empty():
		return 0
	var dk := date_key if not date_key.is_empty() else Time.get_date_string_from_system()
	var reward := 0
	for def in DAILY_BOUNTY_POOL:
		if String(def["id"]) == bid:
			reward = int(def["reward"])
			break
	if reward <= 0:
		return 0
	var done_list: Array = daily_bounties_done.get(dk, [])
	if done_list.has(bid):
		return 0
	var updated: Array[String] = []
	for existing in done_list:
		updated.append(String(existing))
	updated.append(bid)
	daily_bounties_done[dk] = updated
	soul_shards += reward
	if auto_save_enabled:
		save_meta_profile()
	meta_changed.emit()
	return reward


func mark_tutorial_completed() -> void:
	if tutorial_completed:
		return
	tutorial_completed = true
	if auto_save_enabled:
		save_meta_profile()


func is_skin_unlocked(skin_id: String) -> bool:
	return unlocked_skins.has(skin_id)


func unlock_or_select_skin(skin_id: String) -> Dictionary:
	for def in CABINET_SKINS:
		if String(def["id"]) != skin_id:
			continue
		if is_skin_unlocked(skin_id):
			selected_skin_id = skin_id
			if auto_save_enabled:
				save_meta_profile()
			meta_changed.emit()
			return {"ok": true, "message": "Equipped Cabinet Skin: %s!" % String(def["title"])}
		var cost := int(def["cost"])
		if soul_shards < cost:
			return {"ok": false, "message": "Need %d Shards for %s." % [cost, String(def["title"])]}
		soul_shards -= cost
		unlocked_skins.append(skin_id)
		selected_skin_id = skin_id
		if auto_save_enabled:
			save_meta_profile()
		meta_changed.emit()
		return {"ok": true, "message": "Unlocked & equipped %s!" % String(def["title"])}
	return {"ok": false, "message": "Unknown cabinet skin."}


static func get_daily_modifier_for_seed(daily_seed: int) -> Dictionary:
	return DAILY_MODIFIERS[absi(daily_seed) % DAILY_MODIFIERS.size()]


func record_daily_run_started(date_key: String) -> void:
	if date_key.is_empty():
		return
	if last_daily_date != date_key:
		daily_streak += 1
		last_daily_date = date_key
		if auto_save_enabled:
			save_meta_profile()
		meta_changed.emit()


func unlock_equipment(item_id: String) -> Dictionary:
	for def in UNLOCKABLE_EQUIPMENT:
		if String(def["item_id"]) != item_id:
			continue
		if is_equipment_unlocked(item_id):
			return {"ok": false, "message": "%s is already unlocked." % String(def["title"])}
		var cost := int(def["cost"])
		if soul_shards < cost:
			return {"ok": false, "message": "Need %d Shards to unlock %s." % [cost, String(def["title"])]}
		soul_shards -= cost
		unlocked_equipment.append(item_id)
		if auto_save_enabled:
			save_meta_profile()
		meta_changed.emit()
		return {"ok": true, "message": "Permanently unlocked %s!" % String(def["title"])}
	return {"ok": false, "message": "Unknown vault item."}


func add_soul_shards(amount: int) -> void:
	if amount <= 0:
		return
	soul_shards += amount
	if auto_save_enabled:
		save_meta_profile()
	meta_changed.emit()


func apply_meta_bonuses_to_new_run(
	player: CombatantState,
	prob_config: SlotProbabilityConfig,
	inventory: InventoryManager = null
) -> void:
	if player == null:
		return
	var mastery := get_class_mastery_tier(selected_class_id)
	var hp_bonus := get_upgrade_level("iron_constitution") * 5 + int(mastery.get("bonus_hp", 0))
	var atk_bonus := get_upgrade_level("sharpened_edge")
	var gold_bonus := get_upgrade_level("starting_purse") * 15 + int(mastery.get("bonus_gold", 0))
	var luck_bonus := get_upgrade_level("lucky_coin") + int(mastery.get("bonus_luck", 0))
	var def_bonus := get_upgrade_level("bastion_ward")
	var heal_bonus := get_upgrade_level("mending_grace") * 2
	var crit_bonus := float(get_upgrade_level("keen_instinct")) * 0.03
	var wild_wt := float(get_upgrade_level("golden_touch")) * 3.0
	var diamond_wt := float(get_upgrade_level("jackpot_favor")) * 4.0

	if hp_bonus > 0:
		player.max_hp += hp_bonus
		player.current_hp = player.max_hp
		player.hp_changed.emit(player.current_hp, player.max_hp)
	if atk_bonus > 0:
		player.attack += atk_bonus
	if def_bonus > 0:
		player.defense += def_bonus
	if heal_bonus > 0:
		player.heal_power += heal_bonus
	if crit_bonus > 0.0:
		player.crit_chance = clampf(player.crit_chance + crit_bonus, 0.0, 0.95)
	if gold_bonus > 0:
		player.add_gold(gold_bonus)
	if luck_bonus > 0:
		player.luck += luck_bonus
		if prob_config != null:
			prob_config.set_luck_points(player.luck)
	if prob_config != null:
		if wild_wt > 0.0:
			prob_config.add_weight_modifier(&"wild", wild_wt)
		if diamond_wt > 0.0:
			prob_config.add_weight_modifier(&"diamond", diamond_wt)

	# Apply selected Challenge Mutator curse to player for this run.
	var mdef := get_mutator_def(selected_mutator_id)
	if not mdef.is_empty():
		var mcurse: StringName = mdef.get("curse", &"")
		if not mcurse.is_empty():
			player.add_curse(mcurse)

	# Grant Starting Keepsake from Sanctuary Blacksmith Vault if equipped
	if inventory != null and not selected_keepsake_id.is_empty() and is_equipment_unlocked(selected_keepsake_id):
		var ks_item := inventory.catalog.get_item(StringName(selected_keepsake_id))
		if ks_item != null:
			if inventory.add_item(ks_item):
				var bag_idx := inventory.backpack.size() - 1
				if not ks_item.is_consumable():
					inventory.equip_from_backpack(bag_idx)
				elif inventory.get_equipped_item(InventoryManager.EquipSlot.CONSUMABLE) == null:
					inventory.equip_from_backpack(bag_idx)


func export_meta_backup_code() -> String:
	if auto_save_enabled:
		save_meta_profile()
	var raw := JsonStore.read_json_safe(get_meta_path())
	if raw.is_empty():
		raw = _build_meta_payload()
	return "SB1:" + Marshalls.utf8_to_base64(JSON.stringify(raw))


func is_valid_meta_backup_code(code: String) -> bool:
	var trimmed := code.strip_edges()
	if not trimmed.begins_with("SB1:"):
		return false
	var decoded := Marshalls.base64_to_utf8(trimmed.substr(4))
	var parsed: Variant = JSON.parse_string(decoded)
	return parsed is Dictionary and int((parsed as Dictionary).get("version", 0)) <= CURRENT_META_VERSION


func import_meta_backup_code(code: String) -> bool:
	var trimmed := code.strip_edges()
	if not trimmed.begins_with("SB1:"):
		return false
	var decoded := Marshalls.base64_to_utf8(trimmed.substr(4))
	var parsed: Variant = JSON.parse_string(decoded)
	if not (parsed is Dictionary):
		return false
	if not _apply_meta_dictionary(parsed as Dictionary):
		return false
	if auto_save_enabled:
		save_meta_profile()
	return true


func evaluate_bounties_for_run(summary: Dictionary) -> int:
	var bonus_shards := 0
	var jackpots := int(summary.get("jackpots", 0))
	var best_hit := int(summary.get("best_hit", 0))
	var floor_num := int(summary.get("floor_number", 1))
	for bdef in BOUNTY_DEFS:
		var bid := String(bdef["id"])
		if completed_bounties.has(bid):
			continue
		var met := false
		match bid:
			"bounty_jackpots":
				met = jackpots >= 2
			"bounty_big_hit":
				met = best_hit >= 45
			"bounty_floor2":
				met = floor_num >= 2
		if met:
			completed_bounties.append(bid)
			var rw := int(bdef["reward"])
			soul_shards += rw
			bonus_shards += rw
	return bonus_shards


func record_run_result(summary: Dictionary) -> int:
	var floor_num := maxi(1, int(summary.get("floor_number", 1)))
	var stage_idx := maxi(1, int(summary.get("stage_index", 1)))
	var stages_max := maxi(1, int(summary.get("stages_per_floor", 8)))
	var clears := maxi(0, int(summary.get("encounters_cleared", 0)))
	var gold_end := maxi(0, int(summary.get("gold", 0)))
	var is_victory := bool(summary.get("is_victory", false))
	var is_endless := bool(summary.get("endless_mode", false))
	var run_heat := clampi(int(summary.get("heat_level", selected_heat_level)), 0, 5)
	var heat_mult := 1.0 + float(run_heat) * 0.25
	var run_mutator := String(summary.get("mutator_id", selected_mutator_id))
	var mdef := get_mutator_def(run_mutator)
	var mut_mult := 1.0 + float(mdef.get("shard_bonus", 0.0))
	var harvest_mult := 1.0 + float(get_upgrade_level("soul_harvester")) * 0.15
	var endless_mult := 2.0 if is_endless else 1.0
	var victory_bonus := 30 if is_victory else 0
	var shards_earned := maxi(4, roundi(float(clears * 3 + (floor_num - 1) * 10 + victory_bonus) * heat_mult * mut_mult * harvest_mult * endless_mult))

	soul_shards += shards_earned
	personal_records["best_floor"] = maxi(int(personal_records.get("best_floor", 0)), floor_num)
	personal_records["biggest_hit"] = maxi(int(personal_records.get("biggest_hit", 0)), int(summary.get("best_hit", 0)))
	personal_records["total_jackpots"] = int(personal_records.get("total_jackpots", 0)) + maxi(0, int(summary.get("jackpots", 0)))
	if is_victory:
		personal_records["total_victories"] = int(personal_records.get("total_victories", 0)) + 1
		personal_records["best_heat_cleared"] = maxi(int(personal_records.get("best_heat_cleared", 0)), run_heat)
	var cid := String(summary.get("class_id", selected_class_id))
	var cm: Dictionary = class_mastery.get(cid, {"best_floor": 0, "victories": 0})
	cm["best_floor"] = maxi(int(cm.get("best_floor", 0)), floor_num)
	if is_victory:
		cm["victories"] = int(cm.get("victories", 0)) + 1
	class_mastery[cid] = cm

	run_history.push_front({
		"floor": floor_num,
		"stage": stage_idx,
		"stages_max": stages_max,
		"encounters_cleared": clears,
		"gold": gold_end,
		"shards_earned": shards_earned,
		"is_victory": is_victory,
		"endless_mode": is_endless,
		"best_hit": int(summary.get("best_hit", 0)),
		"jackpots": int(summary.get("jackpots", 0)),
	})
	while run_history.size() > MAX_HISTORY_ENTRIES:
		run_history.pop_back()

	clear_active_run()
	if auto_save_enabled:
		save_meta_profile()
	meta_changed.emit()
	return shards_earned


func _migrate_meta(data: Dictionary, from_version: int) -> Dictionary:
	var migrated := data.duplicate(true)
	var v := from_version
	if v < 1:
		v = 1
	if v < 2:
		# v1 -> v2: additive fields (all read with defaults).
		v = 2
	migrated["version"] = CURRENT_META_VERSION
	return migrated


func _migrate_run(data: Dictionary, from_version: int) -> Dictionary:
	var migrated := data.duplicate(true)
	var v := from_version
	if v < 1:
		v = 1
	if v < 2:
		# v1 -> v2: additive run class_id, heat_level, is_daily_run, step, node & RNG seed fields.
		if not migrated.has("class_id"):
			migrated["class_id"] = "ironclad"
		if not migrated.has("heat_level"):
			migrated["heat_level"] = 0
		if not migrated.has("is_daily_run"):
			migrated["is_daily_run"] = false
		v = 2
	migrated["version"] = CURRENT_RUN_VERSION
	return migrated


# --- Active Run Save / Load (strictly separated from meta_profile.json) ---

func has_saved_run() -> bool:
	return JsonStore.has_any_save(get_run_path())


func clear_active_run() -> void:
	JsonStore.clear_json_with_backup(get_run_path())
	run_save_changed.emit(false)


func save_active_run(
	pc: RunProgressionController,
	player: CombatantState,
	inv: InventoryManager,
	rm: RelicManager,
	sm: ShopManager,
	prob_cfg: SlotProbabilityConfig,
	combat_ctrl: BattleCombatController = null,
	slot_panel: SlotMachinePanel = null
) -> bool:
	if pc == null or player == null or not player.is_alive():
		return false
	if not _ensure_save_dir():
		return false

	var eq_ids: Array[String] = []
	if inv != null:
		for i in range(InventoryManager.EQUIP_SLOT_COUNT):
			var it := inv.get_equipped_item(i)
			eq_ids.append(String(it.item_id) if it != null else "")

	var bag_ids: Array[String] = []
	if inv != null:
		for it in inv.backpack:
			if it != null:
				bag_ids.append(String(it.item_id))

	var rel_ids: Array[String] = []
	var awakened_ids: Array[String] = []
	if rm != null:
		for rel in rm.collected_relics:
			if rel != null:
				rel_ids.append(String(rel.relic_id))
				if rm.is_relic_awakened(rel.relic_id):
					awakened_ids.append(String(rel.relic_id))

	var flat_weights: Dictionary = prob_cfg.get_flat_weight_modifiers() if prob_cfg != null else {}

	var sym_lvs: Dictionary = {}
	for k in player.symbol_levels.keys():
		sym_lvs[String(k)] = int(player.symbol_levels[k])

	var sym_ench: Dictionary = {}
	for k in player.symbol_enchants.keys():
		sym_ench[String(k)] = String(player.symbol_enchants[k])

	var perks_arr: Array[String] = []
	for pk in player.active_perks:
		perks_arr.append(String(pk))

	var curses_arr: Array[String] = []
	for cr in player.permanent_curses:
		curses_arr.append(String(cr))

	var payload := {
		"version": CURRENT_RUN_VERSION,
		"class_id": pc.active_class_id,
		"heat_level": pc.heat_level,
		"mutator_id": pc.active_mutator_id,
		"is_daily_run": pc.is_daily_run,
		"run_seed": pc.run_seed,
		"daily_date_key": pc.daily_date_key,
		"daily_streak_credited": pc.daily_streak_credited,
		"step": int(pc.step),
		"current_encounter_type": int(pc.current_encounter.encounter_type) if pc.current_encounter != null else -1,
		"current_map_node_id": pc.current_map.current_node_id if pc.current_map != null else "",
		"floor_number": pc.floor_number,
		"stage_index": pc.stage_index,
		"encounters_cleared": pc.encounters_cleared,
		"endless_mode": pc.endless_mode,
		"run_stats": pc.run_stats.to_dict() if pc.run_stats != null else {},
		"player": {
			"current_hp": player.current_hp,
			"max_hp": player.max_hp,
			"attack": player.attack,
			"defense": player.defense,
			"heal_power": player.heal_power,
			"crit_chance": player.crit_chance,
			"luck": player.luck,
			"gold": player.gold,
			"ultimate_charge": player.ultimate_charge,
			"active_companion_id": player.active_companion_id,
			"active_sigils": player.active_sigils.duplicate(),
			"symbol_levels": sym_lvs,
			"symbol_enchants": sym_ench,
			"active_perks": perks_arr,
			"permanent_curses": curses_arr,
		},
		"equipped_ids": eq_ids,
		"backpack_ids": bag_ids,
		"relic_ids": rel_ids,
		"awakened_relic_ids": awakened_ids,
		"flat_weight_modifiers": flat_weights,
		"slot_crafting": prob_cfg.serialize_crafting_state() if (prob_cfg != null and prob_cfg.has_method("serialize_crafting_state")) else {},
		"shop_upgrades": {
			"discount_level": sm.discount_level if sm != null else 0,
			"extra_stock_slots": sm.extra_stock_slots if sm != null else 0,
			"tri_line_unlocked": sm.tri_line_unlocked if sm != null else false,
		},
		"dungeon_map": pc.current_map.to_dict() if pc.current_map != null else {},
		"parent_floor_map": pc._parent_floor_map.to_dict() if pc._parent_floor_map != null else {},
		"parent_stage_index": pc._parent_stage_index,
		"floor_bonus_reveal_rows": pc.floor_bonus_reveal_rows,
		"floor_fog_penalty_rows": pc.floor_fog_penalty_rows,
		"floor_map_revealed": pc.floor_map_revealed,
	}
	if pc.step == RunProgressionController.RunStep.IN_COMBAT and (combat_ctrl != null or slot_panel != null):
		var bstate: Dictionary = {}
		if combat_ctrl != null:
			bstate["turn_number"] = combat_ctrl.turn_number
			bstate["targeted_enemy_idx"] = combat_ctrl.targeted_enemy_idx
			bstate["boss_overclock_active"] = combat_ctrl.boss_overclock_active
			bstate["boss_velvet_drum_active"] = combat_ctrl.boss_velvet_drum_active
			var enemies_ser: Array = []
			for e_u in combat_ctrl.enemies:
				if e_u == null:
					continue
				var est: Dictionary = {}
				for sk in e_u.statuses.keys():
					est[String(sk)] = int(e_u.statuses[sk])
				enemies_ser.append({
					"unit_id": String(e_u.stats.unit_id) if e_u.stats != null else "",
					"hp": e_u.current_hp,
					"max_hp": e_u.max_hp,
					"block": e_u.block,
					"stolen_gold": e_u.stolen_gold,
					"boss_phase": e_u.boss_phase,
					"statuses": est,
				})
			bstate["enemies"] = enemies_ser
			if combat_ctrl.enemy_state != null:
				bstate["enemy_hp"] = combat_ctrl.enemy_state.current_hp
				bstate["enemy_stolen_gold"] = combat_ctrl.enemy_state.stolen_gold
			if combat_ctrl.player_state != null:
				bstate["player_block"] = combat_ctrl.player_state.block
				bstate["player_win_streak"] = combat_ctrl.player_state.win_streak
				bstate["player_fever_turns"] = combat_ctrl.player_state.fever_turns
				bstate["player_battle_damage_taken"] = combat_ctrl.player_state.battle_damage_taken
				var pst: Dictionary = {}
				for sk in combat_ctrl.player_state.statuses.keys():
					pst[String(sk)] = int(combat_ctrl.player_state.statuses[sk])
				bstate["player_statuses"] = pst
			bstate["combat_rng_state"] = str(combat_ctrl.rng.state)
		if slot_panel != null:
			bstate["hold_charges"] = slot_panel.hold_charges
			bstate["reroll_charges"] = slot_panel.reroll_charges
			bstate["nudge_charges"] = slot_panel.nudge_charges
			bstate["no_skull_next_spin"] = slot_panel.no_skull_next_spin
			bstate["slot_rng_state"] = str(slot_panel.rng.state)
			var haz_list: Array = []
			for hpos in slot_panel.cell_hazards.keys():
				var hdict: Dictionary = slot_panel.cell_hazards[hpos]
				haz_list.append({
					"c": (hpos as Vector2i).x,
					"r": (hpos as Vector2i).y,
					"kind": String(hdict.get("kind", "")),
					"turns": int(hdict.get("turns", 1)),
				})
			bstate["cell_hazards"] = haz_list
		payload["battle_state"] = bstate

	var ok := JsonStore.write_json_safe(get_run_path(), payload)
	if ok:
		run_save_changed.emit(true)
	return ok


func load_active_run_data() -> Dictionary:
	var raw := JsonStore.read_json_safe(get_run_path())
	if raw.is_empty():
		return {}
	var from_version := int(raw.get("version", 0))
	if from_version > CURRENT_RUN_VERSION:
		push_warning("SaveManager: refusing active run with unsupported future version %d (max %d)" % [from_version, CURRENT_RUN_VERSION])
		return {}
	return _migrate_run(raw, from_version)


func apply_active_run(
	data: Dictionary,
	pc: RunProgressionController,
	player: CombatantState,
	inv: InventoryManager,
	rm: RelicManager,
	sm: ShopManager,
	prob_cfg: SlotProbabilityConfig,
	combat_ctrl: BattleCombatController = null,
	slot_panel: SlotMachinePanel = null
) -> bool:
	if data.is_empty() or pc == null or player == null:
		return false

	if prob_cfg != null:
		prob_cfg.reset_runtime_modifiers()
	player.reset_for_new_battle(false)

	# Restore equipment & backpack first so stat deltas reconcile cleanly.
	var missing_compensation_gold: int = 0
	if inv != null:
		for i in range(InventoryManager.EQUIP_SLOT_COUNT):
			inv.equipped[i] = null
		inv.backpack.clear()
		var raw_eq: Variant = data.get("equipped_ids", [])
		if raw_eq is Array:
			for i in range(mini(InventoryManager.EQUIP_SLOT_COUNT, raw_eq.size())):
				var iid := String(raw_eq[i])
				if not iid.is_empty():
					var found_eq := inv.catalog.get_item(StringName(iid))
					if found_eq != null:
						inv.equipped[i] = found_eq
					else:
						push_warning("SaveManager: unknown equipped item id '%s' on load; compensating +%dG" % [iid, UNKNOWN_ITEM_GOLD_COMPENSATION])
						missing_compensation_gold += UNKNOWN_ITEM_GOLD_COMPENSATION
		var raw_bag: Variant = data.get("backpack_ids", [])
		if raw_bag is Array:
			for raw_id in raw_bag:
				var bid := String(raw_id)
				if bid.is_empty():
					continue
				var it := inv.catalog.get_item(StringName(bid))
				if it != null:
					inv.backpack.append(it)
				else:
					push_warning("SaveManager: unknown backpack item id '%s' on load; compensating +%dG" % [bid, UNKNOWN_ITEM_GOLD_COMPENSATION])
					missing_compensation_gold += UNKNOWN_ITEM_GOLD_COMPENSATION
		inv.recalculate_and_apply_bonuses()
		inv.inventory_changed.emit()

	# Restore relics
	if rm != null:
		rm.reset_for_new_run()
		var raw_rels: Variant = data.get("relic_ids", [])
		if raw_rels is Array:
			for raw_rid in raw_rels:
				var rid := String(raw_rid)
				if rid.is_empty():
					continue
				var rel := rm.catalog.get_relic(StringName(rid))
				if rel != null:
					rm.add_relic(rel)
				else:
					push_warning("SaveManager: unknown relic id '%s' on load; compensating +%dG" % [rid, UNKNOWN_RELIC_GOLD_COMPENSATION])
					missing_compensation_gold += UNKNOWN_RELIC_GOLD_COMPENSATION
		var raw_aw: Variant = data.get("awakened_relic_ids", [])
		if raw_aw is Array:
			for raw_aid in raw_aw:
				var aid := String(raw_aid)
				if not aid.is_empty():
					rm.awaken_relic(StringName(aid))

	# Restore saved flat reel weights
	var raw_fw: Variant = data.get("flat_weight_modifiers", {})
	if prob_cfg != null and raw_fw is Dictionary:
		prob_cfg.set_flat_weight_modifiers(raw_fw as Dictionary)
	var raw_craft: Variant = data.get("slot_crafting", {})
	if prob_cfg != null and raw_craft is Dictionary and prob_cfg.has_method("deserialize_crafting_state"):
		prob_cfg.deserialize_crafting_state(raw_craft as Dictionary)
	var pdict_extra: Dictionary = data.get("player", {})
	player.active_companion_id = String(pdict_extra.get("active_companion_id", ""))
	player.active_sigils.clear()
	var raw_sig: Variant = pdict_extra.get("active_sigils", [])
	if raw_sig is Array:
		for s in raw_sig:
			var s_str := String(s)
			if not s_str.is_empty() and not player.active_sigils.has(s_str):
				player.active_sigils.append(s_str)

	# Restore exact run player stats & Gold
	var pdata: Variant = data.get("player", {})
	if pdata is Dictionary:
		player.max_hp = maxi(1, int(pdata.get("max_hp", player.max_hp)))
		player.current_hp = clampi(int(pdata.get("current_hp", player.max_hp)), 1, player.max_hp)
		player.attack = maxi(1, int(pdata.get("attack", player.attack)))
		player.defense = maxi(0, int(pdata.get("defense", player.defense)))
		player.heal_power = maxi(0, int(pdata.get("heal_power", player.heal_power)))
		player.crit_chance = clampf(float(pdata.get("crit_chance", player.crit_chance)), 0.0, 0.95)
		player.luck = maxi(0, int(pdata.get("luck", player.luck)))
		player.gold = maxi(0, int(pdata.get("gold", 0))) + missing_compensation_gold
		player.ultimate_charge = clampi(int(pdata.get("ultimate_charge", 0)), 0, CombatantState.ULTIMATE_MAX_CHARGE)
		player.symbol_levels.clear()
		var raw_lvs: Variant = pdata.get("symbol_levels", {})
		if raw_lvs is Dictionary:
			for k in (raw_lvs as Dictionary).keys():
				player.symbol_levels[StringName(String(k))] = clampi(int((raw_lvs as Dictionary)[k]), 1, CombatantState.MAX_SYMBOL_LEVEL)
		player.symbol_enchants.clear()
		var raw_ench: Variant = pdata.get("symbol_enchants", {})
		if raw_ench is Dictionary:
			for k in (raw_ench as Dictionary).keys():
				var ev := String((raw_ench as Dictionary)[k])
				if not ev.is_empty():
					player.symbol_enchants[StringName(String(k))] = StringName(ev)
		player.active_perks.clear()
		var raw_pks: Variant = pdata.get("active_perks", [])
		if raw_pks is Array:
			for pk in raw_pks:
				var pks := String(pk)
				if not pks.is_empty():
					player.add_perk(StringName(pks))
		player.permanent_curses.clear()
		var raw_crs: Variant = pdata.get("permanent_curses", [])
		if raw_crs is Array:
			for cr in raw_crs:
				var crs := String(cr)
				if not crs.is_empty():
					player.add_curse(StringName(crs))
		player.hp_changed.emit(player.current_hp, player.max_hp)
		player.gold_changed.emit(player.gold)
		if prob_cfg != null:
			prob_cfg.set_luck_points(player.luck)
			prob_cfg.bind_symbol_levels(player.symbol_levels)

	# Restore shop run upgrades
	if sm != null:
		sm.reset_for_new_run()
		var sdata: Variant = data.get("shop_upgrades", {})
		if sdata is Dictionary:
			sm.discount_level = maxi(0, int(sdata.get("discount_level", 0)))
			sm.extra_stock_slots = maxi(0, int(sdata.get("extra_stock_slots", 0)))
			sm.tri_line_unlocked = bool(sdata.get("tri_line_unlocked", false))
	if slot_panel != null and sm != null:
		slot_panel.multi_line_enabled = sm.tri_line_unlocked

	# Restore run class, Heat, Mutator, Daily flag & RNG seed BEFORE restoring player & entering encounter.
	pc.active_class_id = String(data.get("class_id", "ironclad"))
	pc.heat_level = clampi(int(data.get("heat_level", 0)), 0, 5)
	if sm != null:
		sm.heat_price_multiplier = 1.15 if pc.heat_level >= 4 else 1.0
	if data.has("mutator_id"):
		var raw_rmut := String(data.get("mutator_id", "none"))
		pc.active_mutator_id = raw_rmut if not get_mutator_def(raw_rmut).is_empty() else "none"
	else:
		# Older saves without mutator_id: derive from player curses if present.
		pc.active_mutator_id = "none"
		for m in MUTATOR_DEFS:
			var mcurse: StringName = m.get("curse", &"")
			if not mcurse.is_empty() and player.has_curse(mcurse):
				pc.active_mutator_id = String(m["id"])
				break
	pc.is_daily_run = bool(data.get("is_daily_run", false))
	pc.daily_date_key = String(data.get("daily_date_key", ""))
	pc.daily_streak_credited = bool(data.get("daily_streak_credited", false))
	var saved_seed := int(data.get("run_seed", 0))
	if saved_seed != 0:
		pc.set_rng_seed(saved_seed)
		if sm != null:
			sm.set_rng_seed(RunProgressionController.derive_subseed(saved_seed, "shop"))
		RewardGenerator.set_event_rng_seed(RunProgressionController.derive_subseed(saved_seed, "events"))
	else:
		pc.run_seed = 0
	var class_def: Dictionary = HeroClassData.get_class_def(pc.active_class_id)
	player.hero_class_id = pc.active_class_id
	player.display_name = String(class_def.get("title", "Ironclad"))

	# Restore dungeon floor/stage, map, and exact saved encounter/step
	pc.floor_number = maxi(1, int(data.get("floor_number", 1)))
	pc.stage_index = clampi(int(data.get("stage_index", 1)), 1, pc.stages_per_floor)
	pc.encounters_cleared = maxi(0, int(data.get("encounters_cleared", 0)))
	pc.endless_mode = bool(data.get("endless_mode", false))
	var raw_stats: Variant = data.get("run_stats", {})
	if pc.run_stats != null and raw_stats is Dictionary:
		pc.run_stats.from_dict(raw_stats as Dictionary)
	var saved_step := int(data.get("step", int(RunProgressionController.RunStep.IN_COMBAT)))
	var saved_enc_type := int(data.get("current_encounter_type", -1))
	var saved_node_id := String(data.get("current_map_node_id", ""))
	var raw_map: Variant = data.get("dungeon_map", {})
	var saved_map_dict: Dictionary = raw_map as Dictionary if raw_map is Dictionary else {}
	pc.floor_bonus_reveal_rows = maxi(0, int(data.get("floor_bonus_reveal_rows", 0)))
	pc.floor_fog_penalty_rows = maxi(0, int(data.get("floor_fog_penalty_rows", 0)))
	pc.floor_map_revealed = bool(data.get("floor_map_revealed", false))
	var raw_pmap: Variant = data.get("parent_floor_map", {})
	if raw_pmap is Dictionary and not (raw_pmap as Dictionary).is_empty():
		pc._parent_floor_map = DungeonMapData.from_dict(raw_pmap as Dictionary)
		DungeonMapManager.rebuild_missing_encounters(pc._parent_floor_map, pc.rng, pc.generator)
		pc._parent_stage_index = clampi(int(data.get("parent_stage_index", 1)), 1, pc.stages_per_floor)
	else:
		pc._parent_floor_map = null
		pc._parent_stage_index = 1
	pc.resume_from_saved_state(saved_step, saved_enc_type, saved_node_id, saved_map_dict, player)
	var raw_bs: Variant = data.get("battle_state", {})
	if saved_step == int(RunProgressionController.RunStep.IN_COMBAT) and raw_bs is Dictionary and not (raw_bs as Dictionary).is_empty():
		var bs_dict := raw_bs as Dictionary
		if combat_ctrl != null:
			combat_ctrl.turn_number = maxi(1, int(bs_dict.get("turn_number", 1)))
			combat_ctrl.boss_overclock_active = bool(bs_dict.get("boss_overclock_active", false))
			combat_ctrl.boss_velvet_drum_active = bool(bs_dict.get("boss_velvet_drum_active", false))
			var raw_enemies: Variant = bs_dict.get("enemies", [])
			if raw_enemies is Array and not (raw_enemies as Array).is_empty():
				for ei in range(mini((raw_enemies as Array).size(), combat_ctrl.enemies.size())):
					var ed: Variant = (raw_enemies as Array)[ei]
					var eu: CombatantState = combat_ctrl.enemies[ei]
					if ed is Dictionary and eu != null:
						eu.current_hp = clampi(int((ed as Dictionary).get("hp", eu.current_hp)), 0, eu.max_hp)
						eu.block = maxi(0, int((ed as Dictionary).get("block", 0)))
						eu.stolen_gold = maxi(0, int((ed as Dictionary).get("stolen_gold", 0)))
						eu.boss_phase = clampi(int((ed as Dictionary).get("boss_phase", 1)), 1, 2)
						eu.statuses.clear()
						var raw_est: Variant = (ed as Dictionary).get("statuses", {})
						if raw_est is Dictionary:
							for sk in (raw_est as Dictionary).keys():
								eu.statuses[StringName(String(sk))] = maxi(1, int((raw_est as Dictionary)[sk]))
						eu.hp_changed.emit(eu.current_hp, eu.max_hp)
				if bs_dict.has("targeted_enemy_idx"):
					combat_ctrl.set_target_enemy(int(bs_dict["targeted_enemy_idx"]))
			else:
				if combat_ctrl.enemy_state != null and bs_dict.has("enemy_hp"):
					combat_ctrl.enemy_state.current_hp = clampi(int(bs_dict["enemy_hp"]), 1, combat_ctrl.enemy_state.max_hp)
					combat_ctrl.enemy_state.hp_changed.emit(combat_ctrl.enemy_state.current_hp, combat_ctrl.enemy_state.max_hp)
				if combat_ctrl.enemy_state != null and bs_dict.has("enemy_stolen_gold"):
					combat_ctrl.enemy_state.stolen_gold = maxi(0, int(bs_dict["enemy_stolen_gold"]))
			if combat_ctrl.player_state != null:
				if bs_dict.has("player_block"):
					combat_ctrl.player_state.block = maxi(0, int(bs_dict["player_block"]))
					combat_ctrl.player_state.block_changed.emit(combat_ctrl.player_state.block)
				if bs_dict.has("player_win_streak"):
					combat_ctrl.player_state.win_streak = maxi(0, int(bs_dict["player_win_streak"]))
				if bs_dict.has("player_fever_turns"):
					combat_ctrl.player_state.fever_turns = maxi(0, int(bs_dict["player_fever_turns"]))
					combat_ctrl.fever_turns = combat_ctrl.player_state.fever_turns
				if bs_dict.has("player_battle_damage_taken"):
					combat_ctrl.player_state.battle_damage_taken = maxi(0, int(bs_dict["player_battle_damage_taken"]))
				var raw_pst: Variant = bs_dict.get("player_statuses", {})
				if raw_pst is Dictionary:
					combat_ctrl.player_state.statuses.clear()
					for sk in (raw_pst as Dictionary).keys():
						combat_ctrl.player_state.statuses[StringName(String(sk))] = maxi(1, int((raw_pst as Dictionary)[sk]))
			combat_ctrl.current_enemy_intent = combat_ctrl._build_enemy_intent(combat_ctrl.turn_number)
			combat_ctrl.next_intent_preview = combat_ctrl._build_enemy_intent(combat_ctrl.turn_number + 1)
			if combat_ctrl.enemies.size() >= 2 and combat_ctrl.enemies[1] != null and combat_ctrl.enemies[1].is_alive():
				combat_ctrl.partner_intent = EnemyBehaviorAI.choose_intent(combat_ctrl.enemies[1], combat_ctrl.turn_number, combat_ctrl.player_state)
			var c_state_str := String(bs_dict.get("combat_rng_state", ""))
			if not c_state_str.is_empty():
				combat_ctrl.rng.state = int(c_state_str)
		if slot_panel != null:
			if bs_dict.has("hold_charges"):
				slot_panel.hold_charges = maxi(0, int(bs_dict["hold_charges"]))
			if bs_dict.has("reroll_charges"):
				slot_panel.reroll_charges = maxi(0, int(bs_dict["reroll_charges"]))
			if bs_dict.has("nudge_charges"):
				slot_panel.nudge_charges = maxi(0, int(bs_dict["nudge_charges"]))
			if bs_dict.has("no_skull_next_spin"):
				slot_panel.no_skull_next_spin = bool(bs_dict["no_skull_next_spin"])
			var raw_haz: Variant = bs_dict.get("cell_hazards", [])
			if raw_haz is Array:
				slot_panel.clear_cell_hazards()
				for he in raw_haz:
					if he is Dictionary:
						slot_panel.set_cell_hazard(
							Vector2i(int(he.get("c", -1)), int(he.get("r", -1))),
							StringName(String(he.get("kind", ""))),
							int(he.get("turns", 0))
						)
			var s_state_str := String(bs_dict.get("slot_rng_state", ""))
			if not s_state_str.is_empty():
				slot_panel.rng.state = int(s_state_str)
			slot_panel._refresh_manipulation_controls()
	return true
