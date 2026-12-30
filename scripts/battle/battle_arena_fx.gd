extends RefCounted

# Custom 2D pixel-art ambient FX layers extracted from BattleArena for readability.


class ArenaTorchLayer extends Control:
	var _floor_num: int = 1
	var _frame: int = 0
	var _accum: float = 0.0

	func set_biome_floor(floor_num: int) -> void:
		_floor_num = maxi(1, floor_num)
		queue_redraw()

	func _process(delta: float) -> void:
		if UIMotion.reduced_motion or not is_visible_in_tree():
			return
		_accum += delta
		if _accum >= 0.40:
			_accum = 0.0
			_frame = 1 - _frame
			queue_redraw()

	func _draw() -> void:
		if size.x < 120.0 or size.y < 60.0:
			return
		# Floor 1 is an outdoor desert town; only draw wall torches on indoor dungeon floors (Floor 2+)
		var idx := (_floor_num - 1) % 5
		if idx == 0:
			return
		var flame_col := Color("#F2A842")
		var tip_col := Color("#FFF4B8")
		if idx == 1:
			flame_col = Color("#9E56E0")
			tip_col = Color("#E0B8FF")
		elif idx == 2:
			flame_col = Color("#58C4DD")
			tip_col = Color("#D6F6FF")
		elif idx == 4:
			flame_col = Color("#D868FF")
			tip_col = Color("#FFD98A")

		var y_base := floorf(size.y * 0.28)
		for tx in [7.0, size.x - 11.0]:
			draw_rect(Rect2(Vector2(tx, y_base), Vector2(4, 8)), Color("#30263C"), true)
			draw_rect(Rect2(Vector2(tx - 1.0, y_base - 2.0), Vector2(6, 2)), Color("#726680"), true)
			var f_h := 5.0 if (_frame == 0 or UIMotion.reduced_motion) else 7.0
			var glow_col := Color(flame_col.r, flame_col.g, flame_col.b, 0.14)
			var g_r := 8.0 if _frame == 0 else 10.0
			draw_rect(Rect2(Vector2(tx + 2.0 - g_r, y_base - 4.0 - g_r * 0.6), Vector2(g_r * 2.0, g_r * 1.2)), glow_col, true)
			draw_rect(Rect2(Vector2(tx + 2.0 - g_r * 0.6, y_base - 4.0 - g_r), Vector2(g_r * 1.2, g_r * 2.0)), glow_col, true)
			draw_rect(Rect2(Vector2(tx, y_base - f_h - 1.0), Vector2(4, f_h)), flame_col, true)
			draw_rect(Rect2(Vector2(tx + 1.0, y_base - f_h + 1.0), Vector2(2, maxf(2.0, f_h - 3.0))), tip_col, true)


class ArenaAtmosphereLayer extends Control:
	var _floor_num: int = 1
	var _is_fever: bool = false
	var _is_low_hp: bool = false
	var _player_statuses: Dictionary = {}
	var _enemy_statuses: Dictionary = {}
	var _t: float = 0.0

	func set_biome_floor(floor_num: int) -> void:
		_floor_num = maxi(1, floor_num)
		queue_redraw()

	func set_mood(is_fever: bool, is_low_hp: bool, p_st: Dictionary, e_st: Dictionary) -> void:
		_is_fever = is_fever
		_is_low_hp = is_low_hp
		_player_statuses = p_st.duplicate()
		_enemy_statuses = e_st.duplicate()
		queue_redraw()

	func _process(delta: float) -> void:
		if UIMotion.reduced_motion or not is_visible_in_tree():
			return
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if size.x < 120.0 or size.y < 60.0:
			return
		var idx := (_floor_num - 1) % 5
		var mote_col := Color(0.95, 0.80, 0.52, 0.42)
		if idx == 1:
			mote_col = Color(0.72, 0.78, 0.90, 0.40)
		elif idx == 2:
			mote_col = Color(0.98, 0.84, 0.36, 0.50)
		elif idx >= 3:
			mote_col = Color(0.78, 0.45, 0.98, 0.50)

		if not UIMotion.reduced_motion:
			for i in range(8):
				var seed_x := float((i * 47 + 19) % int(maxf(32.0, size.x - 16.0))) + 8.0
				var speed := 10.0 + float(i % 3) * 5.0
				var px := seed_x + sin(_t * 1.4 + float(i)) * 6.0
				var py := fposmod(float(i * 29) - _t * speed, size.y - 16.0) + 8.0
				if idx == 0:
					px = fposmod(seed_x + _t * speed * 1.3, size.x - 16.0) + 8.0
					py = 24.0 + float((i * 19) % int(maxf(32.0, size.y - 36.0)))
				draw_rect(Rect2(floorf(px), floorf(py), 2.0, 2.0), mote_col, true)

		if _is_fever:
			var f_alpha := 0.22 + 0.12 * sin(_t * 6.0)
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.82, 0.24, f_alpha), false, 3.0)
			if not UIMotion.reduced_motion:
				for i in range(6):
					var fx := 10.0 if i % 2 == 0 else size.x - 12.0
					var fy := fposmod(float(i * 31) - _t * 28.0, size.y - 12.0) + 6.0
					draw_rect(Rect2(floorf(fx), floorf(fy), 3.0, 3.0), Color("#FFE278"), true)

		if _is_low_hp:
			var hp_a := 0.26 + 0.16 * absf(sin(_t * 4.5))
			draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color(0.88, 0.18, 0.24, hp_a), false, 3.0)

		_draw_status_sparks(_player_statuses, Vector2(size.x * 0.24, size.y * 0.72))
		_draw_status_sparks(_enemy_statuses, Vector2(size.x * 0.76, size.y * 0.72))

	func _draw_status_sparks(statuses: Dictionary, center: Vector2) -> void:
		if statuses.is_empty():
			return
		var col := Color("#7CE078")
		if statuses.has(&"poison"):
			col = Color("#58D868")
		elif statuses.has(&"bleed"):
			col = Color("#E84A5F")
		elif statuses.has(&"burn"):
			col = Color("#FF8833")
		elif statuses.has(&"hex") or statuses.has(&"weakened"):
			col = Color("#C278FF")
		elif statuses.has(&"vulnerable"):
			col = Color("#F5B942")
		elif statuses.has(&"regen"):
			col = Color("#9BE3A8")
		for k in range(3):
			var ox := -14.0 + float(k) * 14.0
			var oy := -6.0 - fposmod(_t * 16.0 + float(k * 9), 22.0)
			draw_rect(Rect2(floorf(center.x + ox), floorf(center.y + oy), 3.0, 3.0), col, true)
