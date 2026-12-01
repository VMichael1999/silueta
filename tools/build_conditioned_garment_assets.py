#!/usr/bin/env python3
"""
Extractor diferencial fotográfico de estudio para Silueta (Opción A — Condicionado sobre el maniquí real).

Toma el maniquí maestro (`assets/raw/maniqui_ref_black.jpg`) y las 12 fotografías reales
de cada prenda vestida directamente SOBRE ese mismo maniquí (`assets/raw/fitted_<slug>.*`),
realiza:
  1. Registro geométrico automático (escala + traslación sub-píxel usando regiones ancla sin ropa).
  2. Extracción diferencial perceptual en espacio CIELAB (ΔE + máscara sobre fondo negro + protección anatómica).
  3. Mapeo canónico exacto 1:1 al lienzo 520×1240 (2x de viewBox 260×620) compartido con los 16 maniquíes.
  4. Recoloración fotográfica preservando 100% de textura, pliegues, costuras e iluminación de estudio.
  5. Exportación completa: 144 capas puestas (12×3×4), 36 sueltas, 12 caídas animadas,
     `hoja-contacto.webp` y `hoja-combinaciones.webp`.
"""

import collections
import glob
import math
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = "/Users/entelgy/Documents/silueta"
ASSETS = os.path.join(ROOT, "assets")
RAW_DIR = os.path.join(ASSETS, "raw")
REF_PATH = os.path.join(RAW_DIR, "maniqui_ref_black.jpg")

CW, CH = 520, 1240  # Canonical 2x of viewBox 260x620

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

# Vertical anatomical protection ranges on canonical 520x1240 canvas (y_min, y_max)
# Ref mannequin: Head 48..178, Neck 178..232, Shoulders 232..285, Waist 449, Hips 611,
# Crotch 647, Knees 882, Ankles 1080, Soles 1192
SLOT_Y_BOUNDS = {
    "ceniza":   (208, 665),
    "lino":     (198, 685),
    "felpa":    (158, 685),
    "recto":    (415, 1175),
    "denim":    (415, 1175),
    "plisada":  (415, 1020),
    "pano":     (195, 1060),
    "saco":     (195, 760),
    "columna":  (205, 1080),
    "camisero": (195, 1080),
    "lona":     (1065, 1218),
    "borcego":  (985, 1218),
}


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
    im = Image.fromarray(np.clip(arr * 255.0, 0, 255).astype(np.uint8))
    im = im.filter(ImageFilter.GaussianBlur(radius=radius))
    return np.array(im, dtype=np.float32) / 255.0


def rgb01_to_lab(rgb: np.ndarray) -> np.ndarray:
    """Fast vectorized sRGB [0..1] -> CIELAB conversion."""
    lin = np.where(rgb > 0.04045, np.power((rgb + 0.055) / 1.055, 2.4), rgb / 12.92)
    r, g, b = lin[:, :, 0], lin[:, :, 1], lin[:, :, 2]
    X = (0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / 0.95047
    Y = (0.2126729 * r + 0.7151522 * g + 0.0721750 * b) / 1.00000
    Z = (0.0193339 * r + 0.1191920 * g + 0.9503041 * b) / 1.08883

    eps = 0.008856
    kappa = 903.3
    fx = np.where(X > eps, np.cbrt(np.maximum(X, 1e-8)), (kappa * X + 16.0) / 116.0)
    fy = np.where(Y > eps, np.cbrt(np.maximum(Y, 1e-8)), (kappa * Y + 16.0) / 116.0)
    fz = np.where(Z > eps, np.cbrt(np.maximum(Z, 1e-8)), (kappa * Z + 16.0) / 116.0)

    L = 116.0 * fy - 16.0
    a = 500.0 * (fx - fy)
    b_ch = 200.0 * (fy - fz)
    return np.dstack([L, a, b_ch]).astype(np.float32)


def bilinear_sample(arr: np.ndarray, sx: np.ndarray, sy: np.ndarray) -> np.ndarray:
    H, W = arr.shape[:2]
    is_2d = (arr.ndim == 2)
    valid = (sx >= 0) & (sx <= W - 1) & (sy >= 0) & (sy <= H - 1)
    sx_c = np.clip(sx, 0, W - 1.001)
    sy_c = np.clip(sy, 0, H - 1.001)
    x0 = np.floor(sx_c).astype(np.int32)
    y0 = np.floor(sy_c).astype(np.int32)
    x1 = np.minimum(x0 + 1, W - 1)
    y1 = np.minimum(y0 + 1, H - 1)
    fx = sx_c - x0
    fy = sy_c - y0
    if not is_2d:
        fx = fx[..., None]
        fy = fy[..., None]
    out = (
        arr[y0, x0] * (1 - fx) * (1 - fy)
        + arr[y0, x1] * fx * (1 - fy)
        + arr[y1, x0] * (1 - fx) * fy
        + arr[y1, x1] * fx * fy
    )
    if is_2d:
        return np.where(valid, out, 0.0)
    return np.where(valid[..., None], out, 0.0)


def compute_canonical_mapping(ref_rgb: np.ndarray):
    """Compute the exact bbox mapping from maniqui_ref_black.jpg onto canonical 520x1240."""
    fg = ref_rgb.max(axis=2) > 16
    ys, xs = np.where(fg)
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    crop_w = x1 - x0
    crop_h = y1 - y0
    target_h = 1144
    scale = target_h / crop_h
    target_w = int(round(crop_w * scale))
    px = (CW - target_w) // 2
    py = 48
    return (x0, y0, x1, y1, target_w, target_h, px, py)


def map_to_canonical(im: Image.Image, mapping) -> Image.Image:
    x0, y0, x1, y1, tw, th, px, py = mapping
    cropped = im.crop((x0, y0, x1, y1)).resize((tw, th), Image.Resampling.LANCZOS)
    canvas = Image.new(im.mode, (CW, CH), (0, 0, 0, 0) if im.mode == "RGBA" else (0, 0, 0))
    canvas.paste(cropped, (px, py))
    return canvas


def align_fitted_to_ref(ref_rgb: np.ndarray, fit_im: Image.Image, ranura: str) -> np.ndarray:
    """
    Auto-register a generated fitted image onto ref_rgb (768x1376) using unclothed anchor zones
    (head + ankles/feet for tops/outer/entero; head + upper shoulders for bottoms/pies).
    Corrects any 1-15px translation or 0.94..1.06 scale drift from image generation!
    """
    H, W, _ = ref_rgb.shape
    fit_resized = fit_im.convert("RGB").resize((W, H), Image.Resampling.LANCZOS)
    fit_rgb = np.array(fit_resized, dtype=np.float32)

    # Downsample 4x for fast coarse-to-fine similarity search
    S = 4
    r_lum = (0.3 * ref_rgb[:, :, 0] + 0.59 * ref_rgb[:, :, 1] + 0.11 * ref_rgb[:, :, 2])[::S, ::S]
    f_lum = (0.3 * fit_rgb[:, :, 0] + 0.59 * fit_rgb[:, :, 1] + 0.11 * fit_rgb[:, :, 2])[::S, ::S]
    h4, w4 = r_lum.shape

    # Anchor mask: regions guaranteed to stay unclothed for this slot
    anchor = np.zeros((h4, w4), dtype=bool)
    # Head (y = 0.03..0.16 of H) is ALWAYS unclothed!
    anchor[int(h4 * 0.03):int(h4 * 0.155), int(w4 * 0.32):int(w4 * 0.68)] = True
    if ranura in ("top", "outer", "entero"):
        # Feet/lower shins (y = 0.84..0.98) are unclothed!
        anchor[int(h4 * 0.84):int(h4 * 0.98), int(w4 * 0.30):int(w4 * 0.70)] = True
    else:
        # Upper shoulders/chest (y = 0.18..0.34) are unclothed for bottoms & footwear!
        anchor[int(h4 * 0.18):int(h4 * 0.34), int(w4 * 0.24):int(w4 * 0.76)] = True

    yy4, xx4 = np.mgrid[0:h4, 0:w4].astype(np.float32)
    cy4, cx4 = h4 * 0.5, w4 * 0.5
    r_vec = r_lum[anchor]
    r_norm = np.linalg.norm(r_vec - r_vec.mean()) + 1e-6

    best_score = -1e9
    best_params = (1.0, 0.0, 0.0)  # (scale, dx_px, dy_px)

    # Coarse search: scale in [0.95..1.05], dx in [-16..16], dy in [-16..16]
    for sc in np.linspace(0.95, 1.05, 11):
        for dy in range(-4, 5):
            for dx in range(-4, 5):
                sx = cx4 + (xx4 - cx4 - dx) / sc
                sy = cy4 + (yy4 - cy4 - dy) / sc
                sampled = bilinear_sample(f_lum, sx, sy)
                f_vec = sampled[anchor]
                # Normalized correlation + L1 penalty
                num = float(np.dot(r_vec - r_vec.mean(), f_vec - f_vec.mean()))
                den = r_norm * (float(np.linalg.norm(f_vec - f_vec.mean())) + 1e-6)
                corr = num / den - 0.002 * float(np.mean(np.abs(r_vec - f_vec)))
                if corr > best_score:
                    best_score = corr
                    best_params = (float(sc), float(dx * S), float(dy * S))

    # Fine search around best_params at 2x resolution
    S2 = 2
    r_lum2 = (0.3 * ref_rgb[:, :, 0] + 0.59 * ref_rgb[:, :, 1] + 0.11 * ref_rgb[:, :, 2])[::S2, ::S2]
    f_lum2 = (0.3 * fit_rgb[:, :, 0] + 0.59 * fit_rgb[:, :, 1] + 0.11 * fit_rgb[:, :, 2])[::S2, ::S2]
    h2, w2 = r_lum2.shape
    anchor2 = np.zeros((h2, w2), dtype=bool)
    anchor2[int(h2 * 0.03):int(h2 * 0.155), int(w2 * 0.32):int(w2 * 0.68)] = True
    if ranura in ("top", "outer", "entero"):
        anchor2[int(h2 * 0.84):int(h2 * 0.98), int(w2 * 0.30):int(w2 * 0.70)] = True
    else:
        anchor2[int(h2 * 0.18):int(h2 * 0.34), int(w2 * 0.24):int(w2 * 0.76)] = True

    yy2, xx2 = np.mgrid[0:h2, 0:w2].astype(np.float32)
    cy2, cx2 = h2 * 0.5, w2 * 0.5
    r_vec2 = r_lum2[anchor2]
    r_norm2 = np.linalg.norm(r_vec2 - r_vec2.mean()) + 1e-6

    sc0, dx0, dy0 = best_params
    best_score2 = -1e9
    for sc in np.linspace(sc0 - 0.015, sc0 + 0.015, 7):
        for dy in np.linspace(dy0 / S2 - 2.0, dy0 / S2 + 2.0, 9):
            for dx in np.linspace(dx0 / S2 - 2.0, dx0 / S2 + 2.0, 9):
                sx = cx2 + (xx2 - cx2 - dx) / sc
                sy = cy2 + (yy2 - cy2 - dy) / sc
                sampled = bilinear_sample(f_lum2, sx, sy)
                f_vec2 = sampled[anchor2]
                num = float(np.dot(r_vec2 - r_vec2.mean(), f_vec2 - f_vec2.mean()))
                den = r_norm2 * (float(np.linalg.norm(f_vec2 - f_vec2.mean())) + 1e-6)
                corr = num / den - 0.002 * float(np.mean(np.abs(r_vec2 - f_vec2)))
                if corr > best_score2:
                    best_score2 = corr
                    best_params = (float(sc), float(dx * S2), float(dy * S2))

    sc, dx_px, dy_px = best_params
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    sx = W * 0.5 + (xx - W * 0.5 - dx_px) / sc
    sy = H * 0.5 + (yy - H * 0.5 - dy_px) / sc
    aligned = bilinear_sample(fit_rgb, sx, sy)
    print(f"    [registro] scale={sc:.4f}, dx={dx_px:+.1f}px, dy={dy_px:+.1f}px, score={best_score2:.4f}")
    return aligned


def keep_largest_components(mask_bool: np.ndarray, max_components: int = 1, min_area: int = 350) -> np.ndarray:
    """Keep the top-K largest 4-connected foreground components to remove isolated noise specks."""
    H, W = mask_bool.shape
    labels = np.zeros((H, W), dtype=np.int32)
    comps = []
    cur = 0
    for y in range(H):
        row = mask_bool[y]
        if not np.any(row):
            continue
        for x in range(W):
            if row[x] and labels[y, x] == 0:
                cur += 1
                q = collections.deque([(y, x)])
                labels[y, x] = cur
                area = 0
                while q:
                    cy, cx = q.popleft()
                    area += 1
                    if cy > 0 and mask_bool[cy - 1, cx] and labels[cy - 1, cx] == 0:
                        labels[cy - 1, cx] = cur
                        q.append((cy - 1, cx))
                    if cy + 1 < H and mask_bool[cy + 1, cx] and labels[cy + 1, cx] == 0:
                        labels[cy + 1, cx] = cur
                        q.append((cy + 1, cx))
                    if cx > 0 and mask_bool[cy, cx - 1] and labels[cy, cx - 1] == 0:
                        labels[cy, cx - 1] = cur
                        q.append((cy, cx - 1))
                    if cx + 1 < W and mask_bool[cy, cx + 1] and labels[cy, cx + 1] == 0:
                        labels[cy, cx + 1] = cur
                        q.append((cy, cx + 1))
                if area >= min_area:
                    comps.append((area, cur))
    comps.sort(reverse=True)
    keep_ids = {cid for _, cid in comps[:max_components]}
    if not keep_ids:
        return mask_bool
    out = np.isin(labels, list(keep_ids))
    return out


def fill_small_holes(mask_bool: np.ndarray) -> np.ndarray:
    """Fill interior holes inside a solid garment mask (except open-front gaps connected to background)."""
    H, W = mask_bool.shape
    inv = ~mask_bool
    visited = np.zeros((H, W), dtype=bool)
    q = collections.deque()
    for x in range(W):
        if inv[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if inv[H - 1, x]:
            visited[H - 1, x] = True
            q.append((H - 1, x))
    for y in range(H):
        if inv[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if inv[y, W - 1]:
            visited[y, W - 1] = True
            q.append((y, W - 1))
    while q:
        y, x = q.popleft()
        for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= ny < H and 0 <= nx < W and inv[ny, nx] and not visited[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))
    return ~visited


def extract_garment_layer_canonical(
    ref_canon_rgb: np.ndarray,
    fit_canon_rgb: np.ndarray,
    slug: str,
    ranura: str,
) -> Image.Image:
    """
    Extract pixel-accurate RGBA garment layer on canonical 520x1240 canvas via
    CIELAB perceptual difference against the exact base mannequin + black-bg detection
    + anatomical slot protection + clean anti-aliased edge decontamination.
    """
    H, W, _ = ref_canon_rgb.shape
    ref01 = ref_canon_rgb / 255.0
    fit01 = fit_canon_rgb / 255.0

    ref_lab = rgb01_to_lab(ref01)
    fit_lab = rgb01_to_lab(fit01)
    dE = np.linalg.norm(fit_lab - ref_lab, axis=2)

    ref_lum = ref_canon_rgb.max(axis=2)
    fit_lum = fit_canon_rgb.max(axis=2)

    # 1. Regions that were pure black background in ref AND now contain cloth in fit
    was_bg = ref_lum < 14.0
    is_bg_fit = fit_lum < 14.0
    new_over_bg = was_bg & (fit_lum > 18.0)

    # Regions over the mannequin body where pixel perceptually changed into garment cloth
    # Detect warm mannequin skin in ref and fit (r > g > b, r - b > 22, high warm chroma)
    ref_r, ref_g, ref_b = ref_canon_rgb[:, :, 0], ref_canon_rgb[:, :, 1], ref_canon_rgb[:, :, 2]
    fit_r, fit_g, fit_b = fit_canon_rgb[:, :, 0], fit_canon_rgb[:, :, 1], fit_canon_rgb[:, :, 2]
    fit_mx = np.maximum(np.maximum(fit_r, fit_g), fit_b)
    fit_mn = np.minimum(np.minimum(fit_r, fit_g), fit_b)
    fit_sat = (fit_mx - fit_mn) / np.maximum(fit_mx, 1.0)

    ref_skin = (ref_r - ref_b > 20.0) & (ref_r > ref_g) & (ref_g > ref_b)
    # Any pixel in fit that is STILL warm mannequin skin (including shaded skin under hems!) is NOT garment cloth
    # (applies to non-skin-colored native garments: ceniza, lino, felpa, recto, denim, plisada, saco, columna, camisero, lona, borcego)
    fit_is_skin = (fit_r - fit_b > 22.0) & (fit_r > fit_g) & (fit_g > fit_b) & (fit_sat > 0.24)
    if slug == "pano":
        # Camel wool has warm brown tone; only treat bright tan skin with stronger orange hue as skin
        fit_is_skin = (fit_r - fit_b > 38.0) & (fit_r > 135.0) & (fit_sat > 0.34)

    skin_covered = ref_skin & (~fit_is_skin) & (dE > 7.5)

    dE_thresh = 10.5 if slug in ("felpa", "recto", "plisada", "borcego") else 12.5
    over_body = (~was_bg) & (~is_bg_fit) & (~fit_is_skin) & ((dE > dE_thresh) | skin_covered)

    raw_mask = (new_over_bg | over_body) & (~fit_is_skin)

    # 3. Restrict to anatomical vertical zone for this slot
    y_min, y_max = SLOT_Y_BOUNDS[slug]
    yy, xx = np.mgrid[0:H, 0:W]
    raw_mask = raw_mask & (yy >= y_min) & (yy <= y_max)

    # Protect head oval strictly (never leak onto head/chin)
    head_protect = ((xx - 260.0) / 56.0) ** 2 + ((yy - 118.0) / 72.0) ** 2 < 1.0
    raw_mask = raw_mask & (~head_protect)

    # For open coats/blazers (`pano`, `saco`), do NOT fill interior holes because the open front gap
    # between the lapels MUST remain transparent! Keep up to 2 components (left/right sides if split)
    # For footwear (`lona`, `borcego`), keep 2 components (left + right shoe)!
    if ranura == "pies":
        clean_bool = keep_largest_components(raw_mask, max_components=2, min_area=400)
        clean_bool = fill_small_holes(clean_bool)
    elif ranura == "outer":
        # Open front coat/blazer: keep main jacket body without closing the open front channel
        clean_bool = keep_largest_components(raw_mask, max_components=2, min_area=1200)
        # Small morphological closing only for tiny 2-3px button/seam pinholes
        closed = blur_channel(clean_bool.astype(np.float32), 1.4) > 0.42
        clean_bool = clean_bool | (closed & (~is_bg_fit) & (dE > 6.5))
    else:
        clean_bool = keep_largest_components(raw_mask, max_components=1, min_area=1200)
        clean_bool = fill_small_holes(clean_bool) & (~fit_is_skin)

    # Soft anti-aliased alpha matte + dark-fringe decontamination along black background edge
    alpha = blur_channel(clean_bool.astype(np.float32), 0.75)
    alpha = np.clip((alpha - 0.08) / 0.84, 0.0, 1.0)
    # Fade softly against pure black background edges
    bg_fade = smoothstep(7.0, 20.0, fit_lum)
    alpha = np.where(was_bg, np.minimum(alpha, bg_fade), alpha)

    rgb_out = fit_canon_rgb.copy()
    semi_bg = was_bg & (alpha > 0.05) & (alpha < 0.94)
    rgb_out[semi_bg] = np.clip(rgb_out[semi_bg] / np.maximum(alpha[semi_bg, None], 0.35), 0, 255)

    out = np.dstack([rgb_out, alpha * 255.0]).astype(np.uint8)
    return Image.fromarray(out)


def warp_complexion(rgba: Image.Image, scale: float) -> Image.Image:
    if abs(scale - 1.0) < 1e-4:
        return rgba
    arr = np.array(rgba, dtype=np.float32)
    H, W, _ = arr.shape
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    cx = W * 0.5
    w_top = smoothstep(180.0, 265.0, yy)
    w_bot = 1.0 - 0.35 * smoothstep(1060.0, 1185.0, yy)
    body_w = 0.22 + 0.78 * w_top * w_bot
    eff_scale = 1.0 + (scale - 1.0) * body_w
    sx = cx + (xx - cx) / eff_scale
    warped = bilinear_sample(arr, sx, yy)
    return Image.fromarray(np.clip(warped, 0, 255).astype(np.uint8))


def recolor_garment_photo(
    rgba: Image.Image,
    target_hex: str,
    keep_native: bool = False,
    preserve_white_sole: bool = False,
) -> Image.Image:
    """
    Photographic luminance-preserving recoloring.
    When `keep_native=True` (color 0 already generated in its exact native studio color!),
    keeps 100% of the authentic photographic colors, stitches, buttons, and highlights untouched!
    """
    if keep_native:
        return rgba.copy()

    arr = np.array(rgba, dtype=np.float32)
    rgb = arr[:, :, :3] / 255.0
    alpha = arr[:, :, 3] / 255.0
    fg = alpha > 0.25

    lum = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]
    l_ref = max(float(np.percentile(lum[fg], 62)), 0.16) if np.any(fg) else 0.55
    shade = lum / l_ref

    target = hex_to_rgb01(target_hex)
    t_lum = float(0.299 * target[0] + 0.587 * target[1] + 0.114 * target[2])

    if t_lum < 0.22:
        shade_adj = 0.22 + 0.88 * np.power(np.clip(shade, 0.0, 2.0), 0.88)
        spec = np.clip(shade - 1.04, 0.0, 1.0) * 0.20
        recolored = target[None, None, :] * shade_adj[..., None] + spec[..., None]
        recolored = np.maximum(recolored, target[None, None, :] * 0.42 + 0.016)
    elif t_lum > 0.72:
        shade_adj = 0.24 + 0.78 * np.power(np.clip(shade, 0.0, 1.45), 0.78)
        recolored = target[None, None, :] * shade_adj[..., None]
    else:
        shade_adj = np.power(np.clip(shade, 0.0, 2.0), 0.94)
        hi = np.clip(shade - 1.08, 0.0, 1.0) * 0.15
        recolored = target[None, None, :] * shade_adj[..., None] + hi[..., None]

    recolored = np.clip(recolored, 0.0, 0.98)

    if preserve_white_sole:
        sat = rgb.max(axis=2) - rgb.min(axis=2)
        w_mask = smoothstep(0.76, 0.88, lum) * (1.0 - smoothstep(0.08, 0.18, sat))
        recolored = recolored * (1.0 - w_mask[..., None]) + rgb * w_mask[..., None]

    out = np.dstack([recolored * 255.0, arr[:, :, 3]]).astype(np.uint8)
    return Image.fromarray(out)


def save_isolated_suelta(worn_rgba: Image.Image, out_path: str):
    arr = np.array(worn_rgba)
    ys, xs = np.where(arr[:, :, 3] > 20)
    if len(ys) == 0:
        return
    crop = worn_rgba.crop((max(0, int(xs.min()) - 4), max(0, int(ys.min()) - 4),
                           min(worn_rgba.width, int(xs.max()) + 5), min(worn_rgba.height, int(ys.max()) + 5)))
    W, H = 512, 640
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    pad = 44
    scale = min((W - 2 * pad) / crop.width, (H - 2 * pad) / crop.height)
    nw, nh = max(1, int(round(crop.width * scale))), max(1, int(round(crop.height * scale)))
    resized = crop.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas.paste(resized, ((W - nw) // 2, (H - nh) // 2), resized)
    canvas.save(out_path, "WEBP", quality=88, method=5)


def generate_drape_animation(worn_rgba: Image.Image, out_path: str):
    base = worn_rgba.resize((260, 620), Image.Resampling.LANCZOS)
    arr = np.array(base, dtype=np.float32)
    H, W, _ = arr.shape
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    frames = []
    for i in range(10):
        t = i / 9.0
        damp = math.exp(-3.6 * t) * math.cos(t * math.pi * 2.5)
        dy = -10.0 * (1.0 - t) ** 2 + 2.5 * damp
        sx_scale = 1.0 + 0.032 * damp
        sx = W * 0.5 + (xx - W * 0.5) / sx_scale
        sy = yy - dy
        fr = bilinear_sample(arr, sx, sy)
        fr[:, :, 3] *= min(1.0, (i + 1) / 2.2)
        frames.append(Image.fromarray(np.clip(fr, 0, 255).astype(np.uint8)))
    frames[0].save(
        out_path, save_all=True, append_images=frames[1:],
        duration=50, loop=1, format="WEBP", quality=80, method=4,
    )


def build_verification_sheets(worn_c0_map: dict):
    bg = Image.open(os.path.join(ASSETS, "escena", "fondo-probador@3x.webp")).convert("RGBA")
    man = Image.open(os.path.join(ASSETS, "figura", "maniqui_medio_media.webp")).convert("RGBA")

    # 1. 4x3 Contact sheet (all 12 garments individually / natural pairings)
    cw, ch = 320, 680
    sheet = Image.new("RGB", (4 * cw, 3 * ch), (11, 11, 12))
    draw = ImageDraw.Draw(sheet)
    bg_cell = bg.resize((cw, ch), Image.Resampling.LANCZOS)
    man_sz = (int(520 * 0.50), int(1240 * 0.50))
    man_cell = man.resize(man_sz, Image.Resampling.LANCZOS)
    mx, my = (cw - man_sz[0]) // 2, 22

    def layer(slug):
        p = os.path.join(ASSETS, "prendas", "puestas", f"{slug}_c0_media.webp")
        im = worn_c0_map.get(slug) or Image.open(p).convert("RGBA")
        return im.resize(man_sz, Image.Resampling.LANCZOS)

    ceniza_l = layer("ceniza")
    recto_l = layer("recto")

    for idx, prod in enumerate(PRODUCTOS):
        r, c = divmod(idx, 4)
        x0, y0 = c * cw, r * ch
        cell = bg_cell.copy()
        cell.alpha_composite(man_cell, (mx, my))
        slug, ranura = prod["slug"], prod["ranura"]
        g_l = layer(slug)
        if ranura == "top":
            cell.alpha_composite(recto_l, (mx, my))
            cell.alpha_composite(g_l, (mx, my))
        elif ranura == "bottom":
            cell.alpha_composite(g_l, (mx, my))
            cell.alpha_composite(ceniza_l, (mx, my))
        elif ranura == "outer":
            cell.alpha_composite(recto_l, (mx, my))
            cell.alpha_composite(ceniza_l, (mx, my))
            cell.alpha_composite(g_l, (mx, my))
        elif ranura == "entero":
            cell.alpha_composite(g_l, (mx, my))
        elif ranura == "pies":
            cell.alpha_composite(recto_l, (mx, my))
            cell.alpha_composite(ceniza_l, (mx, my))
            cell.alpha_composite(g_l, (mx, my))
        sheet.paste(cell.convert("RGB"), (x0, y0))
        draw.rectangle([x0, y0 + ch - 34, x0 + cw, y0 + ch], fill=(11, 11, 12))
        draw.text((x0 + 12, y0 + ch - 24), f"{idx+1:02d} {prod['nombre']}", fill=(237, 231, 223))

    sheet.save(os.path.join(ASSETS, "figura", "hoja-contacto.webp"), "WEBP", quality=88, method=5)

    # 2. 3x2 Full multi-layer outfit combinations sheet (tests real layering homogeneity!)
    combos = [
        ("Ceniza + Denim + Lona", ["denim", "ceniza", "lona"]),
        ("Lino + Recto + Borcego", ["recto", "lino", "borcego"]),
        ("Ceniza + Recto + Saco + Borcego", ["recto", "ceniza", "saco", "borcego"]),
        ("Felpa + Denim + Lona", ["denim", "felpa", "lona"]),
        ("Ceniza + Plisada + Paño + Borcego", ["plisada", "ceniza", "pano", "borcego"]),
        ("Columna + Saco + Borcego", ["columna", "saco", "borcego"]),
    ]
    csheet = Image.new("RGB", (3 * cw, 2 * ch), (11, 11, 12))
    cdraw = ImageDraw.Draw(csheet)
    for idx, (label, slugs) in enumerate(combos):
        r, c = divmod(idx, 3)
        x0, y0 = c * cw, r * ch
        cell = bg_cell.copy()
        cell.alpha_composite(man_cell, (mx, my))
        for s in slugs:
            cell.alpha_composite(layer(s), (mx, my))
        csheet.paste(cell.convert("RGB"), (x0, y0))
        cdraw.rectangle([x0, y0 + ch - 34, x0 + cw, y0 + ch], fill=(11, 11, 12))
        cdraw.text((x0 + 12, y0 + ch - 24), label, fill=(237, 231, 223))
    csheet.save(os.path.join(ASSETS, "figura", "hoja-combinaciones.webp"), "WEBP", quality=88, method=5)
    print("✓ Hojas de verificación generadas: hoja-contacto.webp y hoja-combinaciones.webp")


def find_fitted_raw(slug: str):
    for ext in ("jpg", "jpeg", "png", "webp"):
        p = os.path.join(RAW_DIR, f"fitted_{slug}.{ext}")
        if os.path.exists(p):
            return p
    return None


def main():
    if not os.path.exists(REF_PATH):
        print(f"ERROR: Falta el maniquí maestro de referencia en {REF_PATH}")
        sys.exit(1)

    ref_im = Image.open(REF_PATH).convert("RGB")
    ref_rgb = np.array(ref_im, dtype=np.float32)
    mapping = compute_canonical_mapping(ref_rgb)
    ref_canon_rgb = np.array(map_to_canonical(ref_im, mapping), dtype=np.float32)

    puestas_dir = os.path.join(ASSETS, "prendas", "puestas")
    sueltas_dir = os.path.join(ASSETS, "prendas", "sueltas")
    caida_dir = os.path.join(ASSETS, "caida")
    os.makedirs(puestas_dir, exist_ok=True)
    os.makedirs(sueltas_dir, exist_ok=True)
    os.makedirs(caida_dir, exist_ok=True)

    worn_c0_map = {}
    processed = 0

    for prod in PRODUCTOS:
        slug = prod["slug"]
        ranura = prod["ranura"]
        raw_p = find_fitted_raw(slug)
        if not raw_p:
            print(f"  [omitido] No se encontró assets/raw/fitted_{slug}.*")
            continue

        print(f"→ Procesando {prod['nombre']} ({slug}) desde {os.path.basename(raw_p)}...")
        fit_im = Image.open(raw_p).convert("RGB")
        aligned_rgb = align_fitted_to_ref(ref_rgb, fit_im, ranura)
        aligned_im = Image.fromarray(np.clip(aligned_rgb, 0, 255).astype(np.uint8))
        fit_canon_rgb = np.array(map_to_canonical(aligned_im, mapping), dtype=np.float32)

        base_layer = extract_garment_layer_canonical(ref_canon_rgb, fit_canon_rgb, slug, ranura)

        # Preserve native photorealistic color on c0 for garments generated directly in their c0 color;
        # for recto/plisada generated in neutral charcoal to preserve fold detail, recolor to exact c0 hex too.
        native_c0 = slug not in ("recto", "plisada")
        preserve_sole = (slug == "lona")

        for ci, (cname, chex) in enumerate(prod["colores"]):
            recolored = recolor_garment_photo(
                base_layer,
                chex,
                keep_native=(ci == 0 and native_c0),
                preserve_white_sole=preserve_sole,
            )
            if ci == 0:
                worn_c0_map[slug] = recolored

            for comp, scale_x in COMPLEXIONES.items():
                comp_im = warp_complexion(recolored, scale_x)
                comp_im.save(
                    os.path.join(puestas_dir, f"{slug}_c{ci}_{comp}.webp"),
                    "WEBP",
                    quality=88,
                    method=5,
                )

            save_isolated_suelta(recolored, os.path.join(sueltas_dir, f"{slug}_c{ci}.webp"))

        generate_drape_animation(worn_c0_map[slug], os.path.join(caida_dir, f"caida_{slug}.webp"))
        processed += 1
        print(f"  ✓ {prod['nombre']}: 12 capas puestas + 3 sueltas + caída listas")

    if processed > 0:
        build_verification_sheets(worn_c0_map)
        print(f"=== Completado: {processed}/12 prendas condicionadas sobre el maniquí real ===")
    else:
        print("=== Aún no hay archivos assets/raw/fitted_<slug>.* — listo para ejecutar al generar las fotos ===")


if __name__ == "__main__":
    main()
