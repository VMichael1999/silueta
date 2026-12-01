#!/usr/bin/env python3
"""
Pipeline fotográfico de estudio para Silueta.

Utiliza las fotografías reales de estudio generadas para el maniquí sin rostro,
el set arquitectónico de cemento pulido con rebote cobalto y las prendas reales
en maniquí fantasma, alineándolas píxel a píxel sobre el lienzo canónico 520×1240
(2x de viewBox 260×620) para las 4 complexiones × 4 tonos de piel × 12 productos × 3 colores.
"""

import collections
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

ROOT = "/Users/entelgy/Documents/silueta"
ASSETS = os.path.join(ROOT, "assets")
ART_DIR = "/Users/entelgy/.gemini/antigravity/brain/57b43e90-1d0c-41a3-81bd-943e12567bf1"

CW, CH = 520, 1240  # Canonical 2x of 260x620

TONOS_TARGET = {
    # Target midtone skin RGB (0..1) preserving photographic highlights & shadows
    "claro": np.array([0.89, 0.77, 0.65], dtype=np.float32),
    "medio": np.array([0.78, 0.59, 0.43], dtype=np.float32),   # close to photo native
    "oliva": np.array([0.65, 0.47, 0.30], dtype=np.float32),
    "oscuro": np.array([0.40, 0.26, 0.17], dtype=np.float32),
}

COMPLEXIONES = {
    "delgada": 0.90,
    "media": 1.00,
    "atletica": 1.06,
    "amplia": 1.14,
}

PRODUCTOS = [
    {
        "id": "ceniza", "slug": "ceniza", "nombre": "Camiseta Ceniza", "ranura": "top",
        "colores": [("Hueso", "#E8E2D8"), ("Negro", "#1A1A1E"), ("Verde salvia", "#8A9A82")],
    },
    {
        "id": "lino", "slug": "lino", "nombre": "Camisa Lino", "ranura": "top",
        "colores": [("Azul bruma", "#C9CFD6"), ("Arena", "#D8C9AE"), ("Blanco", "#F2EFE9")],
    },
    {
        "id": "felpa", "slug": "felpa", "nombre": "Hoodie Felpa", "ranura": "top",
        "colores": [("Gris piedra", "#8A8A90"), ("Negro", "#1C1C20"), ("Óxido", "#A35A3C")],
    },
    {
        "id": "recto", "slug": "recto", "nombre": "Pantalón Recto", "ranura": "bottom",
        "colores": [("Negro", "#23242A"), ("Caqui", "#A79272"), ("Marino", "#2A3344")],
    },
    {
        "id": "denim", "slug": "denim", "nombre": "Jean Noventa", "ranura": "bottom",
        "colores": [("Índigo", "#3A5272"), ("Negro lavado", "#2B2B30"), ("Claro", "#7C97B8")],
    },
    {
        "id": "plisada", "slug": "plisada", "nombre": "Falda Plisada", "ranura": "bottom",
        "colores": [("Carbón", "#32323A"), ("Crema", "#E3D9C6"), ("Vino", "#6E2A36")],
    },
    {
        "id": "paño", "slug": "pano", "nombre": "Abrigo Paño", "ranura": "outer",
        "colores": [("Camel", "#5A4636"), ("Negro", "#1E1E22"), ("Gris", "#6E6E76")],
    },
    {
        "id": "saco", "slug": "saco", "nombre": "Saco Estructurado", "ranura": "outer",
        "colores": [("Marino", "#242E42"), ("Hueso", "#DCD4C6"), ("Negro", "#1A1A1E")],
    },
    {
        "id": "columna", "slug": "columna", "nombre": "Vestido Columna", "ranura": "entero",
        "colores": [("Vino", "#7A2E3E"), ("Negro", "#18181C"), ("Verde", "#2E4A3C")],
    },
    {
        "id": "camisero", "slug": "camisero", "nombre": "Vestido Camisero", "ranura": "entero",
        "colores": [("Azul bruma", "#B9C4CE"), ("Arena", "#CFBD9C"), ("Negro", "#1C1C20")],
    },
    {
        "id": "lona", "slug": "lona", "nombre": "Zapatilla Lona", "ranura": "pies",
        "colores": [("Hueso", "#F2EFE9"), ("Negro", "#1C1C20"), ("Verde salvia", "#8A9A82")],
    },
    {
        "id": "borcego", "slug": "borcego", "nombre": "Borceguí Cuero", "ranura": "pies",
        "colores": [("Negro", "#2A2622"), ("Cuero", "#6B4A2E"), ("Marrón", "#4A3426")],
    },
]


def hex_to_rgb01(h: str) -> np.ndarray:
    h = h.lstrip("#")
    return np.array([int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)], dtype=np.float32) / 255.0


def smoothstep(e0, e1, x):
    d = e1 - e0
    if np.ndim(d) == 0:
        d = d if abs(float(d)) > 1e-6 else 1e-6
    else:
        d = np.where(np.abs(d) < 1e-6, 1e-6, d)
    t = np.clip((x - e0) / d, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def blur_channel(arr: np.ndarray, radius: float) -> np.ndarray:
    im = Image.fromarray(np.clip(arr * 255.0, 0, 255).astype(np.uint8), mode="L")
    im = im.filter(ImageFilter.GaussianBlur(radius=radius))
    return np.array(im, dtype=np.float32) / 255.0


def flood_fill_bg(bg_candidate: np.ndarray, extra_seeds=None) -> np.ndarray:
    """BFS flood fill from image borders (and optional interior seeds) on a boolean bg mask."""
    H, W = bg_candidate.shape
    visited = np.zeros((H, W), dtype=bool)
    q = collections.deque()

    def push(y, x):
        if 0 <= y < H and 0 <= x < W and bg_candidate[y, x] and not visited[y, x]:
            visited[y, x] = True
            q.append((y, x))

    for x in range(W):
        push(0, x)
        push(H - 1, x)
    for y in range(H):
        push(y, 0)
        push(y, W - 1)
    if extra_seeds:
        for (sy, sx) in extra_seeds:
            push(sy, sx)

    while q:
        y, x = q.popleft()
        if y > 0 and bg_candidate[y - 1, x] and not visited[y - 1, x]:
            visited[y - 1, x] = True
            q.append((y - 1, x))
        if y + 1 < H and bg_candidate[y + 1, x] and not visited[y + 1, x]:
            visited[y + 1, x] = True
            q.append((y + 1, x))
        if x > 0 and bg_candidate[y, x - 1] and not visited[y, x - 1]:
            visited[y, x - 1] = True
            q.append((y, x - 1))
        if x + 1 < W and bg_candidate[y, x + 1] and not visited[y, x + 1]:
            visited[y, x + 1] = True
            q.append((y, x + 1))

    return visited


def extract_from_black(path: str, low=8.0, high=24.0) -> Image.Image:
    """Extract clean anti-aliased RGBA from a pure-black studio background."""
    rgb = np.array(Image.open(path).convert("RGB"), dtype=np.float32)
    lum = rgb.max(axis=2)
    bg_cand = lum < high
    bg_flood = flood_fill_bg(bg_cand)
    # Soft matte near boundary of bg_flood
    bg_dist = blur_channel(bg_flood.astype(np.float32), 1.4)
    # Interior pixels stay fully opaque even if dark
    alpha = np.where(bg_flood, 0.0, 1.0).astype(np.float32)
    # Feather boundary using luminance ramp where near background
    near_edge = (bg_dist > 0.02) & (bg_dist < 0.98)
    edge_a = smoothstep(low, high, lum)
    alpha = np.where(near_edge, np.minimum(alpha, edge_a), alpha)
    alpha = blur_channel(alpha, 0.6)
    alpha = np.clip((alpha - 0.06) / 0.88, 0.0, 1.0)

    # Decontaminate dark fringe on semi-transparent edge pixels
    rgb_out = rgb.copy()
    semi = (alpha > 0.05) & (alpha < 0.95)
    rgb_out[semi] = np.clip(rgb[semi] / np.maximum(alpha[semi, None], 0.35), 0, 255)

    out = np.dstack([rgb_out, alpha * 255.0]).astype(np.uint8)
    return Image.fromarray(out, mode="RGBA")


def extract_from_white(path: str, white_thresh=241.0, extra_seeds=None, decontaminate=True) -> Image.Image:
    """Extract clean anti-aliased RGBA from a pure-white studio background."""
    rgb = np.array(Image.open(path).convert("RGB"), dtype=np.float32)
    mn = rgb.min(axis=2)
    chroma = rgb.max(axis=2) - mn
    bg_cand = (mn > white_thresh) & (chroma < 14.0)
    bg_flood = flood_fill_bg(bg_cand, extra_seeds=extra_seeds)

    # Slightly erode foreground by 0.6px to remove white halo
    bg_soft = blur_channel(bg_flood.astype(np.float32), 1.2)
    alpha = np.where(bg_flood, 0.0, 1.0).astype(np.float32)
    near_edge = (bg_soft > 0.03) & (bg_soft < 0.97)
    dist_white = (255.0 - mn) + chroma * 1.4
    edge_a = smoothstep(6.0, 26.0, dist_white)
    alpha = np.where(near_edge, np.minimum(alpha, edge_a), alpha)
    alpha = blur_channel(alpha, 0.65)
    alpha = np.clip((alpha - 0.08) / 0.86, 0.0, 1.0)

    rgb_out = rgb.copy()
    if decontaminate:
        # Remove white background spill on semi-transparent border pixels
        semi = (alpha > 0.05) & (alpha < 0.96)
        a_s = alpha[semi, None]
        # C_obs = a * C_fg + (1 - a) * 255  =>  C_fg = (C_obs - (1-a)*255) / a
        rgb_out[semi] = np.clip((rgb[semi] - (1.0 - a_s) * 250.0) / np.maximum(a_s, 0.30), 0, 255)

    out = np.dstack([rgb_out, alpha * 255.0]).astype(np.uint8)
    return Image.fromarray(out, mode="RGBA")


def crop_to_alpha(im: Image.Image, pad=2) -> Image.Image:
    arr = np.array(im)
    ys, xs = np.where(arr[:, :, 3] > 16)
    if len(ys) == 0:
        return im
    x0 = max(0, int(xs.min()) - pad)
    y0 = max(0, int(ys.min()) - pad)
    x1 = min(im.width, int(xs.max()) + 1 + pad)
    y1 = min(im.height, int(ys.max()) + 1 + pad)
    return im.crop((x0, y0, x1, y1))


def bilinear_sample(arr: np.ndarray, sx: np.ndarray, sy: np.ndarray) -> np.ndarray:
    """Fast vectorized bilinear sampler for HxWxC float32 array."""
    H, W, C = arr.shape
    valid = (sx >= 0) & (sx <= W - 1) & (sy >= 0) & (sy <= H - 1)
    sx_c = np.clip(sx, 0, W - 1.001)
    sy_c = np.clip(sy, 0, H - 1.001)
    x0 = np.floor(sx_c).astype(np.int32)
    y0 = np.floor(sy_c).astype(np.int32)
    x1 = np.minimum(x0 + 1, W - 1)
    y1 = np.minimum(y0 + 1, H - 1)
    fx = (sx_c - x0)[..., None]
    fy = (sy_c - y0)[..., None]

    v00 = arr[y0, x0]
    v10 = arr[y0, x1]
    v01 = arr[y1, x0]
    v11 = arr[y1, x1]
    out = (v00 * (1 - fx) * (1 - fy) +
           v10 * fx * (1 - fy) +
           v01 * (1 - fx) * fy +
           v11 * fx * fy)
    out = np.where(valid[..., None], out, 0.0)
    return out


def warp_complexion(rgba: Image.Image, scale: float) -> Image.Image:
    """Smooth anatomical X-warp preserving head/feet proportions while scaling torso/arms/legs."""
    if abs(scale - 1.0) < 1e-4:
        return rgba
    arr = np.array(rgba, dtype=np.float32)
    H, W, _ = arr.shape
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    cx = W * 0.5
    # Blend factor: head (y < 215) stays 0.25 effect, body (250..1120) gets 1.0 effect, feet softly tapered
    w_top = smoothstep(180.0, 265.0, yy)
    w_bot = 1.0 - 0.35 * smoothstep(1060.0, 1185.0, yy)
    body_w = 0.22 + 0.78 * w_top * w_bot
    eff_scale = 1.0 + (scale - 1.0) * body_w
    sx = cx + (xx - cx) / eff_scale
    sy = yy
    warped = bilinear_sample(arr, sx, sy)
    return Image.fromarray(np.clip(warped, 0, 255).astype(np.uint8), mode="RGBA")


def recolor_garment_photo(
    rgba: Image.Image,
    target_hex: str,
    preserve_white_thresh: float = None,
    keep_mask: np.ndarray = None,
    contrast_boost: float = 1.0,
) -> Image.Image:
    """
    Photographic luminance-preserving recoloring:
    Preserves 100% of fabric micro-texture, studio lighting, weave, seams, and folds
    while accurately shifting to any target color (including deep blacks and bright bone/white).
    """
    arr = np.array(rgba, dtype=np.float32)
    rgb = arr[:, :, :3] / 255.0
    alpha = arr[:, :, 3] / 255.0
    fg = alpha > 0.25

    # Luminance of source photo
    lum = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]
    if np.any(fg):
        # Use 65th percentile as lit midtone anchor so highlights & shadows stay balanced
        l_ref = float(np.percentile(lum[fg], 62))
        l_ref = max(l_ref, 0.18)
    else:
        l_ref = 0.55

    # Relative shading ratio around 1.0 (captures all studio lighting & cloth folds)
    shade = lum / l_ref
    if contrast_boost != 1.0:
        shade = np.clip(1.0 + (shade - 1.0) * contrast_boost, 0.08, 2.2)

    target = hex_to_rgb01(target_hex)
    t_lum = float(0.299 * target[0] + 0.587 * target[1] + 0.114 * target[2])

    # For very dark garments (black/navy/charcoal), lift shadow floor slightly & add subtle specular sheen
    # so fabric folds remain clearly visible on Silueta's #0B0B0C dark studio background!
    if t_lum < 0.22:
        # Soft gamma on shading so dark cloth retains rich 3D creases
        shade_adj = 0.22 + 0.88 * np.power(np.clip(shade, 0.0, 2.0), 0.88)
        spec = np.clip(shade - 1.02, 0.0, 1.0) * 0.22
        recolored = target[None, None, :] * shade_adj[..., None] + spec[..., None]
        # Ensure minimum studio separation on #0B0B0C
        recolored = np.maximum(recolored, target[None, None, :] * 0.42 + 0.018)
    elif t_lum > 0.72:
        # Bright fabrics (bone, white, cream): soft highlight compression so folds never clip flat
        shade_adj = 0.24 + 0.78 * np.power(np.clip(shade, 0.0, 1.45), 0.78)
        recolored = np.clip(target[None, None, :] * shade_adj[..., None], 0.0, 0.98)
    else:
        # Midtone colors (sage, olive, indigo, wine, camel, stone, rust)
        shade_adj = np.power(np.clip(shade, 0.0, 2.0), 0.95)
        recolored = target[None, None, :] * shade_adj[..., None]
        # Subtle warm/cool highlight lift
        hi = np.clip(shade - 1.08, 0.0, 1.0) * 0.16
        recolored = recolored + hi[..., None]

    recolored = np.clip(recolored, 0.0, 1.0)

    # Optionally preserve original pixels (e.g. rubber soles or metal buttons)
    if preserve_white_thresh is not None:
        sat = rgb.max(axis=2) - rgb.min(axis=2)
        w_mask = smoothstep(preserve_white_thresh - 0.08, preserve_white_thresh, lum) * (1.0 - smoothstep(0.08, 0.18, sat))
        recolored = recolored * (1.0 - w_mask[..., None]) + rgb * w_mask[..., None]

    if keep_mask is not None:
        km = keep_mask[..., None]
        recolored = recolored * (1.0 - km) + rgb * km

    out = np.dstack([recolored * 255.0, arr[:, :, 3]]).astype(np.uint8)
    return Image.fromarray(out, mode="RGBA")


def build_studio_backdrop():
    """Build real architectural studio fitting room backdrop from studio_set_raw photograph."""
    src = Image.open(os.path.join(ART_DIR, "studio_set_raw_1795710633127.jpg")).convert("RGB")
    # Upscale cleanly to 1290x2796 (@3x iPhone Pro Max)
    tw, th = 1290, 2796
    # Fit aspect ratio via center crop then Lanczos upscale
    src_ar = src.width / src.height
    tgt_ar = tw / th
    if src_ar > tgt_ar:
        nw = int(src.height * tgt_ar)
        x0 = (src.width - nw) // 2
        crop = src.crop((x0, 0, x0 + nw, src.height))
    else:
        nh = int(src.width / tgt_ar)
        y0 = (src.height - nh) // 2
        crop = src.crop((0, y0, src.width, y0 + nh))

    bg = crop.resize((tw, th), Image.Resampling.LANCZOS)
    # Subtle dark studio polish so top/bottom blend seamlessly with #0B0B0C chrome
    arr = np.array(bg, dtype=np.float32)
    yy = np.linspace(0, 1, th, dtype=np.float32)[:, None, None]
    # Darken very top and bottom slightly for seamless HUD contrast
    top_fade = 0.72 + 0.28 * smoothstep(0.0, 0.18, yy)
    bot_fade = 1.0 - 0.35 * smoothstep(0.86, 1.0, yy)
    arr = arr * top_fade * bot_fade
    # Subtle crispness
    bg_out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")

    esc_dir = os.path.join(ASSETS, "escena")
    os.makedirs(esc_dir, exist_ok=True)
    bg_out.save(os.path.join(esc_dir, "fondo-probador@3x.webp"), "WEBP", quality=88, method=5)

    # Floor extract (lower 42% of studio set)
    floor = bg_out.crop((0, int(th * 0.58), tw, th)).resize((1290, 620), Image.Resampling.LANCZOS)
    floor.save(os.path.join(esc_dir, "piso@3x.webp"), "WEBP", quality=86, method=5)
    print("✓ Escena de estudio real guardada (fondo-probador@3x.webp & piso@3x.webp)")


def build_base_mannequin_and_tones():
    """
    Extract the real faceless studio mannequin onto canonical 520x1240 canvas
    and generate all 4 skin tones × 4 complexions = 16 WebPs.
    Returns (base_mannequin_rgba, mannequin_alpha_mask).
    """
    raw_path = os.path.join(ART_DIR, "maniqui_raw_medio_1795710640516.jpg")
    man_cut = extract_from_black(raw_path, low=6.0, high=22.0)

    # Crop precisely to mannequin bounding box and map y=[61..1335] -> canvas y=[48..1192]
    arr = np.array(man_cut)
    ys, xs = np.where(arr[:, :, 3] > 20)
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    cropped = man_cut.crop((x0, y0, x1, y1))

    target_h = 1144  # y = 48 .. 1192
    scale = target_h / cropped.height
    target_w = int(round(cropped.width * scale))
    resized = cropped.resize((target_w, target_h), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    px = (CW - target_w) // 2
    py = 48
    canvas.paste(resized, (px, py))

    # Subtle grounded studio contact shadow under feet
    c_arr = np.array(canvas, dtype=np.float32)
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float32)
    # Two soft contact shadows directly under left & right feet soles (y ≈ 1192)
    sh_l = np.exp(-(((xx - 209.0) / 36.0) ** 2 + ((yy - 1193.0) / 8.5) ** 2))
    sh_r = np.exp(-(((xx - 311.0) / 36.0) ** 2 + ((yy - 1193.0) / 8.5) ** 2))
    sh_g = np.exp(-(((xx - 260.0) / 95.0) ** 2 + ((yy - 1196.0) / 14.0) ** 2)) * 0.45
    shadow_a = np.clip((sh_l * 0.55 + sh_r * 0.55 + sh_g) * 255.0, 0, 145)
    # Composite mannequin OVER shadow
    man_a = c_arr[:, :, 3:4] / 255.0
    bg_a = shadow_a[..., None] / 255.0
    out_a = man_a + bg_a * (1.0 - man_a)
    out_rgb = (c_arr[:, :, :3] * man_a + 6.0 * bg_a * (1.0 - man_a)) / np.maximum(out_a, 1e-5)
    base_rgba = Image.fromarray(
        np.dstack([np.clip(out_rgb, 0, 255), np.clip(out_a[:, :, 0] * 255.0, 0, 255)]).astype(np.uint8),
        mode="RGBA",
    )

    # Detect skin mask vs neutral grey underwear mask
    rgb01 = c_arr[:, :, :3] / 255.0
    r, g, b = rgb01[:, :, 0], rgb01[:, :, 1], rgb01[:, :, 2]
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    sat = (mx - mn) / np.maximum(mx, 1e-4)
    # Skin in maniqui_raw_medio is warm tan (r > g > b, sat > 0.16); underwear is neutral grey (sat < 0.11)
    skin_raw = smoothstep(0.11, 0.21, sat) * smoothstep(0.02, 0.07, r - b)
    skin_mask = blur_channel(skin_raw, 1.0) * (c_arr[:, :, 3] > 20)

    # Measure native skin midtone RGB
    skin_px = (skin_mask > 0.7) & (c_arr[:, :, 3] > 200)
    native_rgb = np.median(rgb01[skin_px], axis=0)  # approx [0.76, 0.57, 0.41]
    native_lum = float(0.299 * native_rgb[0] + 0.587 * native_rgb[1] + 0.114 * native_rgb[2])

    fig_dir = os.path.join(ASSETS, "figura")
    os.makedirs(fig_dir, exist_ok=True)

    man_by_tone = {}
    for tono, target_rgb in TONOS_TARGET.items():
        # Preserve photographic lighting/subsurface variation while transforming skin tone
        b_arr = np.array(base_rgba, dtype=np.float32)
        brgb = b_arr[:, :, :3] / 255.0
        lum = 0.299 * brgb[:, :, 0] + 0.587 * brgb[:, :, 1] + 0.114 * brgb[:, :, 2]
        rel = lum / max(native_lum, 0.1)

        t_lum = float(0.299 * target_rgb[0] + 0.587 * target_rgb[1] + 0.114 * target_rgb[2])
        if tono == "medio":
            # Native photo tone is already gorgeous warm medium — minimal nudge
            skin_graded = np.clip(brgb * (target_rgb / np.maximum(native_rgb, 0.05))[None, None, :] * 0.45 + brgb * 0.55, 0, 1)
        elif tono == "oscuro":
            # Rich deep skin tone with realistic specular highlights preserved
            gamma_rel = np.power(np.clip(rel, 0.0, 2.2), 1.15)
            spec = np.clip(rel - 1.12, 0.0, 1.0) * 0.24
            skin_graded = np.clip(target_rgb[None, None, :] * gamma_rel[..., None] + spec[..., None], 0, 1)
        elif tono == "claro":
            gamma_rel = np.power(np.clip(rel, 0.0, 2.2), 0.85)
            skin_graded = np.clip(target_rgb[None, None, :] * gamma_rel[..., None], 0, 0.98)
        else:
            # oliva
            gamma_rel = np.power(np.clip(rel, 0.0, 2.2), 1.02)
            spec = np.clip(rel - 1.15, 0.0, 1.0) * 0.12
            skin_graded = np.clip(target_rgb[None, None, :] * gamma_rel[..., None] + spec[..., None], 0, 1)

        sm = skin_mask[..., None]
        final_rgb = brgb * (1.0 - sm) + skin_graded * sm
        toned_im = Image.fromarray(
            np.dstack([np.clip(final_rgb * 255.0, 0, 255), b_arr[:, :, 3]]).astype(np.uint8),
            mode="RGBA",
        )
        man_by_tone[tono] = toned_im

        for comp, scale_x in COMPLEXIONES.items():
            comp_im = warp_complexion(toned_im, scale_x)
            comp_im.save(os.path.join(fig_dir, f"maniqui_{tono}_{comp}.webp"), "WEBP", quality=88, method=5)

    print("✓ 16 maniquíes fotográficos reales generados (4 tonos × 4 complexiones)")
    return man_by_tone["medio"], (c_arr[:, :, 3] / 255.0)


def fit_garment_piecewise(
    src_rgba: Image.Image,
    y_dest_top: float,
    y_dest_bot: float,
    width_profile_fn,
    neck_cut_y: float = None,
    neck_cut_rx: float = 34.0,
    neck_cut_ry: float = 28.0,
    shoulder_lift: float = 0.0,
    inner_leg_close: float = 0.0,
    inner_leg_start_v: float = 0.24,
) -> Image.Image:
    """
    Place a real studio garment photograph onto the canonical 520x1240 canvas using
    smooth row-by-row horizontal width matching (`width_profile_fn(v)`), optional
    outer-shoulder elevation (`shoulder_lift`) so garment shoulders sit flush over the
    mannequin's deltoids, and optional inner-leg closing (`inner_leg_close`) for trousers.
    """
    src = crop_to_alpha(src_rgba, pad=2)
    s_arr = np.array(src, dtype=np.float32)
    SH, SW, _ = s_arr.shape

    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float32)
    dx_c = xx - CW * 0.5
    adx = np.abs(dx_c)

    # Smooth shoulder elevation: raises outer shoulder/deltoid fabric gently to match mannequin deltoids
    y_eff = yy.copy()
    if shoulder_lift != 0.0:
        v_approx = np.clip((yy - y_dest_top) / max(y_dest_bot - y_dest_top, 1.0), 0.0, 1.0)
        # Wide gentle lateral curve (22..135 px) so shoulder line stays completely smooth with zero shrug bump!
        lat_w = smoothstep(22.0, 132.0, adx)
        vert_w = 1.0 - smoothstep(0.14, 0.48, v_approx)
        y_eff = yy + shoulder_lift * lat_w * vert_w

    v = (y_eff - y_dest_top) / max(y_dest_bot - y_dest_top, 1.0)
    sy = v * (SH - 1.0)

    # Target width at each normalized height v
    tgt_w = width_profile_fn(np.clip(v, 0.0, 1.0))
    dx_mapped = dx_c.copy()

    # Optional inner-leg closing for trousers (brings inner thigh/calf seams smoothly toward centerline)
    if inner_leg_close > 0.0:
        leg_v = smoothstep(inner_leg_start_v, inner_leg_start_v + 0.14, np.clip(v, 0.0, 1.0))
        # Taper slightly at very bottom ankle so legs still keep a clean natural separation
        ankle_taper = 1.0 - 0.15 * smoothstep(0.75, 1.0, np.clip(v, 0.0, 1.0))
        # Smooth pull outward in source coordinates near center (|dx| in [4..72]) so inner fabric shifts inward
        inner_band = smoothstep(3.0, 16.0, adx) * (1.0 - smoothstep(42.0, 88.0, adx))
        shift = inner_leg_close * leg_v * ankle_taper * inner_band
        dx_mapped = np.sign(dx_c) * (adx + shift)

    sx = dx_mapped * (SW / np.maximum(tgt_w, 10.0)) + SW * 0.5
    out = bilinear_sample(s_arr, sx, sy)

    # Clean neck opening cutout so mannequin's real neck rises naturally out of the front collar
    if neck_cut_y is not None:
        # Remove back-collar fabric inside the neck cylinder above the front scoop curve
        # Front scoop curve: y_scoop(x) = neck_cut_y + neck_cut_ry * sqrt(max(0, 1 - (dx/rx)^2))
        nx_n = dx_c / max(neck_cut_rx, 1.0)
        inside_x = np.abs(nx_n) < 1.0
        scoop_y = neck_cut_y + neck_cut_ry * np.sqrt(np.maximum(0.0, 1.0 - np.minimum(nx_n * nx_n, 1.0)))
        # Softly erase everything inside neck width and ABOVE scoop_y (back inside of collar!)
        y_fade = smoothstep(scoop_y - 3.0, scoop_y + 3.0, yy)
        x_fade = smoothstep(0.84, 1.04, np.abs(nx_n))
        keep = np.maximum(y_fade, x_fade)
        out[:, :, 3] *= keep

    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), mode="RGBA")


def clean_open_jacket_interior(rgba: Image.Image, center_half_w_frac=0.095) -> Image.Image:
    """
    For open coats/blazers (`pano`, `saco`), cleanly remove BOTH the top collar back-lining
    and any bottom back-lining visible through the open center channel between the lapels!
    """
    arr = np.array(rgba, dtype=np.float32)
    H, W, _ = arr.shape
    alpha = arr[:, :, 3]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    cx = W * 0.5

    fg_rows = np.where(alpha.max(axis=1) > 40)[0]
    if len(fg_rows) < 40:
        return rgba
    y0, y1 = int(fg_rows.min()), int(fg_rows.max())

    # Find the main contiguous open center channel inside the jacket vertical bounds
    center_is_open = alpha[:, int(cx) - 6:int(cx) + 6].mean(axis=1) < 40
    best_s, best_e = -1, -1
    cur_s = -1
    for y in range(y0 + 25, y1 - 20):
        if center_is_open[y]:
            if cur_s == -1:
                cur_s = y
        else:
            if cur_s != -1:
                if (y - 1 - cur_s) > (best_e - best_s):
                    best_s, best_e = cur_s, y - 1
                cur_s = -1
    if cur_s != -1 and (y1 - 21 - cur_s) > (best_e - best_s):
        best_s, best_e = cur_s, y1 - 21

    if best_e - best_s > 40:
        r_top, r_bot = best_s, best_e

        def gap_bounds(row_idx):
            row_a = alpha[row_idx]
            l = int(cx)
            while l > 0 and row_a[l] < 128:
                l -= 1
            r = int(cx)
            while r < W - 1 and row_a[r] < 128:
                r += 1
            return l, r

        lt, rt = gap_bounds(min(r_top + 16, r_bot))
        lb, rb = gap_bounds(max(r_bot - 16, r_top))

        # 1. Remove ALL lower back lining below r_bot inside the open front channel [lb..rb]
        below = (yy >= r_bot - 8) & (xx > lb + 1) & (xx < rb - 1)
        arr[below, 3] = 0.0

        # 2. Remove ALL upper back silk lining above r_top cleanly between the lapels
        t_up = np.clip((yy - y0) / max(float(r_top - y0), 1.0), 0.0, 1.0)
        # At r_top the lapel gap is [lt..rt]; taper up cleanly to neck/collar width at y0
        half_rtop = max((rt - lt) * 0.5, W * center_half_w_frac)
        half_top = max(half_rtop * 0.92, W * 0.082)
        half_cut = half_top * (1.0 - t_up) + half_rtop * t_up
        above_lining = (yy <= r_top + 10) & (np.abs(xx - cx) < half_cut)
        arr[above_lining, 3] = 0.0

    arr[:, :, 3] = blur_channel(arr[:, :, 3] / 255.0, 0.7) * 255.0
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")


def build_base_garments(man_alpha: np.ndarray):
    """
    Build all 12 base-color canonical garments (520x1240 RGBA) + isolated studio flat/ghost shots.
    Every garment is derived from the real studio photographs and aligned cleanly to the real mannequin!
    """
    garments_worn = {}   # slug -> canonical 520x1240 RGBA (base color)
    garments_raw = {}    # slug -> clean isolated studio ghost-mannequin RGBA (for sueltas)

    # Mannequin reference landmarks in 520x1240:
    # Neck base: y=230 (w=72), Shoulders: y=264 (w=252, outer arms at y=340 w=272)
    # Armpits: y=340 (torso w=174), Waist: y=449 (torso w=154), Hips: y=611 (w=216)
    # Wrists: y=611 (outer hands x=107..413, w=306), Crotch: y=647
    # Knees: y=882 (outer legs x=180..340, w=160), Ankles: y=1080 (x=201..319, w=118), Soles: y=1192

    # ------------------------------------------------------------------
    # 1. CAMISETA CENIZA (real photo: raw_ceniza_1795710641442.jpg)
    # ------------------------------------------------------------------
    ceniza_raw = crop_to_alpha(extract_from_black(os.path.join(ART_DIR, "raw_ceniza_1795710641442.jpg"), low=6, high=22))
    garments_raw["ceniza"] = ceniza_raw
    # Clean modern tee: smooth natural shoulders, clean crew collar revealing real neck
    ceniza_worn = fit_garment_piecewise(
        ceniza_raw,
        y_dest_top=220.0,
        y_dest_bot=618.0,
        width_profile_fn=lambda v: 326.0 + 6.0 * smoothstep(0.12, 0.42, v) + 20.0 * smoothstep(0.55, 0.95, v),
        neck_cut_y=232.0,
        neck_cut_rx=36.0,
        neck_cut_ry=24.0,
        shoulder_lift=18.0,
    )
    garments_worn["ceniza"] = ceniza_worn

    # ------------------------------------------------------------------
    # 2. CAMISA LINO (real photo: raw_lino_1795710654157.jpg)
    # ------------------------------------------------------------------
    lino_raw = crop_to_alpha(extract_from_black(os.path.join(ART_DIR, "raw_lino_1795710654157.jpg"), low=6, high=22))
    garments_raw["lino"] = lino_raw
    # Long sleeves cover full mannequin arms down to wrists (y=612), smooth sloped shoulders
    lino_worn = fit_garment_piecewise(
        lino_raw,
        y_dest_top=214.0,
        y_dest_bot=636.0,
        width_profile_fn=lambda v: 326.0 + 14.0 * smoothstep(0.12, 0.45, v) + 4.0 * smoothstep(0.60, 0.95, v),
        neck_cut_y=228.0,
        neck_cut_rx=34.0,
        neck_cut_ry=20.0,
        shoulder_lift=24.0,
    )
    garments_worn["lino"] = lino_worn

    # ------------------------------------------------------------------
    # 3. HOODIE FELPA (real photo: prenda_felpa_1795710653916.jpg)
    # ------------------------------------------------------------------
    felpa_raw = crop_to_alpha(extract_from_white(os.path.join(ART_DIR, "prenda_felpa_1795710653916.jpg"), white_thresh=240))
    garments_raw["felpa"] = felpa_raw
    # Hood wraps behind neck, relaxed drop-shoulders flush over deltoids, sleeves to wrists
    felpa_worn = fit_garment_piecewise(
        felpa_raw,
        y_dest_top=178.0,
        y_dest_bot=638.0,
        width_profile_fn=lambda v: 344.0 + 18.0 * smoothstep(0.22, 0.65, v),
        neck_cut_y=194.0,
        neck_cut_rx=35.0,
        neck_cut_ry=24.0,
        shoulder_lift=36.0,
    )
    garments_worn["felpa"] = felpa_worn

    # ------------------------------------------------------------------
    # 4. PANTALÓN RECTO (real photo: prenda_recto_1795710663656.jpg)
    # ------------------------------------------------------------------
    recto_raw = crop_to_alpha(extract_from_white(os.path.join(ART_DIR, "prenda_recto_1795710663656.jpg"), white_thresh=241))
    garments_raw["recto"] = recto_raw
    # Waist y=444, hips w=238 (>217 mannequin hips), inner leg closed smoothly so ZERO leg skin peeks between legs!
    recto_worn = fit_garment_piecewise(
        recto_raw,
        y_dest_top=444.0,
        y_dest_bot=1122.0,
        width_profile_fn=lambda v: 224.0 + 18.0 * smoothstep(0.05, 0.28, v) - 24.0 * smoothstep(0.45, 0.95, v),
        inner_leg_close=20.0,
        inner_leg_start_v=0.22,
    )
    garments_worn["recto"] = recto_worn

    # ------------------------------------------------------------------
    # 5. ABRIGO PAÑO (real photo: prenda_pano_1795710661861.jpg)
    # ------------------------------------------------------------------
    pano_img = Image.open(os.path.join(ART_DIR, "prenda_pano_1795710661861.jpg"))
    pw, ph = pano_img.size
    pano_raw = extract_from_white(
        os.path.join(ART_DIR, "prenda_pano_1795710661861.jpg"),
        white_thresh=240,
        extra_seeds=[(int(ph * 0.45), int(pw * 0.50)), (int(ph * 0.30), int(pw * 0.50))],
    )
    pano_raw = crop_to_alpha(clean_open_jacket_interior(pano_raw, center_half_w_frac=0.105))
    garments_raw["pano"] = pano_raw
    # Tailored wool coat: structured shoulders fully cover inner tees & mannequin deltoids, open front clean!
    pano_worn = fit_garment_piecewise(
        pano_raw,
        y_dest_top=216.0,
        y_dest_bot=968.0,
        width_profile_fn=lambda v: 356.0 + 14.0 * smoothstep(0.10, 0.45, v) + 4.0 * smoothstep(0.65, 1.0, v),
        neck_cut_y=222.0,
        neck_cut_rx=35.0,
        neck_cut_ry=24.0,
        shoulder_lift=16.0,
    )
    garments_worn["pano"] = pano_worn

    # ------------------------------------------------------------------
    # 6. SACO ESTRUCTURADO (real photo: prenda_saco_1795710671433.jpg)
    # ------------------------------------------------------------------
    saco_img = Image.open(os.path.join(ART_DIR, "prenda_saco_1795710671433.jpg"))
    sw, sh = saco_img.size
    saco_raw = extract_from_white(
        os.path.join(ART_DIR, "prenda_saco_1795710671433.jpg"),
        white_thresh=240,
        extra_seeds=[(int(sh * 0.55), int(sw * 0.50)), (int(sh * 0.40), int(sw * 0.50))],
    )
    saco_raw = crop_to_alpha(clean_open_jacket_interior(saco_raw, center_half_w_frac=0.105))
    garments_raw["saco"] = saco_raw
    # Tailored blazer: crisp structured shoulders completely cover inner tees, clean open front!
    saco_worn = fit_garment_piecewise(
        saco_raw,
        y_dest_top=216.0,
        y_dest_bot=686.0,
        width_profile_fn=lambda v: 358.0 + 12.0 * smoothstep(0.15, 0.55, v),
        neck_cut_y=222.0,
        neck_cut_rx=35.0,
        neck_cut_ry=24.0,
        shoulder_lift=14.0,
    )
    garments_worn["saco"] = saco_worn

    # ------------------------------------------------------------------
    # 7. JEAN NOVENTA (photographically crafted from real trousers + denim twill, wash & stitching)
    # ------------------------------------------------------------------
    denim_raw = synthesize_denim_from_recto(recto_raw)
    garments_raw["denim"] = denim_raw
    denim_worn = fit_garment_piecewise(
        denim_raw,
        y_dest_top=444.0,
        y_dest_bot=1132.0,
        width_profile_fn=lambda v: 226.0 + 22.0 * smoothstep(0.08, 0.35, v) - 8.0 * smoothstep(0.55, 0.95, v),
        inner_leg_close=20.0,
        inner_leg_start_v=0.22,
    )
    garments_worn["denim"] = denim_worn

    # ------------------------------------------------------------------
    # 8. VESTIDO CAMISERO (photographically crafted from real linen shirt + flowing linen skirt + belt)
    # ------------------------------------------------------------------
    camisero_raw = synthesize_camisero_from_lino(lino_raw)
    garments_raw["camisero"] = camisero_raw
    camisero_worn = fit_garment_piecewise(
        camisero_raw,
        y_dest_top=214.0,
        y_dest_bot=948.0,
        width_profile_fn=lambda v: 326.0 + 18.0 * smoothstep(0.12, 0.45, v) + 28.0 * smoothstep(0.50, 0.95, v),
        neck_cut_y=228.0,
        neck_cut_rx=34.0,
        neck_cut_ry=20.0,
        shoulder_lift=24.0,
    )
    garments_worn["camisero"] = camisero_worn

    # ------------------------------------------------------------------
    # 9. VESTIDO COLUMNA (photographically crafted from real knit bodice extended into sleek midi column)
    # ------------------------------------------------------------------
    columna_raw = synthesize_columna_from_ceniza(ceniza_raw)
    garments_raw["columna"] = columna_raw
    columna_worn = fit_garment_piecewise(
        columna_raw,
        y_dest_top=216.0,
        y_dest_bot=985.0,
        width_profile_fn=lambda v: 236.0 + 26.0 * smoothstep(0.24, 0.50, v) - 22.0 * smoothstep(0.65, 1.0, v),
        neck_cut_y=222.0,
        neck_cut_rx=35.0,
        neck_cut_ry=18.0,
        shoulder_lift=14.0,
    )
    garments_worn["columna"] = columna_worn

    # ------------------------------------------------------------------
    # 10. FALDA PLISADA (photographically crafted pleated midi skirt from real tailored wool texture)
    # ------------------------------------------------------------------
    plisada_raw = synthesize_plisada_from_fabric(saco_raw)
    garments_raw["plisada"] = plisada_raw
    # Fitted waist (188) swelling cleanly over hips (252 at v=0.28) to midi hem (302) -> zero hip skin peeking!
    plisada_worn = fit_garment_piecewise(
        plisada_raw,
        y_dest_top=444.0,
        y_dest_bot=935.0,
        width_profile_fn=lambda v: 188.0 + 68.0 * smoothstep(0.02, 0.30, v) + 46.0 * smoothstep(0.30, 0.98, v),
    )
    garments_worn["plisada"] = plisada_worn

    # ------------------------------------------------------------------
    # 11. ZAPATILLA LONA & 12. BORCEGUÍ CUERO (photorealistic studio footwear fitted to real mannequin feet)
    # ------------------------------------------------------------------
    lona_worn, lona_raw = synthesize_studio_sneakers(ceniza_raw)
    garments_worn["lona"] = lona_worn
    garments_raw["lona"] = lona_raw

    borcego_worn, borcego_raw = synthesize_studio_boots(pano_raw)
    garments_worn["borcego"] = borcego_worn
    garments_raw["borcego"] = borcego_raw

    return garments_worn, garments_raw


def synthesize_denim_from_recto(recto_raw: Image.Image) -> Image.Image:
    """Turn real studio tailored trousers into authentic 90s wide-leg stonewashed denim jeans."""
    arr = np.array(recto_raw, dtype=np.float32)
    H, W, _ = arr.shape
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    cx = W * 0.5
    v = yy / max(H - 1.0, 1.0)

    # Relaxed 90s leg expansion below upper thigh (keep waist fitted, widen legs gently)
    widen = 1.0 + 0.14 * smoothstep(0.28, 0.85, v)
    sx = cx + (xx - cx) / widen
    # Slight softening of tailored center crease + natural denim leg fullness
    warped = bilinear_sample(arr, sx, yy)
    rgb = warped[:, :, :3] / 255.0
    alpha = warped[:, :, 3] / 255.0

    # Real diagonal denim twill weave (45-degree micro-ridges) + subtle slub
    rng = np.random.default_rng(90)
    slub_v = rng.normal(0, 0.018, (H, 1)).astype(np.float32)
    slub_h = rng.normal(0, 0.012, (1, W)).astype(np.float32)
    twill = 0.032 * np.sin((xx + yy) * 1.45) + 0.015 * np.sin((xx - yy * 0.3) * 0.85) + slub_v + slub_h

    # Authentic stonewash fade along thighs & knees
    lx = (xx - W * 0.30) / (W * 0.14)
    rx = (xx - W * 0.70) / (W * 0.14)
    ty = (yy - H * 0.44) / (H * 0.24)
    wash = np.exp(-(lx * lx + ty * ty)) + np.exp(-(rx * rx + ty * ty))
    # Subtle whiskers near upper hips
    whisk = np.exp(-((yy - H * 0.21) / (H * 0.05)) ** 2) * (0.04 * np.sin(yy * 0.45) + 0.04) * (1.0 - np.abs(xx - cx) / (W * 0.5))

    lum = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]
    # Remove sharp dress-trouser press crease slightly via subtle local smoothing on lum
    lum_soft = blur_channel(lum, 2.2)
    lum_denim = lum * 0.55 + lum_soft * 0.45
    lum_denim = np.clip(lum_denim + twill + wash * 0.11 + whisk, 0.08, 0.96)

    # Base neutral-indigo denim tint (will be recolored cleanly to Indigo, Washed Black, Light Blue)
    base_col = np.array([0.46, 0.58, 0.72], dtype=np.float32)
    out_rgb = np.clip(base_col[None, None, :] * (lum_denim / 0.55)[..., None], 0.0, 1.0)

    # Add authentic denim details: top waist button, pocket curves, rivets, contrast double hem stitch
    im = Image.fromarray(np.dstack([out_rgb * 255.0, warped[:, :, 3]]).astype(np.uint8), mode="RGBA")
    draw = ImageDraw.Draw(im)
    # Waist metallic button
    bx, by = int(cx), int(H * 0.036)
    draw.ellipse([bx - 8, by - 8, bx + 8, by + 8], fill=(175, 148, 112, 255), outline=(92, 72, 48, 255), width=2)
    draw.ellipse([bx - 3, by - 3, bx + 3, by + 3], fill=(215, 192, 155, 255))
    # Curved front scoop pockets with rivets
    for side in (-1, 1):
        pts = []
        for t in np.linspace(0, 1, 16):
            px = cx + side * (W * (0.43 - 0.18 * (t ** 1.4)))
            py = H * (0.065 + 0.125 * (1.0 - (1.0 - t) ** 1.6))
            pts.append((px, py))
        draw.line(pts, fill=(178, 134, 78, 195), width=2)
        rx0, ry0 = int(pts[1][0]), int(pts[1][1])
        draw.ellipse([rx0 - 3, ry0 - 3, rx0 + 3, ry0 + 3], fill=(196, 155, 102, 235))
    # Subtle hem roping stitch near bottom
    hem_y = int(H * 0.968)
    for x in range(int(W * 0.04), int(W * 0.96), 8):
        if warped[hem_y, x, 3] > 180:
            draw.line([(x, hem_y), (x + 4, hem_y)], fill=(182, 140, 86, 175), width=2)

    return crop_to_alpha(im)


def synthesize_camisero_from_lino(lino_raw: Image.Image) -> Image.Image:
    """Extend the real slubbed linen shirt photograph seamlessly into a belted midi shirt-dress."""
    s_arr = np.array(lino_raw, dtype=np.float32)
    SH, SW, _ = s_arr.shape

    # New height: shirt bodice (0..0.60 of total) + flowing midi skirt (0.60..1.00)
    NH = int(SH * 1.56)
    NW = SW
    out = np.zeros((NH, NW, 4), dtype=np.float32)

    # 1. Copy upper shirt bodice & full sleeves cleanly down to waist/upper hip
    cut_y = int(SH * 0.72)
    out[:cut_y] = s_arr[:cut_y]

    # Measure torso left/right boundaries around waist (y = 0.68 * SH)
    row_mid = s_arr[int(SH * 0.68), :, 3] > 120
    # Find center torso segment (excluding sleeves on far left/right)
    cx = NW // 2
    l_torso = cx
    while l_torso > 0 and row_mid[l_torso]:
        l_torso -= 1
    r_torso = cx
    while r_torso < NW - 1 and row_mid[r_torso]:
        r_torso += 1
    torso_half_w = max((r_torso - l_torso) * 0.5, NW * 0.24)

    # Sample a clean central linen texture patch from lower shirt front (around y=0.52..0.82, avoiding pockets)
    tx0, tx1 = int(cx - torso_half_w * 0.65), int(cx + torso_half_w * 0.65)
    ty0, ty1 = int(SH * 0.54), int(SH * 0.86)
    tex_patch = s_arr[ty0:ty1, tx0:tx1, :3].copy()
    pt_h, pt_w, _ = tex_patch.shape

    # 2. Build lower A-line flowing linen midi skirt from y_waist=0.58*SH down to NH-16
    y_waist = int(SH * 0.58)
    y_hem = NH - 14
    skirt_h = y_hem - y_waist

    yy, xx = np.mgrid[y_waist:y_hem, 0:NW].astype(np.float32)
    t = (yy - y_waist) / max(skirt_h - 1.0, 1.0)  # 0 at waist -> 1 at hem

    # Graceful A-line flare: waist_hw -> hip coverage -> hem_hw
    half_w = torso_half_w * (1.02 + 0.44 * np.power(t, 0.72))
    # Subtle natural wavy hemline
    hem_wave = 6.0 * np.sin((xx - cx) / np.maximum(half_w, 1.0) * math.pi * 3.0) * smoothstep(0.85, 1.0, t)
    in_x = np.abs(xx - cx) - half_w
    skirt_a = (1.0 - smoothstep(-3.0, 2.5, in_x)) * (1.0 - smoothstep(y_hem - 6.0 + hem_wave, y_hem + hem_wave, yy))

    # Map texture smoothly with vertical stretch + subtle A-line fan
    u_norm = (xx - cx) / np.maximum(half_w, 1.0)  # -1..1
    tex_x = np.clip((u_norm * 0.5 + 0.5) * (pt_w - 1), 0, pt_w - 1)
    # Mirror-tile vertically so linen texture never shows a seam
    v_tile = (t * 2.1) % 2.0
    v_tile = np.where(v_tile > 1.0, 2.0 - v_tile, v_tile)
    tex_y = np.clip(v_tile * (pt_h - 1), 0, pt_h - 1)

    skirt_rgb = bilinear_sample(tex_patch, tex_x, tex_y)

    # Realistic soft vertical skirt folds (broad organic drapery waves)
    folds = (
        0.065 * np.sin(u_norm * math.pi * 4.5 + 0.4) * smoothstep(0.05, 0.75, t)
        + 0.045 * np.cos(u_norm * math.pi * 7.2 - 0.8) * smoothstep(0.15, 0.90, t)
        - 0.09 * (u_norm ** 2)  # cylindrical falloff at sides
    )
    # Directional studio key light from upper-left
    key = -0.05 * u_norm + 0.03 * (1.0 - t)
    # Subtle shadow right beneath waist belt
    belt_sh = -0.14 * np.exp(-((yy - (y_waist + 28.0)) / 24.0) ** 2)
    skirt_rgb = np.clip(skirt_rgb * (1.0 + folds + key + belt_sh)[..., None], 0, 255)

    # Center button placket continuing down the dress
    placket = np.abs(xx - cx) < 12.0
    placket_edge = (np.abs(xx - cx) >= 10.0) & (np.abs(xx - cx) <= 13.0)
    skirt_rgb[placket] *= 0.97
    skirt_rgb[placket_edge] *= 0.84

    # Blend skirt over upper shirt smoothly across waist zone (preserving sleeves!)
    blend_y = smoothstep(y_waist + 6.0, y_waist + 54.0, yy)
    # Only overwrite torso area, keep sleeves outside torso intact!
    out_slice = out[y_waist:y_hem]
    # Where skirt_a > 0, composite skirt over shirt torso
    sa = (skirt_a * blend_y)[..., None]
    # Below cut_y, skirt is full opacity
    sa_full = np.where(yy[..., None] > cut_y - 12, skirt_a[..., None], sa)
    oa = out_slice[:, :, 3:4] / 255.0
    new_a = sa_full + oa * (1.0 - sa_full)
    new_rgb = (skirt_rgb * sa_full + out_slice[:, :, :3] * oa * (1.0 - sa_full)) / np.maximum(new_a, 1e-5)
    out[y_waist:y_hem, :, :3] = np.clip(new_rgb, 0, 255)
    out[y_waist:y_hem, :, 3] = np.clip(new_a[:, :, 0] * 255.0, 0, 255)

    # Draw matching linen waist tie belt + continuing pearl buttons
    im = Image.fromarray(out.astype(np.uint8), mode="RGBA")
    draw = ImageDraw.Draw(im)

    # Self-fabric waist sash belt (matches linen tone)
    mean_col = np.median(tex_patch.reshape(-1, 3), axis=0)
    belt_hi = tuple(int(c) for c in np.clip(mean_col * 1.05, 0, 255))
    belt_lo = tuple(int(c) for c in np.clip(mean_col * 0.78, 0, 255))
    belt_mid = tuple(int(c) for c in np.clip(mean_col * 0.92, 0, 255))
    by0 = y_waist - 8
    by1 = y_waist + 28
    bx0 = int(cx - torso_half_w * 0.96)
    bx1 = int(cx + torso_half_w * 0.96)
    draw.rounded_rectangle([bx0, by0, bx1, by1], radius=8, fill=belt_mid + (255,), outline=belt_lo + (255,), width=2)
    draw.line([(bx0 + 6, by0 + 6), (bx1 - 6, by0 + 6)], fill=belt_hi + (210,), width=3)
    # Small soft knot & draped tie ends slightly off-center
    kx = int(cx + 28)
    ky = (by0 + by1) // 2
    draw.polygon([(kx - 6, ky + 4), (kx + 18, ky + 4), (kx + 28, ky + 145), (kx + 2, ky + 135)], fill=belt_mid + (245,), outline=belt_lo + (200,))
    draw.polygon([(kx - 16, ky + 4), (kx + 4, ky + 4), (kx - 10, ky + 112), (kx - 30, ky + 104)], fill=belt_hi + (245,), outline=belt_lo + (200,))
    draw.rounded_rectangle([kx - 18, ky - 14, kx + 18, ky + 16], radius=10, fill=belt_hi + (255,), outline=belt_lo + (255,), width=2)

    # Continuing buttons down the skirt placket
    for by in range(y_waist + 95, y_hem - 65, 115):
        draw.ellipse([cx - 6, by - 6, cx + 6, by + 6], fill=(235, 232, 224, 240), outline=(145, 142, 136, 220), width=2)
        draw.ellipse([cx - 2, by - 2, cx + 2, by + 2], fill=(165, 162, 155, 200))

    return crop_to_alpha(im)


def synthesize_columna_from_ceniza(ceniza_raw: Image.Image) -> Image.Image:
    """Create a sleek sleeveless minimalist midi column dress from the real matte knit t-shirt photograph."""
    s_arr = np.array(ceniza_raw, dtype=np.float32)
    SH, SW, _ = s_arr.shape

    # Crop central sleeveless torso region from ceniza (remove protruding short sleeves cleanly)
    # In raw_ceniza, torso width is ~54% of full sleeve-to-sleeve width
    cx = SW * 0.5
    NW = int(SW * 0.62)
    NH = int(SH * 1.92)
    ncx = NW * 0.5

    # Extract central knit patch (below neck rib, between armpits) for seamless vertical skirt continuation
    patch = s_arr[int(SH * 0.25):int(SH * 0.88), int(cx - SW * 0.22):int(cx + SW * 0.22), :3]
    pt_h, pt_w, _ = patch.shape

    # Sample upper bodice directly from ceniza centered in NW
    yy, xx = np.mgrid[0:NH, 0:NW].astype(np.float32)
    t = yy / max(NH - 1.0, 1.0)  # 0 at collar -> 1 at midi hem

    # Anatomical sleeveless column dress silhouette width profile
    # Shoulders (t=0.06): 0.62, Armhole scoop (t=0.14): 0.56, Bust (t=0.22): 0.68,
    # Waist (t=0.35): 0.62, Hips (t=0.52): 0.84, Tapered column hem (t=1.0): 0.72
    hw_norm = (
        0.31 * (1.0 - smoothstep(0.06, 0.22, t))
        + 0.34 * smoothstep(0.06, 0.22, t) * (1.0 - smoothstep(0.24, 0.36, t))
        + 0.31 * smoothstep(0.24, 0.36, t) * (1.0 - smoothstep(0.36, 0.52, t))
        + 0.42 * smoothstep(0.36, 0.52, t) * (1.0 - smoothstep(0.58, 1.0, t))
        + 0.36 * smoothstep(0.58, 1.0, t)
    )
    # Simplify smooth anatomical curve explicitly so there are zero bumps:
    # Control points (t, half_width_in_NW_frac)
    t_pts = np.array([0.00, 0.05, 0.12, 0.19, 0.32, 0.48, 0.68, 0.88, 1.00], dtype=np.float32)
    w_pts = np.array([0.22, 0.33, 0.30, 0.35, 0.32, 0.42, 0.40, 0.37, 0.36], dtype=np.float32)
    half_w = np.interp(t, t_pts, w_pts) * NW

    # Top neckline/shoulder slope
    u = np.abs(xx - ncx) / np.maximum(half_w, 1.0)
    shoulder_y = 0.015 * NH + 0.045 * NH * np.clip((u - 0.45) / 0.55, 0.0, 1.0)
    # Crew neck scoop
    neck_dip = 0.045 * NH * np.maximum(0.0, 1.0 - (np.abs(xx - ncx) / (NW * 0.15)) ** 2)
    top_edge = np.maximum(shoulder_y, neck_dip)

    mask_x = 1.0 - smoothstep(-3.0, 2.5, np.abs(xx - ncx) - half_w)
    mask_top = smoothstep(top_edge - 2.0, top_edge + 2.5, yy)
    mask_bot = 1.0 - smoothstep(NH - 10.0, NH - 4.0, yy)
    alpha = mask_x * mask_top * mask_bot

    # Upper bodice uses real ceniza photo directly (for real ribbed collar & chest folds!)
    bodice_sy = yy * (SH / (NH * 0.52))
    bodice_sx = (xx - ncx) + cx
    bodice_rgba = bilinear_sample(s_arr, bodice_sx, bodice_sy)

    # Lower column uses mirror-tiled real knit texture with rich natural vertical drape lighting
    u_signed = (xx - ncx) / np.maximum(half_w, 1.0)
    tx = np.clip((u_signed * 0.5 + 0.5) * (pt_w - 1), 0, pt_w - 1)
    vt = (t * 3.0) % 2.0
    vt = np.where(vt > 1.0, 2.0 - vt, vt)
    ty = np.clip(vt * (pt_h - 1), 0, pt_h - 1)
    lower_rgb = bilinear_sample(patch, tx, ty)

    # Blend bodice seamlessly into lower knit between t=0.28..0.44
    b_blend = smoothstep(0.26, 0.44, t)[..., None]
    rgb = bodice_rgba[:, :, :3] * (1.0 - b_blend) + lower_rgb * b_blend

    # Sculpt 3D studio cylinder shading + subtle waist/hip organic drape creases
    cyl = np.sqrt(np.maximum(0.18, 1.0 - 0.72 * (u_signed ** 2)))
    key = 0.88 + 0.18 * cyl - 0.07 * u_signed
    drape = (
        0.042 * np.sin(u_signed * math.pi * 3.0 + t * 2.4) * smoothstep(0.32, 0.95, t)
        + 0.028 * np.cos(u_signed * math.pi * 5.2 - t * 1.8) * smoothstep(0.45, 0.98, t)
    )
    # Subtle side-seam stitching & armhole piping shadow
    armhole_edge = smoothstep(0.84, 0.98, np.abs(u_signed)) * smoothstep(0.04, 0.10, t) * (1.0 - smoothstep(0.18, 0.24, t))
    rgb = np.clip(rgb * (key + drape - 0.08 * armhole_edge)[..., None], 0, 255)

    # Keep alpha also bounded by bodice_rgba alpha near top collar so collar curve is crisp from real photo
    col_zone = 1.0 - smoothstep(0.08, 0.14, t)
    alpha = alpha * (1.0 - col_zone) + np.minimum(alpha, bodice_rgba[:, :, 3] / 255.0) * col_zone

    out = np.dstack([rgb, alpha * 255.0]).astype(np.uint8)
    return crop_to_alpha(Image.fromarray(out, mode="RGBA"))


def synthesize_plisada_from_fabric(saco_raw: Image.Image) -> Image.Image:
    """Create a realistic architectural knife-pleated midi skirt from the real woven wool texture."""
    s_arr = np.array(saco_raw, dtype=np.float32)
    SH, SW, _ = s_arr.shape
    # Sample clean woven fabric swatch from blazer left panel
    patch = s_arr[int(SH * 0.45):int(SH * 0.80), int(SW * 0.24):int(SW * 0.40), :3]
    pt_h, pt_w, _ = patch.shape

    NW, NH = 560, 760
    ncx = NW * 0.5
    yy, xx = np.mgrid[0:NH, 0:NW].astype(np.float32)
    t = yy / max(NH - 1.0, 1.0)

    # Fitted high waist -> gently flared pleated midi silhouette
    half_w = NW * (0.31 + 0.16 * np.power(t, 0.88))
    u = (xx - ncx) / np.maximum(half_w, 1.0)

    # Knife pleats: 15 crisp radiating pleats fanning downward from waist
    n_pleats = 15.0
    phase = (u * 0.5 + 0.5) * n_pleats
    frac = phase - np.floor(phase)  # sawtooth 0..1 per pleat

    # Crisp asymmetrical knife-pleat shading (bright outer ridge, soft sloped face, deep inner trough AO)
    # Key light from upper-left
    pleat_face = 0.74 + 0.34 * smoothstep(0.0, 0.18, frac) * (1.0 - 0.42 * smoothstep(0.18, 0.92, frac))
    pleat_trough = 1.0 - 0.34 * np.exp(-((frac - 0.96) / 0.07) ** 2) - 0.22 * np.exp(-((frac - 0.02) / 0.05) ** 2)
    pleat_light = pleat_face * pleat_trough

    # Fitted smooth waistband at top (t = 0.0 .. 0.075)
    is_waist = 1.0 - smoothstep(0.068, 0.082, t)
    # Subtle scalloped zigzag hemline from accordion pleats
    hem_zig = 7.0 * np.abs(frac - 0.5) * smoothstep(0.85, 1.0, t)

    # Map real woven wool texture onto pleats (shifted per pleat for realistic continuous grain)
    tx = np.clip(((u * 0.5 + 0.5) * 3.0 % 1.0) * (pt_w - 1), 0, pt_w - 1)
    ty = np.clip(((t * 2.5) % 1.0) * (pt_h - 1), 0, pt_h - 1)
    tex_rgb = bilinear_sample(patch, tx, ty)
    tex_mean = np.median(patch.reshape(-1, 3), axis=0)
    tex_detail = tex_rgb / np.maximum(tex_mean[None, None, :], 20.0)

    # Overall cylindrical studio wrap lighting + subtle waist shadow
    cyl = 0.84 + 0.22 * np.sqrt(np.maximum(0.15, 1.0 - 0.72 * (u ** 2))) - 0.08 * u
    waist_sh = 1.0 - 0.16 * np.exp(-((t - 0.085) / 0.022) ** 2)
    band_light = 0.95 * cyl

    total_light = (pleat_light * cyl * waist_sh) * (1.0 - is_waist) + band_light * is_waist
    # Neutral mid-grey base so recolor_garment_photo maps cleanly to Carbón, Crema, Vino
    rgb = np.clip(145.0 * tex_detail * total_light[..., None], 0, 255)

    mask_x = 1.0 - smoothstep(-2.5, 2.0, np.abs(xx - ncx) - half_w)
    mask_top = smoothstep(4.0, 9.0, yy)
    mask_bot = 1.0 - smoothstep(NH - 14.0 - hem_zig, NH - 8.0 - hem_zig, yy)
    alpha = mask_x * mask_top * mask_bot

    out = np.dstack([rgb, alpha * 255.0]).astype(np.uint8)
    return crop_to_alpha(Image.fromarray(out, mode="RGBA"))


def _render_shoe_pair_canvas(kind: str, fabric_tex_im: Image.Image):
    """
    High-res supersampled photorealistic studio sneakers (`lona`) or leather boots (`borcego`)
    precisely fitted over the real mannequin's feet (left x=181..237, right x=283..339, y=1080..1195).
    Returns (canonical_520x1240_rgba, isolated_pair_rgba).
    """
    # Work at 2x resolution over foot bounding box (x=150..370, y=1010..1215) -> 440x410
    S = 2
    BX0, BY0 = 150, 1010
    BW, BH = 220 * S, 205 * S
    yy, xx = np.mgrid[0:BH, 0:BW].astype(np.float32)
    cx_w = BX0 + xx / S
    cy_w = BY0 + yy / S

    # Extract real micro-texture from fabric_tex_im
    f_arr = np.array(fabric_tex_im, dtype=np.float32)
    fh, fw, _ = f_arr.shape
    swatch = f_arr[int(fh * 0.35):int(fh * 0.65), int(fw * 0.38):int(fw * 0.62), :3]
    sw_lum = (0.3 * swatch[:, :, 0] + 0.59 * swatch[:, :, 1] + 0.11 * swatch[:, :, 2])
    sw_grain = (sw_lum / max(float(np.median(sw_lum)), 10.0)) - 1.0  # centered around 0
    gh, gw = sw_grain.shape
    grain = sw_grain[(yy.astype(np.int32) * 2) % gh, (xx.astype(np.int32) * 2) % gw]

    out_rgb = np.zeros((BH, BW, 3), dtype=np.float32)
    out_a = np.zeros((BH, BW), dtype=np.float32)

    # Render left (-1) and right (+1) shoes aligned exactly to mannequin ankles & toes
    # Mannequin ankles: left center=218 (w=36), right center=302 (w=36), y=1080
    # Mannequin toes:   left center=208 (w=58), right center=312 (w=58), y=1192
    for side in (-1, 1):
        ankle_x = 260.0 + side * 42.0
        toe_x = 260.0 + side * 52.0

        if kind == "lona":
            # Minimalist low-top canvas/leather court sneaker
            # Collar wraps smoothly below ankle (y=1100..1202)
            t = np.clip((cy_w - 1100.0) / 98.0, 0.0, 1.0)
            mid_x = ankle_x + (toe_x - ankle_x) * np.power(t, 1.10)
            # Width widens naturally from ankle collar (25px) to forefoot/toebox (39px) -> covers 100% of toes!
            hw = 25.0 + 14.5 * smoothstep(0.12, 0.72, t) - 1.5 * smoothstep(0.90, 1.0, t)
            # Rounded front toe dome at bottom (y=1198)
            dx = (cx_w - mid_x) / hw
            dy_toe = np.maximum(0.0, (cy_w - 1174.0) / 28.0)
            # Collar scoop at top (dip in center for tongue/ankle)
            collar_y = 1100.0 + 13.0 * np.exp(-((cx_w - ankle_x) / 14.0) ** 2)

            d_outer = np.sqrt(dx * dx + dy_toe * dy_toe) - 1.0
            shoe_mask = (1.0 - smoothstep(-0.04, 0.04, d_outer)) * smoothstep(collar_y - 2.0, collar_y + 2.0, cy_w)

            # 3D domed heightfield for studio PBR shading
            z = np.sqrt(np.maximum(0.0, 1.0 - np.clip(dx * dx * 0.88 + dy_toe * dy_toe * 0.85, 0.0, 0.99)))
            # Subtle vamp ridge down center
            z += 0.14 * np.exp(-(dx / 0.45) ** 2) * smoothstep(0.15, 0.65, t) * (1.0 - smoothstep(0.75, 0.95, t))
            z = blur_channel(z, 2.0)
            gy, gx = np.gradient(z)
            nx, ny, nz = -gx * 9.0, -gy * 9.0, np.ones_like(z)
            nlen = np.sqrt(nx * nx + ny * ny + nz * nz)
            nx, ny, nz = nx / nlen, ny / nlen, nz / nlen

            # Key light upper-left + soft studio fill + rim
            ndotl = np.clip(nx * (-0.42) + ny * (-0.52) + nz * 0.74, 0.0, 1.0)
            spec = np.power(np.clip(nx * (-0.22) + ny * (-0.30) + nz * 0.93, 0.0, 1.0), 18.0) * 0.18
            shade = 0.42 + 0.62 * ndotl + spec + grain * 0.25

            # Off-white vulcanized rubber foxing sole at bottom (y > 1177) + toe bumper
            sole_y = 1177.0 + 3.5 * (1.0 - dx * dx)
            is_sole = smoothstep(sole_y - 1.5, sole_y + 1.5, cy_w)
            sole_groove = 1.0 - 0.18 * np.exp(-((cy_w - (sole_y + 2.0)) / 1.4) ** 2)
            sole_rgb = np.array([236, 232, 224], dtype=np.float32) * (0.55 + 0.48 * ndotl)[..., None] * sole_groove[..., None]

            # Upper canvas base (neutral bone-grey, recolored cleanly by recolor_garment_photo)
            upper_rgb = np.array([175, 173, 168], dtype=np.float32) * shade[..., None]

            # Inner dark lining at top collar opening
            inner_collar = smoothstep(collar_y + 8.0, collar_y + 1.0, cy_w) * (np.abs(dx) < 0.72)
            upper_rgb = upper_rgb * (1.0 - 0.55 * inner_collar[..., None])

            # Criss-cross laces + metal eyelets along vamp (y=1116..1158)
            lace_mask = np.zeros_like(shoe_mask)
            for ly in [1120.0, 1131.0, 1142.0, 1153.0]:
                # Horizontal/crossed lace bar
                bar = np.exp(-((cy_w - ly) / 2.2) ** 2) * (np.abs(cx_w - (ankle_x + (toe_x - ankle_x) * ((ly - 1104) / 92))) < 11.5)
                lace_mask = np.maximum(lace_mask, bar)
            # Subtle tongue shadow behind laces
            tongue_sh = np.exp(-((cx_w - mid_x) / 12.0) ** 2) * smoothstep(1108, 1116, cy_w) * (1.0 - smoothstep(1156, 1164, cy_w))
            upper_rgb *= (1.0 - 0.22 * tongue_sh[..., None])
            # Laces slightly lighter than upper (stitched tone-on-tone)
            upper_rgb = upper_rgb * (1.0 - 0.75 * lace_mask[..., None]) + (upper_rgb * 1.24 + 24.0) * (0.75 * lace_mask[..., None])

            shoe_rgb = upper_rgb * (1.0 - is_sole[..., None]) + sole_rgb * is_sole[..., None]

        else:
            # Structured full-grain leather ankle boot / combat borceguí (y=1036..1203)
            t = np.clip((cy_w - 1036.0) / 165.0, 0.0, 1.0)
            mid_x = ankle_x + (toe_x - ankle_x) * smoothstep(0.32, 0.95, t)
            # Snug ankle shaft (26px) widening into structured leather vamp/toebox (40px) -> covers 100% of toes!
            hw = 26.0 + 14.0 * smoothstep(0.38, 0.82, t) - 1.5 * smoothstep(0.92, 1.0, t)
            dx = (cx_w - mid_x) / hw
            dy_toe = np.maximum(0.0, (cy_w - 1174.0) / 29.0)
            d_outer = np.sqrt(dx * dx + dy_toe * dy_toe) - 1.0
            # Slight boot collar contour
            collar_y = 1036.0 + 4.0 * np.cos(dx * math.pi)
            shoe_mask = (1.0 - smoothstep(-0.04, 0.04, d_outer)) * smoothstep(collar_y - 2.0, collar_y + 2.0, cy_w)

            # Smooth leather 3D volume + authentic horizontal ankle flex creases
            z = np.sqrt(np.maximum(0.0, 1.0 - np.clip(dx * dx * 0.85 + dy_toe * dy_toe * 0.82, 0.0, 0.99)))
            # Subtle ankle bend creases around y=1118..1142
            creases = 0.045 * np.sin((cy_w - 1120.0) * 0.45) * np.exp(-((cy_w - 1126.0) / 18.0) ** 2) * (1.0 - 0.6 * dx * dx)
            z = blur_channel(np.clip(z + creases, 0, 1.2), 2.2)
            gy, gx = np.gradient(z)
            nx, ny, nz = -gx * 10.0, -gy * 10.0, np.ones_like(z)
            nlen = np.sqrt(nx * nx + ny * ny + nz * nz)
            nx, ny, nz = nx / nlen, ny / nlen, nz / nlen

            ndotl = np.clip(nx * (-0.42) + ny * (-0.50) + nz * 0.76, 0.0, 1.0)
            # Leather has a distinct polished studio specular highlight on the toe cap and shaft!
            spec = np.power(np.clip(nx * (-0.26) + ny * (-0.36) + nz * 0.89, 0.0, 1.0), 26.0) * 0.48
            rim = np.power(1.0 - nz, 2.2) * 0.22
            shade = 0.34 + 0.66 * ndotl + spec + rim + grain * 0.14

            # Chunky lugged outsole + stitched welt (y > 1178)
            sole_y = 1178.0 + 3.0 * (1.0 - dx * dx)
            is_sole = smoothstep(sole_y - 1.5, sole_y + 1.5, cy_w)
            lug = 0.75 + 0.25 * np.sin((cx_w - mid_x) * 0.95)
            sole_rgb = np.array([34, 34, 38], dtype=np.float32) * (0.65 + 0.45 * ndotl * lug)[..., None]

            upper_rgb = np.array([150, 142, 136], dtype=np.float32) * shade[..., None]

            # Stitched welt line
            welt = np.exp(-((cy_w - sole_y) / 1.6) ** 2) * (np.abs(dx) < 0.96)
            upper_rgb = upper_rgb * (1.0 - 0.45 * welt[..., None]) + np.array([185, 148, 102], dtype=np.float32) * (0.45 * welt[..., None])

            # Boot laces & eyelets down front shaft (y=1052..1136)
            lace_mask = np.zeros_like(shoe_mask)
            for ly in range(1054, 1138, 13):
                bar = np.exp(-((cy_w - ly) / 1.9) ** 2) * (np.abs(cx_w - mid_x) < 9.5)
                lace_mask = np.maximum(lace_mask, bar)
                # Metal eyelet dots
                for es in (-1, 1):
                    ex = mid_x + es * 10.5
                    dot = np.exp(-(((cx_w - ex) ** 2 + (cy_w - ly) ** 2) / 3.2))
                    upper_rgb = upper_rgb * (1.0 - 0.6 * dot[..., None]) + np.array([195, 192, 188], dtype=np.float32) * (0.6 * dot[..., None])

            upper_rgb = upper_rgb * (1.0 - 0.55 * lace_mask[..., None]) + (upper_rgb * 0.65 + 18.0) * (0.55 * lace_mask[..., None])

            shoe_rgb = upper_rgb * (1.0 - is_sole[..., None]) + sole_rgb * is_sole[..., None]

        # Composite shoe into pair buffer
        m = shoe_mask
        out_rgb = out_rgb * (1.0 - m[..., None]) + np.clip(shoe_rgb, 0, 255) * m[..., None]
        out_a = np.maximum(out_a, m)

    # Downsample 2x -> 1x with Lanczos for razor-sharp anti-aliasing
    pair_hi = Image.fromarray(np.dstack([np.clip(out_rgb, 0, 255), np.clip(out_a * 255.0, 0, 255)]).astype(np.uint8), mode="RGBA")
    pair_lo = pair_hi.resize((BW // S, BH // S), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    canvas.paste(pair_lo, (BX0, BY0))
    return canvas, crop_to_alpha(pair_hi, pad=12)


def synthesize_studio_sneakers(ceniza_raw: Image.Image):
    return _render_shoe_pair_canvas("lona", ceniza_raw)


def synthesize_studio_boots(pano_raw: Image.Image):
    return _render_shoe_pair_canvas("borcego", pano_raw)


def add_subtle_contact_shadow(garment_rgba: Image.Image, man_alpha: np.ndarray) -> Image.Image:
    """Add soft drop shadow under garment hems/edges where the garment overlaps the mannequin."""
    g_arr = np.array(garment_rgba, dtype=np.float32)
    ga = g_arr[:, :, 3] / 255.0
    # Shift garment alpha slightly down-right by (2, 4) px and blur to create realistic cloth contact shadow
    sh = np.zeros_like(ga)
    sh[4:, 2:] = ga[:-4, :-2]
    sh = blur_channel(sh, 3.2)
    # Shadow only appears on mannequin skin/body OUTSIDE the garment itself
    sh_vis = sh * (1.0 - ga) * man_alpha * 0.36
    out_a = ga + sh_vis * (1.0 - ga)
    out_rgb = (g_arr[:, :, :3] * ga[..., None] + 10.0 * sh_vis[..., None] * (1.0 - ga[..., None])) / np.maximum(out_a[..., None], 1e-5)
    return Image.fromarray(
        np.dstack([np.clip(out_rgb, 0, 255), np.clip(out_a * 255.0, 0, 255)]).astype(np.uint8),
        mode="RGBA",
    )


def save_isolated_suelta(raw_rgba: Image.Image, target_hex: str, out_path: str, is_sneaker=False):
    """Save clean 512x640 studio isolated garment photo (for catalog/RefImage)."""
    recolored = recolor_garment_photo(
        raw_rgba,
        target_hex,
        preserve_white_thresh=0.86 if is_sneaker else None,
    )
    W, H = 512, 640
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    pad = 44
    scale = min((W - 2 * pad) / recolored.width, (H - 2 * pad) / recolored.height)
    nw = max(1, int(round(recolored.width * scale)))
    nh = max(1, int(round(recolored.height * scale)))
    resized = recolored.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas.paste(resized, ((W - nw) // 2, (H - nh) // 2), resized)
    canvas.save(out_path, "WEBP", quality=86, method=5)


def generate_drape_animation(slug: str, worn_rgba: Image.Image, out_path: str):
    """Generate smooth 10-frame animated WebP cloth-settle drape (0.5 s) using real garment photo."""
    frames = []
    # Downscale slightly to 260x620 for fast animated WebP playback & compact size
    base = worn_rgba.resize((260, 620), Image.Resampling.LANCZOS)
    arr = np.array(base, dtype=np.float32)
    H, W, _ = arr.shape
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)

    for i in range(10):
        t = i / 9.0
        # Damped cloth settle: gentle downward drop + subtle lateral breathe
        damp = math.exp(-3.6 * t) * math.cos(t * math.pi * 2.5)
        dy = -10.0 * (1.0 - t) ** 2 + 2.5 * damp
        sx_scale = 1.0 + 0.035 * damp
        sx = W * 0.5 + (xx - W * 0.5) / sx_scale
        sy = yy - dy
        fr = bilinear_sample(arr, sx, sy)
        # Fade in softly on first 2 frames
        alpha_mul = min(1.0, (i + 1) / 2.2)
        fr[:, :, 3] *= alpha_mul
        frames.append(Image.fromarray(np.clip(fr, 0, 255).astype(np.uint8), mode="RGBA"))

    frames[0].save(
        out_path,
        save_all=True,
        append_images=frames[1:],
        duration=50,
        loop=1,
        format="WEBP",
        quality=80,
        method=4,
    )


def build_contact_sheet(man_medio: Image.Image, worn_c0_map: dict):
    """Build 4x3 visual verification contact sheet over the real studio backdrop."""
    bg = Image.open(os.path.join(ASSETS, "escena", "fondo-probador@3x.webp")).convert("RGBA")
    cw, ch = 320, 680
    cols, rows = 4, 3
    sheet = Image.new("RGB", (cols * cw, rows * ch), (11, 11, 12))
    draw = ImageDraw.Draw(sheet)

    bg_cell = bg.resize((cw, ch), Image.Resampling.LANCZOS)
    man_cell = man_medio.resize((int(520 * 0.50), int(1240 * 0.50)), Image.Resampling.LANCZOS)
    mx = (cw - man_cell.width) // 2
    my = 22

    # Base neutral garments so tops have neutral pants and bottoms have neutral tee
    ceniza_base = worn_c0_map["ceniza"].resize(man_cell.size, Image.Resampling.LANCZOS)
    recto_base = worn_c0_map["recto"].resize(man_cell.size, Image.Resampling.LANCZOS)

    for idx, prod in enumerate(PRODUCTOS):
        r, c = divmod(idx, cols)
        x0, y0 = c * cw, r * ch
        cell = bg_cell.copy()
        cell.alpha_composite(man_cell, (mx, my))

        slug = prod["slug"]
        ranura = prod["ranura"]
        g_cell = worn_c0_map[slug].resize(man_cell.size, Image.Resampling.LANCZOS)

        if ranura == "top":
            cell.alpha_composite(recto_base, (mx, my))
            cell.alpha_composite(g_cell, (mx, my))
        elif ranura == "bottom":
            cell.alpha_composite(g_cell, (mx, my))
            cell.alpha_composite(ceniza_base, (mx, my))
        elif ranura == "outer":
            cell.alpha_composite(recto_base, (mx, my))
            cell.alpha_composite(ceniza_base, (mx, my))
            cell.alpha_composite(g_cell, (mx, my))
        elif ranura == "entero":
            cell.alpha_composite(g_cell, (mx, my))
        elif ranura == "pies":
            cell.alpha_composite(recto_base, (mx, my))
            cell.alpha_composite(ceniza_base, (mx, my))
            cell.alpha_composite(g_cell, (mx, my))

        sheet.paste(cell.convert("RGB"), (x0, y0))
        draw.rectangle([x0, y0 + ch - 34, x0 + cw, y0 + ch], fill=(11, 11, 12))
        draw.text((x0 + 12, y0 + ch - 24), f"{idx+1:02d} {prod['nombre']} ({prod['colores'][0][0]})", fill=(237, 231, 223))

    out_path = os.path.join(ASSETS, "figura", "hoja-contacto.webp")
    sheet.save(out_path, "WEBP", quality=88, method=5)
    print(f"✓ Hoja de contacto generada: {out_path}")


def main():
    print("=== Generando assets fotográficos reales de estudio para Silueta ===")
    build_studio_backdrop()
    man_medio, man_alpha = build_base_mannequin_and_tones()
    garments_worn, garments_raw = build_base_garments(man_alpha)

    puestas_dir = os.path.join(ASSETS, "prendas", "puestas")
    sueltas_dir = os.path.join(ASSETS, "prendas", "sueltas")
    caida_dir = os.path.join(ASSETS, "caida")
    os.makedirs(puestas_dir, exist_ok=True)
    os.makedirs(sueltas_dir, exist_ok=True)
    os.makedirs(caida_dir, exist_ok=True)

    worn_c0_map = {}

    for prod in PRODUCTOS:
        slug = prod["slug"]
        base_worn = garments_worn[slug]
        base_raw = garments_raw[slug]
        is_sneaker = (slug == "lona")

        for ci, (cname, chex) in enumerate(prod["colores"]):
            # 1. Recolor canonical worn garment photograph
            recolored_worn = recolor_garment_photo(
                base_worn,
                chex,
                preserve_white_thresh=0.86 if is_sneaker else None,
            )
            recolored_worn = add_subtle_contact_shadow(recolored_worn, man_alpha)

            if ci == 0:
                worn_c0_map[slug] = recolored_worn

            # 2. Save across all 4 complexions
            for comp, scale_x in COMPLEXIONES.items():
                comp_im = warp_complexion(recolored_worn, scale_x)
                comp_im.save(
                    os.path.join(puestas_dir, f"{slug}_c{ci}_{comp}.webp"),
                    "WEBP",
                    quality=86,
                    method=5,
                )

            # 3. Save clean isolated studio garment (`sueltas`)
            save_isolated_suelta(
                base_raw,
                chex,
                os.path.join(sueltas_dir, f"{slug}_c{ci}.webp"),
                is_sneaker=is_sneaker,
            )

        # 4. Generate 0.5s animated cloth-settle WebP for color 0
        generate_drape_animation(slug, worn_c0_map[slug], os.path.join(caida_dir, f"caida_{slug}.webp"))
        print(f"  ✓ {prod['nombre']} ({slug}): 12 capas puestas + 3 sueltas + caída")

    build_contact_sheet(man_medio, worn_c0_map)
    print("=== Pipeline fotográfico completado ===")


if __name__ == "__main__":
    main()
