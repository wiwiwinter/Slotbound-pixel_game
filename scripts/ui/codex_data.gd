class_name CodexData
extends RefCounted

# Organized Help & Codex chapters for SLOTBOUND.

const CHAPTER_TITLES := [
	"Odds",
	"Symbols",
	"Classes",
	"Bosses",
	"Bestiary",
]

const BESTIARY_ENTRIES := [
	{"id": "dune_raider", "name": "Dune Raider", "tier": "Normal", "sprite": "res://assets/sprites/characters/enemy_raider.png", "desc": "Fast desert skirmisher alternating light and heavy strikes."},
	{"id": "ash_cultist", "name": "Ash Cultist", "tier": "Normal", "sprite": "res://assets/sprites/characters/enemy_cultist.png", "desc": "Curses the reels (+HEX) and inflicts Weakened debuffs."},
	{"id": "canyon_stalker", "name": "Canyon Stalker", "tier": "Normal", "sprite": "res://assets/sprites/characters/enemy_stalker.png", "desc": "Agile predator using double-hits and Bleed claws."},
	{"id": "venom_scorpion", "name": "Venom Scorpion", "tier": "Normal", "sprite": "res://assets/sprites/characters/enemy_scorpion.png", "desc": "Armored desert stalker applying piercing Poison stacks."},
	{"id": "crypt_boneguard", "name": "Crypt Boneguard", "tier": "Normal", "sprite": "res://assets/sprites/characters/enemy_boneguard.png", "desc": "Shield-bearing sentinel that fortifies between slams."},
	{"id": "chain_jailer", "name": "Chain Jailer", "tier": "Normal", "sprite": "res://assets/sprites/characters/enemy_chain_jailer.png", "desc": "Shackles Reel 2 in place for a spin and weakens with heavy chains."},
	{"id": "gilded_mimic", "name": "Gilded Mimic", "tier": "Normal", "sprite": "res://assets/sprites/characters/enemy_gilded_mimic.png", "desc": "Greedy chest monster that steals player Block and drops rich gold bounties."},
	{"id": "vault_thief", "name": "Vault Thief", "tier": "Normal", "sprite": "res://assets/sprites/characters/enemy_stalker.png", "desc": "Nimble cutpurse that steals Gold on hit and drops every stolen coin when slain."},
	{"id": "iron_locksmith", "name": "Iron Locksmith", "tier": "Normal", "sprite": "res://assets/sprites/characters/enemy_chain_jailer.png", "desc": "Warden of tumblers who locks a reel for 2 spins at a time."},
	{"id": "hazard_mage", "name": "Hazard Mage", "tier": "Normal", "sprite": "res://assets/sprites/characters/enemy_cultist.png", "desc": "Elemental caster scorching and freezing random grid cells with Burn and Frost."},
	{"id": "armored_sentinel", "name": "Armored Sentinel", "tier": "Normal", "sprite": "res://assets/sprites/characters/enemy_boneguard.png", "desc": "Heavy plate guardian that deflects all direct hits under 5 damage."},
	{"id": "dread_harvester", "name": "Dread Harvester", "tier": "Normal F3+", "sprite": "res://assets/sprites/characters/enemy_dread_harvester.png", "desc": "Deep-floor reaper that curses reel cells, drains life, and executes with Bleed."},
	{"id": "iron_executioner", "name": "Iron Executioner", "tier": "Elite", "sprite": "res://assets/sprites/characters/enemy_executioner.png", "desc": "Heavy bruiser inflicting Vulnerable before massive cleaves."},
	{"id": "gilded_reaver", "name": "Gilded Reaver", "tier": "Elite", "sprite": "res://assets/sprites/characters/enemy_reaver.png", "desc": "Relentless multi-hit champion guarding rich treasure."},
	{"id": "hexweaver_archon", "name": "Hexweaver Archon", "tier": "Elite", "sprite": "res://assets/sprites/characters/enemy_archon.png", "desc": "Drains Hold charges and floods the drums with Skulls."},
	{"id": "void_croupier", "name": "Void Croupier", "tier": "Elite", "sprite": "res://assets/sprites/characters/enemy_void_croupier.png", "desc": "Abyssal dealer that locks reels for 2 spins, stacks HEX, and drains Holds."},
	{"id": "fog_hunter", "name": "Fog Hunter", "tier": "Elite", "sprite": "res://assets/sprites/characters/enemy_reaver.png", "desc": "Mist-cloaked stalker whose dying breath re-fogs the floor map."},
	{"id": "abyssal_juggernaut", "name": "Abyssal Juggernaut", "tier": "Elite F3+", "sprite": "res://assets/sprites/characters/enemy_abyssal_juggernaut.png", "desc": "Horned magma demon that scorches cells, locks Reel 3, and unleashes 2-hit Cataclysms."},
	{"id": "skullvault_warden", "name": "Skullvault Warden", "tier": "Boss F1", "sprite": "res://assets/sprites/characters/enemy_warden_boss.png", "desc": "Floor 1 Boss. Phase 2 unleashes fortified Bleed slams."},
	{"id": "gilded_automaton", "name": "Gilded Automaton", "tier": "Boss F2", "sprite": "res://assets/sprites/characters/enemy_automaton_boss.png", "desc": "Floor 2 Boss. Phase 2 triggers multi-hit barrages & Regen."},
	{"id": "croupier_lich", "name": "The Croupier Lich", "tier": "Boss F3", "sprite": "res://assets/sprites/characters/enemy_croupier_boss.png", "desc": "Floor 3 Boss. Drains Holds, stacks HEX, and unleashes Soul Storms."},
	{"id": "arch_croupier", "name": "The Arch-Croupier", "tier": "Boss F4", "sprite": "res://assets/sprites/characters/enemy_arch_croupier_boss.png", "desc": "Floor 4 Boss of the Abyssal Vault. Unleashes Void Barrages & Cataclysms."},
	{"id": "slotbound_sovereign", "name": "The Slotbound Sovereign", "tier": "Boss F5+", "sprite": "res://assets/sprites/characters/enemy_slotbound_sovereign_boss.png", "desc": "Apex Boss of the Void Vault. Rigs reels, steals Block, and unleashes Phase 2 Cataclysms."},
]


static func get_chapter_text(chapter_idx: int, live_odds_summary: String = "") -> String:
	match chapter_idx:
		1:
			return (
				"SYMBOLS & COMBOS:\n"
				+ "- Sword: Physical attack. 3x = Cleave (+3 Bleed).\n"
				+ "- Lightning: High-crit shock. 3x = Crit + 2 Vuln.\n"
				+ "- Diamond: Heavy burst + Gold.\n"
				+ "- Shield: Block absorbs enemy hits.\n"
				+ "- Heart / Potion: Heal HP; Potion cleanses debuffs.\n"
				+ "- Wild: Matches any non-Skull; 3x = Grand Jackpot!\n"
				+ "- Skull: Self-curse (-5/-10 HP). Warlock turns Skulls into damage!"
			)
		2:
			return (
				"HERO CLASSES:\n"
				+ "- Ironclad (Knight): 50 HP, balanced Steel/Shield vanguard.\n"
				+ "- Stormcaller (Mage): 3 Rerolls, +Lightning, 25% Crit.\n"
				+ "- Gilded Rogue (Rogue): +25G, 6 Luck, 3 Holds, +Gold/Diamond.\n"
				+ "- Paladin: 54 HP, Holy Ward (+3 Block on Heal/Shield).\n"
				+ "- Warlock: Blood Pact (Skull curses deal 7/14 dmg & drain +2 HP)."
			)
		3:
			return (
				"COMBAT, STATUSES & BOSSES:\n"
				+ "- Statuses: BLD/PSN (DoT), WKN (-25% Atk), VLN (+30% Dmg Taken), RGN (Heal), HEX (+Skull Wt).\n"
				+ "- Boss Phase 2: Bosses power up at <=50% HP with multi-hit & Hold drain.\n"
				+ "- Wager (Bet 10G): 1.5x spin power. Tri-Line Prism adds Top & Bottom paylines.\n"
				+ "- Heat 0..5: Difficulty setting (+%d%% enemy HP & Atk, +1 Skull wt, +25%% Soul Shards per Heat).\n" % roundi(RunProgressionController.HEAT_STAT_STEP * 100.0)
				+ "- Daily Run: Everyone gets the exact same seeded dungeon for today's date."
			)
		_:
			var odds_block := live_odds_summary if not live_odds_summary.is_empty() else "Sword 18%, Shield 15%, Gold 14%, Heart 12%, Lightning 11%, Potion 10%, Skull 9%, Diamond 6%, Wild 5%"
			return (
				"HOW TO PLAY:\n"
				+ "1. Tap Spin Reels or pull the Lever to roll 3 symbols.\n"
				+ "2. Use Hold (lock reels), Reroll (free spin), or Bet 10G (1.5x power).\n"
				+ "3. Tap any symbol on the reels while idle for live odds.\n\n"
				+ "Live Odds: " + odds_block
			)
