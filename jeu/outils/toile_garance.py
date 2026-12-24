#!/usr/bin/env python3
"""La toile que Garance n'arrive pas à finir (assets/textures/toile_vide.png) : une grande peinture, un dessin, et un trou.

    VUE_NUE=1 godot --resolution 1600x1200 -- --catalogue <dossier> "vue:bourg!tout/26,13,52/-2,6,-4"       (le modèle : p_bourg2.png)
    python3 outils/toile_garance.py <dossier>

À droite, elle est presque finie : de vrais coups de brosse, épais, en lumière du soir. Vers la gauche, on ne voit plus que les
dessous, puis le crayon. Et au premier plan, un endroit qu'elle a gommé cent fois : il y avait quelque chose, ici."""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates, median_filter, sobel

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import croquis as C

W, H = 1536, 1152
C.L, C.H = W, H                                              # (le crayon des croquis, à la taille de la toile)
g = np.random.default_rng(7)


def doux(pas, force=1.0):
    return C.doux(g, pas, force)


def soir(a, y):
    """La lumière de la fin du jour : l'ombre bleuit, le soleil dore, le ciel rougit vers l'horizon."""
    l = a.mean(-1, keepdims=True)
    a = l + (a - l) * 1.18
    o = np.clip((0.62 - l) / 0.5, 0, 1)
    a = a * (1 - o * np.array([0.30, 0.20, 0.02])) + o * np.array([0.03, 0.02, 0.09])
    a = a * (1 + np.clip((l - 0.55) / 0.45, 0, 1) * np.array([0.05, -0.02, -0.16]))
    bleu = np.clip((a[..., 2:3] - np.maximum(a[..., 0:1], a[..., 1:2] * 0.92)) * 5, 0, 1) * (y < 0.46)[..., None]
    k = np.clip(y / 0.42, 0, 1)[..., None]
    ciel = np.array([0.30, 0.50, 0.80]) * (1 - k) + np.array([1.0, 0.72, 0.52]) * k
    return np.clip(a * (1 - bleu * 0.72) + ciel * bleu * 0.72, 0, 1)


def brosse(ref, tailles=((34, 1.0), (17, 1.0), (9, 0.85), (5, 0.55)), poils=6):
    """Des couches de coups de brosse, de plus en plus fins, dans le sens des formes. Rend la peinture et son épaisseur."""
    im = Image.new("RGB", (W, H), (214, 170, 118))            # (une terre claire en dessous : elle se voit entre les coups)
    ep = Image.new("L", (W, H), 110)
    for (r, combien) in tailles:
        b = np.stack([gaussian_filter(ref[..., i], r * 0.45) for i in range(3)], -1)
        l = b @ np.array([0.3, 0.55, 0.15])
        gx, gy = gaussian_filter(sobel(l, 1), r * 0.8), gaussian_filter(sobel(l, 0), r * 0.8)
        vag = doux(180, 1.3)
        fait = np.asarray(im, float) / 255
        ecart = np.abs(gaussian_filter(fait, (r * 0.4, r * 0.4, 0)) - b).sum(-1)
        d, e = ImageDraw.Draw(im), ImageDraw.Draw(ep)
        pts = [(x + g.uniform(-r, r) * 0.5, y + g.uniform(-r, r) * 0.5) for y in np.arange(0, H, r * 0.85) for x in np.arange(0, W, r * 0.95)]
        g.shuffle(pts)
        for (x, y) in pts:
            X, Y = int(min(W - 1, max(0, x))), int(min(H - 1, max(0, y)))
            if r < 30 and ecart[Y, X] < 0.10 / combien or g.random() > combien:
                continue
            c = np.clip(b[Y, X] * g.uniform(0.95, 1.05) + g.normal(0, 0.018, 3), 0, 1)
            q = [(x, y)]
            for k in range(8):
                i, j = int(min(H - 1, max(0, y))), int(min(W - 1, max(0, x)))
                a = math.atan2(gx[i, j], -gy[i, j]) if math.hypot(gx[i, j], gy[i, j]) > 0.012 else vag[i, j]
                u, v = math.cos(a), math.sin(a)
                if k and u * u0 + v * v0 < 0:
                    u, v = -u, -v
                u0, v0 = u, v
                x, y = x + u * r * 0.55, y + v * r * 0.55
                if np.abs(b[int(min(H - 1, max(0, y))), int(min(W - 1, max(0, x)))] - c).sum() > 0.34 and k > 1:
                    break
                q.append((x, y))
            q = np.array(q)
            t = np.gradient(q, axis=0)
            n = np.column_stack([-t[:, 1], t[:, 0]]) / np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-6)
            larg = r * np.sin(np.linspace(0.5, math.pi * 0.86, len(q))) ** 0.5
            for p in range(poils):                            # chaque poil laisse sa teinte et son sillon
                s = (p + 0.5) / poils * 2 - 1
                m = [tuple(z) for z in q + n * (s * larg * 0.5)[:, None]]
                cc = np.clip(c * g.uniform(0.955, 1.045), 0, 1) * 255
                w = max(1, int(r / poils * 1.5))
                d.line(m, fill=tuple(int(z) for z in cc), width=w, joint="curve")
                e.line(m, fill=int(np.clip(118 + 70 * (1 - abs(s)) + g.uniform(-46, 46), 0, 255)), width=w, joint="curve")
    a, h = np.asarray(im, float) / 255, gaussian_filter(np.asarray(ep, float) / 255, 0.8)
    relief = (sobel(h, 1) * -0.6 + sobel(h, 0) * -0.8) * 0.16
    return np.clip(a * (1 + relief[..., None]), 0, 1)


def bandes(m, graine, larg=40, long_=300, angle=-12):
    """Un masque découpé en coups de brosse : un bord qui file, comme quand la brosse est sèche."""
    q = np.random.default_rng(graine)
    im = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(im)
    for _ in range(int(W * H / larg / long_ * 11)):
        x, y = q.uniform(0, W), q.uniform(0, H)
        if q.random() > m[int(y), int(x)]:
            continue
        a = math.radians(angle + q.normal(0, 11))
        n = 9
        for p in range(n):
            o = (p - n / 2) / n * larg
            l0, l1 = q.uniform(0.25, 0.55) * long_, q.uniform(0.25, 0.55) * long_
            d.line([(x - math.cos(a) * l0 - math.sin(a) * o, y - math.sin(a) * l0 + math.cos(a) * o), (x + math.cos(a) * l1 - math.sin(a) * o, y + math.sin(a) * l1 + math.cos(a) * o)], fill=255, width=int(larg / n * 1.25))
    return gaussian_filter(np.asarray(im, float) / 255, 1.0)


def main():
    a = np.asarray(Image.open(os.path.join(sys.argv[1], "p_bourg2.png")).convert("RGB").resize((W, H), Image.LANCZOS), float) / 255
    y, x = np.mgrid[0:H, 0:W]
    u, v = x / W, y / H
    net = np.stack([median_filter(a[..., i], 5) for i in range(3)], -1)
    # le crayon, partout : le dessin est fait depuis longtemps
    p = C.Page(3)
    p.papier = np.array([246, 238, 220.0]) + (gaussian_filter(g.normal(0, 1, (H, W)), 0.8) * 5)[..., None] + (4.5 * np.sin(x * 1.05) * np.sin(y * 1.05))[..., None]      # (de la toile de lin)
    m = dict(lum=net @ np.array([0.3, 0.55, 0.15]), couleur=net, masque=np.ones((H, W)), bords=None)
    p.d_apres(m, np.ones((H, W)), 0.0, contours=1.0, tons=0.75)
    for k in range(5):                                        # les lignes de construction
        p.t([(20, 392 + 2 * k), (980, 398 - k)] if k < 1 else [(880 + 6 * k, 60 * k), (120 * k - 100, 990)], None, 1.3, False)
    for (q, c, e) in p.traits:
        im = Image.new("L", (W, H), 0)
        ImageDraw.Draw(im).line([tuple(z) for z in q], fill=120, width=2)
        p.mine = np.maximum(p.mine, np.asarray(im, float) / 255 * 0.6)
    k = np.clip(p.mine * p.dent, 0, 0.9)[..., None]
    dessin = (p.papier * (1 - k) + C.MINE * k) / 255
    # les dessous : de grands aplats, trop dilués, qui laissent voir le crayon
    flou = np.stack([gaussian_filter(median_filter(net[::4, ::4, i], 9), 2) for i in range(3)], -1)
    flou = np.asarray(Image.fromarray((np.clip(flou, 0, 1) * 255).astype("uint8")).resize((W, H), Image.BICUBIC), float) / 255
    dessous = dessin * (1 - 0.62 * (1 - soir(flou, v)))
    # la peinture
    peint = brosse(soir(net, v))
    bord = u + 0.10 * np.sin(v * 5 + 1) + doux(130, 0.09)
    m1 = bandes(np.clip((bord - 0.13) * 5, 0, 1) * np.clip((1.08 - v) * 9, 0, 1), 1, 60, 380, -8)
    m2 = bandes(np.clip((bord + 0.22 * (0.55 - v) - 0.42) * 6, 0, 1), 2, 34, 230, -16)
    toile = dessin * (1 - m1[..., None]) + dessous * m1[..., None]
    toile = toile * (1 - m2[..., None]) + peint * m2[..., None]
    # l'endroit gommé cent fois : un grand frottis blanc, au premier plan, un peu à gauche du milieu
    cx, cy = 0.385, 0.70
    r = np.hypot((u - cx) / 0.135, (v - cy) / 0.255) + doux(90, 0.16)
    trou = bandes(np.clip((1.12 - r) * 3.2, 0, 1), 5, 30, 170, 64)
    trou = np.maximum(trou, bandes(np.clip((0.95 - r) * 3.2, 0, 1), 6, 26, 150, 112) * 0.9)
    voile = bandes(np.clip((1.55 - r) * 1.6, 0, 1), 8, 40, 260, 78) * 0.34                 # (et tout autour, la couleur qu'elle a étalée en gommant)
    sale = np.stack([gaussian_filter(toile[..., i], 26) for i in range(3)], -1)
    toile = toile * (1 - voile[..., None]) + (sale * 0.45 + 0.55 * np.array([0.98, 0.96, 0.92])) * voile[..., None]
    blanc = np.array([0.992, 0.982, 0.955]) - 0.05 * np.clip(doux(26, 1.0) + doux(9, 0.6), 0, 1)[..., None] * np.array([0.8, 1.0, 1.3])
    reste = np.clip(p.mine * 1.0, 0, 1)[..., None] * 0.10     # (on devine encore les anciens traits)
    toile = toile * (1 - trou[..., None] * 0.96) + (blanc - reste) * trou[..., None] * 0.96
    im = Image.fromarray((np.clip(toile, 0, 1) * 255).astype("uint8")).resize((1024, 768), Image.LANCZOS)
    im.save(os.path.join(C.ICI, "..", "assets", "textures", "toile_vide.png"), optimize=True)


if __name__ == "__main__":
    main()
