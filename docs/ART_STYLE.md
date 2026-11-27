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

## Animation & Audio Quality Standards
- **Grunt animation pilot:** Experiment with a left-facing 3/4 side view (approximately 60?); the arena remains top-down. The current generated strips require frame-boundary cleanup before visual acceptance.
- **Animations:** Replace static bobbing with **articulated multi-part 2D rigs** (separate torso, head, weapon arm, legs/wings animated via `AnimationPlayer`) or **clean multi-frame sprite sheets** for walk, attack wind-up/strike, and death.
- **Audio:** Replace simple synthetic beeps with high-quality CC0/open-licensed medieval fantasy SFX (bowstring tension, armor/flesh impacts, thunderclaps, fire blasts, stone thuds) + looping dark-fantasy battle music, documented in `game/assets/LICENSES.md`.
