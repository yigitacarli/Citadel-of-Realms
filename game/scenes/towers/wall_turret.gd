class_name WallTurret
extends Node2D

@export var turret_id: String = "arcane_turret"
@export var damage: int = 18
@export var fire_interval: float = 1.45
@export var attack_range: float = 960.0
@export var splash_radius: float = 72.0
@export var element: String = "wind"
@export var special_id: String = "arcane_splash"

var entities_container: Node2D = null
var projectiles_container: Node2D = null
var active: bool = true
var retarget_count: int = 0

var _accent_color: Color = Color(0.55, 0.92, 1.0, 1.0)
var _cooldown: float = 0.5
var _bob_time: float = 0.0
var _orb: Polygon2D = null
var _glow: Polygon2D = null
var _turret_sprite: Sprite2D = null
var _proj_texture: Texture2D = null
var _active_tweens: Array[Tween] = []


func configure(cfg: Dictionary) -> void:
	turret_id = str(cfg.get("id", turret_id))
	damage = maxi(3, int(cfg.get("damage", damage)))
	fire_interval = clampf(float(cfg.get("fire_interval", fire_interval)), 0.22, 4.0)
	splash_radius = maxf(0.0, float(cfg.get("splash_radius", splash_radius)))
	element = str(cfg.get("element", element))
	special_id = str(cfg.get("special_id", special_id))
	_accent_color = Color(str(cfg.get("icon_color", "#6b8cff")))
	var proj_path: String = "res://assets/sprites/turrets/proj_%s.png" % turret_id
	_proj_texture = load(proj_path) as Texture2D if ResourceLoader.exists(proj_path) else null
	_apply_visual()


func freeze() -> void:
	active = false
	for tw in _active_tweens:
		if is_instance_valid(tw):
			tw.kill()
	_active_tweens.clear()


func _ready() -> void:
	_apply_visual()


func _apply_visual() -> void:
	const PAINTED_BALLISTA := "res://assets/sprites/v3_forest_painted/turret_ballista.png"
	var tex_path: String = "res://assets/sprites/turrets/%s.png" % turret_id
	if ResourceLoader.exists(PAINTED_BALLISTA) and turret_id in ["arrow_turret", "arcane_turret"]:
		if _turret_sprite == null:
			_turret_sprite = Sprite2D.new()
			_turret_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(_turret_sprite)
		_turret_sprite.texture = load(PAINTED_BALLISTA) as Texture2D
		_turret_sprite.scale = Vector2.ONE
		return
	if ResourceLoader.exists(tex_path):
		if _turret_sprite == null:
			_turret_sprite = Sprite2D.new()
			_turret_sprite.scale = Vector2(0.46, 0.46)
			_turret_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(_turret_sprite)
		_turret_sprite.texture = load(tex_path) as Texture2D
		return

	if _orb == null:
		var base := Polygon2D.new()
		base.color = Color(0.45, 0.36, 0.22, 1.0)
		base.polygon = _circle_pts(28.0, 12)
		add_child(base)

		_glow = Polygon2D.new()
		_glow.color = Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.42)
		_glow.polygon = _circle_pts(22.0, 12)
		add_child(_glow)

		_orb = Polygon2D.new()
		_orb.color = _accent_color.lightened(0.25)
		_orb.polygon = _circle_pts(13.0, 10)
		add_child(_orb)


func _process(delta: float) -> void:
	_bob_time += delta * 4.0
	if _orb != null:
		_orb.position.y = sin(_bob_time) * 4.5

	if not active or entities_container == null:
		return

	_cooldown -= delta
	if _cooldown > 0.0:
		return

	var target: EnemyBase = _find_target()
	if target == null:
		_cooldown = 0.18
		return

	_cooldown = fire_interval
	_fire_at(target)


func _find_target() -> EnemyBase:
	var best: EnemyBase = null
	var best_score: float = 99999.0
	for child in entities_container.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state == EnemyBase.State.DEAD:
				continue
			if global_position.distance_to(e.global_position) <= attack_range:
				var res: float = float(e.element_resist.get(element.to_lower(), 0.0))
				var shielded: bool = e.elite_component != null and e.elite_affix == "shielded" and e.elite_component.shield_hits_left > 0
				var penalty: float = CombatFeel.TURRET_SHIELD_PENALTY_X if (res >= 0.35 or shielded) else 0.0
				var score: float = e.position.x + penalty
				if score < best_score:
					best_score = score
					best = e
	return best


func _find_retarget(near_pos: Vector2) -> EnemyBase:
	if entities_container == null:
		return null
	var best: EnemyBase = null
	var best_dist: float = CombatFeel.TURRET_RETARGET_RADIUS_PX
	for child in entities_container.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state == EnemyBase.State.DEAD:
				continue
			var d: float = e.global_position.distance_to(near_pos)
			if d <= best_dist:
				best_dist = d
				best = e
	return best


func _fire_at(target: EnemyBase) -> void:
	var parent_node: Node2D = projectiles_container if projectiles_container != null else self
	var target_pos: Vector2 = target.global_position + Vector2(0.0, -40.0)
	var aim_angle: float = (target_pos - global_position).angle()
	if _turret_sprite != null and turret_id in ["arrow_turret", "flame_turret", "laser_turret"]:
		_turret_sprite.rotation = clampf(aim_angle, deg_to_rad(-55.0), deg_to_rad(55.0))

	var proj: Node2D = null
	if _proj_texture != null:
		var spr := Sprite2D.new()
		spr.texture = _proj_texture
		spr.scale = Vector2(0.45, 0.45)
		spr.rotation = aim_angle
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		proj = spr
	else:
		var poly := Polygon2D.new()
		poly.polygon = _circle_pts(7.0 if special_id == "rapid_strafe" else 10.0, 10)
		poly.color = _accent_color.lightened(0.2)
		proj = poly
	proj.global_position = global_position
	proj.z_index = 26
	parent_node.add_child(proj)
	AudioManager.play_sfx("turret_shot", -11.0, 0.08)

	var dist: float = global_position.distance_to(target_pos)
	var speed: float = 1450.0 if special_id == "rapid_strafe" else 1050.0
	var travel_t: float = clampf(dist / speed, 0.08, 0.45)
	var target_ref: WeakRef = weakref(target)
	var tw: Tween = proj.create_tween()
	_active_tweens.append(tw)
	tw.tween_property(proj, "global_position", target_pos, travel_t)
	tw.tween_callback(func() -> void:
		_active_tweens.erase(tw)
		if active:
			var resolved: EnemyBase = target_ref.get_ref() as EnemyBase
			_resolve_hit(resolved, target_pos)
		if is_instance_valid(proj):
			proj.queue_free()
	)


func _resolve_hit(primary: EnemyBase, impact_pos: Vector2) -> void:
	if not active or entities_container == null:
		return
	var resolved: EnemyBase = primary
	if not (is_instance_valid(resolved) and resolved.state != EnemyBase.State.DEAD):
		var fallback: EnemyBase = _find_retarget(impact_pos)
		if fallback != null:
			resolved = fallback
			retarget_count += 1
	var hit_pos: Vector2 = resolved.global_position if (is_instance_valid(resolved) and resolved.state != EnemyBase.State.DEAD) else impact_pos

	match special_id:
		"rapid_strafe":
			if is_instance_valid(resolved) and resolved.state != EnemyBase.State.DEAD:
				var is_crit: bool = randf() < 0.15
				resolved.set_meta("dmg_src", "turret")
				resolved.take_hit(damage, 4.0, element, is_crit)
		"frost_chill":
			for e in _enemies_in_radius(hit_pos, maxf(65.0, splash_radius)):
				e.set_meta("dmg_src", "turret")
				e.take_hit(damage, 2.0, "water")
				e.apply_chill(0.45, 2.2)
		"chain_lightning":
			var targets: Array[EnemyBase] = _enemies_in_radius(hit_pos, maxf(95.0, splash_radius))
			for i in range(mini(3, targets.size())):
				var e: EnemyBase = targets[i]
				var hit_dmg: int = int(round(float(damage) * 1.5)) if e.is_frozen() else damage
				e.set_meta("dmg_src", "turret")
				e.take_hit(hit_dmg, 4.0, "wind")
		"burning_mortar":
			for e in _enemies_in_radius(hit_pos, maxf(105.0, splash_radius)):
				e.set_meta("dmg_src", "turret")
				e.take_hit(damage, 6.0, "fire")
				e.apply_burn(maxi(3, damage / 3), 3.0, "turret")
		"armor_melt":
			for e in _enemies_in_radius(hit_pos, maxf(45.0, splash_radius)):
				var hit_dmg: int = int(round(float(damage) * 1.25)) if e.is_heavy else damage
				e.set_meta("dmg_src", "turret")
				e.take_hit(hit_dmg, 2.0, element, false, 1.0)
		_:
			var r: float = maxf(60.0, splash_radius)
			for e in _enemies_in_radius(hit_pos, r):
				e.set_meta("dmg_src", "turret")
				e.take_hit(damage, 5.0, element)

	if projectiles_container != null:
		VfxHelper.spawn_hit_sparks(projectiles_container, hit_pos + Vector2(0.0, -35.0), _accent_color)


func _enemies_in_radius(center: Vector2, radius: float) -> Array[EnemyBase]:
	var out: Array[EnemyBase] = []
	for child in entities_container.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state != EnemyBase.State.DEAD and e.global_position.distance_to(center) <= radius:
				out.append(e)
	return out


static func _circle_pts(r: float, segments: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a: float = TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts
