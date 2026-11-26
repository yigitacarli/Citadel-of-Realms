class_name BattleScene
extends Node2D

const ENEMY_PROJ_SCENE: PackedScene = preload("res://scenes/projectiles/enemy_projectile.tscn")
const CANCEL_ZONE_Y: float = 955.0

var _display_hp: float = 200.0
var _mana: float = 100.0
var _max_mana: float = 100.0
var _mana_regen: float = 6.0
var _display_mana: float = 100.0
var _skill_cooldowns: Dictionary = {}
var _aiming_skill_id: String = ""
var _aiming_radius: float = 230.0
var _aim_ring: SpellAimRing = null
var _shake_strength: float = 0.0
var _shake_decay: float = 28.0
var _is_battle_over: bool = false
var _stage_id: int = 1
var _gold_earned: int = 0
var _kills: int = 0

@onready var castle: Castle = $Castle
@onready var archer: Archer = $Archer
@onready var entities: Node2D = $Entities
@onready var projectiles: Node2D = $Projectiles
@onready var wave_spawner: WaveSpawner = $WaveSpawner
@onready var camera: Camera2D = $Camera2D
@onready var hp_bar: ProgressBar = $HUD/BottomStatus/VBox/HpRow/HpBar
@onready var hp_label: Label = $HUD/BottomStatus/VBox/HpRow/HpLabel
@onready var mana_bar: ProgressBar = $HUD/BottomStatus/VBox/ManaRow/ManaBar
@onready var mana_label: Label = $HUD/BottomStatus/VBox/ManaRow/ManaLabel
@onready var wave_label: Label = $HUD/TopBar/WaveLabel
@onready var wave_progress: ProgressBar = $HUD/TopBar/WaveProgressBar
@onready var menu_btn: Button = $HUD/TopBar/MenuButton
@onready var gold_label: Label = $HUD/TopBar/GoldLabel
@onready var lightning_btn: Button = $HUD/SkillBar/LightningButton
@onready var fire_rain_btn: Button = $HUD/SkillBar/FireRainButton
@onready var frost_nova_btn: Button = $HUD/SkillBar/FrostNovaButton
@onready var result_screen: ResultScreen = $HUD/ResultScreen


func _ready() -> void:
	_stage_id = clampi(GameState.current_stage, 1, maxi(1, DataDB.get_stage_count()))
	castle.max_hp = GameState.get_wall_max_hp()
	castle.reset_hp()
	archer.arrow_damage = GameState.get_bow_damage()
	archer.fire_interval = GameState.get_fire_interval()
	archer.arrow_count = GameState.get_arrow_count()
	archer.crit_chance = GameState.get_crit_chance()
	archer.arrow_knockback = GameState.get_arrow_knockback()
	var realm: Dictionary = DataDB.get_realm_for_stage(_stage_id)
	var bg_node: Sprite2D = $Background/ForestBg
	bg_node.modulate = Color(str(realm.get("tint", "#ffffff")))
	_setup_fortress_defenses()
	_max_mana = GameState.get_max_mana()
	_mana_regen = GameState.get_mana_regen()
	_mana = _max_mana
	_display_mana = _mana

	_aim_ring = SpellAimRing.new()
	_aim_ring.visible = false
	_aim_ring.z_index = 25
	add_child(_aim_ring)

	castle.damaged.connect(_on_castle_damaged)
	castle.destroyed.connect(_on_castle_destroyed)
	archer.projectiles_container = projectiles
	wave_spawner.entities_container = entities
	wave_spawner.wall_front_x = castle.wall_front_x
	wave_spawner.wave_started.connect(_on_wave_started)
	wave_spawner.enemy_spawned.connect(_on_enemy_spawned)
	wave_spawner.boss_spawned.connect(_on_boss_spawned)
	wave_spawner.all_waves_cleared.connect(_on_all_waves_cleared)
	result_screen.restart_requested.connect(_on_restart_requested)
	result_screen.next_stage_requested.connect(_on_next_stage_requested)
	result_screen.stage_select_requested.connect(_on_stage_select_requested)

	lightning_btn.button_down.connect(_begin_skill_aim.bind("lightning_strike"))
	fire_rain_btn.button_down.connect(_begin_skill_aim.bind("fire_rain"))
	frost_nova_btn.button_down.connect(_begin_skill_aim.bind("frost_nova"))
	menu_btn.pressed.connect(_on_stage_select_requested)

	_display_hp = float(castle.max_hp)
	hp_bar.max_value = float(castle.max_hp)
	hp_bar.value = _display_hp
	mana_bar.max_value = _max_mana
	mana_bar.value = _display_mana
	_update_hp_text()
	_update_mana_text()
	_update_gold_text()
	_update_skill_buttons()
	wave_spawner.start_stage(_stage_id)


func _input(event: InputEvent) -> void:
	if _aiming_skill_id.is_empty():
		return

	if event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		if k.pressed and k.keycode == KEY_ESCAPE:
			_cancel_skill_aim()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_update_skill_aim_pos(mm.position)
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		_update_skill_aim_pos(sd.position)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_cancel_skill_aim()
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			var world_pos: Vector2 = _screen_to_world(mb.position)
			if world_pos.y < CANCEL_ZONE_Y:
				_commit_skill_at(world_pos)
			else:
				_cancel_skill_aim()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if not st.pressed:
			var world_pos: Vector2 = _screen_to_world(st.position)
			if world_pos.y < CANCEL_ZONE_Y:
				_commit_skill_at(world_pos)
			else:
				_cancel_skill_aim()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var target_hp: float = float(castle.current_hp)
	if not is_equal_approx(_display_hp, target_hp):
		_display_hp = move_toward(_display_hp, target_hp, maxf(60.0, absf(target_hp - _display_hp) * 6.0) * delta)
		hp_bar.value = _display_hp

	if not _is_battle_over:
		_mana = minf(_max_mana, _mana + _mana_regen * delta)
		for sid in _skill_cooldowns.keys():
			_skill_cooldowns[sid] = maxf(0.0, float(_skill_cooldowns[sid]) - delta)
		_update_skill_buttons()

	if not is_equal_approx(_display_mana, _mana):
		_display_mana = move_toward(_display_mana, _mana, maxf(40.0, absf(_mana - _display_mana) * 6.0) * delta)
		mana_bar.value = _display_mana
		_update_mana_text()

	if _shake_strength > 0.1:
		_shake_strength = maxf(0.0, _shake_strength - _shake_decay * delta)
		camera.offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
	else:
		camera.offset = Vector2.ZERO


func trigger_shake(strength: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)


func set_wave_text(text: String) -> void:
	if wave_label != null:
		wave_label.text = text


func _setup_fortress_defenses() -> void:
	var slots: int = GameState.get_turret_slots()
	var turret_dmg: int = GameState.get_turret_damage()
	var markers: Array[NodePath] = [NodePath("Castle/TurretSlotTop"), NodePath("Castle/TurretSlotBottom")]
	for i in range(mini(slots, markers.size())):
		var m: Marker2D = get_node_or_null(markers[i]) as Marker2D
		if m != null:
			var turret := WallTurret.new()
			turret.position = m.global_position
			turret.damage = turret_dmg
			turret.entities_container = entities
			turret.projectiles_container = projectiles
			add_child(turret)

	if GameState.has_lava_moat():
		var moat := LavaMoat.new()
		moat.dps = GameState.get_lava_dps()
		moat.entities_container = entities
		add_child(moat)


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_pos


func _begin_skill_aim(skill_id: String) -> void:
	if _is_battle_over:
		return
	var skill: Dictionary = DataDB.get_skill(skill_id)
	if skill.is_empty():
		return
	var cd_left: float = float(_skill_cooldowns.get(skill_id, 0.0))
	var mana_cost: float = float(skill.get("mana", 30.0))
	if cd_left > 0.0 or _mana < mana_cost:
		return

	_aiming_skill_id = skill_id
	var params: Dictionary = skill.get("params", {})
	_aiming_radius = float(params.get("radius", 230.0))
	_aim_ring.configure(_aiming_radius, str(skill.get("element", "wind")))
	_aim_ring.visible = true
	archer.set_firing_enabled(false)
	_update_skill_aim_pos(get_viewport().get_mouse_position())


func _update_skill_aim_pos(screen_pos: Vector2) -> void:
	var world_pos: Vector2 = _screen_to_world(screen_pos)
	_aim_ring.position = world_pos
	for e in _get_living_enemies():
		e.set_targeted(e.position.distance_to(world_pos) <= _aiming_radius)


func _cancel_skill_aim() -> void:
	_aiming_skill_id = ""
	_aim_ring.visible = false
	for e in _get_living_enemies():
		e.set_targeted(false)
	if not _is_battle_over:
		archer.set_firing_enabled(true)


func _commit_skill_at(impact_pos: Vector2) -> void:
	var skill_id: String = _aiming_skill_id
	_cancel_skill_aim()
	if _is_battle_over or skill_id.is_empty():
		return
	var skill: Dictionary = DataDB.get_skill(skill_id)
	if skill.is_empty():
		return
	var mana_cost: float = float(skill.get("mana", 30.0))
	if _mana < mana_cost:
		return

	_mana -= mana_cost
	_skill_cooldowns[skill_id] = float(skill.get("cooldown", 8.0))
	var params: Dictionary = skill.get("params", {})
	var dmg: int = int(round(float(params.get("damage", 40)) * GameState.get_spell_power_mult()))
	var radius: float = float(params.get("radius", 230.0))
	var enemies: Array[EnemyBase] = _get_living_enemies()

	match skill_id:
		"lightning_strike":
			var stun_dur: float = float(params.get("stun_duration", 1.4))
			for e in enemies:
				if e.position.distance_to(impact_pos) <= radius:
					var was_frozen: bool = e.is_frozen()
					var hit_dmg: int = int(round(float(dmg) * 1.5)) if was_frozen else dmg
					e.take_hit(hit_dmg, 14.0, "wind", was_frozen)
					e.apply_stun(stun_dur)
					if was_frozen:
						VfxHelper.spawn_damage_number(projectiles, e.position + Vector2(0, -130), hit_dmg, true, "KIRILMA!")
			VfxHelper.spawn_skill_vfx(projectiles, impact_pos, radius, skill_id)
			AudioManager.play_sfx("lightning", -2.0, 0.05)
			trigger_shake(12.0)
		"fire_rain":
			var burn_dps: int = int(params.get("burn_dps", 10))
			var burn_dur: float = float(params.get("burn_duration", 3.5))
			for e in enemies:
				if e.position.distance_to(impact_pos) <= radius:
					var was_frozen: bool = e.is_frozen()
					var hit_dmg: int = int(round(float(dmg) * 1.35)) if was_frozen else dmg
					e.take_hit(hit_dmg, 8.0, "fire", was_frozen)
					e.apply_burn(burn_dps, burn_dur)
					if was_frozen:
						VfxHelper.spawn_damage_number(projectiles, e.position + Vector2(0, -130), hit_dmg, true, "BUHAR!")
			VfxHelper.spawn_skill_vfx(projectiles, impact_pos, radius, skill_id)
			AudioManager.play_sfx("fire_rain", -2.0, 0.05)
			trigger_shake(14.0)
		"frost_nova":
			var freeze_dur: float = float(params.get("freeze_duration", 3.2))
			for e in enemies:
				if e.position.distance_to(impact_pos) <= radius:
					e.take_hit(dmg, 4.0, "water")
					e.apply_freeze(freeze_dur)
			VfxHelper.spawn_skill_vfx(projectiles, impact_pos, radius, skill_id)
			AudioManager.play_sfx("lightning", -4.0, 0.25)
			trigger_shake(9.0)

	_update_mana_text()
	_update_skill_buttons()


func _get_living_enemies() -> Array[EnemyBase]:
	var list: Array[EnemyBase] = []
	for child in entities.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state != EnemyBase.State.DEAD:
				list.append(e)
	return list


func _update_skill_buttons() -> void:
	_sync_skill_button(lightning_btn, "lightning_strike")
	_sync_skill_button(fire_rain_btn, "fire_rain")
	_sync_skill_button(frost_nova_btn, "frost_nova")


func _sync_skill_button(btn: Button, skill_id: String) -> void:
	var skill: Dictionary = DataDB.get_skill(skill_id)
	if skill.is_empty():
		btn.disabled = true
		return
	var cd_left: float = float(_skill_cooldowns.get(skill_id, 0.0))
	var mana_cost: int = int(skill.get("mana", 30))
	var sname: String = str(skill.get("name", skill_id))
	if cd_left > 0.05:
		btn.text = "%s (%.1fs)" % [sname, cd_left]
		btn.disabled = true
	else:
		btn.text = "%s (%d Mana)" % [sname, mana_cost]
		btn.disabled = _is_battle_over or _mana < float(mana_cost)


func _update_hp_text() -> void:
	hp_label.text = "Kale Canı: %d / %d" % [castle.current_hp, castle.max_hp]


func _update_mana_text() -> void:
	mana_label.text = "Mana: %d / %d" % [int(floor(_mana)), int(round(_max_mana))]


func _update_gold_text() -> void:
	gold_label.text = "Altın: %d  •  Elmas: %d" % [GameState.gold + _gold_earned, GameState.gems]


func _compute_stars() -> int:
	var ratio: float = castle.get_hp_ratio()
	if ratio >= 0.8:
		return 3
	if ratio >= 0.4:
		return 2
	return 1


func _on_castle_damaged(_current_hp: int, _max_hp: int, is_heavy: bool) -> void:
	_update_hp_text()
	AudioManager.play_sfx("wall_hit", -2.0 if is_heavy else -5.0, 0.08)
	trigger_shake(14.0 if is_heavy else 6.0)


func _on_castle_destroyed() -> void:
	if _is_battle_over:
		return
	_cancel_skill_aim()
	_is_battle_over = true
	archer.set_firing_enabled(false)
	wave_spawner.stop()
	_update_hp_text()
	_update_skill_buttons()
	AudioManager.play_sfx("defeat", -2.0, 0.0)
	set_wave_text("Yenilgi — Kale Yıkıldı!")
	if _gold_earned > 0:
		GameState.add_currencies(_gold_earned, 0)
		SaveManager.save_game()
	result_screen.show_result(false, 0, _kills, _gold_earned)


func _on_wave_started(wave_index: int, total_waves: int) -> void:
	set_wave_text("Bölüm %d • Dalga %d / %d" % [_stage_id, wave_index, total_waves])
	if wave_progress != null and total_waves > 0:
		wave_progress.value = (float(wave_index - 1) / float(total_waves)) * 100.0


func _on_enemy_spawned(enemy: EnemyBase) -> void:
	enemy.attacked_wall.connect(castle.take_damage)
	enemy.fired_projectile.connect(_on_enemy_fired_projectile)
	enemy.damaged.connect(_on_enemy_damaged)
	enemy.died.connect(_on_enemy_died)


func _on_enemy_damaged(world_pos: Vector2, amount: int, is_crit: bool) -> void:
	VfxHelper.spawn_damage_number(projectiles, world_pos, amount, is_crit)
	VfxHelper.spawn_hit_sparks(projectiles, world_pos + Vector2(0.0, 26.0))
	AudioManager.play_sfx("hit", -8.0, 0.12)


func _on_enemy_fired_projectile(start_pos: Vector2, damage: int, is_heavy: bool) -> void:
	var proj: EnemyProjectile = ENEMY_PROJ_SCENE.instantiate() as EnemyProjectile
	projectiles.add_child(proj)
	proj.setup(start_pos, castle.wall_front_x, damage, is_heavy)
	proj.hit_wall.connect(castle.take_damage)


func _on_boss_spawned(boss_name: String) -> void:
	set_wave_text("BOSS: %s!" % boss_name)
	trigger_shake(14.0)


func _on_enemy_died(_enemy: EnemyBase, gold: int) -> void:
	_kills += 1
	_gold_earned += maxi(1, int(round(float(gold) * GameState.get_bonus_gold_mult())))
	_update_gold_text()


func _on_all_waves_cleared() -> void:
	if _is_battle_over:
		return
	_cancel_skill_aim()
	_is_battle_over = true
	archer.set_firing_enabled(false)
	_update_skill_buttons()
	var stage: Dictionary = DataDB.get_stage(_stage_id)
	var reward: Dictionary = stage.get("reward", {})
	var bonus_gold: int = int(reward.get("gold", 0))
	var bonus_gems: int = int(reward.get("gems", 0))
	_gold_earned += bonus_gold
	var stars: int = _compute_stars()
	GameState.record_stage_victory(_stage_id, stars, _gold_earned, bonus_gems)
	SaveManager.save_game()
	_update_gold_text()
	if wave_progress != null:
		wave_progress.value = 100.0
	AudioManager.play_sfx("victory", -2.0, 0.0)
	set_wave_text("Zafer! Bölüm %d Tamamlandı" % _stage_id)
	var has_next: bool = _stage_id < DataDB.get_stage_count()
	result_screen.show_result(true, stars, _kills, _gold_earned, has_next)


func _on_restart_requested() -> void:
	get_tree().reload_current_scene()


func _on_next_stage_requested() -> void:
	GameState.current_stage = mini(_stage_id + 1, DataDB.get_stage_count())
	SaveManager.save_game()
	get_tree().reload_current_scene()


func _on_stage_select_requested() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/stage_select.tscn")
