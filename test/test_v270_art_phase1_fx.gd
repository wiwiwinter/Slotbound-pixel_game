extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("[FAIL] ", msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== DEVIL'S GAMBLE v2.7.0 Art Phase 1 Combatant FX Test Suite ===")
	_test_shader_and_shadows()
	_test_material_lifecycle_phase2_and_affix()
	_test_pale_enemy_flash_and_reduced_motion()

	print("=== Art Phase 1 FX Tests: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_shader_and_shadows() -> void:
	var sh := load("res://assets/shaders/combatant_fx.gdshader") as Shader
	_check(sh != null, "combatant_fx.gdshader loads cleanly as Shader")

	var packed := load("res://scenes/battle/battle_screen.tscn") as PackedScene
	var bs := packed.instantiate() as BattleScreen
	root.add_child(bs)
	var arena := bs.battle_arena

	_check(arena._player_shadow != null and arena._player_shadow.get_parent() == arena.player_sprite_slot, "Player ground shadow exists in player_sprite_slot")
	_check(arena._enemy_shadow != null and arena._enemy_shadow.get_parent() == arena.enemy_sprite_slot, "Enemy ground shadow exists in enemy_sprite_slot")
	_check(arena._enemy_shadow.get_index() == 0, "Enemy ground shadow renders behind enemy sprite")

	bs.queue_free()


func _test_material_lifecycle_phase2_and_affix() -> void:
	var packed := load("res://scenes/battle/battle_screen.tscn") as PackedScene
	var bs := packed.instantiate() as BattleScreen
	root.add_child(bs)
	var arena := bs.battle_arena

	var player := CombatantState.new(load("res://resources/combat/player_ironclad.tres"))
	var enemy := CombatantState.new(load("res://resources/combat/enemy_dune_raider.tres"))

	# Normal enemy with no affix: material stays null (zero idle GPU overhead)
	arena.bind_combatants(player, enemy, &"")
	_check(arena.enemy_sprite.material == null, "Idle enemy with no affix/phase2 clears ShaderMaterial")

	# Elite with Smoldering affix -> purple 1px outline attaches material
	arena.bind_combatants(player, enemy, &"smoldering")
	_check(arena.enemy_sprite.material is ShaderMaterial, "Smoldering Elite attaches ShaderMaterial")
	var mat := arena.enemy_sprite.material as ShaderMaterial
	var ocol: Color = mat.get_shader_parameter("outline_color")
	_check(ocol.a > 0.5 and ocol.b > ocol.g, "Smoldering affix sets purple outline color")

	# Affix color mapping checks
	_check(BattleArena.get_affix_outline_color(&"brutal").r > 0.8, "Brutal affix uses red outline")
	_check(BattleArena.get_affix_outline_color(&"warded").b > 0.8, "Warded affix uses blue outline")
	_check(BattleArena.get_affix_outline_color(&"").a == 0.0, "Empty affix has transparent outline")

	# Boss Phase 2 tint
	arena.bind_combatants(player, enemy, &"")
	arena._set_enemy_card_boss_style(true)
	_check(arena.enemy_sprite.material is ShaderMaterial, "Boss Phase 2 attaches ShaderMaterial")
	var p2_val: float = (arena.enemy_sprite.material as ShaderMaterial).get_shader_parameter("phase2_tint")
	_check(p2_val > 0.9, "Boss Phase 2 sets phase2_tint == 1.0")

	arena.enemy_animator.reset_fx()
	_check(arena.enemy_sprite.material == null, "reset_fx() clears ShaderMaterial back to null")

	bs.queue_free()


func _test_pale_enemy_flash_and_reduced_motion() -> void:
	var packed := load("res://scenes/battle/battle_screen.tscn") as PackedScene
	var bs := packed.instantiate() as BattleScreen
	root.add_child(bs)
	var arena := bs.battle_arena

	var player := CombatantState.new(load("res://resources/combat/player_ironclad.tres"))
	var bone := CombatantState.new(load("res://resources/combat/enemy_crypt_boneguard.tres"))
	arena.bind_combatants(player, bone, &"")
	var bone_flash := arena._enemy_hit_flash_color(false)
	_check(bone_flash.r > 0.9 and bone_flash.g < 0.4, "Pale enemy (Boneguard) uses red hit flash for contrast")

	var raider := CombatantState.new(load("res://resources/combat/enemy_dune_raider.tres"))
	arena.bind_combatants(player, raider, &"")
	var raider_flash := arena._enemy_hit_flash_color(false)
	_check(raider_flash == Color.WHITE, "Standard enemy (Dune Raider) uses white hit flash")

	# Death dissolve (normal motion)
	var prev_rm := UIMotion.reduced_motion
	UIMotion.reduced_motion = false
	arena.enemy_animator.play_death_dissolve(0.5, arena._enemy_shadow)
	_check(arena.enemy_sprite.material is ShaderMaterial, "Death dissolve attaches ShaderMaterial")
	_check(arena._enemy_shadow.modulate.a == 0.0, "Death dissolve fades enemy shadow out")

	# Reduced motion: skips shader dissolve, dims modulate cleanly
	arena.bind_combatants(player, raider, &"")
	UIMotion.reduced_motion = true
	arena.enemy_animator.play_death_dissolve(0.5, arena._enemy_shadow)
	_check(arena.enemy_sprite.material == null, "Reduced motion skips shader dissolve material")
	_check(arena.enemy_sprite.modulate.a < 0.5, "Reduced motion dims defeated enemy modulate")

	UIMotion.reduced_motion = prev_rm
	bs.queue_free()
