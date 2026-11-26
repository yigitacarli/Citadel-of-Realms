# Defender IV — Visual Asset Production Checklist (`docs/ASSET_CHECKLIST.md`)

> **Purpose:** Complete, plug-and-play art production manifest for Defender IV. Every filename maps 1-to-1 to `game/data/*.json` IDs so once PNGs are generated and placed in the exact paths below, Godot binds them automatically across **both Battle and Fortress Hub UI**.
>
> **Hard Rules:**
> - **ZERO copied art** from Defender II/III APKs (`reverse-engineering/`). 100% original artwork.
> - **ZERO flat geometric Python shapes or Unicode emojis** (`⚔`, `🏰`, `🎁`) — every icon, panel, weapon, turret, and chest must be hand-painted 2D dark-fantasy game art.
> - **ZERO text, letters, numbers, or watermarks** baked into any image (except the optional title logo).
> - **Transparent PNG (`RGBA`)** for every sprite, icon, weapon, turret, chest, and UI frame. Backgrounds/battlegrounds are opaque PNG/JPG.

---

## Global Style Bible (Include in Every Prompt)

- **Core Style Prefix:**
  `Hand-painted 2D dark medieval fantasy game art, high-craft mobile strategy RPG style, rich painterly shading, crisp dark ink outlines, subtle glowing magical rim light, clean silhouette, no text, no letters, no watermark`
- **Transparency Rule (Sprites & Icons):**
  Generate on a solid uniform magenta/white/dark chroma background if the model does not natively output alpha, then cleanly remove background so outer edges have zero halo and true `RGBA` alpha transparency. Keep ~10% safe padding around the subject.
- **Orientation Rules (CRITICAL for Godot rotation):**
  - **Weapons (Crossbows) & Bolts:** Top-down ~75° angle, **pointing strictly RIGHT (`→`)**.
  - **Wall Turrets & Turret Projectiles:** Top-down ~75° angle, **pointing strictly RIGHT (`→`)**.
  - **Enemies (future animation sheets):** Facing **LEFT (`←`)** toward the castle.
  - **Battleground Backgrounds:** Strict **top-down ~75° bird's-eye ground texture — NO SKY, NO HORIZON, NO CASTLE**.

---

## Recommended Production Order
Produce and drop in **3 Phases** so the game transforms immediately without waiting for all ~100 assets:
- **Phase A (Highest Impact First — ~24 files):** Section 1 (UI Kit + Main Menu) + Section 5 (Chests) + Currency Icons + Starter Weapon/Turret/Wall/Moat.
- **Phase B (Full Equipment & Icons — ~53 files):** All 9 Crossbows & Bolts, 6 Turrets & Projectiles, 4 Walls, 3 Moats, 9 Spell Icons, 10 Materials.
- **Phase C (Relics & 8 Realms — ~24 files):** All 16 Relics + 8 Top-Down Realm Battlegrounds.

---

## Section 1 — Shared Medieval Fantasy UI Kit (`game/assets/ui/kit/`)
*Reused across every menu, hub tab, and popup via Godot `StyleBoxTexture` (9-slice) — eliminates flat web/dashboard look completely.*

| # | Exact Target Path | Size (px) | 9-Slice? | Subject & Prompt Guidance |
|---|---|---|---|---|
| 1 | `game/assets/ui/menu_bg.png` | 1920×1080 | No (Opaque) | Epic dark-fantasy medieval fortress overlooking a misty moonlit valley, glowing warm torchlight on ramparts, faint drifting embers and arcane blue mist in the distance, dramatic composition with open darker space in center for title & buttons |
| 2 | `game/assets/ui/kit/panel_main.png` | 512×512 | Yes (margin 48px) | Ornate carved dark slate-stone and weathered oak medieval UI window frame, corner iron rivets, subtle gold filigree trim, dark semi-opaque parchment/slate interior, transparent outside |
| 3 | `game/assets/ui/kit/panel_sub.png` | 256×256 | Yes (margin 32px) | Recessed dark wrought-iron and stone inner sub-panel frame for item lists and loadout bars, subtle beveled inner shadow |
| 4 | `game/assets/ui/kit/card_common.png` | 256×320 | Yes (margin 28px) | Medieval item card frame in brushed steel and dark iron, subtle rivets, dark charcoal interior (Common rarity) |
| 5 | `game/assets/ui/kit/card_rare.png` | 256×320 | Yes (margin 28px) | Medieval item card frame in polished silver-steel with glowing sapphire blue runic corner gems (Rare rarity) |
| 6 | `game/assets/ui/kit/card_epic.png` | 256×320 | Yes (margin 28px) | Ornate medieval item card frame in dark gilded metal with glowing amethyst purple arcane runes (Epic rarity) |
| 7 | `game/assets/ui/kit/card_legendary.png` | 256×320 | Yes (margin 28px) | Royal ornate item card frame in hammered gold with radiant amber fire filigree and corner jewels (Legendary rarity) |
| 8 | `game/assets/ui/kit/btn_gold_normal.png` | 320×96 | Yes (margin 24px) | Medieval riveted gold-trimmed amber-bronze action button, bevelled metallic surface, subtle warm highlight |
| 9 | `game/assets/ui/kit/btn_gold_pressed.png` | 320×96 | Yes (margin 24px) | Same gold action button in pressed/inset state, darker warm shading |
| 10 | `game/assets/ui/kit/btn_stone_normal.png` | 320×96 | Yes (margin 24px) | Dark carved slate-stone and iron medieval secondary button, clean bevel |
| 11 | `game/assets/ui/kit/btn_stone_pressed.png` | 320×96 | Yes (margin 24px) | Same stone button in pressed/inset state |
| 12 | `game/assets/ui/kit/tab_active.png` | 220×72 | Yes (margin 18px) | Ornate medieval banner/shield tab button in glowing gilded bronze (selected state) |
| 13 | `game/assets/ui/kit/tab_inactive.png` | 220×72 | Yes (margin 18px) | Dark iron/stone medieval tab button (unselected state) |
| 14 | `game/assets/ui/kit/ribbon_header.png` | 640×128 | Yes (margin 80px) | Crimson and gold medieval heraldic ribbon banner for section & modal titles, transparent background |
| 15 | `game/assets/ui/kit/bar_frame.png` | 420×64 | Yes (margin 24px) | Forged iron and gold ornamental HP/Mana progress bar frame with empty transparent center slot |

---

## Section 2 — Crossbows & Bolts (`game/assets/sprites/weapons/`)
*Single asset used BOTH mounted on the castle in Battle AND as the Armory card preview! Top-down ~75°, **pointing RIGHT (`→`)**, transparent PNG.*

| # | Exact Target Path | Size (px) | Weapon / Bolt Visual Description |
|---|---|---|---|
| 1 | `game/assets/sprites/weapons/hunter_bow.png` | 256×256 | Classic heavy oak & forged iron castle-mounted crossbow, leather bindings, steel prod, loaded iron bolt |
| 2 | `game/assets/sprites/weapons/bolt_hunter_bow.png` | 128×64 | Wooden crossbow bolt with forged steel broadhead tip and white fletching, pointing right |
| 3 | `game/assets/sprites/weapons/storm_bow.png` | 256×256 | Sleek emerald-silver wind crossbow with curved aerodynamic limbs and faint glowing teal wind runes |
| 4 | `game/assets/sprites/weapons/bolt_storm_bow.png` | 128×64 | Glowing emerald-teal wind-streaked bolt with feather vanes, pointing right |
| 5 | `game/assets/sprites/weapons/sand_bow.png` | 256×256 | Heavy crimson-bronze desert siege crossbow with carved sandstone plates and amber gem core |
| 6 | `game/assets/sprites/weapons/bolt_sand_bow.png` | 128×64 | Heavy jagged bronze armor-piercing bolt with glowing amber tip, pointing right |
| 7 | `game/assets/sprites/weapons/frost_bow.png` | 256×256 | Crystalline glacial ice crossbow bound in pale frost-steel, glowing cyan icicle limbs |
| 8 | `game/assets/sprites/weapons/bolt_frost_bow.png` | 128×64 | Razor-sharp glowing cyan crystal icicle bolt with frost mist trail, pointing right |
| 9 | `game/assets/sprites/weapons/inferno_bow.png` | 256×256 | Volcanic obsidian crossbow with molten lava veins and fiery orange ember vents |
| 10 | `game/assets/sprites/weapons/bolt_inferno_bow.png` | 128×64 | Blazing molten-tipped fire bolt wreathed in bright orange flames, pointing right |
| 11 | `game/assets/sprites/weapons/shadow_bow.png` | 256×256 | Dark gothic bone-and-obsidian assassin crossbow with glowing violet shadow runes |
| 12 | `game/assets/sprites/weapons/bolt_shadow_bow.png` | 128×64 | Spectral violet-black shadow bolt with dark energy wisps, pointing right |
| 13 | `game/assets/sprites/weapons/steam_bow.png` | 256×256 | Steampunk brass & copper clockwork repeater crossbow with interlocking gears, pressure gauge, and steam pipes |
| 14 | `game/assets/sprites/weapons/bolt_steam_bow.png` | 128×64 | Brass mechanical harpoon bolt with glowing golden pressurized core, pointing right |
| 15 | `game/assets/sprites/weapons/plasma_bow.png` | 256×256 | Cyberpunk dark-titanium railgun crossbow with glowing neon cyan & magenta energy coils |
| 16 | `game/assets/sprites/weapons/bolt_plasma_bow.png` | 128×64 | High-energy neon cyan plasma beam bolt with hot white core, pointing right |
| 17 | `game/assets/sprites/weapons/void_bow.png` | 256×256 | Cosmic eldritch star-metal crossbow floating around a miniature purple-pink black hole core |
| 18 | `game/assets/sprites/weapons/bolt_void_bow.png` | 128×64 | Cosmic purple-magenta singularity lance bolt with starlight sparks, pointing right |

---

## Section 3 — Mountable Wall Turrets & Projectiles (`game/assets/sprites/turrets/`)
*Mounted on the castle's Top (`y=200`) and Bottom (`y=880`) circular pads AND shown in Armory. Top-down ~75°, **pointing RIGHT (`→`)**, transparent PNG.*

| # | Exact Target Path | Size (px) | Turret / Projectile Visual Description |
|---|---|---|---|
| 1 | `game/assets/sprites/turrets/arcane_turret.png` | 256×256 | Carved stone turret pedestal holding a floating glowing arcane sapphire crystal orb in gold prongs |
| 2 | `game/assets/sprites/turrets/proj_arcane_turret.png` | 96×96 | Glowing blue-violet arcane energy sphere with bright core |
| 3 | `game/assets/sprites/turrets/arrow_turret.png` | 256×256 | Compact rotating wooden-and-iron twin-barrel rapid ballista turret mounted on stone base |
| 4 | `game/assets/sprites/turrets/proj_arrow_turret.png` | 96×48 | Fast steel turret bolt with golden fletching, pointing right |
| 5 | `game/assets/sprites/turrets/frost_turret.png` | 256×256 | Jagged glacial ice spire turret with glowing cyan frost crystal emitter |
| 6 | `game/assets/sprites/turrets/proj_frost_turret.png` | 96×96 | Spinning cyan frost crystal shard with icy glow |
| 7 | `game/assets/sprites/turrets/lightning_turret.png` | 256×256 | Copper and dark-iron Tesla lightning coil turret crackling with electric cyan arcs |
| 8 | `game/assets/sprites/turrets/proj_lightning_turret.png` | 96×96 | Crackling white-cyan ball lightning orb |
| 9 | `game/assets/sprites/turrets/flame_turret.png` | 256×256 | Heavy cast-iron dragon-mouth mortar cannon turret glowing with molten embers inside the barrel |
| 10 | `game/assets/sprites/turrets/proj_flame_turret.png` | 96×96 | Blazing molten fireball mortar shell |
| 11 | `game/assets/sprites/turrets/laser_turret.png` | 256×256 | Sleek cyberpunk neon-magenta & cyan twin-lens laser emitter turret on dark armored mount |
| 12 | `game/assets/sprites/turrets/proj_laser_turret.png` | 96×48 | Focused neon pink-cyan plasma laser pulse, pointing right |

---

## Section 4 — Fortress Walls & Front Moats (`game/assets/sprites/fortress/`)
*Walls occupy the entire left edge (`x = 0..360`, `y = 0..1080`) with a central crossbow bastion at `y = 540` and 2 circular turret pads at `y = 200` and `y = 880`. Moats sit vertically right in front of the wall (`140×1080`).*

| # | Exact Target Path | Size (px) | Visual Description |
|---|---|---|---|
| 1 | `game/assets/sprites/fortress/stone_wall.png` | 360×1080 | Top-down 75° heavy weathered medieval stone castle rampart on left edge, stone crenelations, wooden walkway, central bastion at y=540, two circular stone turret pads at y=200 and y=880, right edge transparent |
| 2 | `game/assets/sprites/fortress/thorn_wall.png` | 360×1080 | Dark iron-reinforced fortress rampart studded with vicious steel spikes and bramble ironwork along the right edge, central bastion + 2 turret pads |
| 3 | `game/assets/sprites/fortress/runic_wall.png` | 360×1080 | Ancient obsidian-stone rampart inlaid with glowing arcane blue-violet mana runes pulsing along the stonework, central bastion + 2 turret pads |
| 4 | `game/assets/sprites/fortress/cyber_wall.png` | 360×1080 | Dark sci-fi armored fortress wall with glowing cyan hexagonal energy-shield emitters along the right edge, central bastion + 2 turret pads |
| 5 | `game/assets/sprites/fortress/lava_moat.png` | 140×1080 | Vertical jagged rocky trench filled with glowing molten orange-red lava and dark cooling crust, transparent outer edges |
| 6 | `game/assets/sprites/fortress/frost_moat.png` | 140×1080 | Vertical jagged icy chasm filled with glowing cyan frozen water and sharp ice crystals, transparent outer edges |
| 7 | `game/assets/sprites/fortress/acid_moat.png` | 140×1080 | Vertical corroded stone trench filled with bubbling neon-green toxic acid and glowing fumes, transparent outer edges |

---

## Section 5 — Merchant Loot Chests (`game/assets/icons/chests/`)
*Transparent PNG, 256×256, centered — used in Merchant screen and Chest Opening modal animation.*

| # | Exact Target Path | Size (px) | Visual Description |
|---|---|---|---|
| 1 | `game/assets/icons/chests/gold_chest.png` | 256×256 | Sturdy oak & forged bronze medieval treasure chest, iron straps, warm golden lock, closed |
| 2 | `game/assets/icons/chests/gold_chest_open.png` | 256×256 | Same bronze treasure chest flung open overflowing with warm golden glow |
| 3 | `game/assets/icons/chests/realm_chest.png` | 256×256 | Ornate silver-and-amethyst arcane wizard chest sealed with glowing purple runes, closed |
| 4 | `game/assets/icons/chests/realm_chest_open.png` | 256×256 | Same purple arcane chest open radiating vivid violet magical light |
| 5 | `game/assets/icons/chests/legendary_chest.png` | 256×256 | Royal dragon-carved solid gold and ruby legendary chest radiating bright amber light from its seam, closed |
| 6 | `game/assets/icons/chests/legendary_chest_open.png` | 256×256 | Same royal legendary chest flung open with dazzling golden starburst aura |

---

## Section 6 — Active Spell Icons (`game/assets/icons/skills/`)
*Square 128×128 painted fantasy skill emblems, transparent PNG (used in BOTH Battle HUD circular buttons AND Armory).*

| # | Exact Target Path | Size (px) | Subject |
|---|---|---|---|
| 1 | `game/assets/icons/skills/lightning_strike.png` | 128×128 | Dramatic jagged cyan-white lightning bolt striking down with electric sparks |
| 2 | `game/assets/icons/skills/fire_rain.png` | 128×128 | Cluster of blazing orange-red flaming meteors raining diagonally |
| 3 | `game/assets/icons/skills/frost_nova.png` | 128×128 | Radiant jagged cyan ice crystal snowflake bursting with frost shards |
| 4 | `game/assets/icons/skills/wind_blade.png` | 128×128 | Swirling emerald-green razor tornado wind vortex |
| 5 | `game/assets/icons/skills/earth_quake.png` | 128×128 | Shattering rocky earth fissure glowing with golden tectonic cracks |
| 6 | `game/assets/icons/skills/chain_tempest.png` | 128×128 | Dark storm cloud unleashing three branching electric cyan thunderbolts |
| 7 | `game/assets/icons/skills/meteor_storm.png` | 128×128 | Colossal apocalyptic molten planet-rock meteor engulfed in hellfire |
| 8 | `game/assets/icons/skills/glacial_wall.png` | 128×128 | Towering jagged glacier ice peaks with deep blue frost mist |
| 9 | `game/assets/icons/skills/void_rift.png` | 128×128 | Swirling cosmic purple-magenta black hole singularity tearing space |

---

## Section 7 — Relic / Artifact Icons (`game/assets/icons/relics/`)
*128×128 hand-painted fantasy artifacts on transparent PNG.*

| # | Exact Target Path | Subject |
|---|---|---|
| 1 | `game/assets/icons/relics/forest_heart.png` | Glowing emerald-green crystal heart wrapped in ancient golden roots |
| 2 | `game/assets/icons/relics/hawkeye_lens.png` | Ornate brass-and-gold targeting monocle lens glowing amber |
| 3 | `game/assets/icons/relics/golden_chalice.png` | Jeweled royal golden goblet overflowing with shining coins |
| 4 | `game/assets/icons/relics/iron_bulwark.png` | Heavy iron tower-shield crest embossed with a fortress emblem |
| 5 | `game/assets/icons/relics/arcane_tome.png` | Leather-bound ancient spellbook bound in gold with glowing blue pages |
| 6 | `game/assets/icons/relics/desert_scarab.png` | Ornate golden-and-amber Egyptian-style desert scarab amulet |
| 7 | `game/assets/icons/relics/frost_crystal.png` | Floating multi-faceted glacial blue diamond crystal with frost aura |
| 8 | `game/assets/icons/relics/turret_capacitor.png` | Brass-and-glass arcane energy coil cylinder glowing bright teal |
| 9 | `game/assets/icons/relics/vampire_fang.png` | Curved crimson-stained ivory vampire fang mounted on a dark silver pendant |
| 10 | `game/assets/icons/relics/storm_prism.png` | Triangular crystal prism splitting electric cyan lightning arcs |
| 11 | `game/assets/icons/relics/magma_core.png` | Cracked volcanic obsidian sphere with glowing molten magma inside |
| 12 | `game/assets/icons/relics/shadow_cloak.png` | Tattered dark-violet phantom hood/cloak brooch pulsing with shadow mist |
| 13 | `game/assets/icons/relics/chrono_gear.png` | Intricate golden steampunk clockwork hourglass-gear artifact |
| 14 | `game/assets/icons/relics/cyber_core.png` | Glowing neon-cyan cyberpunk holographic processor core |
| 15 | `game/assets/icons/relics/phoenix_feather.png` | Radiant blazing orange-gold phoenix tail feather shedding embers |
| 16 | `game/assets/icons/relics/void_eye.png` | Eldritch floating cosmic violet eye framed in obsidian gold rings |

---

## Section 8 — Materials & Currencies (`game/assets/icons/materials/`)
*128×128 painted fantasy icons on transparent PNG.*

| # | Exact Target Path | Subject |
|---|---|---|
| 1 | `game/assets/icons/materials/currency_gold.png` | Gleaming stack of embossed medieval gold coins |
| 2 | `game/assets/icons/materials/currency_gems.png` | Brilliant faceted royal sapphire/cyan crystal gem |
| 3 | `game/assets/icons/materials/evolve_rune.png` | Carved golden-etched obsidian rune stone tablet glowing bright amber |
| 4 | `game/assets/icons/materials/chest_key.png` | Ornate royal golden skeleton key with ruby-set bow |
| 5 | `game/assets/icons/materials/essence_forest.png` | Glowing emerald-green forest spirit crystal shard |
| 6 | `game/assets/icons/materials/essence_desert.png` | Glowing amber-gold desert sunstone crystal |
| 7 | `game/assets/icons/materials/essence_snow.png` | Glowing cyan frozen permafrost crystal shard |
| 8 | `game/assets/icons/materials/essence_volcano.png` | Glowing molten red-orange volcanic ember crystal |
| 9 | `game/assets/icons/materials/essence_shadow.png` | Glowing dark-violet spectral soul crystal |
| 10 | `game/assets/icons/materials/essence_steampunk.png` | Intricate glowing brass-and-copper steam gear core |
| 11 | `game/assets/icons/materials/essence_cyberpunk.png` | Glowing neon cyan-magenta cybernetic microchip |
| 12 | `game/assets/icons/materials/essence_cosmic.png` | Glowing cosmic star-nebula crystal fragment |

---

## Section 9 — 8 Realm Top-Down Battlegrounds (`game/assets/sprites/realms/`)
*Opaque `2400×1080` textures. **CRITICAL:** Strict top-down ~75° bird's-eye view of the battleground floor ONLY — **NO SKY, NO HORIZON, NO CASTLE WALL** (castle sits on the left edge separately).*

| # | Exact Target Path | Size (px) | Top-Down Ground Description |
|---|---|---|---|
| 1 | `game/assets/sprites/realms/bg_forest.png` | 2400×1080 | Dark fantasy mossy forest clearing, worn dirt battle path across center, ancient roots, stones, scattered fallen leaves, dark woodland foliage framing top & bottom edges |
| 2 | `game/assets/sprites/realms/bg_desert.png` | 2400×1080 | Sun-scorched crimson sandstone canyon floor, cracked desert earth, wind-rippled red sand, weathered ancient sandstone ruins along top & bottom edges |
| 3 | `game/assets/sprites/realms/bg_snow.png` | 2400×1080 | Frozen tundra battleground, packed snow and cracked blue glacial ice floor, jagged frost rocks framing top & bottom edges |
| 4 | `game/assets/sprites/realms/bg_volcano.png` | 2400×1080 | Charred black basalt obsidian ground split by thin glowing molten lava cracks, volcanic rocks and ash along top & bottom edges |
| 5 | `game/assets/sprites/realms/bg_shadow.png` | 2400×1080 | Haunted dark-slate necropolis cobblestone courtyard, cracked tombstones, creeping purple mist wisps along top & bottom edges |
| 6 | `game/assets/sprites/realms/bg_steampunk.png` | 2400×1080 | Industrial iron-plated steampunk citadel deck, riveted steel floor grates, giant brass gears recessed beneath glass, copper pipes along top & bottom edges |
| 7 | `game/assets/sprites/realms/bg_cyberpunk.png` | 2400×1080 | Rain-slicked dark metallic cyberpunk megacity highway deck with subtle glowing neon cyan & magenta circuit strips along top & bottom borders |
| 8 | `game/assets/sprites/realms/bg_cosmic.png` | 2400×1080 | Floating obsidian astral stone bridge suspended over a deep starfield nebula void with faint violet-gold constellation cracks |
