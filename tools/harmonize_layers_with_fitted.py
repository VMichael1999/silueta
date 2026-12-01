#!/usr/bin/env python3
"""
Armoniza las capas pendientes (camisero, recto, denim, pano, saco) respecto a las capas
fotográficas reales ya moldeadas 1:1 sobre el maniquí (`ceniza`, `lino`, `felpa`):
  1. Reconstruye `camisero` desde el torso real moldeado de `lino_c0_media.webp`.
  2. Ajusta la cintura/cadera alta de `recto` y `denim` para que jamás sobresalgan
     por los costados debajo de `ceniza`, `lino` o `felpa`.
  3. Suaviza con curva V sastrera el escote abierto de `pano` y `saco` y asegura
     cobertura limpia sobre los hombros moldeados de `ceniza`.
"""

import math
import os
import sys
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, "/Users/entelgy/Documents/silueta/tools")
import build_conditioned_garment_assets as bca

ASSETS = bca.ASSETS
PUESTAS = os.path.join(ASSETS, "prendas", "puestas")
SUELTAS = os.path.join(ASSETS, "prendas", "sueltas")
CAIDA = os.path.join(ASSETS, "caida")
CW, CH = bca.CW, bca.CH


def save_all_variants(slug: str, base_rgba: Image.Image, colores, keep_native_c0=False):
    c0_im = None
    for ci, (_, chex) in enumerate(colores):
        rec = bca.recolor_garment_photo(base_rgba, chex, keep_native=(ci == 0 and keep_native_c0))
        if ci == 0:
            c0_im = rec
        for comp, scale_x in bca.COMPLEXIONES.items():
            bca.warp_complexion(rec, scale_x).save(
                os.path.join(PUESTAS, f"{slug}_c{ci}_{comp}.webp"), "WEBP", quality=88, method=5
            )
        bca.save_isolated_suelta(rec, os.path.join(SUELTAS, f"{slug}_c{ci}.webp"))
    bca.generate_drape_animation(c0_im, os.path.join(CAIDA, f"caida_{slug}.webp"))
    return c0_im


def rebuild_camisero_from_fitted_lino():
    """Build Vestido Camisero directly from the 1:1 fitted Camisa Lino layer."""
    lino = Image.open(os.path.join(PUESTAS, "lino_c0_media.webp")).convert("RGBA")
    arr = np.array(lino, dtype=np.float32)
    out = arr.copy()

    # Sample authentic slubbed linen patch from fitted lino bodice (y=360..540, x=205..315)
    patch = arr[360:540, 205:315, :3].copy()
    pt_h, pt_w, _ = patch.shape
    cx = CW * 0.5

    # Build flowing A-line midi skirt starting at fitted waist y=462 down to y=968
    y_waist = 462
    y_hem = 968
    yy, xx = np.mgrid[y_waist:y_hem, 0:CW].astype(np.float32)
    t = (yy - y_waist) / max(y_hem - y_waist - 1.0, 1.0)

    # Waist matches fitted lino torso (~78px half-w) -> smoothly swells over mannequin hips (116px at y=610) -> midi hem (146px)
    half_w = 78.0 + 42.0 * bca.smoothstep(0.0, 0.34, t) + 28.0 * bca.smoothstep(0.34, 1.0, t)
    u = (xx - cx) / np.maximum(half_w, 1.0)

    hem_wave = 3.5 * np.sin(u * math.pi * 3.0) * bca.smoothstep(0.85, 1.0, t)
    mask_x = 1.0 - bca.smoothstep(-2.0, 2.0, np.abs(xx - cx) - half_w)
    mask_bot = 1.0 - bca.smoothstep(y_hem - 5.0 + hem_wave, y_hem + hem_wave, yy)
    skirt_a = mask_x * mask_bot

    tx = np.clip((u * 0.5 + 0.5) * (pt_w - 1), 0, pt_w - 1)
    vt = (t * 2.4) % 2.0
    vt = np.where(vt > 1.0, 2.0 - vt, vt)
    ty = np.clip(vt * (pt_h - 1), 0, pt_h - 1)
    skirt_rgb = bca.bilinear_sample(patch, tx, ty)

    # Soft studio drapery folds matching fitted_lino lighting
    folds = (
        0.055 * np.sin(u * math.pi * 4.2 + 0.3) * bca.smoothstep(0.05, 0.80, t)
        + 0.032 * np.cos(u * math.pi * 7.0 - 0.6) * bca.smoothstep(0.18, 0.92, t)
        - 0.085 * (u ** 2)
        - 0.045 * u
    )
    belt_sh = -0.14 * np.exp(-((yy - (y_waist + 16.0)) / 14.0) ** 2)
    skirt_rgb = np.clip(skirt_rgb * (1.0 + folds + belt_sh)[..., None], 0, 255)

    # Center placket
    placket = np.abs(xx - cx) < 7.0
    placket_edge = (np.abs(xx - cx) >= 6.0) & (np.abs(xx - cx) <= 8.0)
    skirt_rgb[placket] *= 0.97
    skirt_rgb[placket_edge] *= 0.86

    # Keep fitted lino sleeves OUTSIDE torso intact while smoothly blending skirt below y=462!
    # At y=462..615, sleeves live at |x - cx| > 94..102; inside torso (|x - cx| < half_w) skirt replaces lower shirttail
    blend_y = bca.smoothstep(y_waist, y_waist + 28.0, yy)
    # Below y=590, shirt hem ended, so skirt is 100% opaque
    sa = np.where(yy > 575, skirt_a, skirt_a * blend_y)[..., None]

    # Wait: keep sleeves (outside torso width at y=462..615) ON TOP of skirt edge naturally!
    sleeve_zone = (yy < 620) & (np.abs(xx - cx) > half_w - 6.0) & (out[y_waist:y_hem, :, 3] > 100)
    sa = np.where(sleeve_zone[..., None], 0.0, sa)

    oa = out[y_waist:y_hem, :, 3:4] / 255.0
    new_a = sa + oa * (1.0 - sa)
    new_rgb = (skirt_rgb * sa + out[y_waist:y_hem, :, :3] * oa * (1.0 - sa)) / np.maximum(new_a, 1e-5)
    out[y_waist:y_hem, :, :3] = np.clip(new_rgb, 0, 255)
    out[y_waist:y_hem, :, 3] = np.clip(new_a[:, :, 0] * 255.0, 0, 255)

    im = Image.fromarray(out.astype(np.uint8))
    draw = ImageDraw.Draw(im)

    # Self-fabric minimalist waist sash with soft shading
    mean_c = np.median(patch.reshape(-1, 3), axis=0)
    b_mid = tuple(int(c) for c in np.clip(mean_c * 0.92, 0, 255))
    b_hi = tuple(int(c) for c in np.clip(mean_c * 1.04, 0, 255))
    b_lo = tuple(int(c) for c in np.clip(mean_c * 0.76, 0, 255))
    bx0, bx1 = int(cx - 80), int(cx + 80)
    by0, by1 = y_waist - 5, y_waist + 13
    draw.rounded_rectangle([bx0, by0, bx1, by1], radius=4, fill=b_mid + (255,), outline=b_lo + (240,), width=1)
    draw.line([(bx0 + 4, by0 + 3), (bx1 - 4, by0 + 3)], fill=b_hi + (210,), width=2)
    kx, ky = int(cx + 18), (by0 + by1) // 2
    draw.polygon([(kx - 4, ky + 3), (kx + 10, ky + 3), (kx + 16, ky + 88), (kx + 1, ky + 82)], fill=b_mid + (240,), outline=b_lo + (190,))
    draw.polygon([(kx - 10, ky + 3), (kx + 3, ky + 3), (kx - 6, ky + 66), (kx - 18, ky + 60)], fill=b_hi + (240,), outline=b_lo + (190,))
    draw.rounded_rectangle([kx - 11, ky - 8, kx + 11, ky + 9], radius=6, fill=b_hi + (255,), outline=b_lo + (240,), width=1)

    for by in range(y_waist + 52, y_hem - 42, 68):
        draw.ellipse([cx - 3.5, by - 3.5, cx + 3.5, by + 3.5], fill=(238, 236, 230, 235), outline=(145, 148, 154, 210), width=1)

    prod = next(p for p in bca.PRODUCTOS if p["slug"] == "camisero")
    save_all_variants("camisero", im, prod["colores"], keep_native_c0=True)
    print("✓ Vestido Camisero reconstruido desde Camisa Lino moldeada 1:1")


def refine_trousers_under_fitted_tops(slug: str):
    """Ensure waist/upper-hip of trousers fits cleanly inside fitted_ceniza silhouette with zero side poke-out."""
    ceniza_a = np.array(Image.open(os.path.join(PUESTAS, "ceniza_c0_media.webp")).convert("RGBA"))[:, :, 3] > 100
    trouser = Image.open(os.path.join(PUESTAS, f"{slug}_c0_media.webp")).convert("RGBA")
    arr = np.array(trouser, dtype=np.float32)

    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float32)
    cx = CW * 0.5
    # Measure ceniza's half-width at upper-hip overlap band (y=444..585)
    # Squeeze trouser upper waist/hip horizontally by ~8% smoothly between y=444..615 so it NEVER pokes past ceniza!
    v_top = 1.0 - bca.smoothstep(444.0, 625.0, yy)
    squeeze = 1.0 - 0.10 * v_top * bca.smoothstep(430.0, 470.0, yy)
    sx = cx + (xx - cx) / squeeze
    warped = bca.bilinear_sample(arr, sx, yy)

    # Also softly tuck any stray 1-2px upper waist protrusion above y=575 strictly inside ceniza torso span
    for y in range(444, 578):
        idx = np.where(ceniza_a[y])[0]
        if len(idx) > 40:
            # Find central torso span (ignore short sleeves above y=475 if needed; below y=475 ceniza is pure torso!)
            if y >= 475:
                l_c, r_c = int(idx.min()) + 2, int(idx.max()) - 2
                warped[y, :l_c, 3] = 0.0
                warped[y, r_c:, 3] = 0.0

    im = Image.fromarray(np.clip(warped, 0, 255).astype(np.uint8))
    prod = next(p for p in bca.PRODUCTOS if p["slug"] == slug)
    save_all_variants(slug, im, prod["colores"], keep_native_c0=True)
    print(f"✓ {prod['nombre']} ({slug}) entallado limpiamente bajo los tops reales")


def refine_open_outer(slug: str):
    """Smooth the V lapel opening on pano/saco (zero rectangular stair-step) and ensure shoulders cover fitted_ceniza."""
    im = Image.open(os.path.join(PUESTAS, f"{slug}_c0_media.webp")).convert("RGBA")
    arr = np.array(im, dtype=np.float32)
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float32)
    cx = CW * 0.5

    # For pano, widen upper shoulders slightly (+5%) to wrap cleanly over fitted_ceniza shoulders
    if slug == "pano":
        sh_w = (1.0 - bca.smoothstep(290.0, 460.0, yy)) * bca.smoothstep(200.0, 240.0, yy)
        scale_x = 1.0 + 0.065 * sh_w
        sx = cx + (xx - cx) / scale_x
        arr = bca.bilinear_sample(arr, sx, yy)

    # Smooth diagonal V-neck opening between collar (y=218, half_w=36) and lapel break (y=395, half_w=12)
    # Removes any blocky rectangular cutout step on chest!
    t_v = np.clip((yy - 216.0) / (410.0 - 216.0), 0.0, 1.0)
    v_half = 36.0 * (1.0 - t_v) + 12.0 * t_v
    in_v = (yy >= 210.0) & (yy <= 410.0)
    dist_v = np.abs(xx - cx) - v_half
    # Erase strictly inside the smooth V so lapels form a crisp diagonal V line!
    v_keep = bca.smoothstep(-2.0, 2.0, dist_v)
    arr[:, :, 3] = np.where(in_v, arr[:, :, 3] * v_keep, arr[:, :, 3])

    out_im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    prod = next(p for p in bca.PRODUCTOS if p["slug"] == slug)
    save_all_variants(slug, out_im, prod["colores"], keep_native_c0=True)
    print(f"✓ {prod['nombre']} ({slug}) solapa V suavizada y hombros ajustados")


def main():
    rebuild_camisero_from_fitted_lino()
    refine_trousers_under_fitted_tops("recto")
    refine_trousers_under_fitted_tops("denim")
    refine_open_outer("pano")
    refine_open_outer("saco")
    bca.build_verification_sheets({})
    print("=== Armonización de capas completada ===")


if __name__ == "__main__":
    main()
