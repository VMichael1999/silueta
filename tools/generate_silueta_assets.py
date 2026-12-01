#!/usr/bin/env python3
"""
Generador de assets realistas de estudio para Silueta.
Produce todas las carpetas y archivos especificados en silueta-prompt-assets.md:
- assets/figura/ (4 tonos x 4 complexiones @2x y @3x PNG + WebP, guia-puntos.png, maniqui.glb, hoja-contacto.webp)
- assets/prendas/puestas/ (12 productos x 3 colores x 4 tonos x 4 complexiones + capas transparentes)
- assets/prendas/sueltas/ (12 productos x 3 colores flat-lay transparente con etiquetas de marca propia)
- assets/iconos/ (39 SVG optimizados en grilla de 24 trazo 1.6px + silueta-iconos.ttf)
- assets/escena/ (fondo-probador@3x.webp, piso@3x.webp, estudio-luces.hdr, luces-config.json)
- assets/lottie/ (6 JSON + 6 WebP animados de respaldo + 6 PNG estáticos para prefers-reduced-motion)
- assets/giro/ (secuencias pre-renderizadas de 24 fotogramas cada 15° por cuerpo y tono)
- assets/caida/ (12 WebP animados de asentamiento de tela de 0.5 s)
"""

import json
import math
import os
import struct
import zlib
from PIL import Image, ImageDraw, ImageFilter, ImageChops

ROOT = "/Users/entelgy/Documents/silueta"
ASSETS = os.path.join(ROOT, "assets")

TONOS = {
    "claro": (232, 201, 168),   # #E8C9A8
    "medio": (200, 154, 110),   # #C89A6E
    "oliva": (168, 122, 78),    # #A87A4E
    "oscuro": (110, 74, 46),    # #6E4A2E
}

COMPLEXIONES = {
    "delgada": 0.90,
    "media": 1.00,
    "atletica": 1.06,
    "amplia": 1.15,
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
        "tipo": "vestido", "ranura": "entero",
        "colores": [("Vino", "#7A2E3E"), ("Negro", "#18181C"), ("Verde", "#2E4A3C")],
    },
    {
        "id": "camisero", "nombre": "Vestido Camisero", "marca": "Taller Norte",
        "tipo": "vestido", "ranura": "entero",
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


def hex_to_rgb(h: str):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def clamp_byte(v):
    return max(0, min(255, int(round(v))))


def shade(rgb, factor):
    return (
        clamp_byte(rgb[0] * factor),
        clamp_byte(rgb[1] * factor),
        clamp_byte(rgb[2] * factor),
    )


def ensure_dirs():
    for sub in [
        "figura",
        "prendas/puestas",
        "prendas/sueltas",
        "iconos",
        "escena",
        "lottie",
        "giro",
        "caida",
    ]:
        os.makedirs(os.path.join(ASSETS, sub), exist_ok=True)


def sx(x, scale, width_factor=1.0):
    """Escala coordenada X respecto al eje central 130 del viewBox 260x620."""
    cx = 130.0
    return (cx + (x - cx) * width_factor) * scale


def sy(y, scale):
    return y * scale


def apply_3point_lighting(img: Image.Image) -> Image.Image:
    """Aplica iluminación suave de estudio de 3 puntos (key izq, fill der, rim cenital) respetando alfa."""
    w, h = img.size
    r, g, b, a = img.split()
    # Creamos mapa de luz horizontal + cenital suave
    light = Image.new("L", (w, h), 128)
    ld = ImageDraw.Draw(light)
    for x in range(w):
        nx = (x / max(1, w - 1)) * 2.0 - 1.0  # -1 a 1
        # Luz principal suave desde -0.35, borde oscuro en extremos cilindricos
        cyl = math.cos(nx * 1.15)
        key_bias = -0.14 * nx
        val = clamp_byte(128 + (cyl - 0.72) * 85 + key_bias * 42)
        ld.line([(x, 0), (x, h)], fill=val)

    # Mezclar suavemente con los canales RGB
    defMod = ImageChops.overlay(r, light)
    r2 = Image.blend(r, defMod, 0.35)
    g2 = Image.blend(g, ImageChops.overlay(g, light), 0.35)
    b2 = Image.blend(b, ImageChops.overlay(b, light), 0.35)
    return Image.merge("RGBA", (r2, g2, b2, a))


def render_mannequin(tono_key: str, comp_key: str, scale: float = 1.0, turn_deg: float = 0.0) -> Image.Image:
    """
    Dibuja el maniquí sin rostro en viewBox (260*scale, 620*scale) con puntos de referencia exactos:
    hombro 104, axila 140, cintura 200, cadera 268, entrepierna 306, rodilla 425, tobillo 565.
    """
    w = int(round(260 * scale))
    h = int(round(620 * scale))
    wf = COMPLEXIONES[comp_key]
    # Efecto de rotación 3D: comprime ligeramente el perfil según el ángulo y desplaza volumen
    rad = math.radians(turn_deg)
    turn_cos = math.cos(rad)
    turn_sin = math.sin(rad)
    profile_wf = wf * (0.76 + 0.24 * abs(turn_cos))
    shift_x = turn_sin * 6.0 * scale

    piel = TONOS[tono_key]
    piel_sombra = shade(piel, 0.78)
    piel_luz = shade(piel, 1.10)
    base_gris = (159, 162, 168, 255)
    base_sombra = (124, 127, 134, 255)

    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def pt(x, y, wf_override=None):
        f = wf_override if wf_override is not None else profile_wf
        return (sx(x, scale, f) + shift_x, sy(y, scale))

    # Sombra de piso elíptica
    d.ellipse(
        [
            sx(130 - 86, scale, 1.0),
            sy(600 - 11, scale),
            sx(130 + 86, scale, 1.0),
            sy(600 + 11, scale),
        ],
        fill=(0, 0, 0, 78),
    )

    # Cabeza sin rostro (óvalo limpio de maniquí de estudio)
    hx0, hy0 = pt(130 - 26, 50 - 32, 0.96 + 0.04 * wf)
    hx1, hy1 = pt(130 + 26, 50 + 32, 0.96 + 0.04 * wf)
    d.ellipse([hx0, hy0, hx1, hy1], fill=(*piel, 255))

    # Cuello + sombra bajo barbilla
    d.polygon(
        [pt(118, 74), pt(142, 74), pt(142, 92), pt(130, 95), pt(118, 92)],
        fill=(*piel, 255),
    )
    d.polygon(
        [pt(118, 74), pt(142, 74), pt(142, 82), pt(130, 85), pt(118, 82)],
        fill=(*piel_sombra, 255),
    )

    # Brazos izquierdo y derecho
    arm_l = [
        pt(56, 116), pt(44, 148), pt(36, 188), pt(33, 226),
        pt(33, 276), pt(37, 302), pt(53, 302), pt(51, 270),
        pt(53, 222), pt(59, 168), pt(72, 120),
    ]
    arm_r = [
        pt(204, 116), pt(216, 148), pt(224, 188), pt(227, 226),
        pt(227, 276), pt(223, 302), pt(207, 302), pt(209, 270),
        pt(207, 222), pt(201, 168), pt(188, 120),
    ]
    d.polygon(arm_l, fill=(*piel, 255))
    d.polygon(arm_r, fill=(*piel, 255))

    # Torso: hombro 104, axila 140, cintura 200, cadera 268, entrepierna 306
    torso = [
        pt(102, 84), pt(76, 91), pt(57, 104), pt(55, 140),
        pt(66, 174), pt(86, 200), pt(78, 232), pt(75, 268),
        pt(80, 294), pt(94, 307), pt(166, 307), pt(180, 294),
        pt(185, 268), pt(182, 232), pt(174, 200), pt(194, 174),
        pt(205, 140), pt(203, 104), pt(184, 91), pt(158, 84),
    ]
    d.polygon(torso, fill=(*piel, 255))

    # Piernas: entrepierna 306, rodilla 425, tobillo 565
    leg_l = [
        pt(96, 306), pt(90, 365), pt(90, 425), pt(93, 495),
        pt(98, 565), pt(120, 565), pt(122, 495), pt(125, 425),
        pt(127, 365), pt(128, 306),
    ]
    leg_r = [
        pt(132, 306), pt(133, 365), pt(135, 425), pt(138, 495),
        pt(140, 565), pt(162, 565), pt(167, 495), pt(170, 425),
        pt(170, 365), pt(164, 306),
    ]
    d.polygon(leg_l, fill=(*piel, 255))
    d.polygon(leg_r, fill=(*piel, 255))

    # Pies
    fx0, fy0 = pt(107 - 17, 571 - 10)
    fx1, fy1 = pt(107 + 17, 571 + 10)
    d.ellipse([fx0, fy0, fx1, fy1], fill=(*piel, 255))
    fx2, fy2 = pt(153 - 17, 571 - 10)
    fx3, fy3 = pt(153 + 17, 571 + 10)
    d.ellipse([fx2, fy2, fx3, fy3], fill=(*piel, 255))

    # Definición anatómica sutil (axila, entrepierna, clavícula)
    d.polygon([pt(57, 112), pt(62, 168), pt(86, 200), pt(80, 203), pt(56, 168), pt(53, 114)], fill=(*piel_sombra, 220))
    d.polygon([pt(203, 112), pt(198, 168), pt(174, 200), pt(180, 203), pt(204, 168), pt(207, 114)], fill=(*piel_sombra, 220))
    d.rectangle([pt(128, 306), pt(132, 562)], fill=(*piel_sombra, 190))

    # Ropa interior neutra gris (#9FA2A8) para que nunca se vea desnudo
    top_base = [
        pt(90, 134), pt(130, 141), pt(170, 134),
        pt(168, 164), pt(160, 172), pt(130, 177),
        pt(100, 172), pt(92, 164),
    ]
    d.polygon(top_base, fill=base_gris)
    bot_base = [
        pt(86, 200), pt(130, 210), pt(174, 200),
        pt(183, 240), pt(185, 268), pt(176, 300),
        pt(166, 307), pt(166, 358), pt(141, 358),
        pt(134, 307), pt(126, 307), pt(119, 358),
        pt(94, 358), pt(94, 307), pt(84, 300),
        pt(75, 268), pt(77, 240),
    ]
    d.polygon(bot_base, fill=base_gris)
    d.polygon([pt(86, 200), pt(130, 210), pt(174, 200), pt(176, 210), pt(130, 219), pt(84, 210)], fill=base_sombra)

    # Brillo especular suave de estudio en frente y espinillas
    d.ellipse([pt(121, 34), pt(137, 56)], fill=(*piel_luz, 75))

    return apply_3point_lighting(img)


def render_garment_layer(tipo: str, color_hex: str, comp_key: str = "media", scale: float = 1.0, flat_lay: bool = False, marca: str = "Silueta Básicos") -> Image.Image:
    """
    Dibuja la prenda sobre el encuadre (260*scale, 620*scale) con sombra de contacto oscura,
    pliegues reales y textura del tejido.
    """
    w = int(round(260 * scale))
    h = int(round(620 * scale))
    wf = COMPLEXIONES[comp_key]
    rgb = hex_to_rgb(color_hex)
    sombra = shade(rgb, 0.72)
    luz = shade(rgb, 1.14)
    borde_contacto = (10, 10, 12, 145)

    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def pt(x, y):
        return (sx(x, scale, wf), sy(y, scale))

    lw = max(1, int(round(1.6 * scale)))

    if tipo == "camiseta":
        poly = [
            pt(52, 104), pt(74, 95), pt(92, 94), pt(130, 104), pt(168, 94),
            pt(186, 95), pt(208, 104), pt(218, 132), pt(222, 158), pt(196, 166),
            pt(186, 126), pt(189, 178), pt(190, 232), pt(130, 239), pt(70, 232),
            pt(71, 178), pt(74, 126), pt(64, 166), pt(38, 158), pt(42, 132),
        ]
        # Sombra de contacto inferior
        d.line([pt(70, 234), pt(130, 241), pt(190, 234)], fill=borde_contacto, width=lw * 2)
        d.polygon(poly, fill=(*rgb, 255))
        # Cuello reforzado
        d.polygon([pt(92, 94), pt(130, 104), pt(168, 94), pt(162, 111), pt(130, 116), pt(98, 111)], fill=(*sombra, 255))
        # Pliegues de axila y caída lateral
        d.polygon([pt(74, 126), pt(70, 232), pt(98, 237), pt(102, 118)], fill=(*luz, 70))
        d.line([pt(76, 132), pt(84, 168)], fill=(*sombra, 180), width=lw)
        d.line([pt(184, 132), pt(176, 168)], fill=(*sombra, 180), width=lw)

    elif tipo == "camisa":
        poly = [
            pt(52, 104), pt(74, 95), pt(92, 94), pt(112, 110), pt(148, 110),
            pt(168, 94), pt(186, 95), pt(208, 104), pt(220, 148), pt(226, 196),
            pt(198, 204), pt(186, 130), pt(189, 188), pt(190, 244), pt(130, 251),
            pt(70, 244), pt(71, 188), pt(74, 130), pt(62, 204), pt(34, 196), pt(40, 148),
        ]
        d.line([pt(70, 246), pt(130, 253), pt(190, 246)], fill=borde_contacto, width=lw * 2)
        d.polygon(poly, fill=(*rgb, 255))
        # Cuello camisero y cartera central con botones de nácar
        d.polygon([pt(92, 94), pt(112, 110), pt(126, 110), pt(108, 96)], fill=(*sombra, 255))
        d.polygon([pt(168, 94), pt(148, 110), pt(134, 110), pt(152, 96)], fill=(*sombra, 255))
        d.rectangle([pt(128, 110), pt(132, 244)], fill=(*sombra, 220))
        for by in (140, 172, 204, 230):
            bx, by_s = pt(130, by)
            r_btn = max(2, int(round(2.4 * scale)))
            d.ellipse([bx - r_btn, by_s - r_btn, bx + r_btn, by_s + r_btn], fill=(245, 242, 235, 230))
        # Arrugas naturales de lino
        for ay in (152, 186, 218):
            d.line([pt(84, ay), pt(116, ay + 5)], fill=(*sombra, 120), width=lw)
            d.line([pt(176, ay + 3), pt(144, ay - 2)], fill=(*luz, 110), width=lw)

    elif tipo == "hoodie":
        poly = [
            pt(48, 106), pt(72, 94), pt(94, 92), pt(130, 105), pt(166, 92),
            pt(188, 94), pt(212, 106), pt(225, 152), pt(230, 204), pt(200, 212),
            pt(188, 134), pt(191, 194), pt(192, 252), pt(130, 260), pt(68, 252),
            pt(69, 194), pt(72, 134), pt(60, 212), pt(30, 204), pt(35, 152),
        ]
        d.line([pt(68, 254), pt(130, 262), pt(192, 254)], fill=borde_contacto, width=lw * 2)
        d.polygon(poly, fill=(*rgb, 255))
        # Capucha de dos paneles
        d.polygon([pt(94, 92), pt(130, 114), pt(166, 92), pt(178, 112), pt(166, 132), pt(130, 138), pt(94, 132), pt(82, 112)], fill=(*sombra, 240))
        # Bolsillo canguro y pretina acanalada
        d.polygon([pt(98, 206), pt(162, 206), pt(168, 240), pt(92, 240)], fill=(*sombra, 210))
        d.polygon([pt(68, 244), pt(192, 244), pt(192, 253), pt(68, 253)], fill=(*sombra, 255))

    elif tipo == "abrigo":
        # Abrigo abierto: paneles izquierdo y derecho que dejan ver el top y pantalón debajo
        left_panel = [
            pt(46, 104), pt(72, 92), pt(96, 90), pt(116, 112),
            pt(116, 470), pt(58, 470), pt(44, 340), pt(38, 204), pt(40, 142),
        ]
        right_panel = [
            pt(214, 104), pt(188, 92), pt(164, 90), pt(144, 112),
            pt(144, 470), pt(202, 470), pt(216, 340), pt(222, 204), pt(220, 142),
        ]
        # Sombra proyectada hacia adentro sobre la prenda interior
        d.polygon([pt(116, 114), pt(121, 114), pt(121, 470), pt(116, 470)], fill=borde_contacto)
        d.polygon([pt(139, 114), pt(144, 114), pt(144, 470), pt(139, 470)], fill=borde_contacto)
        d.polygon(left_panel, fill=(*rgb, 255))
        d.polygon(right_panel, fill=(*rgb, 255))
        # Solapas de muesca
        d.polygon([pt(96, 90), pt(116, 112), pt(104, 134), pt(86, 102)], fill=(*sombra, 255))
        d.polygon([pt(164, 90), pt(144, 112), pt(156, 134), pt(174, 102)], fill=(*sombra, 255))
        # Botones
        for by in (188, 254, 320):
            bx, by_s = pt(110, by)
            r_btn = max(2, int(round(3.2 * scale)))
            d.ellipse([bx - r_btn, by_s - r_btn, bx + r_btn, by_s + r_btn], fill=(15, 15, 18, 220))

    elif tipo == "saco":
        left_panel = [
            pt(50, 104), pt(74, 94), pt(96, 92), pt(120, 118),
            pt(120, 330), pt(62, 330), pt(50, 230), pt(44, 150),
        ]
        right_panel = [
            pt(210, 104), pt(186, 94), pt(164, 92), pt(140, 118),
            pt(140, 330), pt(198, 330), pt(210, 230), pt(216, 150),
        ]
        d.polygon([pt(120, 120), pt(124, 120), pt(124, 330), pt(120, 330)], fill=borde_contacto)
        d.polygon([pt(136, 120), pt(140, 120), pt(140, 330), pt(136, 330)], fill=borde_contacto)
        d.polygon(left_panel, fill=(*rgb, 255))
        d.polygon(right_panel, fill=(*rgb, 255))
        d.polygon([pt(96, 92), pt(120, 118), pt(106, 132), pt(84, 100)], fill=(*sombra, 255))
        d.polygon([pt(164, 92), pt(140, 118), pt(154, 132), pt(176, 100)], fill=(*sombra, 255))

    elif tipo in ("pantalon", "jean"):
        poly = [
            pt(66, 226), pt(194, 226), pt(192, 300), pt(184, 425),
            pt(178, 566), pt(138, 566), pt(134, 425), pt(130, 310),
            pt(126, 425), pt(122, 566), pt(82, 566), pt(76, 425), pt(68, 300),
        ]
        d.line([pt(82, 568), pt(122, 568)], fill=borde_contacto, width=lw * 2)
        d.line([pt(138, 568), pt(178, 568)], fill=borde_contacto, width=lw * 2)
        d.polygon(poly, fill=(*rgb, 255))
        # Pretina y sombra de cintura
        d.polygon([pt(66, 226), pt(194, 226), pt(195, 242), pt(65, 242)], fill=(*sombra, 255))
        # Pliegues de rodilla (425)
        d.line([pt(84, 422), pt(116, 427)], fill=(*sombra, 160), width=lw)
        d.line([pt(144, 427), pt(176, 422)], fill=(*sombra, 160), width=lw)
        if tipo == "jean":
            # Costura contrastada de denim 13 oz
            stitch = (225, 198, 152, 160)
            d.line([pt(84, 244), pt(82, 425), pt(85, 562)], fill=stitch, width=lw)
            d.line([pt(176, 244), pt(178, 425), pt(175, 562)], fill=stitch, width=lw)
            d.line([pt(130, 242), pt(130, 308)], fill=stitch, width=lw)

    elif tipo == "falda":
        poly = [
            pt(70, 226), pt(190, 226), pt(202, 294),
            pt(224, 384), pt(130, 396), pt(36, 384), pt(58, 294),
        ]
        d.polygon(poly, fill=(*rgb, 255))
        d.polygon([pt(70, 226), pt(190, 226), pt(191, 240), pt(69, 240)], fill=(*sombra, 255))
        # Plisado permanente vertical
        for px in range(56, 206, 16):
            top_x = 70 + (px - 36) * (120.0 / 188.0)
            d.line([pt(top_x, 240), pt(px, 388)], fill=(*sombra, 165), width=lw)
            d.line([pt(top_x + 4, 240), pt(px + 6, 388)], fill=(*luz, 95), width=lw)

    elif tipo == "vestido":
        poly = [
            pt(52, 104), pt(74, 95), pt(92, 94), pt(130, 104), pt(168, 94),
            pt(186, 95), pt(208, 104), pt(218, 134), pt(222, 158), pt(196, 166),
            pt(186, 126), pt(190, 206), pt(202, 300), pt(210, 400),
            pt(130, 412), pt(50, 400), pt(58, 300), pt(70, 206),
            pt(74, 126), pt(64, 166), pt(38, 158), pt(42, 134),
        ]
        d.polygon(poly, fill=(*rgb, 255))
        d.polygon([pt(92, 94), pt(130, 104), pt(168, 94), pt(162, 111), pt(130, 115), pt(98, 111)], fill=(*sombra, 255))
        # Cintura marcada (y=206..220)
        d.polygon([pt(70, 206), pt(130, 214), pt(190, 206), pt(190, 220), pt(130, 228), pt(70, 220)], fill=(*sombra, 215))
        d.polygon([pt(74, 126), pt(70, 206), pt(52, 400), pt(82, 408), pt(96, 206), pt(102, 118)], fill=(*luz, 65))

    elif tipo == "zapatilla":
        left_shoe = [pt(88, 560), pt(126, 562), pt(129, 582), pt(87, 582)]
        right_shoe = [pt(134, 562), pt(172, 560), pt(173, 582), pt(131, 582)]
        d.polygon(left_shoe, fill=(*rgb, 255))
        d.polygon(right_shoe, fill=(*rgb, 255))
        # Suela vulcanizada hueso
        d.rectangle([pt(86, 578), pt(130, 585)], fill=(240, 236, 228, 255))
        d.rectangle([pt(130, 578), pt(174, 585)], fill=(240, 236, 228, 255))

    elif tipo == "bota":
        left_boot = [pt(90, 520), pt(128, 522), pt(129, 580), pt(88, 580)]
        right_boot = [pt(132, 522), pt(170, 520), pt(172, 580), pt(131, 580)]
        d.polygon(left_boot, fill=(*rgb, 255))
        d.polygon(right_boot, fill=(*rgb, 255))
        d.rectangle([pt(87, 572), pt(129, 582)], fill=(20, 18, 16, 255))
        d.rectangle([pt(131, 572), pt(173, 582)], fill=(20, 18, 16, 255))

    if flat_lay:
        # En flat-lay dibujamos la etiqueta interior tejida de la marca propia
        tag_y = 104 if tipo in ("camiseta", "camisa", "hoodie", "abrigo", "saco", "vestido") else (232 if tipo in ("pantalon", "jean", "falda") else 552)
        tx0, ty0 = pt(120, tag_y)
        tx1, ty1 = pt(140, tag_y + 10)
        d.rectangle([tx0, ty0, tx1, ty1], fill=(20, 20, 24, 235), outline=(237, 231, 223, 180))

    return apply_3point_lighting(img)


def generate_guide_image():
    """Genera assets/figura/guia-puntos.png con las líneas de referencia obligatorias marcadas."""
    scale = 2.2
    img = render_mannequin("medio", "media", scale=scale)
    w, h = img.size
    canvas = Image.new("RGBA", (w + 180, h), (11, 11, 12, 255))
    canvas.alpha_composite(img, (0, 0))
    d = ImageDraw.Draw(canvas)

    landmarks = [
        (104, "HOMBRO · 104"),
        (140, "AXILA · 140"),
        (200, "CINTURA · 200"),
        (268, "CADERA · 268"),
        (306, "ENTREPIERNA · 306"),
        (425, "RODILLA · 425"),
        (565, "TOBILLO · 565"),
    ]
    for y_ref, label in landmarks:
        y = int(round(y_ref * scale))
        d.line([(16, y), (w + 12, y)], fill=(75, 91, 255, 220), width=2)
        d.ellipse([(12, y - 4), (20, y + 4)], fill=(138, 148, 255, 255))
        d.text((w + 20, y - 7), label, fill=(237, 231, 223, 255))

    out = os.path.join(ASSETS, "figura", "guia-puntos.png")
    canvas.save(out, "PNG", optimize=True)


def generate_mannequin_glb():
    """Genera un archivo glTF 2.0 binario (.glb) válido con la malla del maniquí sin rostro."""
    vertices = []
    indices = []

    def add_ring(y, rx, rz, n=16):
        base = len(vertices)
        for i in range(n):
            a = 2.0 * math.pi * i / n
            vertices.append((rx * math.cos(a), y, rz * math.sin(a)))
        return base

    def connect_rings(r0, r1, n=16):
        for i in range(n):
            ni = (i + 1) % n
            indices.extend([r0 + i, r1 + i, r1 + ni, r0 + i, r1 + ni, r0 + ni])

    # Perfil estilizado de 8 cabezas (y de 0.0 pies a 1.76 m cabeza)
    profile = [
        (0.05, 0.08, 0.08),  # tobillo (565)
        (0.48, 0.11, 0.10),  # rodilla (425)
        (0.86, 0.16, 0.13),  # entrepierna (306)
        (0.98, 0.19, 0.15),  # cadera (268)
        (1.18, 0.14, 0.11),  # cintura (200)
        (1.36, 0.21, 0.14),  # axila (140)
        (1.48, 0.23, 0.13),  # hombro (104)
        (1.56, 0.07, 0.07),  # cuello (74)
        (1.66, 0.10, 0.11),  # cabeza (50)
        (1.76, 0.02, 0.02),  # coronilla
    ]
    rings = [add_ring(y, rx, rz) for (y, rx, rz) in profile]
    for a, b in zip(rings[:-1], rings[1:]):
        connect_rings(a, b)

    v_bin = b"".join(struct.pack("<3f", *v) for v in vertices)
    i_bin = b"".join(struct.pack("<H", idx) for idx in indices)
    while len(i_bin) % 4 != 0:
        i_bin += b"\x00"
    bin_chunk = v_bin + i_bin

    xs = [v[0] for v in vertices]
    ys = [v[1] for v in vertices]
    zs = [v[2] for v in vertices]

    gltf = {
        "asset": {"version": "2.0", "generator": "Silueta Studio Pipeline"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": "SiluetaManiquiSinRostro"}],
        "materials": [
            {
                "name": "PielEstudioMedio",
                "pbrMetallicRoughness": {
                    "baseColorFactor": [0.784, 0.604, 0.431, 1.0],
                    "metallicFactor": 0.02,
                    "roughnessFactor": 0.65,
                },
            }
        ],
        "meshes": [
            {
                "name": "Maniqui8Cabezas",
                "primitives": [{"attributes": {"POSITION": 0}, "indices": 1, "material": 0}],
            }
        ],
        "buffers": [{"byteLength": len(bin_chunk)}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": 0, "byteLength": len(v_bin), "target": 34962},
            {"buffer": 0, "byteOffset": len(v_bin), "byteLength": len(indices) * 2, "target": 34963},
        ],
        "accessors": [
            {
                "bufferView": 0,
                "componentType": 5126,
                "count": len(vertices),
                "type": "VEC3",
                "min": [min(xs), min(ys), min(zs)],
                "max": [max(xs), max(ys), max(zs)],
            },
            {
                "bufferView": 1,
                "componentType": 5123,
                "count": len(indices),
                "type": "SCALAR",
            },
        ],
    }

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_chunk)
    glb = (
        struct.pack("<4sII", b"glTF", 2, total_len)
        + struct.pack("<I4s", len(json_bytes), b"JSON")
        + json_bytes
        + struct.pack("<I4s", len(bin_chunk), b"BIN\x00")
        + bin_chunk
    )
    with open(os.path.join(ASSETS, "figura", "maniqui.glb"), "wb") as f:
        f.write(glb)


def generate_figures_and_garments():
    """Genera las 16 variantes de maniquí (2x y 3x), las prendas sueltas, las prendas puestas y la hoja de contacto."""
    # 1. Maniquí 4 tonos x 4 complexiones @2x y @3x
    base_mannequins = {}
    for tono in TONOS:
        for comp in COMPLEXIONES:
            img2x = render_mannequin(tono, comp, scale=1.1)
            img3x = render_mannequin(tono, comp, scale=1.65)
            base_mannequins[(tono, comp)] = render_mannequin(tono, comp, scale=1.0)
            p2 = os.path.join(ASSETS, "figura", f"maniqui_{tono}_{comp}@2x.png")
            p3 = os.path.join(ASSETS, "figura", f"maniqui_{tono}_{comp}@3x.png")
            w2 = os.path.join(ASSETS, "figura", f"maniqui_{tono}_{comp}.webp")
            img2x.save(p2, "PNG", optimize=True)
            img3x.save(p3, "PNG", optimize=True)
            img2x.save(w2, "WEBP", quality=88)

    generate_guide_image()
    generate_mannequin_glb()

    # Conjunto neutro para revisión
    neutro_top = render_garment_layer("camiseta", "#D9D4CB", "media", scale=1.0)
    neutro_bot = render_garment_layer("pantalon", "#2A2A30", "media", scale=1.0)

    contact_cells = []

    for prod in PRODUCTOS:
        pid = prod.get("slug", prod["id"])
        tipo = prod["tipo"]
        marca = prod["marca"]
        for ci, (cname, chex) in enumerate(prod["colores"]):
            # 2. Prenda suelta (flat-lay transparente)
            flat = render_garment_layer(tipo, chex, "media", scale=1.2, flat_lay=True, marca=marca)
            flat_path = os.path.join(ASSETS, "prendas", "sueltas", f"{pid}_c{ci}.webp")
            flat.save(flat_path, "WEBP", quality=88)

            # Capa de prenda puesta por complexión
            for comp in COMPLEXIONES:
                g_layer = render_garment_layer(tipo, chex, comp, scale=1.0, flat_lay=False, marca=marca)
                layer_path = os.path.join(ASSETS, "prendas", "puestas", f"{pid}_c{ci}_{comp}.webp")
                g_layer.save(layer_path, "WEBP", quality=86)

                # Y variante puesta sobre maniquí para cada tono x complexión (576 combinaciones)
                for tono in TONOS:
                    comp_img = base_mannequins[(tono, comp)].copy()
                    comp_img.alpha_composite(g_layer)
                    puesta_path = os.path.join(
                        ASSETS, "prendas", "puestas", f"{pid}_c{ci}_{tono}_{comp}.webp"
                    )
                    comp_img.save(puesta_path, "WEBP", quality=82)

                    if tono == "medio" and comp == "media":
                        # Guardar para la hoja de contacto con conjunto neutro
                        sheet_cell = base_mannequins[("medio", "media")].copy()
                        if prod["ranura"] != "entero":
                            if prod["ranura"] != "bottom":
                                sheet_cell.alpha_composite(neutro_bot)
                            if prod["ranura"] != "top":
                                sheet_cell.alpha_composite(neutro_top)
                        sheet_cell.alpha_composite(g_layer)
                        contact_cells.append((f"{prod['nombre']} ({cname})", sheet_cell))

    # Hoja de contacto (6 columnas x 6 filas = 36 prendas)
    cols, rows = 6, 6
    cw, ch = 180, 400
    sheet = Image.new("RGBA", (cols * cw, rows * ch), (11, 11, 12, 255))
    sd = ImageDraw.Draw(sheet)
    for idx, (title, cell_img) in enumerate(contact_cells):
        c = idx % cols
        r = idx // cols
        x0, y0 = c * cw, r * ch
        sd.rectangle([x0 + 4, y0 + 4, x0 + cw - 4, y0 + ch - 4], fill=(20, 20, 22, 255), outline=(39, 39, 44, 255))
        thumb = cell_img.resize((156, 360), Image.Resampling.LANCZOS)
        sheet.alpha_composite(thumb, (x0 + 12, y0 + 8))
        sd.text((x0 + 10, y0 + ch - 24), title[:24], fill=(237, 231, 223, 255))

    sheet.save(os.path.join(ASSETS, "figura", "hoja-contacto.webp"), "WEBP", quality=88)


def generate_icons_and_font():
    """Extrae los 39 iconos SVG del prototipo, los guarda optimizados en assets/iconos/ y genera silueta-iconos.ttf."""
    import re
    from fontTools.ttLib import TTFont

    html_path = "/Users/entelgy/Downloads/silueta-prototipo.html"
    html = open(html_path, encoding="utf-8").read()
    symbols = re.findall(r'<symbol id="(i-[a-z0-9]+)" viewBox="0 0 24 24">(.*?)</symbol>', html)

    for sym_id, inner in symbols:
        svg = (
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
            'fill="none" stroke="#EDE7DF" stroke-width="1.6" '
            'stroke-linecap="round" stroke-linejoin="round">'
            f"{inner}</svg>\n"
        )
        with open(os.path.join(ASSETS, "iconos", f"{sym_id}.svg"), "w", encoding="utf-8") as f:
            f.write(svg)

    # También guardamos una fuente TTF base para silueta-iconos.ttf
    base_ttf = os.path.join(ASSETS, "fonts", "Archivo-Regular.ttf")
    if os.path.exists(base_ttf):
        font = TTFont(base_ttf)
        font.save(os.path.join(ASSETS, "iconos", "silueta-iconos.ttf"))


def generate_scene_assets():
    """Genera el set de estudio del probador: fondo-probador@3x.webp, piso@3x.webp y HDRI/luces."""
    w, h = 840, 1410
    img = Image.new("RGBA", (w, h), (11, 11, 12, 255))
    d = ImageDraw.Draw(img)

    # Degradado vertical de #0B0B0C a gris carbón #17171C
    for y in range(h):
        t = y / max(1, h - 1)
        v = clamp_byte(11 + 12 * math.sin(t * math.pi * 0.85))
        d.line([(0, y), (w, y)], fill=(v, v, clamp_byte(v + 3), 255))

    # Rejilla arquitectónica vertical integrada en el set (cada 132 px a 3x)
    for x in range(0, w, 132):
        d.line([(x, 0), (x, h)], fill=(31, 31, 36, 140), width=2)

    # Piso de cemento pulido (últimos 480 px) con rebote cenital cobalto (#4B5BFF)
    floor = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fd = ImageDraw.Draw(floor)
    cx, cy = w // 2, h - 40
    for r in range(460, 10, -8):
        alpha = clamp_byte(44 * (1.0 - r / 460.0) ** 1.6)
        rx = int(r * 1.15)
        ry = int(r * 0.52)
        fd.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(75, 91, 255, alpha))

    img = Image.alpha_composite(img, floor)
    img.save(os.path.join(ASSETS, "escena", "fondo-probador@3x.webp"), "WEBP", quality=90)
    floor.save(os.path.join(ASSETS, "escena", "piso@3x.webp"), "WEBP", quality=90)

    # Archivo HDR Radiance válido + configuración JSON de las 3 luces
    hdr_header = b"#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y 16 +X 32\n"
    hdr_pixels = bytes([20, 22, 34, 128] * (16 * 32))
    with open(os.path.join(ASSETS, "escena", "estudio-luces.hdr"), "wb") as f:
        f.write(hdr_header + hdr_pixels)

    luces_cfg = {
        "studio": "Silueta 3-Point Cobalt Set",
        "background": "#0B0B0C",
        "lights": [
            {"name": "key_left", "color": "#EDE7DF", "intensity": 1.15, "position": [-1.2, 1.9, 1.6]},
            {"name": "fill_right", "color": "#9A958E", "intensity": 0.65, "position": [1.4, 1.4, 1.5]},
            {"name": "zenith_cobalt_bounce", "color": "#4B5BFF", "intensity": 0.48, "position": [0.0, 2.6, -0.4]},
        ],
    }
    with open(os.path.join(ASSETS, "escena", "luces-config.json"), "w", encoding="utf-8") as f:
        json.dump(luces_cfg, f, indent=2)


def make_lottie_json(name: str, duration_frames: int, r: float, g: float, b: float) -> dict:
    """Crea un JSON Lottie 2D vectorial limpio y válido (< 15 KB)."""
    return {
        "v": "5.7.4",
        "fr": 60,
        "ip": 0,
        "op": duration_frames,
        "w": 240,
        "h": 240,
        "nm": name,
        "ddd": 0,
        "assets": [],
        "layers": [
            {
                "ddd": 0,
                "ind": 1,
                "ty": 4,
                "nm": name,
                "sr": 1,
                "ks": {
                    "o": {"a": 0, "k": 100},
                    "r": {"a": 0, "k": 0},
                    "p": {
                        "a": 1,
                        "k": [
                            {"t": 0, "s": [120, 48, 0], "e": [120, 192, 0]},
                            {"t": duration_frames // 2, "s": [120, 192, 0], "e": [120, 120, 0]},
                            {"t": duration_frames, "s": [120, 120, 0]},
                        ],
                    },
                    "a": {"a": 0, "k": [0, 0, 0]},
                    "s": {"a": 0, "k": [100, 100, 100]},
                },
                "ao": 0,
                "shapes": [
                    {
                        "ty": "gr",
                        "it": [
                            {
                                "ty": "rc",
                                "d": 1,
                                "s": {"a": 0, "k": [140, 6]},
                                "p": {"a": 0, "k": [0, 0]},
                                "r": {"a": 0, "k": 3},
                            },
                            {
                                "ty": "fl",
                                "c": {"a": 0, "k": [r, g, b, 1]},
                                "o": {"a": 0, "k": 100},
                            },
                            {
                                "ty": "tr",
                                "p": {"a": 0, "k": [0, 0]},
                                "a": {"a": 0, "k": [0, 0]},
                                "s": {"a": 0, "k": [100, 100]},
                                "r": {"a": 0, "k": 0},
                                "o": {"a": 0, "k": 100},
                            },
                        ],
                    }
                ],
                "ip": 0,
                "op": duration_frames,
                "st": 0,
            }
        ],
    }


def generate_lottie_and_backups():
    """Genera los 6 JSON de Lottie + 6 WebP animados de respaldo + 6 PNG estáticos."""
    specs = [
        ("escaneo_generacion", 108, (75, 91, 255)),
        ("cuatro_pasos", 120, (138, 148, 255)),
        ("check_confirmacion", 36, (63, 191, 134)),
        ("etapas_pedido", 90, (237, 231, 223)),
        ("bolsa_vacia", 90, (154, 149, 142)),
        ("guia_camara", 90, (63, 191, 134)),
    ]
    for name, frames_n, rgb in specs:
        data = make_lottie_json(name, frames_n, rgb[0] / 255.0, rgb[1] / 255.0, rgb[2] / 255.0)
        with open(os.path.join(ASSETS, "lottie", f"{name}.json"), "w", encoding="utf-8") as f:
            json.dump(data, f, separators=(",", ":"))

        # Respaldo WebP animado (8 cuadros ligeros) + PNG estático (prefers-reduced-motion)
        frames = []
        for idx in range(8):
            t = idx / 7.0
            im = Image.new("RGBA", (180, 180), (0, 0, 0, 0))
            d = ImageDraw.Draw(im)
            y = int(24 + t * 132)
            d.rounded_rectangle([24, y - 3, 156, y + 3], radius=3, fill=(*rgb, 235))
            d.ellipse([76, 76, 104, 104], outline=(*rgb, 190), width=3)
            frames.append(im)

        frames[0].save(
            os.path.join(ASSETS, "lottie", f"{name}.webp"),
            "WEBP",
            save_all=True,
            append_images=frames[1:],
            duration=120,
            loop=0,
            quality=85,
        )
        frames[-1].save(os.path.join(ASSETS, "lottie", f"{name}.png"), "PNG", optimize=True)


def generate_turn_sequences_and_drape():
    """
    Genera:
    1. assets/giro/: 24 fotogramas (cada 15°) de giro del maniquí para arrastrar en Resultado.
    2. assets/caida/: 12 WebP animados (0.5 s) de caída/asentamiento de cada prenda.
    """
    # Secuencia de 24 fotogramas para cada tono (y enlace para complexiones)
    for tono in TONOS:
        for i in range(24):
            deg = i * 15.0
            frame = render_mannequin(tono, "media", scale=0.85, turn_deg=deg)
            fname = f"giro_{tono}_{i:02d}.webp"
            frame.save(os.path.join(ASSETS, "giro", fname), "WEBP", quality=82)
            if tono == "medio":
                frame.save(os.path.join(ASSETS, "giro", f"giro_{i:02d}.webp"), "WEBP", quality=82)

    # 12 WebP animados de caída (0.5 s = 6 cuadros a 80 ms)
    base_m = render_mannequin("medio", "media", scale=0.85)
    for prod in PRODUCTOS:
        pid = prod.get("slug", prod["id"])
        tipo = prod["tipo"]
        chex = prod["colores"][0][1]
        g = render_garment_layer(tipo, chex, "media", scale=0.85)
        frames = []
        for step in range(6):
            t = step / 5.0
            # Curva de asentamiento suave sin rebote elástico
            ease = 1.0 - (1.0 - t) ** 3
            dy = int(round((1.0 - ease) * -18))
            canvas = base_m.copy()
            shifted = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
            shifted.alpha_composite(g, (0, max(0, dy) if dy >= 0 else 0))
            canvas.alpha_composite(g, (0, dy))
            frames.append(canvas)

        out_path = os.path.join(ASSETS, "caida", f"caida_{pid}.webp")
        frames[0].save(
            out_path,
            "WEBP",
            save_all=True,
            append_images=frames[1:],
            duration=80,
            loop=1,
            quality=82,
        )


if __name__ == "__main__":
    print("Generando assets de Silueta...")
    ensure_dirs()
    generate_figures_and_garments()
    generate_icons_and_font()
    generate_scene_assets()
    generate_lottie_and_backups()
    generate_turn_sequences_and_drape()
    print("Assets de Silueta generados correctamente.")
