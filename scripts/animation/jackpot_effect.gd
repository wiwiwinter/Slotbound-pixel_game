class_name JackpotEffect
extends Control

signal effect_finished

const COIN_SHEET := "res://assets/sprites/effects/vfx_coin_spin_sheet.png"
const SHOCKWAVE_SHEET := "res://assets/sprites/effects/vfx_shockwave_sheet.png"

@onready var banner_label: Label = %BannerLabel
@onready var coins_root: Node2D = %CoinsRoot

var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func play_jackpot(center_pos: Vector2, title: String = "JACKPOT!") -> void:
	_play_gold_burst(center_pos, title, 12, true)


func play_coin_burst(center_pos: Vector2) -> void:
	_play_gold_burst(center_pos, "", 7, false)


func _play_gold_burst(center_pos: Vector2, title: String, coin_count: int, show_banner: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	position = Vector2(roundf(center_pos.x), roundf(center_pos.y))
	modulate = Color.WHITE

	if banner_label != null:
		banner_label.visible = show_banner and not title.is_empty()
		banner_label.text = title.to_upper()
		banner_label.add_theme_color_override("font_color", UIPalette.TEXT_GOLD)
		banner_label.add_theme_color_override("font_outline_color", UIPalette.BORDER_IRON_DARK)
		banner_label.add_theme_constant_override("outline_size", 4)

	if not is_inside_tree():
		queue_free()
		return

	# Radial gold shockwave burst behind the coins.
	var wave_sz := Vector2(88, 44) if show_banner else Vector2(64, 32)
	var wave := PixelVfxSprite.new()
	wave.position = -wave_sz * 0.5
	add_child(wave)
	wave.play_sheet(SHOCKWAVE_SHEET, 6, 16.0, Color(1.0, 0.88, 0.36, 0.95), false, wave_sz, true, true)

	if coins_root != null:
		for idx in range(coin_count):
			var coin := PixelVfxSprite.new()
			var coin_sz := Vector2(16, 16) if idx % 2 == 0 else Vector2(14, 14)
			coin.position = -coin_sz * 0.5
			coins_root.add_child(coin)
			var spin_fps := 12.0 + float(idx % 3) * 3.0
			var tint := Color.WHITE if idx % 2 == 0 else Color(1.0, 0.95, 0.72, 1.0)
			coin.play_sheet(COIN_SHEET, 4, spin_fps, tint, false, coin_sz, false, false, true)

			var spread_x := -42.0 + (84.0 * float(idx) / float(maxi(1, coin_count - 1)))
			var peak_y := -30.0 - float(idx % 3) * 10.0
			var ctw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			ctw.tween_property(coin, "position", Vector2(spread_x, peak_y) - coin_sz * 0.5, 0.24)
			ctw.tween_property(coin, "position", Vector2(spread_x * 0.55, peak_y - 26.0) - coin_sz * 0.5, 0.24)
			ctw.parallel().tween_property(coin, "modulate", Color(1.0, 0.92, 0.45, 0.0), 0.24)

	_tween = create_tween()
	if show_banner and banner_label != null:
		banner_label.pivot_offset = banner_label.size * 0.5
		banner_label.scale = Vector2(0.60, 0.60)
		_tween.tween_property(banner_label, "scale", Vector2(1.18, 1.18), 0.10) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(banner_label, "scale", Vector2.ONE, 0.08)
		_tween.tween_interval(0.32)
		_tween.tween_property(banner_label, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.20)
	else:
		_tween.tween_interval(0.48)
	_tween.tween_callback(_finish)


func _finish() -> void:
	effect_finished.emit()
	queue_free()
