#!/usr/bin/env python3
"""
Les Îles du Ciel, un tableau caché (derrière le dernier îlot du jardin). Un archipel dans les nuages :
la rive, un grand saut, des nuages qu'on appelle d'un bouton et qui ne restent pas, des nuages qui se promènent, un puits d'air,
le sommet et son cadeau (l'avion de papier) ; et tout en bas, une île où seul l'avion peut aller (ou, bien plus tard, le vol plané).

    python3 outils/iles.py   # puis : godot --headless --path jeu -s outils/lods.gd
"""
import json
import math
import os
import zlib

import numpy as np

import perles

import bourg as BG
from bati import maille, smax
from bourg import SORTIE, Niveau, P_, banc, tonneau
from fete import montgolfiere
from jardin import helice
from pays import ilot, rocher_plat
from sculpture import boudin, boule, chemin, oeuf, rot, unir

#        x, z, y, rayon
A = (0.0, 0.0, 0.0, 5.6)              # la rive
B = (1.5, -12.0, 0.8, 3.0)
C = (-1.0, -26.0, 1.4, 3.5)           # le bouton
D = (22.0, -40.0, 6.0, 4.0)           # la girouette
F = (2.0, -56.0, 12.4, 3.2)           # le puits d'air
E = (-6.9, -57.0, 20.5, 4.7)          # le sommet
G = (-42.0, -30.0, 6.4, 4.2)          # tout en bas, tout au loin
ILES = (A, B, C, D, F, E, G)


def cerf_volant(c1, c2, l=7.0):
    """Un cerf-volant et sa ficelle, plantée en (0, 0, 0)."""
    p = np.array([l * 0.55, l, 0.0])
    R = rot(18, 25, -24)
    loc = lambda q: (q - p) @ R
    demi = lambda s: lambda q: smax(np.abs(loc(q)[:, 0]) / 0.95 + np.abs(loc(q)[:, 1] - 0.2 * np.sign(loc(q)[:, 1])) / 1.35 - 1.0, np.maximum(np.abs(loc(q)[:, 2]) - 0.05, -s * loc(q)[:, 0]), 0.03) * 0.7
    e = (1.9, 1.9, 1.9)
    lo, hi = tuple(p - e), tuple(p + e)
    queue = chemin([tuple(p + R @ np.array(k)) for k in ((0, -1.3, 0), (0.35, -1.9, 0.1), (-0.25, -2.6, 0.0), (0.3, -3.3, 0.1), (0.0, -3.9, 0))], [0.045] * 5)
    noeuds = unir(*[oeuf(tuple(p + R @ np.array(k)), (0.22, 0.10, 0.10)) for k in ((0.35, -1.9, 0.1), (-0.25, -2.6, 0.0), (0.3, -3.3, 0.1))])
    fil = chemin([(0, -0.1, 0), (l * 0.18, l * 0.45, 0), tuple(p)], [0.035] * 3)
    q0, q1 = tuple(p + R @ np.array((0, -2.6, 0)) - 1.9), tuple(p + R @ np.array((0, -2.6, 0)) + 1.9)
    return [P_("uni", c1, demi(1), lo, hi, 0.06, 400), P_("uni", c2, demi(-1), lo, hi, 0.06, 400), P_("uni", "f7ecd6", queue, q0, q1, 0.05, 260), P_("uni", c1, noeuds, q0, q1, 0.05, 260),
            P_("uni", "fff8e8", fil, (-0.4, -0.3, -0.4), (l * 0.55 + 0.3, l + 0.3, 0.4), 0.08, 300)], []


def nuage(n, e, graine):
    """Un gros nuage du décor : on ne marche pas dessus, on passe à côté."""
    g = np.random.default_rng(graine)
    f = unir(*[oeuf((float(g.uniform(-e, e)), float(g.uniform(-0.12, 0.25) * e), float(g.uniform(-0.45, 0.45) * e)), (float(r), float(r * 0.62), float(r * 0.85))) for r in g.uniform(0.34, 0.62, n) * e])
    return [P_("uni", "fffdf8", f, (-1.8 * e, -0.9 * e, -1.3 * e), (1.8 * e, 0.9 * e, 1.3 * e), 0.11 * e, 1400)], []


def mat(h=6.5):
    f = unir(boudin((0, -0.3, 0), (0, h, 0), 0.20), boudin((0, h, -0.5), (0, h, 0.35), 0.13), oeuf((0, 0.1, 0), (0.55, 0.35, 0.55)))
    return [P_("bois", "8a5a38", f, (-0.8, -0.5, -0.9), (0.8, h + 0.4, 0.8), 0.08, 700)], [maille(f, (-0.8, -0.5, -0.9), (0.8, h + 0.4, 0.8), 0.16, 260)]


def hauteur(x, z):
    y = np.full(np.shape(x), -99.0)
    for (a, b, h, r) in ILES:
        y = np.where(np.hypot(x - a, z - b) < r, h, y)
    return y


def iles():
    N = Niveau()
    for i, (x, z, y, r) in enumerate(ILES):
        N.bati("ile%d" % i, *ilot(r, i), (x, y, z), 50 * i)
    N.bati("mat", *mat(), (D[0] + 1.8, D[2], D[1] - 2.0), 0)
    N.bati("helice", *helice(), (D[0] + 1.8, D[2] + 6.5, D[1] - 1.35), 0, mobile=dict(type="tour", vit=1.7, axe="z"))
    N.bati("banc", *banc(), (-3.2, 0.0, -1.0), 70)
    N.bati("tonneau", *tonneau(), (3.6, 0.0, 1.9), 30)
    for (x, y, z, c1, c2, l, a) in ((-3.6, 0, -3.2, "e8566c", "f7ecd6", 7.5, 60), (B[0] + 1.9, B[2], B[1] + 0.6, "4f9fe0", "f7ecd6", 6.0, -30), (C[0] - 2.4, C[2], C[1] + 0.8, "f2b63c", "e8764a", 7.0, 150),
                                    (F[0] + 2.2, F[2], F[1] - 1.0, "8f6fd0", "f7ecd6", 6.0, -10), (E[0] - 1.4, E[2], E[1] - 3.4, "6cb04a", "f2d24a", 8.0, 200), (G[0] - 2.6, G[2], G[1] + 1.6, "e8566c", "f2b63c", 7.0, 170)):
        N.bati("cerf", *cerf_volant(c1, c2, l), (x, y, z), a)
    for k, (x, y, z, n, e, a) in enumerate(((-19, -6, -14, 7, 5.0, 20), (16, -8, -17, 6, 4.2, -30), (38, 0, -52, 8, 6.0, 60), (-20, 9, -74, 8, 6.5, 10), (14, 16, -74, 6, 4.5, 80), (-58, -4, -44, 8, 6.0, 35), (-30, -9, 6, 7, 5.5, 0), (24, -10, 12, 7, 5.5, 45), (-24, 1, -46, 6, 3.6, 70))):
        N.bati("nuage", *nuage(n, e, k + 3), (x, y, z), a)
    for (x, y, z, c1, c2) in ((-32, 9, -66, "e8566c", "f7ecd6"), (44, 12, -22, "4f86c8", "f2d24a"), (-52, 14, 2, "f2b63c", "e8764a")):
        N.bati("ballon", montgolfiere(c1, c2)[0], [], (x, y, z), 30)

    O = []

    def ob(genre, x, y, z, **k):
        O.append(dict(genre=genre, pos=[round(float(x), 3), round(float(y), 3), round(float(z), 3)], **k))
    ob("sortie", 0, 0, 4.3, vers="jardin")
    # du bouton à la girouette : cinq nuages, le temps d'y courir
    dx, dz = D[0] - C[0], D[1] - C[1]
    n = math.hypot(dx, dz)
    ux, uz = dx / n, dz / n
    appel = []
    for k, (s, w) in enumerate(((6.2, 0.7), (10.4, -1.0), (14.5, 0.9), (18.6, -0.8), (22.0, 0.3))):
        q = (C[0] + ux * s - uz * w, C[2] + (D[2] - C[2]) * (s - 2.0) / (n - 5.0), C[1] + uz * s + ux * w)
        appel.append([round(c, 3) for c in q])
        ob("nuage", *q, r=1.55, appel="iles", toujours="eclat:iles:0", **(dict(vue=[8.0, 11.0, -14.0, 11.0, 3.0, -34.0], dit="Les nuages ne s'en vont plus : le chemin du sommet reste ouvert") if k == 0 else {}))
    ob("appel", C[0], C[2], C[1], cle="iles", duree=10.0)
    # de la girouette au puits d'air : deux nuages qui se promènent et se croisent
    dx, dz = F[0] - D[0], F[1] - D[1]
    n = math.hypot(dx, dz)
    ux, uz = dx / n, dz / n
    promene = []
    for (s0, s1, y0, y1, ph) in ((6.0, 11.4, 6.3, 8.7, 0.0), (15.0, 20.4, 9.2, 11.8, 0.5)):
        ob("nuage", D[0] + ux * s0, y0, D[1] + uz * s0, r=1.65, vers=[round(ux * (s1 - s0), 3), round(y1 - y0, 3), round(uz * (s1 - s0), 3)], duree=8.0, phase=ph)
        promene.append([[round(D[0] + ux * s, 3), y, round(D[1] + uz * s, 3)] for (s, y) in ((s0, y0), (s1, y1))])
    ob("geyser", F[0] - 1.0, F[2], F[1] - 0.6, haut=9.8, r=1.5)
    ob("don", E[0] + 0.4, E[2], E[1] + 1.2, don="avion")
    ob("eclat", E[0] - 2.3, E[2] + 1.35, E[1] - 1.4, id=0, nom="Le sommet des îles")
    # du bord du sommet, les gouttes dessinent le vol
    dx, dz = G[0] - E[0], G[1] - E[1]
    n = math.hypot(dx, dz)
    ux, uz = dx / n, dz / n
    for k in range(7):
        s = E[3] + 3.5 + 4.6 * k
        ob("goutte", E[0] + ux * s, E[2] + 1.2 - (s - E[3]) / 3.05 * 0.9, E[1] + uz * s)
    ob("eclat", G[0], G[2] + 1.35, G[1], id=1, nom="Le dernier pli")
    ob("courant", 0, 0, 0, cle="eclat:iles:1", v=13.0, pts=[[G[0] + 3.4, G[2] + 3.2, G[1] + 2.4], [-28.0, 11.0, -13.0], [-12.0, 8.5, -3.0], [-2.6, 2.6, 0.2]], vue=[-30.0, 15.0, 12.0, -26.0, 7.0, -12.0], dit="Un courant d'air ramène à la première île")
    for (x, z, y) in ((-1.5, -3.5, 0.6), (1.2, -4.2, 0.7), (0.9, -8.0, 2.4), (B[0], B[1], B[2] + 0.7), (B[0] - 1.2, B[1] - 1.5, B[2] + 0.7), (0.2, -19.0, 3.4), (D[0] - 1.5, D[1] + 1.0, D[2] + 0.7), (D[0] - 1.5, D[1] - 1.2, D[2] + 0.7), (F[0] + 1.2, F[1] + 1.2, F[2] + 0.7), (G[0] + 1.8, G[1] + 0.8, G[2] + 0.7), (G[0] - 0.6, G[1] + 2.2, G[2] + 0.7)):
        ob("goutte", x, y, z)
    for q in appel[::2]:
        ob("goutte", q[0], q[1] + 0.8, q[2])
    for k in range(3):
        ob("goutte", F[0] - 1.0, F[2] + 2.5 + 2.4 * k, F[1] - 0.6)
    ob("tache", D[0] - 0.5, D[2] + 0.1, D[1] + 0.5)
    sans = [(0, 4.3, 1.8), (-3.2, -1.0, 1.0), (3.6, 1.9, 0.7), (C[0], C[1], 2.2), (F[0] - 1.0, F[1] - 0.6, 1.4), (E[0] + 0.4, E[1] + 1.2, 1.1)]
    for (x, z, y, t) in ((3.4, -2.6, 0, 0.9), (D[0] + 1.6, D[1] + 1.9, D[2], 0.8), (G[0] + 0.2, G[1] - 2.6, G[2], 0.95), (E[0] + 2.6, E[1] - 2.0, E[2], 0.8)):
        ob("arbre", x, y - 0.12, z, taille=t)
        sans.append((x, z, 0.7))
    for (x, z, y, t) in ((-3.9, 2.2, 0, 1.0), (B[0] + 1.6, B[1] - 1.4, B[2], 0.7), (F[0] + 1.9, F[1] + 0.2, F[2], 0.7), (G[0] - 2.4, G[1] - 0.8, G[2], 0.9)):
        ob("decor", x, y - 0.05, z, nom="buisson", taille=t)
    dans = lambda x, z: np.min([np.hypot(x - a, z - b) - r for (a, b, h, r) in ILES], axis=0) < -0.45
    plein = lambda x, z: (np.full(np.shape(x), 9.0),) * 3
    infos = dict(titre="Les Îles du Ciel", arrivee=[0.0, 0.4, 0.8], angle=180, fond=-24, rayon=190, rayon_eclat=26, musique="iles", retour="jardin", carte=[-52, -66, 34, 20], maillages=[], eaux=[], objets=O, eclats=2,
                 chemins=dict(appel=appel, promene=[p for q in promene for p in q], iles=[[x, y, z] for (x, z, y, r) in ILES]))
    infos["herbes"] = BG.herbes(N, sans, hauteur, plein, dans, 62, 60000)
    infos |= dict(batis=N.batis, taille=N.n)
    open(os.path.join(SORTIE, "iles.bin"), "wb").write(zlib.compress(b"".join(N.octets), 9))
    perles.semer("iles", infos["objets"])
    json.dump(infos, open(os.path.join(SORTIE, "iles.json"), "w"), ensure_ascii=False)
    print("iles : %d bâtis, %dk triangles, %d objets, %.1f Mo" % (len(N.batis), sum(s["nt"] for b in N.batis for s in b["surfaces"]) // 1000, len(O), N.n / 1e6))


if __name__ == "__main__":
    iles()
