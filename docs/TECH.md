# Technical Design

## Stack
- Godot **4.4+** stable, GDScript (static typing: `var hp: int = 10`, typed function signatures).
- Renderer: Mobile. Viewport 1920×1080, stretch `canvas_items`, aspect `expand`, landscape.
- Physics: Godot 2D physics. Arrows are `Area2D`s moved manually (ballistic) for determinism.
- Addons: none yet. List any added addon here with its purpose and license.

## Folder layout (`game/` = res://)
```
game/
├─ project.godot
├─ autoload/        # singletons: GameState.gd, SaveManager.gd, DataDB.gd, AudioManager.gd
├─ scenes/
│  ├─ main/         # main.tscn (boot → menu)
│  ├─ ui/           # menu, hud, upgrade_screen, result_screen
│  ├─ battle/       # battle.tscn, castle.tscn, archer.tscn, spawner
│  ├─ enemies/      # enemy_base.tscn + per-type inherited scenes
│  ├─ projectiles/  # arrow.tscn, skill effects
│  └─ towers/
├─ scripts/         # shared non-scene scripts (combat math, enums)
├─ data/            # JSON content (see schemas below)
└─ assets/          # sprites/, audio/, fonts/, vfx/
```
Naming: files `snake_case`, classes `PascalCase` (`class_name EnemyBase`), signals past tense (`died`, `wall_damaged`).

## Architecture
- **Autoloads**
  - `DataDB`: loads all `data/*.json` at boot, exposes typed getters (`get_enemy(id)`).
  - `GameState`: currencies, upgrade levels, unlocked stages, current stage.
  - `SaveManager`: JSON save/load at `user://save.json`, with a `version` field for migrations.
  - `AudioManager`: SFX pool + music.
- **Battle scene** owns the wave spawner, castle, archer, HUD. Communicate via **signals** up, method calls down.
- **Combat math** is centralized in `scripts/combat.gd` (pure static functions → unit-testable):
  `damage = max(1, atk * element_multiplier(atk_el, target_el) * (1 - resist) - def)`; crits ×2.
  Element multiplier: strong = 1.5, weak = 0.75, else 1.0. Cycle Wind>Earth>Water>Fire>Wind.
- Enemies: `CharacterBody2D` with a simple state machine (`WALK → ATTACK → DEAD`), stats injected from DataDB.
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
- Combat math unit tests: add **GUT** addon in Phase 2 (`game/addons/gut`), tests in `game/tests/`.
- Manual playtest checklist per ROADMAP task.

## Builds / export
- Windows: export preset "Windows Desktop" → `build/windows/`.
- Android: needs Android SDK + JDK 17 + debug keystore (Godot Editor Settings → Export → Android). Export preset "Android", arm64-v8a, min SDK 24.
- iOS: on the owner's Mac with Xcode; export preset "iOS" → Xcode project → archive. **Last phase.**
- `build/` is git-ignored.
