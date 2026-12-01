extends Node

@export var enemy_id: String = ""
var _passed: int = 0
var _failed: int = 0
var _deaths: int = 0
var _clears: int = 0
var _impact_frames: Array[int] = []
var _sprite: AnimatedSprite2D


func _ready() -> void:
	await _test_enemy()
	await _test_last_enemy()
	if enemy_id == "boss_desert":
		_test_desert_stages()
	print("%s animation tests: %d passed, %d failed" % [enemy_id, _passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL %s: %s" % [enemy_id, description])


func _new_enemy() -> EnemyBase:
	var data: Dictionary = DataDB.get_enemy(enemy_id)
	_check(not data.is_empty(), "data exists")
	if data.is_empty():
		return null
	var scene_path: String = str(data.get("scene", ""))
	_check(scene_path == "res://scenes/enemies/%s.tscn" % enemy_id, "data uses the dedicated scene")
	var scene := load(scene_path) as PackedScene
	_check(scene != null, "scene loads")
	if scene == null:
		return null
	var enemy := scene.instantiate() as EnemyBase
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.position = Vector2(1000.0, 500.0)
	data["hp"] = 30
	data["attack_interval"] = 1.2
	enemy.setup_from_dict(data, 260.0)
	return enemy


func _find_sprite(enemy: EnemyBase) -> AnimatedSprite2D:
	for child: Node in enemy.get_node("Visual").get_children():
		if child is AnimatedSprite2D:
			return child as AnimatedSprite2D
	return null


func _test_enemy() -> void:
	var enemy := _new_enemy()
	if enemy == null:
		return
	_sprite = _find_sprite(enemy)
	_check(enemy.enemy_id == enemy_id, "correct enemy instantiated")
	_check(enemy.flying == (enemy_id == "desert_flyer"), "flying flag")
	_check(enemy.ranged == (enemy_id == "desert_ranged"), "ranged flag")
	_check(enemy.is_heavy == (enemy_id in ["desert_tank", "boss_desert"]), "heavy flag")
	_check(_sprite != null and _sprite.visible and not enemy._sprite.visible, "animated visual replaces old sprite")
	if _sprite == null:
		enemy.queue_free()
		return
	for anim: String in ["walk", "attack", "death"]:
		var exists: bool = _sprite.sprite_frames.has_animation(anim)
		_check(exists, anim + " exists")
		if not exists:
			continue
		var count: int = 4 if anim == "death" else 8
		_check(_sprite.sprite_frames.get_frame_count(anim) == count, anim + " frame count")
		for index in count:
			var frame: Texture2D = _sprite.sprite_frames.get_frame_texture(anim, index)
			_check(frame is AtlasTexture, anim + " atlas frame")
			if frame is AtlasTexture:
				var atlas := frame as AtlasTexture
				var dimensions: Vector2 = atlas.atlas.get_size()
				var expected_size := Vector2(1024, 340 if anim == "death" else 512)
				_check(dimensions == expected_size, anim + " image dimensions")
				var size := dimensions / Vector2(4.0, 1.0 if anim == "death" else 2.0)
				var expected := Rect2(float(index % 4) * size.x, float(index / 4) * size.y, size.x, size.y)
				_check(atlas.region.is_equal_approx(expected), anim + " cell coordinates")
	_check(_sprite.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "linear mipmap filtering")
	var frames_seen: Dictionary = {}
	for index in 150:
		enemy._physics_process(1.0 / 120.0)
		frames_seen[_sprite.frame] = true
	for index in 8:
		_check(frames_seen.has(index), "walk reaches frame %d" % index)
	var old_pos: Vector2 = enemy.position
	var old_frame: int = _sprite.frame
	enemy.battle_frozen = true
	enemy._physics_process(0.5)
	_check(enemy.position == old_pos and _sprite.frame == old_frame, "battle freeze pauses")
	enemy.battle_frozen = false
	enemy.position.x = enemy.wall_stop_x
	enemy._physics_process(0.01)
	enemy._physics_process(0.01)
	_check(enemy.state == EnemyBase.State.ATTACK, "enemy attacks in range")
	if enemy.ranged:
		enemy.fired_projectile.connect(_on_projectile)
	else:
		enemy.attacked_wall.connect(_on_attack)
	var attack_frames: Dictionary = {}
	for index in 320:
		enemy._physics_process(1.0 / 120.0)
		attack_frames[_sprite.frame] = true
	for index in 8:
		_check(attack_frames.has(index), "attack reaches frame %d" % index)
	_check(_impact_frames.size() >= 2, "attack signal repeats")
	for frame: int in _impact_frames:
		_check(frame == 4, "attack signal aligns with impact")
	if enemy_id == "desert_flyer":
		_check(enemy.get_node_or_null("Visual/Shadow") != null, "flyer ground shadow exists")
	if enemy_id == "boss_desert":
		var behavior := BossBehavior.new()
		add_child(behavior)
		behavior.set_process(false)
		behavior.attach(enemy, "Boss")
		_check(enemy.get_node_or_null("BossGroundShadow") != null, "boss behavior adds ground shadow")
		_check(enemy.get_node_or_null("Visual/GroundShadow") == null, "boss avoids duplicate ground shadow")
		behavior.queue_free()
	enemy.died.connect(_on_death)
	_check(enemy.take_hit(10000), "lethal hit accepted")
	_check(not enemy.take_hit(10000) and _deaths == 1, "death emitted once")
	for index in range(1, 4):
		enemy._physics_process(0.21)
		_check(_sprite.animation == "death" and _sprite.frame == index, "death reaches frame %d" % index)
	await get_tree().process_frame
	_check(enemy._collision.disabled, "dead enemy collision disabled")
	enemy.queue_free()
	await get_tree().process_frame


func _test_last_enemy() -> void:
	var enemy := _new_enemy()
	if enemy == null:
		return
	var spawner := WaveSpawner.new()
	add_child(spawner)
	spawner.set_process(false)
	spawner._running = true
	spawner._waves = [{}]
	spawner._current_wave = 0
	spawner._alive_count = 1
	spawner.all_waves_cleared.connect(_on_clear)
	enemy.died.connect(spawner._on_enemy_died)
	enemy.take_hit(10000)
	spawner._process(0.01)
	_check(_clears == 0 and spawner._alive_count == 1, "victory waits for death animation")
	await get_tree().create_timer(0.9).timeout
	spawner._process(0.01)
	_check(_clears == 1 and spawner._alive_count == 0, "victory follows death")
	enemy.queue_free()
	spawner.queue_free()
	await get_tree().process_frame


func _on_projectile(_start: Vector2, _damage: int, _heavy: bool) -> void:
	_impact_frames.append(_sprite.frame)


func _on_attack(_damage: int, _heavy: bool, _attacker: EnemyBase) -> void:
	_impact_frames.append(_sprite.frame)


func _on_death(_enemy: EnemyBase, _gold: int) -> void:
	_deaths += 1


func _on_clear() -> void:
	_clears += 1


func _test_desert_stages() -> void:
	var allowed: Array[String] = ["desert_grunt", "desert_runner", "desert_flyer", "desert_ranged", "desert_tank"]
	var spawner := WaveSpawner.new()
	add_child(spawner)
	spawner.set_process(false)
	for stage_id in range(11, 21):
		var stage: Dictionary = DataDB.get_stage(stage_id)
		_check(str(stage.get("world", "")) == "desert", "stage %d belongs to desert" % stage_id)
		_check(str(stage.get("boss")) == "boss_desert" if stage_id == 20 else stage.get("boss") == null, "stage %d boss" % stage_id)
		spawner.start_stage(stage_id)
		for wave_index in range(spawner._waves.size()):
			if wave_index > 0:
				spawner._begin_next_wave()
			for entry: Dictionary in spawner._spawn_queue:
				var queued: String = str(entry.get("enemy", ""))
				_check(queued in allowed or (stage_id == 20 and queued == "boss_desert"), "stage %d formation uses desert roster" % stage_id)
	spawner.queue_free()
