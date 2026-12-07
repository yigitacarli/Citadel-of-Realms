class_name Arrow
extends Area2D

signal crit_hit

@export var speed: float = 1350.0
@export var damage: int = 12
@export var knockback: float = 8.0

var atk_element: String = "none"
var weapon_special: String = "steady_aim"
var weapon_tier: int = 1
var armor_pierce: float = 0.0
var crit_mult: float = Combat.CRIT_MULT
var hit_scale: float = 1.0
var card_chill: float = 0.0
var card_crit_burn: float = 0.0
var card_boss_slayer: float = 0.0
var card_crit_chain: float = 0.0
var entities_container: Node2D = null
var trigger_vortex: bool = false
var frozen: bool = false

var _velocity: Vector2 = Vector2.ZERO
var _is_crit: bool = false
var _pierce_left: int = 1
var _hit_ids: Dictionary = {}


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func setup(
	start_pos: Vector2,
	angle_rad: float,
	arrow_damage: int,
	arrow_speed: float = 1350.0,
	arrow_knockback: float = 8.0,
	is_crit: bool = false,
	element: String = "none",
	special_id: String = "steady_aim",
	tier: int = 1,
	pierce_ratio: float = 0.0,
	crit_multiplier: float = Combat.CRIT_MULT,
	entities: Node2D = null,
	is_vortex_shot: bool = false,
	bolt_texture: Texture2D = null,
	scale_hit_cc: float = 1.0
) -> void:
	global_position = start_pos
	rotation = angle_rad
	damage = arrow_damage
	speed = arrow_speed
	knockback = arrow_knockback
	_is_crit = is_crit
	atk_element = element
	weapon_special = special_id
	weapon_tier = maxi(1, tier)
	armor_pierce = clampf(pierce_ratio, 0.0, 1.0)
	crit_mult = crit_multiplier
	hit_scale = clampf(scale_hit_cc, 0.25, 1.0)
	entities_container = entities
	trigger_vortex = is_vortex_shot
	_pierce_left = (1 + weapon_tier) if special_id == "pierce_beam" else 1
	_velocity = Vector2.RIGHT.rotated(angle_rad) * speed
	if bolt_texture != null:
		for n_name in ["Shaft", "Head", "Fletching"]:
			var old_n: Node = get_node_or_null(n_name)
			if old_n != null:
				old_n.visible = false
		var spr := Sprite2D.new()
		spr.texture = bolt_texture
		spr.scale = Vector2(0.45, 0.45)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(spr)
	_attach_motion_trail()


func _attach_motion_trail() -> void:
	var trail := Line2D.new()
	trail.z_index = -1
	var trail_len: float = 54.0 if _is_crit else 36.0
	trail.points = PackedVector2Array([Vector2(-trail_len, 0.0), Vector2(-4.0, 0.0)])
	trail.width = 5.0 if _is_crit else 3.2
	var col := Color(1.0, 0.90, 0.55, 0.72)
	match atk_element:
		"fire": col = Color(1.0, 0.45, 0.14, 0.78)
		"water": col = Color(0.42, 0.85, 1.0, 0.78)
		"wind": col = Color(0.55, 1.0, 0.88, 0.78)
		"earth": col = Color(0.68, 0.94, 0.42, 0.75)
	if _is_crit:
		col = Color(1.0, 0.88, 0.25, 0.92)
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(col.r, col.g, col.b, 0.0), col])
	trail.gradient = grad
	add_child(trail)


func _physics_process(delta: float) -> void:
	if frozen:
		return
	position += _velocity * delta
	if position.x > 2500.0 or position.x < -300.0 or position.y < -250.0 or position.y > 1350.0:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if frozen or _pierce_left <= 0:
		return
	var aid: int = area.get_instance_id()
	if _hit_ids.has(aid):
		return
	if not area.has_method("take_hit"):
		return

	var hit_dmg: int = damage
	if weapon_special == "frost_chill" and area.has_method("is_frozen") and bool(area.call("is_frozen")):
		hit_dmg = int(round(float(hit_dmg) * 1.30))
	if card_boss_slayer > 0.0 and area is EnemyBase:
		var eb: EnemyBase = area as EnemyBase
		if eb.is_elite or eb.enemy_id.begins_with("boss_"):
			hit_dmg = int(round(float(hit_dmg) * (1.0 + card_boss_slayer)))

	area.set_meta("dmg_src", "bow")
	var accepted: bool = bool(area.call("take_hit", hit_dmg, knockback, atk_element, _is_crit, armor_pierce, crit_mult, hit_scale))
	if not accepted:
		return

	_hit_ids[aid] = true
	_pierce_left -= 1
	if _is_crit:
		crit_hit.emit()

	_apply_weapon_special(area)
	_apply_card_effects(area)

	if _pierce_left <= 0:
		queue_free()


func _apply_card_effects(primary: Area2D) -> void:
	if card_chill > 0.0 and primary.has_method("apply_chill"):
		primary.call("apply_chill", card_chill, 1.8)
	if _is_crit and card_crit_burn > 0.0 and primary.has_method("apply_burn"):
		primary.call("apply_burn", maxi(2, int(round(float(damage) * card_crit_burn))), 2.5, "bow")
	if _is_crit and card_crit_chain > 0.0 and entities_container != null:
		var best: EnemyBase = null
		var best_d2: float = 220.0 * 220.0
		for child in entities_container.get_children():
			if child is EnemyBase:
				var e: EnemyBase = child as EnemyBase
				if e != primary and e.state != EnemyBase.State.DEAD:
					var d2: float = e.global_position.distance_squared_to(primary.global_position)
					if d2 <= best_d2:
						best_d2 = d2
						best = e
		if best != null:
			var spark_dmg: int = maxi(1, int(round(float(damage) * card_crit_chain)))
			best.set_meta("dmg_src", "bow")
			best.take_hit(spark_dmg, 2.0, "wind", false, 0.0, Combat.CRIT_MULT, 0.0)
			if get_parent() is Node2D:
				VfxHelper.spawn_hit_sparks(get_parent() as Node2D, best.global_position + Vector2(0.0, -35.0), Color(0.55, 0.96, 1.0, 1.0))


func _apply_weapon_special(primary: Area2D) -> void:
	match weapon_special:
		"chain_spark":
			_trigger_chain_spark(primary)
		"frost_chill":
			if primary.has_method("apply_chill"):
				primary.call("apply_chill", 0.35, 2.0)
		"explosive_burn":
			_trigger_explosive_burn(primary)
		"void_vortex":
			if trigger_vortex:
				_trigger_void_vortex(primary.global_position)


func _trigger_chain_spark(primary: Area2D) -> void:
	if entities_container == null:
		return
	var max_jumps: int = clampi(weapon_tier, 1, 3)
	var arc_dmg: int = maxi(1, int(round(float(damage) * 0.55)))
	var candidates: Array[EnemyBase] = []
	for child in entities_container.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e != primary and e.state != EnemyBase.State.DEAD:
				if e.global_position.distance_to(primary.global_position) <= 230.0:
					candidates.append(e)
	candidates.sort_custom(func(a: EnemyBase, b: EnemyBase) -> bool:
		return a.global_position.distance_squared_to(primary.global_position) < b.global_position.distance_squared_to(primary.global_position)
	)
	for i in range(mini(max_jumps, candidates.size())):
		var target: EnemyBase = candidates[i]
		target.set_meta("dmg_src", "bow")
		target.take_hit(arc_dmg, 2.0, "wind", false, 0.0, Combat.CRIT_MULT)
		if get_parent() is Node2D:
			VfxHelper.spawn_hit_sparks(get_parent() as Node2D, target.global_position + Vector2(0.0, -35.0), Color(0.55, 0.95, 1.0, 1.0))


func _trigger_explosive_burn(primary: Area2D) -> void:
	if entities_container == null:
		return
	var splash_dmg: int = maxi(1, int(round(float(damage) * 0.45)))
	var burn_dps: int = maxi(2, int(round(float(damage) * 0.25)))
	for child in entities_container.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state == EnemyBase.State.DEAD:
				continue
			if e.global_position.distance_to(primary.global_position) <= 85.0:
				if e != primary:
					e.set_meta("dmg_src", "bow")
					e.take_hit(splash_dmg, 2.0, "fire", false, 0.0, Combat.CRIT_MULT)
				e.apply_burn(burn_dps, 2.5, "bow")


func _trigger_void_vortex(center: Vector2) -> void:
	if entities_container == null:
		return
	for child in entities_container.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state == EnemyBase.State.DEAD:
				continue
			var d: float = e.global_position.distance_to(center)
			if d <= 180.0 and d > 12.0:
				var pull: float = (1.0 - e.knockback_resist) * 0.45
				e.global_position = e.global_position.lerp(center, pull)
