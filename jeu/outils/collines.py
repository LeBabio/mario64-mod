#!/usr/bin/env python3
"""
Les formes des Collines : les haies du labyrinthe, la grotte, les terriers du Roi, les souches, la colline de Pistache.
Le lieu lui-même est l'ouest du Grand Pays : grandpays.py (les_collines), scripts/regions.gd.
"""
import math
import sys

import numpy as np

import bati as B
from bati import Piece, maille, smax
from bourg import P_, bruit2, dist_rue, lisse, lisser_pts
from pays import Pays, monte, points_plateaux, porte, solide, poser_phare, tour_phare
from sculpture import V, boite, boule, boudin, fondre, tour, unir

R_LABY = 20.5
ANNEAUX = ((R_LABY, 90), (16.0, 250), (11.5, 60), (7.0, 215))          # rayon, angle du passage (0 = +z, 90 = +x)
CLOISONS = ((16.0, R_LABY, 112), (11.5, 16.0, 272), (7.0, 11.5, 40), (11.5, 16.0, 150))


def haies(h=3.3):
    e = 0.62
    def f(p):
        r, a = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 0], p[:, 2])
        d = np.full(len(p), 9.0)
        for (R, g) in ANNEAUX:
            t = np.abs((a - math.radians(g) + math.pi) % (2 * math.pi) - math.pi) * R
            d = np.minimum(d, np.hypot(np.maximum(np.abs(r - R), 0), np.maximum(1.75 + e - t, 0)) - e)
        for (r0, r1, g) in CLOISONS:
            u = V(math.sin(math.radians(g)), 0, math.cos(math.radians(g)))
            s = p @ u
            q = np.abs(p @ V(u[2], 0, -u[0]))
            d = np.minimum(d, np.hypot(q, np.maximum(np.maximum(r0 - s, s - r1), 0)) - e)
        on = 0.10 * np.sin(p[:, 0] * 2.1 + p[:, 1]) * np.sin(p[:, 2] * 2.3) + 0.07 * np.sin(p[:, 0] * 4.7) * np.sin(p[:, 2] * 4.3 + p[:, 1] * 3)
        return smax(d + on * 0.6, np.maximum(p[:, 1] - h, -1.4 - p[:, 1]) + on * 0.5, 0.35)
    P, S, m = [], [], 11.0
    for i in range(4):
        for j in range(4):
            lo = V(-22 + i * m, -1.4, -22 + j * m)
            g = lambda p, lo=lo: np.maximum(f(p), np.max(np.abs(p[:, [0, 2]] - (lo[[0, 2]] + m / 2)), axis=1) - m / 2 - 0.02)
            if np.min(f(np.stack(np.meshgrid(*[np.linspace(lo[k], lo[k] + (m if k != 1 else 4.6), 12) for k in range(3)]), -1).reshape(-1, 3))) > 0.4:
                continue
            P.append(P_("uni", ("4f9238", "579c3c")[(i + j) % 2], g, lo - V(0.3, 0.2, 0.3), lo + V(m + 0.3, 5.2, m + 0.3), 0.24, 1500))
            S.append(maille(g, lo - V(0.3, 0.2, 0.3), lo + V(m + 0.3, 5.2, m + 0.3), 0.32, 420))
    return P, S


def grotte():
    """Une bosse de roche creuse ; l'entrée est en +z, et une feuille du Blanc la ferme."""
    dehors = lambda p: np.sqrt((p[:, 0] / 1.15) ** 2 + (p[:, 1] / 0.95) ** 2 + p[:, 2] ** 2) - 7.2 + 0.35 * np.sin(p[:, 0] * 1.3 + 1) * np.sin(p[:, 1] * 1.1) * np.sin(p[:, 2] * 1.5)
    dedans = lambda p: np.sqrt((p[:, 0] / 1.15) ** 2 + (p[:, 1] / 0.95) ** 2 + p[:, 2] ** 2) - 5.6
    couloir = lambda p: np.maximum(np.maximum(np.where(p[:, 1] > 1.9, np.hypot(p[:, 0], p[:, 1] - 1.9), np.abs(p[:, 0])) - 1.75, -1.0 - p[:, 1]), -p[:, 2])
    f = lambda p: smax(np.maximum(dehors(p), -np.minimum(dedans(p), couloir(p))), -2.0 - p[:, 1], 0.1)
    A = solide("roche", "e2b98c", f, (-9, -2.2, -8), (9, 7.6, 8), 0.20, 5000, 0.30)
    m = lambda p: np.maximum(np.abs(dehors(p) - 0.05) - 0.16, 4.6 + 0.5 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 6) - p[:, 1])
    return [A[0], P_("uni", "7dbb45", m, (-9, 3.6, -8), (9, 7.8, 8), 0.16, 2200)], [A[1]]


def terrier(l=2.4, h=1.9):
    """Une butte de terre et d'herbe, avec un trou rond en +z. On ne peut pas y entrer : dans les chocs, le trou est plein."""
    butte = lambda p: (np.sqrt((p[:, 0] / l) ** 2 + ((p[:, 1] + 0.25) / h) ** 2 + (p[:, 2] / (l * 0.92)) ** 2) - 1.0) * 1.7 + 0.07 * np.sin(p[:, 0] * 3.1 + 1) * np.sin(p[:, 2] * 2.7) + 0.05 * np.sin(p[:, 1] * 5)
    trou = lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - 0.52) - 0.74 - 0.05 * np.sin(np.arctan2(p[:, 1] - 0.5, p[:, 0]) * 5), 0.15 - p[:, 2])
    b = lambda p: smax(butte(p), -trou(p), 0.14)
    A = [P_("roche", "b98a5e", b, (-l - 0.4, -0.6, -l - 0.4), (l + 0.4, h + 0.3, l + 0.4), 0.10, 3200)]
    herbe = lambda p: np.maximum(np.abs(butte(p) - 0.05) - 0.10, np.maximum(0.92 + 0.22 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7) - p[:, 1], -(np.hypot(p[:, 0], p[:, 1] - 0.52) - 0.98)))
    A.append(P_("uni", "7dbb45", herbe, (-l - 0.4, 0.4, -l - 0.4), (l + 0.4, h + 0.4, l + 0.4), 0.10, 1600))
    A.append(P_("uni", "2c2028", lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - 0.52) - 0.80, np.abs(p[:, 2] - 0.35) - 0.12), (-1, -0.5, 0.1), (1, 1.5, 0.6), 0.09, 120))   # le fond, tout noir
    r = unir(*[boudin((x0, y0, l * 0.90), (x1, y1, l * 0.99), 0.045, 0.02) for (x0, y0, x1, y1) in ((-0.55, 1.16, -0.30, 0.72), (0.10, 1.30, 0.16, 0.86), (0.52, 1.18, 0.40, 0.80))])
    A.append(P_("bois", "8a5f3c", r, (-0.8, 0.5, l * 0.8), (0.8, 1.5, l * 1.1), 0.04, 300))
    S = [maille(butte, (-l - 0.4, -0.6, -l - 0.4), (l + 0.4, h + 0.3, l + 0.4), 0.26, 700)]
    return A, S


def taupiniere():
    """Un trou de tache : un petit tas de terre, et du noir au milieu. On marche dessus sans rien sentir."""
    tas = lambda p: smax((np.hypot(p[:, 0], p[:, 2]) - 1.02 + 1.35 * p[:, 1] + 0.05 * np.sin(np.arctan2(p[:, 2], p[:, 0]) * 7)) * 0.6, 0.52 - np.sqrt(p[:, 0] ** 2 + p[:, 2] ** 2 + (p[:, 1] - 0.42) ** 2), 0.06)
    return [P_("roche", "b98a5e", tas, (-1.2, -0.15, -1.2), (1.2, 0.55, 1.2), 0.07, 900), P_("uni", "2c2028", tour([(-0.05, 0.60), (0.07, 0.60)]), (-0.7, -0.1, -0.7), (0.7, 0.12, 0.7), 0.06, 100)], []


def souche(r=1.2, h=1.1):
    A = solide("bois", "a8764a", tour([(-0.6, r * 1.25), (0.1, r * 1.08), (h - 0.08, r), (h, r - 0.06)]), (-r - 0.5, -0.8, -r - 0.5), (r + 0.5, h + 0.2, r + 0.5), 0.10, 500)
    return [A[0], P_("uni", "f0d5a4", tour([(h - 0.03, r - 0.16), (h + 0.03, r - 0.18)]), (-r, h - 0.2, -r), (r, h + 0.2, r), 0.07, 200)], [A[1]]


def butte(y0, y1, depart, tours, r0, pas, **_):
    """La colline de Pistache. Les hauteurs sont celles du monde ; le centre est à l'origine."""
    T, a0, fin = 2 * math.pi, math.radians(depart), 2 * math.pi * tours
    bord = lambda ph: r0 - pas * ph / T                                                  # le bord extérieur du chemin, au tour « ph »
    haut = lambda ph: y0 + (y1 - y0) * np.minimum(ph / fin, 1.0)
    onde = lambda ph: 0.14 * np.sin(ph * 7.0 + 0.6) + 0.10 * np.sin(ph * 17.0)
    def roc(p):
        r, a, y = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 2], p[:, 0]), p[:, 1]
        f = (a - a0) % T
        n = 0.30 * np.sin(y * 1.15 + 2.0 * np.sin(a * 3)) * np.sin(a * 9 + y * 0.35) + 0.22 * np.sin(a * 21 + 1.7 * np.sin(y * 0.8)) + 0.16 * np.sin(y * 2.6 + a * 5)
        d = np.full(len(p), 1e3)
        for k in (-1, 0, 1, 2):
            ph = f + T * k
            Y, E = haut(ph), bord(ph)
            creux = lisse(0.2, 1.6, Y - y)                                               # sous l'herbe, la roche rentre un peu
            pied = 1.5 * lisse(0.5, 1.7, f) * lisse(5.9, 4.9, f) * lisse(9.0, 0.0, y - y0) if k == 0 else 0.0   # au pied, elle s'évase (pas du côté de la route)
            d = np.minimum(d, smax((r - (E - 0.34 * creux + n * creux + pied + onde(ph) * (1 - creux) - 0.10)) * 0.8, y - Y + 0.14, 0.05))
        return smax(d, -2.5 - y, 0.05)
    e = r0 + 2.6
    A = P_("roche", "e2b98c", roc, (-e, -2.7, -e), (e, y1 + 0.3, e), 0.24, 11000)
    S = [maille(roc, (-e, -2.7, -e), (e, y1 + 0.3, e), 0.42, 5200)]
    g = np.random.default_rng(3)
    PH = np.arange(-0.10 * T, fin + 0.9999 * T, 0.045)
    PH = np.append(PH, fin + T)
    goutte = 0.18 + 0.30 * np.clip(np.interp(PH, np.arange(-1, 20, 0.11), g.uniform(-0.6, 1.0, 191)), 0, 1)     # l'herbe déborde, par endroits
    def ruban(coupe, tex, c, ph=PH):                                                       # une coupe (r, y) qu'on promène le long du chemin
        n, m = len(ph), len(coupe(0))
        q = np.array([coupe(i) for i in range(n)])
        an = a0 + ph
        v = np.stack([q[:, :, 0] * np.cos(an)[:, None], q[:, :, 1], q[:, :, 0] * np.sin(an)[:, None]], -1)
        du = np.gradient(v, axis=0); dv = np.gradient(v, axis=1)
        nn = np.cross(du, dv)
        nn /= np.maximum(np.linalg.norm(nn, axis=-1, keepdims=True), 1e-6)
        if (nn[:, 1, 1]).mean() < 0:
            nn = -nn
        k = np.arange(n * m).reshape(n, m)
        a_, b_, c_, d_ = k[:-1, :-1].ravel(), k[:-1, 1:].ravel(), k[1:, 1:].ravel(), k[1:, :-1].ravel()
        t = np.concatenate([np.stack([a_, b_, c_], 1), np.stack([a_, c_, d_], 1)])
        w, wn = v.reshape(-1, 3), nn.reshape(-1, 3)
        x = np.cross(w[t[:, 1]] - w[t[:, 0]], w[t[:, 2]] - w[t[:, 0]])
        t = np.where(((x * wn[t].sum(1)).sum(1) > 0)[:, None], t[:, [0, 2, 1]], t)
        return Piece(tex, c, w, wn, t)
    def herbe(i):
        ph = PH[i]; E, Y = bord(ph) + onde(ph), haut(ph)
        dedans = max(5.0, E - pas - 0.5) if ph < fin else 5.0
        fond = Y + (0.07 if ph > fin - 0.4 else 0.0)
        return [(dedans, fond), (dedans + 0.9, fond), (E - 0.75, Y), (E - 0.10, Y - 0.02), (E + 0.13, Y - 0.12), (E + 0.18, Y - 0.12 - goutte[i] * 0.6), (E + 0.04, Y - 0.16 - goutte[i]), (E - 0.42, Y - 0.10 - goutte[i])]
    H = ruban(herbe, "uni", "8fc24e")
    pc = PH[PH < fin + 0.25]
    def sente(i):
        ph = pc[i]; Y = haut(ph) + 0.035
        m = bord(ph) - pas * 0.5 - 0.02 + 0.10 * math.sin(ph * 5)
        w = (0.62 + 0.09 * math.sin(ph * 23) + 0.07 * math.sin(ph * 41 + 1)) * min(1.0, max(0.05, (fin + 0.25 - ph) * 3))
        return [(m - w, Y - 0.05), (m - w + 0.10, Y), (m, Y + 0.01), (m + w - 0.10, Y), (m + w, Y - 0.05)]
    C = ruban(sente, "uni", "ecd3a0", pc)
    return [A, H, C], S + [(H.v, H.n, H.t)]
