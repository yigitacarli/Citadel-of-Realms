class_name BattleScene
extends Node2D

const BASE_CAMERA_POS := Vector2(960.0, 540.0)

var _display_hp: float = 200.0
var _shake_strength: float = 0.0
var _shake_decay: float = 28.0
var _is_battle_over: bool = false
var _stage_id: int = 1
var _gold_earned: int = 0
var _kills: int = 0

@onready var castle: Castle = $Castle
@onready var archer: Archer = $Archer
@onready var entities: Node2D = $Entities
@onready var projectiles: Node2D = $Projectiles
@onready var wave_spawner: WaveSpawner = $WaveSpawner
@onready var camera: Camera2D = $Camera2D
@onready var hp_bar: ProgressBar = $HUD/TopBar/HpPanel/HpBar
@onready var hp_label: Label = $HUD/TopBar/HpPanel/HpLabel
@onready var wave_label: Label = $HUD/TopBar/WaveLabel
@onready var gold_label: Label = $HUD/TopBar/GoldLabel
@onready var result_screen: ResultScreen = $HUD/ResultScreen


func _ready() -> void:
	_stage_id = clampi(GameState.current_stage, 1, maxi(1, DataDB.get_stage_count()))
	castle.max_hp = GameState.get_wall_max_hp()
	castle.reset_hp()
	archer.arrow_damage = GameState.get_bow_damage()
	archer.fire_interval = GameState.get_fire_interval()
	archer.arrow_count = GameState.get_arrow_count()
	castle.damaged.connect(_on_castle_damaged)
	castle.destroyed.connect(_on_castle_destroyed)
	archer.projectiles_container = projectiles
	wave_spawner.entities_container = entities
	wave_spawner.wall_front_x = castle.wall_front_x
	wave_spawner.wave_started.connect(_on_wave_started)
	wave_spawner.enemy_spawned.connect(_on_enemy_spawned)
	wave_spawner.all_waves_cleared.connect(_on_all_waves_cleared)
	result_screen.restart_requested.connect(_on_restart_requested)
	result_screen.next_stage_requested.connect(_on_next_stage_requested)
	result_screen.stage_select_requested.connect(_on_stage_select_requested)
	_display_hp = float(castle.max_hp)
	hp_bar.max_value = float(castle.max_hp)
	hp_bar.value = _display_hp
	_update_hp_text()
	_update_gold_text()
	wave_spawner.start_stage(_stage_id)


func _process(delta: float) -> void:
	var target_hp: float = float(castle.current_hp)
	if not is_equal_approx(_display_hp, target_hp):
		_display_hp = move_toward(_display_hp, target_hp, maxf(60.0, absf(target_hp - _display_hp) * 6.0) * delta)
		hp_bar.value = _display_hp

	if _shake_strength > 0.1:
		_shake_strength = maxf(0.0, _shake_strength - _shake_decay * delta)
		camera.offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
	else:
		camera.offset = Vector2.ZERO


func trigger_shake(strength: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)


func set_wave_text(text: String) -> void:
	if wave_label != null:
		wave_label.text = text


func _update_hp_text() -> void:
	hp_label.text = "Kale Canı: %d / %d" % [castle.current_hp, castle.max_hp]


func _update_gold_text() -> void:
	gold_label.text = "Altın: %d" % _gold_earned


func _compute_stars() -> int:
	var ratio: float = castle.get_hp_ratio()
	if ratio >= 0.8:
		return 3
	if ratio >= 0.4:
		return 2
	return 1


func _on_castle_damaged(_current_hp: int, _max_hp: int, is_heavy: bool) -> void:
	_update_hp_text()
	trigger_shake(14.0 if is_heavy else 6.0)


func _on_castle_destroyed() -> void:
	if _is_battle_over:
		return
	_is_battle_over = true
	archer.set_firing_enabled(false)
	wave_spawner.stop()
	_update_hp_text()
	set_wave_text("Yenilgi — Kale Yıkıldı!")
	if _gold_earned > 0:
		GameState.add_currencies(_gold_earned, 0)
		SaveManager.save_game()
	result_screen.show_result(false, 0, _kills, _gold_earned)


func _on_wave_started(wave_index: int, total_waves: int) -> void:
	set_wave_text("Bölüm %d • Dalga %d / %d" % [_stage_id, wave_index, total_waves])


func _on_enemy_spawned(enemy: EnemyBase) -> void:
	enemy.attacked_wall.connect(castle.take_damage)
	enemy.died.connect(_on_enemy_died)


func _on_enemy_died(_enemy: EnemyBase, gold: int) -> void:
	_kills += 1
	_gold_earned += gold
	_update_gold_text()


func _on_all_waves_cleared() -> void:
	if _is_battle_over:
		return
	_is_battle_over = true
	archer.set_firing_enabled(false)
	var stage: Dictionary = DataDB.get_stage(_stage_id)
	var reward: Dictionary = stage.get("reward", {})
	var bonus_gold: int = int(reward.get("gold", 0))
	var bonus_gems: int = int(reward.get("gems", 0))
	_gold_earned += bonus_gold
	var stars: int = _compute_stars()
	GameState.record_stage_victory(_stage_id, stars, _gold_earned, bonus_gems)
	SaveManager.save_game()
	_update_gold_text()
	set_wave_text("Zafer! Bölüm %d Tamamlandı" % _stage_id)
	var has_next: bool = _stage_id < DataDB.get_stage_count()
	result_screen.show_result(true, stars, _kills, _gold_earned, has_next)


func _on_restart_requested() -> void:
	get_tree().reload_current_scene()


func _on_next_stage_requested() -> void:
	GameState.current_stage = mini(_stage_id + 1, DataDB.get_stage_count())
	SaveManager.save_game()
	get_tree().reload_current_scene()


func _on_stage_select_requested() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/stage_select.tscn")
