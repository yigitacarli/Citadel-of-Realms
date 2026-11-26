# Technical Design

## Stack
- Godot **4.4+** stable (installed: 4.7.2), GDScript (static typing: `var hp: int = 10`, typed function signatures).
- Renderer: Mobile. Viewport 1920×1080, stretch `canvas_items`, aspect `expand`, landscape (`sensor_landscape` on mobile).
- Physics: Godot 2D physics (`Area2D` for arrows and enemy hitboxes for lightweight deterministic movement; no `move_and_slide` bottlenecks).
- Input: Battle aiming uses `_unhandled_input` so HUD buttons consume touches first.
- Collision Layers:
  - Layer 1 (`1`): Castle Wall
  - Layer 2 (`2`): Enemies
  - Layer 3 (`4`): Player Projectiles (Arrows / Turret shots)
  - Layer 4 (`8`): Enemy Projectiles
- Addons: none yet. List any added addon here with its purpose and license.

## Folder layout (`game/` = res://)
```
game/
├─ project.godot
├─ autoload/        # singletons: game_state.gd, save_manager.gd, data_db.gd, audio_manager.gd
├─ scenes/
│  ├─ main/         # main.tscn (boot → battle in Phase 1, menu in Phase 2)
│  ├─ ui/           # menu, hud, upgrade_screen, result_screen
│  ├─ battle/       # battle.tscn, castle.tscn, archer.tscn, spawner
│  ├─ enemies/      # enemy_base.tscn + per-type inherited scenes
│  ├─ projectiles/  # arrow.tscn, skill effects
│  └─ towers/
├─ scripts/         # shared non-scene scripts (combat math, enums)
├─ data/            # JSON content (see schemas below)
└─ assets/          # sprites/, audio/, fonts/, vfx/
```
Naming: files `snake_case`, classes `PascalCase` (`class_name EnemyBase`), autoload singleton names `PascalCase` (`DataDB`, `GameState`, `SaveManager`, `AudioManager`), signals past tense (`died`, `wall_damaged`).

## Architecture
- **Autoloads**
  - `DataDB` (`autoload/data_db.gd`): loads all `data/*.json` at boot, exposes typed getters (`get_enemy(id)`).
  - `GameState` (`autoload/game_state.gd`): currencies, upgrade levels, unlocked stages, current stage.
  - `SaveManager` (`autoload/save_manager.gd`): JSON save/load at `user://save.json`, with a `version` field for migrations.
  - `AudioManager` (`autoload/audio_manager.gd`): SFX pool + music.
- **Battle scene** owns the wave spawner, castle (left edge), archer, HUD. Communicate via **signals** up, method calls down.
- **Combat math** is centralized in `scripts/combat.gd` (pure static functions → unit-testable):
  `base = max(1.0, atk * element_multiplier(atk_el, target_el) * (1.0 - clamp(resist, 0.0, 0.95)) - def)`; crits ×2 after `base`.
  Element multiplier: strong = 1.5, weak = 0.75, else 1.0. Cycle Wind>Earth>Water>Fire>Wind.
- Enemies: `Area2D` with a simple state machine (`WALK → ATTACK → DEAD`), moving left along a Y-lane (`y` 560–940 for ground, `y` 220–440 for flyers), stats injected from `DataDB`.
- Object pooling for arrows and enemies once counts exceed ~50.

## Data schemas (JSON, all numbers are our own)
`data/enemies.json`
```json
[{ "id": "grunt", "hp": 30, "atk": 5, "def": 0, "speed": 60, "range": 40,
   "attack_interval": 1.2, "element": "none", "flying": false,
   "resist": { "wind": 0, "earth": 0, "water": 0, "fire": 0 },
   "status_resist": { "stun": 0, "freeze": 0, "burn": 0, "knockback": 0 },
   "gold": 2, "scene": "res://scenes/enemies/grunt.tscn" }]
```
`data/stages.json`
```json
[{ "id": 1, "world": "forest", "waves": [
   { "spawns": [ { "enemy": "grunt", "count": 5, "start": 0.0, "interval": 1.5 } ] }
 ], "boss": null, "reward": { "gold": 50, "gems": 0 } }]
```
`data/upgrades.json`: `{ "id", "category", "max_level", "base_cost", "cost_growth", "base_value", "value_growth", "currency" }`. Cost formula: `base_cost * cost_growth^level`.
`data/skills.json`: `{ "id", "element", "mana", "cooldown", "max_level", "evolves_to", "params": {} }`.

## Testing
- Headless parse check: `godot --headless --path game --quit`.
- Combat math unit tests: `godot --headless --path game -s res://tests/test_combat.gd` (built-in `SceneTree` test runner, zero external addon required).
- Manual playtest checklist per ROADMAP task.

## Builds / export
- Windows: export preset "Windows Desktop" → `build/windows/`.
- Android: needs Android SDK + JDK 17 + debug keystore (Godot Editor Settings → Export → Android). Export preset "Android", arm64-v8a, min SDK 24.
- iOS: on the owner's Mac with Xcode; export preset "iOS" → Xcode project → archive. **Last phase.**
- `build/` is git-ignored.
