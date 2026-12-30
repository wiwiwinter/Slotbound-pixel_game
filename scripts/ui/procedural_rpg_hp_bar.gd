extends Control

# Zero-PNG 16-bit procedural pixel-art RPG HP Bar (Option A: Forged Knight's Blade Bar).
# Draws left diamond-cut gem medallion, riveted metallic frame, tapered blade right endcap,
# golden ghost-damage trail, 4-tone crystal HP fill, 5-segment dividers, and stepped glint.

var is_enemy: bool = false
var fill_ratio: float = 1.0
var ghost_ratio: float = 1.0
var preview_ratio: float = 0.0
var is_low: bool = false
var segment_count: int = 5

var _ghost_tween: Tween = null
var _anim_t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(not UIMotion.reduced_motion)
	queue_redraw()


func _process(delta: float) -> void:
	if UIMotion.reduced_motion:
		set_process(false)
		queue_redraw()
		return
	_anim_t += delta
	# Redraw at crisp ~15 FPS for stepped pixel sheen & low-HP pulse
	if int(floorf(_anim_t * 15.0)) != int(floorf((_anim_t - delta) * 15.0)):
		queue_redraw()


func set_hp_values(current_hp: float, max_hp: float, animate: bool = true) -> void:
	var denom := maxf(1.0, max_hp)
	var next_ratio := clampf(current_hp / denom, 0.0, 1.0)
	is_low = (not is_enemy) and next_ratio > 0.0 and next_ratio <= 0.30
	var prev_ratio := fill_ratio
	fill_ratio = next_ratio

	if _ghost_tween != null and _ghost_tween.is_valid():
		_ghost_tween.kill()
		_ghost_tween = null

	if next_ratio < prev_ratio and animate and is_inside_tree() and not UIMotion.reduced_motion:
		ghost_ratio = maxf(ghost_ratio, prev_ratio)
		_ghost_tween = create_tween()
		_ghost_tween.tween_interval(0.18)
		_ghost_tween.tween_method(_set_ghost_ratio, ghost_ratio, next_ratio, 0.34) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		ghost_ratio = next_ratio
	queue_redraw()


func _set_ghost_ratio(val: float) -> void:
	ghost_ratio = clampf(val, fill_ratio, 1.0)
	queue_redraw()


func set_damage_preview(preview_dmg: int, current_hp: int, max_hp: int) -> void:
	if preview_dmg <= 0 or current_hp <= 0 or max_hp <= 0:
		if preview_ratio > 0.0:
			preview_ratio = 0.0
			queue_redraw()
		return
	preview_ratio = clampf(float(mini(preview_dmg, current_hp)) / float(max_hp), 0.0, fill_ratio)
	queue_redraw()


func _draw() -> void:
	var w := int(floorf(size.x))
	var h := int(floorf(size.y))
	if w < 36 or h < 12:
		return

	var ink := Color("#100C16")
	var bg := Color("#181220")
	var ghost_col := Color("#F6D476")
	var preview_col := Color("#FFE278")

	var f_hi := Color("#F2C65C") if not is_enemy else Color("#C48076")
	var f_mid := Color("#A8762C") if not is_enemy else Color("#7E4444")
	var f_dk := Color("#5C3A18") if not is_enemy else Color("#442026")

	var use_red := is_enemy or is_low
	var c_spec: Color
	var c_top: Color
	var c_mid: Color
	var c_bot: Color
	if use_red:
		c_spec = Color("#FFB8A8")
		c_top = Color("#EE484A")
		c_mid = Color("#BA242E")
		c_bot = Color("#70121C")
	elif UIPalette.colorblind_mode != UIPalette.ColorblindMode.OFF:
		c_spec = Color("#C8F2FF")
		c_top = Color("#58C4E8")
		c_mid = Color("#2C88B8")
		c_bot = Color("#184E74")
	else:
		c_spec = Color("#B2FFA8")
		c_top = Color("#56E070")
		c_mid = Color("#2AAC4E")
		c_bot = Color("#166C30")

	if is_low and not UIMotion.reduced_motion:
		var pulse := 0.5 + 0.5 * sin(_anim_t * 6.5)
		c_top = c_top.lightened(0.22 * pulse)
		c_mid = c_mid.lightened(0.16 * pulse)

	var oy := maxi(0, (h - 14) / 2)
	var ox := 0
	var tip_w := 6
	var med_w := 14
	var bw := maxi(16, w - med_w - tip_w + 1)

	# 1. Left Diamond-Cut Gem Medallion (14x14)
	draw_rect(Rect2(ox + 2, oy, 10, 14), ink)
	draw_rect(Rect2(ox, oy + 2, 14, 10), ink)
	draw_rect(Rect2(ox + 2, oy + 1, 10, 12), f_mid)
	draw_rect(Rect2(ox + 1, oy + 2, 12, 10), f_mid)
	draw_rect(Rect2(ox + 2, oy + 1, 10, 2), f_hi)
	draw_rect(Rect2(ox + 2, oy + 11, 10, 2), f_dk)
	# Faceted crystal gem inside medallion
	draw_rect(Rect2(ox + 3, oy + 3, 8, 8), ink)
	draw_rect(Rect2(ox + 4, oy + 4, 6, 6), c_mid)
	draw_rect(Rect2(ox + 4, oy + 4, 5, 3), c_top)
	draw_rect(Rect2(ox + 5, oy + 4, 2, 2), c_spec)

	# 2. Main Forged Bar Frame + Tapered Sword-Blade Right Endcap
	var bx := ox + 13
	var by := oy + 1
	var bar_h := 12
	draw_rect(Rect2(bx, by, bw, bar_h), ink)
	for i in range(tip_w):
		draw_rect(Rect2(bx + bw + i, by + i, 1, bar_h - i * 2), ink)
	# Top & bottom metallic bevel bars
	draw_rect(Rect2(bx, by + 1, bw, 2), f_hi)
	draw_rect(Rect2(bx, by + 2, bw, 1), f_mid)
	draw_rect(Rect2(bx, by + bar_h - 3, bw, 2), f_dk)
	# Tapered blade tip highlight
	for i in range(4):
		draw_rect(Rect2(bx + bw + i, by + 1 + i, 1, bar_h - 2 - i * 2), f_mid)
		draw_rect(Rect2(bx + bw + i, by + 1 + i, 1, 2), f_hi)
	# Corner rivets
	draw_rect(Rect2(bx + 2, by + 1, 2, 1), c_spec)
	draw_rect(Rect2(bx + bw - 3, by + 1, 2, 1), c_spec)

	# 3. Inner Reservoir Trough
	var ix0 := bx + 1
	var iy0 := by + 3
	var iw := maxi(4, bw - 2)
	var ih := bar_h - 6
	draw_rect(Rect2(ix0, iy0, iw, ih), bg)

	# Ghost damage trail
	var gw := int(round(float(iw) * ghost_ratio))
	if gw > 0:
		draw_rect(Rect2(ix0, iy0, gw, ih), ghost_col)

	# 4-Tone Beveled Crystal HP Fill
	var fw := int(round(float(iw) * fill_ratio))
	if fw > 0:
		draw_rect(Rect2(ix0, iy0, fw, ih), c_mid)
		draw_rect(Rect2(ix0, iy0, fw, 2), c_top)
		draw_rect(Rect2(ix0, iy0, fw, 1), c_spec)
		draw_rect(Rect2(ix0, iy0 + ih - 1, fw, 1), c_bot)

		# Stepped diagonal pixel sheen sweeping every ~3.2s
		if not UIMotion.reduced_motion:
			var cycle := fmod(_anim_t * 0.52, 2.8)
			if cycle < 1.15:
				var sx := ix0 + int(floorf(cycle * float(iw)))
				for row_i in range(ih):
					var px_x := sx - row_i
					if px_x >= ix0 and px_x < ix0 + fw - 1:
						draw_rect(Rect2(px_x, iy0 + row_i, 2, 1), c_spec)

		# Incoming damage preview highlight slice (right edge of filled HP)
		if preview_ratio > 0.0:
			var pw := maxi(2, int(round(float(iw) * preview_ratio)))
			var px0 := maxi(ix0, ix0 + fw - pw)
			draw_rect(Rect2(px0, iy0, ix0 + fw - px0, ih), preview_col)

		# Crisp 1px bright liquid-meniscus edge
		if fw < iw:
			draw_rect(Rect2(ix0 + fw - 1, iy0, 1, ih), c_spec)

	# Crisp 1px segment dividers
	if segment_count > 1:
		for s in range(1, segment_count):
			var div_x := ix0 + int(round(float(iw) * float(s) / float(segment_count)))
			draw_rect(Rect2(div_x, iy0, 1, ih), ink)
