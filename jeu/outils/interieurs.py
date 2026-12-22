#!/usr/bin/env python3
"""
L'intérieur de la Galerie (une rotonde sous un dôme) et du clocher (une tour ronde, ses corniches et ses grands engrenages).
Sculptés comme le bourg.

    python3 outils/interieurs.py       # puis : godot --headless --path jeu -s outils/lods.gd
"""
import json
import math
import os
import zlib
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import bati as B
from bati import Piece, arche, maille, plan_rond, ry, smax
from bourg import SORTIE, Niveau, P_, banc, pol
from sculpture import V, anneau, boite, boudin, boule, oeuf, tour, unir

COULEURS = ("f4c12c", "2f7fd0", "5aa83c", "e23a2a", "8a5ac8")


def dalle(tex, c, r0, r1, a0, a1, y=0.0):
    """Un morceau de sol en part de gâteau (angles en degrés, 0 = sud)."""
    n = max(2, int(abs(a1 - a0) / 6) + 1)
    a = np.radians(np.linspace(a0, a1, n))
    v = np.concatenate([np.column_stack([r * np.sin(a), np.full(n, y), r * np.cos(a)]) for r in (r0, r1)])
    t = np.array([q for i in range(n - 1) for q in ([i, i + 1, n + i + 1], [i, n + i + 1, n + i])])
    if np.cross(v[t[-1][1]] - v[t[-1][0]], v[t[-1][2]] - v[t[-1][0]])[1] > 0:
        t = t[:, [0, 2, 1]]
    return Piece(tex, c, v, np.tile(V(0, 1, 0), (2 * n, 1)), t)


def au_mur(P, a, r, y):
    """Des pièces qui regardent vers +z, accrochées au mur rond et tournées vers le milieu."""
    x, z = pol(a, r)
    return [k.place((x, y, z), ry(a + 180)) for k in P]


def sol_dur(r, y=0.0):
    k = dalle("uni", "ffffff", 0.0, r, 0, 360, y)
    return k.v, k.n, k.t


def ecrire(nom, P, S, infos):
    N = Niveau()
    lots = np.array_split(np.arange(len(P)), max(1, len(P) // 40))
    for i, l in enumerate(lots):                             # (par paquets : la caméra n'en dessine qu'une partie)
        N.bati("%s%d" % (nom, i), [P[j] for j in l], S if i == 0 else [], (0, 0, 0), 0)
    infos |= dict(interieur=True, fond=-20, angle=180, maillages=[], herbes=[], eaux=[], eclats=0, batis=N.batis, taille=N.n)
    open(os.path.join(SORTIE, nom + ".bin"), "wb").write(zlib.compress(b"".join(N.octets), 9))
    json.dump(infos, open(os.path.join(SORTIE, nom + ".json"), "w"), ensure_ascii=False)
    print("%s : %d pièces, %dk triangles, %.1f Mo" % (nom, len(P), sum(len(k.t) for k in P) // 1000, N.n / 1e6))


# ------------------------------------------------------------------------------------------------ la Galerie
TABLEAUX = (("vallee", 240), ("vert", 300), ("violet", 60), ("rouge", 120))
R_G = 11.0


OUVRE = dict(vert=("collines", "chapitre1", 8), rouge=("mine", "chapitre2", 14), violet=("coulisses", "chapitre3", 24))


def galerie():
    R = R_G
    salle = lambda p: -tour([(-1, R), (14, R)])(p)
    dome = lambda p: -(np.sqrt(p[:, 0] ** 2 + p[:, 2] ** 2 + ((p[:, 1] - 6.2) * 1.7) ** 2) - (R - 0.25)) * 0.7
    P = [P_("crepi", "7fae9f", salle, (-11.6, 1.0, -11.6), (11.6, 6.3, 11.6), 0.24, 1800),
         P_("bois", "a8683e", salle, (-11.6, -0.3, -11.6), (11.6, 1.05, 11.6), 0.24, 1000),
         P_("crepi", "8fbfe0", dome, (-11.4, 6.2, -11.4), (11.4, 13.2, 11.4), 0.24, 3000)]
    corniches = unir(anneau((0, 6.2, 0), R - 0.10, 0.34), anneau((0, 5.72, 0), R, 0.13))
    P += [P_("uni", "f9efdb", corniches, (-11.7, 5.4, -11.7), (11.7, 6.7, 11.7), 0.13, 5000), P_("uni", "e0a838", anneau((0, 1.08, 0), R, 0.11), (-11.3, 0.8, -11.3), (11.3, 1.3, 11.3), 0.09, 2400)]
    # les nervures du dôme, et la verrière tout en haut
    arc = [V(0, 6.2 + math.sin(t) * (R - 0.3) / 1.7, math.cos(t) * (R - 0.3)) for t in np.linspace(0.0, 1.40, 14)]
    nerv = P_("uni", "f9efdb", unir(*[boudin(a, b, 0.13) for a, b in zip(arc[:-1], arc[1:])]), (-0.3, 5.9, 1.2), (0.3, 13.2, 11.2), 0.09, 500)
    P += [nerv.place((0, 0, 0), ry(30 * i + 15)) for i in range(12)]
    yv = 6.2 + math.sin(1.40) * (R - 0.3) / 1.7
    P += [P_("uni", "e0a838", anneau((0, yv - 0.05, 0), 1.85, 0.20), (-2.2, yv - 0.4, -2.2), (2.2, yv + 0.3, 2.2), 0.08, 900),
          P_("verre", "ffe9a8", tour([(yv - 0.05, 1.85), (yv + 0.05, 1.85)]), (-2, yv - 0.2, -2), (2, yv + 0.2, 2), 0.08, 300)]
    # le sol : une grande palette en mosaïque
    for i in range(24):
        P += [dalle("bois", ("b9794a", "a96a3e")[i % 2], 6.1, R + 0.1, 15 * i, 15 * i + 15), dalle("uni", ("f3e6ca", "d98f62")[i % 2], 5.2, 6.1, 15 * i, 15 * i + 15)]
    for i, c in enumerate(COULEURS):
        a = 72 * i + 180
        P += [dalle("uni", c, 1.5, 4.7, a - 27, a + 27), dalle("uni", "f3e6ca", 1.5, 4.7, a + 27, a + 45)]
    P += [dalle("uni", "f3e6ca", 0, 1.5, 0, 360), dalle("uni", "e0a838", 4.7, 5.2, 0, 360)]
    dur = [maille(lambda p: np.minimum(salle(p), -smax(tour([(-1, R + 0.5), (14, R + 0.5)])(p), p[:, 1] - 12.6, 0.1)), (-11.8, -0.4, -11.8), (11.8, 13, 11.8), 0.4, 1500), sol_dur(R + 0.5)]
    # les cadres
    L, H = 3.6, 3.2
    bord = plan_rond(L / 2 + 0.08, H / 2 + 0.08, 0.22)
    cadre = lambda p: np.hypot(bord(p[:, 0], p[:, 1]), p[:, 2] - 0.06) - 0.17 - 0.045 * np.cos(p[:, 0] * 9) * np.cos(p[:, 1] * 9)
    K = [P_("uni", "e0a838", cadre, (-2.3, -2.1, -0.2), (2.3, 2.1, 0.35), 0.06, 2600), P_("bois", "6b4128", boite((0, 0, -0.2), (1.85, 1.65, 0.16), 0.04), (-2, -1.8, -0.5), (2, 1.8, 0.05), 0.09, 300),
         P_("uni", "e0a838", boite((0, -2.12, 0.02), (0.55, 0.13, 0.05), 0.04), (-0.7, -2.4, -0.1), (0.7, -1.9, 0.2), 0.05, 160),
         P_("uni", "e0a838", unir(boudin((-0.5, 2.05, -0.2), (-0.5, 2.35, 0.55), 0.035), boudin((0.5, 2.05, -0.2), (0.5, 2.35, 0.55), 0.035), boudin((-0.75, 2.35, 0.55), (0.75, 2.35, 0.55), 0.09)), (-1, 1.9, -0.3), (1, 2.6, 0.8), 0.05, 400),
         P_("verre", "ffe08a", boudin((-0.68, 2.29, 0.55), (0.68, 2.29, 0.55), 0.075), (-0.9, 2.1, 0.4), (0.9, 2.4, 0.7), 0.04, 200)]
    O = []
    for (qui, a) in TABLEAUX:
        P += au_mur(K, a, R - 0.28, 2.5)
        x, z = pol(a, R - 0.24)
        o = dict(pos=[round(x, 3), 0.0, round(z, 3)], angle=(a + 180) % 360, l=L, h=H, centre=2.5)
        texte = dict(vert="Sous le voile, ça sent la pomme et l'herbe coupée. C'est le tableau du vert.", rouge="Celui-là est tout chaud. On entend une musique de fête, très loin. C'est le tableau du rouge.",
                     violet="Je n'aime pas trop celui-là. On dirait qu'il nous regarde. Il attend le violet.")
        # un voile s'envole quand le chapitre d'avant est fini et qu'on a assez d'éclats
        if qui == "vallee":
            O.append(dict(genre="toile", vers=qui) | o)
        else:
            c = dict(genre="cadre", couleur=qui, texte=texte[qui]) | o
            if qui in OUVRE:
                vers, etape, n = OUVRE[qui]
                cle = "%s&eclats:%d" % (etape, n)
                O.append(dict(genre="toile", vers=vers, si=cle) | o)
                c |= dict(eclats=n, sauf=cle, attend="Le voile tremble... Il attend qu'on ait fini ailleurs.")
            O.append(c)
    # entre les tableaux : des colonnes, et au nord, le vitrail aux cinq couleurs
    f_col = tour([(-0.1, 0.55), (0.35, 0.52), (0.5, 0.36), (5.0, 0.31), (5.15, 0.46), (5.7, 0.55)])
    col = P_("uni", "f9efdb", f_col, (-0.7, -0.1, -0.7), (0.7, 5.8, 0.7), 0.08, 700)
    dc = maille(f_col, (-0.7, -0.1, -0.7), (0.7, 5.8, 0.7), 0.15, 200)
    for a in (22, 90, 150, 210, 270, 338):
        x, z = pol(a, R - 0.35)
        P.append(col.place((x, 0, z)))
        dur.append((dc[0] + V(x, 0, z), dc[1], dc[2]))
    vit = arche(3.2, 4.3, -0.05, 0.05)
    V5 = []
    for i, c in enumerate(COULEURS):
        def part(p, i=i):
            t = np.degrees(np.arctan2(p[:, 0], p[:, 1] - 0.55))
            d = np.radians(np.abs(t + 72 - 36 * i) - 17.5) * np.hypot(p[:, 0], p[:, 1] - 0.55)
            return np.maximum(vit(p), np.maximum(d, 0.75 - np.hypot(p[:, 0], p[:, 1] - 0.55)))
        V5.append(P_("verre", c, part, (-1.8, -0.1, -0.12), (1.8, 4.5, 0.12), 0.05, 500))
    soleil = lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - 0.55) - 0.68, np.abs(p[:, 2]) - 0.05)
    V5 += [P_("verre", "ffe9a8", soleil, (-0.8, -0.3, -0.12), (0.8, 1.4, 0.12), 0.05, 260), P_("uni", "4a3b4b", arche(3.4, 4.4, -0.2, -0.01), (-1.9, -0.2, -0.3), (1.9, 4.6, 0.05), 0.09, 500),
           P_("uni", "f9efdb", lambda p: np.maximum(arche(3.8, 4.6, -0.3, 0.16)(p), -arche(3.2, 4.3, -1, 1)(p)), (-2.1, -0.2, -0.4), (2.1, 4.9, 0.3), 0.08, 1300)]
    P += au_mur(V5, 180, R - 0.12, 1.05)
    # au milieu : un lustre ; autour : des bancs, des pots, des socles
    lustre = unir(anneau((0, 8.0, 0), 1.7, 0.09), anneau((0, 8.7, 0), 0.9, 0.07), boudin((0, 8.7, 0), (0, yv, 0), 0.05), *[boudin((1.7 * math.cos(a), 8.0, 1.7 * math.sin(a)), (0.9 * math.cos(a), 8.7, 0.9 * math.sin(a)), 0.05) for a in np.arange(5) * 2 * math.pi / 5],
                  *[boudin((0.9 * math.cos(a), 8.7, 0.9 * math.sin(a)), (0, 9.3, 0), 0.045) for a in np.arange(5) * 2 * math.pi / 5])
    P.append(P_("uni", "e0a838", lustre, (-2, 7.7, -2), (2, yv, 2), 0.06, 3000))
    for i in range(10):
        a = math.radians(36 * i)
        P.append(P_("verre", "ffd25a", oeuf((1.7 * math.cos(a), 8.27, 1.7 * math.sin(a)), (0.13, 0.22, 0.13)), (-2, 8.0, -2), (2, 8.6, 2), 0.06, 90))
    Pb, Sb = banc()
    for a in (75, 285, 135, 225):
        x, z = pol(a, 5.65)
        P += [k.place((x, 0, z), ry(a)) for k in Pb]
        dur += [(v @ ry(a).T + V(x, 0, z), n @ ry(a).T, t) for (v, n, t) in Sb]
    f_so = tour([(-0.1, 0.62), (0.12, 0.60), (0.22, 0.44), (0.85, 0.40), (0.95, 0.56), (1.12, 0.56)])
    so, ds = P_("uni", "f3e6ca", f_so, (-0.8, -0.1, -0.8), (0.8, 1.3, 0.8), 0.07, 700), maille(f_so, (-0.8, -0.1, -0.8), (0.8, 1.3, 0.8), 0.15, 160)
    for i, a in enumerate((90, 150, 210, 270)):
        x, z = pol(a, 9.2)
        P.append(so.place((x, 0, z)))
        dur.append((ds[0] + V(x, 0, z), ds[1], ds[2]))
        O.append(dict(genre="goutte", pos=[round(x, 3), 1.75, round(z, 3)]))
    O += [dict(genre="porte", pos=[0.0, 0.0, R - 0.12], angle=180, vers="bourg", taille=1.15), dict(genre="pantin", pos=[0.0, 0.0, -7.2], angle=0, qui="lilas")]
    ar = {}
    for (qui, a) in TABLEAUX:
        x, z = pol(a, 7.0)
        ar[OUVRE[qui][0] if qui in OUVRE else qui] = [round(x, 3), 0.3, round(z, 3), (a + 180) % 360]
    ecrire("galerie", P, dur, dict(titre="La Galerie", arrivee=[0.0, 0.3, 8.6, 180], arrivees=ar, musique="bourg", objets=O, carte=[-12, -12, 12, 12]))


# ------------------------------------------------------------------------------------------------ le clocher
R_C = 7.9
GEARS = {9: (19.35, 0.55), 14: (29.35, -0.7)}                # l'engrenage remplace cette corniche-là
Y_POUTRE = 42.0


def clocher():
    R = R_C
    salle = lambda p: -tour([(-2, R), (60, R)])(p)
    coupole = lambda p: -(np.sqrt(p[:, 0] ** 2 + p[:, 2] ** 2 + ((p[:, 1] - 47) * 1.1) ** 2) - (R - 0.2)) * 0.9
    P = [P_("pierre", ("e2cba0", "ecd8b0", "e2cba0", "ecd8b0", "f3e3c0")[i], salle, (-8.4, 9.5 * i - 0.3, -8.4), (8.4, 9.5 * i + 9.6, 8.4), 0.3, 900) for i in range(5)]
    P.append(P_("bois", "8a5233", coupole, (-8.2, 47, -8.2), (8.2, 55, 8.2), 0.3, 1400))
    for y in (9.4, 18.9, 28.4, 37.9, 47.0):
        P.append(P_("uni", "f9efdb", anneau((0, y, 0), R + 0.02, 0.22), (-8.3, y - 0.35, -8.3), (8.3, y + 0.35, 8.3), 0.11, 1800))
    for i in range(16):
        P += [dalle("pierre", ("d9c29a", "c9ae84")[i % 2], 3.2, R + 0.1, 22.5 * i, 22.5 * i + 22.5)]
    P.append(dalle("bois", "a96a3e", 0, 3.2, 0, 360))
    dur = [maille(salle, (-8.6, -0.5, -8.6), (8.6, 54, 8.6), 0.5, 1600), sol_dur(R + 0.5)]
    # les corniches montent en colimaçon : une planche arrondie sur deux corbeaux de pierre
    def planche(p):
        r = np.hypot(p[:, 0], p[:, 2])
        q = np.stack([np.abs(np.arctan2(p[:, 0], p[:, 2])) * r - 1.25, np.abs(p[:, 1] + 0.17) - 0.02, np.abs(r - 6.9) - 1.2], 1)
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - 0.15
    corbeaux = unir(*[oeuf((s * 0.8, -0.55, 7.6), (0.24, 0.42, 0.9)) for s in (-1, 1)])
    cp, cc = P_("bois", "b9794a", planche, (-1.8, -0.5, 5.2), (1.8, 0.2, 8.4), 0.07, 700), P_("pierre", "f3e3c0", corbeaux, (-1.3, -1.2, 6.5), (1.3, 0.0, 8.0), 0.08, 400)
    dp = maille(planche, (-1.8, -0.5, 5.2), (1.8, 0.2, 8.4), 0.12, 300)
    O, chemin = [], []
    for k in range(20):
        if k in GEARS:
            continue
        a, y = 250 + 45 * k, 2.2 + 2 * k
        x, z = pol(a, 6.6)
        P += [q.place((0, y, 0), ry(a)) for q in (cp, cc)]
        dur.append((dp[0] @ ry(a).T + V(0, y, 0), dp[1] @ ry(a).T, dp[2]))
        chemin.append([round(x, 3), y, round(z, 3)])
        if k % 2 == 0:
            O.append(dict(genre="goutte", pos=[round(x, 3), y + 0.7, round(z, 3)]))
    # l'arbre de l'horloge traverse les deux engrenages
    arbre = unir(boudin((0, -1, 0), (0, 41, 0), 0.24), *[boule((0, y, 0), 0.52) for y in (19.35, 29.35, 0.1, 12.0, 36.0)])
    P.append(P_("uni", "c98b3a", arbre, (-0.7, -0.2, -0.7), (0.7, 41, 0.7), 0.10, 1600))
    dur.append(maille(arbre, (-0.7, -0.2, -0.7), (0.7, 41, 0.7), 0.14, 700))
    for (y, v) in GEARS.values():
        O.append(dict(genre="engrenage", pos=[0.0, y, 0.0], vitesse=v, taille=1.32))
    # le beffroi : un plancher rond, quatre poutres, la cloche, et la Lanterne au nord
    rond = lambda x, z, r: (lambda p: smax(np.hypot(p[:, 0] - x, p[:, 2] - z) - r, np.abs(p[:, 1] - Y_POUTRE + 0.17) - 0.17, 0.08))
    poutres = unir(rond(0, 0, 2.2), rond(0, -5.6, 1.5), *[boite((0, Y_POUTRE - 0.25, 0), v, 0.10) for v in ((8.0, 0.25, 0.6), (0.6, 0.25, 8.0))])
    P.append(P_("bois", "a96a3e", poutres, (-8.1, 41.3, -8.1), (8.1, 42.2, 8.1), 0.09, 3600))
    dur.append(maille(poutres, (-8.1, 41.3, -8.1), (8.1, 42.2, 8.1), 0.15, 1400))
    cloche = tour([(45.0, 1.62), (45.15, 1.55), (45.6, 1.22), (46.6, 0.98), (47.1, 0.72), (47.3, 0.2)])
    P += [P_("uni", "e0a838", lambda p: np.maximum(cloche(p), -tour([(44, 1.45), (45.0, 1.42), (45.6, 1.05), (46.6, 0.8)])(p)), (-1.8, 44.8, -1.8), (1.8, 47.5, 1.8), 0.09, 1800),
          P_("uni", "8a5a2a", unir(boudin((0, 46.6, 0), (0, 45.1, 0), 0.07), boule((0, 45.0, 0), 0.24)), (-0.4, 44.6, -0.4), (0.4, 46.8, 0.4), 0.07, 240),
          P_("bois", "6b4128", unir(boite((0, 47.6, 0), (7.9, 0.28, 0.28), 0.1), boudin((0, 47.6, 0), (0, 47.1, 0), 0.12)), (-8, 47, -0.5), (8, 48, 0.5), 0.10, 700),
          P_("uni", "e0a838", unir(tour([(41.9, 0.55), (42.15, 0.5), (42.25, 0.28), (42.6, 0.28), (42.7, 0.5), (42.8, 0.5)], c=(0, 0, -5.6))), (-0.8, 41.9, -6.4), (0.8, 43, -4.8), 0.06, 500)]
    fen = [k for k in B.fenetre(l=1.3, h=2.6, volets=False, fleurs=False)]
    for i in range(12):
        P += au_mur(fen, 250 + 45 * i * 1.6 + 22, R - 0.02, 3.6 + 3.4 * i)
    O += [dict(genre="pigment", pos=[0.0, 43.5, -5.6], couleur="jaune", sauf="pigment:jaune"), dict(genre="porte", pos=[0.0, 0.0, R - 0.08], angle=180, vers="bourg", taille=1.15), dict(genre="tache", pos=[-3.6, 0.0, -3.6])]
    ecrire("clocher", P, dur, dict(titre="Le clocher de la Lanterne", arrivee=[0.0, 0.3, 5.6, 180], musique="gris", chemin=chemin, objets=O, carte=[-9, -9, 9, 9]))


if __name__ == "__main__":
    with ProcessPoolExecutor(2) as ex:
        for f in [ex.submit(g) for g in (galerie, clocher)]:
            f.result()
