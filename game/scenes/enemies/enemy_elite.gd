class_name EnemyElite
extends Node

const AFFIX_LABELS: Dictionary = {
	"shielded": "KALKANLI",
	"fast": "HIZLI",
	"regen": "YENİLENEN",
	"resilient": "DİRENÇLİ",
	"splitter": "BÖLÜNEN",
	"frenzied": "ÖFKELİ",
}

var enemy: EnemyBase = null
var affix: String = ""
var shield_hits_left: int = 0
var _regen_accum: float = 0.0
var _frenzy_hp_ratio: float = 0.0
var _frenzy_attack_mult: float = 1.0
var _badge_label: Label = null


func attach(target: EnemyBase, elite_affix: String) -> void:
	enemy = target
	affix = elite_affix
	enemy.max_hp = maxi(30, enemy.max_hp * 3)
	enemy.current_hp = enemy.max_hp
	enemy.gold_reward = maxi(4, enemy.gold_reward * 4)
	enemy.scale *= 1.25

	match affix:
		"shielded":
			shield_hits_left = 3
		"fast":
			enemy.move_speed *= 1.35
		"resilient":
			enemy.stun_resist = clampf(enemy.stun_resist + 0.5, 0.0, 0.9)
			enemy.freeze_resist = clampf(enemy.freeze_resist + 0.5, 0.0, 0.9)
			enemy.knockback_resist = clampf(enemy.knockback_resist + 0.5, 0.0, 0.9)
		"frenzied":
			var curve: Dictionary = DataDB.get_stage_curve()
			_frenzy_hp_ratio = float(curve.get("frenzied_hp_ratio", 0.0))
			_frenzy_attack_mult = float(curve.get("frenzied_attack_mult", 1.0))
			enemy.damaged.connect(_on_frenzied_damaged)

	_badge_label = Label.new()
	_badge_label.name = "EliteBadge"
	_badge_label.text = "★ %s" % str(AFFIX_LABELS.get(affix, "ELİT"))
	_badge_label.position = Vector2(-72.0, -138.0)
	_badge_label.custom_minimum_size = Vector2(144.0, 22.0)
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.add_theme_font_override("font", FortressStyle.body_font())
	_badge_label.add_theme_font_size_override("font_size", 16)
	_badge_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30, 1.0))
	_badge_label.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.01, 0.96))
	_badge_label.add_theme_constant_override("outline_size", 4)
	enemy.add_child(_badge_label)


func _physics_process(delta: float) -> void:
	if enemy == null or not is_instance_valid(enemy) or enemy.battle_frozen or enemy.state == EnemyBase.State.DEAD:
		return
	if affix == "regen" and enemy.current_hp < enemy.max_hp:
		_regen_accum += float(enemy.max_hp) * 0.02 * delta
		if _regen_accum >= 1.0:
			var heal_amt: int = int(floor(_regen_accum))
			_regen_accum -= float(heal_amt)
			enemy.current_hp = mini(enemy.max_hp, enemy.current_hp + heal_amt)


func intercept_hit() -> bool:
	if shield_hits_left > 0:
		shield_hits_left -= 1
		if _badge_label != null:
			_badge_label.text = "★ KALKAN (%d)" % shield_hits_left if shield_hits_left > 0 else "★ ELİT"
		return true
	return false


func _on_frenzied_damaged(_world_pos: Vector2, _amount: int, _is_crit: bool) -> void:
	if enemy.current_hp <= 0 or float(enemy.current_hp) > float(enemy.max_hp) * _frenzy_hp_ratio:
		return
	enemy.damaged.disconnect(_on_frenzied_damaged)
	enemy.atk = roundi(float(enemy.atk) * _frenzy_attack_mult)
	_badge_label.text = "★ ÖFKELİ!"
	_badge_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.26))
