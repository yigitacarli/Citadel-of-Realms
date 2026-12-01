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
├─ autoload/        # singletons: data_db.gd, game_state.gd, save_manager.gd, audio_manager.gd
├─ scenes/
│  ├─ main/         # main.tscn (boot → main_menu.tscn)
│  ├─ ui/           # main_menu, fortress_hub (armory/research/relics/merchant), stage_select, result_screen, card_pick
│  ├─ battle/       # battle.tscn, castle.tscn, archer.tscn, spawner, lava_moat, spell_aim_ring, vfx_helper
│  ├─ enemies/      # enemy_base.tscn + per-type inherited scenes
│  ├─ projectiles/  # arrow.tscn, enemy_projectile.tscn
│  └─ towers/       # wall_turret.tscn
├─ scripts/         # combat.gd, stage_generator.gd, inventory_service.gd
├─ data/            # JSON content: enemies, stages, realms, upgrades, skills, weapons, turrets, fortress, relics, materials, shop
└─ assets/          # sprites/, icons/, audio/, fonts/, vfx/, ui_theme.tres
```
Naming: files `snake_case`, classes `PascalCase` (`class_name EnemyBase`), autoload singleton names `PascalCase` (`DataDB`, `GameState`, `SaveManager`, `AudioManager`), signals past tense (`died`, `wall_damaged`).

## Architecture
- **Autoloads**
  - `DataDB` (`autoload/data_db.gd`): loads all `data/*.json` at boot, exposes typed getters (`get_enemy`, `get_weapon`, `get_turret`, `get_relic`, `get_material`, `get_shop_data`, etc.).
  - `GameState` (`autoload/game_state.gd`): currencies, stage progress, research upgrade levels, owned/equipped weapons, 2 turret slots, wall/moat, 3 active skills, 4 active relic slots, relic shards/stars, material bag.
  - `SaveManager` (`autoload/save_manager.gd`): JSON save/load at `user://save.json`, `SAVE_VERSION = 2` with v1→v2 backward-compatible migration.
  - `AudioManager` (`autoload/audio_manager.gd`): SFX pool + music.
- **Services (`scripts/`)**
  - `Combat` (`scripts/combat.gd`): pure static combat math (`base = max(1.0, atk * element_multiplier * (1.0 - clamp(resist, 0.0, 0.95)) - def)`, crits ×2, cycle Wind>Earth>Water>Fire>Wind).
  - `StageGenerator` (`scripts/stage_generator.gd`): deterministic scaling generator for stages 11–500 across all 8 realms.
  - `InventoryService` (`scripts/inventory_service.gd`): pure logic for equipment unlock/level/evolution, turret/wall/moat/skill/relic equipping, aggregated battle stat bonuses, stage loot rolls, and free Merchant chest/market purchases.
- **Battle scene** owns the wave spawner, castle (left edge), archer, twin turrets, moat, HUD. Communicate via **signals** up, method calls down.
- Enemies: `Area2D` with a state machine (`WALK → ATTACK → DEAD`), moving left across the top-down arena (`y = 155..930`), stats injected from `DataDB` + `StageGenerator`.

## Data schemas (JSON, all numbers are our own)
- `data/enemies.json`: `{ "id", "name", "hp", "atk", "def", "speed", "range", "attack_interval", "element", "flying", "resist", "status_resist", "gold", "scene" }`
- `data/stages.json` + `data/realms.json`: Hand-crafted stages 1–10 + 8 realms driving stages 11–500+.
- `data/upgrades.json`: `{ "id", "category", "name", "desc", "max_level", "base_cost", "cost_step", "cost_tier_mult", "base_value", "value_growth", "unit", "currency" }`
- `data/skills.json`: `{ "id", "name", "desc", "element", "aim_type", "mana", "cooldown", "max_level", "unlock_stage", "cost_currency", "cost_amount", "params" }`
- `data/weapons.json`: `{ "id", "name", "desc", "realm", "element", "rarity", "unlock_stage", "cost_currency", "cost_amount", "evolve_material", "base_dmg_bonus", "dmg_per_level", "fire_rate_mult", "special_id", "special_desc", "icon_color" }`
- `data/turrets.json`: `{ "id", "name", "desc", "element", "rarity", "unlock_stage", "cost_currency", "cost_amount", "evolve_material", "fire_interval", "damage_mult", "splash_radius", "special_id", "icon_color" }`
- `data/fortress.json`: `{ "walls": [...], "moats": [...] }`
- `data/relics.json`: `{ "id", "name", "desc", "rarity", "passive_stat", "passive_per_star", "active_effect", "active_value", "active_per_star", "icon_color" }`
- `data/materials.json`: `{ "id", "name", "desc", "category", "realm", "icon_color" }`
- `data/shop.json`: `{ "chests": [...], "market": [...] }`

## Testing
- Headless parse check: `godot --headless --path game --import --quit`.
- Unit tests:
  - `godot --headless --path game -s res://tests/test_combat.gd`
  - `godot --headless --path game res://tests/test_inventory.tscn`
- Manual playtest checklist per ROADMAP task.

## Builds / export
- Windows: export preset "Windows Desktop" → `build/windows/`.
- Android: needs Android SDK + JDK 17 + debug keystore (Godot Editor Settings → Export → Android). Export preset "Android", arm64-v8a, min SDK 24.
- iOS: on the owner's Mac with Xcode; export preset "iOS" → Xcode project → archive. **Last phase.**
- `build/` is git-ignored.


### Fortress hub UI
`scenes/ui/fortress_hub.tscn` provides the four-tab hub. `fortress_cards.gd` builds data-driven equipment, research, relic, material and merchant cards; `fortress_actions.gd` delegates mutations to `InventoryService` and `GameState`. `fortress_style.gd` uses the painted UI kit with `StyleBoxTexture` and the hub uses a dedicated full-screen painted background. State-changing actions save through `SaveManager`. The stage selector and main menu lead to the hub.

Realm data may define `formation_enemy_map` to map formation unit roles to realm-specific enemy IDs. Unmapped IDs remain unchanged.
