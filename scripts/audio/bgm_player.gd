class_name BgmPlayer
extends Node

signal mute_changed(is_muted: bool)

const DEFAULT_BGM_PATH := "res://assets/audio/bgm/dungeon_slots_theme.wav"
const AREA_BGM_PATHS := {
	&"normal": "res://assets/audio/bgm/dungeon_slots_theme.wav",
	&"menu": "res://assets/audio/bgm/menu_theme.wav",
	&"sanctuary": "res://assets/audio/bgm/sanctuary_theme.wav",
	&"boss": "res://assets/audio/bgm/boss_theme.wav",
	&"overdrive": "res://assets/audio/bgm/boss_theme.wav",
	&"fever": "res://assets/audio/bgm/boss_theme.wav",
	&"low_hp": "res://assets/audio/bgm/dungeon_slots_theme.wav",
}

@export var volume_db: float = -10.0

var muted: bool = false
var is_playing_bgm: bool = false
var intensity_mode: StringName = &"normal"
var _player: AudioStreamPlayer
var _stream: AudioStream
var _track_cache: Dictionary = {}
var _crossfade_tween: Tween = null


func set_intensity(mode: StringName) -> void:
	intensity_mode = mode
	if _player == null or not is_instance_valid(_player):
		return
	var target_path: String = String(AREA_BGM_PATHS.get(mode, DEFAULT_BGM_PATH))
	var target_stream: AudioStream = _load_track(target_path)
	if target_stream != null and _player.stream != target_stream:
		_swap_stream_smooth(target_stream)
	match mode:
		&"menu":
			_player.pitch_scale = 1.00
		&"sanctuary":
			_player.pitch_scale = 1.00
		&"boss":
			_player.pitch_scale = 1.00
		&"overdrive":
			_player.pitch_scale = 1.08
		&"fever":
			_player.pitch_scale = 1.14
		&"low_hp":
			_player.pitch_scale = 1.05
		_:
			_player.pitch_scale = 1.00


func _load_track(path: String) -> AudioStream:
	if _track_cache.has(path):
		return _track_cache[path] as AudioStream
	if ResourceLoader.exists(path):
		var st := load(path) as AudioStream
		if st != null:
			_track_cache[path] = st
			return st
	return _stream


func _swap_stream_smooth(new_stream: AudioStream) -> void:
	if _player == null or new_stream == null:
		return
	if not is_playing_bgm or muted or DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy":
		_player.stream = new_stream
		return
	if _crossfade_tween != null and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
	_crossfade_tween = create_tween()
	_crossfade_tween.tween_property(_player, "volume_db", -32.0, 0.14)
	_crossfade_tween.tween_callback(func() -> void:
		if is_instance_valid(_player):
			_player.stream = new_stream
			_player.play()
	)
	_crossfade_tween.tween_property(_player, "volume_db", volume_db, 0.18)


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.volume_db = volume_db
	if AudioServer.get_bus_index(&"Music") >= 0:
		_player.bus = &"Music"
	add_child(_player)
	if ResourceLoader.exists(DEFAULT_BGM_PATH):
		_stream = load(DEFAULT_BGM_PATH) as AudioStream
		if _stream is AudioStreamWAV:
			(_stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	start_music()


func _exit_tree() -> void:
	if _player != null and is_instance_valid(_player):
		_player.stop()
		_player.stream = null
	_stream = null


func start_music() -> void:
	if muted or _stream == null:
		is_playing_bgm = false
		return
	is_playing_bgm = true
	if AudioServer.get_driver_name() == "Dummy":
		return
	_player.stream = _stream
	_player.volume_db = volume_db
	if not _player.playing:
		_player.play()


func set_muted(mute_flag: bool) -> void:
	muted = mute_flag
	if muted:
		is_playing_bgm = false
		if _player != null and is_instance_valid(_player):
			_player.stop()
	else:
		start_music()
	mute_changed.emit(muted)
