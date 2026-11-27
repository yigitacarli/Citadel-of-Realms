extends Node

var _passed: int = 0
var _failed: int = 0
var _deaths: int = 0
var _attacks: int = 0
var _impact_frames: Array[int] = []
var _clears: int = 0
var _observed_sprite: AnimatedSprite2D


func _ready() -> void:
	await _test_boss()
	await _test_last_boss_death()
	print("Forest boss animation tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [" + description + "]")


func _new_boss() -> EnemyBase:
	var enemy := preload("res://scenes/enemies/boss_forest.tscn").instantiate() as EnemyBase
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.position = Vector2(1000.0, 500.0)
	var data: Dictionary = DataDB.get_enemy("boss_forest")
	data["hp"] = 30
	data["attack_interval"] = 1.2
	enemy.setup_from_dict(data, 260.0)
	return enemy


func _animated_visual(enemy: EnemyBase) -> AnimatedSprite2D:
	for child: Node in enemy.get_node("Visual").get_children():
		if child is AnimatedSprite2D:
			return child as AnimatedSprite2D
	return null


func _test_boss() -> void:
	var enemy := _new_boss()
	var sprite := _animated_visual(enemy)
	var behavior := BossBehavior.new()
	add_child(behavior)
	behavior.set_process(false)
	behavior.attach(enemy, "Forest Boss")
	_check(enemy.get_node_or_null("BossGroundShadow") != null, "boss behavior creates ground shadow")
	_check(enemy.get_node_or_null("Visual/GroundShadow") == null, "boss does not add second ground shadow")
	_check(not enemy.get_node("Visual/Shadow").visible, "legacy boss shadow hidden")
	behavior._begin_charge()
	_check(behavior.is_charging, "boss behavior can charge")
	behavior._interrupt_charge()
	_check(not behavior.is_charging, "boss charge can be interrupted")
	enemy._chill_timer = 0.0
	enemy._chill_ratio = 0.0
	_check(enemy.enemy_id == "boss_forest" and not enemy.ranged and not enemy.flying, "forest boss inherited scene uses forest boss data")
	_check(sprite != null and sprite.visible, "forest boss inherited scene has animated sprite")
	if sprite == null:
		enemy.queue_free()
		return
	_check(not enemy._sprite.visible, "forest boss hides legacy static sprite")
	for anim: String in ["walk", "attack", "death"]:
		var exists: bool = sprite.sprite_frames.has_animation(anim)
		_check(exists, anim + " animation exists")
		if not exists:
			continue
		var expected_count: int = 4 if anim == "death" else 8
		_check(sprite.sprite_frames.get_frame_count(anim) == expected_count, anim + " frame count")
		for index in expected_count:
			var texture: Texture2D = sprite.sprite_frames.get_frame_texture(anim, index)
			_check(texture is AtlasTexture, anim + " frame %d has atlas" % index)
			if texture is AtlasTexture:
				var atlas := texture as AtlasTexture
				var rows: float = 1.0 if anim == "death" else 2.0
				var size: Vector2 = atlas.atlas.get_size() / Vector2(4.0, rows)
				var expected := Rect2(float(index % 4) * size.x, float(index / 4) * size.y, size.x, size.y)
				_check(atlas.region.is_equal_approx(expected), anim + " frame %d region" % index)

	var frames_seen: Dictionary = {}
	for index in 150:
		enemy._physics_process(1.0 / 120.0)
		frames_seen[sprite.frame] = true
	for index in 8:
		_check(frames_seen.has(index), "walk reaches frame %d" % index)
	var old_pos: Vector2 = enemy.position
	var old_frame: int = sprite.frame
	enemy.battle_frozen = true
	enemy._physics_process(0.5)
	_check(enemy.position == old_pos and sprite.frame == old_frame, "battle freeze pauses forest boss")
	enemy.battle_frozen = false
	enemy.apply_freeze(1.0)
	enemy._physics_process(0.05)
	old_pos = enemy.position
	old_frame = sprite.frame
	enemy._physics_process(0.3)
	_check(enemy.position == old_pos and sprite.frame == old_frame, "freeze effect pauses forest boss")
	enemy._freeze_timer = 0.0

	enemy.position.x = enemy.wall_stop_x
	enemy._physics_process(0.01)
	enemy._physics_process(0.01)
	_check(enemy.state == EnemyBase.State.ATTACK and sprite.animation == "attack", "forest boss attacks at wall")
	_observed_sprite = sprite
	enemy.attacked_wall.connect(_on_attack)
	var attack_frames: Dictionary = {}
	for index in 320:
		enemy._physics_process(1.0 / 120.0)
		attack_frames[sprite.frame] = true
	for index in 8:
		_check(attack_frames.has(index), "attack reaches frame %d" % index)
	_check(_attacks >= 2, "forest boss attack repeats")
	for frame: int in _impact_frames:
		_check(frame == 4, "wall damage lands on impact frame")

	enemy.died.connect(_on_death)
	_check(enemy.take_hit(10000), "lethal hit accepted")
	_check(not enemy.take_hit(10000) and _deaths == 1, "death emitted exactly once")
	enemy._physics_process(0.21)
	_check(sprite.animation == "death" and sprite.frame == 1, "forest boss death advances to frame 1")
	enemy._physics_process(0.2)
	_check(sprite.frame == 2, "forest boss death advances to frame 2")
	enemy._physics_process(0.2)
	_check(sprite.frame == 3, "forest boss death reaches final frame")
	await get_tree().process_frame
	_check(enemy._collision.disabled, "dead forest boss collision disabled")
	behavior.queue_free()
	enemy.queue_free()
	await get_tree().process_frame


func _test_last_boss_death() -> void:
	var spawner := WaveSpawner.new()
	add_child(spawner)
	spawner.set_process(false)
	spawner._running = true
	spawner._waves = [{}]
	spawner._current_wave = 0
	spawner._alive_count = 1
	spawner.all_waves_cleared.connect(_on_clear)
	var enemy := _new_boss()
	enemy.died.connect(spawner._on_enemy_died)
	enemy.take_hit(10000)
	spawner._process(0.01)
	_check(_clears == 0 and spawner._alive_count == 1, "last forest boss waits for death animation")
	await get_tree().create_timer(0.4).timeout
	spawner._process(0.01)
	_check(_clears == 0, "victory remains pending during death")
	await get_tree().create_timer(0.5).timeout
	spawner._process(0.01)
	_check(_clears == 1 and spawner._alive_count == 0, "victory follows forest boss death once")
	enemy.queue_free()
	spawner.queue_free()
	await get_tree().process_frame


func _on_death(_enemy: EnemyBase, _gold: int) -> void:
	_deaths += 1


func _on_attack(_damage: int, _heavy: bool, _attacker: EnemyBase) -> void:
	_attacks += 1
	_impact_frames.append(_observed_sprite.frame)


func _on_clear() -> void:
	_clears += 1
