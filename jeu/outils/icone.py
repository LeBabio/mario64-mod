#!/usr/bin/env python3
"""L'icône du jeu : Ocre, devant une éclaboussure des cinq pigments. Écrit icone.png et icone.ico (Windows).

    xvfb-run godot --path . -- --catalogue <dossier> icone  &&  python3 outils/icone.py <dossier>"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt, gaussian_filter

ICI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
N = 1024
y, x = (np.mgrid[0:N, 0:N] + 0.5) / N
g = np.random.default_rng(12)
hexa = lambda c: np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def lisse(d, l=1.2 / N):
    return np.clip(0.5 - d / l, 0, 1)


def fond():
    """Un carré tout rond de papier, et les pigments qui giclent derrière lui, en pétales."""
    q = np.maximum(np.abs(x - 0.5), np.abs(y - 0.5)) - 0.27
    carre = np.hypot(np.maximum(np.abs(x - 0.5) - 0.27, 0), np.maximum(np.abs(y - 0.5) - 0.27, 0)) + np.minimum(q, 0) - 0.205
    im = np.zeros((N, N, 3)) + hexa("fff6e2") * (1 - 0.05 * y[..., None])
    a = np.degrees(np.arctan2(y - 0.60, x - 0.5))
    r = np.hypot(x - 0.5, y - 0.60)
    cs = ["8a55c8", "2f86e0", "35b0a0", "58b848", "ffcf33", "ff9632", "ee4a3c", "d4509a"]
    n = len(cs)
    larg = 360.0 / n
    tours = 6 * np.sin(r * 14)                                # (elles tournent un peu, comme jetées)
    k = np.floor((a + tours + 360) / larg).astype(int) % n
    f = ((a + tours + 360) / larg) % 1
    for i, c in enumerate(cs):
        m = k == i
        c = hexa(c)
        z = 1 + 0.16 * (0.5 - np.abs(f - 0.42)) - 0.16 * (f > 0.90) + 0.06 * np.sin(r * 60 + i) * (f > 0.6)
        im[m] = np.clip(c * z[m][:, None], 0, 1)
    ombre = np.clip(1 - np.hypot((x - 0.5) / 0.42, (y - 0.70) / 0.46), 0, 1)
    im = im * (1 - 0.30 * ombre[..., None] * np.array([0.6, 0.8, 0.5]))
    # un liseré de papier, puis un trait d'encre
    l = lisse(carre + 0.030)[..., None]
    im = im * l + hexa("fffaf0") * (1 - l)
    l = lisse(carre + 0.008)[..., None]
    im = im * l + hexa("3a2f45") * (1 - l)
    return im, lisse(carre), lisse(carre + 0.030)


def main():
    im, forme, dedans = fond()
    o = Image.open(os.path.join(sys.argv[1], "icone_ocre.png")).convert("RGBA")
    b = o.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox()
    o = o.crop((b[0], b[1], b[2], o.height))
    l = int(N * 1.03)
    o = o.resize((l, int(o.height * l / o.width)), Image.LANCZOS)
    t = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    t.paste(o, (-int(N * 0.075), N - o.height + 4))
    t = np.asarray(t, float) / 255
    a = t[..., 3]
    dehors = distance_transform_edt(a < 0.5)
    blanc = np.clip((20 - dehors) / 1.6, 0, 1)                # un bord de papier découpé, autour de lui
    noir = np.clip((27 - dehors) / 1.6, 0, 1)
    # il dépasse en haut (le béret), mais pas en bas ni sur les côtés
    laisse = np.where((y < 0.42) & (x > 0.2) & (x < 0.93), 1.0, dedans)
    final_a = np.maximum(forme, noir * laisse)
    for (k, c) in ((noir * laisse, hexa("3a2f45")), (blanc * laisse, hexa("fffaf0"))):
        im = im * (1 - k[..., None]) + c * k[..., None]
    k = (a * laisse)[..., None]
    im = im * (1 - k) + t[..., :3] * k
    r = np.dstack([np.clip(im, 0, 1), final_a])
    r = Image.fromarray((r * 255).astype("uint8"), "RGBA")
    r.resize((512, 512), Image.LANCZOS).save(os.path.join(ICI, "icone.png"), optimize=True)
    petits = []
    for n in (256, 128, 64, 48, 32, 24, 16):
        q = r.resize((n, n), Image.LANCZOS)
        if n <= 48:
            q = q.filter(ImageFilter.UnsharpMask(0.6, 70, 0))
        petits.append(q)
    petits[0].save(os.path.join(ICI, "icone.ico"), sizes=[(q.width, q.width) for q in petits], append_images=petits[1:])


main()
