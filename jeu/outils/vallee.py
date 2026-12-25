#!/usr/bin/env python3
"""
La Vallée du Miroir, sculptée : un lac rond et très profond, une île au milieu, et le même clocher deux fois, à l'endroit et à l'envers.

    python3 outils/vallee.py           # le lieu
    python3 outils/vallee.py --sol     # la peinture du sol
"""
import math
import sys

import numpy as np

import bati as B
from bati import Piece, Toit, arche, maille, plan_rond, ry, smax
from bourg import P_, bruit2, dist_rue, lisse, lisser_pts
from pays import Pays, monte, points_plateaux, solide, poser_phare, tour_phare
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, onduler, rot, tour, unir

D, Y_EAU = 126.0, -0.6
OBS, BEL, ARBRE = (0.0, -64.0), (-58.0, -8.0), (-28.0, 54.0)
VERT = (-40.0, -50.0)
RUES = [(lisser_pts(p), w) for (p, w) in (
    ([(3, 68), (1.2, 62), (-3, 54), (0, 43), (0, 35)], 1.9), ([(-3, 54), (-14, 56), (-23, 55)], 1.2),
    ([(0, 40), (-20, 34), (-34, 20), (-39, 0), (-32, -22), (-16, -36), (0, -41)], 1.6), ([(0, 40), (20, 34), (34, 20), (39, 0), (32, -22), (16, -36), (0, -41)], 1.6),
    ([(-39, 0), (-46, 5)], 1.3), ([(39, 2), (46, 5)], 1.3), ([(-25, -30), (-33, -38), (-37, -44.6), (-40.4, -48.6)], 1.3),
    ([(35, 18), (45, 28.6), (56, 37.6), (66.5, 44.7), (84, 56.5)], 1.6))]          # le dernier : le col du Grand Pays
COL = (0.83, 0.558)                                        # vers lui, depuis le milieu du lac
# le balcon, tout en haut au sud : on y arrive ; le chemin descend par l'est, en lacet, jusqu'au pré
BALCON, Y_BALCON = (0.0, 97.6, 12.5, 7.2), 17.0            # le milieu, et les deux demi-côtés
DESCENTE = lisser_pts([(0, 98, 17.0), (9, 97.0, 16.9), (17, 93.5, 15.2), (24.5, 88.5, 12.6), (29.5, 81.5, 10.0), (27.0, 74.5, 8.2), (19.0, 71.5, 6.6), (10.0, 71.0, 5.4), (3, 68, 4.9)], 8)
# la crique, au nord-est : le bassin sous la cascade, et le ruisseau jusqu'au lac
BASSIN, RUISSEAU = (47.0, -49.0), lisser_pts([(20, -20), (27, -27.5), (35, -33.5), (43, -41.5), (47, -49)], 8)
A_CHUTE = math.atan2(-49, 47)


def rive(x, z):
    a = np.arctan2(z, x)
    lac = np.hypot(x, z) - (29.0 + 1.1 * np.sin(3 * a + 1) + 0.6 * np.sin(5 * a))
    q = np.arctan2(z - BASSIN[1], x - BASSIN[0])
    ru = np.minimum(dist_rue(x, z, RUISSEAU) - 2.7 - 0.35 * np.sin(x * 0.45 + z * 0.2), np.hypot(x - BASSIN[0], z - BASSIN[1]) - 6.3 - 0.5 * np.sin(3 * q + 1))
    k = np.clip(0.5 + 0.5 * (ru - lac) / 2.5, 0, 1)        # (les deux bords se rejoignent en douceur)
    return ru * (1 - k) + lac * k - 2.5 * k * (1 - k)


def ecart(a, b):                                           # entre deux directions
    return np.abs((a - b + np.pi) % (2 * np.pi) - np.pi)


def long_de(x, z, pts):
    """Un chemin qui monte (x, z, y) : à combien il passe, et sa hauteur là."""
    P = np.array(pts, float)
    d, y = np.full(np.shape(x), 1e9), np.zeros(np.shape(x))
    for a, b in zip(P[:-1], P[1:]):
        ba = b[:2] - a[:2]
        h = np.clip(((x - a[0]) * ba[0] + (z - a[1]) * ba[1]) / (ba @ ba), 0, 1)
        q = np.hypot(x - a[0] - h * ba[0], z - a[1] - h * ba[1])
        y = np.where(q < d, a[2] + h * (b[2] - a[2]), y)
        d = np.minimum(d, q)
    return d, y


# les lampions de la fête du lac : un grand tour du bois (82 mètres ; le jaune reste frais vingt secondes)
LAMPIONS = [(-9.0, 57.8, 200), (-14.5, 68.0, 150), (-26.5, 66.0, 100), (-42.5, 53.0, 60), (-40.0, 41.0, 20), (-29.0, 44.5, 330), (-18.0, 48.0, 270)]
S_ = math.pi / 2                                           # le sud


# les caps et les anses des falaises : (direction en degrés, de combien, sur quelle largeur)
ANSES = [(-66, -13, 0.10), (21, -11, 0.10), (141, -8, 0.08), (-114, -11, 0.09), (68, -5, 0.07), (4, 7, 0.17), (165, 9, 0.12), (-161, 8, 0.10), (-140, 11, 0.12), (-31, 8, 0.10), (117, 8, 0.10), (-90, 4, 0.20), (52, 3, 0.08)]
PICS = [(200, 111, 15, 17), (131, 112, 13, 13), (157, 116, 10, 10), (66, 116, 12, 12), (10, 112, 14, 16), (-17, 116, 10, 9), (-118, 114, 13, 12), (-144, 113, 11, 10), (100, 122, 10, 11)]      # des dents, au-dessus : (direction, distance, rayon, hauteur)
LIBRES = [(*OBS, 15.0), (-62, 32, 7.5), (0, 80, 6), (-65, 1, 5), (68, -9, 5)] + [(x, z, 4.0) for (x, z, _) in LAMPIONS] + [(x, z, 5.0) for (x, z) in ((-57.0, 16.0), (-45.5, -27.0), (-66.0, -24.0))]
RAVINE = lisser_pts([(47, -49), (53, -57), (57, -66), (68, -74), (74, -88), (96, -100), (120, -120)], 6)


def paroi(x, z):
    """Les falaises : à combien on est derrière leur pied, la première marche, la corniche, la deuxième marche."""
    r, a = np.hypot(x, z), np.arctan2(z, x)
    g = lambda c, l: np.exp(-(ecart(a, c) / l) ** 2)
    pied = 81.5 + 1.6 * np.sin(5 * a + 2.0) + 1.3 * np.sin(9 * a + 0.5) + 0.8 * np.sin(17 * a) + sum(k * g(math.radians(c), l) for (c, k, l) in ANSES)
    pied = pied + 3.5 * g(S_ + 0.02, 0.24) - 5.0 * g(A_CHUTE, 0.10)
    b = r - pied + 1.9 * bruit2(x, z, 16.0, 21) + 0.6 * bruit2(x, z, 5.0, 22)
    for (px, pz, R) in LIBRES:                               # rien ne tombe sur ce qui est déjà là
        b = np.minimum(b, np.hypot(x - px, z - pz) - R)
    h1 = 9.6 + 2.0 * np.sin(2 * a + 0.4) + 1.6 * np.sin(5 * a + 1.0)
    corn = np.clip(6.0 + 3.4 * np.sin(3 * a + 2.6) + 2.4 * np.sin(8 * a), 0.8, 14) * (1 - 0.35 * g(S_, 0.5)) + 2.0 * g(S_, 0.5) + 3.0 * g(A_CHUTE, 0.12)
    h2 = 12.0 + 2.6 * np.sin(3 * a + 2.0) + 1.8 * np.sin(7 * a + 0.3) - 4.5 * g(-S_, 0.55)
    return b, h1, corn, h2


def relief(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float)
    r, a = np.hypot(x, z), np.arctan2(z, x)
    y = 1.3 + 0.35 * np.sin(x / 8.0 + 0.8) * np.cos(z / 9.0) + 0.12 * np.sin(x / 3.3 + z / 4.1)
    y = y + 3.6 * lisse(46, 76, z) + 4.8 * lisse(36, 56, -z) * lisse(60, 25, np.abs(x)) + 2.0 * lisse(42, 58, x) * lisse(-20, 4, z + 14 * lisse(60, 40, x))
    y = y + 7.6 * lisse(12.6, 9.2, np.hypot(x - BEL[0], z - BEL[1]) + 0.6 * np.sin(np.arctan2(x - BEL[0], z - BEL[1]) * 4))
    b, h1, corn, h2 = paroi(x, z)
    col = dist_rue(x, z, RUES[-1][0])                      # le col : le rocher s'avance des deux côtés du chemin, et se resserre sur la barrière
    b = b + 9.0 * lisse(17, 5, col) * lisse(62, 76, r)
    c2 = corn * (1 - 0.8 * lisse(17, 8, col))
    f = b - 4.2 - c2 - 5.0                                  # derrière la deuxième marche, la montagne continue
    m = h1 * lisse(0, 4.2, b) + 1.1 * lisse(4.2, 4.2 + c2, b) + h2 * lisse(4.2 + c2, 9.2 + c2, b)
    m = m + (0.30 * np.clip(f, 0, 60) + 2.2 * bruit2(x, z, 26.0, 23) * lisse(0, 12, f)) * (1 - 0.55 * np.exp(-(ecart(a, -S_) / 0.7) ** 2))
    m = m + 0.35 * bruit2(x, z, 7.0, 24) * lisse(3, 6, b)
    for (c, d, R, h) in PICS:
        q = np.hypot(x - d * math.cos(math.radians(c)), z - d * math.sin(math.radians(c))) + 1.8 * bruit2(x, z, 9.0, 27)
        m = m + h * (0.72 * lisse(R, R * 0.62, q) + 0.28 * lisse(R * 0.6, R * 0.25, q)) * lisse(2, 8, f)
    y = y + m * lisse(2.3, 6.6, col)
    # le balcon, taillé dans la falaise
    d, yd = long_de(x, z, DESCENTE)
    qx, qz = np.abs(x - BALCON[0]) - BALCON[2] + 2.5, np.abs(z - BALCON[1]) - BALCON[3] + 2.5
    t = np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0) - 2.5 + 0.35 * bruit2(x, z, 6.0, 25)
    w = lisse(2.6, 0.0, t)
    y = y * (1 - w) + Y_BALCON * w
    w = lisse(4.8, 2.2, d) * (1 - w)
    y = y * (1 - w) + (yd + 0.05 * bruit2(x, z, 4.0, 26)) * w
    # la chute d'eau a creusé une gouttière dans le rocher
    y = y - 1.4 * lisse(3.6, 1.8, dist_rue(x, z, RAVINE)) * lisse(0.5, 5, b)
    d = rive(x, z)
    return y * lisse(-0.6, 5.0, d) - 5.6 * lisse(1.0, -7.0, d) - 30.0 * lisse(-12.5, -17.0, d) * (r < 40)


def masques_bois(x, z):
    return masques(x, z, RUES[:-1])


def masques(x, z, rues=RUES):
    n = 0.30 * bruit2(x, z, 2.6, 1) + 0.18 * bruit2(x, z, 1.0, 2)
    pave = np.minimum(np.hypot(x - OBS[0], z - OBS[1]) - 11.0, dist_rue(x, z, [(0, -41), (0, -58)]) - 2.4)
    pave = np.minimum(pave, np.maximum(np.abs(x - BALCON[0]) - 7.5, np.abs(z - 98.0) - 4.6))
    terre = np.min([dist_rue(x, z, p) - w for (p, w) in rues] + [dist_rue(x, z, [q[:2] for q in DESCENTE]) - 1.7], axis=0)
    return pave + n * 0.6, terre + n, rive(x, z) - 1.9 + n


# ------------------------------------------------------------------------------------------------ les bâtiments
def clocher(envers=False):
    fut = tour([(-2.0, 3.7), (0, 3.5), (0.9, 3.1), (19.3, 2.75), (19.9, 3.25), (20.5, 3.25), (20.6, 3.0)])
    haut = tour([(20.3, 3.0), (24.6, 3.05)])
    vide = unir(*[lambda p, a=a: arche(2.5, 3.4, -4, 4)((p - V(0, 20.62, 0)) @ ry(a)) for a in (0, 90)])
    creux = tour([(2.0 if envers else 20.62, 2.25), (24.4, 2.3)])
    corps = lambda p: np.maximum(np.maximum(np.minimum(fut(p), haut(p)), -vide(p)), -creux(p))
    T = Toit("cone", 3.0, 3.0, 24.3, 7.4, 0.75, 1.35)
    ft = T.champ()
    P = [P_("pierre", "f0dfbd", corps, (-4, -2, -4), (4, 24.7, 4), 0.14, 5200)]
    v, n, t = maille(ft, (-4.2, 23.6, -4.2), (4.2, 32.6, 4.2), 0.13, 2000)
    P.append(Piece("tuile", "5a7fc4", v, n, t, T.uv(v)))
    P.append(P_("uni", "e6b23c", unir(boudin((0, 31, 0), (0, 32.8, 0), 0.07), boule((0, 32.0, 0), 0.22), boule((0, 32.8, 0), 0.12)), (-0.4, 30.8, -0.4), (0.4, 33.1, 0.4), 0.05, 300))
    for (y, r) in ((1.1, 3.14), (10.0, 2.98), (16.2, 2.85)):
        P.append(P_("uni", "f9efdb", anneau((0, y, 0), r, 0.15), (-3.6, y - 0.3, -3.6), (3.6, y + 0.3, 3.6), 0.09, 700))
    for i, y in enumerate((4.0, 7.4, 12.6)):
        for a in (45 + 60 * i, 225 + 60 * i):
            P += [k.place(V(*ry(a) @ V(0, y, 3.05 - 0.018 * y)), ry(a)) for k in B.fenetre(volets=False, fleurs=False, cadre="d8c39c")]
    if not envers:
        P.append(P_("uni", "e0a838", lambda p: np.maximum(tour([(22.6, 0.85), (22.8, 0.78), (23.4, 0.55), (23.9, 0.35), (24.1, 0.1)])(p), -tour([(22, 0.72), (22.7, 0.68), (23.4, 0.42)])(p)), (-1, 22.4, -1), (1, 24.3, 1), 0.06, 700))
    S = [maille(corps, (-4, -2, -4), (4, 24.7, 4), 0.21, 3200), maille(ft, (-4.2, 23.6, -4.2), (4.2, 32.6, 4.2), 0.3, 500)]
    if envers:                                             # le même, retourné comme dans un miroir
        m = V(1, -1, 1)
        P = [Piece(k.tex, k.couleur, k.v * m, k.n * m, k.t[:, [0, 2, 1]], k.uv) for k in P]
        S = [(v * m, n * m, t[:, [0, 2, 1]]) for (v, n, t) in S]
    return P, S


def autour(n, f, a0=0.0):                                  # la même forme, n fois autour de l'axe
    pas = 2 * math.pi / n
    def g(p):
        a, r = np.arctan2(p[:, 0], p[:, 2]) - a0, np.hypot(p[:, 0], p[:, 2])
        a = (a + pas / 2) % pas - pas / 2
        return f(np.stack([r * np.sin(a), p[:, 1], r * np.cos(a)], 1))
    return g


def grande_baie(l, h, cadre="fbf3e2", barre="e0a838"):
    """Une haute fenêtre en arc, avec ses petits carreaux dorés."""
    fc = lambda p: smax(arche(l + 0.44, h + 0.22, -0.35, 0.20)(p), -arche(l, h, -0.8, 0.8)(p), 0.05)
    app = boite((0, -0.14, 0.12), (l / 2 + 0.42, 0.14, 0.24), 0.05)
    cle = boite((0, h + 0.10, 0.10), (0.16, 0.26, 0.20), 0.06)
    croix = unir(*[boite((x, h / 2, 0.02), (0.032, h * 0.55, 0.035), 0.01) for x in (-l / 6, l / 6)], *[boite((0, y, 0.02), (l * 0.52, 0.032, 0.035), 0.01) for y in np.arange(0.62, h, 0.62)])
    e = (l / 2 + 0.6, h + 0.5, 0.5)
    return [Piece("uni", cadre, *B.fin(unir(fc, app, cle), (-e[0], -0.4, -0.45), e, 0.055, 1300)), Piece("uni", barre, *B.fin(lambda p: np.maximum(croix(p), arche(l + 0.02, h + 0.01, -0.4, 0.4)(p)), (-e[0], -0.1, -0.1), (e[0], h + 0.1, 0.15), 0.05, 900)),
            Piece("verre", "9fdcf4", *B.fin(arche(l + 0.04, h + 0.02, -0.2, 0.0), (-l / 2 - 0.2, -0.05, -0.25), (l / 2 + 0.2, h + 0.1, 0.05), 0.08, 160))]


BLOCS = ((62, 1.6, 1.25), (86, 3.4, 1.15))                 # l'escalier de pierres, sur le côté : par là, on monte sur la terrasse
TOURELLE = (6.55 * math.sin(math.radians(118)), 6.55 * math.cos(math.radians(118)))


def observatoire():
    """Une salle ronde aux grandes fenêtres, une terrasse à balustrade, la coupole et sa lunette. La hauteur de la terrasse, les pierres et le verre de la lunette ne bougent pas (scripts/objets_vallee.gd)."""
    R, YT = 7.2, 5.4
    q = lambda p: np.hypot(p[:, 0], p[:, 2])
    bas = lambda p: smax(q(p) - R, np.maximum(p[:, 1] - YT, -2 - p[:, 1]), 0.10)
    P = [P_("crepi", "f8ecd2", lambda p: smax(q(p) - R, np.maximum(p[:, 1] - YT + 0.1, 0.8 - p[:, 1]), 0.10), (-7.6, 0.6, -7.6), (7.6, 5.6, 7.6), 0.16, 2000)]
    # le soubassement : deux rangs de grosses pierres, puis un bandeau
    rang = lambda y, a0: autour(26, boite((0, y, R + 0.02), (0.80, 0.33, 0.20), 0.13), a0)
    P += [P_("pierre", "d2c4ae", lambda p: np.minimum(rang(0.02, 0)(p), rang(0.72, math.pi / 26)(p)), (-7.7, -0.5, -7.7), (7.7, 1.2, 7.7), 0.12, 4200),
          P_("pierre", "b7aa9a", lambda p: smax(q(p) - R - 0.06, np.maximum(p[:, 1] - 1.0, -2 - p[:, 1]), 0.05), (-7.6, -2, -7.6), (7.6, 1.2, 7.6), 0.2, 700),
          P_("uni", "fdf6e6", unir(anneau((0, 1.14, 0), R + 0.02, 0.13), lambda p: smax(np.abs(q(p) - R - 0.16) - 0.30, np.abs(p[:, 1] - 5.22) - 0.17, 0.05), lambda p: smax(np.abs(q(p) - R - 0.05) - 0.20, np.abs(p[:, 1] - 4.92) - 0.10, 0.04)), (-7.9, 0.9, -7.9), (7.9, 5.6, 7.9), 0.10, 4200),
          P_("uni", "fdf6e6", autour(40, boite((0, 4.99, R + 0.18), (0.14, 0.12, 0.18), 0.03)), (-7.7, 4.8, -7.7), (7.7, 5.2, 7.7), 0.085, 2400),
          P_("uni", "fdf6e6", autour(8, unir(boite((0, 3.0, R - 0.02), (0.30, 1.95, 0.14), 0.06), boite((0, 1.35, R), (0.40, 0.22, 0.22), 0.07), boite((0, 4.72, R), (0.40, 0.16, 0.22), 0.06)), math.pi / 8), (-7.6, 1.0, -7.6), (7.6, 5.0, 7.6), 0.10, 3600)]
    P.append(P_("pierre", "e2d3b8", lambda p: smax(q(p) - R + 0.02, np.abs(p[:, 1] - YT + 0.05) - 0.05, 0.02), (-7.4, 5.2, -7.4), (7.4, 5.5, 7.4), 0.2, 500))
    for i in range(1, 8):
        if i != 3:
            P += [k.place(V(*ry(45 * i) @ V(0, 1.55, R - 0.02)), ry(45 * i)) for k in grande_baie(1.75, 2.95)]
    P += [k.place((0, 0, R)) for k in B.porte(l=1.5, h=2.6, bois="4a6f9c")[:-1]]
    P.append(P_("uni", "e0a838", etoile((0, 3.75, R + 0.12), 0.52, 0.10), (-0.7, 3.1, R - 0.1), (0.7, 4.4, R + 0.4), 0.045, 260))
    # la balustrade, ouverte là où l'on monte
    def ouvert(p, m=0.0):                                  # négatif dans l'ouverture, du côté des pierres
        a = (np.degrees(np.arctan2(p[:, 0], p[:, 2])) - 84 + 180) % 360 - 180
        return (np.abs(a) - 15.5 + m) * 0.11
    tx, tz = TOURELLE
    hors = lambda p: np.minimum(ouvert(p), np.hypot(p[:, 0] - tx, p[:, 2] - tz) - 1.72)
    RB = R - 0.18
    fut = [(5.40, 0.13), (5.50, 0.13), (5.54, 0.07), (5.72, 0.135), (5.92, 0.075), (6.06, 0.07), (6.10, 0.12), (6.16, 0.12)]
    P += [P_("uni", "fdf6e6", lambda p: np.maximum(autour(46, tour(fut, c=(0, 0, RB)))(p), -hors(p)), (-7.5, 5.35, -7.5), (7.5, 6.2, 7.5), 0.066, 6800),
          P_("uni", "fdf6e6", lambda p: np.maximum(smax(np.abs(q(p) - RB) - 0.20, np.abs(p[:, 1] - 6.24) - 0.09, 0.05), -hors(p)), (-7.5, 6.0, -7.5), (7.5, 6.5, 7.5), 0.09, 2400)]
    bornes = [math.radians(84 + s * 16.6) for s in (-1, 1)] + [math.radians(a) for a in (22, -22, 158, 202, 246, 292)]
    P.append(P_("uni", "fdf6e6", unir(*[lambda p, a=a: unir(boite((0, 5.86, 0), (0.24, 0.50, 0.24), 0.05), boule((0, 6.58, 0), 0.25))((p - V(RB * math.sin(a), 0, RB * math.cos(a))) @ ry(math.degrees(a))) for a in bornes]), (-7.6, 5.3, -7.6), (7.6, 6.95, 7.6), 0.085, 2600))
    garde = lambda p: np.maximum(smax(np.abs(q(p) - RB) - 0.16, np.maximum(p[:, 1] - 6.30, 5.2 - p[:, 1]), 0.04), -hors(p))
    # le tambour, bleu pâle, avec ses œils-de-bœuf, et la coupole
    ht = tour([(5.0, 4.3), (8.2, 4.2), (8.35, 4.55), (8.75, 4.62), (8.9, 4.5), (9.0, 4.2)])
    P += [P_("crepi", "bfdcea", tour([(5.0, 4.3), (8.3, 4.2)]), (-4.8, 5.2, -4.8), (4.8, 8.4, 4.8), 0.14, 900), P_("uni", "fdf6e6", unir(tour([(8.15, 4.2), (8.32, 4.52), (8.76, 4.62), (8.9, 4.5), (9.0, 4.2)]), anneau((0, 5.55, 0), 4.28, 0.17)), (-5, 5.2, -5), (5, 9.2, 5), 0.10, 2200)]
    for i in range(8):
        P += [k.place(V(*ry(45 * i + 22.5) @ V(0, 7.0, 4.22)), ry(45 * i + 22.5)) for k in B.oculus(r=0.46, cadre="fdf6e6")]
    fente = boite((0, 12.0, 4.0), (0.80, 3.4, 4.2), 0.1)
    boule_ = lambda p, r: np.sqrt(p[:, 0] ** 2 + p[:, 2] ** 2 + ((p[:, 1] - 8.9) * 1.03) ** 2) - r
    dome = lambda p: np.maximum(smax(boule_(p, 4.25), 8.85 - p[:, 1], 0.1), -fente(p))
    v, n, t = maille(dome, (-4.6, 8.7, -4.6), (4.6, 13.6, 4.6), 0.11, 3200)
    P.append(Piece("tuile", "4a78c0", v, n, t, np.column_stack([np.arctan2(v[:, 0], v[:, 2]) * 8 / 6.2832, np.arctan2(np.hypot(v[:, 0], v[:, 2]), v[:, 1] - 8.9) * 4.2 / 3.4])))
    cotes = lambda p: np.maximum(np.maximum(autour(12, lambda k: np.abs(k[:, 0]) - 0.085, math.pi / 12)(p), np.abs(boule_(p, 4.27)) - 0.09), np.maximum(8.9 - p[:, 1], -boite((0, 12, 4), (1.0, 3.6, 4.4), 0.1)(p)))
    levre = lambda p: np.maximum(np.maximum(np.abs(boite((0, 12.0, 4.0), (0.92, 3.5, 4.3), 0.1)(p)) - 0.10, np.abs(boule_(p, 4.26)) - 0.17), 9.0 - p[:, 1])
    P += [P_("uni", "e6b23c", unir(cotes, levre), (-4.7, 8.8, -4.7), (4.7, 13.7, 4.7), 0.085, 4200), P_("uni", "e6b23c", unir(anneau((0, 9.02, 0), 4.32, 0.14), boule((0, 13.2, -0.6), 0.26), boudin((0, 13.2, -0.6), (0, 14.3, -0.75), 0.07, 0.03), boule((0, 13.85, -0.69), 0.13)), (-4.7, 8.8, -4.7), (4.7, 14.5, 4.7), 0.085, 2600)]
    # la lunette : trois tubes de cuivre qui s'emboîtent, des bagues, un petit viseur dessus
    A_, Z_ = V(0, 9.8, 0.6), V(0, 13.66, 6.45)
    d = (Z_ - A_) / np.linalg.norm(Z_ - A_)
    L = float(np.linalg.norm(Z_ - A_))
    le = lambda u, x=0.0, h=0.0: tuple(A_ + d * u + V(x, d[2] * h, -d[1] * h))
    def tube(u0, u1, r):
        c0, c1 = V(*le(u0)), V(*le(u1))
        def f(p):
            w = p - (c0 + c1) / 2
            s = w @ d
            return smax(np.linalg.norm(w - s[:, None] * d, axis=1) - r, np.abs(s) - (u1 - u0) / 2, 0.05)
        return f
    cuivre = unir(tube(0.0, 2.9, 0.52), tube(2.6, 5.2, 0.66), tube(4.9, L - 0.35, 0.82))
    bagues = unir(tube(2.5, 2.8, 0.74), tube(4.75, 5.1, 0.92), tube(L - 0.75, L - 0.05, 0.98), tube(3.7, 3.85, 0.73))
    vis = unir(boudin(le(3.2, 0, 1.12), le(5.9, 0, 1.12), 0.15), boudin(le(5.7, 0, 1.12), le(6.1, 0, 1.12), 0.21), *[boudin(le(u, 0, 0.5), le(u, 0, 1.1), 0.06) for u in (3.6, 5.4)])
    creux = tube(L - 0.22, L + 1, 0.80)
    lun = unir(cuivre, bagues)
    lo, hi = (-1.2, 9.0, -0.4), (1.2, 15.2, 7.4)
    P += [P_("uni", "c9703f", lambda p: np.maximum(cuivre(p), -creux(p)), lo, hi, 0.09, 1500), P_("uni", "e6b23c", lambda p: np.maximum(np.minimum(bagues(p), vis(p)), -creux(p)), lo, hi, 0.075, 2200),
          P_("verre", "9fdcf4", lambda p: np.maximum(tube(L - 0.6, L + 0.4, 0.84)(p), np.linalg.norm(p - V(*le(L - 2.75)), axis=1) - 2.70), lo, hi, 0.07, 400)]
    # la tourelle de l'escalier : son toit pointu, sa girouette en étoile
    c = V(tx, 0, tz)
    ft = lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - 1.62 + 0.02 * p[:, 1] * 0.2, np.maximum(p[:, 1] - 9.4, -2 - p[:, 1]), 0.08)
    T = Toit("cone", 1.6, 1.6, 9.3, 3.5, 0.45, 1.35)
    tt = [P_("crepi", "f8ecd2", ft, (-1.9, -2, -1.9), (1.9, 9.6, 1.9), 0.12, 1300), P_("uni", "fdf6e6", unir(anneau((0, 5.4, 0), 1.62, 0.13), anneau((0, 9.2, 0), 1.60, 0.15), anneau((0, 1.14, 0), 1.64, 0.13)), (-2, 0.9, -2), (2, 9.5, 2), 0.08, 1100)]
    v, n, t = maille(T.champ(), (-2.4, 8.9, -2.4), (2.4, 13.2, 2.4), 0.10, 1300)
    tt.append(Piece("tuile", "4a78c0", v, n, t, T.uv(v)))
    tt.append(P_("uni", "e6b23c", unir(boudin((0, 12.3, 0), (0, 14.3, 0), 0.055), boule((0, 12.75, 0), 0.17), boudin((-0.75, 13.6, 0), (0.75, 13.6, 0), 0.045), etoile((0, 14.55, 0), 0.42, 0.06), lambda p: smax(np.abs(p[:, 0] + 0.80) + np.abs(p[:, 1] - 13.6) - 0.20, np.abs(p[:, 2]) - 0.04, 0.02)), (-1.2, 12.2, -0.5), (1.2, 15.1, 0.5), 0.045, 900))
    for (a, y) in ((30, 2.6), (118, 6.7), (200, 6.7), (100, 3.4)):
        tt += [k.place(V(*ry(a) @ V(0, y, 1.58)), ry(a)) for k in B.fenetre(l=0.55, h=1.15, volets=False, fleurs=False, cadre="fdf6e6")]
    P += [k.place(c) for k in tt]
    # les pierres : par là, on monte
    S = []
    for (a, y, r) in BLOCS:
        f = lambda p, a=a, y=y, r=r: smax(np.hypot(p[:, 0] - 8.3 * math.sin(math.radians(a)), p[:, 2] - 8.3 * math.cos(math.radians(a))) - r + 0.04 * np.abs(np.sin(p[:, 1] * 3.6)) , np.maximum(p[:, 1] - y, -2 - p[:, 1]), 0.12)
        k = solide("pierre", "dccbae", f, (5, -2, -2), (10.4, y + 0.2, 6), 0.11, 800)
        P.append(k[0])
        S.append(k[1])
    corps = unir(bas, ht, dome, lun, garde, lambda p: ft(p - c), lambda p: T.champ()(p - c))
    return P, S + [maille(corps, (-8.4, -2, -8.4), (8.6, 15, 8.4), 0.21, 6200)]


def etoile(c, r, e, n=5):
    """Une étoile plate, debout, face à +z."""
    c = V(*c)
    def f(p):
        k = p - c
        a = np.arctan2(k[:, 0], k[:, 1])
        q = np.hypot(k[:, 0], k[:, 1])
        s = 2 * math.pi / n
        a = np.abs((a + s / 2) % s - s / 2)
        # la droite qui joint une pointe à un creux
        x, y = q * np.sin(a), q * np.cos(a)
        bx, by = 0.45 * r * math.sin(s / 2), 0.45 * r * math.cos(s / 2)
        nx, ny = r - by, bx
        l = math.hypot(nx, ny)
        return smax((x * nx + (y - r) * ny) / l, np.abs(k[:, 2]) - e, 0.03)
    return f


def cadran():
    """Un cadran solaire, sur son pied."""
    pied = tour([(-0.5, 0.55), (0.12, 0.55), (0.16, 0.36), (0.3, 0.26), (0.75, 0.20), (0.92, 0.42), (1.0, 0.66), (1.06, 0.66)])
    heures = autour(12, boite((0, 1.08, 0.52), (0.022, 0.02, 0.09), 0.01))
    style = lambda p: smax(smax(np.abs(p[:, 0]) - 0.03, 1.02 - p[:, 1], 0.01), smax((p[:, 1] - 1.05) - (0.45 - p[:, 2]) * 0.75, -p[:, 2] - 0.35, 0.01), 0.01)
    f = lambda p: pied(p)
    return [P_("pierre", "e6dcc8", f, (-0.8, -0.5, -0.8), (0.8, 1.2, 0.8), 0.05, 1100), P_("uni", "e0a838", unir(heures, style, anneau((0, 1.06, 0), 0.64, 0.035)), (-0.8, 1.0, -0.8), (0.8, 1.75, 0.8), 0.03, 1300)], [maille(f, (-0.8, -0.5, -0.8), (0.8, 1.2, 0.8), 0.09, 220)]


# ------------------------------------------------------------------------------------------------ les falaises, le balcon
def contrefort(graine=0, h=18.0):
    """De grands piliers de roche collés à la falaise, de hauteurs différentes, avec un chapeau d'herbe chacun. Le devant est vers +z."""
    g = np.random.default_rng(100 + graine)
    n = 4 + graine % 2
    X = np.linspace(-1, 1, n) * (2.0 + 0.9 * n) + g.uniform(-0.7, 0.7, n)
    K = []
    for i, x in enumerate(X):
        k = 1 - 0.55 * abs(x) / (2.0 + 0.9 * n) + g.uniform(-0.10, 0.10)
        K.append((x, g.uniform(-1.6, 0.9) - 1.0 * abs(x) / 6, g.uniform(2.1, 3.1), h * max(0.30, k), g.uniform(0, 6.28, 3), g.uniform(-0.05, 0.05, 2)))
    def un(p, c):
        x, z, r, y1, f, pen = c
        dx, dz = p[:, 0] - x - pen[0] * p[:, 1], p[:, 2] - z - pen[1] * p[:, 1] + 0.07 * np.maximum(p[:, 1], 0)
        a = np.arctan2(dx, dz)
        t = np.clip(p[:, 1] / y1, 0, 1)
        R = r * (1.22 - 0.30 * t ** 0.8) * (1 + 0.10 * np.sin(3 * a + f[0]) + 0.05 * np.sin(5 * a + f[1])) + 0.16 * np.abs(np.sin(p[:, 1] * 0.62 + f[2] + 0.5 * np.sin(a))) ** 0.7 * 2.0 - 0.18
        return smax((np.hypot(dx, dz) - R) * 0.85, np.maximum(p[:, 1] - y1, -4 - p[:, 1]), 0.30)
    F = lambda p: np.min([un(p, c) for c in K], axis=0)
    def herbe(p):
        d = np.full(len(p), 1e9)
        for c in K:
            q = un(p, c[:3] + (c[3] + 3,) + c[4:])          # (le même contour, plus haut : l'herbe déborde un peu)
            a = np.arctan2(p[:, 0] - c[0], p[:, 2] - c[1])
            d = np.minimum(d, smax(q - 0.14, np.abs(p[:, 1] - c[3] + 0.10 + 0.10 * np.sin(6 * a + c[4][0])) - 0.26, 0.14))
        return d
    e = 2.0 + 0.9 * n + 4.2
    A = solide("roche", "d8b690", F, (-e, -4, -6), (e, h * 1.15, 5.5), 0.40, 2600, 0.6)
    return [A[0], P_("uni", "86bf4a", herbe, (-e, h * 0.2, -6), (e, h * 1.15 + 0.6, 5.5), 0.24, 1500)], [A[1]]


def grande_arche(l=12.0, h=8.5):
    """Une arche que le vent a creusée ; de l'herbe et des lianes dessus. On passe dessous."""
    pts = [(-l / 2 - 0.6, -2.5, 0), (-l / 2 - 0.2, h * 0.30, 0.1), (-l * 0.43, h * 0.62, 0.2), (-l * 0.27, h * 0.90, 0.1), (0, h, 0), (l * 0.27, h * 0.92, -0.1), (l * 0.42, h * 0.66, -0.1), (l / 2, h * 0.32, 0.1), (l / 2 + 0.7, -2.5, 0.2)]
    R = [2.5, 1.75, 1.45, 1.20, 1.05, 1.15, 1.40, 1.80, 2.6]
    f0 = onduler(chemin(pts, R), 0.22, 1.1, 5)
    f = lambda p: f0(p) - 0.10 * np.abs(np.sin(p[:, 1] * 1.3 + 0.4 * p[:, 0]))
    ar = chemin([(x, y, z) for (x, y, z) in pts[2:7]], R[2:7])
    def mousse(p):
        haut = np.interp(p[:, 0], [q[0] for q in pts], [q[1] for q in pts]) + np.interp(p[:, 0], [q[0] for q in pts], R) * 0.42 + 0.16 * np.sin(p[:, 0] * 3.1) + 0.12 * np.sin(p[:, 0] * 5.3 + p[:, 2] * 2)
        return smax(f(p) - 0.13, haut - p[:, 1], 0.12)
    e = l / 2 + 3.4
    A = solide("roche", "dcbb95", f, (-e, -2.6, -3), (e, h + 1.8, 3.2), 0.20, 3000, 0.34)
    g = np.random.default_rng(4)
    L = []
    for i in range(9):                                      # les lianes
        x = g.uniform(-0.36, 0.36) * l
        y0 = float(np.interp(x, [q[0] for q in pts], [q[1] for q in pts]))
        z0, lg = g.uniform(-0.7, 0.8), g.uniform(0.9, 2.4)
        for k in range(int(lg / 0.24)):
            L.append((V(x + 0.10 * math.sin(k * 0.9 + i), y0 - 0.85 - 0.24 * k, z0 + 0.06 * math.cos(k + i)), V(g.normal(0, 0.5), 0.3, 1), V(g.normal(0, 0.5), -1, 0.2), B.FEUILLE * (1, g.uniform(0.13, 0.20)), 0.03))
    return [A[0], P_("uni", "86bf4a", mousse, (-l * 0.47, h * 0.5, -3), (l * 0.47, h + 2, 3.2), 0.16, 1700), Piece("uni", "6fb044", *B.lentilles(L))], [A[1]]


def porche():
    """L'encadrement du tableau de sortie : une petite façade de pierre, deux colonnes, un auvent de tuiles. Le tableau (3,6 sur 2,7) se pose en z = 0,06 ; le devant est vers +z."""
    mur = lambda p: smax(plan_rond(3.5, 1.3, 0.35)(p[:, 0], p[:, 2] + 1.25), np.maximum(p[:, 1] - 5.0, -1.5 - p[:, 1]), 0.10)
    niche = boite((0, 2.35, 0.2), (1.98, 1.55, 0.18), 0.05)
    plinthe = boite((0, 0.10, 0.20), (3.8, 0.24, 0.9), 0.08)
    cols = unir(*[tour([(0.30, 0.40), (0.62, 0.40), (0.72, 0.30), (3.90, 0.25), (4.02, 0.36), (4.35, 0.42)], c=(s * 2.75, 0, 0.55)) for s in (-1, 1)])
    lint = boite((0, 4.52, 0.10), (3.55, 0.22, 0.85), 0.07)
    T = Toit("croupe", 3.2, 1.15, 4.70, 1.9, 0.45, 1.15)
    dec = lambda p: p - V(0, 0, -0.35)
    P = [P_("pierre", "e2d2b4", lambda p: smax(mur(p), -niche(p), 0.04), (-3.9, -1.5, -2.8), (3.9, 5.2, 0.4), 0.12, 2200), P_("pierre", "cdbfa8", plinthe, (-4.0, -0.4, -0.9), (4.0, 0.5, 1.3), 0.10, 700),
         P_("uni", "fbf1dc", unir(cols, lint), (-3.8, 0.2, -0.9), (3.8, 4.9, 1.2), 0.075, 3000)]
    or_ = lambda p: smax(smax(np.maximum(np.abs(p[:, 0]) - 2.02, np.abs(p[:, 1] - 2.35) - 1.57), -np.maximum(np.abs(p[:, 0]) - 1.78, np.abs(p[:, 1] - 2.35) - 1.33), 0.05), np.abs(p[:, 2] - 0.06) - 0.12, 0.05)
    P.append(P_("uni", "e0a92e", or_, (-2.2, 0.6, -0.2), (2.2, 4.1, 0.3), 0.055, 1200))
    v, n, t = maille(T.champ(), (-4.2, 4.3, -2.2), (4.2, 7.2, 2.2), 0.13, 1500)
    P.append(Piece("tuile", "4f9a8a", v + V(0, 0, -0.35), n, t, T.uv(v)))
    return P, [maille(unir(mur, plinthe, cols, lint), (-4.0, -1.5, -2.8), (4.0, 5.2, 1.4), 0.17, 1800), maille(lambda p: T.champ()(p + V(0, 0, 0.35)), (-4.2, 4.3, -2.6), (4.2, 7.2, 1.8), 0.3, 400)]


def murette(l=4.0, fleurs=0):
    """Un petit mur de pierres, à hauteur de coude, bombé dessus."""
    g = np.random.default_rng(int(l * 10) + fleurs)
    F = []
    for k in range(3):
        n = max(2, int(l / 0.75))
        for i in range(n + k % 2):
            x = -l / 2 + (i + 0.5 - 0.5 * (k % 2)) * l / n
            a, b = max(-l / 2, x - l / n / 2), min(l / 2, x + l / n / 2)
            if b - a > 0.15:
                F.append(boite(((a + b) / 2, 0.12 + 0.26 * k, g.uniform(-0.02, 0.02)), ((b - a) / 2 + 0.01, 0.145, 0.24 + g.uniform(-0.02, 0.03)), 0.07))
    cap = lambda p: smax(np.abs(p[:, 0]) - l / 2 - 0.08, np.maximum(np.abs(p[:, 2]) - 0.33, np.maximum(p[:, 1] - 0.93 + 0.5 * p[:, 2] ** 2, 0.76 - p[:, 1])), 0.05)
    noyau = boite((0, 0.1, 0), (l / 2 - 0.05, 0.70, 0.20), 0.05)
    e = (l / 2 + 0.3, 1.1, 0.5)
    return [P_("pierre", "d3c3a6", unir(*F, noyau), (-e[0], -0.6, -e[2]), e, 0.06, int(420 * l)), P_("pierre", "eadfc8", cap, (-e[0], 0.6, -e[2]), e, 0.07, int(130 * l))], [maille(boite((0, 0.2, 0), (l / 2, 0.74, 0.30), 0.05), (-e[0], -0.7, -e[2]), e, 0.14, 160)]


def belvedere():
    pod = lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - 4.4, np.maximum(p[:, 1] - 0.45, -1.5 - p[:, 1]), 0.1)
    socle = lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - 1.9, np.maximum(p[:, 1] - 0.95, -p[:, 1]), 0.08)
    cols = unir(*[tour([(0.3, 0.42), (0.7, 0.4), (0.85, 0.28), (5.2, 0.25), (5.4, 0.42), (5.8, 0.42)], c=(3.8 * math.cos(a), 0, 3.8 * math.sin(a))) for a in np.arange(8) * 0.7854])
    T = Toit("cone", 4.0, 4.0, 5.7, 3.4, 0.7, 1.3)
    P = [P_("pierre", "e9dcc3", unir(pod, socle), (-4.8, -1.5, -4.8), (4.8, 1.1, 4.8), 0.11, 1600), P_("uni", "f9efdb", cols, (-4.5, 0.2, -4.5), (4.5, 6, 4.5), 0.09, 3600)]
    v, n, t = maille(T.champ(), (-5.2, 5.0, -5.2), (5.2, 9.8, 5.2), 0.13, 1900)
    return P + [Piece("tuile", "4f9a8a", v, n, t, T.uv(v))], [maille(unir(pod, socle, cols), (-4.8, -1.5, -4.8), (4.8, 6, 4.8), 0.17, 2400), maille(T.champ(), (-5.2, 5.0, -5.2), (5.2, 9.8, 5.2), 0.3, 500)]


def voliere(r=4.0, h=10.0, l=3.0, hp=4.1):
    """Une cage à oiseaux de dix mètres. Le devant (+z) reste ouvert : c'est là qu'on met la grille."""
    n, y1 = 28, 6.6
    pas = 2 * math.pi / n
    devant = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - l / 2, p[:, 1] - hp), -p[:, 2])
    def barres(p):
        a = np.arctan2(p[:, 0], p[:, 2])
        a = (a + pas / 2) % pas - pas / 2
        q = np.hypot(p[:, 0], p[:, 2])
        t = np.clip((p[:, 1] - y1) / (h - y1), 0, 1)
        R = np.where(p[:, 1] < y1, r, r * np.sqrt(np.clip(1 - t ** 2, 0, 1)))
        d = np.hypot(np.sin(a) * q, (np.cos(a) * q - R) * np.where(p[:, 1] < y1, 1.0, 0.75)) - 0.075
        return np.maximum(np.maximum(d, -p[:, 1]), p[:, 1] - h)
    f = lambda p: np.maximum(barres(p), -devant(p))
    e = r + 0.6
    P = [P_("uni", "e0a838", f, (-e, 0, -e), (e, h + 0.1, e), 0.085, 9000),
         P_("uni", "e0a838", unir(anneau((0, y1, 0), r, 0.16), anneau((0, hp + 0.12, 0), r, 0.13), lambda p: np.maximum(anneau((0, 0.38, 0), r, 0.16)(p), -devant(p)), anneau((0, h + 0.75, 0), 0.55, 0.12, rot(90)), boule((0, h, 0), 0.42)), (-e, 0, -e), (e, h + 1.6, e), 0.11, 4200)]
    socle = solide("pierre", "e0cba4", lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - r - 0.45, np.maximum(p[:, 1] - 0.10, -2.5 - p[:, 1]), 0.12), (-e, -2.7, -e), (e, 0.5, e), 0.16, 900)
    perche = solide("bois", "b47d50", lambda p: smax(np.hypot(p[:, 0], p[:, 2] + 0.4) - 1.15, np.abs(p[:, 1] - 6.25) - 0.12, 0.08), (-1.4, 6.0, -1.8), (1.4, 6.5, 1.0), 0.08, 400, 0.16)
    cordes = P_("uni", "fff4dc", unir(*[boudin((s * 0.95, 6.3, -0.4), (0, h - 0.2, 0), 0.04) for s in (-1, 1)]), (-1.1, 6.2, -0.6), (1.1, h, 0.2), 0.06, 260)
    mur = lambda p: np.maximum(np.where(p[:, 1] < y1, np.abs(np.hypot(p[:, 0], p[:, 2]) - r), np.abs(np.sqrt(p[:, 0] ** 2 + p[:, 2] ** 2 + (np.maximum(p[:, 1] - y1, 0) * r / (h - y1)) ** 2) - r)) - 0.14, np.maximum(-0.2 - p[:, 1], -devant(p)))
    return P + [socle[0], perche[0], cordes], [socle[1], perche[1], maille(mur, (-e, -0.3, -e), (e, h + 0.4, e), 0.22, 3200)]


def roche_lierre(l=6.0, h=10.0, prof=4.0, c="d2b88e", fond=6.0, graine=1):
    """Un grand rocher au dessus plat, dont la face (+z) est droite : une treille s'y accroche."""
    pl = plan_rond(l / 2, prof / 2, 1.2)
    g = np.random.default_rng(graine)
    a = g.uniform(0, 6, 3)
    def f(p):
        q = p.copy()
        w = 0.30 * np.sin(p[:, 1] * 0.9 + a[0]) + 0.22 * np.sin(p[:, 1] * 1.9 + p[:, 0] + a[1])
        evase = 1 + 0.10 * np.clip(1 - p[:, 1] / h, 0, 1.5)
        d = pl(q[:, 0] / evase, (q[:, 2] + prof / 2) / evase) - w * lisse(-0.6, -2.0, p[:, 2])
        d = np.maximum(d, p[:, 2])
        return smax(d * 0.85, np.maximum(p[:, 1] - h, -fond - p[:, 1]), 0.12)
    e = l / 2 + 1.6
    A = solide("roche", c, f, (-e, -fond, -prof - 2.2), (e, h + 0.2, 0.6), 0.17, 2200, 0.28)
    M = P_("uni", "8fc24e", lambda p: smax(pl(p[:, 0], p[:, 2] + prof / 2) - 0.12, np.abs(p[:, 1] - h + 0.10) - 0.14, 0.10), (-e, h - 0.5, -prof - 1), (e, h + 0.2, 0.9), 0.10, 700)
    return [A[0], M], [A[1]]


def courant_lierre(x, z):
    """Du haut du rocher aux lierres jusqu'au bord du lac."""
    q = math.hypot(x, z)
    en = lambda r, y: [round(x / q * r, 2), y, round(z / q * r, 2)]
    return [en(q - 3.0, 16.4), en(q * 0.72 + 8.0, 18.0), en(q * 0.35 + 16.0, 11.0), en(31.0, 3.6)]


def dedans(x, z):
    """Là où l'on peut aller : jusqu'au pied de la deuxième marche ; le balcon et le chemin qui en descend ; le col, jusqu'au passage."""
    b, h1, corn, h2 = paroi(x, z)
    col = dist_rue(x, z, RUES[-1][0])
    r = np.hypot(x, z)
    b = b + 9.0 * lisse(17, 5, col) * lisse(62, 76, r)
    c2 = corn * (1 - 0.8 * lisse(17, 8, col))
    t = np.maximum(np.abs(x - BALCON[0]) - BALCON[2], np.abs(z - BALCON[1]) - BALCON[3])
    return (b < 4.2 + c2 + 0.4) | (t < 0.3) | (long_de(x, z, DESCENTE)[0] < 3.2) | ((col < 3.6) & (r < 90))


def contour():
    """Le mur qu'on ne voit pas."""
    C = []
    for a in np.linspace(0, 2 * math.pi, 220, endpoint=False):
        r = np.arange(56, 116, 0.25)
        x, z = r * math.cos(a), r * math.sin(a)
        ok = dedans(x, z)
        k = int(np.argmin(ok)) if not ok.all() else len(r) - 1
        while k < len(r) - 12 and ok[k:k + 12].any():      # (un creux d'un mètre ou deux n'arrête pas)
            k += 1
        C.append((float(x[k]), float(z[k])))
    return C


def pied(a, de=0.0):
    """Le point de la falaise, au pied, dans cette direction (en degrés)."""
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    r = np.arange(58, 100, 0.2)
    b = paroi(r * c, r * s)[0]
    k = int(np.argmax(b > 0)) if (b > 0).any() else len(r) - 1
    return (float(r[k] + de) * c, float(r[k] + de) * s)


CONTREFORTS = [(-4, 0, 17), (13, 3, 13), (-23, 1, 15), (-35, 2, 19), (-57, 3, 17), (-71, 0, 20), (-104, 2, 13), (-121, 1, 20), (-137, 3, 15), (-150, 0, 14), (-171, 2, 18), (173, 1, 13), (161, 0, 16), (140, 3, 18), (126, 2, 12), (112, 1, 14)]


def balcon(W):
    """L'arrivée, au sud : le tableau de sortie dans son porche, l'arche, les murettes, et de quoi s'asseoir devant le lac."""
    W.mets("vallee", "porche", 0, 102.65, 180, Y_BALCON)
    W.mets("vallee", "grande_arche", 0, 93.4, 0, Y_BALCON - 0.2)
    for (x, z, a, l) in ((-10.4, 91.9, 10, 3.6), (-3.6, 91.1, 3, 2.0), (3.6, 91.1, -3, 2.0), (10.2, 92.3, -14, 3.4)):
        W.mets("vallee", "murette", x, z, a, Y_BALCON, l=l)
    W.sans += [(0, 98, 13.0), (0, 103, 6)]
    for (x, z, a, l) in ((21.6, 86.2, 128, 4.0), (25.5, 81.3, 110, 4.0), (24.6, 77.2, 60, 3.4)):      # le long de la descente, du côté du vide
        W.mets("vallee", "murette", x, z, a, None, l=l)
    W.mets("vallee", "cadran", -4.9, -53.4, 0, 7.2, 1.0)
    for i, (a, g, h) in enumerate(CONTREFORTS):              # les piliers, au pied des falaises
        x, z = pied(a, 1.4)
        W.mets("vallee", "contrefort", x, z, 270 - a, W.H(*pied(a, -1.5)) - 0.4, 4.5, graine=g, h=float(h))


def crique(W):
    """La cascade du nord-est, son bassin, et le petit pont sur le ruisseau."""
    P = np.array(lisser_pts(RAVINE, 3))
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
    u = np.arange(0, s[-1], 0.5)
    x, z = np.interp(u, s, P[:, 0]), np.interp(u, s, P[:, 1])
    y = W.haut(x, z)
    k1 = int(np.argmax(y > Y_EAU - 0.2))                     # là où la paroi sort de l'eau
    k2 = min(len(u) - 1, int(np.argmax(u > 62)))
    pts, ym = [], -99.0
    for k in range(k1, k2):                                 # l'eau passe par-dessus les bosses : elle ne remonte jamais
        ym = max(ym, float(y[k]))
        pts.append((x[k], ym + 0.22, z[k], y[k]))
    # au bord de chaque marche, elle s'écarte un peu du rocher
    L = [[round(float(x[k1]) - 0.0, 2), Y_EAU, round(float(z[k1]), 2)]]
    dx, dz = x[k1] - x[max(0, k1 - 3)], z[k1] - z[max(0, k1 - 3)]
    n = math.hypot(dx, dz)
    for i, (a, b, c, _) in enumerate(pts):
        r = 0.0
        if i + 3 < len(pts):
            r = min(1.0, max(0.0, (pts[i + 3][1] - b) / 1.5 - 0.4))      # (raide : on avance vers le vide)
        L.append([round(float(a - dx / n * r * 0.9), 2), round(float(b), 2), round(float(c - dz / n * r * 0.9), 2)])
    L = L[:1] + L[1::2]
    W.ob("cascade", 0, 0, y=0.0, pts=L[::-1], l=3.0, l2=4.2, portee=40.0)
    a = math.degrees(math.atan2(-14, -16))
    import pays
    y0 = min(W.H(26.3 + s * 5.2 * math.cos(math.radians(a)), -26.9 + s * 5.2 * math.sin(math.radians(a))) for s in (-1, 1))
    W.N.bati("pont", *pays.pont(10.4, 1.7), (26.3, y0 + 0.02, -26.9), -a)


def sapiniere(W):
    """Des sapins sur les corniches, sur les pentes au-dessus, et quelques-uns au pied des falaises."""
    g = np.random.default_rng(12)
    haut, corn, bas = [], [], []
    pris = []
    def libre(x, z, d):
        if any(math.hypot(x - a, z - b) < d for (a, b) in pris):
            return False
        pris.append((x, z))
        return True
    n = 9000
    A, R = g.uniform(0, 6.283, n), np.sqrt(g.uniform(66 ** 2, 122 ** 2, n))
    X, Z, T = R * np.cos(A), R * np.sin(A), g.uniform(0.75, 1.45, n)
    B_, _, C_, _ = paroi(X, Z)
    pente = np.maximum(np.abs(W.haut(X + 0.8, Z) - W.haut(X - 0.8, Z)), np.abs(W.haut(X, Z + 0.8) - W.haut(X, Z - 0.8))) / 1.6
    non = (dist_rue(X, Z, RAVINE) < 4) | (long_de(X, Z, DESCENTE)[0] < 4.2) | (dist_rue(X, Z, RUES[-1][0]) < 6.5) | ((np.abs(X) < 15.5) & (Z > 86) & (Z < 107)) | (np.abs(X) > 122) | (np.abs(Z) > 122)
    ici, M = dedans(X, Z), np.min(masques(X, Z), axis=0)
    for x, z, t, r, b, co, p, q, d, m in zip(X, Z, T, R, B_, C_, pente, non, ici, M):
        if q:
            continue
        if b > 10.2 + co and p < 1.0 and len(haut) < 330 and libre(x, z, 3.0 if r < 104 else 4.2):
            haut.append((x, z, t * 1.15))
        elif 5.4 < b < 3.4 + co and d and p < 0.6 and len(corn) < 60 and libre(x, z, 3.4):
            corn.append((x, z, t * 0.95))
        elif -9 < b < -2.2 and p < 0.5 and len(bas) < 46 and not any(math.hypot(x - cx, z - cz) < cr + 1.8 for (cx, cz, cr) in W.sans) and m > 1.8 and libre(x, z, 2.8):
            bas.append((x, z, t))
            W.sans.append((x, z, 1.0))
    for i, nom in enumerate(("arbre_c", "arbre_d")):
        W.foret(nom, haut[i::2])
        W.foret(nom, corn[i::2], 0.30)
        for (x, z, t) in bas[i::2]:
            W.ob("arbre", x, z, -0.12, nom=nom, taille=round(t, 2))
    for (a, d) in ((-10, -1.6), (25, -1.8), (-60, -2.0), (-127, -1.5), (-155, -2.2), (178, -1.4), (146, -2.0), (118, -1.6), (106, -2.1), (-28, -1.4), (6, -2.4)):      # des éboulis
        for k in range(3):
            x, z = pied(a + 2.2 * k - 2.2, d + g.uniform(-0.8, 0.4))
            if not any(math.hypot(x - cx, z - cz) < cr + 0.4 for (cx, cz, cr) in W.sans):
                W.ob("decor", x, z, -0.12, nom="rocher", taille=round(g.uniform(0.8, 1.9), 2))
                W.sans.append((x, z, 1.0))


def vallee(sol):
    W = Pays("vallee", D, relief, masques)
    if sol:
        return W.peindre(4096, lambda x, z: lisse(0, 4, paroi(x, z)[0]))
    W.socle(*OBS, 11.0, 7.2, 5)
    W.socle(ARBRE[0], ARBRE[1], 4.0)
    W.socle(VERT[0], VERT[1] + 1, 6.0, 4.5, 4)
    W.sans += [(0, 0, 30), (*BEL, 12), (0, 40, 3)]
    pl = monte(15.0, 1.7, 6, 1.3, 1.65, 1.3, 1.9, 115)
    W.plan.append(("pays", "grand_arbre", dict(h=15.0, r=1.7, plateaux=tuple(pl), couronne=5.6), *ARBRE, 0, None, {}))
    W.sans.append((*ARBRE, 5.0))
    pts = points_plateaux(15.0, 1.7, pl, ARBRE[0], W.H(*ARBRE), ARBRE[1])
    W.chemins["arbre"] = pts
    # l'île et ses deux clochers
    W.plan.append(("pays", "ilot", dict(r=8.6, graine=2, h=2.6), 0, 0, 0, 0.6, {}))
    W.mets("vallee", "clocher", 0, 0, 45, 0.6)
    W.mets("vallee", "clocher", 0, 0, 45, -1.4, envers=True)
    p10 = []
    for k in range(10):
        a, y = math.radians(20 + 41 * k), 0.6 + 1.7 + 1.92 * k
        x, z = 5.7 * math.sin(a), 5.7 * math.cos(a)
        W.plan.append(("pays", "rocher_plat", dict(r=1.25, h=1.1, graine=k % 3), x, z, 40 * k, y, {}))
        p10.append([round(x, 3), round(y, 3), round(z, 3)])
    W.chemins["clocher"] = p10
    W.mets("vallee", "observatoire", *OBS, 0, None, 9.0)
    yb = W.H(*BEL)
    W.mets("vallee", "belvedere", *BEL, 0, yb)
    # les rochers qui montent au belvédère
    L = []
    for k, (x, z, y) in enumerate(((-46.2, 5.5, 2.9), (-49.5, 9.2, 4.7), (-54.0, 8.4, 6.6), (-56.6, 4.8, 8.4), (-57.4, 0.2, 9.0))):
        W.plan.append(("pays", "aiguille", dict(h=round(y + 0.0 - W.H(x, z), 2), r=1.35, graine=k), x, z, 0, W.H(x, z), {}))
        W.sans.append((x, z, 2))
        L.append([x, y, z])
    W.chemins["belvedere"] = L
    # les aiguilles de l'est
    L = []
    for k in range(10):
        a = math.radians(-62 + 27 * k)
        x, z, y = 55.5 - 12.5 * math.sin(a), -9 + 12.5 * math.cos(a), 4.6 + 1.5 * k
        sol_ = W.H(x, z)
        W.plan.append(("pays", "aiguille", dict(h=round(y - sol_, 2), r=1.15 if k < 9 else 1.7, graine=k % 4), x, z, 0, sol_, {}))
        W.sans.append((x, z, 2))
        L.append([round(x, 3), round(y, 3), round(z, 3)])
    W.chemins["aiguilles"] = L
    W.mets("vallee", "roche_lierre", VERT[0], VERT[1], 40, 4.5, 5.0)
    W.plan.append(("pays", "aiguille", dict(h=13.0, r=2.0, graine=5), 21.5, -9.0, 0, -6.0, {}))
    W.plan.append(("bourg", "ponton", {}, 0, 33.5, 180, 0.0, {}))
    W.sans.append((0, 33, 4))
    for (x, z, a) in ((5.0, 41.5, 200), (-7.9, -56.5, 24), (8.4, -56.2, 336), (-41.5, 12.0, 100), (-9.4, 95.4, 150)):
        W.plan.append(("bourg", "banc", {}, x, z, a, None, {}))
        W.sans.append((x, z, 1.4))
    for i, (x, z) in enumerate(((6.6, 65.4), (-3.6, 63.0), (4.8, -48), (-4.8, -48), (9.5, -53), (-9.5, -53), (5.6, 101.0), (-5.6, 101.0))):
        W.plan.append(("bourg", "massif", dict(c=("e8566c", "f2b63c", "9a70d0", "5a90e0")[i % 4], graine=i, l=1.0), x, z, 0, None, {}))
        W.sans.append((x, z, 1.5))
    CAGE, ac = (34.0, 41.0), -112
    yc = W.socle(*CAGE, 5.5)
    W.mets("vallee", "voliere", *CAGE, ac, yc, 7.0)
    tour_phare(W, "bleu", -62, 32, 90)
    # le col, au sud-est : une arche et une barrière. La barre est de l'autre côté, on ne l'ouvre qu'en arrivant du Grand Pays
    col = lambda r, dx=0.0: (COL[0] * r + COL[1] * dx, COL[1] * r - COL[0] * dx)
    ac_ = math.degrees(math.atan2(-COL[0], -COL[1]))
    yc_ = W.H(*col(80.6))
    W.mets("pays", "arche_pierre", *col(80.6), ac_, yc_ - 0.3, 3.4, l=6.4, h=6.4)
    for s in (-1, 1):
        W.plan.append(("pays", "battant_bois", dict(s=s), *col(81.0, -s * 2.55), ac_, yc_, dict(mobile=dict(type="battant", cle="verrou_vallee", angle=s * 104.0, duree=2.6))))
    balcon(W)
    W.batir()
    W.terrain(pas=2.8, mur=contour(), fin=[(-100, 100, -99, 110, 1.0), (15, 55, -57, -14, 0.5)])
    ob = W.ob
    crique(W)
    ob("verrou", *col(81.45), y=yc_, angle=ac_, cle="verrou_vallee")
    ob("passage", *col(87.6), l=4.2, angle=ac_, vers="grandpays")
    ob("panorama", *col(97.0), y=yc_ + 4.0, l=40.0, h=22.5, image="panorama_crayons", angle=ac_)
    ob("curieux", *col(79.4), portee=2.4, qui="plume", sauf="verrou_vallee", texte=["Une barrière ! Mais la barre est de l'autre côté. Il faudrait arriver par là-bas pour l'ouvrir..."])
    # la volière : on y entre à plat, entre les barreaux, et on y monte d'ombre en ombre
    loc = lambda x, z: (CAGE[0] + x * math.cos(math.radians(ac)) + z * math.sin(math.radians(ac)), CAGE[1] - x * math.sin(math.radians(ac)) + z * math.cos(math.radians(ac)))
    ob("grille", *loc(0, 3.72), y=yc + 0.08, id=0, l=3.1, h=4.1, angle=ac)
    ob("ombre", *loc(2.0, -0.6), y=yc + 2.3, r=1.2)
    ob("ombre", *loc(-2.0, 0.6), y=yc + 4.3, r=1.2)
    ob("eclat", *loc(0, -0.4), y=yc + 6.4 + 1.25, id=6, nom="La volière")
    W.chemins["voliere"] = [[loc(2.0, -0.6)[0], yc + 2.3, loc(2.0, -0.6)[1]], [loc(-2.0, 0.6)[0], yc + 4.3, loc(-2.0, 0.6)[1]], [loc(0, -0.4)[0], yc + 6.37, loc(0, -0.4)[1]]]
    for k in range(5):
        ob("goutte", *loc(2.2 * math.cos(k * 1.257), 2.2 * math.sin(k * 1.257)), y=yc + 0.9)
    ob("sortie", 0, 102.60, y=Y_BALCON, vers="galerie", l=3.6, h=2.7, centre=2.35)
    ob("miroir", pts[4][0], pts[4][2], y=pts[4][1], id=0, pret="lampions_vallee", refus="Il fait trop noir sous les feuilles : il ne se réveille pas. Et les lampions du bois, en bas ?")
    ob("miroir", *BEL, y=yb + 0.95, id=1, pret="tain_vallee", refus="On voit au travers ! Ce miroir n'a plus d'argent derrière son verre. Quelqu'un l'a bu...")
    a = math.radians(-20)
    yo = 7.2 + 5.4
    ob("miroir", OBS[0] + 5.75 * math.sin(a), OBS[1] + 5.75 * math.cos(a), y=yo, id=2, pret="rayon_vallee", refus="Il est froid comme la pierre. Il lui faudrait du soleil. Il y en a, derrière l'observatoire...")
    ob("porte", OBS[0], OBS[1] + 7.2, y=7.2, angle=0, nu=True, vers="maison_observatoire", cle="pigment:bleu", texte="Ça ne s'ouvre pas. Il y a une étiquette : « Rien à compter aujourd'hui. Le ciel est tout blanc. Revenez quand il sera bleu. »")      # chez Cobalt (scripts/observatoire.gd)
    ob("gardienne", 0, 19.0, y=Y_EAU)                                                 # Marine, sous le lac de papier : elle serre le bleu (scripts/objets_marine.gd)
    ob("croquis", 0.0, 0.0, y=1.7, id=9)                                              # au pied du clocher, dedans
    ob("croquis", -65.0, 1.0, 1.1, id=10)                                             # derrière le belvédère
    ob("croquis", -31.0, -9.0, 1.0, id=11)                                            # une petite grève, à l'ouest du lac
    ob("cache", 0.0, -5.0, y=W.H(0.0, -5.0) - 0.1, vers="reflet", titre="Le Reflet", angle=0)                    # tout au fond du lac, sous la pointe du clocher à l'envers
    ob("trouvaille", 28.0, 14.0, 1.1, quete="basile", id=3)
    ob("outremer", -18.5, 0.0, y=Y_EAU, angle=20, couche=1, si="don_souffle")            # le poisson du puits, qui a enfin la place de se coucher
    ob("eclat", 0, 0, y=-6.2, id=0, nom="Le clocher à l'envers")
    ob("eclat", 0, 0, y=22.4, id=1, nom="Le clocher à l'endroit")
    ob("eclat", 4.5, 4.5, y=2.0, id=2, nom="Les perles", condition="perles")
    ob("eclat", L[9][0], L[9][2], y=L[9][1] + 1.3, id=3, nom="Les aiguilles de l'est")
    xv, zv = VERT[0] - 2.0 * math.sin(math.radians(40)), VERT[1] - 2.0 * math.cos(math.radians(40))
    ob("eclat", xv, zv, y=4.5 + 10 + 1.3, id=4, nom="Le rocher aux lierres")
    ob("eclat", 21.5, -9.0, y=7.0 + 1.3, id=5, nom="Le vent du lac")
    s, c = math.sin(math.radians(40)), math.cos(math.radians(40))
    ob("lierre", VERT[0] + 0.05 * s, VERT[1] + 0.05 * c, y=4.5, angle=40, l=4.0, h=10.0, id=0)
    ob("brasero", 5.5, 35.2, id=0, haut=24.0, r=2.4)
    W.sans.append((5.5, 35.2, 2))
    # --- ce que chaque éclat remet en marche (scripts/reveils.gd)
    ye = Y_EAU + 0.1
    ob("nenuphars", 0, 17, y=ye, cle="eclat:vallee:0", pts=[[0.2, ye, 23.4, 1.4], [-1.5, ye, 20.2, 1.3], [0.9, ye, 17.2, 1.45], [1.7, ye, 13.7, 1.3], [3.9, ye, 10.9, 1.35]], vue=[13.0, 7.0, 30.0, 0.0, 0.0, 15.0],
       dit="Des nénuphars géants mènent maintenant à l'île")
    ob("geyser", 0.0, -8.3, y=0.4, cle="eclat:vallee:1", haut=22.4, r=1.6, vue=[14.0, 6.0, -26.0, 0.0, 12.0, -4.0], dit="Au pied du clocher, l'air chante et monte jusqu'aux cloches")
    ob("craies", 0, 0, y=0.0, cle="eclat:vallee:2", vue=[9.0, 7.0, 14.0, 1.0, 0.6, 3.0], dit="Des flèches à la craie : elles montrent ce qui est encore caché ici")
    ob("longuevue", BEL[0] + 2.7, BEL[1] - 0.9, y=yb, angle=90, cle="eclat:vallee:3", vue=[BEL[0] + 9.0, yb + 3.5, BEL[1] - 4.0, BEL[0] + 1.0, yb + 1.0, BEL[1]], dit="Au belvédère, la longue-vue n'est plus rouillée")
    ob("courant", 0, 0, y=0.0, cle="eclat:vallee:4", v=13.0, pts=courant_lierre(xv, zv), vue=[xv * 0.45, 24.0, zv * 0.45, xv * 0.8, 13.0, zv * 0.8], dit="Un courant d'air redescend du rocher vers le lac")
    ob("courant", 0, 0, y=0.0, cle="eclat:vallee:5", v=13.0, pts=[[19.6, 9.4, -11.0], [8.0, 14.0, -21.0], [-13.0, 15.5, -20.5], [-34.0, 14.5, -14.0], [-50.5, 12.2, -8.4]], vue=[4.0, 21.0, -46.0, -17.0, 11.0, -14.0], dit="Le vent du lac emporte jusqu'au belvédère")
    ob("courant", 0, 0, y=0.0, cle="eclat:vallee:6", v=13.0, pts=[[CAGE[0] - 5.0, yc + 10.5, CAGE[1] - 3.0], [22.0, yc + 12.0, 31.0], [10.0, 8.0, 18.0], [4.0, 3.6, 8.5]], vue=[8.0, 16.0, 46.0, 18.0, 10.0, 28.0], dit="De la volière, le vent emporte jusqu'à l'île du clocher")
    for (x, z, y) in ((0, 27.4, 1.0), (pts[2][0], pts[2][2], pts[2][1] + 1.0), (-4.6, -5.2, 1.6), (0, 0, -33.0), (19.5, 12.0, -4.6), (BEL[0] - 2.0, BEL[1] - 6.4, yb + 0.9), (L[4][0], L[4][2], L[4][1] + 0.9), (0, OBS[1] - 9.4, 8.1)):
        ob("perle", x, z, y=y)
    for (x, z) in ((9, 60), (-15, 62), (26, 44), (-43, 28), (-15, -48)):
        ob("tache", x, z, 0.2)
    for (x, z) in ((30.5, 22.5), (-34.0, 13.0), (31.5, -19.0)):                 # elles dormaient sous le papier du lac : l'eau les a poussées sur la rive
        ob("tache", x, z, 0.2, encre="orange", si="pigment:bleu")
    ob("punaise", 14, -52, 0.2)
    for (x, z) in ((0, 58), (9.0, -45.6)):
        ob("gomme", x, z, 1.0, si="blanc_bourg")
    W.file([q[:2] for q in DESCENTE[6:]] + [(1.2, 62), (-3, 54), (0, 43)], 15)
    W.file([(-10, 56), (-20, 55)], 3)
    W.file([(-20, 34), (-34, 20), (-39, 0), (-32, -22)], 8)
    W.file([(20, 34), (34, 20), (39, 0), (32, -22)], 8)
    W.file([(0, -42), (0, -48)], 3)
    for q in p10[1::2] + L[1::2] + W.chemins["belvedere"][:3:2]:
        ob("goutte", q[0], q[2], y=q[1] + 0.7)
    W.rond(0, 0, 11.5, 8, y=-3.0)
    W.rond(0, 0, 1.3, 5, y=-14.0)
    for (x, z) in ((8.4, 101.4), (-8.4, 101.4), (3.4, 50), (-3.4, 45), (3.4, -44), (-3.4, -44), (21.0, 95.0), (24.2, 71.6), (5.8, 69.0)):
        ob("decor", x, z, nom="lanterne", taille=0.95, solide=0.2)
        W.sans.append((x, z, 0.6))
    W.masques_bois = masques_bois
    W.sans += [(21.5, -26.5, 3), (31.0, -27.5, 3)]
    W.bois(118, 36, 84, 5)
    sapiniere(W)
    for (x, z) in RUES[-1][0][::3]:
        W.ote(x, z, 3.4)
    # --- les trois petites aventures des miroirs (scripts/objets_vallee.gd) : les lampions du bois, les copieuses du belvédère, le rayon de l'observatoire
    for i, (x, z, a) in enumerate(LAMPIONS):
        ob("lampion", x, z, id=i, angle=a)
    ob("lampions_arbre", *ARBRE, chemin="arbre")
    for i, (x, z) in enumerate(((-57.0, 16.0), (-45.5, -27.0), (-66.0, -24.0))):
        ob("copieuse", x, z, 0.2, id=i, sauf="tain_vallee|copieuse_%d" % i)
    for i, (a, cran, bon) in enumerate(((205, 0, 7), (295, 6, 1), (115, 4, 4), (25, 1, 4))):          # derrière (au soleil), à l'ouest, à l'est (les blocs arrêtent la lumière), devant
        x, z = OBS[0] + 11.5 * math.sin(math.radians(a)), OBS[1] + 11.5 * math.cos(math.radians(a))
        ob("pivot", x, z, id=i, cran=cran, bon=bon)
    poser_phare(W, "bleu", -62, 32, 90)
    ob("indigo_lac", -24.9, 24.9, angle=135, si="indigo_part", bateau=[-21.4, 21.4, 135])      # Indigo a amené son bateau (scripts/objets_recits.gd)
    W.ecrire(dict(titre="La Vallée du Miroir", arrivee=[0, Y_BALCON + 0.4, 98.0], rayon=230, rayon_eclat=30, musique="vallee", ambiance_eau=True, eaux=[[-35, -35, 35, 35, Y_EAU], [35, -62, 62, -14, Y_EAU], [14, -62, 35, -35, Y_EAU]], sommet=[0, 9, 0], arrivees=dict(grandpays=[round(col(84.4)[0], 2), W.H(*col(84.4)) + 0.4, round(col(84.4)[1], 2), ac_], maison_observatoire=[0.0, 7.5, OBS[1] + 9.6, 0], puits=[-11.0, -3.6, 16.0, 205], reflet=[0.0, 0.9, 40.0, 180])),
             (lambda x, z: dedans(x, z) & ((np.abs(paroi(x, z)[0] - 2.2) > 2.6) | (long_de(x, z, DESCENTE)[0] < 2.6)), 112, 46000))


if __name__ == "__main__":
    vallee("--sol" in sys.argv)
