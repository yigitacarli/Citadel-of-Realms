class_name BattleScene
extends Node2D

const BASE_CAMERA_POS := Vector2(960.0, 540.0)

var _display_hp: float = 200.0
var _shake_strength: float = 0.0
var _shake_decay: float = 28.0
var _is_battle_over: bool = false

@onready var castle: Castle = $Castle
@onready var archer: Archer = $Archer
@onready var entities: Node2D = $Entities
@onready var projectiles: Node2D = $Projectiles
@onready var camera: Camera2D = $Camera2D
@onready var hp_bar: ProgressBar = $HUD/TopBar/HpPanel/HpBar
@onready var hp_label: Label = $HUD/TopBar/HpPanel/HpLabel
@onready var wave_label: Label = $HUD/TopBar/WaveLabel


func _ready() -> void:
	castle.damaged.connect(_on_castle_damaged)
	castle.destroyed.connect(_on_castle_destroyed)
	archer.projectiles_container = projectiles
	_display_hp = float(castle.max_hp)
	hp_bar.max_value = float(castle.max_hp)
	hp_bar.value = _display_hp
	_update_hp_text()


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


func _on_castle_damaged(_current_hp: int, _max_hp: int, is_heavy: bool) -> void:
	_update_hp_text()
	trigger_shake(14.0 if is_heavy else 6.0)


func _on_castle_destroyed() -> void:
	_is_battle_over = true
	archer.set_firing_enabled(false)
	_update_hp_text()
	set_wave_text("Kale Yıkıldı!")
