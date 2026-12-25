#!/usr/bin/env python3
"""
La Fête Foraine (fin du chapitre 3) : un grand pré perché dans les nuages, une grande roue, un manège, un petit train, un chapiteau,
et des îles qu'on atteint en planant.

    python3 outils/fete.py           # le lieu
    python3 outils/fete.py --sol     # la peinture du sol
"""
import math
import sys

import numpy as np

import bati as B
from bati import Piece, maille, smax
from bourg import P_, bruit2, dist_rue, lisse, lisser_pts
from pays import Pays, solide, poser_phare, tour_phare
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, tour, unir

D, R = 80.0, 60.0
ROUE, CHAPI, TRAIN, MANEGE = (-38.0, -2.0), (0.0, -38.0), (37.0, -6.0), (0.0, 2.0)
RUES = [(lisser_pts(p), w) for (p, w) in (([(0, 52), (0, 36), (0, 14)], 2.6), ([(0, -9), (0, -18), (0, -26)], 2.4), ([(-11, 2), (-20, 1), (-28, -2)], 2.0), ([(11, 0), (19, 4), (24, 6)], 2.0),
                                         ([(-3, 30), (-14, 32), (-24, 30)], 1.7), ([(3, 32), (18, 34), (32, 36), (45, 35.6)], 1.7))]
PANNEAUX = ((25.0, 31.2, 0), (-17.4, -3.4, 0), (-33.4, 27.2, 150))        # les affiches de la fête, au bord des allées ; une punaise devant chacune
BORD = lambda a: R + 2.2 * np.sin(3 * a + 1) + 1.3 * np.sin(5 * a + 0.4)


def relief(x, z):
    r, a = np.hypot(x, z), np.arctan2(z, x)
    y = 0.25 * np.sin(x / 9.0) * np.cos(z / 8.0) + 1.2 * lisse(40, 56, r) * (0.5 + 0.5 * np.sin(a * 7))
    return y - 46.0 * lisse(0.0, 8.0, r - BORD(a)) - 2.0 * lisse(-2.5, 0.6, r - BORD(a)) * lisse(0.0, 0.1, r)


def masques(x, z):
    n = 0.30 * bruit2(x, z, 2.6, 1) + 0.18 * bruit2(x, z, 1.0, 2)
    terre = np.min([dist_rue(x, z, p) - w for (p, w) in RUES] + [np.hypot(x - CHAPI[0], z - CHAPI[1]) - 14.0, np.hypot(x - ROUE[0] - 3, z - ROUE[1]) - 5.0], axis=0)
    return np.hypot(x - MANEGE[0], z - MANEGE[1]) - 11.0 + 0.6 * n, terre + n, 9 + 0 * x


def raies(f, n, c1, c2, lo, hi, pas, faces, tex="uni"):
    """La même forme en deux couleurs, par quartiers."""
    q = lambda s: lambda p: np.maximum(f(p), s * np.sin(np.arctan2(p[:, 0], p[:, 2]) * n) * np.maximum(np.hypot(p[:, 0], p[:, 2]), 0.2) / n)
    return [P_(tex, c1, q(1), lo, hi, pas, faces // 2), P_(tex, c2, q(-1), lo, hi, pas, faces // 2)]


def chapiteau():
    r, h = 11.0, 5.0
    murs = lambda p: np.maximum(np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - r) - 0.16, np.maximum(p[:, 1] - h, -1 - p[:, 1])), 2.4 - np.hypot(p[:, 0], p[:, 1] - 1.2) * (p[:, 2] > 0) - 99 * (p[:, 2] <= 0))
    prof = lambda q: 5.0 + 9.0 * np.power(np.clip(1 - q / (r + 0.9), 0, 1), 1.55)
    toit = lambda p: np.maximum(np.abs(p[:, 1] - prof(np.hypot(p[:, 0], p[:, 2]))) * 0.55 - 0.12, np.hypot(p[:, 0], p[:, 2]) - r - 0.9)
    e = r + 1.4
    P = raies(murs, 12, "f7ecd6", "e2574c", (-e, -1.1, -e), (e, h + 0.4, e), 0.22, 5200) + raies(toit, 12, "e2574c", "f7ecd6", (-e, 4.4, -e), (e, 15, e), 0.22, 6000)
    fest = lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - r - 0.85) - 0.07, np.maximum(p[:, 1] - 5.12, 4.25 + 0.35 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 18)) - p[:, 1]))
    P.append(P_("uni", "f2b63c", fest, (-e, 4, -e), (e, 5.4, e), 0.13, 4200))
    mat = unir(boudin((0, -0.5, 0), (0, 17.0, 0), 0.24), *[boudin((5.6 * math.cos(a), -0.5, 5.6 * math.sin(a)), (5.6 * math.cos(a), 7.0, 5.6 * math.sin(a)), 0.16) for a in np.arange(4) * 1.5708 + 0.785])
    P.append(P_("bois", "b9794a", mat, (-6, -0.6, -6), (6, 17.2, 6), 0.11, 1600))
    nid = lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - 1.7, np.abs(p[:, 1] - 14.75) - 0.22, 0.1)
    N = solide("bois", "a8683c", nid, (-2, 14.3, -2), (2, 15.2, 2), 0.10, 700)
    P.append(N[0])
    return P, [maille(murs, (-e, -1.1, -e), (e, h + 0.4, e), 0.30, 2600), maille(toit, (-e, 4.4, -e), (e, 15, e), 0.32, 2600), maille(mat, (-6, -0.6, -6), (6, 17.2, 6), 0.16, 700), N[1]]


def chevalets(r=11.0, y=13.0):
    """Les pieds de la grande roue (elle tourne dans le plan est-ouest)."""
    f = unir(*[boudin((s * 5.0, -0.8, z), (0, y, z * 0.75), 0.42, 0.30) for s in (-1, 1) for z in (-2.3, 2.3)], boudin((0, y, -2.1), (0, y, 2.1), 0.45), *[boudin((-2.6, y * 0.48, z * 0.88), (2.6, y * 0.48, z * 0.88), 0.18) for z in (-2.3, 2.3)])
    A = solide("uni", "4f86c8", f, (-5.8, -1, -3), (5.8, y + 0.8, 3), 0.14, 2600)
    return [A[0]], [A[1]]


def rail(pts):
    """Deux rails, des traverses et des piles, le long d'une boucle."""
    pts = np.array(pts)
    P, S = [], []
    n = len(pts)
    pas = 6
    for k in range(0, n, pas):
        q = [pts[(k + i) % n] for i in range(pas + 1)]
        t = [pts[(k + i + 1) % n] - pts[(k + i - 1) % n] for i in range(pas + 1)]
        l = [V(b[2], 0, -b[0]) / max(1e-6, math.hypot(b[0], b[2])) for b in t]
        f = unir(chemin([a + 0.75 * b for a, b in zip(q, l)], [0.10] * (pas + 1)), chemin([a - 0.75 * b for a, b in zip(q, l)], [0.10] * (pas + 1)), *[boudin(a + 0.8 * b, a - 0.8 * b, 0.08) for a, b in zip(q[:-1:2], l[:-1:2])], chemin([a - V(0, 0.28, 0) for a in q], [0.13] * (pas + 1)))
        lo, hi = np.min(q, 0) - 1.3, np.max(q, 0) + 1.3
        P.append(P_("uni", ("e2574c", "f2b63c")[k // pas % 2], f, lo, hi, 0.085, 1500))
        # on bute dessus, on marche dessus : un ruban plein
        v, tr = [], []
        for i, (c, b) in enumerate(zip(q, l)):
            v += [c + 0.85 * b + V(0, 0.10, 0), c - 0.85 * b + V(0, 0.10, 0), c - 0.85 * b - V(0, 0.38, 0), c + 0.85 * b - V(0, 0.38, 0)]
            if i:
                for j in range(4):
                    m, n_ = 4 * (i - 1) + j, 4 * (i - 1) + (j + 1) % 4
                    tr += [(m, n_, m + 4), (n_, n_ + 4, m + 4)]
        S.append((np.array(v), np.zeros((len(v), 3)), np.array(tr)))
        a = q[0]
        gene = False                                         # pas de pile là où le train passe en dessous
        for s in (-1, 1):
            for u in np.linspace(0.06, 1, 40):
                b = V(a[0] + s * l[0][0] * 0.9 * u, (a[1] - 0.4) * (1 - u) - u, a[2] + s * l[0][2] * 0.9 * u)
                gene |= bool(((np.hypot(pts[:, 0] - b[0], pts[:, 2] - b[2]) < 1.8) & (b[1] - pts[:, 1] > -0.3) & (b[1] - pts[:, 1] < 2.6) & (pts[:, 1] < a[1] - 1.5)).any())
        if a[1] > 1.4 and not gene:
            pile = unir(boudin(a - V(0, 0.4, 0), V(a[0] + l[0][0] * 0.9, -1.0, a[2] + l[0][2] * 0.9), 0.15), boudin(a - V(0, 0.4, 0), V(a[0] - l[0][0] * 0.9, -1.0, a[2] - l[0][2] * 0.9), 0.15))
            A = solide("uni", "f7ecd6", pile, (a[0] - 1.4, -1.1, a[2] - 1.4), (a[0] + 1.4, a[1], a[2] + 1.4), 0.10, 420)
            P.append(A[0])
            S.append(A[1])
    return P, S


def quai():
    f = lambda p: boite((0, 0.35, 0), (1.6, 0.75, 3.2), 0.12)(p)
    A = solide("bois", "b9794a", f, (-2, -0.6, -3.6), (2, 1.3, 3.6), 0.10, 500)
    m = boite((-2.2, 0.1, 0), (0.7, 0.45, 1.4), 0.1)
    C = solide("bois", "a8683c", m, (-3.2, -0.5, -1.7), (-1.2, 0.8, 1.7), 0.10, 200)
    return [A[0], C[0]], [A[1], C[1]]


def montgolfiere(c1="4f86c8", c2="f7ecd6", graine=0):
    """Un ballon à l'ancre : sa nacelle est assez large pour s'y poser (y = 0), l'enveloppe est au-dessus."""
    nac = lambda p: np.maximum(tour([(-1.5, 1.5), (-1.2, 1.9), (-0.1, 2.15), (0.35, 2.25)])(p), -tour([(0.0, 1.95), (0.5, 2.05)])(p))
    env = lambda p: np.abs(np.sqrt((p[:, 0] / 4.6) ** 2 + ((p[:, 1] - 13.0) / 5.4) ** 2 + (p[:, 2] / 4.6) ** 2) * 4.6 - 4.6) - 0.12
    P = [P_("bois", "c08a4c", nac, (-2.5, -1.8, -2.5), (2.5, 0.6, 2.5), 0.09, 1400)] + raies(lambda p: np.maximum(env(p), 8.9 - p[:, 1]), 8, c1, c2, (-5, 8.6, -5), (5, 18.7, 5), 0.24, 4200)
    P.append(P_("bois", "8a5a36", unir(*[boudin((2.1 * math.cos(a), 0.2, 2.1 * math.sin(a)), (3.0 * math.cos(a), 9.4, 3.0 * math.sin(a)), 0.05) for a in np.arange(8) * 0.7854]), (-3.2, 0, -3.2), (3.2, 9.6, 3.2), 0.09, 900))
    return P, [maille(nac, (-2.5, -1.8, -2.5), (2.5, 0.6, 2.5), 0.16, 600), maille(lambda p: np.maximum(env(p), 8.9 - p[:, 1]), (-5, 8.6, -5), (5, 18.7, 5), 0.42, 900)]


def boucle_train():
    """La boucle du petit train : (x, y, z) tous les 60 cm environ."""
    c = [(24.6, 1.0, 6), (24.8, 1.0, -2), (26, 2.4, -12), (31, 5.0, -21), (39, 8.0, -24), (47, 10.6, -19), (49.5, 12.2, -9), (47, 12.4, 1), (41, 9.8, 6), (35.5, 6.4, 2.5), (35, 5.2, -5), (39.5, 6.6, -10),
         (43, 6.0, -4.5), (44.5, 3.6, 5), (41, 2.2, 13), (34, 1.3, 16.5), (27.5, 1.0, 13.5)]
    n = len(c)
    P = []
    for i in range(n):
        a, b, d, e = (V(*c[(i + k) % n]) for k in (-1, 0, 1, 2))
        for t in np.arange(0, 1, 0.05):
            P.append(0.5 * (2 * b + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t * t + (3 * b - a - 3 * d + e) * t ** 3))
    P = np.array(P)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.roll(P, -1, 0) - P, axis=1))])
    m = int(s[-1] / 0.8 / 6) * 6
    Q = np.vstack([P, P[:1]])
    return np.stack([np.interp(np.arange(m) / m * s[-1], s, Q[:, i]) for i in range(3)], 1)


def fete(sol):
    W = Pays("fete", D, relief, masques)
    for (x, z, r) in ((-14.5, 16.8, 5.0), (8.2, 18.0, 3.2), (10.5, -19.0, 1.6), (21.75, -22.57, 2.1)): W.socle(x, z, r)      # les stands, et le rond des palets
    if sol:
        return W.peindre(3072, lambda x, z: lisse(52, 60, np.hypot(x, z)))
    ob, H = W.ob, W.H
    pose = lambda mod, f, x, z, a=0, y=None, r=0, **k: (W.plan.append((mod, f, k, x, z, a, y, {})), W.sans.append((x, z, r)) if r else None)
    W.sans += [(*MANEGE, 11), (*CHAPI, 13.5), (*ROUE, 7), (TRAIN[0], TRAIN[1], 17), (0, 48, 3), (-7.5, 49.5, 2)]
    pose("bourg", "arcade", 0, 40, 0, None, 2)
    # la grande roue
    pose("fete", "chevalets", *ROUE, 0, -0.1)
    ob("grande_roue", *ROUE, y=13.0, r=11.0, duree=44.0)
    ob("eclat", ROUE[0], ROUE[1], y=29.2, id=0, nom="Tout en haut de la grande roue")
    ob("plume_perdue", ROUE[0], ROUE[1], y=26.6)                   # (une nacelle passe en haut : on saute, on l'attrape, on resaute)
    # le manège et le chapiteau
    ob("manege", *MANEGE, y=0.1, r=6.0, vitesse=0.32)
    ob("roue_couleurs", -6.9, 19.4, angle=32)                    # l'orange : des quartiers rouges, des quartiers jaunes, et on la lance
    # les trois stands : chacun a son lampion, et pour lot un quartier de la roue
    ob("stand", -14.5, 16.8, id=0, angle=38)                     # le tape-taches
    ob("stand", 8.2, 18.0, id=1, angle=343)                      # le marteau
    ob("stand", 10.5, -19.0, id=2, angle=287.6)                  # les palets : la cible est à onze mètres, derrière une barrière
    W.sans += [(-14.5, 16.8, 6.2), (8.2, 18.0, 4.4), (10.5, -19.0, 3.6), (14.0, -20.0, 5.0), (18.0, -21.4, 5.0), (21.5, -22.5, 3.6)]
    ob("meche", 2.7, 13.4)                                       # le mât du feu d'artifice : sa mèche est trop haute pour le pinceau
    pose("fete", "chapiteau", *CHAPI, 0, 0.0)
    ob("bourgeon", CHAPI[0], CHAPI[1] + 4.0, y=0.0, id=0, force=20.0)
    ob("brasero", CHAPI[0] + 14.8, CHAPI[1] + 3.0, id=3, haut=22.0, r=2.4)
    W.sans.append((CHAPI[0] + 14.8, CHAPI[1] + 3.0, 2))
    ob("eclat", CHAPI[0] + 0.9, CHAPI[1], y=15.0 + 1.3, id=5, nom="Le nid du chapiteau")
    # le petit train
    b = boucle_train()
    W.plan.append(("fete", "rail", dict(pts=tuple(tuple(np.round(p, 3)) for p in b)), 0, 0, 0, 0.0, {}))
    W.chemins["train"] = [[round(float(c), 3) for c in p] for p in b]
    pose("fete", "quai", 22.0, 4.0, 0, 0.0, 3)
    ob("wagon", *b[0][[0, 2]], y=float(b[0][1]))
    i = int(np.argmax(b[:, 1]))
    ob("eclat", b[i][0], b[i][2], y=float(b[i][1]) + 1.5, id=3, nom="Le petit train")
    # le stand des ballons
    x, z = -27.0, 31.0
    pose("bourg", "etal", x, z, 150, None, 2.5)
    ob("defi", x + 3.4, z - 2.6)
    ob("pantin", x + 3.4, z - 2.6, qui="vermeil", angle=150)
    W.sans.append((x + 3.4, z - 2.6, 1.5))
    g = np.random.default_rng(12)
    B_ = []
    for k in range(10):
        a, r = 2 * math.pi * k / 10, (5.0, 9.0)[k % 2]
        bx, bz = -26 + r * math.cos(a), 18 + r * 0.8 * math.sin(a)
        B_.append([round(bx, 2), round(H(bx, bz) + (1.6, 2.6, 3.4)[k % 3], 2), round(bz, 2)])
        W.sans.append((bx, bz, 1.0))
    W.chemins["ballons"] = B_
    ob("eclat", -26, 18, 1.5, id=2, nom="Les dix ballons", condition="defi_ballons")
    # les montgolfières, au large
    ob("brasero", 47.5, 35.0, id=4, haut=26.0, r=2.6)
    W.sans.append((47.5, 35.0, 2.5))
    vol = [(66, 15.0, 50), (62, 9.5, 72), (40, 3.5, 82)]
    for k, (x, y, z) in enumerate(vol):
        if k == 2:                                           # une île, avec de quoi rentrer
            W.plan.append(("pays", "ilot", dict(r=4.2, graine=3, h=5.0), x, z, 0, y, {}))
            ob("brasero", x - 1.8, z - 1.6, y=y, id=5, haut=24.0, r=2.2)
            continue
        W.plan.append(("fete", "montgolfiere", dict(c1=("4f86c8", "f2b63c", "e2574c")[k], graine=k), x, z, 0, y, {}))
        ob("goutte", x + 0.9, z, y=y + 0.7)
    W.chemins["vol"] = [list(p) for p in vol]
    ob("eclat", vol[2][0] + 1.2, vol[2][2] + 1.0, y=vol[2][1] + 1.4, id=4, nom="De ballon en ballon")
    # les anneaux de cuivre : pendus à des ballons de Vermeil, du stand de Carmin jusqu'au-dessus du manège
    A = [(9.0, 4.9, 35.0), (15.5, 6.0, 31.5), (18.5, 7.3, 24.5), (16.0, 8.7, 17.5), (10.0, 10.0, 13.0), (3.2, 11.8, 9.4)]
    for k, (x, y, z) in enumerate(A):
        ob("anneau", x, z, y=y, support="ballon", couleur=("e2574c", "f2b63c", "4f86c8", "6fb552", "e98a7c", "8a5fb0")[k], suite=k)
    ob("etoile_tombee", 0.0, 2.6, y=10.9, id="fete")
    W.chemins["anneaux"] = [[5.5, 0.1, 37.0]] + [list(p) for p in A] + [[0.0, 10.4, 2.6]]
    # les trois lampions du feu d'artifice
    for k, (x, z) in enumerate(((-10.5, 22), (10.5, 22), (4.7, -19.0))):
        ob("brasero", x, z, id=k, haut=7.0, r=1.7)
        W.sans.append((x, z, 2))
    ob("eclat", 0, 24, 1.5, id=6, nom="Le feu d'artifice", condition="chapitre3")
    ob("eclat", 0, 30, 1.5, id=1, nom="Les perles", condition="perles")
    ob("ballon", -7.5, 49.5, vers="bourg", retour=1)
    ob("pantin", 5.0, 33.0, qui="carmin", angle=200)
    for (ax, az, bx, bz) in ((-4.6, 43, -13, 34.6), (5, 45, 13, 36.6), (-13, 12, -13, -10), (13, 12, 13, -10), (-6, -13, -15, -24), (6, -13, 8.4, -27.0)):
        ob("guirlande", ax, az, vers=[bx - ax, H(bx, bz) - H(ax, az), bz - az], h=4.8)
        W.sans += [(ax, az, 0.5), (bx, bz, 0.5)]
    W.sans += [(5, 33, 1)]
    for k, (x, z, a) in enumerate(((-8.5, 29, 90), (8.5, 28, 270), (-8.0, -14.5, 60), (8.0, -14.5, 300), (13.5, 10, 230), (-14, 9, 130))):
        pose("bourg", "etal", x, z, a, None, 2.4, c1=("e2564a", "4f86c8", "f2b63c")[k % 3], graine=k)
    for k, (x, z) in enumerate(((-4.0, 46), (4.0, 46), (-13, 40), (15, 27), (-20, -16), (15.5, -13.6), (-30, 12), (13, -33), (-14, -30))):
        pose("bourg", "massif", x, z, 0, None, 1.5, c=("e8566c", "f2b63c", "9a70d0", "5a90e0")[k % 4], graine=k % 4, l=1.0)
    for (x, z, a) in ((-12.6, -3, 80), (12.4, -4, 280), (-4, 16.5, 170), (4, 16.5, 190), (-22, -3.1, 340)):
        pose("bourg", "banc", x, z, a, None, 1.2)
    for (x, z) in ((3.6, 44), (-3.6, 44), (3.6, 25.5), (-3.6, 25.5), (-12.5, 5.5), (12.5, 4), (-24, -4.5), (20, 0.4), (4, -24), (-4, -24), (26, 38), (-16, 35)):
        ob("decor", x, z, nom="lanterne", taille=0.95, solide=0.2)
        W.sans.append((x, z, 0.7))
    for (x, z, y) in ((ROUE[0], ROUE[1], 14.6), (MANEGE[0] + 4.4, MANEGE[1], 1.6), (CHAPI[0], CHAPI[1] + 4.0, 5.2), (vol[0][0] - 0.9, vol[0][2], vol[0][1] + 0.9), (36, -6, 1.2), (-50, 20, None), (-8.5, 29, 3.9), (10, -52, None)):
        ob("perle", x, z, y=H(x, z) + 1.0 if y is None else y)
    # la Fête : des bleues, qui patinent partout, et les punaises des affiches. Une orange et une rouge, venues des Collines : elles ont toutes les deux un ennemi ici
    for (x, z, e) in ((-18, -24, "bleu"), (22, 26, "bleu"), (-44, 14, "bleu"), (-16, 44, "orange"), (30, 40, "rouge")):
        ob("tache", x, z, 0.2, encre=e)
    for k, (x, z, a) in enumerate(PANNEAUX):
        W.plan.append(("pays", "affichage", dict(graine=k + 4), x, z, a, None, {}))
    for (x, z) in ((27.0, 28.6), (-15.6, -5.6), (-34.6, 25.6)):
        ob("punaise", x, z, 0.2)
    for k, (x, z) in enumerate(((-13.6, 24.6), (10.4, 40.6))):                     # les pots de colle : l'un près de Vermeil, l'autre près de Carmin. Ils cherchent quelqu'un
        ob("colle", x, z, 0.2, id=k)
    for (pts, nb) in (([(0, 50), (0, 36), (0, 16)], 8), ([(-14, 2), (-20, 1), (-28, -2)], 4), ([(12, 1), (16, 2.6), (18.4, 3.9)], 3), ([(-6, 31), (-14, 32), (-20, 31)], 4), ([(6, 33), (18, 34), (32, 36), (43, 37)], 7), ([(0, -12), (0, -24)], 3)):
        W.file(pts, nb)
    W.rond(*CHAPI, 7.5, 8, 0.6)
    for k in range(10, len(b) - 10, 14):
        ob("goutte", b[k][0], b[k][2], y=float(b[k][1]) + 1.3)
    W.bois(44, 24, 56, 21, raide=0.5)
    for (x, z, r) in ((26.2, 13.8, 1.0), (41.6, 35.5, 1.0), (28.1, -36.8, 1.0)):     # (l'arbre des rails, celui du bout du chemin)
        W.ote(x, z, r)
    poser_phare(W, "rouge", 30, -39, 215)
    tour_phare(W, "rouge", 30, -39, 215)
    ob("pique", -7.5, 46.6, angle=150, panneau=[1.7, -0.6], vent=[[x, H(x, z), z] for (x, z) in ((14, 30), (36, 32), (32, -14), (0, -12), (-28, 14), (-22, 34), (16, 22))])
    ob("ciel_fete", 0, 0, y=0.0, si="bouquet")
    W.batir()
    W.terrain()
    W.ecrire(dict(titre="La Fête Foraine", arrivee=[0, H(0, 48) + 0.4, 48.5], rayon=170, rayon_eclat=26, musique="fete", roche="e8b890", fond=-9), (lambda x, z: np.hypot(x, z) < 56, 57, 16000))


if __name__ == "__main__":
    fete("--sol" in sys.argv)
