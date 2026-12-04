class_name DataValidator
extends RefCounted

const VALID_CURRENCIES: Array[String] = ["gold", "gems"]
const ROLE_TOKENS: Array[String] = ["grunt", "runner", "flyer", "ranged", "tank", "signature"]


static func validate_all(db: Node) -> Array[String]:
	var errors: Array[String] = []
	_check_enemies(db, errors)
	_check_realms(db, errors)
	_check_upgrades(db, errors)
	_check_shop_items(db, errors)
	_check_trophies_and_bosses(db, errors)
	_check_unlocks(db, errors)
	_check_stage_tables(db, errors)
	_check_encounters(db, errors)
	return errors


static func _check_enemies(db: Node, errors: Array[String]) -> void:
	var ids: Array[String] = db.get_all_enemy_ids()
	if ids.is_empty():
		errors.append("enemies.json is empty")
		return
	for eid in ids:
		var e: Dictionary = db.get_enemy(eid)
		var scene_path: String = str(e.get("scene", ""))
		if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
			errors.append("enemy '%s' references missing scene '%s'" % [eid, scene_path])


static func _check_realms(db: Node, errors: Array[String]) -> void:
	var realms: Array[Dictionary] = db.get_all_realms()
	if realms.size() != 8:
		errors.append("expected 8 realms, got %d" % realms.size())
	for r in realms:
		var rid: String = str(r.get("id", ""))
		var boss_id: String = str(r.get("boss", ""))
		if not db.has_enemy(boss_id):
			errors.append("realm '%s' boss '%s' missing from enemies.json" % [rid, boss_id])
		for eid in (r.get("enemies", []) as Array):
			if not db.has_enemy(str(eid)):
				errors.append("realm '%s' enemy '%s' missing from enemies.json" % [rid, str(eid)])


static func _check_upgrades(db: Node, errors: Array[String]) -> void:
	var upgs: Array[Dictionary] = db.get_all_upgrades()
	if upgs.size() != 8:
		errors.append("upgrades.json must define 8 stats, got %d" % upgs.size())
	for u in upgs:
		var id: String = str(u.get("id", ""))
		if str(u.get("currency", "")) != "gold":
			errors.append("upgrade '%s' must use gold currency" % id)


static func _check_shop_items(db: Node, errors: Array[String]) -> void:
	for pair in [
		["weapon", db.get_all_weapons()],
		["turret", db.get_all_turrets()],
		["skill", db.get_all_skills()],
		["moat", db.get_all_moats()],
	]:
		var kind: String = str(pair[0])
		for item in (pair[1] as Array[Dictionary]):
			var id: String = str(item.get("id", ""))
			if item.has("evolve_material") or item.has("evolves_to"):
				errors.append("%s '%s' still has retired evolve field" % [kind, id])
			var price: Variant = item.get("price", null)
			if not (price is Dictionary):
				errors.append("%s '%s' missing price object" % [kind, id])
			else:
				var cur: String = str((price as Dictionary).get("currency", ""))
				if not (cur in VALID_CURRENCIES):
					errors.append("%s '%s' has invalid price currency '%s'" % [kind, id, cur])
			if int(item.get("max_level", 0)) < 1:
				errors.append("%s '%s' missing valid max_level" % [kind, id])
			var icon_path: String = str(item.get("icon", ""))
			if not icon_path.is_empty() and not ResourceLoader.exists(icon_path):
				errors.append("%s '%s' references missing icon '%s'" % [kind, id, icon_path])

	var tiers: Array[Dictionary] = db.get_wall_tiers()
	if tiers.size() < 4:
		errors.append("fortress.json must define 4 wall_tiers, got %d" % tiers.size())
	for t in tiers:
		var icon_p: String = str(t.get("icon", ""))
		if not icon_p.is_empty() and not ResourceLoader.exists(icon_p):
			errors.append("wall_tier '%s' missing icon '%s'" % [str(t.get("id", "")), icon_p])


static func _check_trophies_and_bosses(db: Node, errors: Array[String]) -> void:
	var trophies: Array[Dictionary] = db.get_all_trophies()
	if trophies.size() != 8:
		errors.append("trophies.json must define 8 trophies, got %d" % trophies.size())
	for t in trophies:
		var tid: String = str(t.get("id", ""))
		var bid: String = str(t.get("boss", ""))
		if not db.has_enemy(bid):
			errors.append("trophy '%s' boss '%s' missing from enemies.json" % [tid, bid])
		if db.get_boss(bid).is_empty():
			errors.append("trophy '%s' boss '%s' missing from bosses.json" % [tid, bid])
		var icon_p: String = str(t.get("icon", ""))
		if not icon_p.is_empty() and not ResourceLoader.exists(icon_p):
			errors.append("trophy '%s' missing icon '%s'" % [tid, icon_p])

	var bosses: Array[Dictionary] = db.get_all_bosses()
	if bosses.size() != 8:
		errors.append("bosses.json must define 8 bosses, got %d" % bosses.size())
	for b in bosses:
		var bid: String = str(b.get("id", ""))
		if not db.has_enemy(bid):
			errors.append("boss '%s' missing from enemies.json" % bid)
		var tid: String = str(b.get("trophy", ""))
		if db.get_trophy(tid).is_empty():
			errors.append("boss '%s' trophy '%s' missing from trophies.json" % [bid, tid])


static func _check_unlocks(db: Node, errors: Array[String]) -> void:
	var unlocks: Array[Dictionary] = db.get_all_unlocks()
	if unlocks.is_empty():
		errors.append("unlocks.json is empty")
	for u in unlocks:
		var uid: String = str(u.get("id", ""))
		if u.has("grant"):
			var gid: String = str(u["grant"])
			var exists: bool = (
				not db.get_skill(gid).is_empty()
				or not db.get_turret(gid).is_empty()
				or not db.get_moat(gid).is_empty()
				or not db.get_weapon(gid).is_empty()
			)
			if not exists:
				errors.append("unlock '%s' grants unknown item '%s'" % [uid, gid])


static func _check_stage_tables(db: Node, errors: Array[String]) -> void:
	if db.get_all_stage_rhythm().size() != 10:
		errors.append("stage_rhythm.json must define 10 slots")
	var curve: Dictionary = db.get_stage_curve()
	for req_key in ["budget_base", "budget_sqrt", "budget_max", "hp_linear", "hp_exp", "atk_linear", "atk_exp", "gold_base"]:
		if not curve.has(req_key):
			errors.append("stage_curve.json missing key '%s'" % req_key)
	if db.get_all_cycles().size() < 5:
		errors.append("cycles.json must define at least 5 cycles")


static func _check_encounters(db: Node, errors: Array[String]) -> void:
	var encs: Array[Dictionary] = db.get_all_encounters()
	if encs.is_empty():
		errors.append("encounters.json is empty")
	for enc in encs:
		var eid: String = str(enc.get("id", ""))
		if str(enc.get("question", "")).strip_edges().is_empty():
			errors.append("encounter '%s' missing mandatory question" % eid)
		var spawns: Array = enc.get("spawns", []) as Array
		if spawns.is_empty():
			errors.append("encounter '%s' has empty spawns" % eid)
		for sp in spawns:
			if sp is Dictionary:
				var unit: String = str((sp as Dictionary).get("unit", ""))
				if not (unit in ROLE_TOKENS) and not db.has_enemy(unit):
					errors.append("encounter '%s' references unknown unit '%s'" % [eid, unit])
