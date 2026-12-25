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
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

D, Y_EAU = 92.0, -0.6
OBS, BEL, ARBRE = (0.0, -64.0), (-58.0, -8.0), (-28.0, 54.0)
VERT = (-40.0, -50.0)
RUES = [(lisser_pts(p), w) for (p, w) in (
    ([(0, 77), (2, 66), (-3, 54), (0, 43), (0, 35)], 1.9), ([(-3, 54), (-14, 56), (-23, 55)], 1.2),
    ([(0, 40), (-20, 34), (-34, 20), (-39, 0), (-32, -22), (-16, -36), (0, -41)], 1.6), ([(0, 40), (20, 34), (34, 20), (39, 0), (32, -22), (16, -36), (0, -41)], 1.6),
    ([(-39, 0), (-46, 5)], 1.3), ([(39, 2), (46, 5)], 1.3), ([(-25, -30), (-33, -38), (-37, -44.6), (-40.4, -48.6)], 1.3),
    ([(35, 18), (45, 28.6), (56, 37.6), (66.5, 44.7), (84, 56.5)], 1.6))]          # le dernier : le col du Grand Pays
COL = (0.83, 0.558)                                        # vers lui, depuis le milieu du lac


def rive(x, z):
    a = np.arctan2(z, x)
    return np.hypot(x, z) - (29.0 + 1.1 * np.sin(3 * a + 1) + 0.6 * np.sin(5 * a))


# les lampions de la fête du lac : un grand tour du bois (82 mètres ; le jaune reste frais vingt secondes)
LAMPIONS = [(-9.0, 57.8, 200), (-14.5, 68.0, 150), (-26.5, 66.0, 100), (-42.5, 53.0, 60), (-40.0, 41.0, 20), (-29.0, 44.5, 330), (-18.0, 48.0, 270)]


def relief(x, z):
    r, a = np.hypot(x, z), np.arctan2(z, x)
    y = 1.3 + 0.35 * np.sin(x / 8.0 + 0.8) * np.cos(z / 9.0) + 0.12 * np.sin(x / 3.3 + z / 4.1)
    y = y + 3.6 * lisse(46, 76, z) + 4.8 * lisse(36, 56, -z) * lisse(60, 25, np.abs(x)) + 2.0 * lisse(42, 58, x)
    y = y + 7.6 * lisse(12.6, 9.2, np.hypot(x - BEL[0], z - BEL[1]) + 0.6 * np.sin(np.arctan2(x - BEL[0], z - BEL[1]) * 4))
    b = r - (77 + 3.0 * np.sin(3 * a + 0.6) + 1.6 * np.sin(5 * a))
    col = dist_rue(x, z, RUES[-1][0])                      # le col : le rocher s'avance des deux côtés du chemin, et se resserre sur la barrière
    b = b + 8.5 * lisse(17, 5, col) * lisse(62, 76, r)
    y = y + (17 + 2.4 * np.sin(a * 9) + 1.2 * np.sin(a * 21)) * lisse(0, 13, b) * lisse(2.3, 6.6, col)
    d = rive(x, z)
    return y * lisse(-0.6, 5.0, d) - 5.6 * lisse(1.0, -7.0, d) - 30.0 * lisse(-12.5, -17.0, d)


def masques_bois(x, z):
    return masques(x, z, RUES[:-1])


def masques(x, z, rues=RUES):
    n = 0.30 * bruit2(x, z, 2.6, 1) + 0.18 * bruit2(x, z, 1.0, 2)
    pave = np.minimum(np.hypot(x - OBS[0], z - OBS[1]) - 11.0, dist_rue(x, z, [(0, -41), (0, -58)]) - 2.4)
    terre = np.min([dist_rue(x, z, p) - w for (p, w) in rues], axis=0)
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


def observatoire():
    bas = lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - 7.2, np.maximum(p[:, 1] - 5.4, -2 - p[:, 1]), 0.12)
    ht = tour([(5.0, 4.3), (8.2, 4.2), (8.4, 4.5), (8.9, 4.5), (9.0, 4.2)])
    fente = boite((0, 12.0, 4.0), (0.75, 3.4, 4.2), 0.1)
    dome = lambda p: np.maximum(smax(np.sqrt(p[:, 0] ** 2 + p[:, 2] ** 2 + ((p[:, 1] - 8.9) * 1.05) ** 2) - 4.25, 8.85 - p[:, 1], 0.1), -fente(p))
    P = [P_("crepi", "f6ead2", bas, (-7.6, -2, -7.6), (7.6, 5.6, 7.6), 0.16, 2400), P_("crepi", "bcd9e6", ht, (-4.8, 4.8, -4.8), (4.8, 9.2, 4.8), 0.13, 1500)]
    v, n, t = maille(dome, (-4.6, 8.7, -4.6), (4.6, 13.4, 4.6), 0.12, 2400)
    P.append(Piece("tuile", "4a78c0", v, n, t, np.column_stack([np.arctan2(v[:, 0], v[:, 2]) * 8 / 6.2832, np.arctan2(np.hypot(v[:, 0], v[:, 2]), v[:, 1] - 8.9) * 4.2 / 3.4])))
    lun = unir(boudin((0, 9.8, 0.4), (0, 12.6, 4.6), 0.55, 0.62), boudin((0, 12.4, 4.3), (0, 13.6, 6.1), 0.82, 0.86))
    P += [P_("uni", "e0a838", lun, (-1.1, 9, -0.4), (1.1, 14.6, 7.2), 0.08, 1100), P_("verre", "9fdcf4", oeuf((0, 13.65, 6.2), (0.72, 0.62, 0.42)), (-1, 12.8, 5.4), (1, 14.5, 7), 0.07, 260),
          P_("uni", "f9efdb", unir(anneau((0, 5.35, 0), 7.2, 0.24), anneau((0, 8.8, 0), 4.4, 0.16)), (-7.8, 5, -7.8), (7.8, 9.1, 7.8), 0.12, 2600),
          P_("pierre", "c9bda9", lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - 7.45, np.maximum(p[:, 1] - 0.7, -2 - p[:, 1]), 0.1), (-7.8, -2, -7.8), (7.8, 0.9, 7.8), 0.16, 900)]
    for i in range(8):
        if i:
            P += [k.place(V(*ry(45 * i) @ V(0, 1.4, 7.18)), ry(45 * i)) for k in B.fenetre(l=1.2, h=2.3, volets=False, fleurs=i % 2 == 0)]
    P += [k.place((0, 0, 7.2)) for k in B.porte(l=1.5, h=2.6, bois="4a6f9c")[:-1]]
    # l'escalier de caisses de pierre, sur le côté
    S = []
    for (a, y, r) in ((62, 1.6, 1.25), (86, 3.4, 1.15)):
        f = lambda p, a=a, y=y, r=r: smax(np.hypot(p[:, 0] - 8.3 * math.sin(math.radians(a)), p[:, 2] - 8.3 * math.cos(math.radians(a))) - r, np.maximum(p[:, 1] - y, -2 - p[:, 1]), 0.12)
        A = solide("pierre", "e0cba4", f, (5, -2, -2), (10.4, y + 0.2, 6), 0.11, 700)
        P.append(A[0])
        S.append(A[1])
    corps = unir(bas, ht, dome, lun)
    return P, S + [maille(corps, (-7.6, -2, -7.6), (7.6, 14.6, 7.6), 0.26, 3600)]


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


def vallee(sol):
    W = Pays("vallee", D, relief, masques)
    if sol:
        return W.peindre(3584, lambda x, z: lisse(74, 84, np.hypot(x, z)))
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
    for (x, z, a) in ((5.0, 41.5, 200), (-7.9, -56.5, 24), (8.4, -56.2, 336), (-41.5, 12.0, 100)):
        W.plan.append(("bourg", "banc", {}, x, z, a, None, {}))
        W.sans.append((x, z, 1.4))
    for i, (x, z) in enumerate(((5.8, 70), (-3.4, 62), (4.8, -48), (-4.8, -48), (9.5, -53), (-9.5, -53))):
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
    W.batir()
    W.terrain(mur=90)
    ob = W.ob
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
    ob("sortie", 0, 84, vers="galerie")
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
    W.file([(0, 76), (2, 66), (-3, 54), (0, 43)], 8)
    W.file([(-10, 56), (-20, 55)], 3)
    W.file([(-20, 34), (-34, 20), (-39, 0), (-32, -22)], 8)
    W.file([(20, 34), (34, 20), (39, 0), (32, -22)], 8)
    W.file([(0, -42), (0, -48)], 3)
    for q in p10[1::2] + L[1::2] + W.chemins["belvedere"][:3:2]:
        ob("goutte", q[0], q[2], y=q[1] + 0.7)
    W.rond(0, 0, 11.5, 8, y=-3.0)
    W.rond(0, 0, 1.3, 5, y=-14.0)
    for (x, z) in ((3.2, 78), (-3.2, 78), (3.4, 50), (-3.4, 45), (3.4, -44), (-3.4, -44)):
        ob("decor", x, z, nom="lanterne", taille=0.95, solide=0.2)
        W.sans.append((x, z, 0.6))
    W.masques_bois = masques_bois
    W.bois(96, 36, 76, 5)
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
    y0 = W.H(0, 76)
    W.ecrire(dict(titre="La Vallée du Miroir", arrivee=[0, y0 + 0.4, 77.5], rayon=230, rayon_eclat=30, musique="vallee", ambiance_eau=True, eaux=[[-35, -35, 35, 35, Y_EAU]], sommet=[0, 9, 0], arrivees=dict(grandpays=[round(col(84.4)[0], 2), W.H(*col(84.4)) + 0.4, round(col(84.4)[1], 2), ac_], maison_observatoire=[0.0, 7.5, OBS[1] + 9.6, 0], puits=[-11.0, -3.6, 16.0, 205], reflet=[0.0, 0.9, 40.0, 180])),
             (lambda x, z: np.hypot(x, z) + 9.0 * lisse(17, 5, dist_rue(x, z, RUES[-1][0])) * lisse(62, 72, np.hypot(x, z)) < 80, 80, 26000))


if __name__ == "__main__":
    vallee("--sol" in sys.argv)
