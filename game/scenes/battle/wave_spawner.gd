class_name WaveSpawner
extends Node

const EndlessWaveGen = preload("res://scripts/endless_wave_generator.gd")

signal wave_started(wave_index: int, total_waves: int)
signal wave_cleared(completed_wave: int, total_waves: int)
signal wave_progress_changed(overall_ratio: float)
signal enemy_spawned(enemy: EnemyBase)
signal boss_spawned(boss_name: String)
signal siege_engine_destroyed(enemy: EnemyBase)
signal all_waves_cleared

const SPAWN_X: float = 2010.0
const GROUND_Y_MIN: float = 155.0
const GROUND_Y_MAX: float = 930.0
const FLYER_Y_MIN: float = 165.0
const FLYER_Y_MAX: float = 900.0

var entities_container: Node2D = null
var wall_front_x: float = 260.0

var _waves: Array = []
var _boss_id: String = ""
var _escort_boss_id: String = ""
var _escort_boss_hp_scale: float = 0.55
var _hp_mult: float = 1.0
var _boss_hp_mult: float = 1.0
var _atk_mult: float = 1.0
var _def_bonus: int = 0
var _max_alive: int = 45
var _cycle_rules: Array = []
var _is_siege: bool = false
var _is_big_boss: bool = false
var _boss_cfg: Dictionary = {}
var _current_wave: int = -1
var _spawn_queue: Array[Dictionary] = []
var _wave_clock: float = 0.0
var _breather_timer: float = 0.0
var _alive_count: int = 0
var _wave_total_enemies: int = 0
var _wave_defeated_enemies: int = 0
var _running: bool = false
var _intermission_paused: bool = false
var _scene_cache: Dictionary = {}
var _stage_generation: int = 0
var _formation_enemy_map: Dictionary = {}
var _endless_mode: bool = false


func start_stage(stage_id: int) -> void:
	_stage_generation += 1
	_endless_mode = false
	var stage: Dictionary = DataDB.get_stage(stage_id)
	if stage.is_empty():
		return
	_waves = stage.get("waves", [])
	var realm: Dictionary = DataDB.get_realm_for_stage(stage_id)
	_formation_enemy_map = realm.get("formation_enemy_map", {})
	var raw_boss: Variant = stage.get("boss", null)
	_boss_id = str(raw_boss) if raw_boss != null else ""
	var raw_escort: Variant = stage.get("escort_boss", null)
	_escort_boss_id = str(raw_escort) if raw_escort != null else ""
	_escort_boss_hp_scale = clampf(float(stage.get("escort_boss_hp_scale", 0.55)), 0.35, 1.0)
	_hp_mult = float(stage.get("hp_mult", 1.0))
	_boss_hp_mult = float(stage.get("boss_hp_mult", _hp_mult))
	_atk_mult = float(stage.get("atk_mult", 1.0))
	_def_bonus = int(stage.get("def_bonus", 0))
	_max_alive = maxi(10, int(stage.get("max_alive_enemies", 45)))
	_cycle_rules = (stage.get("cycle_rules", []) as Array).duplicate()
	_is_siege = bool(stage.get("is_siege", false))
	_is_big_boss = bool(stage.get("is_big_boss", false))
	_boss_cfg = (stage.get("boss_config", {}) as Dictionary).duplicate(true)
	_current_wave = -1
	_alive_count = 0
	_spawn_queue.clear()
	_breather_timer = 0.0
	_intermission_paused = false
	_running = true
	_begin_next_wave()


func start_endless() -> void:
	_stage_generation += 1
	_endless_mode = true
	_waves = []
	_formation_enemy_map = {}
	_boss_id = ""
	_escort_boss_id = ""
	_hp_mult = 1.0
	_atk_mult = 1.0
	_def_bonus = 0
	_current_wave = 0
	_alive_count = 0
	_spawn_queue.clear()
	_breather_timer = 0.0
	_intermission_paused = false
	_running = true
	_begin_next_wave()


func stop() -> void:
	_running = false
	_intermission_paused = false
	_breather_timer = 0.0
	_spawn_queue.clear()


func get_stage_progress_ratio() -> float:
	var in_wave: float = clampf(float(_wave_defeated_enemies) / float(maxi(1, _wave_total_enemies)), 0.0, 1.0)
	if _endless_mode:
		var slot_idx: int = maxi(0, _current_wave - 1) % 5
		return clampf((float(slot_idx) + in_wave) / 5.0, 0.0, 1.0)
	var total_w: float = float(maxi(1, _waves.size()))
	return clampf((float(maxi(0, _current_wave)) + in_wave) / total_w, 0.0, 1.0)


func set_intermission_paused(paused: bool) -> void:
	_intermission_paused = paused


func _process(delta: float) -> void:
	if not _running or _intermission_paused:
		return

	if _breather_timer > 0.0:
		_breather_timer -= delta
		if _breather_timer <= 0.0:
			_begin_next_wave()
		return

	_wave_clock += delta
	while not _spawn_queue.is_empty() and float(_spawn_queue[0]["time"]) <= _wave_clock:
		if _alive_count >= _max_alive and not bool(_spawn_queue[0].get("is_boss", false)):
			break
		var entry: Dictionary = _spawn_queue.pop_front()
		var forced_y: float = float(entry.get("y", -1.0))
		var off_x: float = float(entry.get("offset_x", 0.0))
		var is_elite: bool = bool(entry.get("elite", false))
		var affix: String = str(entry.get("affix", ""))
		var is_siege_eng: bool = bool(entry.get("is_siege_engine", false))
		var hp_scale: float = float(entry.get("hp_scale", 1.0))
		var siege_reward: String = str(entry.get("siege_reward", "gems"))
		var is_escort: bool = bool(entry.get("is_escort_boss", false))
		var arch: String = str(entry.get("archetype", ""))
		_spawn_enemy(str(entry["enemy"]), bool(entry.get("is_boss", false)), forced_y, off_x, is_elite, affix, hp_scale, is_siege_eng, siege_reward, is_escort, arch)

	if _spawn_queue.is_empty() and _alive_count <= 0:
		if _endless_mode:
			_breather_timer = CombatFeel.WAVE_BREATHER_S
			wave_cleared.emit(_current_wave, 0)
		elif _current_wave + 1 >= _waves.size():
			_running = false
			all_waves_cleared.emit()
		else:
			_breather_timer = CombatFeel.WAVE_BREATHER_S
			wave_cleared.emit(_current_wave + 1, _waves.size())


func _begin_next_wave() -> void:
	_current_wave += 1
	var wave_data: Dictionary = {}
	var total_waves_out: int = _waves.size()
	var wave_num_out: int = _current_wave + 1
	if _endless_mode:
		wave_data = EndlessWaveGen.build_wave(_current_wave, DataDB.get_all_realms())
		_hp_mult = float(wave_data.get("hp_mult", 1.0))
		_atk_mult = float(wave_data.get("atk_mult", 1.0))
		_def_bonus = int(wave_data.get("def_bonus", 0))
		_formation_enemy_map = wave_data.get("formation_enemy_map", {}) as Dictionary
		_boss_id = str(wave_data.get("boss", ""))
		total_waves_out = 0
		wave_num_out = _current_wave
	else:
		if _current_wave >= _waves.size():
			_running = false
			all_waves_cleared.emit()
			return
		wave_data = _waves[_current_wave]

	_wave_clock = 0.0
	_spawn_queue.clear()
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

	var timed_spawns: Array = wave_data.get("timed_spawns", [])
	for t_entry in timed_spawns:
		if t_entry is Dictionary:
			_spawn_queue.append((t_entry as Dictionary).duplicate())

	var formations: Array = wave_data.get("formations", [])
	for f_entry in formations:
		if not (f_entry is Dictionary):
			continue
		var fdef: Dictionary = DataDB.get_formation(str(f_entry.get("id", "")))
		if fdef.is_empty():
			continue
		var f_start: float = float(f_entry.get("start", 2.0))
		for unit in (fdef.get("units", []) as Array):
			if unit is Dictionary:
				var formation_enemy: String = str(unit.get("enemy", "grunt"))
				_spawn_queue.append({
					"enemy": str(_formation_enemy_map.get(formation_enemy, formation_enemy)),
					"time": f_start + float(unit.get("delay", 0.0)),
					"y": float(unit.get("y", -1.0)),
				})

	var spawn_boss_now: bool = (not _boss_id.is_empty()) and (_endless_mode or _current_wave == _waves.size() - 1)
	if spawn_boss_now:
		_spawn_queue.append({
			"enemy": _boss_id,
			"time": 2.2,
			"is_boss": true,
		})
		if not _endless_mode and not _escort_boss_id.is_empty():
			_spawn_queue.append({
				"enemy": _escort_boss_id,
				"time": 4.6,
				"y": 330.0,
				"is_boss": true,
				"is_escort_boss": true,
				"hp_scale": _escort_boss_hp_scale,
			})
	if _is_siege and not _endless_mode and _current_wave == _waves.size() - 1:
		var siege_ranged: String = str(_formation_enemy_map.get("ranged", "ranged"))
		for sy in [250.0, 830.0]:
			_spawn_queue.append({
				"enemy": siege_ranged,
				"time": 1.4,
				"y": sy,
				"is_siege_engine": true,
				"siege_reward": "gems",
			})

	_spawn_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["time"]) < float(b["time"])
	)
	_wave_total_enemies = maxi(1, _spawn_queue.size())
	_wave_defeated_enemies = 0
	wave_started.emit(wave_num_out, total_waves_out)
	wave_progress_changed.emit(get_stage_progress_ratio())


func spawn_boss_adds(unit_token: String, count: int) -> void:
	if not _running or entities_container == null:
		return
	var resolved: String = str(_formation_enemy_map.get(unit_token, unit_token))
	for i in range(maxi(1, count)):
		if _alive_count >= _max_alive:
			break
		var y: float = lerpf(260.0, 820.0, float(i) / float(maxi(1, count - 1))) if count > 1 else 540.0
		if _spawn_enemy(resolved, false, y, float(i) * 40.0) != null:
			_wave_total_enemies += 1
	wave_progress_changed.emit(get_stage_progress_ratio())


func _spawn_enemy(enemy_id: String, is_boss: bool = false, forced_y: float = -1.0, offset_x: float = 0.0, is_elite: bool = false, affix: String = "", mini_scale: float = 1.0, is_siege_engine: bool = false, siege_reward: String = "gems", is_escort_boss: bool = false, archetype: String = "") -> EnemyBase:
	if entities_container == null:
		return null
	var data: Dictionary = DataDB.get_enemy(enemy_id)
	if data.is_empty():
		return null
	var mult_hp: float = _boss_hp_mult if is_boss else _hp_mult
	if is_siege_engine:
		mult_hp *= 2.4
		data["range"] = 1080.0
		data["ranged"] = true
		data["is_heavy"] = true
	data["hp"] = maxi(10, int(round(float(data.get("hp", 30)) * mult_hp * mini_scale)))
	data["atk"] = maxi(2, int(round(float(data.get("atk", 6)) * _atk_mult * mini_scale * (1.35 if is_siege_engine else 1.0))))
	if _def_bonus > 0 and (int(data.get("def", 0)) > 0 or is_boss or is_siege_engine):
		data["def"] = int(data.get("def", 0)) + _def_bonus

	var scene_path: String = str(data.get("scene", "res://scenes/enemies/enemy_base.tscn"))
	var packed: PackedScene = _get_cached_scene(scene_path)
	if packed == null:
		return null

	var enemy: EnemyBase = packed.instantiate() as EnemyBase
	var is_flying: bool = bool(data.get("flying", false))
	var spawn_y: float = forced_y if forced_y > 0.0 else (760.0 if is_boss else (randf_range(FLYER_Y_MIN, FLYER_Y_MAX) if is_flying else randf_range(GROUND_Y_MIN, GROUND_Y_MAX)))
	enemy.position = Vector2(SPAWN_X + offset_x, spawn_y)
	if is_escort_boss:
		enemy.scale *= 0.86
		enemy.set_meta("is_escort_boss", true)
	elif mini_scale < 0.99:
		enemy.scale *= 0.72
	elif is_siege_engine:
		enemy.scale *= 1.32
	entities_container.add_child(enemy)
	enemy.setup_from_dict(data, wall_front_x)
	if is_siege_engine:
		enemy.set_meta("is_siege_engine", true)
		enemy.set_meta("siege_reward", siege_reward)
		var lbl := Label.new()
		lbl.name = "SiegeBadge"
		lbl.text = "⚙ MANCINIK"
		lbl.position = Vector2(-64.0, -138.0)
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.30))
		lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.01, 0.96))
		lbl.add_theme_constant_override("outline_size", 4)
		enemy.add_child(lbl)
	elif is_elite and not is_boss:
		enemy.apply_elite(affix)
	var eff_arch: String = archetype if not archetype.is_empty() else str(data.get("archetype", ""))
	if not eff_arch.is_empty() and not is_boss and not is_siege_engine:
		var arch_node := EnemyArchetype.new()
		enemy.add_child(arch_node)
		arch_node.attach(enemy, eff_arch)
	if not _endless_mode and not _cycle_rules.is_empty():
		var uses_standard_attack: bool = not is_boss and not is_siege_engine and eff_arch != "seed_turret"
		CycleRules.apply_on_enemy_spawn(enemy, _cycle_rules, uses_standard_attack)
	_alive_count += 1
	enemy.died.connect(_on_enemy_died)
	enemy_spawned.emit(enemy)
	if is_boss:
		boss_spawned.emit(str(data.get("name", "BOSS")))
	return enemy


func _get_cached_scene(path: String) -> PackedScene:
	if not _scene_cache.has(path):
		_scene_cache[path] = load(path)
	return _scene_cache[path] as PackedScene


func _on_enemy_died(enemy: EnemyBase, _gold: int) -> void:
	var generation: int = _stage_generation
	if enemy != null and bool(enemy.get_meta("is_siege_engine", false)):
		siege_engine_destroyed.emit(enemy)
	if enemy != null and enemy.is_elite and enemy.elite_affix == "splitter" and _running:
		# Arrow hits can kill during a physics query. Spawn the copies on the next wave tick.
		for dy in [36.0, -36.0]:
			_spawn_queue.push_front({
				"enemy": enemy.enemy_id,
				"time": _wave_clock,
				"y": clampf(enemy.position.y + dy, 170.0, 910.0),
				"offset_x": enemy.position.x + 24.0 - SPAWN_X,
				"hp_scale": 0.45,
			})
			_wave_total_enemies += 1
	_wave_defeated_enemies += 1
	wave_progress_changed.emit(get_stage_progress_ratio())
	if enemy != null and enemy.has_sprite_animation():
		await get_tree().create_timer(0.8).timeout
	if generation == _stage_generation and _running:
		_alive_count = maxi(0, _alive_count - 1)
