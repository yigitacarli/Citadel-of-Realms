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

## Phase 5: Content & twists
- [x] **T5.1** Drag-to-aim spell targeting, Frost Nova, rich skill VFX, and element combos (Ice+Lightning Shatter, Ice+Fire Steam).
- [ ] **T5.2** Towers on wall slots.
- [ ] **T5.3** Roguelite card pick between waves; playtest; keep or cut.
- [ ] **T5.4** Worlds 2–4, more enemies/bosses, endless mode.

## Phase 6: Release
- [ ] **T6.1** Final name + logo + icon (replace the "Defender IV" placeholder everywhere; trademark risk).
- [ ] **T6.2** Windows build on itch.io.
- [ ] **T6.3** Google Play internal testing → release (privacy policy page, store listing).
- [ ] **T6.4** iOS build on the Mac → TestFlight → App Store.
