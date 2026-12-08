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
> **Superseded in part by Phase R (GDD v2, 2026-12-03).** Chests, merchant, materials, evolution, equipped relics, wall items and the 4-tab hub from T5.5–T5.7 are being removed or simplified. Keep the battle, VFX, audio, enemy art and realm content.
- [x] **T5.1** Drag-to-aim spell targeting, Frost Nova, rich skill VFX, and element combos (Ice+Lightning Shatter, Ice+Fire Steam).
- [x] **T5.2** Top-down 2.5D dark-fantasy arena, full-height left castle rampart with 2 turret pads, and clean Defender-style HUD (bottom-left HP/Mana, bottom-right skills, top wave progress bar).
- [x] **T5.3** Economy & 500+ stage scaling: 8-realm multiverse (`realms.json`), procedural Stage 11–500+ generator (every 10th mini-boss, every 50th mega-boss), 3-tab Upgrade Hub (Arbalet / Kale / Büyü) with long-term levels, Crit, Knockback, Bonus Gold, and Spell upgrades.
- [x] **T5.4** Fortress defenses: 2 mountable wall auto-turrets + upgradeable front-of-wall Lava Moat.
- [x] **T5.5** Fortress Command Core Data & Inventory Architecture: `weapons.json` (9 unique crossbows w/ 3 evolution tiers), `turrets.json` (6 turrets for 2 independent slots), `fortress.json` (4 walls, 3 moats), `relics.json` (16 relics w/ 1★–5★ & 4 active slots), `materials.json` (8 Realm Essences, Evolve Runes, Chest Keys), `shop.json` (free chests & market), expanded `skills.json` (9 active spells), `InventoryService`, `GameState` + `SaveManager` v2 migration, and headless unit tests (`test_inventory.gd`).
- [x] **T5.6** Illustrated Fortress Hub UI (`Kale Karargâhı`): rich dark-fantasy card-based UI with bespoke item/weapon/relic/chest icons, rarity borders, animations, and 4 unified tabs — **Cephanelik** (Loadout & Evolution), **Araştırma** (Stats), **Çanta & Tılsımlar** (Relics & Materials), and **Tüccar** (Animated Chest Opening & Free Market) + polished Main Menu.
- [x] **T5.7** Battle Loadout Integration & Roguelite Wave Cards: wire equipped crossbow unique mechanics (piercing plasma, frost slow, explosive fire, void pull, etc.), 2 independent turret types, wall/moat passives, 4 active relics, stage loot rewards on Result Screen, and wave-intermission 1-of-3 Roguelite Card selection.
- [x] **T5.8** Real articulated 2D enemy animations (`AnimationPlayer` walk/attack/death) + skill animations/VFX & high-quality CC0 fantasy SFX & battle music.
  - Realm 1 enemy animations complete (6/6: grunt, runner, flyer, ranged, tank, boss_forest — 8-frame 4×2 walk/attack + 4-frame death sheets). All 9 skill VFX animations, radial glow particles, 10 new fantasy SFX, and looping menu/battle music wired.
- [x] **T5.9** Distinct Realm Content (all 8 realms: unique top-down arena art, realm-themed enemies & bosses) + Endless Mode with local high-scores + offline Achievements/Quests.

## Phase R: Revamp — "Sade Kale, Sonsuz Sefer" (GDD v2)
Source docs: `GDD.md` (v2), `UX_FLOW.md`, `LEVEL_DESIGN.md`, `CORE_SYSTEM.md`, `TECH.md`. Tags: **[Code] [Art] [Design]** (tool-agnostic). Work top-down; one task = one commit.

### R0: Foundation fixes
- [x] **R0.1** [Code] `git tag pre-revamp` on the last commit before R0.2. *Accept:* tag exists.
- [x] **R0.2** [Code] Battle end lock: on victory/defeat stop spawner, archer, turrets, moat, enemies and in-flight projectiles; no reward or HP change afterwards. *Accept:* headless test fires an enemy projectile after victory and wall HP + gold stay unchanged.
- [x] **R0.3** [Code] Gold display: HUD shows bank + session, result shows exactly what was saved, no double count. *Accept:* test: result gold == saved gold delta == main menu delta, for victory and defeat.
- [x] **R0.4** [Code] Dev tools (resource boost, unlock all, jump to stage) only when `OS.is_debug_build()`, moved under Settings. First boot, load and reset follow one unlock rule (only stage 1 open on a new save). Reset needs double confirm. *Accept:* release-template export shows no dev buttons; new save → only stage 1 open after reload.

### R1: Design docs
- [x] **R1.1** [Design] `GDD.md` v2, new `UX_FLOW.md`, new `LEVEL_DESIGN.md`, Phase R in `ROADMAP.md`, `TECH.md` v3 target architecture, `AGENTS.md` doc table. *Accept:* docs committed; no code change.

### R2: Data diet & save v3
- [x] **R2.1** [Code] Archive `materials.json`, `shop.json`, `relics.json`, `formations.json` → `game/data/_archive/`. Add `trophies.json` (8), `unlocks.json`, `stage_rhythm.json`, `stage_curve.json`, `encounters.json` (seed: port existing formations), `cycles.json`, `bosses.json`. Update item JSONs per `TECH.md` (no evolve fields, `price`, `max_level`, `visual_tiers`). `upgrades.json` → 8 stats (all gold; multishot also gold). `DataDB` getters updated. *Accept:* headless boot has no errors; `DataDB` validation test lists 0 missing references.
- [x] **R2.2** [Code] Split `inventory_service.gd` into `shop_service.gd`, `loadout_service.gd`, `unlock_service.gd`, `reward_service.gd` (each < 300 lines). *Accept:* `test_shop.tscn` (buy/upgrade/equip, gems only for unlocks) passes.
- [x] **R2.3** [Code] `SaveManager` v3: atomic write (`save.json.tmp` → rename) + `.bak`; v2→v3 migration (keep stages, stars, gold, gems, owned weapons/turrets/skills/moats; essences/runes/keys → gold at a fixed rate; weapon levels rescaled to new caps; relics dropped; unknown future version refused with backup kept). *Accept:* `test_save_migration.tscn` with a real v2 fixture passes; truncated save loads `.bak`.

### R3: Shop screen
- [x] **R3.1** [Code] `shop_screen.tscn` per `UX_FLOW.md` §3.6: category bar, item grid, detail panel, castle slot strip, spell slot strip, hold-to-repeat upgrade. Reuse `fortress_style.gd`. Archive `fortress_hub*`, `fortress_relics_view.gd`, `upgrade_screen.*`, chest/merchant code. *Accept:* buy Sand crossbow → upgrade → equip → start battle → arrows pierce armor (visible).
- [x] **R3.2** [Art] Wall tier overlays (thorns / runes / energy shield) that sit on every realm wall (`wall_<realm>.png`); shop tier icons from existing 4 wall paintings; item level-tier glow frames (Lv 10/25/50). *Accept:* tiers visible in battle at Sur Lv 25/50/100 on 2 realms.

### R4: Stage engine (Sonsuz Sefer)
- [x] **R4.1** [Code] Rewrite `stage_generator.gd` per `LEVEL_DESIGN.md` §2–§7 (address, rhythm, budget/stat split, seeded composition, fallbacks, elites). Remove the 500 cap. *Accept:* `test_stage_engine.tscn` (§11) passes for 1…2000.
- [x] **R4.2** [Code] Bosses from `bosses.json`: telegraph, weak window, adds, phase 2 on big bosses; Siege stage (n % 100). Boss HP bar in HUD. *Accept:* forest boss telegraph visible and interruptible by a spell; stage 50 boss enters phase 2.
- [x] **R4.3** [Code] Cycles: `cycles.json` rules as small functions + atmosphere layer in `realm_atmosphere.gd` (night, storm, blood moon, fog). *Accept:* stages 81, 161, 241, 321 show different atmosphere and the rule is observable.

### R5: Menu, map & progressive unlocks
- [x] **R5.1** [Code] Main menu per `UX_FLOW.md` §3.1 (OYNA → next stage, Shop, Map, 2 icons). *Accept:* launch → battle in 2 taps.
- [x] **R5.2** [Code] `campaign_map.tscn` replaces `stage_select` (realm pages, cycle picker, "go to last", stage card popup, Endless gate). *Accept:* can open any unlocked stage incl. cycle 2.
- [x] **R5.3** [Code] `unlock_service` + `unlocks.json` wiring: hidden locked systems, "Yeni açıldı!" result card, red-dot rules, 3 one-time tips, auto-pause on focus loss. *Accept:* new save: only OYNA visible; after stage 1 Shop appears; minimizing the window pauses battle.
- [x] **R5.4** [Art] Map realm panels (8), node icons (normal, boss, big boss, siege, locked, stars), menu background per current realm.

### R6: Battle flow completion
- [x] **R6.1** [Code] Pause menu (Devam / Yeniden / Ayarlar / Çık with confirm). Spell slot radial cooldown; wave bar progresses within a wave. *Accept:* manual check per `UX_FLOW.md` §3.2–3.3.
- [x] **R6.2** [Code] Every equipped item works in battle: 2 different turrets, moat type, 3 spell slots with level, arrow element, wall tiers, trophies. Split `battle.gd` (< 300 lines each: `battle_flow.gd`, `battle_rewards.gd`). *Accept:* one scenario test per item type in `test_battle_loadout_loop`.
- [x] **R6.3** [Code] Result screen per `UX_FLOW.md` §3.5: first-clear vs replay rewards, gem rules (GDD §5), max 1 new card, defeat hint by cause. *Accept:* gems for a 3★ stage are granted once only.

### R7: Content Pack 1 (see `LEVEL_DESIGN.md` §14)
- [x] **C1** [Design + Code + Art] Forest + Desert: 10 encounters each (2 signature), 2 bosses with telegraph/weak window, elite affixes, 2 trophies. *Accept:* stages 1–20 playable by hand; each slot role is recognisable; engine test passes.

### R8: Visual polish
- [x] **R8.1** [Art] Shop, map, result and pause screens in the dark-fantasy UI kit; missing boss sprites for realms 3–8 queued per pack. *Accept:* 1280×720 and 1920×1080 screenshots: all text readable, no clipping, touch targets ≥ 96 px.

### R9: Balance & owner playtest
- [x] **R9.1** [Code] `sim_balance_curve.gd` simulates a "reasonable upgrader" on stages 1–1000 (sampled); tune `stage_curve.json` + upgrade costs to: 60–120 s per stage, ~1 meaningful upgrade per win, 1–2 replays per realm. *Accept:* sim report committed in `docs/BALANCE_REPORT.md`.
- [ ] **R9.2** [Design] Owner plays stages 1–20 on a fresh save and answers: "Karışık mı? Bir bölüm daha oynamak istiyor muyum?" *Accept:* owner sign-off; issues logged as new tasks.

## Phase P: Combat Feel, Flow & Depth (Defender II/III Inspiration)
Mechanical & feel upgrades inspired by Defender II/III analysis (original numbers, GDD v2 simplicity preserved). P1–P2 ship before R9.2 playtest; P3–P4 are queued until after R9.2 feedback.
- [x] **P1** [Code] Combat feel & smart turrets (`CombatFeel` constants): diminishing hit-slow (applied to walk & attack cooldown), eased knockback with attack-cancel immunity, tighter multishot fan (`2.6°`) + nocked-bolt reload cue, shield/resist visual flash, and smart turrets (shield-aware targeting + mid-flight retarget). *Accept:* `test_p1_combat_feel.tscn` and core regression tests pass.
- [x] **P2** [Code] Battle flow & threat variety: deterministic seeded gap-fill trickle in `StageGenerator` + tighter wave breather (`1.0s`), Stage 30+ surprise Siege Catapults (`1.9×` spell vulnerability + parabolic boulder arc), Cycle 2+ dual-boss escalation, and Endless Wave 15+ enrage. *Accept:* `test_p2_flow_and_siege.tscn`, `test_stage_engine.tscn` (1…2000), and `sim_balance_curve.tscn` (1…1000) all pass.
- [x] **P3** [Code + Art] Spell geometry tiers at Lv 10/25/50 (extra meteors/chains/ice radius) + 4 drag-aim target guides (point, lane, circle, cone) + anti-tank moat interaction. *Accept:* `test_p3_spells_and_moat.tscn` passes.
- [x] **P4** [Code + Design] 4 distinct boss personalities (dasher, barrier, summoner, barrage) + hop/seed-turret enemy archetypes in C2+ content packs. *Accept:* `test_p4_bosses_and_archetypes.tscn` passes.

### Content packs (after R9, repeatable)
- [x] **C2** Snow, Volcano, Shadow (+ big boss 50). *Accept:* 10 encounters each (2 signature), 3 bosses with personalities/telegraphs/trophies, Big Boss 50 verified, `test_c2_content_pack.tscn` and `test_stage_engine.tscn` pass.
- [x] **C3** Steampunk, Cyberpunk, Cosmic (cycle 1 complete). *Accept:* 10 encounters each (2 signature), all 8 Cycle 1 realms handcrafted (80 realm encounters total), 3 bosses & trophies valid, `test_c3_content_pack.tscn` and `test_stage_engine.tscn` pass.
- [x] **C4** Cycles 2–3 rules & atmospheres, Siege 100, +10 mixed encounters. *Accept:* 10 C4 mixed encounters (`min_stage: 81`), Cycle 2 moonlight & Cycle 3 storm lightning atmospheres, Siege 100 pincer + 2 catapults + dual boss, `test_c4_cycles_and_siege100.tscn` and `test_stage_engine.tscn` pass.
- [x] **C5** Long Range cycle rule, Frenzied elite affix and 10 cross-realm encounters from stage 401. *Accept:* `test_c5_content_pack.tscn` and `test_stage_engine.tscn` pass.
- [ ] **C6+** One cycle rule + 8–12 encounters + 1 elite affix per pack.

## Phase Q: Depth, Game Juice & Replayability (Pre-Release Expansion)
Deepening combat presentation, roguelite build variety, tactical readability, and audio/localization polish while preserving GDD v2 simplicity (2 currencies, 1 shop screen).
- [x] **Q1** [Code + UI] Battle speed toggle (`1× / 2×` with `Engine.time_scale` safety), Kill-Streak Combo Surge (`+20%` mana regen at 12+ streak + milestone callouts), Wall low-HP crimson heartbeat vignette, and cinematic Boss entrance / Phase 2 personality banner. *Accept:* `test_q1_battle_juice.tscn`, `test_r61_pause_and_hud.tscn`, and `test_r81_visuals.tscn` pass.
- [x] **Q2** [Code + Design] Roguelite Wave Card Expansion (`8 → 18` build-defining cards: temporary +1 arrow, chill/burn arrows, spell cooldown echo, vampiric wall, boss slayer, crit chain, moat boil) + 1 free Reroll per stage + active-cards build chip strip in Pause menu. *Accept:* `test_q2_wave_cards.tscn`, `test_wave_cards_and_boss.tscn`, and `test_r81_visuals.tscn` pass.
- [x] **Q3** [Code + UI] Post-battle Damage Breakdown (Crossbow / Turrets / Spells / Moat + best streak on Result Screen), pre-battle Threat & Boss Personality preview badges on `StageCardPopup`, and Settings volume sliders + Screen Shake toggle. *Accept:* `test_q3_analytics_and_settings.tscn`, `test_r63_result_screen.tscn`, `test_r52_campaign_map.tscn`, `test_r04_dev_and_unlocks.tscn`, and `test_r81_visuals.tscn` pass.
- [x] **Q4** [Audio + Code] Expanded procedural CC0 combat SFX (shield clang, catapult launch, combo chime, wave horn, boss roar, card reroll), distinct Boss Battle music (`music_boss`), and TR/EN localization table foundation (`LocalizationService` + `localization.json` + Settings toggle). *Accept:* `test_q4_audio_assets.tscn` and `test_q4_audio_and_localization.tscn` pass.

## Phase V: Visual Cohesion & Art Direction Overhaul *(Joint Gemini + Codex — queued, non-blocking)*
Source doc: `docs/VISUAL_OVERHAUL_PLAN.md` (locked jointly with Codex before asset/UI rewrites; core gameplay & GDD v2 simplicity unchanged).
- [x] **V0** [Design] Joint Gemini + Codex visual overhaul plan finalized and approved by owner (`docs/VISUAL_OVERHAUL_PLAN.md`).
- [x] **V1** [Art + UI] Unified single UI material kit (retire clashing flat navy boxes vs ornate stone mismatch) across Main Menu, Shop, Map, Stage Popup, Pause, Settings, Result, and Wave Cards.
- [ ] **V2** [UI + VFX] Clean, unified Battle HUD redesign (zero overlapping banners/bars, medallion speed button, subtle world-space enemy HP bars & icon cues, shader/textured shield & telegraph VFX).
- [ ] **V3** [Art + Shader] Battlefield visual cohesion: recessed rocky/earth-banked Moat redesign, castle-to-ground blending + lit crossbow bastion mount, weapon battle scale/contrast, and calm figure-ground floor separation.
- [ ] **V4** [Art + Anim] Gold-standard Realm 1 (Forest) mobile-readable creature & animation pilot (clean bold forms, zero crunchy downscale noise, crisp walk/attack/death motion).
- [ ] **V5** [Art + QA] Roll out approved V4 visual/animation standard to Realms 2–8 + full desktop/mobile visual sign-off.

## Phase 6: Release
- [x] **T6.1** Final name + logo + icon (replace the "Defender IV" placeholder everywhere; trademark risk) + remove temporary `# DEV:` unlocks. *Accept:* `project.godot`, `main.tscn`, `main_menu.tscn`, and `game/icon.svg` branded as **Citadel of Realms**; zero `# DEV:` hacks; `test_r51_main_menu.tscn` and `test_r04_dev_and_unlocks.tscn` pass.
  - [x] Painted branding polish. The main menu uses a transparent 1920×1080 title emblem and the project uses a 1024×1024 app icon. `test_r51_main_menu.tscn` and `test_r81_visuals.tscn` pass.
- [ ] **T6.2** Windows build on itch.io.
- [ ] **T6.3** Google Play internal testing → release (privacy policy page, store listing).
- [ ] **T6.4** iOS build on the Mac → TestFlight → App Store.
