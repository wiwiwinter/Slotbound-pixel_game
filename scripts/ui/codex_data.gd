class_name CodexData
extends RefCounted

# Organized Help & Codex chapters for SLOTBOUND.

const CHAPTER_TITLES := [
	"Odds",
	"Symbols",
	"Classes",
	"Bosses",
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
				+ "- Heat 0..5: Difficulty setting (+18% enemy HP, +15% Atk, +25% Soul Shards per Heat).\n"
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
