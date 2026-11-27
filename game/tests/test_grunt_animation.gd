extends Node

var _passed: int = 0
var _failed: int = 0
var _deaths: int = 0
var _attacks: int = 0
var _attack_impact_frames: Array[int] = []
var _clears: int = 0


func _ready() -> void:
	await _test_grunt()
	await _test_other_enemy()
	await _test_wave_completion()
	await _test_restart_during_death()
	print("Grunt animation tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [" + description + "]")


func _new_enemy(id: String) -> EnemyBase:
	var enemy: EnemyBase = preload("res://scenes/enemies/enemy_base.tscn").instantiate() as EnemyBase
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.position = Vector2(1000.0, 500.0)
	enemy.setup_from_dict({"id": id, "hp": 30, "attack_interval": 1.2}, 260.0)
	return enemy


func _test_grunt() -> void:
	var enemy := _new_enemy("grunt")
	var sprite: AnimatedSprite2D = enemy._grunt_animation
	_check(sprite != null and sprite.visible, "grunt has visible animated sprite")
	if sprite == null:
		enemy.queue_free()
		return
	_check(not enemy._sprite.visible, "grunt hides old sprite")
	for anim: String in ["walk", "attack", "death"]:
		var has_anim: bool = sprite.sprite_frames.has_animation(anim)
		_check(has_anim, anim + " animation exists")
		if has_anim:
			var frame_count: int = 4 if anim == "death" else 8
			_check(sprite.sprite_frames.get_frame_count(anim) == frame_count, anim + " frame count")
			for i in range(frame_count):
				var frame_texture: Texture2D = sprite.sprite_frames.get_frame_texture(anim, i)
				_check(frame_texture is AtlasTexture, anim + " frame %d loads as atlas" % i)
				if frame_texture is AtlasTexture:
					var atlas: AtlasTexture = frame_texture as AtlasTexture
					var rows: int = 1 if anim == "death" else 2
					var cell: Vector2 = atlas.atlas.get_size() / Vector2(4.0, float(rows))
					var expected := Rect2(float(i % 4) * cell.x, float(i / 4) * cell.y, cell.x, cell.y)
					_check(atlas.region.is_equal_approx(expected), anim + " frame %d atlas region" % i)

	var walk_frames: Dictionary = {}
	for i in range(150):
		enemy._physics_process(1.0 / 120.0)
		walk_frames[sprite.frame] = true
	for i in range(8):
		_check(walk_frames.has(i), "walk reaches frame %d" % i)

	var walk_pos := enemy.position
	var walk_frame := sprite.frame
	enemy.battle_frozen = true
	enemy._physics_process(0.5)
	_check(enemy.position == walk_pos and sprite.frame == walk_frame, "battle freeze pauses movement and frame")
	enemy.battle_frozen = false
	enemy.apply_freeze(1.0)
	enemy._physics_process(0.05)
	var frozen_frame := sprite.frame
	var frozen_pos := enemy.position
	enemy._physics_process(0.3)
	_check(sprite.frame == frozen_frame and enemy.position == frozen_pos, "freeze effect pauses movement and frame")
	enemy._freeze_timer = 0.0

	enemy.position.x = enemy.wall_stop_x
	enemy._physics_process(0.01)
	enemy._physics_process(0.01)
	_check(enemy.state == EnemyBase.State.ATTACK and sprite.animation == "attack", "wall changes walk to attack")
	enemy.attacked_wall.connect(_on_attack)
	_attacks = 0
	_attack_impact_frames.clear()
	var attack_frames: Dictionary = {}
	for i in range(320):
		enemy._physics_process(1.0 / 120.0)
		attack_frames[sprite.frame] = true
	for i in range(8):
		_check(attack_frames.has(i), "attack reaches frame %d" % i)
	_check(_attacks >= 2, "attack repeats on its interval")
	_check(_attacks == _attack_impact_frames.size(), "one recorded impact per attack signal")
	for impact_frame: int in _attack_impact_frames:
		_check(impact_frame == 5, "damage coincides with attack impact frame")

	enemy.died.connect(_on_death)
	_check(enemy.take_hit(10000), "lethal hit accepted")
	_check(not enemy.take_hit(10000) and _deaths == 1, "death signal emitted once")
	enemy._physics_process(0.21)
	_check(sprite.animation == "death" and sprite.frame >= 1, "death animation advances")
	await get_tree().process_frame
	_check(enemy._collision.disabled, "dead enemy collision disabled")
	enemy.queue_free()
	await get_tree().process_frame


func _test_other_enemy() -> void:
	var enemy := _new_enemy("unanimated_test_enemy")
	_check(enemy._grunt_animation == null and enemy._sprite.visible, "other enemies retain original sprite")
	var old_x: float = enemy.position.x
	enemy._physics_process(0.1)
	_check(enemy.position.x < old_x, "other enemy still walks")
	enemy.queue_free()
	await get_tree().process_frame


func _on_death(_enemy: EnemyBase, _gold: int) -> void:
	_deaths += 1


func _on_attack(_damage: int, _heavy: bool, _enemy: EnemyBase) -> void:
	_attacks += 1
	_attack_impact_frames.append(_enemy._grunt_animation.frame)


func _test_wave_completion() -> void:
	var spawner := WaveSpawner.new()
	add_child(spawner)
	spawner.set_process(false)
	spawner._running = true
	spawner._waves = [{}]
	spawner._current_wave = 0
	spawner._alive_count = 1
	spawner.all_waves_cleared.connect(_on_clear)
	var enemy := _new_enemy("grunt")
	enemy.died.connect(spawner._on_enemy_died)
	enemy.take_hit(10000)
	spawner._process(0.01)
	_check(_clears == 0 and spawner._alive_count == 1, "last grunt delays victory")
	await get_tree().create_timer(0.4).timeout
	spawner._process(0.01)
	_check(_clears == 0, "victory remains pending during death")
	await get_tree().create_timer(0.5).timeout
	spawner._process(0.01)
	_check(_clears == 1 and spawner._alive_count == 0, "victory follows death delay once")
	enemy.queue_free()
	spawner.queue_free()
	await get_tree().process_frame


func _test_restart_during_death() -> void:
	var spawner := WaveSpawner.new()
	add_child(spawner)
	spawner.set_process(false)
	spawner._running = true
	spawner._alive_count = 1
	var enemy := _new_enemy("grunt")
	enemy.died.connect(spawner._on_enemy_died)
	enemy.take_hit(10000)
	spawner.start_stage(1)
	spawner._alive_count = 1
	await get_tree().create_timer(0.9).timeout
	_check(spawner._alive_count == 1, "old death timer cannot decrement new stage")
	enemy.queue_free()
	spawner.queue_free()
	await get_tree().process_frame


func _on_clear() -> void:
	_clears += 1
