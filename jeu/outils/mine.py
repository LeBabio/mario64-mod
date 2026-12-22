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
SALLES = [(0, 0, 50, 17, 14, 16), (0, 0, 4, 24, 23, 21), (0, 4, -46, 21, 22, 19), (-45, 0, 8, 15, 15, 15), (44, 0, 6, 12, 38, 12), (-37, 4, -46, 9, 8, 9)]
TUNNELS = [((0, 1.4, 38), (0, 1.4, 22), 3.3), ((0, 1.4, -14), (0, 5.4, -31), 3.4), ((-21, 1.4, 7), (-34, 1.4, 8), 3.0), ((21, 1.4, 6), (35, 1.4, 6), 3.0), ((-18, 5.4, -46), (-31, 5.4, -46), 2.6)]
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
    mur = V(118, 140, 186) * (1 - g) + V(150, 172, 206) * g
    sol = V(214, 172, 122)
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
    feu = P_("verre", "ff9a3c", lambda p: np.maximum(gueule(p) + 0.05, p[:, 2] - 4.0), (-2, 0.5, 2.4), (2, 4.2, 4.2), 0.12, 400)
    ench = boite((3.6, 0.55, 5.9), (0.35, 0.55, 0.35), 0.06)
    encl = fondre(0.1, boite((3.6, 1.25, 5.9), (0.75, 0.2, 0.32), 0.08), boudin((4.3, 1.28, 5.9), (4.9, 1.34, 5.9), 0.17, 0.04))
    E = solide("uni", "5a6a86", encl, (2.6, 0.8, 5.4), (5.1, 1.7, 6.5), 0.06, 500, 0.12)
    return [A[0], P_("uni", "5a6a86", cer, (-5.4, 0.6, -5.4), (5.4, 10.9, 5.4), 0.10, 4200), feu, P_("bois", "8a5a36", ench, (3, -0.1, 5.4), (4.2, 1.2, 6.4), 0.07, 260), E[0]], [A[1], E[1]]


def etai(l=5.2, h=4.0):
    """Des étais de mineur."""
    f = unir(boudin((-l / 2, -0.4, 0), (-l / 2 + 0.25, h, 0), 0.24), boudin((l / 2, -0.4, 0), (l / 2 - 0.25, h, 0), 0.24), boudin((-l / 2 - 0.5, h + 0.12, 0), (l / 2 + 0.5, h + 0.12, 0), 0.26),
             boudin((-l / 2 + 0.2, h - 1.1, 0), (-l / 2 + 1.2, h, 0), 0.13), boudin((l / 2 - 0.2, h - 1.1, 0), (l / 2 - 1.2, h, 0), 0.13))
    A = solide("bois", "b07a45", f, (-l / 2 - 0.9, -0.6, -0.5), (l / 2 + 0.9, h + 0.6, 0.5), 0.09, 900)
    return [A[0]], [A[1]]


def wagonnet(plein="8fd6f0"):
    cuve = lambda p: np.maximum(boite((0, 0.95, 0), (0.75 + 0.0, 0.5, 1.05), 0.12)(p * V(1, 1, 1)), -boite((0, 1.25, 0), (0.62, 0.5, 0.92), 0.08)(p))
    roues = unir(*[boudin((s * 0.62, 0.28, z), (s * 0.74, 0.28, z), 0.27) for s in (-1, 1) for z in (-0.6, 0.6)])
    from pays import cristal
    C = [k.place((0.0, 0.95, 0.1), e=0.7) for k in cristal(1.5, plein, 3, 6)[0]]
    return [P_("bois", "9a5f3c", cuve, (-1, 0.3, -1.3), (1, 1.6, 1.3), 0.06, 700), P_("uni", "5a6a86", roues, (-1, 0, -1), (1, 0.7, 1), 0.06, 400)] + C, [maille(boite((0, 0.8, 0), (0.75, 0.75, 1.05), 0.1), (-1, -0.1, -1.3), (1, 1.7, 1.3), 0.15, 140)]


def rails(pts):
    pts = [V(*p) for p in pts]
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
    pose("mine", "rails", 0, 0, 0, 0.0, pts=tuple((x, round(H(x, z), 2), z) for (x, z) in ((4, 56), (2.5, 48), (0.8, 40), (0, 32), (0, 24), (0, 16.6))))
    pose("mine", "rails", 0, 0, 0, 0.0, pts=tuple((x, round(H(x, z), 2), z) for (x, z) in ((0, -7.2), (0, -14), (0, -19), (0, -24), (0, -30), (0, -38), (-3, -44))))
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
            ob("lumiere", x * 0.93, z, 2.2, couleur=Cs[k], portee=11.0, force=1.5)
        n += 1
    for (x, z) in ((2.8, 38), (-2.8, 22), (2.6, -16), (-2.8, -30), (-26, 5.4), (26, 4.2), (5.6, 60), (-5.6, 60)):
        ob("decor", x, z, nom="lanterne", taille=0.8, solide=0.2)
        ob("lumiere", x, z, 2.6, couleur="ffd08a", portee=9.0, force=1.3)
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
    # la forge
    ob("pigment", 0, -46.5, 1.5, couleur="rouge", condition="soufflets", sauf="pigment:rouge")
    ob("lumiere", 0, -49.5, 3.0, couleur="ff9a4a", portee=17.0, force=2.4, condition="soufflets")
    # le puits d'air chaud
    ob("brasero", 45.5, 7.5, id=0, haut=30.0, r=2.6)
    pose("mine", "corniche", 51.2, 10.0, 0, 25.5, r=3.4)
    ob("eclat", LAC[0] + 5.5, LAC[1] + 2.0, y=-5.0, id=0, nom="Le lac de cristal")
    ob("eclat", FOSSE[0], FOSSE[1], y=1.6 + 1.4, id=1, nom="Au milieu du gouffre")
    ob("eclat", 0, 47, 1.5, id=2, nom="Les huit gouttes vermillon", condition="vermillon")
    ob("eclat", 50.6, 9.8, y=25.5 + 1.4, id=3, nom="Le puits d'air chaud")
    ob("eclat", -38, -46, 1.5, id=4, nom="La galerie murée")
    ob("eclat", 0, -55, y=4 + 10.6 + 1.3, id=5, nom="Le chapeau du fourneau")
    ob("papier", -24.5, -46, 0.0, id=0, l=6.4, h=5.4, angle=90)
    # les nacelles du gouffre : une devant, une derrière
    ob("nacelle", -7.0, 11.6, y=0.5, vers=[14.0, 0.0, 0.0], duree=9.0, r=1.7, teinte="4f86c8")
    ob("nacelle", 7.0, -1.6, y=0.5, vers=[-14.0, 0.0, 0.0], duree=9.0, r=1.7, teinte="d8924a")
    for (x, z, y) in ((-13.5, 50, 1.0), (13.8, 47, 1.0), (22.0, 12.0, 1.0), (LAC[0] - 7.0, LAC[1] - 3.0, -4.6), (-51, 20.5, 1.0), (40.5, 15.4, 1.0), (8.0, -61, 5.0), (15.5, -45, 5.0)):
        ob("vermillon", x, z, y=max(y, H(x, z) + 0.9) if y > 0 else y)
    for (x, z) in ((-6, 46), (8, 44), (18, 1), (-19, 4), (9, -40), (-8, -50), (46, 14)):
        ob("tache", x, z, 0.2)
    ob("gomme", 0, 28, 1.0)
    ob("gomme", 0, -24, 1.0)
    for (pts, nb) in (([(0, 58), (0, 46), (0, 34), (0, 22)], 8), ([(16, 12), (20, 4), (16, -6)], 4), ([(0, -12), (0, -24), (0, -38)], 6), ([(-22, 7), (-33, 8)], 3), ([(22, 6), (34, 6)], 3), ([(-8, -46), (-16, -46)], 3)):
        W.file(pts, nb)
    W.rond(LAC[0], LAC[1], 6.0, 6, y=-3.0)
    W.rond(0, -46.5, 5.0, 6, 0.6)
    for k in range(5):
        ob("goutte", 45.5, 7.5, y=5.0 + 4.2 * k)
    for (x, z) in ((10, 57), (11.2, 58), (-15, 46), (17, -36)):
        ob("caisse", x, z)
    for (x, z, t) in ((-14.5, 53, 1.3), (14, 41, 1.1), (21, 8.5, 1.2), (-18, 0.5, 1.0), (17.5, -47, 1.4), (-32, 15.5, 1.2), (35.6, 11, 1.0)):
        ob("decor", x, z, -0.05, nom="rocher", taille=t, solide=0.6)
    W.batir()
    W.ecrire(dict(titre="La Mine de Cristal", arrivee=[0, H(0, 61) + 0.4, 60.0], rayon=150, rayon_eclat=24, musique="mine", ambiance="mine", fond=-13, ambiance_eau=True, eaux=[[-60, -6, -32, 22, -0.55]]))




if __name__ == "__main__":
    mine()
