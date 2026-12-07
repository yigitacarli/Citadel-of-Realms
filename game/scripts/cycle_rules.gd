class_name CycleRules
extends RefCounted

const FOG_START_X: float = 1248.0
const FOG_FULL_X: float = 1480.0
const REGEN_AURA_RADIUS: float = 240.0
const REGEN_AURA_INTERVAL: float = 2.0


static func apply_on_enemy_spawn(enemy: EnemyBase, rules: Array, uses_standard_attack: bool = true) -> void:
	if enemy == null or rules.is_empty():
		return
	if "shielded_variants" in rules:
		if enemy.is_heavy or enemy.ranged or enemy.enemy_id.ends_with("tank") or enemy.enemy_id.ends_with("ranged"):
			enemy.front_shield_ratio = maxf(enemy.front_shield_ratio, 0.50)
	if "haste" in rules:
		enemy.move_speed *= 1.10
	if "fog" in rules:
		_apply_fog_alpha(enemy)
	if "regen_aura" in rules and enemy.ranged:
		enemy.set_meta("regen_aura_timer", REGEN_AURA_INTERVAL)
	if "long_range" in rules and enemy.ranged and uses_standard_attack:
		_extend_attack_range(enemy)


static func tick_battle_rules(entities: Node2D, rules: Array, delta: float) -> void:
	if entities == null or rules.is_empty():
		return
	var has_fog: bool = "fog" in rules
	var has_regen: bool = "regen_aura" in rules
	if not has_fog and not has_regen:
		return

	var living: Array[EnemyBase] = []
	for child in entities.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state != EnemyBase.State.DEAD:
				living.append(e)

	if has_fog:
		for e in living:
			_apply_fog_alpha(e)

	if has_regen:
		for healer in living:
			if not healer.has_meta("regen_aura_timer"):
				continue
			var t: float = float(healer.get_meta("regen_aura_timer")) - delta
			if t <= 0.0:
				t = REGEN_AURA_INTERVAL
				for ally in living:
					if ally.global_position.distance_to(healer.global_position) <= REGEN_AURA_RADIUS:
						var heal: int = maxi(1, int(round(float(ally.max_hp) * 0.03)))
						ally.current_hp = mini(ally.max_hp, ally.current_hp + heal)
			healer.set_meta("regen_aura_timer", t)


static func _extend_attack_range(enemy: EnemyBase) -> void:
	var bonus_px: float = float(DataDB.get_stage_curve().get("long_range_bonus_px", 0.0))
	enemy.attack_range += bonus_px
	enemy.wall_stop_x += bonus_px


static func _apply_fog_alpha(enemy: EnemyBase) -> void:
	if enemy.position.x <= FOG_START_X:
		enemy.modulate.a = 1.0
	elif enemy.position.x >= FOG_FULL_X:
		enemy.modulate.a = 0.28
	else:
		var t: float = (enemy.position.x - FOG_START_X) / (FOG_FULL_X - FOG_START_X)
		enemy.modulate.a = lerpf(1.0, 0.28, clampf(t, 0.0, 1.0))
