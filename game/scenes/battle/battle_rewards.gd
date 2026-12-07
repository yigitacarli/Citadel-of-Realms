class_name BattleRewards
extends RefCounted

const EndlessWaveGen = preload("res://scripts/endless_wave_generator.gd")


static func commit_session_currencies(
	battle: BattleScene,
	total_gold: int,
	total_gems: int,
	is_stage_victory: bool = false,
	stars: int = 0
) -> int:
	if battle._gold_committed:
		return 0
	var gold_before: int = GameState.gold
	var safe_gold: int = maxi(0, total_gold)
	var safe_gems: int = maxi(0, total_gems)
	if is_stage_victory:
		GameState.record_stage_victory(battle._stage_id, stars, safe_gold, safe_gems)
	elif safe_gold > 0 or safe_gems > 0:
		GameState.add_currencies(safe_gold, safe_gems)
	battle._gold_committed = true
	battle._update_gold_text()
	return GameState.gold - gold_before


static func compute_stars(battle: BattleScene) -> int:
	var ratio: float = battle.castle.get_hp_ratio()
	if ratio >= 0.8:
		return 3
	if ratio >= 0.4:
		return 2
	return 1


static func handle_stage_victory(battle: BattleScene) -> void:
	if battle._is_battle_over:
		return
	BattleFlow.freeze_battle(battle)
	var stars: int = compute_stars(battle)
	var kill_gold: int = battle._gold_earned
	var reward: Dictionary = RewardService.compute_stage_reward(GameState, DataDB, battle._stage_id, stars, kill_gold, true)
	var total_gold: int = int(reward.get("gold", kill_gold))
	var stage_bonus_gold: int = maxi(0, total_gold - kill_gold)
	var reward_gems: int = int(reward.get("gems", 0))
	var bonus_gems: int = reward_gems + battle._siege_bonus_gems
	var trophy_id: String = str(reward.get("trophy_id", ""))
	battle._gold_earned = total_gold

	var prev_cleared: int = UnlockService.get_max_cleared_stage(GameState)
	var saved_gold_delta: int = commit_session_currencies(battle, total_gold, bonus_gems, true, stars)
	if not trophy_id.is_empty():
		GameState.grant_trophy(trophy_id)
	var unlocked: Array[Dictionary] = UnlockService.newly_unlocked(prev_cleared, UnlockService.get_max_cleared_stage(GameState), DataDB)
	UnlockService.apply_unlock_grants(GameState, DataDB, unlocked)
	var primary_unlock: Dictionary = UnlockService.pick_primary_unlock_card(unlocked)
	SaveManager.save_game()
	battle._update_gold_text()
	if battle.wave_progress != null:
		battle.wave_progress.value = 100.0
	if battle._battle_hud != null:
		battle._battle_hud.call("set_wave_progress", 1.0)
	AudioManager.play_sfx("victory", -2.0, 0.0)
	battle.set_wave_text("Zafer! Bölüm %d Tamamlandı" % battle._stage_id)
	var gem_reasons: Array[String] = []
	for r in (reward.get("gem_reasons", []) as Array):
		gem_reasons.append(str(r))
	if battle._siege_bonus_gems > 0:
		gem_reasons.append("Mancınık")
	var meta: Dictionary = {
		"trophy_id": trophy_id,
		"unlock": primary_unlock,
		"kill_gold": kill_gold,
		"stage_gold": stage_bonus_gold,
		"is_first_clear": bool(reward.get("is_first_clear", false)),
		"gem_reasons": gem_reasons,
		"damage_stats": battle._damage_stats.duplicate(),
		"best_streak": battle._best_kill_streak,
	}
	battle.result_screen.show_result(true, stars, battle._kills, saved_gold_delta, true, bonus_gems, meta)


static func handle_defeat(battle: BattleScene) -> void:
	if battle._is_battle_over:
		return
	var sw_pct: float = float(battle._bonuses.get("second_wind_pct", 0.0))
	if sw_pct > 0.0 and not battle._second_wind_used:
		battle._second_wind_used = true
		battle.castle.current_hp = maxi(1, int(round(float(battle.castle.max_hp) * sw_pct)))
		battle._update_hp_text()
		battle.trigger_shake(12.0)
		return
	BattleFlow.freeze_battle(battle)
	battle._update_hp_text()
	AudioManager.play_sfx("defeat", -2.0, 0.0)
	if battle._is_endless:
		var is_new_best: bool = GameState.record_endless_run(battle._endless_waves_cleared, battle._kills, battle._gold_earned)
		var rewards: Dictionary = EndlessWaveGen.compute_endless_rewards(battle._endless_waves_cleared, battle._kills)
		var total_gold: int = battle._gold_earned + int(rewards.get("gold", 0))
		var bonus_gems: int = int(rewards.get("gems", 0))
		var loot: Dictionary = {
			"materials": rewards.get("materials", {}),
			"relic_shards": {},
			"damage_stats": battle._damage_stats.duplicate(),
			"best_streak": battle._best_kill_streak,
		}
		var saved_gold_delta: int = commit_session_currencies(battle, total_gold, bonus_gems, false)
		GameState.apply_loot_bundle(loot)
		SaveManager.save_game()
		battle._update_gold_text()
		var record_tag: String = "  ★ YENİ REKOR!" if is_new_best else ""
		battle.set_wave_text("Sonsuz Mod Bitti • Dalga %d%s" % [battle._endless_waves_cleared, record_tag])
		battle.result_screen.show_result(battle._endless_waves_cleared >= 5, mini(3, battle._endless_waves_cleared / 5), battle._kills, saved_gold_delta, false, bonus_gems, loot)
		return
	battle.set_wave_text("Yenilgi — Kale Yıkıldı!")
	var defeat_saved_gold: int = commit_session_currencies(battle, battle._gold_earned, 0, false)
	if defeat_saved_gold > 0:
		SaveManager.save_game()
	var defeat_meta: Dictionary = {
		"kill_gold": defeat_saved_gold,
		"stage_gold": 0,
		"defeat_hint": pick_defeat_hint(battle),
		"damage_stats": battle._damage_stats.duplicate(),
		"best_streak": battle._best_kill_streak,
	}
	battle.result_screen.show_result(false, 0, battle._kills, defeat_saved_gold, false, 0, defeat_meta)


static func pick_defeat_hint(battle: BattleScene) -> String:
	var h_boss: int = int(battle._defeat_stats.get("boss_hits", 0))
	var h_flyer: int = int(battle._defeat_stats.get("flyer_hits", 0))
	var h_ranged: int = int(battle._defeat_stats.get("ranged_hits", 0))
	var spells_used: int = int(battle._defeat_stats.get("spells_cast", 0))
	if h_boss > 0:
		return "İpucu: Boss saldırı hazırlığındayken (⚠) büyü atarak vuruşunu kes!"
	if h_flyer >= 2:
		return "İpucu: Uçan düşmanlar hendeği aşar — Atış Hızı'nı veya kulelerini güçlendir."
	if h_ranged >= 2:
		return "İpucu: Menzilli düşmanları öncelikli hedef al veya büyüyle dağıt."
	if spells_used == 0 and (battle._loadout.get("skills", []) as Array).size() > 0:
		return "İpucu: Kalabalık dalgalarda sağ alttaki büyülerini sürükleyip kullan!"
	if GameState.get_upgrade_level("wall_hp") < GameState.get_upgrade_level("bow_damage"):
		return "İpucu: Mağaza'dan Sur Canı'nı yükseltmeyi dene."
	return "İpucu: Mağaza'dan Ok Hasarı veya Çoklu Ok yükseltmesiyle düşmanları daha hızlı erit."
