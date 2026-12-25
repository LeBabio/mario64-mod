#!/usr/bin/env python3
"""
Le rivage d'un lieu au bord de la mer (docs/ile.md), pour shaders/mer.gdshader et scripts/mer.gd :
rivage_<lieu>.png  vu du ciel, sur le carré du terrain : rouge, la profondeur (255 : 7 m) ; vert, là où il y a de la mer (ni les lacs, ni les puits).
large_<lieu>.png   de plus loin : rouge, à combien on est de la terre ; vert, à combien on est du pont (un mètre par degré) ; bleu, la profondeur.
"""
import base64
import os
import zlib

import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, distance_transform_edt, label

import pont

ICI = os.path.dirname(os.path.abspath(__file__))
TEXTURES = os.path.join(ICI, "..", "assets", "textures")
FOND, LARGE = 7.0, 220.0


def rivage(nom, D, haut, dec=(0, 0, 0), n=1024, dehors=None, nord=None, evite=None):
    """haut(x, z) : la hauteur du sol ; dec : le décalage du lieu par rapport au bourg (pont.DEC) ; dehors(x, z) : la hauteur du fond ou du pays qui continue au-delà du carré ; nord : un polygone où l'on ne va pas (pas de plage) ; evite(x, z) : là non plus. Rend ce qui va dans infos["mer"]."""
    ax = (np.arange(n) + 0.5) / n * 2 * D - D
    X, Z = np.meshgrid(ax, ax)
    Y = haut(X, Z)
    eau = Y < pont.MER
    q, _ = label(eau)
    bords = np.unique(np.concatenate([q[0], q[-1], q[:, 0], q[:, -1]]))
    mer = np.isin(q, bords[bords > 0])
    m = 2 * D / n                                            # la taille d'une case
    la = binary_dilation(mer, iterations=int(round(2.4 / m)))
    prof = np.clip((pont.MER - Y) / FOND, 0, 1)
    im = np.stack([prof * 255, la * 255.0, 0 * prof], -1)
    Image.fromarray(im.round().astype(np.uint8), "RGB").save(os.path.join(TEXTURES, "rivage_%s.png" % nom), optimize=True)
    # de loin
    k = 512
    E = D + LARGE
    bx = (np.arange(k) + 0.5) / k * 2 * E - E
    U, W = np.meshgrid(bx, bx)
    i, j = np.clip(((U + D) / m).astype(int), 0, n - 1), np.clip(((W + D) / m).astype(int), 0, n - 1)
    terre = ~mer[j, i]
    F = prof[j, i]
    if dehors:
        loin = np.maximum(np.abs(U), np.abs(W)) > D
        Yl = dehors(U[loin], W[loin])
        terre[loin] = Yl > pont.MER
        F[loin] = np.clip((pont.MER - Yl) / FOND, 0, 1)
    d = distance_transform_edt(~terre) * 2 * E / k
    p = pont.distance(U - dec[0], W - dec[2])
    im = np.stack([np.clip(d, 0, 255), np.clip(p, 0, 255), F * 255], -1)
    Image.fromarray(im.round().astype(np.uint8), "RGB").save(os.path.join(TEXTURES, "large_%s.png" % nom), optimize=True)
    code = lambda a: base64.b64encode(zlib.compress(a.astype(np.uint8).tobytes(), 9)).decode()
    nl, nt = n // 4, k // 4                                  # pour les règles du jeu, des cases plus grosses
    grille = dict(la=code(la.reshape(nl, 4, nl, 4).max((1, 3))), nl=nl, terre=code(im.round()[2::4, 2::4, :2]), nt=nt)
    # la feuille de papier, quand il n'y a pas de bleu : des bandes qui couvrent la mer, dans le carré du terrain
    c = 2.5
    nc = int(2 * D / c)
    f = n / nc
    M = np.array([[la[int(a * f):int((a + 1) * f) + 1, int(b * f):int((b + 1) * f) + 1].any() for b in range(nc)] for a in range(nc)])
    cases, ouvertes = [], {}
    for a in range(nc + 1):
        runs = set()
        if a < nc:
            b = 0
            while b < nc:
                if M[a, b]:
                    e = b
                    while e < nc and M[a, e]:
                        e += 1
                    runs.add((b, e))
                    b = e
                else:
                    b += 1
        for r in [r for r in ouvertes if r not in runs]:
            cases.append([round(r[0] * c - D, 2), round(ouvertes.pop(r) * c - D, 2), round(r[1] * c - D, 2), round(a * c - D, 2)])
        for r in runs:
            ouvertes.setdefault(r, a)
    # où la mer rend les gens : du sable en pente douce, au ras de l'eau
    gx, gz = np.gradient(Y, m)
    if nord:
        q = np.array(nord)
        a, b = q, np.roll(q, -1, 0)
        dans = np.zeros(X.shape, bool)
        for (p0, p1) in zip(a, b):
            c = (p0[1] > Z) != (p1[1] > Z)
            dans ^= c & (X < (p1[0] - p0[0]) * (Z - p0[1]) / (p1[1] - p0[1] + 1e-12) + p0[0])
    else:
        dans = np.zeros(X.shape, bool)
    if evite:
        dans |= evite(X, Z)
    ok = ~dans & (Y > pont.MER + 0.15) & (Y < pont.MER + 0.55) & (np.hypot(gx, gz) < 0.30) & binary_dilation(mer, iterations=int(5 / m))
    pl = []
    for (a, b) in np.random.default_rng(3).permutation(np.argwhere(ok)):
        x, z = float(ax[b]), float(ax[a])
        if all((x - u) ** 2 + (z - w) ** 2 > 12.0 ** 2 for (u, _, w, _) in pl):
            pl.append([round(x, 2), round(float(Y[a, b]), 2), round(z, 2), round(float(np.degrees(np.arctan2(gz[a, b], gx[a, b]))), 1)])      # (le dernier : vers la terre)
    print("%s : rivage peint, %d bandes de papier, %d plages" % (nom, len(cases), len(pl)))
    return dict(y=pont.MER, d=D, large=round(E, 2), cases=cases, plages=pl, pont=[round(v, 3) for v in dec], **grille)
