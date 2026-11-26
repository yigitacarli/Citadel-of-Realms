# Art Style Guide (draft)

**Direction:** hand-drawn 2D fantasy, painterly and warm, readable at phone size. Spirit of Defender III, but **original designs**. Never trace or reference its sprites directly.

## Rules for AI-generated assets
- Side view (enemies face **left**, toward the castle on the left). Consistent light from the top-left.
- Clean silhouettes, slightly thick dark-brown outlines, soft cel shading, saturated but not neon.
- Transparent PNG, character height ~256 px (enemies) / 512 px (bosses), backgrounds 3840×1080 split into parallax layers (far, mid, near).
- Element color coding: **Wind** = mint green, **Earth** = ochre/brown, **Water** = azure blue, **Fire** = orange-red. Use it on enemies' accents, projectiles and UI icons.
- Worlds: Forest (green and gold), Desert (sand and turquoise), Snow (white and ice blue), Volcano (black and lava orange).
- UI: parchment + dark wood + gold trim; large touch targets (≥ 120 px at 1080p).

## Base prompt template
> "2D hand-painted fantasy game sprite, side view facing right, {SUBJECT}, clean thick dark outline, soft cel shading, warm lighting from top-left, {ELEMENT COLOR} accents, transparent background, mobile game asset, consistent style"

Save sources/prompts next to assets in `game/assets/_prompts.md` for reproducibility.
