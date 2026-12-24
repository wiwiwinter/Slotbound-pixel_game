class_name EnemyBehaviorAI
extends RefCounted


static func choose_intent(enemy: CombatantState, turn_idx: int, player: CombatantState = null) -> Dictionary:
	var atk := enemy.attack if enemy != null else 7
	var def := enemy.defense if enemy != null else 4
	var beh: StringName = (
		enemy.stats.behavior_id
		if (enemy != null and enemy.stats != null and not enemy.stats.behavior_id.is_empty())
		else &"skirmisher"
	)
	var step := maxi(0, turn_idx - 1) % 3
	var phase := enemy.boss_phase if enemy != null else 1

	# Reactive conditional overrides for Elites/Bosses & heavy player Block (keeps Next: telegraph honest)
	if player != null and enemy != null and turn_idx >= 2:
		var is_major := enemy.stats != null and (enemy.stats.is_boss or enemy.max_hp >= 55)
		if is_major and enemy.current_hp > 0 and enemy.current_hp <= roundi(float(enemy.max_hp) * 0.30) and turn_idx % 2 == 0:
			var enrage_d := atk + 4
			return _intent(&"desperate_enrage", "Desperate Enrage", enrage_d, 1, 0, &"vulnerable", 2, "Next: Enrage %d +2 VLN" % enrage_d)
		if player.block >= 12 and turn_idx % 2 == 1:
			var shat_d := atk + 2
			return _intent(&"guard_shatter", "Guard Shatter", shat_d, 1, def, &"", 0, "Next: Shatter %d +%dB" % [shat_d, def])

	match beh:
		&"hex_cultist":
			match step:
				0:
					var d := maxi(2, atk - 1)
					return _intent(&"hex_bolt", "Hex Bolt", d, 1, 0, &"weakened", 2, "Next: Hex %d +2 WKN" % d)
				1:
					var d := maxi(2, atk - 2)
					var it := _intent(&"skull_chant", "Chant", d, 1, def, &"cursed_reels", 1, "Next: Chant %d +HEX" % d)
					it["corrupt_cell"] = &"curse"
					it["corrupt_turns"] = 2
					return it
				_:
					var d := atk + 1
					var it := _intent(&"soul_siphon", "Siphon", d, 1, 0, &"", 0, "Next: Siphon %d +Heal" % d)
					it["self_heal"] = 5
					return it

		&"stalker_predator":
			match step:
				0:
					var d := maxi(2, atk - 1)
					return _intent(&"razor_pounce", "Pounce", d, 1, 0, &"bleed", 3, "Next: Pounce %d +3 BLD" % d)
				1:
					var d := maxi(3, roundi(float(atk) * 0.60))
					return _intent(&"twin_fangs", "Fangs", d, 2, 0, &"", 0, "Next: Fangs %dx2" % d)
				_:
					var it := _intent(&"feral_howl", "Howl", atk, 1, 0, &"", 0, "Next: Howl %d +RGN" % atk)
					it["self_status"] = &"regen"
					it["self_status_stacks"] = 3
					return it

		&"venom_scorpion":
			match step:
				0:
					var d := maxi(2, atk - 2)
					return _intent(&"venom_sting", "Sting", d, 1, 0, &"poison", 3, "Next: Sting %d +3 PSN" % d)
				1:
					var blk := def * 2 + 3
					var it := _intent(&"chitin_shell", "Carapace", 0, 1, blk, &"", 0, "Next: Shell +%d Blk" % blk)
					it["self_status"] = &"regen"
					it["self_status_stacks"] = 2
					return it
				_:
					var d := atk + 1
					var it := _intent(&"acid_tail", "Acid Tail", d, 1, 0, &"vulnerable", 2, "Next: Acid %d +2 VLN" % d)
					it["corrupt_cell"] = &"burn"
					it["corrupt_turns"] = 2
					return it

		&"crypt_boneguard":
			match step:
				0:
					var d := maxi(2, atk - 2)
					var blk := def + 4
					return _intent(&"phalanx", "Phalanx", d, 1, blk, &"", 0, "Next: Guard %d +%d Blk" % [d, blk])
				1:
					return _intent(&"rust_slash", "Rust Slash", atk, 1, 0, &"weakened", 2, "Next: Rust %d +2 WKN" % atk)
				_:
					var d := atk + maxi(2, def)
					return _intent(&"shield_crush", "Crush", d, 1, 0, &"", 0, "Next: Crush %d" % d)

		&"iron_executioner":
			match step:
				0:
					return _intent(&"sunder", "Sunder", atk, 1, 0, &"vulnerable", 2, "Next: Sunder %d +2 VLN" % atk)
				1:
					var d := maxi(3, atk - 3)
					var blk := def + 5
					return _intent(&"bulwark", "Bulwark", d, 1, blk, &"", 0, "Next: Bulwark %d +%d Blk" % [d, blk])
				_:
					var d := roundi(float(atk) * 1.55)
					return _intent(&"guillotine", "Guillotine", d, 1, 0, &"bleed", 3, "Next: Guillotine %d +BLD" % d)

		&"gilded_reaver":
			match step:
				0:
					var d := maxi(4, roundi(float(atk) * 0.62))
					return _intent(&"twin_sabers", "Sabers", d, 2, 0, &"bleed", 2, "Next: Sabers %dx2 +BLD" % d)
				1:
					var it := _intent(&"blood_tithe", "Blood Tithe", atk, 1, 0, &"", 0, "Next: Tithe %d +Heal" % atk)
					it["self_heal"] = 7
					return it
				_:
					var d := roundi(float(atk) * 1.45)
					return _intent(&"gilded_finale", "Finale", d, 1, 0, &"vulnerable", 2, "Next: Finale %d +VLN" % d)

		&"hexweaver_archon":
			match step:
				0:
					var d := maxi(3, atk - 2)
					var it := _intent(&"reel_jinx", "Reel Jinx", d, 1, 0, &"cursed_reels", 2, "Next: Jinx %d -1 Hold" % d)
					it["drain_hold"] = 1
					return it
				1:
					var d := maxi(4, roundi(float(atk) * 0.58))
					return _intent(&"arcane_barrage", "Barrage", d, 2, 0, &"weakened", 2, "Next: Barrage %dx2 +WKN" % d)
				_:
					var d := maxi(3, atk - 1)
					var blk := def + 5
					var it := _intent(&"void_aegis", "Void Aegis", d, 1, blk, &"", 0, "Next: Void %d +%d Blk" % [d, blk])
					it["self_heal"] = 5
					return it

		&"boss_warden":
			if phase >= 2:
				match step:
					0:
						var it := _intent(&"skullstorm", "Skullstorm", atk, 1, 0, &"cursed_reels", 2, "P2: Skullstorm %d +HEX" % atk)
						it["self_status"] = &"regen"
						it["self_status_stacks"] = 3
						return it
					1:
						var d := maxi(5, roundi(float(atk) * 0.68))
						return _intent(&"doomcleave", "Doomcleave", d, 2, 0, &"bleed", 3, "P2: Doomcleave %dx2 +BLD" % d)
					_:
						var d := roundi(float(atk) * 1.40)
						return _intent(&"cataclysm", "Cataclysm", d, 1, 0, &"vulnerable", 2, "P2: Cataclysm %d +VLN" % d)
			match step:
				0:
					return _intent(&"vault_mace", "Vault Mace", atk, 1, 4, &"", 0, "Next: Mace %d +4 Blk" % atk)
				1:
					var d := maxi(4, atk - 2)
					var it := _intent(&"soul_shackle", "Shackle", d, 1, 0, &"weakened", 2, "Next: Shackle %d +WKN" % d)
					it["drain_hold"] = 1
					return it
				_:
					var d := roundi(float(atk) * 1.35)
					return _intent(&"verdict", "Verdict", d, 1, 0, &"", 0, "Next: Verdict %d" % d)

		&"boss_automaton":
			if phase >= 2:
				match step:
					0:
						var d := maxi(4, roundi(float(atk) * 0.50))
						return _intent(&"jackpot_laser", "Laser", d, 3, 0, &"", 0, "P2: Laser %dx3" % d)
					1:
						var it := _intent(&"mag_clamp", "Mag Clamp", atk, 1, 0, &"weakened", 2, "P2: Clamp %d -1 Hold" % atk)
						it["drain_hold"] = 1
						return it
					_:
						var d := roundi(float(atk) * 1.35)
						return _intent(&"meltdown", "Meltdown", d, 1, 6, &"poison", 3, "P2: Meltdown %d +PSN" % d)
			match step:
				0:
					var d := maxi(4, roundi(float(atk) * 0.58))
					return _intent(&"gear_grinder", "Grinder", d, 2, 0, &"", 0, "Next: Grinder %dx2" % d)
				1:
					var d := maxi(3, atk - 3)
					var blk := def + 6
					var it := _intent(&"brass_plating", "Plating", d, 1, blk, &"", 0, "Next: Plating %d +%d Blk" % [d, blk])
					it["self_status"] = &"regen"
					it["self_status_stacks"] = 2
					return it
				_:
					var d := atk + 2
					return _intent(&"house_audit", "House Audit", d, 1, 0, &"vulnerable", 2, "Next: Audit %d +2 VLN" % d)

		&"boss_croupier":
			if phase >= 2:
				match step:
					0:
						var d := maxi(4, roundi(float(atk) * 0.52))
						return _intent(&"jackpot_ruin", "Ruin", d, 3, 0, &"", 0, "P2: Ruin %dx3" % d)
					1:
						var it := _intent(&"fate_lock", "Fate Lock", atk, 1, 0, &"cursed_reels", 2, "P2: Lock %d -1H +HEX" % atk)
						it["drain_hold"] = 1
						return it
					_:
						var d := roundi(float(atk) * 1.45)
						return _intent(&"house_wins", "House Wins", d, 1, 8, &"vulnerable", 2, "P2: House %d +8 Blk" % d)
			match step:
				0:
					return _intent(&"house_edge", "House Edge", atk, 1, 0, &"cursed_reels", 2, "Next: Edge %d +HEX" % atk)
				1:
					var d := maxi(4, roundi(float(atk) * 0.60))
					var it := _intent(&"rigged_spin", "Rigged", d, 2, 0, &"", 0, "Next: Rigged %dx2 -1H" % d)
					it["drain_hold"] = 1
					return it
				_:
					var d := maxi(5, atk - 2)
					var blk := def + 7
					var it := _intent(&"soul_ante", "Soul Ante", d, 1, blk, &"", 0, "Next: Ante %d +%d Blk" % [d, blk])
					it["self_status"] = &"regen"
					it["self_status_stacks"] = 3
					return it
		&"boss_arch_croupier":
			if phase >= 2:
				match step:
					0:
						var d := maxi(5, roundi(float(atk) * 0.55))
						return _intent(&"abyssal_barrage", "Void Barrage", d, 3, 0, &"vulnerable", 2, "P2: Void %dx3 +VLN" % d)
					1:
						var it := _intent(&"cosmic_rig", "Cosmic Rig", roundi(float(atk) * 1.15), 1, 10, &"cursed_reels", 3, "P2: Rig %d -1H +HEX" % roundi(float(atk) * 1.15))
						it["drain_hold"] = 1
						return it
					_:
						var d := roundi(float(atk) * 1.55)
						var it := _intent(&"abyssal_cataclysm", "Cataclysm", d, 1, 12, &"bleed", 3, "P2: Cataclysm %d +BLD" % d)
						it["self_status"] = &"regen"
						it["self_status_stacks"] = 3
						return it
			match step:
				0:
					return _intent(&"void_ante", "Void Ante", atk, 1, 8, &"cursed_reels", 2, "Next: Void %d +HEX" % atk)
				1:
					var d := maxi(5, roundi(float(atk) * 0.62))
					var it := _intent(&"astral_cut", "Astral Cut", d, 2, 0, &"weakened", 2, "Next: Astral %dx2 +WKN" % d)
					it["drain_hold"] = 1
					return it
				_:
					var d := roundi(float(atk) * 1.35)
					return _intent(&"dealer_verdict", "Verdict", d, 1, def + 8, &"", 0, "Next: Verdict %d +%d Blk" % [d, def + 8])

		&"chain_jailer":
			match step:
				0:
					var d := maxi(2, atk - 1)
					var it := _intent(&"iron_shackle", "Shackle", d, 1, 0, &"", 0, "Next: Shackle %d Lock R2" % d)
					it["lock_reel"] = 1
					it["lock_reel_spins"] = 1
					return it
				1:
					var blk := def + 5
					return _intent(&"warden_brace", "Brace", maxi(2, atk - 2), 1, blk, &"", 0, "Next: Brace %d +%d Blk" % [maxi(2, atk - 2), blk])
				_:
					var d := roundi(float(atk) * 1.35)
					return _intent(&"chain_flail", "Flail", d, 1, 0, &"weakened", 2, "Next: Flail %d +2 WKN" % d)

		&"gilded_mimic":
			match step:
				0:
					var d := maxi(3, atk - 1)
					var it := _intent(&"vault_bite", "Vault Bite", d, 1, 0, &"", 0, "Next: Bite %d Steal Blk" % d)
					it["steal_block"] = 6
					return it
				1:
					var d := maxi(3, roundi(float(atk) * 0.58))
					return _intent(&"coin_chatter", "Chatter", d, 2, 0, &"", 0, "Next: Chatter %dx2" % d)
				_:
					var blk := def + 6
					return _intent(&"gilded_snap", "Snap", atk + 2, 1, blk, &"bleed", 2, "Next: Snap %d +%dB" % [atk + 2, blk])

		&"void_croupier":
			match step:
				0:
					var d := maxi(4, atk - 1)
					var it := _intent(&"rigged_lock", "Rigged Lock", d, 1, 0, &"cursed_reels", 2, "Next: Lock R2 %d +HEX" % d)
					it["lock_reel"] = 1
					it["lock_reel_spins"] = 2
					return it
				1:
					var d := maxi(4, roundi(float(atk) * 0.62))
					var it := _intent(&"house_edge", "House Edge", d, 2, 0, &"vulnerable", 2, "Next: Edge %dx2 -1 Hold" % d)
					it["drain_hold"] = 1
					return it
				_:
					var d := roundi(float(atk) * 1.45)
					var it := _intent(&"abyssal_deal", "Void Deal", d, 1, def + 6, &"", 0, "Next: Void %d +%dB" % [d, def + 6])
					it["corrupt_cell"] = &"frost"
					it["corrupt_turns"] = 2
					return it

		&"vault_thief":
			match step:
				0:
					var d := maxi(2, atk - 1)
					var it := _intent(&"pickpocket", "Pickpocket", d, 1, 0, &"", 0, "Next: Steal %d (-6G)" % d)
					it["steal_gold"] = 6
					return it
				1:
					var d := maxi(3, roundi(float(atk) * 0.58))
					return _intent(&"quick_slash", "Quick Slash", d, 2, 0, &"", 0, "Next: Slash %dx2" % d)
				_:
					var blk := maxi(2, def)
					var it := _intent(&"snatch_dash", "Snatch", atk, 1, blk, &"", 0, "Next: Snatch %d (-8G)" % atk)
					it["steal_gold"] = 8
					return it

		&"iron_locksmith":
			match step:
				0:
					var d := maxi(2, atk - 1)
					var it := _intent(&"tumbler_lock", "Tumbler Lock", d, 1, 0, &"", 0, "Next: Lock R2 (2T) %d" % d)
					it["lock_reel"] = 1
					it["lock_reel_spins"] = 2
					return it
				1:
					var blk := def + 3
					return _intent(&"keyblade_jab", "Keyblade", atk, 1, blk, &"", 0, "Next: Jab %d +%dB" % [atk, blk])
				_:
					var d := roundi(float(atk) * 1.30)
					var it := _intent(&"deadbolt_slam", "Deadbolt", d, 1, 0, &"", 0, "Next: Lock R1 (2T) %d" % d)
					it["lock_reel"] = 0
					it["lock_reel_spins"] = 2
					return it

		&"hazard_mage":
			match step:
				0:
					var d := maxi(2, atk - 1)
					var it := _intent(&"ember_hex", "Ember Hex", d, 1, 0, &"", 0, "Next: Burn Cell %d" % d)
					it["corrupt_cell"] = &"burn"
					it["corrupt_turns"] = 2
					return it
				1:
					var d := maxi(2, atk - 1)
					var it := _intent(&"rime_bolt", "Rime Bolt", d, 1, 0, &"", 0, "Next: Frost Cell %d" % d)
					it["corrupt_cell"] = &"frost"
					it["corrupt_turns"] = 2
					return it
				_:
					var d := atk + 2
					var it := _intent(&"searing_nova", "Searing Nova", d, 1, def, &"", 0, "Next: Nova %d +Burn" % d)
					it["corrupt_cell"] = &"burn"
					it["corrupt_turns"] = 3
					return it

		&"armored_sentinel":
			match step:
				0:
					var d := maxi(2, atk - 2)
					var blk := def + 6
					return _intent(&"tower_shield", "Tower Shield", d, 1, blk, &"", 0, "Next: Shield %d +%dB" % [d, blk])
				1:
					var d := atk + 1
					return _intent(&"heavy_mace", "Heavy Mace", d, 1, 0, &"", 0, "Next: Mace %d" % d)
				_:
					var d := atk + maxi(2, def)
					return _intent(&"fortress_slam", "Fortress Slam", d, 1, 0, &"weakened", 2, "Next: Slam %d +2 WKN" % d)

		&"fog_hunter":
			match step:
				0:
					var d := maxi(4, roundi(float(atk) * 0.65))
					return _intent(&"mist_ambush", "Mist Ambush", d, 2, 0, &"bleed", 2, "Next: Ambush %dx2 +BLD" % d)
				1:
					var d := maxi(3, atk - 1)
					var blk := def + 5
					var it := _intent(&"shroud_step", "Shroud Step", d, 1, blk, &"", 0, "Next: Shroud %d +Curse" % d)
					it["corrupt_cell"] = &"curse"
					it["corrupt_turns"] = 2
					return it
				_:
					var d := roundi(float(atk) * 1.40)
					return _intent(&"shadow_rend", "Shadow Rend", d, 1, 0, &"vulnerable", 2, "Next: Rend %d +2 VLN" % d)

		&"dread_harvester":
			match step:
				0:
					var d := maxi(4, atk)
					var it := _intent(&"grim_reap", "Grim Reap", d, 1, 0, &"bleed", 3, "Next: Reap %d +Curse" % d)
					it["corrupt_cell"] = &"curse"
					it["corrupt_turns"] = 2
					return it
				1:
					var d := maxi(3, atk - 1)
					var it := _intent(&"soul_harvest", "Soul Harvest", d, 1, 0, &"weakened", 2, "Next: Harvest %d +Heal" % d)
					it["self_heal"] = 7
					return it
				_:
					var d := roundi(float(atk) * 1.50)
					return _intent(&"execution_scythe", "Scythe", d, 1, 0, &"vulnerable", 2, "Next: Scythe %d +2 VLN" % d)

		&"abyssal_juggernaut":
			match step:
				0:
					var d := atk + 2
					var it := _intent(&"hellfire_slam", "Hellfire", d, 1, 0, &"vulnerable", 2, "Next: Hellfire %d +Burn" % d)
					it["corrupt_cell"] = &"burn"
					it["corrupt_turns"] = 3
					return it
				1:
					var d := maxi(4, atk - 1)
					var blk := def + 9
					var it := _intent(&"dread_aegis", "Dread Aegis", d, 1, blk, &"", 0, "Next: Lock R3 %d +%dB" % [d, blk])
					it["lock_reel"] = 2
					it["lock_reel_spins"] = 2
					return it
				_:
					var d := maxi(5, roundi(float(atk) * 0.72))
					return _intent(&"molten_cataclysm", "Cataclysm", d, 2, 0, &"bleed", 3, "Next: Cataclysm %dx2 +BLD" % d)

		&"boss_sovereign":
			if phase >= 2:
				match step:
					0:
						var d := maxi(6, roundi(float(atk) * 0.65))
						var it := _intent(&"sovereign_ruin", "Sovereign Ruin", d, 2, 0, &"cursed_reels", 2, "Next: Ruin %dx2 +Frost" % d)
						it["drain_hold"] = 1
						it["corrupt_cell"] = &"frost"
						it["corrupt_turns"] = 3
						return it
					1:
						var d := atk + 4
						var it := _intent(&"abyssal_ante", "Abyssal Ante", d, 1, def + 8, &"vulnerable", 2, "Next: Ante %d +Burn/Heal" % d)
						it["corrupt_cell"] = &"burn"
						it["corrupt_turns"] = 3
						it["self_heal"] = 10
						return it
					_:
						var d := roundi(float(atk) * 1.65)
						var it := _intent(&"final_spin", "Final Spin", d, 1, 0, &"bleed", 4, "Next: Final %d +Lock R1" % d)
						it["lock_reel"] = 0
						it["lock_reel_spins"] = 2
						return it
			else:
				match step:
					0:
						var d := atk + 1
						var it := _intent(&"rigged_decree", "Rigged Decree", d, 1, 0, &"cursed_reels", 1, "Next: Decree %d +Lock R2" % d)
						it["lock_reel"] = 1
						it["lock_reel_spins"] = 2
						it["corrupt_cell"] = &"curse"
						it["corrupt_turns"] = 2
						return it
					1:
						var d := maxi(4, roundi(float(atk) * 0.48))
						return _intent(&"cursed_jackpot", "Cursed Jackpot", d, 3, 0, &"bleed", 2, "Next: Jackpot %dx3 +BLD" % d)
					_:
						var d := roundi(float(atk) * 1.40)
						var it := _intent(&"house_tax", "House Tax", d, 1, def + 6, &"", 0, "Next: Tax %d Steal Blk" % d)
						it["steal_block"] = 8
						it["corrupt_cell"] = &"burn"
						it["corrupt_turns"] = 2
						return it

	# Default skirmisher pattern (Dune Raider)
	match step:
		0:
			return _intent(&"strike", "Strike", atk, 1, 0, &"", 0, "Next: Strike %d" % atk)
		1:
			var bash_dmg := maxi(1, atk - 2)
			var bash_blk := maxi(2, def)
			return _intent(&"guard_bash", "Bash", bash_dmg, 1, bash_blk, &"", 0, "Next: Bash %d +%d Blk" % [bash_dmg, bash_blk])
		_:
			var heavy_dmg := roundi(float(atk) * 1.5)
			return _intent(&"heavy_cleave", "Cleave", heavy_dmg, 1, 0, &"", 0, "Next: Cleave %d" % heavy_dmg)


static func _intent(
	id: StringName,
	label: String,
	dmg: int,
	hits: int,
	blk: int,
	status_id: StringName,
	stacks: int,
	display: String
) -> Dictionary:
	return {
		"id": id,
		"label": label,
		"damage": dmg,
		"hits": hits,
		"block": blk,
		"apply_status": status_id,
		"status_stacks": stacks,
		"self_heal": 0,
		"self_status": &"",
		"self_status_stacks": 0,
		"drain_hold": 0,
		"lock_reel": -1,
		"lock_reel_spins": 0,
		"steal_block": 0,
		"steal_gold": 0,
		"corrupt_cell": &"",
		"corrupt_turns": 0,
		"display": display,
	}
