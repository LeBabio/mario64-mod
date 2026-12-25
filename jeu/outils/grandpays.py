#!/usr/bin/env python3
"""
Le Grand Pays (acte 2) : la table de travail de Garance, devenue un paysage. On y va à pied par la porte du nord du bourg.
Au sud le pré aux cerfs-volants, à l'ouest la forêt des crayons puis la mer, à l'est la montagne pliée (et l'entrée de la Mine),
au nord-ouest la plage aux brouillons, au nord-est l'encrier renversé, et tout au nord, sur sa colline, le Grand Cadre.

    python3 outils/grandpays.py           # le lieu
    python3 outils/grandpays.py --sol     # la peinture du sol
"""
import math
import os
import sys

import numpy as np

import lointains
import mer
import pont
from bati import Piece, maille, ry, smax
from bourg import P_, bruit2, dist_rue, lisse, lisser_pts
from pays import Pays, solide
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

D = 150.0
Y_EAU = -0.8
LAC, MONT, CADRE, ENCRIER, BUTTE, FORET = (52.0, 6.0), (97.0, 4.0), (0.0, -108.0), (78.0, -84.0), (31.0, 104.0), (-74.0, 56.0)
A_MINE = 8.0                                               # l'angle de l'entrée de la Mine, au pied de la montagne (0 : au sud)
X_PONT = 5.0
RIV = lambda x: 4.0 + 9.0 * np.sin(np.asarray(x, float) / 25.0 + 0.3)


def au_pied(a, r):
    return MONT[0] + r * math.sin(math.radians(a)), MONT[1] + r * math.cos(math.radians(a))


ZP = float(RIV(X_PONT))
RUES = [(lisser_pts(p), w) for (p, w) in (
    ([(0, 129), (0, 124), (1, 115), (0, 104), (0, 88), (-4, 66), (2, 44), (X_PONT, 30), (X_PONT, ZP + 9)], 2.3),
    ([(X_PONT, ZP - 9), (4, -14), (-3, -34), (1, -56), (-2, -74), (0, -92)], 2.1),
    ([(0, 90), (-20, 84), (-38, 72), (-56, 66), (-74, 72), (-88, 84), (-99, 94.2), (-116, 108.5), (-138, 118), (-165, 122.7)], 1.9),
    ([(-2, 74), (20, 66), (44, 58), (68, 56), (88, 52), au_pied(A_MINE, 33.5)], 1.9),
    ([(-1, -40), (22, -46), (42, -60), (58, -72)], 1.6), ([(-2, -42), (-26, -46), (-50, -46), (-76, -50), (-98, -52)], 1.6),
    ([(66, 56), (76, 66.5), (84, 78), (94, 88.7), (110, 105), (128, 113.5), (160, 111), (204, 104)], 1.8))]
PANNEAUX = ((-30.0, -49.8, 0), (20.5, -50.4, 350), (47.0, -56.4, 235), (-5.4, -64.0, 80))        # les panneaux d'affichage, et leurs punaises
# le dernier : le col de la Vallée. Les deux cols continuent au-delà du carré, jusqu'aux lieux qu'on voit au loin (lointains.py)
COLS = (RUES[2][0], RUES[-1][0])
RUES_BOIS = RUES[:2] + [(lisser_pts([(0, 90), (-20, 84), (-38, 72), (-56, 66), (-74, 72), (-88, 84), (-99, 94.2), (-116, 110)]), 1.9)] + RUES[3:-1]


def cote(x, z):
    """Distance à la mer (négative dedans). La côte : falaise devant la forêt, plage au nord-ouest."""
    return x + 110 - 6.0 * np.sin(z / 24.0) - 2.0 * np.sin(z / 9.0) + 70 * lisse(62, 96, z) + 70 * lisse(-92, -124, z)


def cote_sud(x, z):
    """Distance à la mer du sud. Au milieu, une plage, où le pont du bourg arrive ; plus loin, des falaises."""
    return 132 + 2.5 * np.sin(x / 17.0) + 1.1 * np.sin(x / 6.3 + 1) - z


def sable_sud(x):
    return lisse(72, 52, np.abs(x))


def eau(x, z):
    """Distance à l'eau : négative dedans."""
    pente = 9.0 / 25.0 * np.cos(x / 25.0 + 0.3)
    riv = np.maximum(np.abs(z - RIV(x)) / np.sqrt(1 + pente * pente) - 5.2 - 0.6 * np.sin(x / 6.0), x - LAC[0])
    a = np.arctan2(z - LAC[1], x - LAC[0])
    lac = np.hypot(x - LAC[0], z - LAC[1]) - (11.0 + 0.9 * np.sin(3 * a) + 0.5 * np.sin(5 * a + 1))
    return np.minimum(np.minimum(np.minimum(riv, lac), cote(x, z)), cote_sud(x, z))


def relief(x, z):
    r, a = np.hypot(x, z), np.arctan2(z, x)
    g = lambda c, s: np.exp(-((x - c[0]) ** 2 + (z - c[1]) ** 2) / (2 * s * s))
    y = 3.4 + 1.5 * np.sin(x / 21.0 + 0.6) * np.cos(z / 19.0) + 1.0 * np.sin(x / 11.0 - z / 14.0) + 0.12 * np.sin(x / 3.1 + z / 3.9)
    y = y + 7.5 * g(BUTTE, 8.5) + 3.2 * g(FORET, 26) + 9.5 * g(CADRE, 17) + 3.6 * g(ENCRIER, 16) + 5.0 * g((-34, -92), 11) + 4.5 * g((44, 22 + 60), 0.1) + 4.0 * g((-40, 22), 10) + 5.0 * g((40, -20), 9)
    plage = lisse(-6, -26, z) * lisse(44, 6, cote(x, z))   # la plage descend doucement
    cs = cote_sud(x, z)
    y = y * (1 - 0.82 * plage) * (1 - 0.74 * lisse(14, 3, cs) * sable_sud(x))
    rue = np.min([dist_rue(x, z, p) for (p, _) in (RUES[0], RUES[2], RUES[-1])], axis=0)
    b = r - (124 + 2.5 * np.sin(3 * a + 1.0) + 1.4 * np.sin(7 * a))
    nord = lisse(-0.55, -0.92, z / np.maximum(r, 1))
    haut = (15 - 11.5 * nord) + 2.2 * np.sin(a * 9) + 1.0 * np.sin(a * 21)
    haut = haut * np.where(z > 0, lisse(40, 74, np.abs(x)), 1.0)          # au sud, le talus s'efface : c'est la plage, et le pont
    y = y + haut * lisse(0, 13, b) * lisse(3, 26, cote(x, z)) * lisse(1.5, 9, cs) * lisse(2.6, 12.5, rue)
    d = eau(x, z)
    y = y * lisse(-0.6, 4.6, d) - 4.6 * lisse(0.8, -5.0, d) - 2.4 * lisse(-6, -22, np.minimum(cote(x, z), cs))
    w = sable_sud(x) * lisse(17, 9, cs) * (z > 90)         # la plage du sud descend tout doucement, jusque sous l'eau
    return y * (1 - w) + np.interp(cs, (-20, -11, -5, 0, 6, 12, 17), (-7.0, -5.0, -2.5, -0.9, 0.0, 0.9, 1.9)) * w


def masques_bois(x, z):
    return masques(x, z, RUES_BOIS)


def masques(x, z, rues=RUES):
    n = 0.34 * bruit2(x, z, 2.8, 1) + 0.18 * bruit2(x, z, 1.0, 2)
    terre = np.min([dist_rue(x, z, p) - w for (p, w) in rues] + [np.hypot(x, z - 88) - 6.0, np.hypot(x - CADRE[0], z - CADRE[1] - 13) - 8.5], axis=0)
    bande = np.where(cote(x, z) < 60, np.minimum(eau(x, z) - 1.4, cote(x, z) - 1.5 - 13.0 * lisse(-8, -26, z)), eau(x, z) - 1.4)
    cs = cote_sud(x, z)
    bande = np.minimum(bande, cs - 1.2 - 11.0 * sable_sud(x))
    return 9 + 0 * x, terre + n, bande + n * 1.6


# ------------------------------------------------------------------------------------------------ du papier plié
def facettes(T, teintes, graine=0, plis="fff8ea", ep=0.045, tex="uni"):
    """Des triangles à plat, chacun d'une teinte voisine, avec les plis marqués d'un trait clair. T : (n, 3, 3)."""
    T = np.asarray(T, float)
    n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    l = np.linalg.norm(n, axis=1)
    T, n = T[l > 1e-6], n[l > 1e-6] / l[l > 1e-6][:, None]
    g = np.random.default_rng(graine)
    k = g.integers(0, len(teintes), len(T))
    P = []
    for i, c in enumerate(teintes):
        t = T[k == i]
        if len(t):
            P.append(Piece(tex, c, t.reshape(-1, 3), np.repeat(n[k == i], 3, 0), np.arange(3 * len(t)).reshape(-1, 3)[:, [0, 2, 1]]))
    if plis:                                               # les plis : de fines baguettes le long des arêtes
        vus, vv, nn, tt, q = set(), [], [], [], 0
        for (t, m) in zip(T, n):
            for a, b in ((0, 1), (1, 2), (2, 0)):
                cle = tuple(sorted((tuple(np.round(t[a], 2)), tuple(np.round(t[b], 2)))))
                if cle in vus:
                    continue
                vus.add(cle)
                d = t[b] - t[a]
                d = d / max(np.linalg.norm(d), 1e-6)
                u = np.cross(d, V(0, 1, 0) if abs(d[1]) < 0.9 else V(1, 0, 0))
                u /= np.linalg.norm(u)
                w = np.cross(d, u)
                A = [ep * (math.cos(s) * u + math.sin(s) * w) for s in np.arange(4) * math.pi / 2]
                vv += [t[a] + s for s in A] + [t[b] + s for s in A]
                nn += [s / ep for s in A] * 2
                for i in range(4):
                    j = (i + 1) % 4
                    tt += [(q + i, q + 4 + i, q + j), (q + j, q + 4 + i, q + 4 + j)]
                q += 8
        P.append(Piece(tex, plis, np.array(vv), np.array(nn), np.array(tt)))
    v = T.reshape(-1, 3)
    return P, (v, np.repeat(n, 3, 0), np.arange(len(v)).reshape(-1, 3))


NF = 36
MARCHES = ((225, 258, 0.0, 9.0, 32.0, 27.0), (48, 88, 9.0, 18.0, 21.6, 18.0), (228, 292, 18.0, 27.0, 12.6, 9.5))        # angles, hauteurs, rayon du mur en bas et en haut
ENCOCHES = (150, 330)                                      # deux failles dans la première terrasse


def montagne():
    """Trois terrasses, comme une cocotte à étages. y = 0 au pied."""
    g = np.random.default_rng(12)
    A = np.radians(np.arange(NF) * 360 / NF)
    an = [(-3.0, 33.0, 0.0), (4.4, 30.6, 1.3), (9.0, 27.0, 0.0), (9.0, 21.6, 0.0), (13.6, 20.6, 0.9), (18.0, 18.0, 0.0), (18.0, 12.6, 0.0), (22.6, 11.6, 0.7), (27.0, 9.5, 0.0), (27.0, 5.0, 0.0), (29.4, 3.7, 0.5), (32.0, 2.1, 0.0)]
    R = []
    for i, (y, r, j) in enumerate(an):
        rr = r + (g.uniform(-1, 1, NF) * j if j else 0) * np.ones(NF)
        yy = np.full(NF, y) + (g.uniform(-1, 1, NF) * j if j else 0)
        if i in (1, 4, 7):                                 # les murs font des plis en accordéon ; pas sous les escaliers
            z = np.where(np.arange(NF) % 2 == 0, 0.9, -0.9) * (1.1 if i == 1 else 0.8)
            for (a0, a1, *_), q in zip(MARCHES, (1, 4, 7)):
                if q == i:
                    d = np.degrees(A)
                    z = np.where((d > a0 - 14) & (d < a1 + 14), 0, z)
                    rr = np.where((d > a0 - 14) & (d < a1 + 14), r, rr)
                    yy = np.where((d > a0 - 14) & (d < a1 + 14), y, yy)
            rr = rr + z
        if i in (2, 3):
            for e in ENCOCHES:
                k = int(e / 360 * NF)
                yy[k] = 4.6 if i == 2 else 6.0
        R.append(np.column_stack([rr * np.sin(A), yy, rr * np.cos(A)]))
    T = []
    for i in range(len(R) - 1):
        for k in range(NF):
            m = (k + 1) % NF
            a, b, c, d = R[i][k], R[i][m], R[i + 1][m], R[i + 1][k]
            T += [(a, b, c), (a, c, d)] if (k + i) % 2 else [(a, b, d), (b, c, d)]
    s = V(0, 32.0, 0)
    T += [(R[-1][k], R[-1][(k + 1) % NF], s) for k in range(NF)]
    T = np.array(T)
    ym = T[:, :, 1].mean(1)
    P, S = [], []
    for (lo, hi, c) in ((-9, 9.0, ("7fb8b4", "74aeb0", "8cc3bb", "6aa4aa")), (9.0, 18.0, ("a9d2bf", "9cc9b8", "b8dcc6", "93c1b4")), (18.0, 27.0, ("e6e0bd", "dcd5b0", "efe9cb", "d4cda8")), (27.0, 40, ("fff6e4", "f6ecd6", "fffaf0", "f0e4cc"))):
        m = (ym >= lo) & (ym < hi)
        p, q = facettes(T[m], c, int(hi))
        P += p
        S.append(q)
    for (a0, a1, y0, y1, r0, r1) in MARCHES:
        p, q = escalier(a0, a1, y0, y1, r0, r1)
        P += p
        S += q
    return P, S


def escalier(a0, a1, y0, y1, r0, r1, larg=2.7, n=18):
    """Une bande de papier pliée en accordéon, qui monte le long du mur ; dessous, une rampe douce pour les pieds."""
    pt = lambda a, r, y: V(r * math.sin(math.radians(a)), y, r * math.cos(math.radians(a)))
    T, C, N = [], [], n
    h = (y1 - y0) / n
    for i in range(N):
        u, w = i / N, (i + 1) / N
        a, b = a0 + (a1 - a0) * u, a0 + (a1 - a0) * w
        ra, rb = r0 + (r1 - r0) * u - 0.7, r0 + (r1 - r0) * w - 0.7
        y = y0 + h * (i + 1)
        p, q, r, s = pt(a, ra, y), pt(a, ra + larg + 0.7, y), pt(b, rb + larg + 0.7, y), pt(b, rb, y)
        T += [(p, q, r), (p, r, s)]                                                       # le dessus de la marche
        bas = V(0, -h, 0)
        T += [(p + bas, q + bas, q), (p + bas, q, p)]                                     # la contremarche
        f = V(0, -min(1.3, y - y0 + 1.2), 0)                                              # la joue, du côté du vide
        T += [(q, q + f, r + f), (q, r + f, r)]
        T += [(p + f, s + f, r + f), (p + f, r + f, q + f)]
        # la rampe : du nez d'une marche au nez de la suivante
        y1_, y2_ = y0 + h * (i + 0.55), y0 + h * (i + 1.55 if i < N - 1 else i + 1)
        A, B, C_, D_ = pt(a, ra, y1_), pt(a, ra + larg + 0.7, y1_), pt(b, rb + larg + 0.7, y2_), pt(b, rb, y2_)
        C += [(A, B, C_), (A, C_, D_)]
        e = V(0, -1.2, 0)
        C += [(B, B + e, C_ + e), (B, C_ + e, C_), (A + e, D_ + e, C_ + e), (A + e, C_ + e, B + e)]
        if i == 0:
            C += [(A + e, B + e, B), (A + e, B, A)]
        if i == N - 1:                                                                    # un petit palier, jusqu'à la terrasse
            c = b + math.degrees(3.4 / rb) * (1 if a1 > a0 else -1)
            E, F = pt(c, rb + larg + 0.7, y1), pt(c, rb - 1.0, y1)
            s, r = pt(b, rb - 1.0, y1), pt(b, rb + larg + 0.7, y1)
            T += [(s, r, E), (s, E, F), (r, r + e, E + e), (r, E + e, E), (E, E + e, F + e), (E, F + e, F), (s + e, F + e, E + e), (s + e, E + e, r + e)]
            C += [(s, r, E), (s, E, F), (r, r + e, E + e), (r, E + e, E), (E, E + e, F + e), (E, F + e, F), (s + e, F + e, E + e), (s + e, E + e, r + e)]
    P, _ = facettes(np.array(T), ("f3a57f", "f7b792", "ee9870"), 3, "fff3e2", 0.035)
    C = np.array(C)
    v = C.reshape(-1, 3)
    return P, [(v, np.zeros_like(v), np.arange(len(v)).reshape(-1, 3))]


def bateau(l=7.0, c=("fffaf0", "f4ead8", "e8dcc6")):
    """Le bateau en papier qu'on sait tous plier. La flottaison est en y = 0, l'avant vers +x."""
    L, b, h = l / 2, l * 0.20, l * 0.20
    q = [V(L, h, 0), V(-L, h, 0), V(0, -0.10 * l, b * 0.55), V(0, -0.10 * l, -b * 0.55), V(0, h * 0.82, b), V(0, h * 0.82, -b), V(0, l * 0.36, 0), V(-0.42 * l, h * 0.1, 0), V(0.42 * l, h * 0.1, 0)]
    av, ar, ga, dr, hg, hd, so, bar, bav = q
    T = []
    for s in (0, 1):
        f, m = (ga, hg) if s == 0 else (dr, hd)
        t = [(av, m, f), (av, f, bav), (ar, f, m), (ar, bar, f), (so, bar + V(0.16 * l, 0.05 * l, 0), bav + V(-0.16 * l, 0.05 * l, 0))]
        T += t if s == 0 else [(x, z, y) for (x, y, z) in t]
    T += [(bar, ga, dr), (bav, dr, ga)]
    P, S = facettes(np.array(T), c, 5, "cfc2ac", 0.03)
    pl = lambda p: np.maximum(np.abs(p[:, 1] - h * 0.42) - 0.08, np.abs(p[:, 2]) - b * 0.82 * np.clip(1 - np.abs(p[:, 0]) / (L * 0.94), 0, 1))
    pont = solide("uni", "f4ead8", pl, (-L, 0, -b), (L, h, b), 0.12, 500, 0.16)
    return P + [Piece(k.tex, k.couleur, k.v, -k.n, k.t[:, [0, 2, 1]]) for k in P[:-1]] + [pont[0]], [S, pont[1]]


def boule_facettes(n):
    """Une boule de triangles (un icosaèdre redécoupé n fois)."""
    q = (1 + math.sqrt(5)) / 2
    v = np.array([(-1, q, 0), (1, q, 0), (-1, -q, 0), (1, -q, 0), (0, -1, q), (0, 1, q), (0, -1, -q), (0, 1, -q), (q, 0, -1), (q, 0, 1), (-q, 0, -1), (-q, 0, 1)], float)
    t = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    T = np.array([[v[i] for i in f] for f in t])
    for _ in range(n):
        a, b, c = T[:, 0], T[:, 1], T[:, 2]
        d, e, f = (a + b) / 2, (b + c) / 2, (c + a) / 2
        T = np.concatenate([np.stack(k, 1) for k in ((a, d, f), (d, b, e), (f, e, c), (d, e, f))])
    return T / np.linalg.norm(T, axis=2, keepdims=True)


def froisse(r=2.0, graine=0):
    """Un brouillon froissé en boule : une pierre de papier, toute en facettes, avec un bout de dessin raté qui dépasse."""
    g = np.random.default_rng(graine)
    T = boule_facettes(2 if r < 2.2 else 3)
    v, inv = np.unique(np.round(T.reshape(-1, 3), 5), axis=0, return_inverse=True)
    v = v / np.linalg.norm(v, axis=1, keepdims=True)
    d = g.normal(size=(26, 3))
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    k = g.uniform(0.80, 0.98, 26)
    gros = np.min(np.where(v @ d.T > 0.15, k / np.maximum(v @ d.T, 0.15), 9.0), axis=1)          # de grands pans
    p = v * (np.minimum(gros, 1.08) * (1 + g.uniform(-0.055, 0.055, len(v))))[:, None]             # puis des petits plis
    p = p + g.normal(0, 0.022, p.shape)
    haut = 0.74 + 0.012 * g.normal(size=len(v))
    p[:, 1] = np.where(p[:, 1] > haut, haut, p[:, 1])                                              # le dessus est à peu près plat : on peut s'y poser
    T = (p * r)[inv.reshape(-1)].reshape(-1, 3, 3)
    P, C = facettes(T, ("fff7e8", "f3e6cf", "e6d5b8", "faeed9", "ddcaa9"), graine, None)
    e = r * 0.8
    return P, [C, maille(boule((0, -0.04 * r, 0), 0.66 * r), (-e, -e, -e), (e, e, e), r * 0.2, 120)]      # un noyau : elle n'est pas creuse


# ------------------------------------------------------------------------------------------------ les outils de l'atelier, en grand
hexa = lambda p, r: np.max([np.abs(p[:, 0] * math.cos(a) + p[:, 2] * math.sin(a)) for a in (0, math.pi / 3, 2 * math.pi / 3)], axis=0) - r


def crayon(h=10.0, r=1.2, c="e2503c", tete="plat"):
    """Un crayon planté debout ; y = 0 au sol, le dessus en y = h. tete : plat (scié), pointe (taillé) ou gomme (à l'envers)."""
    e = r * 1.25
    b = lambda p: -2.0 - p[:, 1]
    if tete == "pointe":
        cone = lambda p: (np.hypot(p[:, 0], p[:, 2]) - (h - p[:, 1]) * 0.36) * 0.94
        dur = lambda p: np.maximum(np.maximum(hexa(p, r), cone(p)), b(p))
        yb = h - r * 3.3
        P = [P_("uni", c, lambda p: np.maximum(np.maximum(hexa(p, r), cone(p) + 0.05 * r), b(p)), (-e, -2, -e), (e, h, e), 0.16, 900),
             P_("bois", "efc58e", lambda p: np.maximum(np.maximum(hexa(p, r - 0.05 * r), cone(p)), np.maximum(yb - 0.4 - p[:, 1], p[:, 1] - h + 0.85 * r)), (-e, yb - 0.6, -e), (e, h, e), 0.10, 700),
             P_("uni", c, lambda p: np.maximum(cone(p) - 0.02, h - 0.95 * r - p[:, 1]), (-r * 0.6, h - 1.1 * r, -r * 0.6), (r * 0.6, h + 0.1, r * 0.6), 0.05, 260)]
        return P, [maille(dur, (-e, -2, -e), (e, h, e), 0.24, 420)]
    if tete == "gomme":
        P = [P_("uni", c, lambda p: np.maximum(np.maximum(hexa(p, r * 0.94), p[:, 1] - h + 1.5 * r), b(p)), (-e, -2, -e), (e, h, e), 0.16, 800),
             P_("uni", "d9b45a", tour([(h - 1.7 * r, r * 0.96), (h - 1.6 * r, r * 1.05), (h - 1.45 * r, r * 0.97), (h - 1.3 * r, r * 1.05), (h - 1.15 * r, r * 0.97), (h - r, r * 1.05), (h - 0.85 * r, r * 0.97)]), (-e, h - 1.8 * r, -e), (e, h - 0.7 * r, e), 0.09, 700),
             P_("uni", "f28fa8", tour([(h - r, r * 0.92), (h - 0.3, r * 0.94), (h - 0.08, r * 0.86), (h, r * 0.70)]), (-e, h - 1.1 * r, -e), (e, h + 0.1, e), 0.09, 500)]
        return P, [maille(unir(lambda p: np.maximum(np.maximum(hexa(p, r * 0.94), p[:, 1] - h + 1.3 * r), b(p)), tour([(h - 1.7 * r, r * 1.02), (h - 0.3, r * 0.98), (h - 0.05, r * 0.90), (h, r * 0.74)])), (-e, -2, -e), (e, h + 0.2, e), 0.22, 420)]
    f = lambda p: smax(np.maximum(hexa(p, r), b(p)), p[:, 1] - h, 0.05)
    P = [P_("uni", c, lambda p: np.maximum(f(p), p[:, 1] - h + 0.07), (-e, -2, -e), (e, h, e), 0.16, 800),
         P_("bois", "efc58e", lambda p: np.maximum(np.maximum(hexa(p, r - 0.07), p[:, 1] - h), h - 0.4 - p[:, 1]), (-e, h - 0.5, -e), (e, h + 0.1, e), 0.07, 420),
         P_("uni", c, tour([(h - 0.2, r * 0.30), (h + 0.015, r * 0.30)]), (-r * 0.5, h - 0.3, -r * 0.5), (r * 0.5, h + 0.1, r * 0.5), 0.05, 200)]
    return P, [maille(f, (-e, -2, -e), (e, h + 0.2, e), 0.22, 360)]


def copeau(r=1.4, graine=0, c="e2503c"):
    """Un copeau de crayon : une collerette de bois ourlée de couleur."""
    g = np.random.default_rng(graine)
    a0 = g.uniform(0, 6)
    def f(p, d=0.0, i=0.0):
        a, q = np.arctan2(p[:, 2], p[:, 0]), np.hypot(p[:, 0], p[:, 2])
        y = 0.55 * r * (1 - q / r) + 0.10 * r * np.sin(a * 9 + a0) * (q / r) ** 2 + 0.16 * r * ((a - a0) % 6.283) / 6.283
        return np.maximum(np.maximum(np.abs(p[:, 1] - y) - 0.035 - d, q - r), i - q) * 0.75
    e = r * 1.1
    return [P_("bois", "efc58e", lambda p: f(p, 0, 0.18 * r), (-e, -0.4, -e), (e, r, e), 0.06, 900), P_("uni", c, lambda p: f(p, 0.02, 0.90 * r), (-e, -0.4, -e), (e, r, e), 0.05, 800)], []


def regle(l=24.0, larg=1.7):
    """Le pont : un double décimètre posé d'une rive à l'autre, le long de z ; le dessus en y = 0."""
    f = boite((0, -0.18, 0), (larg, 0.18, l / 2), 0.06)
    A = solide("bois", "f0cf86", f, (-larg - 0.2, -0.5, -l / 2 - 0.2), (larg + 0.2, 0.2, l / 2 + 0.2), 0.12, 700, 0.2)
    t = []
    for k in range(int((l - 1) / 0.4) + 1):                # les graduations : de petites plaques sombres
        q, z = (0.8 if k % 10 == 0 else 0.55 if k % 5 == 0 else 0.30), -l / 2 + 0.5 + 0.4 * k
        t.append((larg - 2 * q, larg, z - 0.035, z + 0.035))
    T = [((a, 0.012, c), (b, 0.012, c), (b, 0.012, d)) for (a, b, c, d) in t] + [((a, 0.012, c), (b, 0.012, d), (a, 0.012, d)) for (a, b, c, d) in t]
    P = [A[0]] + facettes(np.array(T), ("5a4636",), 0, None)[0]
    P.append(P_("uni", "c9a55a", unir(*[tour([(-0.05, 0.42), (0.016, 0.42)], c=(-larg + 0.75, 0, s * (l / 2 - 0.9))) for s in (-1, 1)]), (-larg, -0.1, -l / 2), (larg, 0.06, l / 2), 0.05, 400))
    r = unir(*[boudin((s * (larg + 0.02), 0.0, -l / 2), (s * (larg + 0.02), 0.0, l / 2), 0.05) for s in (-1, 1)])
    return P + [P_("uni", "d9b45a", r, (-larg - 0.2, -0.2, -l / 2 - 0.1), (larg + 0.2, 0.2, l / 2 + 0.1), 0.05, 600)], [A[1]]


def pinceau(l=22.0, r=0.85, c="3f86c8", poil="f2b63c"):
    """Un pinceau couché, le long de x : le manche, la virole et les poils. Le dessus du manche est en y = 0."""
    k = lambda x: r * (0.62 + 0.42 * np.sin(np.clip((x + l / 2) / l, 0, 1) * 2.6))
    f = lambda p: np.maximum(np.hypot(p[:, 1] + k(p[:, 0]), p[:, 2]) - k(p[:, 0]), np.maximum(p[:, 0] - l / 2, -l / 2 - p[:, 0])) * 0.95
    R = rot(0, 0, 90)
    x0 = l / 2
    vir = lambda p: np.maximum(np.hypot(p[:, 1] + r * 0.9, p[:, 2]) - r * (0.92 + 0.05 * np.sin(p[:, 0] * 7)), np.abs(p[:, 0] - x0 - 1.0) - 1.4)
    q = lambda x: r * 1.15 * np.sqrt(np.clip(np.sin(np.clip((x - x0 - 1.6) / 5.2, 0, 1) ** 0.75 * 2.75 + 0.36), 0, None))
    po = lambda p: np.maximum(np.hypot(p[:, 1] + r * 0.9, p[:, 2]) - q(p[:, 0]) * (1 + 0.05 * np.sin(np.arctan2(p[:, 1] + r * 0.9, p[:, 2]) * 11)), x0 + 1.6 - p[:, 0]) * 0.7
    e = r * 1.6
    A, B_, C_ = solide("bois", c, f, (-l / 2 - 0.2, -2 * r - 0.4, -e), (l / 2 + 0.2, 0.3, e), 0.12, 1300, 0.2), solide("uni", "d9b45a", vir, (x0 - 0.8, -2.2 * r, -e), (x0 + 2.8, 0.5, e), 0.10, 700, 0.2), \
        solide("uni", poil, po, (x0 + 1.4, -2.6 * r, -e), (x0 + 7.4, 0.8, e), 0.10, 1300, 0.22)
    return [A[0], B_[0], C_[0]], [A[1], B_[1], C_[1]]


L_C, H_C, Y_C = 11.0, 7.6, 10.2                            # la demi-largeur et la demi-hauteur de l'ouverture, et son milieu


def grand_cadre():
    """Un cadre doré, debout sur sa colline, face au sud ; dedans, la feuille blanche. On grimpe par-derrière."""
    ouv = lambda p: np.maximum(np.abs(p[:, 0]) - L_C, np.abs(p[:, 1] - Y_C) - H_C)
    def moulure(p, dedans=0.0):
        q = np.stack([np.abs(p[:, 0]) - L_C, np.abs(p[:, 1] - Y_C) - H_C], 1)
        d = np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0)        # distance à l'ouverture
        prof = np.interp(d, [0.0, 0.25, 0.6, 1.1, 1.7, 2.1, 2.6, 2.9], [0.45, 0.75, 0.62, 0.95, 1.25, 1.05, 1.30, 0.9])
        return np.maximum(np.maximum(-d - 0.05, d - 2.9), np.abs(p[:, 2]) - prof - dedans)
    orne = [oeuf((s * (L_C + 1.45), Y_C + t * (H_C + 1.45), 1.0), (1.9, 1.9, 0.65)) for s in (-1, 1) for t in (-1, 1)]
    orne += [oeuf((0, Y_C + H_C + 1.6, 1.0), (2.6, 1.25, 0.6)), oeuf((0, Y_C - H_C - 1.4, 1.0), (2.2, 0.9, 0.5))]
    for s in (-1, 1):
        orne += [chemin([(s * 2.0, Y_C + H_C + 1.5, 1.05), (s * 4.0, Y_C + H_C + 1.9, 1.1), (s * 5.4, Y_C + H_C + 1.3, 1.05), (s * 6.0, Y_C + H_C + 1.8, 1.0)], [0.42, 0.34, 0.26, 0.14]),
                 chemin([(s * (L_C + 1.5), Y_C + 5.2, 1.05), (s * (L_C + 1.0), Y_C + 3.6, 1.1), (s * (L_C + 1.8), Y_C + 2.2, 1.0)], [0.34, 0.30, 0.14]),
                 chemin([(s * (L_C + 1.5), Y_C - 5.2, 1.05), (s * (L_C + 1.0), Y_C - 3.6, 1.1), (s * (L_C + 1.8), Y_C - 2.2, 1.0)], [0.34, 0.30, 0.14])]
    f = fondre(0.18, moulure, *orne)
    lo, hi = (-L_C - 3.6, Y_C - H_C - 3.2, -1.6), (L_C + 3.6, Y_C + H_C + 3.4, 1.9)
    A = solide("uni", "e8b43c", f, lo, hi, 0.20, 9000, 0.34)
    dos = solide("bois", "9a6a45", lambda p: np.maximum(ouv(p) - 0.6, np.abs(p[:, 2] + 0.30) - 0.16), (-L_C - 1, Y_C - H_C - 1, -0.7), (L_C + 1, Y_C + H_C + 1, 0.1), 0.30, 600, 0.5)
    t = lambda p: np.maximum(np.maximum(ouv(p) - 0.2, -0.16 - p[:, 2]), p[:, 2] - 0.10 - 0.05 * np.sin(p[:, 0] * 0.9) * np.sin(p[:, 1] * 0.7))
    toile = P_("crepi", "fdfaf2", t, (-L_C - 0.4, Y_C - H_C - 0.4, -0.3), (L_C + 0.4, Y_C + H_C + 0.4, 0.4), 0.22, 1600)
    # deux gros pieds de pierre
    pi = [solide("pierre", "d9cbb2", boite((s * (L_C - 1.5), -0.2, 0), (2.6, 1.1, 2.4), 0.35), (s * (L_C - 1.5) - 3, -1.5, -2.8), (s * (L_C - 1.5) + 3, 1.2, 2.8), 0.18, 400) for s in (-1, 1)]
    # derrière : des traverses de bois, comme au dos d'un vrai tableau
    tr = unir(boite((0, Y_C, -0.72), (L_C + 0.6, 0.45, 0.30), 0.08), *[boite((x, Y_C, -0.72), (0.45, H_C + 0.6, 0.30), 0.08) for x in (-5.5, 5.5)])
    T = solide("bois", "8a5a38", tr, (-L_C - 1, Y_C - H_C - 1, -1.2), (L_C + 1, Y_C + H_C + 1, -0.3), 0.14, 900, 0.24)
    return [A[0], dos[0], toile, T[0]] + [k[0] for k in pi], [A[1], dos[1], T[1]] + [k[1] for k in pi]


def encrier():
    """Un encrier renversé, couché vers +z : on entre par le goulot. Le sol intérieur est vers y = 0,35."""
    r, L, rg = 6.2, 7.0, 3.2
    dehors = lambda p: np.where(p[:, 2] < L, np.hypot(np.maximum(np.hypot(p[:, 0], p[:, 1] - r) - r + 1.6, 0), np.maximum(np.abs(p[:, 2]) - L + 1.6, 0)) - 1.6 + np.minimum(np.maximum(np.hypot(p[:, 0], p[:, 1] - r) - r + 1.6, np.abs(p[:, 2]) - L + 1.6), 0), 99.0)
    axe = 3.35                                              # le goulot est plus bas que le milieu : la bouteille penche
    gou = lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - axe) - rg - 0.30 * np.exp(-((p[:, 2] - L - 3.0) / 0.5) ** 2), np.abs(p[:, 2] - L - 0.8) - 2.7)
    plein = fondre(0.5, dehors, gou)
    creux = lambda p: np.minimum(smax(np.maximum(np.hypot(p[:, 0], p[:, 1] - r) - r + 0.45, np.abs(p[:, 2]) - L + 0.45), 0.35 - p[:, 1], 0.2), np.maximum(np.maximum(np.hypot(p[:, 0], p[:, 1] - axe) - rg + 0.45, 0.40 - p[:, 1]), np.abs(p[:, 2] - L - 1.0) - 3.2))
    f = lambda p: np.maximum(plein(p), -creux(p))
    A = solide("verre", "5a78b8", f, (-7, -0.6, -7.6), (7, 13, 11.2), 0.22, 9000, 0.36)
    A[0].tex = "uni"
    et = lambda p: np.maximum(np.abs(plein(p)) - 0.09, np.maximum(np.abs(p[:, 2] + 0.5) - 3.2, 6.6 - p[:, 1]))
    encre = P_("uni", "2a2c4c", lambda p: np.maximum(np.maximum(creux(p + V(0, 0.4, 0)), p[:, 1] - 0.42), 0.05 - p[:, 1]), (-6.4, -0.1, -7.4), (6.4, 0.7, 11), 0.12, 1400)
    return [A[0], P_("uni", "f7ecd6", et, (-6, 6, -4.2), (6, 13, 3.4), 0.16, 1400), encre], [A[1]]


def bouchon(r=3.0):
    A = solide("bois", "c99a62", tour([(0, r * 0.86), (0.2, r * 0.90), (3.0, r), (3.2, r * 0.96)]), (-r - 0.3, -0.2, -r - 0.3), (r + 0.3, 3.4, r + 0.3), 0.16, 700)
    return [A[0]], [A[1]]


def plume_oie(h=24.0):
    """Une plume d'oie plantée dans la colline, qui penche ; un drapeau, vu de loin."""
    C = lambda u: V(2.2 * u * u * h / 10, h * u, 0)
    pts = [tuple(C(u)) for u in np.linspace(-0.06, 1, 14)]
    tige = chemin(pts, list(np.linspace(0.42, 0.08, 14)))
    def barbe(p):
        u = np.clip(p[:, 1] / h, 0, 1)
        cx = 2.2 * u * u * h / 10
        x = p[:, 0] - cx
        l = h * 0.115 * np.clip(np.sin(np.clip((u - 0.24) / 0.76, 0, 1) ** 0.8 * 3.0), 0, 1) ** 0.6 * np.where(x > 0, 0.75, 1.15)
        dent = 0.10 * np.sin((p[:, 1] - np.abs(x) * 0.9) * 5.0)
        fente = np.where(np.abs((p[:, 1] - np.abs(x) * 0.9 + 2.0) % 5.3 - 0.3) < 0.13, 0.9, 0.0) * (np.abs(x) > 0.7)
        return np.maximum(np.maximum(np.abs(x) - l + fente, np.abs(p[:, 2] - 0.06 * x * x) - 0.10 - 0.05 * dent), 0.24 * h - p[:, 1]) * 0.7
    P = [P_("uni", "f3e2c0", tige, (-1, -1.8, -0.7), (6.4, h + 0.3, 0.7), 0.13, 1100), P_("uni", "f6f2ff", barbe, (-3.4, h * 0.2, -0.7), (8.4, h + 0.5, 1.6), 0.12, 6500)]
    return P, [maille(tige, (-1, -1.8, -0.7), (6.4, h * 0.5, 0.7), 0.2, 300)]


def poteau():
    """Le poteau du carrefour : une flèche verte vers l'ouest, une rouge vers l'est, une dorée vers le nord."""
    P = [P_("bois", "8a5a38", unir(boudin((0, -0.6, 0), (0.05, 3.5, 0), 0.13, 0.10), boule((0.05, 3.62, 0), 0.17)), (-0.4, -0.8, -0.4), (0.4, 4, 0.4), 0.05, 400)]
    for (y, a, c) in ((3.05, 180, "6cb04a"), (2.45, 0, "e2503c"), (1.85, 90, "e8b43c")):
        def fl(p):
            x, q = p[:, 0], np.abs(p[:, 1])
            return np.maximum(np.maximum(np.where(x < 1.15, q - 0.20, q - 0.36 + (x - 1.15) * 0.75), -0.22 - x), np.abs(p[:, 2]) - 0.045)
        P.append(P_("bois", c, fl, (-0.4, -0.5, -0.1), (1.8, 0.5, 0.1), 0.045, 420).place((0, y, 0), ry(a)))
    return P, [maille(boudin((0, -0.6, 0), (0.05, 3.5, 0), 0.16), (-0.4, -0.8, -0.4), (0.4, 4, 0.4), 0.12, 120)]


def table_cartes():
    """La table de Sienne : une planche inclinée, une grande carte pas finie, des rouleaux dans un panier."""
    M = rot(24, 0, 0)
    pl = boite((0, 1.12, 0), (1.15, 0.05, 0.75), 0.03, M)
    pieds = unir(*[boudin((x, 1.05 + 0.3 * (z < 0), z * 0.8), (x * 1.12, -0.4, z * 1.1), 0.055, 0.05) for x in (-0.95, 0.95) for z in (-0.62, 0.62)], boudin((-0.98, 0.45, -0.6), (0.98, 0.45, -0.6), 0.04))
    P = [P_("bois", "b9794a", unir(pl, pieds), (-1.4, -0.5, -1.1), (1.4, 1.8, 1.1), 0.05, 1300)]
    P.append(P_("uni", "fdf6e6", boite((0, 1.18, 0), (1.0, 0.02, 0.62), 0.01, M), (-1.2, 0.7, -0.9), (1.2, 1.7, 0.9), 0.04, 260))
    tr = [chemin([tuple(M @ (V(x, 1.205, z) - V(0, 1.12, 0)) + V(0, 1.12, 0)) for (x, z) in L], [0.014] * len(L)) for L in ([(-0.8, 0.1), (-0.4, 0.0), (0.0, 0.12), (0.4, 0.02), (0.7, 0.05)], [(0.0, 0.5), (0.02, 0.2), (0.0, -0.4)], [(0.35, -0.2), (0.5, -0.42), (0.66, -0.2)], [(-0.7, 0.35), (-0.6, 0.22), (-0.5, 0.35)])]
    P.append(P_("uni", "6b5a72", unir(*tr), (-1.1, 0.7, -0.9), (1.1, 1.7, 0.9), 0.02, 700))
    P.append(P_("bois", "d9a566", lambda p: np.maximum(np.abs(np.hypot(p[:, 0] - 1.75, p[:, 2] - 0.2) - 0.30 - 0.05 * p[:, 1]) - 0.035, np.abs(p[:, 1] - 0.35) - 0.38), (1.2, -0.1, -0.3), (2.3, 0.9, 0.8), 0.045, 500))
    for (x, z, a, c) in ((1.68, 0.1, 6, "fdf6e6"), (1.86, 0.3, -9, "f7e3b8"), (1.72, 0.34, 14, "e9f0f6")):
        P.append(P_("uni", c, boudin((x, 0.05, z), (x + math.sin(math.radians(a)) * 1.2, 1.25, z + 0.05), 0.075), (1.1, -0.1, -0.4), (2.6, 1.5, 0.9), 0.035, 200))
    return P, [maille(boite((0, 0.6, 0), (1.15, 0.62, 0.72), 0.05), (-1.4, -0.4, -1.1), (1.4, 1.5, 1.1), 0.2, 120), maille(tour([(0, 0.34), (0.75, 0.36)], c=(1.75, 0, 0.2)), (1.2, -0.1, -0.4), (2.3, 0.9, 0.8), 0.14, 80)]


def entree_mine():
    """L'entrée de la Mine, au pied de la montagne : un auvent de rondins, et le noir derrière. Elle regarde vers +z."""
    b = unir(*[boudin((s * 2.3, -1, z), (s * 2.05, 4.0, z), 0.30, 0.26) for s in (-1, 1) for z in (0.4, 3.4)], *[boudin((-2.7, 4.15, z), (2.7, 4.15, z), 0.27) for z in (0.4, 3.4)],
             *[boudin((x, 4.5, -2.5), (x, 4.45, 4.2), 0.16) for x in np.linspace(-2.5, 2.5, 9)])
    joue = unir(*[boite((s * 2.35, 1.5, 0.4), (0.14, 2.6, 3.0), 0.05) for s in (-1, 1)])
    A = solide("bois", "8a5a38", unir(b, joue), (-3.2, -1.2, -2.8), (3.2, 5, 4.6), 0.11, 3400, 0.22)
    noir = P_("uni", "1d1a28", boite((0, 2.0, -2.2), (2.3, 2.6, 0.1), 0.03), (-2.6, -0.8, -2.5), (2.6, 4.8, -1.9), 0.2, 160)
    lan = P_("verre", "ffcf5a", unir(*[oeuf((s * 1.6, 3.35, 3.7), (0.20, 0.27, 0.20)) for s in (-1, 1)]), (-2, 2.9, 3.3), (2, 3.8, 4.1), 0.05, 300)
    fer = P_("uni", "4a4356", unir(*[boudin((s * 1.6, 3.6, 3.7), (s * 1.6, 4.1, 3.5), 0.035) for s in (-1, 1)], *[tour([(3.58, 0.17), (3.70, 0.05)], c=(s * 1.6, 0, 3.7)) for s in (-1, 1)]), (-2, 3.4, 3.2), (2, 4.3, 4.1), 0.04, 300)
    return [A[0], noir, lan, fer], [A[1]]


def treillage(l=5.0, h=20.6):
    """Un panneau de planches, au dos du Grand Cadre : le lierre y pousse. La face est en +z."""
    f = boite((0, h / 2 - 0.4, -0.16), (l / 2 + 0.3, h / 2 + 0.4, 0.16), 0.04)
    t = lambda p: np.maximum(f(p), 0.03 - np.abs((p[:, 0] + 40.0) % 0.92 - 0.46) + 0.0)
    A = solide("bois", "a8764a", f, (-l / 2 - 0.5, -1, -0.5), (l / 2 + 0.5, h + 0.2, 0.2), 0.14, 500, 0.3)
    return [A[0]], [A[1]]


def pile(n=4, graine=0):
    """Une pile de n gros livres (0,8 m chacun). Le dessus est en y = 0,8 n."""
    g = np.random.default_rng(graine)
    P, S = [], []
    cs = ("b8483c", "3f6fa8", "5f8f45", "8a5fb0", "d9a03c", "3f8f8a", "a8506a")
    for i in range(n):
        a, dx, dz = g.uniform(-13, 13), g.uniform(-0.16, 0.16), g.uniform(-0.16, 0.16)
        R, L, W, y = rot(0, a, 0), 1.75 + g.uniform(-0.1, 0.12), 1.35 + g.uniform(-0.08, 0.10), 0.8 * i
        c = cs[(i * 3 + graine) % len(cs)]
        couv = lambda p: np.minimum(np.minimum(boite((0, 0.05, 0), (L, 0.05, W), 0.03)(p), boite((0, 0.75, 0), (L, 0.05, W), 0.03)(p)), boite((-L + 0.06, 0.4, 0), (0.07, 0.40, W), 0.05)(p))
        pages = boite((0.04, 0.4, 0), (L - 0.12, 0.31, W - 0.10), 0.02)
        P += [k.place((dx, y, dz), R) for k in (P_("uni", c, couv, (-L - 0.2, -0.1, -W - 0.2), (L + 0.2, 0.9, W + 0.2), 0.085, 700), P_("uni", "fbf0d8", pages, (-L, 0, -W), (L, 0.8, W), 0.12, 160))]
        v, m, t = maille(boite((0, 0.4, 0), (L, 0.40, W), 0.03), (-L - 0.2, -0.1, -W - 0.2), (L + 0.2, 0.9, W + 0.2), 0.3, 60)
        S.append((v @ R.T + V(dx, y, dz), m @ R.T, t))
    return P, S


# ------------------------------------------------------------------------------------------------ le chemin des crayons : (x, z, hauteur au-dessus du sol du départ, rayon, tête)
CRAYONS = ((-59.5, 57.0, 1.4, 1.35, "plat"), (-63.6, 54.8, 2.9, 1.25, "plat"), (-67.9, 53.2, 4.4, 1.25, "plat"), (-72.4, 53.6, 5.9, 1.25, "plat"), (-76.0, 56.6, 7.4, 1.25, "plat"), (-76.4, 61.6, 8.9, 1.75, "plat"),
           (-81.4, 63.0, 8.6, 1.45, "gomme"), (-86.0, 60.2, 14.6, 1.35, "plat"), (-88.8, 56.2, 16.1, 1.25, "plat"), (-88.4, 51.2, 17.6, 1.7, "plat"))
COULEURS = ("e2503c", "f2b63c", "4a8fd8", "6cb04a", "9a70d0", "f08a3c", "f07aa0", "3fb0a8")
VUES = (("butte", 45.0, "Le pré aux cerfs-volants", (10, 98), 66), ("crayon", 0, "La forêt des crayons", (-74, 56), 62), ("montagne", 0, "La montagne pliée", (92, 6), 62),
        ("cadre", 0, "La colline du Grand Cadre", (0, -92), 60), ("plage", 0, "La plage aux brouillons", (-88, -44), 62), ("encrier", 0, "L'encrier renversé", (74, -78), 62))


def grandpays(sol):
    W = Pays("grandpays", D, relief, masques)
    pm, em = au_pied(A_MINE, 32.0), au_pied(A_MINE, 35.0)       # (le fond noir du portique est juste devant la paroi)
    hc = 13.0
    def socles():
        W.socle(*MONT, 34.0, 3.0, 5.0)
        W.socle(*au_pied(A_MINE, 37.0), 5.2, 3.0, 5.0)
        W.socle(*CADRE, 13.5, hc, 9.0)
        W.socle(ENCRIER[0], ENCRIER[1], 9.5, 6.2, 6.0)
        W.socle(0, 88, 6.0, None, 3.0)
        W.socle(0, 125.6, 3.6, float(pont.tablier(pont.L)) - 0.02, 4.5)      # (là où le pont se pose)
        W.socle(X_PONT, ZP + 11.6, 2.4, 1.7, 3.0)
        W.socle(X_PONT, ZP - 11.6, 2.4, 1.7, 3.0)
    socles()
    if sol:
        W.peindre(4096, lambda x, z: lisse(116, 130, np.hypot(x, z)) * lisse(6, 20, cote_sud(x, z) + 14 * (1 - sable_sud(x))))
        return finir_sol()
    ob, H = W.ob, W.H
    def met(f, x, z, a=0, y=None, libre=0.0, plus=None, **k):
        W.plan.append(("grandpays", f, k, x, z, a, y, plus or {}))
        if libre:
            W.sans.append((x, z, libre))
    g = np.random.default_rng(21)
    # ---- le pont du bourg, au sud, et la plage où il se pose
    for (f, k, x, z, y, plus) in pont.morceaux():
        W.plan.append(("pont", f, k, x + pont.DEC[0], z + pont.DEC[2], 0, y, plus))
    W.sans.append((0, 128, 5.5))
    for (x, z, y, r, k) in ((-20.6, 134.6, 0.45, 1.6, 4), (-24.4, 138.0, 1.9, 1.5, 5), (-28.6, 141.6, 3.3, 1.7, 6)):      # des rochers, de plus en plus hauts : une perle au bout
        W.plan.append(("pays", "rocher_plat", dict(r=r, h=y + 6.5, graine=k), x, z, 47 * k, y, {}))
    for (x, z, a, c) in ((19.0, 124.2, 62, "4a78b0"), (-37.0, 127.0, 205, "d8573f")):
        W.plan.append(("muraille", "barque_retournee", dict(c=c), x, z, a, None, {}))
        W.sans.append((x, z, 3.0))
    # ---- le carrefour : le poteau, Sienne et sa table
    met("poteau", -4.6, 84.2, 0, None, 1.0)
    met("table_cartes", 4.6, 91.6, 205, None, 2.2)
    ob("pantin", 3.4, 89.4, qui="sienne", angle=215)
    ob("curieux", -4.6, 84.2, portee=2.0, qui="plume", texte=["Vert, à l'ouest : « Les Collines, par la forêt ». Rouge, à l'est : « La Mine, sous la montagne ».", "Et la flèche dorée, au nord... « On verra bien. » C'est l'écriture de Garance."])
    for k, (x, z, a) in enumerate(PANNEAUX):                       # les punaises tiennent les panneaux d'affichage, au bord des chemins
        W.plan.append(("pays", "affichage", dict(graine=k), x, z, a, None, {}))
        W.sans.append((x, z, 2.4))
    # ---- la forêt des crayons
    y0 = H(CRAYONS[0][0], CRAYONS[0][1])
    haut = []
    for k, (x, z, h, r, t) in enumerate(CRAYONS):
        met("crayon", x, z, 11 * k, None, r + 1.0, h=round(y0 + h - H(x, z), 2), r=r, c=COULEURS[(k * 3) % 8], tete=t, plus=dict(rebond=21.0) if t == "gomme" else None)
        haut.append([x, round(y0 + h, 3), z])
    W.chemins["crayons"] = haut
    pose = [(x, z) for (x, z, *_) in CRAYONS]
    n = 0
    while n < 40:
        x, z = FORET[0] + g.normal(0, 21), FORET[1] + g.normal(0, 18)
        p, t, s = (float(q[0]) for q in masques(np.array([x]), np.array([z])))
        if x > -26 or min(t, s) < 2.6 or np.hypot(x, z) > 116 or any(math.hypot(x - a, z - b) < 4.6 for (a, b) in pose):
            continue
        pose.append((x, z))
        t = ("pointe", "pointe", "pointe", "gomme", "plat")[n % 5]
        met("crayon", x, z, g.uniform(0, 60), None, 1.8, h=round({"pointe": g.uniform(6, 15), "gomme": g.uniform(4, 8), "plat": g.uniform(3.4, 6)}[t], 1), r=round(g.uniform(0.8, 1.35), 2), c=COULEURS[n % 8], tete=t, plus=dict(rebond=19.0) if t == "gomme" else None)
        n += 1
    for k in range(22):
        x, z = FORET[0] + g.normal(0, 20), FORET[1] + g.normal(0, 17)
        if min(float(q[0]) for q in masques(np.array([x]), np.array([z]))[1:]) > 1.8 and all(math.hypot(x - a, z - b) > 2.6 for (a, b) in pose):
            met("copeau", x, z, g.uniform(0, 360), None, 0.0, r=round(g.uniform(0.7, 1.7), 2), graine=k % 4, c=COULEURS[k % 8])
    # le passage des Collines, au sud-ouest
    W.mets("pays", "arche_pierre", -94.9, 90.3, 135, H(-94.9, 90.3) - 0.3, 3.4, l=6.4, h=6.4)
    ob("passage", -98.6, 93.8, 0, l=4.2, angle=135, vers="collines")
    ob("curieux", -87.0, 80.4, portee=2.2, qui="plume", texte=["Ça sent l'herbe coupée. Enfin... l'herbe effacée. Les Collines sont juste derrière."])
    # le col de la Vallée, au sud-est
    W.mets("pays", "arche_pierre", 94.0, 88.7, 223, H(94.0, 88.7) - 0.3, 3.4, l=6.4, h=6.4)
    ob("passage", 98.4, 93.4, 0, l=4.2, angle=223, vers="vallee")
    ob("curieux", 88.4, 78.8, portee=2.2, qui="plume", texte=["De l'air frais, de l'eau, une cloche au loin... Mais je connais ça ! C'est la Vallée du Miroir, juste derrière !"])
    met("regle", X_PONT, ZP, 0, 1.75, 0.0, l=24.0)
    W.sans += [(X_PONT, ZP + 11, 3.0), (X_PONT, ZP - 11, 3.0)]
    xp = -46.0
    zp = float(RIV(xp))
    met("pinceau", xp, zp, 96, 1.5, 0.0, l=17.0)
    W.sans += [(xp, zp + 8.5, 3.0), (xp, zp - 9, 5.0)]
    for (x, z, k) in ((-20.0, float(RIV(-20)) + 0.5, 0), (-23.4, float(RIV(-23)) - 2.6, 1), (28.0, float(RIV(28)) + 1.0, 2), (31.4, float(RIV(31)) - 2.8, 3)):
        W.plan.append(("pays", "rocher_plat", dict(r=1.5, h=3.4, graine=k), x, z, 40 * k, -0.25, {}))
    # ---- la montagne pliée
    met("montagne", *MONT, 0, 3.0, 34.0)
    met("entree_mine", *em, A_MINE, 3.0, 5.0)
    ob("passage", *au_pied(A_MINE, 34.0), y=3.0, l=2.0, angle=A_MINE, vers="mine")
    ob("lumiere", *au_pied(A_MINE, 38.0), y=6.0, couleur="ffcf7a", portee=9.0, force=4.0)
    q = au_pied(A_MINE, 44.0)
    W.plan.append(("mine", "wagonnet", dict(plein="f2c060"), q[0] + 4.2, q[1] - 0.4, 60, None, {}))
    ob("curieux", q[0] - 3.4, q[1], portee=2.2, qui="plume", texte=["« Mine de Cristal. Attention à la tête. » C'est signé Carmin.", "Ça souffle chaud, là-dessous. Le rouge ne doit pas être loin."])
    for (a, r, y, t) in ((168, 24.2, 9, 1.0), (96, 24.4, 9, 1.0), (20, 24.4, 9, 1.0), (312, 15.2, 18, 1.0)):       # des boules de papier roulées là
        x, z = au_pied(a, r)
        met("froisse", x, z, a, 3.0 + y + 0.6, 0.0, r=1.15, graine=int(a) % 5)
    # ---- la plage aux brouillons
    for k, (x, z, r) in enumerate(((-90, -66, 2.6), (-94.2, -69.4, 3.7), (-88.6, -71.8, 4.6), (-100, -40, 2.0), (-84, -58, 1.5), (-104, -58, 2.4), (-80, -36, 1.8), (-96, -28, 1.6), (-76, -78, 2.2), (-99, -84, 2.6), (-70, -60, 1.3))):
        met("froisse", x, z, 50 * k, H(x, z) + r * 0.42, r * 0.9, r=r, graine=k)
    met("bateau", -121.0, -60.0, 20, Y_EAU, 0.0, l=9.0)
    xa, za = -127.0, 44.0
    W.plan.append(("pays", "aiguille", dict(h=14.0, r=2.3, graine=5, c="d9c29a"), xa, za, 0, -7.0, {}))
    # ---- l'encrier renversé
    ye = 6.2
    met("encrier", *ENCRIER, 330, ye - 0.35, 11.0)
    met("plume_oie", 94.0, -96.0, 200, None, 1.6)
    met("bouchon", 66.0, -62.0, 0, None, 3.4)
    livres = []
    for k, n in enumerate((2, 4, 6, 8, 10, 12, 14)):
        a, r = math.radians(66 + 17.5 * k), 11.6 - 0.28 * k
        x, z = ENCRIER[0] + r * math.sin(a), ENCRIER[1] + r * math.cos(a)
        met("pile", x, z, math.degrees(a), ye - 0.1, 2.4, n=n, graine=k)
        livres.append([round(x, 3), round(ye - 0.1 + 0.8 * n, 3), round(z, 3)])
    W.chemins["livres"] = livres
    # ---- le Grand Cadre
    met("grand_cadre", *CADRE, 0, hc - 0.4, 0.0)
    met("treillage", CADRE[0], CADRE[1] - 1.42, 180, hc - 0.4, 0.0)
    ob("lierre", CADRE[0], CADRE[1] - 1.44, y=hc - 0.4, id=0, l=4.6, h=20.6, angle=180)
    W.sans += [(CADRE[0] + x, CADRE[1], 4.5) for x in range(-14, 15, 4)]
    ob("curieux", CADRE[0], CADRE[1] + 3.4, portee=4.0, qui="plume", texte=["Le Grand Cadre. De la place, on ne le voit pas. De partout ailleurs, on ne voit que lui.", "La toile est blanche. Pas effacée : blanche. Je crois qu'elle n'a jamais osé commencer."])
    # ---- les points de vue
    yb = H(*BUTTE)
    P5 = haut[5]
    xm, zm = au_pied(176, 15.3)
    pv = [(BUTTE[0], yb, BUTTE[1]), tuple(P5), (xm, 3.0 + 18.0, zm), (CADRE[0] + 13.6, None, CADRE[1] + 5.0), (-88.6, H(-88.6, -71.8) + 4.6 * 1.16, -71.8), (ENCRIER[0] - 1.0, ye - 0.35 + 12.4, ENCRIER[1] - 1.0)]
    vues = []
    for i, ((nom, _, titre, (cx, cz), r), (x, y, z)) in enumerate(zip(VUES, pv)):
        y = H(x, z) if y is None else y
        ob("vue", x, z, y=y, id=i, titre=titre)
        vues.append([round(x, 2), round(y, 2), round(z, 2), cx, cz, r, titre])
    W.sans.append((BUTTE[0], BUTTE[1], 7.0))
    # ---- les cerfs-volants
    for k, (x, z, h) in enumerate(((16, 112, 13), (38, 96, 17), (25, 92, 12), (-16, 106, 15), (44, 108, 14), (-24, 98, 11))):
        ob("cerfvolant", x, z, h=h, teinte=COULEURS[(k * 3) % 8], phase=k * 1.3)
        W.sans.append((x, z, 0.7))
    # ---- le bois, les chemins éclairés
    for (x, z) in ((3.6, 118), (-3.6, 106), (-7.6, 90), (6.8, 84), (-7.4, 64), (6.0, 47), (-22.4, 79.2), (-44, 72), (-91.5, 83.0), (28, 66), (56, 60), (82, 56), (1.0, -16), (-5.4, -36), (5.0, -58), (3.6, -80), (-24, -49), (-54, -43), (26, -50), (48, -62)):
        ob("decor", x, z, nom="lanterne", taille=0.95, solide=0.2)
        W.sans.append((x, z, 0.8))
    for (x, z, a) in ((4.5, 112.0, 269), (3.0, 84.4, 282), (7.5, 36.4, 258), (-4.2, -25.4, 111), (3.5, -50.2, 257), (-16.4, 88.8, 161), (-66.1, 64.9, 20), (32.9, 64.6, 200), (63.0, 53.3, 4), (22.3, -43.1, 203),
                      (46.5, -66.9, 37), (-21.3, -48.3, 353), (-62.0, -50.6, 350)):
        W.plan.append(("bourg", "banc", {}, x, z, a, None, {}))
        W.sans.append((x, z, 1.2))
    W.batir()
    W.terrain(2.0, bord=147.0, fin=[(-114, -86, 80, 112, 0.7), (82, 110, 76, 106, 0.7)])
    pont.pavage(W.N, pont.DEC)
    W.sans.append((FORET[0], FORET[1], 26.0))
    W.masques_bois = masques_bois
    W.bois(150, 20, 124, 9, raide=0.7)
    for (x, z) in RUES[-1][0][::3]:
        W.ote(x, z, 3.6)
    # ---- les passages
    x, z = pont.ou(pont.TOUR)                               # (la Tour du Pli, au milieu du pont : scripts/sas.gd)
    ob("passage", x + pont.DEC[0], z + pont.DEC[2], y=float(pont.tablier(pont.TOUR)), l=2.6, angle=180, vers="bourg", dec=[-v for v in pont.DEC], bout=-1)
    for (q, c, p, f) in pont.LUMIERES:
        ob("lumiere", x + pont.DEC[0] + q[0], z + pont.DEC[2] + q[2], y=float(pont.tablier(pont.TOUR)) + q[1], couleur=c, portee=p, force=f)
    # ---- les éclats
    ym = 3.0
    ob("eclat", haut[9][0], haut[9][2], y=haut[9][1] + 1.3, id=0, nom="Le plus grand crayon")
    ob("eclat", *MONT, y=ym + 32.0 + 1.3, id=1, nom="Le sommet plié")
    ob("eclat", 0, 94.4, 1.4, id=2, nom="Les perles", condition="perles")
    ob("eclat", LAC[0] + 1.0, LAC[1], 1.1, id=3, nom="Au fond du lac plié")
    ob("eclat", CADRE[0], CADRE[1], y=hc - 0.4 + 20.75 + 1.5, id=4, nom="Le bord du Grand Cadre")
    s, c = math.sin(math.radians(330)), math.cos(math.radians(330))
    ob("eclat", ENCRIER[0] - 2.0 * s, ENCRIER[1] - 2.0 * c, y=ye + 1.6, id=5, nom="Dans l'encrier")
    ob("lumiere", ENCRIER[0], ENCRIER[1], y=ye + 6.0, couleur="9ab0ff", portee=13.0, force=5.0)
    ob("papier", ENCRIER[0] + 10.1 * s, ENCRIER[1] + 10.1 * c, y=ye - 0.25, id=0, l=6.3, h=6.3, angle=330, rond=True)
    ob("eclat", -3.4, 91.0, 1.4, id=6, nom="La carte de Sienne", condition="q_sienne")
    ob("eclat", xa, za, y=7.0 + 1.3, id=7, nom="L'aiguille du large")
    W.chemins["aiguille"] = [[xa, 7.0, za]]
    # les anneaux de cuivre : des cerfs-volants les tiennent, du plus grand crayon jusqu'au-dessus de l'aiguille du large
    c9 = haut[9]
    n9 = np.array([xa - c9[0], za - c9[2]]) / math.hypot(xa - c9[0], za - c9[2])
    m9 = np.array([-n9[1], n9[0]])
    A = []
    for k, (q, cote, dy) in enumerate(((6.4, 0.0, 4.3), (13.6, 1.8, 5.0), (20.6, -0.6, 5.6), (27.8, 1.4, 6.2), (34.6, -0.6, 6.8))):
        p = np.array([c9[0], c9[2]]) + n9 * q + m9 * cote
        A.append((round(float(p[0]), 3), round(c9[1] + dy, 3), round(float(p[1]), 3)))
        mu = dict(va=[0.0, 2.4, 0.0], duree=5.0) if k in (1, 3) else {}
        ob("anneau", A[-1][0], A[-1][2], y=A[-1][1], support="cerfvolant", couleur=COULEURS[(k * 3 + 1) % 8], angle=round(math.degrees(math.atan2(n9[0], n9[1])), 1), suite=k, **mu)
    p = np.array([c9[0], c9[2]]) + n9 * 41.4
    ob("etoile_tombee", float(p[0]), float(p[1]), y=c9[1] + 7.0, id="grandpays")
    W.chemins["anneaux"] = [[c9[0], c9[1], c9[2]]] + [list(a) for a in A] + [[round(float(p[0]), 3), c9[1] + 6.4, round(float(p[1]), 3)]]
    # ---- ce que chaque éclat remet en marche
    E = "eclat:grandpays:%d"
    a9 = haut[9]
    ob("courant", 0, 0, y=0.0, cle=E % 0, v=14.0, pts=[[-12, H(-12, 87) + 1.6, 87.0], [-28, 14, 84], [-52, 25, 74], [-74, 30, 60], [a9[0] + 1.5, a9[1] + 3.0, a9[2] + 1.0]], vue=[8.0, 14.0, 104.0, -40.0, 18.0, 74.0], dit="Le vent se lève au carrefour : il emporte jusqu'au plus grand des crayons")
    ob("courant", 0, 0, y=0.0, cle=E % 1, v=15.0, pts=[[42, H(42, 52) + 1.8, 52.0], [56, 14, 44], [66, 25, 26], [76, 34, 8], [92, ym + 36.0, 2]], vue=[24.0, 14.0, 70.0, 66.0, 20.0, 24.0], dit="Un courant d'air monte de la route de l'est jusqu'au sommet plié")
    ob("girouette", -4.55, 84.2, H(-4.6, 84.2) * 0 + 3.7, cle=E % 2, vue=[4.0, 9.0, 94.0, -4.6, 7.0, 84.2], dit="La girouette du carrefour montre le prochain éclat du pays")
    ob("nenuphars", LAC[0], LAC[1], y=Y_EAU, cle=E % 3, pts=[[43.5, Y_EAU + 0.1, 12.0, 1.4], [47.0, Y_EAU + 0.1, 8.6, 1.3], [50.8, Y_EAU + 0.1, 5.4, 1.5], [54.8, Y_EAU + 0.1, 2.4, 1.3], [58.4, Y_EAU + 0.1, -1.0, 1.4]], vue=[36.0, 8.0, 20.0, 51.0, -0.7, 5.0], dit="Des nénuphars géants poussent sur le lac plié")
    xg, zg = CADRE[0] + 7.0, CADRE[1] + 6.0
    ob("geyser", xg, zg, 0.0, cle=E % 4, haut=24.0, r=1.7, vue=[24.0, hc + 7, -84.0, 5.0, hc + 10, -106.0], dit="L'air monte au pied du Grand Cadre : saute dedans, il porte jusqu'au bord")
    x1, z1 = ENCRIER[0] + 13 * s, ENCRIER[1] + 13 * c
    ob("courant", 0, 0, y=0.0, cle=E % 5, v=15.0, pts=[[x1, H(x1, z1) + 1.8, z1], [58, 18, -66], [36, 27, -76], [16, 33, -92], [1.5, hc + 24.0, -106.5]], vue=[60.0, 12.0, -44.0, 44.0, 20.0, -76.0], dit="L'encrier souffle : il emporte jusqu'au Grand Cadre")
    ob("longuevue", BUTTE[0] + 1.8, BUTTE[1] - 1.6, cle=E % 6, angle=205, vue=[BUTTE[0] - 6, yb + 4, BUTTE[1] + 8, BUTTE[0] + 1.8, yb + 1, BUTTE[1] - 1.6], dit="La longue-vue de Sienne est installée sur la butte")
    xb, zb = -101.0, 38.0
    ob("courant", 0, 0, y=0.0, cle=E % 7, v=13.0, pts=[[xa + 1.6, 8.6, za - 0.6], [-120, 13, 42], [-110, 15, 40], [xb, H(xb, zb) + 2.4, zb]], vue=[-92.0, 16.0, 30.0, -116.0, 9.0, 42.0], dit="Un petit vent ramène de l'aiguille à la falaise")
    # ---- les perles
    xn, zn = au_pied(150, 24.3)
    for (x, z, y) in ((-28.6, 141.6, 3.3 + 1.0), (X_PONT, ZP, 0.1), (-99.5, 67.5, None), (xn, zn, ym + 5.3 + 1.7), (xp, zp, 1.5 + 1.0), (92.0, -100.5, None), (-121.0, -60.0, 1.3), (-34, -92, None)):
        ob("perle", x, z, 0.0 if y is not None else 1.0, y)
    # ---- ceux qui rôdent
    for (x, z, e) in ((-14, 70, "violet"), (18, 50, "orange"), (40, 72, "violet"), (-60, -36, "orange"), (62, -56, "violet"), (70, -62, "orange"), (-86, -46, "violet"), (10, -70, "orange")):
        ob("tache", x, z, 0.2, encre=e)
    for (x, z) in ((-28.0, -44.6), (20.4, -47.0), (43.6, -57.0), (-2.2, -62.0)):
        ob("punaise", x, z, 0.2)
    for (x, z) in ((-58, 72), (-78, 68), (-70, 46), (-94, 74)):
        ob("taillecrayon", x, z, 0.1, **(dict(avale="crayon") if (x, z) == (-70, 46) else {}))      # (le gourmand : scripts/pinceaux.gd)
    for (a, r, y, e) in ((120, 24.3, 9, "vert"), (0, 24.3, 9, "rouge"), (270, 15.3, 18, "orange"), (140, 15.3, 18, "violet")):        # sur la montagne : des vertes de la Mine, des rouges des Collines
        x, z = au_pied(a, r)
        ob("tache", x, z, y=ym + y + 0.2, encre=e)
    for (x, z) in ((3, 40), (-2, -70), (76, 56)):
        ob("gomme", x, z, 1.0, si="blanc_bourg")
    # ---- les gouttes
    for (p, nb) in (([(0, 122), (0, 104)], 4), ([(-1, 80), (-4, 66), (2, 44), (X_PONT, 32)], 7), ([(4, -14), (-3, -34), (1, -56), (-2, -74), (0, -86)], 9), ([(-14, 85), (-38, 72), (-56, 66)], 6), ([(-70, 71), (-86, 82)], 3),
                    ([(12, 68), (44, 58), (68, 56), (90, 50)], 8), ([(8, -43), (42, -60), (56, -70)], 6), ([(-12, -44), (-50, -46), (-76, -50), (-96, -52)], 8)):
        W.file(p, nb)
    for k in range(7):
        ob("goutte", X_PONT, ZP - 9 + 3 * k, y=1.75 + 0.6)
    for (x, y, z) in haut[1:9:2] + livres[1::2]:
        ob("goutte", x, z, y=y + 0.7)
    for (a0, a1, y0_, y1_, r0, r1) in MARCHES:
        for u in (0.2, 0.5, 0.8):
            x, z = au_pied(a0 + (a1 - a0) * u, r0 + (r1 - r0) * u + 1.4)
            ob("goutte", x, z, y=ym + y0_ + (y1_ - y0_) * u + 0.95)
    for a in (180, 210, 270, 300):
        x, z = au_pied(a, 24.4)
        ob("goutte", x, z, y=ym + 9.6)
    ob("mie", -14.6, 46.4, angle=60, page=[-20.0, H(-20, 50), 50.0], page_angle=0)               # la page effacée, au bord du chemin (scripts/objets_recits.gd)
    ob("copeau", 55.4, 41.2, angle=30, crayon=[52.0, H(52, 42) - 0.15, 42.0])
    W.rond(-88.5, -50, 5.0, 8)
    W.rond(LAC[0], LAC[1], 5.5, 7, y=-3.2)
    W.rond(*BUTTE, 3.4, 6)
    W.ecrire(dict(titre="Le Grand Pays", arrivee=[0, H(0, 123.5) + 0.4, 123.5], fond=-30, rayon=360, rayon_eclat=40, musique="grandpays", ambiance_eau=True, retour="bourg", roche="dcc09a", vues=vues,
                  mer=dict(mer.rivage("grandpays", D, W.haut, pont.DEC, dehors=lointains.haut_arriere), murs=lointains.murs(), sources=[[-95, -8, 63, 20, Y_EAU]]), arrivees=dict(bourg=[0, H(0, 123.5) + 0.4, 123.5, 180], collines=[-90.6, H(-90.6, 86.3) + 0.4, 86.3, 135], vallee=[89.9, H(89.9, 84.3) + 0.4, 84.3, 223], mine=[*[round(v, 2) for v in (au_pied(A_MINE, 42.0)[0],)], H(*au_pied(A_MINE, 42.0)) + 0.4, round(au_pied(A_MINE, 42.0)[1], 2), A_MINE])),
             (lambda x, z: (np.hypot(x, z) < 128) & (np.hypot(x - MONT[0], z - MONT[1]) > 33) & ~((z < -100) & (np.hypot(x, z) > 112)), 128, 62000))


def finir_sol():
    """Par-dessus l'herbe : l'encre renversée, les copeaux de la forêt, et au nord le papier que personne n'a peint."""
    from PIL import Image
    from bourg import TEXTURES
    from scipy.ndimage import gaussian_filter
    f = os.path.join(TEXTURES, "b_sol_grandpays.webp")
    im = np.asarray(Image.open(f).convert("RGBA"), float) / 255
    n = im.shape[0]
    ax = (np.arange(n) + 0.5) / n * 2 * D - D
    X, Z = np.meshgrid(ax, ax)
    rng = np.random.default_rng(4)
    b = gaussian_filter(rng.normal(size=(n // 4, n // 4)), 9)
    b = np.asarray(Image.fromarray((b / b.std()).astype("float32")).resize((n, n), Image.BICUBIC))
    C, t = im[..., :3], im[..., 3]
    hx = lambda c: np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
    # l'encre, qui a coulé du goulot
    s, c = math.sin(math.radians(330)), math.cos(math.radians(330))
    u, v = (X - ENCRIER[0]) * s + (Z - ENCRIER[1]) * c, (X - ENCRIER[0]) * c - (Z - ENCRIER[1]) * s
    a = np.arctan2(v, u - 19)
    d = np.minimum(np.hypot((u - 19) / 1.25, v) - 6.0 - 1.3 * np.sin(a * 5 + 1) - 0.8 * np.sin(a * 9), np.maximum(np.abs(v) - 2.6 - 0.3 * np.sin(u * 1.3), np.abs(u - 13) - 5))
    for (gx, gz, r) in ((60, -78, 0.9), (57, -70, 0.6), (62, -62, 0.7), (74, -58, 0.5), (55, -64, 0.4), (79, -64, 0.8)):
        d = np.minimum(d, np.hypot(X - gx, Z - gz) - r)
    m = lisse(0.10, -0.12, d)[..., None]
    C = C * (1 - m) + (hx("2b2d50") * (1 + 0.10 * b[..., None])) * m
    # le bord de la feuille : du papier, avec les traits de construction au crayon
    r = np.hypot(X, Z)
    p = np.maximum(116 - r + 3.5 * b, Z + 96 + 4 * b)
    m = lisse(1.2, -1.2, p)
    pap = hx("f6efe0") * (1 + 0.012 * b[..., None])
    tr = np.minimum(np.abs((X * 0.8 + Z * 0.6) % 9.0 - 4.5), np.minimum(np.abs((r - 100) % 7.0 - 3.5) * 1.3, np.abs(X) * 1.5))
    pap = pap * (1 - 0.30 * lisse(0.10, 0.03, tr)[..., None])
    C = C * (1 - m[..., None]) + pap * m[..., None]
    t = t * (1 - m) + m * (1 - 0.5 * lisse(0.10, 0.03, tr))
    im = np.concatenate([np.clip(C, 0, 1), np.clip(t, 0, 1)[..., None]], -1)
    Image.fromarray((im * 255).astype(np.uint8), "RGBA").save(f, quality=90, method=4, exact=True)
    print("le bord de la feuille")


if __name__ == "__main__":
    grandpays("--sol" in sys.argv)
