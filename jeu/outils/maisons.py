#!/usr/bin/env python3
"""
L'intérieur des maisons du bourg : des pièces rondes, meublées. La caméra reste dedans, avec Ocre (camera.gd, _dedans) : on ne voit jamais la pièce de dehors. Chacune cache un croquis perdu.

    python3 outils/maisons.py [boulangerie …]      # puis : godot --headless --path jeu -s outils/lods.gd -- maison_boulangerie …

Les numéros de maison sont ceux de MAISONS, dans bourg.py ; les portes s'y posent toutes seules (voir DEDANS).
"""
import math
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import bati as B
from bati import Piece, _fonce, arche, maille, plan_rond, ry, smax
from bourg import P_, tonneau
from coulisses import mannequin, nappe
from interieurs import ecrire
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

A, Z, H = 6.2, 5.2, 4.7                 # demi-largeur, demi-profondeur, plafond
CREME, BOIS, SOMBRE, OR = "f9efdb", "b9773f", "8a5233", "e6b23c"
LIVRES = ("c4553d", "4f86a8", "e6b23c", "5f9c3f", "8a5a94", "d98a3a", "3f6f8f", "b04a6f", "6f8f4a")


def solide(tex, c, f, lo, hi, pas, faces, gros=None):
    return [P_(tex, c, f, lo, hi, pas, faces)], [maille(f, lo, hi, gros or pas * 2.0, max(120, faces // 4))]


def pave(c, lo, hi):
    """Une collision toute droite."""
    m, e = (V(*lo) + V(*hi)) / 2, (V(*hi) - V(*lo)) / 2
    return maille(boite(tuple(m), tuple(e), 0.03), tuple(V(*lo) - 0.2), tuple(V(*hi) + 0.2), max(0.09, min(e) * 0.5), 60)


# ------------------------------------------------------------------------------------------------ les meubles (devant : +z)
def etagere(l=2.4, h=2.6, prof=0.55, n=4, plein="livres", c=BOIS, graine=0, dos=True):
    """Une étagère aux coins ronds. plein : livres, pains, pots, tissus, rien."""
    g = np.random.default_rng(graine)
    cadre = lambda p: smax(boite((0, h / 2, prof / 2), (l / 2, h / 2, prof / 2), 0.09)(p), -boite((0, h / 2, prof / 2 + 0.10), (l / 2 - 0.10, h / 2 - 0.10, prof / 2), 0.05)(p), 0.02)
    P = [P_("bois", c, cadre, (-l / 2 - 0.1, -0.1, -0.1), (l / 2 + 0.1, h + 0.1, prof + 0.1), 0.06, 900)]
    pas = (h - 0.16) / n
    for k in range(1, n):
        P.append(P_("bois", c, boite((0, 0.08 + pas * k, prof / 2), (l / 2 - 0.06, 0.035, prof / 2 - 0.05), 0.02), (-l / 2, pas * k - 0.1, 0), (l / 2, pas * k + 0.3, prof), 0.06, 120))
    lots = {}
    for k in range(n):
        y, x = 0.12 + pas * k, -l / 2 + 0.16
        while x < l / 2 - 0.22:
            if plein == "livres":
                e, q = g.uniform(0.05, 0.10), g.uniform(0.62, 0.86) * (pas - 0.12)
                if g.random() < 0.10:
                    x += 0.2
                    continue
                lots.setdefault(LIVRES[g.integers(len(LIVRES))], []).append(boite((x + e, y + q / 2, prof * 0.52), (e * 0.93, q / 2, prof * 0.30), 0.025, rot(0, 0, g.choice((0, 0, 0, 6)))))
                x += 2 * e + 0.012
            elif plein == "pains":
                e = g.uniform(0.14, 0.22)
                lots.setdefault(("d99a4e", "c98238", "e6b56a")[g.integers(3)], []).append(oeuf((x + e, y + e * 0.55, prof * 0.55), (e * 0.95, e * 0.62, prof * 0.30)) if g.random() < 0.6 else boudin((x + e, y + 0.02, prof * 0.6), (x + e + 0.05, y + pas * 0.72, prof * 0.35), 0.07))
                x += 2 * e + 0.05
            elif plein == "pots":
                e = g.uniform(0.12, 0.17)
                lots.setdefault(("e98a7c", "8fc4ea", "f0c85a", "a5d18e", "cdb3e6")[g.integers(5)], []).append(tour([(0, e * 0.7), (0.1, e), (pas * 0.42, e * 0.9), (pas * 0.5, e * 0.55), (pas * 0.58, e * 0.72)], c=(x + e, y, prof * 0.55)))
                x += 2 * e + 0.07
            elif plein == "tissus":
                e = g.uniform(0.10, 0.14)
                for j in range(2):
                    lots.setdefault(LIVRES[g.integers(len(LIVRES))], []).append(boudin((x + e, y + e * (0.95 + 1.8 * j), 0.10), (x + e, y + e * (0.95 + 1.8 * j), prof * 0.95), e * 0.88))
                x += 2 * e + 0.02
            else:
                break
    for (t, L) in lots.items():
        P.append(P_("uni", t, unir(*L), (-l / 2, 0, 0), (l / 2, h, prof + 0.05), 0.045, 90 * len(L)))
    return P, [pave(None, (-l / 2, -0.2, 0.0), (l / 2, h, prof))]


def nappe_ronde(r, h, c, tombe=0.30):
    """Une vraie nappe : un rond de tissu, et ses plis tout autour."""
    plis = lambda u: np.sin(u * 2 * math.pi * 11)
    haut = lambda u, v: ((r + 0.045) * v * np.cos(u * 2 * math.pi), np.full(np.shape(u), h + 0.022), (r + 0.045) * v * np.sin(u * 2 * math.pi))
    def bord(u, v):
        q = r + 0.045 + 0.05 * v * (1 + plis(u))
        return q * np.cos(u * 2 * math.pi), h + 0.022 - tombe * v - 0.035 * v * plis(u), q * np.sin(u * 2 * math.pi)
    d = nappe("uni", c, haut, 44, 2)
    P = [d if d.n[len(d.n) // 2][1] > 0 else nappe("uni", c, haut, 44, 2, True)]
    return P + [nappe("uni", c, bord, 88, 3, e) for e in (False, True)]


def table(r=0.95, h=0.86, c=BOIS, nappe_=None):
    f = lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - r, np.abs(p[:, 1] - h + 0.05) - 0.05) - 0.012
    pied = tour([(0, 0.36), (0.08, 0.32), (0.16, 0.10), (h * 0.7, 0.09), (h - 0.08, 0.30)])
    P = [P_("bois", c, unir(f, pied), (-r - 0.1, -0.1, -r - 0.1), (r + 0.1, h + 0.1, r + 0.1), 0.055, 900)]
    if nappe_:
        P += nappe_ronde(r, h, nappe_)
    return P, [maille(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - r, np.abs(p[:, 1] - h / 2) - h / 2), (-r - 0.2, -0.2, -r - 0.2), (r + 0.2, h + 0.2, r + 0.2), 0.14, 160)]


class Assise(tuple):
    """Des pièces et des collisions, comme les autres, mais on s'assoit dessus."""
    haut = 0.48


def tabouret(c="d98f62", h=0.48):
    f = unir(tour([(h - 0.08, 0.27), (h, 0.27)]), *[boudin((0.17 * math.cos(a), h - 0.05, 0.17 * math.sin(a)), (0.25 * math.cos(a), 0, 0.25 * math.sin(a)), 0.035) for a in (0.5, 2.6, 4.7)])
    r = [P_("bois", c, f, (-0.4, -0.05, -0.4), (0.4, h + 0.1, 0.4), 0.045, 340)], [maille(tour([(0, 0.26), (h, 0.26)]), (-0.4, -0.2, -0.4), (0.4, h + 0.2, 0.4), 0.1, 80)]
    r = Assise(r)
    r.haut = h
    return r


def comptoir(l=3.0, h=1.0, c="e2a05a", dessus=CREME):
    P, S = solide("bois", c, boite((0, h / 2 - 0.05, 0), (l / 2, h / 2 - 0.05, 0.36), 0.12), (-l / 2 - 0.1, -0.1, -0.5), (l / 2 + 0.1, h, 0.5), 0.08, 500)
    P.append(P_("uni", dessus, boite((0, h, 0), (l / 2 + 0.10, 0.06, 0.48), 0.055), (-l / 2 - 0.2, h - 0.1, -0.6), (l / 2 + 0.2, h + 0.1, 0.6), 0.05, 260))
    return P, [pave(None, (-l / 2 - 0.05, -0.2, -0.44), (l / 2 + 0.05, h + 0.06, 0.44))]


def four():
    """Le grand four à pain, tout rond, avec sa gueule qui rougeoie."""
    corps = fondre(0.25, lambda p: smax(np.hypot(p[:, 0], (p[:, 2] - 0.2) * 1.12) - 1.42, np.maximum(p[:, 1] - 1.02, -0.2 - p[:, 1]), 0.12), oeuf((0, 1.05, 0.15), (1.32, 1.02, 1.12)), boudin((0, 1.6, -0.3), (0, H, -0.45), 0.42, 0.34))
    gueule = arche(1.0, 0.82, 0.3, 2.4)
    f = lambda p: smax(corps(p), -gueule(p - V(0, 1.0, 0)), 0.08)
    P, S = solide("crepi", "f0c49a", f, (-1.7, -0.3, -1.3), (1.7, H, 1.8), 0.10, 2600, 0.2)
    P.append(P_("pierre", "d9a77c", lambda p: np.maximum(smax(arche(1.36, 1.02, 0.6, 1.42)(p - V(0, 0.98, 0)), -arche(0.98, 0.81, 0, 2)(p - V(0, 1.0, 0)), 0.05), -corps(p) - 0.10), (-0.9, 0.8, 0.5), (0.9, 2.2, 1.6), 0.055, 700))
    P.append(P_("verre", "ff9a3c", lambda p: np.maximum(arche(0.96, 0.78, 0.45, 0.52)(p - V(0, 1.0, 0)), 0), (-0.7, 0.9, 0.3), (0.7, 1.95, 0.7), 0.07, 120))
    P.append(P_("bois", SOMBRE, unir(*[boudin((x, 1.06, 0.75), (x + 0.12, 1.08, 1.15), 0.07) for x in (-0.25, 0.05, 0.25)]), (-0.5, 0.9, 0.6), (0.5, 1.3, 1.3), 0.05, 200))
    return P, S


def sac(c="efe2c4", graine=0):
    f = fondre(0.08, oeuf((0, 0.38, 0), (0.42, 0.46, 0.34)), oeuf((0, 0.80, 0), (0.17, 0.10, 0.14)), tour([(0.86, 0.10), (1.0, 0.24)], plis=7, creux=0.03))
    return solide("crepi", c, f, (-0.6, -0.15, -0.5), (0.6, 1.1, 0.5), 0.06, 520)


def lit(l=1.0, p=1.9, c="5f86c8", bois=BOIS, y=0.0):
    """Un lit : le matelas est à 0,55 au-dessus de y."""
    b = unir(boite((0, y + 0.30, 0), (l / 2 + 0.06, 0.11, p / 2), 0.05), *[boite((0, y + 0.42, s * p / 2), (l / 2 + 0.06, 0.34 if s > 0 else 0.52, 0.06), 0.06) for s in (-1, 1)])
    P = [P_("bois", bois, b, (-l, y - 0.3, -p / 2 - 0.2), (l, y + 1.1, p / 2 + 0.2), 0.055, 700),
         P_("uni", c, fondre(0.06, boite((0, y + 0.48, 0.16), (l / 2, 0.13, p / 2 - 0.24), 0.10)), (-l, y + 0.2, -p / 2), (l, y + 0.8, p / 2 + 0.1), 0.06, 420),
         P_("uni", CREME, oeuf((0, y + 0.60, -p / 2 + 0.30), (l * 0.36, 0.13, 0.22)), (-l, y + 0.4, -p / 2), (l, y + 0.8, 0), 0.05, 220)]
    return P, [pave(None, (-l / 2, y + (0.16 if y else -0.2), -p / 2), (l / 2, y + 0.58, p / 2))]


def lits_superposes(c1="5f86c8", c2="e98a7c"):
    P, S = lit(1.15, 2.2, c1)
    p2, s2 = lit(1.15, 2.2, c2, y=1.55)
    m = unir(*[boudin((x, 0, z), (x, 2.55, z), 0.075) for x in (-0.64, 0.64) for z in (-1.1, 1.1)], *[boule((x, 2.6, z), 0.12) for x in (-0.64, 0.64) for z in (-1.1, 1.1)])
    ech = unir(*[boudin((0.72, 0.0, z), (0.72, 2.2, z), 0.045) for z in (0.42, 0.98)], *[boudin((0.72, 0.35 + 0.38 * k, 0.42), (0.72, 0.35 + 0.38 * k, 0.98), 0.04) for k in range(5)])
    P += p2 + [P_("bois", SOMBRE, unir(m, ech), (-0.9, -0.05, -1.35), (0.95, 2.8, 1.35), 0.055, 1300)]
    return P, S + s2


def cheminee_(c="e6d6bd", feu=True):
    """L'âtre, avec son manteau rond et son conduit."""
    f = lambda p: smax(fondre(0.2, boite((0, 0.85, 0.25), (1.15, 0.95, 0.45), 0.22), oeuf((0, 1.9, 0.12), (0.85, 0.9, 0.5)), boite((0, 3.4, 0.05), (0.5, 1.6, 0.32), 0.16))(p), -arche(1.2, 1.25, -0.2, 2.0)(p - V(0, 0.06, 0)), 0.09)
    P, S = solide("crepi", c, f, (-1.5, -0.3, -0.4), (1.5, H + 0.2, 1.0), 0.09, 1900, 0.18)
    P.append(P_("bois", SOMBRE, boite((0, 1.66, 0.42), (1.30, 0.08, 0.42), 0.06), (-1.5, 1.5, -0.1), (1.5, 1.8, 1.0), 0.06, 260))
    P.append(P_("bois", "6b4027", unir(boudin((-0.35, 0.12, 0.3), (0.35, 0.14, 0.45), 0.10), boudin((-0.3, 0.14, 0.5), (0.32, 0.12, 0.25), 0.09)), (-0.6, -0.05, 0), (0.6, 0.35, 0.8), 0.05, 220))
    if feu:
        P.append(P_("verre", "ff9a3c", fondre(0.1, oeuf((0, 0.40, 0.35), (0.30, 0.34, 0.16)), oeuf((0.16, 0.36, 0.38), (0.14, 0.26, 0.12)), oeuf((-0.17, 0.34, 0.38), (0.13, 0.22, 0.12)), oeuf((0, 0.72, 0.35), (0.09, 0.22, 0.08))), (-0.6, 0, 0), (0.6, 1.1, 0.7), 0.05, 320))
    S.append(pave(None, (-1.3, 1.5, 0.0), (1.3, 1.75, 0.84)))
    return P, S


def tableau(l=0.9, h=0.7, c="8fc4ea", cadre=OR, motif=None):
    P = [P_("uni", cadre, lambda p: smax(boite((0, 0, 0.03), (l / 2 + 0.09, h / 2 + 0.09, 0.05), 0.05)(p), -boite((0, 0, 0.1), (l / 2, h / 2, 0.1), 0.02)(p), 0.02), (-l, -h, -0.1), (l, h, 0.2), 0.045, 420),
         P_("uni", c, boite((0, 0, 0.02), (l / 2, h / 2, 0.02), 0.01), (-l / 2 - 0.1, -h / 2 - 0.1, -0.1), (l / 2 + 0.1, h / 2 + 0.1, 0.1), 0.05, 80)]
    if motif:
        P += motif
    return P, []


def trait(c, *lignes, r=0.018, z=0.05):
    """Des traits de crayon sur une feuille ou un tableau."""
    f = unir(*[chemin([(x, y, z) for (x, y) in L], [r] * len(L)) for L in lignes])
    Q = np.array([q for L in lignes for q in L])
    return P_("uni", c, f, (Q[:, 0].min() - 0.06, Q[:, 1].min() - 0.06, z - 0.05), (Q[:, 0].max() + 0.06, Q[:, 1].max() + 0.06, z + 0.05), 0.02, 60 * sum(len(L) for L in lignes))


def chien_dessine(k=1.0, x=0.0, y=0.0):
    """Le premier chien : cinq pattes, et deux grands traits dessus."""
    r = lambda pts: [(x + a * k, y + b * k) for (a, b) in pts]
    return [trait("5b4a5a", r([(-0.26, 0.02), (-0.18, 0.13), (0.10, 0.12), (0.20, 0.0), (0.05, -0.08), (-0.2, -0.07), (-0.26, 0.02)]), r([(0.17, 0.06), (0.30, 0.20), (0.40, 0.10), (0.30, 0.02), (0.2, 0.02)]),
                  *[r([(a, -0.06), (a + 0.01, -0.22)]) for a in (-0.20, -0.11, -0.02, 0.07, 0.15)], r([(-0.25, 0.05), (-0.36, 0.16)]), r=0.014 * k),
            trait("e2564a", r([(-0.40, 0.24), (0.40, -0.24)]), r([(-0.40, -0.24), (0.40, 0.24)]), r=0.016 * k, z=0.062)]


def feuille(l=0.62, h=0.8, a=4, motif=()):
    return [P_("uni", "fffaf0", boite((0, 0, 0.02), (l / 2, h / 2, 0.012), 0.01, rot(0, 0, a)), (-l, -h, -0.05), (l, h, 0.1), 0.035, 90)] + list(motif), []


def suspension(y=1.3, c="e98a7c"):
    """La lampe du milieu ; y : la longueur du fil. Accrochée en y = 0."""
    return [P_("uni", "4a3b3b", boudin((0, 0, 0), (0, -y, 0), 0.02), (-0.1, -y, -0.1), (0.1, 0.1, 0.1), 0.03, 60), P_("uni", c, lambda p: np.abs(tour([(-0.42, 0.52), (-0.2, 0.40), (0, 0.12)], c=(0, -y, 0))(p)) - 0.045, (-0.7, -y - 0.6, -0.7), (0.7, -y + 0.15, 0.7), 0.045, 900),
            P_("verre", "ffe08a", oeuf((0, -y - 0.33, 0), (0.15, 0.18, 0.15)), (-0.3, -y - 0.6, -0.3), (0.3, -y, 0.3), 0.05, 140)], []


def plante(h=0.9, pot="d9694a", graine=0):
    g = np.random.default_rng(graine)
    f = fondre(0.05, *[oeuf((0.26 * math.cos(a) * u, 0.45 + (h - 0.3) * u * v, 0.26 * math.sin(a) * u), (0.17, 0.10, 0.17), rot(g.uniform(-40, 40), 0, g.uniform(-40, 40))) for (a, u, v) in [(g.uniform(0, 6.28), g.uniform(0.3, 1), g.uniform(0.6, 1)) for _ in range(11)]])
    return [P_("uni", pot, tour([(0, 0.18), (0.30, 0.27), (0.38, 0.28)]), (-0.4, -0.05, -0.4), (0.4, 0.45, 0.4), 0.05, 260), P_("uni", "5f9c3f", f, (-0.6, 0.2, -0.6), (0.6, h + 0.5, 0.6), 0.05, 700)], [maille(tour([(0, 0.24), (0.8, 0.24)]), (-0.4, -0.2, -0.4), (0.4, 1.0, 0.4), 0.11, 80)]


def commode(l=1.3, h=0.95, c="e98a7c"):
    P, S = solide("bois", c, boite((0, h / 2 + 0.04, 0.28), (l / 2, h / 2 - 0.04, 0.28), 0.09), (-l / 2 - 0.1, -0.1, -0.1), (l / 2 + 0.1, h + 0.1, 0.7), 0.07, 420)
    P.append(P_("uni", CREME, unir(*[boite((0, 0.22 + k * (h - 0.12) / 3, 0.56), (l / 2 - 0.10, (h - 0.12) / 6 - 0.03, 0.02), 0.02) for k in range(3)]), (-l / 2, 0, 0.4), (l / 2, h, 0.7), 0.04, 260))
    P.append(P_("uni", OR, unir(*[boule((x, 0.22 + k * (h - 0.12) / 3, 0.60), 0.035) for k in range(3) for x in (-l * 0.22, l * 0.22)]), (-l / 2, 0, 0.5), (l / 2, h, 0.7), 0.025, 260))
    return P, S


def horloge(c="a86a3c"):
    P, S = solide("bois", c, fondre(0.08, boite((0, 1.05, 0.18), (0.30, 1.05, 0.18), 0.08), oeuf((0, 2.25, 0.18), (0.46, 0.46, 0.22))), (-0.6, -0.1, -0.1), (0.6, 2.9, 0.5), 0.06, 900)
    P += [P_("uni", CREME, lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - 2.25) - 0.33, np.abs(p[:, 2] - 0.40) - 0.02), (-0.5, 1.8, 0.3), (0.5, 2.7, 0.5), 0.04, 160), trait("4a3b3b", [(0, 2.25), (0, 2.48)], [(0, 2.25), (0.15, 2.17)], z=0.44),
          P_("uni", OR, unir(boudin((0, 1.6, 0.38), (0, 0.8, 0.38), 0.02), oeuf((0, 0.72, 0.38), (0.13, 0.13, 0.04))), (-0.2, 0.5, 0.3), (0.2, 1.7, 0.5), 0.03, 160)]
    return P, S


def bocal(r=0.95):
    """Un énorme bocal rond, et son poisson rouge."""
    f = lambda p: np.maximum(np.abs(np.linalg.norm(p - V(0, r, 0), axis=1) - r) - 0.03, p[:, 1] - r * 1.72)
    P = [P_("uni", "bfe3f2", unir(anneau((0, r * 1.72, 0), r * 0.70, 0.06), tour([(0, r * 0.62), (0.08, r * 0.55)])), (-r, -0.05, -r), (r, r * 1.9, r), 0.05, 700),
         P_("verre", "9fd8f0", lambda p: np.maximum(np.linalg.norm(p - V(0, r, 0), axis=1) - r * 0.96, p[:, 1] - r * 1.55), (-r, 0, -r), (r, r * 1.7, r), 0.10, 700)]
    return P, [maille(lambda p: np.maximum(np.linalg.norm(p - V(0, r, 0), axis=1) - r, p[:, 1] - r * 1.72), (-r - 0.2, -0.2, -r - 0.2), (r + 0.2, r * 2, r + 0.2), 0.16, 300)]


def poisson(c="e8662f"):
    return [P_("uni", c, fondre(0.05, oeuf((0, 0, 0), (0.34, 0.21, 0.13)), oeuf((-0.42, 0.10, 0), (0.17, 0.10, 0.03), rot(0, 0, -35)), oeuf((-0.42, -0.10, 0), (0.17, 0.10, 0.03), rot(0, 0, 35)), oeuf((0, 0.22, 0), (0.14, 0.09, 0.03))), (-0.7, -0.4, -0.2), (0.4, 0.4, 0.2), 0.035, 500),
            P_("uni", "2e2430", unir(boule((0.20, 0.05, 0.105), 0.035), boule((0.20, 0.05, -0.105), 0.035)), (0.1, -0.1, -0.2), (0.3, 0.2, 0.2), 0.02, 120)], []


def barque():
    f = lambda p: smax(oeuf((0, 0.62, 0), (0.62, 0.62, 1.55))(p), -oeuf((0, 0.72, 0), (0.52, 0.55, 1.42))(p), 0.02)
    g = lambda p: np.maximum(f(p), p[:, 1] - 0.62)
    P = [P_("bois", "4f86a8", g, (-0.9, -0.1, -1.8), (0.9, 0.8, 1.8), 0.06, 1100), P_("bois", BOIS, unir(boite((0, 0.44, 0.35), (0.50, 0.03, 0.13), 0.02), boite((0, 0.44, -0.55), (0.46, 0.03, 0.13), 0.02)), (-0.7, 0.3, -0.9), (0.7, 0.6, 0.7), 0.05, 160)]
    return P, [maille(lambda p: np.maximum(oeuf((0, 0.62, 0), (0.62, 0.62, 1.55))(p), p[:, 1] - 0.46), (-0.9, -0.2, -1.8), (0.9, 0.8, 1.8), 0.15, 200)]


def filet(l=2.6, h=1.6, c="c9b48a"):
    L = []
    for k in range(9):
        x = -l / 2 + l * k / 8
        L.append(chemin([(x, 0.10 * math.sin(k * 1.1), 0.05), (x * 0.96, -h * 0.5, 0.10), (x * 0.90, -h + 0.25 * math.cos(x * 1.6), 0.06)], [0.016] * 3))
    for k in range(6):
        y = -h * k / 6
        L.append(chemin([(x * (1 - 0.10 * k / 6), y - 0.18 * math.cos(x * 1.5) * (k / 6) + 0.05 * math.sin(x * 3 + k), 0.07) for x in np.linspace(-l / 2, l / 2, 8)], [0.016] * 8))
    return [P_("uni", c, unir(*L), (-l / 2 - 0.1, -h - 0.3, -0.05), (l / 2 + 0.1, 0.2, 0.25), 0.032, 2600), P_("uni", "e2564a", unir(*[boule((x, 0.02, 0.08), 0.09) for x in np.linspace(-l / 2, l / 2, 5)]), (-l / 2 - 0.2, -0.2, -0.1), (l / 2 + 0.2, 0.2, 0.25), 0.045, 420)], []


def miroir_pied():
    P = [P_("uni", OR, lambda p: np.maximum(np.abs(np.hypot(p[:, 0] / 0.62, (p[:, 1] - 1.25) / 1.05) - 1.0) * 0.7 - 0.06, np.abs(p[:, 2]) - 0.06), (-0.9, 0, -0.2), (0.9, 2.5, 0.2), 0.05, 700),
         P_("verre", "cfe6ef", lambda p: np.maximum((np.hypot(p[:, 0] / 0.62, (p[:, 1] - 1.25) / 1.05) - 1.0) * 0.7, np.abs(p[:, 2]) - 0.03), (-0.8, 0.1, -0.1), (0.8, 2.4, 0.1), 0.06, 300),
         P_("bois", SOMBRE, unir(*[boudin((x, 0, z), (x * 0.95, 1.3, 0), 0.05) for x in (-0.72, 0.72) for z in (-0.32, 0.32)]), (-0.9, -0.05, -0.5), (0.9, 1.5, 0.5), 0.05, 400)]
    x = 0.02
    P.append(trait("8f8a96", [(x - 0.16, 1.50), (x, 1.66), (x + 0.16, 1.50), (x + 0.10, 1.34), (x - 0.10, 1.34), (x - 0.16, 1.50)], [(x, 1.34), (x, 0.92)], [(x, 0.92), (x - 0.14, 0.60)], [(x, 0.92), (x + 0.14, 0.60)], [(x, 1.22), (x - 0.24, 1.02)], [(x, 1.22), (x + 0.30, 1.40)], r=0.016, z=0.045))
    return P, [pave(None, (-0.78, -0.2, -0.24), (0.78, 2.35, 0.24))]


def cube(t=0.45, c="f0b85a", c2=CREME):
    P, S = solide("bois", c, boite((0, t, 0), (t, t, t), t * 0.2), (-t * 1.3, -0.1, -t * 1.3), (t * 1.3, t * 2.3, t * 1.3), t * 0.17, 500, t * 0.3)
    for q in range(4):
        R = ry(90 * q)
        P.append(P_("uni", c2, lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - t) - t * 0.5, np.abs(p[:, 2] - t + 0.02) - 0.04), (-t, 0, t - 0.12), (t, 2 * t, t + 0.12), t * 0.13, 120).place((0, 0, 0), R))
    return P, S


def ourson():
    from reve import ours
    P, S = ours()
    k = 0.17
    for q in P:
        q.v = q.v * k
    return P, [(v * k, n, t) for (v, n, t) in S]


def escabeau(n=3, l=0.8, m=0.40, c=BOIS):
    """De grosses marches de bois, à monter à pied ou d'un saut."""
    P, S = [], []
    for k in range(n):
        q = solide("bois", (c, "cf9355")[k % 2], boite((0, m * (k + 1) / 2, -0.5 * k), (l / 2, m * (k + 1) / 2, 0.26), 0.07), (-l, -0.1, -0.5 * k - 0.4), (l, m * (k + 1) + 0.1, -0.5 * k + 0.4), 0.06, 420)
        P += q[0]
        S += q[1]
    return P, S


# ------------------------------------------------------------------------------------------------ la pièce
class Salle:
    def __init__(self, nom, mur, bas, plinthe=SOMBRE, sol=("c98f56", "bd8049"), poutres=True, rond=0.0, haut=H, vers="bourg"):
        self.nom, self.P, self.S, self.fins, self.O, self.CH, self.mobiles = "maison_" + nom, [], [], [], [], {}, []
        self.sieges = []
        self.rond, H = rond, haut                            # (rond : le rayon, pour une tour)
        pl = (lambda x, z: np.hypot(x, z) - rond) if rond else plan_rond(A, Z, 2.4)
        a = np.linspace(0, 2 * math.pi, 73)
        # le contour : un rectangle aux coins très ronds
        self.bord = np.array([self._rayon(pl, t) for t in a])
        L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(self.bord, axis=0), axis=1))])

        def ruban(y0, y1, r=0.0):
            def f(u, v):
                i = u * 72
                x, z = np.interp(i, range(73), self.bord[:, 0]), np.interp(i, range(73), self.bord[:, 1])
                q = np.maximum(np.hypot(x, z), 1e-6)
                return x - x / q * r, y0 + (y1 - y0) * v, z - z / q * r
            return f

        def bande(tex, c, y0, y1, r=0.0, nv=1):
            k = nappe(tex, c, ruban(y0, y1, r), 144, nv)
            m = V(0, 0, 0) - k.v
            if (k.n[:, [0, 2]] * m[:, [0, 2]]).sum() < 0:
                k = nappe(tex, c, ruban(y0, y1, r), 144, nv, True)
            i = np.repeat(np.arange(145) / 2.0, nv + 1)
            k.uv = np.column_stack([np.interp(i, range(73), L), k.v[:, 1]])
            return k
        self.P += [bande("crepi", mur, 1.05, H, 0, 3), bande("bois", bas, 0.0, 1.05, 0.05), bande("uni", CREME, 1.0, 1.12, 0.09), bande("uni", plinthe, 0.0, 0.16, 0.10), bande("uni", CREME, H - 0.14, H, 0.10)]
        # deux petits biseaux, très raides : de dehors, on ne les voit pas (le mur de devant reste ouvert)
        for (y, r, c) in ((1.12, 0.09, CREME), (0.16, 0.10, plinthe)):
            f = lambda u, v, y=y, r=r: (ruban(0, 0, r * (1 - v))(u, 0)[0], np.full(np.shape(u), y) + 0.22 * v, ruban(0, 0, r * (1 - v))(u, 0)[2])
            k = nappe("uni", c, f, 144, 1)
            if (k.n[:, [0, 2]] * -k.v[:, [0, 2]]).sum() < 0:
                k = nappe("uni", c, f, 144, 1, True)
            self.P.append(k)
        self.plateau(0.0, sol, 1)
        if not rond:
            self.plateau(H, ("f3e6cf", "eee0c6") if poutres else sol, -1)
        if poutres:
            for x in (-3.6, 0.0, 3.6):
                self.P.append(P_("bois", SOMBRE, boite((x, H - 0.06, 0), (0.15, 0.17, Z - 0.05), 0.05), (x - 0.3, H - 0.4, -Z - 0.1), (x + 0.3, H + 0.2, Z + 0.1), 0.10, 200))
        # les collisions : le sol et le plafond, et le mur (à part : couche 16)
        f = np.array([[x, 0, z] for (x, z) in self.bord[:-1]])
        n = len(f)
        v = np.concatenate([[[0, 0, 0]], f * 1.05])
        t = np.array([[0, 1 + i, 1 + (i + 1) % n] for i in range(n)])
        self.S.append((v, np.tile(V(0, 1, 0), (n + 1, 1)), t))
        v2 = np.concatenate([f - V(0, 0.5, 0), f + V(0, H + 0.5, 0)])
        t2 = np.array([q for i in range(n) for q in ([i, (i + 1) % n, n + i], [n + i, (i + 1) % n, n + (i + 1) % n])])
        self.fins.append((v2, np.tile(V(0, 1, 0), (2 * n, 1)), t2))
        self.fins.append((v + V(0, H, 0), np.tile(V(0, 1, 0), (n + 1, 1)), t))
        # la porte, vue de dedans
        self.mur(B.porte(bois="5b86a8")[:-1], 0, 180, 0.0)
        self.O.append(dict(genre="porte", nu=True, pos=[0.0, 0.0, round(self.z_mur(0), 3)], angle=180, vers=vers))

    @staticmethod
    def _rayon(pl, t):
        lo, hi, d = 0.0, 12.0, (math.sin(t), math.cos(t))
        for _ in range(40):
            m = (lo + hi) / 2
            lo, hi = (m, hi) if pl(np.array([d[0] * m]), np.array([d[1] * m]))[0] < 0 else (lo, m)
        return d[0] * lo, d[1] * lo

    def z_mur(self, x):
        return math.sqrt(self.rond ** 2 - x * x) if self.rond else Z

    def plateau(self, y, teintes, sens):
        """Un plancher de larges lames, coupées au ras du mur."""
        n = len(self.bord) - 1                               # le dessous des lames : pas de jour entre elles
        v = np.concatenate([[[0, y - 0.03 * sens, 0]], np.column_stack([self.bord[:-1, 0], np.full(n, y - 0.03 * sens), self.bord[:-1, 1]])])
        t = np.array([[0, 1 + i, 1 + (i + 1) % n] for i in range(n)])
        if np.cross(v[2] - v[1], v[1] - v[0])[1] * sens < 0:
            t = t[:, ::-1]
        self.P.append(Piece("uni", "5a3d2a" if sens > 0 else "b9a583", v, np.tile(V(0, sens, 0), (n + 1, 1)), t))
        larg, L_ = 0.55, self.rond or A
        n = int(2 * L_ / larg) + 2
        for i in range(n):
            x0, x1 = -L_ - 0.2 + i * larg, -L_ - 0.2 + (i + 1) * larg - 0.015
            q = [np.interp(np.clip(abs(x), 0, L_), *self._profil()) for x in (x0, x1)]
            z = max(q)
            if z <= 0.05:
                continue
            m = [(x0, -q[0]), (x1, -q[1]), (x1, q[1]), (x0, q[0])]
            v = np.array([[x, y, zz] for (x, zz) in m], float)
            t = np.array([[0, 2, 1], [0, 3, 2]]) if sens > 0 else np.array([[0, 1, 2], [0, 2, 3]])
            nn = np.cross(v[t[0][1]] - v[t[0][0]], v[t[0][2]] - v[t[0][0]])[1]
            if nn * sens > 0:                                # (le moteur attend l'ordre inverse de la normale)
                t = t[:, [0, 2, 1]]
            uv = np.column_stack([v[:, 2] + i * 0.37, v[:, 0]])
            self.P.append(Piece("bois", teintes[i % len(teintes)], v, np.tile(V(0, sens, 0), (4, 1)), t, uv))

    def _profil(self):
        """La demi-largeur du sol (en z) pour chaque x : là où la ligne x = q coupe le contour."""
        a, b = self.bord, np.roll(self.bord, -1, axis=0)
        X = np.linspace(0, self.rond or A, 60)
        out = []
        for q in np.clip(X, 0, np.abs(a[:, 0]).max() - 1e-3):
            k = (np.minimum(a[:, 0], b[:, 0]) <= q) & (np.maximum(a[:, 0], b[:, 0]) >= q)
            d = b[k, 0] - a[k, 0]
            t = np.where(np.abs(d) > 1e-6, (q - a[k, 0]) / np.where(np.abs(d) > 1e-6, d, 1), 0.5)
            out.append(np.abs(a[k, 1] + (b[k, 1] - a[k, 1]) * t).max() if k.any() else 0)
        return X, np.array(out)

    def pose(self, m, x, z, a=0, y=0.0):
        R = ry(a)
        if isinstance(m, Assise):
            self.sieges.append([round(float(x), 3), round(float(y), 3), round(float(z), 3), round(float(a), 1), m.haut, 0.0])
        self.P += [k.place((x, y, z), R) for k in m[0]]
        self.S += [(v @ R.T + V(x, y, z), n @ R.T, t) for (v, n, t) in m[1]]

    def mur(self, P, u, a, y):
        """Accroche au mur nord (a = 0), ouest (90), est (-90) ou sud (180), à u du milieu. """
        z, b = self._contre(u, a)                            # (le mur est courbe : on se tourne comme lui, et on s'avance pour que les bords ne rentrent pas dedans)
        c, s = math.cos(math.radians(b)), math.sin(math.radians(b))
        X = np.concatenate([k.v[:, 0] for k in P])
        recul = max(0.0, *[(self._contre(u + x * c, a)[0] - (z - x * s)) for x in (X.min(), X.max()) if abs(u + x * c) < (self.rond or min(A, Z)) - 0.6] or [0.0])
        a, d = a + b, ry(a) @ (V(u, y, z) + ry(b) @ V(0, 0, 0.025 + min(0.16, recul)))
        dehors = ry(a) @ V(0, 0, -1)
        for k in P:
            q = k.place(tuple(d), ry(a))
            q.t = q.t[(q.n[q.t].mean(1) @ dehors) < 0.75]      # (seul le dos, contre le mur, ne se dessine pas)
            if len(q.t):
                self.P.append(q)

    def _contre(self, u, a):
        """Le mur du côté a, à u du milieu : sa place (z < 0, dans le repère de ce côté) et comment il est tourné."""
        q = np.column_stack([self.bord[:, 0], np.zeros(len(self.bord)), self.bord[:, 1]]) @ ry(a)
        m, n = q[:-1], q[1:]
        k = np.where((np.minimum(m[:, 0], n[:, 0]) <= u) & (np.maximum(m[:, 0], n[:, 0]) >= u) & (m[:, 2] + n[:, 2] < 0) & (np.abs(n[:, 0] - m[:, 0]) > 1e-6))[0]
        if not len(k):
            return -(self.rond or (Z if a % 180 == 0 else A)), 0.0
        m, n = m[k[0]], n[k[0]]
        d = (n - m) * np.sign(n[0] - m[0])
        return m[2] + (n[2] - m[2]) * (u - m[0]) / (n[0] - m[0]), math.degrees(math.atan2(-d[2], d[0]))

    def ob(self, genre, x, z, y=0.0, **k):
        self.O.append(dict(genre=genre, pos=[round(float(x), 3), round(float(y), 3), round(float(z), 3)], **k))

    def tapis(self, x, z, r, *c):
        for i, t in enumerate(c):
            q = r * (1 - i / (len(c) + 0.6))
            n = 48
            a = np.arange(n) * 2 * math.pi / n
            v = np.concatenate([[[x, 0.012 + 0.006 * i, z]], np.column_stack([x + q * np.cos(a), np.full(n, 0.012 + 0.006 * i), z + q * 0.8 * np.sin(a)])])
            self.P.append(Piece("crepi", t, v, np.tile(V(0, 1, 0), (n + 1, 1)), np.array([[0, 1 + j, 1 + (j + 1) % n] for j in range(n)])))

    def lampe(self, x, z, y=1.3, c="e98a7c"):
        self.pose(suspension(y, c), x, z, 0, H)
        self.ob("lumiere", x, z, H - y - 0.5, couleur="ffd9a0", portee=8.0, force=2.2)

    def fini(self, titre, **plus):
        Z_ = self.rond or Z
        plus.setdefault("musique", "bourg")
        ecrire(self.nom, self.P, self.S, dict(plus, dehors=self.O[0]["vers"], sieges=self.sieges, titre=titre, arrivee=[0.0, 0.2, Z_ - 1.5, 180], objets=self.O, carte=[-A - 0.5, -A - 0.5, A + 0.5, A + 0.5] if not self.rond else [-Z_ - 0.5, -Z_ - 0.5, Z_ + 0.5, Z_ + 0.5], chemins=self.CH, poupee=True), mobiles=self.mobiles, fins=self.fins)


def fenetres(s, *L, volet="4f8f86"):
    for (u, a) in L:
        s.mur(B.fenetre(l=1.15, h=1.5, volet=volet, volets=False, fleurs=False), u, a, 1.55)


def boulangerie():
    s = Salle("boulangerie", "fbe6b8", "e2a868")
    s.pose(four(), -3.7, -3.35, 20)
    s.pose(etagere(2.6, 2.5, plein="pains", graine=3), 0.2, -Z + 0.05, 0)
    s.pose(etagere(1.9, 1.75, plein="pains", graine=5, c="cf9355"), 2.5, -Z + 0.1, 0)
    s.pose(comptoir(3.4, 1.0), 2.2, -0.9, 0)
    pain = [P_("uni", "d99a4e", fondre(0.05, oeuf((0, 0.13, 0), (0.30, 0.15, 0.19)), oeuf((0.30, 0.24, 0), (0.15, 0.13, 0.13)), *[boudin((x, 0.10, 0), (x * 1.08, 0.0, 0.10 * q), 0.045) for x, q in ((-0.22, 1), (-0.22, -1), (0.18, 1), (0.18, -1), (0.0, 1.4))], boudin((-0.28, 0.18, 0), (-0.42, 0.30, 0), 0.04)), (-0.6, -0.08, -0.3), (0.6, 0.5, 0.3), 0.032, 700)]
    s.pose((pain, []), 1.6, -0.9, 0, 1.06)
    s.pose(([P_("uni", c, oeuf((0, 0.10, 0), (0.22, 0.12, 0.15)), (-0.3, 0, -0.2), (0.3, 0.3, 0.2), 0.04, 120).place((x, 0, z)) for (x, z, c) in ((0, 0, "e6b56a"), (0.42, 0.08, "c98238"), (0.22, -0.18, "d99a4e"))], []), 2.7, -0.9, 0, 1.06)
    s.pose(table(1.0, nappe_="e2564a"), -2.6, 1.6)
    for (x, z) in ((-3.9, 2.2), (-1.3, 2.3), (-2.9, 0.1)):
        s.pose(tabouret(), x, z)
    for (x, z, a) in ((5.1, -2.7, 0), (5.3, -1.8, 40), (4.7, -3.4, 80)):
        s.pose(sac(), x, z, a)
    s.pose(plante(graine=2), 5.0, 3.2)
    s.pose(commode(c="5fae9c"), -A + 0.12, 0.6, 90)
    fenetres(s, (0.9, 90), (-1.6, -90), (1.4, -90))
    s.mur(tableau(0.9, 0.7, "f4c12c")[0], -2.3, 180, 2.4)
    s.tapis(-2.6, 1.6, 2.2, "e98a7c", "fbe3b0", "e98a7c")
    s.lampe(-2.6, 1.6)
    s.lampe(2.2, -0.6, 1.5, "5fae9c")
    s.ob("lumiere", -3.3, -2.0, 1.3, couleur="ff9a4a", portee=5.0, force=3.0)
    s.ob("curieux", 1.6, -0.9, 1.1, texte=["Un pain en forme de chien. Il est encore tiède.", "Une, deux, trois, quatre... cinq pattes ? Mimosa s'est trompée en comptant. Ou alors, quelqu'un lui a montré un drôle de dessin."])
    s.ob("caisse", 4.3, 1.4)
    s.ob("caisse", -5.0, -0.9)
    s.CH["croquis"] = [[2.2, 1.06, -0.9], [2.6, 1.75, -4.8], [0.7, 2.5, -4.85]]
    s.ob("croquis", 0.0, -4.78, 3.2, id=0)
    for x in (0.9, 2.6):
        s.ob("goutte", x, -0.9 if x < 2 else -4.75, 1.7 if x < 2 else 2.4)
    s.ob("trappe", 3.3, 3.1, vers="maison_cave")                  # la cave, sous la boulangerie
    s.fini("La boulangerie de Mimosa", arrivees={"maison_cave": [2.0, 0.2, 2.6, 180]})


def rayonnage(l=3.0, graine=0):
    """Des planches et des pots de confiture."""
    g = np.random.default_rng(graine)
    P = [P_("bois", SOMBRE, unir(*[boite((0, y, 0.3), (l / 2, 0.045, 0.3), 0.02) for y in (0.5, 1.25, 2.0)], *[boudin((x, 0, z), (x, 2.3, z), 0.06) for x in (-l / 2 + 0.1, l / 2 - 0.1) for z in (0.08, 0.52)]), (-l / 2 - 0.1, -0.1, -0.1), (l / 2 + 0.1, 2.5, 0.75), 0.06, 700)]
    for y in (0.545, 1.295, 2.045):
        for x in np.arange(-l / 2 + 0.3, l / 2 - 0.2, 0.34):
            if g.random() < 0.8:
                c = ("c4384a", "e08a2c", "7a3f8f", "8fae4a")[g.integers(4)]
                h = g.uniform(0.26, 0.36)
                P.append(P_("uni", c, tour([(0, 0.12), (h, 0.12)], (x, y, 0.3)), (x - 0.2, y - 0.05, 0.1), (x + 0.2, y + h + 0.05, 0.5), 0.05, 60))
                P.append(P_("crepi", ("f7ecd6", "e98a7c", "9cc4dc")[g.integers(3)], tour([(h - 0.02, 0.15), (h + 0.05, 0.12)], (x, y, 0.3)), (x - 0.25, y + h - 0.1, 0.05), (x + 0.25, y + h + 0.12, 0.55), 0.05, 60))
    return P, [pave(None, (-l / 2, -0.1, 0), (l / 2, 2.3, 0.6))]


def chevalet_tonneau():
    """Une étagère de bois, haute, contre le mur (en z = 0, vers +z), et un gros tonneau couché dessus, le robinet vers la pièce."""
    f = lambda p: (np.hypot(p[:, 0] - 0.65, p[:, 1] - 2.98) - (0.62 - 0.20 * ((p[:, 2] - 0.86) / 0.75) ** 2))
    couche = lambda p: np.maximum(f(p) * 0.9, np.abs(p[:, 2] - 0.86) - 0.75)
    pl = boite((0, 2.26, 0.92), (1.55, 0.07, 0.90), 0.04)
    ber = unir(*[boite((0.65, 2.42, z), (0.62, 0.12, 0.07), 0.03) for z in (0.45, 1.25)])
    pieds = unir(*[boudin((x, -0.05, z), (x, 2.24, z), 0.08) for x in (-1.42, 1.42) for z in (0.14, 1.72)], *[boudin((x, 1.35, 0.14), (x, 2.2, 1.72), 0.05) for x in (-1.42, 1.42)])
    P = [P_("bois", "b9773f", couche, (-0.15, 2.2, 0.0), (1.45, 3.75, 1.75), 0.06, 700), P_("uni", "5a5a68", unir(*[lambda p, z=z: np.maximum(np.abs(f(p)) - 0.03, np.abs(p[:, 2] - z) - 0.05) for z in (0.36, 1.36)]), (-0.15, 2.2, 0.0), (1.45, 3.75, 1.75), 0.05, 700),
         P_("bois", "8f6238", unir(pl, ber), (-1.7, 2.1, -0.05), (1.7, 2.6, 1.95), 0.06, 500), P_("bois", "7a4f2f", pieds, (-1.6, -0.1, 0.0), (1.6, 2.3, 1.9), 0.05, 700)]
    return P, [maille(couche, (-0.15, 2.2, -0.05), (1.45, 3.75, 1.75), 0.12, 160), maille(pl, (-1.7, 2.1, -0.1), (1.7, 2.4, 1.95), 0.10, 90), maille(unir(*[boudin((x, -0.05, z), (x, 2.24, z), 0.10) for x in (-1.42, 1.42) for z in (0.14, 1.72)]), (-1.6, -0.1, 0.0), (1.6, 2.3, 1.9), 0.10, 200)]


def cave():
    """La cave de Mimosa : des tonneaux, des confitures, et une toile toute blanche."""
    s = Salle("cave", "cbb79a", "a88f78", plinthe="6a5548", sol=("a89684", "9c8a78"))
    s.O[0]["vers"] = "maison_boulangerie"
    s.pose(rayonnage(3.0, 1), -A + 0.1, 1.4, 90)
    s.pose(rayonnage(3.0, 2), -A + 0.1, -2.2, 90)
    for (x, z, a, k) in ((4.9, -3.2, 0, 1.5), (5.3, -1.7, 40, 1.5), (3.9, -4.1, 80, 1.5), (5.2, -2.6, 10, 1.1)):
        t = tonneau()
        y = 1.5 * 0.9 if k < 1.4 else 0.0
        s.pose(([p.place(e=k) for p in t[0]], [(v * k, n, f) for (v, n, f) in t[1]]), x, z, a, y)
    for (x, z, a) in ((5.3, 0.6, 0), (5.4, 1.5, 50), (5.3, 3.3, 100), (-4.6, 3.9, 20)):
        s.pose(sac(graine=1), x, z, a)
    s.pose(escabeau(3, 0.9, 0.4), 3.4, 3.9, 180)
    s.lampe(0.0, 0.6, 1.2, "d9b25e")
    s.ob("lumiere", 0.0, -1.6, 2.6, couleur="ffd9a0", portee=7.0, force=1.8)
    s.ob("cache", 0.0, -3.5, vers="cuisine", titre="La Cuisine géante", angle=0)
    s.ob("caisse", 2.6, -4.2)
    s.ob("curieux", -5.2, 1.4, 0.6, texte=["Des confitures. « Fraise », « Orange », « Mûre »... et un pot sans étiquette, tout au fond.", "« Ne pas ouvrir, G. » Ça sent la térébenthine. Ce n'est pas de la confiture."])
    for (x, z, y) in ((3.4, 3.6, 1.9), (5.2, -2.6, 3.0), (2.4, 0.0, 0.7)):
        s.ob("goutte", x, z, y)
    # l'huile de la Lanterne : un tonneau couché en hauteur, qui goutte. Les deux du bas ne donnent pas la même chose
    s.pose(chevalet_tonneau(), A - 0.02, 1.15, -90)
    s.ob("robinet", 3.70, -3.54, 0.62, k="mure", angle=-20)
    s.ob("robinet", 4.70, -1.70, 0.62, k="vinaigre", angle=-90)
    s.ob("robinet", 4.57, 1.80, 2.78, k="huile", angle=-90)
    s.pose(tabouret("8a5233"), 0.9, -1.0)                       # devant la toile blanche : quelqu'un s'est assis là pour la regarder
    # un rond à la craie, dans le noir : un cercle de jaune autour, et ce qu'il cache apparaît
    s.ob("rond", -2.6, 2.2, 0.0, id=0)
    s.ob("perle", -2.6, 2.2, 0.7, couleur="jaune", id=0, si="rond_maison_cave_0")
    s.ob("curieux", -2.6, 2.2, 0.6, sauf="rond_maison_cave_0", portee=1.5, texte=["Par terre, un rond à la craie, avec un petit soleil dedans.", "La craie est tout usée, sur le bord. Comme si quelqu'un avait souvent tourné autour."])
    s.fini("La cave de Mimosa", arrivees={"cuisine": [0.0, 0.2, -1.0, 0]})


def enfants():
    s = Salle("enfants", "cfe6f3", "8fb8cf", sol=("d9a568", "cf9858"))
    s.pose(lits_superposes(), -4.9, -2.6, 0)
    s.pose(lits_superposes("a5d18e", "f0c85a"), 4.9, -2.6, 0)
    s.pose(etagere(2.2, 1.7, n=3, plein="pots", graine=4, c="e2a868"), 0.0, -Z + 0.05)
    s.pose(cube(0.55, "e98a7c"), -2.7, -3.7, 12)
    s.pose(cube(0.42, "8fc4ea"), -2.8, -3.75, -20, 1.1)
    s.pose(cube(0.5, "f0c85a"), -1.5, -3.2, 8)
    s.pose(cube(0.45, "a5d18e"), 3.0, 1.7, 30)
    s.pose(cube(0.38, "f0b85a"), 2.0, 2.4, -12)
    s.pose(ourson(), 2.6, -3.5, -14)
    s.pose(table(0.8, 0.6, c="e2a868"), -2.6, 1.8)
    for (x, z) in ((-3.8, 1.5), (-1.6, 2.4)):
        s.pose(tabouret("e98a7c", 0.36), x, z)
    rail = lambda p: np.maximum(np.abs(np.abs(np.hypot(p[:, 0], p[:, 2] * 1.25) - 1.5) - 0.10) - 0.025, np.abs(p[:, 1] - 0.03) - 0.03)
    s.pose(([P_("uni", "6f7a96", rail, (-1.8, -0.05, -1.5), (1.8, 0.12, 1.5), 0.045, 1200), P_("bois", "e2564a", unir(boite((1.5, 0.22, 0.1), (0.13, 0.13, 0.24), 0.05), boite((1.38, 0.18, 0.62), (0.12, 0.10, 0.2), 0.05, ry(-22))), (1, 0, -0.4), (1.9, 0.5, 1.0), 0.05, 300)], []), 1.0, 0.0)
    s.mur(feuille(0.9, 0.7, 3, chien_dessine(0.9))[0], -2.2, 90, 1.9)
    s.mur(feuille(0.6, 0.8, -5, [trait("2f7fd0", [(-0.2, -0.1), (-0.1, 0.1), (0.1, 0.1), (0.2, -0.1), (-0.2, -0.1)], [(0, 0.1), (0, 0.28)])])[0], -3.1, 90, 2.0)
    s.mur(feuille(0.6, 0.7, 6, [trait("e2564a", [(-0.18, 0), (-0.09, 0.14), (0, 0.04), (0.09, 0.14), (0.18, 0), (0, -0.2), (-0.18, 0)])])[0], 2.9, -90, 1.9)
    fenetres(s, (0.6, 90), (0.6, -90), (0.0, 0))
    s.tapis(1.0, 0.0, 2.5, "f4b8c6", "fdf1dc", "f4b8c6", "fdf1dc")
    s.lampe(0, 0.2, 1.2, "f0c85a")
    s.ob("curieux", -5.7, 2.2, 1.5, angle=90, texte=["Un dessin au crayon : un chien à cinq pattes, barré de deux grands traits rouges.", "En bas, une signature toute tremblée : un G. Ce n'est pas un des enfants qui a fait ça..."])
    s.ob("curieux", 2.6, -2.7, 0.8, texte=["Un ourson qui dort. Il a une étiquette : « Ne pas réveiller, il rêve pour nous. »"])
    s.CH["croquis"] = [[-1.5, 1.0, -3.2], [-2.8, 1.94, -3.75], [-4.9, 2.13, -2.6]]
    s.ob("croquis", -4.9, -3.2, 3.0, id=1)
    for (x, y, z) in ((-2.8, 2.6, -3.75), (4.9, 2.8, -2.6), (2.0, 1.4, 2.4)):
        s.ob("goutte", x, z, y)
    s.fini("Chez Miel et sa bande")


def pecheur():
    s = Salle("pecheur", "d6e9e4", "5f95a8", sol=("b08a62", "a67f56"))
    s.pose(bocal(), -3.6, -3.2)
    s.pose(poisson(), -3.55, -3.0, 25, 0.95)
    s.pose(barque(), 3.6, -2.6, 62)
    s.pose(etagere(2.2, 1.65, n=3, plein="pots", graine=9, c="7d9aa6"), -1.0, -Z + 0.05)
    s.pose(table(0.95), 2.4, 1.6)
    s.pose(([P_("uni", "f6e6c0", boite((0, 0.02, 0), (0.55, 0.012, 0.40), 0.01), (-0.7, -0.03, -0.5), (0.7, 0.06, 0.5), 0.045, 90), P_("uni", "4f86c8", oeuf((-0.05, 0.03, 0.0), (0.32, 0.015, 0.22)), (-0.5, 0, -0.3), (0.4, 0.07, 0.3), 0.03, 120)], []), 2.4, 1.6, 15, 0.86)
    for (x, z) in ((1.2, 2.1), (3.6, 2.2)):
        s.pose(tabouret("7d9aa6"), x, z)
    for (x, z, y) in ((-5.2, 0.2, 0), (-5.1, 1.2, 0), (-5.15, 0.7, 0.9)):
        s.pose(tonneau(), x, z, 0, y)
    s.pose(lit(1.2, 2.1, "4f86c8"), -3.7, 3.2, 90)
    s.mur(filet()[0], 0.9, -90, 3.5)
    s.mur(tableau(1.3, 0.8, "8fc4ea", SOMBRE, [trait("3f6f8f", [(-0.5, -0.1), (-0.25, 0.12), (0.2, 0.14), (0.42, 0.0), (0.2, -0.16), (-0.25, -0.14), (-0.5, 0.1)], [(0.24, 0.05), (0.26, 0.05)])])[0], -1.0, 0, 3.2)
    fenetres(s, (-1.0, 90), (-2.0, -90))
    s.tapis(2.4, 1.6, 2.0, "4f86a8", "d6e9e4", "4f86a8")
    s.lampe(2.4, 1.6, 1.3, "4f86a8")
    s.ob("lumiere", -3.6, -3.0, 1.4, couleur="9fe0ff", portee=5.0, force=2.0)
    s.ob("curieux", 2.4, 1.6, 0.9, texte=["Une carte du lac, dessinée à la main. Au milieu, un poisson plus gros que le clocher, avec un point d'interrogation.", "Dans la marge : « Le puits du bourg descend jusqu'où ? Personne n'a une corde assez longue. »"])
    s.ob("curieux", -2.6, -2.5, 0.9, texte=["Le poisson tourne en rond. Il a l'air de vous reconnaître. Puis il oublie."])
    s.CH["croquis"] = [[-1.2, 1.65, -4.8], [-3.6, 1.63, -3.2]]
    s.ob("croquis", -3.6, -3.2, 2.6, id=2)
    for (x, y, z) in ((-5.15, 2.4, 0.7), (3.6, 1.1, -2.6), (-0.6, 2.3, -4.8)):
        s.ob("goutte", x, z, y)
    s.fini("Chez Indigo")


def tailleur():
    s = Salle("tailleur", "ecdcf3", "a583bd", sol=("c79a78", "bc8d6a"))
    s.pose(etagere(2.8, 2.5, n=5, plein="tissus", graine=1, c="9a6fae"), -3.0, -Z + 0.05)
    s.pose(etagere(1.8, 1.55, n=3, plein="tissus", graine=6, c="9a6fae"), 0.4, -Z + 0.05)
    s.pose(comptoir(2.6, 0.95, "9a6fae"), -1.4, -1.7, 0)
    s.pose(([P_("uni", "e2564a", boite((0, 0.03, 0), (0.7, 0.03, 0.32), 0.03), (-0.8, -0.05, -0.4), (0.8, 0.12, 0.4), 0.05, 160), P_("uni", "8f9aa8", unir(boudin((-0.1, 0.09, 0), (0.45, 0.09, 0.12), 0.022), boudin((-0.1, 0.09, 0.12), (0.45, 0.09, 0), 0.022), anneau((-0.2, 0.09, -0.04), 0.09, 0.02), anneau((-0.2, 0.09, 0.16), 0.09, 0.02)), (-0.4, 0, -0.2), (0.6, 0.2, 0.3), 0.025, 400)], []), -1.7, -1.7, 0, 1.0)
    for (x, z, c, g) in ((4.7, -3.0, "c05a72", 1), (5.0, -1.4, "4f86a8", 0), (4.0, -4.1, "e6b23c", 2)):
        s.pose(mannequin(c, g), x, z, 20)
    s.pose(miroir_pied(), 4.3, 2.4, -120)
    s.pose(tabouret("a583bd"), -2.6, -0.4)
    s.pose(commode(1.5, 0.95, "d98fb0"), -A + 0.12, 1.4, 90)
    s.pose(plante(1.0, "9a6fae", 7), -5.0, 3.3)
    s.pose(([P_("uni", c, tour([(0, 0.2), (0.03, 0.2), (0.05, 0.12), (0.30, 0.12), (0.32, 0.2), (0.35, 0.2)], c=(x, 0, z)), (x - 0.3, -0.05, z - 0.3), (x + 0.3, 0.4, z + 0.3), 0.04, 200) for (x, z, c) in ((0, 0, "e2564a"), (0.45, 0.1, "f2b63c"), (0.2, 0.42, "5fae9c"))], []), -5.8, 1.1, 0, 0.95)
    s.mur(tableau(0.8, 1.0, "f4c12c")[0], 2.3, 0, 2.6)
    fenetres(s, (-0.6, 90), (-2.2, -90), (0.0, -90))
    s.tapis(0.6, 1.4, 2.5, "9a6fae", "f4e6f8", "9a6fae", "f4e6f8")
    s.lampe(0.6, 1.0, 1.3, "9a6fae")
    s.lampe(-1.4, -1.7, 1.7, "d98fb0")
    s.ob("curieux", 3.6, 2.0, 0.9, texte=["Dans le miroir, il n'y a personne. Rien qu'un petit bonhomme au crayon.", "Il lève la main quand vous levez la vôtre. Presque en même temps."])
    s.ob("curieux", -1.4, -1.7, 1.0, texte=["Un patron de manteau, tout en gris. En marge : « Pour lui. Il ne veut toujours pas de couleur. »"])
    s.pose(cube(0.42, "d98fb0"), 1.0, -3.2, 14)                 # un coffre à boutons, pour grimper
    s.CH["croquis"] = [[1.0, 0.84, -3.2], [0.4, 1.55, -4.8]]
    s.ob("croquis", 0.4, -4.8, 2.4, id=3)
    for (x, y, z) in ((-5.7, 1.7, 1.8), (-0.4, 1.7, -1.7), (4.7, 2.9, -3.0)):
        s.ob("goutte", x, z, y)
    s.fini("L'atelier de Lilas")


def cadre_dore(l, h):
    return [P_("uni", OR, unir(*[boite((q * (l / 2 + 0.05), 0, 0.05), (0.07, h / 2 + 0.12, 0.07), 0.03) for q in (-1, 1)], *[boite((0, q * (h / 2 + 0.05), 0.05), (l / 2 + 0.12, 0.07, 0.07), 0.03) for q in (-1, 1)]), (-l / 2 - 0.3, -h / 2 - 0.3, -0.1), (l / 2 + 0.3, h / 2 + 0.3, 0.25), 0.045, 700),
            P_("uni", CREME, boite((0, 0, 0), (l / 2, h / 2, 0.02), 0.01), (-l / 2 - 0.1, -h / 2 - 0.1, -0.1), (l / 2 + 0.1, h / 2 + 0.1, 0.1), 0.05, 100)]


def biblio():
    s = Salle("biblio", "f3dcc0", "a8653f", sol=("a8683c", "9c5f35"))
    for k, x in enumerate((-4.0, -1.3)):
        s.pose(etagere(2.5, 3.6, n=6, graine=20 + k, c="8a4f2f"), x, -Z + 0.05)
    s.pose(etagere(2.3, 3.6, n=6, graine=31, c="8a4f2f"), 3.75, -Z + 0.05)
    s.pose(etagere(2.6, 1.7, n=3, graine=26, c="8a4f2f"), -A + 0.05, 0.4, 90)
    s.pose(etagere(2.6, 2.6, n=4, graine=27, c="8a4f2f"), A - 0.05, -0.6, -90)
    s.pose(cheminee_("d9b48f"), -A + 0.1, -2.6, 90) if False else None
    s.pose(horloge(), A - 0.1, 2.0, -90)
    s.pose(table(1.0, c="8a4f2f"), 1.6, 1.3)
    s.pose(tabouret("c4553d"), 0.2, 1.6)
    s.pose(tabouret("c4553d"), 2.9, 2.0)
    s.pose(([P_("uni", "4f86a8", unir(boule((0, 0.52, 0), 0.30)), (-0.4, 0.1, -0.4), (0.4, 0.9, 0.4), 0.05, 400), P_("uni", OR, unir(anneau((0, 0.52, 0), 0.36, 0.03, rot(68, 0, 0)), tour([(0, 0.22), (0.05, 0.2), (0.10, 0.04), (0.2, 0.04)])), (-0.5, -0.05, -0.5), (0.5, 1.0, 0.5), 0.035, 500)], []), 1.9, 1.1, 0, 0.86)
    s.pose(escabeau(4, 0.9, 0.42, "c98f56"), -3.4, -2.35)
    # la pile de livres
    y = 0.0
    for (k, (l, h, c)) in enumerate(((0.75, 0.30, "4f86a8"), (0.68, 0.26, "c4553d"), (0.62, 0.30, "e6b23c"))):
        s.pose(solide("uni", c, boite((0, h / 2, 0), (l, h / 2, l * 0.72), 0.06, ry(k * 17)), (-1, -0.1, -1), (1, h + 0.1, 1), 0.07, 260), 4.6, 3.4, 20, y)
        y += h
    fenetres(s, (-2.6, -90), (2.9, 90), volet="b0503f")
    s.tapis(1.6, 1.4, 2.4, "c4553d", "f3dcc0", "c4553d")
    s.lampe(1.6, 1.3, 1.2, "c4553d")
    # le livre d'or : un coup de pinceau, et le rayon du milieu glisse ; derrière, une niche
    s.mobiles.append(("rayon", etagere(2.38, 3.6, n=6, graine=22, c="8a4f2f"), (1.22, 0.0, -Z + 0.72), dict(type="glisse", cle="rayon", vers=[2.45, 0, 0], duree=1.6)))
    s.ob("rayon", 1.62, -Z + 0.72 + 0.42, 1.48, id=0)
    s.mur(tableau(1.1, 0.8, "f9efdb", OR, chien_dessine(1.0))[0], 1.22, 0, 2.3)
    s.ob("lumiere", 1.22, -4.2, 2.6, couleur="ffe08a", portee=4.0, force=1.6)
    s.ob("curieux", 1.6, 1.3, 0.9, texte=["Le registre de la Galerie, écrit très serré. « Jour 1. Garance accroche le premier tableau. Jour 2. J'époussette. »", "Dernière page : « Un des livres n'est pas un livre. Je ne sais plus lequel. Il brille un peu. »"])
    s.CH["escalier"] = [[-3.4, 0.42, -2.35], [-3.4, 1.68, -3.85]]
    s.ob("croquis", 0.42, -4.6, 0.80, id=4, si="rayon")
    # et au fond de la niche, une toile blanche : la Bibliothèque géante
    s.mur(cadre_dore(1.56, 1.04), 1.42, 0, 1.36)
    s.ob("cache", 1.42, -Z + 0.10, vers="bibliotheque", titre="La Bibliothèque géante", l=1.56, h=1.04, centre=1.36, quand="rayon", angle=0)
    for (x, y, z) in ((-3.4, 2.5, -3.85), (-5.8, 2.3, 0.4), (4.6, 1.5, 3.4)):
        s.ob("goutte", x, z, y)
    s.fini("Chez Safran", arrivees={"bibliotheque": [1.42, 0.2, -3.2, 0]})


def envers():
    s = Salle("envers", "dff0d6", "f3e6cf", plinthe=CREME, sol=("f3e6cf", "eee0c6"), poutres=False)
    R = rot(180, 0, 0)

    def pend(m, x, z, a=0):                                  # tout est accroché au plafond, la tête en bas
        Q = ry(a) @ R
        s.P.extend([k.place((x, H, z), Q) for k in m[0]])
        s.S.extend([(v @ Q.T + V(x, H, z), n @ Q.T, t) for (v, n, t) in m[1]])
    pend(table(1.0, nappe_="5fae9c"), -2.2, 1.0)
    for (x, z) in ((-3.5, 0.6), (-1.0, 1.7)):
        pend(tabouret(), x, z)
    pend(lit(1.2, 2.1, "e98a7c"), 4.0, -2.6, 0)
    pend(etagere(2.4, 2.0, n=3, graine=12), -3.0, -Z + 0.6, 180)
    pend(plante(0.9, graine=5), 4.6, 2.8)
    pend(commode(c="f0c85a"), 0.6, -Z + 0.62, 180)
    for x in (-3.6, 0.0, 3.6):                               # les poutres sont au sol
        P, S = solide("bois", SOMBRE, boite((x, 0.05, 0), (0.15, 0.17, Z - 0.3), 0.05), (x - 0.3, -0.3, -Z), (x + 0.3, 0.4, Z), 0.10, 200)
        s.pose((P, S), 0, 0)
    susp = [k.place((0, 0, 0), R) for k in suspension(1.0, "e98a7c")[0]]                                   # la lampe pousse du plancher
    s.pose((susp, [maille(boudin((0, 0, 0), (0, 1.4, 0), 0.3), (-0.5, -0.3, -0.5), (0.5, 1.8, 0.5), 0.12, 120)]), -2.2, 1.0)
    s.ob("lumiere", -2.2, 1.0, 1.6, couleur="ffd9a0", portee=8.0, force=2.4)
    s.pose(solide("bois", "8a4f2f", boite((0, 0.5, 0), (0.8, 0.5, 0.6), 0.10), (-1, -0.1, -0.8), (1, 1.1, 0.8), 0.08, 300), -0.6, -2.2, 10)
    s.pose(solide("bois", "a8653f", boite((0, 0.95, 0), (0.75, 0.95, 0.7), 0.10), (-1.0, -0.1, -0.9), (1.0, 2.0, 0.9), 0.08, 400), 1.5, -2.9, -12)
    for (u, a) in ((-0.6, 90), (0.9, -90)):                  # les fenêtres aussi
        s.mur([k.place((0, 0, 0), rot(0, 0, 180)) for k in B.fenetre(l=1.15, h=1.5, volets=False, fleurs=False)], u, a, H - 1.55)
    s.mur([k.place((0, 0, 0), rot(0, 0, 180)) for k in tableau(1.0, 0.8, "8fc4ea", OR, [trait("5f9c3f", [(-0.4, -0.2), (-0.1, 0.1), (0.1, -0.1), (0.4, 0.2)])])[0]], 2.6, 0, 2.0)
    s.ob("curieux", 0.0, 2.6, 0.6, texte=["C'est moi qui ai la tête en bas, ou c'est la maison ?", "Il y a une étiquette sous la table. Enfin, dessus. « Esquisse n° 3, à remettre à l'endroit. G. » Elle a dû oublier."], qui="plume")
    s.CH["croquis"] = [[-0.6, 1.0, -2.2], [1.5, 1.9, -2.9]]
    s.ob("croquis", 2.2, -3.1, 3.2, id=5)
    for (x, y, z) in ((-2.2, 2.4, 1.0), (4.0, 0.7, -2.6), (4.0, 0.7, -1.9)):
        s.ob("goutte", x, z, y)
    s.fini("Une maison sans nom")


def ocre():
    """La maison de l'apprenti (chantier de Safran) : un lit, une table, et tout ce qu'il a trouvé. Les objets : scripts/chantiers.gd."""
    s = Salle("ocre", "fdeccb", "e8a56a", sol=("d79c62", "cb8e55"))
    s.pose(lit(1.25, 2.2, "f2b63c"), -4.55, -2.85, 0)
    s.pose(commode(0.8, 0.62, "5fae9c"), -3.25, -Z + 0.12, 0)
    s.pose(cheminee_("f3e2c4"), A - 0.35, -1.0, -90)
    s.pose(etagere(1.9, 1.7, n=3, graine=21), 4.0, -Z + 0.05, 0)
    s.pose(table(1.0, nappe_="8cc061"), 1.5, 0.9)
    for (x, z) in ((0.1, 1.5), (2.6, 2.0)):
        s.pose(tabouret("f0b85a"), x, z)
    s.pose(miroir_pied(), -4.7, 2.6, 125)
    s.pose(plante(1.0, "4f8fc4", 9), 5.1, 3.0)
    s.pose(plante(0.7, "e98a7c", 4), -2.4, 4.4)
    # sur la table : un bol, une tartine entamée, un dessin en cours
    s.pose(([P_("uni", "4f86c8", lambda p: np.maximum(np.abs(np.linalg.norm(p - V(0, 0.20, 0), axis=1) - 0.17) - 0.025, p[:, 1] - 0.20), (-0.25, -0.05, -0.25), (0.25, 0.3, 0.25), 0.03, 260)], []), 1.9, 0.75, 0, 0.90)
    s.pose(([P_("uni", "fffaf0", boite((0, 0.012, 0), (0.30, 0.018, 0.22), 0.012, ry(14)), (-0.4, -0.05, -0.4), (0.4, 0.08, 0.4), 0.02, 80),
             P_("uni", "e2564a", boudin((0.05, 0.05, -0.12), (0.26, 0.05, 0.10), 0.022), (0, 0, -0.2), (0.32, 0.12, 0.2), 0.015, 80)], []), 1.15, 1.05, 0, 0.90)
    s.mur(tableau(1.0, 0.8, "8fc4ea", OR, [trait("fff3df", [(-0.36, -0.10), (-0.16, 0.12), (0.02, 0.18), (0.22, 0.10), (0.36, -0.08)])])[0], 2.3, 180, 2.5)
    fenetres(s, (1.7, 90), (-2.9, -90), (1.7, -90))
    s.tapis(1.2, 1.2, 2.6, "f58a2f", "fff3df", "f58a2f", "fff3df")
    s.tapis(-3.0, -1.9, 1.2, "4f86c8", "e8f1fa")
    s.lampe(1.2, 0.9, 1.3, "f58a2f")
    s.lampe(-3.4, -1.4, 1.9, "4f86c8")
    s.ob("lumiere", 5.0, -1.0, 0.9, couleur="ff9a4a", portee=5.0, force=2.6)
    s.ob("lit_ocre", -4.55, -2.85, 0.0, angle=0)
    s.ob("miroir_ocre", -4.7, 2.6, 0.0, angle=125)
    s.ob("mur_croquis", 0.55, -Z + 0.03, 3.55, angle=0)
    s.ob("rangement", -A + 0.04, 1.2, 2.15, quoi="chapeaux", angle=90)
    s.ob("rangement", 0.55, -Z + 0.05, 1.35, quoi="pinceaux", angle=0)
    s.ob("visite", 3.4, -1.5, 0.0, angle=-35)
    s.ob("curieux", 1.3, 0.9, 1.0, texte=["Un dessin commencé. Une maison, ronde, avec de la lumière à la fenêtre.", "Il manque quelqu'un devant la porte. Enfin... il manquait."])
    s.ob("curieux", 4.0, -Z + 0.4, 1.4, texte=["Des livres de Safran. Il a laissé des marque-pages partout, au cas où.", "Page 12 : « La maison d'un peintre se reconnaît à ses taches. » Regardez vos chaussures."])
    s.fini("Chez Ocre")


def lunette():
    """Le grand télescope de laiton, sur son pied de bois, pointé vers la fente de la coupole."""
    P = [P_("bois", SOMBRE, unir(*[boudin((0, 1.9, 0), (1.15 * math.sin(a), 0.05, 1.15 * math.cos(a)), 0.11, 0.085) for a in (0.5, 2.6, 4.7)], tour([(1.7, 0.22), (1.8, 0.27), (2.05, 0.24)])), (-1.5, -0.1, -1.5), (1.5, 2.2, 1.5), 0.07, 900)]
    d = V(0, 0.62, -0.785)
    o = V(0, 2.25, 0)
    q = lambda k: tuple(o + d * k)
    P += [P_("uni", "e0a838", unir(boudin(q(-1.25), q(1.0), 0.24, 0.26), boudin(q(0.8), q(2.6), 0.33, 0.36)), (-0.6, 0.9, -2.6), (0.6, 4.5, 1.6), 0.06, 1500),
          P_("uni", "b8792c", unir(*[boudin(q(k), q(k + 0.10), r) for (k, r) in ((-1.30, 0.17), (-1.0, 0.285), (0.75, 0.375), (2.5, 0.415))], boudin(q(-1.6), q(-1.2), 0.11)), (-0.6, 0.9, -2.6), (0.6, 4.5, 1.8), 0.05, 1400),
          P_("verre", "9fdcf4", oeuf(q(2.58), (0.34, 0.34, 0.10), rot(-38, 0, 0)), (-0.5, 3.2, -2.6), (0.5, 4.5, -1.5), 0.06, 240)]
    return P, [maille(unir(boudin((0, 0, 0), (0, 2.0, 0), 0.62, 0.3), boudin(q(-1.3), q(2.6), 0.36)), (-0.8, -0.1, -2.6), (0.8, 4.5, 1.6), 0.18, 400)]


def veilleuse(c="ffd98a", h=0.62):
    """Une petite lampe à poser. Cobalt en a neuf."""
    return [P_("uni", "8a5fb0", tour([(0.0, 0.17), (0.05, 0.16), (0.09, 0.05), (h * 0.62, 0.04)]), (-0.25, -0.05, -0.25), (0.25, h, 0.25), 0.035, 260), P_("verre", c, oeuf((0, h * 0.86, 0), (0.17, 0.19, 0.17)), (-0.25, h * 0.4, -0.25), (0.25, h * 1.3, 0.25), 0.04, 260)], []


def observatoire():
    """Chez Cobalt, l'astronome de jour (la Vallée) : une tour ronde sous une coupole qu'il a repeinte en plein jour. Les objets : scripts/objets_nuit.gd."""
    R, Y = 6.4, 4.4
    s = Salle("observatoire", "cfe3f2", "4a6f9c", plinthe="2f4a78", sol=("b98a5e", "ab7c52"), poutres=False, rond=R, haut=Y, vers="vallee")
    CIEL, haut = "8fcdf0", 4.6

    def dome(k=1.0, a0=0.0, a1=1.0, v0=0.0, v1=1.0):
        return lambda u, v: (R * k * np.cos((v0 + (v1 - v0) * v) * math.pi / 2) * np.sin((a0 + (a1 - a0) * u) * 2 * math.pi), Y + haut * k * np.sin((v0 + (v1 - v0) * v) * math.pi / 2), -R * k * np.cos((v0 + (v1 - v0) * v) * math.pi / 2) * np.cos((a0 + (a1 - a0) * u) * 2 * math.pi))

    def dedans(tex, c, f, nu, nv):                          # (on ne le voit que de dedans)
        k = nappe(tex, c, f, nu, nv)
        m = V(0, Y, 0) - k.v
        return nappe(tex, c, f, nu, nv, True) if (k.n * m).sum() < 0 else k
    s.P.append(dedans("crepi", CIEL, dome(), 72, 14))

    def sur(a, v, x, y, k):                                 # un point de la coupole, à (x, y) mètres de (a, v)
        return dome(k)(a + x / (2 * math.pi * R * np.cos(v * math.pi / 2)), v + y / 8.4)

    def rond(a, v, x, y, r, k):
        return lambda u, w: sur(a, v, x + r * w * np.cos(u * 2 * math.pi), y + r * w * np.sin(u * 2 * math.pi), k)
    s.P.append(dedans("verre", "cfeeff", dome(0.992, -0.022, 0.022, 0.10, 0.86), 4, 16))                         # la fente : le vrai ciel
    for q in (-1, 1):
        s.P.append(dedans("uni", CREME, dome(0.988, q * 0.024 - 0.0035, q * 0.024 + 0.0035, 0.09, 0.87), 2, 16))
    for (a, v, l) in ((0.13, 0.255, 0.055), (0.86, 0.42, 0.05), (0.30, 0.22, 0.05), (0.70, 0.24, 0.06), (0.52, 0.45, 0.06)):     # des nuages peints
        for (c_, k_, dy) in (("b9d9f2", 0.988, -0.10), ("fbfdff", 0.984, 0.0)):                                  # (l'ombre dessous, puis le nuage)
            for (x, y, r) in ((-1.05, 0.0, 0.42), (-0.52, 0.24, 0.58), (0.10, 0.36, 0.72), (0.70, 0.16, 0.54), (1.15, -0.02, 0.38), (0.0, -0.08, 0.50), (-0.6, -0.10, 0.36), (0.6, -0.12, 0.36)):
                s.P.append(dedans("uni", c_, rond(a, v, x * l / 0.055, y * l / 0.055 + dy, r * l / 0.055, k_), 30, 2))
    s.P.append(dedans("uni", "ffd34d", rond(0.115, 0.52, 0, 0, 0.62, 0.984), 44, 2))                             # et un soleil, avec ses rayons
    for i in range(12):
        t = i * math.pi / 6
        L_ = 1.42 if i % 2 == 0 else 1.18
        f = lambda u, w, t=t, L_=L_: sur(0.115, 0.52, (0.76 + (L_ - 0.76) * w) * np.cos(t) - (u - 0.5) * 0.24 * (1 - 0.72 * w) * np.sin(t), (0.76 + (L_ - 0.76) * w) * np.sin(t) + (u - 0.5) * 0.24 * (1 - 0.72 * w) * np.cos(t), 0.984)
        s.P.append(dedans("uni", "ffd34d" if i % 2 == 0 else "ffb03a", f, 2, 3))
    # la corniche, entre le mur et la coupole
    s.P.append(P_("uni", "e6b23c", anneau((0, Y, 0), R - 0.02, 0.10), (-R - 0.3, Y - 0.3, -R - 0.3), (R + 0.3, Y + 0.3, R + 0.3), 0.10, 1800))
    # le télescope, au milieu, et l'estrade ronde sous lui
    s.pose(solide("bois", "8a5233", tour([(-0.05, 2.15), (0.14, 2.15), (0.20, 2.05), (0.21, 0.0)]), (-2.4, -0.1, -2.4), (2.4, 0.3, 2.4), 0.09, 700), 0.0, -1.6)
    s.pose(lunette(), 0.0, -1.6, 0, 0.18)
    # les meubles, le long du mur courbe : (angle, depuis le nord, vers l'est)
    def bord(m, a, r=R - 0.05, y=0.0):
        s.pose(m, r * math.sin(math.radians(a)), -r * math.cos(math.radians(a)), -a, y)
    bord(etagere(2.0, 2.7, n=4, graine=41, c="6a4a86"), -52, R - 0.42)
    bord(etagere(1.7, 1.5, n=2, graine=42, c="6a4a86"), -86, R - 0.36)
    bord(lit(1.15, 2.1, "3f6fd6", "6a4a86"), 52, R - 1.45)
    bord(commode(1.0, 0.72, "6a4a86"), 118, R - 0.32)
    bord(commode(1.3, 0.95, "8fb7dc"), 26, R - 0.32)
    # son bureau, devant à gauche : des nuages dessinés, épinglés, comptés
    s.pose(table(1.05, c="8a4f2f"), -3.4, 1.7)
    s.pose(tabouret("e6b23c"), -2.3, 2.5)
    s.pose(([P_("uni", "fffaf0", unir(boite((0, 0.01, 0), (0.34, 0.012, 0.24), 0.01, ry(12)), boite((0.35, 0.02, 0.22), (0.26, 0.012, 0.2), 0.01, ry(-20))), (-0.6, -0.05, -0.6), (0.8, 0.08, 0.7), 0.03, 160),
             P_("uni", "8fcdf0", unir(*[oeuf((x, 0.03, z), (0.09, 0.012, 0.06)) for (x, z) in ((-0.10, 0.02), (0.0, -0.03), (0.09, 0.02), (0.36, 0.22))]), (-0.4, 0, -0.3), (0.6, 0.08, 0.5), 0.02, 200)], []), -3.6, 1.6, 0, 0.88)
    for k, (a, y, l) in enumerate(((-26, 2.5, 0.9), (-114, 2.4, 0.8), (26, 2.7, 0.8), (118, 2.2, 0.9))):
        nuage = [P_("uni", "fbfdff", unir(*[oeuf((x * l, z * l, 0.045), (q * l, q * 0.72 * l, 0.02)) for (x, z, q) in ((-0.20, -0.04, 0.16), (0.0, 0.03, 0.21), (0.21, -0.03, 0.15))]), (-l, -l, 0), (l, l, 0.09), 0.025, 260)]
        s.mur(tableau(l, l * 0.72, ("9fd4f2", "7fbfe8", "ffd9a0", "a9c8f0")[k], OR, nuage)[0], 0, -a, y)
    # ses nuages préférés, découpés, au bout d'un fil
    def flotte(m, x, z, a, y):
        s.pose(([m], []), x, z, a, y)
    for (x, z, y, e, a) in ((-3.6, -2.6, 4.7, 1.0, 20), (3.7, -2.7, 4.9, 1.15, -30), (-4.3, 1.9, 4.3, 0.85, 70), (4.4, 2.4, 4.4, 0.9, -75), (-1.3, 3.9, 5.2, 0.8, 160)):
        toit = Y + haut * math.sqrt(max(0.0, 1 - (x * x + z * z) / (R * R)))
        flotte(P_("uni", "fbfdff", unir(*[oeuf((q * e, w * e, 0), (r * e, r * 0.86 * e, 0.05)) for (q, w, r) in ((-0.42, 0.0, 0.20), (-0.14, 0.11, 0.27), (0.20, 0.07, 0.24), (0.45, -0.02, 0.17), (0.0, -0.05, 0.22))]), (-0.8 * e, -0.4 * e, -0.1), (0.8 * e, 0.5 * e, 0.1), 0.035, 420), x, z, a, y)
        flotte(P_("uni", "8a6a4a", boudin((0, 0.3 * e, 0), (0, toit - y - 0.02, 0), 0.02), (-0.06, 0.2 * e, -0.06), (0.06, toit - y + 0.05, 0.06), 0.02, 60), x, z, a, y)
    s.tapis(0.6, 2.9, 2.2, "3f6fd6", "ffe08a", "3f6fd6")
    s.pose(plante(0.9, "e6b23c", 7), 3.4, 4.3)
    # ses neuf lampes (elles s'éteignent : scripts/objets_nuit.gd)
    lampes = [(-3.0, 0.88, 1.2), (-4.8, 0.0, 3.0), (-2.2, 0.0, 5.0), (2.3, 0.0, 5.0), (4.9, 0.0, 2.9), (5.75 * math.sin(math.radians(118)), 0.72, -5.75 * math.cos(math.radians(118))), (5.85 * math.sin(math.radians(31)), 0.95, -5.85 * math.cos(math.radians(31))), (-1.9, 0.0, -5.3), (5.8 * math.sin(math.radians(-86)), 1.5, -5.8 * math.cos(math.radians(-86)))]
    s.ob("lampes_cobalt", 0, 0, 0, pts=[[round(c, 3) for c in p] for p in lampes])
    s.ob("lumiere", 0.0, 1.0, 3.4, couleur="ffe6b0", portee=11.0, force=2.0, condition="!nuit_ouverte")
    s.ob("lumiere", -3.2, 1.4, 1.9, couleur="ffd98a", portee=5.0, force=1.6, condition="!nuit_ouverte")
    # les trois crochets du plafond, et les étoiles qu'on y pend
    s.ob("plafond_etoiles", 0, 0, 0, pts=[[-2.5, 4.2, 0.6], [2.4, 4.5, 0.2], [0.3, 5.1, 2.0]])
    s.ob("pantin", 1.7, 0.7, qui="cobalt", angle=-14)
    s.ob("tableau_tourne", 6.12, 0.0, 0.0, vers="nuit", l=1.7, h=1.2, centre=1.45, angle=-90)
    s.ob("lit_mouchette", 0, 0, 0, pos_=[round(5.8 * math.sin(math.radians(22)), 3), 0.95, round(-5.8 * math.cos(math.radians(22)), 3)])
    s.ob("oculaire", 0.0, -0.5, 0.2)
    s.ob("curieux", -3.4, 1.7, 1.0, texte=["« Nuage 4012 : a ressemblé à un mouton, puis à un autre mouton. »", "« Nuage 4013 : ne ressemblait à rien. Mon préféré. »"])
    s.ob("curieux", 5.9 * math.sin(math.radians(-52)), -5.4 * math.cos(math.radians(-52)), 1.4, texte=["Un gros registre du ciel. Les pages « jour » sont pleines jusque dans les marges.", "Les pages « nuit » sont collées ensemble. Avec beaucoup de colle."])
    for (x, y, z) in ((-4.6, 0.7, -0.6), (3.9, 0.7, 3.4), (-0.6, 0.7, 4.0)):
        s.ob("goutte", x, z, y)
    s.fini("L'observatoire", ambiance="observatoire", arrivees={"nuit": [4.0, 0.2, 0.3, -90]})


FAIRE = dict(observatoire=observatoire, ocre=ocre, boulangerie=boulangerie, cave=cave, enfants=enfants, pecheur=pecheur, tailleur=tailleur, biblio=biblio, envers=envers)
if __name__ == "__main__":
    L = [x for x in [q.replace("maison_", "") for q in sys.argv[1:]] if x in FAIRE] or list(FAIRE)
    with ProcessPoolExecutor(4) as ex:
        for f in [ex.submit(FAIRE[x]) for x in L]:
            f.result()
