extends Node

const POOL_SIZE: int = 12
const SFX_DIR := "res://assets/audio/"

var sfx_enabled: bool = true
var music_enabled: bool = true
var sfx_volume: float = 1.0
var music_volume: float = 1.0

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _last_played_ms: Dictionary = {}
var _next_idx: int = 0
var _music_player: AudioStreamPlayer = null
var _current_music: String = ""
var _base_music_db: float = -14.0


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
		"boss_roar",
		"shield_clang",
		"catapult_launch",
		"combo_chime",
		"wave_horn",
		"card_reroll",
		"victory",
		"defeat",
		"ui_click",
		"music_menu",
		"music_battle",
		"music_boss",
	]
	for n in names:
		for ext in [".ogg", ".mp3", ".wav"]:
			var path: String = SFX_DIR + n + ext
			if ResourceLoader.exists(path):
				_streams[n] = load(path)
				break


func has_track(track_name: String) -> bool:
	return _streams.has(track_name)


func play_sfx(sfx_name: String, volume_db: float = -4.0, pitch_jitter: float = 0.06) -> void:
	if not sfx_enabled or sfx_volume <= 0.01 or not _streams.has(sfx_name):
		return
	var now_ms: int = Time.get_ticks_msec()
	var min_gap_ms: int = 45 if sfx_name in ["hit", "bow_shot", "turret_shot"] else 25
	if now_ms - int(_last_played_ms.get(sfx_name, -9999)) < min_gap_ms:
		return
	_last_played_ms[sfx_name] = now_ms
	var player: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % POOL_SIZE
	player.stream = _streams[sfx_name] as AudioStream
	player.volume_db = volume_db + linear_to_db(clampf(sfx_volume, 0.01, 1.0))
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play()


func play_music(track_name: String, volume_db: float = -14.0) -> void:
	if not _streams.has(track_name):
		return
	_base_music_db = volume_db
	var eff_db: float = _effective_music_db()
	if _current_music == track_name and _music_player.playing:
		_music_player.volume_db = eff_db
		return
	_current_music = track_name
	_music_player.stream = _streams[track_name] as AudioStream
	_music_player.volume_db = eff_db
	if music_enabled and music_volume > 0.01:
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
	if (not music_enabled or music_volume <= 0.01) and _music_player != null:
		_music_player.stop()
	elif music_enabled and music_volume > 0.01 and not _current_music.is_empty() and _music_player != null and not _music_player.playing:
		_music_player.volume_db = _effective_music_db()
		_music_player.play()


func set_music_volume(val: float) -> void:
	music_volume = clampf(val, 0.0, 1.0)
	if _music_player == null:
		return
	if music_volume <= 0.01:
		_music_player.stop()
	else:
		_music_player.volume_db = _effective_music_db()
		if music_enabled and not _current_music.is_empty() and not _music_player.playing:
			_music_player.play()


func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)


func apply_settings(cfg: Dictionary) -> void:
	set_sfx_enabled(bool(cfg.get("sfx_enabled", true)))
	set_sfx_volume(float(cfg.get("sfx_volume", 1.0)))
	set_music_volume(float(cfg.get("music_volume", 1.0)))
	set_music_enabled(bool(cfg.get("music_enabled", true)))


func _effective_music_db() -> float:
	return _base_music_db + linear_to_db(clampf(music_volume, 0.01, 1.0))


func _on_music_finished() -> void:
	if music_enabled and not _current_music.is_empty() and _music_player != null:
		_music_player.play()
