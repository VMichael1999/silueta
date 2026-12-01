#!/usr/bin/env python3
"""
Renderizador 3D PBR de estudio para Silueta (maniquí anatómico sin rostro,
12 prendas × 3 colores con tejidos y pliegues 3D reales, escena de estudio
de cemento pulido con rebote cobalto, giro 3D de 24 fotogramas y hoja de contacto).

Trabaja en el sistema de coordenadas canónico viewBox 0 0 260 620:
  hombro 104, axila 140, cintura 200, cadera 268, entrepierna 306, rodilla 425, tobillo 565.
"""

import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = "/Users/entelgy/Documents/silueta"
ASSETS = os.path.join(ROOT, "assets")

TONOS = {
    "claro": (232, 201, 168),   # #E8C9A8
    "medio": (200, 154, 110),   # #C89A6E
    "oliva": (168, 122, 78),    # #A87A4E
    "oscuro": (110, 74, 46),    # #6E4A2E
}

COMPLEXIONES = {
    "delgada": 0.91,
    "media": 1.00,
    "atletica": 1.06,
    "amplia": 1.14,
}

PRODUCTOS = [
    {
        "id": "ceniza", "nombre": "Camiseta Ceniza", "marca": "Silueta Básicos",
        "tipo": "camiseta", "ranura": "top",
        "colores": [("Hueso", "#E8E2D8"), ("Negro", "#1A1A1E"), ("Verde salvia", "#8A9A82")],
    },
    {
        "id": "lino", "nombre": "Camisa Lino", "marca": "Taller Norte",
        "tipo": "camisa", "ranura": "top",
        "colores": [("Azul bruma", "#C9CFD6"), ("Arena", "#D8C9AE"), ("Blanco", "#F2EFE9")],
    },
    {
        "id": "felpa", "nombre": "Hoodie Felpa", "marca": "Silueta Básicos",
        "tipo": "hoodie", "ranura": "top",
        "colores": [("Gris piedra", "#8A8A90"), ("Negro", "#1C1C20"), ("Óxido", "#A35A3C")],
    },
    {
        "id": "recto", "nombre": "Pantalón Recto", "marca": "Taller Norte",
        "tipo": "pantalon", "ranura": "bottom",
        "colores": [("Negro", "#23242A"), ("Caqui", "#A79272"), ("Marino", "#2A3344")],
    },
    {
        "id": "denim", "nombre": "Jean Noventa", "marca": "Caldera",
        "tipo": "jean", "ranura": "bottom",
        "colores": [("Índigo", "#3A5272"), ("Negro lavado", "#2B2B30"), ("Claro", "#7C97B8")],
    },
    {
        "id": "plisada", "nombre": "Falda Plisada", "marca": "Caldera",
        "tipo": "falda", "ranura": "bottom",
        "colores": [("Carbón", "#32323A"), ("Crema", "#E3D9C6"), ("Vino", "#6E2A36")],
    },
    {
        "id": "paño", "slug": "pano", "nombre": "Abrigo Paño", "marca": "Taller Norte",
        "tipo": "abrigo", "ranura": "outer",
        "colores": [("Camel", "#5A4636"), ("Negro", "#1E1E22"), ("Gris", "#6E6E76")],
    },
    {
        "id": "saco", "nombre": "Saco Estructurado", "marca": "Caldera",
        "tipo": "saco", "ranura": "outer",
        "colores": [("Marino", "#242E42"), ("Hueso", "#DCD4C6"), ("Negro", "#1A1A1E")],
    },
    {
        "id": "columna", "nombre": "Vestido Columna", "marca": "Caldera",
        "tipo": "vestido_columna", "ranura": "entero",
        "colores": [("Vino", "#7A2E3E"), ("Negro", "#18181C"), ("Verde", "#2E4A3C")],
    },
    {
        "id": "camisero", "nombre": "Vestido Camisero", "marca": "Taller Norte",
        "tipo": "vestido_camisero", "ranura": "entero",
        "colores": [("Azul bruma", "#B9C4CE"), ("Arena", "#CFBD9C"), ("Negro", "#1C1C20")],
    },
    {
        "id": "lona", "nombre": "Zapatilla Lona", "marca": "Silueta Básicos",
        "tipo": "zapatilla", "ranura": "pies",
        "colores": [("Hueso", "#F2EFE9"), ("Negro", "#1C1C20"), ("Verde salvia", "#8A9A82")],
    },
    {
        "id": "borcego", "nombre": "Borceguí Cuero", "marca": "Caldera",
        "tipo": "bota", "ranura": "pies",
        "colores": [("Negro", "#2A2622"), ("Cuero", "#6B4A2E"), ("Marrón", "#4A3426")],
    },
]


def hex_to_rgb01(h: str) -> np.ndarray:
    h = h.lstrip("#")
    return np.array([int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)], dtype=np.float32) / 255.0


def smoothstep(edge0, edge1, x):
    diff = edge1 - edge0
    if np.ndim(diff) == 0:
        safe_diff = diff if abs(float(diff)) >= 1e-6 else 1e-6
    else:
        safe_diff = np.where(np.abs(diff) < 1e-6, 1e-6, diff)
    t = np.clip((x - edge0) / safe_diff, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def smin(a, b, k=8.0):
    """Smooth polynomial union para SDF 3D orgánico sin costuras."""
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b * (1.0 - h) + a * h - k * h * (1.0 - h)


def sd_capsule(x, y, ax, ay, bx, by, ra, rb):
    """SDF de cápsula cónica 2D (radio interpolado ra -> rb) con espesor 3D."""
    pax = x - ax
    pay = y - ay
    bax = bx - ax
    bay = by - ay
    h = np.clip((pax * bax + pay * bay) / (bax * bax + bay * bay + 1e-6), 0.0, 1.0)
    r = ra * (1.0 - h) + rb * h
    dx = pax - bax * h
    dy = pay - bay * h
    dist = np.sqrt(dx * dx + dy * dy) - r
    return dist, r


def sd_ellipse(x, y, cx, cy, rx, ry):
    nx = (x - cx) / rx
    ny = (y - cy) / ry
    d = (np.sqrt(nx * nx + ny * ny + 1e-8) - 1.0) * np.minimum(rx, ry)
    return d


def height_from_sdf(sdf, max_depth=24.0):
    """Convierte un SDF negativo interior en una cúpula elipsoidal 3D suave Z(x,y)."""
    inside = np.maximum(-sdf, 0.0)
    t = np.clip(inside / max_depth, 0.0, 1.0)
    # Perfil circular redondeado para iluminación 3D realista
    return max_depth * np.sqrt(np.maximum(2.0 * t - t * t, 0.0))


def pbr_shade(
    albedo: np.ndarray,
    height: np.ndarray,
    alpha: np.ndarray,
    roughness: float = 0.55,
    spec_strength: float = 0.22,
    sss_strength: float = 0.0,
    cobalt_rim: float = 0.14,
    ao: np.ndarray = None,
) -> Image.Image:
    """
    Iluminación PBR de estudio de 3 puntos:
    - Key light cálida arriba-izquierda (-0.48, -0.52, 0.70)
    - Fill light suave derecha (+0.58, -0.15, 0.78)
    - Rim light cenital + rebote cobalto (#4B5BFF) desde el piso
    """
    gy, gx = np.gradient(height)
    # Normales 3D unitarias
    nz = np.ones_like(height) * 1.15
    inv_len = 1.0 / np.sqrt(gx * gx + gy * gy + nz * nz + 1e-6)
    nx = -gx * inv_len
    ny = -gy * inv_len
    nz = nz * inv_len

    # Vectores de luz normalizados
    l_key = np.array([-0.46, -0.42, 0.78], dtype=np.float32)
    l_key /= np.linalg.norm(l_key)
    l_fill = np.array([0.62, -0.12, 0.77], dtype=np.float32)
    l_fill /= np.linalg.norm(l_fill)
    l_rim = np.array([0.0, 0.65, 0.76], dtype=np.float32)  # rebote cobalto desde el piso
    l_rim /= np.linalg.norm(l_rim)
    v_dir = np.array([0.0, 0.0, 1.0], dtype=np.float32)

    ndotl_key = np.maximum(nx * l_key[0] + ny * l_key[1] + nz * l_key[2], 0.0)
    ndotl_fill = np.maximum(nx * l_fill[0] + ny * l_fill[1] + nz * l_fill[2], 0.0)
    ndotl_rim = np.maximum(nx * l_rim[0] + ny * l_rim[1] + nz * l_rim[2], 0.0)

    # Halfway specular Blinn-Phong
    h_key = l_key + v_dir
    h_key /= np.linalg.norm(h_key)
    ndoth = np.maximum(nx * h_key[0] + ny * h_key[1] + nz * h_key[2], 0.0)
    shininess = 8.0 + (1.0 - roughness) * 56.0
    spec = (ndoth ** shininess) * spec_strength

    # Fresnel rim suave de estudio
    fresnel = np.power(np.clip(1.0 - nz, 0.0, 1.0), 2.4)

    # Wrap diffuse (subsurface scattering para piel y telas cálidas)
    wrap_key = np.clip((nx * l_key[0] + ny * l_key[1] + nz * l_key[2] + 0.35) / 1.35, 0.0, 1.0)

    if ao is None:
        ao = np.ones_like(height)

    # Color de luz clave (hueso cálido), relleno (neutro frío) y rebote cobalto
    key_col = np.array([1.03, 0.99, 0.95], dtype=np.float32)
    fill_col = np.array([0.82, 0.86, 0.94], dtype=np.float32)
    rim_col = np.array([0.36, 0.43, 1.0], dtype=np.float32)  # #4B5BFF suave

    ambient = 0.24 * ao
    diff_key = (ndotl_key * (1.0 - sss_strength) + wrap_key * sss_strength) * 0.72 * ao
    diff_fill = ndotl_fill * 0.30 * ao

    rgb = (
        albedo * ambient[..., None]
        + albedo * diff_key[..., None] * key_col
        + albedo * diff_fill[..., None] * fill_col
        + spec[..., None] * key_col * ao[..., None]
        + (fresnel * 0.22 * ao)[..., None] * np.array([0.92, 0.92, 0.96], dtype=np.float32)
        + (fresnel * ndotl_rim * cobalt_rim)[..., None] * rim_col
    )

    # Tone-mapping suave estilo estudio fotográfico
    rgb = np.clip(rgb, 0.0, 1.0)
    rgba = np.zeros((*height.shape, 4), dtype=np.uint8)
    rgba[..., :3] = (rgb * 255.0).astype(np.uint8)
    rgba[..., 3] = (np.clip(alpha, 0.0, 1.0) * 255.0).astype(np.uint8)
    return Image.fromarray(rgba, mode="RGBA")


def make_grid(w: int, h: int):
    """Malla de coordenadas en viewBox 0..260 x 0..620."""
    xs = np.linspace(0.0, 260.0, w, dtype=np.float32)
    ys = np.linspace(0.0, 620.0, h, dtype=np.float32)
    return np.meshgrid(xs, ys)


def build_mannequin_fields(X, Y, wf: float = 1.0, yaw_deg: float = 0.0):
    """
    Construye el SDF anatómico 3D del maniquí sin rostro y su altura Z(x, y).
    """
    rad = math.radians(yaw_deg)
    c_yaw = math.cos(rad)
    s_yaw = math.sin(rad)
    # Al girar, la silueta frontal se comprime suavemente hacia perfil
    xw = 130.0 + (X - 130.0) / (wf * (0.74 + 0.26 * abs(c_yaw)))
    xw = xw - s_yaw * 4.5

    # Cabeza lisa sin rostro (óvalo anatómico con mentón suave)
    chin_taper = 1.0 - 0.16 * smoothstep(50.0, 82.0, Y)
    d_head = sd_ellipse(xw, Y, 130.0, 48.0, 23.0 * chin_taper, 31.0)

    # Cuello y trapecios
    d_neck, _ = sd_capsule(xw, Y, 130.0, 74.0, 130.0, 102.0, 11.2, 13.8)
    d_trap_l, _ = sd_capsule(xw, Y, 118.0, 94.0, 82.0, 104.0, 12.0, 11.5)
    d_trap_r, _ = sd_capsule(xw, Y, 142.0, 94.0, 178.0, 104.0, 12.0, 11.5)

    # Torso anatómico: pecho ancho en 132, cintura en 200, cadera en 268, pelvis en 306
    d_chest, _ = sd_capsule(xw, Y, 130.0, 114.0, 130.0, 166.0, 44.0, 38.0)
    d_waist, _ = sd_capsule(xw, Y, 130.0, 166.0, 130.0, 214.0, 37.5, 34.0)
    d_hip, _ = sd_capsule(xw, Y, 130.0, 214.0, 130.0, 274.0, 34.5, 45.0)
    d_pelvis, _ = sd_capsule(xw, Y, 130.0, 268.0, 130.0, 294.0, 44.0, 33.0)

    # Deltoides y brazos esculpidos ligeramente separados del torso
    d_sh_l, _ = sd_capsule(xw, Y, 80.0, 107.0, 62.0, 118.0, 14.5, 13.5)
    d_sh_r, _ = sd_capsule(xw, Y, 180.0, 107.0, 198.0, 118.0, 14.5, 13.5)
    d_uarm_l, _ = sd_capsule(xw, Y, 62.0, 118.0, 50.0, 198.0, 12.6, 10.2)
    d_uarm_r, _ = sd_capsule(xw, Y, 198.0, 118.0, 210.0, 198.0, 12.6, 10.2)
    d_farm_l, _ = sd_capsule(xw, Y, 50.0, 198.0, 44.0, 274.0, 10.0, 7.2)
    d_farm_r, _ = sd_capsule(xw, Y, 210.0, 198.0, 216.0, 274.0, 10.0, 7.2)
    d_hand_l, _ = sd_capsule(xw, Y, 44.0, 274.0, 46.0, 304.0, 7.2, 5.2)
    d_hand_r, _ = sd_capsule(xw, Y, 216.0, 274.0, 214.0, 304.0, 7.2, 5.2)

    # Piernas anatómicas: muslos (306..420), rodillas (425), pantorrillas (455..510), tobillos (565)
    d_thigh_l, _ = sd_capsule(xw, Y, 108.0, 294.0, 109.0, 422.0, 21.8, 13.8)
    d_thigh_r, _ = sd_capsule(xw, Y, 152.0, 294.0, 151.0, 422.0, 21.8, 13.8)
    d_calf_l, _ = sd_capsule(xw, Y, 109.0, 422.0, 109.0, 488.0, 13.4, 13.8)
    d_calf_r, _ = sd_capsule(xw, Y, 151.0, 422.0, 151.0, 488.0, 13.4, 13.8)
    d_shin_l, _ = sd_capsule(xw, Y, 109.0, 488.0, 108.0, 565.0, 13.4, 8.2)
    d_shin_r, _ = sd_capsule(xw, Y, 151.0, 488.0, 152.0, 565.0, 13.4, 8.2)

    # Pies anatómicos apoyados en el piso
    d_foot_l = sd_ellipse(xw, Y, 106.0, 574.0, 14.5, 10.5)
    d_foot_r = sd_ellipse(xw, Y, 154.0, 574.0, 14.5, 10.5)

    # Unión suave del torso
    d_torso = smin(d_chest, d_waist, 12.0)
    d_torso = smin(d_torso, d_hip, 14.0)
    d_torso = smin(d_torso, d_pelvis, 10.0)
    d_torso = smin(d_torso, d_trap_l, 8.0)
    d_torso = smin(d_torso, d_trap_r, 8.0)

    d_arm_l = smin(smin(d_sh_l, d_uarm_l, 5.0), smin(d_farm_l, d_hand_l, 4.0), 4.0)
    d_arm_r = smin(smin(d_sh_r, d_uarm_r, 5.0), smin(d_farm_r, d_hand_r, 4.0), 4.0)
    d_arms = np.minimum(d_arm_l, d_arm_r)

    d_leg_l = smin(smin(d_thigh_l, d_calf_l, 6.0), smin(d_shin_l, d_foot_l, 5.0), 5.0)
    d_leg_r = smin(smin(d_thigh_r, d_calf_r, 6.0), smin(d_shin_r, d_foot_r, 5.0), 5.0)
    d_legs = np.minimum(d_leg_l, d_leg_r)

    d_head_neck = smin(d_head, d_neck, 4.0)
    d_upper = smin(d_torso, d_head_neck, 6.0)
    d_body = smin(d_upper, d_arms, 5.5)
    d_body = smin(d_body, d_legs, 5.5)

    # Altura 3D suave + relieves anatómicos sutiles (clavículas, esternón, rótulas)
    z = height_from_sdf(d_body, max_depth=26.0)

    # Volumen adicional en cabeza, pecho y rodillas
    z += 5.5 * np.exp(-(((xw - 130.0) / 18.0) ** 2 + ((Y - 46.0) / 24.0) ** 2))
    z += 3.2 * np.exp(-(((xw - 112.0) / 18.0) ** 2 + ((Y - 144.0) / 16.0) ** 2))
    z += 3.2 * np.exp(-(((xw - 148.0) / 18.0) ** 2 + ((Y - 144.0) / 16.0) ** 2))
    # Clavículas
    z += 1.4 * np.exp(-(((xw - 108.0) / 16.0) ** 2 + ((Y - 106.0) / 3.5) ** 2))
    z += 1.4 * np.exp(-(((xw - 152.0) / 16.0) ** 2 + ((Y - 106.0) / 3.5) ** 2))
    # Rodillas
    z += 2.2 * np.exp(-(((xw - 109.0) / 8.0) ** 2 + ((Y - 425.0) / 10.0) ** 2))
    z += 2.2 * np.exp(-(((xw - 151.0) / 8.0) ** 2 + ((Y - 425.0) / 10.0) ** 2))

    # Oclusión ambiental anatómica (bajo mentón, axilas, entre piernas)
    ao = np.ones_like(z)
    ao *= 1.0 - 0.34 * np.exp(-(((xw - 130.0) / 14.0) ** 2 + ((Y - 80.0) / 5.5) ** 2))
    ao *= 1.0 - 0.28 * np.exp(-(((xw - 80.0) / 7.5) ** 2 + ((Y - 144.0) / 16.0) ** 2))
    ao *= 1.0 - 0.28 * np.exp(-(((xw - 180.0) / 7.5) ** 2 + ((Y - 144.0) / 16.0) ** 2))
    ao *= 1.0 - 0.32 * np.exp(-(((xw - 130.0) / 4.2) ** 2 + ((Y - 340.0) / 48.0) ** 2))

    alpha = smoothstep(1.1, -1.1, d_body)
    return d_body, z, ao, alpha, xw


def render_mannequin_pbr(
    tono_key: str,
    comp_key: str,
    w: int = 390,
    h: int = 930,
    yaw_deg: float = 0.0,
) -> Image.Image:
    X, Y = make_grid(w, h)
    wf = COMPLEXIONES[comp_key]
    d_body, z, ao, alpha, xw = build_mannequin_fields(X, Y, wf=wf, yaw_deg=yaw_deg)

    skin_rgb = np.array(TONOS[tono_key], dtype=np.float32) / 255.0
    albedo = np.ones((h, w, 3), dtype=np.float32) * skin_rgb

    # Ropa interior neutra gris mate (#9FA2A8) de estudio con elástico de cintura
    bandeau = (
        smoothstep(129.0, 132.0, Y)
        * smoothstep(171.0, 168.0, Y)
        * smoothstep(46.0, 42.0, np.abs(xw - 130.0))
    )
    shorts = (
        smoothstep(206.0, 209.0, Y)
        * smoothstep(340.0, 336.0, Y)
        * smoothstep(50.0, 44.0, np.abs(xw - 130.0))
    )
    underwear = np.clip(bandeau + shorts, 0.0, 1.0)
    # Textura sutil de canalé en ropa interior
    rib = 0.96 + 0.04 * np.sin(xw * 2.2)
    und_col = np.array([0.46, 0.47, 0.50], dtype=np.float32) * rib[..., None]
    # Pretina ligeramente más oscura
    waistband = smoothstep(206.0, 208.0, Y) * smoothstep(218.0, 215.0, Y) * shorts
    und_col = und_col * (1.0 - 0.18 * waistband[..., None])

    albedo = albedo * (1.0 - underwear[..., None]) + und_col * underwear[..., None]
    z = z + underwear * 1.1
    # Sombra de contacto bajo los bordes de la ropa interior
    ao *= 1.0 - 0.16 * smoothstep(170.0, 173.0, Y) * smoothstep(177.0, 173.0, Y) * smoothstep(44.0, 38.0, np.abs(xw - 130.0))
    ao *= 1.0 - 0.16 * smoothstep(338.0, 341.0, Y) * smoothstep(345.0, 341.0, Y) * smoothstep(46.0, 38.0, np.abs(xw - 130.0))

    # Micro-acabado de maniquí mate de estudio
    rng = np.random.default_rng(42)
    micro = (rng.normal(0.0, 0.008, size=(h, w))).astype(np.float32)
    albedo = np.clip(albedo + micro[..., None], 0.0, 1.0)

    man_img = pbr_shade(
        albedo=albedo,
        height=z,
        alpha=alpha,
        roughness=0.46,
        spec_strength=0.20,
        sss_strength=0.22,
        cobalt_rim=0.16,
        ao=ao,
    )

    # Sombra suave proyectada en el piso debajo de los pies
    shadow_layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sx = w / 260.0
    sy = h / 620.0
    sd = ImageDraw.Draw(shadow_layer)
    sd.ellipse(
        [(130 - 72) * sx, (592 - 12) * sy, (130 + 72) * sx, (592 + 12) * sy],
        fill=(0, 0, 0, 115),
    )
    shadow_layer = shadow_layer.filter(ImageFilter.GaussianBlur(radius=6.0))
    shadow_layer.alpha_composite(man_img)
    return shadow_layer


def fabric_texture(tipo: str, xw: np.ndarray, Y: np.ndarray, seed: int = 10):
    """Genera textura micro-tejido y relieve normal realista según el material de la prenda."""
    h, w = xw.shape
    rng = np.random.default_rng(seed)
    noise = rng.normal(0.0, 1.0, size=(h, w)).astype(np.float32)

    if tipo == "camiseta":
        # Algodón peinado 220g: trama fina vertical + suavidad mate
        tex = 0.018 * np.sin(xw * 5.2) + 0.014 * noise
        bump = 0.25 * np.sin(xw * 5.2)
        rough, spec = 0.78, 0.08
    elif tipo == "camisa":
        # Lino lavado a la piedra: hilos cruzados irregulares (slub) + arrugas suaves
        tex = (
            0.028 * np.sin(xw * 4.4 + np.sin(Y * 0.22))
            + 0.024 * np.sin(Y * 4.8 + np.sin(xw * 0.18))
            + 0.018 * noise
        )
        bump = 0.45 * np.sin(Y * 0.32 + xw * 0.12) + 0.20 * np.sin(xw * 4.4)
        rough, spec = 0.74, 0.10
    elif tipo == "hoodie":
        # Felpa francesa 400g: grano grueso mate
        tex = 0.026 * noise + 0.012 * np.sin(xw * 3.1) * np.sin(Y * 3.1)
        bump = 0.35 * noise * 0.3
        rough, spec = 0.86, 0.05
    elif tipo == "jean":
        # Denim rígido 13 oz: sarga diagonal marcada + sutil desgaste vertical en muslos
        twill = np.sin((xw + Y) * 3.8)
        warp = np.sin(xw * 2.8)
        whisker = 0.075 * np.exp(-((np.abs(xw - 130.0) - 22.0) / 14.0) ** 2) * smoothstep(260, 320, Y) * smoothstep(460, 380, Y)
        tex = 0.032 * twill + 0.018 * warp + whisker + 0.016 * noise
        bump = 0.40 * twill
        rough, spec = 0.82, 0.07
    elif tipo == "pantalon":
        # Gabardina de algodón: sarga fina satinada
        twill = np.sin((xw * 1.4 + Y) * 4.2)
        tex = 0.016 * twill + 0.012 * noise
        bump = 0.18 * twill
        rough, spec = 0.68, 0.12
    elif tipo == "falda":
        # Tejido técnico mate plisado
        tex = 0.012 * noise
        bump = 0.0
        rough, spec = 0.62, 0.15
    elif tipo in ("abrigo", "saco"):
        # Paño de lana / sastrería
        tex = 0.024 * noise + 0.014 * np.sin((xw - Y) * 3.5)
        bump = 0.30 * np.sin((xw - Y) * 3.5)
        rough, spec = 0.80, 0.09
    elif tipo in ("vestido_columna", "vestido_camisero"):
        # Viscosa / popelina
        tex = 0.014 * np.sin(xw * 4.0) + 0.012 * noise
        bump = 0.18 * np.sin(xw * 4.0)
        rough, spec = 0.60, 0.14
    elif tipo == "zapatilla":
        # Lona de algodón trenzada
        tex = 0.028 * np.sin(xw * 5.0) * np.sin(Y * 5.0) + 0.015 * noise
        bump = 0.35 * np.sin(xw * 5.0) * np.sin(Y * 5.0)
        rough, spec = 0.78, 0.10
    else:
        # Cuero vacuno curtido al vegetal (borceguí)
        tex = 0.022 * np.sin(xw * 2.5) * np.cos(Y * 2.5) + 0.014 * noise
        bump = 0.25 * np.sin(xw * 2.5) * np.cos(Y * 2.5)
        rough, spec = 0.36, 0.38

    return tex, bump, rough, spec


def render_garment_pbr(
    tipo: str,
    color_hex: str,
    comp_key: str = "media",
    w: int = 390,
    h: int = 930,
) -> Image.Image:
    """
    Renderiza una prenda 3D realista alineada sobre el maniquí (viewBox 260×620),
    con pliegues gravitacionales reales, cuello/botones/costuras/suelas y sombra de contacto oscura.
    """
    X, Y = make_grid(w, h)
    wf = COMPLEXIONES[comp_key]
    _, z_body, _, _, xw = build_mannequin_fields(X, Y, wf=wf)

    base_rgb = hex_to_rgb01(color_hex)
    tex, bump, rough, spec = fabric_texture(tipo, xw, Y)

    albedo = np.ones((h, w, 3), dtype=np.float32) * base_rgb
    albedo = np.clip(albedo + tex[..., None], 0.0, 1.0)
    ao = np.ones((h, w), dtype=np.float32)

    # Sombra de contacto proyectada por la prenda sobre el cuerpo debajo (se suma fuera del borde)
    contact_shadow = np.zeros((h, w), dtype=np.float32)
    dx = np.abs(xw - 130.0)

    if tipo == "camiseta":
        # Hombro caído (104), manga corta (hasta y=166), torso recto hasta y=236
        d_torso, _ = sd_capsule(xw, Y, 130.0, 118.0, 130.0, 224.0, 49.0, 47.0)
        # Recorte recto en cuello (escote redondo) y dobladillo en y=236
        d_sl_l, _ = sd_capsule(xw, Y, 86.0, 110.0, 52.0, 158.0, 19.0, 17.0)
        d_sl_r, _ = sd_capsule(xw, Y, 174.0, 110.0, 208.0, 158.0, 19.0, 17.0)
        d_gar = smin(d_torso, np.minimum(d_sl_l, d_sl_r), 8.0)
        # Escote redondo
        d_neck_cut = sd_ellipse(xw, Y, 130.0, 91.0, 24.0, 19.0)
        d_gar = np.maximum(d_gar, -d_neck_cut)
        # Dobladillo inferior limpio en y=236
        d_gar = np.maximum(d_gar, Y - 236.0)

        # Pliegues gravitacionales desde axilas y pecho
        folds = (
            2.2 * np.sin((xw - 130.0) * 0.24) * smoothstep(140, 225, Y)
            + 1.6 * np.sin((Y - 140.0) * 0.22 - dx * 0.16) * smoothstep(130, 170, Y) * smoothstep(210, 170, Y)
        )
        z = np.maximum(z_body + 3.2, height_from_sdf(d_gar, 22.0)) + folds + bump

        # Cuello reforzado acanalado
        collar_ring = smoothstep(5.5, 2.0, np.abs(d_neck_cut - 2.2)) * smoothstep(1.0, -1.0, d_gar)
        z += collar_ring * 1.8
        ao *= 1.0 - 0.22 * collar_ring
        # Sombra de contacto oscura debajo del dobladillo y mangas
        contact_shadow = (
            smoothstep(234.0, 237.0, Y) * smoothstep(245.0, 237.0, Y) * smoothstep(48.0, 42.0, dx) * 0.55
        )

    elif tipo == "camisa":
        # Camisa de lino manga larga con cuello camisero, cartera y botones de nácar
        d_torso, _ = sd_capsule(xw, Y, 130.0, 116.0, 130.0, 236.0, 50.0, 48.0)
        d_sl_l, _ = sd_capsule(xw, Y, 84.0, 110.0, 44.0, 256.0, 18.5, 11.5)
        d_sl_r, _ = sd_capsule(xw, Y, 176.0, 110.0, 216.0, 256.0, 18.5, 11.5)
        d_gar = smin(d_torso, np.minimum(d_sl_l, d_sl_r), 7.5)
        d_neck_cut = sd_ellipse(xw, Y, 130.0, 88.0, 19.0, 16.0)
        d_gar = np.maximum(d_gar, -d_neck_cut)
        # Dobladillo curvo camisero en y=246
        curve_hem = 248.0 - 0.0022 * (dx ** 2)
        d_gar = np.maximum(d_gar, Y - curve_hem)

        # Arrugas naturales de lino en torso y codos
        wrinkles = (
            2.0 * np.sin(Y * 0.26 + xw * 0.07) * smoothstep(130, 240, Y)
            + 1.8 * np.sin((Y - 196.0) * 0.45) * smoothstep(50, 75, dx) * np.exp(-((Y - 196.0) / 22.0) ** 2)
        )
        z = np.maximum(z_body + 3.6, height_from_sdf(d_gar, 24.0)) + wrinkles + bump

        # Cartera central + cuello en V con solapas
        placket = smoothstep(4.5, 2.5, dx) * smoothstep(106, 112, Y) * smoothstep(1.0, -1.0, d_gar)
        z += placket * 1.4
        ao *= 1.0 - 0.16 * smoothstep(5.5, 4.0, dx) * smoothstep(2.5, 4.0, dx) * smoothstep(106, 112, Y)
        # Solapas de cuello
        collar_l = smoothstep(100, 104, Y) * smoothstep(122, 116, Y) * smoothstep(4, 10, 130.0 - xw) * smoothstep(32, 24, 130.0 - xw)
        collar_r = smoothstep(100, 104, Y) * smoothstep(122, 116, Y) * smoothstep(4, 10, xw - 130.0) * smoothstep(32, 24, xw - 130.0)
        z += (collar_l + collar_r) * 2.4
        ao *= 1.0 - 0.25 * smoothstep(118, 122, Y) * smoothstep(127, 122, Y) * smoothstep(32, 10, dx)

        # Botones de nácar
        for by in (126.0, 154.0, 182.0, 210.0, 234.0):
            db = np.sqrt((xw - 130.0) ** 2 + (Y - by) ** 2)
            btn = smoothstep(2.6, 1.8, db)
            z += btn * 2.2
            albedo = albedo * (1.0 - btn[..., None]) + np.array([0.96, 0.94, 0.90], dtype=np.float32) * btn[..., None]

        contact_shadow = smoothstep(curve_hem - 1.0, curve_hem + 2.0, Y) * smoothstep(curve_hem + 9.0, curve_hem + 2.0, Y) * smoothstep(49, 42, dx) * 0.55

    elif tipo == "hoodie":
        # Felpa francesa 400g: volumen amplio, capucha 2 paneles, bolsillo canguro, puños acanalados
        d_torso, _ = sd_capsule(xw, Y, 130.0, 116.0, 130.0, 244.0, 54.0, 52.0)
        d_sl_l, _ = sd_capsule(xw, Y, 82.0, 112.0, 42.0, 258.0, 21.0, 13.5)
        d_sl_r, _ = sd_capsule(xw, Y, 178.0, 112.0, 218.0, 258.0, 21.0, 13.5)
        d_hood, _ = sd_capsule(xw, Y, 130.0, 96.0, 130.0, 124.0, 31.0, 35.0)
        d_gar = smin(smin(d_torso, np.minimum(d_sl_l, d_sl_r), 9.0), d_hood, 8.0)
        d_neck_cut = sd_ellipse(xw, Y, 130.0, 82.0, 18.0, 14.0)
        d_gar = np.maximum(d_gar, -d_neck_cut)
        d_gar = np.maximum(d_gar, Y - 254.0)

        folds = 2.6 * np.sin((xw - 130.0) * 0.20) * smoothstep(140, 240, Y)
        z = np.maximum(z_body + 5.0, height_from_sdf(d_gar, 28.0)) + folds + bump

        # Capucha con sombra interior profunda
        hood_shadow = np.exp(-((dx / 28.0) ** 2 + ((Y - 108.0) / 15.0) ** 2))
        z += hood_shadow * 4.5
        ao *= 1.0 - 0.35 * np.exp(-((dx / 20.0) ** 2 + ((Y - 98.0) / 9.0) ** 2))

        # Cordones de capucha
        cord_l = smoothstep(1.6, 0.8, np.abs(xw - 120.0)) * smoothstep(112, 116, Y) * smoothstep(166, 160, Y)
        cord_r = smoothstep(1.6, 0.8, np.abs(xw - 140.0)) * smoothstep(112, 116, Y) * smoothstep(166, 160, Y)
        cords = np.clip(cord_l + cord_r, 0.0, 1.0)
        z += cords * 2.0
        albedo = albedo * (1.0 - 0.35 * cords[..., None]) + np.array([0.85, 0.83, 0.80], dtype=np.float32) * (0.35 * cords[..., None])

        # Bolsillo canguro
        pocket = smoothstep(196, 200, Y) * smoothstep(238, 234, Y) * smoothstep(32, 26, dx)
        z += pocket * 2.4
        ao *= 1.0 - 0.24 * smoothstep(3.5, 0.5, np.abs(dx - 28.0)) * smoothstep(200, 234, Y)

        # Pretina acanalada inferior
        rib_hem = smoothstep(238, 242, Y) * smoothstep(254, 252, Y)
        z += rib_hem * (0.9 * np.sin(xw * 3.0))
        ao *= 1.0 - 0.14 * rib_hem
        contact_shadow = smoothstep(253.0, 256.0, Y) * smoothstep(263.0, 256.0, Y) * smoothstep(52, 46, dx) * 0.60

    elif tipo in ("pantalon", "jean"):
        # Pantalón recto o Jean Noventa de pierna ancha (tiro alto y=220..568)
        ancho_pierna = 25.5 if tipo == "jean" else 23.5
        d_waist, _ = sd_capsule(xw, Y, 130.0, 226.0, 130.0, 296.0, 44.0, 48.0)
        d_leg_l, _ = sd_capsule(xw, Y, 106.0, 290.0, 105.0, 566.0, ancho_pierna, ancho_pierna - 2.5)
        d_leg_r, _ = sd_capsule(xw, Y, 154.0, 290.0, 155.0, 566.0, ancho_pierna, ancho_pierna - 2.5)
        d_gar = smin(d_waist, np.minimum(d_leg_l, d_leg_r), 6.0)
        d_gar = np.maximum(d_gar, 220.0 - Y)
        d_gar = np.maximum(d_gar, Y - 568.0)

        # Pliegues naturales en entrepierna, rodillas (425) y caída vertical
        crease_l = np.exp(-((xw - 106.0) / 5.5) ** 2) * (1.8 if tipo == "pantalon" else 0.7)
        crease_r = np.exp(-((xw - 154.0) / 5.5) ** 2) * (1.8 if tipo == "pantalon" else 0.7)
        knee_folds = 1.6 * np.sin((Y - 425.0) * 0.35) * np.exp(-((Y - 425.0) / 26.0) ** 2)
        z = np.maximum(z_body + 3.4, height_from_sdf(d_gar, 25.0)) + crease_l + crease_r + knee_folds + bump

        # Pretina + bragueta + sombra central entre piernas
        waistband = smoothstep(220, 222, Y) * smoothstep(236, 234, Y)
        z += waistband * 1.6
        ao *= 1.0 - 0.20 * smoothstep(234, 237, Y) * smoothstep(241, 237, Y)
        ao *= 1.0 - 0.32 * np.exp(-((dx / 3.2) ** 2)) * smoothstep(285, 315, Y)

        if tipo == "jean":
            # Botón metálico + costuras contrastadas en hilo tabaco dorado
            dbtn = np.sqrt((xw - 130.0) ** 2 + (Y - 228.0) ** 2)
            btn = smoothstep(3.2, 2.2, dbtn)
            albedo = albedo * (1.0 - btn[..., None]) + np.array([0.74, 0.62, 0.44], dtype=np.float32) * btn[..., None]
            z += btn * 2.2
            # Pespunte lateral punteado (dash 4 4)
            dash = (np.sin(Y * 1.1) > 0.0).astype(np.float32)
            stitch_l = smoothstep(1.3, 0.5, np.abs(xw - 84.5)) * smoothstep(240, 245, Y) * smoothstep(562, 558, Y) * dash
            stitch_r = smoothstep(1.3, 0.5, np.abs(xw - 175.5)) * smoothstep(240, 245, Y) * smoothstep(562, 558, Y) * dash
            stitch_fly = smoothstep(1.3, 0.5, np.abs(xw - 134.0)) * smoothstep(236, 240, Y) * smoothstep(282, 278, Y) * dash
            stitch = np.clip(stitch_l + stitch_r + stitch_fly, 0.0, 1.0) * smoothstep(1.0, -1.0, d_gar)
            gold = np.array([0.82, 0.66, 0.42], dtype=np.float32)
            albedo = albedo * (1.0 - 0.72 * stitch[..., None]) + gold * (0.72 * stitch[..., None])

        contact_shadow = smoothstep(566.0, 569.0, Y) * smoothstep(576.0, 569.0, Y) * (
            smoothstep(24, 18, np.abs(xw - 105.0)) + smoothstep(24, 18, np.abs(xw - 155.0))
        ) * 0.55

    elif tipo == "falda":
        # Falda plisada midi (y=222..396) con 18 pliegues 3D en acordeón permanentes
        t_y = np.clip((Y - 222.0) / (396.0 - 222.0), 0.0, 1.0)
        half_w = 43.0 + 42.0 * (t_y ** 1.12)
        d_gar = np.maximum(dx - half_w, np.maximum(222.0 - Y, Y - 396.0))
        # Borde inferior suavemente curvado
        hem_y = 394.0 + 6.0 * (1.0 - (dx / (half_w + 1e-4)) ** 2)
        d_gar = np.maximum(d_gar, Y - hem_y)

        # Geometría de plisado en cuchillo 3D (abanico radial desde la cintura)
        angle_norm = (xw - 130.0) / (half_w + 1e-4)  # -1 a 1
        pleat_phase = angle_norm * 18.0 * math.pi
        pleat_wave = np.abs((pleat_phase / math.pi) % 2.0 - 1.0) * 2.0 - 1.0  # diente de sierra nítido
        pleat_amp = 4.6 * smoothstep(234.0, 248.0, Y)
        z = height_from_sdf(d_gar, 26.0) + pleat_wave * pleat_amp
        ao *= 1.0 - 0.24 * np.maximum(-pleat_wave, 0.0) * smoothstep(234.0, 248.0, Y)

        # Pretina lisa superior
        waistband = smoothstep(222, 224, Y) * smoothstep(236, 234, Y)
        z += waistband * 1.8
        ao *= 1.0 - 0.16 * waistband
        contact_shadow = smoothstep(hem_y - 1.0, hem_y + 2.0, Y) * smoothstep(hem_y + 10.0, hem_y + 2.0, Y) * smoothstep(half_w, half_w - 6, dx) * 0.45

    elif tipo in ("abrigo", "saco"):
        # Abrigo paño (largo 468) o Saco estructurado (largo 328), ABIERTO al centro para ver el top y pantalón
        largo = 468.0 if tipo == "abrigo" else 328.0
        gap_centro = 14.0 if tipo == "abrigo" else 15.0
        # Panel izquierdo y panel derecho
        d_pan_l, _ = sd_capsule(xw, Y, 90.0, 114.0, 84.0, largo - 8.0, 29.0, 32.0 if tipo == "abrigo" else 28.0)
        d_pan_r, _ = sd_capsule(xw, Y, 170.0, 114.0, 176.0, largo - 8.0, 29.0, 32.0 if tipo == "abrigo" else 28.0)
        d_sl_l, _ = sd_capsule(xw, Y, 74.0, 108.0, 42.0, 262.0, 19.5, 13.0)
        d_sl_r, _ = sd_capsule(xw, Y, 186.0, 108.0, 218.0, 262.0, 19.5, 13.0)
        d_left = smin(d_pan_l, d_sl_l, 7.0)
        d_right = smin(d_pan_r, d_sl_r, 7.0)
        d_gar = np.minimum(d_left, d_right)

        # Abertura central limpia para mostrar camiseta/pantalón debajo
        v_open = gap_centro + 10.0 * smoothstep(140.0, 96.0, Y)
        d_center_cut = dx - v_open
        d_gar = np.maximum(d_gar, -d_center_cut)
        d_gar = np.maximum(d_gar, 94.0 - Y)
        d_gar = np.maximum(d_gar, Y - largo)

        z = np.maximum(z_body + 5.8, height_from_sdf(d_gar, 26.0)) + bump
        # Solapas de muesca con relieve 3D y sombra interior
        lapel = smoothstep(v_open + 14.0, v_open + 10.0, dx) * smoothstep(v_open, v_open + 2.0, dx) * smoothstep(96, 104, Y) * smoothstep(186, 172, Y)
        z += lapel * 3.0
        ao *= 1.0 - 0.25 * smoothstep(3.0, 0.0, np.abs(dx - (v_open + 12.0))) * smoothstep(100, 175, Y)

        # Botones de asta oscuros en el borde izquierdo
        btns_y = (188.0, 248.0, 308.0) if tipo == "abrigo" else (206.0, 256.0)
        for by in btns_y:
            db = np.sqrt((xw - (130.0 - gap_centro - 8.0)) ** 2 + (Y - by) ** 2)
            btn = smoothstep(3.4, 2.4, db)
            z += btn * 2.4
            albedo = albedo * (1.0 - btn[..., None]) + np.array([0.08, 0.07, 0.07], dtype=np.float32) * btn[..., None]

        # Sombra de contacto proyectada hacia adentro sobre la camiseta/pantalón interior
        inner_cast = smoothstep(v_open + 1.0, v_open - 1.0, dx) * smoothstep(v_open - 9.0, v_open - 1.0, dx) * smoothstep(104, 114, Y) * smoothstep(largo, largo - 4, Y)
        contact_shadow = np.clip(inner_cast * 0.62, 0.0, 0.62)

    elif tipo in ("vestido_columna", "vestido_camisero"):
        # Vestido entero midi (y=96..412)
        flare = 50.0 if tipo == "vestido_columna" else 68.0
        t_skirt = np.clip((Y - 208.0) / (412.0 - 208.0), 0.0, 1.0)
        half_w_skirt = 38.0 + (flare - 38.0) * (t_skirt ** 1.05)

        d_bodice, _ = sd_capsule(xw, Y, 130.0, 116.0, 130.0, 206.0, 46.0, 38.0)
        d_sl_l, _ = sd_capsule(xw, Y, 86.0, 110.0, 56.0, 158.0, 17.0, 14.5)
        d_sl_r, _ = sd_capsule(xw, Y, 174.0, 110.0, 204.0, 158.0, 17.0, 14.5)
        d_skirt = np.maximum(dx - half_w_skirt, np.maximum(204.0 - Y, Y - 412.0))
        d_gar = smin(smin(d_bodice, np.minimum(d_sl_l, d_sl_r), 7.0), d_skirt, 8.0)
        d_neck_cut = sd_ellipse(xw, Y, 130.0, 91.0, 22.0, 17.0)
        d_gar = np.maximum(d_gar, -d_neck_cut)
        hem_y = 408.0 + 7.0 * (1.0 - (dx / (flare + 1e-4)) ** 2)
        d_gar = np.maximum(d_gar, Y - hem_y)

        # Pliegues elegantes desde la cintura hacia abajo
        drape = 2.4 * np.sin((xw - 130.0) * 0.22) * smoothstep(205, 390, Y)
        z = np.maximum(z_body + 3.4, height_from_sdf(d_gar, 24.0)) + drape + bump

        # Cintura marcada (y=204..220)
        belt = smoothstep(203, 206, Y) * smoothstep(220, 217, Y) * smoothstep(1.0, -1.0, d_gar)
        if tipo == "vestido_camisero":
            # Cinturón del mismo tejido con nudo central y botonadura completa
            z += belt * 3.0
            ao *= 1.0 - 0.24 * (smoothstep(218, 221, Y) * smoothstep(225, 221, Y))
            knot = np.exp(-(((xw - 130.0) / 7.5) ** 2 + ((Y - 212.0) / 6.5) ** 2))
            z += knot * 3.6
            # Botones de camisa
            for by in (122.0, 150.0, 178.0, 244.0, 282.0, 320.0, 358.0):
                db = np.sqrt((xw - 130.0) ** 2 + (Y - by) ** 2)
                btn = smoothstep(2.4, 1.6, db)
                z += btn * 2.0
                albedo = albedo * (1.0 - btn[..., None]) + np.array([0.94, 0.92, 0.88], dtype=np.float32) * btn[..., None]
        else:
            ao *= 1.0 - 0.16 * belt

        contact_shadow = smoothstep(hem_y - 1.0, hem_y + 2.0, Y) * smoothstep(hem_y + 9.0, hem_y + 2.0, Y) * smoothstep(flare, flare - 6, dx) * 0.50

    elif tipo == "zapatilla":
        # Par de zapatillas de lona vista frontal apoyadas en el piso (y=554..588)
        d_l = sd_ellipse(xw, Y, 106.0, 571.0, 18.5, 13.5)
        d_r = sd_ellipse(xw, Y, 154.0, 571.0, 18.5, 13.5)
        d_gar = np.minimum(d_l, d_r)
        d_gar = np.maximum(d_gar, Y - 586.0)
        z = height_from_sdf(d_gar, 16.0) + bump

        # Suela vulcanizada hueso + puntera reforzada
        sole = smoothstep(576.0, 578.0, Y) * smoothstep(1.0, -1.0, d_gar)
        toecap = (
            (np.exp(-(((xw - 106.0) / 13.0) ** 2 + ((Y - 575.0) / 6.5) ** 2))
             + np.exp(-(((xw - 154.0) / 13.0) ** 2 + ((Y - 575.0) / 6.5) ** 2)))
            * smoothstep(568.0, 572.0, Y)
        )
        rubber = np.clip(sole + toecap * 0.85, 0.0, 1.0)
        rubber_col = np.array([0.95, 0.94, 0.91], dtype=np.float32)
        albedo = albedo * (1.0 - rubber[..., None]) + rubber_col * rubber[..., None]
        # Línea foxing oscura en la suela
        fox = smoothstep(1.2, 0.3, np.abs(Y - 579.5)) * smoothstep(1.0, -1.0, d_gar)
        albedo = albedo * (1.0 - 0.45 * fox[..., None])
        # Cordones cruzados
        for ly in (561.0, 565.0, 569.0):
            lace = smoothstep(1.1, 0.3, np.abs(Y - ly)) * (
                smoothstep(7.0, 5.0, np.abs(xw - 106.0)) + smoothstep(7.0, 5.0, np.abs(xw - 154.0))
            )
            z += lace * 1.4
            albedo = albedo * (1.0 - 0.8 * lace[..., None]) + np.array([0.97, 0.96, 0.94], dtype=np.float32) * (0.8 * lace[..., None])

        contact_shadow = smoothstep(584.0, 587.0, Y) * smoothstep(594.0, 587.0, Y) * (
            smoothstep(22, 14, np.abs(xw - 106.0)) + smoothstep(22, 14, np.abs(xw - 154.0))
        ) * 0.65

    else:
        # Borceguí de cuero vacuno con caña al tobillo y suela de goma cosida (y=516..588)
        d_sh_l, _ = sd_capsule(xw, Y, 108.0, 522.0, 107.0, 568.0, 13.5, 16.5)
        d_sh_r, _ = sd_capsule(xw, Y, 152.0, 522.0, 153.0, 568.0, 13.5, 16.5)
        d_toe_l = sd_ellipse(xw, Y, 106.0, 571.0, 19.0, 14.0)
        d_toe_r = sd_ellipse(xw, Y, 154.0, 571.0, 19.0, 14.0)
        d_gar = np.minimum(smin(d_sh_l, d_toe_l, 5.0), smin(d_sh_r, d_toe_r, 5.0))
        d_gar = np.maximum(d_gar, 516.0 - Y)
        d_gar = np.maximum(d_gar, Y - 588.0)
        z = height_from_sdf(d_gar, 18.0) + bump

        # Suela gruesa negra de goma cosida con muescas
        sole = smoothstep(575.0, 577.5, Y) * smoothstep(1.0, -1.0, d_gar)
        albedo = albedo * (1.0 - sole[..., None]) + np.array([0.08, 0.08, 0.09], dtype=np.float32) * sole[..., None]
        # Pespunte welt sobre la suela
        welt = smoothstep(1.1, 0.3, np.abs(Y - 576.0)) * (np.sin(xw * 1.8) > 0.0) * smoothstep(1.0, -1.0, d_gar)
        albedo = albedo * (1.0 - 0.6 * welt[..., None]) + np.array([0.75, 0.58, 0.36], dtype=np.float32) * (0.6 * welt[..., None])
        # Cordones en empeine
        for ly in (528.0, 536.0, 544.0, 552.0, 560.0):
            lace = smoothstep(1.1, 0.3, np.abs(Y - ly)) * (
                smoothstep(6.0, 4.0, np.abs(xw - 107.0)) + smoothstep(6.0, 4.0, np.abs(xw - 153.0))
            )
            z += lace * 1.5
            albedo = albedo * (1.0 - 0.7 * lace[..., None]) + np.array([0.12, 0.11, 0.11], dtype=np.float32) * (0.7 * lace[..., None])

        contact_shadow = smoothstep(586.0, 589.0, Y) * smoothstep(596.0, 589.0, Y) * (
            smoothstep(23, 15, np.abs(xw - 106.0)) + smoothstep(23, 15, np.abs(xw - 154.0))
        ) * 0.70

    alpha = smoothstep(1.0, -1.0, d_gar)
    gar_img = pbr_shade(
        albedo=albedo,
        height=z,
        alpha=alpha,
        roughness=rough,
        spec_strength=spec,
        sss_strength=0.05,
        cobalt_rim=0.10,
        ao=ao,
    )

    # Componer sombra de contacto oscura por debajo de la prenda
    if np.max(contact_shadow) > 0.01:
        sh_rgba = np.zeros((h, w, 4), dtype=np.uint8)
        sh_rgba[..., 3] = (np.clip(contact_shadow * (1.0 - alpha), 0.0, 0.75) * 255.0).astype(np.uint8)
        sh_img = Image.fromarray(sh_rgba, mode="RGBA").filter(ImageFilter.GaussianBlur(radius=2.2))
        sh_img.alpha_composite(gar_img)
        return sh_img

    return gar_img


def render_studio_scene_pbr():
    """Genera escena/fondo-probador@3x.webp y piso@3x.webp con cemento pulido y luz cenital cobalto."""
    w, h = 720, 1200
    xs = np.linspace(-1.0, 1.0, w, dtype=np.float32)
    ys = np.linspace(0.0, 1.0, h, dtype=np.float32)
    X, Y = np.meshgrid(xs, ys)

    rng = np.random.default_rng(7)
    concrete_grain = rng.normal(0.0, 0.012, size=(h, w)).astype(np.float32)

    # Fondo pared oscura (#0B0B0C a #18181D) con degradado suave cenital
    wall = np.zeros((h, w, 3), dtype=np.float32)
    base_v = 0.043 + 0.045 * np.exp(-((X / 0.85) ** 2 + ((Y - 0.38) / 0.52) ** 2))
    wall[..., 0] = base_v + concrete_grain * 0.5
    wall[..., 1] = base_v + concrete_grain * 0.5
    wall[..., 2] = base_v + 0.010 + concrete_grain * 0.5

    # Piso de cemento pulido desde y = 0.76 hacia abajo con línea de horizonte suave
    floor_mask = smoothstep(0.74, 0.78, Y)
    horizon_ao = 1.0 - 0.45 * np.exp(-((Y - 0.76) / 0.018) ** 2)
    wall *= horizon_ao[..., None]

    # Textura sutil de cemento pulido en perspectiva sobre el piso
    floor_tex = 0.016 * np.sin(X * 18.0 + Y * 40.0) * concrete_grain * 12.0 + concrete_grain
    wall += (floor_mask * floor_tex)[..., None]

    # Rebote cenital cobalto (#4B5BFF) sobre el piso pulido + leve cono superior
    cobalt = np.array([0.294, 0.357, 1.0], dtype=np.float32)
    floor_glow = np.exp(-((X / 0.68) ** 2 + ((Y - 0.90) / 0.16) ** 2)) * floor_mask * 0.28
    top_cone = np.exp(-((X / 0.55) ** 2 + (Y / 0.42) ** 2)) * 0.06
    wall += (floor_glow + top_cone)[..., None] * cobalt

    # Rejilla arquitectónica vertical sutil integrada en la pared del set
    for gx in np.linspace(-0.75, 0.75, 7):
        line = np.exp(-((X - gx) / 0.0035) ** 2) * (1.0 - floor_mask) * 0.032
        wall += line[..., None]

    rgb = (np.clip(wall, 0.0, 1.0) * 255.0).astype(np.uint8)
    Image.fromarray(rgb, mode="RGB").save(
        os.path.join(ASSETS, "escena", "fondo-probador@3x.webp"), "WEBP", quality=92
    )

    # Piso aislado con alfa
    floor_rgba = np.zeros((h, w, 4), dtype=np.uint8)
    floor_rgba[..., :3] = rgb
    floor_rgba[..., 3] = (np.clip(floor_mask, 0.0, 1.0) * 255.0).astype(np.uint8)
    Image.fromarray(floor_rgba, mode="RGBA").save(
        os.path.join(ASSETS, "escena", "piso@3x.webp"), "WEBP", quality=90
    )


def main():
    print("Renderizando escena PBR de estudio...")
    render_studio_scene_pbr()

    print("Renderizando maniquíes 3D PBR (4 tonos × 4 complexiones)...")
    mannequins_cache = {}
    for tono in TONOS:
        for comp in COMPLEXIONES:
            im = render_mannequin_pbr(tono, comp, w=320, h=764)
            mannequins_cache[(tono, comp)] = im
            im.save(os.path.join(ASSETS, "figura", f"maniqui_{tono}_{comp}.webp"), "WEBP", quality=86)
            # @2x y @3x PNG optimizados (presupuesto < 25 MB)
            im.quantize(colors=256).save(os.path.join(ASSETS, "figura", f"maniqui_{tono}_{comp}@2x.png"), "PNG", optimize=True)
            im3x = im.resize((440, 1050), Image.Resampling.LANCZOS)
            im3x.quantize(colors=256).save(os.path.join(ASSETS, "figura", f"maniqui_{tono}_{comp}@3x.png"), "PNG", optimize=True)

    # Guía de puntos de referencia sobre el maniquí medio PBR
    guia_base = mannequins_cache[("medio", "media")].copy()
    gw, gh = guia_base.size
    canvas = Image.new("RGBA", (gw + 160, gh), (11, 11, 12, 255))
    canvas.alpha_composite(guia_base, (0, 0))
    gd = ImageDraw.Draw(canvas)
    for y_ref, lbl in [
        (104, "HOMBRO · 104"), (140, "AXILA · 140"), (200, "CINTURA · 200"),
        (268, "CADERA · 268"), (306, "ENTREPIERNA · 306"), (425, "RODILLA · 425"), (565, "TOBILLO · 565"),
    ]:
        y = int(round(y_ref * gh / 620.0))
        gd.line([(12, y), (gw + 10, y)], fill=(75, 91, 255, 220), width=2)
        gd.text((gw + 16, y - 6), lbl, fill=(237, 231, 223, 255))
    canvas.save(os.path.join(ASSETS, "figura", "guia-puntos.png"), "PNG", optimize=True)

    print("Renderizando las 12 prendas × 3 colores × 4 complexiones en 3D PBR...")
    neutro_top = render_garment_pbr("camiseta", "#E8E2D8", "media", w=320, h=764)
    neutro_bot = render_garment_pbr("pantalon", "#23242A", "media", w=320, h=764)
    contact_cells = []

    for prod in PRODUCTOS:
        pid = prod.get("slug", prod["id"])
        tipo = prod["tipo"]
        for ci, (cname, chex) in enumerate(prod["colores"]):
            g_med = render_garment_pbr(tipo, chex, "media", w=320, h=764)
            g_med.save(os.path.join(ASSETS, "prendas", "sueltas", f"{pid}_c{ci}.webp"), "WEBP", quality=86)

            for comp in COMPLEXIONES:
                g = g_med if comp == "media" else render_garment_pbr(tipo, chex, comp, w=320, h=764)
                g.save(os.path.join(ASSETS, "prendas", "puestas", f"{pid}_c{ci}_{comp}.webp"), "WEBP", quality=84)

                for tono in TONOS:
                    comp_im = mannequins_cache[(tono, comp)].copy()
                    comp_im.alpha_composite(g)
                    comp_im.resize((220, 524), Image.Resampling.LANCZOS).save(
                        os.path.join(ASSETS, "prendas", "puestas", f"{pid}_c{ci}_{tono}_{comp}.webp"),
                        "WEBP",
                        quality=78,
                    )

                    if tono == "medio" and comp == "media":
                        cell = mannequins_cache[("medio", "media")].copy()
                        if prod["ranura"] != "entero":
                            if prod["ranura"] != "bottom":
                                cell.alpha_composite(neutro_bot)
                            if prod["ranura"] != "top":
                                cell.alpha_composite(neutro_top)
                        cell.alpha_composite(g)
                        contact_cells.append((f"{prod['nombre']} ({cname})", cell))

    # Hoja de contacto 6x6 = 36 prendas sobre maniquí medio PBR
    cols, rows = 6, 6
    cw, ch = 190, 420
    sheet = Image.new("RGBA", (cols * cw, rows * ch), (11, 11, 12, 255))
    sd = ImageDraw.Draw(sheet)
    for idx, (title, cell_img) in enumerate(contact_cells):
        c, r = idx % cols, idx // cols
        x0, y0 = c * cw, r * ch
        sd.rectangle([x0 + 4, y0 + 4, x0 + cw - 4, y0 + ch - 4], fill=(20, 20, 22, 255), outline=(39, 39, 44, 255))
        thumb = cell_img.resize((164, 386), Image.Resampling.LANCZOS)
        sheet.alpha_composite(thumb, (x0 + 13, y0 + 6))
        sd.text((x0 + 10, y0 + ch - 22), title[:24], fill=(237, 231, 223, 255))
    sheet.save(os.path.join(ASSETS, "figura", "hoja-contacto.webp"), "WEBP", quality=90)

    print("Renderizando giro 3D PBR de 24 fotogramas...")
    for tono in TONOS:
        for i in range(24):
            deg = i * 15.0
            frame = render_mannequin_pbr(tono, "media", w=260, h=620, yaw_deg=deg)
            frame.save(os.path.join(ASSETS, "giro", f"giro_{tono}_{i:02d}.webp"), "WEBP", quality=84)
            if tono == "medio":
                frame.save(os.path.join(ASSETS, "giro", f"giro_{i:02d}.webp"), "WEBP", quality=84)

    print("Renderizado 3D PBR de Silueta completado.")


if __name__ == "__main__":
    main()
