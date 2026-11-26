# Roadmap

Work top-down. One task = one commit. Tick `[x]` when the acceptance criteria pass.

## Phase 0: Setup
- [x] **T0.1** Install Godot 4.4+ stable (e.g. `winget install GodotEngine.GodotEngine`) and make `godot` callable from a terminal. *Accept:* `godot --version` prints 4.4+.
- [x] **T0.2** Open `game/project.godot`, create `scenes/main/main.tscn` (a Label "Defender IV"), set it as the main scene. *Accept:* F5 shows the label; the headless check passes.
- [x] **T0.3** *(optional, inspiration)* Deeper analysis of `reverse-engineering/*.apk` using the REA tool or jadx/apktool: damage formula, difficulty curve across stages, economy and upgrade cost curves, enemy AI. Write findings **in our own words, with no copied tables** to `docs/RESEARCH.md`. Never copy assets.

## Phase 1: Prototype (placeholder shapes)
- [x] **T1.1** Battle scene: battlefield ground band, castle wall (ColorRect) on the **left** with smooth HP bar, launched from `main.tscn`.
- [x] **T1.2** Archer on the wall: touch/hold on battlefield (`_unhandled_input`) to rotate bow smoothly and auto-fire **straight-line** arrows on cooldown.
- [x] **T1.3** `EnemyBase` (`Area2D`): spawns on the right in a Y-lane, walks left, stops at the wall, attacks on an interval, shows temporary HP bar on damage, brief hit-slow, dies on 0 HP.
- [x] **T1.4** `DataDB` autoload (`autoload/data_db.gd`) plus `data/enemies.json` and `data/stages.json`. Spawner reads stage 1 waves.
- [x] **T1.5** 3 enemy types: grunt, runner, flyer.
- [x] **T1.6** Win/lose result screen (Turkish UI); restart button.
*Phase accept:* the owner can play one full stage on Windows and it feels responsive.

## Phase 2: Core loop
- [x] **T2.1** `GameState` + `SaveManager` (gold, stage progress, upgrade levels).
- [x] **T2.2** Main menu → stage select (10 stages, locked/unlocked, stars).
- [x] **T2.3** Upgrade screen driven by `data/upgrades.json` (bow damage, fire rate, wall HP, mana).
- [x] **T2.4** Mana bar + 2 skills (e.g. Lightning Strike, Fire Rain) with cooldowns.
- [x] **T2.5** `scripts/combat.gd` with element system + headless unit tests (`game/tests/test_combat.gd`).
- [x] **T2.6** Enemies: ranged and tank; stage 10 boss (placeholder).
- [x] **T2.7** Balance pass on stages 1–10.
*Phase accept:* 10 playable stages with persistent progression.

## Phase 3: Art & audio
- [x] **T3.1** Finalize `docs/ART_STYLE.md`; generate castle, mounted crossbow, 5 enemies + boss, and forest background.
- [x] **T3.2** Sprite animations (walk/attack/death) via procedural squash-and-stretch, bounce, lunge, and death tumble.
- [x] **T3.3** VFX (hit sparks, elemental particles), screen shake, damage numbers.
- [x] **T3.4** SFX + AudioManager autoload (original procedural CC0 WAVs; licenses recorded in `game/assets/LICENSES.md`).

## Phase 4: Android *(deferred until Windows version is fully polished)*
- [ ] **T4.1** Android export setup (SDK, JDK 17, debug keystore); APK runs on the owner's phone.
- [ ] **T4.2** Touch tuning, safe areas/notch, performance (60 fps on a mid-range phone).

## Phase 5: Defender IV Identity, Polish & Content (Windows First)
- [x] **T5.1** Drag-to-aim spell targeting, Frost Nova, rich skill VFX, and element combos (Ice+Lightning Shatter, Ice+Fire Steam).
- [x] **T5.2** Top-down 2.5D dark-fantasy arena, full-height left castle rampart with 2 turret pads, and clean Defender-style HUD (bottom-left HP/Mana, bottom-right skills, top wave progress bar).
- [x] **T5.3** Economy & 500+ stage scaling: 8-realm multiverse (`realms.json`), procedural Stage 11–500+ generator (every 10th mini-boss, every 50th mega-boss), 3-tab Upgrade Hub (Arbalet / Kale / Büyü) with long-term levels, Crit, Knockback, Bonus Gold, and Spell upgrades.
- [x] **T5.4** Fortress defenses: 2 mountable wall auto-turrets + upgradeable front-of-wall Lava Moat.
- [ ] **T5.5** Roguelite wave card selection: pick 1 of 3 temporary buffs between waves (ricochet, explosive shots, crit mana, etc.).
- [ ] **T5.6** Real articulated 2D enemy animations (`AnimationPlayer` walk/attack/death) + high-quality CC0 fantasy SFX & battle music.
- [ ] **T5.7** Worlds 2–4 (Crimson Desert, Frozen Peak, Volcanic Rift), unique realm bosses, and Endless Mode with local high-scores.

## Phase 6: Release
- [ ] **T6.1** Final name + logo + icon (replace the "Defender IV" placeholder everywhere; trademark risk).
- [ ] **T6.2** Windows build on itch.io.
- [ ] **T6.3** Google Play internal testing → release (privacy policy page, store listing).
- [ ] **T6.4** iOS build on the Mac → TestFlight → App Store.
