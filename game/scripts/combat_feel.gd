class_name CombatFeel
extends RefCounted

# Centralized combat feel & pacing tuning constants (Phase P).
# All values are original Citadel of Realms starting estimates verified via sim_balance_curve
# and grouped here for quick post-playtest (R9.2) adjustments.

# Diminishing hit-slow (prevents 18/s late-game fire rate from perma-slowing enemies)
const HIT_SLOW_DURATION_S: float = 0.22
const HIT_SLOW_BASE_REDUCTION: float = 0.34
const HIT_SLOW_DECAY_FACTORS: Array[float] = [1.0, 0.55, 0.25, 0.0]
const HIT_SLOW_DR_RESET_S: float = 0.90

# Eased knockback & attack-cancel immunity (prevents infinite wall-attack juggling)
const KNOCKBACK_EASE_DURATION_S: float = 0.16
const KNOCKBACK_MAX_BUFFER_PX: float = 120.0
const ATTACK_CANCEL_PUSH_PX: float = 18.0
const KNOCKBACK_CANCEL_IMMUNITY_S: float = 1.60

# Bow & multishot feel
const MULTISHOT_SPREAD_DEG: float = 2.6

# Smart turrets & visual feedback
const TURRET_RETARGET_RADIUS_PX: float = 340.0
const TURRET_SHIELD_PENALTY_X: float = 240.0
const SHIELD_FLASH_DURATION_S: float = 0.24

# P2 Siege & Endless tuning
const WAVE_BREATHER_S: float = 1.0
const SIEGE_SPELL_DAMAGE_MULT: float = 1.9
const ENDLESS_ENRAGE_START_WAVE: int = 15

# P3 Spell & Moat tuning
const POINT_CORE_DAMAGE_MULT: float = 1.15
const MOAT_ANTI_TANK_MULT: float = 1.65
const MOAT_HEAVY_DEF_THRESHOLD: int = 5

# Q1 Battle Juice & Pacing
const STREAK_TIMEOUT_S: float = 3.2
const STREAK_SURGE_THRESHOLD: int = 12
const STREAK_MANA_REGEN_BONUS: float = 0.20
const LOW_HP_VIGNETTE_RATIO: float = 0.30


static func compute_hit_slow_reduction(dr_stacks: int, hit_scale: float = 1.0) -> float:
	if hit_scale <= 0.0:
		return 0.0
	var idx: int = clampi(dr_stacks, 0, HIT_SLOW_DECAY_FACTORS.size() - 1)
	var factor: float = HIT_SLOW_DECAY_FACTORS[idx]
	return clampf(HIT_SLOW_BASE_REDUCTION * factor * clampf(hit_scale, 0.25, 1.0), 0.0, 0.55)


static func current_hit_slow_mult(timer_left: float, peak_reduction: float) -> float:
	if timer_left <= 0.0 or peak_reduction <= 0.001:
		return 1.0
	var frac: float = clampf(timer_left / maxf(0.01, HIT_SLOW_DURATION_S), 0.0, 1.0)
	return clampf(1.0 - peak_reduction * frac, 0.45, 1.0)
