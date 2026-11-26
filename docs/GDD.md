# Game Design Document — Defender IV (working title)

## 1. Pitch
Hold the last fortress rampart against endless waves of elemental monsters across **8 realms and 500+ scaling stages**. Hold to auto-fire straight-line bolts from a mounted fortress crossbow, drag-and-drop elemental spells for chain combos, draft roguelite power-up cards between waves, and build deep RPG loadouts with **9 unique crossbows, 6 independent wall turrets, 4 walls, 3 moats, 9+ active spells, and 16+ star-upgradeable relics**.

## 2. Core Identity: What Stays vs. What Makes Defender IV Unique
- **Classic Defender II/III DNA (Kept):**
  - Top-down 2.5D (~75° bird's-eye) arena view: **no sky/horizon**. The entire left edge is the castle rampart (mounted crossbow in the vertical center, 2 circular turret slots above and below); the remaining ~85% of the screen is open battleground floor.
  - Touch/hold anywhere on the battlefield to rotate the mounted crossbow smoothly and auto-fire **straight-line bolts** (no gravity).
  - Drag-and-drop AoE spell targeting with live range ring, target highlighting, and cancel-on-return.
  - Deep long-term progression scaling up to **500+ stages** (hand-crafted stages 1–10 + formulaic procedural scaling for stages 11–500+, with mini-bosses every 10th stage and mega-bosses every 50th stage).
- **Defender IV Modern Innovations (Surpassing Defender II & III):**
  - **5-Pillar Fortress Command System (Kale Karargâhı):**
    1. **Cephanelik (Armory & Loadout):** 9 distinct realm-themed Crossbows (each with a unique mechanic + 3 Evolution Tiers I→III), 2 **independent** Wall Turret slots (6 turret archetypes enabling automatic turret combos), 4 Wall types, 3 Moat types, and 3 Active Spell slots chosen from 9+ spells.
    2. **Araştırma (Research):** Permanent commander stat upgrades across Archery, Fortress Engineering, and Magic & Economy.
    3. **Çanta & Tılsımlar (Inventory & Relics):** Clean 3-category materials (8 Realm Essences, Evolve Runes, Chest Keys — no 47-material bloat) plus **16+ Relics** with passive collection bonuses and **4 Active Relic Slots** (1★–5★ star upgrades).
    4. **Tüccar (100% Free In-Game Merchant):** Gold & Legendary Loot Chests, Realm Essence market, and unlockable equipment catalog — earned purely through gameplay.
    5. **Savaş İçi Katman (Battle Layer):** Elemental Chain Combos (Freeze+Lightning = **Shatter ×1.5**, Freeze+Fire = **Steam ×1.35**), wave-intermission **Roguelite Cards** (pick 1 of 3 temporary stage modifiers), and offline Quests/Achievements.
  - **Visual Polish Mandate:** Every screen (Main Menu, Fortress Hub, Armory, Relics, Merchant, Chest Opening, Battle) must feature bespoke dark-fantasy visual design — custom illustrated icons, glowing rarity frames, animations, and rich feedback, never plain default Godot widgets.
  - **100% Fair Progression:** Zero ads, zero IAP, zero energy timers — everything is earned through play and strategy.

## 3. Core Loop
```
Main Menu → Fortress Hub (Cephanelik / Araştırma / Çanta & Tılsım / Tüccar)
                 ↕                                              ↑
         Stage Select (8 Realms, 1–500+) → Battle (Waves + Roguelite Cards + Bosses)
                                                                ↓
                                 Gold, Gems, Realm Essences, Relics & Chest Keys
```

## 4. Battle & Controls
- **View:** Landscape, top-down 2.5D (~75°). Full-height left castle wall (`x = 0..280`), crossbow mounted at vertical center (`y = 540`), twin turret pads at `y = 200` and `y = 880`. Enemies walk right-to-left across the entire battleground (`y = 155..930`); flyers glide over the same arena with ground shadows underneath.
- **HUD Layout:**
  - Top-left: Pause/Menu, Gold, Gems.
  - Top-center/right: Stage title + Wave Progress Bar.
  - Bottom-left: Compact Castle HP + Mana bars.
  - Bottom-right: Circular/compact Skill buttons with cooldown overlays.
- **Aim & Fire:** Hold anywhere on the battlefield (`_unhandled_input`) to smoothly rotate the crossbow and auto-fire straight-line bolts. Release to stop.
- **Hit Feel:** Micro-slow on hit, temporary enemy HP bars (~1.2 s after damage), floating damage numbers, hit sparks, smooth HP/Mana bars, and tiered screen shake.
- **Win/Lose:** Wall HP = 0 → Defeat (keep kill gold). Clear all waves → Victory with 1–3 stars (≥80% = 3★, ≥40% = 2★, >0% = 1★) + stage gold, gems, Realm Essence loot, and boss Relic/Key drops.

## 5. Progression, Inventory & Economy
- **Currencies:** **Gold** (kills, stage clears, chests) for stat & equipment levels; **Gems** (stars, bosses, achievements, chests) for major unlocks & Legendary Chests.
- **Materials (`materials.json`):** 8 Realm Essences (1 per realm), **Evrim Rünü** (`evolve_rune`), and **Sandık Anahtarı** (`chest_key`).
- **Equipment (`weapons.json`, `turrets.json`, `fortress.json`, `skills.json`):**
  - Crossbows level up with Gold (Lv 1–50) and evolve at Lv 10 / 25 / 40 using Realm Essence + Evolve Runes.
  - Turrets can be independently equipped to Top and Bottom rampart slots.
  - Walls and Moats grant distinct fortress passives (Reflect, Mana Regen, Energy Shield; Lava Burn, Frost Slow, Acid Armor Shred).
- **Relics (`relics.json`):** Collected as shards from Bosses and Chests; upgrading stars (1★→5★) boosts both passive collection bonus and active slot power. Up to 4 Relics equipped simultaneously.

## 6. Realms & Modes (8-Realm Multiverse — Data-Driven in `realms.json`)
Defender III had 4 fantasy worlds; **Defender IV expands to 8 distinct realms** (plus Ascension cycles up to **500+ stages**), each defined in `game/data/realms.json`:
1. **Karanlık Orman** (Bölüm 1–10): Dark Forest — balanced baseline, fast wolves, shamans & Forest Guardian boss.
2. **Kızıl Çöl** (Bölüm 11–20): Crimson Desert — armored beetles, sandstorm surges & Desert Titan boss.
3. **Donmuş Zirve** (Bölüm 21–30): Frozen Peak — frost-resistant foes where Fire combos shine.
4. **Volkanik Yarık** (Bölüm 31–40): Volcanic Rift — fire-resistant lava brutes where Frost + Lightning are critical.
5. **Gölge Mezarlığı** (Bölüm 41–50): Shadow Necropolis — phantoms, necromancers & Lich Lord boss.
6. **Buhar & Çark Kenti** (Bölüm 51–60): Steampunk Citadel — clockwork spiders, airship bombers & Automaton boss.
7. **Neon Siber Şehir** (Bölüm 61–70): Cyberpunk Megacity — hover-drones, cyber-assassins, shielded mechs & AI Core boss.
8. **Kozmik Hiçlik** (Bölüm 71–80+): Cosmic Void — rift walkers, star-eyes & Void Emperor boss (then cycles into Ascension tiers up to 500+).
- **Endless Mode:** Local high-score survival with overtime difficulty ramp after 3 minutes.

## 7. Platforms
**Windows first** until the full game reaches Defender II/III+ polish (bespoke UI/icons, art, articulated animations, audio, 5-pillar Fortress Command system, 500+ stages, roguelite cards). Android & iOS porting comes only after owner sign-off on the Windows build. Local save at `user://save.json`.
