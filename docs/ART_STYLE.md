# Art Style Guide — Dark Medieval Fantasy

**Direction:** **Dark Medieval Fantasy with Glowing Magic** (Option A). Moody, atmospheric dark-stone & shadowed-forest palette so glowing spells, bright bolts, elemental runes, and enemy silhouettes pop with maximum clarity. 100% original designs — never trace or copy APK sprites.

## Camera & Perspective
- **Top-down 2.5D (~75° bird's-eye angle)** matching classic castle-defense readability:
  - **No sky or horizon** on battle maps — 100% of the viewport is usable battleground floor + full-height left castle rampart.
  - **Castle rampart** runs vertically along the entire left edge (`y = 0..1080`), with the mounted crossbow centered (`y = 540`) and two circular turret watchtowers above and below it.
  - **Enemies** face left toward the rampart, cast soft dark ground shadows underneath them, and sort cleanly by Y-coordinate. Flyers float higher above their shadows on the same arena floor.

## Color & Lighting
- **Environments:** Desaturated deep moss, slate stone, scorched earth, dark ice — low-to-medium luminance so VFX shine.
- **Element Glow Palette:**
  - **Wind / Lightning:** Electric cyan-white & mint (`#66F0FF`)
  - **Fire / Lava:** Molten orange-gold (`#FF6B1A`)
  - **Water / Frost:** Glacial azure-ice (`#5CC8FF`)
  - **Earth / Poison:** Ochre gold & emerald rune (`#4AE068`)
- **UI:** Dark oak wood panels, tarnished gold/bronze bevel borders, parchment-cream text with dark outlines (`game/assets/ui_theme.tres`).

## 2D Game Sprite Style (Locked Art Constitution — Mobile-Readable Hand-Painted Dark Fantasy)
All enemy and boss sprites across all 8 realms MUST balance serious dark-fantasy atmosphere with **crisp mobile-screen readability** (~60–110 px displayed height on phones):
- **Style Pillar:** **Clean Stylized Hand-Painted Dark Fantasy** (reference quality: *Warcraft III / Torchlight II / Ruined King / Battle Chasers* — serious weathered medieval dark fantasy, NEVER flat cartoon/comic-book cel-shading with thick black outlines, and NEVER noisy hyper-detailed concept art that turns to mud on phone screens).
- **Strict Left-Facing Side Profile (~80°–85° LEFT):** Characters MUST face and march strictly **LEFT** toward the castle (matching the clear left-facing marching orientation of `desert_grunt_walk.png`), NEVER angled toward the viewer/camera. Only a slight 10–15° turn is allowed so shields/weapons read with depth during walk and attack cycles.
- **Mobile Readability & Value Separation (CRITICAL):**
  - **Chunky heroic proportions (~1:4.8 to 1:5.2 head-to-body ratio):** Larger helmets/heads, broad pauldrons, sturdy boots, and oversized high-contrast weapons so every unit class (grunt, runner, flyer, ranged, tank, boss) is instantly recognizable on a small phone screen.
  - **Simplified, bold painted forms:** Remove noisy sub-pixel micro-details (tiny buckles, dense stitching, micro-cracks, chaotic fur strands). Group armor, cloth, fur, and weapons into clean, bold hand-painted shapes with clear **light-vs-dark value separation** between head, torso, limbs, and weapon.
  - **Matte-to-satin painterly brushwork:** Soft organic brushed shading with weathered texture and top-down ambient lighting; soft painted dark-umber/charcoal edges (~1–1.5 px, NEVER thick pure-black cartoon outlines and NEVER glossy 3D metallic glare).
  - **High-readability focal accents:** Grounded dark-fantasy body colors with bright, crisp accents on eyes, helmet crests, capes, magic cores, or weapon blades so units pop cleanly against every realm floor on mobile screens.
- **Technical Sheet Spec:**
  - `<id>_master.png`: Transparent RGBA reference strictly facing LEFT (~80°–85° profile).
  - `<id>_walk.png` & `<id>_attack.png`: `1024×512` RGBA (4×2 = 8 frames, `256×256` cells), strictly facing LEFT, seamless loop, character fills ~65–72% of cell with generous padding, feet aligned ~18–24 px bottom padding, zero weapon clipping.
  - `<id>_death.png`: `1024×340` RGBA (4×1 = 4 frames, `256×340` cells), strictly facing LEFT, consistent ground baseline (~72 px bottom padding).
- **In-engine grounding:** Enemy sprites use `game/assets/shaders/enemy_sprite_grounding.gdshader`, radial soft ground shadows, footstep dust, and mipmap-enabled linear filtering.

## Fortress Wall Alignment Rule
The eight `wall_<realm>.png` battle paintings share a `360×1080` canvas. Keep the **top turret pad, central crossbow bastion and bottom turret pad** aligned with `castle.gd`. The four legacy wall paintings supply the shop tier portraits.

The transparent tier art in `assets/sprites/fortress/tiers/` follows the shared parapet. Forged thorns appear at wall HP level 25, jade runes at level 50 and an ice-blue barrier at level 100. Leave the mounts visible and keep the barrier translucent so incoming enemies and arrows remain readable. Its opacity follows the wave shield charge. Item frames use amber, violet and cyan at levels 10, 25 and 50.

## Campaign and Menu Art

- Menu vistas place a large, complete castle slightly right of center. Keep every tower inside the canvas and give the left side lower-contrast terrain behind the title and play button. Use a separate panoramic crop for each campaign panel and check that it retains the castle. Both screens fit the full authored crop without stretching. Keep the path and footer in the lower part of the map to leave the skyline visible.
- Campaign medallions use a bronze diamond for regular stages, a skull for bosses, a crowned skull for major bosses and a tower for sieges. Locked stages carry an iron padlock. Earned stars stay gold while the remaining stars are dimmed. Keep the stage number and touch target readable at 1280×720.
- Review menu, map and battle HUD at phone dimensions as well as desktop size. Give interactive targets more room than their visible artwork and use larger, plain numerals for battle values. Keep the boss bar, tutorial and spell controls readable together.

## Interface Review

- Use dark surfaces and thin bronze borders on Shop, Campaign Map, Results and Pause. Reserve the brighter bronze fill for the main action. Use painted item icons and realm art as the visual focal points. Keep reward stars consistent with the campaign map and selection rims clear of text.
- `tests/test_r81_visuals.tscn` checks these screens at 1280×720 and 1920×1080. The minimum target is 96 physical pixels in the smaller window, which requires 144 design pixels on the 1920×1080 canvas. Measure each interactive rectangle and review the rendered text and scroll layouts.

## Animation & Audio Quality Standards
- **Grunt animation pilot:** Experiment with a left-facing 3/4 side view (approximately 60?); the arena remains top-down. The current generated strips require frame-boundary cleanup before visual acceptance.
- **Animations:** Replace static bobbing with **articulated multi-part 2D rigs** (separate torso, head, weapon arm, legs/wings animated via `AnimationPlayer`) or **clean multi-frame sprite sheets** for walk, attack wind-up/strike, and death.
- **Audio:** Replace simple synthetic beeps with high-quality CC0/open-licensed medieval fantasy SFX (bowstring tension, armor/flesh impacts, thunderclaps, fire blasts, stone thuds) + looping dark-fantasy battle music, documented in `game/assets/LICENSES.md`.

## Art Direction & Prompting Standard (Mandatory)
Every visual design or asset-generation brief handed to Codex (or any illustration/image-generation pipeline) **MUST be written in detailed, precise, technical English** — never short or vague Turkish summaries. Every art prompt must explicitly specify:
1. **Perspective & Camera Angle** (e.g., 3/4 elevated side-angled battlement vs. 80–85° left-facing profile, never ambiguous).
2. **Exact Canvas Size, Anchor Coordinates & Symmetry** (e.g., `1920×1080` reference, `y = 540` exact vertical center, interior deck clearance in pixels, transparent safe margins).
3. **Material, Brush & Lighting Language** (warm matte hand-painted 2D dark-fantasy, top-left warm sunlight, soft cast ground shadows, zero glossy/neon AI sharpness).
4. **Explicit Negative Constraints** (what to avoid: ruler-straight pasted stripes, closed front lips blocking weapons, cramped circles clipping arms, crunchy mobile downscaling noise).
5. **Review Gate:** Always require a `1280×720` composite preview for owner sign-off before exporting/overwriting final production layers. Quality over speed — never rush art passes.
