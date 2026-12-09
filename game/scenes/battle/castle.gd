class_name Castle
extends Node2D

signal damaged(current_hp: int, max_hp: int, is_heavy: bool)
signal destroyed

@export var max_hp: int = 200
@export var wall_front_x: float = 300.0

var current_hp: int = 200
var wall_id: String = "stone_wall"
var realm_wall_active: bool = false
var painted_pilot_wall_active: bool = false
var wall_armor: float = 0.0
var wall_reflect: float = 0.0
var wave_shield_ratio: float = 0.0
var current_shield: int = 0
var battle_frozen: bool = false

var _flash_timer: float = 0.0
var _base_tint: Color = Color.WHITE
var _crack_overlay: Node2D = null
var _ground_shadow: Sprite2D = null
var _bastion_mount: Sprite2D = null

@onready var _wall_sprite: Sprite2D = $WallSprite
@onready var _tier_art: WallTierArt = $WallTierArt


func set_realm_tint(realm_color: Color) -> void:
	_base_tint = Color.WHITE if realm_wall_active else Color.WHITE.lerp(realm_color, 0.14)
	if _wall_sprite != null and _flash_timer <= 0.0:
		_wall_sprite.modulate = _base_tint


func _ready() -> void:
	_crack_overlay = Node2D.new()
	_crack_overlay.name = "DamageCracks"
	_crack_overlay.z_index = 2
	_crack_overlay.draw.connect(_draw_damage_cracks)
	add_child(_crack_overlay)
	reset_hp()


func configure_from_loadout(wall_cfg: Dictionary, realm_id: String = "") -> void:
	max_hp = maxi(50, int(wall_cfg.get("max_hp", max_hp)))
	wall_armor = maxf(0.0, float(wall_cfg.get("armor", 0.0)))
	wall_reflect = clampf(float(wall_cfg.get("reflect", 0.0)), 0.0, 2.0)
	wave_shield_ratio = clampf(float(wall_cfg.get("wave_shield_ratio", 0.0)), 0.0, 0.75)
	wall_id = str(wall_cfg.get("id", "stone_wall"))
	realm_wall_active = false
	painted_pilot_wall_active = false
	var painted_wall_path: String = "res://assets/sprites/v3_forest_painted/wall_%s.png" % realm_id
	var realm_wall_path: String = "res://assets/sprites/fortress/wall_%s.png" % realm_id
	var wall_path: String = "res://assets/sprites/fortress/%s.png" % wall_id
	if _wall_sprite != null:
		if not realm_id.is_empty() and ResourceLoader.exists(painted_wall_path):
			_wall_sprite.texture = load(painted_wall_path) as Texture2D
			_wall_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			realm_wall_active = true
			painted_pilot_wall_active = true
			_base_tint = Color.WHITE
		elif not realm_id.is_empty() and ResourceLoader.exists(realm_wall_path):
			_wall_sprite.texture = load(realm_wall_path) as Texture2D
			_wall_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			realm_wall_active = true
			_base_tint = Color.WHITE
		elif ResourceLoader.exists(wall_path):
			_wall_sprite.texture = load(wall_path) as Texture2D
	var layout: Dictionary = get_mount_layout()
	wall_front_x = float(layout["wall_front_x"])
	_apply_v3_grounding(realm_id, layout)
	# Painted Defender-style wall stays clean without floating spike/crystal/arc overlays.
	var overlay: String = "none" if painted_pilot_wall_active else (str(wall_cfg.get("overlay", "none")) if realm_wall_active else "none")
	_tier_art.show_tier(overlay)
	reset_hp()


func _apply_v3_grounding(realm_id: String, layout: Dictionary) -> void:
	if painted_pilot_wall_active:
		if _ground_shadow != null:
			_ground_shadow.visible = false
		if _bastion_mount != null:
			_bastion_mount.visible = false
		return
	var shadow_path: String = "res://assets/sprites/v3_pilot/wall_%s_ground_shadow.png" % realm_id
	if realm_wall_active and ResourceLoader.exists(shadow_path):
		if _ground_shadow == null:
			_ground_shadow = Sprite2D.new()
			_ground_shadow.name = "GroundShadow"
			_ground_shadow.centered = _wall_sprite.centered if _wall_sprite != null else false
			_ground_shadow.position = _wall_sprite.position if _wall_sprite != null else Vector2.ZERO
			_ground_shadow.z_index = -1
			_ground_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(_ground_shadow)
			if _wall_sprite != null:
				move_child(_ground_shadow, _wall_sprite.get_index())
		_ground_shadow.texture = load(shadow_path) as Texture2D
		_ground_shadow.visible = true
	elif _ground_shadow != null:
		_ground_shadow.visible = false

	const MOUNT_PATH := "res://assets/sprites/v3_pilot/crossbow_bastion_mount.png"
	if realm_wall_active and ResourceLoader.exists(MOUNT_PATH):
		if _bastion_mount == null:
			_bastion_mount = Sprite2D.new()
			_bastion_mount.name = "CrossbowBastionMount"
			_bastion_mount.z_index = 0
			_bastion_mount.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(_bastion_mount)
		_bastion_mount.texture = load(MOUNT_PATH) as Texture2D
		_bastion_mount.position = layout["archer"] as Vector2
		_bastion_mount.visible = true
	elif _bastion_mount != null:
		_bastion_mount.visible = false


func get_mount_layout() -> Dictionary:
	# Painted Defender-scale 3/4 Forest fortress (Codex V3 final export 2b3f915)
	if painted_pilot_wall_active:
		return {
			"archer": Vector2(112.0, 540.0),
			"turret_top": Vector2(116.0, 210.0),
			"turret_bottom": Vector2(116.0, 870.0),
			"moat_x": 278.0,
			"wall_front_x": 216.0,
		}
	# Unified top-down 8-realm wall blueprint (360x1080, matched to wall_forest.png)
	if realm_wall_active:
		return {
			"archer": Vector2(142.0, 520.0),
			"turret_top": Vector2(142.0, 152.0),
			"turret_bottom": Vector2(138.0, 902.0),
			"moat_x": 292.0,
			"wall_front_x": 245.0,
		}
	# Legacy per-wall fallback coordinates until realm walls are imported
	match wall_id:
		"cyber_wall":
			return {
				"archer": Vector2(186.0, 540.0),
				"turret_top": Vector2(146.0, 148.0),
				"turret_bottom": Vector2(146.0, 926.0),
				"moat_x": 356.0,
				"wall_front_x": 300.0,
			}
		"thorn_wall":
			return {
				"archer": Vector2(168.0, 490.0),
				"turret_top": Vector2(148.0, 86.0),
				"turret_bottom": Vector2(144.0, 994.0),
				"moat_x": 332.0,
				"wall_front_x": 295.0,
			}
		"runic_wall":
			return {
				"archer": Vector2(158.0, 474.0),
				"turret_top": Vector2(136.0, 54.0),
				"turret_bottom": Vector2(136.0, 1002.0),
				"moat_x": 296.0,
				"wall_front_x": 265.0,
			}
		_:
			return {
				"archer": Vector2(154.0, 488.0),
				"turret_top": Vector2(108.0, 72.0),
				"turret_bottom": Vector2(110.0, 996.0),
				"moat_x": 292.0,
				"wall_front_x": 265.0,
			}


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		var t: float = _flash_timer / 0.18
		_wall_sprite.modulate = _base_tint.lerp(Color(1.35, 0.55, 0.55, 1.0), t)


func reset_hp() -> void:
	current_hp = max_hp
	current_shield = _shield_capacity()
	_tier_art.set_shield_charge(current_shield, _shield_capacity())
	_flash_timer = 0.0
	if _wall_sprite != null:
		_wall_sprite.modulate = _base_tint
	if _crack_overlay != null:
		_crack_overlay.queue_redraw()


func refresh_wave_shield() -> void:
	if wave_shield_ratio > 0.0 and current_hp > 0:
		current_shield = _shield_capacity()
		_tier_art.set_shield_charge(current_shield, _shield_capacity())


func _shield_capacity() -> int:
	return int(round(float(max_hp) * wave_shield_ratio))


func heal(amount: int) -> void:
	if current_hp <= 0 or amount <= 0 or battle_frozen:
		return
	current_hp = mini(max_hp, current_hp + amount)


func take_damage(amount: int, is_heavy: bool = false, attacker: EnemyBase = null) -> void:
	if battle_frozen or current_hp <= 0 or amount <= 0:
		return

	if wall_reflect > 0.0 and attacker != null and is_instance_valid(attacker) and attacker.state != EnemyBase.State.DEAD:
		var ref_dmg: int = maxi(1, int(round(float(amount) * wall_reflect)))
		attacker.take_hit(ref_dmg, 0.0, "none")

	var mitigated: int = maxi(1, amount - int(round(wall_armor)))
	if current_shield > 0:
		var absorbed: int = mini(current_shield, mitigated)
		current_shield -= absorbed
		_tier_art.set_shield_charge(current_shield, _shield_capacity())
		mitigated -= absorbed
		if mitigated <= 0:
			_flash_timer = 0.10
			return

	current_hp = maxi(0, current_hp - mitigated)
	_flash_timer = 0.18
	if _crack_overlay != null:
		_crack_overlay.queue_redraw()
	damaged.emit(current_hp, max_hp, is_heavy)
	if current_hp <= 0:
		destroyed.emit()


func get_hp_ratio() -> float:
	if max_hp <= 0:
		return 0.0
	return float(current_hp) / float(max_hp)


func _draw_damage_cracks() -> void:
	if _crack_overlay == null:
		return
	var ratio: float = get_hp_ratio()
	if ratio > 0.66:
		return
	var fx: float = wall_front_x - 16.0
	var dark := Color(0.05, 0.04, 0.04, 0.85)
	var edge := Color(0.24, 0.20, 0.18, 0.65)
	var c1 := PackedVector2Array([Vector2(fx, 310), Vector2(fx - 26, 332), Vector2(fx - 18, 355), Vector2(fx - 46, 376)])
	var c2 := PackedVector2Array([Vector2(fx, 720), Vector2(fx - 28, 704), Vector2(fx - 14, 680), Vector2(fx - 42, 662)])
	_crack_overlay.draw_polyline(c1, dark, 4.0, true)
	_crack_overlay.draw_polyline(c2, dark, 4.0, true)
	_crack_overlay.draw_polyline(c1, edge, 1.5, true)
	if ratio > 0.33:
		return
	var c3 := PackedVector2Array([Vector2(fx + 4, 495), Vector2(fx - 34, 515), Vector2(fx - 22, 548), Vector2(fx - 58, 570)])
	var c4 := PackedVector2Array([Vector2(fx - 4, 215), Vector2(fx - 36, 236), Vector2(fx - 54, 224)])
	var c5 := PackedVector2Array([Vector2(fx - 4, 835), Vector2(fx - 38, 818), Vector2(fx - 60, 842)])
	for c in [c3, c4, c5]:
		_crack_overlay.draw_polyline(c, dark, 5.0, true)
		_crack_overlay.draw_polyline(c, edge, 1.8, true)
