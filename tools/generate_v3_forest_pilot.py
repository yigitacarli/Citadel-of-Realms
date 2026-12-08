"""Generate V3 Forest Battlefield Cohesion Pilot assets (Crafted Masonry Edition).

Produces non-conflicting pilot assets in game/assets/sprites/v3_pilot/:
1. bg_forest_pilot.png           (1920x1080) - Calm figure-ground Forest arena
2. wall_forest_ground_shadow.png (360x1080)  - Soft directional cast shadow & earth transition
3. crossbow_bastion_mount.png    (168x168)   - Weathered chiseled-stone & bolted-bronze turret dais
4. moat_bank_trench.png          (220x1080)  - Fortified stone-lined recessed trench (bastion-hugging)
5. moat_bed_lava.png             (220x1080)  - Crisp basalt-crust slabs over glowing molten fissures
6. moat_bed_frost.png            (220x1080)  - Faceted glacial ice plates over deep frozen water
7. moat_bed_acid.png             (220x1080)  - Murky dark cauldron pool with crisp lime-green bubbles

Also renders a 1280x720 visual composite preview (tools/v3_forest_pilot_preview.png).
"""

from pathlib import Path
import math
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "game" / "assets" / "sprites" / "v3_pilot"
BG_FOREST_SRC = ROOT / "game" / "assets" / "sprites" / "realms" / "bg_forest.png"
WALL_FOREST_SRC = ROOT / "game" / "assets" / "sprites" / "fortress" / "wall_forest.png"


def fbm(h: int, w: int, seed: int, octaves: tuple[tuple[int, float], ...]) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((h, w), dtype=np.float32)
    wsum = 0.0
    for grid, weight in octaves:
        gh = max(2, h // grid)
        gw = max(2, w // grid)
        coarse = rng.random((gh, gw), dtype=np.float32)
        up = Image.fromarray((coarse * 255.0).astype(np.uint8), mode="L").resize((w, h), Image.Resampling.BICUBIC)
        acc += (np.asarray(up, dtype=np.float32) / 255.0) * weight
        wsum += weight
    return acc / max(wsum, 1e-6)


def clamp_u8(arr: np.ndarray) -> np.ndarray:
    return np.clip(np.round(arr), 0, 255).astype(np.uint8)


def lerp_rgb(c0: tuple[int, int, int], c1: tuple[int, int, int], t: np.ndarray) -> np.ndarray:
    t3 = np.clip(t, 0.0, 1.0)[..., None]
    return np.array(c0, dtype=np.float32) * (1.0 - t3) + np.array(c1, dtype=np.float32) * t3


def generate_calm_forest_bg() -> Image.Image:
    """Calm the middle combat lane of bg_forest so enemies & projectiles pop cleanly."""
    src = Image.open(BG_FOREST_SRC).convert("RGB")
    if src.size != (1920, 1080):
        src = src.resize((1920, 1080), Image.Resampling.LANCZOS)

    soft = src.filter(ImageFilter.GaussianBlur(radius=1.6))
    soft = ImageEnhance.Contrast(soft).enhance(0.78)
    soft = ImageEnhance.Color(soft).enhance(0.86)
    soft = ImageEnhance.Brightness(soft).enhance(0.84)

    src_arr = np.asarray(src, dtype=np.float32)
    soft_arr = np.asarray(soft, dtype=np.float32)

    h, w = 1080, 1920
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    ny = (yy - 540.0) / 410.0
    corridor_y = np.clip(1.0 - np.maximum(np.abs(ny) - 0.58, 0.0) / 0.42, 0.0, 1.0)
    corridor_y = corridor_y * corridor_y * (3.0 - 2.0 * corridor_y)
    corridor_x = np.clip((xx - 160.0) / 140.0, 0.0, 1.0)
    blend = corridor_y * corridor_x * 0.84

    out = src_arr * (1.0 - blend[..., None]) + soft_arr * blend[..., None]
    edge_vig = np.clip((np.abs(yy - 540.0) - 340.0) / 260.0, 0.0, 1.0)
    out *= (1.0 - edge_vig[..., None] * 0.14)

    img = Image.fromarray(clamp_u8(out), mode="RGB")
    img.save(OUT_DIR / "bg_forest_pilot.png")
    return img


def generate_wall_ground_shadow() -> Image.Image:
    """Soft directional cast shadow + earth contact AO under wall_forest."""
    wall = Image.open(WALL_FOREST_SRC).convert("RGBA")
    w, h = wall.size
    alpha = np.asarray(wall.getchannel("A"), dtype=np.float32) / 255.0

    shifted = np.zeros_like(alpha)
    dx, dy = 26, 12
    shifted[dy:, dx:] = alpha[:-dy, :-dx]
    sh_soft = np.asarray(
        Image.fromarray(clamp_u8(shifted * 255.0), mode="L").filter(ImageFilter.GaussianBlur(radius=16.0)),
        dtype=np.float32,
    ) / 255.0

    ao = np.zeros_like(alpha)
    ao[4:, 6:] = alpha[:-4, :-6]
    ao_soft = np.asarray(
        Image.fromarray(clamp_u8(ao * 255.0), mode="L").filter(ImageFilter.GaussianBlur(radius=5.0)),
        dtype=np.float32,
    ) / 255.0

    shadow_alpha = np.clip(sh_soft * 0.46 + ao_soft * 0.42, 0.0, 0.72)
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[..., 0] = 24
    rgba[..., 1] = 20
    rgba[..., 2] = 14
    rgba[..., 3] = clamp_u8(shadow_alpha * 255.0)

    img = Image.fromarray(rgba, mode="RGBA")
    img.save(OUT_DIR / "wall_forest_ground_shadow.png")
    return img


def generate_crossbow_bastion_mount(size: int = 168) -> Image.Image:
    """Weathered hand-chiseled stone & bolted aged-bronze turret dais matching wall_forest.png."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    cx = (size - 1) * 0.5
    cy = (size - 1) * 0.5
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    angle = np.arctan2(yy - cy, xx - cx)

    # Organic hand-hewn slight radial wobble so it never looks like a sterile CAD circle
    wobble = (fbm(size, size, 520, ((28, 0.65), (12, 0.35))) - 0.5) * 3.5
    d_w = dist + wobble

    r_outer = size * 0.42
    r_ring_in = size * 0.33
    r_inner_cap = size * 0.13

    # Cast drop shadow
    dist_sh = np.sqrt((xx - (cx + 5.0)) ** 2 + (yy - (cy + 6.0)) ** 2)
    sh_alpha = np.clip(1.0 - (dist_sh - r_outer * 0.90) / 13.0, 0.0, 1.0) * 0.55

    disc_alpha = np.clip(r_outer - d_w + 0.5, 0.0, 1.0)
    total_alpha = np.maximum(disc_alpha, sh_alpha)

    ux = (xx - cx) / (dist + 1e-6)
    uy = (yy - cy) / (dist + 1e-6)
    light = np.clip((-ux * 0.58 - uy * 0.81) * 0.5 + 0.5, 0.0, 1.0)

    # Warm mossy castle limestone (harmonizes with wall_forest tiles, ~18% lighter for weapon readability)
    stone_coarse = fbm(size, size, 521, ((24, 0.5), (10, 0.35), (4, 0.15)))
    # 8 discrete wedged flagstones with subtle per-stone value variation
    sector = np.floor(((angle + np.pi) / (2.0 * np.pi)) * 8.0)
    sector_tone = (np.sin(sector * 2.7 + 0.5) * 0.5 + 0.5) * 0.16
    stone_col = lerp_rgb((104, 92, 74), (154, 140, 116), np.clip(stone_coarse * 0.65 + light * 0.35 + sector_tone - 0.08, 0.0, 1.0))

    # Crisp dark carved mortar grooves between the 8 radial blocks + inner stone ring
    spoke = np.abs(np.sin(angle * 4.0))
    radial_groove = np.clip(1.0 - spoke / 0.048, 0.0, 1.0) * (d_w > r_inner_cap + 2.0) * (d_w < r_ring_in - 1.5)
    mid_ring_groove = np.clip(1.0 - np.abs(d_w - (r_ring_in * 0.66)) / 1.8, 0.0, 1.0)
    groove = np.maximum(radial_groove, mid_ring_groove * 0.75)
    stone_col *= (1.0 - groove[..., None] * 0.52)

    # Warm moss flecks near outer edge of stone
    moss_n = fbm(size, size, 522, ((18, 0.6), (8, 0.4)))
    moss_m = np.clip((moss_n - 0.64) * 3.5, 0.0, 1.0) * np.clip((d_w - r_ring_in * 0.72) / 14.0, 0.0, 1.0) * (d_w < r_ring_in)
    stone_col = stone_col * (1.0 - moss_m[..., None] * 0.55) + np.array([76, 86, 44], dtype=np.float32) * (moss_m[..., None] * 0.55)

    # Outer weathered aged-bronze pivot ring with 8 iron rivets
    ring_pos = np.clip((r_outer - d_w) / (r_outer - r_ring_in), 0.0, 1.0)
    ridge = np.sin(ring_pos * np.pi)
    patina = fbm(size, size, 523, ((16, 0.6), (6, 0.4)))
    bronze = lerp_rgb((52, 40, 28), (132, 102, 64), np.clip(ridge * 0.70 + patina * 0.35, 0.0, 1.0))
    bronze_hi = lerp_rgb((52, 40, 28), (198, 166, 112), np.clip((light - 0.25) * 1.45 * ridge, 0.0, 1.0))
    bronze = bronze * 0.52 + bronze_hi * 0.48
    edge_ring = np.minimum(
        np.clip((r_outer - d_w) / 2.4, 0.0, 1.0),
        np.clip((d_w - r_ring_in) / 2.4, 0.0, 1.0),
    )
    bronze *= (0.24 + 0.76 * edge_ring[..., None])

    ring_mask = np.clip(d_w - r_ring_in + 0.5, 0.0, 1.0) * disc_alpha
    rgb = stone_col * (1.0 - ring_mask[..., None]) + bronze * ring_mask[..., None]

    # 8 bronze rivets around ring
    r_rivet = (r_outer + r_ring_in) * 0.5
    for k in range(8):
        ang = k * (math.pi / 4.0) + (math.pi / 8.0)
        rx = cx + math.cos(ang) * r_rivet
        ry = cy + math.sin(ang) * r_rivet
        dr = np.sqrt((xx - rx) ** 2 + (yy - ry) ** 2)
        rm = np.clip(3.2 - dr, 0.0, 1.0)
        rim_dk = np.clip(4.6 - dr, 0.0, 1.0) * (1.0 - rm)
        hl = np.clip(1.0 - np.sqrt((xx - (rx - 0.9)) ** 2 + (yy - (ry - 0.9)) ** 2) / 2.6, 0.0, 1.0)
        rcol = lerp_rgb((48, 36, 24), (212, 182, 128), np.clip(0.35 + hl * 0.65, 0.0, 1.0))
        rgb = rgb * (1.0 - rim_dk[..., None] * 0.60)
        rgb = rgb * (1.0 - rm[..., None]) + rcol * rm[..., None]

    # Central dark iron pivot socket
    hub_mask = np.clip(r_inner_cap - d_w + 0.5, 0.0, 1.0)
    hub_edge = np.clip((r_inner_cap - d_w) / 2.6, 0.0, 1.0)
    hub_col = lerp_rgb((44, 36, 28), (126, 102, 72), np.clip(0.28 + light * 0.55, 0.0, 1.0)) * (0.35 + 0.65 * hub_edge[..., None])
    rgb = rgb * (1.0 - hub_mask[..., None]) + hub_col * hub_mask[..., None]

    sh_col = np.array([22, 18, 13], dtype=np.float32)
    final_rgb = sh_col * (1.0 - disc_alpha[..., None]) + rgb * disc_alpha[..., None]
    img = Image.fromarray(np.dstack([clamp_u8(final_rgb), clamp_u8(total_alpha * 255.0)]), mode="RGBA")
    img.save(OUT_DIR / "crossbow_bastion_mount.png")
    return img


def _bastion_curve_x(y: np.ndarray, w: int) -> np.ndarray:
    """Gentle architectural curve hugging wall_forest's central bastion bulge."""
    # Wall bastion bulges outward around y=340..720; moat gently follows it!
    bulge = np.exp(-((y - 530.0) / 245.0) ** 2) * 18.0
    # Slight top/bottom turret contour
    top_b = np.exp(-((y - 160.0) / 115.0) ** 2) * 7.0
    bot_b = np.exp(-((y - 900.0) / 115.0) ** 2) * 7.0
    return (w * 0.5 - 8.0) + bulge + top_b + bot_b


def _draw_bank_stones(w: int, h: int, half_inner: float) -> Image.Image:
    """Draw individual hand-chiseled masonry/rock stones lining both sides of the recessed trench."""
    rng = np.random.default_rng(808)
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)

    for side in (-1, 1):  # -1 = left (castle bank, darker), +1 = right (field bank, sunlit)
        y = 32.0
        while y < h - 32.0:
            stone_h = float(rng.uniform(22.0, 36.0))
            stone_w = float(rng.uniform(16.0, 25.0))
            cy = y + stone_h * 0.5
            cx_trench = float(_bastion_curve_x(np.array([cy]), w)[0])
            cx = cx_trench + side * (half_inner + stone_w * 0.42 + float(rng.uniform(-2.0, 2.5)))

            # Build faceted 6-point stone polygon
            pts = []
            for k in range(8):
                ang = k * (math.pi / 4.0)
                rx = stone_w * (0.48 + float(rng.uniform(-0.07, 0.08)))
                ry = stone_h * (0.50 + float(rng.uniform(-0.06, 0.07)))
                pts.append((cx + math.cos(ang) * rx, cy + math.sin(ang) * ry))

            # Color variation: warm mossy grey-brown stone matching wall_forest.png
            base_v = float(rng.uniform(0.0, 1.0))
            if side == 1:  # sunlit right bank
                fill = (
                    int(96 + base_v * 34),
                    int(86 + base_v * 30),
                    int(68 + base_v * 24),
                    255,
                )
                hi = (min(255, fill[0] + 28), min(255, fill[1] + 24), min(255, fill[2] + 18), 210)
            else:  # shaded left bank
                fill = (
                    int(64 + base_v * 24),
                    int(57 + base_v * 20),
                    int(45 + base_v * 16),
                    255,
                )
                hi = (min(255, fill[0] + 16), min(255, fill[1] + 14), min(255, fill[2] + 10), 170)

            outline = (26, 21, 16, 255)
            # Soft contact shadow slightly down-right under each stone
            sh_pts = [(px + 2.5, py + 2.5) for px, py in pts]
            draw.polygon(sh_pts, fill=(18, 14, 10, 145))
            # Main stone body + dark hand-inked outline
            draw.polygon(pts, fill=fill, outline=outline)
            # Crisp top-left bevel highlight inside stone
            inner_hi = [(cx + (px - cx) * 0.62 - 1.5, cy + (py - cy) * 0.62 - 1.5) for px, py in pts[:5]]
            if len(inner_hi) >= 3:
                draw.polygon(inner_hi, fill=hi)

            # Occasional warm moss patch on stone
            if rng.random() < 0.32:
                mx = cx + float(rng.uniform(-4.0, 4.0))
                my = cy + float(rng.uniform(-5.0, 5.0))
                mr = float(rng.uniform(3.0, 6.0))
                draw.ellipse((mx - mr, my - mr, mx + mr, my + mr), fill=(72, 86, 40, 165))

            y += stone_h * 0.84

    return layer


def generate_moat_layers() -> tuple[Image.Image, Image.Image, Image.Image, Image.Image]:
    """Generate 3-layer fortified stone-lined recessed moat + crisp element beds (220x1080)."""
    w, h = 220, 1080
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx = _bastion_curve_x(yy, w)
    dx = xx - cx
    abs_dx = np.abs(dx)

    end_taper = np.clip(np.minimum(yy - 16.0, (h - 16.0) - yy) / 44.0, 0.0, 1.0)
    end_taper = end_taper * end_taper * (3.0 - 2.0 * end_taper)
    half_inner = 27.0

    # --- Layer 1: Earth embankment + Dark Recessed Inner Drop Wall + Hand-Chiseled Rim Stones ---
    n_earth = fbm(h, w, 702, ((40, 0.55), (16, 0.30), (6, 0.15)))
    # Soft outer earth/dirt rim blending smoothly into forest ground (no harsh edge)
    earth_t = np.clip(1.0 - (abs_dx - half_inner) / 46.0, 0.0, 1.0)
    earth_alpha = (earth_t * earth_t * (3.0 - 2.0 * earth_t)) * end_taper * 0.82
    in_bed = np.clip((half_inner - abs_dx) / 2.5 + 0.5, 0.0, 1.0) * end_taper

    earth_rgb = lerp_rgb((56, 44, 28), (88, 70, 44), n_earth)
    # Deep recessed inner wall along left & right edges inside the trench opening
    left_drop = np.clip(1.0 - np.abs(dx - (-half_inner + 5.0)) / 8.0, 0.0, 1.0) * end_taper
    right_drop = np.clip(1.0 - np.abs(dx - (half_inner - 2.5)) / 5.0, 0.0, 1.0) * end_taper
    drop_alpha = np.clip(left_drop * 0.88 + right_drop * 0.55, 0.0, 0.92)

    ring_alpha = earth_alpha * (1.0 - in_bed * 0.98)
    base_alpha = np.clip(np.maximum(ring_alpha, drop_alpha), 0.0, 1.0)
    drop_blend = drop_alpha / np.maximum(base_alpha, 1e-4)
    base_rgb = earth_rgb * (1.0 - drop_blend[..., None] * 0.88) + np.array([18, 13, 9], dtype=np.float32) * (drop_blend[..., None] * 0.88)

    bank_img = Image.fromarray(np.dstack([clamp_u8(base_rgb), clamp_u8(base_alpha * 255.0)]), mode="RGBA")

    # Composite crisp chiseled stones on top of the earth embankment
    stones = _draw_bank_stones(w, h, half_inner)
    # Mask stones smoothly at top/bottom ends
    st_arr = np.asarray(stones, dtype=np.float32)
    st_arr[..., 3] *= end_taper
    stones = Image.fromarray(clamp_u8(st_arr), mode="RGBA")
    bank_img.alpha_composite(stones)
    bank_img.save(OUT_DIR / "moat_bank_trench.png")

    # --- Layer 2A: Molten Lava Bed (CRISP dark basalt slabs + bright molten fissures) ---
    bed_mask = np.clip((half_inner + 4.0 - abs_dx) / 3.0, 0.0, 1.0) * end_taper
    # Cellular/cracked crust look using sharp thresholded multi-octave noise
    n_magma = fbm(h, w, 710, ((64, 0.50), (24, 0.35), (10, 0.15)))
    n_crack = np.abs(fbm(h, w, 715, ((44, 0.6), (18, 0.4))) - 0.5) * 2.0  # 0 along sharp crack veins!
    core_prox = np.clip(1.0 - (abs_dx / half_inner) ** 1.8, 0.0, 1.0)

    # Sharp molten cracks + broad warm lava core
    vein = np.clip(1.0 - n_crack / 0.28, 0.0, 1.0)
    heat = np.clip(vein * 0.85 + core_prox * 0.55 + (n_magma - 0.45) * 0.55, 0.0, 1.0)
    # Sharpen transition between dark basalt rock crust and glowing molten channels
    crust_mask = np.clip((0.52 - heat) * 5.0, 0.0, 1.0)

    molten_low = lerp_rgb((118, 28, 8), (208, 88, 18), np.clip((heat - 0.35) * 2.2, 0.0, 1.0))
    molten_hi = lerp_rgb((208, 88, 18), (242, 168, 56), np.clip((heat - 0.76) * 3.8, 0.0, 1.0))
    molten_rgb = np.where((heat < 0.76)[..., None], molten_low, molten_hi)

    basalt_rgb = lerp_rgb((32, 22, 18), (62, 42, 32), n_magma)
    lava_rgb = molten_rgb * (1.0 - crust_mask[..., None]) + basalt_rgb * crust_mask[..., None]
    lava_rgb *= (1.0 - left_drop[..., None] * 0.48)

    lava_img = Image.fromarray(np.dstack([clamp_u8(lava_rgb), clamp_u8(bed_mask * 255.0)]), mode="RGBA")
    lava_img.save(OUT_DIR / "moat_bed_lava.png")

    # --- Layer 2B: Glacial Frost Bed (crisp faceted ice plates) ---
    n_ice = np.abs(fbm(h, w, 720, ((48, 0.6), (20, 0.4))) - 0.5) * 2.0
    ice_crack = np.clip(1.0 - n_ice / 0.22, 0.0, 1.0)
    frost_rgb = lerp_rgb((118, 168, 198), (186, 224, 242), np.clip(core_prox * 0.6 + n_magma * 0.4, 0.0, 1.0))
    frost_rgb = frost_rgb * (1.0 - ice_crack[..., None] * 0.55) + np.array([34, 62, 86], dtype=np.float32) * (ice_crack[..., None] * 0.55)
    frost_rgb *= (1.0 - left_drop[..., None] * 0.38)
    frost_img = Image.fromarray(np.dstack([clamp_u8(frost_rgb), clamp_u8(bed_mask * 255.0)]), mode="RGBA")
    frost_img.save(OUT_DIR / "moat_bed_frost.png")

    # --- Layer 2C: Dark Acid Bed (murky cauldron + low-glare bubbles) ---
    acid_rgb = lerp_rgb((26, 46, 20), (112, 164, 48), np.clip(core_prox * 0.62 + (n_magma - 0.30) * 0.70, 0.0, 1.0))
    acid_rgb *= (1.0 - left_drop[..., None] * 0.42)
    acid_img = Image.fromarray(np.dstack([clamp_u8(acid_rgb), clamp_u8(bed_mask * 255.0)]), mode="RGBA")
    adraw = ImageDraw.Draw(acid_img)
    rng_b = np.random.default_rng(733)
    for _ in range(42):
        by = float(rng_b.uniform(55.0, h - 55.0))
        bcx = float(_bastion_curve_x(np.array([by]), w)[0]) + float(rng_b.uniform(-16.0, 16.0))
        br = float(rng_b.uniform(3.0, 6.5))
        adraw.ellipse((bcx - br, by - br, bcx + br, by + br), fill=(154, 206, 74, 185), outline=(42, 68, 24, 220))
    acid_img.save(OUT_DIR / "moat_bed_acid.png")

    return bank_img, lava_img, frost_img, acid_img


def render_pilot_preview(
    bg: Image.Image,
    wall_shadow: Image.Image,
    mount: Image.Image,
    moat_bank: Image.Image,
    moat_lava: Image.Image,
) -> None:
    canvas = bg.convert("RGBA")
    moat_x = 296 - moat_bank.width // 2
    canvas.alpha_composite(moat_lava, (moat_x, 0))
    canvas.alpha_composite(moat_bank, (moat_x, 0))
    canvas.alpha_composite(wall_shadow, (0, 0))
    wall = Image.open(WALL_FOREST_SRC).convert("RGBA")
    canvas.alpha_composite(wall, (0, 0))
    canvas.alpha_composite(mount, (142 - mount.width // 2, 520 - mount.height // 2))

    # Composite actual starter crossbow onto the bastion mount
    bow_candidates = [
        ROOT / "game" / "assets" / "sprites" / "weapons" / "oak_bow.png",
        ROOT / "game" / "assets" / "sprites" / "weapons" / "iron_bow.png",
    ]
    for bp in bow_candidates:
        if bp.exists():
            bow = Image.open(bp).convert("RGBA").resize((116, 116), Image.Resampling.LANCZOS)
            canvas.alpha_composite(bow, (142 - bow.width // 2, 520 - bow.height // 2))
            break

    preview = canvas.convert("RGB").resize((1280, 720), Image.Resampling.LANCZOS)
    out = ROOT / "tools" / "v3_forest_pilot_preview.png"
    preview.save(out)
    print(f"Saved V3 Forest Pilot preview: {out}")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    bg = generate_calm_forest_bg()
    wall_shadow = generate_wall_ground_shadow()
    mount = generate_crossbow_bastion_mount()
    bank, lava, _frost, _acid = generate_moat_layers()
    render_pilot_preview(bg, wall_shadow, mount, bank, lava)
    print(f"Generated {len(list(OUT_DIR.glob('*.png')))} V3 Forest Pilot assets in {OUT_DIR}")


if __name__ == "__main__":
    main()
