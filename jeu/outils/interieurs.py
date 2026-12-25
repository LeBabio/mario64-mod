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

import perles

import bati as B
from bati import Piece, arche, maille, plan_rond, ry, smax
from bourg import SORTIE, Niveau, P_, banc, pol
from sculpture import V, anneau, boite, boudin, boule, chemin, oeuf, rot, tour, unir

COULEURS = ("f4c12c", "f08a3c", "e23a2a", "8a5ac8", "2f7fd0", "5aa83c")      # dans l'ordre de la roue : chaque mélange entre ses deux primaires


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


def ecrire(nom, P, S, infos, mobiles=(), fins=(), plus=()):
    """mobiles : (nom, (pièces, collisions), position, mouvement) ; fins : des collisions que la caméra ignore ; plus : (nom, (pièces, collisions), position, clés)."""
    N = Niveau()
    lots = np.array_split(np.arange(len(P)), max(1, len(P) // 40))
    for i, l in enumerate(lots):                             # (par paquets : la caméra n'en dessine qu'une partie)
        N.bati("%s%d" % (nom, i), [P[j] for j in l], S if i == 0 else [], (0, 0, 0), 0)
    for (n, (p, d), pos, m) in mobiles:
        N.bati(n, p, d, pos, 0, mobile=m)
    for (n, (p, d), pos, cles) in plus:
        N.bati(n, p, d, pos, 0, **cles)
    if fins:
        N.bati("fins", [], list(fins), (0, 0, 0), 0, fin=1)
    infos |= dict(interieur=True, fond=-20, angle=180, maillages=[], herbes=[], eaux=[], eclats=0, batis=N.batis, taille=N.n)
    open(os.path.join(SORTIE, nom + ".bin"), "wb").write(zlib.compress(b"".join(N.octets), 9))
    perles.semer(nom, infos["objets"])
    json.dump(infos, open(os.path.join(SORTIE, nom + ".json"), "w"), ensure_ascii=False)
    print("%s : %d pièces, %dk triangles, %.1f Mo" % (nom, len(P), sum(len(k.t) for k in P) // 1000, N.n / 1e6))


# ------------------------------------------------------------------------------------------------ la Galerie
TABLEAUX = (("vallee", 240), ("vert", 300), ("violet", 60), ("rouge", 120))
R_G = 11.0


# un voile s'envole quand on a trouvé le lieu à pied (l'étape du même nom), ou avec assez d'éclats
OUVRE = dict(vert=("collines", "collines|chapitre1", 8), rouge=("mine", "mine|chapitre1", 14), violet=("coulisses", "chapitre3", 24))


def lutrin():
    """Le livre de Garance, grand ouvert sur son pupitre (y = 1.35 au milieu), et une petite ville de papier qui en dépasse."""
    pied = tour([(-0.05, 1.05), (0.10, 1.02), (0.22, 0.72), (0.34, 0.34), (0.75, 0.22), (1.00, 0.30), (1.16, 0.62)])
    P = [P_("bois", "8a5a3a", pied, (-1.3, -0.1, -1.3), (1.3, 1.25, 1.3), 0.06, 1200), P_("uni", "e0a838", unir(anneau((0, 0.24, 0), 0.72, 0.06), anneau((0, 0.76, 0), 0.24, 0.05)), (-1, 0, -1), (1, 1, 1), 0.05, 500)]
    f_p = pied
    haut = lambda x: 0.07 + 0.23 * (1 - np.exp(-np.abs(x) / 0.13)) * (1 - 0.42 * (np.abs(x) / 1.35) ** 2)
    pupitre = boite((0, -0.10, 0.02), (1.62, 0.07, 1.12), 0.05)
    rebord = boite((0, 0.02, 1.13), (1.45, 0.15, 0.06), 0.05)
    couv = boite((0, 0.02, 0), (1.50, 0.045, 1.05), 0.04)
    pages = lambda p: smax(np.maximum(np.abs(p[:, 0]) - 1.38, np.abs(p[:, 2]) - 0.95), np.maximum(p[:, 1] - haut(p[:, 0]), 0.05 - p[:, 1]), 0.02)
    lig = lambda p: np.maximum(np.maximum(np.abs(p[:, 1] - haut(p[:, 0])) - 0.012, np.abs((p[:, 2] + 0.02) % 0.16 - 0.08) - 0.018), np.maximum(np.maximum(np.abs(np.abs(p[:, 0]) - 0.75) - 0.42 - 0.06 * np.sin(np.floor(p[:, 2] / 0.16) * 2.3), p[:, 2] - 0.72), -0.05 - p[:, 2]))
    L = [P_("bois", "a56f45", unir(pupitre, rebord), (-1.8, -0.3, -1.3), (1.8, 0.3, 1.3), 0.06, 900), P_("uni", "a8362c", couv, (-1.7, -0.1, -1.2), (1.7, 0.15, 1.2), 0.05, 600),
         P_("uni", "f8efd8", pages, (-1.5, 0, -1.05), (1.5, 0.4, 1.05), 0.035, 2600), P_("uni", "8a7d9a", lig, (-1.4, 0.05, -0.2), (1.4, 0.36, 0.85), 0.018, 2600)]
    for (x, z, h, c, k) in ((-1.0, -0.62, 0.62, "6fa552", 0), (-0.72, -0.74, 0.78, "4a8658", 0), (-0.42, -0.60, 0.52, "9cc46a", 0), (0.30, -0.66, 0.60, "f4e9d2", 1), (0.62, -0.72, 0.98, "fbf4e2", 1), (0.98, -0.62, 0.66, "f4e9d2", 1)):
        y = float(haut(np.array([x]))[0]) - 0.03
        if k:                                                # une maison blanche, ou une tour
            f = lambda p, x=x, y=y, h=h, z=z: np.maximum(np.maximum(np.abs(p[:, 0] - x) - 0.15 + 0.6 * np.clip(p[:, 1] - y - h * 0.72, 0, 1), y + 0 - p[:, 1]), np.maximum(p[:, 1] - y - h, np.abs(p[:, 2] - z) - 0.03))
            L.append(P_("uni", "5a4f6a", lambda p, x=x, y=y, h=h, z=z: np.maximum(np.maximum(np.abs(np.abs(p[:, 0] - x) - 0.06) - 0.028, np.abs((p[:, 1] - y) % 0.22 - 0.11) - 0.04), np.maximum(np.abs(p[:, 2] - z) - 0.042, np.maximum(p[:, 1] - y - h * 0.62, y + 0.06 - p[:, 1]))), (x - 0.2, y, z - 0.06), (x + 0.2, y + h, z + 0.06), 0.018, 300))
        else:                                                # un arbre
            f = lambda p, x=x, y=y, h=h, z=z: np.maximum(np.minimum(np.hypot(p[:, 0] - x, p[:, 1] - y - h * 0.68) - h * 0.32, np.maximum(np.abs(p[:, 0] - x) - 0.035, np.abs(p[:, 1] - y - h * 0.25) - h * 0.3)), np.abs(p[:, 2] - z) - 0.03)
        L.append(P_("uni", c, f, (x - 0.4, y - 0.05, z - 0.08), (x + 0.4, y + h + 0.1, z + 0.08), 0.026, 420))
    ruban = lambda p: np.maximum(np.abs(p[:, 0] - 0.06) - 0.06, np.maximum(np.abs(p[:, 1] - np.where(p[:, 2] > 0.98, 0.10 - 0.8 * np.clip(p[:, 2] - 0.98, 0, 1), haut(p[:, 0]))) - 0.02, np.maximum(-0.2 - p[:, 2], p[:, 2] - 1.42)))
    L.append(P_("uni", "e0a838", ruban, (-0.1, -0.4, -0.3), (0.2, 0.4, 1.5), 0.022, 700))
    R = rot(18, 0, 0)
    P += [k.place((0, 1.30, 0), R) for k in L]
    bloc = maille(lambda p: np.minimum(pupitre(p), smax(np.maximum(np.abs(p[:, 0]) - 1.46, np.abs(p[:, 2]) - 1.0), np.maximum(p[:, 1] - 0.24, -0.1 - p[:, 1]), 0.05)), (-1.9, -0.4, -1.4), (1.9, 0.5, 1.4), 0.12, 400)
    S = [maille(f_p, (-1.4, -0.2, -1.4), (1.4, 1.3, 1.4), 0.16, 260), (bloc[0] @ R.T + V(0, 1.30, 0), bloc[1] @ R.T, bloc[2])]
    # une pile de gros livres, pour faire la marche
    for (j, (x, z, c, a, l)) in enumerate(((1.95, 1.25, "3f9a94", 14, 0.62), (1.95, 1.25, "e08a3c", -8, 0.55), (-2.0, 0.9, "35507f", -20, 0.60))):
        y = 0.17 + 0.33 * (j % 2 if j < 2 else 0)
        A = P_("uni", c, unir(boite((0, 0.13, 0), (l, 0.03, l * 0.74), 0.02), boite((0, -0.13, 0), (l, 0.03, l * 0.74), 0.02), boite((-l, 0, 0), (0.05, 0.15, l * 0.74), 0.04)), (-l - 0.2, -0.25, -l), (l + 0.2, 0.25, l), 0.04, 500)
        B_ = P_("uni", "f3e6ca", boite((0.02, 0, 0), (l - 0.06, 0.12, l * 0.68), 0.02), (-l, -0.2, -l), (l, 0.2, l), 0.06, 160)
        P += [A.place((x, y, z), ry(a)), B_.place((x, y, z), ry(a))]
        d = maille(boite((0, 0, 0), (l + 0.02, 0.165, l * 0.74), 0.03), (-l - 0.2, -0.3, -l), (l + 0.2, 0.3, l), 0.12, 80)
        S.append((d[0] @ ry(a).T + V(x, y, z), d[1] @ ry(a).T, d[2]))
    return P, S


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
    for i, c in enumerate(COULEURS):                          # le jaune du côté de la porte ; le bleu, le vert et le rouge tournés vers leur tableau
        a = 60 * i
        P += [dalle("uni", c, 1.5, 4.7, a - 23, a + 23), dalle("uni", "f3e6ca", 1.5, 4.7, a + 23, a + 37)]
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
                c |= dict(eclats=n, sauf=cle, attend="Le voile tremble... Il attend qu'on ait fini ailleurs.") | (dict(pied=True) if qui != "violet" else {})
            O.append(c)
    # entre les tableaux : des colonnes, et au nord, le vitrail aux six couleurs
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
            d = np.radians(np.abs(t + 75 - 30 * i) - 14.5) * np.hypot(p[:, 0], p[:, 1] - 0.55)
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
    sieges = []
    for a in (75, 285, 135, 225):
        x, z = pol(a, 5.65)
        P += [k.place((x, 0, z), ry(a)) for k in Pb]
        sieges.append([round(x, 3), 0.0, round(z, 3), a, 0.495, 0.85])
        dur += [(v @ ry(a).T + V(x, 0, z), n @ ry(a).T, t) for (v, n, t) in Sb]
    f_so = tour([(-0.1, 0.62), (0.12, 0.60), (0.22, 0.44), (0.85, 0.40), (0.95, 0.56), (1.12, 0.56)])
    so, ds = P_("uni", "f3e6ca", f_so, (-0.8, -0.1, -0.8), (0.8, 1.3, 0.8), 0.07, 700), maille(f_so, (-0.8, -0.1, -0.8), (0.8, 1.3, 0.8), 0.15, 160)
    for i, a in enumerate((90, 150, 210, 270)):
        x, z = pol(a, 9.2)
        P.append(so.place((x, 0, z)))
        dur.append((ds[0] + V(x, 0, z), ds[1], ds[2]))
        O.append(dict(genre="goutte", pos=[round(x, 3), 1.75, round(z, 3)]))
    O += [dict(genre="porte", pos=[0.0, 0.0, R - 0.12], angle=180, vers="bourg", taille=1.15), dict(genre="pantin", pos=[0.0, 0.0, -7.2], angle=0, qui="lilas"),
          dict(genre="lutrin", pos=[0.0, 0.0, 0.0], angle=0, si="galerie_peinte|lutrin", vers="livre"), dict(genre="sortie", pos=[7.0, 0.0, -1.2], angle=96, si="sepia", vers="sepia"),
          dict(genre="tableau_fini", pos=[-7.3, 0.0, 0.3], angle=84, l=3.9, si="chapitre6")]
    ar = dict(livre=[0.0, 0.3, 4.6, 180], sepia=[3.6, 0.3, -1.0, 270])
    for (qui, a) in TABLEAUX:
        x, z = pol(a, 7.0)
        ar[OUVRE[qui][0] if qui in OUVRE else qui] = [round(x, 3), 0.3, round(z, 3), (a + 180) % 360]
    ecrire("galerie", P, dur, dict(titre="La Galerie", arrivee=[0.0, 0.3, 8.6, 180], arrivees=ar, musique="bourg", objets=O, sieges=sieges, carte=[-12, -12, 12, 12]), plus=[("lutrin", lutrin(), (0, 0, 0), dict(si="galerie_peinte|lutrin"))])


# ------------------------------------------------------------------------------------------------ le clocher
R_C = 10.6
PENTE_C = 0.030                          # mètres par degré : on monte de 10,8 m par tour, il y a toujours la place de sauter


def marche(l=5.6, r0=7.3, r1=R_C + 0.15):
    """Une marche du colimaçon (le dessus : y = 0), prise dans le mur."""
    def f(p):
        r, a = np.hypot(p[:, 0], p[:, 2]), np.degrees(np.arctan2(p[:, 0], p[:, 2]))
        d = np.maximum((np.abs(a) - l / 2) * r * math.pi / 180, np.maximum(r0 - r, r - r1))
        bas = 0.34 + 0.62 * np.clip((r - r0) / (r1 - r0), 0, 1) ** 1.6
        return smax(d, np.maximum(p[:, 1], -bas - p[:, 1]), 0.06)
    return f


def volee(P, S, a0, a1, y0, bois=False):
    """Un morceau d'escalier, de l'angle a0 à l'angle a1 ; renvoie la hauteur d'arrivée."""
    n = max(1, round((a1 - a0) / 5.6))
    l = (a1 - a0) / n
    y1 = y0 + (a1 - a0) * PENTE_C
    m = P_("pierre", ("f0dfbd", "e6d0a6")[0], marche(l + 0.25), (-1.0, -1.1, 7.1), (1.0, 0.15, R_C + 0.3), 0.075, 420)
    nez = P_("uni", "f9efdb", lambda p: smax(np.maximum((np.abs(np.degrees(np.arctan2(p[:, 0], p[:, 2]))) - l / 2 - 0.1) * 0.13, np.abs(np.hypot(p[:, 0], p[:, 2]) - 7.36) - 0.13), np.abs(p[:, 1] + 0.10) - 0.26, 0.06), (-0.8, -0.5, 7.0), (0.8, 0.25, 7.6), 0.06, 220)
    for i in range(n):
        a, y = a0 + l * (i + 0.5), y0 + (y1 - y0) * (i + 0.5) / n
        P += [m.place((0, y, 0), ry(a), couleur=("f0dfbd", "e8d3aa", "f4e6c8")[i % 3]), nez.place((0, y, 0), ry(a))]
    am, sp = (a0 + a1) / 2, (a1 - a0) / 2 + 0.2

    def dur(p):                                              # on marche sur une rampe lisse, pas sur des marches
        r, a = np.hypot(p[:, 0], p[:, 2]), np.degrees(np.arctan2(p[:, 0], p[:, 2]))
        y = y0 + (y1 - y0) * (a + (a1 - a0) / 2) / (a1 - a0)
        bas = 0.34 + 0.62 * np.clip((r - 7.3) / 3.4, 0, 1) ** 1.6
        d = np.maximum((np.abs(a) - sp) * r * math.pi / 180, np.maximum(7.22 - r, r - R_C - 0.5))
        return smax(d, np.maximum(p[:, 1] - y, y - bas - p[:, 1]) * 0.98, 0.05)
    morceaux = max(1, math.ceil((a1 - a0) / 90))
    k = maille(dur, (-R_C - 0.8, min(y0, y1) - 1.3, -R_C - 0.8), (R_C + 0.8, max(y0, y1) + 0.3, R_C + 0.8), 0.17, 500 * morceaux)
    S.append((k[0] @ ry(am).T, k[1] @ ry(am).T, k[2]))
    return y1


def balcon(P, S, a0, a1, y, r0=5.6, garde=()):
    """Un palier de bois en croissant, porté par de grosses consoles. garde : les morceaux de bord fermés par une rambarde."""
    am, sp = (a0 + a1) / 2, (a1 - a0) / 2
    pol2 = lambda p: (np.hypot(p[:, 0], p[:, 2]), np.degrees(np.arctan2(p[:, 0], p[:, 2])))

    def plan(p, m=0.0):
        r, a = pol2(p)
        return smax((np.abs(a) - sp) * np.maximum(r, 1) * math.pi / 180 - m, r0 - r - m, 0.9)
    f = lambda p: smax(np.maximum(plan(p), np.hypot(p[:, 0], p[:, 2]) - R_C - 0.2), np.abs(p[:, 1] + 0.16) - 0.16, 0.06)
    lo, hi = (-R_C - 0.4, -0.5, -R_C - 0.4), (R_C + 0.4, 0.2, R_C + 0.4)
    pl = P_("bois", "c08650", f, lo, hi, 0.13, 3200)
    bord_ = P_("uni", "f9efdb", lambda p: np.maximum(smax(np.abs(plan(p, 0.02)) - 0.11, np.abs(p[:, 1] + 0.18) - 0.24, 0.06), np.hypot(p[:, 0], p[:, 2]) - R_C), lo, hi, 0.09, 3000)
    P += [k.place((0, y, 0), ry(am)) for k in (pl, bord_)]
    k = maille(f, lo, hi, 0.22, 700)
    S.append((k[0] @ ry(am).T + V(0, y, 0), k[1] @ ry(am).T, k[2]))
    con = P_("bois", "8a5233", unir(boudin((0, -0.42, r0 + 0.5), (0, -0.42, R_C), 0.17), chemin([(0, -0.45, r0 + 1.0), (0, -1.1, r0 + 2.6), (0, -2.6, R_C - 0.3)], [0.13, 0.16, 0.19])), (-0.4, -3.0, r0), (0.4, 0, R_C + 0.2), 0.09, 420)
    for a in np.arange(a0 + 9, a1 - 4, 21):
        P.append(con.place((0, y, 0), ry(a)))
    for (b0, b1) in garde:
        n = max(1, round((b1 - b0) * 6.0 * math.pi / 180 / 1.3))
        A = np.linspace(b0, b1, n + 1)
        r = r0 + 0.35
        pot = P_("bois", "8a5233", unir(boudin((0, -0.1, 0), (0, 0.95, 0), 0.09), boule((0, 1.05, 0), 0.15)), (-0.25, -0.2, -0.25), (0.25, 1.3, 0.25), 0.05, 200)
        q = [(r * math.sin(math.radians(a)), y, r * math.cos(math.radians(a))) for a in A]
        P += [pot.place(c) for c in q]
        li = chemin([(c[0], y + 0.82, c[2]) for c in q], [0.07] * len(q))
        L = V(*q)
        P.append(P_("uni", "d98f62", li, tuple(L.min(0) + V(-0.3, 0.5, -0.3)), tuple(L.max(0) + V(0.3, 1.1, 0.3)), 0.06, 160 * n))
        mur = lambda p: np.min([np.maximum(np.abs(p[:, 1] - y - 0.45) - 0.50, _seg(p, q[i], q[i + 1]) - 0.09) for i in range(n)], 0)
        S.append(maille(mur, tuple(L.min(0) + V(-0.4, -0.3, -0.4)), tuple(L.max(0) + V(0.4, 1.3, 0.4)), 0.13, 160 * n))


def _seg(p, a, b):
    d = V(b[0] - a[0], b[2] - a[2])
    q = np.stack([p[:, 0] - a[0], p[:, 2] - a[2]], 1)
    t = np.clip((q @ d) / (d @ d), 0, 1)
    return np.linalg.norm(q - t[:, None] * d, axis=1)


def roue_dentee(r=4.1, dents=14, h=0.44, c="e0a838", c2="c98b3a"):
    """Une vraie roue d'horloge : des dents arrondies, cinq rayons, un moyeu. Le dessus est plein pour qu'on y tienne."""
    def contour_(p):
        a = np.arctan2(p[:, 0], p[:, 2])
        return (np.hypot(p[:, 0], p[:, 2]) - r - 0.27 * np.tanh(2.6 * np.cos(a * dents))) * 0.8
    f = lambda p: smax(contour_(p), np.abs(p[:, 1] + h / 2) - h / 2, 0.09)
    e = r + 0.5
    A = P_("uni", c, f, (-e, -h - 0.2, -e), (e, 0.2, e), 0.10, 4200)
    ray = lambda p: np.maximum(np.minimum(np.abs(np.hypot(p[:, 0], p[:, 2]) - r + 0.75) - 0.12, np.maximum(np.hypot(p[:, 0], p[:, 2]) - r + 0.8, np.min([np.abs(p[:, 0] * math.cos(u) - p[:, 2] * math.sin(u)) for u in np.arange(5) * math.pi / 5], 0) - 0.14)), np.abs(p[:, 1] - 0.0) - 0.05)
    B_ = P_("uni", c2, ray, (-e, -0.2, -e), (e, 0.2, e), 0.08, 2600)
    moy = P_("uni", c2, tour([(-h - 0.35, 0.55), (-h, 0.7), (0.05, 0.75), (0.3, 0.55), (0.42, 0.28)]), (-1, -h - 0.6, -1), (1, 0.6, 1), 0.08, 600)
    k = maille(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - r - 0.05, np.abs(p[:, 1] + h / 2) - h / 2), (-e, -h - 0.4, -e), (e, 0.3, e), 0.2, 500)
    return [A, B_, moy], [k, maille(tour([(-0.2, 0.7), (0.05, 0.72), (0.3, 0.55), (0.42, 0.28)]), (-1, -0.4, -1), (1, 0.6, 1), 0.12, 200)]


def contrepoids(h=3.0):
    """Un gros poids de fonte au bout de sa corde. Le dessus est plat."""
    f = tour([(-1.5, 0.35), (-1.3, 0.95), (-0.5, 1.55), (-0.12, 1.62), (0.0, 1.55)])
    A = P_("uni", "6f7a96", f, (-1.9, -1.8, -1.9), (1.9, 0.3, 1.9), 0.10, 1300)
    b = P_("uni", "f2c43c", anneau((0, -0.42, 0), 1.58, 0.11), (-1.9, -0.7, -1.9), (1.9, -0.1, 1.9), 0.07, 900)
    co = P_("uni", "c9a06a", unir(*[boudin((1.25 * math.sin(u), -0.1, 1.25 * math.cos(u)), (0, 2.6, 0), 0.05) for u in (0.4, 2.5, 4.6)], boudin((0, 2.5, 0), (0, h, 0), 0.07)), (-1.5, -0.2, -1.5), (1.5, h + 0.2, 1.5), 0.07, 700)
    return [A, b, co], [maille(f, (-1.9, -1.8, -1.9), (1.9, 0.3, 1.9), 0.17, 400)]


def balancier(l=9.0):
    """Le balancier de l'horloge (rien que pour les yeux), accroché en y = 0."""
    return [P_("uni", "c98b3a", boudin((0, 0, 0), (0, -l, 0), 0.10), (-0.3, -l - 0.2, -0.3), (0.3, 0.2, 0.3), 0.08, 300),
            P_("uni", "f2c43c", oeuf((0, -l, 0), (1.15, 1.15, 0.26)), (-1.4, -l - 1.4, -0.5), (1.4, -l + 1.4, 0.5), 0.08, 1100), P_("uni", "c98b3a", anneau((0, -l, 0), 1.0, 0.1, rot(90, 0, 0)), (-1.4, -l - 1.4, -0.5), (1.4, -l + 1.4, 0.5), 0.06, 700)], []


def clocher():
    R, H_ = R_C, 38.0
    salle = lambda p: -(np.hypot(p[:, 0], p[:, 2]) - R)
    coupole = lambda p: -(np.sqrt(p[:, 0] ** 2 + p[:, 2] ** 2 + ((p[:, 1] - H_) * 1.15) ** 2) - (R - 0.2)) * 0.9
    P = [P_("pierre", ("e8d4ae", "efdfbd")[i % 2], salle, (-R - 0.5, 9.5 * i - 0.3, -R - 0.5), (R + 0.5, 9.5 * i + 9.6, R + 0.5), 0.35, 1100) for i in range(4)]
    P.append(P_("bois", "8a5233", coupole, (-R - 0.3, H_, -R - 0.3), (R + 0.3, H_ + 9.6, R + 0.3), 0.35, 1600))
    for y in (H_,):
        P.append(P_("uni", "f9efdb", anneau((0, y, 0), R - 0.02, 0.29), (-R - 0.4, y - 0.4, -R - 0.4), (R + 0.4, y + 0.4, R + 0.4), 0.12, 2200))
    P.append(P_("uni", "f9efdb", anneau((0, 0.12, 0), R + 0.02, 0.2), (-R - 0.4, -0.2, -R - 0.4), (R + 0.4, 0.5, R + 0.4), 0.11, 2000))
    for i in range(16):
        P += [dalle("pierre", ("e2cda4", "d0b78c")[i % 2], 4.4, R + 0.1, 22.5 * i, 22.5 * i + 22.5)]
    P.append(dalle("bois", "b9794a", 0, 4.4, 0, 360))
    P.append(P_("uni", "f9efdb", lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - 4.4) - 0.14, np.abs(p[:, 1]) - 0.03), (-5, -0.2, -5), (5, 0.2, 5), 0.10, 900))
    dur = [maille(salle, (-R - 0.6, -0.5, -R - 0.6), (R + 0.6, H_ + 6, R + 0.6), 0.6, 1600), sol_dur(R + 0.5)]
    chem = []
    ici = lambda a, y, r=8.9: chem.append([round(pol(a, r)[0], 3), round(y, 3), round(pol(a, r)[1], 3)])
    # --- 1. l'escalier, avec sa première marche manquante
    y = volee(P, dur, 45, 170, 0.0)
    ici(166, y - 0.1); ici(192, y + 0.6)
    y = volee(P, dur, 187, 311, y + 0.45)                    # (le trou : 2,6 m)
    yb1 = round(y, 2)
    # --- 2. le premier palier, au-dessus de la porte ; de là, la grande roue emmène de l'autre côté
    balcon(P, dur, 311, 412, yb1, garde=((312, 338), (384, 412)))
    roue1 = yb1 + 0.75
    yb2 = round(yb1 + 1.3, 2)
    balcon(P, dur, 150, 236, yb2, garde=((150, 172), (206, 219)))
    # --- 3. l'escalier effondré : trois pierres tiennent encore au mur
    y = volee(P, dur, 236, 330, yb2)
    ici(325, y - 0.1)
    for i, a in enumerate((344.5, 365, 385.5)):
        y += 0.55
        volee(P, dur, a - 6.4, a + 6.4, y - 0.19)
        ici(a, y)
    y = volee(P, dur, 399, 498, y + 0.40)
    ici(402, y - 99 * PENTE_C + 0.1)
    # --- 4. le deuxième palier et ses contrepoids
    yb3 = round(y, 2)
    balcon(P, dur, 498, 600, yb3, garde=((500, 545), (585, 600)))
    yb4 = round(yb3 + 5.0, 2)
    balcon(P, dur, 668, 770, yb4, garde=((670, 690), (742, 770)))
    # --- 5. la dernière roue, et le beffroi
    roue2 = yb4 + 0.75
    yb5 = round(yb4 + 1.35, 2)
    balcon(P, dur, 868, 952, yb5, garde=((868, 893), (925, 952)))
    arbre = unir(boudin((0, -1, 0), (0, H_ + 6, 0), 0.24), *[boule((0, y_, 0), 0.5) for y_ in (0.1, roue1 - 1.0, roue1 + 0.9, roue2 - 1.0, roue2 + 0.9)])
    P.append(P_("uni", "c98b3a", arbre, (-0.7, -0.2, -0.7), (0.7, H_ + 6, 0.7), 0.11, 1600))
    fin_ = [maille(arbre, (-0.7, -0.2, -0.7), (0.7, H_ + 6, 0.7), 0.16, 700)]
    # la cloche, sous la coupole, et la Lanterne au bout du beffroi (au nord)
    lan = pol(910, 8.7)
    yc = yb5 + 6.0
    cloche = tour([(yc, 1.92), (yc + 0.18, 1.84), (yc + 0.7, 1.45), (yc + 1.9, 1.16), (yc + 2.5, 0.85), (yc + 2.75, 0.24)], c=(0, 0, 0))
    dedans = tour([(yc - 1, 1.72), (yc, 1.69), (yc + 0.7, 1.25), (yc + 1.9, 0.95)])
    airain = P_("uni", "e0a838", lambda p: np.maximum(cloche(p), -dedans(p)), (-2.2, yc - 0.2, -2.2), (2.2, yc + 3, 2.2), 0.10, 2000)
    P += [P_("bois", "6b4128", unir(boite((0, yc + 3.1, 0), (R, 0.3, 0.3), 0.1), boite((0, yc + 3.1, 0), (0.3, 0.3, R), 0.1)), (-R, yc + 2.6, -R), (R, yc + 3.6, R), 0.13, 900)]
    P += [k.place((lan[0], yb5, lan[1])) for k in (P_("uni", "e0a838", tour([(-0.05, 0.75), (0.2, 0.7), (0.32, 0.38), (0.75, 0.34), (0.9, 0.7), (1.02, 0.74)]), (-1, -0.2, -1), (1, 1.2, 1), 0.07, 700),)]
    cad = P_("bois", "8a5233", chemin([(-1.5, 0, 0), (-1.45, 2.6, 0), (0, 3.9, 0), (1.45, 2.6, 0), (1.5, 0, 0)], [0.17] * 5), (-1.9, -0.1, -0.4), (1.9, 4.2, 0.4), 0.09, 900)
    P.append(cad.place((lan[0], yb5, lan[1]), ry(910 + 180)))
    # --- les fenêtres, les caisses, les lampes
    fen = [k for k in B.fenetre(l=1.5, h=2.9, volets=False, fleurs=False)]
    for (a, y_) in ((20, 4.2), (340, 5.0), (108, 7.2), (236, 9.6), (60, 14.4), (190, 16.0), (292, 17.2), (98, 20.6), (20, 23.5), (150, 25.2), (240, 24.4), (320, 29.0), (60, 30.5), (190, 32.0)):
        P += au_mur(fen, a, R - 0.02, y_)
    lampes = [k for k in B.lampe()]
    for (a, y_) in ((75, 3.4), (225, 8.3), (345, yb1 + 2.6), (200, yb2 + 2.8), (290, 13.8), (500, yb3 + 2.4), (715, yb4 + 2.8)):
        P += au_mur(lampes, a, R - 0.05, y_)
    ca = solide_("bois", "b9794a", boite((0, 0.55, 0), (0.55, 0.55, 0.55), 0.09), (-0.7, 0, -0.7), (0.7, 1.2, 0.7), 0.08, 500)
    cer = P_("uni", "8a5233", unir(*[boite((0, q, 0), (0.59, 0.07, 0.59), 0.03) for q in (0.14, 0.96)]), (-0.7, 0, -0.7), (0.7, 1.2, 0.7), 0.06, 500)
    for (a, r, y_, t) in ((-24, 9.5, 0, 12), (-31, 9.0, 0, 40), (-27, 9.3, 1.1, 25), (400, 9.6, yb1, 8), (225, 9.7, yb2, 20), (592, 9.6, yb3, 15), (586, 8.4, yb3, 50)):
        x, z = pol(a, r)
        P += [k.place((x, y_, z), ry(t)) for k in (ca[0], cer)]
        dur.append((ca[1][0] @ ry(t).T + V(x, y_, z), ca[1][1] @ ry(t).T, ca[1][2]))
    Pb, Sb = banc()                                          # se reposer en bas, et une fois presque en haut
    sieges = []
    for (a, y_) in ((25, 0.0), (728, yb4)):
        x, z = pol(a, 9.65)
        P += [k.place((x, y_, z), ry(a + 180)) for k in Pb]
        dur += [(v @ ry(a + 180).T + V(x, y_, z), n @ ry(a + 180).T, t) for (v, n, t) in Sb]
        sieges.append([round(x, 3), y_, round(z, 3), (a + 180) % 360, 0.495, 0.85])
    O = []
    ob = lambda genre, x, y_, z, **k: O.append(dict(genre=genre, pos=[round(float(x), 3), round(float(y_), 3), round(float(z), 3)], **k))
    for a in (60, 90, 120, 150):
        ob("goutte", *[(q[0], (a - 45) * PENTE_C + 0.7, q[1]) for q in [pol(a, 8.9)]][0])
    for i, c in enumerate(chem[3:7]):
        ob("goutte", c[0], c[1] + 0.8, c[2])
    for (a, y_) in ((355, yb1), (193, yb2), (555, yb3), (575, yb3), (720, yb4), (735, yb4)):
        ob("goutte", pol(a, 8.2)[0], y_ + 0.7, pol(a, 8.2)[1])
    ob("croquis", pol(676, 8.7)[0], yb4 + 1.05, pol(676, 8.7)[1], id=8)
    ob("trouvaille", pol(944, 8.7)[0], yb5 + 1.0, pol(944, 8.7)[1], quete="basile", id=2, si="pigment:jaune")
    ob("pigment", lan[0], yb5 + 1.75, lan[1], couleur="jaune", si="lanterne_prete", sauf="pigment:jaune")
    ob("lanterne_haut", lan[0], yb5 + 1.02, lan[1], angle=10)
    ob("dormeuse", lan[0], yb5, lan[1], angle=10, sauf="pigment:jaune|tache_reveillee")
    ob("point_jaune", lan[0], yb5 + 1.25, lan[1], r=7.0, devant=0.0, sauf="pigment:jaune")      # (ce qui dépasse de lumière, sous elle)
    ob("corde", 0.0, yb5, -6.3, haut=round(yc + 2.6 - yb5, 3))
    ob("flamme", lan[0], yb5 + 1.0, lan[1], si="chapitre5", sauf="lanterne")
    ob("porte", 0.0, 0.0, R - 0.08, angle=180, vers="bourg", taille=1.15)
    ob("tache", -4.2, 0.0, -4.2, si="pigment:jaune")
    ob("tache", pol(560, 8.0)[0], yb3, pol(560, 8.0)[1], si="pigment:jaune")      # (dans la montée : pas avant d'avoir de quoi la battre)
    mob = []
    for (nom, q, y_, x, z, m) in (("roue", roue_dentee(), roue1, 0, 0, dict(type="tour", vit=0.42)), ("roue", roue_dentee(c="d98f62", c2="b06a42"), roue2, 0, 0, dict(type="tour", vit=-0.5))):
        mob.append((nom, q, (x, y_, z), m))
    p1, p2 = pol(618, 7.9), pol(648, 7.9)
    mob.append(("poids", contrepoids(20.0), (p1[0], yb3 - 0.2, p1[1]), dict(type="va", vers=[0, 5.0, 0], duree=9.0, phase=0.0)))
    mob.append(("poids", contrepoids(20.0), (p2[0], yb3 - 0.2, p2[1]), dict(type="va", vers=[0, 5.0, 0], duree=9.0, phase=0.5)))      # (un contrepoids : quand l'un monte, l'autre descend)
    mob.append(("cloche", ([airain.place((0, -(yc + 2.9), 0))], []), (0, yc + 2.9, 0), dict(type="cloche")))      # (elle se balance quand on tire la corde : scripts/objets_lanterne.gd)
    mob.append(("balancier", balancier(8.5), (0, roue2 - 1.0, 2.0), dict(type="pendule", angle=24, duree=3.4)))
    infos = dict(titre="Le clocher de la Lanterne", sieges=sieges, arrivee=[0.0, 0.3, R - 2.4, 180], musique="gris", chemins=dict(trou=chem[:2], pierres=chem[2:7]),
                 paliers=[yb1, roue1, yb2, yb3, yb4, roue2, yb5], lanterne=[round(lan[0], 3), yb5, round(lan[1], 3)], poids=[[round(p1[0], 3), round(p1[1], 3)], [round(p2[0], 3), round(p2[1], 3)]], objets=O, carte=[-11, -11, 11, 11])
    ecrire("clocher", P, dur, infos, mob, fin_)


def solide_(tex, c, f, lo, hi, pas, faces):
    return P_(tex, c, f, lo, hi, pas, faces), maille(f, lo, hi, pas * 2, max(100, faces // 4))


if __name__ == "__main__":
    with ProcessPoolExecutor(2) as ex:
        for f in [ex.submit(g) for g in (galerie, clocher)]:
            f.result()
