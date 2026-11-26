class_name Archer
extends Node2D

const ARROW_SCENE: PackedScene = preload("res://scenes/projectiles/arrow.tscn")
const MIN_AIM_ANGLE_DEG: float = -65.0
const MAX_AIM_ANGLE_DEG: float = 65.0
const MULTISHOT_SPREAD_DEG: float = 3.0

@export var fire_interval: float = 0.26
@export var arrow_damage: int = 12
@export var arrow_speed: float = 1350.0
@export var arrow_knockback: float = 18.0
@export var arrow_count: int = 1
@export var crit_chance: float = 0.05

var projectiles_container: Node2D = null
var firing_enabled: bool = true

var _is_holding: bool = false
var _pending_tap_shot: bool = false
var _active_touch_index: int = -1
var _target_angle: float = 0.0
var _current_angle: float = 0.0
var _cooldown: float = 0.0
var _recoil: float = 0.0

@onready var _bow_pivot: Node2D = $BowPivot
@onready var _muzzle: Marker2D = $BowPivot/Muzzle


func _unhandled_input(event: InputEvent) -> void:
	if not firing_enabled:
		_is_holding = false
		_pending_tap_shot = false
		_active_touch_index = -1
		return

	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			_is_holding = true
			_pending_tap_shot = true
			_active_touch_index = touch.index
			_update_aim_from_screen_pos(touch.position)
		elif touch.index == _active_touch_index:
			_is_holding = false
			_active_touch_index = -1
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if _is_holding and drag.index == _active_touch_index:
			_update_aim_from_screen_pos(drag.position)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_is_holding = mb.pressed
			if mb.pressed:
				_pending_tap_shot = true
				_update_aim_from_screen_pos(mb.position)
	elif event is InputEventMouseMotion:
		if _is_holding:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			_update_aim_from_screen_pos(mm.position)


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)

	if _recoil > 0.0:
		_recoil = maxf(0.0, _recoil - 75.0 * delta)
		_bow_pivot.position.x = -_recoil

	if not firing_enabled:
		return

	if not _is_holding and not _pending_tap_shot:
		return

	var snap_t: float = minf(1.0, delta / 0.035)
	_current_angle = lerp_angle(_current_angle, _target_angle, snap_t)
	_bow_pivot.rotation = _current_angle

	if absf(angle_difference(_current_angle, _target_angle)) < deg_to_rad(8.0) and _cooldown <= 0.0:
		_current_angle = _target_angle
		_bow_pivot.rotation = _current_angle
		_fire_volley()
		_cooldown = fire_interval
		_pending_tap_shot = false


func set_firing_enabled(enabled: bool) -> void:
	firing_enabled = enabled
	if not enabled:
		_is_holding = false
		_pending_tap_shot = false
		_active_touch_index = -1


func _update_aim_from_screen_pos(screen_pos: Vector2) -> void:
	var world_pos: Vector2 = get_canvas_transform().affine_inverse() * screen_pos
	var dir: Vector2 = world_pos - _bow_pivot.global_position
	if dir.x < 16.0:
		dir.x = 16.0
	var raw_angle: float = dir.angle()
	_target_angle = clampf(raw_angle, deg_to_rad(MIN_AIM_ANGLE_DEG), deg_to_rad(MAX_AIM_ANGLE_DEG))


func _fire_volley() -> void:
	var parent_node: Node = projectiles_container if projectiles_container != null else get_tree().current_scene
	if parent_node == null:
		return

	var count: int = clampi(arrow_count, 1, 5)
	var half_span: float = (float(count - 1) * 0.5) * deg_to_rad(MULTISHOT_SPREAD_DEG)
	for i in range(count):
		var offset: float = float(i) * deg_to_rad(MULTISHOT_SPREAD_DEG) - half_span
		var arrow: Arrow = ARROW_SCENE.instantiate() as Arrow
		parent_node.add_child(arrow)
		var is_crit: bool = randf() < crit_chance
		arrow.setup(_muzzle.global_position, _current_angle + offset, arrow_damage, arrow_speed, arrow_knockback, is_crit)

	_recoil = 10.0
	_bow_pivot.position.x = -_recoil
	AudioManager.play_sfx("bow_shot", -6.0, 0.08)
