#!/usr/bin/env python3
"""
La Mine de Cristal (chapitre 3, le rouge) : des cavernes en enfilade, un gouffre, un lac de cristal, un puits très haut, et la forge tout au fond.

    python3 outils/mine.py
"""
import math

import numpy as np

import bati as B
from bati import maille, smax
from bourg import P_, bruit2, lisse
from pays import Pays, solide
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

D = 76.0
SALLES = [(0, 0, 50, 17, 14, 16), (0, 0, 4, 24, 23, 21), (0, 4, -46, 21, 22, 19), (-45, 0, 8, 15, 15, 15), (44, 0, 6, 12, 38, 12), (-37, 4, -46, 9, 8, 9), (29, 0, 50, 8, 11, 8)]
TUNNELS = [((0, 1.4, 38), (0, 1.4, 22), 3.3), ((0, 1.4, -14), (0, 5.4, -31), 3.4), ((-21, 1.4, 7), (-34, 1.4, 8), 3.0), ((21, 1.4, 6), (35, 1.4, 6), 3.0), ((-18, 5.4, -46), (-31, 5.4, -46), 2.6), ((13, 1.4, 50), (24, 1.4, 50), 2.3), ((0, 1.6, 62), (0, 1.6, 66.4), 2.9)]
TEINTES = [(166, 184, 230), (150, 198, 236), (238, 172, 140), (140, 214, 214), (172, 214, 164), (240, 206, 140), (204, 176, 238)]
FOSSE, LAC = (0.0, 5.0, 14.5, 10.5), (-46.0, 8.0, 10.0)


def sol_y(x, z):
    y = 4.0 * lisse(15, 29, -z) + 0.10 * np.sin(x * 0.7 + 1) * np.cos(z * 0.6)
    a = np.arctan2(z - FOSSE[1], x - FOSSE[0])
    d = np.hypot((x - FOSSE[0]) / FOSSE[2], (z - FOSSE[1]) / FOSSE[3]) - 1 - 0.05 * np.sin(a * 5)
    y = y - 22 * lisse(0.02, -0.10, d)
    r = np.hypot(x - LAC[0], z - LAC[1]) - LAC[2] - 0.5 * np.sin(np.arctan2(z - LAC[1], x - LAC[0]) * 4)
    return y - 6.4 * lisse(1.0, -3.5, r)


def caverne(p):
    """Négatif dans la roche."""
    n = 0.55 * np.sin(p[:, 0] * 0.45 + 1) * np.sin(p[:, 1] * 0.5) * np.sin(p[:, 2] * 0.42) + 0.22 * np.sin(p[:, 0] * 1.1) * np.sin(p[:, 1] * 1.3 + 2) * np.sin(p[:, 2] * 1.0 + 1)
    d = None
    for (x, y, z, rx, h, rz) in SALLES:
        q = (p - V(x, y, z)) / V(rx, h, rz)
        q[:, 1] = np.maximum(q[:, 1], 0)
        k = np.linalg.norm(q, axis=1)
        e = (np.power(np.power(np.hypot(q[:, 0], q[:, 2]), 2.6) + np.power(q[:, 1], 2.6), 1 / 2.6) - 1) * min(rx, rz) * 0.9
        d = e if d is None else -np.logaddexp(-d / 0.9, -e / 0.9) * 0.9
    for (a, b, r) in TUNNELS:
        d = -np.logaddexp(-d / 0.8, -boudin(a, b, r, r)(p) / 0.8) * 0.8
    return -smax(d + n, sol_y(p[:, 0], p[:, 2]) - p[:, 1], 0.5)


def creuser(W):
    lo, hi = V(-66, -20, -70), V(60, 42, 70)
    v, n, t = maille(caverne, lo, hi, 0.75, 60000)
    haut = np.clip((n[:, 1] - 0.55) / 0.35, 0, 1)[:, None]
    g = 0.5 + 0.5 * bruit2(v[:, 0], v[:, 2] + v[:, 1], 14.0, 3)[:, None]
    # chaque salle a sa teinte ; les passages les mélangent
    poids = np.stack([np.exp(-(np.hypot((v[:, 0] - s[0]) / s[3], (v[:, 2] - s[2]) / s[5]) ** 2) * 1.6) for s in SALLES], 1) + 1e-6
    poids /= poids.sum(1, keepdims=True)
    mur = (poids @ np.array(TEINTES, float)) * (0.88 + 0.24 * g)
    couche = 0.5 + 0.5 * np.sin(v[:, 1] * 1.1 + 0.8 * bruit2(v[:, 0], v[:, 2], 9.0, 4))[:, None]        # des strates claires
    mur = mur * (0.90 + 0.18 * couche)
    sol = V(232, 196, 148)
    c = mur * (1 - haut) + sol * haut
    c = np.concatenate([np.clip(c, 0, 255), np.zeros((len(v), 1))], 1)
    surf, m = [], 24.0
    ce = v[t].mean(1)
    cle = np.floor(ce[:, 0] / m).astype(int) * 100 + np.floor(ce[:, 2] / m).astype(int)
    for k in np.unique(cle):
        u, i = np.unique(t[cle == k], return_inverse=True)
        surf.append(W.N.surface("roche", v[u], n[u], np.zeros((len(u), 2)), c[u], i.reshape(-1, 3)))
    W.pose_terrain(surf, v[t].reshape(-1, 3))
    return v, n


# ------------------------------------------------------------------------------------------------ ce qu'on y a bâti
def fourneau():
    corps = tour([(-0.5, 5.2), (0.6, 5.1), (1.2, 4.7), (4.0, 4.9), (6.4, 4.3), (8.2, 3.2), (9.6, 2.6), (10.3, 2.75), (10.6, 2.75)])
    gueule = lambda p: np.maximum(np.maximum(np.where(p[:, 1] > 2.2, np.hypot(p[:, 0], p[:, 1] - 2.2), np.abs(p[:, 0])) - 1.7, 0.7 - p[:, 1]), 2.6 - p[:, 2])
    f = lambda p: np.maximum(corps(p), -gueule(p))
    A = solide("pierre", "c98a6a", f, (-5.8, -0.8, -5.8), (5.8, 10.9, 5.8), 0.15, 5200, 0.26)
    cer = unir(*[anneau((0, y, 0), r, 0.20) for (y, r) in ((1.0, 4.9), (4.4, 4.92), (8.0, 3.36), (10.45, 2.75))])
    feu = P_("verre", "ff9a3c", lambda p: np.maximum(gueule(p) + 0.05, p[:, 2] - 4.55), (-2, 0.5, 2.4), (2, 4.2, 4.8), 0.12, 400)
    ench = boite((3.6, 0.55, 5.9), (0.35, 0.55, 0.35), 0.06)
    encl = fondre(0.1, boite((3.6, 1.25, 5.9), (0.75, 0.2, 0.32), 0.08), boudin((4.3, 1.28, 5.9), (4.9, 1.34, 5.9), 0.17, 0.04))
    E = solide("uni", "5a6a86", encl, (2.6, 0.8, 5.4), (5.1, 1.7, 6.5), 0.06, 500, 0.12)
    return [A[0], P_("uni", "5a6a86", cer, (-5.4, 0.6, -5.4), (5.4, 10.9, 5.4), 0.10, 4200), feu, P_("bois", "8a5a36", ench, (3, -0.1, 5.4), (4.2, 1.2, 6.4), 0.07, 260), E[0]], [maille(lambda p: np.maximum(corps(p), -np.maximum(gueule(p), 4.6 - p[:, 2])), (-5.8, -0.8, -5.8), (5.8, 10.9, 5.8), 0.26, 2600), E[1], maille(ench, (3, -0.1, 5.4), (4.2, 1.2, 6.4), 0.1, 60)]


def etai(l=5.2, h=4.0):
    """Des étais de mineur."""
    f = unir(boudin((-l / 2, -0.4, 0), (-l / 2 + 0.25, h, 0), 0.24), boudin((l / 2, -0.4, 0), (l / 2 - 0.25, h, 0), 0.24), boudin((-l / 2 - 0.5, h + 0.12, 0), (l / 2 + 0.5, h + 0.12, 0), 0.26),
             boudin((-l / 2 + 0.2, h - 1.1, 0), (-l / 2 + 1.2, h, 0), 0.13), boudin((l / 2 - 0.2, h - 1.1, 0), (l / 2 - 1.2, h, 0), 0.13))
    A = solide("bois", "b07a45", f, (-l / 2 - 0.9, -0.6, -0.5), (l / 2 + 0.9, h + 0.6, 0.5), 0.09, 900)
    return [A[0]], [A[1]]


def wagonnet(plein="8fd6f0"):
    cuve = lambda p: np.maximum(boite((0, 0.95, 0), (0.75 + 0.0, 0.5, 1.05), 0.12)(p * V(1, 1, 1)), -boite((0, 1.25, 0), (0.62, 0.5, 0.92), 0.08)(p))
    def roue(s, z):                                        # un disque, sa jante, son moyeu
        def f(p):
            r, x = np.hypot(p[:, 1] - 0.29, p[:, 2] - z), np.abs(p[:, 0] - s * 0.72)
            return np.minimum(np.minimum(np.maximum(r - 0.27, x - 0.035), np.maximum(np.abs(r - 0.25) - 0.05, x - 0.075)), np.maximum(r - 0.08, x - 0.11)) - 0.012
        return f
    roues = unir(*[roue(s, z) for s in (-1, 1) for z in (-0.6, 0.6)])
    from pays import cristal
    C = [k.place((0.0, 0.95, 0.1), e=0.7) for k in cristal(1.5, plein, 3, 6)[0]]
    return [P_("bois", "9a5f3c", cuve, (-1, 0.3, -1.3), (1, 1.6, 1.3), 0.06, 700), P_("uni", "5a6a86", roues, (-1, -0.1, -1.1), (1, 0.7, 1.1), 0.036, 1500)] + C, [maille(boite((0, 0.8, 0), (0.75, 0.75, 1.05), 0.1), (-1, -0.1, -1.3), (1, 1.7, 1.3), 0.15, 140)]


def rails(pts):
    pts = [V(*p) + V(0, 0.07, 0) for p in pts]
    L = [p + V(0.55, 0.12, 0) for p in pts], [p + V(-0.55, 0.12, 0) for p in pts]
    P = []
    for a, b, c, d in zip(L[0][:-1], L[0][1:], L[1][:-1], L[1][1:]):
        f = unir(boudin(a, b, 0.06), boudin(c, d, 0.06))
        P.append(P_("uni", "8a96ac", f, np.minimum(np.minimum(a, b), np.minimum(c, d)) - 0.2, np.maximum(np.maximum(a, b), np.maximum(c, d)) + 0.2, 0.07, 260))
        n = max(1, int(np.linalg.norm(b - a) / 0.9))
        for k in range(n):
            q = (a + (b - a) * (k + 0.5) / n + c + (d - c) * (k + 0.5) / n) / 2 - V(0, 0.10, 0)
            P.append(P_("bois", "8a5a36", boite(q, (0.85, 0.06, 0.13), 0.04), q - V(1, 0.2, 0.3), q + V(1, 0.2, 0.3), 0.07, 60))
    return P, []


def corniche(r=3.2):
    f = tour([(-2.6, 0.6), (-1.4, r * 0.7), (-0.3, r), (0, r - 0.1)])
    A = solide("roche", "a8b4d4", f, (-r - 0.3, -2.9, -r - 0.3), (r + 0.3, 0.2, r + 0.3), 0.16, 900)
    return [A[0]], [A[1]]


def stalactites(n=5, h=3.4, c="b4b8dc", graine=0):
    """Un bouquet de stalactites, à pendre (y = 0 en haut)."""
    g = np.random.default_rng(graine)
    f = fondre(0.35, *[boudin((x, 1.2, z), (x * 1.05, -h * k, z * 1.05), 0.62 * (0.5 + 0.5 * k), 0.07) for (x, z, k) in [(g.uniform(-1.5, 1.5), g.uniform(-1.5, 1.5), g.uniform(0.35, 1)) for _ in range(n)]])
    return [solide("roche", c, f, (-2.8, -h - 0.4, -2.8), (2.8, 1.3, 2.8), 0.12, 1300)[0]], []


def stalagmite(h=3.0, r=0.9, c="b4b8dc", graine=0):
    g = np.random.default_rng(graine)
    f = fondre(0.4, boudin((0, -0.6, 0), (g.uniform(-0.2, 0.2), h, 0), r, 0.12), boudin((r, -0.6, 0.3), (r * 1.15, h * 0.5, 0.4), r * 0.6, 0.10), boudin((-r * 0.7, -0.6, -r * 0.5), (-r * 0.9, h * 0.36, -r * 0.6), r * 0.55, 0.10))
    A = solide("roche", c, f, (-2.4 * r - 0.4, -0.8, -2.4 * r - 0.4), (2.4 * r + 0.4, h + 0.3, 2.4 * r + 0.4), 0.11, 900, 0.2)
    return [A[0]], [A[1]]


def champignons(c="6fe0d0", graine=0, e=1.0):
    """Des champignons qui luisent dans le noir."""
    g = np.random.default_rng(graine)
    P, S = [], []
    for k in range(4):
        a, q, h = 1.7 * k + g.uniform(0, 0.6), (0.0 if k == 0 else 0.75), (1.35, 0.8, 0.6, 0.95)[k]
        x, z, r = q * math.cos(a), q * math.sin(a), h * 0.48
        P.append(P_("uni", "efe4cf", boudin((x, -0.2, z), (x, h, z), 0.13 * h + 0.03, 0.09 * h + 0.03), (x - 0.4, -0.3, z - 0.4), (x + 0.4, h + 0.2, z + 0.4), 0.06, 160))
        ch = lambda p, x=x, z=z, h=h, r=r: smax(oeuf((x, h, z), (r, r * 0.72, r))(p), h - 0.04 - p[:, 1], 0.06)
        P.append(P_("verre", c, ch, (x - r - 0.1, h - 0.2, z - r - 0.1), (x + r + 0.1, h + r, z + r + 0.1), 0.06, 360))
        v, n, t = maille(lambda p, x=x, z=z, h=h, ch=ch: np.minimum(ch(p), boudin((x, -0.2, z), (x, h, z), 0.13 * h + 0.03, 0.09 * h + 0.03)(p)), (x - r - 0.1, -0.3, z - r - 0.1), (x + r + 0.1, h + r, z + r + 0.1), 0.09, 200)
        S.append((v * e, n, t))
    return [k.place((0, 0, 0), e=e) for k in P], S


def mine():
    W = Pays("mine", D, sol_y, lambda x, z: (9 + 0 * x,) * 3)
    creuser(W)
    ob, H = W.ob, W.H
    pose = lambda mod, f, x, z, a=0, y=None, **k: W.plan.append((mod, f, k, x, z, a, y, {}))
    pose("mine", "fourneau", 0, -55, 0, 4.0)
    for (z, y) in ((36, 0), (24.5, 0), (-17, 0.05), (-29, 3.9)):
        pose("mine", "etai", 0, z, 0, H(0, z) - 0.1)
    for (x, z) in ((-23.5, 7), (-31.5, 8), (23.5, 6), (32, 6)):
        pose("mine", "etai", x, z, 90, H(x, z) - 0.1)
    # les rails : de l'entrée jusqu'au gouffre, puis de l'autre côté jusqu'à la forge (le pont est tombé)
    serre = lambda L: [tuple(np.array(a) + (np.array(b) - np.array(a)) * i / 3) for a, b in zip(L[:-1], L[1:]) for i in range(3)] + [L[-1]]      # (des points plus serrés : les rails suivent les bosses du sol)
    for voie in (((4, 56), (2.5, 48), (0.8, 40), (0, 32), (0, 24), (0, 16.6)), ((0, -7.2), (0, -14), (0, -19), (0, -24), (0, -30), (0, -38), (-3, -44))):
        pose("mine", "rails", 0, 0, 0, 0.0, pts=tuple((round(float(x), 2), round(H(x, z), 2), round(float(z), 2)) for (x, z) in serre(voie)))
    pose("mine", "wagonnet", 3.6, 53.5, 12, None)
    pose("mine", "wagonnet", 0, -32, 0, None, plein="f2c060")
    # les cristaux
    g = np.random.default_rng(6)
    Cs = ("8fd6f0", "9fe0c8", "f2d080", "7fb0f0")
    n = 0
    for (x, z, h, k) in ((-12, 58, 2.6, 0), (12.5, 55, 2.0, 1), (-10, 42, 1.6, 2), (-20, 14, 3.4, 0), (20, -3, 3.0, 3), (17.5, 15, 2.2, 1), (-17, -8, 2.4, 3), (14, -40, 2.8, 2), (-13.5, -36, 2.4, 2), (15.5, -54, 3.2, 2),
                         (-56, 2, 3.4, 0), (-54, 17, 2.8, 1), (-37, 18, 2.0, 3), (-47, -3.6, 2.4, 0), (52, 12, 3.0, 3), (51.5, -1, 2.2, 0), (37, 13.4, 1.8, 1), (-42, -50, 2.4, 2), (-40, -41, 1.8, 0)):
        pose("pays", "cristal", x, z, g.uniform(0, 360), H(x, z) - 0.1, h=h, c=Cs[k], graine=n % 4)
        if n % 2 == 0:
            ob("lumiere", x * 0.93, z, 2.2, couleur=Cs[k], portee=12.0, force=6.0)
        n += 1
    # les lampes : celles de l'entrée brûlent encore ; les autres attendent un peu de jaune (scripts/objets_gardiens.gd), ou la forge
    for k, (x, z) in enumerate(((5.6, 60), (-5.6, 60), (2.8, 38), (-2.8, 22), (15.5, 9.5), (-16.5, 9.0), (-26, 5.4), (26, 4.2), (2.6, -16), (-2.8, -30), (-33.5, 16.0), (39.0, 13.0), (4.8, -43.5), (-28.0, -43.4))):
        ob("lampe_mine", x, z, id=k, allumee=k < 2)
    # les stalactites (la hauteur de la voûte est cherchée dans le champ), les stalagmites, les champignons
    def voute(x, z):
        y = np.arange(9.0, 41.0, 0.25)
        d = caverne(np.stack([np.full_like(y, x), y, np.full_like(y, z)], 1))
        k = np.argmax(d < 0)
        return float(y[k]) if (d < 0).any() else None
    gr = 0
    for (cx, y0, cz, rx, h, rz), t in zip(SALLES, TEINTES):
        for k in range(9 if rx > 15 else 5):
            a, q = g.uniform(0, 6.283), g.uniform(0.15, 0.78)
            x, z = cx + rx * q * math.cos(a), cz + rz * q * math.sin(a)
            y = voute(x, z)
            if y is None or math.hypot(x - 45.5, z - 7.5) < 5 or math.hypot(x - 51.2, z - 10) < 5 or math.hypot(x, z + 55) < 6:
                continue
            gr += 1
            pose("mine", "stalactites", x, z, gr * 40, y + 0.2, n=4 + gr % 3, h=2.4 + 0.6 * (gr % 4), c="%02x%02x%02x" % tuple(int(min(255, i * 1.04)) for i in t), graine=gr % 5)
    for k, (x, z, h) in enumerate(((-14.5, 57, 3.4), (12.5, 60, 2.4), (-15.5, 45, 2.0), (22, 14.5, 3.8), (-21, 17.5, 3.0), (18, -10.5, 3.2), (-19.5, -3, 2.2), (17.5, -38, 3.0), (-16.5, -57, 3.6), (18.5, -50, 2.6), (-57, 13, 3.0), (-36.5, 0, 2.2), (53, 5, 2.8), (-43.5, -44, 2.2))):
        i = int(np.argmin([math.hypot(x - s[0], z - s[2]) for s in SALLES]))
        pose("mine", "stalagmite", x, z, k * 50, H(x, z) - 0.1, h=h, r=0.55 + h * 0.13, c="%02x%02x%02x" % TEINTES[i], graine=k % 4)
    for k, (x, z, c, e) in enumerate(((-9, 60, "6fe0d0", 1.3), (9.5, 51, "f0a8e0", 1.0), (-13, 47.5, "6fe0d0", 1.6), (-22, 3.5, "8fe88f", 1.5), (21.5, 1.5, "f0a8e0", 1.7), (-12, 17.5, "6fe0d0", 1.2), (13, -11, "8fe88f", 1.4), (-52, 0.5, "f0a8e0", 1.8), (-38, 14.5, "8fe88f", 1.3),
                                      (36, 1, "6fe0d0", 1.3), (50, 13.5, "f0a8e0", 1.5), (-15, -41, "ffd080", 1.4), (13, -60, "ffd080", 1.6), (-33.5, -51, "6fe0d0", 1.2))):
        pose("mine", "champignons", x, z, k * 70, H(x, z) - 0.05, c=c, graine=k % 3, e=e)
        ob("lumiere", x, z, 1.6 * e, couleur=c, portee=7.0 + 2 * e, force=5.0)
    # le pilier du gouffre
    pose("pays", "aiguille", FOSSE[0], FOSSE[1], 0, -16.0, h=17.6, r=2.0, c="a8b4d4", mousse="d6ac7a", graine=3)
    # les soufflets : sur la grande dalle à treille, sur l'île du lac, sur la colonne du puits
    pose("vallee", "roche_lierre", -14.5, -10.5, 40, 0.0, l=6.0, h=9.0, prof=5.0, c="a8b4d4", fond=2.0, graine=4)
    s, c = math.sin(math.radians(40)), math.cos(math.radians(40))
    ob("lierre", -14.5 + 0.05 * s, -10.5 + 0.05 * c, y=0.0, id=0, l=4.4, h=9.0, angle=40)
    ob("soufflet", -14.5 - 2.2 * s, -10.5 - 2.2 * c, y=9.0, id=0, angle=40)
    pose("pays", "aiguille", LAC[0], LAC[1], 0, -7.0, h=8.4, r=2.4, c="a8b4d4", mousse="d6ac7a", graine=1)
    ob("soufflet", LAC[0], LAC[1], y=1.4, id=1, angle=90)
    pose("pays", "aiguille", 40.0, 0.4, 0, H(40, 0.4) - 0.2, h=8.4, r=1.8, c="a8b4d4", mousse="d6ac7a", graine=2)
    ob("soufflet", 40.0, 0.4, y=H(40, 0.4) + 8.2, id=2, angle=0)
    W.chemins["pilier"] = [[40.0, H(40, 0.4) + 8.2, 0.4]]
    # sans le vert : un chemin de cristaux, plus long, jusqu'aux deux soufflets perchés
    C1 = [(-8.6, -12.6, 1.6), (-4.6, -12.9, 3.2), (-3.8, -8.9, 4.8), (-6.9, -5.9, 6.4), (-10.7, -8.5, 7.7)]
    C2 = [(36.0, 4.5, 1.6), (40.2, 5.8, 3.2), (44.4, 2.9, 4.8), (44.2, -2.0, 6.4)]
    for k, (x, z, y) in enumerate(C1 + C2):
        pose("pays", "aiguille", x, z, 47 * k, H(x, z) - 0.3, h=round(y - H(x, z) + 0.3, 2), r=1.0, c=("8fc4e8", "9fd8d0", "a9b8ec")[k % 3], mousse="dff4fa", graine=k % 4)
    W.chemins["cristaux"] = [[x, y, z] for (x, z, y) in C1] + [[-15.0, 9.0, -11.1]]
    W.chemins["colonne"] = [[x, y, z] for (x, z, y) in C2] + [[40.0, round(H(40, 0.4) + 8.2, 2), 0.4]]
    # la sortie à pied, vers le Grand Pays : le jour au bout du tunnel
    pose("mine", "etai", 0, 63.2, 0, H(0, 63.2) - 0.1)
    ob("panorama", 0, 67.0, y=1.9, l=8.0, h=5.6, image="panorama_montagne", angle=180, plein=True)
    ob("passage", 0, 65.6, l=2.8, angle=180, vers="grandpays")
    ob("lumiere", 0, 64.0, 2.6, couleur="fff0c8", portee=13.0, force=9.0)
    # la forge
    ob("pigment", 0, -46.5, 1.5, couleur="rouge", condition="soufflets", sauf="pigment:rouge")
    ob("foyer", 0, -55 + 4.60, y=4.0)                            # la gueule du four : noire et froide, puis pleine de feu
    # le puits d'air chaud
    ob("brasero", 45.5, 7.5, id=0, haut=30.0, r=2.6)
    pose("mine", "corniche", 51.2, 10.0, 0, 25.5, r=3.4)
    ob("trouvaille", -9.0, -62.0, 1.1, quete="basile", id=5)
    ob("eclat", LAC[0] + 5.5, LAC[1] + 2.0, y=-5.0, id=0, nom="Le lac de cristal")
    ob("eclat", FOSSE[0], FOSSE[1], y=1.6 + 1.4, id=1, nom="Au milieu du gouffre")
    ob("eclat", 0, 47, 1.5, id=2, nom="Les perles", condition="perles")
    ob("eclat", 50.6, 9.8, y=25.5 + 1.4, id=3, nom="Le puits d'air chaud")
    ob("eclat", -38, -46, 1.5, id=4, nom="La galerie murée")
    ob("duel", 0.0, -45.6, y=H(0, -45.6), forge=True)            # Fusain, assis devant la forge froide, une fois les trois soufflets en marche
    ob("duel", 4.5, 19.0, y=H(4.5, 19.0))                        # et au bord du gouffre, ensuite, pour rejouer
    ob("eclat", 0, -55, y=4 + 10.6 + 1.3, id=5, nom="Le chapeau du fourneau")
    ob("papier", -24.5, -46, 0.0, id=0, l=6.4, h=5.4, angle=90)
    # avec le violet, on revient : la réserve, derrière les barreaux
    ob("grille", 17.6, 50, y=H(17.6, 50) - 0.1, id=0, l=6.2, h=5.4, angle=90)
    pose("pays", "aiguille", 32.0, 50.0, 0, H(32, 50) - 0.2, h=5.2, r=1.5, c="c2b0e2", mousse="d6ac7a", graine=1)
    ob("ombre", 27.6, 46.6, y=1.6, r=1.3)
    ob("ombre", 28.0, 51.4, y=3.3, r=1.3)
    ob("eclat", 32.0, 50.0, y=H(32, 50) + 5.0 + 1.35, id=6, nom="La réserve aux barreaux")
    W.chemins["reserve"] = [[27.6, 1.6, 46.6], [28.0, 3.3, 51.4], [32.0, H(32, 50) + 5.0, 50.0]]
    for (x, z, h) in ((25.5, 55.0, 2.6), (34.5, 45.5, 3.2), (30.0, 43.8, 2.0), (34.8, 54.6, 2.2)):
        pose("pays", "cristal", x, z, x * 40, H(x, z) - 0.1, h=h, c="b48cf0", graine=int(x) % 4)
    ob("lumiere", 30, 48, 4.0, couleur="c9a0ff", portee=15.0, force=8.0)
    W.rond(29.0, 50.0, 4.2, 7)
    # les anneaux de cuivre : on tourne au-dessus du gouffre jusqu'à une corniche, tout en haut de la paroi (scripts/compas.gd)
    A = [(-7.0, 5.0, 10.5), (0.5, 6.2, 12.0), (7.5, 7.4, 9.5), (10.5, 8.6, 2.5), (7.5, 9.9, -4.5), (0.0, 11.2, -7.5), (-7.6, 12.6, -5.2), (-12.8, 13.4, 0.6)]
    for k, (x, y, z) in enumerate(A):
        ob("anneau", x, z, y=y, support="chaine", haut=round(23 * math.sqrt(1 - (x / 24) ** 2 - ((z - 4) / 21) ** 2) - y - 0.6, 2), suite=k)
    pose("pays", "rocher_plat", -19.2, 4.6, 30, 11.0, r=3.1, h=2.4, graine=1)
    ob("etoile_tombee", -19.0, 4.6, y=11.0 + 1.5, id="mine")
    W.chemins["anneaux"] = [[-13.5, 0.2, 11.5]] + [list(p) for p in A] + [[-19.2, 11.0, 4.6]]
    # les nacelles du gouffre : une devant, une derrière
    ob("nacelle", -7.0, 11.6, y=0.5, vers=[14.0, 0.0, 0.0], duree=9.0, r=1.7, teinte="4f86c8")
    ob("nacelle", 7.0, -1.6, y=0.5, vers=[-14.0, 0.0, 0.0], duree=9.0, r=1.7, teinte="d8924a")
    for (x, z, y) in ((-13.5, 50, 1.0), (13.8, 47, 1.0), (22.0, 12.0, 1.0), (LAC[0] - 7.0, LAC[1] - 3.0, -4.6), (-51, 20.5, 1.0), (40.5, 15.4, 1.0), (8.0, -61, 5.0), (15.5, -45, 5.0)):
        ob("perle", x, z, y=max(y, H(x, z) + 0.9) if y > 0 else y)
    # une mine de crayon : des taches vertes, et des taille-crayons. Une orange et une violette, venues du dehors
    for (x, z, e) in ((8, 44, "vert"), (18, 1, "vert"), (9, -40, "vert"), (46, 14, "vert"), (-19, 4, "orange"), (-6, 46, "violet")):
        ob("tache", x, z, 0.2, encre=e)
    for (x, z) in ((-8, -50), (0, 28)):
        ob("taillecrayon", x, z, 0.1)
    ob("gomme", 0, -24, 1.0, si="blanc_bourg")
    for (pts, nb) in (([(0, 58), (0, 46), (0, 34), (0, 22)], 8), ([(16, 12), (20, 4), (16, -6)], 4), ([(0, -12), (0, -24), (0, -38)], 6), ([(-22, 7), (-33, 8)], 3), ([(22, 6), (34, 6)], 3), ([(-8, -46), (-16, -46)], 3)):
        W.file(pts, nb)
    W.rond(LAC[0], LAC[1], 6.0, 6, y=-3.0)
    W.rond(0, -45.8, 3.4, 6, 0.6)
    for k in range(5):
        ob("goutte", 45.5, 7.5, y=5.0 + 4.2 * k)
    for (x, z) in ((10, 57), (11.2, 58), (-11.4, 45.6), (17, -36)):
        ob("caisse", x, z)
    for (x, z, t) in ((-14.5, 53, 1.3), (14, 41, 1.1), (21, 8.5, 1.2), (-18, 0.5, 1.0), (17.5, -47, 1.4), (-32, 15.5, 1.2), (35.6, 11, 1.0)):
        ob("decor", x, z, -0.05, nom="rocher", taille=t, solide=0.6, nue=1)
    for (x, z, a) in ((7.4, 57.6, 262), (8.6, -34.0, 235)):
        W.plan.append(("bourg", "banc", {}, x, z, a, None, {}))
    W.batir()
    W.ecrire(dict(titre="La Mine de Cristal", arrivee=[0, H(0, 61) + 0.4, 60.0], rayon=150, rayon_eclat=24, musique="mine", ambiance="mine", fond=-13, ambiance_eau=True, arrivees=dict(grandpays=[0, H(0, 60) + 0.4, 60.5, 180]), eaux=[[-60, -6, -32, 22, -0.55]]))




if __name__ == "__main__":
    mine()
