#!/usr/bin/env python3
"""Les coups de brosse de la Nuit étoilée : une image qui se répète, en gris (elle multiplie la couleur de ce qu'elle couvre).
    python3 outils/touches.py   ->  assets/textures/b_touches.png et b_lune.png"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")


def touches(nom, graine, tours, clair, sombre, n=2600, L=512, k=2):
    g = np.random.default_rng(graine)
    T = L * k
    im = Image.new("L", (T, T), int(255 * (clair * 0.6 + sombre * 0.4)))
    d = ImageDraw.Draw(im)
    C = [(g.uniform(0, 1), g.uniform(0, 1), g.uniform(0.10, 0.20), g.choice((-1, 1))) for _ in range(tours)]

    def sens(x, y):                                          # le courant : des vagues, et des tourbillons (tout se répète)
        a = 0.55 * math.sin(2 * math.pi * y) + 0.40 * math.sin(2 * math.pi * (x + y))
        vx, vy = math.cos(a), math.sin(a)
        for (cx, cy, r, s) in C:
            dx, dy = (x - cx + 0.5) % 1 - 0.5, (y - cy + 0.5) % 1 - 0.5
            q = math.hypot(dx, dy)
            f = max(0.0, min(1.0, 1.6 - q / r))
            if f > 0 and q > 1e-4:
                ux, uy = -dy / q * s - dx / q * 0.25, dx / q * s - dy / q * 0.25
                vx, vy = vx * (1 - f) + ux * f, vy * (1 - f) + uy * f
        q = math.hypot(vx, vy) or 1
        return vx / q, vy / q
    for i in range(n):
        x, y = g.uniform(0, 1, 2)
        larg, long_ = g.uniform(0.010, 0.022), g.uniform(0.06, 0.16)
        base = g.uniform(sombre, clair) if g.random() < 0.93 else g.choice((clair, sombre * 0.94))
        pts = [(x, y)]
        for _ in range(9):
            vx, vy = sens(x % 1, y % 1)
            x, y = x + vx * long_ / 9, y + vy * long_ / 9
            pts.append((x, y))
        poils = 5
        for p in range(poils):
            q = (p - (poils - 1) / 2) / poils * larg * 2
            c = int(255 * min(1.0, max(0.0, base * g.uniform(0.94, 1.06))))
            M = []
            for j, (a, b) in enumerate(pts):
                a2, b2 = pts[min(j + 1, 9)]
                a1, b1 = pts[max(j - 1, 0)]
                m = math.hypot(a2 - a1, b2 - b1) or 1
                f = 1 - 0.5 * (j / 9) ** 3
                M.append((a - (b2 - b1) / m * q * f, b + (a2 - a1) / m * q * f))
            for ox in (-1, 0, 1):
                for oy in (-1, 0, 1):
                    P = [((a + ox) * T, (b + oy) * T) for a, b in M]
                    if max(a for a, b in P) < 0 or min(a for a, b in P) > T or max(b for a, b in P) < 0 or min(b for a, b in P) > T:
                        continue
                    d.line(P, fill=c, width=max(2, int(larg / poils * 2.6 * T)), joint="curve")
    im = im.filter(ImageFilter.GaussianBlur(0.7 * k)).resize((L, L), Image.LANCZOS)
    Image.merge("RGB", (im, im, im)).save(os.path.join(SORTIE, "b_%s.png" % nom))


touches("touches", 4, 7, 1.0, 0.70)
touches("lune", 9, 5, 1.0, 0.82, 2000)
