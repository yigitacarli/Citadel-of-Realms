class_name WaveSpawner
extends Node

signal wave_started(wave_index: int, total_waves: int)
signal enemy_spawned(enemy: EnemyBase)
signal boss_spawned(boss_name: String)
signal all_waves_cleared

const SPAWN_X: float = 2010.0
const GROUND_Y_MIN: float = 155.0
const GROUND_Y_MAX: float = 930.0
const FLYER_Y_MIN: float = 165.0
const FLYER_Y_MAX: float = 900.0
const WAVE_BREATHER_SEC: float = 1.6

var entities_container: Node2D = null
var wall_front_x: float = 260.0

var _waves: Array = []
var _boss_id: String = ""
var _hp_mult: float = 1.0
var _atk_mult: float = 1.0
var _current_wave: int = -1
var _spawn_queue: Array[Dictionary] = []
var _wave_clock: float = 0.0
var _breather_timer: float = 0.0
var _alive_count: int = 0
var _running: bool = false
var _scene_cache: Dictionary = {}


func start_stage(stage_id: int) -> void:
	var stage: Dictionary = DataDB.get_stage(stage_id)
	if stage.is_empty():
		return
	_waves = stage.get("waves", [])
	var raw_boss: Variant = stage.get("boss", null)
	_boss_id = str(raw_boss) if raw_boss != null else ""
	_hp_mult = float(stage.get("hp_mult", 1.0))
	_atk_mult = float(stage.get("atk_mult", 1.0))
	_current_wave = -1
	_alive_count = 0
	_spawn_queue.clear()
	_breather_timer = 0.0
	_running = true
	_begin_next_wave()


func stop() -> void:
	_running = false


func _process(delta: float) -> void:
	if not _running:
		return

	if _breather_timer > 0.0:
		_breather_timer -= delta
		if _breather_timer <= 0.0:
			_begin_next_wave()
		return

	_wave_clock += delta
	while not _spawn_queue.is_empty() and float(_spawn_queue[0]["time"]) <= _wave_clock:
		var entry: Dictionary = _spawn_queue.pop_front()
		_spawn_enemy(str(entry["enemy"]), bool(entry.get("is_boss", false)))

	if _spawn_queue.is_empty() and _alive_count <= 0:
		if _current_wave + 1 >= _waves.size():
			_running = false
			all_waves_cleared.emit()
		else:
			_breather_timer = WAVE_BREATHER_SEC


func _begin_next_wave() -> void:
	_current_wave += 1
	if _current_wave >= _waves.size():
		_running = false
		all_waves_cleared.emit()
		return

	_wave_clock = 0.0
	_spawn_queue.clear()
	var wave_data: Dictionary = _waves[_current_wave]
	var spawns: Array = wave_data.get("spawns", [])
	for group in spawns:
		if not (group is Dictionary):
			continue
		var enemy_id: String = str(group.get("enemy", "grunt"))
		var count: int = int(group.get("count", 1))
		var start_t: float = float(group.get("start", 0.5))
		var interval: float = float(group.get("interval", 1.0))
		for i in range(count):
			_spawn_queue.append({
				"enemy": enemy_id,
				"time": start_t + float(i) * interval,
			})

	if _current_wave == _waves.size() - 1 and not _boss_id.is_empty():
		_spawn_queue.append({
			"enemy": _boss_id,
			"time": 2.2,
			"is_boss": true,
		})

	_spawn_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["time"]) < float(b["time"])
	)
	wave_started.emit(_current_wave + 1, _waves.size())


func _spawn_enemy(enemy_id: String, is_boss: bool = false) -> void:
	if entities_container == null:
		return
	var data: Dictionary = DataDB.get_enemy(enemy_id)
	if data.is_empty():
		return
	data["hp"] = maxi(10, int(round(float(data.get("hp", 30)) * _hp_mult)))
	data["atk"] = maxi(2, int(round(float(data.get("atk", 6)) * _atk_mult)))

	var scene_path: String = str(data.get("scene", "res://scenes/enemies/enemy_base.tscn"))
	var packed: PackedScene = _get_cached_scene(scene_path)
	if packed == null:
		return

	var enemy: EnemyBase = packed.instantiate() as EnemyBase
	var is_flying: bool = bool(data.get("flying", false))
	var spawn_y: float = 760.0 if is_boss else (randf_range(FLYER_Y_MIN, FLYER_Y_MAX) if is_flying else randf_range(GROUND_Y_MIN, GROUND_Y_MAX))
	enemy.position = Vector2(SPAWN_X, spawn_y)
	entities_container.add_child(enemy)
	enemy.setup_from_dict(data, wall_front_x)
	_alive_count += 1
	enemy.died.connect(_on_enemy_died)
	enemy_spawned.emit(enemy)
	if is_boss:
		boss_spawned.emit(str(data.get("name", "BOSS")))


func _get_cached_scene(path: String) -> PackedScene:
	if not _scene_cache.has(path):
		_scene_cache[path] = load(path)
	return _scene_cache[path] as PackedScene


func _on_enemy_died(_enemy: EnemyBase, _gold: int) -> void:
	_alive_count = maxi(0, _alive_count - 1)
