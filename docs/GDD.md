# Game Design Document — Defender IV (working title)

## 1. Pitch
Hold the last fortress rampart against endless waves of dark-fantasy elemental monsters across 4 realms and 500+ scaling stages. Hold to auto-fire straight-line bolts from a mounted fortress crossbow, drag-and-drop elemental spells for chain combos, draft roguelite power-up cards between waves, and fortify your wall with twin auto-turrets and a lava moat.

## 2. Core Identity: What Stays vs. What Makes Defender IV Unique
- **Classic Defender II/III DNA (Kept):**
  - Top-down 2.5D (~75° bird's-eye) arena view: **no sky/horizon**. The entire left edge is the castle rampart (mounted crossbow in the vertical center, 2 circular turret slots above and below); the remaining ~85% of the screen is open battleground floor.
  - Touch/hold anywhere on the battlefield to rotate the mounted crossbow smoothly and auto-fire **straight-line bolts** (no gravity).
  - Drag-and-drop AoE spell targeting with live range ring, target highlighting, and cancel-on-return.
  - Deep long-term progression scaling up to **500+ stages** (hand-crafted stages 1–10 + formulaic procedural scaling for stages 11–500+, with mini-bosses every 10th stage and mega-bosses every 50th stage).
- **Defender IV Modern Innovations (Our Difference):**
  - **Elemental Chain Combos:** Freeze + Lightning = **Shatter (×1.5)**; Freeze + Fire = **Steam Burst (×1.35)**; Burn + Wind = **Firestorm**.
  - **Roguelite Wave Cards:** Between waves, pick 1 of 3 temporary stage modifiers (e.g. *Ricochet Bolts*, *Explosive 5th Shot*, *Crit Restores Mana*, *Double Turret Speed*) so every run feels fresh.
  - **Customizable Fortress & Crossbow:** Twin wall turrets (Arrow / Elemental), front-of-wall **Lava Moat**, and elemental crossbow tips.
  - **100% Fair Progression:** Zero ads, zero IAP, zero energy timers — everything is earned through play and strategy.

## 3. Core Loop
```
Main Menu → Stage Select (1–500+) → Battle (Waves + Roguelite Card Picks + Bosses)
                ↑                                        ↓
         3-Tab Upgrade Hub  ←────── Gold, Gems & Stars ──┘
```

## 4. Battle & Controls
- **View:** Landscape, top-down 2.5D (~75°). Full-height left castle wall (`x = 0..280`), crossbow mounted at vertical center (`y = 540`), twin turret pads at `y = 220` and `y = 860`. Enemies walk right-to-left across the entire battleground (`y = 140..940`); flyers glide over the same arena with ground shadows underneath.
- **HUD Layout:**
  - Top-left: Pause/Menu, Gold, Gems.
  - Top-center/right: Stage title + Wave Progress Bar.
  - Bottom-left: Compact Castle HP + Mana bars.
  - Bottom-right: Circular/compact Skill buttons with cooldown overlays.
- **Aim & Fire:** Hold anywhere on the battlefield (`_unhandled_input`) to smoothly rotate the crossbow and auto-fire straight-line bolts. Release to stop.
- **Hit Feel:** Micro-slow on hit, temporary enemy HP bars (~1.2 s after damage), floating damage numbers, hit sparks, smooth HP/Mana bars, and tiered screen shake.
- **Win/Lose:** Wall HP = 0 → Defeat (keep kill gold). Clear all waves → Victory with 1–3 stars (≥80% = 3★, ≥40% = 2★, >0% = 1★) + stage bonus gold & gems.

## 5. Progression & Economy (3-Tab Upgrade Hub)
| Tab | Upgrades |
|---|---|
| **Arbalet (Bow)** | Damage, Fire Rate, Multishot (1–5), Crit Chance, Knockback (Power Shot), Poison/Elemental Tips, Bonus Gold |
| **Kale (Wall)** | Wall Max HP, Twin Wall Turrets (unlock 1–2, attack, speed/splash), Lava Moat (unlock, tick damage, slow) |
| **Büyü (Magic)** | Max Mana, Mana Regen, Spell Upgrades (Lightning Strike, Fire Rain, Frost Nova) |
- **Dual Currencies:** **Gold** (every kill + stage clear, scales smoothly with stage number) for everyday stat levels (up to Lv 50–100+); **Gems** (stars, milestones, bosses) for major unlocks (Multishot, Turret Slots, Lava Moat, Spell Evolutions).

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
**Windows first** until the full game reaches Defender II/III+ polish (art, animations, audio, 500+ stage progression, roguelite cards, turrets, lava moat). Android & iOS porting comes only after owner sign-off on the Windows build. Local save at `user://save.json`.
