#!/usr/bin/env python3
"""
Bourg-Palette, refait de zéro. Vu du ciel, c'est une palette de peintre : une place ronde, des anneaux de maisons, et un lac
à la place du trou pour le pouce. Tout est sculpté (bati.py), rien n'est en blocs. Unités : mètres ; +z = sud, -z = nord.

    python3 outils/bourg.py            # le niveau (assets/niveaux/bourg.*)
    python3 outils/bourg.py --sol      # et la peinture du sol
"""
import json
import math
import os
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import perles
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

import bati as B
import mer
import muraille as M
import pont
import port
import recifs
from bati import Piece, Toit, arche, maille, murs, ry, smax
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, onduler, rot, tour, unir

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "..", "assets", "niveaux")
TEXTURES = os.path.join(ICI, "..", "assets", "textures")
D = 75.0                                                     # le terrain va de -D à D
LAC, R_LAC, Y_EAU = (-30.0, 25.0), 11.5, -0.7
MOULIN, MOYEU, R_ROUE = (-39.0, 14.5), (-33.0, 2.9, 14.5), 3.4
BALLON = (8.6, 50.5)
CLOCHER, GALERIE, THEATRE = (31.0, -33.0), (0.0, -33.0), (-31.0, -23.0)


def pol(a, r):
    return math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r


# les rues : (points, demi-largeur, pavée)
def _anneau(r, a0, a1, n=40):
    return [pol(a, r + 1.0 * math.sin(math.radians(a * 3))) for a in np.linspace(a0, a1, n)]


RUES = [([(0, 62), (2.5, 54), (-1.5, 44), (1.5, 34), (0, 24), (0, 12)], 2.7, True), (_anneau(30.0, 8, 162), 1.9, False), (_anneau(30.0, 198, 288), 1.9, False),
        ([(8, -8), (17, -17), (25, -25), (30, -29)], 2.0, True), ([(0, -11), (0, -23)], 3.2, True), ([(-12, -2), (-22, -5), (-29, -10)], 1.8, True),
        ([(-8, 9), (-15, 14), (-21, 19)], 1.9, True), ([(12, 3), (22, 3), (30, 4)], 2.4, True), ([(-20, 18), (-24, 9), (-32, 8.5), (-38, 9.0)], 1.4, False),
        ([(0.6, 36.6), (-5, 35.6), (-10.3, 34.3)], 1.5, False),
        ([(-38, 9.0), (-44.5, 7.9), (-49.5, 6.4), (-53.6, 5.6)], 1.3, False),      # (vers la jetée du petit phare)
        ([(-16.6, -24.6), (-20.6, -30), (-25, -37), (-28.4, -44), (-31.4, -50.4), (-32.6, -53.0)], 2.1, False)]
COMBE = (0.2, 61.2)                                          # le bout de la rue du sud : une terrasse ronde au-dessus de la plage, et la toile du Jardin
PORTE_N, A_NORD = (-30.4, -48.2), 25.0                      # la porte du nord, et l'angle vers la ville

# les maisons : angle, rayon, ce qui la rend unique
CREPIS = dict(paille="f4dfa4", peche="f4c4a2", ciel="bcd9e6", menthe="c5e0c0", lilas="d6c8ea", creme="f6ead2", rose="f3bdc0", sable="ead0a0")
MAISONS = [
    # le premier cercle, autour de la place
    (27, 21.5, dict(a=2.9, b=2.5, h=3.2, ht=3.1, mur="paille", tuile="d9694a", volet="4f8f86", fleur="e8566c", boutique="e2564a")),
    (63, 21.8, dict(a=2.4, b=2.4, h=5.9, ht=4.4, toit="cone", etages=2, mur="peche", tuile="6f7fc0", volet="5a78b8", fleur="f2b63c", chem=None)),
    (113, 21.8, dict(a=3.0, b=2.5, h=5.7, ht=3.0, etages=2, colombage=True, mur="creme", tuile="b9523f", volet="b04a3f", fleur="e8566c", boutique="4a9a6e")),
    (208, 22.5, dict(a=2.8, b=2.4, h=3.1, ht=3.3, toit="croupe", mur="menthe", tuile="c9784a", volet="d98a3a", fleur="9a70d0", chem=(0.8, -0.9))),
    (240, 21.5, dict(a=3.0, b=2.5, h=5.7, ht=3.0, etages=2, mur="rose", tuile="8a5a94", volet="7a5aa8", fleur="f2b63c", boutique="7a62c9")),
    (278, 21.8, dict(a=2.4, b=2.4, h=3.3, ht=4.6, toit="cone", mur="ciel", tuile="4f86a8", volet="e0a040", fleur="e8566c", chem=None)),
    (333, 21.0, dict(a=2.9, b=2.5, h=5.7, ht=3.1, etages=2, colombage=True, mur="paille", tuile="c4553d", volet="5c8f4a", fleur="e88ab0")),
    # le second cercle
    (18, 39.5, dict(a=2.7, b=2.4, h=3.1, ht=3.0, mur="ciel", tuile="b9523f", volet="b0503f", fleur="f2b63c")),
    (38, 38.5, dict(a=2.3, b=2.3, h=5.6, ht=4.2, toit="cone", etages=2, mur="lilas", tuile="8a5a94", volet="7a5aa8", fleur="e88ab0", chem=None)),
    (58, 39.0, dict(a=3.0, b=2.5, h=3.2, ht=3.4, toit="croupe", mur="sable", tuile="5f8f5a", volet="4f7f4a", fleur="e8566c", chem=(0.9, -0.8))),
    (78, 40.0, dict(a=2.8, b=2.5, h=5.6, ht=3.0, etages=2, mur="menthe", tuile="d9694a", volet="d98a3a", fleur="e8566c")),
    (98, 39.0, dict(a=2.7, b=2.4, h=3.1, ht=3.2, colombage=False, mur="peche", tuile="6f7fc0", volet="5a78b8", fleur="9a70d0")),
    (116, 41.0, dict(a=2.4, b=2.4, h=3.4, ht=4.4, toit="cone", mur="paille", tuile="c4553d", volet="4f8f86", fleur="e88ab0", chem=None)),
    (204, 41.0, dict(a=2.8, b=2.4, h=3.1, ht=3.1, mur="rose", tuile="4f86a8", volet="5a78b8", fleur="f2b63c")),
    (262, 39.5, dict(a=2.9, b=2.5, h=3.2, ht=3.3, toit="croupe", mur="creme", tuile="d08a3f", volet="b04a3f", fleur="e8566c", chem=(-0.9, -0.7))),
    (343, 40.5, dict(a=2.8, b=2.5, h=5.6, ht=3.0, etages=2, colombage=True, mur="menthe", tuile="8a5a94", volet="7a5aa8", fleur="e88ab0")),
]


# les maisons où l'on entre : numéro -> le lieu (voir outils/maisons.py). Aux autres, on frappe, et quelqu'un répond... ou pas.
DEDANS = {0: "boulangerie", 1: "enfants", 3: "pecheur", 4: "tailleur", 5: "biblio", 14: "ocre", 15: "envers",
          2: "fleurs", 6: "auberge", 7: "facteur", 8: "lanternes", 9: "serre", 10: "musique", 11: "freres", 12: "timide", 13: "cabane"}
CLES = {14: dict(cle="chantier_maison"), 9: dict(cle="pigment:vert"), 11: dict(cle="pigment:rouge"), 12: dict(timide="porte_timide"), 13: dict(cle="rendu_0&rendu_1&rendu_2&rendu_3&rendu_4")}      # ce qu'il faut pour que la porte s'ouvre
FERMEES = {9: ("Un mot sur la porte : « Partis chercher du vert. »", ""), 11: ("Deux voix : « Qui est là ? — ... — C'est ouvert ! — C'est fermé ! » Il faudrait d'abord que l'un des deux voie rouge.", ""),
           12: ("Elle est vraie, mais elle est timide. Dès qu'on la regarde, elle se referme. Et si on lui tournait le dos ?", "plume"),
           13: ("Une toute petite voix : « C'est la cabane de la bande. On n'ouvre pas tant qu'il manque quelqu'un ! »", ""), 14: ("Il y a un trou de serrure en forme d'étoile. Je n'ai jamais vu une clé pareille.", "plume")}
CURIEUX = (0, 5, 12, 15)                                      # ouvertes avant le jaune, pour qui veut fouiller ; les autres attendent la lumière
GRIS = "Pas un bruit. Derrière la porte, on ne voit que des traits de crayon."


def lisse(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bord(x, z):
    a = np.arctan2(x, z)
    return np.hypot(x, z) - (53 + 3.0 * np.cos(2 * a + 0.5) + 1.8 * np.sin(3 * a))


A_MUR = (118.0, 248.0)                                       # la muraille : de cet angle à celui-là, en passant par le nord


def _muraille():
    """Son tracé, vu de dessus : du bout de l'est (dans l'eau) à la porte, et de la porte au bout de l'ouest."""
    def le_long(a0, a1, n):
        out = []
        for a in np.linspace(a0, a1, n):
            x, z = pol(a, 1.0)
            r = 57.6 - float(bord(x * 57.6, z * 57.6)) + 0.0
            out.append((x * (r + 4.6), z * (r + 4.6)))
        return out
    s, c = math.sin(math.radians(A_NORD)), math.cos(math.radians(A_NORD))
    nord = lambda u, v: (PORTE_N[0] + u * c + v * s, PORTE_N[1] - u * s + v * c)
    bout = lambda a: (pol(a, 1.0)[0] * 70.0, pol(a, 1.0)[1] * 70.0)
    est = [bout(A_MUR[0] - 2.5), *le_long(A_MUR[0], 191.0, 15), nord(18.5, -0.05), nord(14.0, 0.0)]
    ouest = [nord(-14.0, 0.0), nord(-17.6, 0.5), *le_long(237.0, A_MUR[1], 3), bout(A_MUR[1] + 2.5)]
    return lisser_pts(est, 6), lisser_pts(ouest, 6)


def dehors(x, z):
    """À combien on est de la muraille, du côté de la mer (négatif : côté ville), et combien on est au nord (0 : la plage ; 1 : le rocher)."""
    x, z = np.asarray(x, float), np.asarray(z, float)
    q = np.stack([x.ravel(), z.ravel()], 1)
    d = np.concatenate([MUR_ARBRE.query(b)[0] for b in np.array_split(q, max(1, len(q) // 200000))]).reshape(x.shape)
    r = np.hypot(x, z)
    a = np.degrees(np.arctan2(x, z)) % 360
    rm = np.interp(a, MUR_A, MUR_R)
    return np.where(r > rm, d, -d), lisse(A_MUR[0] - 1.0, A_MUR[0] + 5.0, a) * lisse(A_MUR[1] + 1.0, A_MUR[1] - 5.0, a)


def rive(x, z):
    """Distance à la rive : négative dans l'eau."""
    a = np.arctan2(z - LAC[1], x - LAC[0])
    d1 = np.hypot(x - LAC[0], z - LAC[1]) - (R_LAC + 0.8 * np.sin(3 * a + 1) + 0.5 * np.sin(5 * a))
    d2 = np.hypot(x + 33.0, z - 14.6) - 4.0
    h = np.clip(0.5 + 0.5 * (d2 - d1) / 3.0, 0, 1)
    return d2 * (1 - h) + d1 * h - 3.0 * h * (1 - h)


def relief(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float)
    r = np.hypot(x, z)
    y = 0.22 * np.sin(x / 7.0 + 0.8) * np.cos(z / 8.5) + 0.10 * np.sin(x / 3.1 + z / 4.0)
    y = y + 3.0 * (1 - lisse(7, 21, np.hypot(x - CLOCHER[0], z - CLOCHER[1])))
    y = y + 1.8 * (1 - lisse(7, 19, np.hypot(x - THEATRE[0], z - THEATRE[1])))
    y = y + 1.1 * (1 - lisse(9, 18, np.hypot(x - GALERIE[0], z - GALERIE[1])))
    y = y + 1.2 * (1 - lisse(3, 16, np.hypot(x - 38, z - 24)))
    y = y * lisse(12.5, 19, r)
    b = bord(x, z)
    onde = 1.1 * np.sin(np.arctan2(x, z) * 7 + 0.6) + 0.6 * np.sin(np.arctan2(x, z) * 17)
    plage = np.interp(b + onde * lisse(2, 9, b), [0, 3, 6, 9.5, 13, 17, 21], [0, -0.10, -0.38, -0.80, -2.0, -5.0, -7.0])
    c, nord = dehors(x, z)
    roc = np.interp(c + 0.35 * np.sin(np.arctan2(x, z) * 41) * lisse(1.4, 3.0, c), [1.3, 2.6, 4.4, 8, 12], [0, -0.25, -3.6, -5.6, -7.0])
    y = y * (1 - lisse(-1.0, 5.0, b) * (1 - nord)) * (1 - lisse(1.0, 4.0, c) * nord) + plage * (1 - nord) + roc * nord
    y = np.where(np.maximum(np.abs(x), np.abs(z)) > D - 1.5, np.minimum(y, -7.0), y)          # (le bord du carré : le fond de la mer)
    d = rive(x, z)
    y = y * lisse(-0.5, 4.0, d) + (-4.2) * lisse(0.8, -6.5, d)
    return y


SOCLES = []                                                  # (x, z, rayon, hauteur) : le sol est plat sous les bâtiments


def hauteur(x, z):
    y = relief(x, z)
    for (px, pz, r, h) in SOCLES:
        w = 1 - lisse(r, r + 2.6, np.hypot(np.asarray(x) - px, np.asarray(z) - pz))
        y = y * (1 - w) + h * w
    return y


def socle(x, z, r, h=None):
    h = float(relief(x, z)) if h is None else h
    SOCLES.append((x, z, r, h))
    return h


def dist_rue(x, z, pts):
    P = np.array(pts, float)
    d = np.full(np.shape(x), 1e9)
    for a, b in zip(P[:-1], P[1:]):
        ba = b - a
        h = np.clip(((x - a[0]) * ba[0] + (z - a[1]) * ba[1]) / (ba @ ba), 0, 1)
        d = np.minimum(d, np.hypot(x - a[0] - h * ba[0], z - a[1] - h * ba[1]))
    return d


def lisser_pts(pts, n=10):
    P = np.array([pts[0]] + list(pts) + [pts[-1]], float)
    out = []
    for i in range(1, len(P) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = P[i - 1:i + 3]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [P[-1]]


RUES = [(lisser_pts(p) if len(p) < 20 else p, w, k) for (p, w, k) in RUES]
MUR_EST, MUR_OUEST = [np.array(q, float) for q in _muraille()]


def _serre(P, pas=0.15):
    L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
    s = np.arange(0, L[-1], pas)
    return np.stack([np.interp(s, L, P[:, 0]), np.interp(s, L, P[:, 1])], 1)


_M = np.concatenate([_serre(MUR_EST), _serre(np.array([MUR_EST[-1], MUR_OUEST[0]])), _serre(MUR_OUEST)])
MUR_ARBRE = cKDTree(_M)
_a = np.degrees(np.arctan2(_M[:, 0], _M[:, 1])) % 360
_o = np.argsort(_a)
MUR_A, MUR_R = _a[_o], np.hypot(_M[_o, 0], _M[_o, 1])


# ------------------------------------------------------------------------------------------------ les bâtiments à part
def P_(tex, c, f, lo, hi, pas, faces, mur=False):
    return Piece(tex, c, *maille(f, lo, hi, pas, faces), mur=mur)


def disque(tex, c, r, y, n=36):
    a = np.arange(n) * 2 * math.pi / n
    v = np.concatenate([[[0, y, 0]], np.column_stack([r * np.cos(a), np.full(n, y), r * np.sin(a)])])
    t = np.array([[0, 1 + i, 1 + (i + 1) % n] for i in range(n)])
    return Piece(tex, c, v, np.tile(V(0, 1, 0), (n + 1, 1)), t)


def clocher():
    fut = tour([(-1, 4.3), (0, 4.1), (1.2, 3.55), (9, 3.05), (17.5, 2.85), (19.2, 3.0), (19.8, 3.45), (20.3, 3.45), (20.6, 3.0)])
    # la porte a sa place dans la pierre : une niche bien droite, où le pied évasé et le cordon s'arrêtent
    niche = lambda p: arche(2.35, 2.95, 3.42, 6.0)(p - V(0, -0.02, 0))
    droit = fut
    fut = lambda p: smax(droit(p), -niche(p), 0.06)
    haut = tour([(20.2, 3.0), (25.2, 3.05)])
    vide = unir(*[lambda p, a=a: arche(2.5, 3.9, -4, 4)((p - V(0, 20.75, 0)) @ ry(a)) for a in (0, 90)])
    creux = tour([(20.7, 2.4), (25.6, 2.4)])
    bef = lambda p: np.maximum(np.maximum(haut(p), -vide(p)), -creux(p))
    c = lambda y: V(0.5 * max(0, (y - 26) / 8) ** 2, 0, 0)

    def toit(p):
        q = p.copy()
        u = np.clip((p[:, 1] - 26) / 8, 0, 1.2)
        q[:, 0] -= 0.7 * u ** 2
        r = np.hypot(q[:, 0], q[:, 2])
        R = 4.0 * np.clip(1 - (p[:, 1] - 24.9) / 8.6, 0, None) ** 1.45 + 0.05
        return smax((r - R) * 0.8, 24.85 - p[:, 1], 0.12)
    P = [P_("pierre", "f0dfbd", fut, (-4.6, -1.2, -4.6), (4.6, 21, 4.6), 0.17, 2600), P_("pierre", "f0dfbd", bef, (-3.5, 20, -3.5), (3.5, 25.6, 3.5), 0.10, 2200)]
    v, n, t = maille(toit, (-4.4, 24.6, -4.4), (4.8, 34, 4.4), 0.13, 2400)
    P.append(Piece("tuile", "5474b8", v, n, t, np.column_stack([np.arctan2(v[:, 0], v[:, 2]) * 7 / 6.2832, (34 - v[:, 1]) * 1.1 / 3.4])))
    P.append(P_("uni", "e6b23c", unir(boudin((0.62, 33.0, 0), (0.75, 34.4, 0), 0.06), boule((0.70, 33.6, 0), 0.20), boule((0.76, 34.4, 0), 0.11)), (0.2, 32.6, -0.4), (1.2, 34.8, 0.4), 0.05, 300))
    for y, r in ((1.55, 3.55), (16.0, 2.93)):
        P.append(P_("uni", "d8c39c", lambda p, y=y, r=r: smax(anneau((0, y, 0), r, 0.16)(p), -niche(p), 0.03), (-4, y - 0.3, -4), (4, y + 0.3, 4), 0.09, 700))
    P.append(P_("verre", "ffcf4a", oeuf((0, 22.5, 0), (0.85, 1.15, 0.85)), (-1, 21, -1), (1, 24, 1), 0.10, 500))
    P.append(P_("uni", "c98b3a", unir(anneau((0, 21.6, 0), 0.75, 0.10), anneau((0, 23.4, 0), 0.62, 0.08), boudin((0, 23.4, 0), (0, 25.4, 0), 0.05), *[chemin([(0.75 * math.cos(a), 21.6, 0.75 * math.sin(a)), (0.95 * math.cos(a), 22.5, 0.95 * math.sin(a)),
                                                                                                                                                           (0.62 * math.cos(a), 23.4, 0.62 * math.sin(a))], [0.05] * 3) for a in (0, 1.57, 3.14, 4.71)]),
                (-1.2, 21.3, -1.2), (1.2, 25.5, 1.2), 0.05, 900))
    # quatre cadrans
    M = rot(90, 0, 0)
    disque = lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1]) - 1.12, np.abs(p[:, 2]) - 0.08)
    ticks = unir(*[boite((0.88 * math.sin(a), 0.88 * math.cos(a), 0.10), (0.04, 0.10, 0.03), 0.015, rot(0, 0, -math.degrees(a))) for a in np.arange(12) * math.pi / 6])
    aig = unir(boudin((0, 0, 0.13), (0.30, 0.42, 0.13), 0.055, 0.03), boudin((0, 0, 0.13), (-0.12, 0.76, 0.13), 0.045, 0.025), boule((0, 0, 0.13), 0.09))
    L = [P_("uni", "fbf3df", disque, (-1.2, -1.2, -0.15), (1.2, 1.2, 0.15), 0.07, 300), P_("uni", "c98b3a", anneau((0, 0, 0.04), 1.16, 0.13, M), (-1.4, -1.4, -0.2), (1.4, 1.4, 0.3), 0.06, 700),
         P_("uni", "4a3b4b", unir(ticks, aig), (-1.1, -1.1, 0.02), (1.1, 1.1, 0.25), 0.03, 900)]
    for a in (0, 90, 180, 270):
        P += [k.place(V(*ry(a) @ V(0, 17.7, 2.92)), ry(a)) for k in L]
    for (y, a) in ((5.2, 0), (8.2, 60), (11.2, 120), (5.2, 180), (8.2, 240), (11.2, 300)):
        r = np.interp(y + 0.6, [1.2, 9, 17.5], [3.55, 3.05, 2.85])
        P += [k.place(V(*ry(a) @ V(0, y, r)), ry(a)) for k in B.fenetre(volets=False, fleurs=False, cadre="d8c39c")]
    plein = unir(fut, bef)
    return P, [maille(plein, (-4.6, -1.2, -4.6), (4.6, 25.6, 4.6), 0.24, 2600), maille(toit, (-4.4, 24.6, -4.4), (4.8, 34, 4.4), 0.3, 500)]


def galerie():
    R = 8.0
    corps = tour([(-1, R + 0.35), (0.5, R + 0.3), (0.62, R), (5.6, R), (5.75, R + 0.35), (6.25, R + 0.45), (6.35, R + 0.1)])
    dome = lambda p: smax((np.sqrt(p[:, 0] ** 2 + p[:, 2] ** 2 + ((p[:, 1] - 6.1) * 1.38) ** 2) - (R - 0.1)) * 0.85, 6.1 - p[:, 1], 0.1)
    por = lambda p: np.minimum(boite((0, 4.75, 9.2), (4.2, 0.32, 2.6), 0.22)(p), np.maximum(smax((p[:, 1] - 5.0 - 1.35 * np.cos(np.clip(p[:, 0] / 4.1, -1, 1) * 1.35)) * 0.8, np.abs(p[:, 0]) - 4.0, 0.15),
                                                                                        np.maximum(np.abs(p[:, 2] - 9.2) - 2.45, 4.9 - p[:, 1])))
    marches = unir(*[boite((0, 0.10 + 0.17 * i, 9.6 - 0.0 * i), (4.7 - 0.12 * i, 0.12, 3.1 - 0.42 * i), 0.07) for i in range(3)], boite((0, 0.2, 8.4), (4.2, 0.34, 2.6), 0.08))
    col = lambda x: unir(tour([(0.4, 0.42), (0.62, 0.42), (0.72, 0.30), (2.4, 0.31), (4.05, 0.25), (4.15, 0.38), (4.5, 0.42)], c=(x, 0, 11.1)))
    P = [P_("crepi", "f6ead2", corps, (-9, -1.1, -9), (9, 6.6, 9), 0.17, 2400),
         P_("uni", "f9efdb", unir(por, *[col(x) for x in (-3.4, -1.75, 1.75, 3.4)]), (-4.6, 0.2, 6.2), (4.6, 7.0, 12.2), 0.08, 4200), P_("pierre", "d9cbb2", marches, (-5, -0.3, 5.5), (5, 0.8, 13), 0.09, 700)]
    v, n, t = maille(dome, (-8.6, 5.9, -8.6), (8.6, 12.4, 8.6), 0.17, 2600)
    P.append(Piece("tuile", "4a78c0", v, n, t, np.column_stack([np.arctan2(v[:, 0], v[:, 2]) * 14 / 6.2832, np.arctan2(np.hypot(v[:, 0], v[:, 2]), (v[:, 1] - 6.1) * 1.38) * 8.0 / 3.4])))
    P.append(P_("uni", "f9efdb", unir(tour([(11.0, 1.45), (11.7, 1.35), (11.85, 1.1), (12.35, 1.1), (12.45, 1.4), (12.6, 1.4)]), anneau((0, 6.0, 0), R + 0.42, 0.20)), (-9, 5.6, -9), (9, 14, 9), 0.13, 2400))
    P.append(P_("uni", "e6b23c", unir(tour([(12.5, 1.32), (12.75, 1.2), (12.95, 0.7), (13.05, 0.3)]), boudin((0, 13.0, 0), (0, 13.3, 0), 0.07), boule((0, 13.35, 0), 0.17)), (-1.6, 12.4, -1.6), (1.6, 13.7, 1.6), 0.07, 700))
    f = [k for k in B.fenetre(l=1.5, h=2.9, volets=False, fleurs=False)]
    pil = tour([(0.5, 0.42), (0.8, 0.40), (0.95, 0.30), (4.9, 0.27), (5.05, 0.40), (5.6, 0.44)])
    pi = P_("uni", "f9efdb", pil, (-0.6, 0.4, -0.6), (0.6, 5.8, 0.6), 0.08, 420)
    for i in range(14):
        a = 360 * i / 14
        if min(a, 360 - a) > 40:
            P += [k.place(V(*ry(a) @ V(0, 1.45, R + 0.04)), ry(a)) for k in f]
        a += 180 / 14
        if min(a, 360 - a) > 33:
            P.append(pi.place(V(*ry(a) @ V(0, 0, R))))
    # l'enseigne : une palette au-dessus de la porte
    pal = lambda p: np.maximum(np.minimum(np.hypot(p[:, 0] / 1.35, p[:, 1]) - 0.62, 9), np.abs(p[:, 2]) - 0.07)
    P.append(P_("bois", "c98a52", lambda p: np.maximum(pal(p), 0.16 - np.hypot(p[:, 0] + 0.42, p[:, 1] + 0.18)), (-1, -0.8, -0.12), (1, 0.8, 0.12), 0.045, 500).place((0, 5.62, 11.75)))
    for i, c in enumerate(("f4c12c", "f08a3c", "e23a2a", "8a5ac8", "2f7fd0", "5aa83c")):
        a = 2.6 - i * 0.60
        P.append(P_("uni", c, boule((0.55 * math.cos(a) + 0.08, 0.36 * math.sin(a), 0.07), 0.105), (-0.9, -0.7, -0.1), (0.9, 0.7, 0.25), 0.035, 120).place((0, 5.62, 11.75)))
    pils = [tour([(0.5, 0.42), (0.95, 0.30), (4.9, 0.27), (5.6, 0.44)], c=tuple(ry(q) @ V(0, 0, R))) for q in (360 * (i + 0.5) / 14 for i in range(14)) if min(q, 360 - q) > 33]
    plein = unir(corps, *pils, marches, por, *[col(x) for x in (-3.4, -1.75, 1.75, 3.4)])
    return P, [maille(plein, (-9, -1.1, -9), (9, 7, 13), 0.17, 3600), maille(dome, (-8.6, 5.9, -8.6), (8.6, 12.4, 8.6), 0.3, 900),
               maille(tour([(11.0, 1.42), (12.4, 1.38), (12.75, 1.3), (12.95, 0.8), (13.05, 0.3)]), (-1.7, 10.8, -1.7), (1.7, 13.3, 1.7), 0.12, 400)]


def moulin():
    fut = tour([(-1.3, 3.48), (0, 3.4), (0.6, 3.25), (10.2, 2.6), (10.6, 2.6)])
    T = Toit("cone", 2.5, 2.5, 10.4, 4.2, 0.75, 1.3)
    ft = T.champ()
    bal = lambda p: smax(np.abs(p[:, 1] - 7.55) - 0.15, np.hypot(p[:, 0], p[:, 2]) - 4.15, 0.08)
    cons = unir(*[boudin((2.7 * math.cos(a), 6.0, 2.7 * math.sin(a)), (3.8 * math.cos(a), 7.45, 3.8 * math.sin(a)), 0.13) for a in np.arange(10) * 0.6283])
    P = [P_("crepi", "f6ead2", fut, (-3.8, -1.6, -3.8), (3.8, 10.8, 3.8), 0.14, 1500), P_("bois", "a8683c", unir(bal, cons), (-4.4, 5.7, -4.4), (4.4, 7.9, 4.4), 0.08, 2000)]
    v, n, t = maille(ft, (-3.6, 9.6, -3.6), (3.6, 15.2, 3.6), 0.11, 1800)
    P.append(Piece("tuile", "c4553d", v, n, t, T.uv(v)))
    P.append(P_("pierre", "c9bda9", lambda p: smax(tour([(-1.5, 3.6), (0.2, 3.52), (0.8, 3.38), (0.9, 3.2)])(p), -boite((0, 0.9, -3.6), (0.72, 1.0, 0.9), 0.02)(p), 0.03), (-3.8, -1.6, -3.8), (3.8, 1.1, 3.8), 0.10, 900))
    P.append(P_("bois", "6b3f22", boudin((2.5, 2.9, 0), (7.1, 2.9, 0), 0.24), (2, 2.4, -0.5), (7.6, 3.4, 0.5), 0.09, 260))
    P.append(P_("bois", "84512f", unir(boudin((7.15, -3, -1.0), (7.15, 3.1, 0), 0.20), boudin((7.15, -3, 1.0), (7.15, 3.1, 0), 0.20)), (6.7, -3, -1.4), (7.6, 3.5, 1.4), 0.09, 400))
    for (a, y) in ((180, 0.0),):
        P += [k.place(V(*ry(a) @ V(0, 0, 3.46)), ry(a)) for k in B.porte(bois="5f8f5a")[:-1]]      # (sans perron : le seuil est au ras du sol)
    for (a, y) in ((120, 1.1), (240, 1.1), (0, 4.4), (180, 4.4), (270, 5.2)):
        P += [k.place(V(*ry(a) @ V(0, y, 3.25 - 0.068 * (y + 0.6))), ry(a)) for k in B.fenetre(volet="5f8f5a", teinte_fleur="f2b63c")]
    P += [k.place(V(*ry(250) @ V(0, 7.7, 2.75)), ry(250)) for k in B.porte(l=1.05, h=1.75, bois="5f8f5a")[:4]]
    return P, [maille(unir(fut, ft), (-3.9, -1.6, -3.9), (3.9, 15.2, 3.9), 0.2, 1500), maille(bal, (-4.4, 7.2, -4.4), (4.4, 7.9, 4.4), 0.11, 900),
               maille(unir(boudin((2.5, 2.9, 0), (7.1, 2.9, 0), 0.24), boudin((7.15, -3, -1.0), (7.15, 3.1, 0), 0.20), boudin((7.15, -3, 1.0), (7.15, 3.1, 0), 0.20)), (2, -3, -1.4), (7.7, 3.5, 1.4), 0.12, 500)]


def theatre():
    P, S = B.maison(a=4.4, b=3.2, h=4.4, ht=3.4, mur="f3d3b0", tuile="a8434f", volet="a8434f", fleur="f2b63c", bois="7a3f3f", chem=None, lucarne=False, arrondi=1.3, graine=4)
    P = [k for k in P]
    zf = 3.32
    # le fronton arrondi, les rideaux, l'enseigne et ses ampoules
    fr = lambda p: smax(np.hypot(p[:, 0] / 1.5, np.maximum(p[:, 1] - 4.2, 0)) - 2.05, np.maximum(np.abs(p[:, 2] - zf - 0.05) - 0.28, 3.5 - p[:, 1]), 0.12)
    P.append(P_("crepi", "f9efdb", fr, (-3.6, 3.2, 2.6), (3.6, 6.6, 4.2), 0.08, 700))
    M = rot(90, 0, 0)
    for m in (-1, 1):
        ri = [boudin((m * (1.35 + 0.22 * i), 0.1, zf + 0.30 + 0.06 * (i % 2)), (m * (1.05 + 0.30 * i), 3.4, zf + 0.30), 0.17, 0.15) for i in range(4)]
        P.append(P_("uni", "b8323a", fondre(0.05, *ri), (min(m * 0.6, m * 2.7), -0.1, zf - 0.1), (max(m * 0.6, m * 2.7), 3.7, zf + 0.7), 0.055, 900))
    P.append(P_("uni", "8f2730", lambda p: np.maximum(np.abs(p[:, 2] - zf - 0.42) - 0.12, np.maximum(np.abs(p[:, 0]) - 2.6, np.maximum(p[:, 1] - 3.62, 3.18 - 0.16 * np.abs(np.sin(p[:, 0] * 3.0)) - p[:, 1]))), (-2.8, 2.9, zf + 0.2), (2.8, 3.8, zf + 0.7), 0.05, 700))
    P.append(P_("verre", "ffcf5a", unir(*[boule((3.0 * math.cos(a), 4.2 + 1.98 * math.sin(a), zf + 0.36), 0.10) for a in np.linspace(0.12, 3.02, 15)]), (-3.4, 4.0, zf), (3.4, 6.5, zf + 0.6), 0.05, 1000))
    masque = lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1]) - 0.62, np.abs(p[:, 2]) - 0.10)
    yeux = unir(oeuf((-0.22, 0.12, 0.1), (0.09, 0.14, 0.2)), oeuf((0.22, 0.12, 0.1), (0.09, 0.14, 0.2)), chemin([(-0.30, -0.16, 0.12), (-0.14, -0.32, 0.12), (0.14, -0.32, 0.12), (0.30, -0.16, 0.12)], [0.05] * 4))
    P.append(P_("uni", "e6b23c", masque, (-0.7, -0.7, -0.2), (0.7, 0.7, 0.2), 0.05, 260).place((0, 5.0, zf + 0.35)))
    P.append(P_("uni", "4a2a35", yeux, (-0.5, -0.5, 0.0), (0.5, 0.4, 0.22), 0.03, 500).place((0, 5.0, zf + 0.35)))
    S += [maille(unir(fr, *[boudin((m * 1.68, 0.0, zf + 0.30), (m * 1.50, 3.4, zf + 0.30), 0.40, 0.42) for m in (-1, 1)], boite((0, 3.4, zf + 0.42), (2.6, 0.22, 0.12), 0.05)), (-3.6, -0.5, 2.6), (3.6, 6.6, 4.4), 0.14, 700)]
    return P, S


def echafaudage():
    """Les planches du peintre, derrière le théâtre : trois paliers en escalier, de plus en plus hauts. Du dernier, on passe sur le toit."""
    N_ = ((-2.6, 1.7), (0.0, 3.3), (2.6, 4.9))
    pl = unir(*[boite((x, y - 0.08, 0), (1.22, 0.08, 0.76), 0.04) for (x, y) in N_])
    haut = {-3.9: 1.7, -1.3: 3.3, 1.3: 4.9, 3.9: 4.9}
    pieds = [boudin((x, -0.5, s * 0.84), (x, h + (0.95 if x > 0 else 0.35), s * 0.84), 0.07) for (x, h) in haut.items() for s in (-1, 1)]
    pieds += [boudin((x, h - 0.16, -0.95), (x, h - 0.16, 0.95), 0.06) for (x, h) in haut.items()]
    pieds += [boudin((x - 1.3, 0.15, 0.84), (x + 1.3, y - 0.2, 0.84), 0.05) for (x, y) in N_] + [boudin((x + 1.3, 0.15, -0.84), (x - 1.3, y - 0.2, -0.84), 0.05) for (x, y) in N_]
    P = [P_("bois", "c79a66", pl, (-4.1, 1.3, -1.0), (4.1, 5.1, 1.0), 0.055, 1300), P_("bois", "8f6238", unir(*pieds), (-4.2, -0.6, -1.1), (4.2, 6.1, 1.1), 0.055, 2600)]
    # deux pots, une brosse, et la dernière coulure : on repeignait la corniche
    for (x, z, c) in ((-3.3, -0.35, "a8434f"), (-0.6, 0.42, "f3d3b0")):
        y = 1.7 if x < -2 else 3.3
        P += [P_("uni", "8f8f9c", tour([(0, 0.16), (0.30, 0.17)], (x, y, z)), (x - 0.25, y - 0.05, z - 0.25), (x + 0.25, y + 0.4, z + 0.25), 0.04, 160),
              P_("uni", c, tour([(0.27, 0.145), (0.32, 0.145)], (x, y, z)), (x - 0.25, y + 0.2, z - 0.25), (x + 0.25, y + 0.4, z + 0.25), 0.04, 90)]
    P.append(P_("bois", "e0b878", boudin((-0.9, 3.36, 0.30), (-1.35, 3.36, 0.52), 0.035), (-1.6, 3.2, 0.1), (-0.7, 3.5, 0.7), 0.03, 90))
    return P, [maille(pl, (-4.1, 1.3, -1.0), (4.1, 5.1, 1.0), 0.14, 200), maille(unir(*[boudin((x, -0.5, s * 0.84), (x, h - 0.1, s * 0.84), 0.09) for (x, h) in haut.items() for s in (-1, 1)]), (-4.2, -0.6, -1.1), (4.2, 5.2, 1.1), 0.12, 320)]


def fontaine():
    bassin = lambda p: np.maximum(tour([(-0.6, 4.1), (0.0, 4.1), (0.5, 4.0), (0.62, 4.12), (0.78, 4.12), (0.86, 4.0)])(p), -tour([(0.1, 3.5), (0.5, 3.55), (1.2, 3.7)])(p))
    pied = fondre(0.12, tour([(-0.2, 1.15), (0.4, 0.95), (0.75, 0.5), (1.7, 0.36), (2.1, 0.5)]), lambda p: np.maximum(tour([(1.95, 0.5), (2.2, 1.5), (2.45, 1.85), (2.55, 1.85)])(p), -tour([(2.32, 1.2), (2.7, 1.7)])(p)),
                  tour([(2.2, 0.32), (3.2, 0.22), (3.5, 0.3)]), lambda p: np.maximum(tour([(3.4, 0.3), (3.6, 0.85), (3.75, 0.98), (3.82, 0.98)])(p), -tour([(3.68, 0.6), (3.95, 0.88)])(p)))
    P = [P_("pierre", "e9dcc3", bassin, (-4.4, -0.7, -4.4), (4.4, 1.0, 4.4), 0.10, 3000), P_("uni", "f3e6cd", pied, (-2.1, -0.3, -2.1), (2.1, 4.1, 2.1), 0.06, 2600)]
    P.append(P_("uni", "e6b23c", fondre(0.05, tour([(3.7, 0.16), (4.0, 0.1)]), oeuf((0, 4.25, 0), (0.24, 0.32, 0.24)), boudin((0, 4.4, 0), (0.03, 4.75, 0), 0.10, 0.01)), (-0.5, 3.6, -0.5), (0.5, 5, 0.5), 0.04, 500))
    g = [disque("eau", "58b4dc", r, y) for (r, y) in ((3.62, 0.52), (1.62, 2.47), (0.84, 3.78))]
    jets = unir(*[chemin([(0.86 * math.cos(a), 3.78, 0.86 * math.sin(a)), (1.10 * math.cos(a), 3.55, 1.10 * math.sin(a)), (1.24 * math.cos(a), 3.0, 1.24 * math.sin(a)), (1.30 * math.cos(a), 2.45, 1.30 * math.sin(a))], [0.05, 0.06, 0.06, 0.09]) for a in np.arange(5) * 1.2566],
                *[chemin([(1.72 * math.cos(a), 2.50, 1.72 * math.sin(a)), (2.05 * math.cos(a), 2.25, 2.05 * math.sin(a)), (2.30 * math.cos(a), 1.5, 2.30 * math.sin(a)), (2.45 * math.cos(a), 0.5, 2.45 * math.sin(a))], [0.06, 0.08, 0.09, 0.14]) for a in np.arange(7) * 0.8976 + 0.4])
    g.append(P_("eau", "8fd6ee", jets, (-2.8, 0.3, -2.8), (2.8, 4, 2.8), 0.06, 2600))
    return P + g, [maille(unir(bassin, pied, lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - 3.7, np.abs(p[:, 1] - 0.2) - 0.2)), (-4.4, -0.7, -4.4), (4.4, 4.2, 4.4), 0.12, 3000)]


def etal(c1="e2564a", c2="f7ecd6", fruits=("e8662f", "e23a2a", "7fb53a"), graine=0):
    """Un étal du marché : comptoir, quatre poteaux, une toile rayée bombée, et des fruits."""
    g = np.random.default_rng(graine)
    P = [P_("bois", "b9773f", unir(boite((0, 0.92, 0.35), (1.55, 0.07, 0.62), 0.05), boite((0, 0.45, 0.35), (1.42, 0.45, 0.50), 0.08)), (-1.8, -0.1, -0.5), (1.8, 1.15, 1.2), 0.07, 500),
         P_("bois", "84512f", unir(*[boudin((x, -0.2, z), (x * 1.02, 2.62, z), 0.07) for x in (-1.6, 1.6) for z in (-0.85, 0.95)]), (-1.9, -0.3, -1.1), (1.9, 2.8, 1.2), 0.05, 400)]
    toile = lambda p: np.abs(p[:, 1] - (2.98 - 0.42 * ((p[:, 2] - 0.05) / 1.3) ** 2 - 0.10 * (p[:, 0] / 1.9) ** 2)) * 0.8 - 0.055
    pan = lambda p: np.maximum(np.abs(np.abs(p[:, 2] - 0.05) - 1.30) - 0.05, np.maximum(p[:, 1] - 2.58, 2.24 + 0.12 * np.abs(np.sin(p[:, 0] * math.pi / 0.475)) - p[:, 1]))
    for i in range(8):
        x0 = -1.9 + 0.475 * i
        P.append(P_("uni", c1 if i % 2 == 0 else c2, lambda p, x0=x0: np.maximum(np.minimum(np.maximum(toile(p), np.abs(p[:, 2] - 0.05) - 1.35), pan(p)), np.abs(p[:, 0] - x0 - 0.2375) - 0.2375), (x0 - 0.05, 2.0, -1.5), (x0 + 0.53, 3.2, 1.6), 0.06, 170))
    for k, c in enumerate(fruits):
        x = (k - 1) * 0.95
        P.append(P_("bois", "d9a566", lambda p, x=x: np.maximum(boite((x, 1.08, 0.38), (0.42, 0.13, 0.42), 0.04)(p), -boite((x, 1.2, 0.38), (0.35, 0.16, 0.35), 0.03)(p)), (x - 0.5, 0.9, -0.15), (x + 0.5, 1.3, 0.9), 0.05, 180))
        P.append(P_("uni", c, unir(*[boule((x + 0.21 * (i - 1) + g.uniform(-0.03, 0.03), 1.16 + g.uniform(0, 0.05) + 0.10 * (i == 1 and j == 1), 0.38 + 0.21 * (j - 1)), 0.12) for i in range(3) for j in range(3)]), (x - 0.45, 1.0, 0), (x + 0.45, 1.5, 0.8), 0.045, 420))
    bas = boite((0, 0.5, 0.35), (1.5, 0.52, 0.58), 0.06)
    dessus = lambda p: np.maximum(np.maximum(toile(p) - 0.03, np.abs(p[:, 2] - 0.05) - 1.38), np.abs(p[:, 0]) - 1.93)
    return P, [maille(bas, (-1.7, -0.1, -0.4), (1.7, 1.2, 1.1), 0.1, 100), maille(dessus, (-2.1, 2.2, -1.6), (2.1, 3.3, 1.7), 0.09, 260),
               maille(unir(*[boudin((x, -0.2, z), (x * 1.02, 2.62, z), 0.10) for x in (-1.6, 1.6) for z in (-0.85, 0.95)]), (-1.9, -0.3, -1.1), (1.9, 2.8, 1.2), 0.08, 240)]


def arcade():
    """L'entrée du bourg : un arc de bois et de fleurs."""
    f = chemin([(-3.6, -0.4, 0), (-3.7, 2.4, 0), (-2.6, 4.6, 0), (0, 5.5, 0), (2.6, 4.6, 0), (3.7, 2.4, 0), (3.6, -0.4, 0)], [0.34, 0.27, 0.24, 0.23, 0.24, 0.27, 0.34])
    g = np.random.default_rng(3)
    A = np.linspace(0.15, 2.99, 30)
    feu = fondre(0.12, *[oeuf((3.75 * math.cos(a) + g.normal(0, 0.12), 2.2 + 3.3 * math.sin(a) + g.normal(0, 0.12), g.normal(0, 0.16)), g.uniform(0.26, 0.40, 3)) for a in A])
    v, n, t = B.fin(feu, (-4.6, 1.9, -0.9), (4.6, 6.4, 0.9), 0.08, 1700)
    P = [P_("bois", "a8683c", f, (-4.2, -0.5, -0.5), (4.2, 6, 0.5), 0.08, 1100), B.Piece("uni", "5c9e3e", v, n, t)]
    L = []
    for q in g.choice(len(v), 330, replace=False):                   # des feuilles partout, qui retombent
        L.append((v[q] + n[q] * 0.04, n[q] + g.normal(0, 0.3, 3), V(g.normal(0, 0.7), -0.8, g.normal(0, 0.4)), B.FEUILLE * (1, g.uniform(0.12, 0.18)), 0.03))
    for k, c in enumerate(("6fb044", "86c552")): P.append(B.Piece("uni", c, *B.lentilles(L[k::2])))
    # les fleurs, loin les unes des autres
    ou, pris = [], np.zeros((0, 3))
    for q in g.permutation(len(v)):
        if n[q][1] < -0.35 or (len(pris) and np.min(np.linalg.norm(pris - v[q], axis=1)) < 0.40): continue
        pris = np.vstack([pris, v[q]]); ou.append((v[q] + n[q] * 0.10, n[q], g.uniform(0.17, 0.24)))
    for k, c in enumerate(("e8566c", "f4c12c", "fdf5e4", "9a70d0")):
        fl, coeur = B.fleurir(ou[k::4], g, 0.25)
        P += [B.Piece("uni", c, *fl), B.Piece("uni", "fff6dc" if c == "f4c12c" else "ffcf4a", *coeur)]
    pan = boite((0, 3.95, 0), (1.75, 0.46, 0.09), 0.09)
    P.append(P_("bois", "d9a566", unir(pan, boudin((-1.3, 4.3, 0), (-1.3, 5.2, 0), 0.03), boudin((1.3, 4.3, 0), (1.3, 5.2, 0), 0.03)), (-2, 3.3, -0.3), (2, 5.4, 0.3), 0.05, 500))
    for i, c in enumerate(("f4c12c", "f08a3c", "e23a2a", "8a5ac8", "2f7fd0", "5aa83c")):
        for s in (-1, 1):
            P.append(P_("uni", c, oeuf(((i - 2.5) * 0.53, 3.95, s * 0.10), (0.19, 0.23, 0.05)), ((i - 2.5) * 0.53 - 0.3, 3.6, s * 0.1 - 0.1), ((i - 2.5) * 0.53 + 0.3, 4.3, s * 0.1 + 0.1), 0.04, 100))
    return P, [maille(f, (-4.2, -0.5, -0.5), (4.2, 6, 0.5), 0.12, 700), maille(boite((0, 3.95, 0), (1.75, 0.46, 0.14), 0.06), (-2, 3.3, -0.4), (2, 4.6, 0.4), 0.10, 60)]


def porte_nord():
    """La porte du nord : deux tours rondes, un pont de pierre entre les deux. La ville est du côté +z ; les battants sont à part."""
    P, S = [], []
    fut = tour([(-2.5, 1.95), (0, 1.88), (0.9, 1.62), (6.3, 1.48), (6.7, 1.78), (7.3, 1.78), (7.4, 1.5)])
    for s in (-1, 1):
        c = V(s * 4.25, 0, 0)
        P.append(P_("pierre", "f0dfbd", lambda p, c=c: fut(p - c), (s * 4.25 - 2.2, -2.6, -2.2), (s * 4.25 + 2.2, 7.6, 2.2), 0.13, 1500))
        toit = lambda p, c=c: smax((np.hypot(p[:, 0] - c[0], p[:, 2]) - 2.35 * np.clip(1 - (p[:, 1] - 7.05) / 4.4, 0, None) ** 1.35 - 0.04) * 0.8, 7.0 - p[:, 1], 0.10)
        v, n, t = maille(toit, (s * 4.25 - 2.6, 6.8, -2.6), (s * 4.25 + 2.6, 11.8, 2.6), 0.12, 1100)
        P.append(Piece("tuile", "5474b8", v, n, t, np.column_stack([np.arctan2(v[:, 0] - c[0], v[:, 2]) * 4 / 6.2832, (11.5 - v[:, 1]) * 1.1 / 3.4])))
        P.append(P_("uni", "e6b23c", unir(boudin((c[0], 11.0, 0), (c[0], 12.3, 0), 0.05), boule((c[0], 11.7, 0), 0.17), boule((c[0], 12.3, 0), 0.09)), (c[0] - 0.4, 10.8, -0.4), (c[0] + 0.4, 12.6, 0.4), 0.045, 260))
        S += [maille(lambda p, c=c: fut(p - c), (s * 4.25 - 2.2, -2.6, -2.2), (s * 4.25 + 2.2, 7.6, 2.2), 0.24, 500), maille(toit, (s * 4.25 - 2.6, 6.8, -2.6), (s * 4.25 + 2.6, 11.8, 2.6), 0.3, 240)]
        P += [k.place(V(c[0], 3.6, 1.55)) for k in B.fenetre(volets=False, fleurs=False, cadre="d8c39c")]
        # le mur, qui file dans la colline
        mur = lambda p, s=s: smax(np.maximum(np.abs(p[:, 0] - s * 9.4) - 4.6, np.abs(p[:, 2]) - 0.60 - 0.05 * np.sin(p[:, 0] * 0.9)), np.maximum(p[:, 1] - 4.7, -2.4 - p[:, 1]), 0.12)
        cha = lambda p, s=s: np.maximum((p[:, 1] - 5.45 + 0.62 * np.abs(p[:, 2])) * 0.85, np.maximum(np.maximum(4.52 - p[:, 1], np.abs(p[:, 0] - s * 9.4) - 4.7), np.abs(p[:, 2]) - 1.12))
        lo, hi = min(s * 4.6, s * 14.4), max(s * 4.6, s * 14.4)
        P.append(P_("pierre", "e9dcc3", mur, (lo, -2.6, -1), (hi, 4.9, 1), 0.16, 700))
        v, n, t = maille(cha, (lo, 4.3, -1.4), (hi, 5.7, 1.4), 0.12, 600)
        P.append(Piece("tuile", "c4553d", v, n, t, np.column_stack([v[:, 0] / 3.4, np.abs(v[:, 2]) / 3.4])))
        S += [maille(mur, (lo, -2.6, -1), (hi, 4.9, 1), 0.3, 260), maille(cha, (lo, 4.3, -1.4), (hi, 5.7, 1.4), 0.24, 260)]
    trou = arche(5.2, 5.0, -3, 3)
    pont = lambda p: smax(np.maximum(boite((0, 4.1, 0), (3.2, 2.35, 0.95), 0.10)(p), 2.2 - p[:, 1]), -trou(p), 0.08)
    P.append(P_("pierre", "f0dfbd", pont, (-3.4, 2.0, -1.2), (3.4, 6.7, 1.2), 0.11, 1300))
    seuil = lambda p: np.maximum(np.abs(p[:, 0]) - 2.38, p[:, 1] - 0.45)                       # (le cadre s'arrête au sol : rien en travers du chemin)
    P.append(P_("uni", "d8c39c", lambda p: np.maximum(np.maximum(np.maximum(np.abs(trou(p)) - 0.22, np.abs(np.abs(p[:, 2]) - 0.97) - 0.10), 0.0 - p[:, 1]), -seuil(p)), (-3.2, 0, -1.2), (3.2, 5.6, 1.2), 0.08, 1500))
    S.append(maille(lambda p: np.minimum(pont(p), np.maximum(np.maximum(np.maximum(trou(p) - 0.2, -trou(p)), np.abs(p[:, 2]) - 1.0), np.maximum(-0.5 - p[:, 1], -seuil(p)))), (-3.4, -0.6, -1.3), (3.4, 6.7, 1.3), 0.2, 700))
    pal = lambda p: np.maximum(np.maximum(np.hypot(p[:, 0] / 1.25, p[:, 1] - 5.95) - 0.62, 0.15 - np.hypot(p[:, 0] - 0.36, p[:, 1] - 5.78)), np.abs(np.abs(p[:, 2]) - 1.0) - 0.07)      # la palette, sur les deux faces
    P.append(P_("bois", "d9a566", pal, (-1, 5.1, -1.2), (1, 6.8, 1.2), 0.05, 700))
    for i, c in enumerate(("f4c12c", "f08a3c", "e23a2a", "8a5ac8", "2f7fd0", "5aa83c")):
        a = math.radians(38 + 34 * i)
        x, y = 0.52 * math.cos(a), 5.93 + 0.36 * math.sin(a)
        P.append(P_("uni", c, unir(*[oeuf((x, y, s * 1.08), (0.12, 0.12, 0.05)) for s in (-1, 1)]), (x - 0.2, y - 0.2, -1.2), (x + 0.2, y + 0.2, 1.2), 0.035, 160))
    P.append(P_("verre", "ffcf5a", unir(*[oeuf((s * 2.95, 3.5, 1.25), (0.20, 0.27, 0.20)) for s in (-1, 1)]), (-3.3, 3.1, 0.9), (3.3, 3.9, 1.6), 0.05, 300))
    P.append(P_("uni", "4a4356", unir(*[boudin((s * 2.95, 3.75, 1.25), (s * 2.95, 4.05, 0.9), 0.035) for s in (-1, 1)], *[tour([(3.73, 0.17), (3.86, 0.05)], c=(s * 2.95, 0, 1.25)) for s in (-1, 1)]), (-3.3, 3.6, 0.8), (3.3, 4.2, 1.6), 0.04, 260))
    return P, S


def vantail(s):
    """Un battant de la porte du nord, posé sur ses gonds (x = 0) ; il se ferme vers -s."""
    ferme = arche(5.44, 5.08, -0.10, 0.10)
    f = lambda p: np.maximum(ferme(p + V(s * 2.6, 0, 0)), s * (p[:, 0] + s * 2.6) * -1.0 + 0.004)
    lo, hi = (-2.7, 0.05, -0.3) if s > 0 else (-0.3, 0.05, -0.3), (0.3, 5.3, 0.3) if s > 0 else (2.7, 5.3, 0.3)
    fer = lambda p: np.maximum(f(p) - 0.03, np.minimum(np.abs(np.abs(p[:, 1] - 2.2) - 1.25) - 0.10, np.abs(p[:, 1] - 4.35) - 0.06))
    clous = unir(*[boule((-s * x, y, z), 0.055) for x in np.linspace(0.35, 2.35, 6) for y in (0.95, 3.45) for z in (-0.13, 0.13)])
    ann = unir(*[anneau((-s * 2.2, 2.2, z), 0.17, 0.035, rot(90, 0, 0)) for z in (-0.17, 0.17)], *[boule((-s * 2.2, 2.38, z), 0.07) for z in (-0.14, 0.14)])
    v, n, t = maille(f, lo, hi, 0.07, 900)
    return [Piece("bois", "a8683c", v, n, t, np.column_stack([v[:, 1] / 2.4, v[:, 0] / 2.4])), P_("uni", "4a4356", fer, lo, hi, 0.055, 700), P_("uni", "5a5066", clous, lo, hi, 0.04, 700), P_("uni", "e6b23c", ann, lo, hi, 0.035, 500)], [maille(lambda p: f(p) - 0.04, lo, hi, 0.16, 200)]


def ponton():
    l = 7.5
    pl = unir(*[boite((0.05 * math.sin(i * 7), 0.0 + 0.02 * math.sin(i * 5), 0.26 + i * 0.50), (1.15, 0.07, 0.225), 0.04, rot(0, 1.6 * math.sin(i * 3), 0)) for i in range(15)])
    po = unir(*[boudin((x, -4, z), (x, 0.55 if z > 2 else 0.2, z), 0.13) for x in (-1.12, 1.12) for z in (0.8, 3.8, 7.0)])
    return [P_("bois", "b9773f", pl, (-1.4, -0.2, -0.1), (1.4, 0.2, l + 0.2), 0.05, 1500), P_("bois", "84512f", po, (-1.4, -4, 0.4), (1.4, 0.8, 7.4), 0.08, 600)], \
        [maille(boite((0, 0, l / 2), (1.18, 0.08, l / 2 + 0.05), 0.04), (-1.4, -0.3, -0.2), (1.4, 0.3, l + 0.3), 0.1, 200), maille(po, (-1.4, -4, 0.4), (1.4, 0.8, 7.4), 0.11, 360)]


SIEGES = dict(banc=(0.495, 0.85), banc_papier=(0.50, 0.85), banc_musee=(0.50, 0.95), cube=(0.52, 0.0))


def banc():
    f = unir(*[boite((0, 0.46, -0.16 + 0.17 * i), (0.85, 0.035, 0.07), 0.03) for i in range(3)], *[boite((0, 0.72 + 0.18 * i, -0.30 - 0.05 * i), (0.85, 0.07, 0.03), 0.025, rot(-14, 0, 0)) for i in range(2)])
    g = unir(*[chemin([(x, -0.40, 0.20), (x, 0.42, 0.14), (x, 0.42, -0.24), (x, 1.0, -0.36)], [0.045] * 4) for x in (-0.7, 0.7)], *[boudin((x, -0.40, -0.28), (x, 0.42, -0.24), 0.045) for x in (-0.7, 0.7)])      # (les pieds s'enfoncent : sur une pente, ils touchent tous)
    return [P_("bois", "b9773f", f, (-1, 0.3, -0.5), (1, 1.1, 0.3), 0.04, 400), P_("uni", "4a5568", g, (-0.9, -0.5, -0.5), (0.9, 1.1, 0.3), 0.04, 420)], \
        [maille(boite((0, 0.25, -0.05), (0.88, 0.26, 0.26), 0.05), (-1, -0.1, -0.5), (1, 0.7, 0.4), 0.1, 60)]


def tonneau():
    f = tour([(0, 0.30), (0.45, 0.40), (0.9, 0.31)])
    c = unir(*[garde(f, y) for y in (0.14, 0.76)])
    return [P_("bois", "b9773f", f, (-0.5, -0.1, -0.5), (0.5, 1, 0.5), 0.05, 260), P_("uni", "5a5a68", c, (-0.5, 0, -0.5), (0.5, 1, 0.5), 0.04, 240)], [maille(f, (-0.5, -0.1, -0.5), (0.5, 1, 0.5), 0.09, 90)]


PUITS = (-8, 28)                                           # le vieux puits (en mètres entiers : le sol est découpé autour)
Y_PUITS = -1.0                                            # son eau


def puits():
    """Le vieux puits : une margelle, un fût, et une petite grotte ronde tout en bas, où quelqu'un a laissé un cadre. y = 0 : le sol."""
    creux = lambda p: smax(np.minimum(np.maximum(np.hypot(p[:, 0], p[:, 2]) - 1.5, -5.6 - p[:, 1]), oeuf((0, -6.9, 0), (4.5, 3.0, 4.5))(p)), -9.3 - p[:, 1], 0.25)
    q = lambda p: np.hypot(p[:, 0], p[:, 2])
    fut = lambda p: np.maximum(np.maximum(q(p) - 2.05 - 0.05 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 11) * np.sin(p[:, 1] * 6), np.abs(p[:, 1] + 1.715) - 2.435), -creux(p))
    dessus = lambda p: smax(np.abs(q(p) - 1.78) - 0.42, np.abs(p[:, 1] - 0.76) - 0.13, 0.10)
    grotte = lambda p: np.maximum(np.maximum(np.minimum(oeuf((0, -6.9, 0), (5.1, 3.6, 5.1))(p), 99.0), p[:, 1] + 3.5), -(creux(p) + 0.10 * np.sin(p[:, 0] * 1.7 + 1) * np.sin(p[:, 1] * 2.1) * np.sin(p[:, 2] * 1.5)))
    e = (-5.4, -10.6, -5.4), (5.4, -3.2, 5.4)
    P = [P_("pierre", "e0d2b4", fut, (-2.3, -4.7, -2.3), (2.3, 0.9, 2.3), 0.10, 5200), P_("pierre", "f0e4c8", dessus, (-2.4, 0.5, -2.4), (2.4, 1.0, 2.4), 0.07, 2600), P_("roche", "a9c6dc", grotte, *e, 0.17, 5200)]
    P.append(P_("bois", "8a5a36", unir(boudin((-2.0, -0.2, 0), (-1.72, 4.3, 0), 0.13), boudin((2.0, -0.2, 0), (1.72, 4.3, 0), 0.13), boudin((-2.15, 4.12, 0), (2.15, 4.12, 0), 0.11)), (-2.4, -0.4, -0.3), (2.4, 4.6, 0.3), 0.06, 1500))
    P.append(P_("uni", "c9a06a", unir(anneau((0, 3.72, 0), 0.27, 0.075, rot(90, 0, 0)), boudin((0, 3.95, 0), (0, 4.1, 0), 0.05)), (-0.5, 3.3, -0.2), (0.5, 4.3, 0.2), 0.03, 700))
    P.append(P_("uni", "f2dcae", unir(boudin((0.27, 3.72, 0), (0.27, 1.95, 0), 0.03), boudin((-0.27, 3.72, 0), (-1.70, 2.2, 0), 0.03)), (-1.9, 1.8, -0.2), (0.4, 3.9, 0.2), 0.03, 700))
    seau = lambda p: np.maximum(tour([(1.40, 0.24), (1.42, 0.27), (1.90, 0.33), (1.95, 0.33)])(p - V(0.27, 0, 0)), -tour([(1.46, 0.22), (2.0, 0.29)])(p - V(0.27, 0, 0)))
    P.append(P_("bois", "b97e4a", seau, (-0.2, 1.3, -0.5), (0.8, 2.0, 0.5), 0.035, 1100))
    col = lambda p: anneau((0, -4.18, 0), 1.86, 0.27)(p) - 0.03 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 14)
    P.append(P_("pierre", "e0d2b4", col, (-2.4, -4.6, -2.4), (2.4, -3.8, 2.4), 0.07, 2400))
    from puits import algues                                # (il a besoin de nous pour se charger : pas avant)
    for (x, z, h, g) in ((3.3, -1.2, 3.4, 1), (-3.2, 1.0, 2.6, 2), (1.2, 3.4, 3.0, 3), (-2.6, -2.7, 1.8, 4)):
        P += [k.place((x, -9.35, z), ry(g * 70)) for k in algues(h, 6, ("5fae6a", "4f9f86")[g % 2], g)[0]]
    for (x, z, r, c) in ((-3.5, -0.6, 0.42, "9fb8c8"), (-3.0, -1.2, 0.26, "c8d4da"), (2.7, 2.4, 0.5, "8fa9bc"), (3.3, 1.7, 0.3, "b9c9d2"), (0.6, -3.7, 0.24, "b9c9d2")):
        P.append(P_("roche", c, oeuf((x, -9.3, z), (r, r * 0.72, r * 0.9)), (x - r - 0.1, -9.5, z - r - 0.1), (x + r + 0.1, -9.3 + r, z + r + 0.1), r * 0.16, 300))
    vieux = lambda p: np.maximum(tour([(0.0, 0.40), (0.03, 0.44), (0.62, 0.56), (0.68, 0.56)])((p - V(2.3, -9.12, -2.2)) @ rot(0, 0, 68)), -tour([(0.08, 0.36), (0.8, 0.50)])((p - V(2.3, -9.12, -2.2)) @ rot(0, 0, 68)))      # un seau perdu
    P.append(P_("bois", "8f6238", vieux, (1.4, -9.9, -3.0), (3.3, -8.3, -1.4), 0.05, 1100))
    f = lambda p: np.minimum(np.minimum(np.minimum(fut(p), dessus(p)), grotte(p)), col(p))
    return P, [maille(f, (-5.4, -10.6, -5.4), (5.4, 1.1, 5.4), 0.21, 5200), maille(boudin((-2.0, -0.2, 0), (-1.72, 4.3, 0), 0.13), (-2.4, -0.4, -0.3), (-1.4, 4.6, 0.3), 0.1, 160), maille(boudin((2.0, -0.2, 0), (1.72, 4.3, 0), 0.13), (1.4, -0.4, -0.3), (2.4, 4.6, 0.3), 0.1, 160)]


def garde(f, y):
    return lambda p: np.maximum(f(p) - 0.025, np.abs(p[:, 1] - y) - 0.045)


def massif(c="e8566c", graine=0, l=1.0):
    """Un parterre de fleurs rond, bordé de pierres."""
    g = np.random.default_rng(graine)
    pierres = unir(*[oeuf((l * math.cos(a), 0.06, l * math.sin(a)), (0.17, 0.13, 0.13), rot(0, -math.degrees(a) + 90, 0)) for a in np.arange(int(18 * l)) * 2 * math.pi / int(18 * l)])
    feu = fondre(0.1, oeuf((0, 0.0, 0), (l * 0.9, 0.24, l * 0.9)), *[boule((l * 0.6 * math.cos(a), 0.14, l * 0.6 * math.sin(a)), 0.24) for a in np.arange(7) * 0.9])
    P = [P_("pierre", "d9cbb2", pierres, (-l - 0.3, -0.1, -l - 0.3), (l + 0.3, 0.3, l + 0.3), 0.05, 500), P_("uni", "5f9c3f", feu, (-l - 0.2, -0.2, -l - 0.2), (l + 0.2, 0.6, l + 0.2), 0.06, 500)]
    # en spirale, pour que les fleurs ne se marchent pas dessus ; une colorée, une blanche
    n = int(30 * l)
    ou = []
    for i in range(n):
        r, a = l * 0.80 * math.sqrt((i + 0.5) / n), i * 2.39996 + graine
        ou.append(((r * math.cos(a), 0.42 + g.uniform(-0.03, 0.06) - 0.20 * (r / l) ** 2, r * math.sin(a)), (0.75 * r / l * math.cos(a), 1, 0.75 * r / l * math.sin(a)), g.uniform(0.11, 0.15)))
    for cc, L, coeur in ((c, ou[::2], "ffe08a" if c != "f2b63c" else "fff6dc"), ("fdf5e4", ou[1::2], "ffcf4a")):
        f, k = B.fleurir(L, g)
        P += [B.Piece("uni", cc, *f), B.Piece("uni", coeur, *k)]
    f = B.lentilles([(V(r * math.cos(a), 0.36 - 0.20 * (r / l) ** 2, r * math.sin(a)), V(math.cos(a), 1.2, math.sin(a)), V(math.cos(a), 0.6, math.sin(a)), B.FEUILLE * (1, g.uniform(0.10, 0.14)), 0.025) for a, r in zip(g.uniform(0, 6.28, int(26 * l)), l * np.sqrt(g.uniform(0.05, 0.80, int(26 * l))))])
    P.append(B.Piece("uni", "7dbb4a", *f))
    return P, []


def guirlande(a, b, creux=1.1, n=None):
    a, b = V(*a), V(*b)
    L = np.linalg.norm(b - a)
    n = n or int(L / 0.75)
    f = lambda t: a + (b - a) * t - V(0, creux * 4 * t * (1 - t), 0)
    P = [P_("uni", "6b5a4a", chemin([f(t) for t in np.linspace(0, 1, 13)], [0.02] * 13), np.minimum(a, b) - V(0.2, creux + 0.2, 0.2), np.maximum(a, b) + 0.2, 0.10, 400)] if False else []
    d = (b - a) / L
    cs = ("f4c12c", "f08a3c", "e23a2a", "8a5ac8", "2f7fd0", "5aa83c")
    pts, cor = [[] for _ in cs], []
    for i in range(24):                                      # la corde : un ruban fin en croix
        p, q = f(i / 24), f((i + 1) / 24)
        cor += [(p, q, V(0, 0.018, 0)), (p, q, np.cross(d, V(0, 1, 0)) * 0.018)]
    vs, ts = [], []
    for (p, q, w) in cor:
        k = len(vs)
        vs += [p - w, p + w, q + w, q - w]
        ts += [[k, k + 1, k + 2], [k, k + 2, k + 3]]
    P.append(Piece("uni", "6b5a4a", np.array(vs), np.tile(V(0, 1, 0), (len(vs), 1)), np.array(ts)))
    for i in range(n):
        t0, t1 = (i + 0.18) / n, (i + 0.82) / n
        pts[i % 6].append((f(t0), f(t1), (f(t0) + f(t1)) / 2 - V(0, 0.46, 0)))
    nn = np.cross(d, V(0, 1, 0))
    for c, l in zip(cs, pts):
        if l:
            P.append(Piece("uni", c, np.array(l).reshape(-1, 3), np.tile(nn, (len(l) * 3, 1)), np.arange(len(l) * 3).reshape(-1, 3)))
    return P, []


# ------------------------------------------------------------------------------------------------ tout poser
# ------------------------------------------------------------------------------------------------ les chantiers (scripts/chantiers.gd) : ce que les perles réparent
# (x, z, angle, rayon dégagé), puis le panneau (x, z, angle)
OUVRAGES = dict(balancoire=((-17.0, 48.5, 213.1), 5.6, (-10.6, 45.2, 60)), manege=((21.0, 45.0, 0), 6.6, (15.4, 42.2, 230)), kiosque=((-6.6, 46.2, 118), 4.2, (-3.0, 42.4, 80)),
                tonnelle=((-18.9, 35.4, 226.8), 2.6, (-15.6, 33.4, 60)), robinets=((0.0, 0.0, 0), 0, (6.0, -6.4, 137)), maison=((-36.62, -5.12, 82), 0, (-34.9, -2.9, 75)))
L_BAL = 7.4                                                # la hauteur de l'axe de la balançoire


def portique():
    """La grande balançoire : deux A de troncs, une poutre, des fanions. La planche et ses cordes bougent (Chantiers.Balancoire)."""
    pieds = unir(*[boudin((s * 2.75, -0.5, q * 2.4), (s * 2.42, L_BAL + 0.25, -q * 0.10), 0.17, 0.13) for s in (-1, 1) for q in (-1, 1)], *[boudin((s * 2.66, 2.3, -1.6), (s * 2.66, 2.3, 1.6), 0.09) for s in (-1, 1)])
    poutre = boudin((-3.1, L_BAL, 0), (3.1, L_BAL, 0), 0.17)
    liens = unir(*[anneau((s * 2.44, L_BAL - 0.02, 0), 0.20, 0.07, rot(0, 0, 90)) for s in (-1, 1)], *[anneau((s * 2.24, L_BAL - 0.02, 0), 0.20, 0.06, rot(0, 0, 90)) for s in (-1, 1)])
    P = [P_("bois", "a8683c", pieds, (-3.2, -0.6, -2.8), (3.2, L_BAL + 0.6, 2.8), 0.08, 1300), P_("bois", "8a5233", poutre, (-3.4, L_BAL - 0.3, -0.3), (3.4, L_BAL + 0.3, 0.3), 0.07, 420),
         P_("uni", "e9d6ae", liens, (-2.8, L_BAL - 0.4, -0.4), (2.8, L_BAL + 0.4, 0.4), 0.045, 700), P_("uni", "e2564a", unir(*[boule((s * 3.16, L_BAL, 0), 0.27) for s in (-1, 1)]), (-3.6, L_BAL - 0.4, -0.4), (3.6, L_BAL + 0.4, 0.4), 0.06, 360)]
    for i in range(9):                                       # les fanions, sous la poutre
        x = -2.0 + 0.5 * i
        y = L_BAL - 0.20 - 0.20 * (1 - (x / 2.1) ** 2)
        P.append(P_("uni", ("f2b63c", "4f86c8", "e2564a", "6cb04a")[i % 4], lambda p, x=x, y=y: np.maximum(np.maximum(np.abs(p[:, 0] - x) - 0.21 * np.clip((p[:, 1] - y + 0.46) / 0.46, 0, 1), np.abs(p[:, 1] - y + 0.23) - 0.23), np.abs(p[:, 2] - 0.20) - 0.018), (x - 0.3, y - 0.6, 0.1), (x + 0.3, y + 0.1, 0.3), 0.045, 70))
    P.append(P_("uni", "efe0c0", chemin([(x, L_BAL - 0.20 - 0.20 * (1 - (x / 2.1) ** 2), 0.20) for x in np.linspace(-2.25, 2.25, 9)], [0.022] * 9), (-2.4, L_BAL - 0.6, 0.1), (2.4, L_BAL, 0.3), 0.04, 200))
    return P, [maille(unir(pieds, poutre), (-3.2, -0.6, -2.8), (3.2, L_BAL + 0.6, 2.8), 0.16, 420)]


def kiosque():
    """Le kiosque à musique : une estrade ronde, huit fins poteaux, un toit à rayures en forme de goutte."""
    R = 2.95
    a8 = [math.radians(22.5 + 45 * i) for i in range(8)]
    estrade = tour([(-0.6, R + 0.25), (0.05, R + 0.22), (0.12, R + 0.12), (0.55, R + 0.10), (0.62, R + 0.24), (0.74, R + 0.24), (0.76, R + 0.18)])
    marches = unir(*[boite((0, 0.13 * (3 - k), R + 0.28 + 0.34 * k), (1.05 + 0.06 * k, 0.13 * (3 - k) + 0.2, 0.26), 0.05) for k in range(3)])
    P = [P_("pierre", "e6d3b4", unir(estrade, marches), (-R - 0.5, -0.7, -R - 0.5), (R + 0.5, 0.95, R + 1.5), 0.11, 2200),
         disque("bois", "cf9355", R + 0.05, 0.775)]
    poteaux = unir(*[boudin((R * math.sin(a), 0.6, R * math.cos(a)), (R * math.sin(a), 3.75, R * math.cos(a)), 0.085) for a in a8], *[boule((R * math.sin(a), 1.62, R * math.cos(a)), 0.13) for a in a8])
    P.append(P_("uni", "f7ecd6", poteaux, (-R - 0.3, 0.5, -R - 0.3), (R + 0.3, 4.0, R + 0.3), 0.06, 1500))
    ouvert = lambda p: np.where(p[:, 2] > 0, 1.12 - np.abs(p[:, 0]), -1.0)                          # devant, on entre
    ang = lambda p: np.arctan2(p[:, 0], p[:, 2])
    q = lambda p: np.hypot(p[:, 0], p[:, 2])
    rampe = lambda p: np.maximum(np.minimum(np.hypot(q(p) - R, p[:, 1] - 1.52) - 0.065, np.maximum(np.hypot(q(p) - R, 0.5 * np.sin(ang(p) * 20.0) * R / 10.0) - 0.035, np.abs(p[:, 1] - 1.14) - 0.38)), ouvert(p))
    P.append(P_("uni", "7a62c9", rampe, (-R - 0.2, 0.7, -R - 0.2), (R + 0.2, 1.7, R + 0.2), 0.05, 2200))
    feston = lambda p: np.maximum(np.abs(q(p) - R - 0.10) - 0.045, np.maximum(p[:, 1] - 3.86, 3.38 + 0.17 * np.abs(np.sin(ang(p) * 8)) - p[:, 1]))
    P.append(P_("uni", "f7ecd6", feston, (-R - 0.3, 3.2, -R - 0.3), (R + 0.3, 4.0, R + 0.3), 0.06, 1700))
    toit = tour([(3.74, R + 0.50), (3.84, R + 0.56), (3.94, R + 0.46), (4.35, 2.45), (4.85, 1.45), (5.45, 0.72), (6.1, 0.30), (6.6, 0.12)])
    for i in range(8):                                       # les rayures
        P.append(P_("uni", ("7a62c9", "f7ecd6")[i % 2], lambda p, i=i: np.maximum(toit(p), (np.abs(np.mod(ang(p) - math.radians(45 * i) + math.pi, 2 * math.pi) - math.pi) - math.radians(22.5)) * np.maximum(q(p), 0.05)), (-R - 0.8, 3.6, -R - 0.8), (R + 0.8, 6.8, R + 0.8), 0.10, 420))
    note = unir(oeuf((-0.13, 6.86, 0), (0.17, 0.13, 0.10), rot(0, 0, 20)), boudin((0.02, 6.88, 0), (0.02, 7.55, 0), 0.035), boudin((0.02, 7.53, 0), (0.24, 7.30, 0), 0.05, 0.03))
    P.append(P_("uni", "e6b23c", note, (-0.5, 6.5, -0.2), (0.5, 7.8, 0.2), 0.035, 420))
    return P, [maille(unir(estrade, marches), (-R - 0.5, -0.7, -R - 0.5), (R + 0.5, 0.95, R + 1.5), 0.14, 700), maille(poteaux, (-R - 0.3, 0.5, -R - 0.3), (R + 0.3, 4.0, R + 0.3), 0.14, 420),
               maille(lambda p: np.maximum(np.maximum(np.abs(q(p) - R) - 0.10, np.abs(p[:, 1] - 1.12) - 0.44), ouvert(p)), (-R - 0.2, 0.6, -R - 0.2), (R + 0.2, 1.7, R + 0.2), 0.12, 500), maille(toit, (-R - 0.8, 3.6, -R - 0.8), (R + 0.8, 6.8, R + 0.8), 0.18, 500)]


def tonnelle():
    """Un banc sous les feuilles, au bord de l'eau. Le devant (+z) regarde le lac."""
    g = np.random.default_rng(21)
    bois = unir(*[boudin((x, -0.4, z), (x * 0.98, 2.55, z), 0.085) for x in (-1.45, 1.45) for z in (-0.85, 0.75)], *[boudin((-1.85, 2.60, z), (1.85, 2.60, z), 0.075) for z in (-0.85, 0.75)],
                *[boudin((x, 2.72, -1.25), (x, 2.72, 1.15), 0.05) for x in np.linspace(-1.5, 1.5, 6)], *[boudin((s * 1.43, 1.95, -0.85), (s * 0.95, 2.55, -0.85), 0.05) for s in (-1, 1)], *[boudin((s * 1.43, 1.95, 0.75), (s * 0.95, 2.55, 0.75), 0.05) for s in (-1, 1)])
    treillis = unir(*[boudin((x, 0.0, -0.90), (x + 0.75, 2.5, -0.90), 0.026) for x in np.linspace(-1.35, 0.6, 5)], *[boudin((x + 0.75, 0.0, -0.93), (x, 2.5, -0.93), 0.026) for x in np.linspace(-1.35, 0.6, 5)])
    P = [P_("bois", "b9773f", bois, (-2.1, -0.5, -1.5), (2.1, 3.0, 1.4), 0.055, 1600), P_("uni", "f3e6cf", treillis, (-1.6, -0.1, -1.0), (1.6, 2.6, -0.8), 0.045, 900)]
    A = [(g.uniform(-1.75, 1.75), 2.82 + g.uniform(-0.05, 0.12), g.uniform(-1.2, 1.1)) for _ in range(34)] + [(s * 1.5 + g.normal(0, 0.08), y, -0.88 + g.normal(0, 0.08)) for s in (-1, 1) for y in np.linspace(0.4, 2.6, 8)] + [(g.uniform(-1.5, 1.5), 2.52, 0.86) for _ in range(7)]
    v, n, t = B.fin(fondre(0.10, *[oeuf(c, (g.uniform(0.24, 0.38), g.uniform(0.15, 0.24), g.uniform(0.24, 0.36))) for c in A]), (-2.4, 0.0, -1.8), (2.4, 3.4, 1.6), 0.08, 2600)
    P.append(B.Piece("uni", "5c9e3e", v, n, t))
    grappes = [(g.uniform(-1.5, 1.5), g.uniform(-1.0, 1.0)) for _ in range(9)]
    P.append(P_("uni", "9a70d0", unir(*[fondre(0.05, *[oeuf((x + g.normal(0, 0.03), 2.52 - 0.13 * k, z + g.normal(0, 0.03)), (0.135 - 0.028 * k,) * 3) for k in range(4)]) for (x, z) in grappes]), (-1.8, 1.9, -1.3), (1.8, 2.8, 1.3), 0.05, 1300))
    k, s = banc()
    P += [q.place((0, 0, -0.30), ry(0)) for q in k]
    S = [(v + V(0, 0, -0.30), n, t) for (v, n, t) in s]
    return P, S + [maille(unir(*[boudin((x, -0.4, z), (x * 0.98, 2.55, z), 0.10) for x in (-1.45, 1.45) for z in (-0.85, 0.75)]), (-1.7, -0.5, -1.1), (1.7, 2.7, 1.0), 0.10, 200),
                   maille(boite((0, 2.80, -0.05), (1.85, 0.17, 1.20), 0.08), (-2.1, 2.5, -1.5), (2.1, 3.1, 1.4), 0.12, 160), maille(boite((0, 1.25, -0.92), (1.40, 1.3, 0.06), 0.03), (-1.6, -0.2, -1.1), (1.6, 2.7, -0.7), 0.08, 90)]


def fabrique(args):
    nom, k = args
    f = {"maison": B.maison, "clocher": clocher, "galerie": galerie, "moulin": moulin, "theatre": theatre, "fontaine": fontaine, "etal": etal, "arcade": arcade, "echafaudage": echafaudage,
         "ponton": ponton, "banc": banc, "tonneau": tonneau, "massif": massif, "guirlande": guirlande, "porte_nord": porte_nord, "vantail": vantail, "puits": puits, "portique": portique, "kiosque": kiosque, "tonnelle": tonnelle,
         "pan": M.pan, "tourelle": M.tourelle, "terrasse": M.terrasse, "barque": M.barque_retournee, "parasol": M.parasol, "chateau_sable": M.chateau_sable, "jetee": port.jetee, "petit_phare": port.phare,
         "pont_travee": pont.travee, "pont_tour": pont.tour_du_milieu, "pont_vantail": pont.vantail, "recif": recifs.pierre}[nom]
    return f(**k)


class Niveau:
    def __init__(self):
        self.octets, self.batis, self.objets = [], [], []
        self.n = 0

    def ajoute(self, a, typ):
        o = np.ascontiguousarray(a, dtype=typ).tobytes()
        o += b"\0" * (-len(o) % 4)
        d = self.n
        self.octets.append(o)
        self.n += len(o)
        return d

    def surface(self, tex, v, n, uv, col, t, detail=False):
        return dict(tex=tex, v=self.ajoute(v, "<f4"), n=self.ajoute(n, "<f4"), uv=self.ajoute(uv, "<f4"), col=self.ajoute(np.asarray(col) / 255.0, "<f4"), i=self.ajoute(t, "<i4"), ns=len(v), nt=len(t), detail=bool(detail))

    def bati(self, nom, P, S, p, a, **plus):
        R = ry(a)
        P = [k.place(p, R) for k in P]
        gr = {}
        for k in P:
            petit = np.ptp(k.v, axis=0).max() < 2.6 and k.tex != "crepi"
            gr.setdefault((k.tex, petit), []).append(k)
        surf = []
        for (tex, petit), L in gr.items():
            dec = np.cumsum([0] + [len(k.v) for k in L])
            col = np.concatenate([np.tile([int(k.couleur[i:i + 2], 16) for i in (0, 2, 4)] + [255 if k.mur else 0], (len(k.v), 1)) for k in L])
            surf.append(self.surface(tex, np.concatenate([k.v for k in L]), np.concatenate([k.n for k in L]), np.concatenate([k.uv for k in L]), col, np.concatenate([k.t + dec[i] for i, k in enumerate(L)]), petit))
        s = [(v @ R.T + V(*p))[t].reshape(-1, 3) for (v, n, t) in S]
        d = dict(nom=nom, pos=[round(float(x), 3) for x in p], surfaces=surf, **plus)
        if nom in SIEGES:
            d["siege"] = [round(float(a) % 360, 1), *SIEGES[nom]]                    # on s'y assoit : l'angle, la hauteur, la demi-largeur (0 : on s'y tourne comme on veut)
        if s:
            s = np.concatenate(s)
            d["collision"] = dict(debut=self.ajoute(s, "<f4"), sommets=len(s))
        self.batis.append(d)


_ondes = {}


def bruit2(x, z, e, g):
    if g not in _ondes:                                     # (trois tirages par onde, toujours les mêmes pour une même graine)
        r = np.random.default_rng(g)
        _ondes[g] = [(r.uniform(0, 6.28), r.uniform(0.7, 1.4), r.uniform(0, 6.28)) for _ in range(5)]
    s = 0
    for (a, l, d) in _ondes[g]:
        s = s + np.sin((x * math.cos(a) + z * math.sin(a)) * 6.28 / (e * l) + d)
    return s / 5


def masques(x, z):
    """Où sont les rues (pavées, en terre), le sable, l'herbe : distances signées, négatives dedans."""
    n = 0.30 * bruit2(x, z, 2.6, 1) + 0.18 * bruit2(x, z, 1.0, 2)
    r = np.hypot(x, z)
    pave = r - 13.2
    terre = np.full(np.shape(x), 99.0)
    for (pts, w, k) in RUES:
        d = dist_rue(x, z, pts) - w
        if k:
            pave = np.minimum(pave, d)
        else:
            terre = np.minimum(terre, d)
    pave = np.minimum(pave, np.hypot(x - CLOCHER[0], z - CLOCHER[1]) - 6.2)
    pave = np.minimum(pave, np.maximum(np.abs(x) - 6.5, np.abs(z + 22.0) - 5.0))
    pave = np.minimum(pave, np.hypot(x - 29, z - 3) - 7.0)
    pave = np.minimum(pave, np.hypot(x - COMBE[0], z - COMBE[1]) - 3.9)
    c, nord = dehors(x, z)
    sable = np.minimum(rive(x, z) - 1.5, np.where(nord > 0.5, 99.0, 2.6 - bord(x, z) + 1.2 * n))
    return pave + n * 0.7, terre + n, sable + n


def sol(taille=4096, nom="bourg", D=D, masques=masques, pente=lambda x, z: 0 * x, centre=12.9, puits=True, fin=None):
    """La peinture du sol, vue du ciel."""
    from PIL import Image
    ax = (np.arange(taille) + 0.5) / taille * 2 * D - D
    X, Z = np.meshgrid(ax, ax)
    x, z = X.ravel(), Z.ravel()
    rng = np.random.default_rng(5)
    hexa = lambda c: np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
    # l'herbe : trois verts en grandes taches, et des coups de pinceau
    b1 = gaussian_filter(rng.normal(size=(taille, taille)), 26)
    b1 /= b1.std()
    b2 = gaussian_filter(rng.normal(size=(taille, taille)), (2.0, 9.0)) + gaussian_filter(rng.normal(size=(taille, taille)), (9.0, 2.0))
    b2 /= b2.std()
    t = np.clip(0.5 + 0.28 * b1 + 0.13 * b2, 0, 1).ravel()[:, None]
    C = hexa("5c9a35") * (1 - t) + hexa("93c552") * t
    trait = np.zeros(len(x))
    pave, terre, sable = masques(x, z)
    pente = pente(x, z)[:, None] * 0.35
    C = C * (1 - pente) + hexa("7aa646") * pente
    # le sable et la terre
    def couche(C, d, coul, trait, bordure):
        m = lisse(0.05, -0.10, d)[:, None]
        s = (coul * (1 + 0.05 * b2.ravel() + 0.04 * b1.ravel())[:, None])
        omb = (lisse(-0.45, 0.0, d) * bordure)[:, None]
        s = s * (1 - 0.16 * omb)
        return C * (1 - m) + s * m, np.maximum(trait, 0.8 * lisse(0.07, 0.02, np.abs(d)))
    C, trait = couche(C, terre, hexa("dcb27c"), trait, 1.0)
    C, trait = couche(C, sable, hexa("f0d8a4"), trait, 0.5)
    # les pavés : ronds et irréguliers ; sur la place, ils tournent autour de la fontaine
    dans = np.where(pave < 0.3)[0]
    P = []
    for i in range(int(2 * D / 0.62)):
        for j in range(int(2 * D / 0.62)):
            P.append((-D + (i + 0.5 * (j % 2)) * 0.62 + rng.uniform(-0.13, 0.13), -D + j * 0.62 + rng.uniform(-0.13, 0.13)))
    P = np.array(P)
    P = P[np.hypot(P[:, 0], P[:, 1]) > centre]
    cer = []
    for k in range(4 if puits else 1, int(centre / 0.6 + 0.5)):
        r = 0.6 * k
        nb = int(2 * math.pi * r / 0.72)
        cer += [(r * math.cos(a), r * math.sin(a)) for a in (np.arange(nb) + 0.5 * (k % 2) + rng.uniform(-0.12, 0.12, nb)) * 2 * math.pi / nb]
    P = np.concatenate([P, cer])
    q = np.column_stack([x[dans], z[dans]])
    d, i = cKDTree(P).query(q, k=2)
    joint = d[:, 1] - d[:, 0]
    teintes = np.array([hexa(c) for c in ("e8d8ba", "dcc8a6", "efe2c8", "d9c0a0", "e3d2c0")])
    ci = teintes[rng.integers(0, 5, len(P))] * rng.uniform(0.93, 1.05, (len(P), 1))
    # les six puits de couleur, en mosaïque, dans l'ordre de la roue
    for k, c in enumerate(("f2c43c", "f0923c", "e2584a", "9468c8", "4a90d0", "6cb04a") if puits else ()):
        a = math.radians(90 - 60 * k)
        cx, cz = 8.6 * math.cos(a), 8.6 * math.sin(a)
        m = np.hypot(P[:, 0] - cx, P[:, 1] - cz) < 1.95
        ci[m] = hexa(c) * rng.uniform(0.86, 1.08, (m.sum(), 1))
        m2 = (np.hypot(P[:, 0] - cx, P[:, 1] - cz) >= 1.95) & (np.hypot(P[:, 0] - cx, P[:, 1] - cz) < 2.5)
        ci[m2] = hexa("a08c78")
    m = np.abs(np.hypot(P[:, 0], P[:, 1]) - (centre - 0.7)) < 0.35
    ci[m] = hexa("b79c80")
    pc = ci[i[:, 0]] * (0.90 + 0.12 * lisse(0.04, 0.32, joint))[:, None]
    jt = lisse(0.035, 0.10, joint)[:, None]
    pc = hexa("a88f72") * (1 - jt) + pc * jt
    mm = lisse(0.05, -0.08, pave[dans])[:, None]
    C[dans] = C[dans] * (1 - mm) + pc * mm
    trait[dans] = trait[dans] * (1 - mm[:, 0]) + mm[:, 0] * lisse(0.11, 0.03, joint) * 0.8
    trait = np.maximum(trait, 0.9 * lisse(0.09, 0.02, np.abs(pave)))
    if fin:
        C = fin(C, x, z)
    im = np.concatenate([np.clip(C, 0, 1), np.clip(1 - trait, 0, 1)[:, None]], 1).reshape(taille, taille, 4)
    Image.fromarray((im * 255).astype(np.uint8), "RGBA").save(os.path.join(TEXTURES, "b_sol_%s.webp" % nom), quality=90, method=4, exact=True)
    print("sol peint")


def mouille(C, x, z):
    """Le sable, plus foncé au ras de l'eau, puis de plus en plus bleu au fond."""
    h = hauteur(x, z)
    c, nord = dehors(x, z)
    m = (lisse(-0.42, -0.62, h) * (rive(x, z) > 6))[:, None]
    C = C * (1 - m * np.array([0.20, 0.23, 0.24]))
    f = (lisse(-1.0, -6.0, h) * (rive(x, z) > 6))[:, None]
    return C * (1 - 0.55 * f) + np.array([0.42, 0.66, 0.66]) * 0.55 * f


def terrain(N):
    pas = 1.0
    n = int(2 * D / pas) + 1
    ax = np.linspace(-D, D, n)
    X, Z = np.meshgrid(ax, ax)
    Y = hauteur(X, Z)
    e = 0.05
    nx = -(hauteur(X + e, Z) - hauteur(X - e, Z)) / (2 * e)
    nz = -(hauteur(X, Z + e) - hauteur(X, Z - e)) / (2 * e)
    Nn = np.stack([nx, np.ones_like(nx), nz], -1)
    Nn /= np.linalg.norm(Nn, axis=-1, keepdims=True)
    v = np.stack([X, Y, Z], -1)
    uv = np.stack([(X + D) / (2 * D), (Z + D) / (2 * D)], -1)
    surf, coll = [], []
    m = 38
    ip, jp = [int(round((c + D) / pas)) for c in PUITS]              # autour du puits, le sol s'ouvre : seize mailles en moins, et un anneau à la place
    for j0 in range(0, n - 1, m):
        for i0 in range(0, n - 1, m):
            sj, si = slice(j0, min(j0 + m, n - 1) + 1), slice(i0, min(i0 + m, n - 1) + 1)
            vv = v[sj, si]
            h, l = vv.shape[:2]
            k = np.arange(h * l).reshape(h, l)
            a, b, c, d = k[:-1, :-1].ravel(), k[:-1, 1:].ravel(), k[1:, 1:].ravel(), k[1:, :-1].ravel()
            t = np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, d], 1)])
            ci, cj = i0 + a % l, j0 + a // l
            ote = (ci >= ip - 2) & (ci < ip + 2) & (cj >= jp - 2) & (cj < jp + 2)
            t = t[~np.concatenate([ote, ote])]
            w = vv.reshape(-1, 3)
            surf.append(N.surface("sol_bourg", w, Nn[sj, si].reshape(-1, 3), uv[sj, si].reshape(-1, 2), np.tile([255, 255, 255, 0], (len(w), 1)), t))
            coll.append(w[t].reshape(-1, 3))
    bord_ = [(i, -2) for i in range(-2, 2)] + [(2, j) for j in range(-2, 2)] + [(i, 2) for i in range(2, -2, -1)] + [(-2, j) for j in range(2, -2, -1)]
    A = np.array([[PUITS[0] + i, 0, PUITS[1] + j] for (i, j) in bord_], float)
    B_ = np.array([[PUITS[0] + 1.8 * i / math.hypot(i, j), 0, PUITS[1] + 1.8 * j / math.hypot(i, j)] for (i, j) in bord_])
    w = np.concatenate([A, B_])
    w[:, 1] = hauteur(w[:, 0], w[:, 2])
    k = np.arange(16)
    t = np.concatenate([np.stack([k, (k + 1) % 16, 16 + (k + 1) % 16], 1), np.stack([k, 16 + (k + 1) % 16, 16 + k], 1)])
    surf.append(N.surface("sol_bourg", w, np.tile([0.0, 1.0, 0.0], (32, 1)), np.stack([(w[:, 0] + D) / (2 * D), (w[:, 2] + D) / (2 * D)], -1), np.tile([255, 255, 255, 0], (32, 1)), t))
    coll.append(w[t].reshape(-1, 3))
    return surf, np.concatenate(coll)


def herbes(N, sans, hauteur=hauteur, masques=masques, dans=lambda x, z: np.where(dehors(x, z)[1] > 0.5, dehors(x, z)[0] < -1.9, bord(x, z) < 2.6), R=66, nb=21000):
    rng = np.random.default_rng(11)
    lin = lambda c: ((np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)]) / 255 + 0.055) / 1.055) ** 2.4
    fleurs = [lin(c) for c in ("fff6e0", "f7c52e", "f0705a", "8f7be0", "5fa8e8")]
    verts = [lin(c) for c in ("7fb53a", "94c545", "6aa53c", "a6c94e")]
    x, z = rng.uniform(-R, R, nb), rng.uniform(-R, R, nb)
    pave, terre, sable = masques(x, z)
    ok = (pave > 0.35) & (terre > 0.35) & (sable > 0.4) & dans(x, z)
    for (cx, cz, r) in sans:
        ok &= np.hypot(x - cx, z - cz) > r
    x, z = x[ok], z[ok]
    y = hauteur(x, z)
    e = 0.1
    nn = np.stack([-(hauteur(x + e, z) - y) / e, np.ones(len(x)), -(hauteur(x, z + e) - y) / e], 1)
    nn /= np.linalg.norm(nn, axis=1, keepdims=True)
    doux = nn[:, 1] > 0.80                                  # (rien ne pousse sur une paroi)
    x, y, z, nn = x[doux], y[doux], z[doux], nn[doux]
    carres = {}
    for k in range(len(x)):
        t = math.sin(x[k] / 3.1 + 1.3 * math.sin(z[k] / 2.7)) * math.sin(z[k] / 3.5 + 0.7)
        fl = rng.random() < (0.34 if t > 0.5 else 0.02)
        s = rng.uniform(0.7, 1.25)
        a = rng.uniform(0, 6.28)
        u = V(math.cos(a), 0, math.sin(a))
        u = u - nn[k] * (u @ nn[k])
        u /= np.linalg.norm(u)
        w = np.cross(u, nn[k])
        c = (fleurs[int(abs(math.sin(x[k] / 9) * 2.5 + math.cos(z[k] / 8) * 2.5)) % 5] if fl else verts[rng.integers(0, 4)]) * rng.uniform(0.85, 1.12)
        m = np.column_stack([u * s, nn[k] * s, w * s, (x[k], y[k], z[k])])
        carres.setdefault((bool(fl), int(x[k] // 24), int(z[k] // 24)), []).append(np.concatenate([m.ravel(), np.clip(c, 0, 1), [1.0]]))
    return [dict(fleur=f, n=len(l), debut=N.ajoute(np.array(l), "<f4")) for (f, _, _), l in sorted(carres.items())]


def rue(x, z):
    """À combien on est du bord du chemin le plus proche (négatif : on marche dessus)."""
    return min([float(dist_rue(np.float64(x), np.float64(z), p)) - w for (p, w, _) in RUES] + [math.hypot(x - COMBE[0], z - COMBE[1]) - 3.9])


def a_cote(x, z, r, sans=(), marge=0.3):
    """L'endroit le plus proche de (x, z) où une chose de rayon r ne dépasse pas sur le chemin, ni dans ce qui est déjà là."""
    libre = lambda a, b: rue(a, b) >= r + marge and all(math.hypot(a - c[0], b - c[1]) > c[2] + r * 0.8 for c in sans)
    if rue(x, z) >= r + marge:
        return x, z
    for q in np.arange(0.2, 9.0, 0.2):
        for a in np.arange(0, 360, 10):
            u, v = x + q * math.sin(math.radians(a)), z + q * math.cos(math.radians(a))
            if libre(u, v):
                return round(u, 2), round(v, 2)
    return x, z


def remparts(sans, nord, yn):
    """La muraille, en pans ; ses tours, ses bastions, ses escaliers."""
    out = []
    for cote, P in (("est", MUR_EST), ("ouest", MUR_OUEST)):
        L = M.Ligne(P)
        q = np.arange(0, L.l + 1.5)
        g = np.array([float(hauteur(*L.ou(min(s, L.l), -2.8))) for s in q])
        g = np.maximum(g, -0.2)
        h = np.maximum(g, 0.0) + 3.1
        k = np.hanning(17) / np.hanning(17).sum()
        h = np.convolve(np.pad(h, 8, mode="edge"), k, "valid")
        porte = L.l if cote == "est" else 0.0
        h = h + (yn + 3.35 - np.interp(porte, q, h)) * np.exp(-((q - porte) / 6.0) ** 2)      # (à la porte, tout est à la même hauteur)
        ang = lambda a: float(L.s[np.argmin(np.abs(np.degrees(np.arctan2(L.p[:, 0], L.p[:, 1])) % 360 - a))])
        if cote == "est":
            bastions = ((ang(147), 3.7), (ang(188), 3.7))
            marches = ((ang(172), ang(172) + 7.6), (ang(127), ang(127) + 7.6))
        else:
            bastions, marches = (), ((ang(239.5), ang(239.5) - 7.0),)
        marches = tuple((round(a, 2), round(b, 2)) for (a, b) in marches)
        k = dict(pts=tuple(tuple(np.round(p, 3)) for p in P), haut=tuple(np.round(h, 3)), pied=tuple(np.round(g, 3)), bastions=bastions, marches=marches)
        MURS[cote] = (L, k)
        for (a, b) in M.pans(L):
            out.append(("pan", k | dict(a=float(a), b=float(b)), 0, 0, 0, 0, {}))
        for s in np.arange(0, L.l, 1.2):
            sans.append((*L.ou(s, 0.0), 1.9))
        for (a, b) in marches:
            for s in np.linspace(a, b, 6):
                sans.append((*L.ou(s, -2.4), 1.2))
        bout = 0.0 if cote == "est" else L.l
        x, z = L.ou(bout)
        out.append(("tourelle", dict(h=5.6, fond=-8.0), x, z, 0, 0.0, {}))
        x, z = nord(14.6 if cote == "est" else -14.6, 0.0)
        out.append(("tourelle", dict(h=6.6, fond=-3.0), x, z, 0, yn, {}))
        sans.append((x, z, 2.9))
    return out


MURS = {}
A_PHARE, R_PHARE, Y_PHARE = 276, 66.4, 0.10                    # le petit phare, au bout de la jetée de l'ouest (outils/port.py)
au_phare = lambda x, z: tuple(np.array(pol(A_PHARE, R_PHARE + z)) + np.array(pol(A_PHARE + 90, x)))      # x : vers la droite quand on regarde la mer


def plage(sans):
    """La terrasse du sud, et ce qui traîne sur le sable."""
    out = [("terrasse", {}, *COMBE, 0, 0.0, {})]
    sans.append((*COMBE, 6.0))
    for (nom, k, a, b, tour_) in (("barque", {}, 292, 6.2, 75), ("barque", dict(c="c4553d"), 299, 5.6, 100), ("parasol", {}, 32, 5.2, 200), ("chateau_sable", {}, 24, 7.0, 210), ("parasol", dict(c1="3f86c8"), 74, 5.4, 260)):
        x, z = sur_plage(a, b)
        out.append((nom, k, x, z, tour_, None, {}))
        sans.append((x, z, 2.2))
    out += [("jetee", {}, *pol(A_PHARE, R_PHARE), A_PHARE, Y_PHARE, {}), ("petit_phare", {}, *pol(A_PHARE, R_PHARE), A_PHARE, Y_PHARE, {})]
    sans += [(-44.5, 7.9, 2.0), (-49.5, 6.4, 2.4), (*au_phare(0, -12), 3.0)]
    return out


def sur_plage(a, b):
    """Le point de la plage, à l'angle a, à b mètres de la lisière (l'eau est vers 9,5)."""
    x, z = pol(a, 1.0)
    r = next(r for r in np.arange(40, 75, 0.1) if bord(x * r, z * r) > b)
    return round(x * r, 2), round(z * r, 2)


def bourg(peindre):
    N = Niveau()
    plan = []                                                # (nom, clé de fabrique, x, z, angle, y, extras)
    sans = [(0, 0, 13.5)]
    ph = {}
    for i, (a, r, k) in enumerate(MAISONS):
        x, z = pol(a, r)
        k = dict(k)
        k["mur"] = CREPIS[k["mur"]]
        h = socle(x, z, max(k["a"], k["b"]) + 0.9)
        ph[i] = (x, h, z)
        plan.append(("maison", k | {"graine": i}, x, z, a + 180, h, dict(facade=i, teinte=k["mur"])))
        sans.append((x, z, max(k["a"], k["b"]) + 1.05))
    yc, yg = socle(*CLOCHER, 6.0), socle(*GALERIE, 11.5)
    yn = socle(*PORTE_N, 6.0, 0.7)
    socle(*COMBE, 5.0, -0.05)
    yt, ym = socle(*THEATRE, 6.2), socle(*MOULIN, 3.9, 0.0)
    # (l'angle amène la façade vers la place)
    at = math.degrees(math.atan2(-THEATRE[0], -THEATRE[1]))
    sur_theatre = lambda u, v: (THEATRE[0] + u * math.cos(math.radians(at)) + v * math.sin(math.radians(at)), THEATRE[1] - u * math.sin(math.radians(at)) + v * math.cos(math.radians(at)))
    plan += [("clocher", {}, *CLOCHER, 315, yc, {}), ("galerie", {}, *GALERIE, 0, yg, {}), ("theatre", {}, *THEATRE, at, yt, {}), ("echafaudage", {}, *sur_theatre(3.2, -4.75), at, yt, {}), ("moulin", {}, *MOULIN, 0, ym, {}), ("fontaine", {}, 0, 0, 0, 0, {}),
             ("porte_nord", {}, *PORTE_N, A_NORD, yn, {}), ("arcade", {}, 0.8, 50, 0, None, {}), ("ponton", {}, -19.4, 20.2, 292, 0.0, {})]
    s_, c_ = math.sin(math.radians(A_NORD)), math.cos(math.radians(A_NORD))
    nord = lambda u, v: (PORTE_N[0] + u * c_ + v * s_, PORTE_N[1] - u * s_ + v * c_)              # u : vers la droite, v : vers la ville
    for s in (-1, 1):
        plan.append(("vantail", dict(s=s), *nord(s * 2.6, -1.20), A_NORD, yn, dict(mobile=dict(type="battant", cle="porte_nord", angle=-s * 98.0, duree=3.2))))
        sans += [(*nord(s * 4.25, 0), 2.1), (*nord(s * 8.0, 0), 1.6), (*nord(s * 11.0, 0), 1.6)]
    for (x, z, a, c1, fr, g) in ((26.0, 7.2, 200, "e2564a", ("e8662f", "e23a2a", "7fb53a"), 1), (32.0, 7.6, 172, "3f86c8", ("f4c12c", "a060c0", "e8662f"), 2), (30.5, -1.6, 350, "4a9a6e", ("7fb53a", "f4c12c", "e23a2a"), 3)):
        plan.append(("etal", dict(c1=c1, fruits=fr, graine=g), x, z, a, socle(x, z, 2.0), {}))
        sans.append((x, z, 2.2))
    for (k, nom) in (("balancoire", "portique"), ("kiosque", "kiosque"), ("tonnelle", "tonnelle"), ("manege", None)):       # les chantiers : on les construit avec des perles
        (x, z, a), l, _ = OUVRAGES[k]
        y = socle(x, z, dict(balancoire=5.2, kiosque=4.4, tonnelle=2.4, manege=5.2)[k])
        if nom:
            plan.append((nom, {}, x, z, a, y, dict(si="chantier_" + k)))
        sans.append((x, z, dict(balancoire=1.6, kiosque=3.3, tonnelle=1.6, manege=4.3)[k]))
    yp = socle(*PUITS, 3.6)
    plan.append(("puits", {}, *PUITS, 20, yp, {}))
    sans.append((*PUITS, 2.7))
    sans.append((MOULIN[0] + 5.36 * math.sin(math.radians(245.4)), MOULIN[1] + 5.36 * math.cos(math.radians(245.4)), 2.5))       # (le monte-sacs)
    for (a, r) in ((26, 11.0), (104, 11.0), (157, 11.0), (217, 11.0), (282, 11.0)):              # (entre les rues, jamais dans leur axe, ni sur un puits de couleur)
        x, z = pol(a, r)
        plan.append(("banc", {}, x, z, a + 180, None, {}))
    x, z = pol(300, 15.5)
    for (x, z) in ((24.2, 9.6), (24.9, 10.3), (34.2, 9.0), (28.4, -2.8), (-36.0, 8.6), (-35.2, 8.9), (13.2, 14.6), (13.9, 13.9)):
        if math.hypot(x - 29, z - 3) > 8.0: x, z = a_cote(x, z, 0.45, sans)
        plan.append(("tonneau", {}, x, z, x * 40, None, {}))
    for i, (x, z, l) in enumerate(((-4.2, 15.0, 1.1), (4.2, 15.0, 1.1), (-7.4, -21.0, 1.3), (7.4, -21.0, 1.3), (3.8, 47.0, 1.0), (-2.6, 47.0, 1.0), (16.5, -13.5, 1.0), (24.0, -26.5, 1.1), (-24.5, -14.8, 1.1), (-16.5, 9.0, 1.0), (17.6, 5.6, 0.9), (17.0, -4.8, 0.9))):
        x, z = a_cote(x, z, l, sans, 0.2)
        plan.append(("massif", dict(c=("e8566c", "f4c12c", "9a70d0", "5a90e0")[i % 4], graine=i, l=l), x, z, i * 40, None, {}))
        sans.append((x, z, l + 0.2))
    for i, (dx, dz) in enumerate(((-4.9, -1.6), (5.2, -4.4))):           # au bout de la rue du sud
        plan.append(("massif", dict(c=("f4c12c", "e8566c")[i], graine=40 + i, l=1.0), COMBE[0] + dx, COMBE[1] + dz, 70 * i, None, {}))
        sans.append((COMBE[0] + dx, COMBE[1] + dz, 1.2))
    def haut_mur(i, dy):
        x, h, z = ph[i]
        d = math.hypot(x, z)
        return (x - x / d * 2.6, h + dy, z - z / d * 2.6)
    plan += [("recif", k, x, z, 0, recifs.MER, {}) for (k, x, z) in recifs.morceaux()]
    plan += remparts(sans, nord, yn) + plage(sans) + [(f, k, x, z, 0, y, plus) for (f, k, x, z, y, plus) in pont.morceaux()]
    for (p, q, c) in ((haut_mur(0, 3.0), haut_mur(6, 4.9), 1.0), (haut_mur(0, 3.0), haut_mur(1, 4.9), 0.9), (haut_mur(4, 4.9), haut_mur(5, 3.0), 0.9), (haut_mur(3, 2.9), haut_mur(4, 4.9), 0.8)):
        plan.append(("guirlande", dict(a=tuple(p), b=tuple(q), creux=c), 0, 0, 0, 0, {}))
    cles = {}
    for q in plan:
        cles.setdefault((q[0], repr(q[1])), (q[0], q[1]))
    with ProcessPoolExecutor(4) as ex:
        faits = dict(zip(cles, ex.map(fabrique, cles.values())))
    tri = 0
    for (nom, k, x, z, a, y, plus) in plan:
        y = float(hauteur(x, z)) if y is None else y
        P, S = faits[(nom, repr(k))]
        tri += sum(len(p.t) for p in P)
        N.bati(nom, P, S, (x, y, z), a, **plus)
    pont.pavage(N)
    surf, coll = terrain(N)
    N.batis.insert(0, dict(nom="terrain", pos=[0, 0, 0], surfaces=surf, collision=dict(debut=N.ajoute(coll, "<f4"), sommets=len(coll))))
    # ---------------------------------------------------------------------------------------- les objets
    H = lambda x, z: round(float(hauteur(x, z)), 3)
    O = N.objets
    def ob(genre, x, z, dy=0.0, y=None, **k):
        O.append(dict(genre=genre, pos=[round(x, 3), round((H(x, z) if y is None else y) + dy, 3), round(z, 3)], **k))
    g = np.random.default_rng(8)
    for i in range(46):                                      # les arbres : en lisière de la plage, au pied de la muraille, et quelques-uns en ville
        a = 360 * i / 46 + g.uniform(-3, 3)
        x, z = pol(a, 1)
        r = next(r for r in np.arange(40, 75, 0.5) if bord(x * r, z * r) > g.choice([-3.5, -1.0, 1.2]))
        if float(dehors(x * r, z * r)[1]) > 0.5 and float(dehors(x * r, z * r)[0]) > -3.4:
            r -= 3.4 + float(dehors(x * r, z * r)[0])
        if (abs(x * r) > 5 or z < 0) and dist_rue(x * r, z * r, RUES[-1][0]) > 6.5 and all(math.hypot(x * r - c[0], z * r - c[1]) > c[2] + 0.9 for c in sans):
            ob("arbre", x * r, z * r, taille=round(g.uniform(0.75, 1.25), 2))
            sans.append((x * r, z * r, 0.6))
    O[:] = [o for o in O if math.hypot(o["pos"][0] - COMBE[0], o["pos"][2] - COMBE[1]) > 7.6 and not any(math.hypot(o["pos"][0] - c[0], o["pos"][2] - c[1]) < r + 1.2 for (c, r, _) in OUVRAGES.values() if r)]      # (la combe et les chantiers restent dégagés)
    for (k, (c, r, p)) in OUVRAGES.items():                  # un panneau pour chaque chantier, et ce qu'on y construit
        if k != "robinets": p = (*a_cote(p[0], p[1], 0.6, sans), p[2])
        ob("chantier", p[0], p[1], quoi=k, angle=p[2])
        ob("ouvrage", c[0], c[1], quoi=k, angle=round(c[2], 1), r=r)
        sans.append((p[0], p[1], 0.8))
    for (x, z, t) in ((-13.0, 27.0, 0.9), (12.5, 31.0, 1.0), (15.2, -28.0, 1.0), (-14.5, -29.0, 1.0), (-15.6, -31.4, 0.9), (22.0, -38.0, 1.0), (36.5, 14.0, 0.95), (-43.5, 24.0, 1.1), (-25.5, 42.6, 1.0), (9.0, 45.0, 0.9), (7.2, 41.6, 0.9), (-43.6, -9.4, 1.0)):
        x, z = a_cote(x, z, 0.7, sans)
        ob("arbre", x, z, taille=t)
        sans.append((x, z, 0.6))
    for (x, z) in ((-4.0, 26.0), (4.2, 36.0), (-2.6, 38.6), (14.6, -10.2), (22.0, -18.6), (-6.2, -17.0), (6.2, -17.0), (-15.0, -7.0), (-21.0, 14.4), (18.0, 7.2), (35.0, 2.5), (-30.0, 6.0), (9.8, 9.8), (-9.8, -9.8)):
        if math.hypot(x, z) > 14: x, z = a_cote(x, z, 0.25, sans)
        ob("decor", x, z, nom="lanterne", taille=0.95, solide=0.2)
        sans.append((x, z, 0.4))
    for (x, z, t) in ((8.0, 25.6, 1.0), (19.0, 14.6, 0.9), (25.4, 12.8, 1.1), (-23.5, -7.2, 0.9), (-19.6, 6.4, 1.0), (-6.4, 31.6, 1.1), (36.8, -23.0, 1.0), (27.0, -36.0, 1.0), (-8.8, -39.0, 1.2), (9.2, -39.0, 1.1), (-40.5, 33.0, 1.1), (24.5, 24.0, 1.0), (41.0, 7.2, 1.0)):
        x, z = a_cote(x, z, 0.95 * t, sans)
        ob("decor", x, z, nom="buisson", taille=t)
        sans.append((x, z, 0.8 * t))
    for (x, z, t) in ((-41.0, 21.0, 1.0), (-35.5, 36.5, 1.3), (-18.4, 30.5, 1.0), (-27.0, 37.0, 0.8), (41.8, -10.5, 1.4)):
        ob("decor", x, z, nom="rocher", taille=t, solide=0.6)
    # les habitants
    face = lambda x, z, x2=0.0, z2=0.0: round(math.degrees(math.atan2(x2 - x, z2 - z)), 1)
    for (qui, x, z, a) in (("mimosa", 26.6, 5.2, None), ("safran", 2.6, -18.6, 0), ("indigo", -16.6, 21.2, 290), ("pistache", -23.2, -18.6, None), ("carmin", 25.6, -23.6, None), ("lilas", 5.2, 19.6, 200), ("miel", -5.6, 12.6, 150),
                        ("basile", 2.6, 33.0, 180), ("ambre", -8.4, -8.4, 225), ("azur", -15.0, 16.4, 290), ("olive", -3.4, -11.6, 0), ("cerise", 8.2, 4.4, None), ("prune", -7.6, 7.2, 135)):
        ob("pantin", x, z, angle=face(x, z) if a is None else a, qui=qui, **{"pistache": dict(sauf="pigment:vert"), "carmin": dict(sauf="bourg_sauve"), "indigo": dict(sauf="indigo_part")}.get(qui, {}))      # (réveillés, ils partent travailler)
        sans.append((x, z, 0.8))
    # ce qu'ils ont perdu (voir scripts/habitants.gd)
    ob("moineaux", 0.0, -13.6, nb=5)
    for i, (x, z) in enumerate(((16.0, 27.5), (-30.5, 1.5), (12.6, -16.8), (18.8, -31.0), (-28.6, -32.6), (22.0, 19.5))):
        x, z = a_cote(x, z, 0.75, sans)
        ob("semis", x, z, id=i, si="pigment:rouge")
        sans.append((x, z, 1.1))
    for i, (x, z, y) in enumerate(((-26.0, 22.2, 0.08), (6.5, -46.5, None), (37.2, -38.2, None), (-36.8, -28.0, None), (-41.5, 9.6, None))):
        ob("mecheteinte", x, z, y=y, id=i)
        sans.append((x, z, 0.5))
    for i, (x, z, y) in enumerate(((-34.0, 30.0, -3.2), (-36.0, 22.0, -2.3), (-25.0, 22.8, -3.2))):
        ob("trouvaille", x, z, y=y, quete="azur", id=i, si="pigment:bleu")
    for i, (x, z, dy) in enumerate(((9.6, 28.0, 1.2), (-27.5, -2.5, 1.2), (30.0, -14.0, 1.2), (-4.5, -45.0, 1.2), (-21.6, 20.9, 2.2))):
        ob("trouvaille", x, z, dy, quete="prune", id=i, si="pigment:violet")
    for i, (x, z, y) in enumerate(MOINEAUX(ph, yg)):
        ob("trouvaille", x, z, y=y, quete="olive", id=i, si="pigment:vert")
    ob("trouvaille", -30.0, -10.0, 1.1, quete="basile", id=0, si="pigment:jaune")
    ENF = [(CLOCHER[0] + 5.2, CLOCHER[1] - 3.0), (-20.4, 26.6), (3.0, -43.2), (33.6, 5.0), (-35.4, -18.6)]
    for i, (x, z) in enumerate(ENF):
        ob("enfant", x, z, id=i, sauf="enfant_%d" % i, si="pigment:jaune")
    ob("porte", GALERIE[0], GALERIE[1] + 8.04, y=yg + 0.52, angle=0, vers="galerie", cle="galerie", taille=1.0, texte="La Galerie. C'est fermé à clé, et le gardien ne bouge plus... Il nous faut de la lumière.")
    cx, cz = [math.sin(math.radians(315)) * q for q in (3.5,)][0], math.cos(math.radians(315)) * 3.5
    ob("porte", CLOCHER[0] + cx, CLOCHER[1] + cz, y=yc, angle=315, vers="clocher", taille=0.95)
    ob("point_jaune", CLOCHER[0], CLOCHER[1], y=yc + 22.6, r=6.0, devant=4.0, sauf="pigment:jaune")      # (la seule couleur du bourg : scripts/matin.gd)
    ob("guide", 0.6, 56, sauf="pigment:jaune")
    ob("premiere", -1.0, 42.4, sauf="pigment:jaune")      # la première tache, celle à qui l'on ne peut que sauter sur la tête ; elle y est encore quand on revient avec du jaune
    mx, mz = sur_theatre(-2.5, 0.0)
    ob("piece_lanterne", mx, mz, y=yt + 7.62, angle=round(at, 1), k="meche", si="pigment:jaune", sauf="piece_meche")      # la mèche sèche sur le faîte du théâtre
    x, z = au_phare(0, -1.10)                                # le petit phare : l'ardoise dans sa niche, la lampe en haut, les bateaux autour (scripts/port.gd)
    ob("ardoise", x, z, y=Y_PHARE, angle=A_PHARE + 180)
    x, z = au_phare(0, 0)
    ob("phare_lampe", x, z, y=Y_PHARE + port.HAUT + 0.90, angle=A_PHARE + 180)
    x, z = au_phare(0, 15)
    ob("flottille", x, z, y=pont.MER, angle=A_PHARE)
    tx, tz = math.sin(math.radians(at)) * 3.34, math.cos(math.radians(at)) * 3.34
    ob("porte", THEATRE[0] + tx, THEATRE[1] + tz, y=yt, angle=round(at, 1), taille=0.95, vers="maison_theatre", cle="pigment:violet", texte="Le théâtre. « Relâche jusqu'au retour des ombres. » Bon.")
    ob("porte", MOULIN[0], MOULIN[1] - 3.46, y=ym, angle=180, nu=True, vers="maison_moulin", cle="pigment:bleu", texte="Une voix, tout au fond : « La roue attend l'eau, la meule attend la roue, et moi j'attends la meule. Revenez avec de l'eau ! »", gris=GRIS)
    # le chapitre 3 : la fête se prépare, les murs de papier, la montgolfière
    for (a0, a1) in ((38, 118), (156, 207), (232, 300)):      # (les poteaux entre les rues ; une rue passe sous chaque guirlande, bien au-dessus des têtes)
        (ax, az), (bx, bz) = pol(a0, 13.6), pol(a1, 13.6)
        ob("guirlande", ax, az, vers=[round(bx - ax, 2), round(H(bx, bz) - H(ax, az), 2), round(bz - az, 2)], h=5.2, si="pigment:rouge&pigment:vert")
    for i, (x, z, a, l) in enumerate(((-21.5, -4.9, 73, 6.6), (-12.8, 12.5, 128, 6.0), (-27.5, 8.8, 90, 5.0), (-21.2, -21.2, 315, 5.6), (-4.6, 40.4, 90, 4.6))):
        ob("papier", x, z, -0.2, id=i, l=l, h=4.6, angle=a, si="blanc_bourg")
    ob("ballon", *BALLON, vers="fete", cle="bourg_sauve", texte="La montgolfière de Carmin ! Mais avec tout ce Blanc, personne ne s'envole.", si="pigment:rouge&pigment:vert")
    ob("bourgeon", -7.6, -24.2, id=0, force=29.5)
    ob("roue", MOYEU[0], MOYEU[2], y=MOYEU[1], r=R_ROUE)
    ob("sortie", COMBE[0], COMBE[1] + 2.9, vers="jardin")
    cx_, cz_ = COMBE
    for s in (-1, 1): ob("decor", cx_ + s * 3.7, cz_ + 2.3, nom="lanterne", taille=0.95, solide=0.2)
    for (dx, dz, t_) in ((-7.6, -3.4, 1.0), (7.4, -3.2, 1.1)): ob("decor", cx_ + dx, cz_ + dz, nom="buisson", taille=t_)
    for i, (a, b, t_) in enumerate(((349, 9.4, 1.5), (344, 10.6, 1.0), (52, 9.6, 1.6), (58, 10.8, 1.1), (92, 8.8, 1.0), (108, 9.5, 1.7), (268, 9.6, 1.5), (318, 9.4, 1.2), (323, 10.8, 1.6), (12, 11.5, 1.2))):      # des rochers, au ras de l'eau
        ob("decor", *sur_plage(a, b), -0.25, nom="rocher", taille=t_, solide=0.6)
    # la porte du nord : fermée sur du papier, jusqu'à ce que le jaune et le bleu soient revenus
    ob("curieux", *nord(0, 1.6), portee=2.4, qui="plume", sauf="porte_nord", texte=["La porte du nord. Garance disait : « Derrière, il y a tout le reste. »", "Colle ton oreille... Rien. Pas de vent, pas d'herbe. Derrière, pour l'instant, c'est du papier."])
    ob("cadenas", *nord(0, -0.72), y=round(float(hauteur(*nord(0, -0.72))), 3), angle=A_NORD, si="cadenas", sauf="porte_nord")      # (au charbon : c'est Fusain)
    x, z = pont.ou(pont.TOUR)
    ob("passage", x, z, y=float(pont.tablier(pont.TOUR)), l=2.6, angle=0, vers="grandpays", dec=list(pont.DEC), bout=1, si="porte_nord")      # (la Tour du Pli, au milieu du pont : scripts/sas.gd)
    for (q, c, p, f) in pont.LUMIERES:
        ob("lumiere", x + q[0], z + q[2], y=float(pont.tablier(pont.TOUR)) + q[1], couleur=c, portee=p, force=f)
    for v in (3.4, 9.5):
        ob("decor", *nord(-3.3 if v < 5 else 3.0, v), nom="lanterne", taille=0.95, solide=0.2)
    # les gommes n'arrivent qu'avec le retour du Blanc : ce sont elles qui effacent le bourg. Une fois la fête sauvée, il n'en reste que deux, derrière
    ob("gomme", -26.0, -38.0, 3, si="blanc_bourg")      # (derrière le théâtre, loin de la place : Fusain y attend)
    ob("gomme", 35.5, 24.0, 3, si="blanc_bourg")
    for (x, z) in ((-14.0, 20.0), (20.0, -8.0), (2.0, 34.0)):
        ob("gomme", x, z, 3, si="blanc_bourg", sauf="bourg_sauve")
    for (x, z) in ((13.0, 30.5), (-27.0, -9.0), (10.5, -27.5), (-1.0, 42.4)):
        ob("tache", x, z, si="pigment:jaune")                # (avant, il n'y a que « premiere »)
    # au fond du vieux puits : un cadre, et une toile à qui il manque la moitié (scripts/objets_puits.gd)
    ob("dechiree", PUITS[0], PUITS[1] - 3.3, y=yp - 9.3, vers="puits", titre="Le Puits", l=2.9, h=2.2, centre=1.75, angle=0)
    ob("lumiere", PUITS[0] + 2.4, PUITS[1] + 1.6, y=yp - 6.4, couleur="9fe8ff", portee=9.0, force=4.0)
    ob("lumiere", PUITS[0], PUITS[1], y=yp - 3.4, couleur="fff0cc", portee=7.0, force=3.0)
    for k, (dx, y, dz) in enumerate(((0, -2.6, 0), (0, -4.2, 0), (0.4, -5.9, -0.6), (0.2, -7.0, -1.5))):       # (elles montrent le chemin)
        ob("goutte", PUITS[0] + dx, PUITS[1] + dz, y=yp + y)
    # les gouttes : le long des rues, en file
    def file(pts, nb, dy=0.6, y=None):
        for (x, z) in pts[:nb]:
            ob("goutte", x, z, dy, y)
    for k, (t0, t1, nb) in enumerate(((0.10, 0.62, 9), (0.05, 0.40, 9), (0.10, 0.9, 9), (0.15, 0.85, 6), None or (0.2, 0.8, 3), (0.2, 0.9, 5), (0.25, 0.9, 4), (0.3, 0.7, 3), (0.2, 0.7, 4), (0.2, 0.9, 5))):
        p = RUES[k][0]
        file([p[int(q * (len(p) - 1))] for q in np.linspace(t0, t1, nb)], nb)
    file([pol(a, 7.6) for a in range(0, 360, 30)], 12)
    arr = {}
    for i, (a, r, k) in enumerate(MAISONS):                  # les portes, et les stores
        x, h, z = ph[i]
        R = ry(a + 180)
        m = B.devanture(**k)
        q = R @ V(m["px"], 0, m["zp"])
        plus = dict(vers="maison_" + DEDANS[i]) if i in DEDANS else {}
        if i in FERMEES:
            plus |= dict(texte=FERMEES[i][0], qui=FERMEES[i][1], gris=GRIS)
        plus |= CLES.get(i, {})
        if i in DEDANS and "cle" not in plus and i not in CURIEUX: plus |= dict(cle="pigment:jaune", gris=GRIS)
        ob("porte", x + q[0], z + q[2], y=h + B.PERRON, angle=round((a + 180) % 360, 1), nu=True, **plus)
        if i in DEDANS:
            q = R @ V(m["px"], 0, m["zp"] + 2.1)
            arr["maison_" + DEDANS[i]] = [round(x + q[0], 3), round(max(h, H(x + q[0], z + q[2])) + 0.35, 3), round(z + q[2], 3), round((a + 180) % 360, 1)]
        if i == 0:                                           # (et celles du théâtre et du moulin)
            for n, (cx_, cz_), a_, r_ in (("theatre", THEATRE, at, 5.2), ("moulin", MOULIN, 180, 5.0)):
                px_, pz_ = cx_ + r_ * math.sin(math.radians(a_)), cz_ + r_ * math.cos(math.radians(a_))
                arr["maison_" + n] = [round(px_, 3), round(H(px_, pz_) + 0.35, 3), round(pz_, 3), round(a_, 1)]
        if k.get("boutique"):
            q = R @ V(0, 0, m["zs"])
            ob("store", x + q[0], z + q[2], y=h + B.STORE, angle=round((a + 180) % 360, 1), l=m["ls"], prof=1.75)
            for s in (-1.4, 0, 1.4):
                q = R @ V(s, 0, m["zs"] + 1.1)
                ob("goutte", x + q[0], z + q[2], y=h + B.STORE + 1.5)
    infos = dict(titre="Bourg-Palette", arrivee=[0.6, H(0.6, 56) + 0.3, 56], angle=180, fond=-40, rayon=170, rayon_eclat=26, musique="bourg", eaux=[[-44.5, 9.5, -15.5, 39.5, Y_EAU], [PUITS[0] - 5, PUITS[1] - 5, PUITS[0] + 5, PUITS[1] + 5, round(yp + Y_PUITS, 3)]], maillages=[], ambiance_eau=True,
                 carte=[-D, -D, D, D], socles={str(i): [round(float(c), 3) for c in p] for i, p in ph.items()},
                 arrivees=arr | dict(puits=[PUITS[0] + 1.2, H(PUITS[0] + 1.2, PUITS[1] + 3.4) + 0.3, PUITS[1] + 3.4, 100], grandpays=[round(nord(0, 3.6)[0], 2), yn + 0.3, round(nord(0, 3.6)[1], 2), A_NORD], fete=[BALLON[0] - 3.4, H(BALLON[0] - 3.4, BALLON[1] + 0.5) + 0.3, BALLON[1] + 0.5, 180], clocher=[round(CLOCHER[0] - 4.6, 2), yc + 0.3, round(CLOCHER[1] + 4.6, 2), 315], galerie=[0, yg + 0.8, GALERIE[1] + 10.2, 0]), clocher=[CLOCHER[0], yc + 22.5, CLOCHER[1]], facades=len(MAISONS))
    eclats_et_rouges(ob, ph, yc, yg, yt)
    reveils(ob, yc, yg)
    murs = [(x, z, float(hauteur(x, z)) if y is None else y) for (nom, k, x, z, a, y, plus) in plan if nom == "maison"]           # rien d'enfermé dans une maison
    dedans = lambda o: o["genre"] in ("goutte", "tache") and any(math.hypot(o["pos"][0] - x, o["pos"][2] - z) < 4.0 and o["pos"][1] - y < 2.2 for (x, z, y) in murs)
    O[:] = [o for o in O if not dedans(o)]
    nord_ = recifs.nord(MUR_EST, MUR_OUEST)
    infos["mer"] = mer.rivage("bourg", D, hauteur, dehors=recifs.fond, nord=nord_, evite=lambda x, z: (dehors(x, z)[1] > 0.3) | (np.hypot(x - au_phare(0, -9)[0], z - au_phare(0, -9)[1]) < 9.5)) | dict(nord=nord_, digues=[[[round(a, 2), round(b, 2)] for (a, b) in recifs.ligne(c)] for c in recifs.ANGLES])
    infos["objets"] = O
    infos["herbes"] = herbes(N, sans)
    infos["batis"] = N.batis
    infos["eclats"] = len({o["id"] for o in O if o["genre"] == "eclat"})
    open(os.path.join(SORTIE, "bourg.bin"), "wb").write(zlib.compress(b"".join(N.octets), 9))
    infos["taille"] = N.n                                    # (le fichier est compressé)
    perles.semer("bourg", infos["objets"])
    json.dump(infos, open(os.path.join(SORTIE, "bourg.json"), "w"), ensure_ascii=False)
    print("bourg : %d bâtiments, %dk triangles, %d objets, %d touffes, %.1f Mo" % (len(N.batis), tri // 1000, len(O), sum(h["n"] for h in infos["herbes"]), N.n / 1e6))
    if peindre:
        sol(fin=mouille)


def reveils(ob, yc, yg):
    """Ce que chaque éclat du bourg remet en marche (scripts/reveils.gd)."""
    a = math.radians(245.4)
    x, z = MOULIN[0] + 5.36 * math.sin(a), MOULIN[1] + 5.36 * math.cos(a)
    h = float(hauteur(x, z))
    ob("courant", 0, 0, y=0.0, cle="eclat:bourg:0", v=13.0, pts=[[27.2, yc + 21.0, -29.2], [18.0, yc + 25.0, -8.0], [0.0, 22.0, 10.0], [-18.0, 19.0, 14.0], [-33.6, 16.0, 11.0]], vue=[14.0, 27.0, 34.0, 0.0, 15.0, -6.0],
       dit="Le vent se lève sur le bourg : du clocher, il emporte jusqu'au moulin")
    ob("nenuphars", LAC[0], LAC[1], y=Y_EAU, cle="eclat:bourg:1", pts=[[-28.7, Y_EAU + 0.1, 25.4, 1.35], [-31.2, Y_EAU + 0.1, 27.9, 1.25], [-33.4, Y_EAU + 0.1, 30.6, 1.45], [-36.3, Y_EAU + 0.1, 32.0, 1.2]], vue=[-18.0, 7.0, 34.0, -31.0, -0.7, 28.0],
       dit="Des nénuphars géants poussent sur le lac")
    ob("monte", round(x, 3), round(z, 3), y=h, cle="eclat:bourg:2", haut=round(7.7 - h, 3), mat=245.4, vue=[x - 5.0, 6.0, z - 11.0, x + 0.6, 4.6, z], dit="Le monte-sacs du moulin marche de nouveau")
    ob("geyser", 0, 0, y=3.4, cle="eclat:bourg:3", haut=11.0, r=1.7, vue=[-7.0, 4.0, 15.0, 0.0, 7.5, 0.0], dit="La fontaine jaillit : saute dedans, elle porte au-dessus des toits")
    ob("draps", 0, 0, y=0.0, cle="eclat:bourg:4", pts=[[14.6, 5.4, 14.6, 135, 0.08], [20.0, 5.8, -0.4, 0, -0.07], [-14.5, 5.4, -15.5, 317, 0.02], [-20.03, 5.6, -4.22, 71.0, -0.27, 2.45]], vue=[2.0, 12.0, 2.0, 16.5, 5.0, 9.0],
       dit="On étend le linge entre les maisons : ça rebondit !")
    ob("craies", 0, 0, y=0.0, cle="eclat:bourg:5", vue=[7.0, 7.0, 22.0, -2.0, 0.5, 12.0], dit="Miel a tout marqué à la craie : ses flèches montrent les cachettes")
    ob("girouette", 0, GALERIE[1], y=13.9, cle="eclat:bourg:6", vue=[8.0, 17.0, -20.0, 0.0, 15.5, GALERIE[1]], dit="La girouette de la Galerie montre le prochain éclat du bourg")


def MOINEAUX(ph, yg):
    """Sur les toits où l'on sait monter : trois maisons, le balcon du moulin, le chapeau de la Galerie."""
    r = [(ph[i][0] + 1.4 * math.cos(math.radians(MAISONS[i][0])), ph[i][2] - 1.4 * math.sin(math.radians(MAISONS[i][0])), ph[i][1] + h) for i, h in ((0, 6.14), (2, 8.58), (4, 8.52))]
    a = math.radians(300)
    return r + [(MOULIN[0] + 3.4 * math.sin(a), MOULIN[1] + 3.4 * math.cos(a), 7.7), (1.8, GALERIE[1] + 1.0, yg + 11.62)]


def eclats_et_rouges(ob, ph, yc, yg, yt):
    """Les dix éclats du bourg et ses perles."""
    ob("eclat", 0, 15.8, 1.4, id=0, nom="Les couleurs des maisons", condition="facades")
    ob("eclat", LAC[0] - 1.0, LAC[1] + 3.0, 1.0, id=1, nom="Au fond du trou de la palette")
    a = math.radians(250)
    ob("eclat", MOULIN[0] + 3.5 * math.sin(a), MOULIN[1] + 3.5 * math.cos(a), y=8.9, id=2, nom="Le balcon du meunier")
    ob("eclat", 0, 17.8, 1.4, id=3, nom="Les perles", condition="perles")
    x, h, z = ph[2]
    ob("eclat", x, z, y=h + 9.6, id=4, nom="Au-dessus des toits")
    ob("eclat", -4.4, 14.6, 1.4, id=5, nom="Cache-cache", condition="miel")
    x, h, z = ph[0]
    d = math.hypot(x, z)
    ob("eclat", 0, GALERIE[1], y=yg + 14.0, id=6, nom="Le chapeau de la Galerie")
    ob("eclat", -4.0, 9.6, 1.4, id=7, nom="Cinq murs de papier", condition="bourg_sauve")
    ob("eclat", 12.0, -5.0, 1.4, id=8, nom="Suis-moi si tu peux", condition="fusain1")      # (en haut du parcours de Fusain ; ici, si on l'a laissé là-haut)
    ob("eclat", *au_phare(0, -6.6), y=Y_PHARE + 1.4, id=9, nom="Le petit phare", condition="phare_bourg")
    ob("grand_portrait", 10.4, -16.4, angle=318)                               # devant la Galerie, sur l'herbe : il se peint au fil des éclats
    ob("fusain", 12.0, -5.0, y=0.0, angle=200, si="cadenas|porte_nord", sauf="fusain1")
    ob("fusain_ami", 14.0, -5.8, y=0.0, angle=230, si="fusain3", sauf="sixieme_vu&!sixieme")      # (parti se cacher : objets_recits.gd, Cachette)
    # les histoires de chacun (scripts/recits.gd)
    H = lambda x, z: round(float(hauteur(x, z)), 3)
    ob("pate", -12.05, 25.05, 2.75, arbre=[-13.0, 27.0], place=[-11.6, H(-11.6, 24.4), 24.4], tour=[[x, H(x, z), z] for (x, z) in ((-11.6, 24.4), (-6.5, 21.0), (-2.6, 27.6), (-6.0, 34.5), (-12.6, 31.4))])
    ob("ombre_lilas", 9.0, -1.0, si="ombre_lilas_vue", pts=[[x, 0.0, z] for (x, z) in ((9, -1), (6.6, 4.6), (2, 8.6), (-4.2, 7.6), (-8.6, 3.4), (-9, -3), (-6.4, -7.6), (-0.6, -11), (5.4, -8))])
    ob("cachette", PUITS[0] - 0.4, PUITS[1] + 2.7, angle=20, si="sixieme_vu", sauf="sixieme",
       traces=[[x, H(x, z), z, a] for (x, z, a) in ((-2.4, 22.0, -50), (-3.6, 23.4, -35), (-4.4, 25.0, -15), (-4.7, 26.8, 5), (-5.0, 28.4, -25), (-6.0, 29.7, -55), (-7.2, 30.4, -75), (-8.2, 30.7, -95))])
    ob("perle", x, z, y=h + 7.3)                                              # sur un toit de la place
    ob("perle", 0, 0, y=5.5)                                                  # au sommet de la fontaine
    ob("perle", -26.0, 23.2, y=1.2)                                           # au bout du ponton
    ob("perle", 0.8, 50, 6.6)                                                 # sur l'arcade fleurie
    ob("perle", 32.0, 7.5, y=float(hauteur(32.0, 7.5)) + 3.9)                 # sur la toile d'un étal
    ob("perle", CLOCHER[0] + 4.0, CLOCHER[1] - 5.5, 0.9)                      # derrière le clocher
    ob("perle", -5.0, -45.5, 0.9)                                             # derrière la Galerie
    ob("perle", THEATRE[0] - 4.6, THEATRE[1] - 5.2, 0.9)                      # derrière le théâtre


if __name__ == "__main__":
    bourg("--sol" in sys.argv)
