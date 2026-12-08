class_name Archer
extends Node2D

signal crit_landed

const ARROW_SCENE: PackedScene = preload("res://scenes/projectiles/arrow.tscn")
const MIN_AIM_ANGLE_DEG: float = -65.0
const MAX_AIM_ANGLE_DEG: float = 65.0

@export var fire_interval: float = 0.57
@export var arrow_damage: int = 12
@export var arrow_speed: float = 2250.0
@export var arrow_knockback: float = 8.0
@export var arrow_count: int = 1
@export var crit_chance: float = 0.05

var multishot_scale: float = 1.0
var crit_mult: float = Combat.CRIT_MULT
var weapon_id: String = "hunter_bow"
var weapon_element: String = "none"
var weapon_special: String = "steady_aim"
var weapon_tier: int = 1
var armor_pierce: float = 0.0
var bonus_chill_ratio: float = 0.0
var bonus_crit_burn_ratio: float = 0.0
var bonus_boss_slayer_pct: float = 0.0
var bonus_crit_chain_ratio: float = 0.0
var _bolt_texture: Texture2D = null

var projectiles_container: Node2D = null
var entities_container: Node2D = null
var firing_enabled: bool = true

var _is_holding: bool = false
var _pending_tap_shot: bool = false
var _active_touch_index: int = -1
var _target_angle: float = 0.0
var _current_angle: float = 0.0
var _cooldown: float = 0.0
var _recoil: float = 0.0
var _hold_time: float = 0.0
var _shot_counter: int = 0
var _nocked_bolt: Polygon2D = null

@onready var _bow_pivot: Node2D = $BowPivot
@onready var _muzzle: Marker2D = $BowPivot/Muzzle


func _ready() -> void:
	_nocked_bolt = Polygon2D.new()
	_nocked_bolt.name = "NockedBoltCue"
	_nocked_bolt.polygon = PackedVector2Array([
		Vector2(-24.0, -2.5),
		Vector2(6.0, -2.5),
		Vector2(14.0, 0.0),
		Vector2(6.0, 2.5),
		Vector2(-24.0, 2.5),
	])
	_nocked_bolt.color = Color(1.0, 0.90, 0.56, 0.92)
	_muzzle.add_child(_nocked_bolt)


func configure_from_loadout(bow_cfg: Dictionary) -> void:
	weapon_id = str(bow_cfg.get("weapon_id", "hunter_bow"))
	arrow_damage = maxi(1, int(bow_cfg.get("damage", arrow_damage)))
	fire_interval = clampf(float(bow_cfg.get("fire_interval", fire_interval)), 0.055, 1.0)
	arrow_speed = float(bow_cfg.get("arrow_speed", arrow_speed))
	arrow_count = clampi(int(bow_cfg.get("arrow_count", arrow_count)), 1, 5)
	multishot_scale = float(bow_cfg.get("multishot_scale", BattleLoadout.get_multishot_scale(arrow_count)))
	crit_chance = clampf(float(bow_cfg.get("crit_chance", crit_chance)), 0.0, 0.85)
	crit_mult = float(bow_cfg.get("crit_mult", Combat.CRIT_MULT))
	arrow_knockback = maxf(0.0, float(bow_cfg.get("knockback", arrow_knockback)))
	weapon_element = str(bow_cfg.get("element", "none"))
	weapon_special = str(bow_cfg.get("special_id", "steady_aim"))
	weapon_tier = maxi(1, int(bow_cfg.get("tier", 1)))
	armor_pierce = clampf(float(bow_cfg.get("armor_pierce", 0.0)), 0.0, 1.0)

	const PAINTED_OAK_BOW := "res://assets/sprites/v3_forest_painted/crossbow_oak.png"
	var bow_path: String = "res://assets/sprites/weapons/%s.png" % weapon_id
	var bow_sprite: Sprite2D = get_node_or_null("BowPivot/CrossbowSprite") as Sprite2D
	if bow_sprite != null:
		if weapon_id == "hunter_bow" and ResourceLoader.exists(PAINTED_OAK_BOW):
			bow_sprite.texture = load(PAINTED_OAK_BOW) as Texture2D
			bow_sprite.scale = Vector2.ONE
			bow_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			if _muzzle != null:
				_muzzle.position = Vector2(97.0, 0.0)
		elif ResourceLoader.exists(bow_path):
			bow_sprite.texture = load(bow_path) as Texture2D
			bow_sprite.scale = Vector2(0.62, 0.62)
			bow_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var bolt_path: String = "res://assets/sprites/weapons/bolt_%s.png" % weapon_id
	_bolt_texture = load(bolt_path) as Texture2D if ResourceLoader.exists(bolt_path) else null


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
		_cooldown -= delta

	if _recoil > 0.0:
		_recoil = maxf(0.0, _recoil - 82.0 * delta)
		_bow_pivot.position = -Vector2.RIGHT.rotated(_current_angle) * _recoil
	elif _bow_pivot.position != Vector2.ZERO:
		_bow_pivot.position = Vector2.ZERO
	if _nocked_bolt != null:
		_nocked_bolt.visible = firing_enabled and _cooldown <= 0.02

	if not firing_enabled:
		_hold_time = 0.0
		return

	if not _is_holding and not _pending_tap_shot:
		_hold_time = maxf(0.0, _hold_time - delta * 2.0)
		_cooldown = maxf(0.0, _cooldown)
		return

	if _is_holding:
		_hold_time = minf(4.0, _hold_time + delta)

	var snap_t: float = minf(1.0, delta / 0.035)
	_current_angle = lerp_angle(_current_angle, _target_angle, snap_t)
	_bow_pivot.rotation = _current_angle

	if absf(angle_difference(_current_angle, _target_angle)) < deg_to_rad(8.0) and _cooldown <= 0.0:
		_current_angle = _target_angle
		_bow_pivot.rotation = _current_angle
		_fire_volley()
		var eff_interval: float = fire_interval
		if weapon_special == "overclock_barrage":
			var ramp: float = 1.0 + 0.40 * (_hold_time / 4.0)
			eff_interval = maxf(0.055, fire_interval / ramp)
		# Carry over leftover delta so fire rate is frame-rate independent
		_cooldown = maxf(0.01, _cooldown + eff_interval)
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

	_shot_counter += 1
	var is_fifth: bool = (_shot_counter % 5 == 0)
	var count: int = clampi(arrow_count, 1, 6)
	var per_arrow_dmg: int = maxi(1, int(round(float(arrow_damage) * multishot_scale)))
	var per_arrow_kb: float = arrow_knockback * multishot_scale
	var spread_rad: float = deg_to_rad(CombatFeel.MULTISHOT_SPREAD_DEG)
	var half_span: float = (float(count - 1) * 0.5) * spread_rad
	for i in range(count):
		var offset: float = float(i) * spread_rad - half_span
		var arrow: Arrow = ARROW_SCENE.instantiate() as Arrow
		parent_node.add_child(arrow)
		var is_crit: bool = randf() < crit_chance
		arrow.setup(
			_muzzle.global_position,
			_current_angle + offset,
			per_arrow_dmg,
			arrow_speed,
			per_arrow_kb,
			is_crit,
			weapon_element,
			weapon_special,
			weapon_tier,
			armor_pierce,
			crit_mult,
			entities_container,
			is_fifth and i == count / 2,
			_bolt_texture,
			multishot_scale
		)
		arrow.card_chill = bonus_chill_ratio
		arrow.card_crit_burn = bonus_crit_burn_ratio
		arrow.card_boss_slayer = bonus_boss_slayer_pct
		arrow.card_crit_chain = bonus_crit_chain_ratio
		if is_crit:
			arrow.crit_hit.connect(func() -> void: crit_landed.emit())

	_recoil = 11.0
	_bow_pivot.position = -Vector2.RIGHT.rotated(_current_angle) * _recoil
	if _nocked_bolt != null:
		_nocked_bolt.visible = false
	_spawn_muzzle_flash()
	AudioManager.play_sfx("bow_shot", -6.0, 0.08)


func _spawn_muzzle_flash() -> void:
	if _muzzle == null:
		return
	var col := Color(1.0, 0.88, 0.56, 0.85)
	match weapon_element:
		"fire": col = Color(1.0, 0.52, 0.18, 0.90)
		"water": col = Color(0.50, 0.88, 1.0, 0.90)
		"wind": col = Color(0.62, 1.0, 0.88, 0.90)
		"earth": col = Color(0.76, 0.96, 0.46, 0.88)
	var flash := Polygon2D.new()
	flash.polygon = PackedVector2Array([
		Vector2(0.0, -7.0),
		Vector2(22.0, 0.0),
		Vector2(0.0, 7.0),
		Vector2(-6.0, 0.0),
	])
	flash.color = col
	_muzzle.add_child(flash)
	var tw: Tween = flash.create_tween()
	tw.tween_property(flash, "scale", Vector2(1.45, 0.35), 0.07)
	tw.parallel().tween_property(flash, "modulate:a", 0.0, 0.07)
	tw.tween_callback(flash.queue_free)
