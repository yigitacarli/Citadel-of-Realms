extends Node

const POOL_SIZE: int = 12
const SFX_DIR := "res://assets/audio/"

var sfx_enabled: bool = true
var music_enabled: bool = true

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _last_played_ms: Dictionary = {}
var _next_idx: int = 0
var _music_player: AudioStreamPlayer = null
var _current_music: String = ""


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -14.0
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	_preload_all()


func _preload_all() -> void:
	var names: Array[String] = [
		"bow_shot",
		"hit",
		"crit_hit",
		"wall_hit",
		"turret_shot",
		"lightning",
		"fire_rain",
		"frost_nova",
		"wind_blade",
		"earth_quake",
		"chain_tempest",
		"meteor_storm",
		"void_rift",
		"boss_warn",
		"boss_interrupt",
		"victory",
		"defeat",
		"ui_click",
		"music_menu",
		"music_battle",
	]
	for n in names:
		for ext in [".ogg", ".mp3", ".wav"]:
			var path: String = SFX_DIR + n + ext
			if ResourceLoader.exists(path):
				_streams[n] = load(path)
				break


func play_sfx(sfx_name: String, volume_db: float = -4.0, pitch_jitter: float = 0.06) -> void:
	if not sfx_enabled or not _streams.has(sfx_name):
		return
	var now_ms: int = Time.get_ticks_msec()
	var min_gap_ms: int = 45 if sfx_name in ["hit", "bow_shot", "turret_shot"] else 25
	if now_ms - int(_last_played_ms.get(sfx_name, -9999)) < min_gap_ms:
		return
	_last_played_ms[sfx_name] = now_ms
	var player: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % POOL_SIZE
	player.stream = _streams[sfx_name] as AudioStream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play()


func play_music(track_name: String, volume_db: float = -14.0) -> void:
	if not _streams.has(track_name):
		return
	if _current_music == track_name and _music_player.playing:
		_music_player.volume_db = volume_db
		return
	_current_music = track_name
	_music_player.stream = _streams[track_name] as AudioStream
	_music_player.volume_db = volume_db
	if music_enabled:
		_music_player.play()


func stop_music() -> void:
	_current_music = ""
	if _music_player != null:
		_music_player.stop()


func set_audio_enabled(enabled: bool) -> void:
	set_sfx_enabled(enabled)
	set_music_enabled(enabled)


func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled


func set_music_enabled(enabled: bool) -> void:
	music_enabled = enabled
	if not music_enabled and _music_player != null:
		_music_player.stop()
	elif music_enabled and not _current_music.is_empty() and _music_player != null and not _music_player.playing:
		_music_player.play()


func _on_music_finished() -> void:
	if music_enabled and not _current_music.is_empty() and _music_player != null:
		_music_player.play()
