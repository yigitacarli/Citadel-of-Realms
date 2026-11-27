class_name Combat
extends RefCounted

const STRONG_MULT: float = 1.5
const WEAK_MULT: float = 0.75
const NEUTRAL_MULT: float = 1.0
const CRIT_MULT: float = 2.0
const MAX_RESIST: float = 0.95
const ARMOR_CONSTANT: float = 20.0
const MAX_ARMOR_REDUCTION: float = 0.80

const STRONG_AGAINST: Dictionary = {
	"wind": "earth",
	"earth": "water",
	"water": "fire",
	"fire": "wind",
}


static func element_multiplier(atk_el: String, target_el: String) -> float:
	var a: String = atk_el.to_lower()
	var t: String = target_el.to_lower()
	if a == "none" or t == "none" or a.is_empty() or t.is_empty():
		return NEUTRAL_MULT
	if str(STRONG_AGAINST.get(a, "")) == t:
		return STRONG_MULT
	if str(STRONG_AGAINST.get(t, "")) == a:
		return WEAK_MULT
	return NEUTRAL_MULT


static func armor_multiplier(def_val: float, armor_pierce: float = 0.0) -> float:
	var eff_def: float = maxf(0.0, def_val * (1.0 - clampf(armor_pierce, 0.0, 1.0)))
	if eff_def <= 0.0:
		return 1.0
	var reduction: float = clampf(eff_def / (eff_def + ARMOR_CONSTANT), 0.0, MAX_ARMOR_REDUCTION)
	return 1.0 - reduction


static func calculate_damage(
	atk: float,
	atk_el: String,
	target_el: String,
	resist: float,
	def_val: float,
	is_crit: bool = false,
	armor_pierce: float = 0.0,
	crit_mult: float = CRIT_MULT
) -> int:
	var mult: float = element_multiplier(atk_el, target_el)
	var clamped_res: float = clampf(resist, 0.0, MAX_RESIST)
	var arm_mult: float = armor_multiplier(def_val, armor_pierce)
	var base: float = maxf(1.0, atk * mult * (1.0 - clamped_res) * arm_mult)
	var total: float = base * (crit_mult if is_crit else 1.0)
	return maxi(1, int(round(total)))
