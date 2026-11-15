#!/usr/bin/env python3
"""Genera el logo vectorial (SVG) del símbolo de reciclaje de tres flechas y
los íconos de la app (Android, iOS y web) a partir de la misma geometría.

La geometría debe coincidir con RecycleSymbolPainter
(lib/core/widgets/eco_logo.dart). Requiere `rsvg-convert` (librsvg).
Uso: python3 tool/generar_iconos.py  (desde la raíz del repo del frontend)
"""
import math
import subprocess
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
VERDES = ('#2A7F52', '#3F9E68', '#5DB47F')  # mismos tonos que EcoColors.claro


def vertice(k):
    """Vértice k del triángulo unitario (sentido horario en pantalla)."""
    ang = math.radians(-90 + 120 * k)
    return (math.cos(ang), math.sin(ang))


def flecha(k):
    """Puntos del polígono de la flecha k, sobre el lado k del triángulo."""
    ax, ay = vertice(k)
    bx, by = vertice((k + 1) % 3)
    dx, dy = bx - ax, by - ay
    largo = math.hypot(dx, dy)
    ux, uy = dx / largo, dy / largo
    nx, ny = -uy, ux

    def en(t, w):
        return (ax + ux * t * largo + nx * w, ay + uy * t * largo + ny * w)

    return [en(0.10, -0.09), en(0.64, -0.09), en(0.64, -0.21), en(0.94, 0),
            en(0.64, 0.21), en(0.64, 0.09), en(0.10, 0.09)]


def simbolo(cx, cy, radio, colores):
    """Fragmento SVG con las tres flechas centradas en (cx, cy)."""
    partes = []
    for k in range(3):
        pts = ' '.join(f'{cx + x * radio:.2f},{cy + y * radio:.2f}'
                       for x, y in flecha(k))
        partes.append(
            f'<polygon points="{pts}" fill="{colores[k]}" '
            f'stroke="{colores[k]}" stroke-width="{0.04 * radio:.2f}" '
            'stroke-linejoin="round"/>')
    return '\n  '.join(partes)


def svg(tam, radio, fondo=None, colores=VERDES, redondeo=0):
    """SVG cuadrado de [tam] px con el símbolo; [fondo] = (color1, color2)."""
    defs = ''
    base = ''
    if fondo:
        defs = ('<defs><linearGradient id="f" x1="0" y1="0" x2="1" y2="1">'
                f'<stop offset="0" stop-color="{fondo[0]}"/>'
                f'<stop offset="1" stop-color="{fondo[1]}"/>'
                '</linearGradient></defs>')
        base = (f'<rect width="{tam}" height="{tam}" rx="{redondeo}" '
                'fill="url(#f)"/>')
    # El centroide del triángulo está en el origen; se baja un poco para
    # compensar que el símbolo es más ancho abajo que arriba.
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{tam}" '
            f'height="{tam}" viewBox="0 0 {tam} {tam}">{defs}{base}\n  '
            f'{simbolo(tam / 2, tam / 2 + radio * 0.06, radio, colores)}\n</svg>\n')


def png(ruta, tam, radio_rel, redondeo_rel=0):
    """Escribe un PNG de [tam] px con fondo verde suave."""
    contenido = svg(1024, 1024 * radio_rel, ('#E3F4E8', '#BFE3CB'),
                    redondeo=1024 * redondeo_rel)
    ruta.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(['rsvg-convert', '-w', str(tam), '-h', str(tam), '-o',
                    str(ruta)], input=contenido.encode(), check=True)


def main():
    # Logo vectorial (sin fondo) para usar como recurso.
    (RAIZ / 'assets/images/logo_reciclaje.svg').write_text(
        svg(512, 512 * 0.44), encoding='utf-8')

    # Android (íconos cuadrados heredados).
    for carpeta, tam in (('mdpi', 48), ('hdpi', 72), ('xhdpi', 96),
                         ('xxhdpi', 144), ('xxxhdpi', 192)):
        png(RAIZ / f'android/app/src/main/res/mipmap-{carpeta}/ic_launcher.png',
            tam, 0.40, 0.18)

    # Web: ícono normal, "maskable" (más margen) y favicon.
    png(RAIZ / 'web/icons/Icon-192.png', 192, 0.40, 0.18)
    png(RAIZ / 'web/icons/Icon-512.png', 512, 0.40, 0.18)
    png(RAIZ / 'web/icons/Icon-maskable-192.png', 192, 0.32)
    png(RAIZ / 'web/icons/Icon-maskable-512.png', 512, 0.32)
    png(RAIZ / 'web/favicon.png', 32, 0.46, 0.2)

    # iOS: tamaños en puntos * factor, sin esquinas (las aplica el sistema).
    base = RAIZ / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    for archivo in sorted(base.glob('Icon-App-*.png')):
        nombre = archivo.stem.replace('Icon-App-', '')
        medida, factor = nombre.split('x', 1)[0], nombre.split('@')[1][:-1]
        tam = round(float(medida) * int(factor))
        # Ej.: "83.5x83.5@2x" -> 167 px.
        png(archivo, tam, 0.36)


if __name__ == '__main__':
    main()
