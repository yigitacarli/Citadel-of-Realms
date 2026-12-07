class_name SpellGeometry
extends RefCounted

# Phase P3: Spell geometry tiers (Lv 10/25/50) & 4 drag-aim target shapes
# ("point", "lane", "circle", "cone") shared by SpellAimRing and SkillController.

const TIER_LEVELS: Array[int] = [10, 25, 50]
const RADIUS_BONUS_PER_TIER: float = 0.12
const CONE_HALF_ANGLE_RAD: float = 0.66  # ~38 deg


static func get_tier(level: int) -> int:
	var tier: int = 0
	for threshold in TIER_LEVELS:
		if level >= threshold:
			tier += 1
	return tier


static func get_scaled_radius(base_radius: float, level: int) -> float:
	var tier: int = get_tier(level)
	return base_radius * (1.0 + RADIUS_BONUS_PER_TIER * float(tier))


static func is_in_area(enemy_pos: Vector2, impact_pos: Vector2, radius: float, aim_type: String) -> bool:
	var diff: Vector2 = enemy_pos - impact_pos
	match aim_type:
		"lane":
			return absf(diff.y) <= radius * 0.58 and absf(diff.x) <= radius * 1.35
		"cone":
			if diff.length() <= radius * 0.65:
				return true
			var origin: Vector2 = impact_pos - Vector2(radius * 0.45, 0.0)
			var rel: Vector2 = enemy_pos - origin
			var reach: float = radius * 1.65
			if rel.length() > reach or rel.x < 0.0:
				return false
			return absf(rel.angle()) <= CONE_HALF_ANGLE_RAD
		_:
			# "circle" and "point" both cover radius (point adds core precision bonus)
			return diff.length() <= radius


static func is_point_core(enemy_pos: Vector2, impact_pos: Vector2, radius: float, aim_type: String) -> bool:
	return aim_type == "point" and enemy_pos.distance_to(impact_pos) <= radius * 0.48


static func get_satellite_offsets(tier: int, radius: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if tier >= 1:
		out.append(Vector2(radius * 0.42, -radius * 0.28))
	if tier >= 2:
		out.append(Vector2(-radius * 0.38, radius * 0.30))
	if tier >= 3:
		out.append(Vector2(radius * 0.52, radius * 0.24))
	return out


static func apply_tier_effects(
	sid: String,
	tier: int,
	impact_pos: Vector2,
	dmg: int,
	radius: float,
	params: Dictionary,
	enemies: Array[EnemyBase],
	hit_ids: Dictionary,
	projectiles_container: Node2D
) -> int:
	if tier <= 0:
		return 0
	var extra_hits: int = 0
	match sid:
		"lightning_strike", "chain_tempest":
			var chain_dmg: int = maxi(1, int(round(float(dmg) * 0.55)))
			var candidates: Array[EnemyBase] = []
			for e in enemies:
				if is_instance_valid(e) and e.state != EnemyBase.State.DEAD and e.position.distance_to(impact_pos) <= radius * 1.65:
					candidates.append(e)
			candidates.sort_custom(func(a: EnemyBase, b: EnemyBase) -> bool:
				var a_new: int = 0 if hit_ids.has(a.get_instance_id()) else 1
				var b_new: int = 0 if hit_ids.has(b.get_instance_id()) else 1
				if a_new != b_new:
					return a_new > b_new
				return a.position.distance_squared_to(impact_pos) < b.position.distance_squared_to(impact_pos)
			)
			for i in range(mini(tier, candidates.size())):
				var t: EnemyBase = candidates[i]
				if t.state != EnemyBase.State.DEAD:
					t.set_meta("dmg_src", "spell")
					t.take_hit(chain_dmg, 6.0, "wind", false)
					extra_hits += 1
					if projectiles_container != null:
						VfxHelper.spawn_hit_sparks(projectiles_container, t.position + Vector2(0.0, -45.0), Color(0.55, 0.96, 1.0, 1.0))
		"fire_rain", "meteor_storm":
			var sat_dmg: int = maxi(1, int(round(float(dmg) * 0.45)))
			var sat_r: float = maxf(95.0, radius * 0.45)
			var burn_dps: int = int(params.get("burn_dps", 10))
			for off in get_satellite_offsets(tier, radius):
				var center: Vector2 = impact_pos + off
				if projectiles_container != null:
					VfxHelper.spawn_skill_vfx(projectiles_container, center, sat_r * 0.75, "fire_rain")
				for e in enemies:
					if is_instance_valid(e) and e.state != EnemyBase.State.DEAD and e.position.distance_to(center) <= sat_r:
						e.set_meta("dmg_src", "spell")
						e.take_hit(sat_dmg, 4.0, "fire", false)
						e.apply_burn(burn_dps, 2.5, "spell")
						extra_hits += 1
		"frost_nova", "glacial_wall":
			var outer_r: float = radius * (1.28 + 0.10 * float(tier))
			var chill_ratio: float = minf(0.70, 0.42 + 0.08 * float(tier))
			for e in enemies:
				if is_instance_valid(e) and e.state != EnemyBase.State.DEAD and not hit_ids.has(e.get_instance_id()):
					if e.position.distance_to(impact_pos) <= outer_r:
						e.apply_chill(chill_ratio, 3.0)
						extra_hits += 1
		"void_rift":
			var pulse_dmg: int = maxi(1, int(round(float(dmg) * 0.16 * float(tier))))
			for e in enemies:
				if is_instance_valid(e) and e.state != EnemyBase.State.DEAD and e.position.distance_to(impact_pos) <= radius * 0.72:
					e.set_meta("dmg_src", "spell")
					e.take_hit(pulse_dmg, 0.0, "fire", false, 0.65)
					extra_hits += 1
	return extra_hits
