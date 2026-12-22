#!/usr/bin/env python3
"""Sculpte les personnages du jeu :  personnages.py [nom...]"""
import sys

import numpy as np

from sculpture import (V, Perso, anneau, boite, boudin, boule, chemin, fondre, garder, gonfler, mailler, oeuf, onduler, projeter,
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


def main(m, x, y, e=1.0):
    """Une main de dessin animé : une paume, trois doigts, un pouce."""
    f = [oeuf((m * x, y - 0.035 * e, 0.004), (0.036 * e, 0.05 * e, 0.046 * e))]
    for k, dz in enumerate((-0.027, 0.003, 0.033)):
        f.append(chemin([(m * x, y - 0.06 * e, dz * e), (m * (x - 0.004), y - 0.098 * e, dz * 1.15 * e), (m * (x - 0.018), y - 0.122 * e, dz * 1.1 * e)],
                        [0.0195 * e, 0.0185 * e, 0.0155 * e]))
    f.append(chemin([(m * (x - 0.012), y - 0.022 * e, 0.03 * e), (m * (x - 0.03), y - 0.055 * e, 0.062 * e), (m * (x - 0.034), y - 0.078 * e, 0.066 * e)],
                    [0.02 * e, 0.018 * e, 0.015 * e]))
    return fondre(0.014, *f)


# ------------------------------------------------------------------------------------------------ Ocre
def ocre():
    os_ = squelette(1.5, 0.845, 0.675, 0.55, 0.47, 0.29, 0.12, 0.52, 0.66, 0.96, 1.4, 0.168, 0.088)
    os_["foulard0"] = ("torse", (0.05, 0.93, -0.13), (0.06, 0.88, -0.22))
    os_["foulard1"] = ("foulard0", (0.06, 0.88, -0.22), (0.07, 0.83, -0.33))
    os_["foulard2"] = ("foulard1", (0.07, 0.83, -0.33), (0.08, 0.78, -0.45))
    os_["meche"] = ("tete", (0.02, 1.40, 0.10), (0.05, 1.47, 0.2))
    os_["dos"] = ("torse", (0, 0.72, -0.24), (0, 0.72, -0.24))
    os_["mainG"] = ("avbrasG", (0.198, 0.535, 0.0), (0.198, 0.44, 0.0))
    os_["mainD"] = ("avbrasD", (-0.198, 0.513, 0.0), (-0.198, 0.42, 0.0))
    for (c, m) in (("G", 1), ("D", -1)):
        os_["pied" + c] = ("tibia" + c, (m * 0.09, 0.085, -0.01), (m * 0.096, 0.04, 0.15))
    os_["beret"] = ("tete", (0, 1.34, -0.02), (-0.03, 1.5, -0.04))
    os_["nuque"] = ("tete", (0, 1.10, -0.19), (0, 0.96, -0.26))
    p = Perso("ocre", os_, haut=1.5)
    # la tête : un oeuf large, des joues, un petit nez retroussé
    crane = fondre(0.09, oeuf((0, 1.19, -0.005), (0.235, 0.225, 0.222)), symetrique(oeuf((0.095, 1.085, 0.055), (0.115, 0.098, 0.125))),
                   oeuf((0, 1.035, 0.06), (0.09, 0.06, 0.1)))
    peau = fondre(0.028, crane, oeuf((0, 1.118, 0.236), (0.026, 0.023, 0.03)))
    peau = fondre(0.02, peau, symetrique(oeuf((0.232, 1.13, -0.01), (0.034, 0.055, 0.044), rot(0, 20, -12))))
    peau = fondre(0.03, peau, boudin((0, 1.05, -0.01), (0, 0.88, -0.01), 0.068))
    p.piece("peau", "fad2b2", peau, ["tete", "torse"], 0.0085, 2800, 0.02)
    v, n, t, uv = projeter(crane, -0.2, 0.2, 0.99, 1.325, 26, 24)
    p.brut("visage", "fad2b2", v, n, t, ["tete"], matiere="visage", trait=0, uv=uv)
    # les cheveux : une masse, creusée devant, et des mèches en bataille
    masse = ronger(oeuf((0, 1.225, -0.028), (0.262, 0.248, 0.25)), oeuf((0, 1.10, 0.23), (0.235, 0.185, 0.2)))
    m = [masse]
    for (a, b, c, r) in (((-0.02, 1.36, 0.15), (-0.12, 1.335, 0.232), (-0.165, 1.265, 0.225), 0.05),
                         ((0.03, 1.37, 0.15), (-0.02, 1.335, 0.25), (-0.065, 1.275, 0.262), 0.052),
                         ((0.06, 1.37, 0.15), (0.075, 1.335, 0.245), (0.05, 1.28, 0.262), 0.045),
                         ((0.1, 1.36, 0.12), (0.17, 1.32, 0.19), (0.185, 1.25, 0.196), 0.05),
                         ((-0.2, 1.27, 0.05), (-0.247, 1.18, 0.09), (-0.235, 1.09, 0.10), 0.042),
                         ((0.2, 1.27, 0.05), (0.247, 1.18, 0.09), (0.235, 1.09, 0.10), 0.042),
                         ((-0.18, 1.15, -0.16), (-0.215, 1.05, -0.19), (-0.27, 1.00, -0.2), 0.06),
                         ((0.18, 1.15, -0.16), (0.215, 1.05, -0.19), (0.27, 1.00, -0.2), 0.06),
                         ((-0.07, 1.12, -0.21), (-0.09, 1.02, -0.245), (-0.12, 0.965, -0.29), 0.065),
                         ((0.07, 1.12, -0.21), (0.08, 1.02, -0.245), (0.09, 0.955, -0.30), 0.065)):
        m.append(chemin([a, b, c], [r, r * 0.8, r * 0.18]))
    p.piece("cheveux", "8f5230", fondre(0.022, *m), ["tete", "nuque"], 0.0085, 3400, 0.05, matiere="cheveux")
    # une mèche trempée dans la peinture
    p.piece("meche", "19b3a6", chemin([(0.07, 1.335, 0.225), (0.056, 1.293, 0.262), (0.04, 1.262, 0.263)], [0.034, 0.028, 0.006]), ["tete", "meche"], 0.006, 300, 0.05)
    # le béret, large et mou, de travers
    R = rot(-12, 0, 14)
    c = V(-0.035, 1.405, -0.04)
    b = fondre(0.05, oeuf(c, (0.292, 0.085, 0.285), R), oeuf(c + V(-0.10, 0.012, -0.05), (0.18, 0.082, 0.18), R))
    p.piece("beret", "e2492f", onduler(b, 0.006, 16, 2), ["beret"], 0.010, 1500)
    p.piece("bord", "a82f20", anneau((-0.012, 1.352, -0.02), 0.223, 0.024, R, (1, 1, 1)), ["beret"], 0.008, 900)
    p.piece("tige", "a82f20", chemin([c + V(0.0, 0.075, 0), c + V(-0.01, 0.115, 0.005), c + V(-0.03, 0.14, 0.01)], [0.018, 0.014, 0.017]), ["beret"], 0.005, 160)
    # la blouse : courte, évasée, avec des plis
    bl = tour([(0.44, 0.243), (0.47, 0.244), (0.56, 0.212), (0.68, 0.178), (0.78, 0.168), (0.85, 0.155), (0.89, 0.12), (0.915, 0.08)], plis=7, creux=0.017, zplat=0.86)
    bl = fondre(0.04, bl, symetrique(boule((0.135, 0.845, 0), 0.062)))
    p.piece("blouse", "18949c", bl, ["bassin", "torse", "cuisseG", "cuisseD"], 0.0095, 2600, 0.05)
    p.piece("ourlet", "127078", garder(gonfler(bl, 0.006), lambda q: np.abs(q[:, 1] - 0.462) - 0.014), ["bassin", "cuisseG", "cuisseD"], 0.008, 900, 0.05)
    p.piece("poche", "127078", boite((0.09, 0.60, 0.172), (0.05, 0.045, 0.018), 0.012, rot(-14, 26, 0)), ["torse", "bassin"], 0.007, 260, 0.05)
    for (x, y, z, r, co) in ((-0.085, 0.66, 0.140, 0.027, "f4b81f"), (-0.12, 0.60, 0.142, 0.016, "e2492f"), (0.03, 0.545, 0.188, 0.02, "f7ecd6"), (0.12, 0.51, 0.168, 0.024, "8a63d2"),
                             (-0.05, 0.52, 0.192, 0.014, "19b3a6")):
        p.piece("tache", co, garder(gonfler(bl, 0.0025), boule((x, y, z), r)), ["torse", "bassin"], 0.005, 200, 0.05, trait=0)
    # les manches retroussées, les avant-bras, les mains (un bras un peu plus long que l'autre : c'est voulu)
    for (c, s, k) in (("G", 1, 0.0), ("D", -1, 0.022)):
        f = fondre(0.03, boudin((s * 0.155, 0.845, 0), (s * 0.186, 0.70, 0.0), 0.058, 0.06), boudin((s * 0.186, 0.70, 0), (s * 0.19, 0.655, 0.003), 0.063, 0.058))
        p.piece("manche", "18949c", f, ["torse", "bras" + c, "avbras" + c], 0.009, 700, 0.03)
        p.piece("revers", "f7ecd6", anneau((s * 0.19, 0.645, 0.003), 0.046, 0.019, None, (1, 1.05, 1)), ["avbras" + c, "bras" + c], 0.007, 420, 0.02)
        f = fondre(0.025, boudin((s * 0.19, 0.68, 0), (s * 0.197, 0.545 - k, 0.004), 0.040, 0.034), main(s, 0.198, 0.535 - k, 1.2))
        p.piece("main", "fad2b2", f, ["avbras" + c, "main" + c], 0.006, 1500, 0.03)
        # les jambes et de bonnes bottes
        f = boudin((s * 0.088, 0.50, 0), (s * 0.09, 0.19, 0), 0.083, 0.068)
        p.piece("jambe", "3b3a66", f, ["bassin", "cuisse" + c, "tibia" + c], 0.009, 600, 0.04)
        bo = fondre(0.05, boudin((s * 0.09, 0.215, -0.005), (s * 0.09, 0.09, -0.005), 0.078, 0.07), oeuf((s * 0.096, 0.072, 0.052), (0.077, 0.066, 0.132)))
        bo = garder(bo, lambda q: 0.012 - q[:, 1])
        p.piece("botte", "c47b3c", bo, ["tibia" + c, "pied" + c], 0.008, 1300, 0.03)
        p.piece("rebord", "e6b070", anneau((s * 0.09, 0.225, -0.005), 0.068, 0.02), ["tibia" + c], 0.007, 420)
        p.piece("semelle", "6b3f22", garder(gonfler(bo, 0.007), lambda q: np.abs(q[:, 1] - 0.012) - 0.017), ["tibia" + c, "pied" + c], 0.008, 420, 0.03)
    # le foulard et ses deux pans
    f = fondre(0.02, anneau((0, 0.925, -0.005), 0.098, 0.05, rot(8, 0, 3), (1.05, 0.95, 1.0)), anneau((0, 0.955, 0.0), 0.088, 0.036, rot(-4, 0, -6)))
    p.piece("foulard", "f4b81f", onduler(f, 0.006, 32, 3), ["torse"], 0.008, 1500)
    f = fondre(0.02, oeuf((0.05, 0.92, -0.14), (0.038, 0.034, 0.036)))
    p.piece("noeud", "f4b81f", f, ["foulard0"], 0.007, 260)
    f = unir(chemin([(0.05, 0.92, -0.14), (0.06, 0.88, -0.22), (0.07, 0.83, -0.33), (0.08, 0.78, -0.45)], [0.022, 0.04, 0.05, 0.046]))
    plat = lambda q: np.abs((q - V(0.05, 0.92, -0.14)) @ (V(0, 0.93, -0.36) / np.linalg.norm(V(0, 0.93, -0.36))) - 0.0) - 0.0095
    p.piece("pan", "f4b81f", garder(f, plat), ["foulard0", "foulard1", "foulard2"], 0.007, 600, 0.03)
    # la sacoche en bandoulière
    s = anneau((0.0, 0.70, 0.0), 0.225, 0.013, rot(0, 0, 47), (1.0, 1.7, 0.86))
    p.piece("sangle", "8a5530", garder(s, lambda q: 0.55 - q[:, 1]), ["torse"], 0.007, 700)
    R = rot(0, -78, 0)
    p.piece("sacoche", "a9683a", boite((-0.232, 0.525, 0.01), (0.085, 0.07, 0.04), 0.022, R), ["bassin", "torse"], 0.008, 500, 0.05)
    p.piece("rabat", "8a5530", boite((-0.255, 0.555, 0.01), (0.09, 0.046, 0.026), 0.014, R), ["bassin", "torse"], 0.008, 400, 0.05)
    p.piece("boucle", "f4c94a", boule((-0.287, 0.525, 0.005), 0.014), ["bassin", "torse"], 0.005, 90, 0.05)
    # trois petites fioles de couleur, à la ceinture
    for k, (a, co) in enumerate(((118, "f4b81f"), (142, "2f7fd0"), (166, "e2492f"))):
        x, z = 0.215 * np.sin(np.radians(a)), 0.19 * np.cos(np.radians(a))
        p.piece("fiole", co, tour([(0.545, 0.024), (0.56, 0.031), (0.605, 0.029), (0.625, 0.016), (0.64, 0.016)], c=(x, 0, z)), ["bassin", "torse"], 0.006, 220, 0.05, matiere="metal")
        p.piece("bouchon", "d8a86a", boudin((x, 0.635, z), (x, 0.66, z), 0.019), ["bassin", "torse"], 0.006, 90, 0.05)
    p.piece("ceinture", "8a5530", garder(gonfler(bl, 0.008), lambda q: np.abs(q[:, 1] - 0.585) - 0.013), ["bassin", "torse"], 0.008, 700, 0.05)
    p.ecrire()
    pinceau()


def pinceau():
    p = Perso("pinceau", {"os": (None, (0, 0, 0), (0, 1, 0))})
    p.piece("manche", "d9954a", unir(chemin([(0, -0.62, 0), (0, -0.4, 0), (0, 0.0, 0), (0, 0.36, 0)], [0.012, 0.026, 0.034, 0.022])), ["os"], 0.008, 500, zone=((-.3, -.8, -.3), (.3, 1.2, .3)))
    p.piece("bague", "e2492f", boudin((0, -0.50, 0), (0, -0.44, 0), 0.026, 0.028), ["os"], 0.006, 200, zone=((-.3, -.8, -.3), (.3, 1.2, .3)))
    p.piece("virole", "cdd3e0", tour([(0.34, 0.03), (0.38, 0.034), (0.42, 0.045), (0.53, 0.06), (0.55, 0.058)]), ["os"], 0.006, 500, matiere="metal", zone=((-.3, -.8, -.3), (.3, 1.2, .3)))
    t = tour([(0.52, 0.055), (0.58, 0.078), (0.66, 0.090), (0.74, 0.072), (0.82, 0.036), (0.88, 0.006)], plis=9, creux=0.004)
    p.piece("poils", "ffffff", t, ["os"], 0.007, 900, matiere="poils", zone=((-.3, -.8, -.3), (.3, 1.2, .3)))
    p.ecrire()


# ------------------------------------------------------------------------------------------------ Garance
def garance():
    os_ = squelette(1.8, 1.24, 0.98, 0.78, 0.80, 0.45, 0.12, 0.84, 1.0, 1.39, 1.8, 0.175, 0.085)
    os_["mainD"] = ("avbrasD", (-0.208, 0.72, 0.0), (-0.208, 0.68, 0.0))
    p = Perso("garance", os_, haut=1.85)
    crane = fondre(0.08, oeuf((0, 1.585, 0), (0.165, 0.185, 0.17)), oeuf((0, 1.475, 0.045), (0.09, 0.085, 0.1)))
    peau = fondre(0.022, crane, chemin([(0, 1.575, 0.165), (0, 1.535, 0.195), (0, 1.52, 0.188)], [0.014, 0.02, 0.018]))
    peau = fondre(0.018, peau, symetrique(oeuf((0.163, 1.54, -0.005), (0.022, 0.042, 0.032))))
    peau = fondre(0.03, peau, boudin((0, 1.5, -0.01), (0, 1.26, -0.012), 0.05))
    p.piece("peau", "eab48c", peau, ["tete", "torse"], 0.008, 2300, 0.025)
    v, n, t, uv = projeter(crane, -0.145, 0.145, 1.42, 1.70, 24, 24)
    p.brut("visage", "eab48c", v, n, t, ["tete"], matiere="visage", trait=0, uv=uv)
    masse = ronger(oeuf((0, 1.625, -0.02), (0.187, 0.195, 0.187)), oeuf((0, 1.52, 0.18), (0.165, 0.145, 0.16)))
    m = [masse, oeuf((0.02, 1.86, -0.07), (0.125, 0.115, 0.12))]
    for (a, b, c, r) in (((0, 1.79, 0.08), (-0.1, 1.74, 0.155), (-0.17, 1.62, 0.115), 0.042), ((0, 1.79, 0.08), (0.1, 1.74, 0.155), (0.17, 1.62, 0.115), 0.042),
                         ((-0.16, 1.62, 0.09), (-0.185, 1.5, 0.09), (-0.16, 1.40, 0.10), 0.026), ((0.16, 1.62, 0.09), (0.185, 1.5, 0.09), (0.165, 1.42, 0.10), 0.024),
                         ((0.05, 1.93, -0.1), (0.13, 1.99, -0.12), (0.19, 1.965, -0.13), 0.035), ((-0.03, 1.94, -0.08), (-0.08, 2.0, -0.1), (-0.14, 1.99, -0.1), 0.03)):
        m.append(chemin([a, b, c], [r, r * 0.8, r * 0.2]))
    p.piece("cheveux", "b3263a", fondre(0.02, *m), ["tete"], 0.0085, 2800)
    p.piece("meche", "efe6dc", chemin([(0.055, 1.795, 0.105), (0.125, 1.735, 0.17), (0.178, 1.63, 0.13)], [0.018, 0.022, 0.008]), ["tete"], 0.006, 300)
    for (a, b, co) in (((-0.16, 1.93, -0.02), (0.18, 1.80, -0.12), "f4b81f"), ((0.17, 1.95, 0.0), (-0.12, 1.79, -0.13), "2f7fd0")):
        a, b = V(*a), V(*b)
        p.piece("pinceau", "d9954a", boudin(b, a, 0.008, 0.011), ["tete"], 0.006, 160)
        p.piece("pointe", co, oeuf(a + (a - b) * 0.09, (0.02, 0.034, 0.02), rot(0, 0, 60 if a[0] < 0 else -60)), ["tete"], 0.005, 160)
    lun = symetrique(anneau((0.062, 1.565, 0.183), 0.043, 0.0065, rot(90, 0, 0) @ rot(0, 0, -14)))
    p.piece("lunettes", "2a2238", unir(lun, boudin((-0.02, 1.57, 0.196), (0.02, 1.57, 0.196), 0.006)), ["tete"], 0.0045, 900, trait=0)
    # la grande robe-manteau, le tablier, le châle
    ro = tour([(0.10, 0.30), (0.14, 0.302), (0.45, 0.235), (0.78, 0.165), (0.92, 0.132), (1.05, 0.142), (1.18, 0.15), (1.25, 0.125), (1.30, 0.07)], plis=9, creux=0.022, zplat=0.84)
    ro = fondre(0.04, ro, symetrique(boule((0.14, 1.235, 0), 0.058)))
    p.piece("robe", "574a9c", ro, ["bassin", "torse", "cuisseG", "cuisseD", "tibiaG", "tibiaD"], 0.012, 2800, 0.08)
    ta = garder(gonfler(ro, 0.011), lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) - (0.11 + 0.10 * np.clip(0.95 - q[:, 1], 0, 1)), 0.24 - q[:, 1]), np.maximum(q[:, 1] - 1.12, -q[:, 2])))
    p.piece("tablier", "f3e3c3", ta, ["bassin", "torse", "cuisseG", "cuisseD", "tibiaG", "tibiaD"], 0.009, 1600, 0.08)
    for (x, y, r, co) in ((-0.10, 0.62, 0.035, "f4b81f"), (0.08, 0.50, 0.045, "e2492f"), (0.02, 0.74, 0.024, "19b3a6"), (-0.05, 0.40, 0.03, "2f7fd0"), (0.12, 0.70, 0.02, "6eb23a"), (-0.13, 0.46, 0.022, "e2492f")):
        p.piece("tache", co, garder(garder(gonfler(ro, 0.014), lambda q, x=x, y=y, r=r: np.hypot(q[:, 0] - x, (q[:, 1] - y) * 0.8) - r), lambda q: -q[:, 2]),
                ["bassin", "torse", "cuisseG", "cuisseD", "tibiaG", "tibiaD"], 0.007, 240, 0.08, trait=0)
    f = garder(anneau((0, 1.235, 0.0), 0.135, 0.056, rot(14, 0, 0), (1.12, 1.0, 1.0)), lambda q: q[:, 1] - 1.36)
    p.piece("chale", "e8895a", onduler(f, 0.007, 26, 4), ["torse"], 0.009, 1300)
    for (c, s) in (("G", 1), ("D", -1)):
        f = fondre(0.03, boudin((s * 0.155, 1.235, 0), (s * 0.195, 0.99, 0), 0.052, 0.052), boudin((s * 0.195, 0.99, 0), (s * 0.204, 0.84, 0.003), 0.052, 0.066))
        p.piece("manche", "574a9c", f, ["torse", "bras" + c, "avbras" + c], 0.010, 800, 0.03)
        p.piece("main", "eab48c", fondre(0.02, boudin((s * 0.204, 0.86, 0.003), (s * 0.207, 0.78, 0.004), 0.028, 0.025), main(s, 0.208, 0.775, 0.92)), ["avbras" + c], 0.006, 1100)
        f = fondre(0.03, oeuf((s * 0.09, 0.055, 0.05), (0.06, 0.052, 0.13)), boudin((s * 0.088, 0.24, 0), (s * 0.09, 0.08, 0), 0.045))
        p.piece("bottine", "6b3f22", garder(f, lambda q: 0.004 - q[:, 1]), ["tibia" + c], 0.009, 500)
    p.ecrire()


# ------------------------------------------------------------------------------------------------ les pantins
def pantin(nom, teinte, forme, extra):
    """Un mannequin de peintre : bois tourné, boules aux articulations, un visage peint, et des habits à lui."""
    bois, fonce = "e3b277", "b67c45"
    os_ = squelette(1.5, 0.93, 0.74, 0.56, 0.56, 0.33, 0.10, 0.60, 0.72, 1.04, 1.4, 0.205, 0.095)
    p = Perso("pantin_" + nom, os_, haut=1.55)
    g = forme.get("large", 1.0)
    crane = fondre(0.05, oeuf((0, 1.225, 0), (0.175, 0.21, 0.175)), oeuf((0, 1.13, 0.015), (0.12, 0.11, 0.125)))
    p.piece("tete", bois, fondre(0.012, crane, boule((0, 1.18, 0.178), 0.026)), ["tete"], 0.009, 1300)
    v, n, t, uv = projeter(crane, -0.15, 0.15, 1.055, 1.345, 20, 20)
    p.brut("visage", bois, v, n, t, ["tete"], matiere="visage", trait=0, uv=uv)
    p.piece("cou", fonce, boudin((0, 1.03, 0), (0, 0.97, 0), 0.052, 0.058), ["torse"], 0.009, 260)
    tr = tour([(0.72, 0.13 * g), (0.76, 0.165 * g), (0.86, 0.19 * g), (0.95, 0.175 * g), (1.0, 0.10)], zplat=0.8)
    ba = tour([(0.54, 0.12 * g), (0.58, 0.165 * g), (0.66, 0.17 * g), (0.70, 0.13 * g)], zplat=0.85)
    p.piece("taille", fonce, boule((0, 0.71, 0), 0.10 * g), ["bassin", "torse"], 0.01, 300)
    habit = fondre(0.02, gonfler(tr, 0.012), symetrique(boule((0.17 * g, 0.93, 0), 0.055)))
    if forme.get("robe"):
        habit = fondre(0.04, habit, tour([(0.30, 0.27 * g), (0.34, 0.272 * g), (0.55, 0.205 * g), (0.75, 0.15 * g), (0.80, 0.10)], plis=8, creux=0.02, zplat=0.88))
    else:
        p.piece("bassin", forme.get("bas", bois), gonfler(ba, 0.004), ["bassin"], 0.01, 600)
    p.piece("habit", teinte, habit, ["torse", "bassin", "cuisseG", "cuisseD"], 0.011, 2000, 0.05)
    for (c, s) in (("G", 1), ("D", -1)):
        x = 0.205 * (1 + (g - 1) * 0.8)
        for b in ("bras", "avbras"):                       # (les épaules suivent la carrure)
            o = os_[b + c]
            os_[b + c] = (o[0], (s * x, o[1][1], 0), (s * x, o[2][1], 0))
        p.piece("epaule", fonce, unir(boule((s * x, 0.93, 0), 0.052), boule((s * x, 0.735, 0), 0.043)), ["bras" + c], 0.008, 420)
        p.piece("bras", teinte if forme.get("manches") else bois, oeuf((s * x, 0.835, 0), (0.048, 0.10, 0.048)), ["bras" + c], 0.008, 340)
        p.piece("avbras", bois, unir(oeuf((s * x, 0.645, 0), (0.040, 0.095, 0.040))), ["avbras" + c], 0.008, 320)
        p.piece("main", bois, main(s, x, 0.56, 1.0), ["avbras" + c], 0.007, 600)
        p.piece("genou", fonce, unir(boule((s * 0.095, 0.545, 0), 0.055), boule((s * 0.095, 0.325, 0), 0.047)), ["cuisse" + c], 0.008, 420)
        p.piece("cuisse", forme.get("bas", bois), oeuf((s * 0.095, 0.435, 0), (0.062, 0.115, 0.062)), ["cuisse" + c], 0.009, 340)
        p.piece("tibia", bois, oeuf((s * 0.095, 0.21, 0), (0.048, 0.12, 0.048)), ["tibia" + c], 0.009, 320)
        p.piece("pied", forme.get("pieds", fonce), garder(fondre(0.03, oeuf((s * 0.1, 0.045, 0.04), (0.062, 0.055, 0.12)), boule((s * 0.095, 0.09, 0), 0.045)), lambda q: 0.004 - q[:, 1]), ["tibia" + c], 0.009, 420)
    for (n_, co, f, o) in extra(p):
        p.piece(n_, co, f, o, 0.0095, 1200, 0.05)
    p.ecrire()


def pantins():
    T = ["tete"]
    C = ["torse"]

    def boulangere(p):
        toque = fondre(0.05, tour([(1.36, 0.135), (1.44, 0.135), (1.46, 0.15)]), oeuf((0, 1.55, 0), (0.2, 0.12, 0.19)), oeuf((0.09, 1.57, 0.05), (0.12, 0.10, 0.12)), oeuf((-0.1, 1.55, -0.04), (0.12, 0.10, 0.12)))
        yield "toque", "fbf3df", toque, T
        r = tour([(0.30, 0.27), (0.34, 0.272), (0.55, 0.205), (0.75, 0.16), (0.98, 0.18)], plis=8, creux=0.02, zplat=0.88)
        yield "tablier", "fbf3df", garder(gonfler(r, 0.028), lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) - 0.14, 0.38 - q[:, 1]), np.maximum(q[:, 1] - 0.92, -q[:, 2]))), ["torse", "bassin", "cuisseG", "cuisseD"]
        yield "chignon", "c98a35", unir(oeuf((0, 1.20, -0.14), (0.15, 0.17, 0.09)), boule((0, 1.12, -0.24), 0.075)), T

    def gardien(p):
        yield "chapeau", "e0a21c", fondre(0.02, tour([(1.35, 0.24), (1.365, 0.24)]), tour([(1.36, 0.14), (1.48, 0.128), (1.56, 0.115), (1.57, 0.10)])), T
        yield "ruban", "574a9c", tour([(1.375, 0.146), (1.415, 0.143)]), T
        yield "moustache", "f5ead2", symetrique(chemin([(0.0, 1.145, 0.185), (0.07, 1.13, 0.175), (0.13, 1.155, 0.135), (0.155, 1.19, 0.12)], [0.022, 0.03, 0.02, 0.007])), T
        yield "noeud", "574a9c", unir(symetrique(oeuf((0.055, 0.985, 0.13), (0.055, 0.035, 0.025), rot(0, 0, 14))), boule((0, 0.985, 0.14), 0.024)), C
        yield "cle", "f4c94a", unir(anneau((-0.13, 0.66, 0.16), 0.035, 0.010, rot(90, 0, 0)), boudin((-0.13, 0.625, 0.16), (-0.13, 0.53, 0.165), 0.011), boudin((-0.13, 0.545, 0.165), (-0.095, 0.545, 0.165), 0.010)), ["bassin"]

    def pecheur(p):
        yield "suroit", "2f7fd0", fondre(0.04, ronger(oeuf((0, 1.31, -0.01), (0.2, 0.165, 0.2)), boite((0, 1.12, 0), (0.4, 0.17, 0.4))), oeuf((0, 1.30, -0.08), (0.255, 0.022, 0.29), rot(-14, 0, 0))), T
        yield "barbe", "f5ead2", fondre(0.03, *[chemin([(x, 1.13, 0.13), (x * 1.05, 1.05, 0.155), (x * 0.7, 0.99 - 0.03 * (1 - abs(x) * 9), 0.15)], [0.045, 0.045, 0.012]) for x in (-0.10, -0.05, 0.0, 0.05, 0.10)]), T
        yield "bretelles", "1c4f8c", symetrique(boudin((0.10, 1.0, 0.10), (0.10, 0.70, 0.155), 0.016)), C

    def jardinier(p):
        yield "paille", "e8c56a", onduler(fondre(0.03, oeuf((0, 1.35, 0), (0.34, 0.022, 0.33), rot(4, 0, 5)), oeuf((0, 1.39, 0), (0.165, 0.105, 0.165))), 0.004, 40, 6), T
        yield "ruban", "3f8f45", tour([(1.365, 0.17), (1.395, 0.166)]), T
        yield "feuille", "6eb23a", oeuf((0.14, 1.45, 0.08), (0.03, 0.09, 0.012), rot(0, 30, -30)), T
        yield "tablier", "7a5230", garder(gonfler(tour([(0.5, 0.18), (0.7, 0.15), (0.95, 0.185)], zplat=0.85), 0.018), lambda q: np.maximum(np.abs(q[:, 0]) - 0.13, -q[:, 2])), ["torse", "bassin"]

    def forgeronne(p):
        yield "bandana", "e2492f", ronger(oeuf((0, 1.265, -0.012), (0.19, 0.195, 0.195)), boite((0, 1.1, 0), (0.4, 0.205, 0.4))), T
        yield "pointes", "e2492f", unir(chemin([(0.03, 1.30, -0.2), (0.1, 1.27, -0.27), (0.17, 1.28, -0.3)], [0.022, 0.03, 0.012]), chemin([(0.0, 1.30, -0.2), (0.0, 1.23, -0.27), (0.02, 1.17, -0.31)], [0.022, 0.03, 0.012])), T
        yield "tresse", "4a2b20", chemin([(-0.15, 1.2, -0.08), (-0.2, 1.08, -0.02), (-0.18, 0.96, 0.08), (-0.17, 0.86, 0.12)], [0.05, 0.045, 0.04, 0.02]), T
        yield "cuir", "7a4a2c", garder(gonfler(tour([(0.42, 0.21), (0.7, 0.17), (0.95, 0.205)], zplat=0.85), 0.022), lambda q: np.maximum(np.abs(q[:, 0]) - 0.15, -q[:, 2])), ["torse", "bassin", "cuisseG", "cuisseD"]

    def tailleur(p):
        yield "cheveux", "4b3a78", fondre(0.02, ronger(oeuf((0, 1.26, -0.02), (0.195, 0.205, 0.195)), oeuf((0, 1.17, 0.18), (0.17, 0.15, 0.16))),
                                          chemin([(0, 1.42, 0.02), (0.08, 1.52, 0.06), (0.17, 1.53, 0.05)], [0.07, 0.055, 0.012])), T
        yield "metre", "f4c94a", garder(anneau((0, 0.975, 0.0), 0.12, 0.022, rot(10, 0, 0), (1.1, 0.7, 1)), lambda q: q[:, 1] - 1.1), C
        yield "pan", "f4c94a", symetrique(boite((0.085, 0.86, 0.17), (0.018, 0.10, 0.007), 0.005, rot(-6, 0, 4))), C

    pantin("mimosa", "f4c12c", dict(robe=True, manches=True), boulangere)
    pantin("safran", "e8a91e", dict(large=1.12, manches=True, bas="574a9c", pieds="2a2238"), gardien)
    pantin("indigo", "3f86cf", dict(large=1.08, bas="2c5f9e", pieds="1c4f8c"), pecheur)
    pantin("pistache", "7cbd4a", dict(large=0.92, bas="4f7a3a", manches=True), jardinier)
    pantin("carmin", "d9583c", dict(large=1.18, bas="7a3328"), forgeronne)
    pantin("vermeil", "ef6f4e", dict(large=0.95, bas="f3e3c4", pieds="7a3328", manches=True), gardien)
    pantin("lilas", "9a78d6", dict(large=0.86, robe=True, manches=True), tailleur)


# ------------------------------------------------------------------------------------------------ créatures
def tache():
    p = Perso("tache", {"corps": (None, (0, 0, 0), (0, 0.4, 0)), "haut": ("corps", (0, 0.5, 0), (0, 0.8, 0)), "pointe": ("haut", (0, 0.82, 0), (0.05, 1.1, -0.03))}, haut=1.1)
    b = tour([(0.0, 0.50), (0.04, 0.54), (0.12, 0.50), (0.3, 0.44), (0.5, 0.385), (0.68, 0.27), (0.82, 0.15), (0.86, 0.1)])
    f = [b, chemin([(0, 0.7, 0), (0.0, 0.88, -0.01), (0.05, 1.02, -0.05), (0.13, 1.09, -0.07)], [0.18, 0.105, 0.055, 0.03])]
    for k in range(7):
        a = k * 0.9 + 0.3
        r = 0.52 + 0.07 * (k % 3)
        f.append(oeuf((r * np.cos(a), 0.05, r * np.sin(a)), (0.13 + 0.03 * (k % 2), 0.07, 0.13)))
    f.append(unir(boudin((0.41, 0.42, 0.05), (0.47, 0.20, 0.08), 0.06, 0.05), boudin((-0.41, 0.42, 0.05), (-0.47, 0.20, 0.08), 0.06, 0.05)))
    f = garder(fondre(0.09, *f), lambda q: -q[:, 1])
    p.piece("encre", "2a2047", f, ["corps", "haut", "pointe"], 0.018, 2600, 0.09, matiere="encre")
    v, n, t, uv = projeter(f, -0.27, 0.27, 0.36, 0.80, 22, 20, z0=1.0)
    p.brut("visage", "2a2047", v, n, t, ["haut", "corps"], 0.09, "visage", 0, uv)
    p.ecrire()


def gomme():
    p = Perso("gomme", {"corps": (None, (0, 0, 0), (0, 1, 0))}, haut=1.7)
    z = ((-1.4, -.2, -1.2), (1.4, 2, 1.2))
    usee = lambda q: q @ V(0.25, -0.9, 0.35) - 0.10
    bas = onduler(ronger(boite((0, 0.46, 0), (0.93, 0.46, 0.63), 0.17), boule((0.95, 0.0, 0.62), 0.28)), 0.012, 9, 1)
    p.piece("rose", "f08fa0", bas, ["corps"], 0.028, 1800, zone=z)
    p.piece("bleu", "4f74cf", boite((0, 1.24, 0), (0.965, 0.44, 0.665), 0.10), ["corps"], 0.028, 1400, zone=z)
    p.piece("bande", "fbf3df", boite((0, 1.17, 0), (0.98, 0.10, 0.68), 0.07), ["corps"], 0.028, 900, zone=z, trait=0)
    v, n, t, uv = projeter(bas, -0.52, 0.52, 0.12, 0.80, 18, 16, z0=1.2, ecart=0.012)
    p.brut("visage", "f08fa0", v, n, t, ["corps"], matiere="visage", trait=0, uv=uv)
    p.ecrire()


def plume():
    """Un oiseau en papier plié : des facettes franches, rien d'arrondi."""
    os_ = {"corps": (None, (0, 0, 0), (0, 0, 0.01)), "tete": ("corps", (0, 0.05, 0.13), (0, 0.13, 0.22)), "aileG": ("corps", (0.03, 0.05, 0), (0.35, 0.09, -0.02)),
           "aileD": ("corps", (-0.03, 0.05, 0), (-0.35, 0.09, -0.02)), "queue": ("corps", (0, 0.02, -0.14), (0, 0.06, -0.34))}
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
    A, B, C, D, E = (0, 0.075, 0.13), (0, -0.075, 0.02), (0.062, 0.045, 0.0), (-0.062, 0.045, 0.0), (0, 0.03, -0.17)
    plis("corps", "fbf6ea", [(A, C, B), (A, B, D), (C, E, B), (D, B, E), (A, D, E), (A, E, C)], ["corps"])
    a, b, c, d, e = (0, 0.07, 0.12), (0.045, 0.125, 0.165), (-0.045, 0.125, 0.165), (0, 0.18, 0.15), (0, 0.10, 0.215)
    plis("tete", "fbf6ea", [(a, e, b), (a, c, e), (b, e, d), (c, d, e), (a, b, d), (a, d, c)], ["tete"])
    plis("bec", "f4b81f", [((0.018, 0.125, 0.198), (0, 0.10, 0.275), (0, 0.142, 0.195)), ((-0.018, 0.125, 0.198), (0, 0.142, 0.195), (0, 0.10, 0.275)),
                           ((0.018, 0.125, 0.198), (0, 0.098, 0.2), (0, 0.10, 0.275)), ((-0.018, 0.125, 0.198), (0, 0.10, 0.275), (0, 0.098, 0.2))], ["tete"])
    for (o, s) in (("aileG", 1), ("aileD", -1)):
        P0, P1, P2, P3 = (s * 0.02, 0.055, 0.085), (s * 0.02, 0.045, -0.10), (s * 0.24, 0.12, -0.05), (s * 0.44, 0.075, -0.15)
        q = [(P0, P2, P1), (P1, P2, P3)] if s > 0 else [(P0, P1, P2), (P1, P3, P2)]
        plis("aile", "f1e8d4", q, [o])
    plis("queue", "e2492f", [((0, 0.03, -0.13), (0.075, 0.085, -0.33), (0, 0.045, -0.29)), ((0, 0.03, -0.13), (0, 0.045, -0.29), (-0.075, 0.085, -0.33))], ["queue"])
    for s in (1, -1):
        p.piece("oeil", "20182c", oeuf((s * 0.036, 0.137, 0.178), (0.011, 0.016, 0.011)), ["tete"], 0.004, 90, trait=0, zone=((-.1, 0, 0), (.1, .3, .3)))
    p.ecrire()


# ------------------------------------------------------------------------------------------------ le décor sculpté
def decor():
    SEUL = {"corps": (None, (0, 0, 0), (0, 1, 0))}
    O = ["corps"]
    z = ((-3.2, -.4, -3.2), (3.2, 7, 3.2))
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
        p.ecrire()
    p = Perso("buisson", SEUL, haut=1)
    f = fondre(0.1, oeuf((0, 0.4, 0), (0.7, 0.55, 0.6)), oeuf((0.6, 0.3, 0.1), (0.5, 0.4, 0.45)), oeuf((-0.55, 0.28, 0.1), (0.48, 0.38, 0.45)), oeuf((0.1, 0.3, 0.45), (0.5, 0.35, 0.4)))
    p.piece("feuilles", "5fa53c", onduler(f, 0.03, 13, 3), O, 0.05, 1400, zone=z, matiere="feuilles")
    p.ecrire()
    p = Perso("rocher", SEUL, haut=1)
    p.piece("pierre", "a89ca6", onduler(fondre(0.05, boite((0, 0.3, 0), (0.7, 0.45, 0.55), 0.16, rot(8, 20, 6)), boite((0.6, 0.12, 0.3), (0.32, 0.25, 0.3), 0.1, rot(0, 50, 12))), 0.03, 6, 2), O, 0.045, 700, zone=z)
    p.ecrire()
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


TOUS = dict(ocre=ocre, garance=garance, pantins=pantins, tache=tache, gomme=gomme, plume=plume, decor=decor)
if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    noms = sys.argv[1:] or list(TOUS)
    with ProcessPoolExecutor(4) as ex:
        for r in [ex.submit(TOUS[n]) for n in noms]:
            r.result()
