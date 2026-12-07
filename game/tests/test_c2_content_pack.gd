extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	_test_c2_encounters_and_realms()
	_test_c2_bosses_and_big_boss_50()
	print("C2 Content Pack (Snow/Volcano/Shadow) tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_c2_encounters_and_realms() -> void:
	for cfg in [
		{"realm": "snow", "start": 21, "end": 30, "boss": "boss_snow", "pers": "barrier"},
		{"realm": "volcano", "start": 31, "end": 40, "boss": "boss_volcano", "pers": "dasher"},
		{"realm": "shadow", "start": 41, "end": 50, "boss": "boss_shadow", "pers": "summoner"},
	]:
		var r: String = str(cfg["realm"])
		var cnt: int = 0
		var sig: int = 0
		var has_hopper: bool = false
		var has_seed: bool = false
		for enc in DataDB.get_all_encounters():
			if r in (enc.get("realms", []) as Array):
				cnt += 1
				if "signature" in (enc.get("tags", []) as Array):
					sig += 1
				for sp in (enc.get("spawns", []) as Array):
					var arch: String = str((sp as Dictionary).get("archetype", ""))
					if arch == "hopper":
						has_hopper = true
					elif arch == "seed_turret":
						has_seed = true
		_check(cnt >= 10 and sig >= 2, "C2 %s has >=10 encounters & >=2 signatures (%d, sig=%d)" % [r, cnt, sig])
		_check(has_hopper and has_seed, "C2 %s integrates both hopper and seed_turret archetypes" % r)

		var used: Dictionary = {}
		var arch_spawned: int = 0
		for n in range(int(cfg["start"]), int(cfg["end"]) + 1):
			var st: Dictionary = StageGenerator.build(n, DataDB)
			for eid in (st.get("encounters_used", []) as Array):
				if str(eid).begins_with(r + "_"):
					used[str(eid)] = true
			for w in (st.get("waves", []) as Array):
				for sp in ((w as Dictionary).get("timed_spawns", []) as Array):
					if not str((sp as Dictionary).get("archetype", "")).is_empty():
						arch_spawned += 1
		_check(used.size() >= 6, "Stages %d-%d showcase rich %s variety (%d distinct)" % [int(cfg["start"]), int(cfg["end"]), r, used.size()])
		_check(arch_spawned >= 4, "Stages %d-%d queue P4 archetype units (%d)" % [int(cfg["start"]), int(cfg["end"]), arch_spawned])

		var boss_st: Dictionary = StageGenerator.build(int(cfg["end"]), DataDB)
		_check(str(boss_st.get("boss", "")) == str(cfg["boss"]), "Stage %d boss is %s" % [int(cfg["end"]), str(cfg["boss"])])
		var bcfg: Dictionary = DataDB.get_boss(str(cfg["boss"]))
		_check(str(bcfg.get("personality", "")) == str(cfg["pers"]), "%s personality is %s" % [str(cfg["boss"]), str(cfg["pers"])])
		_check(not DataDB.get_trophy(str(bcfg.get("trophy", ""))).is_empty(), "%s trophy is valid" % str(cfg["boss"]))


func _test_c2_bosses_and_big_boss_50() -> void:
	var s50: Dictionary = StageGenerator.build(50, DataDB)
	_check(bool(s50.get("is_big_boss", false)), "Stage 50 marked as Big Boss")
	_check(str(s50.get("boss", "")) == "boss_shadow", "Stage 50 Big Boss is boss_shadow")
	_check(float(s50.get("boss_hp_mult", 1.0)) > float(s50.get("hp_mult", 1.0)) * 1.4, "Stage 50 Big Boss applies 1.6x HP bonus")
