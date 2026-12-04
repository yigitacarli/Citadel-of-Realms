# Technical Design

> **v3 target architecture (Phase R, GDD v2).** Sections marked *(target)* describe what Phase R builds; until the matching ROADMAP task is ticked, the old v2 code still exists. Old v2 systems (chests, merchant, materials, evolution, relics, 4-tab hub) are being archived, not extended.

## Stack
- Godot **4.4+** stable (installed: 4.7.2), GDScript with static typing (`var hp: int = 10`, typed signatures).
- Renderer: Mobile. Base viewport 1920×1080, stretch `canvas_items`, aspect **`keep`** (letterbox; fixed 16:9 layout). Windows default window 1280×720, not resizable. Mobile: `sensor_landscape`; safe-area handling is part of T4.2.
- Physics: `Area2D` for arrows and enemy hitboxes (lightweight, deterministic movement).
- Input: battle aiming uses `_unhandled_input` so HUD buttons consume touches first. Mouse emulates touch.
- Collision layers: 1 Castle wall · 2 Enemies · 3 (`4`) Player projectiles · 4 (`8`) Enemy projectiles.
- Addons: none. List any added addon here with purpose and license.

## Folder layout (`game/` = res://)
```
game/
├─ project.godot
├─ autoload/        # data_db.gd, game_state.gd, save_manager.gd, audio_manager.gd
├─ scenes/
│  ├─ main/         # main.tscn (boot → main_menu.tscn)
│  ├─ ui/           # main_menu, shop_screen*, campaign_map*, result_screen, pause_menu*, wave_card_picker,
│  │                #   achievements_overlay, settings_overlay*, fortress_style.gd (shared UI kit)
│  ├─ battle/       # battle.tscn (+ battle_flow.gd*, battle_rewards.gd*), castle, archer, wave_spawner,
│  │                #   lava_moat, skill_controller, realm_atmosphere, vfx_helper, battle_hud
│  ├─ enemies/      # enemy_base.tscn + per-type scenes, boss_behavior.gd
│  ├─ projectiles/  # arrow, enemy_projectile
│  └─ towers/       # wall_turret
├─ scripts/         # pure logic, no scene access:
│                   #   combat.gd, battle_loadout.gd, stage_generator.gd, endless_wave_generator.gd,
│                   #   shop_service.gd*, loadout_service.gd*, unlock_service.gd*, reward_service.gd*,
│                   #   achievement_service.gd
├─ data/            # JSON content (see schemas); data/_archive/ = retired v2 files
├─ tests/           # headless test scenes
└─ assets/          # sprites/, icons/, ui/, audio/, fonts/, shaders/, ui_theme.tres; assets/_archive/
```
`*` = created in Phase R. Naming: files `snake_case`, classes `PascalCase`, autoloads `PascalCase`, signals past tense.

## Architecture
- **Autoloads**
  - `DataDB`: loads every `data/*.json` at boot, validates cross-references (enemy ids, scenes, item ids), typed getters.
  - `GameState` *(target v3)*: `gold`, `gems`, `max_cleared_stage`, `stage_stars{}`, `owned{weapons,skills,turrets,moats}` → level, `equipped{weapon, skills[3], turrets[2], moat}`, `upgrades{stat → level}`, `trophies[]`, `seen_flags[]`, `endless_best`, `achievements{}`, `settings{}`.
  - `SaveManager` *(target v3)*: `SAVE_VERSION = 3`, atomic write (`save.json.tmp` → rename, previous copied to `save.json.bak`), v2→v3 migration, refuses unknown future versions (keeps file untouched). Saves after every stage result and every shop action.
  - `AudioManager`: SFX pool + music, volumes from settings.
- **Services (`scripts/`, pure static logic, unit-tested)**
  - `Combat`: damage math (see `CORE_SYSTEM.md`).
  - `BattleLoadout.build(GameState, DataDB)`: one immutable battle summary; all battle actors read only from it.
  - `StageGenerator` *(target)*: `build(n) -> Dictionary` per `LEVEL_DESIGN.md` (seeded, no upper limit).
  - `ShopService` *(target)*: price, buy, upgrade, equip; gold for levels, gems only for unlocks.
  - `UnlockService` *(target)*: reads `unlocks.json` + `max_cleared_stage`; `is_unlocked(id)`, `newly_unlocked(prev, now)`, `next_hint()`.
  - `RewardService` *(target)*: stage gold, first-clear vs replay, gems, trophies; returns one reward record applied once.
- **Battle scene** owns spawner, castle, archer, turrets, moat, HUD. Signals up, method calls down. A single `battle_over` state freezes every actor (see `CORE_SYSTEM.md` §5).
- Enemies: `Area2D` state machine (`WALK → ATTACK → DEAD`), stats from `DataDB` × stage multipliers; elites get affix components.

## Data schemas (JSON, all numbers are our own)
Existing (kept, fields trimmed in R2):
- `enemies.json`: `{ id, name, hp, atk, def, speed, range, attack_interval, element, flying, resist, status_resist, gold, scene }`
- `realms.json`: `{ id, index, name, tint, enemies[], boss, formation_enemy_map{} }` (`stage_start/end` become derived from the address formula).
- `weapons.json`, `skills.json`, `turrets.json` *(target)*: `{ id, name, desc, element, realm, unlock_stage, price:{currency, amount}, max_level, level_growth{...}, visual_tiers:[10,25,50], special_id, special_desc, icon }` — no `evolve_*`, `evolves_to`, `rarity` is cosmetic only.
- `fortress.json` *(target)*: `{ moats:[...], wall_tiers:[{min_level, overlay, reflect, mana_regen, wave_shield}] }` — wall art comes from `assets/sprites/fortress/wall_<realm>.png`.
- `upgrades.json` *(target)*: 8 stats `{ id, name, desc, max_level, base_cost, cost_growth, base_value, value_growth, unit }`, all gold.
- `skills.json` params unchanged; `achievements.json`, `wave_cards.json` unchanged.

New in Phase R (schemas and examples in `LEVEL_DESIGN.md`):
- `encounters.json`, `stage_rhythm.json`, `stage_curve.json`, `cycles.json`, `bosses.json`
- `trophies.json`: `{ id, boss, name, desc, stat, value, icon }`
- `unlocks.json`: `[{ id, after_stage, label, grant? }]`

Retired → `data/_archive/`: `materials.json`, `shop.json`, `relics.json`, `formations.json` (moved into encounters).

## Testing
- Parse/boot check: `godot --headless --path game --quit` (must print no script errors).
- Unit/scenario tests (each prints PASS/FAIL and exits non-zero on failure):
  - `godot --headless --path game -s res://tests/test_combat.gd`
  - `godot --headless --path game res://tests/test_stage_engine.tscn` *(R4.1)*
  - `godot --headless --path game res://tests/test_shop.tscn` *(R2.2)*
  - `godot --headless --path game res://tests/test_unlocks.tscn` *(R5.3)*
  - `godot --headless --path game res://tests/test_save_migration.tscn` *(R2.3)*
  - `godot --headless --path game res://tests/test_battle_loadout_loop.tscn`
  - `godot --headless --path game res://tests/sim_balance_curve.tscn`
- Tests that reference archived systems (`test_inventory`, `test_fortress_hub`) are archived with them in R2/R3.
- Manual checklist per ROADMAP task; UI checked at 1280×720 and 1920×1080.

## Builds / export
- Windows: preset "Windows Desktop" → `build/windows/`; release template must hide dev tools (`OS.is_debug_build()`).
- Android: Android SDK + JDK 17 + debug keystore; preset "Android", arm64-v8a, min SDK 24.
- iOS: on the owner's Mac with Xcode. **Last phase.**
- `build/` is git-ignored.
