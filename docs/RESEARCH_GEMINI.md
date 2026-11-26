# Reverse Engineering Research Notes (Gemini)

> **Scope & Legal Note:** This document summarizes architectural and game-design patterns observed via **REA (`rea-agents 6.10.1` + `jadx-headless-mcp 0.7.1`)** and static symbol inspection of `reverse-engineering/` APKs for **inspiration only**. No assets, source code, text, names, or exact numeric tables are copied. Written to `docs/RESEARCH_GEMINI.md` to avoid merge/file conflicts with Codex (`docs/RESEARCH.md`).

---

## 1. Environment & Toolchain Status (Ready for Both Gemini & Codex)

| Tool / Artifact | Status |
|---|---|
| Node.js LTS | Installed (`v26.13.1`) |
| Eclipse Temurin JDK | Installed (`21.0.13.1 LTS`), `JAVA_HOME` set at User level |
| `rea-agents` CLI | Installed globally (`6.10.1`, `rea` available on `PATH`) |
| `jadx-headless-mcp` | `0.7.1` downloaded & SHA-256 verified at `~/.local/share/rea/android/jadx-headless-mcp-0.7.1-all.jar`; `REA_JADX_MCP_JAR` set at User level |
| `defender-2-1-5-6.apk` (44.5 MB) | Genuine **Defender II** build (pure Java/OpenGL ES 2D engine, unobfuscated classes). Fully inspected via `rea search-android-classes`, `rea inspect-android-class`, and `rea inspect-android-method`. |
| `defender3_2.9.8.apk` (102 MB) | Genuine **Defender III** build (Cocos2d-x C++ with unstripped dynamic symbols/RTTI + JSON game data). Inspected via `objdump -T -C` + Python JSON pattern analysis. |

---

## 2. Defender II Findings (via REA + JADX)

### 2.1 Bow Controls, Arrow Physics & Multishot Feel
- **Straight-Line Arrows (No Gravity):** Arrows travel in a straight line at constant velocity along the aimed angle (`cos/sin * speed * dt`) until hitting an enemy or leaving screen bounds. There is **no ballistic gravity arc**. This is a core reason the controls feel instant and readable on a touchscreen: tapping/holding directly on a target shoots straight through that point.
- **Smooth Rotation + Hold-to-Fire:** When holding on the battlefield, the bow smoothly interpolates its angle toward the pointer over a short snap window (~50 ms) and fires automatically whenever its shot cooldown reaches zero and alignment is within a few degrees.
- **Symmetrical Narrow Multishot Fan:** Upgrading arrow count fans projectiles symmetrically around the aim vector with tight angular spacing (~3° between adjacent arrows): odd counts keep a center arrow; even counts split symmetrically around the center line.
- **Multishot Balancing:** Per-arrow damage and knockback scale down when multishot is active so spreading arrows across crowds doesn't trivially multiply single-target DPS/knockback.

### 2.2 Hit Feel, Knockback & Readability ("Game Juice")
- **Micro-Slow on Hit:** Every arrow impact briefly halves the hit enemy's movement speed, giving tangible stopping power even before knockback upgrades.
- **On-Demand Enemy HP Bars:** Enemy health bars stay hidden while undamaged and appear temporarily (~1 second) after taking damage, keeping crowded waves visually uncluttered.
- **Graduated Knockback Resistance:** Regular enemies take full knockback; mini-bosses take heavily reduced knockback (around a quarter); mega-bosses and siege engines are immune to knockback.
- **Status Effects & Boss Immunity:** Active magic applies Burn (damage over time), Freeze (immobilize), or Shock (stun) to regular enemies, while boss-tier enemies are immune to hard CC so spells cannot lock them down indefinitely.
- **Reactive Boss Behavior:** Mini-bosses have a scaling chance to dodge arrows by leaping to a different vertical lane, and taking magic damage can trigger a lane-reposition leap. Mega-bosses break stealth/charge states when struck by magic.

### 2.3 Castle Defenses & Wall Feedback
- **Three-Layer Castle Defense:**
  1. **Archer / Bow:** Primary manual aiming and sustained DPS.
  2. **Wall Auto-Turrets (2 slots):** Independent automated defenders mounted on the wall.
  3. **Lava Moat (Front Hazard):** An upgradeable ground hazard directly in front of the wall that damages/hinders melee attackers.
- **Wall Hit & Bar Polish:**
  - Wall HP and Mana bars smoothly interpolate toward their true values rather than snapping abruptly.
  - Wall hits apply a brief color flash plus **tiered screen shake** (light shake for normal hits, heavier shake + distinct sound for boss/heavy hits).
  - Mana regenerates steadily on a fixed tick timer (`recSingleTime`), capped at max mana.

### 2.4 Active Magic Targeting UX
- Casting magic uses a **drag-and-preview** flow: selecting a spell shows a ground targeting ring (`showMagicRange`), dragging moves the ring across the battlefield while highlighting affected enemies, releasing casts the spell, and dragging back to cancel aborts without spending mana (`cancelMagic`).

### 2.5 Two-Track Wave Pacing
- Every stage runs **two concurrent spawners**:
  1. **Trickle Spawner:** Spawns individual enemies at a base interval plus random jitter so pressure never completely pauses.
  2. **Timed Formation Spawner:** At scripted timestamps, injects structured multi-enemy formations across vertical lanes, pausing trickle overlap briefly during a formation burst.
- **Progressive Unlocks:** New enemy types enter the random pool at stage milestones (early → mid → late), siege/special units join in mid-game with probability scaling by stage number, mini-bosses appear every 10th stage, and mega-bosses every 50th stage.

### 2.6 Upgrade Tree, Economy, Skills & Shop Structure
- **Research / Upgrade Hub (`Research`):** Organized into **3 core progression tabs** (plus a separate monetized `Shop` that we deliberately omit in Defender IV):
  1. **Bow & Archer Skills:** Base damage (STR), fire rate (AGI), multishot, knockback (Power Shot), critical hit (Fatal Blow), poison/DoT arrows, and bonus gold gain — alongside **equipable Bow tiers** (`BowData`) that combine unique art with preset stat bonuses.
  2. **Elemental Magic (`MagicData`):** 3 schools (Fire, Ice, Lightning), each evolving through **3 tiers** (single/small AoE → larger storm/barrage → screen-wide ultimate), plus a Mana upgrade track (max mana & regen). Players equip up to **3 active spells** for battle.
  3. **Castle / Wall Defenses:** Wall Max HP, **Magic Towers** (unlock up to 2 wall slots + turret attack + turret splash/range upgrades), and **Lava Moat** (unlock moat + moat tick damage + moat slow strength).
- **Dual-Currency Split (`ItemCost`):** Everyday stat upgrades cost **Gold** (earned from every kill), while major tier unlocks, multishot, and spell evolutions cost **Gems/Stones** (earned from milestones/bosses). No IAP, video ads, or paid packs will be ported to Defender IV.

### 2.7 Wall Turrets, Lava Moat, HUD & Save Data
- **Wall Auto-Turrets (`BasalDefendBall`):** Up to 2 floating/mounted turrets on the wall. Each turret acquires a living target (`isTargetLocked`), keeps firing pooled AoE/splash missiles on a fixed cooldown until the target dies, then switches targets.
- **Lava Moat (`BasalRiver`):** A rectangular hazard strip right in front of the wall that continuously slows enemies standing inside (`dropRiver`) and deals periodic tick damage while active.
- **Battle HUD (`Panel`):** Smoothly interpolated Wall HP & Mana bars, coin counter, pause/resume/retry/home controls, and 3 active magic slots with radial/linear cooldown timers and mana availability highlights.
- **Save Schema (`Save`):** Persists current stage, gold, gems, skill level array, unlocked bows, equipped bow, equipped magic slots, audio toggles, kill stats, and multiple save slots.
- **Raw REA Outputs:** Stored locally under `reverse-engineering/rea-output/gemini/defender2/` and `reverse-engineering/rea-output/gemini/defender3/` (git-ignored, separated from Codex's `rea-output/codex/`) for reference by both Gemini and Codex.

---

## 3. Defender III Findings (Evolution from Defender II)

From C++ dynamic symbol architecture (`libcocos2dcpp.so`) and structural analysis of `data.json` / `model.cfg`:

- **Modular Battle Architecture:** Central scene delegates to `MonsterCtrl` (active entities, boss tracking, clear conditions), `MissionBase`/`MissionNormal` (wave timeline, formations, warnings), `SkillController` (mana, cooldowns, targeting overlays), `BattleLogicMng` (isolated physical vs. elemental combat math, debuff duration scaling, knockback calculation), and `RecycleManager` (pooling).
- **Aggressive Object Pooling:** Both Defender II (`_usingArrow`/`_recycleArrow`, `_usingMons`/`_recycleMons`) and Defender III (`RecycleManager`) pool **every high-frequency combat object**: arrows, enemies, enemy/turret projectiles, debuff instances, HP bars, shadows, and hit/wall VFX.
- **4-Element Cycle & Bows:** Expands Defender II's 3-magic system into a 4-element cycle (Wind > Earth > Water > Fire > Wind) with elemental bows gaining scaling bonus damage against countered elements and enemies gaining gradual elemental resistances (0% early → ~50% mid-game → multi-element resistances late-game).
- **Expanded Skill Targeting Overlays:** Beyond circular AoE (`AimCircle`), Defender III adds directional line/arrow previews (`AimArrow`) and vertical barrier previews (`AimWall`).
- **Two Turret Archetypes:** Splits automated turrets into rapid-fire arrow/strafe turrets (`ArrowTurret`) and charge-and-release elemental turrets (`ElementTurret`).
- **Multi-Lane Depth & Overtime:** Uses explicit vertical lane offsets (`-3` to `+3`) across a Y-band (`getMonsterPosYRange`) and adds an overtime enemy-HP ramp after ~3 minutes in endless/battle modes to prevent infinite stalemates.
- **Lightweight Animation Budget:** Enemy sprite animations use low frame counts (~10 FPS: 4 frames move, 3+3 frames attack windup/strike, 5 frames death, 1 frame idle) paired with per-model anchor, shadow, HP-bar, and hitbox metadata.

---

## 4. Key Design Decisions to Reconcile with Our GDD / TECH Docs

These observations highlight concrete choices to confirm before Phase 1 coding begins:

1. **Arrow Physics — Straight-Line vs. Ballistic Gravity:**
   - Current `GDD.md` / `TECH.md` specify a *ballistic arc with gravity* and a trajectory dotted line.
   - Real Defender II & III use **straight-line fast arrows** (no gravity) with hold-to-fire aiming directly at the touched point. Straight-line arrows feel much snappier for rapid hold-to-fire mobile play; ballistic arcs fit slower drag-and-release games better. **Recommendation:** Switch to straight-line arrows to match the owner's confirmed hold-to-fire preference.
2. **Castle Side (Left vs. Right):**
   - Defender II/III put the castle on the **left** and enemies walk right-to-left (matches natural right-thumb aiming on phones without covering the castle). Our `GDD.md` currently puts the castle on the **right**. Either works, but left-castle ergonomics on touchscreens are worth confirming with the owner.
3. **Hit-Feel Baseline for Phase 1:**
   - Include brief hit-slow, temporary HP bars (only shown after taking damage), smooth HP/mana bar interpolation, and tiered screen shake early — they are cheap to code and create the unmistakable Defender feel.
4. **Object Pooling & Multi-Lane Y-Band:**
   - Design enemy spawning with a vertical Y-lane band + `y_sort_enabled` from `T1.3`/`T1.4` onward, and keep enemy/arrow spawning decoupled via a pool-ready spawner.
5. **Lava Moat + 2 Turret Slots:**
   - Consider adding a front-of-wall hazard (lava/thorns moat) alongside 2 wall turret slots as part of castle progression.
