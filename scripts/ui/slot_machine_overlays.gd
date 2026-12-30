extends RefCounted

# Custom 2D pixel-art overlays extracted from SlotMachinePanel for readability.


class PaylineBarOverlay extends Control:
	var _t: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		set_process(not UIMotion.reduced_motion)

	func _process(delta: float) -> void:
		if UIMotion.reduced_motion:
			set_process(false)
			queue_redraw()
			return
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 60.0 or h < 40.0:
			return
		var cy := floorf(h * 0.5)
		var pulse := 0.88 + 0.12 * sin(_t * 4.2)
		# Golden horizontal payline beam spanning across the 3 curved parchment drums
		draw_rect(Rect2(14.0, cy - 2.0, w - 28.0, 5.0), Color(0.96, 0.72, 0.18, 0.24 * pulse), true)
		draw_rect(Rect2(14.0, cy - 1.0, w - 28.0, 3.0), Color(0.95, 0.75, 0.26, 0.78 * pulse), true)
		draw_rect(Rect2(16.0, cy, w - 32.0, 1.0), Color(1.0, 0.96, 0.72, 0.95 * pulse), true)

		# Painted antique-brass payline diamond arrowheads (left & right)
		var arr_r := UIDesignSystem.get_kit_tex("payline_arrow_right.png")
		var arr_l := UIDesignSystem.get_kit_tex("payline_arrow_left.png")
		if arr_r != null and arr_l != null:
			draw_texture_rect(arr_r, Rect2(-2.0, cy - 7.0, 24.0, 15.0), false)
			draw_texture_rect(arr_l, Rect2(w - 22.0, cy - 7.0, 24.0, 15.0), false)
		else:
			_draw_brass_diamond(Vector2(6.0, cy), true)
			_draw_brass_diamond(Vector2(w - 6.0, cy), false)

	func _draw_brass_diamond(c: Vector2, points_right: bool) -> void:
		var cx := floorf(c.x)
		var cy := floorf(c.y)
		var out_c := Color("#140F1C")
		var brass_dark := Color("#7A521E")
		var brass_mid := Color("#C9943A")
		var brass_hi := Color("#FFE68A")
		for dy in range(-5, 6):
			var half_w := 5 - absi(dy)
			draw_rect(Rect2(cx - float(half_w + 1), cy + float(dy), float((half_w + 1) * 2 + 1), 1.0), out_c, true)
		for dy in range(-4, 5):
			var half_w := 4 - absi(dy)
			var fill := brass_hi if dy < 0 else (brass_mid if dy <= 1 else brass_dark)
			draw_rect(Rect2(cx - float(half_w), cy + float(dy), float(half_w * 2 + 1), 1.0), fill, true)
		var tip_x := cx + (2.0 if points_right else -3.0)
		draw_rect(Rect2(tip_x, cy - 1.0, 2.0, 2.0), Color("#FFF8D2"), true)


class SpinGlintFx extends Control:
	var active: bool = true
	var _t: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		set_process(not UIMotion.reduced_motion)

	func set_active(flag: bool) -> void:
		active = flag
		set_process(active and not UIMotion.reduced_motion)
		queue_redraw()

	func _process(delta: float) -> void:
		if UIMotion.reduced_motion or not active:
			set_process(false)
			queue_redraw()
			return
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if not active or UIMotion.reduced_motion:
			return
		var w := size.x
		var h := size.y
		if w < 24.0 or h < 16.0:
			return
		var cycle := fmod(_t * 0.65, 3.2)
		if cycle < 0.60:
			var gx := 8.0 + maxf(0.0, w - 24.0) * (cycle / 0.60)
			# Crisp top brass edge glint so it never crosses the center button text
			draw_rect(Rect2(floorf(gx), 7.0, 10.0, 2.0), Color(1.0, 0.96, 0.80, 0.45))


class UltimateMeterDisplay extends Control:
	var charge: int = 0
	var max_charge: int = 5
	var class_id: String = "ironclad"
	var is_ready: bool = false
	var _display_ratio: float = 0.0
	var _target_ratio: float = 0.0
	var _anim_t: float = 0.0
	var _surge_flash: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		set_process(false)

	func set_meter(new_charge: int, new_max: int, new_class_id: String, ready_flag: bool) -> void:
		var clamped_max := maxi(1, new_max)
		var clamped := clampi(new_charge, 0, clamped_max)
		if clamped > charge and is_inside_tree() and not UIMotion.reduced_motion:
			_surge_flash = 1.0
		charge = clamped
		max_charge = clamped_max
		class_id = new_class_id
		is_ready = ready_flag
		_target_ratio = clampf(float(charge) / float(max_charge), 0.0, 1.0)
		if UIMotion.reduced_motion or not is_inside_tree():
			_display_ratio = _target_ratio
			_surge_flash = 0.0
			set_process(false)
		else:
			set_process(is_ready or charge > 0 or _surge_flash > 0.0 or absf(_display_ratio - _target_ratio) > 0.005)
		queue_redraw()

	func _process(delta: float) -> void:
		if UIMotion.reduced_motion:
			_display_ratio = _target_ratio
			_surge_flash = 0.0
			set_process(false)
			queue_redraw()
			return
		_anim_t += delta
		_display_ratio = move_toward(_display_ratio, _target_ratio, delta * 2.4)
		_surge_flash = maxf(0.0, _surge_flash - delta * 2.8)
		if not is_ready and charge <= 0 and _surge_flash <= 0.0 and absf(_display_ratio - _target_ratio) <= 0.005:
			set_process(false)
		queue_redraw()

	static func get_class_palette(cid: String) -> Dictionary:
		match cid:
			"gilded_rogue":
				return {
					"core": Color("#2FB872"),
					"bright": Color("#8AF2A8"),
					"dark": Color("#145E3B"),
					"spark": Color("#FFE478"),
					"ready_bg": Color("#27A866"),
					"ready_hover": Color("#38CC7E"),
					"ready_press": Color("#197345"),
					"ready_border": Color("#B8FFD0"),
					"ready_text": Color("#0F1E16"),
				}
			"stormcaller":
				return {
					"core": Color("#2EB8E6"),
					"bright": Color("#9AF0FF"),
					"dark": Color("#15577A"),
					"spark": Color("#FFFFFF"),
					"ready_bg": Color("#24A8D8"),
					"ready_hover": Color("#46C9F5"),
					"ready_press": Color("#177499"),
					"ready_border": Color("#CCF7FF"),
					"ready_text": Color("#0B1B26"),
				}
			"paladin":
				return {
					"core": Color("#E6B838"),
					"bright": Color("#FFF3A8"),
					"dark": Color("#8C6214"),
					"spark": Color("#FFFFFF"),
					"ready_bg": Color("#F5B82E"),
					"ready_hover": Color("#FFD15C"),
					"ready_press": Color("#C28616"),
					"ready_border": Color("#FFF8D2"),
					"ready_text": Color("#1C1018"),
				}
			"warlock":
				return {
					"core": Color("#9B4CE6"),
					"bright": Color("#DCA6FF"),
					"dark": Color("#4D1D80"),
					"spark": Color("#FF9CE6"),
					"ready_bg": Color("#8F3CE0"),
					"ready_hover": Color("#B062F7"),
					"ready_press": Color("#5D2299"),
					"ready_border": Color("#F0CCFF"),
					"ready_text": Color("#FFF6FF"),
				}
			_:
				return {
					"core": Color("#E86A24"),
					"bright": Color("#FFB84D"),
					"dark": Color("#8F2E14"),
					"spark": Color("#FFF0A8"),
					"ready_bg": Color("#E86A24"),
					"ready_hover": Color("#FF8A3D"),
					"ready_press": Color("#A84214"),
					"ready_border": Color("#FFE0A3"),
					"ready_text": Color("#1C1018"),
				}

	func _get_palette() -> Dictionary:
		return get_class_palette(class_id)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 24.0 or h < 20.0:
			return
		var pal := _get_palette()
		var core_c: Color = pal["core"]
		var bright_c: Color = pal["bright"]
		var dark_c: Color = pal["dark"]
		var spark_c: Color = pal["spark"]

		var med_tex := UIDesignSystem.get_kit_tex("medallion_%s.png" % class_id)
		if med_tex == null:
			med_tex = UIDesignSystem.get_kit_tex("medallion_ironclad.png")
		var med_x := 2.0
		var bob_y := 0.0
		if is_ready and not UIMotion.reduced_motion:
			bob_y = roundf(sin(_anim_t * 4.5) * 1.5)
		var med_y := floorf((h - 38.0) * 0.5) + bob_y
		var med_c := Vector2(med_x + 19.0, med_y + 19.0)
		if is_ready:
			var orbit_r := 21.0
			for si in range(6):
				var ang := _anim_t * 3.2 + float(si) * (TAU / 6.0)
				var sx := floorf(med_c.x + cos(ang) * orbit_r) - 1.0
				var sy := floorf(med_c.y + sin(ang) * orbit_r) - 1.0
				var col := Color("#FFF6C4") if (si % 2 == 0) else bright_c
				draw_rect(Rect2(sx, sy, 2.0, 2.0), col, true)
				if si % 3 == 0 and not UIMotion.reduced_motion:
					draw_rect(Rect2(sx - 1.0, sy, 4.0, 2.0), Color(col.r, col.g, col.b, 0.45), true)
		if med_tex != null:
			draw_texture_rect(med_tex, Rect2(med_x, med_y, 38.0, 38.0), false)

		var empty_gem := UIDesignSystem.get_kit_tex("gem_socket_empty.png")
		var filled_gems := [
			UIDesignSystem.get_kit_tex("gem_ruby.png"),
			UIDesignSystem.get_kit_tex("gem_ruby.png"),
			UIDesignSystem.get_kit_tex("gem_emerald.png"),
			UIDesignSystem.get_kit_tex("gem_sapphire.png"),
			UIDesignSystem.get_kit_tex("gem_prismatic.png"),
		]
		if empty_gem != null and filled_gems[0] != null:
			var gx0 := med_x + 48.0
			var gem_base_y := floorf((h - 20.0) * 0.5)
			var gem_step := floorf((w - gx0 - 2.0) / float(maxi(1, max_charge)))
			var gsz := clampf(gem_step - 2.0, 16.0, 21.0)
			for gi in range(max_charge):
				var gx := gx0 + float(gi) * gem_step
				var wave_off := 0.0
				if is_ready and not UIMotion.reduced_motion:
					wave_off = -roundf(maxf(0.0, sin(_anim_t * 6.5 - float(gi) * 0.9)) * 2.5)
				var gy := gem_base_y + wave_off
				var gtex: Texture2D = filled_gems[mini(gi, filled_gems.size() - 1)] if (is_ready or gi < charge) else empty_gem
				draw_texture_rect(gtex, Rect2(gx, gy, gsz, gsz), false)
			if is_ready and not UIMotion.reduced_motion:
				var blink := int(floorf(_anim_t * 7.0)) % max_charge
				for off: int in [0, 2]:
					var bi: int = (blink + off) % max_charge
					var sx := gx0 + float(bi) * gem_step + gsz * 0.5
					var sy := gem_base_y - 2.0
					draw_rect(Rect2(sx - 1.0, sy - 2.0, 2.0, 6.0), Color("#FFFFFF"))
					draw_rect(Rect2(sx - 3.0, sy, 6.0, 2.0), Color("#FFF3A8"))
			return

		var track_x := med_x + 28.0
		var track_w := maxf(40.0, w - track_x - 8.0)
		var gem_gap := 4.0
		var gem_w := floorf((track_w - gem_gap * float(max_charge - 1)) / float(max_charge))
		gem_w = maxf(10.0, gem_w)
		var gem_h := 14.0
		var gem_y := floorf(h - gem_h - 5.0)
		var pulse_phase := int(floorf(_anim_t * 6.0))

		for i in range(max_charge):
			var gx := floorf(track_x + float(i) * (gem_w + gem_gap))
			var filled := i < charge
			draw_rect(Rect2(gx, gem_y, gem_w, gem_h), Color("#140F1C"), true)
			draw_rect(Rect2(gx + 1, gem_y + 1, gem_w - 2, gem_h - 2), Color("#201830"), true)
			if filled:
				draw_rect(Rect2(gx + 2, gem_y + 2, gem_w - 4, gem_h - 4), dark_c, true)
				draw_rect(Rect2(gx + 2, gem_y + 2, gem_w - 5, gem_h - 6), core_c, true)
				draw_rect(Rect2(gx + 2, gem_y + 2, gem_w - 6, 3), bright_c, true)
				draw_rect(Rect2(gx + 3, gem_y + 3, 2, 2), spark_c, true)
				if i == charge - 1 and not UIMotion.reduced_motion and (pulse_phase % 2 == 0):
					draw_rect(Rect2(gx + gem_w - 5, gem_y + gem_h - 5, 2, 2), spark_c, true)
			else:
				draw_rect(Rect2(gx + 2, gem_y + 2, gem_w - 4, 2), Color("#2D2440"), true)
			draw_rect(Rect2(gx, gem_y, 2, 2), Color("#C99A49") if filled else Color("#4A415C"), true)

		if _surge_flash > 0.01:
			draw_rect(Rect2(track_x, gem_y, track_w, gem_h), Color(1.0, 1.0, 1.0, _surge_flash * 0.45), true)
