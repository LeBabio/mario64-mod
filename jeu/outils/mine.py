#!/usr/bin/env python3
"""
La Mine de Cristal (chapitre 3, le rouge), construite autour de la voie du wagonnet (docs/nouvelle_mine.md) :
la gare, la grande salle et son gouffre, la galerie noire, le lac, le puits, la forge.

    python3 outils/mine.py            (la roche : grotte.py ; le tracé des voies : reseau_mine.py ; les rails et les ponts : voies_mine.py)
"""
import math

import numpy as np

import grotte as G
import reseau_mine as R
import voies_mine as VM
from bati import maille, smax
from bourg import P_
from pays import Pays, solide
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

D = 130.0


def creuser(W):
    v, n, t = G.creuse()
    c = G.couleurs(v, n)
    surf, m = [], 24.0
    ce = v[t].mean(1)
    cle = np.floor(ce[:, 0] / m).astype(int) * 10000 + np.floor(ce[:, 2] / m).astype(int) * 100 + np.floor(ce[:, 1] / 20.0).astype(int)
    for k in np.unique(cle):
        u, i = np.unique(t[cle == k], return_inverse=True)
        surf.append(W.N.surface("roche", v[u], n[u], np.zeros((len(u), 2)), c[u], i.reshape(-1, 3)))
    W.pose_terrain(surf, v[t].reshape(-1, 3))


def voies(W):
    B, coll, infos = VM.construire()
    surf = [W.N.surface(tex, v, n, np.zeros((len(v), 2)), c, t) for (tex, v, n, c, t) in B.pieces()]
    W.N.batis.append(dict(nom="voies", pos=[0, 0, 0], surfaces=surf, collision=dict(debut=W.N.ajoute(coll.reshape(-1, 3), "<f4"), sommets=len(coll))))
    return infos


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


def cabine():
    """La cabine de l'aiguilleur, sur ses pilotis : ronde, vitrée tout autour, un toit pointu."""
    r = 2.0
    y = 2.7
    pieds = unir(*[boudin((1.45 * math.cos(a), -0.5, 1.45 * math.sin(a)), (1.2 * math.cos(a), y - 0.22, 1.2 * math.sin(a)), 0.15) for a in (0.78, 2.36, 3.93, 5.50)])
    croix = unir(*[boudin((1.4 * math.cos(a), 0.5, 1.4 * math.sin(a)), (1.25 * math.cos(a + 1.571), y - 0.4, 1.25 * math.sin(a + 1.571)), 0.07) for a in (0.78, 2.36, 3.93, 5.50)])
    plancher = tour([(y - 0.16, r + 0.45), (y, r + 0.45)])
    bas = lambda p: np.maximum(tour([(y, r), (y + 1.0, r + 0.05)])(p), -tour([(y - 0.1, r - 0.14), (y + 1.2, r - 0.10)])(p))
    poteaux = unir(*[boudin((r * math.cos(a), y + 0.8, r * math.sin(a)), (r * math.cos(a), y + 2.35, r * math.sin(a)), 0.075) for a in np.arange(8) * math.pi / 4 + 0.39], anneau((0, y + 1.02, 0), r + 0.02, 0.09), anneau((0, y + 2.3, 0), r, 0.10))
    toit = lambda p: np.maximum(tour([(y + 2.25, r + 0.62), (y + 2.55, r + 0.30), (y + 3.3, 1.0), (y + 4.1, 0.14), (y + 4.3, 0.10)])(p), -tour([(y + 2.1, r + 0.4), (y + 2.45, r + 0.1), (y + 3.1, 0.9)])(p))
    porte = lambda p: np.maximum(np.abs(p[:, 0]) - 0.55, np.maximum(-p[:, 2], y - p[:, 1]))       # l'entrée, au sud
    b2 = lambda p: np.maximum(bas(p), -porte(p))
    marches = unir(*[boite((0, y * (k + 1) / 8 - 0.05, r + 0.5 + 0.34 * (7 - k)), (0.55, 0.06, 0.19), 0.03) for k in range(8)], boudin((0.62, 0, r + 3.1), (0.62, y, r + 0.3), 0.08), boudin((-0.62, 0, r + 3.1), (-0.62, y, r + 0.3), 0.08))
    lo, hi = (-2.8, 2.3, -2.8), (2.8, 7.3, 2.8)
    P = [P_("bois", "8a5a36", unir(pieds, croix), (-1.9, -0.6, -1.9), (1.9, 3, 1.9), 0.09, 900), P_("bois", "a8764a", plancher, lo, (2.8, 2.9, 2.8), 0.09, 260), P_("bois", "4f8f86", b2, lo, (2.8, 4, 2.8), 0.08, 1100),
         P_("bois", "f6ead0", poteaux, lo, (2.8, 5.4, 2.8), 0.06, 1300), P_("tuile", "c65a48", toit, lo, hi, 0.10, 900), P_("bois", "a8764a", marches, (-0.9, -0.1, 1.9), (0.9, 3, 5.5), 0.06, 700)]
    # ses leviers, en rang le long de la rambarde, face à l'entrée : un par aiguillage, et beaucoup d'autres
    tiges, socle, pommes = [], [], {"f2b01e": [], "3a7bd5": [], "5aa845": [], "d8423a": []}
    for i, a in enumerate(np.linspace(math.radians(192), math.radians(348), 12)):
        x, z, pen = 1.60 * math.cos(a), 1.60 * math.sin(a), (-0.16, 0.10, -0.05, 0.17, -0.12, 0.04)[i % 6]
        b = (x + pen * math.sin(a), y + 0.86, z - pen * math.cos(a))
        socle.append(boudin((x, y, z), (x, y + 0.16, z), 0.13)); tiges.append(boudin((x, y + 0.1, z), b, 0.026))
        pommes[list(pommes)[(i * 3 + i // 4) % 4]].append(boule(b, 0.068))
    L0, L1 = (-1.9, y - 0.02, -1.9), (1.9, y + 1.05, 0.2)
    P += [P_("uni", "5a6a86", unir(*socle, *tiges), L0, L1, 0.032, 1500)] + [P_("uni", k, unir(*q), L0, L1, 0.034, 340) for k, q in pommes.items()]
    rampe = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - 0.72, p[:, 1] - y * np.clip((r + 3.2 - p[:, 2]) / 2.9, 0, 1)), np.maximum(p[:, 2] - r - 3.25, np.maximum(r - p[:, 2], p[:, 1] - y)))
    S = [maille(plancher, lo, (2.8, 2.9, 2.8), 0.14, 200), maille(b2, lo, (2.8, 4, 2.8), 0.12, 500), maille(toit, lo, hi, 0.2, 260), maille(rampe, (-0.9, -0.3, 1.8), (0.9, 3, 5.5), 0.14, 160), maille(pieds, (-1.9, -0.6, -1.9), (1.9, 3, 1.9), 0.13, 260)]
    return P, S


def chapeau_four():
    """Le chapeau du fourneau : un grand couvercle de cuivre, tombé là."""
    f = lambda p: np.maximum(tour([(0, 2.1), (0.22, 2.15), (0.35, 1.7), (0.9, 1.25), (1.15, 1.2), (1.3, 0.5), (1.62, 0.42), (1.7, 0.2)])(p), -tour([(-0.1, 1.9), (0.7, 1.1)])(p))
    A = solide("uni", "c98a52", f, (-2.4, -0.1, -2.4), (2.4, 1.9, 2.4), 0.09, 1400, 0.16)
    cer = unir(anneau((0, 0.12, 0), 2.12, 0.09), anneau((0, 1.02, 0), 1.24, 0.07))
    return [A[0], P_("uni", "8a5a36", cer, (-2.4, -0.1, -2.4), (2.4, 1.2, 2.4), 0.06, 900)], [A[1]]


def quai(l=9.0, p=3.0):
    """Un quai de gare en bois, une marche de chaque côté."""
    f = boite((0, 0.10, 0), (l / 2, 0.24, p / 2), 0.05)
    pl = unir(*[boite((-l / 2 + 0.3 + 0.6 * k, 0.36, 0), (0.27, 0.05, p / 2 + 0.06), 0.02) for k in range(int(l / 0.6))])
    return [P_("bois", "7a5232", f, (-l / 2 - 0.2, -0.3, -p / 2 - 0.2), (l / 2 + 0.2, 0.5, p / 2 + 0.2), 0.10, 200), P_("bois", "b07a45", pl, (-l / 2 - 0.2, 0.2, -p / 2 - 0.2), (l / 2 + 0.2, 0.5, p / 2 + 0.2), 0.07, 1500)], \
           [maille(boite((0, 0.08, 0), (l / 2, 0.33, p / 2 + 0.06), 0.03), (-l / 2 - 0.2, -0.3, -p / 2 - 0.2), (l / 2 + 0.2, 0.5, p / 2 + 0.2), 0.16, 120)]


def teinte(x, z):
    return "%02x%02x%02x" % G.SALLES[G.salle_de(x, z)[0]][7]


def mine():
    relief = np.vectorize(lambda x, z: G.hauteur(float(x), float(z)))
    W = Pays("mine", D, relief, lambda x, z: (9 + 0 * x,) * 3)
    creuser(W)
    voies(W)
    ob, H = W.ob, W.H
    pose = lambda mod, f, x, z, a=0, y=None, **k: W.plan.append((mod, f, k, x, z, a, y, {}))

    def loin_des_voies(x, z, d, y=None):
        """Assez loin de toutes les voies (à cette hauteur) ?"""
        m = np.hypot(G.AXE[:, 0] - x, G.AXE[:, 2] - z)
        if y is not None:
            m = m[np.abs(G.AXE[:, 1] - y) < 7.0]
        return not len(m) or m.min() > d

    # ---------------------------------------------------------------- la gare : on arrive à pied, un wagonnet attend
    ob("panorama", 0, 123.6, y=1.9, l=8.0, h=5.6, image="panorama_montagne", angle=180, plein=True)
    ob("passage", 0, 122.0, l=2.8, angle=180, vers="grandpays")
    ob("lumiere", 0, 120.0, 2.6, couleur="fff0c8", portee=13.0, force=9.0)
    pose("mine", "quai", 0.2, 92.6, 90, 0.0, l=9.0, p=3.0)
    pose("mine", "quai", -18.6, 84.5, 90, 0.0, l=8.4, p=3.6)
    pose("mine", "chapeau_four", -19.6, 84.0, 20, 0.40)
    ob("eclat", -19.6, 84.0, y=0.40 + 1.7 + 1.3, id=5, nom="Le chapeau du fourneau", condition="descente")
    ob("eclat", 13.0, 91.0, 1.5, id=2, nom="Les perles", condition="perles")
    # avec le violet, on revient : la réserve, derrière les barreaux
    yr = H(66.5, 81.5)
    pose("pays", "aiguille", 66.5, 81.5, 0, yr - 0.2, h=5.2, r=1.5, c="c2b0e2", mousse="d6ac7a", graine=1)
    ob("ombre", 62.4, 77.6, y=1.6, r=1.3)
    ob("ombre", 62.6, 83.2, y=3.3, r=1.3)
    ob("eclat", 66.5, 81.5, y=yr + 5.0 + 1.35, id=6, nom="La réserve aux barreaux")
    W.chemins["reserve"] = [[62.4, 1.6, 77.6], [62.6, 3.3, 83.2], [66.5, yr + 5.0, 81.5]]
    # ---------------------------------------------------------------- la grande salle
    pose("mine", "cabine", 3.0, 26.0, 90, H(3.0, 26.0) - 0.05)
    pose("pays", "aiguille", 10.6, -7.0, 0, -26.0, h=27.0, r=2.1, c="a8b4d4", mousse="d6ac7a", graine=3)
    ob("eclat", 10.6, -7.0, y=1.0 + 1.4, id=1, nom="Au milieu du gouffre")
    W.chemins["pilier"] = [[10.6, 1.0, -7.0]]
    ob("duel", -31.0, -2.0, y=H(-31, -2))                           # après la forge : pour rejouer
    # les anneaux de cuivre : on tourne au-dessus du gouffre jusqu'à une colonne (scripts/compas.gd)
    A = []
    for k in range(8):
        a = math.radians(100 - 52.4 * k)
        A.append((24 + 8.5 * math.cos(a), 5.0 + (0, 1.2, 2.4, 3.6, 4.9, 6.2, 7.6, 8.4)[k], 1.0 + 8.5 * math.sin(a)))
    for k, (x, y, z) in enumerate(A):
        s = G.SALLES["salle"]
        haut = s[4] + s[5] * (1 - math.hypot((x - s[0]) / s[2], (z - s[1]) / s[3]) ** s[6]) ** (1 / s[6])
        ob("anneau", x, z, y=round(y, 2), support="chaine", haut=round(haut - y - 0.6, 2), suite=k)
    xe, ze = 28.6, 16.2
    pose("pays", "aiguille", xe, ze, 0, H(xe, ze) - 0.3, h=round(11.3 - H(xe, ze), 2), r=2.2, c="a8b4d4", mousse="d6ac7a", graine=1)
    ob("etoile_tombee", xe, ze, y=11.0 + 1.5, id="mine")
    W.chemins["anneaux"] = [[22.6, H(22.6, 16.0), 16.0]] + [[round(c, 2) for c in p] for p in A] + [[xe, 11.0, ze]]
    # ---------------------------------------------------------------- la galerie noire : le premier soufflet, au creux du dernier lacet
    ys = H(-88.0, -46.0)
    pose("pays", "rocher_plat", -88.0, -46.0, 20, ys + 1.5, r=2.7, h=2.0, c="b8a4d8", mousse="d6ac7a", graine=2)
    ob("soufflet", -88.0, -46.0, y=ys + 1.5, id=0, angle=20)
    # ---------------------------------------------------------------- le lac : le deuxième, sur le balcon d'en face
    yl = H(-112.6, 53.4)
    pose("pays", "rocher_plat", -112.6, 53.4, 0, yl + 1.4, r=2.6, h=2.0, c="8fcaca", mousse="d6ac7a", graine=1)
    ob("soufflet", -112.6, 53.4, y=yl + 1.4, id=1, angle=90)
    ob("eclat", G.LAC[0] + 4.0, G.LAC[1] + 2.0, y=-5.2, id=0, nom="Le lac de cristal")
    # ---------------------------------------------------------------- le puits : le troisième tout en haut ; et avec le rouge, l'air chaud
    ob("soufflet", 97.6, -17.0, y=24.7, id=2, angle=270)
    ob("brasero", 100.0, 6.0, y=H(100, 6), id=0, haut=36.0, r=2.6)
    pose("mine", "corniche", 112.6, 9.6, 0, 36.0, r=3.4)
    ob("eclat", 112.2, 9.4, y=36.0 + 1.4, id=3, nom="Le puits d'air chaud")
    ob("ciel_puits", 100.0, 6.0, y=47.0, r=15.0)
    # ---------------------------------------------------------------- Grenat, dans sa cabine ; son ardoise l'attend sur le quai d'honneur (scripts/grenat.gd)
    ob("grenat", 2.5, 26.3, y=H(3.0, 26.0) + 2.70, angle=215)
    ob("ardoise_mine", -17.5, 87.5, y=0.41, angle=125)
    # ---------------------------------------------------------------- trois épreuves, jamais obligatoires (scripts/objets_mine.gd) ; au bout de chacune, une perle
    ob("fissure", 21.0, 32.5, y=0.0, angle=180, long=11.0)
    ob("perle", 23.2, 21.6, y=H(23.2, 21.6) + 1.0, teinte="jaune", apres="fissure_mine")
    pose("pays", "aiguille", -43.0, 2.0, 0, H(-43.0, 2.0) - 0.3, h=round(7.3 - H(-43.0, 2.0) + 0.3, 2), r=2.2, c="a8b4d4", mousse="d6ac7a", graine=2)
    pose("pays", "aiguille", -37.5, -1.0, 0, H(-37.5, -1.0) - 0.3, h=round(14.2 - H(-37.5, -1.0) + 0.3, 2), r=2.2, c="a8b4d4", mousse="d6ac7a", graine=0)
    ob("perle", -37.5, -1.0, y=14.2 + 1.1, teinte="vert")
    W.chemins["colonnes"] = [[-43.0, 7.3, 2.0], [-37.5, 14.2, -1.0]]
    lv = []
    Pm, lm = R.voie("montee"), R.longueurs(R.voie("montee"))
    for s0 in (32, 55, 79, 103):                                  # onze mètres droit devant, là où la voie tourne
        k = int(np.argmin(np.abs(lm - s0)))
        t = Pm[k + 1] - Pm[k - 1]
        q = Pm[k] + 11.0 * np.array([t[0], 0, t[2]]) / math.hypot(t[0], t[2]) + np.array([0, 3.3, 0])
        y = np.arange(q[1] + 1, q[1] + 25, 0.25)
        c = G.champ(np.stack([np.full_like(y, q[0]), y, np.full_like(y, q[2])], 1))
        lv.append([round(float(a), 2) for a in q] + [round(float(y[np.argmax(c < 0)] - q[1]) if (c < 0).any() else 12.0, 1)])
    ob("lanternes_voie", lv[0][0], lv[0][2], y=lv[0][1], ou=lv)
    W.chemins["lanternes_mine"] = [q[:3] for q in lv]
    k = int(np.argmin(np.abs(lm - (lm[-1] - 7.0))))
    ob("perle", float(Pm[k][0]), float(Pm[k][2]), y=float(Pm[k][1]) + 1.5, teinte="orange", apres="lanternes_mine")
    ob("passage", 87.7, -32.0, y=24.7, l=2.2, angle=0, vers="grandpays", par="mine_haut")
    ob("lumiere", 88.0, -30.5, y=27.0, couleur="d8ecff", portee=12.0, force=8.0)
    # ---------------------------------------------------------------- la forge
    pose("mine", "fourneau", 0, -96, 0, 8.0)
    ob("pigment", 0, -87.5, 1.5, couleur="rouge", condition="soufflets", sauf="pigment:rouge")
    ob("foyer", 0, -96 + 4.60, y=8.0)                             # la gueule du four : noire et froide, puis pleine de feu
    ob("duel", 0.0, -86.6, y=H(0, -86.6), forge=True)             # Fusain, assis devant la forge froide, une fois les trois soufflets en marche
    ob("trouvaille", -13.0, -104.0, 1.1, quete="basile", id=5)
    ob("eclat", 92.0, -62.5, 1.5, id=4, nom="La galerie murée")
    # ---------------------------------------------------------------- ce que lisent les voies : barrages, cloches, aiguillages (scripts/objets_mine.gd)
    for nom, v in R.VOIES.items():
        P, l = R.voie(nom), R.longueurs(R.voie(nom))
        for (s, genre, i) in R.barrages(nom):
            k = int(np.argmin(np.abs(l - s)))
            t = P[min(k + 1, len(P) - 1)] - P[max(0, k - 1)]
            ob("barrage", P[k][0], P[k][2], y=round(float(P[k][1]) - 0.1, 3), quoi=genre, id=i, l=6.6, h=5.8, angle=round(math.degrees(math.atan2(t[0], t[2])) % 360, 1))
    for nom in ("R", "A", "X", "F", "D"):
        n = R.NOEUDS[nom]
        ob("aiguillage", n[0], n[1], y=n[2], noeud=nom)
    ob("wagonnet", *[float(c) for c in R.voie("gare")[8][[0, 2]]], y=0.0, voie="gare", s=4.0)
    # les cloches : le wagonnet arrive en roulant, depuis « de »
    for (nom, s, de, cote) in (("gare", 5.0, 0.5, 1), ("ligne", 11.0, 1.0, 1), ("tunnel", -7.0, -24.0, -1), ("noire", 128.0, 112.0, 1), ("lac", 60.0, 44.0, -1), ("rive", 8.0, 1.0, 1), ("gouffre", 128.0, 108.0, 1), ("gouffre", -5.0, -9.0, -1),
                               ("noire", -8.0, -24.0, 1), ("muree", -6.0, -14.0, 1), ("reserve", -7.0, -22.0, -1), ("lanternes", -4.0, -12.0, 1)):
        P, l = R.voie(nom), R.longueurs(R.voie(nom))
        s, de = (s if s > 0 else l[-1] + s), (de if de > 0 else l[-1] + de)
        k = int(np.argmin(np.abs(l - s)))
        t = P[min(k + 1, len(P) - 1)] - P[max(0, k - 1)]
        t /= math.hypot(t[0], t[2])
        essais = [(P[k] + t * a + np.array([t[2], 0, -t[0]]) * c * d) for c in (cote, -cote) for a in (0, 1.5, -1.5, 3) for d in (2.3, 2.7)]
        bon = [q for q in essais if abs(H(q[0], q[2]) - P[k][1]) < 0.9 and loin_des_voies(q[0], q[2], 1.9, P[k][1])]
        if not bon:
            print("pas de place pour la cloche :", nom, s, [round(H(q[0], q[2]) - float(P[k][1]), 1) for q in essais])
            continue
        q = bon[0]
        ob("cloche_voie", round(float(q[0]), 2), round(float(q[2]), 2), y=H(q[0], q[2]), voie=nom, s=round(float(s), 1), de=round(float(de), 1), angle=round(math.degrees(math.atan2(P[k][0] - q[0], P[k][2] - q[2])) % 360, 1))
    # ---------------------------------------------------------------- les lampes : deux brûlent encore à l'entrée ; les autres attendent un peu de jaune, ou la forge
    for k, (x, z) in enumerate(((6.4, 107), (-6.0, 107), (7.6, 77.5), (-10.5, 33.0), (-31, 5.5), (37.5, 6.0), (-62.5, 3.0), (-83.5, -25.0), (-83.0, -52.0), (-79.5, 37.0), (-109.0, 50.5), (93.0, 2.5), (-11.5, -80.5), (17.0, -86.0))):
        ob("lampe_mine", x, z, id=k, allumee=k < 2)
    # ---------------------------------------------------------------- les cristaux, les champignons, les pierres
    g = np.random.default_rng(6)
    Cs = ("8fd6f0", "9fe0c8", "f2d080", "7fb0f0")
    n = 0
    for (x, z, h, k) in ((-17, 103, 2.6, 0), (17, 104, 2.0, 1), (-20, 94, 1.8, 2), (21, 88, 2.4, 0), (-41, 6, 3.6, 0), (-37, -16, 3.0, 3), (-24, 27, 2.4, 1), (41, -6, 3.4, 3), (38, 15, 2.6, 1), (28, 27, 2.8, 0), (22, -31, 3.0, 2), (-16, -31, 2.6, 0),
                         (-66, -9, 1.8, 1), (-112, -45, 3.2, 3), (-94, -28, 2.6, 0), (-102, -52, 2.8, 3), (-74, -20, 2.2, 0), (-73, 58, 3.2, 1), (-80, 65, 2.6, 0), (-121, 38, 2.6, 0), (-100, 30, 3.4, 1), (-84, 28.5, 2.4, 3), (109, -3, 2.2, 2), (112, 12, 2.6, 2),
                         (-24, -84, 2.6, 2), (24, -90, 2.8, 2), (-20, -106, 3.2, 2), (18, -108, 3.0, 2), (56, 86, 2.6, 4), (69, 76, 3.0, 4), (57, 73, 2.2, 4), (95, -71, 2.6, 0), (82, -72, 2.0, 1)):
        if not loin_des_voies(x, z, 2.6, H(x, z)):
            print("cristal sur la voie :", x, z)
            continue
        c = (Cs + ("b48cf0",))[k]
        pose("pays", "cristal", x, z, round(g.uniform(0, 360), 1), H(x, z) - 0.1, h=h, c=c, graine=n % 4)
        if n % 2 == 0:
            s = G.SALLES[G.salle_de(x, z)[0]]
            ob("lumiere", x + (s[0] - x) * 0.08, z + (s[1] - z) * 0.08, 2.2, couleur=c, portee=13.0, force=6.0)
        n += 1
    for k, (x, z, c, e) in enumerate(((-13, 108, "6fe0d0", 1.3), (14, 82, "f0a8e0", 1.0), (-43, -4, "6fe0d0", 1.8), (-29, 22, "8fe88f", 1.6), (40, 4, "f0a8e0", 1.8), (31, -24, "8fe88f", 1.5), (-8, -31, "6fe0d0", 1.4), (-53, -9, "6fe0d0", 1.2),
                                      (-79, -27, "f0a8e0", 1.7), (-100, -27, "6fe0d0", 2.0), (-114, -30, "8fe88f", 1.8), (-94, -52, "f0a8e0", 2.0), (-84, -41, "6fe0d0", 1.5), (-106, -10, "8fe88f", 1.4), (-70, -30, "f0a8e0", 1.3),
                                      (-75, 30, "f0a8e0", 1.6), (-117, 63, "6fe0d0", 1.8), (-90, 69, "8fe88f", 1.4), (89, 14, "ffd080", 1.4), (-28, -96, "ffd080", 1.6), (12, -100, "ffd080", 1.5), (91, -72, "6fe0d0", 1.2))):
        if not loin_des_voies(x, z, 2.2, H(x, z)):
            print("champignon sur la voie :", x, z)
            continue
        pose("mine", "champignons", x, z, k * 70, H(x, z) - 0.05, c=c, graine=k % 3, e=e)
        ob("lumiere", x, z, 1.6 * e, couleur=c, portee=7.0 + 2 * e, force=5.0)

    def voute(x, z, y0):
        y = np.arange(y0 + 5.0, y0 + 60.0, 0.25)
        d = G.champ(np.stack([np.full_like(y, x), y, np.full_like(y, z)], 1))
        return float(y[np.argmax(d < 0)]) if (d < 0).any() else None
    gr = 0
    for nom, s in G.SALLES.items():
        if nom in ("puits", "lune"):
            continue
        for k in range(16 if s[2] > 40 else 10 if s[2] > 20 else 4):
            a, q = g.uniform(0, 6.283), g.uniform(0.15, 0.80)
            x, z = s[0] + s[2] * q * math.cos(a), s[1] + s[3] * q * math.sin(a)
            y = voute(x, z, s[4])
            gr += 1
            h = 2.4 + 0.6 * (gr % 4)
            if y is None or not loin_des_voies(x, z, 3.4, y - h) or nom == "forge" and math.hypot(x, z + 96) < 7:
                continue
            pose("mine", "stalactites", round(x, 2), round(z, 2), gr * 40, round(y + 0.2, 2), n=4 + gr % 3, h=round(h, 1), c="%02x%02x%02x" % tuple(int(min(255, i * 1.04)) for i in s[7]), graine=gr % 5)
    for k, (x, z, h) in enumerate(((-22, 88, 2.4), (20, 98, 3.4), (-43, 11, 3.8), (-33, -24, 3.2), (35, 24, 3.4), (42, 10, 2.8), (12, -33, 3.0), (-27, -29, 2.6), (-115, -40, 3.6), (-90, -57, 3.2), (-67, -17, 2.2), (-107, -48, 2.6), (-69, 50, 3.4), (-122, 45, 2.8),
                                   (-103, 26, 3.0), (-30, -90, 3.4), (9, -115, 2.8), (27, -98, 3.0), (113, 1, 2.6), (65, 71.8, 2.4), (95, -62, 2.2))):
        if loin_des_voies(x, z, 2.4, H(x, z)):
            pose("mine", "stalagmite", x, z, k * 50, H(x, z) - 0.1, h=h, r=round(0.55 + h * 0.13, 2), c=teinte(x, z), graine=k % 4)
        else:
            print("stalagmite sur la voie :", x, z)
    for (x, z, t) in ((-15, 109, 1.3), (18, 93, 1.1), (-38, 18, 1.4), (33, -18, 1.3), (-20, -27, 1.2), (-98, -50, 1.4), (-75, 65, 1.2), (-26, -106, 1.4), (22, -101, 1.2)):
        ob("decor", x, z, -0.05, nom="rocher", taille=t, solide=0.6, nue=1)
    for (x, z) in ((9.5, 104.5), (10.8, 103.6), (-9.6, 88.0), (15, -83)):
        ob("caisse", x, z)
    for (x, z, a) in ((9.6, 99.0, 262), (-9.5, 101.5, 110)):
        W.plan.append(("bourg", "banc", {}, x, z, a, None, {}))
    # ---------------------------------------------------------------- les perles, les gouttes, et ceux qui rôdent
    for (x, z, y) in ((-36.0, 12.5, 1.0), (G.LAC[0] - 5.0, G.LAC[1] - 4.0, -4.6), (-106.0, -14.0, 1.0), (108.5, -2.0, 1.0), (22.0, -104.0, 1.0)):
        ob("perle", x, z, y=max(y, H(x, z) + 0.9) if y > 0 else y)
    for (x, z, e) in ((-9, 80, "vert"), (-35, -9, "vert"), (30, -17, "vert"), (-98, -36, "vert"), (-30, 18, "orange"), (11, 78, "violet")):
        ob("tache", x, z, 0.2, encre=e)
    for (x, z) in ((-22, -92), (-26, -12)):
        ob("taillecrayon", x, z, 0.1)
    ob("gomme", 14, -90, 1.0, si="blanc_bourg")
    # des gouttes entre les rails : elles montrent la voie
    for nom, de, a, nb in (("gare", 6, 14, 2), ("quai", 4, 14, 3), ("ligne", 3, 18, 3), ("tunnel", 12, 66, 7), ("noire", 14, 220, 22), ("lac", 14, 78, 8), ("rive", 6, 50, 5), ("rive", 72, 150, 7), ("gouffre", 16, 96, 9), ("gouffre", 124, 170, 5),
                           ("gouffre", 196, 380, 16), ("raccourci", 30, 100, 6), ("muree", 8, 30, 3), ("montee", 20, 110, 8), ("viaduc", 6, 60, 5), ("lanternes", 8, 90, 8), ("reserve", 30, 54, 3)):
        P, l = R.voie(nom), R.longueurs(R.voie(nom))
        for s in np.linspace(de, min(a, l[-1] - 3), nb):
            k = int(np.argmin(np.abs(l - s)))
            ob("goutte", round(float(P[k][0]), 2), round(float(P[k][2]), 2), y=round(float(P[k][1]) + 1.3, 2))
    W.rond(G.LAC[0], G.LAC[1], 7.0, 6, y=-3.0)
    W.rond(0, -86.8, 3.4, 6, 0.6)
    for k in range(6):
        ob("goutte", 100.0, 6.0, y=8.0 + 5.0 * k)
    W.batir()
    W.ecrire(dict(titre="La Mine de Cristal", arrivee=[0, H(0, 113) + 0.4, 113.0], rayon=150, rayon_eclat=24, musique="mine", ambiance="mine", fond=-15, ambiance_eau=True,
                  arrivees=dict(grandpays=[0, H(0, 114) + 0.4, 114.0, 180], mine_haut=[89.5, 25.2, -26.0, 180]), eaux=[[-113, 31, -80, 71, G.EAU]], voies=R.infos()))


if __name__ == "__main__":
    mine()
