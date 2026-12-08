"""Generate Citadel of Realms V1 Unified 9-Slice Stone & Aged-Bronze UI Kit.

Produces mathematically seamless 9-slice PNGs in game/assets/ui/v1_kit/
plus a 1280x720 preview sheet in tools/v1_kit_preview.png for visual QA.
"""

from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "game" / "assets" / "ui" / "v1_kit"


def fbm_noise(h: int, w: int, seed: int, octaves: tuple[tuple[int, float], ...]) -> np.ndarray:
    """Smooth multi-octave value noise in [0, 1] using bicubic upsampling."""
    rng = np.random.default_rng(seed)
    acc = np.zeros((h, w), dtype=np.float32)
    weight_sum = 0.0
    for grid, weight in octaves:
        gh = max(2, h // grid)
        gw = max(2, w // grid)
        coarse = rng.random((gh, gw), dtype=np.float32)
        img = Image.fromarray((coarse * 255.0).astype(np.uint8), mode="L")
        up = img.resize((w, h), resample=Image.Resampling.BICUBIC)
        acc += (np.asarray(up, dtype=np.float32) / 255.0) * weight
        weight_sum += weight
    return acc / max(weight_sum, 1e-6)


def rounded_rect_sdf(h: int, w: int, pad: float, radius: float) -> np.ndarray:
    """Signed distance to a rounded rectangle (negative inside, positive outside)."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx = (w - 1) * 0.5
    cy = (h - 1) * 0.5
    hx = (w * 0.5) - pad - radius
    hy = (h * 0.5) - pad - radius
    qx = np.abs(xx - cx) - hx
    qy = np.abs(yy - cy) - hy
    out_dist = np.sqrt(np.maximum(qx, 0.0) ** 2 + np.maximum(qy, 0.0) ** 2)
    in_dist = np.minimum(np.maximum(qx, qy), 0.0)
    return out_dist + in_dist - radius


def lerp_rgb(c0: tuple[int, int, int], c1: tuple[int, int, int], t: np.ndarray) -> np.ndarray:
    t3 = np.clip(t, 0.0, 1.0)[..., None]
    a = np.array(c0, dtype=np.float32)
    b = np.array(c1, dtype=np.float32)
    return a * (1.0 - t3) + b * t3


def clamp_u8(arr: np.ndarray) -> np.ndarray:
    return np.clip(np.round(arr), 0, 255).astype(np.uint8)


def make_nine_slice_panel(
    w: int,
    h: int,
    radius: float,
    border_w: float,
    fill_top: tuple[int, int, int],
    fill_bot: tuple[int, int, int],
    rim_dark: tuple[int, int, int],
    rim_mid: tuple[int, int, int],
    rim_hi: tuple[int, int, int],
    seed: int = 11,
    grain_strength: float = 10.0,
    inner_shadow_w: float = 14.0,
    inner_shadow_alpha: float = 0.42,
    brushed_metal: bool = False,
    pressed: bool = False,
    corner_studs: bool = False,
    top_accent_bar: tuple[int, int, int] | None = None,
) -> Image.Image:
    """Painterly matte stone or brushed-bronze 9-slice box with exact symmetrical edges."""
    pad = 2.0
    sdf = rounded_rect_sdf(h, w, pad=pad, radius=radius)
    alpha = np.clip(0.5 - sdf, 0.0, 1.0)

    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    ny = yy / max(h - 1, 1)
    nx = xx / max(w - 1, 1)

    # Interior fill: subtle vertical lighting + organic matte grain
    if pressed:
        grad_t = np.clip(1.0 - ny * 0.85, 0.0, 1.0)
    else:
        grad_t = np.clip(ny * 0.92 + 0.04, 0.0, 1.0)
    fill = lerp_rgb(fill_top, fill_bot, grad_t)

    if brushed_metal:
        # Subtle horizontal brushed metal texture + soft diagonal sheen
        noise_h = fbm_noise(h, w, seed, ((24, 0.6), (8, 0.4)))
        streak = fbm_noise(h, max(8, w // 4), seed + 7, ((4, 0.7), (2, 0.3)))
        streak = np.asarray(
            Image.fromarray(clamp_u8(streak * 255.0), mode="L").resize((w, h), Image.Resampling.BILINEAR),
            dtype=np.float32,
        ) / 255.0
        grain = (noise_h * 0.55 + streak * 0.45 - 0.5) * grain_strength
        if not pressed:
            # Gentle matte specular band near upper-third
            sheen = np.exp(-((ny - 0.24) ** 2) / 0.035) * 16.0
            fill += sheen[..., None]
    else:
        # Calm matte stone texture (low-frequency painterly mottled washes, zero harsh noise)
        noise = fbm_noise(h, w, seed, ((32, 0.55), (14, 0.30), (6, 0.15)))
        grain = (noise - 0.5) * grain_strength

    fill += grain[..., None]

    # Soft inner ambient occlusion shadow inside the rim
    dist_in = np.maximum(-sdf - border_w, 0.0)
    ao = np.exp(-dist_in / max(inner_shadow_w, 1.0)) * inner_shadow_alpha
    # Extra top bevel shadow when pressed
    if pressed:
        top_ao = np.exp(-np.maximum(yy - (pad + border_w), 0.0) / 14.0) * 0.32
        ao = np.clip(ao + top_ao, 0.0, 0.65)
    fill *= (1.0 - ao[..., None])

    # Subtle top warm light lip inside non-pressed panels/buttons
    if not pressed:
        top_lip = np.exp(-((yy - (pad + border_w + 1.5)) ** 2) / 2.2) * (dist_in >= 0.0) * 10.0
        fill += top_lip[..., None]

    # Rim shading: outer dark iron outline (1.5px) + beveled bronze band + inner dark groove (1.5px)
    in_rim = (-sdf >= 0.0) & (-sdf <= border_w)
    rim_pos = np.clip((-sdf) / max(border_w, 1.0), 0.0, 1.0)  # 0 at outer edge, 1 at inner edge

    # Directional bevel lighting from top-left (classic dark-fantasy painting light)
    # Estimate normal from SDF gradient
    gy, gx = np.gradient(sdf)
    gnorm = np.sqrt(gx * gx + gy * gy) + 1e-6
    ux, uy = gx / gnorm, gy / gnorm
    # Light from (-0.6, -0.8)
    light = np.clip((-ux * 0.55 - uy * 0.83) * 0.5 + 0.5, 0.0, 1.0)
    if pressed:
        light = 1.0 - light * 0.85

    # Profile across rim thickness: dark outer edge -> bright ridge -> mid bronze -> dark inner groove
    ridge = np.sin(rim_pos * np.pi)  # peaks at middle of rim
    rim_noise = (fbm_noise(h, w, seed + 33, ((16, 0.6), (6, 0.4))) - 0.5) * 14.0

    rim_col = lerp_rgb(rim_dark, rim_mid, np.clip(ridge * 0.85 + 0.15, 0.0, 1.0))
    hi_factor = np.clip((light - 0.32) * 1.45 * ridge, 0.0, 1.0)
    rim_col = lerp_rgb(rim_dark, rim_hi, hi_factor) * 0.58 + rim_col * 0.42
    rim_col += rim_noise[..., None]

    # Crisp dark outer stroke (1.6px) & inner recessed groove (1.6px)
    outer_edge = np.clip((-sdf) / 1.8, 0.0, 1.0)
    inner_groove = np.clip((border_w - (-sdf)) / 1.8, 0.0, 1.0)
    edge_dark = np.minimum(outer_edge, inner_groove)
    rim_col = rim_col * (0.28 + 0.72 * edge_dark[..., None])

    # Blend rim and interior smoothly
    rim_mask = np.clip(border_w - (-sdf) + 0.5, 0.0, 1.0) * (sdf <= 0.5)
    rgb = fill * (1.0 - rim_mask[..., None]) + rim_col * rim_mask[..., None]

    # Optional restrained corner bronze brackets + studs (inside fixed corner margins, never stretched!)
    if corner_studs:
        inset = pad + border_w * 0.5 + 5.5
        centers = [
            (inset, inset),
            (w - 1.0 - inset, inset),
            (inset, h - 1.0 - inset),
            (w - 1.0 - inset, h - 1.0 - inset),
        ]
        # Subtle carved inner corner L-brackets (within 20px corner margin)
        b_in = pad + border_w + 3.0
        b_len = 13.0
        for sx, sy in [(1, 1), (-1, 1), (1, -1), (-1, -1)]:
            ox = b_in if sx > 0 else (w - 1.0 - b_in)
            oy = b_in if sy > 0 else (h - 1.0 - b_in)
            dx = (xx - ox) * sx
            dy = (yy - oy) * sy
            h_arm = (dx >= 0.0) & (dx <= b_len) & (np.abs(dy) <= 1.0)
            v_arm = (dy >= 0.0) & (dy <= b_len) & (np.abs(dx) <= 1.0)
            b_mask = (h_arm | v_arm).astype(np.float32) * 0.45
            b_col = np.array(rim_mid, dtype=np.float32)
            rgb = rgb * (1.0 - b_mask[..., None]) + b_col * b_mask[..., None]

        for cx, cy in centers:
            d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
            stud_m = np.clip(3.2 - d, 0.0, 1.0)
            if np.any(stud_m > 0):
                # Tiny spherical highlight top-left
                hl = np.clip(1.0 - np.sqrt((xx - (cx - 0.9)) ** 2 + (yy - (cy - 0.9)) ** 2) / 2.6, 0.0, 1.0)
                stud_rgb = lerp_rgb(rim_dark, rim_hi, np.clip(0.35 + hl * 0.65, 0.0, 1.0))
                # Dark ring around stud
                ring_m = np.clip(4.4 - d, 0.0, 1.0) * (1.0 - stud_m)
                rgb = rgb * (1.0 - ring_m[..., None] * 0.55)
                rgb = rgb * (1.0 - stud_m[..., None]) + stud_rgb * stud_m[..., None]

    # Optional thin top rarity accent line just inside top border (uniform along middle, 9-slice safe!)
    if top_accent_bar is not None:
        bar_y = pad + border_w + 1.0
        in_bar = (np.abs(yy - bar_y) <= 1.5) & (xx >= pad + border_w + 6.0) & (xx <= w - 1.0 - pad - border_w - 6.0)
        bar_col = np.array(top_accent_bar, dtype=np.float32)
        rgb = np.where(in_bar[..., None], rgb * 0.25 + bar_col * 0.75, rgb)

    rgba = np.dstack([clamp_u8(rgb), clamp_u8(alpha * 255.0)])
    return Image.fromarray(rgba, mode="RGBA")


def make_medallion(
    size: int,
    fill_top: tuple[int, int, int],
    fill_bot: tuple[int, int, int],
    rim_dark: tuple[int, int, int],
    rim_mid: tuple[int, int, int],
    rim_hi: tuple[int, int, int],
    active_glow: tuple[int, int, int] | None = None,
    seed: int = 77,
) -> Image.Image:
    """Clean circular HUD medallion matching the warm stone + aged bronze kit."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    cx = (size - 1) * 0.5
    cy = (size - 1) * 0.5
    r_outer = size * 0.455
    ring_w = size * 0.085
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    sdf = dist - r_outer
    alpha = np.clip(0.5 - sdf, 0.0, 1.0)

    ny = yy / max(size - 1, 1)
    fill = lerp_rgb(fill_top, fill_bot, ny)
    noise = (fbm_noise(size, size, seed, ((24, 0.6), (10, 0.4))) - 0.5) * 9.0
    fill += noise[..., None]

    # Recessed inner shadow
    r_inner = r_outer - ring_w
    d_in = np.maximum(r_inner - dist, 0.0)
    ao = np.exp(-d_in / 11.0) * 0.46
    fill *= (1.0 - ao[..., None])

    if active_glow is not None:
        glow = np.exp(-d_in / 16.0) * 0.34
        fill = fill * (1.0 - glow[..., None]) + np.array(active_glow, dtype=np.float32) * glow[..., None]

    # Circular bronze bevel ring
    ux = (xx - cx) / (dist + 1e-6)
    uy = (yy - cy) / (dist + 1e-6)
    light = np.clip((-ux * 0.58 - uy * 0.81) * 0.5 + 0.5, 0.0, 1.0)
    ring_pos = np.clip((r_outer - dist) / ring_w, 0.0, 1.0)
    ridge = np.sin(ring_pos * np.pi)
    rim_col = lerp_rgb(rim_dark, rim_mid, np.clip(ridge * 0.8 + 0.2, 0.0, 1.0))
    hi_f = np.clip((light - 0.30) * 1.5 * ridge, 0.0, 1.0)
    rim_col = lerp_rgb(rim_dark, rim_hi, hi_f) * 0.60 + rim_col * 0.40

    outer_edge = np.clip((r_outer - dist) / 2.0, 0.0, 1.0)
    inner_edge = np.clip((dist - r_inner) / 2.0, 0.0, 1.0)
    rim_col *= (0.25 + 0.75 * np.minimum(outer_edge, inner_edge)[..., None])

    rim_mask = np.clip(dist - r_inner + 0.5, 0.0, 1.0) * (sdf <= 0.5)
    rgb = fill * (1.0 - rim_mask[..., None]) + rim_col * rim_mask[..., None]

    # 4 subtle cardinal bronze notches (N, S, E, W) for crafted fantasy silhouette
    for ax, ay in [(0, -1), (0, 1), (-1, 0), (1, 0)]:
        nx_c = cx + ax * (r_outer - ring_w * 0.48)
        ny_c = cy + ay * (r_outer - ring_w * 0.48)
        dn = np.sqrt((xx - nx_c) ** 2 + (yy - ny_c) ** 2)
        nm = np.clip(3.0 - dn, 0.0, 1.0)
        hl = np.clip(1.0 - np.sqrt((xx - (nx_c - 0.8)) ** 2 + (yy - (ny_c - 0.8)) ** 2) / 2.6, 0.0, 1.0)
        n_col = lerp_rgb(rim_dark, rim_hi, np.clip(0.35 + hl * 0.65, 0.0, 1.0))
        rgb = rgb * (1.0 - nm[..., None]) + n_col * nm[..., None]

    rgba = np.dstack([clamp_u8(rgb), clamp_u8(alpha * 255.0)])
    return Image.fromarray(rgba, mode="RGBA")


def make_bar_frame(w: int = 192, h: int = 44) -> Image.Image:
    """Clean recessed stone-and-bronze progress bar frame (9-slice margin 14px)."""
    return make_nine_slice_panel(
        w=w,
        h=h,
        radius=9.0,
        border_w=4.5,
        fill_top=(18, 16, 15),
        fill_bot=(26, 23, 21),
        rim_dark=(38, 30, 22),
        rim_mid=(118, 92, 58),
        rim_hi=(196, 162, 108),
        seed=91,
        grain_strength=5.0,
        inner_shadow_w=8.0,
        inner_shadow_alpha=0.55,
        pressed=True,
    )


def generate_all() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    # Shared Citadel of Realms warm stone + aged bronze palette
    BRONZE_DARK = (46, 36, 26)
    BRONZE_MID = (126, 98, 62)
    BRONZE_HI = (206, 172, 118)

    IRON_DARK = (32, 30, 29)
    IRON_MID = (86, 76, 64)
    IRON_HI = (146, 132, 112)

    # 1. Main Panel (Shop, Map, Result, Pause, Settings) — 192x192, 9-slice margin 28
    make_nine_slice_panel(
        192, 192, radius=14.0, border_w=7.0,
        fill_top=(38, 34, 31), fill_bot=(28, 25, 23),
        rim_dark=BRONZE_DARK, rim_mid=BRONZE_MID, rim_hi=BRONZE_HI,
        seed=101, grain_strength=9.0, inner_shadow_w=16.0, inner_shadow_alpha=0.45,
        corner_studs=True,
    ).save(OUT_DIR / "panel_frame.png")

    # 2. Recessed Inset Strip / Well (replaces flat navy iron_strip) — 192x192, 9-slice margin 22
    make_nine_slice_panel(
        192, 192, radius=10.0, border_w=4.0,
        fill_top=(23, 21, 19), fill_bot=(30, 27, 24),
        rim_dark=(36, 30, 24), rim_mid=(96, 78, 54), rim_hi=(150, 124, 86),
        seed=102, grain_strength=6.0, inner_shadow_w=12.0, inner_shadow_alpha=0.50,
        pressed=True,
    ).save(OUT_DIR / "panel_inset.png")

    # 3. Primary Bronze CTA Button (Normal / Hover / Pressed) — 192x128, 9-slice margin 24
    make_nine_slice_panel(
        192, 128, radius=12.0, border_w=6.0,
        fill_top=(164, 118, 62), fill_bot=(116, 78, 38),
        rim_dark=(52, 34, 16), rim_mid=(168, 128, 72), rim_hi=(238, 206, 146),
        seed=201, grain_strength=10.0, inner_shadow_w=10.0, inner_shadow_alpha=0.28,
        brushed_metal=True, corner_studs=False,
    ).save(OUT_DIR / "btn_primary_normal.png")

    make_nine_slice_panel(
        192, 128, radius=12.0, border_w=6.0,
        fill_top=(186, 138, 76), fill_bot=(132, 90, 44),
        rim_dark=(62, 42, 20), rim_mid=(192, 150, 88), rim_hi=(252, 224, 166),
        seed=201, grain_strength=10.0, inner_shadow_w=9.0, inner_shadow_alpha=0.22,
        brushed_metal=True,
    ).save(OUT_DIR / "btn_primary_hover.png")

    make_nine_slice_panel(
        192, 128, radius=12.0, border_w=6.0,
        fill_top=(130, 92, 48), fill_bot=(94, 62, 30),
        rim_dark=(42, 28, 14), rim_mid=(134, 102, 58), rim_hi=(188, 156, 106),
        seed=201, grain_strength=9.0, inner_shadow_w=14.0, inner_shadow_alpha=0.42,
        brushed_metal=True, pressed=True,
    ).save(OUT_DIR / "btn_primary_pressed.png")

    # 4. Secondary Warm Stone Button (Normal / Hover / Pressed / Disabled) — 192x128, 9-slice margin 24
    make_nine_slice_panel(
        192, 128, radius=12.0, border_w=5.5,
        fill_top=(52, 47, 43), fill_bot=(36, 33, 30),
        rim_dark=BRONZE_DARK, rim_mid=(112, 92, 66), rim_hi=(178, 150, 108),
        seed=202, grain_strength=9.0, inner_shadow_w=10.0, inner_shadow_alpha=0.35,
    ).save(OUT_DIR / "btn_secondary_normal.png")

    make_nine_slice_panel(
        192, 128, radius=12.0, border_w=5.5,
        fill_top=(64, 58, 52), fill_bot=(44, 40, 36),
        rim_dark=BRONZE_DARK, rim_mid=(140, 114, 78), rim_hi=(212, 180, 128),
        seed=202, grain_strength=9.0, inner_shadow_w=9.0, inner_shadow_alpha=0.28,
    ).save(OUT_DIR / "btn_secondary_hover.png")

    make_nine_slice_panel(
        192, 128, radius=12.0, border_w=5.5,
        fill_top=(38, 35, 32), fill_bot=(28, 25, 23),
        rim_dark=(30, 26, 22), rim_mid=(88, 74, 54), rim_hi=(132, 112, 82),
        seed=202, grain_strength=8.0, inner_shadow_w=14.0, inner_shadow_alpha=0.46,
        pressed=True,
    ).save(OUT_DIR / "btn_secondary_pressed.png")

    make_nine_slice_panel(
        192, 128, radius=12.0, border_w=5.0,
        fill_top=(34, 33, 32), fill_bot=(28, 27, 26),
        rim_dark=(28, 27, 26), rim_mid=(62, 58, 54), rim_hi=(86, 82, 76),
        seed=203, grain_strength=5.0, inner_shadow_w=10.0, inner_shadow_alpha=0.36,
        pressed=True,
    ).save(OUT_DIR / "btn_disabled.png")

    # 5. Unified Card Frames (Common / Rare / Epic / Legendary / Selected) — 192x256, 9-slice margin 26
    card_specs = [
        ("card_common", IRON_DARK, IRON_MID, IRON_HI, (148, 136, 118), (34, 31, 28), (25, 23, 21), 6.0),
        ("card_rare", (26, 44, 62), (76, 128, 174), (138, 198, 240), (96, 168, 224), (30, 34, 38), (23, 25, 29), 6.0),
        ("card_epic", (48, 28, 58), (134, 82, 162), (202, 146, 228), (176, 114, 210), (34, 30, 38), (25, 22, 28), 6.0),
        ("card_legendary", (62, 44, 18), (186, 138, 58), (248, 214, 126), (236, 192, 92), (38, 33, 25), (28, 24, 19), 6.0),
        ("card_selected", (92, 68, 24), (236, 192, 96), (255, 244, 196), (255, 232, 148), (58, 49, 35), (40, 34, 25), 7.5),
    ]
    for idx, (name, rd, rm, rh, accent, ft, fb, bw) in enumerate(card_specs):
        make_nine_slice_panel(
            192, 256, radius=13.0, border_w=bw,
            fill_top=ft, fill_bot=fb,
            rim_dark=rd, rim_mid=rm, rim_hi=rh,
            seed=300 + idx, grain_strength=8.0, inner_shadow_w=15.0, inner_shadow_alpha=0.44,
            corner_studs=(name in ("card_legendary", "card_selected")),
            top_accent_bar=accent,
        ).save(OUT_DIR / f"{name}.png")

    # 6. Clean Circular HUD Medallions (144x144 native design size)
    make_medallion(
        144,
        fill_top=(42, 38, 34), fill_bot=(26, 23, 21),
        rim_dark=BRONZE_DARK, rim_mid=BRONZE_MID, rim_hi=BRONZE_HI,
        active_glow=None, seed=401,
    ).save(OUT_DIR / "hud_medallion_normal.png")

    make_medallion(
        144,
        fill_top=(68, 52, 32), fill_bot=(40, 30, 19),
        rim_dark=(64, 44, 20), rim_mid=(190, 146, 74), rim_hi=(250, 220, 146),
        active_glow=(228, 176, 86), seed=402,
    ).save(OUT_DIR / "hud_medallion_active.png")

    # 7. Recessed Bar Frame (Wall HP, Mana, Wave Progress, Boss HP)
    make_bar_frame(192, 44).save(OUT_DIR / "bar_frame.png")

    print(f"Generated {len(list(OUT_DIR.glob('*.png')))} V1 UI kit textures in {OUT_DIR}")


def render_contact_sheet() -> None:
    """Render a quick visual QA contact sheet of the V1 kit."""
    sheet = Image.new("RGBA", (1280, 720), (18, 17, 16, 255))
    draw = ImageDraw.Draw(sheet)

    def paste(name: str, x: int, y: int, size: tuple[int, int] | None = None) -> None:
        im = Image.open(OUT_DIR / f"{name}.png").convert("RGBA")
        if size is not None:
            im = im.resize(size, Image.Resampling.LANCZOS)
        sheet.alpha_composite(im, (x, y))

    # Row 1: Panels & Buttons
    paste("panel_frame", 36, 36, (280, 200))
    paste("panel_inset", 64, 72, (224, 130))

    paste("btn_primary_normal", 350, 36, (260, 88))
    paste("btn_primary_hover", 350, 142, (260, 88))
    paste("btn_primary_pressed", 630, 36, (260, 88))

    paste("btn_secondary_normal", 630, 142, (260, 88))
    paste("btn_secondary_hover", 910, 36, (260, 88))
    paste("btn_disabled", 910, 142, (260, 88))

    # Row 2: Unified Rarity Cards
    for i, name in enumerate(["card_common", "card_rare", "card_epic", "card_legendary", "card_selected"]):
        paste(name, 36 + i * 214, 274, (192, 260))

    # Row 3: HUD Medallions & Bar Frame
    paste("hud_medallion_normal", 36, 560, (124, 124))
    paste("hud_medallion_active", 184, 560, (124, 124))
    paste("bar_frame", 340, 598, (420, 44))
    # Sample fill inside bar_frame
    draw.rounded_rectangle((348, 606, 640, 634), radius=4, fill=(168, 52, 42, 255))

    out_path = ROOT / "tools" / "v1_kit_preview.png"
    sheet.save(out_path)
    print(f"Saved contact sheet: {out_path}")


if __name__ == "__main__":
    generate_all()
    render_contact_sheet()
