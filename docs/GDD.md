# Game Design Document — Defender IV (working title)

## 1. Pitch
Hold the last castle wall against waves of elemental monsters. Drag to aim and release to shoot. Combine elemental skills for chain combos. Spend loot between battles to grow your bow, wall, towers and magic.

## 2. Inspiration notes (from analysis of Defender III, mechanics only)
Surface analysis of `defender3_2.9.8.apk` (Cocos2d-x, data in `assets/data/data.json`). Its content: 1207 monster entries in 20 visual models across 4 world themes (forest, desert, snow, volcano), ~54–62 skills, 12 towers, 288/480 stage entries, 50 boss configs, arena, quests, daily rewards and lots of IAP packs.
Patterns worth keeping:
- **4 elements in a cycle:** Wind > Earth > Water > Fire > Wind. Elemental bows deal +X% to the weak element. Enemies have per-element resistance.
- **Enemy stats:** HP, attack, defense, 4 elemental resists, move speed, attack range, attack speed, and status resists (stun, freeze, burn, paralysis, knockback).
- **Skills:** cost mana, have a cooldown, level 1–5, then evolve I → II → III (e.g. 1 blade → 3 → 5).
- **Stage data** is just rows of `monster, quantity, start_time` plus an optional boss. Simple and data-driven.
Patterns to **avoid**: aggressive IAP, monthly cards, energy timers, gacha.
> See [T0.3 research findings](RESEARCH.md) for damage, stage scaling, economy, and enemy behavior.

## 3. Core loop
```
Battle (1 stage, 3–8 waves) → Loot (gold, gems) → Upgrade screen → Next stage
                                    ↑ every 10th stage = Boss
```

## 4. Battle
- **View:** landscape, side view. Castle wall on the **left** (anchored near the left edge, ~x 180–260), with a mounted **automatic crossbow / ballista (arbalet)** centered on the wall (no human character on the tower, like Defender II/III). Enemies spawn off-screen right, walk left across a multi-lane Y-band (`y` 560–940 with Y-sorting), stop at the wall and attack it.
- **Aim & Fire:** touch/hold anywhere on the battlefield to rotate the bow toward the pointer and **auto-fire straight-line arrows** (no gravity) on cooldown; drag to track targets; release to stop firing. Aiming listens via `_unhandled_input` so UI buttons never trigger stray shots.
- **Hit Feel:** arrows apply a brief micro-slow on hit; enemy HP bars stay hidden until damaged (~1 s visibility); wall HP and mana bars smoothly interpolate; wall hits trigger brief flash + tiered screen shake.
- **Wall HP:** reaches 0 → defeat. Survive all waves → victory with 1–3 stars (by remaining wall HP: ≥80% = 3★, ≥40% = 2★, >0% = 1★).
- **Mana:** regenerates over time. Skill buttons (bottom bar, up to 4 slots) cost mana and have cooldowns.
- **Enemy types (MVP):** Grunt (melee, slow), Runner (fast, low HP), Flyer (ignores ground lanes, attacks wall from the air), Ranged (shoots from a distance), Tank (high HP, knockback resist). Bosses have phases, high CC resist, and special attacks.
- **Status effects:** Burn (DoT), Freeze (slow → frozen), Shock (slow/stun), Wet (amplifies Shock), Knockback.

## 5. Progression (between battles)
| Category | Upgrades |
|---|---|
| Bow | Damage, fire rate, multishot, crit chance, element (Wind/Earth/Water/Fire) |
| Wall | Max HP, repair per wave, thorns |
| Magic | Max mana, mana regen, skill unlock/level/evolve |
| Towers | 2–4 wall slots; elemental auto-turrets with upgrade levels |
Currencies: **Gold** (every kill, used for most upgrades) and **Gems** (stars and bosses, used for unlocks/evolutions). Everything is earnable by playing. No real money.

## 6. Modern twists (candidates, decide after prototype playtest)
- [ ] **Element combos:** Wet + Lightning = chain shock. Burn + Wind = spreading fire. Freeze + Earth = shatter.
- [ ] **Roguelite card pick:** after each wave pick 1 of 3 temporary buffs for that stage.
- [ ] **Tower placement** on wall slots.
- [ ] **Boss fights** with telegraphed attacks.
- [ ] **Endless mode** with a local high-score table.

## 7. Content targets
- MVP: 1 world, 10 stages, 5 enemy types, 1 boss, 4 skills, 1 tower.
- v1.0: 4 worlds (Forest, Desert, Snow, Volcano) × 15 stages, ~16 enemies, 4 bosses, 12 skills, 4 towers.

## 8. Platforms & controls
Windows (mouse = touch), Android, iOS (last). Single-finger play. Pause button top-left. Offline only. Local save (`user://save.json`).
