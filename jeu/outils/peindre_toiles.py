#!/usr/bin/env python3
"""Peint les toiles des chevalets d'après des captures du jeu :  peindre_toiles.py <dossier des captures>"""
import os
import sys
import numpy as np
from PIL import Image
from repeindre import pinceau, ICI

for nom in ("vallee", "jardin"):
    rng = np.random.default_rng(3)
    im = Image.open(os.path.join(sys.argv[1], nom + "_toile.png")).convert("RGB").crop((160, 0, 1120, 720)).resize((1024, 768), Image.LANCZOS)
    src = np.asarray(im, float)
    g = src.mean(2)
    gx, gy = np.roll(g, -3, 1) - np.roll(g, 3, 1), np.roll(g, -3, 0) - np.roll(g, 3, 0)
    t = np.full_like(src, 1.0) * np.array([228, 206, 168])
    for (n, lo, la, f) in ((2600, 90, 30, 0.85), (7000, 48, 15, 0.85), (11000, 24, 8, 0.9)):
        for _ in range(n):
            y, x = rng.integers(0, 768), rng.integers(0, 1024)
            a = np.arctan2(gx[y, x], -gy[y, x]) if np.hypot(gx[y, x], gy[y, x]) > 14 else rng.normal(0.25, 0.35)
            p, d = pinceau(rng, lo * rng.uniform(.7, 1.2), la * rng.uniform(.7, 1.3), a)
            y0, y1, x0, x1 = max(0, y - d), min(768, y + d + 1), max(0, x - d), min(1024, x + d + 1)
            p = p[y0 - y + d:y1 - y + d, x0 - x + d:x1 - x + d, None] * f
            c = src[y, x] * rng.normal(1, 0.05) + rng.normal(0, 5, 3)
            t[y0:y1, x0:x1] += (c - t[y0:y1, x0:x1]) * p
    Image.fromarray(np.clip(t, 0, 255).astype(np.uint8)).save(os.path.join(ICI, "..", "assets", "textures", "toile_%s.png" % nom))
