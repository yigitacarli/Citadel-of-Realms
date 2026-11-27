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

## Phase 5: Defender IV Identity, Fortress Command System, Polish & Content (Windows First)
- [x] **T5.1** Drag-to-aim spell targeting, Frost Nova, rich skill VFX, and element combos (Ice+Lightning Shatter, Ice+Fire Steam).
- [x] **T5.2** Top-down 2.5D dark-fantasy arena, full-height left castle rampart with 2 turret pads, and clean Defender-style HUD (bottom-left HP/Mana, bottom-right skills, top wave progress bar).
- [x] **T5.3** Economy & 500+ stage scaling: 8-realm multiverse (`realms.json`), procedural Stage 11–500+ generator (every 10th mini-boss, every 50th mega-boss), 3-tab Upgrade Hub (Arbalet / Kale / Büyü) with long-term levels, Crit, Knockback, Bonus Gold, and Spell upgrades.
- [x] **T5.4** Fortress defenses: 2 mountable wall auto-turrets + upgradeable front-of-wall Lava Moat.
- [x] **T5.5** Fortress Command Core Data & Inventory Architecture: `weapons.json` (9 unique crossbows w/ 3 evolution tiers), `turrets.json` (6 turrets for 2 independent slots), `fortress.json` (4 walls, 3 moats), `relics.json` (16 relics w/ 1★–5★ & 4 active slots), `materials.json` (8 Realm Essences, Evolve Runes, Chest Keys), `shop.json` (free chests & market), expanded `skills.json` (9 active spells), `InventoryService`, `GameState` + `SaveManager` v2 migration, and headless unit tests (`test_inventory.gd`).
- [x] **T5.6** Illustrated Fortress Hub UI (`Kale Karargâhı`): rich dark-fantasy card-based UI with bespoke item/weapon/relic/chest icons, rarity borders, animations, and 4 unified tabs — **Cephanelik** (Loadout & Evolution), **Araştırma** (Stats), **Çanta & Tılsımlar** (Relics & Materials), and **Tüccar** (Animated Chest Opening & Free Market) + polished Main Menu.
- [x] **T5.7** Battle Loadout Integration & Roguelite Wave Cards: wire equipped crossbow unique mechanics (piercing plasma, frost slow, explosive fire, void pull, etc.), 2 independent turret types, wall/moat passives, 4 active relics, stage loot rewards on Result Screen, and wave-intermission 1-of-3 Roguelite Card selection.
- [x] **T5.8** Real articulated 2D enemy animations (`AnimationPlayer` walk/attack/death) + skill animations/VFX & high-quality CC0 fantasy SFX & battle music.
  - Realm 1 enemy animations complete (6/6: grunt, runner, flyer, ranged, tank, boss_forest — 8-frame 4×2 walk/attack + 4-frame death sheets). All 9 skill VFX animations, radial glow particles, 10 new fantasy SFX, and looping menu/battle music wired.
- [ ] **T5.9** Distinct Realm Content (all 8 realms: unique top-down arena art, realm-themed enemies & bosses) + Endless Mode with local high-scores + offline Achievements/Quests.

## Phase 6: Release
- [ ] **T6.1** Final name + logo + icon (replace the "Defender IV" placeholder everywhere; trademark risk) + remove temporary `# DEV:` unlocks.
- [ ] **T6.2** Windows build on itch.io.
- [ ] **T6.3** Google Play internal testing → release (privacy policy page, store listing).
- [ ] **T6.4** iOS build on the Mac → TestFlight → App Store.
