extends Node

const SAVE_PATH := "user://save.json"
const SAVE_VERSION: int = 3
const SCHEMA_TAG := "sade_kale_v3"

const RATE_ESSENCE_GOLD: int = 50
const RATE_RUNE_GOLD: int = 200
const RATE_KEY_GOLD: int = 300
const RATE_OTHER_MAT_GOLD: int = 50

const VALID_UPGRADES: Array[String] = [
	"bow_damage", "fire_rate", "multishot", "crit_chance",
	"wall_hp", "mana_max", "mana_regen", "bonus_gold",
]

var last_load_status: String = "none"
var last_migration_gold_bonus: int = 0


func _ready() -> void:
	load_game()


func save_game(path: String = SAVE_PATH) -> bool:
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"schema": SCHEMA_TAG,
		"state": GameState.to_save_dict(),
	}
	var json_text: String = JSON.stringify(payload, "\t")
	var tmp_path: String = path + ".tmp"
	var bak_path: String = path + ".bak"

	var tmp_file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp_file == null:
		push_error("SaveManager: failed to open %s for writing" % tmp_path)
		return false
	tmp_file.store_string(json_text)
	tmp_file.flush()
	tmp_file.close()

	# Copy previous valid save to .bak before replacing main file
	if FileAccess.file_exists(path):
		var prev_text: String = FileAccess.get_file_as_string(path)
		if _parse_json_dict(prev_text) != null:
			var bak_file: FileAccess = FileAccess.open(bak_path, FileAccess.WRITE)
			if bak_file != null:
				bak_file.store_string(prev_text)
				bak_file.flush()
				bak_file.close()

	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_dst: String = ProjectSettings.globalize_path(path)
	var err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		# Windows rename fails when target exists; .bak is already safely written
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(abs_dst)
		err = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		push_error("SaveManager: atomic rename failed (%d) for %s" % [err, path])
		return false
	return true


func load_game(path: String = SAVE_PATH) -> bool:
	last_migration_gold_bonus = 0
	var bak_path: String = path + ".bak"
	if not FileAccess.file_exists(path):
		if FileAccess.file_exists(bak_path):
			return _try_load_backup(bak_path, path)
		last_load_status = "missing"
		return false

	var primary_res: Dictionary = _read_and_validate_file(path)
	var status: String = str(primary_res["status"])
	if status == "future_version_refused":
		push_warning("SaveManager: refusing unknown future save version %d at %s (file kept untouched)" % [int(primary_res["version"]), path])
		last_load_status = "future_version_refused"
		return false
	if status == "ok":
		return _apply_loaded_root(primary_res["root"] as Dictionary, path, false)

	push_warning("SaveManager: corrupt/truncated save at %s, trying backup" % path)
	if FileAccess.file_exists(bak_path):
		return _try_load_backup(bak_path, path)
	last_load_status = "corrupt_no_backup"
	return false


func delete_save(path: String = SAVE_PATH) -> void:
	for p in [path, path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.reset_all()
	last_load_status = "deleted"


func _try_load_backup(bak_path: String, primary_path: String) -> bool:
	var bak_res: Dictionary = _read_and_validate_file(bak_path)
	var status: String = str(bak_res["status"])
	if status == "future_version_refused":
		last_load_status = "future_version_refused"
		return false
	if status == "ok":
		return _apply_loaded_root(bak_res["root"] as Dictionary, primary_path, true)
	last_load_status = "corrupt_backup"
	return false


func _read_and_validate_file(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = _parse_json_dict(text)
	if parsed == null:
		return {"status": "corrupt", "version": 0}
	var root: Dictionary = parsed as Dictionary
	var version: int = int(root.get("version", 1))
	if version > SAVE_VERSION:
		return {"status": "future_version_refused", "version": version}
	if not (root.get("state") is Dictionary):
		return {"status": "corrupt", "version": version}
	return {"status": "ok", "version": version, "root": root}


func _apply_loaded_root(root: Dictionary, save_target: String, from_backup: bool) -> bool:
	var version: int = int(root.get("version", 1))
	var schema: String = str(root.get("schema", ""))
	var state_dict: Dictionary = root["state"] as Dictionary
	var needs_migration: bool = (version < SAVE_VERSION) or (schema != SCHEMA_TAG)
	var final_state: Dictionary = _migrate_to_v3(state_dict, version) if needs_migration else _sanitize_v3_state(state_dict)
	GameState.load_from_dict(final_state)
	if from_backup:
		last_load_status = "recovered_from_backup"
		save_game(save_target)
	elif needs_migration:
		last_load_status = "migrated_v3"
		save_game(save_target)
	else:
		last_load_status = "ok"
	return true


func _migrate_to_v3(raw_state: Dictionary, from_version: int) -> Dictionary:
	var s: Dictionary = raw_state.duplicate(true)
	var converted_gold: int = 0

	# Convert retired materials (essences, evolve_rune, chest_key) -> gold
	var mats: Variant = s.get("materials", {})
	if mats is Dictionary:
		for mid in (mats as Dictionary).keys():
			var cnt: int = maxi(0, int((mats as Dictionary)[mid]))
			if cnt <= 0:
				continue
			var key: String = str(mid)
			if key == "chest_key":
				converted_gold += cnt * RATE_KEY_GOLD
			elif key == "evolve_rune":
				converted_gold += cnt * RATE_RUNE_GOLD
			elif key.begins_with("essence_"):
				converted_gold += cnt * RATE_ESSENCE_GOLD
			else:
				converted_gold += cnt * RATE_OTHER_MAT_GOLD
	last_migration_gold_bonus = converted_gold
	s["gold"] = maxi(0, int(s.get("gold", 0))) + converted_gold

	# Rescale weapon levels (old cap 50 + tier 1..3 -> new cap 100, no tier)
	var old_weapons: Variant = s.get("owned_weapons", {})
	var new_weapons: Dictionary = {"hunter_bow": {"level": 1}}
	if old_weapons is Dictionary:
		for wid in (old_weapons as Dictionary).keys():
			var wid_s: String = str(wid)
			if DataDB.get_weapon(wid_s).is_empty():
				continue
			var entry: Variant = (old_weapons as Dictionary)[wid]
			var old_lvl: int = 1
			var old_tier: int = 1
			if entry is Dictionary:
				old_lvl = maxi(1, int((entry as Dictionary).get("level", 1)))
				old_tier = clampi(int((entry as Dictionary).get("tier", 1)), 1, 3)
			else:
				old_lvl = maxi(1, int(entry))
			var scaled_lvl: int = clampi(old_lvl * 2 - 1 + (old_tier - 1) * 5, 1, 100) if from_version <= 3 else clampi(old_lvl, 1, 100)
			new_weapons[wid_s] = {"level": scaled_lvl}
	s["owned_weapons"] = new_weapons

	# Rescale turret levels (old cap 40 -> new cap 100)
	var old_turrets: Variant = s.get("owned_turrets", {})
	var new_turrets: Dictionary = {"arcane_turret": {"level": 1}}
	if old_turrets is Dictionary:
		for tid in (old_turrets as Dictionary).keys():
			var tid_s: String = str(tid)
			if DataDB.get_turret(tid_s).is_empty():
				continue
			var entry: Variant = (old_turrets as Dictionary)[tid]
			var old_lvl: int = maxi(1, int((entry as Dictionary).get("level", 1)) if entry is Dictionary else int(entry))
			var scaled_t: int = clampi(int(round(float(old_lvl - 1) * 2.5)) + 1, 1, 100)
			new_turrets[tid_s] = {"level": scaled_t}
	s["owned_turrets"] = new_turrets

	# Rescale skill levels (old cap 10 -> new cap 50)
	var old_skills: Variant = s.get("owned_skills", {})
	var new_skills: Dictionary = {"lightning_strike": 1, "fire_rain": 1, "frost_nova": 1}
	if old_skills is Dictionary:
		for sid in (old_skills as Dictionary).keys():
			var sid_s: String = str(sid)
			if DataDB.get_skill(sid_s).is_empty():
				continue
			var old_lvl: int = maxi(1, int((old_skills as Dictionary)[sid]))
			new_skills[sid_s] = clampi((old_lvl - 1) * 5 + 1, 1, 50)
	s["owned_skills"] = new_skills

	# Convert owned_moats Array -> Dictionary with levels
	var old_moats: Variant = s.get("owned_moats", ["lava_moat"])
	var new_moats: Dictionary = {"lava_moat": 1}
	if old_moats is Array:
		for raw_m in (old_moats as Array):
			var mid_s: String = str(raw_m)
			if not DataDB.get_moat(mid_s).is_empty():
				new_moats[mid_s] = 1
	elif old_moats is Dictionary:
		for mid_k in (old_moats as Dictionary).keys():
			var mid_s: String = str(mid_k)
			if not DataDB.get_moat(mid_s).is_empty():
				new_moats[mid_s] = clampi(int((old_moats as Dictionary)[mid_k]), 1, 100)
	s["owned_moats"] = new_moats

	# Keep only the 8 valid core stat upgrades
	var old_upgs: Variant = s.get("upgrade_levels", {})
	var new_upgs: Dictionary = {}
	if old_upgs is Dictionary:
		for uid in VALID_UPGRADES:
			if (old_upgs as Dictionary).has(uid):
				var udef: Dictionary = DataDB.get_upgrade(uid)
				var cap: int = int(udef.get("max_level", 100)) if not udef.is_empty() else 100
				new_upgs[uid] = clampi(int((old_upgs as Dictionary)[uid]), 0, cap)
	s["upgrade_levels"] = new_upgs

	# Auto-award boss trophies for cleared realm bosses
	var trophies: Array[String] = []
	var raw_trophies: Variant = s.get("trophies", [])
	if raw_trophies is Array:
		for t in (raw_trophies as Array):
			var ts: String = str(t)
			if not DataDB.get_trophy(ts).is_empty() and not (ts in trophies):
				trophies.append(ts)
	var stars_map: Variant = s.get("stage_stars", {})
	if stars_map is Dictionary:
		for k in (stars_map as Dictionary).keys():
			var st_num: int = int(str(k))
			if int((stars_map as Dictionary)[k]) > 0 and st_num > 0 and st_num % 10 == 0:
				var realm: Dictionary = DataDB.get_realm_for_stage(st_num)
				var tr: Dictionary = DataDB.get_trophy_for_boss(str(realm.get("boss", "")))
				var tid: String = str(tr.get("id", ""))
				if not tid.is_empty() and not (tid in trophies):
					trophies.append(tid)
	s["trophies"] = trophies

	# Drop retired v2 fields
	for retired_key in ["relics", "equipped_relics", "materials", "owned_walls", "equipped_wall"]:
		s.erase(retired_key)
	return _sanitize_v3_state(s)


func _sanitize_v3_state(state: Dictionary) -> Dictionary:
	var s: Dictionary = state.duplicate(true)
	var weapons: Dictionary = s.get("owned_weapons", {"hunter_bow": {"level": 1}}) as Dictionary
	if not weapons.has(str(s.get("equipped_weapon", "hunter_bow"))) or DataDB.get_weapon(str(s.get("equipped_weapon", ""))).is_empty():
		s["equipped_weapon"] = "hunter_bow"
	var turrets: Dictionary = s.get("owned_turrets", {"arcane_turret": {"level": 1}}) as Dictionary
	var eq_t: Array = s.get("equipped_turrets", ["arcane_turret", "arcane_turret"]) as Array
	var clean_t: Array[String] = ["arcane_turret", "arcane_turret"]
	for i in range(mini(2, eq_t.size())):
		var tid: String = str(eq_t[i])
		if turrets.has(tid) and not DataDB.get_turret(tid).is_empty():
			clean_t[i] = tid
	s["equipped_turrets"] = clean_t
	var moats: Dictionary = s.get("owned_moats", {"lava_moat": 1}) as Dictionary
	if not moats.has(str(s.get("equipped_moat", "lava_moat"))) or DataDB.get_moat(str(s.get("equipped_moat", ""))).is_empty():
		s["equipped_moat"] = "lava_moat"
	var skills: Dictionary = s.get("owned_skills", {"lightning_strike": 1, "fire_rain": 1, "frost_nova": 1}) as Dictionary
	var eq_s: Array = s.get("equipped_skills", ["lightning_strike", "fire_rain", "frost_nova"]) as Array
	var clean_s: Array[String] = ["lightning_strike", "fire_rain", "frost_nova"]
	for i in range(mini(3, eq_s.size())):
		var sid: String = str(eq_s[i])
		if skills.has(sid) and not DataDB.get_skill(sid).is_empty():
			clean_s[i] = sid
	s["equipped_skills"] = clean_s
	return s


func _parse_json_dict(text: String) -> Variant:
	if text.strip_edges().is_empty():
		return null
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		return null
	return json.data
