class_name BattleFlow
extends RefCounted


static func set_battle_speed(battle: BattleScene, mult: float) -> void:
	battle._battle_speed = 2.0 if mult >= 1.5 else 1.0
	if battle._battle_hud != null and battle._battle_hud.has_method("set_speed_indicator"):
		battle._battle_hud.call("set_speed_indicator", battle._battle_speed)
	sync_time_scale(battle)


static func sync_time_scale(battle: BattleScene) -> void:
	if battle._is_battle_over or battle._is_paused or battle._is_card_picking:
		Engine.time_scale = 1.0
	else:
		Engine.time_scale = battle._battle_speed


static func tick_kill_streak(battle: BattleScene, delta: float) -> float:
	if battle._kill_streak > 0:
		battle._streak_timer = maxf(0.0, battle._streak_timer - delta)
		if battle._streak_timer <= 0.0:
			battle._kill_streak = 0
		if battle._feedback_layer != null:
			var ratio: float = battle._streak_timer / maxf(0.1, CombatFeel.STREAK_TIMEOUT_S)
			var is_surge: bool = battle._kill_streak >= CombatFeel.STREAK_SURGE_THRESHOLD
			battle._feedback_layer.call("set_streak", battle._kill_streak, ratio, is_surge, false)
	return (1.0 + CombatFeel.STREAK_MANA_REGEN_BONUS) if battle._kill_streak >= CombatFeel.STREAK_SURGE_THRESHOLD else 1.0


static func freeze_battle(battle: BattleScene) -> void:
	battle._is_battle_over = true
	battle._is_card_picking = false
	Engine.time_scale = 1.0
	if battle._feedback_layer != null:
		battle._feedback_layer.call("clear_for_battle_end")
	if battle._is_paused:
		set_battle_paused(battle, false)
	if battle._card_picker != null and is_instance_valid(battle._card_picker):
		battle._card_picker.visible = false
	battle.castle.battle_frozen = true
	battle.archer.set_firing_enabled(false)
	battle.wave_spawner.stop()
	if battle._skill_controller != null:
		battle._skill_controller.set_enabled(false)
		battle._skill_controller.sync_buttons(battle._mana, true)
	for t in battle._turrets:
		if is_instance_valid(t):
			t.freeze()
	if battle._moat != null and is_instance_valid(battle._moat):
		battle._moat.active = false
	for child in battle.entities.get_children():
		if child is EnemyBase:
			(child as EnemyBase).battle_frozen = true
	for child in battle.projectiles.get_children():
		if child is Arrow:
			(child as Arrow).frozen = true
		elif child is EnemyProjectile:
			(child as EnemyProjectile).frozen = true
		child.set_physics_process(false)
		child.set_process(false)


static func set_battle_paused(battle: BattleScene, paused: bool) -> void:
	if paused and battle._is_battle_over:
		return
	battle._is_paused = paused
	if paused:
		if battle._skill_controller != null:
			battle._skill_controller.cancel_aim()
		if battle.archer != null:
			battle.archer.set_firing_enabled(false)
		if battle._pause_overlay != null:
			battle._pause_overlay.call("open", battle._gold_earned, battle._active_cards)
	else:
		if battle._pause_overlay != null:
			battle._pause_overlay.call("close")
		if battle.archer != null and not battle._is_battle_over and not battle._is_card_picking:
			battle.archer.set_firing_enabled(true)
	if battle.get_tree() != null:
		battle.get_tree().paused = paused
	sync_time_scale(battle)


static func show_initial_tip(battle: BattleScene) -> void:
	if battle._tip_banner == null:
		return
	if not GameState.has_seen("tip_aim"):
		battle._tip_banner.call("try_show_tip", "tip_aim", GameState)
	elif (battle._loadout.get("skills", []) as Array).size() > 0 and not GameState.has_seen("tip_spell"):
		battle._tip_banner.call("try_show_tip", "tip_spell", GameState)


static func handle_tip_input(battle: BattleScene, event: InputEvent) -> void:
	if battle._tip_banner == null or str(battle._tip_banner.get("active_tip_id")) != "tip_aim":
		return
	var pressed_field: bool = (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if pressed_field:
		battle._tip_banner.call("dismiss")
		if (battle._loadout.get("skills", []) as Array).size() > 0 and not GameState.has_seen("tip_spell"):
			battle._tip_banner.call("try_show_tip", "tip_spell", GameState)


static func on_wave_started(battle: BattleScene, wave_index: int, total_waves: int) -> void:
	battle.castle.refresh_wave_shield()
	if wave_index == 1:
		AudioManager.play_sfx("wave_horn", -7.0, 0.03)
	if wave_index > 1:
		var heal_pct: float = float(battle._bonuses.get("wave_heal_pct", 0.0))
		if heal_pct > 0.0:
			battle.castle.heal(maxi(1, int(round(float(battle.castle.max_hp) * heal_pct))))
			battle._update_hp_text()
	if battle._is_endless:
		var enrage_tag: String = " (ÖFKE)" if wave_index > CombatFeel.ENDLESS_ENRAGE_START_WAVE else ""
		var title_e: String = "%sSONSUZ MOD • DALGA %d%s" % ["🔥 " if not enrage_tag.is_empty() else "", wave_index, enrage_tag]
		battle.set_wave_text(title_e)
		if battle._battle_hud != null:
			battle._battle_hud.call("set_stage_title", title_e, "Rekor: Dalga %d" % maxi(GameState.endless_best_wave, battle._endless_waves_cleared))
	else:
		var cn: int = int(battle._stage_def.get("cycle", 1))
		var ctag: String = ("DÖNGÜ %d (%s) • " % [cn, str(battle._stage_def.get("cycle_name", ""))]) if cn > 1 else ""
		var title_s: String = "%sBÖLÜM %d" % [ctag, battle._stage_id]
		battle.set_wave_text(title_s)
		if battle._battle_hud != null:
			battle._battle_hud.call("set_stage_title", title_s, "Dalga %d / %d" % [wave_index, total_waves])


static func on_enemy_died(battle: BattleScene, enemy: EnemyBase, gold: int) -> void:
	if battle._is_battle_over:
		return
	battle._kills += 1
	battle._kill_streak += 1
	battle._best_kill_streak = maxi(battle._best_kill_streak, battle._kill_streak)
	battle._streak_timer = CombatFeel.STREAK_TIMEOUT_S
	var is_surge: bool = battle._kill_streak >= CombatFeel.STREAK_SURGE_THRESHOLD
	if battle._feedback_layer != null:
		battle._feedback_layer.call("set_streak", battle._kill_streak, 1.0, is_surge, true)
	if battle._kill_streak in [10, 25, 50, 100] and enemy != null:
		var tag: String = "🔥 ×%d SERİ!" % battle._kill_streak if battle._kill_streak < 25 else ("⚡ ×%d DURDURULAMAZ!" % battle._kill_streak if battle._kill_streak < 50 else "👑 ×%d EFSANE!" % battle._kill_streak)
		VfxHelper.spawn_damage_number(battle.projectiles, enemy.global_position + Vector2(0.0, -145.0), 0, true, tag)
		AudioManager.play_sfx("combo_chime", -4.0, 0.04)
	GameState.record_stat("total_kills", 1)
	var was_boss: bool = enemy != null and enemy.enemy_id.begins_with("boss_")
	if was_boss:
		GameState.record_stat("bosses_killed", 1)
		if enemy == battle._active_boss:
			battle._active_boss = null
			battle._active_boss_behavior = null
			for child in battle.entities.get_children():
				if child is EnemyBase:
					var other: EnemyBase = child as EnemyBase
					if other != enemy and other.state != EnemyBase.State.DEAD and other.enemy_id.begins_with("boss_"):
						battle._active_boss = other
						battle._active_boss_behavior = other.get_node_or_null("BossBehavior") as BossBehavior
						break
			sync_boss_hud(battle)
	if enemy != null:
		VfxHelper.spawn_death_burst(battle.projectiles, enemy.global_position, was_boss)
	var gold_mult: float = GameState.get_bonus_gold_mult() * (1.0 + battle._session_gold_bonus)
	battle._gold_earned += maxi(1, int(round(float(gold) * gold_mult)))
	var heal_kill: float = float(battle._bonuses.get("kill_heal_wall", 0.0))
	if heal_kill > 0.0:
		battle.castle.heal(maxi(1, int(round(heal_kill))))
		battle._update_hp_text()
	if battle._vampiric_wall_pct > 0.0 and battle._kills % 10 == 0:
		battle.castle.heal(maxi(1, int(round(float(battle.castle.max_hp) * battle._vampiric_wall_pct))))
		battle._update_hp_text()
	battle._update_gold_text()


static func on_wave_cleared(battle: BattleScene, completed_wave: int, total_waves: int) -> void:
	if battle._is_endless:
		battle._endless_waves_cleared = maxi(battle._endless_waves_cleared, completed_wave)
		if completed_wave % 2 != 0:
			return
	elif not UnlockService.is_unlocked(GameState, DataDB, "wave_cards"):
		return
	if battle._is_battle_over or not battle.enable_wave_cards or battle._card_picker == null:
		return
	var pool: Array[Dictionary] = DataDB.get_all_wave_cards()
	if pool.is_empty():
		return
	battle._is_card_picking = true
	if battle._feedback_layer != null:
		battle._feedback_layer.visible = false
	sync_time_scale(battle)
	battle.wave_spawner.set_intermission_paused(true)
	battle.archer.set_firing_enabled(false)
	if battle._skill_controller != null:
		battle._skill_controller.set_enabled(false)
	for child in battle.projectiles.get_children():
		if child is Arrow:
			(child as Arrow).frozen = true
		child.set_physics_process(false)
	battle._card_picker.show_choices(completed_wave, total_waves, pool, battle._card_rerolls_left)
	if battle._tip_banner != null:
		battle._tip_banner.call("try_show_tip", "tip_cards", GameState)


static func on_wave_card_selected(battle: BattleScene, card: Dictionary) -> void:
	if battle._tip_banner != null and str(battle._tip_banner.get("active_tip_id")) == "tip_cards":
		battle._tip_banner.call("dismiss")
	battle._active_cards.append(card.duplicate(true))
	apply_wave_card(battle, card)
	battle._is_card_picking = false
	if not battle._is_battle_over:
		if battle._feedback_layer != null:
			battle._feedback_layer.visible = true
		sync_time_scale(battle)
		battle.wave_spawner.set_intermission_paused(false)
		battle.archer.set_firing_enabled(true)
		if battle._skill_controller != null:
			battle._skill_controller.set_enabled(true)
		for child in battle.projectiles.get_children():
			if child is Arrow:
				(child as Arrow).frozen = false
			child.set_physics_process(true)


static func apply_wave_card(battle: BattleScene, card: Dictionary) -> void:
	var eff: String = str(card.get("effect", ""))
	var val: float = float(card.get("value", 0.0))
	match eff:
		"fire_rate_pct":
			battle.archer.fire_interval = maxf(0.055, battle.archer.fire_interval / (1.0 + val))
		"bow_dmg_pct":
			battle.archer.arrow_damage = maxi(1, int(round(float(battle.archer.arrow_damage) * (1.0 + val))))
		"armor_pierce":
			battle.archer.armor_pierce = clampf(battle.archer.armor_pierce + val, 0.0, 0.95)
		"crit_chance":
			battle.archer.crit_chance = clampf(battle.archer.crit_chance + val, 0.0, 0.95)
		"mana_surge":
			battle._mana_regen *= (1.0 + val)
			battle._mana = minf(battle._max_mana, battle._mana + 40.0)
			battle._update_mana_text()
		"heal_wall_pct":
			battle.castle.heal(maxi(1, int(round(float(battle.castle.max_hp) * val))))
			battle._update_hp_text()
		"turret_speed_pct":
			for t in battle._turrets:
				if is_instance_valid(t):
					t.fire_interval = maxf(0.18, t.fire_interval / (1.0 + val))
		"storm_infuse":
			battle.archer.arrow_knockback *= (1.0 + val)
			if battle.archer.weapon_element == "none":
				battle.archer.weapon_element = "wind"
		"extra_arrow":
			battle.archer.arrow_count = mini(6, battle.archer.arrow_count + maxi(1, int(round(val))))
			battle.archer.multishot_scale = BattleLoadout.get_multishot_scale(battle.archer.arrow_count)
		"arrow_chill":
			battle.archer.bonus_chill_ratio = clampf(maxf(battle.archer.bonus_chill_ratio, val), 0.0, 0.55)
		"arrow_burn_crit":
			battle.archer.bonus_crit_burn_ratio = clampf(battle.archer.bonus_crit_burn_ratio + val, 0.0, 1.2)
		"spell_cd_reduce":
			if battle._skill_controller != null:
				battle._skill_controller.reduce_cooldowns(val, 2.0)
		"vampiric_wall":
			battle._vampiric_wall_pct = clampf(battle._vampiric_wall_pct + val, 0.0, 0.15)
		"boss_slayer_pct":
			battle.archer.bonus_boss_slayer_pct = clampf(battle.archer.bonus_boss_slayer_pct + val, 0.0, 1.2)
		"crit_chain_spark":
			battle.archer.bonus_crit_chain_ratio = clampf(battle.archer.bonus_crit_chain_ratio + val, 0.0, 1.2)
		"moat_boost_pct":
			if battle._moat != null and is_instance_valid(battle._moat):
				battle._moat.dps = maxi(battle._moat.dps + 2, int(round(float(battle._moat.dps) * (1.0 + val))))
				battle._moat.slow_ratio = clampf(battle._moat.slow_ratio + 0.10, 0.0, 0.75)
			else:
				battle.castle.heal(maxi(1, int(round(float(battle.castle.max_hp) * 0.15))))
				battle._update_hp_text()
		"gold_fever_pct":
			battle._session_gold_bonus = clampf(battle._session_gold_bonus + val, 0.0, 1.5)
		"turret_dmg_pct":
			for t in battle._turrets:
				if is_instance_valid(t):
					t.damage = maxi(t.damage + 1, int(round(float(t.damage) * (1.0 + val))))


static func attach_boss_if_needed(battle: BattleScene, enemy: EnemyBase) -> void:
	if not enemy.enemy_id.begins_with("boss_"):
		return
	var is_escort: bool = bool(enemy.get_meta("is_escort_boss", false))
	var bdata: Dictionary = DataDB.get_enemy(enemy.enemy_id)
	var bname: String = str(bdata.get("name", "BOSS"))
	if is_escort:
		bname = "MUHAFIZ %s" % bname
	var bcfg: Dictionary = DataDB.get_boss(enemy.enemy_id)
	var rules: Array = battle._stage_def.get("cycle_rules", []) as Array
	var allow_p2: bool = (not is_escort) and (bool(battle._stage_def.get("is_big_boss", false)) or bool(battle._stage_def.get("is_siege", false)) or ("boss_phase2_all" in rules))
	var bb := BossBehavior.new()
	enemy.add_child(bb)
	bb.attach(enemy, bname, bcfg, allow_p2)
	bb.charge_started.connect(func(n: String) -> void: on_boss_charge_started(battle, n))
	bb.charge_interrupted.connect(func(p: Vector2) -> void: on_boss_charge_interrupted(battle, p))
	bb.slam_unleashed.connect(func(d: int, p: Vector2) -> void: on_boss_slam_unleashed(battle, d, p))
	bb.adds_requested.connect(battle.wave_spawner.spawn_boss_adds)
	bb.phase2_entered.connect(func(n: String) -> void: on_boss_phase2_entered(battle, n))
	bb.barrage_requested.connect(func(orig: Vector2, d: int, cnt: int) -> void: on_boss_barrage(battle, orig, d, cnt))
	bb.barrier_broken.connect(func(pos: Vector2) -> void: on_boss_barrier_broken(battle, pos))
	var has_live_primary: bool = battle._active_boss != null and is_instance_valid(battle._active_boss) and battle._active_boss.state != EnemyBase.State.DEAD
	if not has_live_primary or not is_escort:
		battle._active_boss = enemy
		battle._active_boss_behavior = bb
	if not is_escort:
		if battle._feedback_layer != null:
			battle._feedback_layer.call("show_boss_banner", bname, bb.personality, false)
		AudioManager.play_sfx("boss_roar", -2.0, 0.03)
		AudioManager.play_music("music_boss", -13.0)
	sync_boss_hud(battle)


static func sync_boss_hud(battle: BattleScene) -> void:
	if battle._battle_hud == null:
		return
	if battle._active_boss == null or not is_instance_valid(battle._active_boss) or battle._active_boss.state == EnemyBase.State.DEAD:
		battle._battle_hud.call("hide_boss_bar")
		return
	var bname: String = battle._active_boss_behavior.boss_name if battle._active_boss_behavior != null else "BOSS"
	var p: int = battle._active_boss_behavior.phase if battle._active_boss_behavior != null else 1
	var ch: bool = battle._active_boss_behavior.is_charging if battle._active_boss_behavior != null else false
	battle._battle_hud.call("set_boss_bar", bname, battle._active_boss.current_hp, battle._active_boss.max_hp, p, ch)


static func on_boss_phase2_entered(battle: BattleScene, boss_name: String) -> void:
	if battle._is_battle_over:
		return
	battle.set_wave_text("🔥 %s — AŞAMA 2!" % boss_name)
	if battle._feedback_layer != null:
		battle._feedback_layer.call("show_boss_banner", boss_name, "", true)
	AudioManager.play_sfx("boss_roar", -1.0, 0.02)
	battle.trigger_shake(16.0)
	sync_boss_hud(battle)


static func on_boss_charge_started(battle: BattleScene, boss_name: String) -> void:
	if not battle._is_battle_over:
		battle.set_wave_text("⚠ %s SALDIRI HAZIRLIĞI — BÜYÜ İLE KES!" % boss_name)
		AudioManager.play_sfx("boss_warn", -2.0, 0.03)
		battle.trigger_shake(8.0)
		sync_boss_hud(battle)


static func on_boss_charge_interrupted(battle: BattleScene, world_pos: Vector2) -> void:
	if battle._is_battle_over:
		return
	battle.set_wave_text("KESİLDİ! Boss zırhı kırıldı!")
	AudioManager.play_sfx("boss_interrupt", -2.0, 0.04)
	VfxHelper.spawn_damage_number(battle.projectiles, world_pos + Vector2(0.0, -140.0), 0, true, "KESİLDİ!")
	battle.trigger_shake(10.0)
	sync_boss_hud(battle)


static func on_boss_slam_unleashed(battle: BattleScene, damage: int, world_pos: Vector2) -> void:
	if battle._is_battle_over:
		return
	battle._defeat_stats["boss_hits"] = int(battle._defeat_stats.get("boss_hits", 0)) + 1
	VfxHelper.spawn_skill_vfx(battle.projectiles, world_pos, 180.0, "earth_quake")
	AudioManager.play_sfx("earth_quake", -2.0, 0.05)
	battle.castle.take_damage(damage, true)
	battle.trigger_shake(18.0)
	sync_boss_hud(battle)


static func on_boss_barrage(battle: BattleScene, origin: Vector2, damage: int, count: int) -> void:
	if battle._is_battle_over:
		return
	for i in range(maxi(1, count)):
		var y_off: float = (float(i) - float(count - 1) * 0.5) * 95.0
		var pos := Vector2(origin.x + float(i) * 45.0, clampf(origin.y + y_off, 180.0, 890.0))
		battle._on_enemy_fired_projectile(pos, damage, true)
	battle.trigger_shake(10.0)


static func on_boss_barrier_broken(battle: BattleScene, world_pos: Vector2) -> void:
	if battle._is_battle_over:
		return
	AudioManager.play_sfx("boss_interrupt", -2.0, 0.06)
	VfxHelper.spawn_damage_number(battle.projectiles, world_pos + Vector2(0.0, -145.0), 0, true, "BARİYER KIRILDI!")
	battle.trigger_shake(10.0)
