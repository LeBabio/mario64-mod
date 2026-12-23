#!/usr/bin/env python3
"""Les images des histoires (scripts/objets_recits.gd) : la page noircie de Mie, l'affiche de Pique, la main de charbon.    recits_images.py"""
import math
import os
import re

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "..", "assets", "recits")
POLICE = os.path.join(ICI, "..", "assets", "polices")


def police(t):
    for f in sorted(os.listdir(POLICE)):
        if f.endswith(".ttf"):
            return ImageFont.truetype(os.path.join(POLICE, f), t)
    try:                                                      # les polices du jeu sont en woff2 : fonttools les ouvre
        from fontTools.ttLib import TTFont
        import tempfile
        f = TTFont(os.path.join(POLICE, "grandstander-latin-700-normal.woff2"))
        f.flavor = None
        p = os.path.join(tempfile.gettempdir(), "grandstander.ttf")
        f.save(p)
        return ImageFont.truetype(p, t)
    except Exception:
        return ImageFont.load_default(t)


def points():
    """Les points à suivre, en mètres sur la page : écrits une seule fois, dans objets_recits.gd."""
    t = open(os.path.join(ICI, "..", "scripts", "objets_recits.gd")).read()
    l = re.search(r"const POINTS := \[(.*?)\]\n", t, re.S).group(1)
    return [(float(a), float(b)) for a, b in re.findall(r"Vector2\(([-\d.]+), ([-\d.]+)\)", l)]


def craie(l, h, traits, g, e=9):
    """Des traits de gomme : le bord tremble, et le noir reste par endroits."""
    m = Image.new("L", (l, h), 0)
    d = ImageDraw.Draw(m)
    for (pts, w) in traits:
        q = [(x + g.normal(0, 0.8), y + g.normal(0, 0.8)) for (x, y) in pts]
        d.line(q, fill=255, width=int(w), joint="curve")
        for (x, y) in q:
            d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)
    return np.asarray(m.filter(ImageFilter.GaussianBlur(1.6)), float) / 255


def page():
    L, H, E = 880, 640, 80.0                                   # 11 m x 8 m
    g = np.random.default_rng(5)
    v = lambda x, z: ((x + 5.5) * E, (z + 4.0) * E)
    P = points()
    # la lune : pleine, entre les deux arcs que les points dessinent
    n = len(P)
    lune = Image.new("L", (L, H), 0)
    d = ImageDraw.Draw(lune)
    (cx, cz, r), (dx, dz, s) = (-1.0, -0.3, 2.75), (0.35, -0.75, 2.25)
    x, y = v(cx, cz); d.ellipse((x - r * E, y - r * E, x + r * E, y + r * E), fill=235)
    x, y = v(dx, dz); d.ellipse((x - s * E, y - s * E, x + s * E, y + s * E), fill=0)
    m = np.asarray(lune.filter(ImageFilter.GaussianBlur(2)), float) / 255
    # un visage qui dort, creusé dans la lune
    noir = craie(L, H, [([v(-3.05 + 0.34 * t, -0.35 + 0.13 * math.sin(t * math.pi)) for t in np.linspace(0, 1, 9)], 7), ([v(-2.75 + 0.62 * t, 0.62 + 0.20 * math.sin(t * math.pi)) for t in np.linspace(0, 1, 9)], 7)], g)
    m = m * (1 - noir)
    # un bateau sur trois vagues, un reflet, des étoiles
    b = [([v(1.9, 1.95), v(2.25, 2.5), v(4.0, 2.5), v(4.4, 1.95), v(1.9, 1.95)], 9), ([v(3.1, 1.95), v(3.1, -0.15)], 8), ([v(3.2, 0.0), v(4.2, 1.6), v(3.2, 1.6), v(3.2, 0.0)], 8), ([v(3.0, 0.4), v(2.2, 1.6), v(3.0, 1.6), v(3.0, 0.4)], 8)]
    for (z, a, c) in ((2.86, -5.0, 5.0), (3.30, -4.6, 4.8), (3.66, -5.1, 4.2)):
        b.append(([v(x, z + 0.10 * math.sin(x * 3.6 + z * 9)) for x in np.linspace(a, c, 70)], 7))
    for (x, z, t) in ((-4.6, -3.1, 0.34), (2.2, -3.2, 0.42), (4.4, -2.5, 0.30), (3.2, -1.5, 0.24), (-4.7, 1.0, 0.26), (0.9, -0.9, 0.22), (1.4, 0.9, 0.24), (4.9, -0.6, 0.22), (0.2, -3.5, 0.2)):
        for k in range(4):
            a = math.pi * k / 4
            u = t if k % 2 == 0 else t * 0.55
            b.append(([v(x - u * math.cos(a), z - u * math.sin(a)), v(x + u * math.cos(a), z + u * math.sin(a))], 6))
    m = np.maximum(m, craie(L, H, b, g))
    grain = np.asarray(Image.fromarray(g.uniform(0, 255, (H // 3 + 1, L // 3 + 1)).astype("uint8")).resize((L, H), Image.BICUBIC), float) / 255
    m = np.clip(m * (0.80 + 0.32 * grain), 0, 1)
    # les points numérotés, qu'on devine sous le noir
    q = Image.new("L", (L, H), 0)
    d = ImageDraw.Draw(q)
    f = police(30)
    for i, (x, z) in enumerate(P):
        a, b_ = v(x, z)
        d.ellipse((a - 7, b_ - 7, a + 7, b_ + 7), fill=255)
        o = np.array([x - (-0.6), z - (-0.4)]); o /= max(1e-6, np.hypot(*o))
        d.text((a + o[0] * 27, b_ + o[1] * 27), str(i + 1), fill=255, font=f, anchor="mm")
    q = np.asarray(q, float) / 255
    # le noir lui-même : des coups de fusain, dans tous les sens
    k = Image.new("L", (L, H), 70)
    d = ImageDraw.Draw(k)
    for _ in range(1500):
        x, y, a, t = g.uniform(-40, L + 40), g.uniform(-40, H + 40), g.normal(0.9, 0.35), g.uniform(60, 190)
        d.line((x, y, x + t * math.cos(a), y - t * math.sin(a)), fill=int(g.uniform(30, 120)), width=int(g.integers(2, 6)))
    k = np.asarray(k.filter(ImageFilter.GaussianBlur(0.8)), float) / 255
    Image.fromarray((np.dstack([m, q, k]) * 255).astype("uint8")).save(os.path.join(SORTIE, "page_mie.png"))


def affiche():
    """« Ce soir, grande fête. Venez comme vous êtes. » : un chapiteau, des ballons, une grande roue."""
    L, H = 480, 640
    g = np.random.default_rng(8)
    im = Image.new("RGB", (L, H), "#fbeecb")
    d = ImageDraw.Draw(im)
    d.rectangle((22, 22, L - 22, H - 22), fill="#3f4f9c")
    for i in range(46):
        x, y = g.uniform(30, L - 30), g.uniform(30, 330)
        r = g.uniform(1.2, 3.2)
        d.ellipse((x - r, y - r, x + r, y + r), fill="#ffeeb0")
    cx, cy, R = 128, 250, 88                                   # la grande roue
    for k in range(8):
        a = math.tau * k / 8 + 0.2
        d.line((cx, cy, cx + R * math.cos(a), cy + R * math.sin(a)), fill="#f3d27a", width=5)
    d.ellipse((cx - R, cy - R, cx + R, cy + R), outline="#e8664f", width=10)
    for k in range(8):
        a = math.tau * k / 8 + 0.2
        x, y = cx + R * math.cos(a), cy + R * math.sin(a)
        d.ellipse((x - 14, y - 12, x + 14, y + 16), fill=["#f2b63c", "#6cb04a", "#e88ab0", "#5fa9d8"][k % 4])
    d.line((cx - 50, 420, cx, cy), fill="#f3d27a", width=8); d.line((cx + 50, 420, cx, cy), fill="#f3d27a", width=8)
    x0, x1, yb, ym, yt = 210, 440, 420, 300, 190                # le chapiteau
    n = 9
    for i in range(n):
        c = "#e2503f" if i % 2 == 0 else "#fff3df"
        a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
        d.polygon([(a, yb), (b, yb), (b, ym), (a, ym)], fill=c)
        d.polygon([(a - 8 + 16 * i / n, ym), (b - 8 + 16 * (i + 1) / n, ym), ((x0 + x1) / 2, yt)], fill=c)
    for i in range(n):
        a = x0 + (x1 - x0) * (i + 0.5) / n
        d.pieslice((a - 14, ym - 13, a + 14, ym + 15), 0, 180, fill="#fff3df" if i % 2 == 0 else "#e2503f")
    d.pieslice((300, 340, 350, 500), 180, 360, fill="#2c2a4a")
    d.polygon([(325, 190), (325, 150), (362, 162), (325, 175)], fill="#ffd34d")
    for (x, y, c) in ((214, 120, "#e2503f"), (250, 88, "#f2b63c"), (178, 84, "#6cb04a"), (404, 96, "#e88ab0")):
        d.line((x, y + 26, x + 6, y + 74), fill="#fbeecb", width=2)
        d.ellipse((x - 20, y - 24, x + 20, y + 26), fill=c)
        d.ellipse((x - 11, y - 15, x - 3, y - 5), fill="#ffffff")
    d.rectangle((22, 418, L - 22, H - 22), fill="#fbeecb")
    enc = "#3a2a4a"
    d.text((L / 2, 466), "Ce soir,", font=police(38), fill=enc, anchor="mm")
    d.text((L / 2, 520), "GRANDE FÊTE", font=police(60), fill="#d8402b", anchor="mm")
    d.text((L / 2, 580), "Venez comme vous êtes.", font=police(33), fill=enc, anchor="mm")
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(0.7)), float)
    b = np.asarray(Image.fromarray(g.uniform(0, 255, (H // 4, L // 4)).astype("uint8")).resize((L, H), Image.BICUBIC), float)[..., None] / 255
    a = a * (0.92 + 0.13 * b)
    X = np.arange(L)[None, :] + 0.35 * np.arange(H)[:, None]       # les plis d'une feuille froissée
    a *= (1 - 0.10 * np.exp(-((X - 260) / 3.0) ** 2) - 0.07 * np.exp(-((np.arange(H)[:, None] - 330 + 0.1 * np.arange(L)[None, :]) / 3.0) ** 2))[..., None]
    Image.fromarray(np.clip(a, 0, 255).astype("uint8")).save(os.path.join(SORTIE, "affiche.png"))


def main_noire():
    """Une main posée, pleine de charbon : c'est la seule chose que Fusain oublie."""
    t = 192
    g = np.random.default_rng(3)
    im = Image.new("L", (t, t), 0)
    d = ImageDraw.Draw(im)
    d.ellipse((62, 88, 128, 158), fill=235)
    for (x0, y0, x1, y1, r) in ((74, 100, 52, 48, 11), (90, 94, 82, 30, 12), (106, 94, 112, 34, 12), (120, 104, 142, 56, 10), (66, 128, 30, 110, 12)):
        d.line((x0, y0, x1, y1), fill=235, width=r * 2)
        d.ellipse((x1 - r, y1 - r, x1 + r, y1 + r), fill=240)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(2.2)), float) / 255
    b = np.asarray(Image.fromarray(g.uniform(0, 255, (t // 3, t // 3)).astype("uint8")).resize((t, t), Image.BICUBIC), float) / 255
    a = np.clip(a * (0.35 + 0.95 * b), 0, 1)
    Image.fromarray((np.dstack([np.full((t, t), 40), np.full((t, t), 37), np.full((t, t), 48), a * 235])).astype("uint8"), "RGBA").save(os.path.join(SORTIE, "main_noire.png"))


if __name__ == "__main__":
    os.makedirs(SORTIE, exist_ok=True)
    page()
    affiche()
    main_noire()
    print("recits :", ", ".join(sorted(f for f in os.listdir(SORTIE) if f.endswith(".png"))))
