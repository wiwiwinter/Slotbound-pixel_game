class_name SfxHooks
extends Node

signal cue_triggered(cue_id: StringName)

const DEFAULT_CUE_PATHS := {
	&"lever_pull": "res://assets/audio/sfx/sfx_lever_pull.wav",
	&"reel_tick": "res://assets/audio/sfx/sfx_reel_tick.wav",
	&"reel_stop": "res://assets/audio/sfx/sfx_reel_stop.wav",
	&"win_pair": "res://assets/audio/sfx/sfx_win_pair.wav",
	&"win_triple": "res://assets/audio/sfx/sfx_win_triple.wav",
	&"skull_omen": "res://assets/audio/sfx/sfx_skull_omen.wav",
	&"combat_hit": "res://assets/audio/sfx/sfx_combat_hit.wav",
	&"combat_crit": "res://assets/audio/sfx/sfx_combat_crit.wav",
	&"combat_block": "res://assets/audio/sfx/sfx_combat_block.wav",
	&"combat_heal": "res://assets/audio/sfx/sfx_combat_heal.wav",
	&"battle_victory": "res://assets/audio/sfx/sfx_battle_victory.wav",
	&"battle_defeat": "res://assets/audio/sfx/sfx_battle_defeat.wav",
	&"sword_slash": "res://assets/audio/sfx/sword_slash.wav",
	&"lightning_strike": "res://assets/audio/sfx/lightning_strike.wav",
	&"coin_burst": "res://assets/audio/sfx/coin_burst.wav",
	&"shop_buy": "res://assets/audio/sfx/shop_buy.wav",
	&"potion_gulp": "res://assets/audio/sfx/sfx_potion_gulp.wav",
	&"relic_chime": "res://assets/audio/sfx/sfx_relic_chime.wav",
	&"boss_roar": "res://assets/audio/sfx/sfx_boss_roar.wav",
	&"fever_ignite": "res://assets/audio/sfx/sfx_fever_ignite.wav",
	&"potion_cork": "res://assets/audio/sfx/sfx_potion_cork.wav",
	&"parchment_rustle": "res://assets/audio/sfx/sfx_parchment_rustle.wav",
	&"blade_draw": "res://assets/audio/sfx/sfx_blade_draw.wav",
	&"low_hp_heartbeat": "res://assets/audio/sfx/sfx_low_hp_heartbeat.wav",
}

@export var muted: bool = false
@export var pool_size: int = 4
@export var volume_db: float = -4.0

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var played_history: Array[StringName] = []


func _ready() -> void:
	_load_default_streams()
	_build_player_pool()


func _exit_tree() -> void:
	for player in _players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	_streams.clear()


func _load_default_streams() -> void:
	for cue_id in DEFAULT_CUE_PATHS.keys():
		var path: String = DEFAULT_CUE_PATHS[cue_id]
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStream
			if stream != null:
				_streams[cue_id] = stream


func _build_player_pool() -> void:
	for _i in range(maxi(1, pool_size)):
		var player := AudioStreamPlayer.new()
		player.volume_db = volume_db
		if AudioServer.get_bus_index(&"SFX") >= 0:
			player.bus = &"SFX"
		add_child(player)
		_players.append(player)


func register_cue(cue_id: StringName, stream: AudioStream) -> void:
	if stream != null:
		_streams[cue_id] = stream


func play_cue(cue_id: StringName, pitch_scale: float = 1.0) -> void:
	played_history.append(cue_id)
	if played_history.size() > 64:
		played_history.pop_front()
	cue_triggered.emit(cue_id)

	if muted or AudioServer.get_driver_name() == "Dummy" or _players.is_empty() or not _streams.has(cue_id):
		return

	var player := _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	player.stream = _streams[cue_id]
	player.pitch_scale = pitch_scale
	player.play()


func clear_history() -> void:
	played_history.clear()
