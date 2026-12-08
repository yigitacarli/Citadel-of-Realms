class_name BattleFeedbackLayer
extends Control

# Q1 Battle Juice overlay:
# - Live kill-streak combo pill with surge aura (>= CombatFeel.STREAK_SURGE_THRESHOLD)
# - Wall low-HP crimson heartbeat border vignette (<= 30% HP)
# - Cinematic Boss entrance / Phase 2 banner with personality tactical hint

const PERSONALITY_HINTS: Dictionary = {
	"barrier": "🛡 BARİYER — Ön kalkanını büyüyle kır!",
	"dasher": "⚡ ATILGAN — İleri atılımını buz veya rüzgârla durdur!",
	"summoner": "☠ ÇAĞIRICI — Takviye dalgalarına alan büyüsü sakla!",
	"barrage": "💣 TOPÇU — Topçu salvosunu kesmek için büyüyle vur!",
}

var streak_count: int = 0
var streak_ratio: float = 0.0
var surge_active: bool = false
var wall_hp_ratio: float = 1.0
var battle_over: bool = false
var banner_active: bool = false
var banner_title: String = ""
var banner_subtitle: String = ""

var _pulse: float = 0.0
var _banner_timer: float = 0.0
var _banner_duration: float = 2.4
var _banner_accent: Color = Color(1.0, 0.78, 0.34)
var _streak_pop: float = 0.0
var _inset_box: StyleBoxTexture = FortressStyle.nine_slice("panel_inset", 22.0, 0.0, 0.0)
var _frame_box: StyleBoxTexture = FortressStyle.nine_slice("panel_frame", 28.0, 0.0, 0.0)


func _ready() -> void:
	name = "BattleFeedbackLayer"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 0


func set_streak(count: int, time_left_ratio: float, is_surge: bool, popped: bool = false) -> void:
	streak_count = maxi(0, count)
	streak_ratio = clampf(time_left_ratio, 0.0, 1.0)
	surge_active = is_surge
	if popped:
		_streak_pop = 1.0
	queue_redraw()


func set_wall_hp_ratio(ratio: float) -> void:
	wall_hp_ratio = clampf(ratio, 0.0, 1.0)
	queue_redraw()


func show_boss_banner(boss_name: String, personality: String = "", is_phase2: bool = false) -> void:
	banner_title = ("🔥 %s — AŞAMA 2!" % boss_name.to_upper()) if is_phase2 else ("☠ %s" % boss_name.to_upper())
	if is_phase2:
		banner_subtitle = "Öfkelendi! Saldırı hızı ve takviyeler arttı!"
		_banner_accent = Color(1.0, 0.38, 0.22)
	else:
		banner_subtitle = str(PERSONALITY_HINTS.get(personality, "Büyü ile hazırlık saldırısını kes!"))
		_banner_accent = Color(1.0, 0.80, 0.34)
	_banner_duration = 2.4
	_banner_timer = _banner_duration
	banner_active = true
	queue_redraw()


func clear_for_battle_end() -> void:
	battle_over = true
	banner_active = false
	_banner_timer = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta * 5.2
	var dirty: bool = false
	if _streak_pop > 0.0:
		_streak_pop = maxf(0.0, _streak_pop - delta * 4.0)
		dirty = true
	if _banner_timer > 0.0:
		_banner_timer = maxf(0.0, _banner_timer - delta)
		if _banner_timer <= 0.0:
			banner_active = false
		dirty = true
	if not battle_over and wall_hp_ratio > 0.0 and wall_hp_ratio <= CombatFeel.LOW_HP_VIGNETTE_RATIO:
		dirty = true
	if streak_count >= 3:
		dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	if not battle_over and wall_hp_ratio > 0.0 and wall_hp_ratio <= CombatFeel.LOW_HP_VIGNETTE_RATIO:
		_draw_low_hp_pulse()
	if not battle_over and streak_count >= 3:
		_draw_streak_badge()
	if banner_active and _banner_timer > 0.0:
		_draw_boss_banner()


func _draw_low_hp_pulse() -> void:
	var severity: float = 1.0 - (wall_hp_ratio / maxf(0.01, CombatFeel.LOW_HP_VIGNETTE_RATIO))
	var beat: float = 0.45 + 0.55 * absf(sin(_pulse * (1.1 + severity * 0.7)))
	var alpha: float = (0.14 + 0.20 * severity) * beat
	var col := Color(0.88, 0.08, 0.10, alpha)
	var edge: float = 42.0 + severity * 26.0
	draw_rect(Rect2(0.0, 0.0, 1920.0, edge), col, true)
	draw_rect(Rect2(0.0, 1080.0 - edge, 1920.0, edge), col, true)
	draw_rect(Rect2(0.0, edge, edge, 1080.0 - edge * 2.0), col, true)
	draw_rect(Rect2(1920.0 - edge, edge, edge, 1080.0 - edge * 2.0), col, true)


func _draw_streak_badge() -> void:
	# Positioned cleanly below the 144x144 medallions + currency row (zero overlap).
	var x: float = 24.0
	var y: float = 224.0
	var w: float = 236.0 + _streak_pop * 8.0
	var h: float = 68.0
	var rect := Rect2(x, y, w, h)
	var accent_col: Color = Color(0.96, 0.76, 0.32, 0.98) if surge_active else Color(0.72, 0.86, 0.98, 0.94)
	draw_style_box(_inset_box, rect)
	# Decay progress bar tucked neatly inside bottom rim
	var bar_w: float = (w - 18.0) * streak_ratio
	draw_rect(Rect2(x + 9.0, y + h - 10.0, bar_w, 4.0), accent_col, true)

	var font: Font = FortressStyle.title_font()
	var main_txt: String = "🔥 ×%d SERİ!" % streak_count if surge_active else "×%d SERİ" % streak_count
	draw_string_outline(font, Vector2(x + 14.0, y + 32.0), main_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 4, Color(0.03, 0.02, 0.01, 0.95))
	draw_string(font, Vector2(x + 14.0, y + 32.0), main_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, accent_col)
	var sub_txt: String = "+%d%% Mana Akışı" % int(round(CombatFeel.STREAK_MANA_REGEN_BONUS * 100.0)) if surge_active else "%d seride Mana Akışı" % CombatFeel.STREAK_SURGE_THRESHOLD
	draw_string(FortressStyle.body_font(), Vector2(x + 14.0, y + 52.0), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.90, 0.88, 0.82, 0.92))


func _draw_boss_banner() -> void:
	# Compact V1 stone-and-bronze callout tucked cleanly under the top-center Boss HP slot (y=96..170).
	var elapsed: float = _banner_duration - _banner_timer
	var fade_in: float = clampf(elapsed / 0.22, 0.0, 1.0)
	var fade_out: float = clampf(_banner_timer / 0.35, 0.0, 1.0)
	var a: float = minf(fade_in, fade_out)
	var rect := Rect2(610.0, 96.0, 700.0, 72.0)
	var tinted_box: StyleBoxTexture = _frame_box.duplicate() as StyleBoxTexture
	tinted_box.modulate_color = Color(1.0, 1.0, 1.0, 0.94 * a)
	draw_style_box(tinted_box, rect)

	var tfont: Font = FortressStyle.title_font()
	var tsz: Vector2 = tfont.get_string_size(banner_title, HORIZONTAL_ALIGNMENT_CENTER, -1, 26)
	var tx: float = 960.0 - tsz.x * 0.5
	draw_string_outline(tfont, Vector2(tx, 128.0), banner_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 5, Color(0.03, 0.01, 0.01, 0.95 * a))
	draw_string(tfont, Vector2(tx, 128.0), banner_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(_banner_accent.r, _banner_accent.g, _banner_accent.b, a))

	var sfont: Font = FortressStyle.body_font()
	var ssz: Vector2 = sfont.get_string_size(banner_subtitle, HORIZONTAL_ALIGNMENT_CENTER, -1, 20)
	var sx: float = 960.0 - ssz.x * 0.5
	draw_string_outline(sfont, Vector2(sx, 154.0), banner_subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 4, Color(0.03, 0.01, 0.01, 0.95 * a))
	draw_string(sfont, Vector2(sx, 154.0), banner_subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.95, 0.92, 0.84, a))
