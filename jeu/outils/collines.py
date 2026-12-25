#!/usr/bin/env python3
"""
Les Collines (chapitre 2, le vert) : une ferme ronde, un chêne géant, un labyrinthe de haies, la clairière du Roi des taches,
et au-dessus, un verger qui flotte.

    python3 outils/collines.py           # le lieu
    python3 outils/collines.py --sol     # la peinture du sol
"""
import math
import sys

import numpy as np

import bati as B
from bati import Piece, maille, smax
from bourg import P_, bruit2, dist_rue, lisse, lisser_pts
from pays import Pays, monte, points_plateaux, porte, solide, poser_phare, tour_phare
from sculpture import V, boite, boule, boudin, fondre, tour, unir

D = 104.0
CHENE, LABY, ROI, FALAISE, GROTTE, FERME = (4.0, 2.0), (-56.0, 20.0), (0.0, -60.0), (58.0, -26.0), (-50.0, -44.0), (36.0, 54.0)
R_LABY = 20.5
RUES = [(lisser_pts(p), w) for (p, w) in (
    ([(0, 89), (3, 76), (-3, 58), (2, 40), (2, 22), (3, 12)], 2.0), ([(0, 52), (13, 52), (22, 46.6), (31, 45.6)], 1.5), ([(-2, 46), (-16, 38), (-30, 26), (-36, 20)], 1.5),
    ([(-2, 8), (-10, -8), (-6, -26), (-1, -42), (0, -55)], 1.8), ([(8, -4), (24, -12), (40, -20), (52, -24)], 1.4), ([(-12, -14), (-28, -28), (-42, -38)], 1.3), ([(3, 14), (14, 8), (30, 2.5), (48, 6), (66, 13), (84, 15), (112, 15)], 1.7))]

# la colline que Garance avait tracée sous le verger : un chemin qui monte en s'enroulant autour d'un piton (scripts/objets_recits.gd)
TERRIERS = ((-41.0, -13.0, 60), (37.0, -39.0, 25))          # le noir, le bouché : x, z, vers où regarde la bouche
TROUS = ((26.0, 66.0),)                                     # la voleuse : trois trous autour d'ici
TRACES = (((-6, -24), (-6, -34), (-1.5, -48)), ((-22, -21), (-29, -17), (-35.5, -10)), ((41, -21), (41, -28), (40.5, -33.5)), ((13.5, 53), (18, 59), (22, 64)))
BUTTE = dict(x=18.0, z=-22.0, y0=2.04, y1=30.70, depart=60.0, tours=1.2, r0=12.5, pas=2.45)


def relief(x, z):
    r, a = np.hypot(x, z), np.arctan2(z, x)
    y = 2.6 + 2.0 * np.sin(x / 15.0 + 1.1) * np.cos(z / 17.0 - 0.4) + 1.1 * np.sin(x / 8.0 - z / 11.0) + 0.12 * np.sin(x / 3.1 + z / 3.9)
    y = y + 5.0 * np.exp(-((x - 30) ** 2 + (z - 24) ** 2) / 130.0) + 4.0 * np.exp(-((x + 24) ** 2 + (z - 62) ** 2) / 160.0) + 2.5 * np.exp(-((x + 26) ** 2 + (z + 8) ** 2) / 120.0)
    # la falaise de l'est : un plateau de 12 m, tout droit
    c = np.maximum(np.abs(z - FALAISE[1]) - 13.0, FALAISE[0] + 2.5 * np.sin(z / 6.0) * lisse(5, 9, np.abs(z - FALAISE[1])) - x)
    y = y * lisse(-3.0, 3.0, c) + 14.5 * lisse(1.2, -0.6, c) + 2.5 * (1 - lisse(-3.0, 3.0, c)) * lisse(-0.6, 1.2, c)
    b = r - (88 + 3.0 * np.sin(3 * a + 2.0) + 1.6 * np.sin(5 * a))
    return y + (19 + 2.6 * np.sin(a * 8) + 1.2 * np.sin(a * 19)) * lisse(0, 14, b) * lisse(4.0, 13.0, dist_rue(x, z, RUES[-1][0]))


def masques(x, z):
    n = 0.30 * bruit2(x, z, 2.6, 1) + 0.18 * bruit2(x, z, 1.0, 2)
    terre = np.min([dist_rue(x, z, p) - w for (p, w) in RUES] + [np.hypot(x - LABY[0], z - LABY[1]) - 19.6, np.hypot(x - ROI[0], z - ROI[1]) - 5.5], axis=0)
    return 9 + 0 * x, terre + n, 9 + 0 * x


# ------------------------------------------------------------------------------------------------ les haies
ANNEAUX = ((R_LABY, 90), (16.0, 250), (11.5, 60), (7.0, 215))          # rayon, angle du passage (0 = +z, 90 = +x)
CLOISONS = ((16.0, R_LABY, 112), (11.5, 16.0, 272), (7.0, 11.5, 40), (11.5, 16.0, 150))


def haies(h=3.3):
    e = 0.62
    def f(p):
        r, a = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 0], p[:, 2])
        d = np.full(len(p), 9.0)
        for (R, g) in ANNEAUX:
            t = np.abs((a - math.radians(g) + math.pi) % (2 * math.pi) - math.pi) * R
            d = np.minimum(d, np.hypot(np.maximum(np.abs(r - R), 0), np.maximum(1.75 + e - t, 0)) - e)
        for (r0, r1, g) in CLOISONS:
            u = V(math.sin(math.radians(g)), 0, math.cos(math.radians(g)))
            s = p @ u
            q = np.abs(p @ V(u[2], 0, -u[0]))
            d = np.minimum(d, np.hypot(q, np.maximum(np.maximum(r0 - s, s - r1), 0)) - e)
        on = 0.10 * np.sin(p[:, 0] * 2.1 + p[:, 1]) * np.sin(p[:, 2] * 2.3) + 0.07 * np.sin(p[:, 0] * 4.7) * np.sin(p[:, 2] * 4.3 + p[:, 1] * 3)
        return smax(d + on * 0.6, np.maximum(p[:, 1] - h, -1.4 - p[:, 1]) + on * 0.5, 0.35)
    P, S, m = [], [], 11.0
    for i in range(4):
        for j in range(4):
            lo = V(-22 + i * m, -1.4, -22 + j * m)
            g = lambda p, lo=lo: np.maximum(f(p), np.max(np.abs(p[:, [0, 2]] - (lo[[0, 2]] + m / 2)), axis=1) - m / 2 - 0.02)
            if np.min(f(np.stack(np.meshgrid(*[np.linspace(lo[k], lo[k] + (m if k != 1 else 4.6), 12) for k in range(3)]), -1).reshape(-1, 3))) > 0.4:
                continue
            P.append(P_("uni", ("4f9238", "579c3c")[(i + j) % 2], g, lo - V(0.3, 0.2, 0.3), lo + V(m + 0.3, 5.2, m + 0.3), 0.24, 1500))
            S.append(maille(g, lo - V(0.3, 0.2, 0.3), lo + V(m + 0.3, 5.2, m + 0.3), 0.32, 420))
    return P, S


def grotte():
    """Une bosse de roche creuse ; l'entrée est en +z, et une feuille du Blanc la ferme."""
    dehors = lambda p: np.sqrt((p[:, 0] / 1.15) ** 2 + (p[:, 1] / 0.95) ** 2 + p[:, 2] ** 2) - 7.2 + 0.35 * np.sin(p[:, 0] * 1.3 + 1) * np.sin(p[:, 1] * 1.1) * np.sin(p[:, 2] * 1.5)
    dedans = lambda p: np.sqrt((p[:, 0] / 1.15) ** 2 + (p[:, 1] / 0.95) ** 2 + p[:, 2] ** 2) - 5.6
    couloir = lambda p: np.maximum(np.maximum(np.where(p[:, 1] > 1.9, np.hypot(p[:, 0], p[:, 1] - 1.9), np.abs(p[:, 0])) - 1.75, -1.0 - p[:, 1]), -p[:, 2])
    f = lambda p: smax(np.maximum(dehors(p), -np.minimum(dedans(p), couloir(p))), -2.0 - p[:, 1], 0.1)
    A = solide("roche", "e2b98c", f, (-9, -2.2, -8), (9, 7.6, 8), 0.20, 5000, 0.30)
    m = lambda p: np.maximum(np.abs(dehors(p) - 0.05) - 0.16, 4.6 + 0.5 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 6) - p[:, 1])
    return [A[0], P_("uni", "7dbb45", m, (-9, 3.6, -8), (9, 7.8, 8), 0.16, 2200)], [A[1]]


def terrier(l=2.4, h=1.9):
    """Une butte de terre et d'herbe, avec un trou rond en +z. On ne peut pas y entrer : dans les chocs, le trou est plein."""
    butte = lambda p: (np.sqrt((p[:, 0] / l) ** 2 + ((p[:, 1] + 0.25) / h) ** 2 + (p[:, 2] / (l * 0.92)) ** 2) - 1.0) * 1.7 + 0.07 * np.sin(p[:, 0] * 3.1 + 1) * np.sin(p[:, 2] * 2.7) + 0.05 * np.sin(p[:, 1] * 5)
    trou = lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - 0.52) - 0.74 - 0.05 * np.sin(np.arctan2(p[:, 1] - 0.5, p[:, 0]) * 5), 0.15 - p[:, 2])
    b = lambda p: smax(butte(p), -trou(p), 0.14)
    A = [P_("roche", "b98a5e", b, (-l - 0.4, -0.6, -l - 0.4), (l + 0.4, h + 0.3, l + 0.4), 0.10, 3200)]
    herbe = lambda p: np.maximum(np.abs(butte(p) - 0.05) - 0.10, np.maximum(0.92 + 0.22 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7) - p[:, 1], -(np.hypot(p[:, 0], p[:, 1] - 0.52) - 0.98)))
    A.append(P_("uni", "7dbb45", herbe, (-l - 0.4, 0.4, -l - 0.4), (l + 0.4, h + 0.4, l + 0.4), 0.10, 1600))
    A.append(P_("uni", "2c2028", lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - 0.52) - 0.80, np.abs(p[:, 2] - 0.35) - 0.12), (-1, -0.5, 0.1), (1, 1.5, 0.6), 0.09, 120))   # le fond, tout noir
    r = unir(*[boudin((x0, y0, l * 0.90), (x1, y1, l * 0.99), 0.045, 0.02) for (x0, y0, x1, y1) in ((-0.55, 1.16, -0.30, 0.72), (0.10, 1.30, 0.16, 0.86), (0.52, 1.18, 0.40, 0.80))])
    A.append(P_("bois", "8a5f3c", r, (-0.8, 0.5, l * 0.8), (0.8, 1.5, l * 1.1), 0.04, 300))
    S = [maille(butte, (-l - 0.4, -0.6, -l - 0.4), (l + 0.4, h + 0.3, l + 0.4), 0.26, 700)]
    return A, S


def taupiniere():
    """Un trou de tache : un petit tas de terre, et du noir au milieu. On marche dessus sans rien sentir."""
    tas = lambda p: smax((np.hypot(p[:, 0], p[:, 2]) - 1.02 + 1.35 * p[:, 1] + 0.05 * np.sin(np.arctan2(p[:, 2], p[:, 0]) * 7)) * 0.6, 0.52 - np.sqrt(p[:, 0] ** 2 + p[:, 2] ** 2 + (p[:, 1] - 0.42) ** 2), 0.06)
    return [P_("roche", "b98a5e", tas, (-1.2, -0.15, -1.2), (1.2, 0.55, 1.2), 0.07, 900), P_("uni", "2c2028", tour([(-0.05, 0.60), (0.07, 0.60)]), (-0.7, -0.1, -0.7), (0.7, 0.12, 0.7), 0.06, 100)], []


def souche(r=1.2, h=1.1):
    A = solide("bois", "a8764a", tour([(-0.6, r * 1.25), (0.1, r * 1.08), (h - 0.08, r), (h, r - 0.06)]), (-r - 0.5, -0.8, -r - 0.5), (r + 0.5, h + 0.2, r + 0.5), 0.10, 500)
    return [A[0], P_("uni", "f0d5a4", tour([(h - 0.03, r - 0.16), (h + 0.03, r - 0.18)]), (-r, h - 0.2, -r), (r, h + 0.2, r), 0.07, 200)], [A[1]]


def butte(y0, y1, depart, tours, r0, pas, **_):
    """La colline de Pistache. Les hauteurs sont celles du monde ; le centre est à l'origine."""
    T, a0, fin = 2 * math.pi, math.radians(depart), 2 * math.pi * tours
    bord = lambda ph: r0 - pas * ph / T                                                  # le bord extérieur du chemin, au tour « ph »
    haut = lambda ph: y0 + (y1 - y0) * np.minimum(ph / fin, 1.0)
    onde = lambda ph: 0.14 * np.sin(ph * 7.0 + 0.6) + 0.10 * np.sin(ph * 17.0)
    def roc(p):
        r, a, y = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 2], p[:, 0]), p[:, 1]
        f = (a - a0) % T
        n = 0.30 * np.sin(y * 1.15 + 2.0 * np.sin(a * 3)) * np.sin(a * 9 + y * 0.35) + 0.22 * np.sin(a * 21 + 1.7 * np.sin(y * 0.8)) + 0.16 * np.sin(y * 2.6 + a * 5)
        d = np.full(len(p), 1e3)
        for k in (-1, 0, 1, 2):
            ph = f + T * k
            Y, E = haut(ph), bord(ph)
            creux = lisse(0.2, 1.6, Y - y)                                               # sous l'herbe, la roche rentre un peu
            pied = 1.5 * lisse(0.5, 1.7, f) * lisse(5.9, 4.9, f) * lisse(9.0, 0.0, y - y0) if k == 0 else 0.0   # au pied, elle s'évase (pas du côté de la route)
            d = np.minimum(d, smax((r - (E - 0.34 * creux + n * creux + pied + onde(ph) * (1 - creux) - 0.10)) * 0.8, y - Y + 0.14, 0.05))
        return smax(d, -2.5 - y, 0.05)
    e = r0 + 2.6
    A = P_("roche", "e2b98c", roc, (-e, -2.7, -e), (e, y1 + 0.3, e), 0.24, 11000)
    S = [maille(roc, (-e, -2.7, -e), (e, y1 + 0.3, e), 0.42, 5200)]
    g = np.random.default_rng(3)
    PH = np.arange(-0.10 * T, fin + 0.9999 * T, 0.045)
    PH = np.append(PH, fin + T)
    goutte = 0.18 + 0.30 * np.clip(np.interp(PH, np.arange(-1, 20, 0.11), g.uniform(-0.6, 1.0, 191)), 0, 1)     # l'herbe déborde, par endroits
    def ruban(coupe, tex, c, ph=PH):                                                       # une coupe (r, y) qu'on promène le long du chemin
        n, m = len(ph), len(coupe(0))
        q = np.array([coupe(i) for i in range(n)])
        an = a0 + ph
        v = np.stack([q[:, :, 0] * np.cos(an)[:, None], q[:, :, 1], q[:, :, 0] * np.sin(an)[:, None]], -1)
        du = np.gradient(v, axis=0); dv = np.gradient(v, axis=1)
        nn = np.cross(du, dv)
        nn /= np.maximum(np.linalg.norm(nn, axis=-1, keepdims=True), 1e-6)
        if (nn[:, 1, 1]).mean() < 0:
            nn = -nn
        k = np.arange(n * m).reshape(n, m)
        a_, b_, c_, d_ = k[:-1, :-1].ravel(), k[:-1, 1:].ravel(), k[1:, 1:].ravel(), k[1:, :-1].ravel()
        t = np.concatenate([np.stack([a_, b_, c_], 1), np.stack([a_, c_, d_], 1)])
        w, wn = v.reshape(-1, 3), nn.reshape(-1, 3)
        x = np.cross(w[t[:, 1]] - w[t[:, 0]], w[t[:, 2]] - w[t[:, 0]])
        t = np.where(((x * wn[t].sum(1)).sum(1) > 0)[:, None], t[:, [0, 2, 1]], t)
        return Piece(tex, c, w, wn, t)
    def herbe(i):
        ph = PH[i]; E, Y = bord(ph) + onde(ph), haut(ph)
        dedans = max(5.0, E - pas - 0.5) if ph < fin else 5.0
        fond = Y + (0.07 if ph > fin - 0.4 else 0.0)
        return [(dedans, fond), (dedans + 0.9, fond), (E - 0.75, Y), (E - 0.10, Y - 0.02), (E + 0.13, Y - 0.12), (E + 0.18, Y - 0.12 - goutte[i] * 0.6), (E + 0.04, Y - 0.16 - goutte[i]), (E - 0.42, Y - 0.10 - goutte[i])]
    H = ruban(herbe, "uni", "8fc24e")
    pc = PH[PH < fin + 0.25]
    def sente(i):
        ph = pc[i]; Y = haut(ph) + 0.035
        m = bord(ph) - pas * 0.5 - 0.02 + 0.10 * math.sin(ph * 5)
        w = (0.62 + 0.09 * math.sin(ph * 23) + 0.07 * math.sin(ph * 41 + 1)) * min(1.0, max(0.05, (fin + 0.25 - ph) * 3))
        return [(m - w, Y - 0.05), (m - w + 0.10, Y), (m, Y + 0.01), (m + w - 0.10, Y), (m + w, Y - 0.05)]
    C = ruban(sente, "uni", "ecd3a0", pc)
    return [A, H, C], S + [(H.v, H.n, H.t)]


def collines(sol):
    W = Pays("collines", D, relief, masques)
    if sol:
        W.socle(*ROI, 16, 3.0)
        return W.peindre(3584, lambda x, z: lisse(84, 96, np.hypot(x, z)))
    W.socle(*CHENE, 5.0)
    W.socle(*LABY, R_LABY + 1.5, 3.0, 5)
    W.socle(*ROI, 16, 3.0, 6)
    W.socle(*GROTTE, 9.0, 3.4, 4)
    W.socle(*FERME, 9.0, 3.6, 5)
    W.socle(*TROUS[0], 5.6, None, 4)
    for (x, z, a) in TERRIERS:
        W.socle(x, z, 3.4, None, 3)
    W.socle(FERME[0] + 13, FERME[1] - 9, 5.0, 3.6, 5)
    W.socle(FALAISE[0] - 4.5, FALAISE[1], 4.0, 2.5, 3)
    ob, H = W.ob, W.H
    # le grand chêne : onze champignons
    pl = monte(24.0, 2.6, 11, 1.5, 1.72, 1.45, 2.2, 20)
    W.plan.append(("pays", "grand_arbre", dict(h=24.0, r=2.6, plateaux=pl, couronne=8.6, champignon="e0705a"), *CHENE, 0, None, {}))
    W.sans.append((*CHENE, 7.0))
    c = W.chemins["chene"] = points_plateaux(24.0, 2.6, pl, CHENE[0], H(*CHENE), CHENE[1])
    # le labyrinthe
    W.mets("collines", "haies", *LABY, 0, 3.0, R_LABY + 1.5)
    # la clairière du Roi : des souches et des rochers tout autour
    for k in range(14):
        a = 2 * math.pi * k / 14
        if abs(math.degrees(a)) < 20 or abs(math.degrees(a) - 360) < 20:
            continue
        x, z = ROI[0] + 16.6 * math.sin(a), ROI[1] + 16.6 * math.cos(a)
        W.plan.append(("collines", "souche", dict(r=0.9 + 0.25 * (k % 3), h=0.8 + 0.4 * (k % 2)), x, z, 30 * k, None, {}))
        W.sans.append((x, z, 1.8))
    W.sans += [(*ROI, 15.5), (FALAISE[0] - 3, FALAISE[1], 5.0)]
    xl = FALAISE[0] - 2.2                                  # une dalle de roche bien droite, pour la treille
    W.plan.append(("vallee", "roche_lierre", dict(l=8.0, h=12.05, prof=5.0, c="e2b98c", fond=3.0, graine=2), xl, FALAISE[1], 270, 2.5, {}))
    # les trois terriers du Roi, et les traces de pattes qui y mènent (scripts/objets_gardiens.gd)
    for k, (x, z, a) in enumerate(TERRIERS):
        W.plan.append(("collines", "terrier", {}, x, z, a, None, {}))
        W.sans.append((x, z, 7.5 if k else 5.5))
        ob("terrier", x, z, id=k, angle=a)
    W.sans.append((*TROUS[0], 9.0))
    tr = [(TROUS[0][0] + 3.9 * math.sin(math.radians(q)), TROUS[0][1] + 3.9 * math.cos(math.radians(q))) for q in (20, 140, 260)]
    for (x, z) in tr:
        W.plan.append(("collines", "taupiniere", {}, x, z, 0, None, {}))
    ob("terrier", *TROUS[0], id=2, trous=[[round(x, 2), round(float(H(x, z)) + 0.06, 3), round(z, 2)] for (x, z) in tr])
    for pts in TRACES:
        ob("empreintes", *pts[0], pts=[list(q) for q in pts])
    # la ferme
    W.plan.append(("bati", "maison", dict(a=3.4, b=2.8, h=3.0, ht=3.3, mur="f7e6c4", tuile="c8553d", volet="5f9c3f", fleur="f2b63c", graine=11), *FERME, 200, 3.6, {}))
    W.plan.append(("bati", "maison", dict(a=2.0, b=2.0, h=3.6, ht=3.0, toit="cone", mur="f3c9a0", tuile="7fa64a", volet="8a5233", chem=None, graine=12), FERME[0] - 6.6, FERME[1] - 1.8, 160, 3.6, {}))
    W.plan.append(("bourg", "moulin", {}, FERME[0] + 13, FERME[1] - 9, 215, 3.6, {}))
    W.sans += [(*FERME, 5.5), (FERME[0] - 6.6, FERME[1] - 1.8, 3.4), (FERME[0] + 13, FERME[1] - 9, 5)]
    for i in range(12):                                    # le potager
        x, z = FERME[0] - 6 + 2.6 * (i % 4), FERME[1] - 9.5 - 2.6 * (i // 4)
        W.plan.append(("bourg", "massif", dict(c=("e8662f", "f2b63c", "9a70d0", "e8566c")[i // 4], graine=i // 4, l=0.9), x, z, 40 * i, None, {}))
        W.sans.append((x, z, 1.4))
    for (x, z, a) in ((FERME[0] - 8.6, FERME[1] - 11.4, 90), (FERME[0] - 8.6, FERME[1] - 15.4, 90), (FERME[0] + 4.6, FERME[1] - 11.4, 90), (FERME[0] + 4.6, FERME[1] - 15.4, 90),
                      (4.6, 70, 85), (4.4, 65, 100), (-6.4, 57, 80), (-1.6, 34, 90), (-1.8, 29.6, 90)):
        W.plan.append(("pays", "barriere", dict(l=4.0), x, z, a, None, {}))
        W.sans.append((x, z, 1.4))
    # la pierre haute : on n'y arrive qu'avec le plus grand des rebonds
    xh, zh = 24.0, -44.0
    W.plan.append(("pays", "aiguille", dict(h=12.9, r=2.0, graine=2), xh, zh, 0, None, {}))
    W.sans.append((xh, zh, 3.0))
    # la grotte murée
    W.mets("collines", "grotte", *GROTTE, 45, 3.4, 9.0)
    # le verger qui flotte
    iles, vol = [(30.0, 8.0, 14.0, 4.6)], []
    x0, z0 = 26.0, 17.6
    for (dx, dz, dy, r) in ((8.5, -10.5, 5.6, 4.2), (-6.0, -12.5, 5.6, 4.2), (-14.5, -7.0, 5.6, 6.2)):
        x, z, y, _ = iles[-1]
        iles.append((x + dx, z + dz, y + dy, r))
    for k, (x, z, y, r) in enumerate(iles):
        W.plan.append(("pays", "ilot", dict(r=r, graine=k), x, z, 0, y, {}))
        if k < 3:
            nx, nz = iles[k + 1][0] - x, iles[k + 1][1] - z
            n = math.hypot(nx, nz)
            bx, bz = x + nx / n * (r - 1.6), z + nz / n * (r - 1.6)
            ob("bourgeon", bx, bz, y=y, id=k + 1, force=27.0)
            vol.append([round(bx, 3), y, round(bz, 3)])
        g = np.random.default_rng(40 + k)
        for i in range((2, 2, 2, 5)[k]):
            a = 2.2 + 6.283 * i / (2, 2, 2, 5)[k] + math.atan2(1, 1) * k
            while k < 3 and math.hypot(x + (r - 1.3) * math.cos(a) * 0.9 - bx, z + (r - 1.3) * math.sin(a) * 0.9 - bz) < 2.0:
                a += 0.3                                     # (pas sur le bourgeon)
            ob("arbre", x + (r - 1.3) * math.cos(a) * 0.9, z + (r - 1.3) * math.sin(a) * 0.9, y=y - 0.1, taille=0.72 + 0.1 * (i % 3))
    ybase = H(x0, z0)
    n = math.hypot(iles[0][0] - x0, iles[0][1] - z0)
    ob("bourgeon", x0, z0, 0.0, id=0, force=29.5)
    W.sans.append((x0, z0, 2.0))
    print("premier bourgeon : %.1f -> %.1f, à %.1f m" % (ybase, iles[0][2], n))
    W.chemins["verger"] = [[x0, ybase, z0]] + vol
    W.chemins["iles"] = [[x, y, z] for (x, z, y, r) in iles]
    for i, (x, z) in enumerate(((5.2, 82), (-1.6, 82), (-4.4, 50), (5.4, 34), (-13, -4), (-5.4, -37.4), (2.4, -42), (22, -8.6), (46, -18.6))):
        ob("decor", x, z, nom="lanterne", taille=0.95, solide=0.2)
        W.sans.append((x, z, 0.8))
    W.mets("pays", "arche_pierre", 87.0, 15.0, 90, H(87, 15) - 0.3, 3.4, l=6.4, h=6.4)
    tour_phare(W, "vert", -36, -64, 40)
    for (x, z, a) in ((-2.4, 70.2, 115), (16.4, 46.9, 38), (-10.3, 38.4, 329), (-26.4, -23.3, 140), (-10.9, -20.7, 72), (48.1, 9.1, 162), (76.7, 11.7, 356)):
        W.plan.append(("bourg", "banc", {}, x, z, a, None, {}))
        W.sans.append((x, z, 1.2))
    W.plan.append(("collines", "butte", {k: BUTTE[k] for k in ("y0", "y1", "depart", "tours", "r0", "pas")}, BUTTE["x"], BUTTE["z"], 0, 0.0, dict(si="colline")))
    W.batir()
    W.terrain(mur=97)
    ob("sortie", 0, 95, vers="galerie")
    # à l'est, le col : on passe à pied dans le Grand Pays
    ob("panorama", 103.0, 15.0, y=H(94, 15) + 4.0, l=40.0, h=22.5, image="panorama_crayons", angle=270)
    ob("passage", 93.0, 15.0, l=4.2, angle=270, vers="grandpays")
    ob("curieux", 82.0, 18.4, portee=2.4, qui="plume", texte=["Par ce col, on retourne au Grand Pays. On voit déjà les pointes des crayons !"])
    ob("roi", *ROI, y=3.0)
    # le bassin aux deux sources, sous lui : le jaune d'un côté, le bleu de l'autre, et du vert au milieu
    bx, bz = ROI                                           # (là où il était assis)
    sources, rigoles = [], []
    for s in (-1, 1):
        sx, sz = bx + 8.2 * s, bz + 2.6
        sources.append([sx, float(H(sx, sz)), sz])
        a, b = np.array([bx + 7.3 * s, sz - 0.3]), np.array([bx + 2.25 * s, bz + 0.5])
        r = []
        for t in np.linspace(0, 1, 23):
            q = a + (b - a) * t + np.array([0.0, 0.75 * np.sin(t * np.pi * 2)])
            r.append([round(float(q[0]), 3), round(float(H(q[0], q[1])), 3), round(float(q[1]), 3)])
        rigoles.append(r)
    ob("fontaine_verte", bx, bz, y=float(H(bx, bz)), sources=sources, rigoles=rigoles)
    ob("pantin", FERME[0] - 3.6, FERME[1] - 5.6, qui="pistache", angle=200, si="pigment:vert")
    ob("trouvaille", 54.0, 48.0, 1.1, quete="basile", id=4)
    ob("eclat", *LABY, 1.4, id=0, nom="Le coeur du labyrinthe")
    ob("eclat", c[-1][0], c[-1][2], y=c[-1][1] + 1.3, id=1, nom="Le grand chêne")
    ob("eclat", 2.0, 27.0, 1.4, id=2, nom="Les perles", condition="perles")
    ob("eclat", FALAISE[0] + 6.0, FALAISE[1], y=H(FALAISE[0] + 6, FALAISE[1]) + 1.4, id=3, nom="La falaise aux lierres")
    ob("eclat", iles[3][0], iles[3][1], y=iles[3][2] + 1.4, id=4, nom="Le verger volant")
    ob("eclat", xh, zh, y=H(xh, zh) + 12.9 + 1.3, id=5, nom="La pierre haute")
    ob("eclat", GROTTE[0], GROTTE[1], y=3.4 + 1.3, id=6, nom="La grotte murée")
    s = math.radians(45)
    ob("papier", GROTTE[0] + 6.9 * math.sin(s), GROTTE[1] + 6.9 * math.cos(s), y=3.2, id=0, l=3.9, h=4.3, angle=45)
    ob("lierre", xl - 0.05, FALAISE[1], y=2.5, id=0, l=5.0, h=12.0, angle=270)
    W.chemins["lierre"] = [[xl, 2.5, FALAISE[1]]]
    e = R_LABY - 2.2
    for (x, z, y) in ((LABY[0] + e * math.sin(math.radians(130)), LABY[1] + e * math.cos(math.radians(130)), 3.9), (LABY[0] + 13.7 * math.sin(math.radians(165)), LABY[1] + 13.7 * math.cos(math.radians(165)), 3.9),
                      (c[4][0], c[4][2], c[4][1] + 0.9), (-24, 62, H(-24, 62) + 1.0), (FERME[0], FERME[1] + 5.6, 4.5), (iles[1][0], iles[1][1], iles[1][2] + 0.9),
                      (ROI[0], ROI[1] - 15.0, 4.0), (30, 24, H(30, 24) + 1.0)):
        ob("perle", x, z, y=y)
    # la cour du Roi : ses rouges près de lui, des orange sur les chemins ; et une violette, qui a suivi
    for (x, z, e) in ((20, 2, "rouge"), (-22, -16.4, "rouge"), (-12, -34, "rouge"), (-60, -14, "rouge"), (14, 40, "orange"), (40, 20, "orange"), (-20, 44, "violet")):
        ob("tache", x, z, 0.2, encre=e)
    ob("tache", 30, -18, 0.2, encre="orange", sauf="colline")
    ob("gomme", -3, -30, 1.0, si="blanc_bourg")
    for (pts, nb) in (([(0, 88), (3, 76), (-3, 58), (2, 40), (2, 24)], 10), ([(-8, 42), (-16, 38), (-30, 26)], 4), ([(-10, -8), (-6, -26), (0, -42)], 5), ([(12, -6), (24, -12), (40, -20), (50, -24)], 6), ([(-20, -20), (-28, -28), (-40, -37)], 3)):
        W.file(pts, nb)
    for r, k in ((18.2, 5), (13.7, 4), (9.2, 3)):
        for i in range(k):
            a = 0.7 + 6.283 * i / k
            while any(r0 < r < r1 and abs((a - math.radians(q) + math.pi) % (2 * math.pi) - math.pi) * r < 1.6 for (r0, r1, q) in CLOISONS):        # (pas dans une haie)
                a += 0.05
            ob("goutte", LABY[0] + r * math.sin(a), LABY[1] + r * math.cos(a), 0.6)
    for q in c[1:8:2]:
        ob("goutte", q[0], q[2], y=q[1] + 0.7)
    for (x, z, y, r) in iles[1:]:
        W.rond(x, z, r * 0.45, 4, y=y + 0.1)
    for k in range(4):
        ob("goutte", xl - 0.8, FALAISE[1], y=4.0 + 2.6 * k)
    W.bois(110, 14, 87, 8)
    W.ote(BUTTE["x"], BUTTE["z"], 13.8)
    b = {k: BUTTE[k] for k in ("y0", "y1", "depart", "tours", "r0", "pas")}
    ob("colline", BUTTE["x"], BUTTE["z"], y=0.0, r_bas=12.2, reperes=[55, 185, 250, 340], **b)
    poser_phare(W, "vert", -36, -64, 40)
    p, a, _ = B.seuil(FERME[0], 3.6, FERME[1], 200, a=3.4, b=2.8, h=3.0, ht=3.3)
    porte(W, p[0], p[2], p[1], a, vers="maison_ferme")
    p, a, _ = B.seuil(FERME[0] - 6.6, 3.6, FERME[1] - 1.8, 160, a=2.0, b=2.0, h=3.6, ht=3.0, toit="cone")
    porte(W, p[0], p[2], p[1], a, texte="Le poulailler. Ça gratte, ça caquette... On frappe. « Pas encore ! » répond une voix. « Je ne suis pas tout à fait décidée. »")
    porte(W, FERME[0] + 13 + 3.24 * math.sin(math.radians(35)), FERME[1] - 9 + 3.24 * math.cos(math.radians(35)), 3.6, 35, texte="Un mot : « Je suis au moulin. » Dessous, d'une autre encre : « L'autre. »")
    W.ecrire(dict(titre="Les Collines", arrivee=[0, H(0, 86) + 0.4, 87.0], arrivees=dict(grandpays=[81.0, H(81, 15) + 0.4, 15.0, 270]), rayon=250, rayon_eclat=30, musique="collines", roche="e6b48a"),
             (lambda x, z: np.hypot(x, z) < 91, 90, 30000))


if __name__ == "__main__":
    collines("--sol" in sys.argv)
