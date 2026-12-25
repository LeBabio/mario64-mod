#!/usr/bin/env python3
"""Sculpte les personnages du jeu :  personnages.py [nom...]"""
import sys

import numpy as np

from sculpture import (FEUILLE, V, Perso, anneau, boite, boudin, boule, caillou, chemin, COEUR, PETALES, fondre, garder, gonfler, lentilles, mailler, oeuf, onduler, projeter,
                       ronger, rot, symetrique, tour, unir)


def squelette(h, epaule, coude, poignet, hanche, genou, cheville, bassin, torse, tete, haut, x_ep, x_ha, avant=0.0):
    s = {"corps": (None, (0, h * 0.5, 0), (0, h * 0.5, 0)), "bassin": ("corps", (0, bassin, 0), (0, torse, 0)),
         "torse": ("bassin", (0, bassin, 0), (0, tete - 0.06, 0)), "tete": ("torse", (0, tete, 0), (0, haut, 0))}
    for (c, m) in (("G", 1), ("D", -1)):
        s["bras" + c] = ("torse", (m * x_ep, epaule, 0), (m * (x_ep + 0.02), coude, 0))
        s["avbras" + c] = ("bras" + c, (m * (x_ep + 0.02), coude, 0), (m * (x_ep + 0.03), poignet - 0.1, 0))
        s["cuisse" + c] = ("bassin", (m * x_ha, hanche, 0), (m * x_ha, genou, 0))
        s["tibia" + c] = ("cuisse" + c, (m * x_ha, genou, 0), (m * x_ha, cheville - 0.06, 0.03))
    return s


def mitaine(m, x, y, r=0.062, z=0.0):
    """Une main toute ronde : une moufle et son pouce."""
    return fondre(0.022, oeuf((m * x, y, z), (r * 0.92, r * 1.08, r)), chemin([(m * (x - r * 0.35), y + r * 0.10, z + r * 0.62), (m * (x - r * 0.55), y - r * 0.35, z + r * 1.12)], [r * 0.42, r * 0.36]))


def frimousse(p, nom, couleur, crane, c, l, h, os_=("tete",), nx=30, ny=26, ecart=0.0035, flou=0.035):
    """Le visage dessiné : une feuille posée sur la face avant de la tête, centrée en c = (x, y)."""
    v, n, t, uv = projeter(crane, c[0] - l / 2, c[0] + l / 2, c[1] - h / 2, c[1] + h / 2, nx, ny, 0.6, ecart)
    p.brut(nom, couleur, v, n, t, list(os_), flou, matiere="visage", trait=0, uv=uv)      # (flou, os_ : les mêmes que la peau dessous, sinon le visage s'y enfonce quand elle se penche)


# ------------------------------------------------------------------------------------------------ Ocre
def ocre():
    """Deux têtes de haut : une grosse tête ronde, un petit corps en cloche, des moufles et de gros souliers."""
    os_ = squelette(1.5, 0.585, 0.465, 0.35, 0.30, 0.185, 0.09, 0.33, 0.44, 0.70, 1.28, 0.140, 0.088)
    os_["foulard0"] = ("torse", (0.05, 0.665, -0.13), (0.06, 0.60, -0.22))
    os_["foulard1"] = ("foulard0", (0.06, 0.60, -0.22), (0.07, 0.54, -0.32))
    os_["foulard2"] = ("foulard1", (0.07, 0.54, -0.32), (0.08, 0.48, -0.43))
    os_["meche"] = ("tete", (0.03, 1.27, 0.20), (0.05, 1.17, 0.33))
    os_["dos"] = ("torse", (0, 0.50, -0.25), (0, 0.50, -0.25))
    long_ = 0.065                                            # (le bras gauche est un peu plus long que l'autre : c'est voulu, voir docs/histoire.md)
    os_["mainG"] = ("avbrasG", (0.170, 0.335 - long_, 0.0), (0.170, 0.27 - long_, 0.0))
    os_["mainD"] = ("avbrasD", (-0.170, 0.335, 0.0), (-0.170, 0.27, 0.0))
    for (c, m) in (("G", 1), ("D", -1)):
        os_["pied" + c] = ("tibia" + c, (m * 0.09, 0.075, -0.01), (m * 0.10, 0.04, 0.15))
    os_["beret"] = ("tete", (0, 1.22, -0.03), (-0.03, 1.42, -0.06))
    os_["nuque"] = ("tete", (0, 0.92, -0.26), (0, 0.76, -0.34))
    p = Perso("ocre", os_, haut=1.5)
    # la tête : une bille, de bonnes joues, un nez en bouton
    crane = fondre(0.12, oeuf((0, 1.005, 0), (0.315, 0.275, 0.295)), symetrique(oeuf((0.125, 0.895, 0.075), (0.165, 0.125, 0.165))))
    peau = fondre(0.02, crane, boule((0, 0.905, 0.284), 0.021))
    peau = fondre(0.02, peau, symetrique(oeuf((0.322, 0.925, 0.000), (0.040, 0.066, 0.054), rot(0, 20, -8))))
    p.piece("peau", "ffd0b0", peau, ["tete", "torse"], 0.0095, 2600, 0.02)
    frimousse(p, "visage", "ffd0b0", crane, (0, 0.945), 0.50, 0.40)
    # les cheveux : une calotte et de grosses boucles molles
    m = [ronger(oeuf((0, 1.035, -0.030), (0.345, 0.305, 0.325)), unir(oeuf((0, 0.90, 0.33), (0.325, 0.255, 0.32)), symetrique(oeuf((0.345, 0.895, 0.085), (0.150, 0.150, 0.165)))))]
    for (a, b, c, r) in (((-0.06, 1.25, 0.18), (-0.17, 1.17, 0.285), (-0.235, 1.045, 0.262), 0.078),
                         ((0.0, 1.26, 0.18), (-0.03, 1.19, 0.315), (-0.085, 1.09, 0.325), 0.076),
                         ((0.12, 1.25, 0.16), (0.19, 1.17, 0.265), (0.245, 1.045, 0.245), 0.080),
                         ((-0.27, 1.14, 0.09), (-0.325, 1.06, 0.115), (-0.325, 0.985, 0.12), 0.058),
                         ((0.27, 1.14, 0.09), (0.325, 1.06, 0.115), (0.325, 0.985, 0.12), 0.058),
                         ((-0.24, 0.93, -0.18), (-0.30, 0.82, -0.20), (-0.375, 0.79, -0.19), 0.085),
                         ((0.24, 0.93, -0.18), (0.30, 0.82, -0.20), (0.375, 0.79, -0.19), 0.085),
                         ((-0.10, 0.90, -0.27), (-0.13, 0.78, -0.30), (-0.18, 0.73, -0.36), 0.088),
                         ((0.10, 0.90, -0.27), (0.12, 0.77, -0.30), (0.14, 0.715, -0.37), 0.088)):
        m.append(chemin([a, b, c], [r, r * 0.82, r * 0.22]))
    p.piece("cheveux", "a4602f", fondre(0.030, *m), ["tete", "nuque"], 0.0105, 3000, 0.05, matiere="cheveux")
    # une mèche trempée dans la peinture
    p.piece("meche", "35c4b5", chemin([(0.055, 1.255, 0.20), (0.075, 1.185, 0.318), (0.040, 1.085, 0.340)], [0.052, 0.054, 0.012]), ["tete", "meche"], 0.007, 420, 0.05)
    # le béret : un gros coussin mou, de travers, et son pompon
    R = rot(-14, 0, 13)
    c = V(-0.045, 1.300, -0.055)
    b = fondre(0.07, oeuf(c, (0.375, 0.100, 0.360), R), oeuf(c + V(-0.11, 0.030, -0.06), (0.235, 0.110, 0.235), R))
    p.piece("beret", "f2553d", onduler(b, 0.007, 11, 2), ["beret"], 0.012, 1500)
    p.piece("bord", "c23c2a", anneau((-0.012, 1.215, -0.030), 0.285, 0.032, R, (1, 1, 1)), ["beret"], 0.010, 900)
    p.piece("pompon", "ffd34d", onduler(boule(c + V(-0.075, 0.150, -0.045), 0.062), 0.008, 60, 5), ["beret"], 0.007, 420)
    # la blouse de peintre : une cloche
    bl = tour([(0.245, 0.215), (0.265, 0.226), (0.30, 0.220), (0.40, 0.186), (0.50, 0.160), (0.59, 0.138), (0.645, 0.098), (0.66, 0.07)], plis=7, creux=0.010, zplat=0.94)
    p.piece("blouse", "2ba3ac", bl, ["bassin", "torse", "cuisseG", "cuisseD"], 0.0095, 2200, 0.05)
    p.piece("ourlet", "1e858f", garder(gonfler(bl, 0.006), lambda q: np.abs(q[:, 1] - 0.268) - 0.017), ["bassin", "cuisseG", "cuisseD"], 0.008, 900, 0.05)
    po = garder(gonfler(bl, 0.014), lambda q: np.maximum(np.maximum(np.hypot(q[:, 0], np.minimum(q[:, 1] - 0.365, 0)) - 0.082, q[:, 1] - 0.415), -q[:, 2]))
    p.piece("poche", "1e858f", po, ["torse", "bassin"], 0.0065, 520, 0.05)
    for (x, y, r, co) in ((0.115, 0.47, 0.034, "ffcb3d"), (-0.125, 0.33, 0.040, "f2553d"), (0.155, 0.315, 0.026, "fff3df")):
        p.piece("tache", co, garder(garder(gonfler(bl, 0.004), lambda q, x=x, y=y, r=r: np.hypot(q[:, 0] - x, q[:, 1] - y) - r), lambda q: -q[:, 2]), ["torse", "bassin"], 0.005, 220, 0.05, trait=0)
    for (c, s) in (("G", 1), ("D", -1)):
        e = long_ if c == "G" else 0.0
        f = fondre(0.03, boudin((s * 0.125, 0.59, 0), (s * 0.158, 0.47, 0.0), 0.060, 0.062), boudin((s * 0.158, 0.47, 0), (s * 0.166, 0.425 - e * 0.6, 0.0), 0.062, 0.064))
        p.piece("manche", "2ba3ac", f, ["torse", "bras" + c, "avbras" + c], 0.009, 620, 0.03)
        p.piece("revers", "fff3df", anneau((s * 0.166, 0.412 - e * 0.6, 0.0), 0.047, 0.022, None, (1, 1.05, 1)), ["avbras" + c, "bras" + c], 0.007, 420, 0.02)
        f = fondre(0.03, boudin((s * 0.166, 0.43 - e * 0.6, 0), (s * 0.170, 0.345 - e, 0.0), 0.038, 0.036), mitaine(s, 0.170, 0.305 - e, 0.064))
        p.piece("main", "ffd0b0", f, ["avbras" + c, "main" + c], 0.007, 900, 0.03)
        # un pantalon court, de grosses chaussures rondes
        p.piece("jambe", "5a5a9e", boudin((s * 0.088, 0.31, 0), (s * 0.09, 0.15, 0), 0.080, 0.070), ["bassin", "cuisse" + c, "tibia" + c], 0.009, 420, 0.04)
        bo = fondre(0.05, boudin((s * 0.092, 0.135, -0.008), (s * 0.094, 0.08, -0.005), 0.076, 0.082), oeuf((s * 0.102, 0.078, 0.058), (0.092, 0.080, 0.135)))
        bo = garder(bo, lambda q: 0.026 - q[:, 1])
        p.piece("botte", "e08f45", bo, ["tibia" + c, "pied" + c], 0.009, 1000, 0.03)
        p.piece("rebord", "ffd9a0", anneau((s * 0.092, 0.155, -0.008), 0.068, 0.025), ["tibia" + c], 0.008, 420)
        # la semelle : le contour du soulier, une plaque épaisse aux bords ronds, deux patins de caoutchouc dessous
        plan = fondre(0.05, oeuf((s * 0.094, 0.03, -0.006), (0.080, 1, 0.080)), oeuf((s * 0.102, 0.03, 0.058), (0.094, 1, 0.137)))
        plaque = lambda q, plan=plan: np.linalg.norm(np.maximum(np.stack([plan(q * (1, 0, 1) + (0, 0.03, 0)) + 0.004, np.abs(q[:, 1] - 0.017) - 0.008], 1), 0), axis=1) - 0.014
        p.piece("semelle", "fff3df", plaque, ["tibia" + c, "pied" + c], 0.0065, 900, 0.03)
        patin = lambda a, b, plan=plan: garder(garder(lambda q: plan(q * (1, 0, 1) + (0, 0.03, 0)) + 0.020, lambda q: np.maximum(a - q[:, 2], q[:, 2] - b)), lambda q: np.abs(q[:, 1] + 0.006) - 0.007)
        p.piece("patin", "b06a34", unir(patin(-0.075, -0.018), patin(0.025, 0.170)), ["tibia" + c, "pied" + c], 0.0055, 420, 0.03, trait=0)
    # le gros foulard et ses deux pans
    f = fondre(0.03, anneau((0, 0.668, 0.0), 0.120, 0.062, rot(8, 0, 3), (1.06, 0.95, 1.02)), anneau((0, 0.705, 0.004), 0.108, 0.045, rot(-4, 0, -6)))
    p.piece("foulard", "ffc73a", onduler(f, 0.006, 26, 3), ["torse"], 0.009, 1300)
    p.piece("noeud", "ffc73a", oeuf((0.05, 0.665, -0.155), (0.046, 0.040, 0.042)), ["foulard0"], 0.008, 260)
    f = unir(chemin([(0.05, 0.665, -0.15), (0.06, 0.60, -0.23), (0.07, 0.54, -0.32), (0.08, 0.48, -0.43)], [0.026, 0.05, 0.064, 0.060]))
    u = V(0, 0.83, -0.56)
    plat = lambda q: np.abs((q - V(0.05, 0.665, -0.15)) @ u) - 0.012
    p.piece("pan", "ffc73a", garder(f, plat), ["foulard0", "foulard1", "foulard2"], 0.008, 560, 0.03)
    p.ecrire()
    pinceau()


def pinceau():
    p = Perso("pinceau", {"os": (None, (0, 0, 0), (0, 1, 0))})
    z = ((-.3, -.8, -.3), (.3, 1.2, .3))
    p.piece("manche", "f0ab5a", chemin([(0, -0.60, 0), (0, -0.42, 0), (0, 0.0, 0), (0, 0.36, 0)], [0.024, 0.036, 0.040, 0.032]), ["os"], 0.009, 420, zone=z)
    p.piece("bague", "f2553d", boudin((0, -0.52, 0), (0, -0.45, 0), 0.037, 0.039), ["os"], 0.008, 200, zone=z)
    p.piece("virole", "dfe4f0", tour([(0.33, 0.042), (0.37, 0.047), (0.42, 0.062), (0.52, 0.080), (0.545, 0.076)]), ["os"], 0.007, 460, matiere="metal", zone=z)
    p.piece("poils", "ffffff", tour([(0.51, 0.074), (0.57, 0.104), (0.65, 0.118), (0.73, 0.096), (0.81, 0.050), (0.88, 0.008)], plis=7, creux=0.005), ["os"], 0.008, 800, matiere="poils", zone=z)
    p.ecrire()


# ------------------------------------------------------------------------------------------------ les autres pinceaux
def collection():
    """Tout ce qu'Ocre peut tenir : même longueur que le premier pinceau (la main et la pointe sont aux mêmes endroits)."""
    z = ((-.3, -.8, -.3), (.3, 1.2, .3))
    O = ["os"]
    neuf = lambda n: Perso(n, {"os": (None, (0, 0, 0), (0, 1, 0))})
    manche = lambda r=1.0: chemin([(0, -0.60, 0), (0, -0.42, 0), (0, 0.0, 0), (0, 0.36, 0)], [0.024 * r, 0.036 * r, 0.040 * r, 0.032 * r])
    # la brosse plate : un manche large et plat, une virole à deux rainures, des poils coupés droit
    p = neuf("pinceau_plate")
    p.piece("manche", "7fb8c9", fondre(0.05, boite((0, -0.10, 0), (0.030, 0.46, 0.016), 0.014), boite((0, 0.30, 0), (0.082, 0.05, 0.020), 0.018), oeuf((0, -0.52, 0), (0.048, 0.075, 0.022))), O, 0.009, 700, zone=z)
    p.piece("filet", "fff3df", boite((0, -0.36, 0), (0.036, 0.018, 0.022), 0.008), O, 0.007, 200, zone=z)
    v = boite((0, 0.44, 0), (0.108, 0.085, 0.034), 0.014)
    for y in (0.40, 0.48): v = unir(v, boite((0, y, 0), (0.114, 0.012, 0.040), 0.010))
    p.piece("virole", "dfe4f0", v, O, 0.007, 700, matiere="metal", zone=z)
    dents = lambda q: q[:, 1] - 0.835 - 0.020 * np.sin(q[:, 0] * 95) * np.cos(q[:, 0] * 31)
    raies = lambda q: np.maximum(np.abs(((q[:, 0] / 0.040) % 1) - 0.5) * 0.040 - 0.0035, 0.026 - np.abs(q[:, 2]))
    p.piece("poils", "ffffff", ronger(garder(boite((0, 0.68, 0), (0.106, 0.19, 0.034), 0.016), dents), raies, 0.006), O, 0.007, 1300, matiere="poils", zone=z)
    p.ecrire()
    # l'éventail : des poils longs qui s'ouvrent comme une queue de paon
    p = neuf("pinceau_eventail")
    p.piece("manche", "8a4a7a", manche(), O, 0.009, 420, zone=z)
    p.piece("bague", "ffcf4a", unir(boudin((0, -0.52, 0), (0, -0.47, 0), 0.037, 0.039), boudin((0, -0.40, 0), (0, -0.38, 0), 0.042, 0.042)), O, 0.008, 300, zone=z)
    p.piece("virole", "f0c86a", fondre(0.02, tour([(0.33, 0.040), (0.37, 0.046), (0.42, 0.050)]), boite((0, 0.47, 0), (0.060, 0.035, 0.022), 0.014)), O, 0.007, 460, matiere="metal", zone=z)
    m = []
    for i in range(9):
        a = np.radians(-44 + 11 * i)
        l = 0.40 - 0.03 * abs(i - 4) / 4
        m.append(chemin([(0.045 * np.sin(a), 0.48, 0), (0.5 * l * np.sin(a) * 0.86, 0.48 + 0.5 * l * np.cos(a), 0), (l * np.sin(a), 0.48 + l * np.cos(a), 0)], [0.016, 0.026, 0.007]))
    p.piece("poils", "ffffff", fondre(0.012, *m), O, 0.007, 1500, matiere="poils", zone=z)
    p.ecrire()
    # la craie : un gros bâton usé, dans son papier
    p = neuf("pinceau_craie")
    p.piece("papier", "4f7fc0", boudin((0, -0.60, 0), (0, 0.36, 0), 0.050, 0.056), O, 0.010, 500, zone=z)
    p.piece("bande", "fff3df", unir(*[boudin((0, y, 0), (0, y + 0.022, 0), 0.054 + 0.003 * k, 0.054 + 0.003 * k) for k, y in enumerate((-0.52, -0.46, 0.26, 0.32))]), O, 0.007, 700, zone=z)
    dechire = lambda q: q[:, 1] - 0.40 - 0.022 * np.sin(np.arctan2(q[:, 2], q[:, 0]) * 5) - 0.010 * np.sin(np.arctan2(q[:, 2], q[:, 0]) * 11)
    p.piece("dechire", "dfe8f5", garder(boudin((0, 0.30, 0), (0, 0.46, 0), 0.060, 0.062), dechire), O, 0.007, 500, zone=z)
    p.piece("craie", "ffffff", onduler(garder(boudin((0, 0.30, 0), (0, 0.86, 0), 0.054, 0.058), lambda q: q[:, 1] - 0.83 - 0.45 * q[:, 0]), 0.004, 60, 3), O, 0.008, 900, matiere="poils", zone=z)
    p.ecrire()
    # le crayon de couleur : six côtés, une gomme au bout, une mine qui prend la couleur
    p = neuf("pinceau_crayon")
    hexa = lambda r: lambda q: np.max(np.stack([np.abs(q[:, 0] * np.cos(a) + q[:, 2] * np.sin(a)) for a in (0, np.pi / 3, 2 * np.pi / 3)]), 0) - r
    entre = lambda a, b: lambda q: np.maximum(a - q[:, 1], q[:, 1] - b)
    cone = lambda q: np.hypot(q[:, 0], q[:, 2]) - 0.066 * np.clip((0.865 - q[:, 1]) / 0.335, 0, 1.2)
    p.piece("bois", "f2b632", garder(garder(hexa(0.052), entre(-0.46, 0.56)), cone), O, 0.0065, 1200, zone=z)
    p.piece("rayure", "20466e", garder(garder(hexa(0.0535), entre(-0.42, -0.36)), cone), O, 0.0065, 300, zone=z)
    p.piece("taille", "f3d6a4", garder(garder(garder(hexa(0.050), cone), entre(0.50, 0.90)), lambda q: q[:, 1] - 0.745), O, 0.006, 700, zone=z)
    p.piece("bague", "dfe4f0", unir(boudin((0, -0.53, 0), (0, -0.455, 0), 0.056, 0.056), anneau((0, -0.515, 0), 0.056, 0.006), anneau((0, -0.475, 0), 0.056, 0.006)), O, 0.006, 500, matiere="metal", zone=z)
    p.piece("gomme", "ff8fa8", boudin((0, -0.585, 0), (0, -0.53, 0), 0.046, 0.054), O, 0.008, 260, zone=z)
    p.piece("mine", "ffffff", garder(garder(lambda q: cone(q) - 0.002, entre(0.735, 0.92)), hexa(0.05)), O, 0.0045, 320, matiere="poils", zone=z)
    p.ecrire()
    # la plume : une grande plume d'oiseau, un bec de métal trempé dans la couleur
    p = neuf("pinceau_plume")
    p.piece("tige", "f6ecd2", chemin([(0.02, -0.66, 0), (0.005, -0.3, 0), (0, 0.1, 0), (0, 0.52, 0)], [0.006, 0.013, 0.019, 0.022]), O, 0.007, 420, zone=z)
    def barbes(q):
        y = q[:, 1]
        l = np.interp(y, [-0.72, -0.60, -0.40, -0.10, 0.16, 0.28], [0.004, 0.075, 0.118, 0.108, 0.070, 0.004])
        bord = l * np.where(q[:, 0] > 0, 1.0, 0.72) * (1 - 0.16 * np.maximum(0, np.sin((y + 0.55 * np.abs(q[:, 0])) * 44)) ** 6)
        return np.maximum(np.maximum(np.abs(q[:, 0] - 0.012) - bord, np.abs(q[:, 2] - 0.9 * q[:, 0] ** 2) - 0.0085), np.maximum(-0.70 - y, y - 0.27)) * 0.8
    p.piece("barbes", "5fc4c0", barbes, O, 0.0055, 1700, zone=z)
    p.piece("pointe", "2f7f9a", garder(gonfler(barbes, 0.0016), lambda q: q[:, 1] + 0.50 + 0.8 * np.abs(q[:, 0])), O, 0.0055, 600, zone=z)
    p.piece("bague", "f0c86a", tour([(0.46, 0.024), (0.48, 0.032), (0.55, 0.036), (0.58, 0.030)]), O, 0.006, 360, matiere="metal", zone=z)
    bec = lambda k=0.0: lambda q: np.maximum(np.abs(q[:, 0]) - np.interp(q[:, 1], [0.56, 0.66, 0.74, 0.87], [0.026, 0.046, 0.038, 0.004]) - k, np.abs(q[:, 2] + 2.2 * q[:, 0] ** 2) - 0.0105 - k)
    fendu = lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) - 0.003, 0.69 - q[:, 1]), -1.0)
    p.piece("bec", "e8ecf5", garder(ronger(bec(), unir(fendu, boule((0, 0.685, 0), 0.012)), 0.002), lambda q: np.maximum(0.55 - q[:, 1], q[:, 1] - 0.88)), O, 0.0045, 700, matiere="metal", zone=z)
    p.piece("encre", "ffffff", garder(bec(0.0035), lambda q: np.maximum(0.735 - 0.02 * np.sin(q[:, 0] * 70) - q[:, 1], q[:, 1] - 0.885)), O, 0.0045, 320, matiere="poils", zone=z)
    p.ecrire()
    # le pinceau de Garance : un manche d'or où s'enroule un ruban
    p = neuf("pinceau_or")
    p.piece("manche", "ffcf4a", manche(1.05), O, 0.009, 460, matiere="metal", zone=z)
    t = np.linspace(-0.44, 0.26, 40)
    p.piece("ruban", "c8344a", chemin([(0.041 * np.cos(q * 26), q, 0.041 * np.sin(q * 26)) for q in t], [0.0085] * len(t)), O, 0.006, 1300, zone=z)
    p.piece("boule", "35c4b5", boule((0, -0.60, 0), 0.044), O, 0.008, 260, matiere="metal", zone=z)
    p.piece("virole", "fff0c0", tour([(0.33, 0.042), (0.37, 0.050), (0.42, 0.066), (0.52, 0.084), (0.545, 0.080)], plis=9, creux=0.004), O, 0.007, 520, matiere="metal", zone=z)
    p.piece("poils", "ffffff", tour([(0.51, 0.074), (0.57, 0.108), (0.65, 0.124), (0.73, 0.100), (0.81, 0.052), (0.885, 0.008)], plis=5, creux=0.009), O, 0.008, 900, matiere="poils", zone=z)
    p.ecrire()
    # le stylo : une petite machine ronde, une bobine, une buse qui rougeoie
    p = neuf("pinceau_stylo")
    p.piece("corps", "f4f6fb", tour([(-0.52, 0.030), (-0.48, 0.050), (-0.10, 0.058), (0.20, 0.066), (0.44, 0.070), (0.54, 0.058)]), O, 0.009, 900, zone=z)
    p.piece("bout", "4a4f8a", tour([(-0.60, 0.020), (-0.57, 0.040), (-0.48, 0.053), (-0.44, 0.053)]), O, 0.008, 300, zone=z)
    p.piece("prise", "4a4f8a", garder(tour([(0.10, 0.068), (0.20, 0.073), (0.40, 0.077), (0.42, 0.072)]), lambda q: 0.004 - np.abs(((q[:, 1] / 0.050) % 1) - 0.5) * 0.05 + 0.009), O, 0.0065, 900, zone=z)
    p.piece("bouton", "ff6a5a", oeuf((0, 0.02, 0.058), (0.020, 0.038, 0.016)), O, 0.006, 200, zone=z)
    bob = (0.0, -0.20, -0.085)
    p.piece("bobine", "4a4f8a", unir(boudin((-0.045, *bob[1:]), (-0.036, *bob[1:]), 0.066), boudin((0.036, *bob[1:]), (0.045, *bob[1:]), 0.066)), O, 0.007, 600, zone=z)
    p.piece("fil", "ffffff", unir(boudin((-0.030, *bob[1:]), (0.030, *bob[1:]), 0.046), *[anneau((x, *bob[1:]), 0.050, 0.010, rot(0, 0, 90)) for x in (-0.022, 0.0, 0.022)]), O, 0.0065, 800, matiere="poils", zone=z)
    p.piece("anneau", "9ff0ff", anneau((0, 0.545, 0), 0.056, 0.012), O, 0.007, 300, matiere="lampe", trait=0, zone=z)
    p.piece("buse", "cfd6e6", tour([(0.55, 0.050), (0.60, 0.044), (0.70, 0.030), (0.77, 0.014)]), O, 0.006, 420, matiere="metal", zone=z)
    p.piece("goutte", "ffffff", fondre(0.02, boule((0, 0.80, 0), 0.026), boudin((0, 0.76, 0), (0, 0.80, 0), 0.012), oeuf((0, 0.845, 0), (0.012, 0.03, 0.012))), O, 0.0055, 260, matiere="poils", zone=z)
    p.ecrire()


# ------------------------------------------------------------------------------------------------ ce que vend Mimosa (pour les dessins des menus)
def etal():
    O = ["os"]
    neuf = lambda n: Perso("etal_" + n, {"os": (None, (0, 0, 0), (0, 1, 0))}, haut=1)
    z = ((-.8, -.8, -.8), (.8, .8, .8))
    pi = np.pi
    # la planchette et ses pastilles : une de plus
    p = neuf("palette")
    pl = garder(ronger(fondre(0.12, oeuf((-0.10, 0.02, 0), (0.44, 0.36, 0.5)), oeuf((0.18, -0.10, 0), (0.34, 0.28, 0.5))), unir(oeuf((0.30, -0.16, 0), (0.070, 0.058, 1.0)), oeuf((0.56, 0.10, 0), (0.13, 0.12, 1.0))), 0.03), lambda q: np.abs(q[:, 2]) - 0.030)
    p.piece("bois", "e2a868", gonfler(pl, 0.012), O, 0.014, 1800, zone=z)
    for (x, y, c) in ((-0.36, 0.02, "f2b61c"), (-0.22, 0.23, "4c9f3f"), (0.03, 0.27, "2f7fd1"), (-0.30, -0.19, "e2492f")):
        p.piece("pastille", c, fondre(0.02, oeuf((x, y, 0.045), (0.082, 0.074, 0.032)), oeuf((x + 0.03, y - 0.05, 0.043), (0.04, 0.035, 0.022))), O, 0.008, 320, zone=z)
    p.piece("neuve", "ff8a3a", fondre(0.02, oeuf((-0.03, -0.02, 0.055), (0.125, 0.115, 0.048)), oeuf((0.05, -0.10, 0.048), (0.05, 0.045, 0.026))), O, 0.008, 500, zone=z)
    p.piece("plus", "fff3df", unir(boite((-0.03, -0.02, 0.10), (0.060, 0.017, 0.012), 0.008), boite((-0.03, -0.02, 0.10), (0.017, 0.060, 0.012), 0.008)), O, 0.006, 260, zone=z)
    p.ecrire()
    # un grand pot de verre, à moitié plein
    p = neuf("pot")
    p.piece("verre", "dff1f4", fondre(0.02, tour([(-0.44, 0.24), (-0.41, 0.30), (-0.30, 0.325), (0.10, 0.325), (0.22, 0.28), (0.26, 0.25)])), O, 0.014, 1200, zone=z)
    p.piece("peinture", "2f7fd1", garder(tour([(-0.40, 0.29), (-0.30, 0.337), (0.03, 0.337), (0.031, 0.30)]), lambda q: q[:, 1] - 0.0 - 0.018 * np.sin(q[:, 0] * 13)), O, 0.013, 900, zone=z)
    p.piece("couvercle", "f2b61c", unir(tour([(0.26, 0.28), (0.28, 0.295), (0.40, 0.295), (0.43, 0.27)], plis=22, creux=0.008), anneau((0, 0.285, 0), 0.292, 0.018)), O, 0.010, 1200, zone=z)
    p.piece("etiquette", "fff3df", garder(garder(tour([(-0.40, 0.29), (-0.30, 0.345), (0.03, 0.345)]), lambda q: np.maximum(np.abs(q[:, 0]) - 0.17, np.abs(q[:, 1] + 0.17) - 0.10)), lambda q: -q[:, 2]), O, 0.010, 400, zone=z)
    p.piece("goutte", "2f7fd1", fondre(0.02, oeuf((0, -0.185, 0.345), (0.045, 0.045, 0.012)), chemin([(0, -0.17, 0.345), (0, -0.10, 0.345)], [0.030, 0.004])), O, 0.006, 260, zone=z, trait=0.3)
    p.ecrire()
    # l'huile lente : un flacon ventru, un bouchon de liège, une goutte d'or sur l'étiquette
    p = neuf("medium")
    p.piece("verre", "e6f3f0", tour([(-0.46, 0.20), (-0.43, 0.27), (-0.26, 0.315), (-0.04, 0.27), (0.10, 0.13), (0.17, 0.105), (0.30, 0.105), (0.33, 0.13)]), O, 0.013, 1200, zone=z)
    p.piece("huile", "f0a52a", garder(tour([(-0.43, 0.22), (-0.40, 0.277), (-0.26, 0.327), (-0.06, 0.288), (-0.055, 0.24)]), lambda q: q[:, 1] + 0.075 - 0.014 * np.sin(q[:, 0] * 14)), O, 0.012, 900, zone=z)
    p.piece("bouchon", "c98a52", tour([(0.27, 0.085), (0.34, 0.110), (0.46, 0.125), (0.48, 0.105)]), O, 0.010, 500, zone=z)
    p.piece("ficelle", "e2492f", unir(anneau((0, 0.215, 0), 0.112, 0.020), anneau((0, 0.180, 0), 0.114, 0.020)), O, 0.008, 700, zone=z)
    p.piece("etiquette", "fff3df", garder(garder(tour([(-0.42, 0.285), (-0.26, 0.335), (-0.06, 0.295)]), lambda q: np.maximum(np.abs(q[:, 0]) - 0.16, np.abs(q[:, 1] + 0.25) - 0.10)), lambda q: -q[:, 2]), O, 0.010, 400, zone=z)
    p.piece("goutte", "f2b61c", fondre(0.02, oeuf((0, -0.265, 0.337), (0.046, 0.046, 0.012)), chemin([(0, -0.25, 0.337), (0, -0.175, 0.330)], [0.030, 0.004])), O, 0.006, 260, zone=z, trait=0.3)
    p.ecrire()
    # des poils plus longs : une grosse touffe et sa virole
    p = neuf("brosse")
    R = rot(0, 0, -38)
    tourne = lambda f: lambda q: f(q @ R)
    p.piece("manche", "f0ab5a", tourne(boudin((0, -0.62, 0), (0, -0.20, 0), 0.055, 0.065)), O, 0.010, 420, zone=z)
    p.piece("virole", "dfe4f0", tourne(unir(tour([(-0.24, 0.075), (-0.18, 0.11), (-0.02, 0.155), (0.02, 0.150)]), anneau((0, -0.06, 0), 0.145, 0.016))), O, 0.010, 900, matiere="metal", zone=z)
    p.piece("poils", "ffffff", tourne(tour([(-0.02, 0.14), (0.10, 0.235), (0.24, 0.265), (0.38, 0.215), (0.52, 0.11), (0.64, 0.012)], plis=9, creux=0.013)), O, 0.012, 1500, matiere="poils", zone=z)
    p.ecrire()
    # le foulard aimanté : il attire les gouttes
    p = neuf("aimant")
    f = fondre(0.04, anneau((0, 0.12, 0.0), 0.27, 0.105, rot(24, 0, 6), (1.06, 0.95, 1.02)), oeuf((0.02, -0.02, 0.27), (0.10, 0.09, 0.08)))
    p.piece("foulard", "ffc73a", onduler(f, 0.012, 13, 3), O, 0.014, 1700, zone=z)
    for (x, s_) in ((-0.10, -1), (0.13, 1)):
        p.piece("pan", "ffc73a", garder(chemin([(0.02, -0.04, 0.29), (x, -0.24, 0.34), (x + 0.06 * s_, -0.50, 0.33)], [0.045, 0.105, 0.13]), lambda q: np.abs(q[:, 2] - 0.32 - 0.03 * np.sin(q[:, 0] * 18)) - 0.028), O, 0.011, 600, zone=z)
        p.piece("bout", "e2492f", garder(chemin([(0.02, -0.04, 0.29), (x, -0.24, 0.34), (x + 0.06 * s_, -0.50, 0.33)], [0.050, 0.110, 0.135]), lambda q: np.maximum(np.abs(q[:, 2] - 0.32 - 0.03 * np.sin(q[:, 0] * 18)) - 0.034, q[:, 1] + 0.47)), O, 0.010, 400, zone=z)
    for (x, y, c) in ((-0.50, 0.36, "2f7fd1"), (0.50, 0.42, "e2492f"), (0.47, -0.10, "4c9f3f")):
        p.piece("goutte", c, fondre(0.02, boule((x, y, 0.15), 0.072), chemin([(x, y + 0.03, 0.15), (x, y + 0.15, 0.15)], [0.052, 0.006])), O, 0.008, 420, zone=z)
    p.ecrire()
    # le grelot
    p = neuf("grelot")
    bo = ronger(boule((0, -0.08, 0), 0.34), unir(boite((0, -0.30, 0), (0.030, 0.22, 0.6), 0.02), boite((0, -0.30, 0), (0.6, 0.22, 0.030), 0.02), boule((0, -0.16, 0.34), 0.062), boule((0, -0.16, -0.34), 0.062)), 0.015)
    p.piece("grelot", "f2b61c", bo, O, 0.012, 2200, matiere="metal", zone=z)
    p.piece("ceinture", "ffdf7a", anneau((0, -0.06, 0), 0.342, 0.028), O, 0.010, 900, matiere="metal", zone=z)
    p.piece("bille", "8a4a2a", boule((0.02, -0.20, 0.02), 0.13), O, 0.012, 300, zone=z)
    p.piece("anneau", "ffdf7a", anneau((0, 0.34, 0), 0.085, 0.028, rot(90, 0, 0)), O, 0.009, 500, matiere="metal", zone=z)
    p.piece("ruban", "e2492f", fondre(0.02, symetrique(oeuf((0.17, 0.33, 0.03), (0.15, 0.085, 0.04), rot(0, 0, 20))), boule((0, 0.31, 0.06), 0.06)), O, 0.010, 700, zone=z)
    p.ecrire()
    # le béret, la blouse, le chapeau de papier
    p = neuf("beret")
    b = fondre(0.09, oeuf((0, 0.06, 0), (0.56, 0.15, 0.52), rot(12, 0, 9)), oeuf((-0.16, 0.13, -0.04), (0.36, 0.17, 0.35), rot(12, 0, 9)))
    p.piece("beret", "ffffff", onduler(b, 0.010, 8, 2), O, 0.016, 1800, zone=z, matiere="teinte")
    p.piece("bord", "c9c4d0", anneau((0.03, -0.075, 0.02), 0.39, 0.045, rot(12, 0, 9)), O, 0.012, 900, zone=z, matiere="teinte")
    p.piece("pompon", "ffd34d", onduler(boule((-0.12, 0.31, -0.02), 0.092), 0.012, 42, 5), O, 0.010, 520, zone=z)
    p.ecrire()
    p = neuf("blouse")
    k = 2.05
    bl = tour([((y - 0.45) * k, r * k) for (y, r) in ((0.245, 0.215), (0.265, 0.226), (0.30, 0.220), (0.40, 0.186), (0.50, 0.160), (0.59, 0.138), (0.645, 0.098), (0.66, 0.07))], plis=7, creux=0.020, zplat=0.94)
    p.piece("blouse", "ffffff", bl, O, 0.016, 1900, zone=z, matiere="teinte")
    p.piece("ourlet", "c9c4d0", garder(gonfler(bl, 0.012), lambda q: np.abs(q[:, 1] + 0.375) - 0.035), O, 0.014, 900, zone=z, matiere="teinte")
    p.piece("poche", "c9c4d0", garder(gonfler(bl, 0.026), lambda q: np.maximum(np.maximum(np.hypot(q[:, 0], np.minimum(q[:, 1] + 0.17, 0)) - 0.165, q[:, 1] + 0.07), -q[:, 2])), O, 0.012, 600, zone=z, matiere="teinte")
    for s_ in (1, -1):
        p.piece("manche", "ffffff", boudin((s_ * 0.22, 0.27, 0), (s_ * 0.44, 0.02, 0), 0.115, 0.125), O, 0.014, 600, zone=z, matiere="teinte")
        p.piece("revers", "fff3df", anneau((s_ * 0.452, 0.005, 0), 0.095, 0.045, rot(0, 0, s_ * 42)), O, 0.012, 500, zone=z)
    for (x, y, r, c) in ((0.24, 0.05, 0.065, "ffcb3d"), (-0.25, -0.24, 0.075, "f2553d")):
        p.piece("tache", c, garder(garder(gonfler(bl, 0.008), lambda q, x=x, y=y, r=r: np.hypot(q[:, 0] - x, q[:, 1] - y) - r), lambda q: -q[:, 2]), O, 0.009, 260, zone=z, trait=0)
    p.ecrire()
    p = neuf("chapeau")
    c = lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) * 0.70 + q[:, 1] * 0.72 - 0.30, np.abs(q[:, 2]) - 0.16 * np.clip((0.42 - q[:, 1]) / 0.6, 0.02, 1.2)), -0.18 - q[:, 1])
    p.piece("papier", "f8f1df", c, O, 0.012, 1200, zone=z)
    r = lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) * 0.55 + np.abs(q[:, 1] + 0.16) * 0.35 - 0.36, np.abs(q[:, 1] + 0.16 - 0.06 * np.abs(q[:, 0])) - 0.105), np.abs(q[:, 2]) - 0.21 * np.clip(1 - (np.abs(q[:, 0]) / 0.75) ** 2, 0.02, 1))
    p.piece("rebord", "ece2c8", r, O, 0.011, 1000, zone=z)
    p.ecrire()
    # une perle dans sa coquille, et un coeur (un point de vie)
    p = neuf("perle")
    p.piece("perle", "f4effa", boule((0, 0, 0), 0.42), O, 0.016, 900, matiere="metal", zone=z)
    p.ecrire()


# ------------------------------------------------------------------------------------------------ la plume perdue : on l'attrape en l'air, elle donne un saut de plus
def plume_perdue():
    p = Perso("plume_perdue", {"os": (None, (0, 0, 0), (0, 1, 0))}, haut=1)
    z = ((-.6, -.8, -.5), (.6, .8, .5))
    axe = lambda y: 0.10 * (y + 0.1) ** 2 * 2.2 - 0.03                       # la tige est un peu courbe
    creux_ = lambda q: 0.10 * np.sin(q[:, 1] * 2.2) + 0.42 * np.abs(q[:, 0] - axe(q[:, 1]))      # une feuille pliée en deux, dans le sens de la longueur

    def barbes(q, k=0.0):
        x, y = q[:, 0] - axe(q[:, 1]), q[:, 1]
        l = np.interp(y, [-0.36, -0.26, -0.05, 0.22, 0.44, 0.58, 0.66], [0.02, 0.13, 0.225, 0.215, 0.145, 0.065, 0.004])
        fente = np.maximum(0, np.sin((y - 0.75 * np.abs(x)) * 21 + np.where(x > 0, 0.0, 1.4))) ** 10
        return np.maximum(np.maximum(np.abs(x) - l * np.where(x > 0, 1.0, 0.86) * (1 - 0.30 * fente) - k, np.abs(q[:, 2] - creux_(q)) * 0.86 - 0.014 - k), np.maximum(-0.36 - y, y - 0.66)) * 0.75
    p.piece("papier", "fffaf0", barbes, ["os"], 0.010, 2200, zone=z)
    ligne = lambda q: np.abs(((q[:, 1] - 0.75 * np.abs(q[:, 0] - axe(q[:, 1]))) * 9) % 1 - 0.5) / 9 - 0.0045
    p.piece("plis", "cfc6b4", garder(lambda q: barbes(q, 0.0022), ligne), ["os"], 0.008, 1500, zone=z, trait=0)
    p.piece("tige", "b9ab92", chemin([(axe(y), y, 0.10 * np.sin(y * 2.2) - 0.004) for y in np.linspace(-0.66, 0.56, 15)], list(np.linspace(0.021, 0.005, 15))), ["os"], 0.007, 700, zone=z)
    p.ecrire()


def lit():
    """Le lit d'Ocre, dehors : une paillasse rayée, un oreiller creusé par sa tête, et la couverture que Garance a cousue avec ses chiffons (sur lui, puis en tas quand il s'est levé)."""
    O, SEUL = ["os"], {"os": (None, (0, 0, 0), (0, 1, 0))}
    z = ((-1.0, -.1, -1.4), (1.0, 1.0, 1.4))
    # le dessus d'Ocre endormi, tous les 10 cm (x de -0.5 à 0.4, z de 0 à 0.8), mesuré dans le jeu : essais.gd, capture « rv_mesure »
    N = 0.0
    corps = np.array([[N, N, .58, .67, .67, .66, .60, .56, N, N], [N, N, .37, .51, .55, .55, .50, .38, N, N], [N, .36, .41, .43, .48, .48, .46, .41, .33, N],
                      [N, .49, .52, .46, .51, .51, .48, .40, .38, N], [N, .48, .49, .51, .53, .53, .51, .42, .42, N], [N, N, .34, .40, .53, .52, .50, .42, .42, N],
                      [N, N, .39, .46, .46, .49, .49, .39, N, N], [N, N, .39, .48, .47, .50, .50, .43, N, N], [N, N, .3, .45, .44, .40, .3, N, N, N]])
    gx, gz = np.arange(-0.85, 0.86, 0.05), np.arange(-0.10, 1.36, 0.05)
    H = np.full((len(gz), len(gx)), 0.150)
    for i, cz in enumerate(np.arange(9) * 0.1 + 0.05):
        for j, cx in enumerate(np.arange(10) * 0.1 - 0.45):
            if corps[i, j]:
                d = np.maximum(np.abs(gx[None, :] - cx), np.abs(gz[:, None] - cz))
                H = np.maximum(H, np.where(d < 0.085, corps[i, j] + 0.055, corps[i, j] + 0.055 - 0.95 * (d - 0.085)))      # le tissu redescend en pente autour de lui
    for _ in range(2):
        q = np.pad(H, 1, mode="edge")
        H = np.maximum(H, (q[1:-1, 1:-1] * 2 + q[:-2, 1:-1] + q[2:, 1:-1] + q[1:-1, :-2] + q[1:-1, 2:]) / 6)
    coins = lambda x, zz: np.hypot(np.maximum(np.abs(x) - 0.42, 0), np.maximum(np.abs(zz - 0.05) - 0.80, 0)) - 0.20      # le contour de la paillasse : des coins ronds
    X, Z = np.meshgrid(gx, gz)
    H = np.where(coins(X, Z) > -0.02, np.maximum(0.045, np.minimum(H, 0.15) - 0.9 * (coins(X, Z) + 0.02)), H)            # et il retombe jusqu'au sol
    pente = np.sqrt(1 + np.gradient(H, 0.05, axis=0) ** 2 + np.gradient(H, 0.05, axis=1) ** 2)                           # (l'épaisseur se compte en travers du tissu, pas à la verticale)
    def dessus(q, H=H):
        a, b = np.clip((q[:, 0] - gx[0]) / 0.05, 0, len(gx) - 1.001), np.clip((q[:, 2] - gz[0]) / 0.05, 0, len(gz) - 1.001)
        i, j = a.astype(int), b.astype(int)
        u, v = a - i, b - j
        return (H[j, i] * (1 - u) + H[j, i + 1] * u) * (1 - v) + (H[j + 1, i] * (1 - u) + H[j + 1, i + 1] * u) * v
    # la paillasse
    p = Perso("paillasse", SEUL, haut=0.5)
    mat = onduler(boite((0, 0.055, 0.05), (0.62, 0.080, 1.0), 0.078), 0.006, 6, 4)
    mat = garder(mat, lambda q: coins(q[:, 0], q[:, 2]))
    p.piece("toile", "f3e8d2", mat, O, 0.018, 1500, zone=z)
    p.piece("rayures", "6fa3d6", garder(gonfler(mat, 0.0035), lambda q: np.abs((q[:, 0] / 0.155 + 0.5) % 1 - 0.5) * 0.155 - 0.024), O, 0.012, 2200, zone=z, trait=0)
    tete = oeuf((0.0, 0.42, -0.36), (0.375, 0.345, 0.40))
    creux = lambda q: -fondre(0.05, lambda s: -oreiller_(s), tete)(q)
    oreiller_ = oeuf((0.0, 0.175, -0.50), (0.56, 0.150, 0.40))
    ore = onduler(creux, 0.005, 9, 2)
    p.piece("oreiller", "fffaf0", ore, O, 0.016, 1500, zone=z)
    p.piece("lisere", "e8a13c", garder(gonfler(ore, 0.006), lambda q: np.abs(q[:, 1] - 0.172) - 0.011), O, 0.010, 700, zone=z, trait=0)
    p.ecrire()
    # la couverture : des carrés de chiffons, un point de couture entre eux
    TONS = ["ffd23f", "d9553a", "4f9d78", "f2a3b8", "3f74b8"]
    def carres(p, tissu, repere, pas, cote=0.25, bord=0.013):
        def case(q):
            a = repere(q) / cote
            return a, ((np.floor(a[:, 0]) * 2 + np.floor(a[:, 1]) * 3) % 5)
        for k, c in enumerate(TONS):
            def g(q, k=k):
                a, n = case(q)
                m = cote * (np.max(np.abs(a - np.floor(a) - 0.5), axis=1) - 0.5) + bord
                return np.maximum(gonfler(tissu, 0.011)(q), np.where(n == k, m, 0.05))
            p.piece("carre%d" % k, c, g, O, pas, 950, zone=z, trait=0)
    bout = lambda q: np.hypot(np.maximum(np.abs(q[:, 0]) - 0.52, 0), np.maximum(np.abs(q[:, 2] - 0.63) - 0.38, 0)) - 0.20
    drap = lambda q: np.maximum((np.abs(q[:, 1] - dessus(q) - 0.010 * np.sin(q[:, 0] * 11 + 3 * np.sin(q[:, 2] * 5))) / dessus(q, pente) - 0.021) * 0.9, bout(q) * 0.9)
    p = Perso("couverture", SEUL, haut=0.6)
    p.piece("tissu", "fff1d6", drap, O, 0.016, 2600, zone=z)
    carres(p, drap, lambda q: q[:, [0, 2]] + (0.125, 0.0), 0.012)
    xs = np.linspace(-0.60, 0.60, 15)
    y = dessus(np.stack([xs, xs * 0, xs * 0 + 0.075], 1))
    p.piece("repli", "fff1d6", chemin([(x, h + 0.030, 0.075 + 0.012 * np.sin(7 * x)) for x, h in zip(xs, y)], [0.040] * 15), O, 0.012, 800, zone=z)      # le haut, replié
    p.ecrire()
    p = Perso("couverture_tas", SEUL, haut=0.4)
    plis = lambda q: 0.030 * np.sin(q[:, 0] * 13 + 4 * np.sin(q[:, 2] * 6)) + 0.022 * np.sin(q[:, 2] * 17 + q[:, 0] * 5)
    corps_ = fondre(0.08, oeuf((-0.10, 0.17, 0.80), (0.50, 0.17, 0.30)), oeuf((0.28, 0.20, 0.72), (0.30, 0.16, 0.26)), oeuf((-0.38, 0.08, 1.02), (0.30, 0.07, 0.20)), oeuf((0.40, 0.09, 0.98), (0.24, 0.08, 0.20)))
    tas = lambda q: (corps_(q) + plis(q)) * 0.7
    p.piece("tissu", "fff1d6", tas, O, 0.016, 2200, zone=z)
    carres(p, tas, lambda q: np.stack([q[:, 0] + 0.35 * q[:, 1] + 0.05 * np.sin(q[:, 2] * 8), q[:, 2] - 0.5 * q[:, 1] + 0.05 * np.sin(q[:, 0] * 7)], 1), 0.012, 0.22)
    p.ecrire()


# ------------------------------------------------------------------------------------------------ Fusain, le rival
def fusain():
    """Un grand dessin au charbon : les os d'Ocre, une mèche en fumée, un long manteau effiloché, une écharpe en volutes. Tout en gris."""
    os_ = squelette(1.5, 0.585, 0.465, 0.35, 0.30, 0.185, 0.09, 0.33, 0.44, 0.70, 1.28, 0.140, 0.088)
    os_["foulard0"] = ("torse", (0.05, 0.665, -0.13), (0.06, 0.60, -0.22))
    os_["foulard1"] = ("foulard0", (0.06, 0.60, -0.22), (0.07, 0.54, -0.32))
    os_["foulard2"] = ("foulard1", (0.07, 0.54, -0.32), (0.08, 0.48, -0.43))
    os_["meche"] = ("tete", (0.03, 1.27, 0.20), (0.05, 1.17, 0.33))
    os_["dos"] = ("torse", (0, 0.50, -0.25), (0, 0.50, -0.25))
    os_["mainG"] = ("avbrasG", (0.170, 0.335, 0.0), (0.170, 0.27, 0.0))
    os_["mainD"] = ("avbrasD", (-0.170, 0.335, 0.0), (-0.170, 0.27, 0.0))
    for (c, m) in (("G", 1), ("D", -1)):
        os_["pied" + c] = ("tibia" + c, (m * 0.09, 0.075, -0.01), (m * 0.10, 0.04, 0.15))
    os_["beret"] = ("tete", (0, 1.22, -0.03), (-0.03, 1.42, -0.06))
    os_["nuque"] = ("tete", (0, 0.92, -0.26), (0, 0.76, -0.34))
    p = Perso("fusain", os_, haut=1.5)
    PAPIER, NOIR, GRIS, CLAIR = "f3f0ea", "33313d", "6d6a7c", "c9c5d4"
    crane = fondre(0.12, oeuf((0, 1.005, 0), (0.305, 0.275, 0.290)), symetrique(oeuf((0.115, 0.895, 0.075), (0.155, 0.122, 0.162))))
    peau = fondre(0.02, crane, boule((0, 0.905, 0.281), 0.019), symetrique(oeuf((0.312, 0.925, 0.000), (0.036, 0.066, 0.050), rot(0, 20, -12))))
    p.piece("peau", PAPIER, peau, ["tete", "torse"], 0.0095, 2600, 0.02)
    frimousse(p, "visage", PAPIER, crane, (0, 0.945), 0.50, 0.40)
    # les cheveux : lisses derrière, une grande vague de fumée devant
    m = [ronger(oeuf((0, 1.035, -0.030), (0.335, 0.300, 0.320)), unir(oeuf((0, 0.90, 0.33), (0.315, 0.262, 0.32)), symetrique(oeuf((0.335, 0.885, 0.085), (0.150, 0.150, 0.165)))))]
    for (a, b, c, r) in (((0.25, 1.17, 0.10), (0.315, 1.06, 0.125), (0.300, 0.955, 0.150), 0.062),
                         ((-0.25, 1.17, 0.10), (-0.310, 1.06, 0.120), (-0.290, 0.985, 0.140), 0.056),
                         ((-0.22, 0.95, -0.20), (-0.27, 0.80, -0.24), (-0.36, 0.72, -0.29), 0.086),
                         ((0.22, 0.95, -0.20), (0.27, 0.80, -0.24), (0.30, 0.68, -0.33), 0.086),
                         ((0.0, 0.92, -0.28), (0.0, 0.76, -0.33), (-0.05, 0.62, -0.42), 0.100)):
        m.append(chemin([a, b, c], [r, r * 0.80, r * 0.14]))
    p.piece("cheveux", NOIR, fondre(0.030, *m), ["tete", "nuque"], 0.0105, 2800, 0.05, matiere="cheveux")
    # la vague : elle part du front, monte, et s'enroule comme une volute
    v = fondre(0.028, chemin([(-0.17, 1.20, 0.19), (0.00, 1.33, 0.22), (0.15, 1.43, 0.10), (0.25, 1.49, -0.08), (0.36, 1.46, -0.20)], [0.080, 0.112, 0.104, 0.070, 0.010]),
               chemin([(-0.18, 1.22, 0.10), (-0.05, 1.37, 0.08), (0.06, 1.49, -0.05), (0.10, 1.57, -0.20), (0.18, 1.59, -0.30)], [0.080, 0.098, 0.082, 0.050, 0.008]),
               chemin([(-0.20, 1.18, 0.00), (-0.14, 1.34, -0.08), (-0.10, 1.43, -0.22), (-0.06, 1.44, -0.34)], [0.078, 0.082, 0.056, 0.008]))
    p.piece("vague", NOIR, v, ["beret"], 0.0105, 1900, matiere="cheveux")
    # une mèche qui retombe devant l'oeil
    p.piece("meche", "4d4a5a", chemin([(0.05, 1.255, 0.225), (0.145, 1.185, 0.315), (0.200, 1.080, 0.315), (0.190, 1.005, 0.330)], [0.050, 0.052, 0.036, 0.008]), ["tete", "meche"], 0.007, 460, 0.05)
    # un bout de fusain derrière l'oreille, dans son papier
    p.piece("bout", "24222b", boudin((-0.352, 1.075, 0.200), (-0.340, 1.020, -0.080), 0.021), ["tete"], 0.007, 220)
    p.piece("papier", CLAIR, boudin((-0.350, 1.062, 0.135), (-0.343, 1.036, 0.000), 0.027), ["tete"], 0.007, 200)
    # le long manteau : une cloche étroite, un bas effiloché
    bl = tour([(0.150, 0.236), (0.170, 0.243), (0.26, 0.222), (0.38, 0.184), (0.50, 0.156), (0.59, 0.136), (0.645, 0.100), (0.66, 0.07)], plis=9, creux=0.014, zplat=0.94)
    dents = lambda q: (0.176 + 0.030 * np.abs(((np.arctan2(q[:, 0], q[:, 2]) * 11 / np.pi) % 2) - 1)) - q[:, 1]
    fente = lambda q: np.maximum(np.abs(q[:, 0]) - 0.016 - 0.30 * np.maximum(0.34 - q[:, 1], 0), np.maximum(q[:, 1] - 0.34, -q[:, 2]))      # ouvert devant
    p.piece("manteau", GRIS, garder(ronger(bl, fente), dents), ["bassin", "torse", "cuisseG", "cuisseD"], 0.0095, 2600, 0.05)
    p.piece("gilet", "eae6ee", garder(gonfler(bl, 0.006), lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) - 0.018 - 0.16 * np.maximum(q[:, 1] - 0.36, 0), 0.35 - q[:, 1]), -q[:, 2])), ["torse", "bassin"], 0.0075, 520, 0.05)
    for y in (0.41, 0.48, 0.55):
        p.piece("bouton", NOIR, oeuf((0.0, y, 0.192 - (y - 0.41) * 0.24), (0.013, 0.013, 0.010)), ["torse"], 0.005, 80, 0.05, trait=0)
    for (c, s) in (("G", 1), ("D", -1)):
        f = fondre(0.03, boudin((s * 0.122, 0.59, 0), (s * 0.156, 0.47, 0.0), 0.056, 0.055), boudin((s * 0.156, 0.47, 0), (s * 0.166, 0.415, 0.0), 0.055, 0.060))
        p.piece("manche", GRIS, f, ["torse", "bras" + c, "avbras" + c], 0.009, 620, 0.03)
        p.piece("revers", NOIR, anneau((s * 0.167, 0.402, 0.0), 0.046, 0.021, None, (1, 1.05, 1)), ["avbras" + c, "bras" + c], 0.007, 420, 0.02)
        f = fondre(0.03, boudin((s * 0.166, 0.43, 0), (s * 0.170, 0.345, 0.0), 0.036, 0.034), mitaine(s, 0.170, 0.305, 0.060))
        p.piece("main", "4d4a5a", f, ["avbras" + c, "main" + c], 0.007, 900, 0.03)                                                     # (il a toujours du charbon plein les doigts)
        p.piece("jambe", NOIR, boudin((s * 0.085, 0.31, 0), (s * 0.088, 0.13, 0), 0.066, 0.056), ["bassin", "cuisse" + c, "tibia" + c], 0.009, 420, 0.04)
        bo = fondre(0.045, boudin((s * 0.090, 0.150, -0.008), (s * 0.092, 0.08, -0.005), 0.066, 0.070), chemin([(s * 0.095, 0.070, -0.02), (s * 0.102, 0.066, 0.09), (s * 0.106, 0.092, 0.205)], [0.074, 0.070, 0.022]))
        bo = garder(bo, lambda q: 0.014 - q[:, 1])
        p.piece("botte", "24222b", bo, ["tibia" + c, "pied" + c], 0.009, 1000, 0.03)
        p.piece("rebord", CLAIR, anneau((s * 0.090, 0.168, -0.008), 0.058, 0.019), ["tibia" + c], 0.008, 420)
    # l'écharpe : un gros tour de cou, et deux pans qui s'effacent
    f = fondre(0.03, anneau((0, 0.668, 0.0), 0.118, 0.060, rot(8, 0, -3), (1.06, 0.95, 1.02)), anneau((0, 0.715, 0.004), 0.112, 0.046, rot(-4, 0, 6)))
    p.piece("foulard", CLAIR, onduler(f, 0.006, 26, 3), ["torse"], 0.009, 1300)
    p.piece("noeud", CLAIR, oeuf((0.05, 0.665, -0.155), (0.046, 0.040, 0.042)), ["foulard0"], 0.008, 260)
    f = unir(chemin([(0.05, 0.665, -0.15), (0.06, 0.60, -0.23), (0.07, 0.54, -0.32), (0.09, 0.46, -0.45), (0.15, 0.42, -0.56)], [0.026, 0.048, 0.060, 0.040, 0.006]),
             chemin([(0.04, 0.665, -0.15), (-0.02, 0.585, -0.22), (-0.06, 0.50, -0.29), (-0.05, 0.40, -0.37)], [0.024, 0.044, 0.044, 0.006]))
    u = V(0, 0.83, -0.56)
    p.piece("pan", CLAIR, garder(f, lambda q: np.abs((q - V(0.05, 0.665, -0.15)) @ u) - 0.012), ["foulard0", "foulard1", "foulard2"], 0.008, 760, 0.03)
    p.ecrire()
    # son bâton : un fusain plus grand que lui, une bande de papier au milieu
    p = Perso("fusain_baton", {"os": (None, (0, 0, 0), (0, 1, 0))})
    z = ((-.3, -.8, -.3), (.3, 1.2, .3))
    p.piece("baton", "2a2832", onduler(chemin([(0, -0.62, 0), (0.008, -0.20, 0), (0, 0.30, 0.006), (0, 0.74, 0), (0.012, 0.86, 0)], [0.040, 0.047, 0.052, 0.050, 0.026]), 0.004, 26, 4), ["os"], 0.010, 700, zone=z)
    p.piece("bande", PAPIER, onduler(boudin((0, -0.20, 0), (0, 0.22, 0), 0.060, 0.062), 0.003, 40, 2), ["os"], 0.009, 420, zone=z)
    p.piece("ficelle", GRIS, unir(anneau((0, -0.14, 0), 0.062, 0.010), anneau((0, 0.16, 0), 0.064, 0.010)), ["os"], 0.007, 300, zone=z)
    p.ecrire()


# ------------------------------------------------------------------------------------------------ Garance
def garance():
    """Une grande dame toute ronde, avec d'immenses lunettes et un chignon plein de pinceaux."""
    os_ = squelette(1.75, 0.93, 0.76, 0.62, 0.55, 0.32, 0.10, 0.60, 0.72, 1.05, 1.62, 0.150, 0.085)
    os_["mainD"] = ("avbrasD", (-0.180, 0.58, 0.0), (-0.180, 0.53, 0.0))
    p = Perso("garance", os_, haut=1.8)
    crane = fondre(0.10, oeuf((0, 1.315, 0), (0.270, 0.250, 0.255)), symetrique(oeuf((0.10, 1.215, 0.06), (0.145, 0.11, 0.145))))
    peau = fondre(0.02, crane, boule((0, 1.245, 0.246), 0.022))
    peau = fondre(0.02, peau, symetrique(oeuf((0.272, 1.26, -0.01), (0.034, 0.052, 0.042))))
    p.piece("peau", "f3bd97", peau, ["tete", "torse"], 0.009, 2300, 0.025)
    frimousse(p, "visage", "f3bd97", crane, (0, 1.265), 0.43, 0.36)
    m = [ronger(oeuf((0, 1.345, -0.028), (0.298, 0.278, 0.285)), oeuf((0, 1.21, 0.285), (0.268, 0.225, 0.262))), oeuf((0.02, 1.665, -0.09), (0.175, 0.150, 0.165)), oeuf((0.13, 1.735, -0.07), (0.075, 0.07, 0.07)), oeuf((-0.10, 1.74, -0.10), (0.07, 0.065, 0.07))]
    for (a, b, c, r) in (((0, 1.55, 0.13), (-0.14, 1.485, 0.225), (-0.235, 1.33, 0.19), 0.068), ((0, 1.55, 0.13), (0.14, 1.485, 0.225), (0.235, 1.33, 0.19), 0.068),
                         ((-0.245, 1.36, 0.09), (-0.285, 1.20, 0.10), (-0.25, 1.08, 0.12), 0.046), ((0.245, 1.36, 0.09), (0.285, 1.20, 0.10), (0.25, 1.10, 0.12), 0.044)):
        m.append(chemin([a, b, c], [r, r * 0.82, r * 0.22]))
    p.piece("cheveux", "d5364d", fondre(0.028, *m), ["tete"], 0.0100, 2800, matiere="cheveux")
    p.piece("meche", "fff3df", chemin([(0.075, 1.560, 0.150), (0.175, 1.475, 0.232), (0.250, 1.335, 0.195)], [0.026, 0.034, 0.012]), ["tete"], 0.007, 320)
    for (a, b, co) in (((-0.21, 1.78, -0.03), (0.22, 1.59, -0.15), "ffcb3d"), ((0.24, 1.80, 0.0), (-0.16, 1.57, -0.16), "3f93e0")):
        a, b = V(*a), V(*b)
        p.piece("pinceau", "f0ab5a", boudin(b, a, 0.012, 0.016), ["tete"], 0.007, 160)
        p.piece("pointe", co, oeuf(a + (a - b) * 0.10, (0.030, 0.052, 0.030), rot(0, 0, 62 if a[0] < 0 else -62)), ["tete"], 0.007, 160)
    lun = symetrique(anneau((0.098, 1.268, 0.262), 0.074, 0.010, rot(90, 0, 0) @ rot(0, 0, -16)))
    p.piece("lunettes", "4a3a78", unir(lun, chemin([(-0.028, 1.275, 0.276), (0, 1.283, 0.28), (0.028, 1.275, 0.276)], [0.009] * 3)), ["tete"], 0.006, 1000, trait=0)
    # la grande robe en cloche, le tablier plein de taches, le châle
    ro = tour([(0.055, 0.300), (0.09, 0.312), (0.30, 0.262), (0.52, 0.202), (0.72, 0.168), (0.88, 0.158), (0.96, 0.120), (1.00, 0.08)], plis=9, creux=0.016, zplat=0.90)
    C = ["bassin", "torse", "cuisseG", "cuisseD", "tibiaG", "tibiaD"]
    p.piece("robe", "7a68c8", ro, C, 0.012, 2600, 0.08)
    ta = garder(gonfler(ro, 0.012), lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) - (0.115 + 0.13 * np.clip(0.75 - q[:, 1], 0, 1)), 0.165 - q[:, 1]), np.maximum(q[:, 1] - 0.83, -q[:, 2])))
    p.piece("tablier", "fff3df", ta, C, 0.009, 1500, 0.08)
    for (x, y, r, co) in ((-0.10, 0.46, 0.040, "ffcb3d"), (0.09, 0.36, 0.050, "f2553d"), (0.03, 0.58, 0.028, "35c4b5"), (-0.05, 0.27, 0.036, "3f93e0"), (0.13, 0.53, 0.024, "7cc94a")):
        p.piece("tache", co, garder(garder(gonfler(ro, 0.016), lambda q, x=x, y=y, r=r: np.hypot(q[:, 0] - x, (q[:, 1] - y) * 0.85) - r), lambda q: -q[:, 2]), C, 0.007, 240, 0.08, trait=0)
    f = fondre(0.03, anneau((0, 0.965, 0.0), 0.150, 0.066, rot(12, 0, 0), (1.10, 1.0, 1.02)))
    p.piece("chale", "ff9d6b", onduler(f, 0.007, 22, 4), ["torse"], 0.010, 1300)
    for (c, s) in (("G", 1), ("D", -1)):
        f = fondre(0.03, boudin((s * 0.135, 0.93, 0), (s * 0.168, 0.76, 0), 0.060, 0.062), boudin((s * 0.168, 0.76, 0), (s * 0.176, 0.655, 0.0), 0.062, 0.076))
        p.piece("manche", "7a68c8", f, ["torse", "bras" + c, "avbras" + c], 0.010, 700, 0.03)
        p.piece("main", "f3bd97", fondre(0.03, boudin((s * 0.176, 0.67, 0), (s * 0.18, 0.60, 0.0), 0.036, 0.034), mitaine(s, 0.180, 0.560, 0.060)), ["avbras" + c], 0.008, 800)
        f = fondre(0.04, oeuf((s * 0.10, 0.062, 0.075), (0.082, 0.066, 0.135)), boudin((s * 0.09, 0.22, 0), (s * 0.094, 0.08, 0), 0.055))
        p.piece("bottine", "8a5530", garder(f, lambda q: 0.004 - q[:, 1]), ["tibia" + c], 0.009, 500)
    p.ecrire()


def petite():
    """Garance à six ans : deux couettes, des lunettes trop grandes, une chemise de nuit."""
    os_ = squelette(1.3, 0.50, 0.40, 0.30, 0.25, 0.15, 0.07, 0.28, 0.38, 0.60, 1.15, 0.120, 0.075)
    os_["mainD"] = ("avbrasD", (-0.145, 0.27, 0.0), (-0.145, 0.22, 0.0))
    os_["couetteG"] = ("tete", (0.27, 1.03, -0.05), (0.40, 0.86, -0.06))
    os_["couetteD"] = ("tete", (-0.27, 1.03, -0.05), (-0.40, 0.86, -0.06))
    p = Perso("petite", os_, haut=1.25)
    crane = fondre(0.12, oeuf((0, 0.875, 0), (0.290, 0.258, 0.272)), symetrique(oeuf((0.115, 0.775, 0.07), (0.155, 0.118, 0.155))))
    p.piece("peau", "f3bd97", fondre(0.02, crane, boule((0, 0.785, 0.263), 0.019)), ["tete", "torse"], 0.009, 2200, 0.025)
    frimousse(p, "visage", "f3bd97", crane, (0, 0.82), 0.47, 0.37)
    m = [ronger(oeuf((0, 0.90, -0.028), (0.318, 0.288, 0.302)), oeuf((0, 0.765, 0.305), (0.290, 0.225, 0.275)))]
    for (a, b, c, r) in (((0, 1.11, 0.13), (-0.15, 1.05, 0.235), (-0.25, 0.92, 0.205), 0.066), ((0, 1.11, 0.13), (0.03, 1.06, 0.265), (-0.03, 0.965, 0.292), 0.060), ((0, 1.11, 0.13), (0.16, 1.04, 0.23), (0.25, 0.92, 0.20), 0.066)):
        m.append(chemin([a, b, c], [r, r * 0.82, r * 0.22]))
    p.piece("cheveux", "d5364d", fondre(0.028, *m), ["tete"], 0.0100, 2400, matiere="cheveux")
    for (c, s) in (("G", 1), ("D", -1)):
        p.piece("couette", "d5364d", fondre(0.03, oeuf((s * 0.36, 0.955, -0.05), (0.082, 0.105, 0.088)), chemin([(s * 0.37, 0.92, -0.05), (s * 0.42, 0.82, -0.05), (s * 0.485, 0.78, -0.03)], [0.075, 0.055, 0.014])), ["couette" + c], 0.009, 620, matiere="cheveux")
        p.piece("ruban", "ffcb3d", oeuf((s * 0.300, 1.005, -0.045), (0.040, 0.052, 0.052)), ["couette" + c], 0.008, 240)
        f = fondre(0.03, boudin((s * 0.11, 0.50, 0), (s * 0.138, 0.36, 0), 0.052, 0.062))
        p.piece("manche", "bfe3f5", f, ["torse", "bras" + c, "avbras" + c], 0.009, 520, 0.03)
        p.piece("main", "f3bd97", mitaine(s, 0.145, 0.27, 0.052), ["avbras" + c], 0.007, 600)
        p.piece("pied", "f3bd97", garder(fondre(0.03, oeuf((s * 0.082, 0.045, 0.035), (0.062, 0.048, 0.092)), boudin((s * 0.078, 0.20, 0), (s * 0.08, 0.06, 0), 0.045)), lambda q: 0.004 - q[:, 1]), ["tibia" + c], 0.008, 420)
    lun = symetrique(anneau((0.108, 0.822, 0.272), 0.082, 0.010, rot(90, 0, 0) @ rot(0, 0, -16)))
    p.piece("lunettes", "4a3a78", unir(lun, chemin([(-0.03, 0.83, 0.29), (0, 0.838, 0.293), (0.03, 0.83, 0.29)], [0.009] * 3)), ["tete"], 0.006, 1000, trait=0)
    ro = tour([(0.10, 0.220), (0.12, 0.230), (0.30, 0.185), (0.46, 0.140), (0.54, 0.105), (0.575, 0.075)], plis=8, creux=0.012, zplat=0.94)
    p.piece("chemise", "bfe3f5", ro, ["bassin", "torse", "cuisseG", "cuisseD", "tibiaG", "tibiaD"], 0.010, 1700, 0.06)
    p.piece("ourlet", "fff3df", garder(gonfler(ro, 0.006), lambda q: np.abs(q[:, 1] - 0.125) - 0.017), ["bassin", "cuisseG", "cuisseD", "tibiaG", "tibiaD"], 0.008, 700, 0.06)
    p.piece("col", "fff3df", anneau((0, 0.565, 0.0), 0.095, 0.040, rot(6, 0, 0), (1.05, 0.8, 1.0)), ["torse"], 0.008, 700)
    p.ecrire()


# ------------------------------------------------------------------------------------------------ les pantins
BOIS, BOIS2 = "f3c990", "d99b5c"


def pantin(nom, teinte, forme, extra):
    """Un petit personnage de bois tourné, comme un jouet : une boule, un corps en poire, des bras en saucisse."""
    os_ = squelette(1.5, 0.66, 0.53, 0.41, 0.30, 0.18, 0.08, 0.36, 0.48, 0.78, 1.36, 0.175, 0.095)
    p = Perso("pantin_" + nom, os_, haut=1.5)
    g = forme.get("large", 1.0)
    crane = fondre(0.06, oeuf((0, 1.045, 0), (0.290, 0.275, 0.275)), symetrique(oeuf((0.10, 0.955, 0.06), (0.15, 0.12, 0.15))))
    p.piece("tete", BOIS, fondre(0.012, crane, boule((0, 1.000, 0.283), 0.030)), ["tete"], 0.010, 1300)
    frimousse(p, "visage", BOIS, crane, (0, 1.015), 0.44, 0.36, nx=26, ny=22)
    p.piece("cou", BOIS2, boudin((0, 0.80, 0), (0, 0.73, 0), 0.075, 0.085), ["torse"], 0.010, 260)
    if forme.get("robe"):
        ha = tour([(0.115, 0.265 * g), (0.14, 0.280 * g), (0.30, 0.245 * g), (0.48, 0.200 * g), (0.64, 0.165 * g), (0.71, 0.13), (0.75, 0.085)], plis=8, creux=0.014, zplat=0.94)
    else:
        ha = tour([(0.20, 0.150 * g), (0.23, 0.205 * g), (0.32, 0.232 * g), (0.44, 0.222 * g), (0.58, 0.185 * g), (0.68, 0.150 * g), (0.74, 0.09)], zplat=0.94)
    p.habit = ha
    p.piece("habit", teinte, ha, ["torse", "bassin", "cuisseG", "cuisseD"], 0.011, 1700, 0.05)
    if not forme.get("robe"):
        p.piece("culotte", forme.get("bas", BOIS2), garder(gonfler(ha, 0.006), lambda q: q[:, 1] - 0.36), ["torse", "bassin", "cuisseG", "cuisseD"], 0.010, 900, 0.05)
    for (c, s) in (("G", 1), ("D", -1)):
        x = 0.175 * (1 + (g - 1) * 0.9)
        for b in ("bras", "avbras"):                       # (les épaules suivent la carrure)
            o = os_[b + c]
            os_[b + c] = (o[0], (s * x, o[1][1], 0), (s * (x + 0.02), o[2][1], 0))
        ma = teinte if forme.get("manches") else BOIS
        p.piece("bras", ma, boudin((s * x, 0.66, 0), (s * (x + 0.012), 0.545, 0), 0.056, 0.053), ["bras" + c], 0.009, 340)
        p.piece("avbras", ma, boudin((s * (x + 0.012), 0.52, 0), (s * (x + 0.02), 0.44, 0), 0.052, 0.050), ["avbras" + c], 0.009, 320)
        p.piece("main", BOIS, mitaine(s, x + 0.022, 0.375, 0.062), ["avbras" + c], 0.009, 480)
        p.piece("jambe", BOIS2, boudin((s * 0.095, 0.27, 0), (s * 0.097, 0.10, 0), 0.060, 0.054), ["cuisse" + c, "tibia" + c], 0.010, 320)
        p.piece("pied", forme.get("pieds", "b5713a"), garder(fondre(0.04, oeuf((s * 0.105, 0.062, 0.050), (0.085, 0.070, 0.128)), boule((s * 0.097, 0.09, -0.005), 0.066)), lambda q: 0.004 - q[:, 1]), ["tibia" + c], 0.010, 480)
    for (n_, co, f, o, *q) in extra(p):
        p.piece(n_, co, f, o, 0.0105, 1200, 0.05, *q)
    p.ecrire()


def pantins():
    T, C, J = ["tete"], ["torse"], ["torse", "bassin", "cuisseG", "cuisseD"]
    devant = lambda f, l, bas, haut: garder(f, lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) - l, bas - q[:, 1]), np.maximum(q[:, 1] - haut, -q[:, 2])))
    calotte = lambda y, k=1.0: ronger(oeuf((0, 1.07, -0.02), (0.310 * k, 0.292 * k, 0.295 * k)), oeuf((0, y, 0.30), (0.285, 0.24, 0.27)))

    def noeud_pap(y, z, co):
        return "noeud", co, unir(symetrique(oeuf((0.072, y, z), (0.066, 0.050, 0.034), rot(0, 0, 14))), boule((0, y, z + 0.012), 0.033)), C

    def boulangere(p):
        yield "cheveux", "e8a044", fondre(0.03, calotte(0.94), oeuf((0, 0.93, -0.27), (0.12, 0.11, 0.10)), chemin([(0.0, 1.27, 0.16), (-0.13, 1.22, 0.235), (-0.215, 1.11, 0.215)], [0.05, 0.055, 0.016]), chemin([(0.0, 1.27, 0.16), (0.13, 1.22, 0.235), (0.215, 1.11, 0.215)], [0.05, 0.055, 0.016])), T
        yield "toque", "fffaf0", fondre(0.06, tour([(1.24, 0.185), (1.34, 0.185), (1.36, 0.20)]), oeuf((0, 1.46, 0), (0.265, 0.140, 0.25)), oeuf((0.12, 1.50, 0.06), (0.15, 0.11, 0.15)), oeuf((-0.13, 1.47, -0.04), (0.15, 0.12, 0.15))), T
        yield "tablier", "fffaf0", devant(gonfler(p.habit, 0.014), 0.150, 0.19, 0.62), J
        yield "coeur", "f2553d", devant(gonfler(p.habit, 0.022), 9, 0.40, 0.52) if False else garder(gonfler(p.habit, 0.021), lambda q: np.maximum(np.minimum(np.hypot(np.abs(q[:, 0]) - 0.026, q[:, 1] - 0.475) - 0.034, np.maximum((np.abs(q[:, 0]) + (0.462 - q[:, 1])) * 0.707 - 0.046, q[:, 1] - 0.462)), -q[:, 2])), J

    def gardien(p):
        yield "casquette", "7a68c8", fondre(0.03, oeuf((0, 1.255, -0.02), (0.275, 0.125, 0.262), rot(-6, 0, 0)), tour([(1.17, 0.268), (1.23, 0.272)], c=(0, 0, -0.012))), T
        yield "visiere", "4a3a78", garder(oeuf((0, 1.185, 0.215), (0.205, 0.028, 0.165), rot(12, 0, 0)), lambda q: 0.10 - q[:, 2]), T
        yield "ecusson", "ffcb3d", oeuf((0, 1.262, 0.243), (0.044, 0.050, 0.030)), T
        yield "moustache", "fff3df", symetrique(chemin([(0.0, 0.945, 0.300), (0.085, 0.930, 0.290), (0.165, 0.965, 0.245), (0.195, 1.02, 0.215)], [0.032, 0.046, 0.034, 0.012])), T
        yield noeud_pap(0.715, 0.135, "4a3a78")
        yield "cle", "ffcb3d", unir(anneau((-0.10, 0.44, 0.215), 0.042, 0.013, rot(90, 0, 0)), boudin((-0.10, 0.40, 0.22), (-0.10, 0.29, 0.228), 0.014), boudin((-0.10, 0.31, 0.226), (-0.055, 0.31, 0.232), 0.013)), J

    def pecheur(p):
        yield "suroit", "ffd34d", fondre(0.04, ronger(oeuf((0, 1.10, -0.02), (0.318, 0.300, 0.305)), boite((0, 0.86, 0), (0.6, 0.29, 0.6))), oeuf((0, 1.165, -0.06), (0.365, 0.030, 0.375), rot(-13, 0, 0))), T
        yield "barbe", "fff3df", fondre(0.045, *[chemin([(x, 0.90, 0.215 - abs(x) * 0.35), (x * 1.10, 0.80, 0.235 - abs(x) * 0.35), (x * 0.8, 0.70 + abs(x) * 0.32, 0.215 - abs(x) * 0.3)], [0.060, 0.064, 0.020]) for x in (-0.20, -0.11, 0.0, 0.11, 0.20)]), T
        yield "bretelles", "2c6fb5", symetrique(garder(gonfler(p.habit, 0.012), lambda q: np.maximum(np.abs(q[:, 0] - 0.09) - 0.024, 0.34 - q[:, 1]))), J
        yield "bouton", "ffcb3d", symetrique(oeuf((0.09, 0.385, 0.212), (0.026, 0.026, 0.016))), J

    def jardinier(p):
        yield "paille", "f6d678", onduler(fondre(0.04, oeuf((0, 1.205, -0.01), (0.440, 0.028, 0.430), rot(-5, 0, 5)), oeuf((0, 1.265, -0.02), (0.250, 0.150, 0.245), rot(-5, 0, 5))), 0.005, 30, 6), T
        yield "ruban", "f2553d", tour([(1.225, 0.262), (1.262, 0.254)], c=(-0.005, 0, -0.018)), T
        yield "pousse", "7cc94a", unir(chemin([(0.0, 1.38, -0.02), (0.01, 1.47, -0.02)], [0.014, 0.012]), oeuf((0.075, 1.515, -0.01), (0.075, 0.036, 0.018), rot(0, 0, 28)), oeuf((-0.055, 1.505, -0.02), (0.065, 0.034, 0.018), rot(0, 0, -30))), T
        yield "tablier", "a9743f", devant(gonfler(p.habit, 0.016), 0.135, 0.25, 0.60), J
        yield "poche", "7cc94a", devant(gonfler(p.habit, 0.026), 0.065, 0.36, 0.43), J

    def forgeronne(p):
        yield "cheveux", "6b3f2a", fondre(0.03, calotte(0.94), chemin([(-0.24, 0.98, -0.06), (-0.33, 0.84, 0.0), (-0.30, 0.68, 0.09), (-0.27, 0.56, 0.13)], [0.085, 0.080, 0.070, 0.026])), T
        yield "attache", "ffcb3d", oeuf((-0.292, 0.655, 0.098), (0.066, 0.034, 0.066)), T
        yield "bandana", "f2553d", garder(gonfler(calotte(0.94), 0.016), lambda q: 1.155 - q[:, 1] + 0.25 * q[:, 2] * 0), T
        yield "pointes", "f2553d", unir(chemin([(0.03, 1.17, -0.30), (0.12, 1.16, -0.39), (0.21, 1.20, -0.43)], [0.034, 0.048, 0.016]), chemin([(0.0, 1.17, -0.30), (0.02, 1.08, -0.39), (0.06, 1.00, -0.43)], [0.034, 0.048, 0.016])), T
        yield "cuir", "a9643a", devant(gonfler(p.habit, 0.018), 0.170, 0.22, 0.62), J

    def forain(p):
        yield "chapeau", "4a3a78", fondre(0.02, tour([(1.215, 0.330), (1.235, 0.335), (1.245, 0.320)], c=(0.02, 0, -0.02)), tour([(1.23, 0.200), (1.36, 0.190), (1.52, 0.215), (1.535, 0.20)], c=(0.02, 0, -0.02))), T
        yield "ruban", "ffcb3d", tour([(1.255, 0.208), (1.315, 0.202)], c=(0.02, 0, -0.02)), T
        yield "moustache", "6b3f2a", symetrique(chemin([(0.0, 0.945, 0.300), (0.09, 0.935, 0.290), (0.170, 0.975, 0.240), (0.185, 1.045, 0.225)], [0.022, 0.036, 0.024, 0.009])), T
        yield noeud_pap(0.715, 0.135, "ffcb3d")
        yield "gilet", "fff3df", devant(gonfler(p.habit, 0.010), 0.070, 0.38, 0.66), J

    def tailleur(p):
        yield "cheveux", "8a5fd0", fondre(0.03, calotte(0.93, 1.03), chemin([(0.02, 1.27, 0.14), (0.15, 1.24, 0.245), (0.27, 1.10, 0.215)], [0.07, 0.075, 0.018]), chemin([(0.0, 1.29, 0.10), (-0.13, 1.25, 0.215), (-0.24, 1.12, 0.21)], [0.06, 0.06, 0.016]),
                                          oeuf((0.0, 1.41, -0.04), (0.135, 0.115, 0.13))), T
        yield "aiguille", "dfe4f0", boudin((-0.17, 1.47, 0.0), (0.18, 1.37, -0.07), 0.011), T
        yield "perle", "f2553d", boule((-0.185, 1.475, 0.003), 0.034), T
        yield "metre", "ffcb3d", garder(anneau((0, 0.735, 0.0), 0.140, 0.036, rot(10, 0, 0), (1.05, 0.7, 1)), lambda q: q[:, 1] - 0.9), C
        yield "pan", "ffcb3d", symetrique(garder(gonfler(p.habit, 0.016), lambda q: np.maximum(np.maximum(np.abs(q[:, 0] - 0.105) - 0.026, 0.42 - q[:, 1]), -q[:, 2]))), J

    def enfant(p):
        yield "cheveux", "ffb347", fondre(0.03, calotte(0.94), symetrique(oeuf((0.265, 1.27, -0.03), (0.105, 0.105, 0.10))), chemin([(0.0, 1.29, 0.13), (0.03, 1.23, 0.26), (-0.03, 1.15, 0.29)], [0.05, 0.055, 0.016])), T
        yield "rubans", "f2553d", symetrique(anneau((0.215, 1.215, -0.02), 0.052, 0.020, rot(0, 0, 50))), T
        yield "salopette", "4fa3e0", devant(gonfler(p.habit, 0.012), 0.105, 0.30, 0.60), J
        yield "boutons", "ffcb3d", symetrique(oeuf((0.075, 0.555, 0.186), (0.024, 0.024, 0.016))), J

    def jumelle(s, cheveux, astre, ruban):
        """Aube et Brune : la même, dans un miroir (s : de quel côté est le chignon). L'une porte un soleil, l'autre un croissant de lune."""
        def f(p):
            yield "cheveux", cheveux, fondre(0.03, calotte(0.94), chemin([(s * -0.02, 1.27, 0.14), (s * -0.15, 1.225, 0.235), (s * -0.235, 1.10, 0.205)], [0.055, 0.060, 0.020]),
                                             chemin([(s * -0.255, 1.02, 0.02), (s * -0.285, 0.88, 0.03), (s * -0.245, 0.78, 0.07)], [0.066, 0.056, 0.018]), chemin([(s * 0.255, 1.02, 0.02), (s * 0.275, 0.92, 0.03), (s * 0.24, 0.85, 0.06)], [0.060, 0.046, 0.016])), T
            yield "chignon", cheveux, fondre(0.02, boule((s * 0.185, 1.335, -0.06), 0.118), boule((s * 0.235, 1.375, -0.04), 0.070)), T
            yield "ruban", ruban, anneau((s * 0.150, 1.275, -0.055), 0.078, 0.022, rot(0, 0, s * -32)), T
            o = V(s * 0.165, 1.205, 0.232)
            if s > 0:
                yield "astre", astre, unir(oeuf(o, (0.050, 0.050, 0.024)), *[oeuf(o + 0.072 * V(np.sin(a), np.cos(a), 0), (0.016, 0.016, 0.012)) for a in np.arange(8) * np.pi / 4]), T
            else:
                yield "astre", astre, ronger(oeuf(o, (0.066, 0.066, 0.026)), oeuf(o + V(0.034, 0.020, 0.0), (0.056, 0.056, 0.06))), T
            yield "col", "fffaf0", garder(gonfler(p.habit, 0.016), lambda q: 0.665 - q[:, 1] + 0.05 * np.abs(np.sin(np.arctan2(q[:, 0], q[:, 2]) * 5))), C
            yield "ceinture", ruban, garder(gonfler(p.habit, 0.016), lambda q: np.abs(q[:, 1] - 0.455) - 0.030), J
            yield "noeud", ruban, unir(oeuf((-0.062, 0.462, -0.232), (0.058, 0.040, 0.024), rot(0, 0, 16)), oeuf((0.062, 0.462, -0.232), (0.058, 0.040, 0.024), rot(0, 0, -16)), boule((0, 0.455, -0.232), 0.028)), J
        return f

    lunettes = lambda co: ("lunettes", co, unir(symetrique(anneau((0.105, 1.018, 0.305), 0.066, 0.0095, rot(90, 16, 0))), boudin((-0.042, 1.024, 0.318), (0.042, 1.024, 0.318), 0.009), symetrique(boudin((0.168, 1.026, 0.285), (0.262, 1.05, 0.07), 0.009))), T)

    def facteur(p):
        yield "cheveux", "7a4a2c", fondre(0.03, calotte(0.94), symetrique(oeuf((0.245, 0.98, 0.05), (0.05, 0.085, 0.07)))), T
        yield "kepi", "f7b92e", fondre(0.012, tour([(1.19, 0.262), (1.25, 0.258), (1.37, 0.235), (1.40, 0.205)], c=(0, 0, -0.015))), T
        yield "galon", "3f6fc0", tour([(1.195, 0.270), (1.245, 0.267)], c=(0, 0, -0.015)), T
        yield "visiere", "2f3f6a", garder(oeuf((0, 1.200, 0.215), (0.205, 0.026, 0.150), rot(14, 0, 0)), lambda q: 0.10 - q[:, 2]), T
        yield "enveloppe", "fffaf0", boite((0, 1.315, 0.232), (0.052, 0.036, 0.012), 0.006, rot(-10, 0, 0)), T
        yield "moustache", "7a4a2c", symetrique(chemin([(0.0, 0.940, 0.300), (0.075, 0.930, 0.295), (0.135, 0.965, 0.268), (0.120, 1.005, 0.275)], [0.022, 0.032, 0.022, 0.009])), T
        yield "sacoche", "a9643a", fondre(0.02, boite((-0.245, 0.40, 0.03), (0.055, 0.085, 0.105), 0.03)), J
        yield "rabat", "7a4426", boite((-0.262, 0.435, 0.03), (0.050, 0.048, 0.110), 0.02), J
        yield "sangle", "7a4426", garder(gonfler(p.habit, 0.014), lambda q: np.abs(q[:, 1] - 0.50 - 0.62 * q[:, 0]) - 0.024), J

    def allumeuse(p):
        yield "cheveux", "3f2c4a", fondre(0.03, calotte(0.94, 1.02), symetrique(oeuf((0.235, 0.94, 0.02), (0.085, 0.15, 0.13))), chemin([(0.16, 1.25, 0.12), (0.03, 1.21, 0.262), (-0.16, 1.13, 0.262)], [0.05, 0.062, 0.022])), T
        yield "bougeoir", "ffcb3d", fondre(0.012, tour([(1.325, 0.150), (1.345, 0.155), (1.365, 0.135)]), anneau((0.175, 1.37, 0), 0.036, 0.012, rot(90, 0, 0))), T
        yield "bougie", "fff3df", fondre(0.02, boudin((0, 1.34, 0), (0, 1.52, 0), 0.055, 0.052), chemin([(0.045, 1.52, 0.02), (0.056, 1.45, 0.02)], [0.018, 0.020])), T
        p.piece("flamme", "ffd24a", tour([(1.55, 0.0), (1.585, 0.036), (1.62, 0.028), (1.70, 0.0)]), T, 0.010, 260, 0.05, matiere="lampe", trait=0)
        yield "echarpe", "f0653c", fondre(0.02, anneau((0, 0.735, 0.0), 0.135, 0.046, rot(6, 0, 0)), chemin([(0.07, 0.72, 0.145), (0.10, 0.62, 0.20), (0.105, 0.50, 0.225)], [0.040, 0.044, 0.030])), C
        yield "ourlet", "f0653c", garder(gonfler(p.habit, 0.012), lambda q: np.abs(q[:, 1] - 0.165) - 0.026), J

    def marin(p):
        yield "cheveux", "2b2a44", fondre(0.02, calotte(0.96, 0.99), *[boule((x, 1.12 + 0.05 * np.cos(x * 9), 0.235 - abs(x) * 0.35), 0.052) for x in (-0.20, -0.10, 0.0, 0.10, 0.20)]), T
        yield "bachi", "fffaf0", fondre(0.02, tour([(1.235, 0.240), (1.29, 0.262), (1.355, 0.250), (1.375, 0.18)], c=(0.02, 0, -0.03))), T
        yield "bande", "2c6fb5", tour([(1.215, 0.258), (1.262, 0.256)], c=(0.02, 0, -0.03)), T
        yield "pompon", "f2553d", boule((0.02, 1.405, -0.03), 0.062), T
        yield "raies", "2c6fb5", garder(gonfler(p.habit, 0.007), lambda q: np.maximum(np.abs(np.mod(q[:, 1], 0.082) - 0.041) - 0.019, 0.37 - q[:, 1])), J
        yield "col", "2c6fb5", garder(gonfler(p.habit, 0.020), lambda q: np.maximum(0.625 - q[:, 1], -0.02 + 0.7 * np.maximum(q[:, 2], 0) * (np.abs(q[:, 0]) < 0.04))), C

    def mamie(p):
        yield "cheveux", "f2efe8", fondre(0.03, calotte(0.945, 1.02), oeuf((0, 1.385, -0.06), (0.125, 0.105, 0.12)), symetrique(oeuf((0.235, 1.03, 0.05), (0.06, 0.09, 0.085)))), T
        yield "epingle", "7cc94a", unir(boudin((-0.15, 1.43, -0.03), (0.15, 1.36, -0.09), 0.011), boule((-0.165, 1.433, -0.027), 0.030)), T
        yield lunettes("b07a2c")
        yield "chale", "5f9f45", garder(gonfler(p.habit, 0.030), lambda q: 0.50 + 0.55 * np.abs(q[:, 0]) - q[:, 1]), C
        yield "broche", "ffcb3d", oeuf((0, 0.56, 0.222), (0.030, 0.030, 0.018)), C
        yield "tablier", "fff3df", devant(gonfler(p.habit, 0.013), 0.140, 0.19, 0.48), J

    def fleuriste(p):
        yield "cheveux", "4a2a24", fondre(0.03, calotte(0.94), symetrique(chemin([(0.23, 1.00, -0.08), (0.30, 0.86, -0.01), (0.28, 0.70, 0.07), (0.25, 0.57, 0.12)], [0.075, 0.066, 0.058, 0.024]))), T
        yield "rubans", "ffcb3d", symetrique(oeuf((0.262, 0.635, 0.098), (0.052, 0.026, 0.052))), T
        yield "tiges", "5f9f45", anneau((0, 1.235, -0.02), 0.262, 0.018, rot(-6, 0, 0)), T
        fl = [(a, 0.268 * np.sin(a), 1.243 + 0.028 * np.cos(a), -0.02 + 0.262 * np.cos(a)) for a in np.linspace(-1.5, 1.5, 7)]
        yield "petales", "f2553d", unir(*[boule((x + 0.030 * np.cos(b) * np.cos(a), y + 0.030 * np.sin(b), z - 0.030 * np.cos(b) * np.sin(a)), 0.024) for i, (a, x, y, z) in enumerate(fl) if i % 2 == 0 for b in np.arange(5) * 1.2566]), T
        yield "petales2", "fff3df", unir(*[boule((x + 0.026 * np.cos(b) * np.cos(a), y + 0.026 * np.sin(b), z - 0.026 * np.cos(b) * np.sin(a)), 0.021) for i, (a, x, y, z) in enumerate(fl) if i % 2 == 1 for b in np.arange(5) * 1.2566]), T
        yield "coeurs", "ffcb3d", unir(*[boule((x + 0.016 * np.sin(a), y, z + 0.016 * np.cos(a)), 0.018) for (a, x, y, z) in fl]), T
        yield "tablier", "7cc94a", devant(gonfler(p.habit, 0.014), 0.130, 0.20, 0.58), J

    def musicienne(p):
        g = np.random.default_rng(5)
        b = [oeuf((0, 1.16, -0.09), (0.33, 0.27, 0.28))]
        for a in np.linspace(-2.6, 2.6, 13):
            for y in (1.02, 1.18, 1.32):
                r = 0.315 if y < 1.3 else 0.20
                if abs(a) < 0.9 and y < 1.25: continue
                b.append(boule((r * np.sin(a) + g.uniform(-0.01, 0.01), y + g.uniform(-0.02, 0.02), r * np.cos(a) - 0.05), 0.088))
        yield "boucles", "5a3a86", ronger(fondre(0.02, *b), oeuf((0, 0.96, 0.31), (0.235, 0.215, 0.26))), T
        yield "bandeau", "ffcb3d", garder(anneau((0, 1.10, -0.02), 0.335, 0.030, rot(72, 0, 0), (1.0, 1.0, 1.0)), lambda q: 1.16 - q[:, 1]), T
        yield "etoiles", "ffcb3d", symetrique(boule((0.295, 0.875, 0.06), 0.034)), T
        yield "corsage", "f4a3c0", garder(gonfler(p.habit, 0.010), lambda q: np.maximum(np.abs(q[:, 1] - 0.50) - 0.030, -9)), J
        yield "ourlet", "f4a3c0", garder(gonfler(p.habit, 0.012), lambda q: np.abs(q[:, 1] - 0.170) - 0.022), J

    def cartographe(p):
        """Un grand chapeau de marche, des lunettes rondes, une tresse, et des cartes roulées plein le dos."""
        yield "cheveux", "4a2c20", fondre(0.03, calotte(0.94, 1.01), chemin([(0.20, 1.02, -0.10), (0.30, 0.90, -0.02), (0.29, 0.74, 0.08), (0.25, 0.60, 0.14)], [0.080, 0.072, 0.062, 0.024])), T
        yield "attache", "ffcb3d", oeuf((0.272, 0.665, 0.112), (0.052, 0.028, 0.052)), T
        yield "chapeau", "8a6a45", onduler(fondre(0.03, oeuf((0, 1.205, -0.02), (0.405, 0.026, 0.395), rot(-7, 0, -4)), oeuf((0, 1.275, -0.03), (0.245, 0.165, 0.235), rot(-7, 0, -4))), 0.006, 9, 2), T
        yield "bandeau", "f2553d", garder(gonfler(oeuf((0, 1.275, -0.03), (0.245, 0.165, 0.235), rot(-7, 0, -4)), 0.010), lambda q: np.abs(q[:, 1] - 1.245 - 0.10 * q[:, 2]) - 0.024), T
        yield "plume", "7cc94a", unir(chemin([(0.20, 1.25, 0.06), (0.27, 1.38, 0.02), (0.28, 1.52, -0.06)], [0.010, 0.012, 0.008]), oeuf((0.275, 1.43, -0.01), (0.018, 0.105, 0.046), rot(18, 0, -8))), T
        yield lunettes("e0a93c")
        rouleau = lambda x, a, h: boudin((x, 0.36, -0.235), (x + 0.10 * np.sin(np.radians(a)), 0.36 + h, -0.235 - 0.02), 0.052)
        yield "cartes", "fff3df", unir(rouleau(-0.10, -14, 0.56), rouleau(0.02, 4, 0.66), rouleau(0.12, 22, 0.50)), C
        yield "carquois", "a9643a", fondre(0.02, oeuf((0.005, 0.42, -0.225), (0.195, 0.150, 0.088))), C
        yield "boucle", "ffcb3d", oeuf((0.005, 0.44, -0.318), (0.036, 0.036, 0.016)), C
        yield "sangle", "7a4426", garder(gonfler(p.habit, 0.014), lambda q: np.abs(q[:, 1] - 0.50 + 0.62 * q[:, 0]) - 0.024), J
        yield "echarpe", "3f9aa0", fondre(0.02, anneau((0, 0.735, 0.0), 0.135, 0.044, rot(6, 0, 0)), chemin([(-0.07, 0.72, 0.145), (-0.10, 0.62, 0.20), (-0.105, 0.52, 0.225)], [0.040, 0.042, 0.028])), C

    # --- les gens de Sépia
    def fourniere(p):
        """Muscade : un fichu noué, des joues de farine, un grand tablier à carreaux."""
        yield "cheveux", "5a3422", fondre(0.03, calotte(0.94), chemin([(-0.02, 1.25, 0.15), (0.12, 1.20, 0.245), (0.225, 1.08, 0.215)], [0.05, 0.056, 0.016]), oeuf((0, 1.02, -0.30), (0.13, 0.12, 0.10))), T
        yield "fichu", "c8613a", garder(gonfler(calotte(0.94), 0.020), lambda q: 1.175 - 0.32 * np.clip(-q[:, 2] - 0.05, 0, 1) - q[:, 1]), T
        yield "noeud", "c8613a", unir(symetrique(oeuf((0.080, 1.365, 0.09), (0.085, 0.046, 0.038), rot(0, 0, 26))), boule((0, 1.345, 0.10), 0.040)), T
        yield "pois", "fff3df", garder(gonfler(calotte(0.94), 0.0225), lambda q: np.maximum(1.215 - q[:, 1], np.min([np.linalg.norm(q - V(x, y, z), axis=1) for (x, y, z) in ((0.14, 1.31, 0.10), (-0.15, 1.30, 0.10), (0.22, 1.24, -0.06), (-0.22, 1.24, -0.06), (0.0, 1.38, -0.10), (0.13, 1.32, -0.17), (-0.13, 1.32, -0.17))], 0) - 0.030)), T
        yield "tablier", "f7ead0", devant(gonfler(p.habit, 0.015), 0.165, 0.19, 0.62), J
        yield "galon", "c8613a", devant(gonfler(p.habit, 0.021), 0.165, 0.225, 0.262), J
        yield "poche", "e8a860", devant(gonfler(p.habit, 0.024), 0.075, 0.37, 0.45), J

    def horloger(p):
        """Bistre : le crâne lisse, deux touffes blanches, une loupe sur l'œil, un gilet et sa montre."""
        yield "touffes", "ffffff", fondre(0.03, symetrique(fondre(0.03, boule((0.275, 1.07, -0.02), 0.095), boule((0.300, 0.98, 0.0), 0.075), boule((0.26, 1.13, -0.10), 0.085))), oeuf((0, 1.00, -0.255), (0.21, 0.13, 0.075))), T
        yield "epi", "ffffff", chemin([(0.0, 1.31, 0.02), (0.015, 1.39, 0.02), (0.06, 1.43, 0.01)], [0.018, 0.016, 0.008]), T
        yield "barbiche", "ffffff", fondre(0.02, oeuf((0, 0.805, 0.225), (0.062, 0.085, 0.050)), symetrique(chemin([(0.0, 0.945, 0.300), (0.08, 0.930, 0.292), (0.150, 0.955, 0.255)], [0.024, 0.036, 0.014]))), T
        yield "loupe", "c98b3a", fondre(0.006, anneau((-0.105, 1.018, 0.300), 0.074, 0.014, rot(90, -16, 0)), chemin([(-0.17, 1.03, 0.275), (-0.26, 1.10, 0.13), (-0.27, 1.16, -0.04)], [0.010, 0.010, 0.010])), T
        yield "gilet", "6b4a30", garder(gonfler(p.habit, 0.014), lambda q: np.maximum(np.maximum(0.33 - q[:, 1], q[:, 1] - 0.72), 0.030 + 0.42 * np.clip(q[:, 1] - 0.52, 0, 1) - np.abs(q[:, 0]) - 9 * (q[:, 2] < 0))), J
        yield "chaine", "e0b04a", chemin([(0.045, 0.47, 0.216), (0.085, 0.425, 0.216), (0.130, 0.44, 0.192)], [0.009] * 3), J
        yield "montre", "e0b04a", oeuf((0.140, 0.425, 0.200), (0.040, 0.040, 0.020), rot(0, 32, 0)), J
        yield noeud_pap(0.715, 0.135, "a8452f")

    def lavandiere(p):
        """Cannelle : une couronne de tresses, les manches retroussées, un drap sur l'épaule."""
        tr = np.arange(17) * 6.2832 / 17
        yield "cheveux", "b5652f", fondre(0.02, calotte(0.94), chemin([(0.0, 1.28, 0.12), (-0.12, 1.22, 0.235), (-0.215, 1.09, 0.225)], [0.05, 0.052, 0.016])), T
        yield "tresse", "c97a3c", unir(*[boule((0.245 * np.sin(a), 1.235 + 0.050 * np.cos(a) + 0.012 * (-1) ** i, 0.232 * np.cos(a) - 0.02), 0.052) for i, a in enumerate(tr)]), T
        yield "fleur", "fff3df", unir(*[boule((0.225 + 0.026 * np.cos(b), 1.29 + 0.026 * np.sin(b), 0.115 + 0.012 * np.cos(b)), 0.024) for b in np.arange(5) * 1.2566]), T
        yield "coeur", "e8b03c", boule((0.236, 1.292, 0.134), 0.018), T
        yield "drap", "fff6e6", fondre(0.02, garder(gonfler(p.habit, 0.032), lambda q: np.maximum(np.abs(q[:, 0] - 0.115) - 0.052 - 0.05 * np.clip(0.6 - q[:, 1], 0, 1), 0.36 - q[:, 1])), oeuf((0.125, 0.705, 0.0), (0.066, 0.030, 0.115))), J
        yield "tablier", "9db7b4", garder(devant(gonfler(p.habit, 0.014), 0.150, 0.19, 0.50), lambda q: q[:, 0] - 0.06), J

    def gamine(p):
        """Noisette : deux nattes qui rebiquent, une blouse pleine de craie."""
        yield "cheveux", "8a5230", fondre(0.03, calotte(0.94), chemin([(0.0, 1.29, 0.12), (0.05, 1.22, 0.255), (-0.02, 1.14, 0.292)], [0.05, 0.046, 0.014]), symetrique(chemin([(0.24, 1.05, -0.06), (0.37, 0.97, -0.03), (0.45, 1.01, 0.0), (0.49, 1.10, 0.01)], [0.080, 0.066, 0.056, 0.020]))), T
        yield "rubans", "e8a03c", symetrique(oeuf((0.305, 1.005, -0.045), (0.034, 0.066, 0.066), rot(0, 0, 20))), T
        yield "col", "fff3df", garder(gonfler(p.habit, 0.020), lambda q: 0.635 + 0.10 * np.abs(q[:, 0]) - q[:, 1]), C
        yield "taches", "fff6ea", garder(gonfler(p.habit, 0.006), lambda q: np.min([np.linalg.norm((q - V(x, y, z)) / V(1, 0.75, 1), axis=1) for (x, y, z) in ((0.12, 0.33, 0.22), (-0.09, 0.42, 0.20), (0.03, 0.24, 0.25), (-0.17, 0.27, 0.19))], 0) - 0.042), J

    def astronome(p):
        """Cobalt : un chapeau pointu qui penche, avec une petite lampe au bout (il a peur du noir), et des soleils partout où l'on attendait des étoiles."""
        B = "f3f6ff"
        yield "cheveux", B, fondre(0.03, symetrique(oeuf((0.255, 1.03, -0.05), (0.095, 0.125, 0.125))), symetrique(oeuf((0.300, 0.965, -0.02), (0.060, 0.070, 0.075))), oeuf((0, 1.00, -0.235), (0.21, 0.13, 0.095))), T
        axe = [(0.0, 1.20, -0.02), (0.0, 1.38, -0.03), (0.035, 1.54, -0.05), (0.115, 1.66, -0.06), (0.215, 1.70, -0.05)]
        cone = fondre(0.02, chemin(axe, [0.262, 0.190, 0.122, 0.070, 0.040]), oeuf((0, 1.185, -0.02), (0.400, 0.030, 0.390), rot(-6, 0, 0)))
        cone = ronger(cone, oeuf((0, 1.02, 0), (0.285, 0.170, 0.275)))
        yield "chapeau", "2f56b4", cone, T
        yield "ruban", "ffcb3d", garder(gonfler(cone, 0.010), lambda q: np.maximum(np.abs(q[:, 1] - 1.255) - 0.024, np.hypot(q[:, 0], q[:, 2] + 0.02) - 0.30)), T
        yield "lampe", "fff0b0", boule((0.252, 1.705, -0.045), 0.054), T, "lampe"
        yield "soleils", "ffcb3d", garder(gonfler(cone, 0.007), lambda q: np.min([np.linalg.norm(q - V(*c), axis=1) - r for (c, r) in (((-0.09, 1.36, 0.155), 0.042), ((0.115, 1.42, 0.09), 0.034), ((0.0, 1.50, 0.10), 0.030), ((-0.18, 1.34, -0.07), 0.036))], 0)), T
        yield "moustache", B, symetrique(chemin([(0.0, 0.945, 0.302), (0.075, 0.925, 0.296), (0.135, 0.930, 0.268), (0.175, 0.965, 0.238)], [0.026, 0.036, 0.026, 0.009])), T
        yield "barbe", B, fondre(0.03, *[chemin([(x, 0.872, 0.245 - abs(x) * 0.5), (x * 0.8, 0.775, 0.262 - abs(x) * 0.4), (x * 0.35, 0.665 + abs(x) * 0.4, 0.240)], [0.050, 0.046, 0.014]) for x in (-0.095, 0.0, 0.095)]), T
        yield "lunettes", "ffcb3d", unir(symetrique(anneau((0.108, 1.018, 0.300), 0.080, 0.0115, rot(90, 16, 0))), boudin((-0.032, 1.026, 0.318), (0.032, 1.026, 0.318), 0.010), symetrique(boudin((0.182, 1.026, 0.276), (0.275, 1.04, 0.06), 0.009))), T
        yield "ourlet", "ffcb3d", garder(gonfler(p.habit, 0.012), lambda q: np.abs(q[:, 1] - 0.165) - 0.020), J
        yield "plastron", "9fd4f2", devant(gonfler(p.habit, 0.012), 0.062, 0.19, 0.66), J
        yield "astres", "ffcb3d", garder(gonfler(p.habit, 0.017), lambda q: np.min([np.linalg.norm(q - V(*c), axis=1) - r for (c, r) in (((0.16, 0.32, 0.19), 0.040), ((-0.17, 0.42, 0.13), 0.034), ((-0.13, 0.24, 0.23), 0.028), ((0.20, 0.50, 0.03), 0.032), ((0.0, 0.52, 0.19), 0.030))], 0)), J

    def aiguilleur(p):
        """Grenat : une casquette de chemin de fer, de grands favoris blancs, et les plus grandes oreilles du pays (il écoute toute la journée)."""
        R, N, B = "8a2f3f", "3c3450", "fff3df"
        yield "casquette", R, fondre(0.03, tour([(1.155, 0.283), (1.225, 0.290)], c=(0, 0, -0.012)), oeuf((0, 1.285, -0.005), (0.335, 0.075, 0.315), rot(-7, 0, 0))), T
        yield "bandeau", N, garder(tour([(1.150, 0.296), (1.212, 0.301)], c=(0, 0, -0.012)), lambda q: np.abs(q[:, 1] - 1.182) - 0.030), T
        yield "visiere", N, garder(oeuf((0, 1.165, 0.225), (0.215, 0.026, 0.165), rot(13, 0, 0)), lambda q: 0.10 - q[:, 2]), T
        yield "roue", "ffcb3d", unir(anneau((0, 1.262, 0.312), 0.047, 0.013, rot(80, 0, 0)), boule((0, 1.262, 0.314), 0.018), boudin((-0.045, 1.262, 0.314), (0.045, 1.262, 0.314), 0.008), boudin((0, 1.217, 0.314), (0, 1.307, 0.310), 0.008)), T
        yield "oreilles", BOIS, symetrique(ronger(oeuf((0.350, 1.035, -0.015), (0.128, 0.150, 0.062), rot(0, 24, -8)), oeuf((0.368, 1.035, 0.048), (0.078, 0.098, 0.040), rot(0, 24, -8)))), T
        yield "conques", "e59a78", symetrique(oeuf((0.362, 1.032, 0.012), (0.074, 0.094, 0.030), rot(0, 24, -8))), T
        yield "favoris", B, symetrique(fondre(0.03, chemin([(0.268, 1.075, 0.085), (0.285, 0.965, 0.100), (0.262, 0.860, 0.130), (0.215, 0.800, 0.165)], [0.030, 0.062, 0.070, 0.030]))), T
        yield "sourcils", B, symetrique(chemin([(0.055, 1.120, 0.283), (0.115, 1.142, 0.268), (0.170, 1.115, 0.240)], [0.014, 0.021, 0.010])), T
        yield "echarpe", "ffcb3d", fondre(0.03, garder(anneau((0, 0.745, 0.0), 0.140, 0.052, rot(6, 0, 0), (1.05, 0.8, 1)), lambda q: q[:, 1] - 0.9), chemin([(0.075, 0.735, 0.140), (0.105, 0.640, 0.205), (0.120, 0.520, 0.228)], [0.046, 0.044, 0.038])), C
        yield "boutons", "ffcb3d", unir(*[oeuf((-0.02, y, z), (0.022, 0.022, 0.014)) for (y, z) in ((0.60, 0.190), (0.51, 0.212), (0.42, 0.222))]), J

    pantin("grenat", "a83246", dict(large=1.12, manches=True, bas="3c4a6b", pieds="6a4a3a"), aiguilleur)
    pantin("cobalt", "3f6fd6", dict(large=1.02, robe=True, manches=True, pieds="6a4a3a"), astronome)
    pantin("aube", "ffc46b", dict(large=0.94, robe=True, manches=True, pieds="e2664a"), jumelle(1, "f59a5a", "ffe27a", "ff8fa8"))
    pantin("brune", "7a78dc", dict(large=0.94, robe=True, manches=True, pieds="4a3a86"), jumelle(-1, "3f3a78", "f2ecff", "b79cf5"))
    pantin("muscade", "c8764a", dict(large=1.08, robe=True, manches=True, pieds="6b4128"), fourniere)
    pantin("bistre", "e6d2a8", dict(large=1.04, manches=True, bas="8a6a4a", pieds="4a3426"), horloger)
    pantin("cannelle", "e0a45c", dict(large=1.0, robe=True, pieds="7a5230"), lavandiere)
    pantin("noisette", "d99a62", dict(large=0.96, robe=True, manches=True, pieds="8a4a34"), gamine)
    pantin("sienne", "d9824a", dict(large=0.96, manches=True, bas="6a7a4a", pieds="5a3a26"), cartographe)
    pantin("basile", "f7c23c", dict(large=0.98, manches=True, bas="3f6fc0", pieds="4a3a2c"), facteur)
    pantin("ambre", "ffab2e", dict(large=0.94, robe=True, manches=True, pieds="7a4426"), allumeuse)
    pantin("azur", "fffaf0", dict(large=1.0, manches=True, bas="2c6fb5", pieds="3a3a5a"), marin)
    pantin("olive", "9cc96a", dict(large=1.12, robe=True, manches=True, pieds="7a5230"), mamie)
    pantin("cerise", "f2684a", dict(large=0.95, robe=True, manches=True, pieds="8a3a2c"), fleuriste)
    pantin("prune", "a07ae0", dict(large=1.0, robe=True, manches=True, pieds="5a3a86"), musicienne)
    pantin("mimosa", "ffcb3d", dict(robe=True, manches=True), boulangere)
    pantin("safran", "f5b52e", dict(large=1.14, manches=True, bas="7a68c8", pieds="4a3a78"), gardien)
    pantin("indigo", "5b9fe6", dict(large=1.10, manches=True, bas="2c6fb5", pieds="ffd34d"), pecheur)
    pantin("pistache", "8fd35c", dict(large=0.98, bas="5f8f45", manches=True, pieds="7a5230"), jardinier)
    pantin("carmin", "f07a5a", dict(large=1.18, bas="8a4636", pieds="6b3f2a"), forgeronne)
    pantin("vermeil", "f2684a", dict(large=1.0, bas="fff3df", pieds="4a3a78", manches=True), forain)
    pantin("lilas", "b794ee", dict(large=0.92, robe=True, manches=True, pieds="8a5fd0"), tailleur)
    pantin("miel", "fff3df", dict(large=0.96, bas="4fa3e0", pieds="f2553d", manches=True), enfant)


# ------------------------------------------------------------------------------------------------ créatures
# ce que les habitants tiennent en main ; l'origine est dans la paume, l'outil pointe vers +y
def outils():
    SEUL = {"corps": (None, (0, 0, 0), (0, 1, 0))}
    O = ["corps"]
    z = ((-.7, -.9, -.7), (.7, 2.3, .7))

    def objet(nom, *pieces):
        p = Perso("outil_" + nom, SEUL, haut=1)
        for (n, co, f, pas, nb, *k) in pieces:
            p.piece(n, co, f, O, pas, nb, zone=z, **(k[0] if k else {}))
        p.ecrire()

    def fleur(x, zz, r, y=0.16):
        return unir(*[boule((x + r * np.cos(b), y, zz + r * np.sin(b)), r * 0.72) for b in np.arange(5) * 1.2566])

    def pain(x, y, zz, a):
        return oeuf((x, y, zz), (0.115, 0.062, 0.060), rot(0, a, 0))
    objet("plateau", ("planche", "c98a52", unir(boite((0, 0, 0), (0.30, 0.016, 0.19), 0.015), boite((0, 0.018, 0.185), (0.30, 0.022, 0.012), 0.01), boite((0, 0.018, -0.185), (0.30, 0.022, 0.012), 0.01)), 0.012, 500),
          ("brioches", "e8963a", unir(pain(-0.16, 0.07, 0.07, 20), pain(0.13, 0.07, 0.08, -15), pain(0.02, 0.07, -0.09, 5), pain(-0.02, 0.165, 0.01, 60)), 0.013, 900))
    objet("plumeau", ("manche", "c98a52", boudin((0, -0.10, 0), (0, 0.38, 0), 0.018), 0.010, 200),
          ("plumes", "f4a3c0", onduler(fondre(0.04, oeuf((0, 0.52, 0), (0.115, 0.17, 0.115)), *[oeuf((0.07 * np.cos(a), 0.47, 0.07 * np.sin(a)), (0.075, 0.12, 0.075)) for a in np.arange(5) * 1.2566]), 0.010, 40, 2), 0.014, 900))
    objet("canne", ("canne", "a9743f", chemin([(0, -0.25, 0), (0, 0.4, 0.03), (0, 1.2, 0.18), (0, 1.9, 0.48)], [0.022, 0.020, 0.015, 0.010]), 0.012, 500), ("moulinet", "ffcb3d", anneau((0.035, 0.02, 0.0), 0.05, 0.016, rot(0, 0, 90)), 0.010, 260))
    objet("arrosoir", ("fer", "4fa3e0", fondre(0.014, tour([(-0.36, 0.13), (-0.34, 0.145), (-0.12, 0.135), (-0.10, 0.12)]), chemin([(0, -0.30, 0.13), (0, -0.20, 0.27), (0, -0.05, 0.36)], [0.032, 0.026, 0.022]), oeuf((0, -0.03, 0.375), (0.062, 0.028, 0.062), rot(38, 0, 0))), 0.012, 900),
          ("anse", "2c6fb5", chemin([(0, -0.12, 0.10), (0, 0.0, 0.06), (0, 0.01, -0.06), (0, -0.13, -0.15), (0, -0.28, -0.14)], [0.016] * 5), 0.010, 300))
    objet("marteau", ("manche", "a9743f", boudin((0, -0.14, 0), (0, 0.42, 0), 0.022, 0.018), 0.010, 200), ("tete", "6f7488", boite((0, 0.44, 0.01), (0.062, 0.062, 0.135), 0.022), 0.012, 400, dict(matiere="metal")))
    objet("perche", ("perche", "a9743f", boudin((0, -0.7, 0), (0, 1.95, 0), 0.018, 0.014), 0.012, 300), ("crochet", "ffcb3d", chemin([(0, 1.95, 0), (0, 2.05, 0.03), (0, 2.03, 0.12)], [0.014, 0.014, 0.012]), 0.010, 200),
          ("flamme", "ffd24a", oeuf((0, 2.12, 0.0), (0.035, 0.075, 0.035)), 0.012, 160, dict(matiere="lampe", trait=0)))
    objet("balai", ("manche", "c98a52", boudin((0, -0.55, 0), (0, 0.75, 0), 0.018), 0.010, 260), ("lien", "f2553d", tour([(-0.58, 0.036), (-0.53, 0.036)]), 0.010, 160),
          ("paille", "f6d678", onduler(tour([(-0.86, 0.115), (-0.84, 0.125), (-0.66, 0.075), (-0.56, 0.035)], zplat=0.55), 0.006, 50, 3), 0.012, 700))
    objet("panier", ("osier", "d9a55c", onduler(ronger(tour([(-0.17, 0.12), (-0.15, 0.15), (0.03, 0.20), (0.06, 0.205)]), tour([(-0.13, 0.12), (0.03, 0.175), (0.12, 0.18)])), 0.006, 45, 1), 0.012, 900),
          ("anse", "b07a3c", garder(anneau((0, 0.04, 0), 0.19, 0.016, rot(90, 0, 0)), lambda q: 0.03 - q[:, 1]), 0.010, 300),
          ("rouges", "f2553d", unir(fleur(-0.08, 0.06, 0.045), fleur(0.07, -0.08, 0.045), fleur(0.10, 0.07, 0.038, 0.13)), 0.011, 700), ("jaunes", "ffcb3d", unir(fleur(-0.09, -0.07, 0.040, 0.14), fleur(0.0, 0.0, 0.040, 0.19)), 0.011, 500),
          ("feuilles", "5f9f45", onduler(oeuf((0, 0.07, 0), (0.175, 0.055, 0.175)), 0.02, 25, 4), 0.014, 400))
    objet("accordeon", ("caisse", "e2492f", symetrique(boite((0.185, 0, 0), (0.055, 0.165, 0.085), 0.025)), 0.012, 700),
          ("soufflet", "4a3a5a", garder(boite((0, 0, 0), (0.14, 0.150, 0.075), 0.02), lambda q: np.maximum(np.abs(q[:, 1]) - 0.142, np.abs(q[:, 2]) - 0.066) - 0.008 * np.cos(q[:, 0] * 160)), 0.009, 1200),
          ("touches", "fffaf0", unir(*[boite((0.243, y, 0.03), (0.010, 0.012, 0.045), 0.005) for y in np.linspace(-0.12, 0.12, 7)]), 0.008, 300))
    objet("lettre", ("papier", "fffaf0", boite((0, 0.10, 0), (0.115, 0.080, 0.010), 0.005), 0.009, 300), ("cachet", "f2553d", oeuf((0, 0.095, 0.012), (0.022, 0.022, 0.009)), 0.007, 120))
    feuille = lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) - 0.215, np.abs(q[:, 1] - 0.13) - 0.145), np.abs(q[:, 2] - 0.02 * np.cos(q[:, 0] * 9)) - 0.007)
    objet("carte", ("papier", "fff3df", unir(feuille, symetrique(boudin((0.222, -0.03, 0.006), (0.222, 0.29, 0.006), 0.026))), 0.009, 700),
          ("route", "e2492f", garder(gonfler(feuille, 0.004), lambda q: np.maximum(np.abs(q[:, 1] - 0.13 - 0.06 * np.sin(q[:, 0] * 20)) - 0.008, np.abs(q[:, 0]) - 0.16)), 0.007, 400, dict(trait=0)),
          ("bois", "a9743f", symetrique(unir(boule((0.222, 0.305, 0.006), 0.020), boule((0.222, -0.045, 0.006), 0.020))), 0.008, 200))
    objet("pelle", ("manche", "a9743f", boudin((0, -0.55, 0), (0, 0.72, 0), 0.018), 0.012, 240), ("plat", "c98a52", fondre(0.03, boite((0, 0.94, 0), (0.145, 0.19, 0.012), 0.010), boudin((0, 0.70, 0), (0, 0.78, 0), 0.030)), 0.012, 400),
          ("miche", "d98a3c", garder(oeuf((0, 0.95, 0.045), (0.115, 0.135, 0.070)), lambda q: -q[:, 2]), 0.012, 500), ("croute", "f6dca6", garder(gonfler(oeuf((0, 0.95, 0.045), (0.115, 0.135, 0.070)), 0.004), lambda q: np.maximum(np.min([np.abs(q[:, 0] + q[:, 1] - 0.95 - k) for k in (-0.09, 0.0, 0.09)], 0) - 0.010, 0.05 - q[:, 2])), 0.008, 260))
    objet("cle", ("fer", "e0b04a", unir(boudin((0, 0.0, 0), (0, 0.24, 0), 0.016), symetrique(anneau((0.052, 0.30, 0), 0.046, 0.015, rot(90, 0, 0)))), 0.008, 500, dict(matiere="metal")))
    objet("lanterne", ("cuivre", "c98a3a", unir(anneau((0, 0.0, 0), 0.052, 0.012, rot(90, 0, 0)), tour([(-0.150, 0.030), (-0.135, 0.086), (-0.115, 0.098), (-0.100, 0.050), (-0.060, 0.022), (-0.045, 0.014)]), tour([(-0.390, 0.092), (-0.375, 0.108), (-0.350, 0.104), (-0.340, 0.084)]),
                                         *[boudin((0.088 * np.cos(a), -0.35, 0.088 * np.sin(a)), (0.088 * np.cos(a), -0.12, 0.088 * np.sin(a)), 0.009) for a in np.arange(4) * 1.5708 + 0.785]), 0.009, 900, dict(matiere="metal")),
          ("verre", "ffd978", oeuf((0, -0.235, 0), (0.074, 0.110, 0.074)), 0.010, 400, dict(matiere="lampe", trait=0)))
    objet("battoir", ("bois", "c98a52", fondre(0.02, boite((0, 0.28, 0), (0.075, 0.135, 0.020), 0.015), boudin((0, -0.08, 0), (0, 0.16, 0), 0.022)), 0.010, 400))
    objet("craie", ("craie", "fffaf0", boudin((0, 0.0, 0), (0, 0.12, 0), 0.020, 0.017), 0.007, 200))
    objet("ciseaux", ("lames", "dfe4f0", unir(boudin((-0.02, 0.08, 0), (0.035, 0.30, 0), 0.014, 0.008), boudin((0.02, 0.08, 0), (-0.035, 0.30, 0), 0.014, 0.008)), 0.008, 260, dict(matiere="metal")),
          ("anneaux", "f2553d", symetrique(anneau((0.045, 0.03, 0), 0.036, 0.012, rot(90, 0, 0))), 0.008, 300))


def tache():
    """Une goutte d'encre joufflue, une houppette, deux petits pieds."""
    p = Perso("tache", {"corps": (None, (0, 0, 0), (0, 0.4, 0)), "haut": ("corps", (0, 0.45, 0), (0, 0.8, 0)), "pointe": ("haut", (0, 0.80, 0), (0.05, 1.08, -0.05)),
                        "piedG": ("corps", (0.17, 0.10, 0.02), (0.18, 0.03, 0.12)), "piedD": ("corps", (-0.17, 0.10, 0.02), (-0.18, 0.03, 0.12))}, haut=1.1)
    b = fondre(0.12, oeuf((0, 0.40, 0), (0.455, 0.345, 0.430)), oeuf((0, 0.60, -0.01), (0.290, 0.270, 0.280)))
    f = fondre(0.07, b, chemin([(0, 0.78, -0.01), (0.01, 0.92, -0.03), (0.07, 1.02, -0.06), (0.15, 1.02, -0.06), (0.165, 0.95, -0.05)], [0.120, 0.074, 0.052, 0.042, 0.030]))
    f = fondre(0.05, f, symetrique(oeuf((0.455, 0.36, 0.06), (0.085, 0.115, 0.085), rot(0, 0, 28))))
    p.piece("encre", "6a55c4", f, ["corps", "haut", "pointe"], 0.018, 2400, 0.09, matiere="encre")
    for (c, s) in (("G", 1), ("D", -1)):
        p.piece("pied", "4a3a9e", garder(oeuf((s * 0.185, 0.055, 0.075), (0.125, 0.075, 0.155)), lambda q: 0.004 - q[:, 1]), ["pied" + c], 0.016, 360, 0.05, matiere="encre")
    frimousse(p, "visage", "6a55c4", f, (0, 0.46), 0.68, 0.46, ["corps", "haut", "pointe"], 34, 26, 0.007, 0.09)
    p.ecrire()


def roi():
    """Le Roi des taches : le tout premier chien de Garance. Cinq pattes, pas de museau, et barré de deux traits."""
    os_ = {"corps": (None, (0, 0, 0), (0, 0.4, 0)), "haut": ("corps", (0, 0.50, 0.06), (0, 0.85, 0.08)), "pointe": ("haut", (0, 0.82, 0), (0.05, 1.08, -0.05)),
           "orG": ("haut", (0.29, 0.80, 0.02), (0.46, 0.50, 0.05)), "orD": ("haut", (-0.29, 0.80, 0.02), (-0.46, 0.50, 0.05)),
           "queue": ("corps", (0, 0.46, -0.42), (0.05, 0.62, -0.62)), "queue2": ("queue", (0.05, 0.62, -0.62), (0.10, 0.84, -0.66))}
    P = {"G": (0.27, 0.27), "D": (-0.27, 0.27), "M": (0.02, 0.33), "AG": (0.24, -0.25), "AD": (-0.24, -0.25)}      # (devant : trois ; derrière : deux)
    for k, (x, z_) in P.items():
        os_["pied" + k] = ("corps", (x, 0.18, z_), (x, 0.02, z_ + 0.08))
    p = Perso("roi", os_, haut=1.1)
    z = ((-1.0, -.1, -1.1), (1.0, 1.5, 1.0))
    H = ["corps", "haut"]
    b = fondre(0.12, oeuf((0, 0.40, -0.06), (0.430, 0.300, 0.450)), oeuf((0, 0.62, 0.07), (0.345, 0.285, 0.315)))
    f = fondre(0.05, b, chemin([(0, 0.85, 0.04), (0.01, 0.95, 0.02), (0.05, 1.00, -0.01)], [0.075, 0.045, 0.024]))
    p.piece("encre", "e8492f", f, H + ["pointe"], 0.018, 2600, 0.09, matiere="encre", zone=z)
    p.piece("ventre", "f59078", garder(gonfler(b, 0.004), oeuf((0, 0.26, 0.38), (0.24, 0.17, 0.20))), H, 0.015, 500, 0.09, zone=z, trait=0, matiere="encre")
    for (c, s) in (("G", 1), ("D", -1)):                   # deux grandes oreilles molles, la gauche plus longue que l'autre
        e = 0.07 if c == "G" else 0.0
        o = fondre(0.03, oeuf((s * 0.415, 0.665 - e * 0.5, 0.05), (0.075, 0.205 + e, 0.125), rot(0, 0, s * 20)), oeuf((s * 0.33, 0.83, 0.04), (0.10, 0.065, 0.09), rot(0, 0, s * -30)))
        p.piece("oreille", "b02a20", o, ["or" + c], 0.015, 620, 0.05, matiere="encre", zone=z)
    for k, (x, z_) in P.items():
        g = fondre(0.03, boudin((x, 0.22, z_), (x, 0.07, z_ + 0.01), 0.088, 0.092), oeuf((x, 0.060, z_ + 0.045), (0.108, 0.066, 0.130)))
        p.piece("patte", "c93a28", garder(g, lambda q: 0.004 - q[:, 1]), ["pied" + k, "corps"], 0.015, 420, 0.05, matiere="encre", zone=z)
    p.piece("queue", "e8492f", chemin([(0, 0.44, -0.42), (0.03, 0.56, -0.58), (0.07, 0.72, -0.655), (0.12, 0.88, -0.62)], [0.080, 0.062, 0.050, 0.034]), ["queue", "queue2"], 0.014, 460, 0.06, matiere="encre", zone=z)
    # les deux traits rageurs, au crayon noir : ils lui passent sur le dos
    tr = [garder(gonfler(b, 0.012), lambda q, a=a: np.maximum(np.abs((q[:, 2] + 0.17) * np.cos(a) + q[:, 0] * np.sin(a)) - 0.026, 0.42 - q[:, 1])) for a in (0.62, -0.50)]
    p.piece("traits", "3a1a26", unir(*tr), ["corps"], 0.013, 900, 0.09, zone=z, trait=0)
    p.piece("truffe", "4a1018", oeuf((0.012, 0.600, 0.395), (0.050, 0.034, 0.030)), ["haut"], 0.010, 160, 0.05, zone=z, trait=0)
    frimousse(p, "visage", "e8492f", f, (0, 0.63), 0.62, 0.42, H + ["pointe"], 34, 26, 0.007, 0.09)
    p.ecrire()


def chat():
    """Pâté, une fois peint : la goutte d'encre est restée ronde, mais elle a des oreilles, des rayures, et une queue."""
    os_ = {"corps": (None, (0, 0, 0), (0, 0.4, 0)), "haut": ("corps", (0, 0.45, 0), (0, 0.8, 0)), "pointe": ("haut", (0, 0.80, 0), (0.05, 1.0, -0.05)),
           "orG": ("haut", (0.21, 0.80, 0), (0.27, 0.98, 0)), "orD": ("haut", (-0.21, 0.80, 0), (-0.27, 0.98, 0)),
           "queue": ("corps", (0, 0.20, -0.38), (0.10, 0.30, -0.62)), "queue2": ("queue", (0.10, 0.30, -0.62), (0.22, 0.58, -0.70)), "queue3": ("queue2", (0.22, 0.58, -0.70), (0.16, 0.84, -0.66)),
           "piedG": ("corps", (0.17, 0.10, 0.02), (0.18, 0.03, 0.12)), "piedD": ("corps", (-0.17, 0.10, 0.02), (-0.18, 0.03, 0.12))}
    p = Perso("chat", os_, haut=1.05)
    z = ((-1.0, -.1, -1.1), (1.0, 1.4, 1.0))
    H = ["corps", "haut"]
    b = fondre(0.12, oeuf((0, 0.38, 0), (0.430, 0.330, 0.410)), oeuf((0, 0.60, 0.0), (0.320, 0.260, 0.290)))
    p.piece("poil", "f4953c", fondre(0.05, b, symetrique(oeuf((0.430, 0.34, 0.06), (0.080, 0.110, 0.085), rot(0, 0, 28)))), H, 0.018, 2300, 0.09, zone=z)
    p.piece("ventre", "fff0d6", garder(gonfler(b, 0.005), oeuf((0, 0.24, 0.40), (0.25, 0.20, 0.22))), H, 0.014, 560, 0.09, zone=z, trait=0)
    p.piece("museau", "fff0d6", garder(gonfler(b, 0.005), symetrique(oeuf((0.060, 0.475, 0.40), (0.085, 0.060, 0.12)))), H, 0.012, 380, 0.09, zone=z, trait=0)
    p.piece("nez", "f2667a", oeuf((0, 0.515, 0.375), (0.034, 0.023, 0.026)), H, 0.008, 140, 0.05, zone=z, trait=0)
    ray = [garder(gonfler(b, 0.006), oeuf(c, r, q)) for (c, r, q) in (((0, 0.86, 0.10), (0.032, 0.12, 0.17), None), ((0.10, 0.84, 0.10), (0.026, 0.12, 0.13), None), ((-0.10, 0.84, 0.10), (0.026, 0.12, 0.13), None))]
    ray += [garder(gonfler(b, 0.006), lambda q, y=y: np.maximum(np.abs(q[:, 1] - y - 0.05 * np.sin(q[:, 0] * 5)) - 0.030, q[:, 2] + 0.04)) for y in (0.30, 0.46, 0.62)]
    p.piece("rayures", "d96a24", unir(*ray), H, 0.014, 1300, 0.09, zone=z, trait=0)
    for (c, s) in (("G", 1), ("D", -1)):
        o = garder(oeuf((s * 0.225, 0.835, -0.005), (0.115, 0.165, 0.060), rot(0, 0, s * -14)), lambda q: 0.70 - q[:, 1])
        p.piece("oreille", "f4953c", fondre(0.02, o, chemin([(s * 0.245, 0.93, -0.005), (s * 0.268, 1.01, -0.01)], [0.050, 0.016])), ["or" + c, "haut"], 0.012, 420, 0.04, zone=z)
        p.piece("dedans", "ffb7a8", oeuf((s * 0.232, 0.855, 0.045), (0.062, 0.095, 0.022), rot(0, 0, s * -14)), ["or" + c, "haut"], 0.010, 160, 0.04, zone=z, trait=0)
        p.piece("pied", "fff0d6", garder(oeuf((s * 0.185, 0.055, 0.075), (0.125, 0.075, 0.155)), lambda q: 0.004 - q[:, 1]), ["pied" + c], 0.016, 360, 0.05, zone=z)
    q_ = chemin([(0, 0.18, -0.34), (0.06, 0.20, -0.52), (0.16, 0.34, -0.66), (0.23, 0.56, -0.70), (0.20, 0.74, -0.68), (0.12, 0.84, -0.66)], [0.075, 0.066, 0.062, 0.060, 0.058, 0.040])
    p.piece("queue", "f4953c", q_, ["queue", "queue2", "queue3"], 0.014, 720, 0.06, zone=z)
    p.piece("bouts", "d96a24", garder(gonfler(q_, 0.004), lambda q: np.minimum(np.minimum(np.abs(q[:, 1] - 0.40), np.abs(q[:, 1] - 0.58)) - 0.030, 0.75 - q[:, 1])), ["queue", "queue2", "queue3"], 0.012, 420, 0.06, zone=z, trait=0)
    frimousse(p, "visage", "f4953c", b, (0, 0.52), 0.66, 0.44, ["haut", "corps"], 26, 22, 0.009)
    p.ecrire()


def gomme():
    """Une gomme en pyjama : le bout rose fait la tête, l'étui de carton fait le costume."""
    p = Perso("gomme", {"corps": (None, (0, 0.10, 0), (0, 0.45, 0)), "haut": ("corps", (0, 0.50, 0), (0, 1.2, 0)), "brasG": ("corps", (0.47, 0.46, 0.04), (0.64, 0.34, 0.08)), "brasD": ("corps", (-0.47, 0.46, 0.04), (-0.64, 0.34, 0.08)),
                        "piedG": ("corps", (0.22, 0.12, 0.02), (0.24, 0.03, 0.2)), "piedD": ("corps", (-0.22, 0.12, 0.02), (-0.24, 0.03, 0.2))}, haut=1.3)
    z = ((-1.4, -.2, -1.2), (1.4, 2, 1.2))
    H = ["corps", "haut"]
    ros = lambda q: boite((0, 0.72, 0), (0.440, 0.520, 0.300), 0.20)(q @ rot(0, 0, 0))
    use = fondre(0.03, ros, symetrique(oeuf((0.16, 0.755, 0.235), (0.20, 0.145, 0.13))))                       # de bonnes joues
    p.piece("rose", "ff9fb0", onduler(use, 0.006, 7, 1), H, 0.022, 1900, 0.12, zone=z)
    p.piece("coin", "ffc2cc", garder(gonfler(use, 0.004), lambda q: 1.155 + 0.10 * np.sin(q[:, 0] * 6 + 1) - q[:, 1]), H, 0.020, 700, 0.12, zone=z, trait=0)     # le bout usé, plus pâle
    et = boite((0, 0.335, 0), (0.480, 0.235, 0.345), 0.115)
    p.piece("etui", "5b86e6", et, ["corps"], 0.022, 1300, 0.1, zone=z)
    p.piece("bande", "fff3df", garder(gonfler(et, 0.008), lambda q: np.abs(q[:, 1] - 0.345) - 0.062), ["corps"], 0.018, 900, 0.1, zone=z, trait=0)
    p.piece("bord", "4468c4", garder(gonfler(et, 0.012), lambda q: np.abs(q[:, 1] - 0.545) - 0.030), H, 0.018, 700, 0.05, zone=z)
    for (c, s) in (("G", 1), ("D", -1)):
        p.piece("bras", "ff9fb0", fondre(0.03, boudin((s * 0.45, 0.46, 0.04), (s * 0.60, 0.36, 0.08), 0.062, 0.062), boule((s * 0.62, 0.345, 0.09), 0.088)), ["bras" + c], 0.016, 420, zone=z)
        p.piece("pied", "ff8398", garder(oeuf((s * 0.235, 0.070, 0.075), (0.150, 0.088, 0.200)), lambda q: 0.004 - q[:, 1]), ["pied" + c], 0.016, 420, zone=z)
    frimousse(p, "visage", "ff9fb0", use, (0, 0.80), 0.70, 0.42, H, 26, 20, 0.010)
    p.ecrire()


def taillecrayon():
    """Un petit taille-crayon : le trou lui fait une grande bouche ronde, la lame une casquette, et un copeau une houppette."""
    p = Perso("taillecrayon", {"corps": (None, (0, 0.06, 0), (0, 0.4, 0)), "haut": ("corps", (0, 0.42, 0), (0, 0.8, 0)), "lame": ("haut", (0, 0.86, -0.22), (0, 0.90, 0.2)), "copeau": ("lame", (0, 0.92, -0.04), (0.06, 1.2, -0.1)),
                               "piedG": ("corps", (0.20, 0.12, 0.02), (0.21, 0.03, 0.16)), "piedD": ("corps", (-0.20, 0.12, 0.02), (-0.21, 0.03, 0.16))}, haut=1.25)
    z = ((-1.0, -.2, -1.0), (1.0, 1.7, 1.0))
    H = ["corps", "haut"]
    # le corps : un savon de métal, pincé sur les côtés pour les doigts
    pince = lambda q: np.hypot((np.abs(q[:, 0]) - 0.62) / 0.24, (q[:, 1] - 0.46) / 0.30) * 0.24 - 0.24
    b = ronger(boite((0, 0.47, 0), (0.440, 0.375, 0.330), 0.150), pince, 0.05)
    trou = lambda q: np.maximum(np.hypot(q[:, 0], (q[:, 1] - 0.335)) - (0.095 + 0.30 * np.clip(q[:, 2] - 0.10, 0, 0.3)), 0.02 - q[:, 2])
    c = ronger(b, trou, 0.02)
    p.piece("corps", "f7b733", c, H, 0.017, 3000, 0.12, zone=z)
    p.piece("bouche", "7a3f22", garder(boule((0, 0.335, 0.10), 0.185), lambda q: q[:, 2] - 0.16), H, 0.016, 500, 0.12, zone=z, trait=0)
    p.piece("levres", "fff3df", anneau((0, 0.335, 0.325), 0.180, 0.030, rot(90, 0, 0)), H, 0.013, 700, 0.12, zone=z)
    p.piece("stries", "e09a1e", symetrique(garder(gonfler(c, 0.008), lambda q: np.maximum(np.maximum(np.abs(np.mod(q[:, 1] - 0.02, 0.085) - 0.0425) - 0.017, np.abs(q[:, 1] - 0.46) - 0.19), np.maximum(0.28 - q[:, 0], np.abs(q[:, 2]) - 0.20)))), H, 0.014, 1000, 0.12, zone=z, trait=0)
    # la lame : une casquette d'acier, et sa vis
    lame = boite((0, 0.885, 0.045), (0.285, 0.022, 0.330), 0.018, rot(7, 0, 0))
    p.piece("lame", "cfd8e6", lame, ["lame"], 0.014, 500, 0.05, matiere="metal", zone=z)
    p.piece("vis", "f2553d", fondre(0.01, oeuf((0, 0.925, 0.03), (0.072, 0.034, 0.072)), boite((0, 0.952, 0.03), (0.050, 0.010, 0.013), 0.005)), ["lame"], 0.010, 420, 0.05, zone=z)
    # le copeau : un ruban de bois en tire-bouchon
    pts = [(0.03 + 0.075 * np.cos(a) * (1 - a / 30), 0.93 + 0.030 * a, -0.12 + 0.075 * np.sin(a) * (1 - a / 30)) for a in np.linspace(0, 9.4, 17)]
    p.piece("copeau", "f6d9a6", chemin(pts, list(np.linspace(0.030, 0.016, 17))), ["copeau"], 0.013, 900, 0.05, zone=z)
    p.piece("ourlet", "f2553d", chemin([(x * 1.0 + 0.012, y + 0.022, zz) for (x, y, zz) in pts], list(np.linspace(0.016, 0.008, 17))), ["copeau"], 0.010, 700, 0.05, zone=z, trait=0)
    for (c_, s) in (("G", 1), ("D", -1)):
        p.piece("pied", "e2712c", garder(oeuf((s * 0.215, 0.070, 0.060), (0.140, 0.095, 0.180)), lambda q: 0.004 - q[:, 1]), ["pied" + c_], 0.016, 420, zone=z)
    frimousse(p, "visage", "f7b733", b, (0, 0.665), 0.72, 0.30, H, 26, 18, 0.010)
    p.ecrire()


def buvard():
    """Une feuille de papier buvard : un coussin tout doux, un coin plié, deux petits pieds. Il prend la couleur de ce qu'il boit."""
    p = Perso("buvard", {"corps": (None, (0, 0.08, 0), (0, 0.40, 0)), "haut": ("corps", (0, 0.42, 0), (0, 0.95, 0)), "coin": ("haut", (0.26, 0.84, 0), (0.40, 0.98, 0.10)),
                         "brasG": ("corps", (0.36, 0.42, 0.02), (0.52, 0.30, 0.08)), "brasD": ("corps", (-0.36, 0.42, 0.02), (-0.52, 0.30, 0.08)),
                         "piedG": ("corps", (0.17, 0.12, 0.02), (0.18, 0.03, 0.16)), "piedD": ("corps", (-0.17, 0.12, 0.02), (-0.18, 0.03, 0.16))}, haut=1.1)
    z = ((-1.0, -.2, -1.0), (1.0, 1.5, 1.0))
    H = ["corps", "haut"]
    b = boite((0, 0.555, 0), (0.395, 0.435, 0.150), 0.140)
    b = fondre(0.05, b, oeuf((0, 0.50, 0.03), (0.33, 0.33, 0.185)))
    coupe = lambda q: (q[:, 0] + q[:, 1] - 1.165) * 0.707                                                      # le coin plié
    f = onduler(garder(b, coupe), 0.006, 13, 4)
    p.piece("papier", "ffffff", f, H, 0.017, 2400, 0.12, zone=z, matiere="teinte")
    p.piece("coin", "d9d2de", garder(boite((0.285, 0.880, 0.158), (0.115, 0.115, 0.024), 0.020), lambda q: (q[:, 0] + q[:, 1] - 1.160) * 0.707), ["coin", "haut"], 0.012, 420, 0.05, zone=z, matiere="teinte")
    # le bord dentelé d'une feuille arrachée du bloc
    dents = [boule((x, 0.985 - 0.008 * abs(k - 2), 0.0), 0.040) for k, x in enumerate(np.linspace(-0.30, 0.06, 5))]
    p.piece("dents", "ffffff", unir(*dents), ["haut"], 0.013, 600, 0.05, zone=z, matiere="teinte")
    for (c, s) in (("G", 1), ("D", -1)):
        p.piece("bras", "ffffff", fondre(0.03, boudin((s * 0.36, 0.42, 0.03), (s * 0.48, 0.33, 0.07), 0.050, 0.050), boule((s * 0.50, 0.315, 0.08), 0.070)), ["bras" + c], 0.014, 380, zone=z, matiere="teinte")
        p.piece("pied", "b86a7e", garder(oeuf((s * 0.180, 0.066, 0.065), (0.125, 0.080, 0.165)), lambda q: 0.004 - q[:, 1]), ["pied" + c], 0.015, 400, zone=z)
    frimousse(p, "visage", "ffffff", b, (0, 0.60), 0.62, 0.42, H, 24, 20, 0.009)
    p.ecrire()


def tampon():
    """Le Grand Buvard : un tampon de bureau à bascule. Une demi-lune de bois, un buvard tendu dessous, un gros bouton de laiton."""
    C = (0, 1.0, 0)
    p = Perso("tampon", {"corps": (None, C, (0, 1.4, 0)), "bouton": ("corps", (0, 1.08, 0), (0, 1.6, 0)), "coinG": ("corps", (1.03, 0.98, 0), (1.26, 1.18, 0)), "coinD": ("corps", (-1.03, 0.98, 0), (-1.26, 1.18, 0)),
                         "brasG": ("corps", (0.80, 0.74, 0.36), (0.98, 0.50, 0.52)), "brasD": ("corps", (-0.80, 0.74, 0.36), (-0.98, 0.50, 0.52))}, haut=1.7)
    z = ((-1.6, -.2, -1.0), (1.6, 2.0, 1.0))
    K = ["corps"]
    ray = lambda q: np.hypot(q[:, 0], q[:, 1] - 1.0)
    disque = lambda r, e, haut=1.0: lambda q: np.maximum(np.maximum(ray(q) - r, np.abs(q[:, 2]) - e), q[:, 1] - haut)
    # deux joues de bois, et l'âme entre les deux
    bois = lambda q: disque(0.985, 0.330)(q) - 0.035
    veine = lambda q: bois(q) - 0.006 * np.sin(26 * q[:, 1] + 5 * np.sin(2.3 * q[:, 0]) + 3 * q[:, 2])
    p.piece("bois", "c98a4c", veine, K, 0.028, 3000, 0.1, zone=z)
    jonc = lambda q: np.hypot(ray(q) - 0.875, np.abs(q[:, 2]) - 0.372) - 0.026
    p.piece("filet", "8a5233", garder(jonc, lambda q: q[:, 1] - 0.97), K, 0.018, 1700, 0.1, zone=z, trait=0)
    # le buvard : une bande qui fait tout le tour du ventre, et rebique aux deux bouts
    bande = lambda q: np.maximum(np.maximum(np.abs(ray(q) - 1.048) - 0.030, np.abs(q[:, 2]) - 0.430), q[:, 1] - 0.965) - 0.012
    p.piece("papier", "ffffff", bande, K, 0.024, 3000, 0.1, zone=z, matiere="teinte")
    for (c, s) in (("G", 1), ("D", -1)):
        rebique = [(s * (1.045 + 0.02 * np.sin(a * 0.5) + 0.155 * (1 - np.cos(a))), 0.945 + 0.155 * np.sin(a)) for a in np.linspace(0, 2.5, 13)]
        langue = lambda q, r_=rebique: np.maximum(chemin([(x, y, 0) for (x, y) in r_], [0.040] * len(r_))(q * np.array([1, 1, 0])), np.abs(q[:, 2]) - 0.415) - 0.008
        p.piece("coin", "e9e3ee", langue, ["coin" + c, "corps"], 0.022, 1000, 0.05, zone=z, matiere="teinte")
        p.piece("bras", "c98a4c", fondre(0.05, boudin((s * 0.78, 0.76, 0.36), (s * 0.93, 0.56, 0.49), 0.070, 0.074), boule((s * 0.96, 0.52, 0.52), 0.112)), ["bras" + c], 0.020, 520, zone=z)
    # ce qu'il a bu et n'a jamais rendu : des lignes d'écriture à l'envers, sur le papier
    lignes = []
    for i, zz in enumerate((-0.27, -0.09, 0.09, 0.27)):
        for (a0, a1) in (((-2.75, -2.05), (-1.9, -1.35), (-1.15, -0.45)) if i % 2 else ((-2.6, -1.8), (-1.6, -0.75), (-0.62, -0.36))):
            a = np.linspace(a0, a1, int(18 * (a1 - a0) / 0.5))
            lignes.append(chemin([(1.092 * np.cos(x), 1.0 + 1.092 * np.sin(x), zz + 0.036 * np.sin(x * 34 + i)) for x in a], [0.0105] * len(a)))
    p.piece("ecriture", "5a6ab8", unir(*lignes), K, 0.013, 5200, 0.05, zone=z, trait=0)
    # le plateau, ses deux vis, et le bouton
    p.piece("plateau", "8a5233", boite((0, 1.045, 0), (1.035, 0.055, 0.420), 0.045), K, 0.024, 1100, 0.05, zone=z)
    p.piece("socle", "ffcf4a", tour([(1.085, 0.250), (1.115, 0.235), (1.140, 0.130), (1.200, 0.095), (1.260, 0.105)]), ["bouton"], 0.016, 900, 0.05, zone=z, matiere="metal")
    p.piece("bouton", "f2553d", fondre(0.03, oeuf((0, 1.400, 0), (0.235, 0.185, 0.235)), boudin((0, 1.23, 0), (0, 1.30, 0), 0.105, 0.130)), ["bouton"], 0.018, 1100, 0.05, zone=z)
    p.piece("vis", "ffcf4a", symetrique(oeuf((0.72, 1.105, 0), (0.085, 0.040, 0.085))), K, 0.014, 420, 0.05, zone=z, matiere="metal")
    # une grande moustache de copeaux, roulée aux deux bouts
    p.piece("moustache", "7a4526", symetrique(fondre(0.02, chemin([(0.02, 0.500, 0.385), (0.10, 0.462, 0.415), (0.21, 0.440, 0.425), (0.32, 0.455, 0.420), (0.40, 0.505, 0.405), (0.415, 0.565, 0.398), (0.375, 0.590, 0.398), (0.345, 0.560, 0.400)],
                                                                 [0.040, 0.062, 0.062, 0.048, 0.034, 0.026, 0.021, 0.017]))), K, 0.012, 1500, 0.05, zone=z)
    frimousse(p, "visage", "c98a4c", bois, (0, 0.640), 1.16, 0.60, K, 30, 20, 0.014)
    p.ecrire()


def punaise():
    """Une punaise à dessin : un gros chapeau rond tout rouge, une pointe d'acier dessus, et de petits souliers."""
    p = Perso("punaise", {"corps": (None, (0, 0.10, 0), (0, 0.45, 0)), "haut": ("corps", (0, 0.45, 0), (0, 0.74, 0)), "pique": ("haut", (0, 0.76, 0), (0, 1.2, 0)),
                          "piedG": ("corps", (0.17, 0.12, 0.02), (0.18, 0.03, 0.14)), "piedD": ("corps", (-0.17, 0.12, 0.02), (-0.18, 0.03, 0.14))}, haut=1.25)
    z = ((-1.0, -.2, -1.0), (1.0, 1.7, 1.0))
    H = ["corps", "haut"]
    b = fondre(0.08, oeuf((0, 0.44, 0), (0.440, 0.335, 0.420)), oeuf((0, 0.60, 0), (0.300, 0.200, 0.290)))
    p.piece("corps", "ea4a5a", b, H, 0.018, 2200, 0.12, zone=z)
    p.piece("jupe", "c22f45", fondre(0.03, anneau((0, 0.225, 0), 0.360, 0.070), oeuf((0, 0.20, 0), (0.36, 0.075, 0.35))), ["corps"], 0.018, 1300, 0.08, zone=z)
    p.piece("reflet", "ff9c9c", garder(gonfler(b, 0.004), oeuf((0.20, 0.72, 0.10), (0.10, 0.06, 0.10), rot(0, 0, -28))), H, 0.012, 300, 0.08, zone=z, trait=0)
    p.piece("collier", "ffd45a", anneau((0, 0.775, 0), 0.105, 0.036), ["haut"], 0.012, 700, 0.05, zone=z)
    p.piece("pique", "dfe6f2", tour([(0.74, 0.098), (0.82, 0.088), (1.02, 0.052), (1.20, 0.010)]), ["pique"], 0.012, 700, 0.05, matiere="metal", zone=z)
    for (c, s) in (("G", 1), ("D", -1)):
        p.piece("pied", "7a2438", garder(oeuf((s * 0.175, 0.068, 0.060), (0.120, 0.082, 0.155)), lambda q: 0.004 - q[:, 1]), ["pied" + c], 0.015, 400, zone=z)
    frimousse(p, "visage", "ea4a5a", b, (0, 0.47), 0.70, 0.40, H, 26, 20, 0.008)
    p.ecrire()


# ------------------------------------------------------------------------------------------------ les nouveaux venus (lot 4)
def colle():
    """Un petit pot de colle d'écolier : tout rond, un couvercle de travers, de la colle qui déborde, et deux grands bras faits pour serrer."""
    p = Perso("colle", {"corps": (None, (0, 0.08, 0), (0, 0.38, 0)), "haut": ("corps", (0, 0.40, 0), (0, 0.72, 0)), "couvercle": ("haut", (0, 0.74, 0), (0.05, 1.05, 0)),
                        "brasG": ("corps", (0.33, 0.44, 0.04), (0.46, 0.38, 0.12)), "mainG": ("brasG", (0.47, 0.37, 0.13), (0.58, 0.33, 0.22)),
                        "brasD": ("corps", (-0.33, 0.44, 0.04), (-0.46, 0.38, 0.12)), "mainD": ("brasD", (-0.47, 0.37, 0.13), (-0.58, 0.33, 0.22)),
                        "piedG": ("corps", (0.15, 0.11, 0.02), (0.16, 0.03, 0.14)), "piedD": ("corps", (-0.15, 0.11, 0.02), (-0.16, 0.03, 0.14))}, haut=1.15)
    z = ((-1.0, -.2, -1.0), (1.0, 1.5, 1.0))
    H = ["corps", "haut"]
    b = fondre(0.05, oeuf((0, 0.36, 0), (0.385, 0.300, 0.370)), tour([(0.10, 0.26), (0.36, 0.33), (0.62, 0.30), (0.70, 0.26)]))
    p.piece("pot", "ffe9a8", b, H, 0.017, 2300, 0.12, zone=z)
    p.piece("col", "f6cf6a", fondre(0.02, anneau((0, 0.715, 0), 0.245, 0.040), anneau((0, 0.665, 0), 0.265, 0.030)), ["haut"], 0.014, 900, 0.05, zone=z)
    # l'étiquette : un cœur, dans le dos (devant, c'est son visage)
    p.piece("etiquette", "e2574c", garder(gonfler(b, 0.010), lambda q: np.maximum(np.maximum(np.abs(q[:, 1] - 0.37) - 0.125, np.abs(q[:, 0]) - 0.24), q[:, 2])), H, 0.014, 700, 0.12, zone=z, trait=0)
    coeur = lambda q: np.min([np.hypot(q[:, 0] - s * 0.042, q[:, 1] - 0.405) - 0.050 for s in (-1, 1)] + [np.maximum(np.abs(q[:, 0]) * 0.80 + np.abs(q[:, 1] - 0.355) * 0.80 - 0.072, q[:, 1] - 0.41)], axis=0)
    p.piece("coeur", "fffaf0", garder(gonfler(b, 0.017), lambda q: np.maximum(coeur(q), q[:, 2])), H, 0.010, 420, 0.12, zone=z, trait=0)
    # la colle : elle coule du col, en grosses larmes
    larmes = [boule((0, 0.735, 0), 0.215)]
    for (a, l, r) in ((-0.9, 0.17, 0.046), (-0.25, 0.09, 0.040), (1.15, 0.22, 0.050), (2.2, 0.12, 0.044), (3.3, 0.24, 0.050), (4.3, 0.14, 0.042)):
        x, zz = np.sin(a), np.cos(a)
        larmes.append(fondre(0.03, boudin((x * 0.24, 0.735, zz * 0.24), (x * 0.325, 0.70 - l, zz * 0.325), r * 0.86, r), boule((x * 0.332, 0.695 - l, zz * 0.332), r * 1.12)))
    p.piece("colle", "ffffff", fondre(0.035, *larmes), H, 0.013, 2100, 0.10, zone=z)
    # le couvercle, avec son pinceau : on ne l'a jamais bien refermé
    M = rot(6, 0, -13)
    dans = lambda f: (lambda q: f((q - V(0.045, 0.86, -0.01)) @ M))
    p.piece("couvercle", "f0634e", dans(fondre(0.03, tour([(-0.085, 0.235), (0.045, 0.225), (0.085, 0.170)], plis=18, creux=0.007), oeuf((0, 0.145, 0), (0.080, 0.085, 0.080)))), ["couvercle"], 0.013, 1500, 0.05, zone=z)
    for (c, s) in (("G", 1), ("D", -1)):
        bras = fondre(0.03, chemin([(s * 0.31, 0.44, 0.05), (s * 0.40, 0.40, 0.09), (s * 0.48, 0.37, 0.14)], [0.062, 0.050, 0.052]), oeuf((s * 0.545, 0.345, 0.195), (0.092, 0.080, 0.092)),
                      boule((s * 0.500, 0.300, 0.250), 0.036), boule((s * 0.590, 0.290, 0.225), 0.034))
        p.piece("bras", "ffffff", bras, ["corps", "bras" + c, "main" + c], 0.013, 900, 0.05, zone=z)
        p.piece("pied", "f0634e", garder(oeuf((s * 0.160, 0.066, 0.055), (0.120, 0.082, 0.160)), lambda q: 0.004 - q[:, 1]), ["pied" + c], 0.015, 400, zone=z)
    frimousse(p, "visage", "ffe9a8", b, (0, 0.385), 0.60, 0.40, H, 26, 20, 0.010)
    p.ecrire()


def faufil():
    """Le Faufil, quand on l'éclaire : une pelote de fil noir pas plus grosse qu'une pomme, deux yeux immenses, et un bout de fil qui traîne."""
    os_ = {"corps": (None, (0, 0.10, 0), (0, 0.30, 0)), "oreilleG": ("corps", (0.09, 0.34, 0), (0.15, 0.50, -0.02)), "oreilleD": ("corps", (-0.09, 0.34, 0), (-0.15, 0.50, -0.02)),
           "piedG": ("corps", (0.075, 0.07, 0.01), (0.08, 0.02, 0.08)), "piedD": ("corps", (-0.075, 0.07, 0.01), (-0.08, 0.02, 0.08))}
    fil = [(0, 0.17, -0.17), (0.02, 0.10, -0.27), (-0.03, 0.05, -0.38), (0.04, 0.05, -0.50), (-0.03, 0.09, -0.61)]
    for k in range(4):
        os_["fil%d" % k] = ("corps" if k == 0 else "fil%d" % (k - 1), fil[k], fil[k + 1])
    p = Perso("faufil", os_, haut=0.55)
    z = ((-0.5, -.1, -0.8), (0.5, 0.8, 0.5))
    b = oeuf((0, 0.215, 0), (0.205, 0.180, 0.195))
    pelote = lambda q: b(q) - 0.010 * np.abs(np.sin(34 * (q[:, 1] + 0.5 * q[:, 0]) + 2.0 * np.sin(5 * q[:, 0] + 4 * q[:, 2]))) - 0.004
    p.piece("pelote", "4b4378", pelote, ["corps"], 0.0075, 3000, 0.04, zone=z)
    p.piece("tours", "7a70b0", garder(gonfler(pelote, 0.004), unir(*[lambda q, k=k: np.abs(q[:, 1] * np.cos(k) + q[:, 0] * np.sin(k) - 0.24 * np.cos(k) - 0.02) - 0.008 for k in (0.75, -0.9)])), ["corps"], 0.008, 900, 0.04, zone=z, trait=0)
    for (c, s) in (("G", 1), ("D", -1)):
        p.piece("oreille", "4b4378", chemin([(s * 0.085, 0.35, 0), (s * 0.125, 0.44, -0.01), (s * 0.165, 0.485, -0.03)], [0.040, 0.034, 0.012]), ["corps", "oreille" + c], 0.008, 420, 0.03, zone=z)
        p.piece("pied", "7a70b0", garder(oeuf((s * 0.078, 0.034, 0.030), (0.052, 0.040, 0.072)), lambda q: 0.002 - q[:, 1]), ["pied" + c], 0.008, 260, zone=z)
    p.piece("fil", "7a70b0", chemin(fil, [0.022, 0.018, 0.016, 0.015, 0.014]), ["corps"] + ["fil%d" % k for k in range(4)], 0.007, 700, 0.03, zone=z)
    frimousse(p, "visage", "4b4378", pelote, (0, 0.215), 0.34, 0.25, ["corps"], 24, 18, 0.007, 0.04)
    p.ecrire()


def cameleon():
    """Un caméléon de carton découpé : des attaches parisiennes aux épaules, une crête en dents de scie, une queue qui s'enroule."""
    os_ = {"corps": (None, (0, 0.34, -0.12), (0, 0.40, 0.15)), "tete": ("corps", (0, 0.50, 0.24), (0, 0.62, 0.52)), "queue0": ("corps", (0, 0.40, -0.40), (0, 0.44, -0.62)), "queue1": ("queue0", (0, 0.44, -0.62), (0, 0.62, -0.80)),
           "langue": ("tete", (0, 0.47, 0.58), (0, 0.47, 0.70))}
    for (c, s) in (("G", 1), ("D", -1)):
        os_["patteA" + c] = ("corps", (s * 0.205, 0.33, 0.14), (s * 0.26, 0.03, 0.20))
        os_["patteB" + c] = ("corps", (s * 0.205, 0.33, -0.26), (s * 0.26, 0.03, -0.24))
    p = Perso("cameleon", os_, haut=0.95)
    z = ((-0.8, -.1, -1.2), (0.8, 1.3, 1.0))
    # le carton : des formes découpées, un peu épaisses, aux bords francs
    plat = lambda f, e: (lambda q: np.maximum(f(q), np.abs(q[:, 0]) - e) - 0.014)
    dos = lambda q: np.hypot((q[:, 2] + 0.07) / 0.47, (q[:, 1] - 0.405) / 0.215) * 0.215 - 0.215
    corps = plat(dos, 0.185)
    canne = lambda f: (lambda q: f(q) - 0.0055 * np.sin(q[:, 2] * 95))                                          # le carton ondulé
    p.piece("corps", "ffffff", canne(corps), ["corps"], 0.015, 2600, 0.08, zone=z, matiere="teinte")
    dents = [(-0.44 + 0.105 * k, 0.60 + 0.055 * np.sin(np.pi * (k + 0.5) / 7)) for k in range(7)]
    crete = lambda q: np.min([np.maximum(np.abs(q[:, 2] - a) * 1.25 + (q[:, 1] - h - 0.055), h - 0.10 - q[:, 1]) for (a, h) in dents], axis=0)
    p.piece("crete", "e2d8cc", plat(crete, 0.030), ["corps"], 0.012, 900, 0.05, zone=z, matiere="teinte")
    crane = fondre(0.05, oeuf((0, 0.575, 0.42), (0.225, 0.190, 0.215)), oeuf((0, 0.520, 0.55), (0.175, 0.110, 0.130)))
    casque = lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) - 0.030, np.hypot(q[:, 2] - 0.30, q[:, 1] - 0.70) - 0.165), 0.60 - q[:, 1]) - 0.014
    p.piece("tete", "ffffff", fondre(0.02, crane, casque), ["tete"], 0.014, 2000, 0.05, zone=z, matiere="teinte")
    a = np.linspace(0, 4.9, 22)
    sp = [(0, 0.41, -0.40), (0, 0.42, -0.52)] + [(0, 0.635 - (0.215 - 0.033 * t) * np.cos(t), -0.60 - (0.215 - 0.033 * t) * np.sin(t)) for t in a]
    p.piece("queue", "ffffff", chemin(sp, list(np.linspace(0.085, 0.034, len(sp)))), ["corps", "queue0", "queue1"], 0.013, 1700, 0.06, zone=z, matiere="teinte")
    for (c, s) in (("G", 1), ("D", -1)):
        for (n, zz) in (("A", 0.14), ("B", -0.26)):
            f = lambda q, s=s, zz=zz: np.maximum(fondre(0.02, boudin((0, 0.35, zz), (0, 0.17, zz + 0.05), 0.085, 0.056), boudin((0, 0.17, zz + 0.05), (0, 0.035, zz + 0.005), 0.054, 0.046),
                                                        oeuf((0, 0.035, zz + 0.045), (0.05, 0.040, 0.095)))(q * V(0, 1, 1)), np.abs(q[:, 0] - s * 0.232) - 0.024) - 0.010
            p.piece("patte", "e9e0d4", f, ["patte" + n + c], 0.012, 620, 0.04, zone=z, matiere="teinte")
            p.piece("attache", "ffcf4a", oeuf((s * 0.268, 0.335, zz), (0.020, 0.036, 0.036)), ["patte" + n + c], 0.009, 260, 0.04, zone=z, matiere="metal")
    p.piece("langue", "ff7f8f", fondre(0.02, boudin((0, 0.470, 0.55), (0, 0.470, 0.66), 0.030, 0.034), boule((0, 0.470, 0.68), 0.050)), ["langue"], 0.010, 420, 0.03, zone=z)
    frimousse(p, "visage", "ffffff", crane, (0, 0.585), 0.42, 0.26, ["tete"], 24, 18, 0.008, 0.05)
    p.ecrire()


def agrafeuse():
    """Une agrafeuse de bureau : une grande mâchoire qui claque, le bec en avant, deux pattes de grenouille derrière."""
    os_ = {"corps": (None, (0, 0.16, 0), (0, 0.30, 0)), "bec": ("corps", (0, 0.40, -0.44), (0, 0.52, 0.50)), "ressort": ("corps", (0, 0.26, -0.10), (0, 0.42, -0.10)),
           "piedG": ("corps", (0.24, 0.16, -0.20), (0.32, 0.03, -0.05)), "piedD": ("corps", (-0.24, 0.16, -0.20), (-0.32, 0.03, -0.05)),
           "pattG": ("corps", (0.16, 0.12, 0.36), (0.18, 0.02, 0.46)), "pattD": ("corps", (-0.16, 0.12, 0.36), (-0.18, 0.02, 0.46))}
    p = Perso("agrafeuse", os_, haut=1.05)
    z = ((-0.9, -.1, -1.0), (0.9, 1.3, 1.1))
    socle = boite((0, 0.185, 0.02), (0.185, 0.055, 0.560), 0.050)
    p.piece("socle", "cf4a42", socle, ["corps"], 0.016, 1100, 0.05, zone=z)
    p.piece("enclume", "dfe6f2", fondre(0.01, boite((0, 0.245, 0.44), (0.110, 0.014, 0.090), 0.012), boite((0, 0.245, 0.10), (0.050, 0.010, 0.300), 0.010)), ["corps"], 0.011, 700, 0.04, zone=z, matiere="metal")
    # la mâchoire du haut : un long dos rond, et le bec qui porte le visage
    dos = fondre(0.06, chemin([(0, 0.415, -0.42), (0, 0.560, -0.16), (0, 0.590, 0.16)], [0.135, 0.185, 0.195]), oeuf((0, 0.560, 0.330), (0.255, 0.215, 0.220)))
    haut = garder(dos, lambda q: 0.355 - q[:, 1])
    p.piece("bec", "f2635a", haut, ["bec"], 0.017, 2700, 0.06, zone=z)
    p.piece("bande", "fff0dc", garder(gonfler(dos, 0.006), lambda q: np.maximum(np.abs(q[:, 0]) - 0.045, np.maximum(0.52 - q[:, 1], q[:, 2] - 0.36))), ["bec"], 0.014, 700, 0.06, zone=z, trait=0)
    p.piece("machoire", "dfe6f2", fondre(0.01, boite((0, 0.360, 0.05), (0.100, 0.032, 0.440), 0.020), boite((0, 0.345, 0.47), (0.118, 0.045, 0.050), 0.018)), ["bec"], 0.013, 800, 0.04, zone=z, matiere="metal")
    p.piece("axe", "ffcf4a", symetrique(oeuf((0.165, 0.400, -0.44), (0.040, 0.066, 0.066))), ["corps"], 0.011, 420, 0.04, zone=z, matiere="metal")
    p.piece("montant", "cf4a42", symetrique(boite((0.130, 0.300, -0.44), (0.026, 0.125, 0.080), 0.024)), ["corps"], 0.013, 600, 0.04, zone=z)
    h = np.linspace(0, 1, 40)
    p.piece("ressort", "b8c2d4", chemin([(0.050 * np.cos(a * 25), 0.24 + 0.13 * a, -0.16 + 0.050 * np.sin(a * 25)) for a in h], [0.012] * 40), ["ressort"], 0.008, 900, 0.03, zone=z, matiere="metal")
    for (c, s) in (("G", 1), ("D", -1)):
        p.piece("cuisse", "cf4a42", fondre(0.03, oeuf((s * 0.250, 0.150, -0.190), (0.095, 0.115, 0.165)), garder(oeuf((s * 0.300, 0.045, -0.050), (0.105, 0.055, 0.165)), lambda q: 0.004 - q[:, 1])), ["pied" + c], 0.015, 700, zone=z)
        p.piece("patte", "cf4a42", garder(oeuf((s * 0.180, 0.060, 0.400), (0.085, 0.075, 0.120)), lambda q: 0.004 - q[:, 1]), ["patt" + c], 0.014, 360, zone=z)
    frimousse(p, "visage", "f2635a", dos, (0, 0.590), 0.44, 0.27, ["bec"], 24, 18, 0.009, 0.06)
    p.ecrire()


def adhesif():
    """Un rouleau de ruban adhésif, et celui qui vit dedans : le petit cœur de carton regarde par le trou, pendant que le rouleau tourne autour de lui."""
    C = (0, 0.55, 0)
    os_ = {"corps": (None, C, (0, 0.75, 0)), "roue": ("corps", C, (0, 1.0, 0)), "piedG": ("corps", (0.09, 0.40, 0.12), (0.10, 0.28, 0.20)), "piedD": ("corps", (-0.09, 0.40, 0.12), (-0.10, 0.28, 0.20)),
           "brasG": ("corps", (0.17, 0.53, 0.14), (0.27, 0.50, 0.24)), "brasD": ("corps", (-0.17, 0.53, 0.14), (-0.27, 0.50, 0.24))}
    p = Perso("adhesif", os_, haut=1.15)
    z = ((-0.9, -.2, -0.8), (0.9, 1.4, 0.8))
    ray = lambda q: np.hypot(q[:, 1] - 0.55, q[:, 0])
    couronne = lambda r0, r1, e: (lambda q: np.maximum(np.maximum(ray(q) - r1, r0 - ray(q)), np.abs(q[:, 2]) - e) - 0.012)
    p.piece("ruban", "f3c26a", couronne(0.365, 0.530, 0.150), ["roue"], 0.017, 2600, 0.05, zone=z)
    p.piece("tranche", "ffdf9c", unir(*[lambda q, r=r: np.hypot(ray(q) - r, np.abs(q[:, 2]) - 0.163) - 0.011 for r in (0.405, 0.455, 0.505)]), ["roue"], 0.010, 2400, 0.05, zone=z, trait=0)
    p.piece("mandrin", "b98650", couronne(0.325, 0.358, 0.165), ["roue"], 0.013, 1500, 0.05, zone=z)
    bout = lambda q: np.maximum(np.abs(np.hypot(q[:, 1] - 0.55, q[:, 0]) - 0.555 - 0.10 * np.clip(q[:, 0], 0, 1)), np.maximum(np.abs(q[:, 2]) - 0.15, np.maximum(0.0 - q[:, 0], 0.80 - q[:, 1]))) - 0.012       # le bout décollé, qui rebique
    p.piece("bout", "ffe9b8", bout, ["roue"], 0.013, 700, 0.05, zone=z)
    # celui du milieu : un bout de carton tout rond, qui se penche dehors
    b = oeuf((0, 0.565, 0.075), (0.245, 0.240, 0.215))
    p.piece("coeur", "d8a468", b, ["corps"], 0.013, 1300, 0.05, zone=z)
    p.piece("touffe", "b98650", chemin([(0, 0.78, 0.14), (0.02, 0.835, 0.17), (0.07, 0.85, 0.21)], [0.030, 0.022, 0.012]), ["corps"], 0.009, 260, 0.03, zone=z)
    for (c, s) in (("G", 1), ("D", -1)):
        p.piece("bras", "b98650", fondre(0.02, boudin((s * 0.18, 0.50, 0.14), (s * 0.265, 0.475, 0.235), 0.034, 0.034), boule((s * 0.285, 0.468, 0.255), 0.052)), ["bras" + c], 0.010, 340, zone=z)
        p.piece("pied", "8a5a34", fondre(0.02, boudin((s * 0.09, 0.40, 0.13), (s * 0.095, 0.30, 0.20), 0.032, 0.032), oeuf((s * 0.10, 0.275, 0.235), (0.056, 0.046, 0.078))), ["pied" + c], 0.010, 340, zone=z)
    frimousse(p, "visage", "d8a468", b, (0, 0.580), 0.42, 0.32, ["corps"], 24, 20, 0.008, 0.05)
    p.ecrire()


def plume():
    """Un oiseau en papier plié : des facettes franches, une grosse tête, de grands yeux."""
    os_ = {"corps": (None, (0, 0, 0), (0, 0, 0.01)), "tete": ("corps", (0, 0.05, 0.07), (0, 0.16, 0.12)), "aileG": ("corps", (0.05, 0.03, 0), (0.35, 0.07, -0.02)),
           "aileD": ("corps", (-0.05, 0.03, 0), (-0.35, 0.07, -0.02)), "queue": ("corps", (0, 0.02, -0.12), (0, 0.08, -0.30))}
    p = Perso("plume", os_, haut=0.4)

    def plis(nom, couleur, tris, o, matiere="papier"):
        v, n, t = [], [], []
        for a, b, c in tris:
            a, b, c = V(*a), V(*b), V(*c)
            m = np.cross(b - a, c - a)
            m = m / np.linalg.norm(m)
            k = len(v)
            v += [a, b, c, a - m * 0.004, c - m * 0.004, b - m * 0.004]
            n += [m] * 3 + [-m] * 3
            t += [[k, k + 2, k + 1], [k + 3, k + 5, k + 4]]
        p.brut(nom, couleur, np.array(v), np.array(n), np.array(t), o, 0.02, matiere, 0.6)

    def gemme(nom, couleur, c, r, etages, n, o, tourne=0.0):
        """Une boule à facettes : etages = [(hauteur, rayon)...] entre deux pointes."""
        c, r = V(*c), V(*r)
        an = lambda k, i: 2 * np.pi * (k + 0.5 * (i % 2)) / n + tourne
        P = [[c + r * V(q * np.sin(an(k, i)), y, q * np.cos(an(k, i))) for k in range(n)] for i, (y, q) in enumerate(etages)]
        bas, haut = c + r * V(0, -1, 0), c + r * V(0, 1, 0)
        T = [(bas, P[0][(k + 1) % n], P[0][k]) for k in range(n)] + [(haut, P[-1][k], P[-1][(k + 1) % n]) for k in range(n)]
        for i in range(len(P) - 1):
            for k in range(n):
                a, b = P[i][k], P[i][(k + 1) % n]
                if i % 2 == 0:
                    d, e = P[i + 1][k], P[i + 1][(k - 1) % n]
                    T += [(a, b, d), (a, d, e)]
                else:
                    d, e = P[i + 1][(k + 1) % n], P[i + 1][k]
                    T += [(a, b, d), (a, d, e)]
        plis(nom, couleur, T, o)
    gemme("corps", "fffaf0", (0, 0.0, -0.02), (0.085, 0.080, 0.115), [(-0.45, 0.85), (0.35, 0.90)], 6, ["corps"])
    gemme("tete", "fffaf0", (0, 0.135, 0.075), (0.112, 0.104, 0.108), [(-0.55, 0.80), (0.05, 1.0), (0.62, 0.74)], 7, ["tete"])
    plis("huppe", "f2553d", [((0.0, 0.225, 0.09), (0.012, 0.325, 0.045), (0.0, 0.225, 0.03)), ((0.0, 0.222, 0.06), (-0.012, 0.300, -0.015), (0.0, 0.215, 0.0))], ["tete"])
    A, B, C, D, E = (0.036, 0.118, 0.170), (-0.036, 0.118, 0.170), (0, 0.142, 0.176), (0, 0.088, 0.170), (0, 0.108, 0.250)
    plis("bec", "ffcb3d", [(A, E, C), (B, C, E), (A, D, E), (B, E, D)], ["tete"])
    for (o, s) in (("aileG", 1), ("aileD", -1)):
        P0, P1, P2, P3 = (s * 0.05, 0.040, 0.075), (s * 0.05, 0.025, -0.09), (s * 0.23, 0.095, -0.03), (s * 0.40, 0.055, -0.13)
        plis("aile", "eaf3fb", [(P0, P2, P1), (P1, P2, P3)] if s > 0 else [(P0, P1, P2), (P1, P3, P2)], [o])
    plis("queue", "f2553d", [((0, 0.02, -0.10), (0.085, 0.10, -0.28), (0, 0.045, -0.24)), ((0, 0.02, -0.10), (0, 0.045, -0.24), (-0.085, 0.10, -0.28))], ["queue"])
    z = ((-.2, 0, 0), (.2, .3, .3))
    for s in (1, -1):
        p.piece("oeil", "2a2038", oeuf((s * 0.060, 0.158, 0.156), (0.021, 0.030, 0.016), rot(0, s * 20, 0)), ["tete"], 0.005, 140, trait=0, zone=z)
        p.piece("eclat_oeil", "ffffff", boule((s * 0.057, 0.171, 0.172), 0.0085), ["tete"], 0.0035, 60, trait=0, zone=z)
        p.piece("joue", "ffb0a8", oeuf((s * 0.082, 0.120, 0.146), (0.018, 0.012, 0.010), rot(0, s * 34, 0)), ["tete"], 0.004, 90, trait=0, zone=z)
    p.ecrire()


# ------------------------------------------------------------------------------------------------ le décor sculpté
def decor():
    SEUL = {"corps": (None, (0, 0, 0), (0, 1, 0))}
    O = ["corps"]
    z = ((-3.2, -.4, -3.2), (3.2, 7, 3.2))
    def feuillage(p, nom, couleur, ton, v, nr, ou, nb, taille, g):    # des feuilles qui dépassent
        L = []
        for i in g.choice(ou, min(len(ou), nb), replace=False):
            sens = np.array([0, 1.0, 0]) + 0.9 * nr[i] + g.normal(0, 0.55, 3)
            u = g.uniform(*taille)
            L.append((v[i] + (nr[i] * 0.33 + sens * 0.18) * u, nr[i] + 0.25 * g.normal(0, 1, 3), sens, FEUILLE * (1, u), 0.2 * u))
        vl, nl, tl = lentilles(L)
        p.brut(nom, couleur, vl, nl, tl, O, matiere="feuilles", trait=0.55, fonce=ton(vl))
    for nom, graine, verts in (("arbre_a", 1, ("5d9c33", "79b93e", "9ccf52")), ("arbre_b", 7, ("3f8a4a", "57a552", "85c264"))):
        g = np.random.default_rng(graine)
        p = Perso(nom, SEUL, haut=6)
        tr = fondre(0.18, chemin([(0, -0.2, 0), (0.05, 1.2, 0.0), (-0.08, 2.4, 0.05), (0.05, 3.4, 0)], [0.42, 0.26, 0.21, 0.12]),
                    chemin([(0, 1.7, 0.02), (0.55, 2.5, 0.15), (0.95, 3.1, 0.2)], [0.14, 0.12, 0.08]), chemin([(-0.03, 2.0, 0.03), (-0.6, 2.7, -0.2), (-0.9, 3.2, -0.3)], [0.12, 0.1, 0.07]),
                    *[chemin([(0, 0.35, 0), (0.62 * np.cos(a), 0.02, 0.62 * np.sin(a)), (0.95 * np.cos(a), -0.15, 0.95 * np.sin(a))], [0.24, 0.12, 0.05]) for a in (0.3, 1.9, 3.4, 5.0)])
        p.piece("tronc", "8a5a3c", onduler(tr, 0.02, 7, graine), O, 0.045, 900, zone=z)
        for k, (vert, y0, nb, r) in enumerate(((verts[0], 3.0, 8, 0.85), (verts[1], 3.75, 7, 0.82), (verts[2], 4.65, 5, 0.66))):
            b = [oeuf((0, y0 + 0.1, 0), (1.35 - 0.28 * k, 0.75, 1.35 - 0.28 * k))]
            for i in range(nb):
                a = 6.283 * i / nb + graine + k
                d = 1.28 - 0.30 * k + g.uniform(-0.15, 0.15)
                b.append(oeuf((d * np.cos(a), y0 + g.uniform(-0.18, 0.22), d * np.sin(a)), (r, r * 0.80, r)))
            f = fondre(0.12, *b)
            p.piece("feuilles", vert, onduler(onduler(f, 0.045, 5.5, k), 0.028, 13, k + 5), O, 0.07, 2100, zone=z, matiere="feuilles", trait=1.0)
            v, nr = p.pieces[-1]["v"], p.pieces[-1]["n"]
            feuillage(p, "feuilles_%d" % k, vert, lambda q: ("d8ee7a", np.full(len(q), 0.18)), v, nr, np.flatnonzero((nr[:, 1] > -0.35) & (np.hypot(v[:, 0], v[:, 2]) > 0.55 - 0.1 * k)), (46, 38, 30)[k], (0.12, 0.19), g)
        p.ecrire()
    def buisson(nom, boules, graine, nb, fleurs=()):
        p = Perso(nom, SEUL, haut=1)
        g = np.random.default_rng(graine)
        haut_ = max(c[1] + r[1] for c, r in boules)
        for k, (c, r) in enumerate(boules):                         # chaque boule garde son contour : on lit des touffes, pas une bosse
            f = onduler(onduler(oeuf(c, r), 0.035, 7, graine + k), 0.018, 15, k)
            v, nr, t_ = mailler(f, 0.05, 620, z)
            ton = lambda q: [("2f6f42", 0.80 * (1 - np.clip(q[:, 1] / (0.55 * haut_), 0, 1)) ** 1.2), ("a9d45a", 0.70 * np.clip((q[:, 1] - 0.45 * haut_) / (0.55 * haut_), 0, 1))]
            p.brut("touffe%d" % k, "5fa53c", v, nr, t_, O, matiere="feuilles", fonce=ton(v))
            dehors = np.all([oeuf(*o)(v) > 0.05 for j, o in enumerate(boules) if j != k] or [np.ones(len(v), bool)], axis=0) & (v[:, 1] > 0.10) & (nr[:, 1] > -0.2)
            q = np.flatnonzero(dehors)
            feuillage(p, "feuille%d" % k, "74b844", ton, v, nr, q, max(4, int(nb * r[0] * r[1])), (0.070, 0.110), g)
            if fleurs:
                L, C = [], []
                for i in g.choice(q[v[q, 1] > 0.3 * haut_], fleurs[2], replace=False):
                    a, u = g.normal(0, 1, 3), g.uniform(0.085, 0.115)
                    m = nr[i] + np.array([0, 0.3, 0])
                    L.append((v[i] + nr[i] * 0.06, m, a, PETALES * (1, u), 0.018))
                    C.append((v[i] + nr[i] * 0.075, m, a, COEUR * (1, u), 0.028))
                p.brut("fleur%d" % k, fleurs[0], *lentilles(L), O, trait=0.5)
                p.brut("coeur%d" % k, fleurs[1], *lentilles(C), O, trait=0)
        p.ecrire()
    buisson("buisson", [((0.0, 0.42, -0.05), (0.62, 0.56, 0.56)), ((0.58, 0.27, 0.12), (0.44, 0.38, 0.42)), ((-0.56, 0.24, 0.10), (0.42, 0.34, 0.40)), ((0.10, 0.20, 0.50), (0.40, 0.30, 0.34))], 3, 118)
    buisson("buisson_b", [((-0.18, 0.40, 0.0), (0.56, 0.52, 0.52)), ((0.44, 0.30, 0.16), (0.46, 0.42, 0.44)), ((-0.10, 0.18, 0.48), (0.38, 0.28, 0.32))], 9, 95, ("f7c6d4", "ffd45a", 7))
    buisson("buisson_c", [((0.40, 0.22, 0.02), (0.58, 0.34, 0.46)), ((-0.42, 0.26, -0.04), (0.60, 0.40, 0.48)), ((-0.98, 0.13, 0.14), (0.34, 0.23, 0.32)), ((0.0, 0.14, 0.42), (0.42, 0.23, 0.30))], 5, 125)
    # des pierres à facettes usées, plus sombres au pied, plus claires sur les arêtes ; la mousse coule du dessus
    def pierres(nom, base, sombre, clair, blocs, mousse=None, haut=1):
        p = Perso(nom, SEUL, haut=haut, coques=[])                 # coques : les points extrêmes de chaque pierre, pour la collision
        k_ = np.arange(42) + 0.5
        loin = np.stack([np.cos(k_ * 10.166) * np.sin(np.arccos(1 - k_ / 21)), 1 - k_ / 21, np.sin(k_ * 10.166) * np.sin(np.arccos(1 - k_ / 21))], 1)
        for n, (c, r, gr, et) in enumerate(blocs):
            f = caillou(c, r, gr, etire=et)
            g_ = onduler(f, 0.012 * r, 5.0 / r, gr)
            v, nr, t_ = mailler(g_, 0.045 * max(r, 0.5), int(900 * r) + 160, z)
            if r > 0.3:
                p.infos["coques"].append([[round(float(x), 3) for x in v[q]] for q in sorted(set((v @ loin.T).argmax(0).tolist()))])
            y = np.clip((v[:, 1] - (c[1] - r * et[1])) / (2 * r * et[1]), 0, 1)
            p.brut("pierre%d" % n, base, v, nr, t_, O, fonce=[(sombre, 0.85 * (1 - np.clip(y / 0.55, 0, 1)) ** 1.3), (clair, np.clip(f.arete(v), 0, 1) * (0.25 + 0.55 * y)), (clair, 0.45 * np.clip(nr[:, 1], 0, 1) ** 3)])
            if mousse and n < mousse[2]:
                h = c[1] + r * et[1] * 0.42
                bord = lambda q, h=h, c=c, r=r, gr=gr: h + r * (0.09 * np.sin(np.arctan2(q[:, 2] - c[2], q[:, 0] - c[0]) * 4 + gr) + 0.045 * np.sin(np.arctan2(q[:, 2] - c[2], q[:, 0] - c[0]) * 7 + gr * 2)) - q[:, 1]
                fm = onduler(lambda q, f=f: 0.035 * np.logaddexp((f(q) - 0.075) / 0.035, bord(q) * 0.6 / 0.035), 0.010, 9, gr + 3)      # (un bourrelet rond au bord)
                v, nr, t_ = mailler(fm, 0.034 * max(r, 0.5), int(1000 * r) + 160, z)
                p.brut("mousse%d" % n, mousse[0], v, nr, t_, O, matiere="feuilles", trait=0.8, fonce=(mousse[1], np.clip((v[:, 1] - h) / (0.6 * r * et[1]), 0, 1)))
        return p
    MO = ("5c9440", "93c25a")
    pierres("rocher", "958b8c", "5f5a78", "d0c5b4", [((0, 0.26, 0), 0.72, 3, (1.05, 0.80, 0.92)), ((0.78, 0.10, 0.34), 0.34, 8, (1, 0.85, 1)), ((-0.62, 0.06, 0.52), 0.22, 5, (1, 0.8, 1))], MO + (1,)).ecrire()
    pierres("rocher_b", "958b8c", "5f5a78", "d0c5b4", [((-0.22, 0.42, -0.05), 0.70, 11, (0.80, 1.12, 0.78)), ((0.50, 0.16, 0.18), 0.48, 4, (1, 0.86, 0.95)), ((0.12, 0.05, 0.66), 0.24, 9, (1.1, 0.8, 1))], MO + (2,)).ecrire()
    pierres("rocher_c", "958b8c", "5f5a78", "d0c5b4", [((0.05, 0.16, 0), 0.74, 21, (1.18, 0.56, 1.0)), ((-0.18, 0.62, 0.02), 0.40, 14, (1.15, 0.62, 1.0)), ((0.88, 0.04, -0.30), 0.22, 2, (1, 0.8, 1))]).ecrire()
    p = Perso("lanterne", SEUL, haut=4)
    fer = unir(tour([(-0.05, 0.26), (0.1, 0.26), (0.2, 0.16), (0.3, 0.10)]), boudin((0, 0.2, 0), (0, 2.75, 0), 0.055, 0.045), tour([(0.9, 0.08), (0.97, 0.10), (1.04, 0.08)]),
               tour([(2.72, 0.10), (2.78, 0.20), (2.82, 0.21)]), tour([(3.36, 0.30), (3.40, 0.29), (3.58, 0.12), (3.66, 0.05), (3.74, 0.06), (3.80, 0.02)]),
               *[boudin((0.19 * np.cos(a), 2.8, 0.19 * np.sin(a)), (0.25 * np.cos(a), 3.38, 0.25 * np.sin(a)), 0.018) for a in (0.78, 2.36, 3.93, 5.5)])
    p.piece("fer", "3c4a6b", fer, O, 0.022, 2200, zone=z)
    p.piece("verre", "ffcf4a", tour([(2.80, 0.16), (2.84, 0.18), (3.34, 0.23), (3.36, 0.22)]), O, 0.03, 300, zone=z, matiere="lampe", trait=0)
    p.ecrire()
    p = Perso("pot", SEUL, haut=0.6)
    p.piece("terre", "f3e6cf", fondre(0.01, tour([(0.0, 0.17), (0.03, 0.2), (0.34, 0.235), (0.40, 0.245), (0.42, 0.24)]), anneau((0, 0.41, 0), 0.23, 0.028)), O, 0.014, 900, zone=((-.6, -.1, -.6), (.6, 1, .6)))
    p.piece("peinture", "ffffff", fondre(0.03, tour([(0.36, 0.22), (0.435, 0.225), (0.445, 0.20)]), chemin([(0.2, 0.44, 0.1), (0.245, 0.40, 0.125), (0.24, 0.24, 0.12)], [0.05, 0.045, 0.04]), chemin([(0.02, 0.44, 0.23), (0.02, 0.38, 0.272), (0.03, 0.17, 0.25)], [0.045, 0.045, 0.042])),
            O, 0.012, 700, zone=((-.6, -.1, -.6), (.6, 1, .6)), matiere="teinte")
    p.ecrire()
    # la caisse : des planches une par une, un cadre de bois plus sombre, une écharpe en travers, des clous
    p = Perso("caisse", SEUL, haut=1.1)
    zc = ((-.7, -.1, -.7), (.7, 1.2, .7))
    e_, m_, y_ = 0.46, 0.555, 0.55
    L, F, N = [], [], []
    for k in range(4):
        R = rot(0, 90 * k, 0)
        for i in range(4):                                   # quatre planches debout par face, un jour entre elles
            L.append(boite(R @ V((i - 1.5) * 0.245, y_, 0) + R @ V(0, 0, e_), (0.116, 0.47, 0.022), 0.012, R))
        for y in (0.085, 1.015):
            F.append(boite(R @ V(0, y, m_ - 0.05), (0.50, 0.070, 0.040), 0.018, R))
        F.append(boite(R @ V(m_ - 0.075, y_, m_ - 0.075), (0.075, 0.55, 0.075), 0.022))
        F.append(boite(R @ V(0, y_, m_ - 0.055), (0.62, 0.062, 0.026), 0.014, R @ rot(0, 0, 43)))
        for (x, y) in ((-m_ + 0.075, 0.085), (m_ - 0.075, 0.085), (-m_ + 0.075, 1.015), (m_ - 0.075, 1.015)):
            N.append(oeuf(R @ V(x, y, m_), (0.020, 0.020, 0.012), R))
    for i in range(4):
        L.append(boite(V((i - 1.5) * 0.245, 1.045, 0), (0.116, 0.022, 0.47), 0.012))
    dans = boite((0, y_, 0), (0.415, 0.46, 0.415), 0.02)      # (le noir, entre les planches)
    p.piece("dedans", "5a3a22", dans, O, 0.05, 60, zone=zc, trait=0)
    p.piece("planches", "d79a55", onduler(unir(*L), 0.004, 34, 2), O, 0.014, 3600, zone=zc, trait=0.6)
    p.piece("cadre", "9a6132", onduler(unir(*F), 0.004, 22, 5), O, 0.014, 3400, zone=zc)
    p.piece("clous", "dfe4f0", unir(*N), O, 0.010, 900, zone=zc, matiere="metal", trait=0)
    p.ecrire()
    p = Perso("porte", SEUL, haut=3)
    zp = ((-2, -.2, -1), (2, 4, 1))
    arche = lambda r, h: lambda q: np.where(q[:, 1] > h, np.hypot(q[:, 0], q[:, 1] - h), np.abs(q[:, 0])) - r
    ep = lambda e: lambda q: np.abs(q[:, 2]) - e
    sol = lambda q: -q[:, 1]
    p.piece("cadre", "e9dcc4", garder(garder(ronger(garder(arche(1.28, 1.75), ep(0.16)), arche(0.98, 1.75)), ep(0.16)), sol), O, 0.03, 900, zone=zp)
    p.piece("bois", "a8643a", garder(garder(arche(1.0, 1.75), ep(0.07)), sol), O, 0.03, 500, zone=zp)
    fers = unir(*[garder(garder(arche(0.99, 1.75), ep(0.095)), lambda q, y=y: np.abs(q[:, 1] - y) - 0.05) for y in (0.5, 1.7)], *[garder(garder(arche(0.985, 1.75), ep(0.08)), lambda q, x=x: np.abs(q[:, 0] - x) - 0.012) for x in (-0.66, -0.33, 0.0, 0.33, 0.66)])
    p.piece("fers", "4a4560", unir(fers, anneau((0.62, 1.15, 0.13), 0.09, 0.022, rot(90, 0, 0))), O, 0.02, 1500, zone=zp)
    p.ecrire()
    p = Perso("engrenage", SEUL, haut=1)
    dents = lambda q: np.hypot(q[:, 0], q[:, 2]) - (3.0 + 0.26 * np.clip(np.sin(np.arctan2(q[:, 2], q[:, 0]) * 14) * 3, -1, 1))
    plat = lambda e: lambda q: np.abs(q[:, 1]) - e
    zg = ((-3.6, -.6, -3.6), (3.6, .6, 3.6))
    trous = unir(*[boudin((1.75 * np.cos(a), -1, 1.75 * np.sin(a)), (1.75 * np.cos(a), 1, 1.75 * np.sin(a)), 0.01) for a in ()] or [boudin((0, -1, 0), (0, 1, 0), 0.5)])
    p.piece("bronze", "c98b3a", garder(ronger(dents, trous), plat(0.2)), O, 0.06, 2600, zone=zg)
    p.piece("cercle", "e0b04a", garder(lambda q: np.abs(np.hypot(q[:, 0], q[:, 2]) - 2.35) - 0.10, plat(0.23)), O, 0.05, 1200, zone=zg, trait=0.5)
    p.ecrire()


# ------------------------------------------------------------------------------------------------ les gens et les choses du Puits (outils/puits.py)
def outremer():
    """Le poisson du puits : un gros haricot bleu, debout, le nez tout en haut (« il ne restait de la place que là »). En jeu, il est 5,4 fois plus grand."""
    p = Perso("outremer", {"corps": (None, (0, 0.6, 0), (0, 1.6, 0)), "haut": ("corps", (0, 1.75, 0), (0, 2.4, 0)), "nez": ("haut", (0, 2.45, 0.02), (0, 2.7, 0.02)), "queue": ("corps", (0, 0.62, 0), (0, 0.05, 0)),
                           "bout": ("queue", (0, 0.24, 0), (0, -0.1, 0)), "aileG": ("corps", (0.62, 1.90, 0), (1.2, 1.94, 0)), "aileD": ("corps", (-0.62, 1.90, 0), (-1.2, 1.94, 0)), "dos": ("corps", (0, 1.3, -0.62), (0, 1.3, -1.0))}, haut=2.7)
    z = ((-1.35, -.35, -1.15), (1.35, 2.85, 1.15))
    H = ["corps", "haut", "queue"]
    b = fondre(0.16, oeuf((0, 1.50, 0), (0.72, 1.00, 0.68)), oeuf((0, 1.92, 0), (0.60, 0.565, 0.58)), boudin((0, 1.0, -0.02), (0, 0.42, -0.02), 0.42, 0.15))
    p.piece("corps", "3f62d8", b, H, 0.034, 5200, 0.22, zone=z)
    ventre = garder(gonfler(b, 0.006), oeuf((0, 1.15, 0.72), (0.50, 0.86, 0.52)))
    p.piece("ventre", "cfe6ff", ventre, H, 0.026, 2200, 0.22, zone=z, trait=0)
    raies = [garder(gonfler(b, 0.009), garder(oeuf((0, 1.15, 0.72), (0.47, 0.82, 0.52)), lambda q, y=y: np.abs(q[:, 1] - y - 0.10 * (q[:, 0] / 0.4) ** 2) - 0.013)) for y in (0.62, 0.80, 0.98, 1.16, 1.34)]
    p.piece("plis", "9cc4f4", unir(*raies), H, 0.020, 1500, 0.22, zone=z, trait=0)
    # des écailles au crayon de cire, comme les fait une petite fille : des « u » en quinconce, dans le dos et sur les côtés
    ec = []
    for i, y in enumerate((0.95, 1.18, 1.41, 1.64)):
        for a in np.arange(62 + 11 * (i % 2), 300, 22.0):
            r = 0.70 * np.sqrt(max(0.05, 1 - ((y - 1.5) / 1.0) ** 2))
            c = V(r * np.sin(np.radians(a)), y, r * 0.95 * np.cos(np.radians(a)))
            ec.append((lambda c: lambda q: np.maximum(np.abs(np.linalg.norm(q - c, axis=1) - 0.082) - 0.014, q[:, 1] - c[1] + 0.012))(c))
    p.piece("ecailles", "7d9cf2", garder(gonfler(b, 0.008), unir(*ec)), H, 0.018, 4200, 0.22, zone=z, trait=0)
    p.piece("nez", "ff7f9c", oeuf((0, 2.535, 0.02), (0.170, 0.140, 0.165)), ["nez"], 0.022, 700, 0.06, zone=z)
    p.piece("reflet", "ffd0d8", oeuf((0.055, 2.630, 0.075), (0.052, 0.032, 0.045)), ["nez"], 0.012, 160, 0.06, zone=z, trait=0)
    for (c, s) in (("G", 1), ("D", -1)):
        n = fondre(0.05, oeuf((s * 0.92, 1.935, 0.02), (0.26, 0.055, 0.22)), oeuf((s * 0.70, 1.92, 0.0), (0.16, 0.075, 0.13)))
        p.piece("aile", "f5a53c", n, ["aile" + c], 0.022, 900, 0.10, zone=z)
        p.piece("rayons", "ffd58a", unir(*[boudin((s * 0.78, 1.985, 0.01 + 0.05 * k), (s * 1.08, 1.982, 0.02 + 0.075 * k), 0.012) for k in (-2, -1, 0, 1, 2)]), ["aile" + c], 0.014, 500, 0.10, zone=z, trait=0)
    p.piece("crete", "f5a53c", fondre(0.05, *[oeuf((0, y, -0.66 * np.sqrt(max(0.05, 1 - ((y - 1.5) / 1.0) ** 2)) - 0.03), (0.050, 0.17, r), rot(18 * (1.5 - y) * 2, 0, 0)) for (y, r) in ((0.86, 0.15), (1.12, 0.21), (1.42, 0.25), (1.72, 0.20))]), ["dos", "corps"], 0.024, 1300, 0.12, zone=z)
    q_ = fondre(0.07, boudin((0, 0.48, -0.02), (0, 0.16, -0.02), 0.13, 0.09), oeuf((0.30, -0.02, -0.02), (0.36, 0.13, 0.075), rot(0, 0, 24)), oeuf((-0.30, -0.02, -0.02), (0.36, 0.13, 0.075), rot(0, 0, -24)))
    p.piece("queue", "f5a53c", q_, ["queue", "bout"], 0.026, 1500, 0.12, zone=z)
    frimousse(p, "visage", "3f62d8", b, (0, 2.06), 1.04, 0.60, ["haut", "corps"], 36, 26, 0.010)
    p.ecrire()


def marine():
    """La première mer que Garance a essayé de peindre : une vague d'encre, ronde comme un phoque, une grande boucle d'écume sur la tête. En jeu, une fois et demie plus grande."""
    os_ = {"corps": (None, (0, 0.20, 0), (0, 0.95, 0)), "haut": ("corps", (0, 0.95, 0), (0, 2.10, 0)), "crete": ("haut", (-0.30, 1.95, -0.15), (0.10, 2.80, -0.05)), "boucle": ("crete", (0.30, 2.78, 0.0), (0.92, 2.30, 0.10)),
           "queue": ("corps", (0, -0.10, 0), (0, -0.85, 0)), "bout": ("queue", (0, -0.90, 0), (0, -1.40, 0))}
    for (c, s) in (("G", 1), ("D", -1)):
        os_["aile" + c] = ("corps", (s * 0.94, 0.62, 0.20), (s * 1.34, 0.42, 0.50))
        os_["main" + c] = ("aile" + c, (s * 1.32, 0.42, 0.50), (s * 1.70, 0.36, 0.70))
        os_["meche" + c] = ("haut", (s * 1.00, 1.62, -0.12), (s * 1.34, 1.84, -0.12))
    p = Perso("marine", os_, haut=2.9)
    z = ((-2.05, -1.80, -1.35), (2.05, 3.35, 1.45))
    H = ["corps", "haut", "queue"]
    b = fondre(0.30, oeuf((0, 1.42, 0), (1.14, 0.84, 0.98)), oeuf((0, 0.45, -0.02), (1.04, 0.86, 0.92)), boudin((0, 0.05, -0.04), (0, -0.98, -0.06), 0.76, 0.19))
    p.piece("corps", "2f6fc6", b, H, 0.036, 6800, 0.30, zone=z)
    dedans = oeuf((0, 0.02, 0.82), (0.74, 0.80, 0.72))
    ventre = garder(gonfler(b, 0.007), dedans)
    p.piece("ventre", "c8ebfd", ventre, H, 0.028, 2300, 0.30, zone=z, trait=0)
    # quatre vagues sur le ventre, comme on en dessine quand on est pressé
    plis = [garder(gonfler(b, 0.016), garder(gonfler(dedans, -0.05), lambda q, y=y: np.abs(q[:, 1] - y - 0.050 * np.sin(q[:, 0] * 10.0)) - 0.020)) for y in (0.42, 0.16, -0.10, -0.36)]
    p.piece("plis", "6fb6ee", unir(*plis), H, 0.018, 2200, 0.30, zone=z, trait=0)
    # la crête : la vague monte d'un côté, passe par-dessus la tête et retombe en boucle de l'autre
    c_ = [(-0.72, 1.55, -0.22), (-0.66, 2.10, -0.20), (-0.34, 2.60, -0.14), (0.14, 2.82, -0.06), (0.60, 2.74, 0.02), (0.92, 2.46, 0.08), (0.95, 2.16, 0.12), (0.74, 2.05, 0.14), (0.62, 2.18, 0.14)]
    vague = fondre(0.12, chemin(c_, [0.34, 0.50, 0.48, 0.42, 0.33, 0.24, 0.165, 0.12, 0.08]), oeuf((-0.05, 2.12, -0.16), (0.62, 0.36, 0.50)))
    p.piece("crete", "4796e2", ronger(vague, oeuf((0, 1.42, 0), (1.09, 0.79, 0.93))), ["crete", "boucle", "haut"], 0.028, 3400, 0.24, zone=z)
    # l'écume : des bulles le long de la crête, plus petites au bout
    ec = [((-1.14, 1.78, -0.20), .13), ((-1.16, 2.06, -0.18), .16), ((-1.04, 2.38, -0.16), .175), ((-0.80, 2.70, -0.14), .19), ((-0.50, 2.98, -0.12), .19), ((-0.12, 3.14, -0.08), .195), ((0.28, 3.16, -0.04), .18), ((0.62, 3.05, 0.00), .165),
          ((0.92, 2.84, 0.04), .15), ((1.13, 2.58, 0.08), .13), ((1.17, 2.30, 0.12), .11), ((1.05, 2.06, 0.14), .095), ((0.86, 1.93, 0.15), .075), ((-0.92, 2.28, 0.14), .11), ((-0.66, 2.66, 0.18), .12), ((-0.26, 2.92, 0.22), .12), ((0.18, 2.98, 0.24), .115), ((0.56, 2.86, 0.25), .10), ((0.84, 2.62, 0.24), .085)]
    p.piece("ecume", "ffffff", fondre(0.07, *[boule(q, r) for (q, r) in ec]), ["crete", "boucle"], 0.024, 3000, 0.20, zone=z)
    for (c, s) in (("G", 1), ("D", -1)):
        n = fondre(0.10, boudin((s * 0.86, 0.66, 0.16), (s * 1.34, 0.44, 0.48), 0.29, 0.23), oeuf((s * 1.52, 0.40, 0.62), (0.34, 0.13, 0.27), rot(0, s * -30, s * -8)))
        p.piece("aile", "4796e2", n, ["aile" + c, "main" + c], 0.026, 1300, 0.16, zone=z)
        p.piece("doigts", "ffffff", fondre(0.03, *[boule((s * (1.72 + 0.06 * (1 - abs(k)) - 0.05 * k), 0.38, 0.72 - 0.17 * k), 0.085) for k in (-1, 0, 1)]), ["main" + c], 0.018, 600, 0.10, zone=z)
        # deux petites vagues sur les côtés de la tête
        w = chemin([(s * 0.98, 1.46, -0.14), (s * 1.20, 1.62, -0.14), (s * 1.38, 1.82, -0.13), (s * 1.52, 1.82, -0.12), (s * 1.53, 1.69, -0.12)], [0.26, 0.21, 0.14, 0.095, 0.055])
        p.piece("meche", "4796e2", w, ["meche" + c], 0.024, 700, 0.12, zone=z)
    q_ = fondre(0.08, boudin((0, -0.84, -0.05), (0, -1.22, -0.05), 0.19, 0.12), oeuf((0.38, -1.38, -0.05), (0.44, 0.16, 0.10), rot(0, 0, 24)), oeuf((-0.38, -1.38, -0.05), (0.44, 0.16, 0.10), rot(0, 0, -24)))
    p.piece("queue", "4796e2", q_, ["queue", "bout"], 0.028, 1500, 0.16, zone=z)
    frimousse(p, "visage", "2f6fc6", b, (0, 1.34), 1.86, 1.02, ["haut", "corps"], 44, 30, 0.014)
    p.ecrire()


def sepiole():
    """Une toute petite seiche : un bonnet rond à pois, deux grands yeux, une jupe de tentacules."""
    os_ = {"corps": (None, (0, 0.30, 0), (0, 0.55, 0)), "haut": ("corps", (0, 0.50, 0), (0, 0.80, 0))}
    T = []
    for k in range(6):
        a = 2 * np.pi * k / 6 + 0.52
        os_["t%d" % k] = ("corps", (0.17 * np.sin(a), 0.20, 0.16 * np.cos(a)), (0.26 * np.sin(a), 0.02, 0.25 * np.cos(a)))
        T.append(a)
    for (c, s) in (("G", 1), ("D", -1)):
        os_["aile" + c] = ("haut", (s * 0.27, 0.58, -0.03), (s * 0.44, 0.62, -0.05))
    p = Perso("sepiole", os_, haut=0.95)
    b = fondre(0.07, oeuf((0, 0.36, 0), (0.300, 0.205, 0.285)), oeuf((0, 0.60, -0.02), (0.265, 0.285, 0.255)))
    H = ["corps", "haut"]
    p.piece("corps", "ff9ec4", b, H, 0.016, 1900, 0.09)
    p.piece("pois", "e0588f", garder(gonfler(b, 0.004), unir(*[boule((x, y, z), r) for (x, y, z, r) in ((0.10, 0.83, 0.10, 0.055), (-0.12, 0.78, 0.13, 0.045), (0.0, 0.88, -0.08, 0.06), (0.20, 0.70, -0.10, 0.05), (-0.20, 0.68, -0.08, 0.055), (0.05, 0.70, -0.27, 0.06), (-0.10, 0.55, -0.26, 0.045))])), H, 0.012, 800, 0.09, trait=0)
    for k, a in enumerate(T):
        s, c = np.sin(a), np.cos(a)
        p.piece("bras", "ffb6d2", chemin([(0.15 * s, 0.24, 0.14 * c), (0.23 * s, 0.13, 0.22 * c), (0.27 * s, 0.05, 0.26 * c), (0.34 * s, 0.04, 0.33 * c)], [0.070, 0.058, 0.045, 0.036]), ["t%d" % k], 0.013, 300, 0.05)
    for (c, s) in (("G", 1), ("D", -1)):
        p.piece("aile", "ffc8dd", oeuf((s * 0.335, 0.60, -0.03), (0.125, 0.085, 0.030), rot(0, 0, s * 22)), ["aile" + c], 0.012, 260, 0.05)
    frimousse(p, "visage", "ff9ec4", b, (0, 0.42), 0.52, 0.34, H, 24, 18, 0.005)
    p.ecrire()


SENS = 1                                                     # (le sens des triangles, le même que celui du tailleur de volumes)


def coquilles():
    """Ce qui s'ouvre, ce qui sonne : la conque, l'huître, le grand bénitier. Et l'oursin."""
    # --- la conque : des boules qui tournent autour d'un axe en grossissant, et une grande lèvre rose
    p = Perso("conque", {"corps": (None, (0, 0.5, 0), (0, 1.0, 0))}, haut=1.5)
    z = ((-1.25, -.15, -0.95), (1.25, 1.75, 1.05))
    B_ = []
    for i in range(64):
        u = i / 63.0
        a, g = 2 * np.pi * 3.3 * u, 0.12 + 0.88 * u ** 1.25
        B_.append(boule((-0.98 + 1.18 * u ** 0.82, 0.72 + 0.34 * g * np.sin(a), 0.34 * g * np.cos(a)), 0.050 + 0.275 * g ** 1.15))
    f = unir(fondre(0.02, *B_), boudin((-0.9, 0.72, 0), (0.1, 0.72, 0), 0.06, 0.34))
    levre = fondre(0.08, oeuf((0.42, 0.66, 0.34), (0.44, 0.52, 0.15), rot(0, 24, -14)), oeuf((0.36, 0.70, 0.16), (0.36, 0.42, 0.26)))
    creux = oeuf((0.47, 0.66, 0.50), (0.285, 0.375, 0.27), rot(0, 24, -14))
    p.piece("coquille", "f7d3a2", ronger(fondre(0.05, f, levre), creux, 0.03), ["corps"], 0.018, 6000, zone=z)
    p.piece("dedans", "ff9f9a", garder(garder(gonfler(fondre(0.05, f, levre), 0.004), gonfler(creux, 0.075)), lambda q: -gonfler(creux, -0.004)(q)), ["corps"], 0.018, 1800, zone=z, trait=0)
    raie = [garder(gonfler(f, 0.005), lambda q, u=u: np.abs(q[:, 0] - u - 0.05 * np.sin(6 * np.arctan2(q[:, 1] - 0.72, q[:, 2]))) - 0.022) for u in (-0.72, -0.50, -0.28, -0.06)]
    p.piece("raies", "d9804a", unir(*raie), ["corps"], 0.016, 1800, zone=z, trait=0)
    p.piece("pointes", "fff6e2", unir(*[boule((x, 0.72 + r, 0.02), 0.07) for (x, r) in ((-0.42, 0.33), (-0.16, 0.44), (0.12, 0.52))]), ["corps"], 0.018, 360, zone=z)
    p.piece("embout", "e8b13c", unir(boudin((-0.90, 0.72, 0), (-1.12, 0.72, 0), 0.075, 0.10), anneau((-1.13, 0.72, 0), 0.095, 0.035, rot(0, 0, 90))), ["corps"], 0.014, 500, zone=z)
    p.piece("socle", "e2cfa4", tour([(-0.05, 0.62), (0.05, 0.66), (0.14, 0.56), (0.24, 0.40), (0.33, 0.34), (0.40, 0.42)]), ["corps"], 0.022, 700, zone=z)
    p.ecrire()

    # --- l'huître et le grand bénitier : deux valves aux côtes nettes, une charnière derrière
    def valve(p, nom, coul, creme, s, y, l, prof, haut, cotes, relief, vague, os_, ep=0.05, trait=0.8, creux=None):
        """Une demi-coquille : un bol en éventail (les côtes partent de la charnière), une lèvre en vagues, une face dehors et une dedans."""
        R, A = np.linspace(0, 1, 22 if creux else 15) ** 0.8, np.linspace(0, 2 * np.pi, 145 if creux else 97)[:-1]
        r, a = np.meshgrid(R, A, indexing="ij")
        x, z = l * r * np.sin(a), prof * r * np.cos(a)
        ev = np.arctan2(x, z + prof * 1.12)                               # l'éventail
        onde = np.cos(ev * cotes)
        dehors = np.clip(r * 1.5 - 0.25, 0, 1) * np.clip((z + prof) / prof, 0, 1)
        x, z = x * (1 + relief * 0.55 * onde * dehors), z * (1 + relief * 0.55 * onde * dehors)
        lev = vague * onde * r ** 5 * np.clip((z + prof * 0.7) / prof, 0, 1)
        for (fin, c, k) in ((0.0, coul, 1), (ep, creme, -1)):
            h = haut * np.sqrt(np.clip(1 - r ** 2.4, 0, 1)) * (1 + relief * onde * dehors) - fin * (1 - r ** 8)
            v = np.stack([x, y + s * h + lev, z], -1)
            du, dv = np.gradient(v, axis=0), (np.roll(v, -1, 1) - np.roll(v, 1, 1))
            n = np.cross(dv, du)
            n[0] = V(0, 1, 0)
            n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
            n *= np.where(n[..., 1:2] * s < 0, -1, 1) if k > 0 else np.where(n[..., 1:2] * s > 0, -1, 1)
            i, j = np.meshgrid(np.arange(len(R) - 1), np.arange(len(A)), indexing="ij")
            q = lambda e, g: (e * len(A) + g % len(A)).ravel()
            tr = np.concatenate([np.stack([q(i, j), q(i + 1, j), q(i + 1, j + 1)], 1), np.stack([q(i, j), q(i + 1, j + 1), q(i, j + 1)], 1)])
            V_, N_ = v.reshape(-1, 3), n.reshape(-1, 3)
            g = np.cross(V_[tr[:, 1]] - V_[tr[:, 0]], V_[tr[:, 2]] - V_[tr[:, 0]])
            m = N_[tr].mean(1)
            tr = np.where(((g * m).sum(1) > 0)[:, None], tr[:, ::-1] if SENS > 0 else tr, tr if SENS > 0 else tr[:, ::-1])
            f = None
            if creux and k > 0:                                            # le fond des côtes, plus foncé, et des anneaux de croissance
                o = np.clip(0.5 - 0.75 * onde, 0, 1) * np.clip(r * 2.4 - 0.2, 0, 1)
                f = (creux, np.clip(o + 0.55 * np.clip(np.cos(r * 2 * np.pi * 3.0) * 2.2 - 1.2, 0, 1) * np.clip(r * 2 - 0.4, 0, 1), 0, 1).ravel())
            p.brut(nom, c, V_, N_, tr, [os_], trait=trait if k > 0 else 0, fonce=f)
    p = Perso("huitre", {"bas": (None, (0, 0.12, 0), (0, 0.12, 0.4)), "haut": ("bas", (0, 0.20, -0.56), (0, 0.30, 0.4))}, haut=0.6)
    valve(p, "bas", "b58cc4", "fff0f4", -1, 0.22, 0.62, 0.58, 0.20, 13, 0.20, 0.045, "bas", creux="8c66a4")
    valve(p, "haut", "ecc3e4", "fff0f4", 1, 0.23, 0.62, 0.58, 0.24, 13, 0.20, 0.045, "haut", creux="bd8fcc")
    p.piece("nacre", "ffdfe8", garder(oeuf((0, 0.15, 0.02), (0.47, 0.09, 0.42)), lambda q: q[:, 1] - 0.20), ["bas"], 0.022, 400, trait=0)
    p.ecrire()
    p = Perso("benitier", {"bas": (None, (0, 0.12, 0), (0, 0.12, 0.4)), "haut": ("bas", (0, 0.40, -0.56), (0, 0.5, 0.4))}, haut=0.9)
    valve(p, "bas", "e8c08e", "fff4e4", -1, 0.40, 0.80, 0.60, 0.36, 9.5, 0.30, 0.13, "bas", 0.06)
    valve(p, "haut", "f4d6a8", "fff4e4", 1, 0.41, 0.80, 0.60, 0.36, 9.5, 0.30, 0.13, "haut", 0.06)
    mant = lambda q: garder(oeuf((0, 0.30, 0.02), (0.66, 0.16, 0.48)), lambda q: q[:, 1] - 0.36 - 0.045 * np.sin(q[:, 0] * 15) * np.sin(q[:, 2] * 13))(q)
    p.piece("manteau", "35b8b0", mant, ["bas"], 0.020, 1500, trait=0.3)
    p.piece("taches", "a8f0e0", garder(gonfler(mant, 0.006), unir(*[boudin((0.44 * np.cos(a), 0, 0.31 * np.sin(a)), (0.44 * np.cos(a), 1, 0.31 * np.sin(a)), 0.055) for a in np.arange(9) * 0.7])), ["bas"], 0.016, 700, trait=0)
    p.ecrire()

    # --- l'oursin
    p = Perso("oursin", {"corps": (None, (0, 0.2, 0), (0, 0.4, 0))}, haut=0.6)
    g = np.random.default_rng(4)
    P_ = []
    for k in range(34):
        y = 1 - 1.25 * (k + 0.5) / 34
        a = k * 2.399
        d = V(np.sqrt(max(0, 1 - y * y)) * np.sin(a), y, np.sqrt(max(0, 1 - y * y)) * np.cos(a))
        l = g.uniform(0.40, 0.54)
        if d[2] > 0.55 and d[1] < 0.72:                       # (rien devant le visage)
            continue
        P_.append(boudin(V(0, 0.20, 0) + d * 0.16, V(0, 0.20, 0) + d * l, 0.034, 0.006))
    p.piece("epines", "5a3f9e", unir(*P_), ["corps"], 0.013, 3000)
    p.piece("corps", "7a5cc8", oeuf((0, 0.19, 0), (0.255, 0.215, 0.255)), ["corps"], 0.018, 500)
    frimousse(p, "visage", "7a5cc8", oeuf((0, 0.19, 0), (0.262, 0.222, 0.262)), (0, 0.20), 0.36, 0.22, ["corps"], 18, 14, 0.004)
    p.ecrire()


def recits():
    """Ce qu'il faut aux histoires (scripts/objets_recits.gd) : le bateau d'Indigo, le panneau de Pique, et trois chapeaux gagnés."""
    # --- le bateau : l'eau est à y = 0, l'avant vers +z
    p = Perso("bateau", {"corps": (None, (0, 0, 0), (0, 1, 0)), "barre": ("corps", (0, 0.50, -1.78), (0, 0.8, -1.2)), "fanion": ("corps", (0, 1.35, 1.72), (0, 1.35, 1.3))}, haut=1.6)
    z = ((-1.3, -.7, -2.7), (1.3, 1.9, 2.7))
    bord = lambda q: q[:, 1] - 0.46 - 0.085 * (q[:, 2] / 1.4) ** 2 * np.where(q[:, 2] > 0, 1.0, 0.45)
    ventre = fondre(0.10, oeuf((0, 0.62, 0), (0.92, 1.02, 2.15)), boudin((0, 0.42, 1.55), (0, 0.80, 2.18), 0.30, 0.10))
    creux = oeuf((0, 0.72, -0.05), (0.79, 0.84, 1.93))
    coque = garder(ronger(ventre, creux), bord)
    p.piece("coque", "c98a4e", coque, ["corps"], 0.032, 4200, 0.03, zone=z)
    p.piece("rang", "a86c38", unir(*[garder(garder(gonfler(ventre, 0.008), lambda q, y=y: np.abs(q[:, 1] - y - 0.06 * (q[:, 2] / 1.4) ** 2 * np.where(q[:, 2] > 0, 1.0, 0.45)) - 0.014), lambda q: -gonfler(creux, 0.05)(q)) for y in (-0.10, 0.08)]), ["corps"], 0.024, 1500, zone=z, trait=0)
    p.piece("filet", "3f8fd6", garder(garder(gonfler(ventre, 0.014), lambda q: np.abs(bord(q) + 0.17) - 0.062), lambda q: -gonfler(creux, 0.03)(q)), ["corps"], 0.026, 1700, zone=z, trait=0)
    lisse = garder(garder(gonfler(ventre, 0.055), lambda q: np.abs(bord(q)) - 0.040), lambda q: -gonfler(creux, -0.035)(q))
    p.piece("lisse", "fff0d2", lisse, ["corps"], 0.026, 2200, zone=z)
    p.piece("fond", "e0ab6a", garder(boite((0, 0.02, -0.05), (0.80, 0.045, 1.80), 0.02), gonfler(creux, 0.03)), ["corps"], 0.030, 700, zone=z)
    p.piece("bancs", "b9774a", garder(unir(boite((0, 0.26, -1.05), (0.90, 0.045, 0.17), 0.03), boite((0, 0.26, 0.92), (0.90, 0.045, 0.16), 0.03)), gonfler(creux, 0.04)), ["corps"], 0.026, 700, zone=z)
    p.piece("proue", "a86c38", unir(boudin((0, 0.62, 1.98), (0, 1.02, 2.20), 0.085, 0.060), boule((0, 1.06, 2.22), 0.105)), ["corps"], 0.024, 520, zone=z)
    p.piece("anneau", "f0c04a", anneau((0, 0.80, 2.26), 0.095, 0.026, rot(90, 0, 0)), ["corps"], 0.016, 380, zone=z)
    p.piece("mat", "a86c38", boudin((0, 0.10, 1.40), (0, 1.52, 1.72), 0.040, 0.028), ["corps"], 0.018, 320, zone=z)
    fa = lambda q: np.maximum(np.maximum(np.abs(q[:, 0] - 0.03 * np.sin(q[:, 2] * 9)) - 0.012, np.abs(q[:, 1] - 1.36) - 0.17 * (q[:, 2] - 1.02) / 0.66), np.maximum(q[:, 2] - 1.68, 1.04 - q[:, 2]))
    p.piece("fanion", "f2553d", fa, ["fanion"], 0.016, 420, zone=z)
    p.piece("barre", "b9774a", unir(boudin((0, 0.66, -2.02), (0, 0.74, -1.20), 0.040, 0.030), boule((0, 0.745, -1.18), 0.052)), ["barre"], 0.018, 380, zone=z)
    p.piece("safran", "a86c38", boite((0, 0.12, -2.06), (0.035, 0.52, 0.13), 0.03), ["barre"], 0.022, 320, zone=z)
    p.ecrire()

    # --- les chapeaux gagnés : aux coordonnées de la tête d'Ocre (docs/recits.md)
    neuf = lambda n: Perso("chapeau_" + n, {"os": (None, (0, 0.7, 0), (0, 1.5, 0))})
    p = neuf("chat")                                        # un serre-tête, et deux oreilles que Pâté s'était faites
    p.piece("bandeau", "3a3440", chemin([(0.352 * np.cos(a), 1.035 + 0.318 * np.sin(a), 0.02) for a in np.linspace(0.05, np.pi - 0.05, 13)], [0.017] * 13), ["os"], 0.009, 520)
    for s in (1, -1):
        o = garder(oeuf((s * 0.205, 1.375, 0.005), (0.110, 0.180, 0.055), rot(0, 0, s * -20)), lambda q: 1.262 - q[:, 1])
        p.piece("oreille", "4a4352", fondre(0.02, o, chemin([(s * 0.250, 1.47, 0.0), (s * 0.284, 1.555, -0.005)], [0.048, 0.014])), ["os"], 0.010, 460, 0.04)
        p.piece("dedans", "ff9fb0", oeuf((s * 0.212, 1.392, 0.046), (0.058, 0.100, 0.020), rot(0, 0, s * -20)), ["os"], 0.009, 160, 0.04, trait=0)
    p.ecrire()
    p = neuf("copeau")                                      # le copeau du grand crayon : un éventail de bois en cône, au bord rouge et festonné

    def nappe(r, a, z_, haut=0.0):                          # la hauteur de la feuille : un cône festonné, un peu penché vers l'arrière
        return 1.565 + haut - 0.92 * np.maximum(r, 0.04) ** 1.08 + 0.014 * np.cos(a * 13) * np.clip(r / 0.4, 0, 1) - 0.12 * z_
    rive = lambda a: 0.470 + 0.022 * np.cos(a * 13)

    def feuille(q, haut=0.0, secteur=None):
        x, z_ = q[:, 0] - 0.01, q[:, 2] + 0.04
        r, a = np.hypot(x, z_), np.arctan2(z_, x)
        d = np.maximum(np.abs(q[:, 1] - nappe(r, a, z_, haut)) * 0.70 - 0.019, r - rive(a))
        return d if secteur is None else np.maximum(d, (np.abs((a - secteur[0] + np.pi) % (2 * np.pi) - np.pi) - secteur[1]) * np.maximum(r, 0.05))

    def ourlet(haut, a0, a1, n):                            # le bord peint du crayon, posé sur la rive
        l = []
        for a in np.linspace(a0, a1, n):
            r = rive(a) - 0.004
            l.append((0.01 + r * np.cos(a), nappe(np.array([r]), a, r * np.sin(a), haut)[0], -0.04 + r * np.sin(a)))
        return l
    p.piece("bois", "f6d9a4", feuille, ["os"], 0.011, 2400, 0.05)
    p.piece("rabat", "ffe7bb", lambda q: feuille(q, 0.036, (1.15, 0.52)), ["os"], 0.010, 900, 0.05, trait=0.6)      # la feuille se recouvre : c'est un copeau
    p.piece("lisere", "e2503f", unir(chemin(ourlet(0.0, -np.pi, np.pi, 92), [0.024] * 92), chemin(ourlet(0.036, 0.63, 1.67, 18), [0.024] * 18)), ["os"], 0.011, 2000, 0.05)
    p.ecrire()
    p = neuf("casquette")                                   # la casquette du père d'Indigo
    c = fondre(0.05, oeuf((0, 1.300, -0.045), (0.385, 0.098, 0.370), rot(-9, 0, 5)), oeuf((0, 1.225, -0.03), (0.325, 0.090, 0.315), rot(-9, 0, 5)))
    p.piece("fond", "34548f", onduler(c, 0.005, 12, 3), ["os"], 0.012, 1500)
    p.piece("bande", "223a68", garder(gonfler(oeuf((0, 1.19, -0.03), (0.345, 0.16, 0.335)), 0.004), lambda q: np.abs(q @ V(0.06, 0.985, -0.15) - 1.172) - 0.030), ["os"], 0.011, 900)
    p.piece("visiere", "1e2a48", garder(garder(oeuf((0, 1.135, 0.300), (0.275, 0.050, 0.205), rot(14, 0, 0)), lambda q: 0.255 - q[:, 2]), lambda q: 1.105 - q[:, 1]), ["os"], 0.010, 700)
    p.piece("cordon", "f3c24a", chemin([(0.300 * np.sin(a), 1.168 - 0.012 * np.cos(a), -0.02 + 0.335 * np.cos(a)) for a in np.linspace(-0.95, 0.95, 11)], [0.013] * 11), ["os"], 0.008, 380, trait=0)
    p.piece("ancre", "f3c24a", unir(boudin((0, 1.255, 0.335), (0, 1.335, 0.312), 0.014, 0.014), anneau((0, 1.350, 0.305), 0.020, 0.009, rot(80, 0, 0)), chemin([(-0.048, 1.283, 0.325), (-0.030, 1.255, 0.335), (0, 1.245, 0.340), (0.030, 1.255, 0.335), (0.048, 1.283, 0.325)], [0.012] * 5),
                                    boudin((-0.030, 1.322, 0.318), (0.030, 1.322, 0.318), 0.010, 0.010)), ["os"], 0.007, 420, trait=0)
    p.ecrire()


def croquis_vivants():
    """Le réveil du Jardin (la veille) : des croquis gris, qui prennent vie dans la couleur qu'on leur donne (matière « teinte »). Et les deux bêtises de Garance."""
    z = ((-1.0, -.1, -1.1), (1.0, 1.6, 1.1))
    GD = (("G", 1), ("D", -1))
    # la grenouille
    os_ = {"corps": (None, (0, 0.10, 0), (0, 0.32, 0)), "haut": ("corps", (0, 0.36, 0.02), (0, 0.62, 0.06))}
    for (c, s) in GD:
        os_["cuisse" + c] = ("corps", (s * 0.24, 0.20, -0.08), (s * 0.30, 0.05, 0.02))
        os_["bras" + c] = ("corps", (s * 0.19, 0.26, 0.18), (s * 0.23, 0.05, 0.27))
    p = Perso("v_grenouille", os_, haut=0.75)
    b = fondre(0.10, oeuf((0, 0.27, -0.05), (0.290, 0.215, 0.290)), oeuf((0, 0.42, 0.05), (0.285, 0.165, 0.235)))
    b = fondre(0.05, b, symetrique(boule((0.155, 0.575, 0.085), 0.112)))
    p.piece("peau", "ffffff", b, ["corps", "haut"], 0.016, 2200, 0.09, zone=z, matiere="teinte")
    p.piece("ventre", "fff4d8", garder(gonfler(b, 0.005), oeuf((0, 0.21, 0.26), (0.200, 0.150, 0.18))), ["corps"], 0.013, 480, 0.09, zone=z, trait=0)
    p.piece("pois", "c9c9d2", garder(gonfler(b, 0.005), unir(*[boule(q, r) for q, r in (((0.12, 0.47, -0.16), 0.055), ((-0.10, 0.44, -0.20), 0.065), ((0.02, 0.36, -0.32), 0.060), ((0.20, 0.33, -0.22), 0.045), ((-0.22, 0.31, -0.20), 0.05))])), ["corps", "haut"], 0.012, 500, 0.09, zone=z, trait=0, matiere="teinte")
    for (c, s) in GD:
        p.piece("cuisse", "f2f2f6", fondre(0.03, oeuf((s * 0.275, 0.165, -0.09), (0.105, 0.140, 0.190), rot(-20, 0, 0)), garder(oeuf((s * 0.315, 0.040, 0.09), (0.095, 0.045, 0.165)), lambda q: 0.004 - q[:, 1])), ["cuisse" + c], 0.014, 620, 0.05, zone=z, matiere="teinte")
        p.piece("bras", "f2f2f6", garder(fondre(0.03, boudin((s * 0.185, 0.27, 0.19), (s * 0.215, 0.06, 0.27), 0.052, 0.044), oeuf((s * 0.225, 0.035, 0.30), (0.075, 0.038, 0.085))), lambda q: 0.004 - q[:, 1]), ["bras" + c], 0.013, 420, 0.05, zone=z, matiere="teinte")
    frimousse(p, "visage", "ffffff", b, (0, 0.50), 0.60, 0.40, ["corps", "haut"], 34, 24, 0.007, 0.09)
    p.ecrire()
    # le canard
    os_ = {"corps": (None, (0, 0.12, 0), (0, 0.34, 0)), "tete": ("corps", (0, 0.44, 0.09), (0, 0.80, 0.12)), "houppe": ("tete", (0, 0.80, 0.08), (0.02, 0.94, 0.0)), "queue": ("corps", (0, 0.32, -0.30), (0, 0.46, -0.44))}
    for (c, s) in GD:
        os_["aile" + c] = ("corps", (s * 0.215, 0.40, 0.04), (s * 0.27, 0.26, -0.16))
        os_["pied" + c] = ("corps", (s * 0.10, 0.14, 0.0), (s * 0.11, 0.02, 0.06))
    p = Perso("v_canard", os_, haut=1.0)
    b = fondre(0.09, oeuf((0, 0.275, -0.05), (0.235, 0.190, 0.300)), oeuf((0, 0.40, 0.07), (0.150, 0.18, 0.140)), chemin([(0, 0.32, -0.28), (0, 0.41, -0.40), (0, 0.50, -0.42)], [0.095, 0.060, 0.026]))
    t = oeuf((0, 0.655, 0.095), (0.205, 0.200, 0.195))
    p.piece("corps", "ffffff", fondre(0.05, b, t), ["corps", "tete", "queue"], 0.015, 2400, 0.06, zone=z, matiere="teinte")
    p.piece("houppe", "ffffff", unir(chemin([(0, 0.83, 0.07), (0.01, 0.92, 0.03), (0.06, 0.955, 0.0)], [0.040, 0.030, 0.016]), chemin([(0, 0.83, 0.05), (-0.03, 0.90, -0.01), (-0.075, 0.915, -0.04)], [0.036, 0.026, 0.014])), ["houppe"], 0.010, 340, 0.05, zone=z, matiere="teinte")
    p.piece("bec", "f59a3c", fondre(0.02, oeuf((0, 0.600, 0.330), (0.088, 0.036, 0.115), rot(-6, 0, 0)), oeuf((0, 0.575, 0.305), (0.070, 0.026, 0.090))), ["tete"], 0.010, 420, 0.05, zone=z)
    for (c, s) in GD:
        p.piece("aile", "e3e3ea", fondre(0.02, oeuf((s * 0.238, 0.315, -0.04), (0.048, 0.110, 0.180), rot(18, 0, s * 8)), boule((s * 0.250, 0.250, -0.19), 0.038)), ["aile" + c], 0.012, 460, 0.05, zone=z, matiere="teinte")
        p.piece("pied", "f59a3c", garder(fondre(0.02, boudin((s * 0.10, 0.14, 0.0), (s * 0.105, 0.03, 0.01), 0.028, 0.028), oeuf((s * 0.110, 0.022, 0.060), (0.076, 0.028, 0.100))), lambda q: 0.004 - q[:, 1]), ["pied" + c], 0.010, 340, 0.05, zone=z)
    frimousse(p, "visage", "ffffff", fondre(0.05, b, t), (0, 0.690), 0.36, 0.22, ["tete"], 24, 18, 0.006, 0.06)
    p.ecrire()
    # le papillon : debout dans l'air, ses ailes battent autour de lui
    os_ = {"corps": (None, (0, 0.20, 0), (0, 0.50, 0)), "tete": ("corps", (0, 0.50, 0), (0, 0.70, 0))}
    for (c, s) in GD:
        os_["aile" + c] = ("corps", (s * 0.045, 0.40, -0.03), (s * 0.45, 0.50, -0.03))
    p = Perso("v_papillon", os_, haut=0.85)
    p.piece("corps", "6b5668", chemin([(0, 0.44, 0), (0, 0.32, 0), (0, 0.16, -0.02)], [0.070, 0.066, 0.036]), ["corps"], 0.012, 360, 0.05, zone=z)
    t = oeuf((0, 0.565, 0.01), (0.140, 0.128, 0.125))
    p.piece("tete", "ffe9cf", t, ["tete"], 0.012, 620, 0.05, zone=z)
    p.piece("antennes", "6b5668", symetrique(unir(chemin([(0.05, 0.67, 0.02), (0.10, 0.78, 0.03), (0.17, 0.82, 0.05)], [0.013, 0.011, 0.010]), boule((0.180, 0.825, 0.05), 0.028))), ["tete"], 0.009, 420, 0.05, zone=z, trait=0.6)
    for (c, s) in GD:
        a = fondre(0.04, oeuf((s * 0.315, 0.520, -0.03), (0.270, 0.190, 0.024), rot(0, 0, s * 28)), oeuf((s * 0.225, 0.235, -0.03), (0.175, 0.145, 0.022), rot(0, 0, s * -32)))
        p.piece("aile", "ffffff", a, ["aile" + c], 0.012, 1000, 0.05, zone=z, matiere="teinte")
        dedans = unir(oeuf((s * 0.365, 0.555, -0.03), (0.115, 0.085, 0.10), rot(0, 0, s * 28)), oeuf((s * 0.250, 0.215, -0.03), (0.075, 0.062, 0.10)), boule((s * 0.175, 0.455, -0.03), 0.040))
        p.piece("taches", "fff4d8", garder(gonfler(a, 0.005), dedans), ["aile" + c], 0.011, 620, 0.05, zone=z, trait=0)
        p.piece("bord", "bdbdc8", garder(gonfler(a, 0.004), lambda q, s=s: np.minimum(0.232 - np.hypot(q[:, 0] - s * 0.335, (q[:, 1] - 0.530) * 1.25), 0.145 - np.hypot(q[:, 0] - s * 0.235, q[:, 1] - 0.225) + 0.35 * np.clip(q[:, 1] - 0.30, 0, 1) * 9)), ["aile" + c], 0.011, 620, 0.05, zone=z, trait=0, matiere="teinte")
    frimousse(p, "visage", "ffe9cf", t, (0, 0.560), 0.25, 0.20, ["tete"], 20, 16, 0.005)
    p.ecrire()
    # l'escargot
    os_ = {"corps": (None, (0, 0.05, 0), (0, 0.10, 0.10)), "tete": ("corps", (0, 0.16, 0.30), (0, 0.50, 0.38)), "coquille": ("corps", (0, 0.16, -0.08), (0, 0.60, -0.08))}
    p = Perso("v_escargot", os_, haut=0.85)
    b = fondre(0.05, chemin([(0, 0.045, -0.50), (0, 0.075, -0.25), (0, 0.085, 0.05), (0, 0.13, 0.26), (0, 0.30, 0.345)], [0.030, 0.085, 0.110, 0.115, 0.100]), oeuf((0, 0.415, 0.36), (0.165, 0.150, 0.150)))
    p.piece("corps", "ffe2b8", garder(b, lambda q: 0.004 - q[:, 1]), ["corps", "tete"], 0.014, 1500, 0.07, zone=z)
    p.piece("cornes", "ffe2b8", symetrique(unir(chemin([(0.075, 0.53, 0.36), (0.105, 0.64, 0.37), (0.120, 0.71, 0.385)], [0.026, 0.021, 0.019]), boule((0.122, 0.725, 0.388), 0.040))), ["tete"], 0.010, 520, 0.05, zone=z)
    co = oeuf((0, 0.385, -0.085), (0.165, 0.290, 0.290))
    p.piece("coquille", "ffffff", co, ["coquille"], 0.015, 1300, 0.05, zone=z, matiere="teinte")
    for s in (1, -1):                                       # la spirale, des deux côtés
        A = np.linspace(0, 4.4 * np.pi, 46)
        l = []
        for a in A:
            r = 0.262 * (1 - a / A[-1]) ** 0.85 + 0.012
            l.append((s * 0.165 * np.sqrt(max(0.0, 1 - (r / 0.29) ** 2)), 0.385 + r * np.cos(a), -0.085 + r * np.sin(a)))
        p.piece("spirale", "a9a9b8", chemin(l, [0.020 - 0.009 * k / 45 for k in range(46)]), ["coquille"], 0.010, 1000, 0.05, zone=z, trait=0, matiere="teinte")
    frimousse(p, "visage", "ffe2b8", b, (0, 0.410), 0.29, 0.21, ["corps", "tete"], 22, 16, 0.006, 0.07)
    p.ecrire()
    # le moulinet : un bâton, six feuilles de papier, un coeur qui sourit
    os_ = {"pied": (None, (0, 0, 0), (0, 0.95, 0)), "helice": ("pied", (0, 1.02, 0.08), (0, 1.40, 0.08)), "coeur": ("pied", (0, 1.02, 0.14), (0, 1.10, 0.20))}
    p = Perso("v_moulinet", os_, haut=1.5)
    p.piece("baton", "b9794a", boudin((0, -0.08, 0), (0, 1.03, 0), 0.030, 0.026), ["pied"], 0.012, 260, 0.05, zone=z)
    p.piece("feuilles", "8fbf5a", symetrique(oeuf((0.115, 0.26, 0.0), (0.115, 0.045, 0.022), rot(0, 0, 32))), ["pied"], 0.011, 320, 0.05, zone=z)
    for k in range(6):
        R = rot(0, 0, 60 * k)
        q0 = V(0, 1.02, 0.08)
        def petale(q, R=R):
            u = (q - q0) @ R
            large = 0.150 * np.clip(u[:, 1] / 0.20, 0, 1) * np.sqrt(np.clip(1.0 - ((u[:, 1] - 0.22) / 0.23) ** 2, 0.0, 1.0))
            e = np.abs(u[:, 2] - 0.42 * (u[:, 0] + 0.02) * np.clip(u[:, 1] / 0.3, 0, 1)) - 0.014
            return np.maximum(np.maximum(np.abs(u[:, 0] - 0.05) - large, e), np.maximum(u[:, 1] - 0.45, -u[:, 1])) * 0.8
        p.piece("aile", "ffffff" if k % 2 else "c4c4d0", petale, ["helice"], 0.012, 420, 0.05, zone=z, matiere="teinte")
    c = oeuf((0, 1.02, 0.165), (0.125, 0.125, 0.060))
    p.piece("coeur", "fff0cc", c, ["coeur"], 0.011, 460, 0.05, zone=z)
    frimousse(p, "visage", "fff0cc", c, (0, 1.02), 0.21, 0.18, ["coeur"], 18, 16, 0.005)
    p.ecrire()
    # le cerf-volant
    os_ = {"corps": (None, (0, 0.62, 0), (0, 1.0, 0)), "q1": ("corps", (0, 0.10, 0), (0, -0.05, 0)), "q2": ("q1", (0, -0.08, 0), (0, -0.25, 0)), "q3": ("q2", (0, -0.27, 0), (0, -0.45, 0))}
    p = Perso("v_cerfvolant", os_, haut=1.2)
    z2 = ((-0.8, -0.7, -0.5), (0.8, 1.4, 0.6))
    haut_ = lambda q: np.where(q[:, 1] > 0.70, (q[:, 1] - 0.70) / 0.42, (0.70 - q[:, 1]) / 0.60)
    f = lambda q: smax_(np.maximum((np.abs(q[:, 0]) / 0.44 + haut_(q) - 1.0) * 0.30, np.abs(q[:, 2] - 0.10 * (1 - np.abs(q[:, 0]) / 0.44) * np.clip(1 - haut_(q), 0, 1)) - 0.020), np.abs(q[:, 0]) - 0.42, 0.02)
    p.piece("toile", "ffffff", f, ["corps"], 0.013, 1300, 0.05, zone=z2, matiere="teinte")
    p.piece("quart", "b9b9c6", garder(gonfler(f, 0.004), lambda q: np.maximum(-q[:, 0] * np.sign(q[:, 1] - 0.70), 0.03 - np.abs(q[:, 0])) + 0.0), ["corps"], 0.012, 700, 0.05, zone=z2, trait=0, matiere="teinte")
    p.piece("croix", "b9794a", unir(boudin((0, 0.12, -0.035), (0, 1.10, -0.035), 0.016), boudin((-0.42, 0.70, -0.035), (0.42, 0.70, -0.035), 0.016)), ["corps"], 0.010, 340, 0.05, zone=z2, trait=0.5)
    p.piece("fil", "6b5668", boudin((0, 0.10, 0), (0, -0.46, 0), 0.010), ["q1", "q2", "q3"], 0.008, 160, 0.05, zone=z2, trait=0)
    for k, y in enumerate((-0.06, -0.24, -0.43)):
        p.piece("noeud", ("f2667a", "ffd24a", "5fb0e8")[k], symetrique(fondre(0.01, oeuf((0.062, y, 0), (0.062, 0.044, 0.022), rot(0, 0, 20)), boule((0, y, 0), 0.022))), ["q%d" % (k + 1)], 0.009, 260, 0.05, zone=z2, trait=0.6)
    frimousse(p, "visage", "ffffff", f, (0, 0.72), 0.44, 0.34, ["corps"], 22, 18, 0.010)
    p.ecrire()
    # --- les bêtises : des tomates qu'elle a faites bleues, un mouton qu'elle a fait vert
    p = Perso("v_tomates", {"pied": (None, (0, 0, 0), (0, 0.30, 0)), "tige": ("pied", (0, 0.30, 0), (0, 1.0, 0)), "tomate": ("tige", (0, 0.72, 0.16), (0, 0.50, 0.20))}, haut=1.25)
    p.piece("pot", "d9794f", fondre(0.02, tour([(0.0, 0.200), (0.24, 0.262), (0.26, 0.262)]), anneau((0, 0.265, 0), 0.262, 0.038)), ["pied"], 0.015, 900, 0.05, zone=z)
    p.piece("terre", "6b4a3a", garder(oeuf((0, 0.25, 0), (0.25, 0.06, 0.25)), lambda q: 0.25 - q[:, 1]), ["pied"], 0.015, 240, 0.05, zone=z, trait=0)
    p.piece("tuteur", "b9794a", boudin((0.03, 0.2, -0.10), (0.0, 1.18, -0.10), 0.020, 0.017), ["pied"], 0.011, 180, 0.05, zone=z)
    p.piece("tige", "5f9a3c", chemin([(0, 0.26, -0.03), (0.03, 0.50, -0.07), (-0.02, 0.78, -0.06), (0.02, 1.02, -0.05), (0.0, 1.10, 0.0)], [0.032, 0.030, 0.026, 0.022, 0.014]), ["tige"], 0.011, 420, 0.05, zone=z)
    fe = [oeuf(V(0.0, y, -0.05) + V(np.sin(a) * 0.20, 0.02, np.cos(a) * 0.20), (0.075, 0.022, 0.150), rot(-14, np.degrees(a), 0)) for (y, a) in ((0.50, 1.9), (0.56, 4.3), (0.74, 3.3), (0.80, 1.1), (0.84, 5.2), (1.02, 2.5), (1.04, 4.6), (1.06, 0.4))]
    p.piece("feuilles", "7db84a", unir(*fe), ["tige"], 0.012, 1100, 0.05, zone=z)
    gr = oeuf((0, 0.555, 0.185), (0.190, 0.165, 0.175))
    p.piece("grosse", "ffffff", gr, ["tomate"], 0.013, 900, 0.05, zone=z, matiere="teinte")
    p.piece("autres", "ffffff", unir(*[oeuf(q, (r, r * 0.9, r)) for q, r in (((0.245, 0.68, 0.02), 0.110), ((-0.240, 0.76, 0.05), 0.120), ((-0.21, 0.43, 0.02), 0.095), ((0.12, 0.93, 0.08), 0.100))]), ["tige"], 0.013, 1000, 0.05, zone=z, matiere="teinte")
    et = lambda c, r: unir(*[oeuf(V(*c) + V(np.sin(a) * r * 0.6, 0, np.cos(a) * r * 0.6), (r * 0.22, 0.014, r * 0.62), rot(12, np.degrees(a), 0)) for a in np.arange(5) * 2 * np.pi / 5])
    p.piece("queues", "5f9a3c", unir(et((0, 0.715, 0.185), 0.13), boudin((0, 0.71, 0.185), (0, 0.80, 0.02), 0.016, 0.014)), ["tomate"], 0.010, 520, 0.05, zone=z, trait=0.5)
    p.piece("queues2", "5f9a3c", unir(et((0.245, 0.775, 0.02), 0.08), et((-0.240, 0.862, 0.05), 0.085), et((-0.21, 0.512, 0.02), 0.07), et((0.12, 1.016, 0.08), 0.07)), ["tige"], 0.010, 700, 0.05, zone=z, trait=0.5)
    frimousse(p, "visage", "ffffff", gr, (0, 0.545), 0.33, 0.26, ["tomate"], 22, 18, 0.006)
    p.ecrire()
    os_ = {"corps": (None, (0, 0.24, 0), (0, 0.55, 0)), "cou": ("corps", (0, 0.50, 0.24), (0, 0.58, 0.36)), "tete": ("cou", (0, 0.58, 0.36), (0, 0.64, 0.60))}
    for (c, s) in GD:
        os_["oreille" + c] = ("tete", (s * 0.15, 0.66, 0.40), (s * 0.30, 0.62, 0.40))
        for (n, zz) in (("av", 0.17), ("ar", -0.20)):
            os_[n + c] = ("corps", (s * 0.14, 0.25, zz), (s * 0.14, 0.02, zz))
    p = Perso("v_mouton", os_, haut=1.0)
    g = np.random.default_rng(3)
    laine = [oeuf((0, 0.47, -0.03), (0.285, 0.240, 0.350))]
    for k in range(26):
        a, h = 2.39996 * k, 1 - 1.75 * (k + 0.5) / 26
        r = np.sqrt(1 - h * h)
        laine.append(boule((0.255 * r * np.cos(a), 0.485 + 0.205 * h, -0.03 + 0.325 * r * np.sin(a)), 0.088 + 0.016 * g.random()))
    p.piece("laine", "ffffff", fondre(0.018, *laine), ["corps"], 0.016, 3000, 0.09, zone=z, matiere="teinte")
    t = fondre(0.04, oeuf((0, 0.625, 0.455), (0.165, 0.165, 0.165)), oeuf((0, 0.575, 0.560), (0.105, 0.085, 0.080)))
    p.piece("tete", "ffe9d2", fondre(0.05, t, boudin((0, 0.50, 0.24), (0, 0.58, 0.38), 0.110, 0.110)), ["cou", "tete"], 0.013, 1100, 0.06, zone=z)
    p.piece("toupet", "ffffff", fondre(0.015, boule((0, 0.775, 0.42), 0.090), boule((0.085, 0.755, 0.41), 0.072), boule((-0.085, 0.755, 0.41), 0.072), boule((0, 0.765, 0.33), 0.080)), ["tete"], 0.012, 700, 0.05, zone=z, matiere="teinte")
    p.piece("truffe", "f2909a", oeuf((0, 0.602, 0.640), (0.034, 0.020, 0.018)), ["tete"], 0.007, 120, 0.05, zone=z, trait=0)
    for (c, s) in GD:
        p.piece("oreille", "ffe9d2", oeuf((s * 0.225, 0.645, 0.400), (0.090, 0.036, 0.050), rot(0, 0, s * -18)), ["oreille" + c], 0.011, 220, 0.05, zone=z)
        for (n, zz) in (("av", 0.17), ("ar", -0.20)):
            p.piece("patte", "8a6a58", garder(boudin((s * 0.14, 0.28, zz), (s * 0.14, 0.035, zz), 0.050, 0.054), lambda q: 0.004 - q[:, 1]), [n + c], 0.012, 240, 0.05, zone=z)
    frimousse(p, "visage", "ffe9d2", t, (0, 0.640), 0.30, 0.24, ["tete"], 22, 18, 0.005)
    p.ecrire()


def palette_garance():
    """La grande palette de Garance, posée dans l'herbe : une planche de bois en forme de haricot, six flaques, le trou du pouce."""
    p = Perso("palette_garance", {"os": (None, (0, 0, 0), (0, 0.1, 0))}, haut=0.3)
    z = ((-3.4, -0.3, -3.0), (3.4, 0.5, 3.0))
    plan = lambda q: smin_(np.hypot(q[:, 0] / 2.95, q[:, 2] / 2.35) - 1.0, np.hypot((q[:, 0] - 1.9) / 1.25, (q[:, 2] + 0.9) / 1.35) - 1.0, 0.25) * 1.9
    trou = lambda q: 0.40 - np.hypot(q[:, 0] - 1.95, (q[:, 2] - 1.0) * 0.8)
    creux = lambda q: 0.55 - np.hypot(q[:, 0] - 2.95, q[:, 2] - 1.55)                      # l'échancrure, à côté du pouce
    def planche(q):
        d = np.maximum(np.maximum(plan(q), trou(q)), creux(q))
        e = np.abs(q[:, 1] - 0.0) - 0.075
        return np.where((d > -0.06) & (e > -0.06), np.hypot(np.maximum(d + 0.06, 0), np.maximum(e + 0.06, 0)) - 0.06, np.maximum(d, e)) * 0.8
    p.piece("bois", "d9a066", planche, ["os"], 0.050, 2200, zone=z)
    veines = garder(gonfler(planche, 0.006), lambda q: np.minimum(np.abs((q[:, 2] + 0.16 * np.sin(q[:, 0] * 1.3) + 0.35) % 0.62 - 0.31) - 0.022, 9.0))
    p.piece("veines", "c48a50", veines, ["os"], 0.045, 1500, zone=z, trait=0)
    C = dict(jaune="f4b81f", vert="5cb83c", bleu="3f97e8", violet="9a5fd8", rouge="ee4a34", orange="f58a1f")
    for k, (n, c) in enumerate(C.items()):
        a = np.radians(200 - 48 * k)
        x, z_ = -0.30 + 1.95 * np.cos(a), -0.22 + 1.45 * -np.sin(a)
        l = [oeuf((x, 0.075, z_), (0.52, 0.070, 0.46))]
        for j in range(5):
            b = j * 1.31 + k
            l.append(oeuf((x + 0.40 * np.cos(b), 0.070, z_ + 0.36 * np.sin(b)), (0.20 + 0.05 * (j % 2), 0.055, 0.19)))
        p.piece("flaque_" + n, c, fondre(0.09, *l), ["os"], 0.026, 700, zone=z, matiere="encre" if False else "uni", trait=0.6)
        print("   flaque", n, round(float(x), 3), round(float(z_), 3))
    p.ecrire()


def smin_(a, b, k):
    return -smax_(-a, -b, k)


def smax_(a, b, k):
    h = np.clip(0.5 - 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h + k * h * (1 - h)


def sapins():
    """Les sapins de la montagne : des jupes rondes, l'une sur l'autre, au bord en festons qui retombe."""
    SEUL = {"corps": (None, (0, 0, 0), (0, 1, 0))}
    O = ["corps"]
    z = ((-2.4, -.4, -2.4), (2.4, 9, 2.4))
    for nom, graine, H, R, verts in (("arbre_c", 2, 6.4, 1.75, ("2f6f55", "3c8560", "4f9c6a", "69b276")), ("arbre_d", 5, 8.0, 1.60, ("2a6458", "367a62", "478f6b", "5fa877"))):
        g = np.random.default_rng(graine)
        p = Perso(nom, SEUL, haut=H)
        p.piece("tronc", "7d5140", onduler(fondre(0.12, tour([(-0.25, 0.36), (0.15, 0.25), (1.2, 0.19), (2.2, 0.15)]),
                *[chemin([(0, 0.28, 0), (0.42 * np.cos(a), 0.0, 0.42 * np.sin(a)), (0.62 * np.cos(a), -0.15, 0.62 * np.sin(a))], [0.17, 0.09, 0.04]) for a in (0.5, 2.4, 4.4)]), 0.015, 8, graine), O, 0.045, 420, zone=z)
        n = 4 if H < 7 else 5
        for k in range(n):
            u = k / (n - 0.0)
            y0, y1 = 1.05 + (H - 1.9) * u, 1.05 + (H - 1.9) * min(1.0, u + 1.55 / n) + 0.9 * (k == n - 1)
            r0, nf, ph, dx = R * (1 - 0.80 * u), 9 - k, g.uniform(0, 6), g.normal(0, 0.05, 2)
            def f(q, y0=y0, y1=y1, r0=r0, nf=nf, ph=ph, dx=dx):
                x, h, w = q[:, 0] - dx[0], q[:, 1], q[:, 2] - dx[1]
                a = np.arctan2(w, x) + ph
                r = np.hypot(x, w)
                fest = np.abs(np.sin(a * nf / 2)) ** 0.7                    # les festons
                t_ = np.clip((h - y0) / (y1 - y0), -0.3, 1)
                env = r0 * np.clip(1 - t_, 0, 1.3) ** 0.86 * (0.90 + 0.10 * fest) + 0.13
                bas = y0 + 0.30 * r0 * (0.55 - 0.75 * fest) * np.clip(r / r0, 0, 1.2) ** 2 + 0.34 * r0 * np.clip(1 - r / r0, 0, 1)      # creux dessous, les pointes retombent
                return 0.06 * np.logaddexp(np.logaddexp((r - env) * 0.72 / 0.06, (bas - h) * 0.8 / 0.06), (np.hypot(r, np.maximum(h - y1 + 0.12, 0)) - 0.15 - 9 * (h < y1 - 0.12)) / 0.06)
            c = verts[min(k, 3)]
            v, nr, t2 = mailler(onduler(f, 0.022, 7.5, graine + k), 0.075, int(1500 - 190 * k), z)
            hb = np.clip((v[:, 1] - y0 + 0.2) / (y1 - y0), 0, 1)
            p.brut("feuilles_%d" % k, c, v, nr, t2, O, matiere="feuilles", trait=1.0, fonce=[("1f4a4a", 0.75 * (1 - np.clip(hb / 0.30, 0, 1)) ** 1.4), ("9ad08c", 0.42 * np.clip((hb - 0.25) / 0.75, 0, 1))])
        p.ecrire()


def wagon():
    """Le wagonnet de la Mine : une cuve ronde qui prend la couleur qu'on lui donne, une banquette, une lampe devant, une petite cloche. Ses roues sont à part."""
    SEUL = {"corps": (None, (0, 0, 0), (0, 1, 0))}
    O = ["corps"]
    z = ((-1.1, -.1, -1.5), (1.1, 1.8, 1.6))
    def cuve(e, bas, haut):                                      # une baignoire : ovale, qui s'évase vers le haut
        def f(q):
            k = np.clip((q[:, 1] - 0.36) / 0.80, 0, 1)
            rx, rz = 0.60 + 0.16 * k ** 0.7 + e, 0.90 + 0.20 * k ** 0.7 + e
            n = (np.abs(q[:, 0] / rx) ** 3.2 + np.abs(q[:, 2] / rz) ** 3.2) ** (1 / 3.2)
            return np.maximum((n - 1) * 0.62, np.maximum(bas - q[:, 1], q[:, 1] - haut))
        return f
    p = Perso("wagon", SEUL, haut=1.4)
    dehors, dedans = cuve(0, 0.40, 1.10), cuve(-0.085, 0.50, 1.3)
    coque = lambda q: 0.03 * np.logaddexp(dehors(q) / 0.03, -dedans(q) / 0.03)
    p.piece("cuve", "ffffff", coque, O, 0.034, 2600, zone=z, matiere="teinte")
    bord = lambda q: np.hypot(np.maximum(np.abs(cuve(-0.04, -9, 9)(q)) - 0.018, 0), q[:, 1] - 1.11) - 0.05
    p.piece("bord", "4d5a78", bord, O, 0.03, 1500, zone=z)
    cercle = lambda q: np.hypot(np.maximum(np.abs(cuve(0.005, -9, 9)(q)) - 0.012, 0), np.maximum(np.abs(q[:, 1] - 0.62) - 0.05, 0)) - 0.018
    p.piece("cercle", "4d5a78", cercle, O, 0.028, 1400, zone=z)
    clous = unir(*[oeuf((s * 0.70, 0.62, d), (0.05, 0.05, 0.05)) for s in (-1, 1) for d in (-0.62, 0, 0.62)], *[oeuf((d, 0.62, s * 1.0), (0.05, 0.05, 0.05)) for s in (-1, 1) for d in (-0.32, 0.32)])
    chassis = unir(boite((0, 0.36, 0), (0.44, 0.07, 1.16), 0.05), *[boudin((-0.62, 0.27, d), (0.62, 0.27, d), 0.05) for d in (-0.6, 0.6)], *[boudin((0, 0.36, s * 1.1), (0, 0.36, s * 1.30), 0.06) for s in (-1, 1)],
                   *[oeuf((0, 0.36, s * 1.34), (0.15, 0.15, 0.06)) for s in (-1, 1)])
    p.piece("chassis", "3c4a6b", unir(chassis, clous), O, 0.026, 2000, zone=z)
    p.piece("banc", "b07a45", boite((0, 0.62, -0.42), (0.56, 0.06, 0.30), 0.05), O, 0.03, 300, zone=z)
    p.piece("fond", "8a5a36", boite((0, 0.50, 0.05), (0.52, 0.03, 0.80), 0.02), O, 0.04, 200, zone=z)
    p.piece("patte", "3c4a6b", unir(boudin((0, 1.10, 1.02), (0, 1.26, 1.16), 0.04), anneau((0, 1.28, 1.24), 0.155, 0.03, rot(90, 0, 0)), tour([(1.12, 0.03), (1.16, 0.06), (1.20, 0.02)], (0, 0, 1.2)),
            boudin((0.50, 1.10, 0.80), (0.50, 1.40, 0.80), 0.028), boudin((0.50, 1.40, 0.80), (0.50, 1.40, 0.98), 0.024)), O, 0.022, 900, zone=z)
    p.piece("lampe", "ffe2a0", oeuf((0, 1.28, 1.24), (0.14, 0.14, 0.12)), O, 0.026, 400, zone=z, matiere="lampe", trait=0)
    p.piece("cloche", "f0b84a", unir(tour([(1.17, 0.115), (1.19, 0.118), (1.24, 0.085), (1.33, 0.066), (1.37, 0.03), (1.385, 0.01)], (0.50, 0, 0.98)), oeuf((0.50, 1.165, 0.98), (0.032, 0.032, 0.032))), O, 0.018, 600, zone=z)
    p.ecrire()
    p = Perso("roue_wagon", SEUL, haut=0.3)                      # l'axe est le long de x
    def roue(q):
        r, x = np.hypot(q[:, 1], q[:, 2]), np.abs(q[:, 0])
        rayons = np.min([np.hypot(np.abs(q[:, 1] * np.cos(a) - q[:, 2] * np.sin(a)), q[:, 0]) - 0.032 for a in np.arange(3) * np.pi / 3], axis=0)
        jante = np.maximum(np.abs(r - 0.225) - 0.040, x - 0.055)
        return np.minimum(np.minimum(jante, np.maximum(np.abs(r - 0.245) - 0.045, np.abs(q[:, 0] + 0.05) - 0.018)), np.minimum(np.maximum(rayons, r - 0.22), np.maximum(r - 0.07, x - 0.085))) - 0.008
    p.piece("roue", "5a6a86", roue, O, 0.020, 1300, zone=((-.2, -.35, -.35), (.2, .35, .35)))
    p.ecrire()


TOUS = dict(wagon=wagon, sapins=sapins, croquis_vivants=croquis_vivants, palette_garance=palette_garance, ocre=ocre, lit=lit, collection=collection, etal=etal, plume_perdue=plume_perdue, fusain=fusain, garance=garance, petite=petite, pantins=pantins, outils=outils, tache=tache, roi=roi, chat=chat, gomme=gomme, buvard=buvard, tampon=tampon, taillecrayon=taillecrayon, punaise=punaise, colle=colle, faufil=faufil, cameleon=cameleon, agrafeuse=agrafeuse, adhesif=adhesif, plume=plume, decor=decor, outremer=outremer, sepiole=sepiole, marine=marine, coquilles=coquilles, recits=recits)
if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    noms = sys.argv[1:] or list(TOUS)
    with ProcessPoolExecutor(4) as ex:
        for r in [ex.submit(TOUS[n]) for n in noms]:
            r.result()
