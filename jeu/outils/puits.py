#!/usr/bin/env python3
"""
Le Puits, un tableau caché au fond du puits du bourg : un fût rond, des salles autour, et une eau qu'on fait monter ou descendre.
Le plan : docs/puits.md. L'eau de tout le lieu est à la même hauteur ; elle vient jusqu'à la conque où l'on souffle.

    python3 outils/puits.py            # puis : godot --headless --path jeu -s outils/lods.gd -- puits
"""
import math

import numpy as np

import bati as B
from bati import maille, ry, smax
from bourg import P_, bruit2, lisse
from pays import Pays, solide
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

BAS, MILIEU, HAUT, FELEE = 2.0, 14.0, 26.0, 15.3          # les hauteurs de l'eau
R, RP = 11.0, 6.8                                          # le fût ; le bassin du fond
CIT, COR = (27.0, 0.0), (-27.0, 0.0)                       # la citerne, le jardin de corail
Q1, Q2, Q3 = 2.3, 14.3, 26.3                               # l'anneau du fond, le quai du milieu, le quai d'arrivée
A2, A3 = (75, 242), (195, 285)                             # où vont les quais (degrés ; 0 = sud, 90 = est)


def pol(a, r):
    a = math.radians(a)
    return r * math.sin(a), r * math.cos(a)


# ------------------------------------------------------------------------------------------------ le creux
def gal(a, b, r, ya=None, yb=None):
    """Une galerie ronde, au sol plat (de ya à yb)."""
    a, b = V(*a), V(*b)
    u, l2 = b - a, float((b - a) @ (b - a))
    f = boudin(a, b, r)
    if ya is None:
        return f
    def g(p):
        t = np.clip((p - a) @ u / l2, 0, 1)
        return np.maximum(f(p), (ya + ((ya if yb is None else yb) - ya) * t - p[:, 1]) * 0.98)
    return g


def salle(x, z, rx, rz, y0, y1, e=2.6):
    """Une salle ovale, au sol plat, sous une voûte."""
    def f(p):
        k = np.hypot((p[:, 0] - x) / rx, (p[:, 2] - z) / rz)
        h = np.maximum((p[:, 1] - y0) / (y1 - y0), 0)
        d = (np.power(np.power(k, e) + np.power(h, e * 1.8), 1 / e) - 1) * min(rx, rz) * 0.92
        return np.maximum(d, y0 - p[:, 1])
    return f


def fut(p):
    q, y = np.hypot(p[:, 0], p[:, 2]), p[:, 1]
    col = np.interp(y, [34, 41, 60], [R, 4.8, 4.8])
    haut = np.maximum((q - col) * np.where((y > 33.5) & (y < 41.5), 0.72, 1.0), Q1 - y)
    fond = smax(q - RP, -16 - y, 1.4)
    return np.minimum(haut, np.maximum(fond, y - Q1 - 1.0))


# les tuyaux : les noeuds, puis les tronçons (le premier chemin est le bon)
T_ = dict(a=(0, 20, -9), a1=(0, 20, -17), b=(-9, 20, -21), c=(9, 20, -21), d=(-13, 15, -29), e=(-13, 9.6, -37), f=(-9, 24, -30), g=(0, 25, -34), h=(9, 24, -36), i=(13, 18, -30), j=(13, 11, -38), k=(5, 10, -45),
          z0=(0, 10.6, -46), z1=(0, 17, -46))
TUYAUX = [("a", "a1"), ("a1", "c"), ("c", "i"), ("i", "j"), ("j", "k"), ("k", "z0"), ("z0", "z1"), ("a1", "b"), ("b", "d"), ("d", "e"), ("b", "f"), ("f", "g"), ("g", "h")]
RT = 1.85
ZC, ZE = (0.0, -46.0), (0.0, -64.0)                        # la chambre des tuyaux, la salle de derrière
S_CH = 15.9
RIV = [(0, -9.6, -4), (0, -9.6, -16), (9, -10.0, -28), (9, -9.4, -40), (0, -8.6, -52), (-8, -6.0, -64)]
RR = 4.4
GROTTE = (-11.0, -73.0)

#        nom, champ, matière, teinte, ondulation
CREUX = [("fut", fut, "pierre", (222, 208, 180), 0.0),
         ("citerne", salle(*CIT, 10.4, 9.8, 8.0, 44.5, 3.2), "pierre", (186, 212, 200), 0.0),
         ("e2", gal((9, 15.9, 0), (19, 15.9, 0), 2.6, Q2), "pierre", (206, 210, 190), 0.0),
         ("e3", gal((9, 27.4, 0), (19, 27.4, 0), 2.6, 25.3), "pierre", (206, 210, 190), 0.0),
         ("corail", salle(*COR, 11.8, 11.2, 4.0, 33.0), "roche", (250, 206, 178), 1.0),
         ("o1", gal((-8.6, 4.4, 3), (-18, 5.8, 3), 2.7, Q1 + 0.05, 4.0), "roche", (238, 206, 180), 0.4),
         ("o2", gal((-8.6, 21.6, -3), (-19, 21.6, -3), 2.4, 20.0), "roche", (238, 206, 180), 0.4),
         ("niche", gal((*[pol(140, 9.5)[0], 16.1], pol(140, 9.5)[1]), (pol(140, 17.5)[0], 16.1, pol(140, 17.5)[1]), 2.2, Q2), "pierre", (226, 206, 170), 0.0),
         ("chaine", salle(9, -21.5, 6.2, 6.2, 3.0, 11.0), "pierre", (196, 200, 206), 0.0),
         ("n1", gal((5, 4.5, -7.6), (8, 5.0, -17), 2.5, Q1 + 0.05, 3.0), "pierre", (206, 204, 196), 0.0),
         ("chambre", salle(*ZC, 6.2, 5.8, S_CH, 23.6), "pierre", (190, 214, 206), 0.0),
         ("boyau", gal((0, 17.5, -50), (0, 17.5, -62), 2.0, S_CH), "roche", (226, 200, 176), 0.2),
         ("bout", salle(*ZE, 4.8, 4.6, S_CH, 22.0), "roche", (236, 206, 176), 0.4),
         ("grotte", salle(*GROTTE, 12.5, 10.5, -11.0, 13.5), "roche", (158, 188, 226), 1.0),
         ("lac", gal((-18.0, -6.4, -70.5), (-34.0, -6.4, -70.5), 2.9), "roche", (150, 206, 240), 0.4)]
CREUX += [("t_%s%s" % t, boudin(T_[t[0]], T_[t[1]], RT), "uni", (222, 146, 100), 0.0) for t in TUYAUX]
CREUX += [("r%d" % k, boudin(a, b, RR), "roche", (138, 168, 214), 0.7) for k, (a, b) in enumerate(zip(RIV[:-1], RIV[1:]))]


def sable(x, z):
    """Le sol du jardin de corail, et la plage de la grotte."""
    a = 4.0 + 0.9 * lisse(5.0, 11.0, np.hypot(x - COR[0], z - COR[1])) + 0.22 * np.sin(x * 0.9) * np.sin(z * 0.8 + 1)
    b = np.interp(-z, [68.5, 73.0, 77.0, 78.0], [-11.0, 0.4, 3.0, 3.0])      # (raide sous l'eau, douce au bord)
    return np.where(z < -55, b, np.where(x < -16.5, a, -99.0))


def champs(p):
    n = 0.40 * np.sin(p[:, 0] * 0.55 + 1) * np.sin(p[:, 1] * 0.6) * np.sin(p[:, 2] * 0.5) + 0.16 * np.sin(p[:, 0] * 1.3) * np.sin(p[:, 1] * 1.5 + 2) * np.sin(p[:, 2] * 1.2 + 1)
    return np.stack([f(p) + w * n for (_, f, _, _, w) in CREUX], 1)


def roc(p):
    """La roche : ce qui n'est pas creusé. Les raccords sont un peu arrondis."""
    D = champs(p)
    d = -0.22 * np.log(np.exp(-np.clip(D / 0.22, -60, 60)).sum(1))
    return -smax(d, sable(p[:, 0], p[:, 2]) - p[:, 1], 0.3)


def creuser(W):
    v, n, t = maille(roc, V(-41, -17.5, -86), V(39.5, 46, 13), 0.6, 78000)
    D = champs(v)
    k = D.argmin(1)
    T = np.array([c[3] for c in CREUX], float)[k]
    haut = np.clip((n[:, 1] - 0.55) / 0.35, 0, 1)[:, None]
    g = 0.5 + 0.5 * bruit2(v[:, 0], v[:, 2] + v[:, 1], 11.0, 3)[:, None]
    # plus c'est profond, plus c'est bleu ; des algues au ras des trois niveaux
    prof = np.clip((20 - v[:, 1]) / 40, 0, 1)[:, None]
    c = T * (0.88 + 0.22 * g) * (1 - prof * V(0.34, 0.16, -0.02))
    mousse = np.zeros(len(v))
    for y in (BAS, MILIEU, HAUT):
        mousse = np.maximum(mousse, np.exp(-((v[:, 1] - y + 0.5 + 0.5 * np.sin(v[:, 0] * 1.4 + v[:, 2])) / 0.9) ** 2))
    mousse = (mousse * (np.array([c[0] in ("fut", "citerne") for c in CREUX])[k]))[:, None] * 0.55
    c = c * (1 - mousse) + V(126, 176, 110) * mousse
    sab = (haut[:, 0] * (np.array([c[2] == "roche" for c in CREUX])[k]))[:, None]
    c = c * (1 - sab) + V(248, 224, 176) * sab
    c = np.concatenate([np.clip(c, 0, 255), np.zeros((len(v), 1))], 1)
    noms = np.array([{"pierre": 0, "roche": 1, "uni": 2}[c[2]] for c in CREUX])
    kt = noms[np.sort(k[t], 1)[:, 1]]                       # (la matière de la majorité des trois coins)
    surf, m = [], 26.0
    ce = v[t].mean(1)
    cle = (np.floor(ce[:, 0] / m).astype(int) * 100 + np.floor(ce[:, 2] / m).astype(int)) * 10 + kt
    for q in np.unique(cle):
        u, i = np.unique(t[cle == q], return_inverse=True)
        surf.append(W.N.surface(("pierre", "roche", "uni")[int(q) % 10], v[u], n[u], np.zeros((len(u), 2)), c[u], i.reshape(-1, 3)))
    W.pose_terrain(surf, v[t].reshape(-1, 3))


# ------------------------------------------------------------------------------------------------ ce qu'on y a bâti
def quai(a0, a1, r0=7.5, r1=11.6, c="e6d3ad"):
    """Un quai de pierre en arc, avec ses corbeaux dessous et un bord de bois. Le dessus est en y = 0."""
    m, d = math.radians((a0 + a1) / 2), math.radians((a1 - a0) / 2)
    def f(p):
        q, a = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 0], p[:, 2])
        e = np.abs((a - m + math.pi) % (2 * math.pi) - math.pi)
        return smax(smax(np.maximum(r0 - q, q - r1), (e - d) * q, 0.4), np.abs(p[:, 1] + 0.45) - 0.45, 0.10)
    def bord(p):
        q, a = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 0], p[:, 2])
        e = np.abs((a - m + math.pi) % (2 * math.pi) - math.pi)
        return smax(np.maximum(np.abs(q - r0 - 0.12) - 0.20, np.abs(p[:, 1] + 0.10) - 0.16), (e - d) * q + 0.05, 0.05)
    n = max(2, int((a1 - a0) / 26))
    cor = [oeuf((pol(a, r1 - 0.9)[0], -1.1, pol(a, r1 - 0.9)[1]), (0.75, 1.0, 0.75)) for a in np.linspace(a0 + 8, a1 - 8, n)]
    lo, hi = (-r1 - 0.2, -1.2, -r1 - 0.2), (r1 + 0.2, 0.3, r1 + 0.2)
    A = solide("pierre", c, f, lo, hi, 0.17, 5200, 0.26)
    return [A[0], P_("bois", "a06a40", bord, lo, hi, 0.13, 2600), P_("pierre", c, unir(*cor), (-r1 - 0.2, -2.3, -r1 - 0.2), (r1 + 0.2, 0, r1 + 0.2), 0.2, 1500)], [A[1]]


def pas_mur(r=1.3, c="e6d3ad", mousse="7fae5e"):
    """Une marche ronde plantée dans le mur : une grosse pierre plate."""
    f = lambda p: smax(tour([(-1.1, r * 0.35), (-0.7, r * 0.72), (-0.35, r), (-0.06, r), (0.0, r - 0.07)])(p), p[:, 1], 0.05)
    A = solide("pierre", c, f, (-r - 0.2, -1.3, -r - 0.2), (r + 0.2, 0.2, r + 0.2), 0.10, 620, 0.16)
    A = P_("pierre", c, lambda p: np.maximum(f(p), p[:, 1] + 0.07), (-r - 0.2, -1.3, -r - 0.2), (r + 0.2, 0.2, r + 0.2), 0.10, 620), A[1]
    M = lambda p: smax(f(p) - 0.03, -0.20 - 0.06 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7) - p[:, 1], 0.05) + 0.5 * np.clip(p[:, 1] + 0.05, 0, 1)
    return [A[0], P_("uni", mousse, M, (-r - 0.2, -0.45, -r - 0.2), (r + 0.2, 0.15, r + 0.2), 0.08, 420)], [A[1]]


def colonne(h=20.0, graine=0, casse=False, c="ead9b6"):
    """Une colonne de la citerne, cassée net au-dessus de son chapiteau. Le dessus est en y = h."""
    g = np.random.default_rng(graine)
    f = tour([(-0.6, 1.5), (0.0, 1.45), (0.35, 1.35), (0.7, 0.95), (h - 1.5, 0.80), (h - 0.9, 0.95), (h - 0.42, 1.36), (h - 0.04, 1.36), (h, 1.30)])
    if casse:
        a, b = g.uniform(-0.5, 0.5, 2)
        f = (lambda F: lambda p: np.maximum(F(p), (p[:, 1] - h + 2.0 + a * p[:, 0] + b * p[:, 2] + 0.2 * np.sin(p[:, 0] * 5 + p[:, 2] * 4)) * 0.8))(f)
    A = solide("pierre", c, f, (-1.7, -0.8, -1.7), (1.7, h + 0.2, 1.7), 0.15, 1700, 0.22)
    cor = unir(*[anneau((0, y, 0), 0.95, 0.10) for y in (0.9, h - 1.35)])
    return [A[0], P_("uni", "c9a25a", cor, (-1.3, 0.6, -1.3), (1.3, h, 1.3), 0.08, 700)], [A[1]]


def bloc(l=2.0, h=1.6, p_=2.0, c="d8c8a6"):
    f = lambda p: boite((0, h / 2 - 0.3, 0), (l / 2, h / 2 + 0.3, p_ / 2), 0.16)(p)
    A = solide("pierre", c, f, (-l / 2 - 0.2, -0.8, -p_ / 2 - 0.2), (l / 2 + 0.2, h + 0.2, p_ / 2 + 0.2), 0.12, 420, 0.2)
    return [A[0]], [A[1]]


def table_corail(h=8.0, r=2.6, c="f08a7a", graine=0):
    """Un corail en forme de table : on marche dessus. Le dessus est en y = h."""
    g = np.random.default_rng(graine)
    a, b = g.uniform(0, 6, 2)
    on = lambda p: 1 + 0.10 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 4 + a) + 0.05 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9 + b)
    pl = lambda p: smax(np.hypot(p[:, 0], p[:, 2]) / on(p) - r * (1 + 0.35 * np.clip(p[:, 1] - h, -0.7, 0)), np.abs(p[:, 1] - h + 0.28) - 0.28, 0.12)
    br = []
    for k in range(5):
        q = 1.257 * k + a
        br.append(chemin([(0.25 * math.sin(q), h * 0.35, 0.25 * math.cos(q)), (r * 0.34 * math.sin(q), h * 0.72, r * 0.34 * math.cos(q)), (r * 0.62 * math.sin(q + 0.3), h - 0.3, r * 0.62 * math.cos(q + 0.3))], [0.42, 0.32, 0.22]))
    pied = fondre(0.35, boudin((0, -0.6, 0), (0, h * 0.5, 0), 0.75, 0.5), *br)
    A = solide("uni", c, pl, (-r * 1.3, h - 0.9, -r * 1.3), (r * 1.3, h + 0.2, r * 1.3), max(0.09, r * 0.045), 1500, 0.16)
    K = solide("uni", B._fonce(c, 0.86) if hasattr(B, "_fonce") else c, pied, (-r, -0.8, -r), (r, h, r), 0.15, 1500, 0.26)
    ourlet = lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) / on(p) - r * 0.93) - 0.10, np.abs(p[:, 1] - h - 0.02) - 0.06)
    return [A[0], K[0], P_("uni", "fff0dc", ourlet, (-r * 1.3, h - 0.2, -r * 1.3), (r * 1.3, h + 0.2, r * 1.3), 0.08, 1100)], [A[1], K[1]]


def corail(h=3.0, c="f2a03c", graine=0):
    """Un corail en branches, aux bouts ronds."""
    g = np.random.default_rng(graine)
    L, P = [], []
    def pousse(p, d, l, r, n):
        q = p + d * l
        L.append(boudin(p, q, r, r * 0.72))
        if n == 0:
            P.append(boule(q, r * 1.05))
            return
        for _ in range(3 if n > 1 else 2):
            e = d + g.normal(0, 0.55, 3)
            e[1] = max(e[1], 0.25)
            pousse(q, e / np.linalg.norm(e), l * g.uniform(0.62, 0.82), r * 0.72, n - 1)
    pousse(V(0, -0.3, 0), V(0, 1, 0), h * 0.42, h * 0.085, 3)
    e = h * 1.1
    clair = "%02x%02x%02x" % tuple(min(255, int(int(c[j:j + 2], 16) * 0.55 + 118)) for j in (0, 2, 4))
    return [P_("uni", c, fondre(0.05, *L), (-e, -0.4, -e), (e, h * 1.5, e), h * 0.035, 2600), P_("uni", clair, unir(*P), (-e, 0, -e), (e, h * 1.6, e), h * 0.030, 1500)], [maille(boudin((0, -0.3, 0), (0, h * 0.5, 0), h * 0.12), (-h, -0.6, -h), (h, h, h), h * 0.07, 120)]


def tubes(c="b58be0", graine=0, e=1.0):
    """Des éponges en tuyaux d'orgue."""
    g = np.random.default_rng(graine)
    F = []
    for k in range(6):
        a, q, h, r = 1.05 * k, (0 if k == 0 else g.uniform(0.5, 0.95)), g.uniform(1.0, 2.6), g.uniform(0.24, 0.40)
        x, z = q * math.cos(a), q * math.sin(a)
        F.append(lambda p, x=x, z=z, h=h, r=r: np.maximum(tour([(-0.3, r * 0.7), (h * 0.5, r * 0.85), (h - 0.12, r * 1.12), (h, r)])(p - V(x, 0, z)), -boudin((x, h * 0.4, z), (x, h + 1, z), r * 0.62)(p)))
    f = unir(*F)
    P = P_("uni", c, f, (-1.6, -0.4, -1.6), (1.6, 2.9, 1.6), 0.075, 1900)
    return [P.place((0, 0, 0), e=e)], [(lambda m: (m[0] * e, m[1], m[2]))(maille(f, (-1.6, -0.4, -1.6), (1.6, 2.9, 1.6), 0.16, 260))]


def algues(h=5.0, n=7, c="5fae6a", graine=0):
    """De grandes algues, en rubans."""
    g = np.random.default_rng(graine)
    F = []
    for _ in range(n):
        x, z, k, a = g.uniform(-0.9, 0.9), g.uniform(-0.9, 0.9), g.uniform(0.55, 1.0), g.uniform(0, 6.28)
        pts = [(x + 0.35 * math.sin(a + 1.5 * i) * i / 3, -0.3 + h * k * i / 5, z + 0.35 * math.cos(a + 1.5 * i) * i / 3) for i in range(6)]
        F.append(chemin(pts, [0.07, 0.13, 0.15, 0.14, 0.10, 0.02]))
    return [P_("uni", c, unir(*F), (-2.2, -0.4, -2.2), (2.2, h + 0.2, 2.2), 0.085, 2200)], []


def bague(r=RT, c="b8693e"):
    """Un anneau de tuyau, boulonné : l'axe est z."""
    f = lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 1]) - r - 0.02) - 0.16, np.abs(p[:, 2]) - 0.17) - 0.03
    b = unir(*[boule((r * 0.90 * math.sin(a), r * 0.90 * math.cos(a), 0), 0.085) for a in np.arange(8) * math.pi / 4 + 0.39])
    e = r + 0.4
    return [P_("uni", c, f, (-e, -e, -0.4), (e, e, 0.4), 0.085, 1500), P_("uni", "f0c27a", b, (-e, -e, -0.3), (e, e, 0.3), 0.05, 500)], []


def dessin(sorte="poisson", c="fff6e4"):
    """Un dessin à la craie sur le mur du fût, fait par une petite fille. Le mur est à r = R ; le dessin regarde vers l'axe."""
    T = []
    t = lambda *pts: T.append([V(x, y, 0) for (x, y) in pts])
    rond = lambda x, y, r, a0=0, a1=360, n=18: t(*[(x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a))) for a in np.linspace(a0, a1, n)])
    if sorte == "poisson":                                  # énorme, debout, dans un tout petit puits
        t((-1.6, -3), (-1.6, 0.2)), t((1.6, -3), (1.6, 0.2)), t((-2.0, 0.2), (2.0, 0.2))
        t((-0.4, -2.8), (-1.2, -1.2), (-1.3, 0.8), (-0.8, 2.0), (0, 2.4), (0.8, 2.0), (1.3, 0.8), (1.2, -1.2), (0.4, -2.8), (0.9, -3.6), (-0.9, -3.6), (-0.4, -2.8))
        rond(-0.5, 1.2, 0.16, n=8), rond(0.5, 1.2, 0.16, n=8), rond(0, 0.9, 0.55, 205, 335, 9)
        t((1.3, 0.2), (2.4, 0.7), (1.3, -0.5)), t((-1.3, 0.2), (-2.4, 0.7), (-1.3, -0.5))
    elif sorte == "fille":
        rond(0, 1.5, 0.55), t((0, 0.95), (-0.8, -0.6), (0.8, -0.6), (0, 0.95)), t((-0.3, -0.6), (-0.3, -1.4)), t((0.3, -0.6), (0.3, -1.4)), t((-0.2, 0.5), (-1.1, 0.9)), t((0.2, 0.5), (1.2, 1.1))
        t((1.2, 0.5), (1.2, 2.6)), t((-0.5, 1.8), (-0.9, 1.3)), t((0.5, 1.8), (0.9, 1.3)), rond(0, 1.45, 0.25, 200, 340, 7), rond(-0.2, 1.62, 0.05, n=5), rond(0.2, 1.62, 0.05, n=5)
    elif sorte == "soleil":
        rond(0, 0, 0.9)
        for a in range(0, 360, 36):
            t((1.15 * math.cos(math.radians(a)), 1.15 * math.sin(math.radians(a))), (1.75 * math.cos(math.radians(a)), 1.75 * math.sin(math.radians(a))))
    elif sorte == "bateau":
        t((-1.6, 0.3), (-1.1, -0.5), (1.1, -0.5), (1.6, 0.3), (-1.6, 0.3)), t((0, 0.3), (0, 2.4), (1.2, 0.8), (0, 0.8)), t(*[(-2.4 + 0.4 * k, -0.8 + 0.16 * (k % 2)) for k in range(13)])
    elif sorte == "etoiles":
        for (x, y, r) in ((-1.4, 0.4, 0.5), (0.3, 1.1, 0.7), (1.5, -0.2, 0.45), (-0.3, -0.9, 0.35)):
            t(*[(x + r * math.sin(math.radians(144 * k)), y + r * math.cos(math.radians(144 * k))) for k in range(6)])
    def courbe(q):                                         # posé sur le cylindre
        a = q[0] / (R - 0.06)
        return V((R - 0.06) * math.sin(a), q[1], (R - 0.06) * math.cos(a) - R)
    F = []
    for l in T:
        fin = [l[0]]
        for a, b in zip(l[:-1], l[1:]):
            n = max(1, int(np.linalg.norm(b - a) / 0.5))
            fin += [a + (b - a) * (k + 1) / n for k in range(n)]
        F += [boudin(courbe(a), courbe(b), 0.065) for a, b in zip(fin[:-1], fin[1:])]
    A = np.concatenate([np.array(l) for l in T])
    return [P_("uni", c, unir(*F), (A[:, 0].min() - 0.3, A[:, 1].min() - 0.3, -1.2), (A[:, 0].max() + 0.3, A[:, 1].max() + 0.3, 0.3), 0.055, 3200)], []


def toise(y0=2.4, y1=36.0):
    """La grande toise, peinte sur le mur : un trait par mètre, et trois grands traits, là où l'eau s'arrête."""
    r = R - 0.07
    T = [boite((0, (y0 + y1) / 2, r), (0.07, (y1 - y0) / 2, 0.05), 0.02)]
    for y in range(3, 37):
        w = 0.75 if y % 5 == 0 else 0.40
        T.append(boite((w / 2, y, r - 0.01), (w / 2, 0.05, 0.05), 0.02))
    L = []
    for y in (BAS + 0.6, MILIEU, HAUT):
        L.append(boite((0, y, r - 0.04), (1.35, 0.13, 0.09), 0.04))
        L.append(oeuf((-1.75, y, r - 0.14), (0.30, 0.30, 0.10)))
    e = (-2.4, y0 - 0.3, r - 0.5), (2.4, y1 + 0.3, r + 0.3)
    return [P_("uni", "fff6e4", unir(*T), *e, 0.07, 3000), P_("uni", "e2564a", unir(*L), *e, 0.07, 1300)], []


def margelle(c="ead6b0"):
    """L'ouverture, tout en haut : le rond de pierre, la poutre, et le ciel."""
    f = lambda p: smax(np.abs(np.hypot(p[:, 0], p[:, 2]) - 5.0) - 0.55, np.abs(p[:, 1] - 42.6) - 0.65, 0.18)
    P = [P_("pierre", c, f, (-5.9, 41.5, -5.9), (5.9, 43.6, 5.9), 0.16, 3000)]
    P.append(P_("bois", "8a5a36", unir(boudin((-5.2, 42.8, 0), (-4.6, 47.6, 0), 0.26), boudin((5.2, 42.8, 0), (4.6, 47.6, 0), 0.26), boudin((-5.4, 46.9, 0), (5.4, 46.9, 0), 0.22)), (-6, 42, -0.6), (6, 48, 0.6), 0.11, 900))
    P.append(P_("uni", "c9a06a", tour([(46.4, 0.55), (46.5, 0.62), (47.3, 0.62), (47.4, 0.55)]), (-0.8, 46, -0.8), (0.8, 47.7, 0.8), 0.08, 300))
    return P, []


SEAU = (3.4, 35.6, 2.6)


def seau(l=10.9):
    """Le seau du puits, pendu à sa corde : assez grand pour s'y poser. Le fond est en y = 0."""
    cu = lambda p: np.maximum(tour([(-0.16, 1.25), (0.0, 1.30), (0.72, 1.55), (0.80, 1.55)])(p), -tour([(0.0, 1.14), (0.9, 1.44)])(p))
    A = solide("bois", "b97e4a", cu, (-1.8, -0.3, -1.8), (1.8, 1.0, 1.8), 0.08, 2200, 0.13)
    cer = unir(*[lambda p, y=y, r=r: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - r) - 0.05, np.abs(p[:, 1] - y) - 0.09) for (y, r) in ((0.12, 1.36), (0.66, 1.55))])
    anse = chemin([(1.5, 0.7, 0), (1.25, 2.4, 0), (0, 3.2, 0), (-1.25, 2.4, 0), (-1.5, 0.7, 0)], [0.07] * 5)
    corde = chemin([(0, 3.2, 0), (-0.8, 3.2 + (l - 3.2) * 0.5, -0.6), (-SEAU[0], l, -SEAU[2])], [0.07] * 3)
    return [A[0], P_("uni", "8a96ac", unir(cer, anse), (-1.8, -0.1, -1.8), (1.8, 3.5, 1.8), 0.06, 1800), P_("uni", "d8bd88", corde, (-3.8, 3.0, -3.0), (0.3, l + 0.2, 0.3), 0.07, 700)], [A[1]]


def lanterne_eau(c="9fe8ff"):
    """Une boule de verre dans un filet : elle éclaire sous l'eau."""
    f = lambda p: boule((0, 0, 0), 0.42)(p)
    net = unir(anneau((0, 0, 0), 0.43, 0.035), anneau((0, 0, 0), 0.43, 0.035, rot(90, 0, 0)), anneau((0, 0, 0), 0.43, 0.035, rot(90, 0, 90)), boudin((0, 0.4, 0), (0, 1.1, 0), 0.03))
    return [P_("verre", c, f, (-0.6, -0.6, -0.6), (0.6, 0.6, 0.6), 0.06, 420), P_("uni", "a8803f", net, (-0.6, -0.6, -0.6), (0.6, 1.2, 0.6), 0.045, 900)], []


# ------------------------------------------------------------------------------------------------ le lieu
PAS_BAS = [(264 + 22 * k, round(12.5 - 1.7 * k, 2)) for k in range(6)]                    # de l'anneau au quai du milieu
PAS_HAUT = [(53 - 22 * k, round(16.0 + 1.7 * k, 2)) for k in range(6)]                    # du quai du milieu au quai d'arrivée
COLONNES = [(30 + 60 * k, h) for k, h in enumerate((30.5, 32.2, 33.9, 35.6, 37.3, 21.0))]
TABLES = [(-33.2, -4.2, 17.4, 3.0, "f0917f"), (-23.0, 6.6, 9.6, 2.2, "f2b04c"), (-30.4, 6.4, 12.6, 2.4, "e88ab0"), (-35.0, 2.2, 15.0, 1.9, "b58be0"), (-22.4, -7.0, 13.0, 2.0, "f2b04c")]


def puits():
    W = Pays("puits", 50.0, lambda x, z: 0 * x, lambda x, z: (9 + 0 * x,) * 3)
    creuser(W)
    ob = W.ob
    pose = lambda mod, f, x, z, a=0, y=0.0, **k: W.plan.append((mod, f, k, x, z, a, y, {}))
    # --- le fût
    pose("puits", "quai", 0, 0, 0, Q2, a0=A2[0], a1=A2[1])
    pose("puits", "quai", 0, 0, 0, Q3, a0=A3[0], a1=A3[1])
    for (a, y) in PAS_BAS + PAS_HAUT:
        pose("puits", "pas_mur", *pol(a, 9.7), a, y)
    pose("puits", "toise", 0, 0, 163)
    pose("puits", "margelle", 0, 0, 20)
    pose("puits", "seau", SEAU[0], SEAU[2], 0, SEAU[1])
    for (s, a, y) in (("poisson", 32, 9.4), ("fille", 118, 8.0), ("soleil", 40, 22.6), ("bateau", 340, 29.6), ("etoiles", 100, 32.6)):
        pose("puits", "dessin", *pol(a, R), a, y, sorte=s)
    # --- la citerne
    COL = [(CIT[0] + 5.5 * math.sin(math.radians(a)), CIT[1] + 5.5 * math.cos(math.radians(a)), h) for (a, h) in COLONNES]
    for k, (x, z, h) in enumerate(COL):
        pose("puits", "colonne", x, z, 40 * k, 8.0, h=round(h - 8.0, 2), graine=k, casse=k == 5)
    for (x, z, h, l) in ((19.6, -5.4, 1.7, 2.4), (22.6, -7.4, 3.3, 2.2), (19.4, -3.0, 4.9, 1.9)):
        pose("puits", "bloc", x, z, 12, 8.0, l=l, h=h, p_=l)
    # --- le jardin de corail
    S = lambda x, z: float(sable(np.array([x]), np.array([z]))[0])
    for k, (x, z, y, r, c) in enumerate(TABLES):
        pose("puits", "table_corail", x, z, 50 * k, S(x, z) - 0.1, h=round(y - S(x, z) + 0.1, 2), r=r, c=c, graine=k)
    for k, (x, z, h, c) in enumerate(((-20.8, 1.6, 2.6, "f2a03c"), (-25.6, -4.0, 3.4, "ea5f6e"), (-29.0, 1.2, 2.2, "f2a03c"), (-32.6, 7.8, 3.0, "ea5f6e"), (-27.8, -8.2, 2.8, "e88ab0"), (-19.4, -5.0, 2.2, "e88ab0"), (-36.0, -1.6, 2.4, "f2a03c"), (-26.4, 8.8, 2.2, "ea5f6e"))):
        pose("puits", "corail", x, z, 60 * k, S(x, z), h=h, c=c, graine=k % 4)
    for k, (x, z, e, c) in enumerate(((-24.8, 2.8, 1.0, "b58be0"), (-31.4, -8.0, 1.2, "7fc4d8"), (-21.4, 9.0, 0.9, "b58be0"), (-36.4, 4.8, 1.0, "7fc4d8"), (-28.8, 9.4, 1.0, "f2d070"))):
        pose("puits", "tubes", x, z, 70 * k, S(x, z), c=c, graine=k % 3, e=e)
    for k, (x, z, y, h) in enumerate(((-18.6, 6.6, None, 9.0), (-33.8, -8.0, None, 11.0), (-24.0, -9.6, None, 8.0), (-37.0, 0.8, None, 7.0), (-30.6, 10.0, None, 9.0), (6.2, 1.6, -15.8, 9.0), (-5.6, 3.2, -15.6, 11.0), (-3.4, -5.0, -15.4, 7.0), (4.4, 4.6, -15.6, 8.0),
                                      (35.6, -1.8, 8.0, 9.0), (34.6, -4.6, 8.0, 7.0), (23.4, 8.0, 8.0, 11.0), (28.6, -8.6, 8.0, 8.0), (-16.0, -68.0, -10.6, 8.0), (-4.0, -70.0, -10.6, 7.0), (4.6, -24.8, 3.0, 4.0), (13.6, -20.0, 3.0, 5.0))):
        pose("puits", "algues", x, z, 47 * k, S(x, z) if y is None else y, h=h, graine=k % 4, n=6 + k % 3, c=("5fae6a", "4f9f86", "86b84e")[k % 3])
    # --- les bagues des tuyaux
    for (u, w) in TUYAUX:
        a, b = V(*T_[u]), V(*T_[w])
        l = np.linalg.norm(b - a)
        d = (b - a) / l
        for s in np.arange(1.6 if u != "a" else 2.4, l - 1.0, 3.2):
            P = a + d * s
            W.plan.append(("puits", "bague", {}, P[0], P[2], math.degrees(math.atan2(d[0], d[2])), P[1], dict(_penche=math.degrees(math.asin(-d[1])))))
    # --- des boules de verre
    LUM = [(*pol(20, 9.8), 7.6, "ffd9a0"), (*pol(200, 10.2), 11.0, "9fe8ff"), (*pol(330, 10.0), -4.0, "9fe8ff"), (*pol(130, 5.6), -11.0, "8fb8ff"), (*pol(60, 10.2), 30.5, "ffe6b8"), (20.4, -7.0, 21.0, "b8f0d8"), (33.4, 6.0, 15.0, "b8f0d8"), (30.6, -7.6, 31.0, "ffe6b8"),
           (-20.4, -8.0, 17.6, "ffc6d8"), (-35.6, 7.0, 9.0, "ffd9a0"), (-33.0, -9.0, 24.0, "ffc6d8"), (12.6, -25.4, 7.0, "ffd9a0"), (4.4, -48.6, 19.6, "b8f0d8"), (-3.4, -65.6, 19.6, "ffe6b8"), (2.6, -17.0, -6.8, "8fb8ff"), (11.6, -34.0, -7.0, "9fe8ff"), (1.0, -49.0, -5.8, "8fb8ff"),
           (-17.0, -76.0, 7.6, "ffe6b8"), (-5.0, -78.0, 6.6, "9fe8ff"), (*pol(140, 15.6), 17.2, "ffd9a0")]
    for k, (x, z, y, c) in enumerate(LUM):
        pose("puits", "lanterne_eau", x, z, 0, y, c=c)
        ob("lumiere", x, z, y=y - 0.4, couleur=c, portee=15.0, force=5.0)
    ob("lumiere", 0, 0, y=33.0, couleur="fff0cc", portee=24.0, force=7.0)
    for u in ("a1", "b", "c", "d", "f", "i", "j", "k", "h"):
        x, y, z = T_[u]
        ob("lumiere", x, z, y=y, couleur="ffc890", portee=9.0, force=3.6)
    x, z = pol(256, 9.9)
    pose("bourg", "banc", x, z, 76, Q3)
    W.batir()

    # ================================================================== les objets
    ob("niveau_eau", 0, 0, y=HAUT, niveaux=[BAS, MILIEU, HAUT])
    ob("outremer", 0, 0, y=BAS, angle=240)
    for (nom, a, r, y, eau) in (("haut", 225, 9.9, Q3, HAUT), ("milieu", 190, 9.9, Q2, MILIEU), ("bas", 300, 9.8, Q1, BAS)):
        x, z = pol(a, r)
        ob("conque", x, z, y=y, eau=eau, nom=nom, angle=(a + 180) % 360)
    ob("conque", -3.9, -47.6, y=S_CH, eau=FELEE, nom="felee", angle=60, felee=1)
    ob("sortie", *pol(276, 9.6), y=Q3, vers="bourg", angle=(276 + 180) % 360)
    # 0 : le papier mouillé
    nx, nz = pol(140, 12.6)
    ob("papier", nx, nz, y=Q2 - 0.1, id=0, l=4.6, h=4.4, angle=140, mouille=1)
    ob("eclat", *pol(140, 16.4), y=Q2 + 1.3, id=0, nom="Le papier mouillé")
    # 1 : la citerne aux bouchons
    for k, (x, z, r) in enumerate(((20.9, -2.9, 1.2), (24.9, 1.6, 1.3), (28.9, 1.9, 1.3), (27.0, 8.2, 1.2), (25.0, -7.9, 1.15))):
        ob("bouchon", x, z, y=HAUT, r=r, fond=8.0)
    ob("eclat", COL[4][0], COL[4][1], y=COL[4][2] + 1.4, id=1, nom="La citerne aux bouchons")
    # 2 : le grand bénitier
    bx, bz, by = TABLES[0][:3]
    ob("benitier", bx, bz, y=by, angle=70, id=2)
    ob("eclat", bx, bz, y=by + 1.35, id=2, nom="Le grand bénitier", tenu="benitier")
    # 3 : les tuyaux
    ob("papier", 0, -52.6, y=S_CH - 0.2, id=1, l=4.3, h=4.0, angle=0, mouille=1)
    ob("eclat", ZE[0], ZE[1], y=S_CH + 1.4, id=3, nom="Les tuyaux")
    # 4 : à tes souhaits !
    ob("eclat", SEAU[0], SEAU[2], y=SEAU[1] + 1.35, id=4, nom="À tes souhaits !")
    # 5 : la bonde, et la rivière
    for k, (x, y, z, a) in enumerate(((33.9, 8.0, 5.6, 231), (-36.0, S(-36.0, 3.6), 3.6, 90), (11.6, 3.0, -25.4, 205))):
        ob("chaine", x, z, y=y, id=k, angle=a)
    ob("bonde", 0, -7.6, y=-9.6, r=RR + 0.35, angle=0)
    CR = [[(0, -9.6, -12), (4.2, -9.8, -21.6)], [(9, -10, -28.6), (9, -9.6, -38)], [(3.0, -9.0, -48.2), (-5.4, -7.0, -59.4)]]
    for k, (a, b) in enumerate(CR):
        ob("courant_eau", *[(a[0] + b[0]) / 2, (a[2] + b[2]) / 2], y=(a[1] + b[1]) / 2, a=list(b), b=list(a), r=RR + 0.6, v=9.5)      # (il pousse de a vers b : vers le puits)
    ob("eclat", GROTTE[0], -78.4, y=4.4, id=5, nom="La rivière de dessous")
    ob("curieux", GROTTE[0] + 4.6, -78.0, y=4.0, qui="plume", texte=["De la lumière bleue, là-bas, derrière le rocher... On dirait le lac de la Vallée !", "Alors c'est ça ! L'eau du bourg, l'eau du lac : c'est tout le même chemin."])
    ob("lumiere", -27.0, -70.5, y=-6.4, couleur="8fd8ff", portee=16.0, force=9.0)
    ob("passage", -29.0, -70.5, y=-6.4, l=3.2, vers="vallee", angle=90)
    # 6 : les perles. Cinq dans des huîtres (elles ne s'ouvrent que sous l'eau), sept ailleurs
    e_ = T_["e"]
    H_ = [(-23.0, 6.6, 9.6), (-35.0, 2.2, 15.0), (e_[0], e_[2], e_[1] - RT + 0.18), (30.4, 7.4, 8.0), (*pol(75, 4.2), -15.7)]
    for (x, z, y) in H_:
        ob("huitre", x, z, y=y, angle=30)
        ob("perle", x, z, y=y + 0.55)
    h_ = T_["h"]
    for (x, z, y) in ((h_[0], h_[2], h_[1]), (COL[2][0], COL[2][1], COL[2][2] + 0.9), (*pol(330, 9.7), 8.3), (*pol(347 - 38, 9.7), 25.4), (14.2, -18.2, 3.9), (9.0, -40.5, -6.6), (-18.6, -78.4, 4.2)):
        ob("perle", x, z, y=y)
    ob("eclat", *pol(240, 8.8), y=Q3 + 1.4, id=6, nom="Les perles", condition="perles")
    # --- les bêtes
    for (x, z, y) in ((-27.0, -2.0, 13.0), (-30.6, 3.0, 19.0), (-22.4, 1.4, 20.0), (*pol(30, 8.4), 18.0), (28.0, 0.0, 18.0), (-12.0, -68.0, -5.0), (0.0, -46.0, 20.0)):
        ob("sepiole", x, z, y=y)
    for (x, z) in ((-20.6, 4.4), (-24.6, -0.6), (-29.6, -3.8), (-32.4, 3.2), (-27.4, 5.2), (-34.0, 0.4)):
        ob("oursin", x, z, y=S(x, z))
    for (x, z, y) in ((6.8, -20.6, 3.0), (11.4, -19.4, 3.0), (24.4, 1.2, 8.0), (30.6, -2.6, 8.0)):
        ob("oursin", x, z, y=y)
    # --- les gouttes : elles montrent le chemin
    for (a, y) in PAS_BAS[1::2] + PAS_HAUT[1::2]:
        ob("goutte", *pol(a, 9.7), y=y + 0.7)
    for k in range(5):
        ob("goutte", *pol(258 - 12 * k, 8.4), y=Q3 + 0.7)
    for k in range(6):
        ob("goutte", 0.0 if k % 2 else 0.9, 5.8, y=22.0 - 3.6 * k)
    for (u, w) in (("a", "a1"), ("a1", "c"), ("c", "i"), ("i", "j"), ("j", "k"), ("k", "z0")):
        a, b = V(*T_[u]), V(*T_[w])
        for s in (0.55, 0.95):
            q = a + (b - a) * s
            ob("goutte", q[0], q[2], y=q[1])
    for (u, w) in (("b", "d"), ("f", "g")):
        q = (V(*T_[u]) + V(*T_[w])) / 2
        ob("goutte", q[0], q[2], y=q[1])
    for (x, z, h) in COL[:2] + COL[3:4]:
        ob("goutte", x, z, y=h + 0.7)
    for (x, z, y, r, c) in TABLES[2:]:
        ob("goutte", x, z, y=y + 0.7)
    for k in range(8):
        a, b = V(*RIV[k // 2]), V(*RIV[k // 2 + 1])
        q = a + (b - a) * (0.3 + 0.5 * (k % 2))
        ob("goutte", q[0], q[2], y=q[1])
    for k in range(6):
        a = k * 1.047
        ob("goutte", 9 + 3.4 * math.cos(a), -21.5 + 3.4 * math.sin(a), y=3.7)
        ob("goutte", GROTTE[0] + 3.0 * math.cos(a), -78.4 + 1.6 * math.sin(a), y=3.9)
        ob("goutte", CIT[0] + 3.2 * math.cos(a), CIT[1] + 3.2 * math.sin(a), y=8.8)
    # --- ce que chaque éclat remet en marche
    ob("craies", 0, 0, y=Q2, cle="eclat:puits:0", vue=[-6.0, 19.0, 4.0, 5.0, 14.6, -6.0], dit="Des flèches à la craie : elles montrent ce qui est encore caché ici")
    ob("bouchon", CIT[0], -2.0, y=HAUT, r=2.1, fond=8.0, cle="eclat:puits:1", vue=[19.0, 31.0, 3.0, 27.0, 26.6, -2.0], dit="Le plus gros des bouchons remonte : un vrai radeau, et il ne s'enfonce presque pas")
    ob("nenuphars", TABLES[0][0], TABLES[0][1], y=by, cle="eclat:puits:2", bond=26.0, pts=[[-26.6, 5.0, -1.4, 1.7]], vue=[-20.0, 9.0, 4.0, -26.6, 5.4, -1.4], dit="Une anémone bien tendue, au milieu du corail : à sec, elle renvoie très haut")
    ob("courant", 0, -46, y=S_CH, cle="eclat:puits:3", v=15.0, r=1.9, entree=3.5, pts=[[0, 18.6, -46], [0, 14.4, -46], *[list(T_[k]) for k in ("z0", "k", "j", "i", "c", "a1", "a")], [0, 20.4, -5.0]], vue=[4.0, 20.5, -42.8, 0, 16.5, -46.0],
       dit="Le tuyau aspire ! Un courant ramène tout droit au grand puits")
    ob("girouette", *pol(204, 9.4), y=Q3, cle="eclat:puits:4", vue=[*[pol(230, 3.0)[0], 30.0], pol(230, 3.0)[1], pol(204, 9.4)[0], Q3 + 1.4, pol(204, 9.4)[1]], dit="La girouette montre l'éclat le plus proche")
    W.chemins |= dict(pas_bas=[[round(q, 3) for q in (pol(a, 9.7)[0], y, pol(a, 9.7)[1])] for (a, y) in reversed(PAS_BAS)], pas_haut=[[round(q, 3) for q in (pol(a, 9.7)[0], y, pol(a, 9.7)[1])] for (a, y) in PAS_HAUT],
                      colonnes=[[round(x, 3), h, round(z, 3)] for (x, z, h) in COL[:5]], tuyaux=[list(T_[k]) for k in ("a", "a1", "c", "i", "j", "k", "z0", "z1")], riviere=[list(q) for q in RIV],
                      blocs=[[19.6, 9.7, -5.4], [22.6, 11.3, -7.4], [19.4, 12.9, -3.0]], seau=[list(SEAU)])
    ax, az = pol(240, 8.9)
    W.ecrire(dict(titre="Le Puits", arrivee=[ax, Q3 + 0.3, az, 60], angle=60, rayon=170, rayon_eclat=20, musique="puits", ambiance="puits", fond=-40, sans_vent=1, sommet=[0, 27, 0], retour="bourg", carte=[-50.0, -88.0, 50.0, 12.0],
                  arrivees=dict(vallee=[GROTTE[0] - 2.0, 4.0, -77.4, 0]), eaux=[[-46.0, -88.0, 44.0, 14.0, HAUT]]))


if __name__ == "__main__":
    puits()
