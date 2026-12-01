extends Node

const ENEMY_BASE_SCENE: PackedScene = preload("res://scenes/enemies/enemy_base.tscn")

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var realms: Array[Dictionary] = DataDB.get_all_realms()
	_check(realms.size() == 8, "DataDB has 8 realms")

	for realm in realms:
		var rid: String = str(realm.get("id", ""))
		var ids: Array[String] = []
		for e in (realm.get("enemies", []) as Array):
			ids.append(str(e))
		var boss_id: String = str(realm.get("boss", ""))
		if not boss_id.is_empty():
			ids.append(boss_id)
		_check(ids.size() == 6, "Realm %s has 6 distinct units (5 enemies + 1 boss)" % rid)

		for eid in ids:
			var data: Dictionary = DataDB.get_enemy(eid)
			_check(not data.is_empty(), "DataDB defines enemy %s" % eid)
			if data.is_empty():
				continue
			var scene_path: String = str(data.get("scene", "res://scenes/enemies/enemy_base.tscn"))
			var packed: PackedScene = load(scene_path) as PackedScene
			_check(packed != null, "Scene loads for %s" % eid)
			if packed == null:
				continue
			var enemy: EnemyBase = packed.instantiate() as EnemyBase
			add_child(enemy)
			enemy.set_physics_process(false)
			enemy.setup_from_dict(data, 265.0)
			_check(enemy.has_sprite_animation(), "Animated sprite loads for %s" % eid)
			var anim: AnimatedSprite2D = enemy._active_animation()
			if anim != null and anim.sprite_frames != null:
				_check(anim.sprite_frames.get_frame_count("walk") == 8, "%s walk has 8 frames" % eid)
				_check(anim.sprite_frames.get_frame_count("attack") == 8, "%s attack has 8 frames" % eid)
				_check(anim.sprite_frames.get_frame_count("death") == 4, "%s death has 4 frames" % eid)
			enemy.queue_free()

	print("All 8 realms enemy tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)
