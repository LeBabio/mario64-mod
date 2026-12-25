#!/usr/bin/env python3
"""
Le Grand Pays (acte 2) : 400 m d'un seul tenant, les Collines comprises (docs/nouveau_pays.md). Le relief est dans relief_pays.py, les formes géantes
dans geants.py, celles des Collines dans collines.py. Ce qui vient des Collines garde son nom de lieu (lieu = « collines ») : les éclats, les perles, les coins.

La carte qu'on peint (scripts/parcelles.gd) : dix parcelles, six maquettes. Ici, on creuse les bassins sous les parcelles, et on écrit tout ce
qu'il faut au jeu : « parcelles », « riviere », « maquettes ».

    python3 outils/grandpays.py           # le lieu
    python3 outils/grandpays.py --sol     # la peinture du sol
"""
import math
import os
import sys

import numpy as np

import bati as B
import collines as C
import geants as G
import lointains
import mer
import pont
import relief_pays as R
from bati import maille
from bourg import P_, bruit2, dist_rue, lisse, lisser_pts
from pays import Pays, monte, points_plateaux, porte, poser_phare, solide, tour_phare
from relief_pays import CADRE, CHENE, CRETE, D, ENCRIER, FALAISE, FERME, FORET, GROTTE, LABY, LAC, MONT, MOULIN, PARCELLES, PHARE, R_LABY, ROI, T_MONT, TOILE, X_GUE, Y_EAU, Y_RIV
from sculpture import V, boite, boudin, oeuf, unir

relief, masques = R.relief, R.masques
RUES = R.RUES
hauteur = R.relief                                        # (outils/placement.py : les pentes des routes)
YM = R.Y_MONT
A_HAUT = 160.0                                             # et sa sortie du haut
A_MINE = 185.0                                             # l'entrée de la Mine, dans le repère de la montagne
COULEURS = ("e2503c", "f2b63c", "4a8fd8", "6cb04a", "9a70d0", "f08a3c", "f07aa0", "3fb0a8")


def au_mont(a, r):
    """Un point de la montagne : a, l'angle comme si elle n'était pas tournée."""
    a = math.radians(a + T_MONT)
    return MONT[0] + r * math.sin(a), MONT[1] + r * math.cos(a)


# le chemin des crayons : (x, z, hauteur au-dessus du sol du départ, rayon, tête) ; tourné pour longer la forêt jusqu'à la falaise du sud
_CRAYONS = ((-59.5, 57.0, 1.4, 1.35, "plat"), (-63.6, 54.8, 2.9, 1.25, "plat"), (-67.9, 53.2, 4.4, 1.25, "plat"), (-72.4, 53.6, 5.9, 1.25, "plat"), (-76.0, 56.6, 7.4, 1.25, "plat"), (-76.4, 61.6, 8.9, 2.3, "plat"),
            (-81.4, 63.0, 8.6, 1.45, "gomme"), (-86.0, 60.2, 14.6, 1.35, "plat"), (-88.8, 56.2, 16.1, 1.25, "plat"), (-88.4, 51.2, 17.6, 1.7, "plat"))
_T = math.radians(-80.7)


def tourne(x, z):
    """Du vieux chemin des crayons au nouveau : son bout (le plus grand crayon) est en (-12,7 ; 135,5)."""
    u, v = x + 88.4, z - 51.2
    return -12.7 + u * math.cos(_T) - v * math.sin(_T), 135.5 + u * math.sin(_T) + v * math.cos(_T)


CRAYONS = [(*tourne(x, z), h, r, t) for (x, z, h, r, t) in _CRAYONS]
AIGUILLE = tourne(-127.0, 44.0)

# le verger volant et la colline de Pistache : les mêmes, tournés d'un demi-tour autour du piton
PITON = (-66.0, 62.0)
VERGER = [(PITON[0] - (x - 18.0), PITON[1] - (z + 22.0)) for (x, z) in ((26.0, 17.6), (30.0, 8.0), (38.5, -2.5), (32.5, -15.0), (18.0, -22.0))]
TERRIERS = ((-141.0, 27.0, 60), (-76.0, -8.0, 25))          # le noir, le bouché : x, z, vers où regarde la bouche
TROUS = ((-84.0, 120.0),)                                   # la voleuse : trois trous autour d'ici
TRACES = (((-103, -3), (-112, -15), (-121, -31)), ((-111, 38), (-124, 38), (-135, 30.5)), ((-92, 14), (-84, 5), (-74.5, -2)), ((-99, 118), (-94, 119), (-88.5, 120)))
A_FERME = 70.0                                             # la ferme regarde le chemin, à l'ouest

# les six points de vue : le titre, ce que montre la maquette (centre, rayon), les parcelles qu'on y change, le croquis à retrouver
VUES = (("La crête", (38, 74), 62, ("riviere", "champ"), dict(riviere="bleu", champ="jaune")),
        ("La forêt des crayons", (-6, 104), 46, ("clairiere",), dict(clairiere="vert")),
        ("La montagne pliée", (92, 4), 50, ("vents",), dict(vents="rouge")),
        ("Le plateau blanc", (50, -62), 44, ("carre_o", "carre_m", "carre_e"), dict(carre_o="vert", carre_m="bleu", carre_e="jaune")),
        ("Les Collines", (-126, 48), 78, ("vallon", "pierre"), dict(vallon="jaune", pierre="vert")),
        ("L'encrier renversé", (112, -50), 34, ("encre",), dict(encre="bleu")))
NOMS_PARCELLES = dict(riviere="La rivière", champ="Le grand champ", clairiere="La clairière des crayons", vents="Le pré des vents", carre_o="Le carré de l'ouest", carre_m="Le carré du milieu",
                      carre_e="Le carré de l'est", vallon="Le vallon de la ferme", pierre="Le pré de la pierre haute", encre="La mare d'encre")
X_HAUTE = (-172.2, 8.0)                                     # la pierre haute, au bord de sa parcelle


# ------------------------------------------------------------------------------------------------ quelques formes
def haie(l=5.0, h=1.15, graine=0):
    """Une haie bien ronde, le long de x."""
    g = np.random.default_rng(graine)
    n = max(2, int(l / 0.95))
    b = [oeuf((-l / 2 + 0.5 + (l - 1.0) * i / (n - 1), h * 0.42 + g.uniform(-0.04, 0.06), g.uniform(-0.05, 0.05)), (0.78, h * 0.62, 0.62 + g.uniform(-0.05, 0.07))) for i in range(n)]
    f0 = unir(*b)
    f = lambda p: f0(p) + 0.045 * np.sin(p[:, 0] * 6.1 + p[:, 1] * 3) * np.sin(p[:, 2] * 5.7 + graine) * np.sin(p[:, 1] * 5.2)
    return [P_("feuille", ("5f9c3a", "6ca843", "548f38")[graine % 3], f, (-l / 2 - 0.5, -0.4, -1.0), (l / 2 + 0.5, h + 0.4, 1.0), 0.085, 900)], [maille(f0, (-l / 2 - 0.5, -0.4, -1.0), (l / 2 + 0.5, h + 0.4, 1.0), 0.24, 120)]


def pieux(bas=-9.0):
    """Le moulin est au-dessus du ravin : ses pieux descendent jusqu'au lit de la rivière."""
    f = unir(*[boudin((7.15, bas, s * 1.55), (7.15, -2.4, s * 0.92), 0.24, 0.20) for s in (-1, 1)], boudin((7.15, -4.6, -1.35), (7.15, -4.6, 1.35), 0.13))
    return [P_("bois", "84512f", f, (6.6, bas - 0.4, -2.1), (7.7, -2.0, 2.1), 0.09, 600)], [maille(f, (6.6, bas - 0.4, -2.1), (7.7, -2.0, 2.1), 0.16, 200)]


# ------------------------------------------------------------------------------------------------ se placer le long d'une route
class Route:
    def __init__(self, nom):
        self.P, self.w = np.array(lisser_pts([q[:2] for q in R.ROUTES[nom][0]], 12), float), R.ROUTES[nom][1]
        self.s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(self.P, axis=0).T))])

    def en(self, s, cote=0, e=1.3):
        """À s mètres du départ ; cote = 1 : à droite en marchant, -1 : à gauche ; e : l'écart au bord. -> x, z, l'angle qui regarde la route"""
        s = s if s >= 0 else self.s[-1] + s
        p = np.array([np.interp(s, self.s, self.P[:, k]) for k in (0, 1)])
        t = np.array([np.interp(s + 0.6, self.s, self.P[:, k]) - np.interp(s - 0.6, self.s, self.P[:, k]) for k in (0, 1)])
        t /= np.linalg.norm(t)
        n = np.array([-t[1], t[0]]) * cote
        q = p + n * (self.w + e) if cote else p
        return float(q[0]), float(q[1]), math.degrees(math.atan2(-n[0], -n[1])) % 360 if cote else math.degrees(math.atan2(t[0], t[1])) % 360


def grandpays(sol):
    W = Pays("grandpays", D, relief, masques)
    ob, H = W.ob, W.H
    ap = lambda a, r: au_mont(a, r)
    if sol:
        W.peindre(5120, lambda x, z: 0 * x)
        return finir_sol()
    route = {k: Route(k) for k in R.ROUTES}
    hc, ye = round(H(*CADRE), 2), H(*ENCRIER)
    # ---- les socles : là où quelque chose de grand se pose
    W.socle(50.0, 155.6, 3.6, float(pont.tablier(pont.L)) - 0.02, 4.5)
    W.socle(*ap(A_MINE, 37.0), 5.2, YM, 5.0)
    W.socle(*CADRE, 11.0, hc, 3.5)
    ye = W.socle(*ENCRIER, 13.4, 16.9, 4.0)
    W.socle(*CRETE, 4.5, None, 4.0)
    W.socle(*CHENE, 6.0, None, 5.0)
    W.socle(-134.0, 37.4, 3.8, None, 4.5)                  # la table des Collines, au plus haut
    W.socle(*LABY, R_LABY + 1.0, None, 4.5)
    yr = W.socle(*ROI, 16.5, None, 5.0)
    yg = W.socle(*GROTTE, 8.6, None, 4.0)
    yf = W.socle(*FERME, 11.5, 9.4, 6.0)
    ym = W.socle(MOULIN[0] - 1.0, MOULIN[1], 4.4, 1.9, 2.6)
    W.socle(*TROUS[0], 5.6, None, 4)
    W.socle(*PITON, 12.8, None, 4.5)
    W.socle(*PHARE, 7.8, None, 4.0)
    W.socle(*TOILE, 4.6, 5.2, 3.0)
    W.socle(*X_HAUTE, 3.0, R._PLATES["pierre"][3], 2.0)
    xt = -51.4                                             # la falaise aux lierres : une dalle bien droite, au bout du plateau
    W.socle(xt - 2.6, FALAISE[1], 3.6, 4.1, 3.0)
    for (x, z, a) in TERRIERS:
        W.socle(x, z, 3.4, None, 3)
    for (x, z, r) in PARCELLES.values():
        W.sans.append((x, z, r + 0.6))

    def met(f, x, z, a=0, y=None, libre=0.0, plus=None, mod="geants", **k):
        W.plan.append((mod, f, k, x, z, a, y, plus or {}))
        if libre:
            W.sans.append((x, z, libre))
    g = np.random.default_rng(21)
    vues = le_sud(W, met, route, g)
    vues |= la_montagne(W, met, route)
    vues |= le_plateau(W, met, route, hc, ye, g)
    W.lieu = "collines"
    vues |= les_collines(W, met, route, yr, yg, yf, ym, xt)
    W.lieu = None
    for (a, b, _) in vues.values():
        W.sans += [(a[0], a[2], 4.0), (b[0], b[2], 5.0)]
    routes_habitees(W, met, route)
    W.batir()
    W.terrain_fin(R.bassin, [(x, z, r) for (x, z, r) in PARCELLES.values()], bord=197.0, ecart=0.10, fond=-3.0)
    pont.pavage(W.N, pont.DEC)
    les_bois(W, route)
    W.lieu = "collines"
    apres_collines(W, route, yf, ym)
    W.lieu = None
    W.ecrire(infos(W, vues, ye), (lambda x, z: (R.plateau(x, z) < -3.0) & (np.hypot(x - MONT[0], z - MONT[1]) > 34) & (R.cote(x, z) > 2.0) & (R.riviere(x, z) > 1.5) & (R.lac(x, z) > 1.5), D, 105000))


# ------------------------------------------------------------------------------------------------ le sud : la plage, la crête, les champs, la forêt des crayons, la rivière
def le_sud(W, met, route, g):
    ob, H = W.ob, W.H
    for (f, k, x, z, y, plus) in pont.morceaux():
        W.plan.append(("pont", f, k, x + pont.DEC[0], z + pont.DEC[2], 0, y, plus))
    W.sans.append((50, 158, 5.5))
    for (x, z, y, r, k) in ((29.4, 164.6, 0.45, 1.6, 4), (25.6, 168.0, 1.9, 1.5, 5), (21.4, 171.6, 3.3, 1.7, 6)):      # des rochers, de plus en plus hauts : une perle au bout
        W.plan.append(("pays", "rocher_plat", dict(r=r, h=y + 7.5, graine=k), x, z, 47 * k, y, {}))
    ob("perle", 21.4, 171.6, y=3.3 + 1.0)
    for (x, z, a, c) in ((69.0, 154.2, 62, "4a78b0"), (29.0, 158.0, 205, "d8573f")):
        W.plan.append(("muraille", "barque_retournee", dict(c=c), x, z, a, None, {}))
        W.sans.append((x, z, 3.0))
    # ---- la crête : le poteau, Sienne et sa table
    met("poteau", 45.2, 119.4, 0, None, 1.0)
    ob("curieux", 45.2, 119.4, portee=2.0, qui="plume", texte=["Vert, à l'ouest : « Les Collines ». Rouge, à l'est : « La Mine, sous la montagne ». Mais la route s'arrête au ravin...", "Et la flèche dorée, au nord... « On verra bien. » C'est l'écriture de Garance."])
    met("table_cartes", 57.4, 119.0, 238, None, 2.2)
    ob("pantin", 55.0, 117.6, qui="sienne", angle=245)
    # ---- la forêt des crayons
    y0 = H(CRAYONS[0][0], CRAYONS[0][1])
    haut = []
    for k, (x, z, h, r, t) in enumerate(CRAYONS):
        met("crayon", x, z, 11 * k, None, r + 1.0, h=round(y0 + h - H(x, z), 2), r=r, c=COULEURS[(k * 3) % 8], tete=t, plus=dict(rebond=21.0) if t == "gomme" else None)
        haut.append([round(x, 3), round(y0 + h, 3), round(z, 3)])
    W.chemins["crayons"] = haut
    pose = [(x, z) for (x, z, *_) in CRAYONS]
    xb, zb = PARCELLES["clairiere"][0] - 12.6, PARCELLES["clairiere"][1] + 4.4                        # une branche de la forêt : trop haute, sauf si la clairière se gonfle
    hb = 7.6
    met("crayon", xb, zb, 40, None, 2.6, h=round(R._PLATES["clairiere"][3] + hb - H(xb, zb), 2), r=1.5, c="9a70d0", tete="plat")
    pose.append((xb, zb))
    W.chemins["branche"] = [[round(xb, 3), round(R._PLATES["clairiere"][3] + hb, 3), round(zb, 3)]]
    n = essais = 0
    while n < 78 and essais < 9000:
        essais += 1
        x, z = FORET[0] - 4 + g.normal(0, 19), FORET[1] + 10 + g.normal(0, 17)
        p, t, s = (float(q[0]) for q in masques(np.array([x]), np.array([z])))
        if x > 22 or min(t, s) < 2.4 or R.riviere(x, z) < 7 or R.cote_sud(x, z) < 4 or any(math.hypot(x - a, z - b) < 4.1 for (a, b) in pose) or any(math.hypot(x - a, z - b) < r + 2.0 for (a, b, r) in W.sans):
            continue
        pose.append((x, z))
        t = ("pointe", "pointe", "pointe", "gomme", "plat")[n % 5]
        met("crayon", x, z, g.uniform(0, 60), None, 1.8, h=round({"pointe": g.uniform(8, 19), "gomme": g.uniform(4, 8), "plat": g.uniform(3.4, 6)}[t], 0), r=(0.8, 1.05, 1.35)[n % 3], c=COULEURS[n % 8], tete=t, plus=dict(rebond=19.0) if t == "gomme" else None)
        n += 1
    k = 0
    while k < 30:
        x, z = FORET[0] + g.normal(0, 20), FORET[1] + 8 + g.normal(0, 17)
        k += 1
        if min(float(q[0]) for q in masques(np.array([x]), np.array([z]))[1:]) > 1.8 and all(math.hypot(x - a, z - b) > 2.6 for (a, b) in pose) and all(math.hypot(x - a, z - b) > r + 1.0 for (a, b, r) in W.sans):
            met("copeau", x, z, g.uniform(0, 360), None, 1.0, r=(0.8, 1.2, 1.6)[k % 3], graine=k % 4, c=COULEURS[k % 8])
    c9 = haut[9]
    ob("eclat", c9[0], c9[2], y=c9[1] + 1.3, id=0, nom="Le plus grand crayon")
    ob("perle", xb, zb, y=R._PLATES["clairiere"][3] + hb + 1.0)
    # l'aiguille du large, et les anneaux de cuivre que des cerfs-volants tiennent entre les deux
    xa, za = AIGUILLE
    ya = round(c9[1] - 18.1, 2)
    W.plan.append(("pays", "aiguille", dict(h=round(ya + 7.4, 2), r=2.3, graine=5, c="d9c29a"), xa, za, 0, -7.4, {}))
    ob("eclat", xa, za, y=ya + 1.3, id=7, nom="L'aiguille du large")
    W.chemins["aiguille"] = [[round(xa, 3), ya, round(za, 3)]]
    n9 = np.array([xa - c9[0], za - c9[2]]) / math.hypot(xa - c9[0], za - c9[2])
    m9 = np.array([-n9[1], n9[0]])
    A = []
    for k, (q, cote, dy) in enumerate(((6.4, 0.0, 4.3), (13.6, 1.8, 5.0), (20.6, -0.6, 5.6), (27.8, 1.4, 6.2), (34.6, -0.6, 6.8))):
        p = np.array([c9[0], c9[2]]) + n9 * q + m9 * cote
        A.append((round(float(p[0]), 3), round(c9[1] + dy, 3), round(float(p[1]), 3)))
        mu = dict(va=[0.0, 2.4, 0.0], duree=5.0) if k in (1, 3) else {}
        ob("anneau", A[-1][0], A[-1][2], y=A[-1][1], support="cerfvolant", couleur=COULEURS[(k * 3 + 1) % 8], angle=round(math.degrees(math.atan2(n9[0], n9[1])), 1), suite=k, **mu)
    p = np.array([c9[0], c9[2]]) + n9 * 41.4
    ob("etoile_tombee", float(p[0]), float(p[1]), y=c9[1] + 7.0, id="grandpays")
    W.chemins["anneaux"] = [[c9[0], c9[1], c9[2]]] + [list(a) for a in A] + [[round(float(p[0]), 3), c9[1] + 6.4, round(float(p[1]), 3)]]
    # ---- la rivière : ce qui flotte (couché au fond, tant qu'elle est à sec), des rochers, l'aiguille du lac
    zr = 52.6
    for (f, l, x, z, a, sec) in (("regle", 20, X_GUE, zr, 0, [X_GUE - 1.0, R.Y_LIT + 0.35, zr, 84]), ("pinceau", 17, -37.6, 61.0, 132, [-37.6, R.Y_LIT + 0.7, 61.0, 38])):
        W.plan.append(("geants", f, dict(l=l), x, z, a, Y_RIV + 0.12, dict(mobile=dict(type="flottant", sec=sec, a=a))))
    for (x, z, k) in ((14.0, 41.5, 0), (10.0, 38.4, 1), (-53.4, 91.0, 2)):
        W.plan.append(("pays", "rocher_plat", dict(r=1.6, h=7.4, graine=k), x, z, 40 * k, Y_RIV + 0.45, {}))
    ob("perle", 10.0, 38.4, y=Y_RIV + 1.5)
    ob("perle", -38.0, 104.0, 1.0)                          # sur la berge, derrière les crayons
    ob("eclat", LAC[0] + 4.0, LAC[1] - 1.0, 1.2, id=3, nom="Au fond du lac plié")
    # ---- les cerfs-volants, autour du grand champ
    x0, z0, r0 = PARCELLES["champ"]
    for k, (a, d, h) in enumerate(((20, 17.5, 13), (75, 18.5, 17), (130, 17.5, 12), (200, 18.0, 15), (262, 19.0, 14), (318, 17.5, 11))):
        x, z = x0 + d * math.sin(math.radians(a)), z0 + d * math.cos(math.radians(a))
        ob("cerfvolant", x, z, h=h, teinte=COULEURS[(k * 3) % 8], phase=k * 1.3)
        W.sans.append((x, z, 0.7))
    ob("perle", x0, z0, y=R._PLATES["champ"][3] + 14.5)
    # ---- les haies, le long des champs
    for k, (x, z, a) in enumerate(((66.5, 101.4, 24), (71.0, 105.6, 58), (100.5, 98.0, 118), (103.0, 92.0, 104), (28.0, 74.0, 96), (28.6, 80.0, 95), (22.0, 66.4, 8), (16.2, 65.8, 2), (116.0, 86.0, 80), (121.0, 85.4, 88), (126.0, 85.8, 92), (18.0, 88.0, 100), (18.6, 82.4, 96))):
        if min(float(q[0]) for q in masques(np.array([x]), np.array([z]))) > 2.6:
            met("haie", x, z, a - 90, None, 1.6, mod="grandpays", l=5.4, graine=k % 3)
    ob("mie", -20.0, 15.2, angle=20, page=[-25.4, H(-25.4, 14.4), 14.4], page_angle=0)
    ob("copeau", 70.4, 21.2, angle=200, crayon=[74.0, H(74, 23.4) - 0.15, 23.4])
    yb = H(*CRETE)
    return {0: ((CRETE[0], yb, CRETE[1]), (CRETE[0] - 1.6, yb, CRETE[1] - 2.6), 1.0), 1: (tuple(haut[5]), (haut[5][0] - 0.9, haut[5][1], haut[5][2] + 0.9), 0.62)}


# ------------------------------------------------------------------------------------------------ l'est : la montagne pliée, la Mine, la Vallée
def la_montagne(W, met, route):
    ob, H, ap, w = W.ob, W.H, au_mont, A_MINE + T_MONT
    met("montagne", *MONT, T_MONT, YM, 34.0)
    met("entree_mine", *ap(A_MINE, 35.0), w, YM, 5.0)
    ob("passage", *ap(A_MINE, 34.0), y=YM, l=2.0, angle=w, vers="mine")
    ob("lumiere", *ap(A_MINE, 38.0), y=YM + 3.0, couleur="ffcf7a", portee=9.0, force=4.0)
    q = ap(A_MINE + 9.0, 42.5)
    W.plan.append(("mine", "wagonnet", dict(plein="f2c060"), q[0], q[1], w + 62, None, {}))
    W.sans.append((*q, 2.2))
    W.dessous = [(q[0], H(*q), q[1])]
    q = ap(A_MINE - 7.0, 43.0)
    ob("curieux", *q, portee=2.2, qui="plume", texte=["« Mine de Cristal. Attention à la tête. » C'est signé Carmin.", "Ça souffle chaud, là-dessous. Le rouge ne doit pas être loin."])
    # la sortie du haut : le grand puits de la Mine débouche sur la deuxième terrasse, et l'on voit tout le pays (outils/mine.py, par="mine_haut")
    ah, wh = A_HAUT, (A_HAUT + T_MONT) % 360
    W.plan.append(("geants", "entree_mine", dict(court=True), *ap(ah, 14.55), wh, YM + 18.0, {}))
    ob("passage", *ap(ah, 14.35), y=YM + 18.0, l=1.8, angle=wh, vers="mine", par="mine_haut", planches="mine_haut")
    ob("lumiere", *ap(ah, 16.2), y=YM + 20.6, couleur="ffcf7a", portee=7.0, force=3.0)
    q = ap(ah - 14.0, 16.8)
    ob("curieux", *q, y=YM + 18.0, portee=2.0, qui="plume", texte=["« Mine de Cristal, sortie du haut. Regarder où l'on met les pieds. » C'est signé Carmin.", "Regarde ça... D'ici, on voit tout ce que tu as peint."])
    for (a, r, y) in ((168, 24.2, 9), (96, 24.4, 9), (20, 24.4, 9), (312, 15.2, 18)):       # des boules de papier roulées là
        met("froisse", *ap(a, r), a, YM + y + 0.6, 0.0, r=1.15, graine=int(a) % 5)
    ob("eclat", *MONT, y=YM + 32.0 + 1.3, id=1, nom="Le sommet plié")
    xn, zn = ap(150, 24.3)
    ob("perle", xn, zn, y=YM + 5.3 + 1.7)
    # la pointe des vents, au pied du plateau : le pré est entre les deux
    # le col de la Vallée
    s = route["vallee"].s[-1]
    P = route["vallee"].P
    k = int(np.argmin(np.abs(P[:, 0] - 180.0)))
    x, z = P[k]
    t = P[k + 1] - P[k - 1]
    a = math.degrees(math.atan2(-t[0], -t[1])) % 360
    u = np.array([-math.sin(math.radians(a)), -math.cos(math.radians(a))])
    W.mets("pays", "arche_pierre", x, z, a, H(x, z) - 0.3, 3.4, l=6.4, h=6.4)
    ob("passage", x + u[0] * 6.4, z + u[1] * 6.4, 0, l=4.2, angle=round(a, 1), vers="vallee")
    q = np.array([x, z]) - u * 7.6
    ob("curieux", q[0] + 1.0, q[1] - 3.6, portee=2.2, qui="plume", texte=["De l'air frais, de l'eau, une cloche au loin... Mais je connais ça ! C'est la Vallée du Miroir, juste derrière !"])
    W.arr = dict(vallee=[round(float(q[0]), 2), H(*q) + 0.4, round(float(q[1]), 2), round(a, 1)])
    m = ap(A_MINE, 42.0)
    W.arr["mine"] = [round(m[0], 2), H(*m) + 0.4, round(m[1], 2), w]
    m = ap(A_HAUT, 16.8)
    W.arr["mine_haut"] = [round(m[0], 2), YM + 18.0 + 0.4, round(m[1], 2), (A_HAUT + T_MONT) % 360, 0]
    for (a, r, y, e) in ((120, 24.3, 9, "vert"), (0, 24.3, 9, "rouge"), (270, 15.3, 18, "orange"), (112, 15.3, 18, "violet")):        # sur la montagne : des vertes de la Mine, des rouges des Collines
        ob("tache", *ap(a, r), y=YM + y + 0.2, encre=e)
    for (a0, a1, y0_, y1_, r0, r1) in G.MARCHES:
        for u in (0.2, 0.5, 0.8):
            x, z = ap(a0 + (a1 - a0) * u, r0 + (r1 - r0) * u + 1.4)
            ob("goutte", x, z, y=YM + y0_ + (y1_ - y0_) * u + 0.95)
    for a in (180, 210, 270, 300):
        ob("goutte", *ap(a, 24.4), y=YM + 9.6)
    x, z = ap(181, 15.4)
    x1, z1 = ap(181, 17.0)
    return {2: ((x, YM + 18.0, z), (*(lambda q: (q[0], YM + 18.0, q[1]))(ap(172, 16.0)),), 0.8)}


# ------------------------------------------------------------------------------------------------ le nord : le plateau blanc
def le_plateau(W, met, route, hc, ye, g):
    ob, H = W.ob, W.H
    s, c = math.sin(math.radians(330)), math.cos(math.radians(330))
    met("encrier", *ENCRIER, 330, ye - 0.35, 11.0)
    met("plume_oie", ENCRIER[0] + 18.0, ENCRIER[1] - 14.0, 200, None, 1.6)
    bx, bz = 90.0, -76.0
    met("bouchon", bx, bz, 0, None, 3.6)
    W.dessous += [(bx, H(bx, bz), bz)]
    livres = []
    for k, n in enumerate((2, 4, 6, 8, 10, 12, 14)):
        a, r = math.radians(66 + 17.5 * k), 11.6 - 0.28 * k
        x, z = ENCRIER[0] + r * math.sin(a), ENCRIER[1] + r * math.cos(a)
        met("pile", x, z, math.degrees(a), ye - 0.1, 2.4, n=n, graine=k)
        livres.append([round(x, 3), round(ye - 0.1 + 0.8 * n, 3), round(z, 3)])
    W.chemins["livres"] = livres
    ob("eclat", ENCRIER[0] - 2.0 * s, ENCRIER[1] - 2.0 * c, y=ye + 1.6, id=5, nom="Dans l'encrier")
    ob("lumiere", ENCRIER[0], ENCRIER[1], y=ye + 6.0, couleur="9ab0ff", portee=13.0, force=5.0)
    ob("papier", ENCRIER[0] + 10.1 * s, ENCRIER[1] + 10.1 * c, y=ye - 0.25, id=0, l=6.3, h=6.3, angle=330, rond=True, parcelle="encre")
    # ---- le Grand Cadre
    met("grand_cadre", *CADRE, 0, hc - 0.4, 0.0)
    met("treillage", CADRE[0], CADRE[1] - 1.42, 180, hc - 0.4, 0.0)
    ob("lierre", CADRE[0], CADRE[1] - 1.44, y=hc - 0.4, id=0, l=4.6, h=20.6, angle=180)
    W.sans += [(CADRE[0] + x, CADRE[1], 4.5) for x in range(-14, 15, 4)]
    ob("curieux", CADRE[0], CADRE[1] + 3.4, portee=4.0, qui="plume", texte=["Le Grand Cadre. De la place, on ne le voit pas. De partout ailleurs, on ne voit que lui.", "La toile est blanche. Pas effacée : blanche. Je crois qu'elle n'a jamais osé commencer."])
    ob("eclat", CADRE[0], CADRE[1], y=hc - 0.4 + 20.75 + 1.5, id=4, nom="Le bord du Grand Cadre")
    # ---- ce qui traîne sur la table : du papier froissé, une règle, des crayons couchés, des copeaux
    for k, (x, z, r) in enumerate(((-12, -78, 3.4), (-7.0, -82.5, 2.2), (-17.5, -73.5, 1.7), (-24, -62, 2.6), (4, -88, 2.0), (78, -84, 2.8), (83.4, -87.4, 1.8), (98, -88, 2.2), (66, -76.5, 1.5), (-34, -34, 1.9), (10, -48, 1.6))):
        met("froisse", x, z, 50 * k, H(x, z) + r * 0.42, r * 0.95, r=r, graine=k)
    # ---- trois épreuves (docs/audit_epreuves.md). Du vert : un crayon scié, trop haut, et rien qui rebondit à côté : c'est à toi de le peindre
    met("crayon", -34, -88, 20, None, 3.0, h=6.0, r=1.9, c="4fa860", tete="plat")
    ob("perle", -34, -88, y=H(-34, -88) + 6.95)
    ob("curieux", -31.2, -85.8, portee=1.8, qui="plume", texte=["Trop haut pour sauter, et pas un bourgeon à la ronde.", "Si seulement l'herbe rebondissait, juste là, à son pied... Remarque, qui a dit que l'herbe devait pousser toute seule ?"])
    # du bleu : la corbeille à papier, et la boule qui l'a ratée
    cx, cz, ca = -26.5, -51.0, 42.0
    W.sans += [(cx, cz, 4.0), (-14.5, -40.0, 3.0), (-20.6, -46.0, 2.0)]
    ob("corbeille", cx, cz, angle=ca, boule=[-14.5, round(H(-14.5, -40.0) + 0.02, 3), -40.0])
    ob("perle", cx + 2.6 * math.sin(math.radians(ca)), cz + 2.6 * math.cos(math.radians(ca)), 1.0, teinte="bleu", apres="corbeille")
    ob("curieux", -13.2, -38.2, portee=1.9, qui="plume", texte=["Une corbeille à papier, là-bas. Et une boule, ici. Garance visait très mal.", "On ne va pas la porter, elle est plus grosse que toi. Mais ce qui glisse sur ta peinture bleue suit ton trait jusqu'au bout..."])
    met("froisse", -20.6, -46.0, 30, H(-20.6, -46.0) + 0.5, 1.3, r=1.2, graine=2)
    # du violet : le plus grand crayon du pays, au bord du vide, et une aiguille, en face, que personne n'a jamais touchée
    met("crayon", -42.2, -70.0, 10, None, 3.0, h=16.0, r=0.9, c="8a5ac8", tete="pointe")
    ob("curieux", -38.6, -69.0, portee=1.9, qui="plume", texte=["Seize mètres de haut ! Et de l'autre côté du vide, pile à seize mètres, un rocher. Quelle coïncidence.", "Son ombre est accrochée à son pied. Je dis ça, je ne dis rien."])
    W.lieu = "collines"
    ya = H(-58.0, -70.0)
    W.plan.append(("pays", "aiguille", dict(h=round(H(-42.2, -70.0) - ya + 0.05, 2), r=2.0, graine=3), -58.0, -70.0, 0, ya, {}))
    W.sans.append((-58.0, -70.0, 3.4))
    ob("perle", -58.0, -70.0, y=H(-42.2, -70.0) + 1.0)
    W.lieu = None
    for (x, z, a) in ((-6.0, -56.0, 24), (100.0, -22.0, 78)):
        met("regle", x, z, a, H(x, z) + 0.16, 0.0, l=16.0)
        W.sans += [(x + q * math.sin(math.radians(a)), z + q * math.cos(math.radians(a)), 2.6) for q in (-7, -2.5, 2.5, 7)]
    for k, (x, z) in enumerate(((-28, -46), (2, -74), (20, -84), (70, -44), (128, -34), (88, -24), (66, -30))):
        met("copeau", x, z, 77 * k, None, 1.3, r=(1.2, 1.7)[k % 2], graine=k % 4, c=COULEURS[(k * 3) % 8])
    # ---- les panneaux d'affichage : les punaises les tiennent
    for k, (n, d, cote) in enumerate((("rampe", 74.0, 1), ("rampe", 96.0, -1), ("encre", 24.0, -1), ("encre", 48.0, 1))):
        x, z, a = route[n].en(d, cote, 1.6)
        W.plan.append(("pays", "affichage", dict(graine=k), x, z, a, None, {}))
        W.sans.append((x, z, 2.4))
        x, z, a = route[n].en(d + 4.0, cote, 2.6)
        ob("punaise", x, z, 0.2)
    for (x, z, e) in ((60, -28, "violet"), (104, -30, "orange"), (-20, -40, "violet"), (8, -66, "orange")):
        ob("tache", x, z, 0.2, encre=e)
    ob("gomme", 34, -74, 1.0, si="blanc_bourg")
    for (x, y, z) in livres[1::2]:
        ob("goutte", x, z, y=y + 0.7)
    return {3: ((CADRE[0] + 13.6, H(CADRE[0] + 13.6, CADRE[1] + 9.0), CADRE[1] + 9.0), (CADRE[0] + 11.4, H(CADRE[0] + 11.4, CADRE[1] + 11.6), CADRE[1] + 11.6), 1.0),
            5: ((ENCRIER[0] - 1.0, ye - 0.35 + 12.4, ENCRIER[1] - 1.0), (ENCRIER[0] + 2.4 * s - 0.6, ye - 0.35 + 12.38, ENCRIER[1] + 2.4 * c), 0.8)}


# ------------------------------------------------------------------------------------------------ l'ouest : les Collines
def les_collines(W, met, route, yr, yg, yf, ym, xt):
    ob, H = W.ob, W.H
    # le grand chêne : onze champignons
    pl = monte(24.0, 2.6, 11, 1.5, 1.72, 1.45, 2.2, 20)
    W.plan.append(("pays", "grand_arbre", dict(h=24.0, r=2.6, plateaux=pl, couronne=8.6, champignon="e0705a"), *CHENE, 0, None, {}))
    W.sans.append((*CHENE, 7.0))
    c = W.chemins["chene"] = points_plateaux(24.0, 2.6, pl, CHENE[0], H(*CHENE), CHENE[1])
    ob("eclat", c[-1][0], c[-1][2], y=c[-1][1] + 1.3, id=1, nom="Le grand chêne")
    ob("perle", c[4][0], c[4][2], y=c[4][1] + 0.9)
    for q in c[1:8:2]:
        ob("goutte", q[0], q[2], y=q[1] + 0.7)
    # le labyrinthe
    yl = H(*LABY)
    W.mets("collines", "haies", *LABY, 0, yl, R_LABY + 1.5)
    ob("eclat", *LABY, 1.4, id=0, nom="Le coeur du labyrinthe")
    e = R_LABY - 2.2
    for (r, a) in ((e, 130), (13.7, 165)):
        ob("perle", LABY[0] + r * math.sin(math.radians(a)), LABY[1] + r * math.cos(math.radians(a)), y=yl + 0.9)
    for r, k in ((18.2, 5), (13.7, 4), (9.2, 3)):
        for i in range(k):
            a = 0.7 + 6.283 * i / k
            while any(r0 < r < r1 and abs((a - math.radians(q) + math.pi) % (2 * math.pi) - math.pi) * r < 1.6 for (r0, r1, q) in C.CLOISONS):        # (pas dans une haie)
                a += 0.05
            ob("goutte", LABY[0] + r * math.sin(a), LABY[1] + r * math.cos(a), 0.6)
    # la clairière du Roi : des souches et des rochers tout autour, ouverte au sud
    souches = []
    for k in range(14):
        a = 2 * math.pi * k / 14
        if math.degrees(a) < 33 or math.degrees(a) > 340:       # (par là entre le chemin)
            continue
        x, z = ROI[0] + 16.6 * math.sin(a), ROI[1] + 16.6 * math.cos(a)
        W.plan.append(("collines", "souche", dict(r=0.9 + 0.25 * (k % 3), h=0.8 + 0.4 * (k % 2)), x, z, 30 * k, None, {}))
        W.sans.append((x, z, 1.8))
        souches.append((x, H(x, z), z))
    W.dessous_ouest = [souches[2], souches[-3]]
    W.sans.append((*ROI, 15.5))
    ob("roi", *ROI, y=yr)
    bx, bz = ROI                                           # le bassin aux deux sources, sous lui : le jaune d'un côté, le bleu de l'autre, et du vert au milieu
    sources, rigoles = [], []
    for s in (-1, 1):
        sx, sz = bx + 8.2 * s, bz + 2.6
        sources.append([sx, H(sx, sz), sz])
        a, b = np.array([bx + 7.3 * s, sz - 0.3]), np.array([bx + 2.25 * s, bz + 0.5])
        r = []
        for t in np.linspace(0, 1, 23):
            q = a + (b - a) * t + np.array([0.0, 0.75 * np.sin(t * np.pi * 2)])
            r.append([round(float(q[0]), 3), H(*q), round(float(q[1]), 3)])
        rigoles.append(r)
    ob("fontaine_verte", bx, bz, y=yr, sources=sources, rigoles=rigoles)
    ob("perle", ROI[0], ROI[1] - 15.0, 1.0)
    # les trois terriers du Roi, et les traces de pattes qui y mènent (scripts/objets_gardiens.gd)
    for k, (x, z, a) in enumerate(TERRIERS):
        W.plan.append(("collines", "terrier", {}, x, z, a, None, {}))
        W.sans.append((x, z, 7.5 if k else 5.5))
        ob("terrier", x, z, id=k, angle=a)
    W.sans.append((*TROUS[0], 9.0))
    tr = [(TROUS[0][0] + 3.9 * math.sin(math.radians(q)), TROUS[0][1] + 3.9 * math.cos(math.radians(q))) for q in (20, 140, 260)]
    for (x, z) in tr:
        W.plan.append(("collines", "taupiniere", {}, x, z, 0, None, {}))
    ob("terrier", *TROUS[0], id=2, trous=[[round(x, 2), round(H(x, z) + 0.06, 3), round(z, 2)] for (x, z) in tr])
    for pts in TRACES:
        ob("empreintes", *pts[0], pts=[list(q) for q in pts])
    # la falaise aux lierres, au bout du plateau
    yb = 4.1
    W.plan.append(("vallee", "roche_lierre", dict(l=8.0, h=round(H(xt + 4.0, FALAISE[1]) - yb + 0.05, 2), prof=5.0, c="e2b98c", fond=3.0, graine=2), xt, FALAISE[1], 270, yb, {}))
    W.sans.append((xt + 1.5, FALAISE[1], 5.5))
    ob("lierre", xt - 0.05, FALAISE[1], y=yb, id=0, l=5.0, h=round(H(xt + 4.0, FALAISE[1]) - yb, 2), angle=270)
    W.chemins["lierre"] = [[xt, yb, FALAISE[1]]]
    ob("eclat", xt + 7.0, FALAISE[1], 1.4, id=3, nom="La falaise aux lierres")
    for k in range(4):
        ob("goutte", xt - 0.8, FALAISE[1], y=yb + 1.5 + 2.6 * k)
    # la grotte murée
    W.mets("collines", "grotte", *GROTTE, 63, yg, 9.0)
    ob("eclat", *GROTTE, y=yg + 1.3, id=6, nom="La grotte murée")
    s = math.radians(63)
    ob("papier", GROTTE[0] + 6.9 * math.sin(s), GROTTE[1] + 6.9 * math.cos(s), y=yg - 0.2, id=0, l=3.9, h=4.3, angle=63)
    # la pierre haute : trop haute, sauf si le pré se gonfle à côté
    yp = R._PLATES["pierre"][3]
    W.plan.append(("pays", "aiguille", dict(h=8.2, r=2.0, graine=2), *X_HAUTE, 0, yp, {}))
    W.sans.append((*X_HAUTE, 3.0))
    ob("eclat", *X_HAUTE, y=yp + 8.2 + 1.3, id=5, nom="La pierre haute")
    # la ferme, le moulin sur la rivière
    fm = lambda dx, dz: (FERME[0] + dx * math.cos(math.radians(A_FERME)) + dz * math.sin(math.radians(A_FERME)), FERME[1] - dx * math.sin(math.radians(A_FERME)) + dz * math.cos(math.radians(A_FERME)))
    W.plan.append(("bati", "maison", dict(a=3.4, b=2.8, h=3.0, ht=3.3, mur="f7e6c4", tuile="c8553d", volet="5f9c3f", fleur="f2b63c", graine=11), *FERME, 200 + A_FERME, yf, {}))
    W.plan.append(("bati", "maison", dict(a=2.0, b=2.0, h=3.6, ht=3.0, toit="cone", mur="f3c9a0", tuile="7fa64a", volet="8a5233", chem=None, graine=12), *fm(-6.6, -1.8), 160 + A_FERME, yf, {}))
    W.sans += [(*FERME, 5.5), (*fm(-6.6, -1.8), 3.4)]
    W.plan.append(("bourg", "moulin", {}, *MOULIN, 0, ym, {}))
    W.plan.append(("grandpays", "pieux", {}, *MOULIN, 0, ym, {}))
    ob("roue", MOULIN[0] + 6.0, MOULIN[1], y=ym + 2.9, r=3.4, eau="riviere")
    W.sans.append((*MOULIN, 5.0))
    for i in range(12):                                    # le potager
        x, z = fm(-6 + 2.6 * (i % 4), -9.5 - 2.6 * (i // 4))
        W.plan.append(("bourg", "massif", dict(c=("e8662f", "f2b63c", "9a70d0", "e8566c")[i // 4], graine=i // 4, l=0.9), x, z, 40 * i, None, {}))
        W.sans.append((x, z, 1.4))
    for (dx, dz) in ((-8.6, -11.4), (-8.6, -15.4), (4.6, -11.4), (4.6, -15.4)):
        x, z = fm(dx, dz)
        W.plan.append(("pays", "barriere", dict(l=4.0), x, z, 90 + A_FERME, None, {}))
        W.sans.append((x, z, 1.4))
    x, z = fm(-3.6, -5.6)
    ob("pantin", x, z, qui="pistache", angle=200 + A_FERME, si="pigment:vert")
    x, z = fm(0, 5.6)
    ob("perle", x, z, 0.9)
    ob("trouvaille", -73.0, 107.0, 1.1, quete="basile", id=4)
    # le verger qui flotte
    x0, z0 = VERGER[0]
    ybase = H(x0, z0)
    iles, vol = [(x, z, round(ybase + y, 2), r) for ((x, z), y, r) in zip(VERGER[1:], (6.55, 12.15, 17.75, 23.35), (4.6, 4.2, 4.2, 6.2))], []
    for k, (x, z, y, r) in enumerate(iles):
        W.plan.append(("pays", "ilot", dict(r=r, graine=k), x, z, 0, y, {}))
        if k < 3:
            nx, nz = iles[k + 1][0] - x, iles[k + 1][1] - z
            n = math.hypot(nx, nz)
            bx, bz = x + nx / n * (r - 1.6), z + nz / n * (r - 1.6)
            ob("bourgeon", bx, bz, y=y, id=k + 1, force=27.0)
            vol.append([round(bx, 3), y, round(bz, 3)])
        for i in range((2, 2, 2, 5)[k]):
            a = 2.2 + math.pi + 6.283 * i / (2, 2, 2, 5)[k] + 0.785 * k
            while k < 3 and math.hypot(x + (r - 1.3) * math.cos(a) * 0.9 - bx, z + (r - 1.3) * math.sin(a) * 0.9 - bz) < 2.0:
                a += 0.3                                     # (pas sur le bourgeon)
            ob("arbre", x + (r - 1.3) * math.cos(a) * 0.9, z + (r - 1.3) * math.sin(a) * 0.9, y=y - 0.1, taille=0.72 + 0.1 * (i % 3))
    ob("bourgeon", x0, z0, 0.0, id=0, force=29.5)
    W.sans.append((x0, z0, 2.0))
    W.chemins["verger"] = [[round(x0, 3), ybase, round(z0, 3)]] + vol
    W.chemins["iles"] = [[x, y, z] for (x, z, y, r) in iles]
    ob("eclat", iles[3][0], iles[3][1], y=iles[3][2] + 1.4, id=4, nom="Le verger volant")
    ob("perle", iles[1][0], iles[1][1], y=iles[1][2] + 0.9)
    for (x, z, y, r) in iles[1:]:
        W.rond(x, z, r * 0.45, 4, y=y + 0.1)
    # la colline de Pistache, sous le verger
    W.butte = dict(y0=round(H(*PITON) - 0.1, 2), y1=round(iles[3][2] - 0.10, 2), depart=240.0, tours=1.2, r0=12.5, pas=2.45)
    W.plan.append(("collines", "butte", dict(W.butte), *PITON, 0, 0.0, dict(si="colline")))
    # le phare vert, sur son cap ; la toile de la Galerie, au bord de la plage
    tour_phare(W, "vert", *PHARE, 40)
    W.mets("vallee", "porche", TOILE[0], TOILE[1] + 0.05, 180, H(*TOILE))
    W.sans.append((TOILE[0], TOILE[1], 5.0))
    ob("sortie", *TOILE, vers="galerie", l=3.6, h=2.7, centre=2.35)
    ob("eclat", -103.4, 44.0, 1.4, id=2, nom="Les perles", condition="perles")
    # la plage aux brouillons, à côté de la toile : du papier froissé, un bateau
    for k, (x, z, r) in enumerate(((-112, 146, 2.2), (-116, 149.4, 1.5), (-86.0, 147.5, 1.8), (-83.6, 151.0, 1.2))):
        met("froisse", x, z, 50 * k, H(x, z) + r * 0.42, r * 0.95, r=r, graine=k)
    # la cour du Roi : ses rouges près de lui, des orange sur les chemins ; et une violette, qui a suivi
    for (x, z, e) in ((-106, -20, "rouge"), (-132, -18, "rouge"), (-112, -38, "rouge"), (-150, -28, "rouge"), (-90, 40, "orange"), (-104, 74, "orange"), (-124, 112, "violet")):
        ob("tache", x, z, 0.2, encre=e)
    ob("tache", PITON[0] - 12, PITON[1] - 4, 0.2, encre="orange", sauf="colline")
    ob("gomme", -104, 4, 1.0, si="blanc_bourg")
    xv, zv = -135.0, 36.3
    return {4: ((xv, H(xv, zv), zv), (xv + 2.0, H(xv + 2.0, zv + 2.1), zv + 2.1), 1.0)}


def apres_collines(W, route, yf, ym):
    """Ce qui vient une fois les arbres plantés : la colline qui pousse, le phare, les portes."""
    ob = W.ob
    W.ote(*PITON, 13.8)
    ob("colline", *PITON, y=0.0, r_bas=12.2, reperes=[235, 5, 70, 160], **W.butte)
    poser_phare(W, "vert", *PHARE, 40)
    fm = lambda dx, dz: (FERME[0] + dx * math.cos(math.radians(A_FERME)) + dz * math.sin(math.radians(A_FERME)), FERME[1] - dx * math.sin(math.radians(A_FERME)) + dz * math.cos(math.radians(A_FERME)))
    p, a, _ = B.seuil(FERME[0], yf, FERME[1], 200 + A_FERME, a=3.4, b=2.8, h=3.0, ht=3.3)
    porte(W, p[0], p[2], p[1], a, vers="maison_ferme")
    x, z = fm(-6.6, -1.8)
    p, a, _ = B.seuil(x, yf, z, 160 + A_FERME, a=2.0, b=2.0, h=3.6, ht=3.0, toit="cone")
    porte(W, p[0], p[2], p[1], a, texte="Le poulailler. Ça gratte, ça caquette... On frappe. « Pas encore ! » répond une voix. « Je ne suis pas tout à fait décidée. »")
    porte(W, MOULIN[0], MOULIN[1] - 3.46, ym, 180, texte="Un mot : « Je suis au moulin. » Dessous, d'une autre encre : « L'autre. »")


# ------------------------------------------------------------------------------------------------ partout : ce qui borde les chemins, les gouttes, ce qui se réveille
def routes_habitees(W, met, route):
    ob, H = W.ob, W.H
    libre = lambda x, z, r: all(math.hypot(x - a, z - b) > q + r for (a, b, q) in W.sans) and min(float(q[0]) for q in masques(np.array([x]), np.array([z]))) > 0.5
    ouest = {"ferme", "chene", "roi", "laby", "grotte", "phare", "falaise", "moulin"}
    W.bancs = []
    for (n, pas, debut) in (("arrivee", 17, 8), ("descente", 19, 12), ("nord", 14, 6), ("ouest", 26, 14), ("est", 24, 14), ("rampe", 25, 10), ("encre", 27, 16), ("foret", 20, 14), ("vallee", 27, 18), ("ferme", 26, 12), ("roi", 27, 14), ("phare", 26, 16), ("laby", 24, 14), ("falaise", 28, 20)):
        r, cote = route[n], 1
        for s in np.arange(debut, r.s[-1] - 5, pas):
            for c in (cote, -cote):
                x, z, _ = r.en(s, c, 1.0)
                if abs(x) < 190 and libre(x, z, 0.4):
                    ob("decor", x, z, nom="lanterne", taille=0.95, solide=0.2)
                    W.sans.append((x, z, 0.8))
                    break
            cote = -cote
    for (n, s, c) in (("arrivee", 20, 1), ("descente", 26, -1), ("ouest", 46, -1), ("ouest", 98, 1), ("est", 40, 1), ("rampe", 88, 1), ("encre", 34, 1), ("vallee", 52, 1), ("vallee", 92, 1), ("foret", 24, -1), ("ferme", 34, 1), ("ferme", -14, -1), ("roi", 42, -1), ("phare", 48, 1), ("laby", 26, 1), ("falaise", 34, -1)):
        def pieds(x, z, a):                                  # (de combien les pieds du banc quittent le sol)
            ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
            return max(abs(H(x + u * ca + v * sa, z - u * sa + v * ca) - H(x, z)) for u in (-0.75, 0.75) for v in (-0.6, 0.6))
        for ds in (0, 1.5, -1.5, 3, -3, 4.5, -4.5, 6, -6, 8, -8, 10, -10):
            x, z, a = route[n].en(s + ds if s > 0 else s - ds, c, 1.1)
            plat = max(abs(H(x + u, z + v) + H(x - u, z - v) - 2 * H(x, z)) / 2 for (u, v) in ((2.5, 0), (0, 2.5), (2, 2), (2, -2)))      # (le terrain est en triangles de quelques mètres : sur un pli, il s'écarte du calcul)
            if libre(x, z, 1.0) and pieds(x, z, a) < 0.11 and plat < 0.10:
                W.plan.append(("bourg", "banc", {}, x, z, a, None, {}))
                W.sans.append((x, z, 1.2))
                W.bancs.append((n, round(x, 1), round(z, 1)))
                break
    # ---- les éclats qui restent, et ce que chaque éclat remet en marche
    ob("eclat", 56.4, 106.8, 1.4, id=2, nom="Les perles", condition="perles")
    ob("eclat", 52.0, 120.4, 1.4, id=6, nom="La carte de Sienne", condition="q_sienne")
    E = "eclat:grandpays:%d"
    a9, (xa, za) = W.chemins["crayons"][9], AIGUILLE
    ya = W.chemins["aiguille"][0][1]
    ob("courant", 0, 0, y=0.0, cle=E % 0, v=14.0, pts=[[41.0, H(41, 119.5) + 1.6, 119.5], [26, a9[1] + 1.0, 123], [8, a9[1] + 8.0, 129], [a9[0] + 1.5, a9[1] + 3.0, a9[2] - 0.5]], vue=[52.0, 22.0, 132.0, 14.0, 20.0, 124.0], dit="Le vent se lève sur la crête : il emporte jusqu'au plus grand des crayons")
    ob("courant", 0, 0, y=0.0, cle=E % 1, v=15.0, pts=[[97.0, H(97, 20.6) + 1.8, 20.6], [109, 15, 43], [124, 27, 66], [146, 37, 60], [153, YM + 36.0, 30]], vue=[84.0, 18.0, 40.0, 130.0, 22.0, 40.0], dit="Un courant d'air monte de la route de l'est jusqu'au sommet plié")
    ob("girouette", 45.25, 119.4, 3.7, cle=E % 2, vue=[52.0, H(52, 126) + 5.0, 126.0, 45.2, H(45.2, 119.4) + 3.0, 119.4], dit="La girouette de la crête montre le prochain éclat du pays")
    ob("nenuphars", LAC[0], LAC[1], y=Y_RIV, cle=E % 3, eau="riviere", pts=[[108.6, Y_RIV + 0.1, 47.6, 1.4], [112.4, Y_RIV + 0.1, 50.2, 1.3], [116.4, Y_RIV + 0.1, 52.4, 1.5], [120.9, Y_RIV + 0.1, 53.8, 1.3], [125.4, Y_RIV + 0.1, 52.6, 1.4]], vue=[104.0, 11.0, 66.0, 118.0, 0.7, 51.0], dit="Des nénuphars géants poussent sur le lac plié")
    hc = W.H(*CADRE)
    ob("geyser", CADRE[0] + 7.0, CADRE[1] + 6.0, 0.0, cle=E % 4, haut=24.0, r=1.7, vue=[CADRE[0] + 24.0, hc + 7, CADRE[1] + 24.0, CADRE[0] + 5.0, hc + 10, CADRE[1] + 2.0], dit="L'air monte au pied du Grand Cadre : saute dedans, il porte jusqu'au bord")
    ob("courant", 0, 0, y=0.0, cle=E % 5, v=15.0, pts=[[101.0, H(101, -53) + 1.8, -53.0], [92, 28, -64], [76, 37, -78], [62, 43, -87], [51.5, hc + 24.0, -90.5]], vue=[112.0, 26.0, -36.0, 86.0, 28.0, -70.0], dit="L'encrier souffle : il emporte jusqu'au Grand Cadre")
    yb = H(*CRETE)
    ob("longuevue", CRETE[0] + 4.0, CRETE[1] - 3.3, cle=E % 6, angle=205, vue=[CRETE[0] - 6, yb + 4, CRETE[1] + 8, CRETE[0] + 4.0, yb + 1, CRETE[1] - 3.3], dit="La longue-vue de Sienne est installée sur la crête")
    xb, zb = -3.0, 124.0
    ob("courant", 0, 0, y=0.0, cle=E % 7, v=13.0, pts=[[xa + 0.8, ya + 1.6, za - 1.6], [xa + 6, ya + 9, za - 14], [xa + 14, max(ya + 9, 17.0), za - 30], [xb, H(xb, zb) + 2.4, zb]], vue=[4.0, 26.0, 158.0, -18.0, 14.0, 152.0], dit="Un petit vent ramène de l'aiguille à la forêt")
    # ---- ceux qui rôdent, au sud
    for (x, z, e) in ((62, 100, "violet"), (30, 86, "orange"), (72, 28, "violet"), (12, 22, "orange"), (104, -8, "violet"), (-26, 30, "orange"), (122, 84, "violet"), (96, 46.5, "orange")):
        ob("tache", x, z, 0.2, encre=e)
    for (x, z, k) in ((0.5, 111.6, 0), (-24, 104, 1), (2, 98, 0), (-20, 120, 0)):
        ob("taillecrayon", x, z, 0.1, **(dict(avale="crayon") if k else {}))      # (le gourmand : scripts/pinceaux.gd)
    for (x, z) in ((46, 88), (84, 24)):
        ob("gomme", x, z, 1.0, si="blanc_bourg")
    # ---- les gouttes
    for (n, a, b, nb) in (("arrivee", 6, 40, 5), ("descente", 6, 50, 6), ("nord", 3, 20, 3), ("ouest", 10, 74, 6), ("est", 10, 60, 5), ("rampe", 12, 92, 8), ("encre", 14, 60, 4), ("foret", 8, 38, 4), ("vallee", 12, 100, 6)):
        for s in np.linspace(a, b, nb):
            x, z, _ = route[n].en(s)
            ob("goutte", x, z, 0.6)
    for q in W.chemins["crayons"][1:9:2]:
        ob("goutte", q[0], q[2], y=q[1] + 0.7)
    W.rond(*PARCELLES["champ"][:2], 8.0, 8)
    W.rond(LAC[0] + 2, LAC[1] + 2, 6.0, 7, y=-2.6)
    W.rond(*CRETE, 3.4, 6)
    W.lieu = "collines"
    for (n, a, b, nb) in (("ferme", 8, 90, 9), ("roi", 12, 74, 6), ("laby", 10, 38, 3), ("falaise", 12, 46, 4), ("phare", 14, 62, 4), ("moulin", 8, 40, 3), ("grotte", 14, 42, 3)):
        for s in np.linspace(a, b, nb):
            x, z, _ = route[n].en(s)
            ob("goutte", x, z, 0.6)
    ob("perle", -178.0, 74.0, 1.0)
    W.lieu = None
    # les passages du pont
    x, z = pont.ou(pont.TOUR)                               # (la Tour du Pli, au milieu du pont : scripts/sas.gd)
    ob("passage", x + pont.DEC[0], z + pont.DEC[2], y=float(pont.tablier(pont.TOUR)), l=2.6, angle=180, vers="bourg", dec=[-v for v in pont.DEC], bout=-1)
    for (q, c, p, f) in pont.LUMIERES:
        ob("lumiere", x + pont.DEC[0] + q[0], z + pont.DEC[2] + q[2], y=float(pont.tablier(pont.TOUR)) + q[1], couleur=c, portee=p, force=f)


def les_bois(W, route):
    """Des arbres là où il en faut : des bosquets dans les Collines, une lisière le long des falaises, quelques arbres dans les champs."""
    g = np.random.default_rng(9)
    n = 16000
    x, z = g.uniform(-194, 194, n), g.uniform(-104, 160, n)
    m = np.min(masques(x, z), axis=0)
    pente = np.maximum(np.abs(W.haut(x + 0.7, z) - W.haut(x - 0.7, z)), np.abs(W.haut(x, z + 0.7) - W.haut(x, z - 0.7))) / 1.4
    b = 0.5 + 0.5 * bruit2(x, z, 26, 41)                                                    # les bosquets
    ouest = R.riviere(x, z) * np.where(z > 38 + 0.0 * x, np.where(x < np.interp(z, R.RIVIERE and [p[1] for p in R.RIVIERE][6:] or [0], [p[0] for p in R.RIVIERE][6:] or [0]), 1, -1), 1)
    d = np.where(x < -32, lisse(0.44, 0.74, b) * 0.85 + 0.03, lisse(0.56, 0.86, b) * 0.40 + 0.015)
    d = np.where(R.cote(x, z) < 16, np.maximum(d, 0.22), d)
    d = np.where((x > 60) & (z > 120), np.maximum(d, 0.30), d)
    ok = (m > 1.6) & (pente < 0.62) & (R.plateau(x, z) < -7) & (R.cote(x, z) > 3.4) & (R.riviere(x, z) > 6.2) & (R.lac(x, z) > 5.0) & (np.hypot(x - MONT[0], z - MONT[1]) > 40) & (np.hypot(x - FORET[0], z - FORET[1] - 8) > 27) & (g.uniform(0, 1, n) < d)
    pris, foret, k = [], {}, 0
    for (a, c) in zip(x[ok], z[ok]):
        e = 3.4 if a < -32 else 4.2
        if k > 400 or any((a - u) ** 2 + (c - v) ** 2 < e * e for (u, v) in pris) or any(math.hypot(a - u, c - v) < r + 1.3 for (u, v, r) in W.sans):
            continue
        pris.append((a, c))
        q = k % 7
        t = round(float(g.uniform(0.85, 1.4)), 2)
        if q < 4:
            foret.setdefault(("arbre_a", "arbre_b", "arbre_a", "arbre_c")[q], []).append((a, c, t))
        else:
            W.ob("decor", a, c, -0.06, nom="buisson" if q < 6 else "rocher", taille=t)
        W.sans.append((a, c, 1.2 if q < 4 else 0.6))
        k += 1
    for nom, L in foret.items():
        W.foret(nom, L, 0.30)
    print("des arbres : %d" % k, flush=True)


# ------------------------------------------------------------------------------------------------ ce que le jeu doit savoir
def infos(W, vues, ye):
    H = W.H
    parcelles = {}
    vers = dict(champ=20, clairiere=0, vents=180, carre_o=90, carre_m=0, carre_e=270, vallon=180, pierre=0, encre=0)
    vers["clairiere"] = math.degrees(math.atan2(*(np.array(W.chemins["branche"][0])[[0, 2]] - PARCELLES["clairiere"][:2])))
    vers["pierre"] = math.degrees(math.atan2(X_HAUTE[0] - PARCELLES["pierre"][0], X_HAUTE[1] - PARCELLES["pierre"][1]))
    vers["encre"] = math.degrees(math.atan2(ENCRIER[0] - PARCELLES["encre"][0], ENCRIER[1] - PARCELLES["encre"][1]))
    for k, (x, z, r) in PARCELLES.items():
        parcelles[k] = dict(pos=[x, H(x, z), z], r=r, vers=round(vers[k], 1), titre=NOMS_PARCELLES[k])
    riviere = dict(y=Y_RIV, sec=R.Y_LIT, titre=NOMS_PARCELLES["riviere"], eaux=[[-76.0, 28.0, 140.0, 104.0, Y_RIV], [-86.0, 104.0, -38.0, R.Z_CHUTE + 1.5, Y_RIV]], chute=chute(W),
                   source=[[130.0, 13.0, 41.0], [128.4, 10.5, 42.6], [127.4, 5.0, 44.0], [126.6, Y_RIV + 0.1, 45.4]])
    maquettes, liste = [], []
    for i in range(6):
        (titre, (cx, cz), r, qui, croquis), ((x, y, z), (mx, my, mz), t) = VUES[i], vues[i]
        a = math.degrees(math.atan2(mx - x, mz - z)) % 360
        q = {0: 1.9, 1: 1.7, 2: -1.7, 3: 1.9, 4: 1.9, 5: 1.5}[i]                # le cadre se range sur le côté : devant la table, il y a Ocre
        x, z = x - q * math.cos(math.radians(a)) + 0.35 * q * math.sin(math.radians(a)), z + q * math.sin(math.radians(a)) + 0.35 * q * math.cos(math.radians(a))
        W.ob("vue", x, z, y=y, id=i, titre=titre)
        W.sans.append((x, z, 5.0))
        liste.append([round(x, 2), round(y, 2), round(z, 2), cx, cz, r, titre])
        q = np.linspace(-r, r, 49)
        X, Z = np.meshgrid(q + cx, q + cz)
        h = np.maximum(W.haut(X, Z), -7.0)
        maquettes.append(dict(id=i, pos=[round(mx, 3), round(my, 3), round(mz, 3)], angle=round(a, 1), t=t, centre=[cx, cz], r=r, n=49, h=np.round(h * 100).astype(int).ravel().tolist(), parcelles=list(qui), croquis=croquis, titre=titre))
    arrivee = [50.0, H(50, 153.5) + 0.4, 153.5]
    arr = dict(bourg=[*arrivee, 180], collines=[TOILE[0], H(TOILE[0], TOILE[1] - 6.0) + 0.4, TOILE[1] - 6.0, 180])
    arr["galerie"] = arr["collines"]
    import perles
    perles.DESSOUS["grandpays"] = ("violet", [(69.0, H(69.0, 154.2), 154.2), (29.0, H(29.0, 158.0), 158.0)] + [tuple(map(float, q)) for q in W.dessous])
    perles.DESSOUS["collines"] = ("violet", [tuple(map(float, q)) for q in W.dessous_ouest])
    return dict(titre="Le Grand Pays", feuille="pays", arrivee=arrivee, fond=-30, rayon=460, rayon_eclat=44, musique="grandpays", ambiance_eau=True, retour="bourg", roche="dcc09a", vues=liste,
                mer=dict(mer.rivage("grandpays", D, W.haut, pont.DEC, dehors=lointains.haut_arriere, evite=lambda x, z: R.sable(x) < 0.5), murs=lointains.murs(), sources=[]), arrivees=arr,
                parcelles=parcelles, riviere=riviere, maquettes=maquettes,
                regions=dict(collines=dict(titre="Les Collines", musique="collines", bord=[[round(float(a), 1), round(float(b), 1)] for (a, b) in R.RIVIERE if a < 4] + [[-74, 205], [-205, 205], [-205, -205], [-49, -205], [-49, -10], [-30, 10], [-10, 30]])))


def chute(W):
    """Le bout de la gorge : la rivière passe par-dessus les galets et tombe dans la mer. -> les points, du haut en bas"""
    z = R.Z_CHUTE
    P = np.array(R.RIVIERE)
    x = float(np.interp(z, P[:, 1][6:], P[:, 0][6:]))
    return dict(pts=[[round(x + 0.4, 2), Y_RIV + 0.02, z + 0.6], [round(x + 0.1, 2), Y_RIV - 0.25, z + 2.2], [round(x - 0.2, 2), 0.0, z + 3.2], [round(x - 0.5, 2), Y_EAU + 0.05, z + 4.6]], l=2 * R.L_RIV + 1.0)


def finir_sol():
    """Par-dessus l'herbe : les champs cousus comme une couverture, l'encre renversée, et au nord le papier que personne n'a peint."""
    from PIL import Image
    from bourg import TEXTURES
    from scipy.ndimage import gaussian_filter
    f = os.path.join(TEXTURES, "b_sol_grandpays.webp")
    im = np.asarray(Image.open(f).convert("RGBA"), np.float32) / 255
    n = im.shape[0]
    m = 2 * D / n
    ax = (np.arange(n) + 0.5) / n * 2 * D - D
    rng = np.random.default_rng(4)
    b = gaussian_filter(rng.normal(size=(n // 4, n // 4)), 9)
    b = np.asarray(Image.fromarray((b / b.std()).astype("float32")).resize((n, n), Image.BICUBIC))
    hx = lambda c: np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
    gris = lambda F, k=4: np.asarray(Image.fromarray(np.asarray(F, "float32")).resize((n, n), Image.BICUBIC))      # (les grandes formes : calculées quatre fois plus gros)
    X4, Z4 = np.meshgrid((np.arange(n // 4) + 0.5) * 4 * m - D, (np.arange(n // 4) + 0.5) * 4 * m - D)
    P_, T_, S_ = masques(X4, Z4)
    X, Z = np.meshgrid(ax.astype("float32"), ax.astype("float32"))
    C_, t = im[..., :3].copy(), im[..., 3].copy()
    # ---- la plaine du sud : une couverture de champs, avec ses coutures
    champs = gris(np.minimum.reduce([lisse(-34, -16, X4) * 9 - 4.5 + 2.4 * b[::4, ::4], T_ - 1.4, S_ - 2.6, np.where(Z4 > 55, 9, -9), 6 - np.maximum(Z4 - 126, 0) + 3.4 * b[::4, ::4], np.hypot(X4 - FORET[0], Z4 - FORET[1]) - 25]))
    u, v = X * 0.97 + Z * 0.24 + 1.6 * b, -X * 0.24 + Z * 0.97 + 1.2 * np.roll(b, 300, 0)
    cu, cv = 23.0, 17.0
    i, j = np.floor(u / cu + 0.5 * (np.floor(v / cv) % 2)).astype(int), np.floor(v / cv).astype(int)
    du = np.minimum((u / cu + 0.5 * (np.floor(v / cv) % 2)) % 1, 1 - (u / cu + 0.5 * (np.floor(v / cv) % 2)) % 1) * cu
    dv = np.minimum((v / cv) % 1, 1 - (v / cv) % 1) * cv
    q = (i * 7 + j * 13) % 6
    teintes = np.array([hx(c) for c in ("8fc24e", "c9cf62", "7db548", "a9cc5c", "d8c860", "93bf6a")])[q]
    sillon = 0.5 + 0.5 * np.sin(np.where((q % 2 == 0), u, v) * 2 * np.pi / 1.7)
    w = (lisse(0.0, 1.2, champs) * 0.62)[..., None]
    raye = np.where(q % 3 == 2, 0.0, 0.055)[..., None] * (sillon[..., None] - 0.5)
    C_ = C_ * (1 - w) + (C_ * 0.35 + teintes * 0.65) * (1 + raye) * w
    bord = np.minimum(du, dv)
    le_long = np.where(du < dv, v, u)
    couture = lisse(0.17, 0.09, np.abs(bord - 0.42)) * (np.abs((le_long / 1.15) % 1 - 0.5) < 0.31) * lisse(0.4, 1.4, champs)
    creux = lisse(0.34, 0.0, bord) * lisse(0.2, 1.2, champs)
    C_ = C_ * (1 - 0.34 * creux[..., None])
    C_ = C_ * (1 - 0.9 * couture[..., None]) + hx("fdf3d8") * 0.9 * couture[..., None]
    # ---- l'encre, qui a coulé du goulot jusque dans la mare
    s, c = math.sin(math.radians(330)), math.cos(math.radians(330))
    U, W_ = (X - ENCRIER[0]) * s + (Z - ENCRIER[1]) * c, (X - ENCRIER[0]) * c - (Z - ENCRIER[1]) * s
    xe, ze, re = PARCELLES["encre"]
    a = np.arctan2(Z - ze, X - xe)
    d = np.minimum(np.hypot(X - xe, Z - ze) - re * 0.86 - 0.55 * np.sin(a * 5 + 1) - 0.35 * np.sin(a * 9), np.maximum(np.abs(W_) - 2.6 - 0.3 * np.sin(U * 1.3), np.abs(U - 12) - 4))
    for (gx, gz, r) in ((98, -54, 0.9), (95, -47, 0.6), (100, -41, 0.7), (103, -34, 0.5), (92, -58, 0.4), (124, -39, 0.8), (110, -34.6, 0.6)):
        d = np.minimum(d, np.hypot(X - gx, Z - gz) - r)
    # ---- le plateau : du papier, avec les traits de construction au crayon
    pl = gris(np.maximum(R.plateau(X4, Z4) + 1.2, -104 - Z4 + 6)) + 0.5 * b
    k = lisse(-0.5, 0.5, pl)
    pap = hx("f6efe0") * (1 + 0.012 * b[..., None])
    r = np.hypot(X - CADRE[0], Z - CADRE[1])
    tr = np.minimum(np.abs((X * 0.8 + Z * 0.6) % 14.0 - 7.0), np.minimum(np.abs((r - 24) % 13.0 - 6.5) * 1.3, np.abs(X - CADRE[0]) * 1.5))
    for (px, pz, pr) in [PARCELLES[q] for q in ("carre_o", "carre_m", "carre_e")]:                       # les trois carrés : tracés au crayon, comme des cases à remplir
        e = np.abs(np.maximum(np.abs(X - px), np.abs(Z - pz)) - pr - 0.9)
        tr = np.minimum(tr, e * 0.55)
    pap = pap * (1 - 0.34 * lisse(0.10, 0.03, tr)[..., None])
    terre = gris(T_)
    kt = k * lisse(-0.3, 0.3, terre)                                                                  # (les chemins restent des chemins, plus pâles)
    C_ = C_ * (1 - kt[..., None]) + pap * kt[..., None]
    kc = (k * (1 - lisse(-0.3, 0.3, terre)))[..., None] * 0.55
    C_ = C_ * (1 - kc) + hx("efe0bd") * kc
    t = t * (1 - k) + k * (1 - 0.5 * lisse(0.10, 0.03, tr) * kt)
    e = lisse(0.10, -0.12, d)[..., None]
    C_ = C_ * (1 - e) + (hx("2b2d50") * (1 + 0.10 * b[..., None])) * e
    # ---- les parcelles : un trait de craie tout autour, à demi effacé
    for k, (px, pz, pr) in PARCELLES.items():
        a = np.arctan2(Z - pz, X - px)
        e = lisse(0.15, 0.05, np.abs(np.hypot(X - px, Z - pz) - pr - 0.35 - 0.05 * np.sin(a * 9))) * (np.sin(a * pr * 1.9) > -0.45)
        e = (e * 0.55)[..., None]
        C_ = C_ * (1 - e) + hx("7a7088" if k.startswith("carre") or k == "encre" else "fdf6e4") * e
    im = np.concatenate([np.clip(C_, 0, 1), np.clip(t, 0, 1)[..., None]], -1)
    Image.fromarray((im * 255).astype(np.uint8), "RGBA").save(f, quality=90, method=4, exact=True)
    print("les champs cousus, l'encre, le papier du plateau")


if __name__ == "__main__":
    grandpays("--sol" in sys.argv)
