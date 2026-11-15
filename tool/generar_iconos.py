#!/usr/bin/env python3
"""Genera el logo vectorial (SVG) del símbolo de reciclaje de tres flechas (dos tonos de verde, según logo2.png) y
los íconos de la app (Android, iOS y web) a partir de la misma geometría.

La geometría debe coincidir con RecycleSymbolPainter
(lib/core/widgets/eco_logo.dart). Requiere `rsvg-convert` (librsvg).
Uso: python3 tool/generar_iconos.py  (desde la raíz del repo del frontend)
"""
import math
import subprocess
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
CLARO = '#96C232'   # verde claro de las flechas
OSCURO = '#7FAC30'  # verde oscuro (la "cola" de cada flecha)

# Una flecha en coordenadas de la referencia (centro del símbolo en 415,470).
# Cada flecha tiene una parte oscura (cola) y una clara (cuerpo y punta).
# Las otras dos flechas son la misma girada 120 y 240 grados.
COLA = [(192, 292), (300, 142), (392, 142), (432, 232), (330, 378)]
CUERPO = [(392, 142), (552, 142), (590, 168), (625, 215), (685, 188),
          (612, 355), (418, 345), (475, 300), (432, 232)]
CENTRO = (415, 470)
ESCALA = 1 / 450  # deja el símbolo con radio aproximado 1


def girar(pts, grados):
    """Normaliza [pts] al origen y los gira [grados] en sentido horario."""
    r = math.radians(grados)
    out = []
    for x, y in pts:
        x, y = (x - CENTRO[0]) * ESCALA, (y - CENTRO[1]) * ESCALA
        out.append((x * math.cos(r) - y * math.sin(r),
                    x * math.sin(r) + y * math.cos(r)))
    return out


def _caja():
    """Centro de la caja que contiene las tres flechas (para centrarlas)."""
    xs, ys = [], []
    for g in (0, 120, 240):
        for x, y in girar(COLA + CUERPO, g):
            xs.append(x)
            ys.append(y)
    return (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2


def simbolo(cx, cy, radio):
    """Fragmento SVG con las tres flechas centradas en (cx, cy)."""
    partes = []
    ox, oy = _caja()
    cx, cy = cx - ox * radio, cy - oy * radio
    for g in (0, 120, 240):
        for pts, color in ((COLA, OSCURO), (CUERPO, CLARO)):
            xy = ' '.join(f'{cx + x * radio:.2f},{cy + y * radio:.2f}'
                          for x, y in girar(pts, g))
            partes.append(
                f'<polygon points="{xy}" fill="{color}" stroke="{color}" '
                f'stroke-width="{0.05 * radio:.2f}" stroke-linejoin="round"/>')
    return '\n  '.join(partes)


def svg(tam, radio, fondo=None, redondeo=0):
    """SVG cuadrado de [tam] px; sin [fondo] queda transparente."""
    defs = ''
    base = ''
    if fondo:
        defs = ('<defs><linearGradient id="f" x1="0" y1="0" x2="1" y2="1">'
                f'<stop offset="0" stop-color="{fondo[0]}"/>'
                f'<stop offset="1" stop-color="{fondo[1]}"/>'
                '</linearGradient></defs>')
        base = (f'<rect width="{tam}" height="{tam}" rx="{redondeo}" '
                'fill="url(#f)"/>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{tam}" '
            f'height="{tam}" viewBox="0 0 {tam} {tam}">{defs}{base}\n  '
            f'{simbolo(tam / 2, tam / 2, radio)}\n</svg>\n')


def png(ruta, tam, radio_rel, redondeo_rel=0):
    """Escribe un PNG de [tam] px con fondo verde suave."""
    contenido = svg(1024, 1024 * radio_rel, ('#FBFEF9', '#E4F1D8'),
                    redondeo=1024 * redondeo_rel)
    ruta.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(['rsvg-convert', '-w', str(tam), '-h', str(tam), '-o',
                    str(ruta)], input=contenido.encode(), check=True)


def dart_puntos():
    """Imprime los polígonos (ya centrados) para pegarlos en eco_logo.dart."""
    ox, oy = _caja()
    for nombre, pts in (('cola', COLA), ('cuerpo', CUERPO)):
        print(nombre)
        for g in (0, 120, 240):
            print('  [' + ', '.join(f'({x - ox:.4f}, {y - oy:.4f})'
                                    for x, y in girar(pts, g)) + ']')


def main():
    # Logo vectorial (sin fondo) para usar como recurso.
    (RAIZ / 'assets/images/logo_reciclaje.svg').write_text(
        svg(512, 512 * 0.46), encoding='utf-8')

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
    # dart_puntos()  # descomentar para imprimir los puntos de EcoLogo
