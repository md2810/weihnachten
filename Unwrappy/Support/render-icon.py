"""Erzeugt aus einer Geometrie beide Icon-Fassungen. Aufruf: python render-icon.py

AppIcon.icon   Icon-Composer-Projekt mit Ebenen. Xcode macht daraus das Liquid-Glass-Icon.
AppIcon.png    flache Fassung für xtool, das keine .icon-Dateien übersetzen kann.
"""
import json
import math
from pathlib import Path
from PIL import Image, ImageDraw

HERE = Path(__file__).parent
SIZE, SS = 1024, 4
TILT, PIVOT = math.radians(8), (512, 560)
GREEN, GREEN_DARK = ("258557", "145536"), ("1B4A34", "0A1F15")
CREAM, RED, GOLD = "FFFCF3", "C8322A", "F2C14E"
HOLE = (512, 372, 42)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def tilt(x, y):
    dx, dy, c, s = x - PIVOT[0], y - PIVOT[1], math.cos(TILT), math.sin(TILT)
    return PIVOT[0] + c * dx + s * dy, PIVOT[1] - s * dx + c * dy


def corners(points, radius):
    """Je Ecke: Tangentenpunkte, Mittelpunkt und Drehsinn des Kreisbogens."""
    n = len(points)
    for i in range(n):
        p0, p1, p2 = points[i - 1], points[i], points[(i + 1) % n]
        a0 = math.atan2(p0[1] - p1[1], p0[0] - p1[0])
        a2 = math.atan2(p2[1] - p1[1], p2[0] - p1[0])
        turn = (a2 - a0 + math.pi) % (2 * math.pi) - math.pi
        half, mid = abs(turn) / 2, a0 + turn / 2
        reach, dist = radius / math.tan(half), radius / math.sin(half)
        yield ((p1[0] + math.cos(a0) * reach, p1[1] + math.sin(a0) * reach),
               (p1[0] + math.cos(a2) * reach, p1[1] + math.sin(a2) * reach),
               (p1[0] + math.cos(mid) * dist, p1[1] + math.sin(mid) * dist), turn < 0)


def svg_path(points, radius):
    out = []
    for start, end, _, clockwise in corners([tilt(*p) for p in points], radius):
        out.append("%s%.2f %.2f A%g %g 0 0 %d %.2f %.2f" % ("L" if out else "M", *start, radius, radius, clockwise, *end))
    return " ".join(out) + " Z"


def flat_polygon(points, radius):
    out = []
    for start, end, (cx, cy), clockwise in corners([tilt(*p) for p in points], radius):
        a, b = math.atan2(start[1] - cy, start[0] - cx), math.atan2(end[1] - cy, end[0] - cx)
        sweep = (b - a) % (2 * math.pi) if clockwise else -((a - b) % (2 * math.pi))
        out += [((cx + math.cos(a + sweep * k / 24) * radius) * SS, (cy + math.sin(a + sweep * k / 24) * radius) * SS)
                for k in range(25)]
    return out


def circle_path(x, y, r):
    x, y = tilt(x, y)
    return "M%.2f %.2f a%g %g 0 1 0 %g 0 a%g %g 0 1 0 %g 0 Z" % (x - r, y, r, r, 2 * r, r, r, -2 * r)


x0, x1, y0, y1, cut = 262, 762, 262, 852, 130
TAG = [(x0 + cut, y0), (x1 - cut, y0), (x1, y0 + cut), (x1, y1), (x0, y1), (x0, y0 + cut)]
RIBBON = [(490, -170), (534, -170), (534, 394), (490, 394)]
STAR = [(512 + math.cos(i * math.pi / 5 - math.pi / 2) * r, 640 + math.sin(i * math.pi / 5 - math.pi / 2) * r)
        for i in range(10) for r in [178 if i % 2 == 0 else 86]]

# --- Icon Composer: die Fläche ragt über die 1024er-Leinwand, damit das Band sauber aus dem Bild läuft.
SVG = ('<svg xmlns="http://www.w3.org/2000/svg" width="1424" height="1424" viewBox="-200 -200 1424 1424">'
       '<path fill="#%s" fill-rule="evenodd" d="%s"/></svg>\n')
layers = {
    "Stern": (RED, svg_path(STAR, 14)),
    "Band": (GOLD, svg_path(RIBBON, 21.9)),
    "Anhaenger": (CREAM, svg_path(TAG, 46) + " " + circle_path(*HOLE)),
}
for name, (color, path) in layers.items():
    (HERE / "AppIcon.icon/Assets" / f"{name}.svg").write_text(SVG % (color, path), encoding="utf-8", newline="\n")


def srgb(h):
    return "srgb:" + ",".join("%.5f" % (c / 255) for c in rgb(h)) + ",1.00000"


def gradient(pair):
    return {"linear-gradient": [srgb(c) for c in pair],
            "orientation": {"start": {"x": 0.5, "y": 0}, "stop": {"x": 0.5, "y": 1}}}


def group(name, translucency):
    return {
        "blur-material": None,
        "layers": [{
            "fill": {"solid": srgb(layers[name][0])}, "glass": True, "hidden": False,
            "image-name": f"{name}.svg", "name": name,
            "position": {"scale": 1, "translation-in-points": [0, 0]},
        }],
        "shadow": {"kind": "neutral", "opacity": 0.5},
        "specular": True,
        "translucency": {"enabled": translucency > 0, "value": translucency},
    }


icon = {
    "fill-specializations": [{"value": gradient(GREEN)}, {"appearance": "dark", "value": gradient(GREEN_DARK)}],
    # Vorderste Gruppe zuerst.
    "groups": [group("Stern", 0.3), group("Band", 0), group("Anhaenger", 0.2)],
    "supported-platforms": {"squares": "shared"},
}
(HERE / "AppIcon.icon/icon.json").write_text(json.dumps(icon, indent=2) + "\n", encoding="utf-8", newline="\n")

# --- Flache Fassung
S = SIZE * SS
top, bottom = map(rgb, GREEN)
column = Image.new("RGB", (1, S))
for y in range(S):
    column.putpixel((0, y), tuple(round(a + (b - a) * y / (S - 1)) for a, b in zip(top, bottom)))
background = column.resize((S, S))
mask = Image.new("L", (S, S), 0)
md = ImageDraw.Draw(mask)
md.polygon(flat_polygon(TAG, 46), fill=255)
hx, hy = tilt(*HOLE[:2])
md.ellipse([(hx - HOLE[2]) * SS, (hy - HOLE[2]) * SS, (hx + HOLE[2]) * SS, (hy + HOLE[2]) * SS], fill=0)
background.paste(rgb(CREAM), (0, 0), mask)
d = ImageDraw.Draw(background)
d.polygon(flat_polygon(RIBBON, 21.9), fill=rgb(GOLD))
d.polygon(flat_polygon(STAR, 14), fill=rgb(RED))
background.resize((SIZE, SIZE), Image.LANCZOS).save(HERE / "AppIcon.png")
