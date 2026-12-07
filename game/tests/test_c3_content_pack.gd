extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	_test_c3_encounters_and_cycle1_complete()
	print("C3 Content Pack (Steampunk/Cyberpunk/Cosmic — Cycle 1 Complete) tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_c3_encounters_and_cycle1_complete() -> void:
	for cfg in [
		{"realm": "steampunk", "start": 51, "end": 60, "boss": "boss_steampunk", "pers": "barrage"},
		{"realm": "cyberpunk", "start": 61, "end": 70, "boss": "boss_cyberpunk", "pers": "dasher"},
		{"realm": "cosmic", "start": 71, "end": 80, "boss": "boss_cosmic", "pers": "barrage"},
	]:
		var r: String = str(cfg["realm"])
		var cnt: int = 0
		var sig: int = 0
		for enc in DataDB.get_all_encounters():
			if r in (enc.get("realms", []) as Array):
				cnt += 1
				if "signature" in (enc.get("tags", []) as Array):
					sig += 1
		_check(cnt >= 10 and sig >= 2, "C3 %s has >=10 encounters & >=2 signatures (%d, sig=%d)" % [r, cnt, sig])

		var used: Dictionary = {}
		for n in range(int(cfg["start"]), int(cfg["end"]) + 1):
			var st: Dictionary = StageGenerator.build(n, DataDB)
			for eid in (st.get("encounters_used", []) as Array):
				if str(eid).begins_with(r + "_"):
					used[str(eid)] = true
		_check(used.size() >= 6, "Stages %d-%d draw rich %s variety (%d distinct)" % [int(cfg["start"]), int(cfg["end"]), r, used.size()])

		var boss_st: Dictionary = StageGenerator.build(int(cfg["end"]), DataDB)
		_check(str(boss_st.get("boss", "")) == str(cfg["boss"]), "Stage %d boss is %s" % [int(cfg["end"]), str(cfg["boss"])])
		var bcfg: Dictionary = DataDB.get_boss(str(cfg["boss"]))
		_check(str(bcfg.get("personality", "")) == str(cfg["pers"]), "%s personality is %s" % [str(cfg["boss"]), str(cfg["pers"])])
		_check(not DataDB.get_trophy(str(bcfg.get("trophy", ""))).is_empty(), "%s trophy is valid" % str(cfg["boss"]))

	# Verify ALL 8 Cycle 1 realms now have >= 10 dedicated encounters each!
	for r_id in ["forest", "desert", "snow", "volcano", "shadow", "steampunk", "cyberpunk", "cosmic"]:
		var r_cnt: int = 0
		for enc in DataDB.get_all_encounters():
			if r_id in (enc.get("realms", []) as Array):
				r_cnt += 1
		_check(r_cnt >= 10, "Cycle 1 realm '%s' has >=10 dedicated encounters (%d)" % [r_id, r_cnt])
