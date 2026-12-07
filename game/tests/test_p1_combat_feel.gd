extends Node

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy_base.tscn")
const ARCHER_SCENE: PackedScene = preload("res://scenes/battle/archer.tscn")

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	await _test_diminishing_hit_slow()
	await _test_eased_knockback_and_cancel_immunity()
	await _test_shield_visual_flash()
	await _test_smart_turret_targeting_and_retarget()
	await _test_archer_reload_cue_and_spread()
	print("P1 combat feel tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _make_enemy(id: String = "grunt", hp: int = 500, x: float = 900.0, y: float = 540.0) -> EnemyBase:
	var e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	add_child(e)
	e.position = Vector2(x, y)
	e.setup_from_dict({
		"id": id,
		"hp": hp,
		"atk": 10,
		"def": 0,
		"speed": 100.0,
		"range": 40.0,
		"attack_interval": 1.0,
		"element": "none",
		"gold": 5,
	}, 340.0)
	return e


func _test_diminishing_hit_slow() -> void:
	var r0: float = CombatFeel.compute_hit_slow_reduction(0, 1.0)
	var r1: float = CombatFeel.compute_hit_slow_reduction(1, 1.0)
	var r2: float = CombatFeel.compute_hit_slow_reduction(2, 1.0)
	var r3: float = CombatFeel.compute_hit_slow_reduction(3, 1.0)
	_check(r0 > r1 and r1 > r2 and r2 > 0.0 and is_equal_approx(r3, 0.0), "hit-slow reduction decays 0>1>2>3==0")
	var r_multi: float = CombatFeel.compute_hit_slow_reduction(0, 0.55)
	_check(r_multi < r0, "multishot hit_scale reduces per-arrow hit-slow")
	_check(is_equal_approx(CombatFeel.compute_hit_slow_reduction(0, 0.0), 0.0), "zero hit_scale produces zero hit-slow")

	var e: EnemyBase = _make_enemy("grunt", 500, 900.0, 500.0)
	# Burn/zero-scale hit must not advance DR stacks
	e.take_hit(5, 0.0, "fire", false, 0.0, Combat.CRIT_MULT, 0.0)
	_check(e._hit_slow_dr_stacks == 0 and e._hit_slow_timer <= 0.0, "zero hit_scale does not advance DR stacks")

	# Hit 1 applies full reduction; wait 0.25s so timer expires, then hit 2 applies smaller peak
	e.take_hit(10, 0.0, "none", false, 0.0, Combat.CRIT_MULT, 1.0)
	var peak1: float = e._hit_slow_peak
	_check(peak1 > 0.28 and e._hit_slow_dr_stacks == 1, "hit 1 applies full hit-slow peak")

	# Attack cooldown slows down while hit-slow is active
	e.position.x = e.wall_stop_x
	e.state = EnemyBase.State.ATTACK
	e._attack_timer = 1.0
	e._physics_process(0.1)
	_check(e._attack_timer > 0.915, "hit-slow slows attack cooldown progression (timer=%.3f)" % e._attack_timer)

	# Expire hit-slow timer (0.25s), still within 0.90s DR window
	e._physics_process(0.25)
	_check(e._hit_slow_timer <= 0.0 and e._hit_slow_dr_stacks == 1, "hit-slow decays while DR stack remains")
	e.take_hit(10, 0.0, "none", false, 0.0, Combat.CRIT_MULT, 1.0)
	var peak2: float = e._hit_slow_peak
	_check(peak2 > 0.05 and peak2 < peak1, "hit 2 has diminished peak (%.3f < %.3f)" % [peak2, peak1])

	e._physics_process(0.25)
	e.take_hit(10, 0.0, "none", false, 0.0, Combat.CRIT_MULT, 1.0)
	var peak3: float = e._hit_slow_peak
	_check(peak3 > 0.01 and peak3 < peak2, "hit 3 has further diminished peak (%.3f < %.3f)" % [peak3, peak2])

	e._physics_process(0.25)
	e.take_hit(10, 0.0, "none", false, 0.0, Combat.CRIT_MULT, 1.0)
	_check(e._hit_slow_timer <= 0.0 and e._hit_slow_peak <= 0.001, "hit 4 hits DR immunity (no slow)")

	# Wait beyond HIT_SLOW_DR_RESET_S and verify DR resets
	e._physics_process(CombatFeel.HIT_SLOW_DR_RESET_S + 0.05)
	_check(e._hit_slow_dr_stacks == 0, "DR stacks reset after reset window")
	e.take_hit(10, 0.0, "none", false, 0.0, Combat.CRIT_MULT, 1.0)
	_check(is_equal_approx(e._hit_slow_peak, peak1), "hit-slow returns to full strength after DR reset")

	e.queue_free()
	await get_tree().process_frame


func _test_eased_knockback_and_cancel_immunity() -> void:
	var e: EnemyBase = _make_enemy("grunt", 500, 380.0, 520.0)
	e.position.x = e.wall_stop_x
	e.state = EnemyBase.State.ATTACK
	e._attack_timer = 0.4

	var start_x: float = e.position.x
	e.take_hit(10, 48.0, "none")
	# Immediate position must NOT teleport on take_hit
	_check(is_equal_approx(e.position.x, start_x), "knockback is eased, not instant teleport")
	_check(e._knockback_remaining > 40.0, "knockback buffered for eased motion")

	# Pump physics steps until knockback finishes
	for _i in range(12):
		e._physics_process(0.02)
	_check(e.position.x > start_x + CombatFeel.ATTACK_CANCEL_PUSH_PX * 0.5, "eased knockback pushes enemy backward")
	_check(e.state == EnemyBase.State.WALK, "large knockback cancels State.ATTACK into State.WALK")
	_check(e._knockback_cancel_immunity > 0.5, "attack-cancel grants knockback cancel immunity")

	# Enemy reaches wall again while immunity is still active; rapid knocks must NOT cancel attack again
	e.position.x = e.wall_stop_x
	e.state = EnemyBase.State.ATTACK
	e._attack_timer = 0.5
	for _k in range(6):
		e.take_hit(5, 40.0, "none")
		e._physics_process(0.02)
	_check(e.state == EnemyBase.State.ATTACK, "knockback cancel immunity prevents infinite wall juggling")

	e.queue_free()
	await get_tree().process_frame


func _test_shield_visual_flash() -> void:
	var elite: EnemyBase = _make_enemy("grunt", 300, 900.0, 520.0)
	elite.apply_elite("shielded")
	var hp_before: int = elite.current_hp
	elite.take_hit(40, 10.0, "none")
	_check(elite.current_hp == hp_before, "shielded elite intercepts first hit")
	_check(elite._shield_flash_timer > 0.0 and elite._shield_fx != null and elite._shield_fx.visible, "shield flash visible on elite intercept")

	var res_enemy: EnemyBase = _make_enemy("tank", 400, 950.0, 520.0)
	res_enemy.element_resist = {"fire": 0.5}
	res_enemy.take_hit(40, 0.0, "fire")
	_check(res_enemy._shield_flash_timer > 0.0 and res_enemy._shield_fx.visible, "shield flash visible on >=35% element resistance hit")

	elite.queue_free()
	res_enemy.queue_free()
	await get_tree().process_frame


func _test_smart_turret_targeting_and_retarget() -> void:
	var entities := Node2D.new()
	var projs := Node2D.new()
	add_child(entities)
	add_child(projs)

	var turret := WallTurret.new()
	turret.position = Vector2(220.0, 420.0)
	turret.entities_container = entities
	turret.projectiles_container = projs
	add_child(turret)
	turret.configure({
		"id": "arrow_turret",
		"damage": 25,
		"fire_interval": 0.6,
		"splash_radius": 0.0,
		"element": "none",
		"special_id": "rapid_strafe",
	})

	# Shielded elite slightly closer (x=620) vs unshielded normal enemy (x=720, within 240px penalty)
	var shielded_e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	entities.add_child(shielded_e)
	shielded_e.position = Vector2(620.0, 500.0)
	shielded_e.setup_from_dict({"id": "grunt", "hp": 200, "atk": 5, "speed": 60.0}, 340.0)
	shielded_e.apply_elite("shielded")

	var open_e: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	entities.add_child(open_e)
	open_e.position = Vector2(720.0, 500.0)
	open_e.setup_from_dict({"id": "grunt", "hp": 200, "atk": 5, "speed": 60.0}, 340.0)

	var picked: EnemyBase = turret._find_target()
	_check(picked == open_e, "smart turret prefers unshielded enemy over shielded elite at similar distance")

	# Mid-flight retarget: primary dies before _resolve_hit -> hits nearby fallback enemy
	var primary: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	entities.add_child(primary)
	primary.position = Vector2(850.0, 560.0)
	primary.setup_from_dict({"id": "grunt", "hp": 50, "atk": 5, "speed": 60.0}, 340.0)
	primary.state = EnemyBase.State.DEAD

	var neighbor: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	entities.add_child(neighbor)
	neighbor.position = Vector2(960.0, 560.0)
	neighbor.setup_from_dict({"id": "grunt", "hp": 200, "atk": 5, "speed": 60.0}, 340.0)
	var neighbor_hp_before: int = neighbor.current_hp

	turret._resolve_hit(primary, primary.global_position)
	_check(turret.retarget_count == 1, "turret increments retarget_count when primary died mid-flight")
	_check(neighbor.current_hp < neighbor_hp_before, "retargeted turret shot damages nearby living enemy")

	turret.queue_free()
	entities.queue_free()
	projs.queue_free()
	await get_tree().process_frame


func _test_archer_reload_cue_and_spread() -> void:
	var projs := Node2D.new()
	add_child(projs)
	var archer: Archer = ARCHER_SCENE.instantiate() as Archer
	add_child(archer)
	archer.position = Vector2(200.0, 540.0)
	archer.projectiles_container = projs
	archer.configure_from_loadout({
		"weapon_id": "hunter_bow",
		"damage": 20,
		"fire_interval": 0.40,
		"arrow_speed": 2000.0,
		"arrow_count": 3,
		"multishot_scale": 0.68,
		"knockback": 10.0,
	})
	await get_tree().process_frame

	_check(archer._nocked_bolt != null and archer._nocked_bolt.visible, "reload cue visible when archer is ready")
	archer._pending_tap_shot = true
	archer._process(0.05)
	_check(projs.get_child_count() == 3, "3-arrow volley spawned")
	_check(not archer._nocked_bolt.visible, "reload cue hides right after firing")

	# Check tighter multishot spread (2.6 deg between adjacent arrows)
	var angles: Array[float] = []
	for child in projs.get_children():
		if child is Arrow:
			var a: Arrow = child as Arrow
			angles.append(rad_to_deg(a.rotation))
			_check(is_equal_approx(a.hit_scale, 0.68), "arrow receives multishot_scale as hit_scale")
	angles.sort()
	_check(angles.size() == 3 and absf((angles[1] - angles[0]) - CombatFeel.MULTISHOT_SPREAD_DEG) < 0.05, "multishot fan uses CombatFeel.MULTISHOT_SPREAD_DEG")

	# After cooldown elapses, reload cue reappears
	archer._process(0.45)
	_check(archer._nocked_bolt.visible, "reload cue reappears once cooldown completes")

	archer.queue_free()
	projs.queue_free()
	await get_tree().process_frame
