extends Node

const POOL_SIZE: int = 8
const SFX_DIR := "res://assets/audio/"

var sfx_enabled: bool = true
var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _next_idx: int = 0


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_preload_all()


func _preload_all() -> void:
	var names: Array[String] = [
		"bow_shot",
		"hit",
		"wall_hit",
		"lightning",
		"fire_rain",
		"victory",
		"defeat",
		"ui_click",
	]
	for n in names:
		var path: String = SFX_DIR + n + ".wav"
		if ResourceLoader.exists(path):
			_streams[n] = load(path)


func play_sfx(sfx_name: String, volume_db: float = -4.0, pitch_jitter: float = 0.06) -> void:
	if not sfx_enabled or not _streams.has(sfx_name):
		return
	var player: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % POOL_SIZE
	player.stream = _streams[sfx_name] as AudioStream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play()
