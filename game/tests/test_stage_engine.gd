extends Node

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	_test_determinism()
	_test_validity_and_curves_1_to_2000()
	_test_diversity_and_coverage_report()
	_test_content_pack_1_forest_and_desert()
	_test_elites_runtime()
	print("StageEngine R4.1 + C1 tests finished: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL [%s]" % label)


func _test_determinism() -> void:
	for n in [1, 10, 77, 100, 500, 1234, 2000]:
		var a: Dictionary = StageGenerator.build(n, DataDB)
		var b: Dictionary = StageGenerator.build(n, DataDB)
		_check(JSON.stringify(a) == JSON.stringify(b), "Stage %d build is 100%% deterministic" % n)


func _test_validity_and_curves_1_to_2000() -> void:
	var prev_hp: float = 0.0
	var prev_atk: float = 0.0
	var prev_budget_by_slot: Dictionary = {}
	var bad_validity: int = 0
	var bad_duration: int = 0
	var bad_hp: int = 0
	var bad_atk: int = 0
	var bad_budget: int = 0
	var missing_enemy: String = ""

	for n in range(1, 2001):
		var st: Dictionary = StageGenerator.build(n, DataDB)
		var waves: Array = st.get("waves", []) as Array
		if waves.is_empty():
			bad_validity += 1
			continue

		for w in waves:
			var ts: Array = (w as Dictionary).get("timed_spawns", []) as Array
			if ts.is_empty():
				bad_validity += 1
			for sp in ts:
				var eid: String = str((sp as Dictionary).get("enemy", ""))
				if not DataDB.has_enemy(eid):
					bad_validity += 1
					missing_enemy = eid

		var slot: int = int(st.get("slot", 1))
		if slot == 10:
			var bid: String = str(st.get("boss", ""))
			if bid.is_empty() or not DataDB.has_enemy(bid):
				bad_validity += 1

		var role: Dictionary = DataDB.get_stage_rhythm(slot)
		var trange: Array = role.get("target_duration_s", [60, 120]) as Array
		var est: float = float(st.get("estimated_duration_s", 0.0))
		if est < float(trange[0]) * 0.85 or est > float(trange[1]) * 1.15:
			bad_duration += 1

		var hp_m: float = float(st.get("hp_mult", 0.0))
		var atk_m: float = float(st.get("atk_mult", 0.0))
		if hp_m <= prev_hp:
			bad_hp += 1
		if atk_m <= prev_atk:
			bad_atk += 1
		prev_hp = hp_m
		prev_atk = atk_m

		var budget: float = float(st.get("budget", 0.0))
		if prev_budget_by_slot.has(slot) and budget + 0.001 < float(prev_budget_by_slot[slot]):
			bad_budget += 1
		prev_budget_by_slot[slot] = budget

	_check(bad_validity == 0, "All 2000 stages valid with non-empty waves & valid enemies (errs=%d, missing='%s')" % [bad_validity, missing_enemy])
	_check(bad_duration == 0, "All 2000 stages within +-15%% of role duration (errs=%d)" % bad_duration)
	_check(bad_hp == 0, "hp_mult strictly increasing across stages 1..2000 (errs=%d)" % bad_hp)
	_check(bad_atk == 0, "atk_mult strictly increasing across stages 1..2000 (errs=%d)" % bad_atk)
	_check(bad_budget == 0, "same-slot budget never regresses across 1..2000 (errs=%d)" % bad_budget)

	# Verify special stage addresses beyond 500 cap
	var st50: Dictionary = StageGenerator.build(50, DataDB)
	var st100: Dictionary = StageGenerator.build(100, DataDB)
	var st1234: Dictionary = StageGenerator.build(1234, DataDB)
	_check(bool(st50.get("is_big_boss", false)) and not bool(st50.get("is_siege", false)), "stage 50 is big boss")
	_check(bool(st100.get("is_siege", false)), "stage 100 is Siege stage")
	_check(int(st1234.get("cycle", 0)) == 16 and int(st1234.get("id", 0)) == 1234, "stage 1234 builds cleanly in Cycle 16")


func _test_diversity_and_coverage_report() -> void:
	var low_diversity_windows: int = 0
	var used_global: Dictionary = {}
	for start_n in [1, 11, 21, 81, 161, 501, 1001]:
		var seen_window: Dictionary = {}
		for n in range(start_n, start_n + 10):
			var st: Dictionary = StageGenerator.build(n, DataDB)
			for eid in (st.get("encounters_used", []) as Array):
				seen_window[str(eid)] = true
				used_global[str(eid)] = true
		if seen_window.size() < 6:
			low_diversity_windows += 1
	_check(low_diversity_windows == 0, "Every sampled 10-stage window uses >= 6 distinct encounters (bad=%d)" % low_diversity_windows)

	var unused: Array[String] = []
	for enc in DataDB.get_all_encounters():
		var eid: String = str(enc["id"])
		if not used_global.has(eid):
			unused.append(eid)
	if not unused.is_empty():
		print("StageEngine report — unused encounters in sampled windows: ", unused)
	_check(used_global.size() >= 8, "Global encounter coverage healthy (%d encounters picked)" % used_global.size())


func _test_content_pack_1_forest_and_desert() -> void:
	var forest_cnt: int = 0
	var forest_sig: int = 0
	var desert_cnt: int = 0
	var desert_sig: int = 0
	var missing_q: int = 0
	for enc in DataDB.get_all_encounters():
		if str(enc.get("question", "")).strip_edges().is_empty():
			missing_q += 1
		var realms_arr: Array = enc.get("realms", []) as Array
		var tags_arr: Array = enc.get("tags", []) as Array
		if "forest" in realms_arr:
			forest_cnt += 1
			if "signature" in tags_arr:
				forest_sig += 1
		if "desert" in realms_arr:
			desert_cnt += 1
			if "signature" in tags_arr:
				desert_sig += 1

	_check(missing_q == 0, "Every encounter has a non-empty tactical question (missing=%d)" % missing_q)
	_check(forest_cnt >= 10 and forest_sig >= 2, "C1 Forest has >=10 encounters & >=2 signatures (%d, sig=%d)" % [forest_cnt, forest_sig])
	_check(desert_cnt >= 10 and desert_sig >= 2, "C1 Desert has >=10 encounters & >=2 signatures (%d, sig=%d)" % [desert_cnt, desert_sig])

	# Verify Stages 1-10 showcase Forest encounters & Stages 11-20 showcase Desert encounters
	var f_used: Dictionary = {}
	for n in range(1, 11):
		var st: Dictionary = StageGenerator.build(n, DataDB)
		for eid in (st.get("encounters_used", []) as Array):
			if str(eid).begins_with("forest_"):
				f_used[str(eid)] = true
	var d_used: Dictionary = {}
	for n in range(11, 21):
		var st: Dictionary = StageGenerator.build(n, DataDB)
		for eid in (st.get("encounters_used", []) as Array):
			if str(eid).begins_with("desert_"):
				d_used[str(eid)] = true
	_check(f_used.size() >= 6, "Stages 1-10 draw rich Forest pack variety (%d distinct forest encounters)" % f_used.size())
	_check(d_used.size() >= 6, "Stages 11-20 draw rich Desert pack variety (%d distinct desert encounters)" % d_used.size())

	# Recognisable slot roles across 1..10 and 11..20
	var s1: Dictionary = StageGenerator.build(1, DataDB)
	var s5: Dictionary = StageGenerator.build(5, DataDB)
	var s9: Dictionary = StageGenerator.build(9, DataDB)
	var s10: Dictionary = StageGenerator.build(10, DataDB)
	var s11: Dictionary = StageGenerator.build(11, DataDB)
	var s15: Dictionary = StageGenerator.build(15, DataDB)
	var s20: Dictionary = StageGenerator.build(20, DataDB)
	_check((s5["waves"] as Array).size() == 2 and (s9["waves"] as Array).size() == 6, "Slot 5 Rush (2 waves) vs Slot 9 Endurance (6 waves) recognisable")
	_check(str(s1["role"]) == "intro" and str(s5["role"]) == "rush" and str(s9["role"]) == "endurance" and str(s10["role"]) == "boss", "Forest slot roles distinct")
	_check(str(s11["role"]) == "intro" and str(s15["role"]) == "rush" and str(s20["role"]) == "boss", "Desert slot roles distinct")
	_check(str(s10.get("boss", "")) == "boss_forest" and str(s20.get("boss", "")) == "boss_desert", "Stage 10=boss_forest, Stage 20=boss_desert")

	# Verify both C1 bosses have telegraph, weak_window, adds, and trophy
	for bid in ["boss_forest", "boss_desert"]:
		var bcfg: Dictionary = DataDB.get_boss(bid)
		_check(not (bcfg.get("telegraph", {}) as Dictionary).is_empty(), "%s has telegraph config" % bid)
		_check(not (bcfg.get("weak_window", {}) as Dictionary).is_empty(), "%s has weak_window config" % bid)
		_check(not (bcfg.get("adds", []) as Array).is_empty(), "%s has adds config" % bid)
		var tid: String = str(bcfg.get("trophy", ""))
		_check(not DataDB.get_trophy(tid).is_empty(), "%s trophy (%s) valid" % [bid, tid])


func _test_elites_runtime() -> void:
	var st6: Dictionary = StageGenerator.build(6, DataDB)
	var elite_count: int = 0
	for w in (st6.get("waves", []) as Array):
		for sp in ((w as Dictionary).get("timed_spawns", []) as Array):
			if bool((sp as Dictionary).get("elite", false)):
				elite_count += 1
	_check(elite_count >= 1, "Stage 6 (elite_mix slot) spawns >= 1 elite (got %d)" % elite_count)

	# Verify shielded elite intercepts first 3 hits
	var packed: PackedScene = load("res://scenes/enemies/grunt.tscn") as PackedScene
	var e: EnemyBase = packed.instantiate() as EnemyBase
	add_child(e)
	e.setup_from_dict(DataDB.get_enemy("grunt"), 260.0)
	var base_hp: int = e.max_hp
	e.apply_elite("shielded")
	_check(e.max_hp == base_hp * 3, "Elite triples HP (%d == %d)" % [e.max_hp, base_hp * 3])
	var hp_before: int = e.current_hp
	e.take_hit(50)
	e.take_hit(50)
	e.take_hit(50)
	_check(e.current_hp == hp_before, "Shielded elite absorbs first 3 hits")
	e.take_hit(50)
	_check(e.current_hp < hp_before, "4th hit damages shielded elite after shield breaks")
	e.queue_free()
