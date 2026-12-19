class_name BgmPlayer
extends Node

signal mute_changed(is_muted: bool)

const DEFAULT_BGM_PATH := "res://assets/audio/bgm/dungeon_slots_theme.wav"

@export var volume_db: float = -10.0

var muted: bool = false
var is_playing_bgm: bool = false
var intensity_mode: StringName = &"normal"
var _player: AudioStreamPlayer
var _stream: AudioStream


func set_intensity(mode: StringName) -> void:
	intensity_mode = mode
	if _player == null or not is_instance_valid(_player):
		return
	match mode:
		&"menu":
			_player.pitch_scale = 0.96
		&"boss":
			_player.pitch_scale = 1.07
		&"overdrive":
			_player.pitch_scale = 1.13
		_:
			_player.pitch_scale = 1.00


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
