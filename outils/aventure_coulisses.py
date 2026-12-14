#!/usr/bin/env python3
"""
Les Coulisses : la toile du théâtre de Bourg-Champignon (niveau 65, une seule zone, très longue).

Un studio de cinéma, la nuit (plan : docs/coulisses_conception.md). On le traverse en boucle :
  l'allée des artistes (l'arrivée, au sud) -> le plateau 1, la Forêt de carton (on passe derrière le
  décor, on grimpe les échafaudages) -> le ravin des décors (grue de caméra, vieux décors, au-dessus du
  vide) -> le plateau 2, la Montagne (le clap, les cintres et leurs taquets) -> la rue des loges ->
  le plateau 3, le Château de façade (la cheminée du donjon, la trappe et les dessous de la scène) ->
  le rideau de fer, qui ramène à l'allée.
Les positions utiles au Lua (voyage_studio.lua) sont écrites dans donnees_coulisses.lua.
Repère : le nord est vers les z négatifs.
"""

import math
import os
import shutil

import generer_salle as G
from generer_salle import (Quad, Zone, rect, bloc, prisme, obj, dalles, rampe, surface_trouee, ecrire_niveau,
                           ecrire_acteur, numero, TEX)
from aventure_route import R, non_solide, decouper
from aventure_fete import tronc, poutre
import aventure_ciel  # noqa: F401  (les textures n_ : le soleil, la lune, les nuages suspendus)

TEXTURES_COULISSES = ["plancher", "tole", "toit", "asphalte", "foret", "envers", "falaise", "ciel", "mousse",
                      "clap", "grille", "chateau", "marque", "caisse", "affiche", "projecteur", "velours"]
for _n in TEXTURES_COULISSES:
    G.TEXTURES_PERSO["s_" + _n] = ("levels/coulisses/s_%s.rgba16" % _n, 64, 64)
    G.TAILLES_TEX["s_" + _n] = (64, 64)
    G.TAILLES_TEX["act_s_" + _n] = (64, 64)

G.NUMEROS["LEVEL_COULISSES"] = 65


def S(nom):
    return "s_" + nom


ETOILES = {}
DONNEES = {}

# ---------------------------------------------------------------------------
# Le plan
# ---------------------------------------------------------------------------
EP = 200                                   # épaisseur des murs des hangars
ARRIVEE = (0, 0, 9300, 180)
MORT = -2200                               # en dessous : tombé dans le ravin ou les dessous (le Lua tue Mario)
BAS = -3000                                # le bas des murs qui bordent le vide

ALLEE = (-4500, 4500, 4500, 10000)        # le terrain de l'allée des artistes (x0, x1, z0, z1)
P1 = (-3500, 3500, -1500, 4500, 3600)     # plateau 1 : x0, x1, z0, z1, hauteur du toit
P2 = (-4000, 4000, -12000, -5000, 4800)
P3 = (-11000, -4500, -1000, 5500, 4200)
RAVIN = (-3500, 3500, -5000, -1500)

PORTE_P1_SUD = (-800, 800, 0, 1400)
PORTE_P1_NORD = (-400, 400, 2400, 3300)   # la sortie haute du plateau 1, sur la passerelle
PORTE_P2_SUD = (-800, 800, 0, 1400)
PORTE_P2_OUEST = (-9300, -7700, 0, 1400)
PORTE_P3_NORD = (-8800, -7200, 0, 1400)
RIDEAU = (4600, 5400, 0, 1100)            # le rideau de fer (mur est du plateau 3, x = -4500)

# Plateau 1
FALAISE = (-3300, 2800, 200, 400, 2400)   # x0, x1, z0, z1, hauteur (la grande falaise peinte)
ROCHER = (2500, 3300, 700, 760, 1600)     # le rocher peint qui cache la fente de l'est
Y_PASSERELLE = 2400
PLANCHE = (-1600, -1400)                  # la planche des cintres à la crête de la falaise (x0, x1)
ECHAFAUDAGES = [(2900, 3250, -350, 0, 300),           # caisse
                (1700, 2900, -1000, -400, 500),
                (500, 1500, -1250, -500, 850),
                (-900, 300, -1100, -300, 1200),
                (-2300, -1100, -1250, -600, 1550),
                (-3250, -2500, -900, -200, 1900),
                (-3250, -2900, -800, -500, 2150)]     # caisse posée sur le dernier palier

# Le ravin
PIVOT_GRUE = (0, 1800, -3200)
R_GRUE = 1100
PERIODE_GRUE = 420                         # (images : 14 secondes par tour)
PILE = (-2200, -1500, -3600, -2900, 1800)
PANNEAU = (-2300, -1700, -4600, -3600, 1700, 1000)    # le panneau couché : x0, x1, z0, z1, haut, bas
LUNE = (-1300, -4300, 400, 700)            # x, z, rayon, dessus
CAISSES_RAVIN = [(-450, 150, -4500, -4100, 400)]
SEUIL_P2 = (-900, 900, -5000, -4600)

# Plateau 2
MONTAGNE = [(-300, -8800, 2300, 200), (-800, -9000, 1500, 550), (-500, -9300, 1000, 900),
            (-300, -9400, 480, 1250), (-400, -9350, 280, 1600)]         # (cx, cz, rayon, dessus)
SOMMET = (-400, 1600, -9350)
Y_CINTRES = 3400
# les décors suspendus : nom, x, z, rayon, hauteur une fois descendu (ils attendent 1 300 plus haut)
SUSPENDUS = [("soleil", 450, -9350, 230, 1900), ("lune", 850, -8800, 230, 2200),
             ("petit_nuage", 300, -8350, 250, 2500)]
MONTEE_SUSPENDUS = 1300
GRAND_NUAGE = (-400, -8600, 380, 2800)
TAQUETS = [(3550, -8000), (0, -11550), (-3550, -8000)]   # (soleil, lune, petit nuage) sur les cintres
CLAP = (-1500, -5900, 300, 200, 300)        # x, z, demi-largeur (x), demi-profondeur (z), hauteur
MARQUES = [(-2400, 200, -8600), (-1200, 550, -10300), (300, 900, -9500), (-600, 1250, -9700), SOMMET]
REGIE = (1800, 3800, -7200, -5200)          # la tour de régie (rampe en spirale autour d'un noyau)

# Rue des loges
LOGES_NORD = (-11000, -4000, -12000, -10000, 1400)
LOGES_OUEST = (-11000, -9500, -10000, -1000, 1100)
MAGASIN = [(-6500, -4000, -7000, -1000, 1600), (-4000, -3500, -5000, -1000, 1600)]
CAMION = (-7600, -6600, -9700, -8100, 700)

# Plateau 3
FACADE_X = (-9600, -9500)                   # la façade du château (face peinte à l'est)
FACADE_Z = (-300, 4600)
H_FACADE = 2000
DONJON = (-9800, -9500, 1800, 2800, 3000)   # x0, x1, z0, z1, hauteur (la tour de façade, épaisse)
CONTREFORT = (-10300, -10200)               # le mur de planches derrière le donjon : la cheminée (400)
BALCON = (-9500, -9200, 1500, 2100, 1400)
TRAPPE = (-7400, -7000, 2200, 2600)
DESSOUS = (-9000, -5000, 500, 4500)
Y_PLAFOND_DESSOUS = -60
LEVIER = (-5100, 4800)

# Les dessous : plateformes fixes (x0, x1, z0, z1, dessus) et mobiles (Lua)
DESSOUS_FIXES = [(-7280, -7120, 2800, 3500, -800),                  # la poutre vers le sud
                 (-8600, -7800, 3500, 4200, -800),                   # le palier du sud-ouest
                 (-8600, -7800, 600, 1300, -900),                    # le palier du nord-ouest
                 (-5900, -5100, 600, 1400, -800),                    # le palier du nord-est
                 (-5580, -5420, 1400, 2600, -800),                   # la poutre vers l'étoile
                 (-5800, -5200, 2600, 3400, -800)]                   # le palier de l'étoile
MONTE_CHARGE = (-7200, 2400, -800, -20, 300)   # (bas à -800 : tomber de la trappe ne blesse pas)        # x, z, bas, haut (au ras du plancher), période
CONTREPOIDS = [(-7200, 3800, -1300, -700, 150, 0), (-7200, 900, -1200, -600, 180, 0),
               (-6400, 900, -1200, -600, 180, 90)]   # x, z, bas, haut, période, décalage
TOURNANTE = (-8200, -900, 2400, 0xA0)                # x, dessus, z, vitesse (une barre de 1 300 qui tourne)


def dans(x, z, r):
    return r[0] < x < r[1] and r[2] < z < r[3]


# ---------------------------------------------------------------------------
# Petits outils
# ---------------------------------------------------------------------------
def etoile(z, idx, x, y, zz):
    ETOILES[idx] = (int(x), int(y), int(zz))
    z.objets.append(obj("E_MODEL_STAR", int(x), int(y), int(zz), "bhvStar", idx << 24))


def piece_j(z, x, y, zz):
    z.objets.append(obj("E_MODEL_YELLOW_COIN", int(x), int(y), int(zz), "bhvYellowCoin"))


def ligne_pieces(z, a, b, n):
    for i in range(n):
        t = i / max(1, n - 1)
        piece_j(z, *(a[k] + (b[k] - a[k]) * t for k in range(3)))


def cercle_pieces(z, cx, y, cz, r, n):
    for i in range(n):
        a = 2 * math.pi * i / n
        piece_j(z, cx + r * math.cos(a), y, cz + r * math.sin(a))


def rouge(z, x, y, zz):
    z.objets.append(obj("E_MODEL_RED_COIN", int(x), int(y), int(zz), "bhvRedCoin"))
    DONNEES.setdefault("rouges", []).append((int(x), int(y), int(zz)))


def toad(z, x, y, zz, dialogue, angle):
    z.objets.append(obj("E_MODEL_TOAD", int(x), int(y), int(zz), "bhvToadMessage", dialogue << 24, angle))


def goomba(z, x, zz, y=0):
    z.objets.append(obj("E_MODEL_GOOMBA", int(x), int(y), int(zz), "bhvGoomba"))


def bobomb(z, x, zz, y=0):
    z.objets.append(obj("E_MODEL_BLACK_BOBOMB", int(x), int(y), int(zz), "bhvBobomb"))


def caisse(x0, x1, z0, z1, y0, y1):
    return bloc(x0, x1, y0, y1, z0, z1, S("caisse"))


def plateforme(x0, x1, z0, z1, y, tex=None, ep=60, cote=None):
    """Une plateforme mince (planches, caillebotis), visible des deux côtés."""
    return bloc(x0, x1, y - ep, y, z0, z1, tex or R("bois"), dessous=True, tex_cote=cote or R("bois"))


def poteaux(x0, x1, z0, z1, y0, y1, tex=None, e=30):
    """Les quatre poteaux d'un échafaudage (décor)."""
    q = []
    for (x, zz) in ((x0, z0), (x1 - e, z0), (x0, z1 - e), (x1 - e, z1 - e)):
        q += non_solide(bloc(x, x + e, y0, y1, zz, zz + e, tex or S("grille")))
    return q


def mur_epais(axe, a, b, u0, u1, v0, v1, tex_a, tex_b, trous=(), bouts=True, tex_rev=None):
    """Un mur plein d'épaisseur (a < b le long de l'axe), percé de trous (u_a, u_b, v_a, v_b).
    axe "z" : le mur va de z = a à z = b, u = x ; axe "x" : de x = a à x = b, u = z. v = y.
    tex_a : la face tournée vers a (côté des petites coordonnées), tex_b : vers b."""
    q = []
    tr = tex_rev or S("tole")
    if axe == "z":
        q += surface_trouee("z", a, u0, u1, v0, v1, (0, 0, -1), tex_a, trous)
        q += surface_trouee("z", b, u0, u1, v0, v1, (0, 0, 1), tex_b, trous)
        for (ua, ub, va, vb) in trous:
            q += rect("x", ua, a, b, va, vb, (1, 0, 0), tr) + rect("x", ub, a, b, va, vb, (-1, 0, 0), tr)
            q += rect("y", vb, ua, ub, a, b, (0, -1, 0), tr)
            if va > v0:
                q += rect("y", va, ua, ub, a, b, (0, 1, 0), S("plancher"))
        if bouts:
            q += rect("x", u0, a, b, v0, v1, (-1, 0, 0), tex_a) + rect("x", u1, a, b, v0, v1, (1, 0, 0), tex_a)
        q += rect("y", v0, u0, u1, a, b, (0, -1, 0), tex_a)
    else:
        q += surface_trouee("x", a, u0, u1, v0, v1, (-1, 0, 0), tex_a, trous)
        q += surface_trouee("x", b, u0, u1, v0, v1, (1, 0, 0), tex_b, trous)
        for (ua, ub, va, vb) in trous:
            q += rect("z", ua, a, b, va, vb, (0, 0, 1), tr) + rect("z", ub, a, b, va, vb, (0, 0, -1), tr)
            q += rect("y", vb, a, b, ua, ub, (0, -1, 0), tr)
            if va > v0:
                q += rect("y", va, a, b, ua, ub, (0, 1, 0), S("plancher"))
        if bouts:
            q += rect("z", u0, a, b, v0, v1, (0, 0, -1), tex_a) + rect("z", u1, a, b, v0, v1, (0, 0, 1), tex_a)
        q += rect("y", v0, a, b, u0, u1, (0, -1, 0), tex_a)
    return q


def hangar(z, x0, x1, z0, z1, h, portes, y_bas=-200, tex_int=None, fond_nord=None, sol=True, trous_sol=()):
    """Un hangar de studio : quatre murs épais (bardage dehors, tôle dedans), un toit plat, un plancher.
    portes : {"N"|"S"|"O"|"E": [(u_a, u_b, v_a, v_b), ...]} ; fond_nord : texture du mur du fond (ciel peint)."""
    ext = S("tole")
    ti = tex_int or S("tole")
    e = EP
    z.quads += mur_epais("z", z0, z0 + e, x0, x1, y_bas, h, ext, fond_nord or ti, portes.get("N", ()))
    z.quads += mur_epais("z", z1 - e, z1, x0, x1, y_bas, h, ti, ext, portes.get("S", ()))
    z.quads += mur_epais("x", x0, x0 + e, z0 + e, z1 - e, y_bas, h, ext, ti, portes.get("O", ()), bouts=False)
    z.quads += mur_epais("x", x1 - e, x1, z0 + e, z1 - e, y_bas, h, ti, ext, portes.get("E", ()), bouts=False)
    # le toit (dessus en tôle ondulée, dessous sombre), et ses fermes (décor)
    z.quads += rect("y", h + 150, x0, x1, z0, z1, (0, 1, 0), S("toit"))
    z.quads += rect("y", h, x0 + e, x1 - e, z0 + e, z1 - e, (0, -1, 0), S("toit"))
    for (axe, fixe, n, a, b) in (("z", z0, (0, 0, -1), x0, x1), ("z", z1, (0, 0, 1), x0, x1),
                                 ("x", x0, (-1, 0, 0), z0, z1), ("x", x1, (1, 0, 0), z0, z1)):
        z.quads += rect(axe, fixe, a, b, h, h + 150, n, ext)
    pas = 1500
    for xx in range(x0 + e + pas, x1 - e, pas):
        # (une ferme : deux côtés et le dessous ; ses bouts sont dans les murs)
        z.quads += non_solide(rect("x", xx - 30, z0 + e, z1 - e, h - 160, h, (-1, 0, 0), S("grille")) +
                              rect("x", xx + 30, z0 + e, z1 - e, h - 160, h, (1, 0, 0), S("grille")) +
                              rect("y", h - 160, xx - 30, xx + 30, z0 + e, z1 - e, (0, -1, 0), S("grille")))
    if sol:
        z.quads += surface_trouee("y", 0, x0 + e, x1 - e, z0 + e, z1 - e, (0, 1, 0), S("plancher"), list(trous_sol))


def projecteur(x, y, zz, angle_deg=0, h=900):
    """Un projecteur de cinéma sur son pied (décor)."""
    q = non_solide(prisme(x, zz, 30, y, y + h, S("grille"), n=6))
    a = math.radians(angle_deg)
    dx, dz = math.sin(a), math.cos(a)
    cx, cz = x + int(80 * dx), zz + int(80 * dz)
    q += non_solide(bloc(cx - 110, cx + 110, y + h, y + h + 200, cz - 110, cz + 110, S("toit")))
    # la lentille, du côté où regarde le projecteur
    fx, fz = cx + int(112 * dx), cz + int(112 * dz)
    if abs(dz) >= abs(dx):
        s = 1 if dz > 0 else -1
        q.append(Quad([(cx - 90, y + h + 10, fz), (cx + 90, y + h + 10, fz), (cx + 90, y + h + 190, fz),
                       (cx - 90, y + h + 190, fz)], (0, 0, s), S("projecteur"), solide=False))
    else:
        s = 1 if dx > 0 else -1
        q.append(Quad([(fx, y + h + 10, cz - 90), (fx, y + h + 10, cz + 90), (fx, y + h + 190, cz + 90),
                       (fx, y + h + 190, cz - 90)], (s, 0, 0), S("projecteur"), solide=False))
    return q


def camera_film(x, y, zz):
    """Une caméra de cinéma sur trépied (décor) : le corps, l'objectif, deux bobines."""
    q = non_solide(prisme(x, zz, 25, y, y + 700, S("grille"), n=6))
    q += non_solide(bloc(x - 90, x + 90, y + 700, y + 860, zz - 160, zz + 160, S("toit")))
    q += non_solide(prisme(x, zz - 200, 50, y + 740, y + 820, S("toit"), n=8))
    for dz in (-90, 90):
        q += non_solide(prisme(x, zz + dz, 90, y + 860, y + 1040, S("toit"), n=8, dessous=True))
    return q


def arbre_carton(x0, x1, zz, h):
    """Un arbre de carton : une planche peinte (face au sud), son envers, une jambe de force."""
    q = bloc(x0, x1, 0, h, zz - 40, zz, S("foret"), tex_cote=S("envers"))
    q = [qq for qq in q if qq.normale != (0, 0, -1)] + rect("z", zz - 40, x0, x1, 0, h, (0, 0, -1), S("envers"))
    xm = (x0 + x1) // 2
    q += non_solide(poutre((xm, h - 150, zz - 45), (xm, 0, zz - 500), 40, R("bois"), bouts=True))
    q += bloc(xm - 80, xm + 80, 0, 80, zz - 520, zz - 360, R("foin"))          # le sac de sable
    return q


# ---------------------------------------------------------------------------
# L'enceinte du studio
# ---------------------------------------------------------------------------
def enceinte(z):
    B = TEX["brique"]
    x0, x1, z0, z1 = ALLEE
    z.quads += dalles(x0, x1, z0, z1, 0, S("asphalte"), pas=2000)
    # les murs de briques de l'allée
    z.quads += bloc(x0, x1, 0, 1500, z1, z1 + 300, B)                          # au sud (le portail)
    z.quads += bloc(x1, x1 + 300, 0, 1500, z0, z1 + 300, B)                    # à l'est
    z.quads += bloc(x0 - 300, x0, 0, 1500, P3[3], z1 + 300, B)                 # à l'ouest (après le plateau 3)
    z.quads += bloc(P1[1], x1, 0, 1500, z0 - 200, z0, B)                       # entre le plateau 1 et l'est
    z.quads += bloc(P3[1], P1[0], 0, 1500, z0 - 200, z0, B)                    # entre les plateaux 3 et 1
    # le grand portail du studio (fermé) : deux battants peints, un fronton
    for (a, b) in ((-900, -20), (20, 900)):
        z.quads += bloc(a, b, 0, 1300, z1 - 60, z1, S("toit"))
    z.quads += bloc(-1100, 1100, 1300, 1700, z1 - 120, z1, S("tole"), dessous=True)
    for x in (-1050, 1050):
        z.quads += bloc(x - 100, x + 100, 0, 1800, z1 - 160, z1, B)
    # le ravin : deux palissades, la fosse est vide
    for (a, b) in ((RAVIN[0], RAVIN[0] + 200), (RAVIN[1] - 200, RAVIN[1])):
        z.quads += bloc(a, b, BAS, 3400, RAVIN[2], RAVIN[3], S("envers"), dessous=True)
    # murs invisibles au bord du studio
    X0, X1, Z0, Z1 = -11000, 4800, -12000, 10300
    for (pts, n) in ((((X0, -3000, Z0), (X0, -3000, Z1), (X0, 9000, Z1), (X0, 9000, Z0)), (1, 0, 0)),
                     (((X1, -3000, Z0), (X1, -3000, Z1), (X1, 9000, Z1), (X1, 9000, Z0)), (-1, 0, 0)),
                     (((X0, -3000, Z1), (X1, -3000, Z1), (X1, 9000, Z1), (X0, 9000, Z1)), (0, 0, -1)),
                     (((X0, -3000, Z0), (X1, -3000, Z0), (X1, 9000, Z0), (X0, 9000, Z0)), (0, 0, 1))):
        z.quads.append(Quad(list(pts), n, B, visible=False))


# ---------------------------------------------------------------------------
# 1. L'allée des artistes
# ---------------------------------------------------------------------------
CARAVANES = [(-2400, -1900, 5600, 6700), (-2400, -1900, 7200, 8300), (1900, 2400, 6000, 7100), (1900, 2400, 7700, 8800)]
FAUTEUIL = (800, 6000)


def allee(z):
    for k, (x0, x1, z0, z1) in enumerate(CARAVANES):
        z.quads += bloc(x0, x1, 0, 450, z0, z1, S("toit"), tex_cote=S("tole"))
        # une porte peinte (avec son étoile de loge) et deux fenêtres
        xe = x1 if x0 < 0 else x0
        n = (1, 0, 0) if x0 < 0 else (-1, 0, 0)
        zm = (z0 + z1) // 2
        z.quads.append(Quad([(xe, 0, zm - 120), (xe, 0, zm + 120), (xe, 380, zm + 120), (xe, 380, zm - 120)], n,
                            R("bois"), solide=False, sombre=True))
        for dz in (-380, 380):
            z.quads.append(Quad([(xe, 220, zm + dz - 90), (xe, 220, zm + dz + 90), (xe, 340, zm + dz + 90),
                                 (xe, 340, zm + dz - 90)], n, S("projecteur"), solide=False))
        # la caisse pour monter sur le toit
        cx = x1 + 30 if x0 < 0 else x0 - 330
        z.quads += caisse(cx, cx + 300, z1 - 300, z1, 0, 230)
        piece_j(z, (x0 + x1) / 2, 520, (z0 + z1) / 2)
    rouge(z, 2150, 520, 8550)                                             # rouge 1 : sur une caravane
    # le fauteuil du réalisateur (son étoile des pièces rouges apparaît au-dessus)
    fx, fz = FAUTEUIL
    for (dx, dz) in ((-160, -140), (160, -140), (-160, 140), (160, 140)):
        z.quads += non_solide(poutre((fx + dx, 0, fz + dz), (fx - dx * 0.8, 260, fz - dz * 0.8), 24, R("bois"), bouts=True))
    z.quads += bloc(fx - 180, fx + 180, 250, 280, fz - 150, fz + 150, S("velours"), tex_cote=R("bois"))
    z.quads += non_solide(bloc(fx - 180, fx + 180, 280, 620, fz + 130, fz + 160, S("velours")))
    z.objets.append(obj("MODEL_NONE", fx, 700, fz, "bhvHiddenRedCoinStar", 5 << 24))
    DONNEES["fauteuil"] = (fx, 700, fz)
    # projecteurs, une caméra qui regarde le plateau 1
    z.quads += projecteur(-1300, 0, 5200, 180)
    z.quads += projecteur(1300, 0, 5200, 180)
    z.quads += camera_film(-600, 0, 6200)
    # les pièces : l'allée, jusqu'au plateau 1
    ligne_pieces(z, (0, 60, 8600), (0, 60, 5400), 7)
    ligne_pieces(z, (-3400, 60, 9000), (-3400, 60, 6200), 4)              # le long du mur ouest
    toad(z, -500, 0, 8800, 123, 0)                                        # le régisseur
    goomba(z, -1200, 7400)
    goomba(z, 1300, 6600)


# ---------------------------------------------------------------------------
# 2. Le plateau 1 : la Forêt de carton
# ---------------------------------------------------------------------------
def plateau_1(z):
    x0, x1, z0, z1, h = P1
    hangar(z, x0, x1, z0, z1, h, {"S": [PORTE_P1_SUD], "N": [PORTE_P1_NORD]}, y_bas=BAS, fond_nord=S("ciel"))
    # les arbres de carton (devant)
    arbres = [(-3000, -2300, 3400, 1300), (-1500, -900, 3600, 1100), (1100, 1800, 3500, 1400),
              (2300, 3000, 3000, 1000), (-2600, -1900, 2400, 1500), (-400, 300, 2600, 1200),
              (1500, 2200, 2100, 1300), (-3200, -2600, 1500, 1100), (-1200, -500, 1600, 1400),
              (600, 1300, 1300, 1000)]
    for (a, b, zz, hh) in arbres:
        z.quads += arbre_carton(a, b, zz, hh)
    rouge(z, -2250, 60, 2150)                                             # rouge 2 : derrière un arbre peint
    # la grande falaise peinte : face peinte au sud, envers au nord, crête de 200 de large
    fx0, fx1, fz0, fz1, fh = FALAISE
    q = bloc(fx0, fx1, 0, fh, fz0, fz1, S("envers"), tex_cote=S("envers"))
    q = [qq for qq in q if qq.normale != (0, 0, 1)] + rect("z", fz1, fx0, fx1, 0, fh, (0, 0, 1), S("falaise"))
    z.quads += q
    # le rocher peint, qui cache la fente de l'est
    rx0, rx1, rz0, rz1, rh = ROCHER
    q = bloc(rx0, rx1, 0, rh, rz0, rz1, S("envers"))
    q = [qq for qq in q if qq.normale != (0, 0, 1)] + rect("z", rz1, rx0, rx1, 0, rh, (0, 0, 1), S("falaise"))
    z.quads += q
    # derrière : les échafaudages, puis la passerelle du haut (le long du mur du nord)
    for k, (a, b, c, d, y) in enumerate(ECHAFAUDAGES):
        if k in (0, len(ECHAFAUDAGES) - 1):
            z.quads += caisse(a, b, c, d, 0 if k == 0 else ECHAFAUDAGES[k - 1][4], y)
        else:
            z.quads += plateforme(a, b, c, d, y)
            z.quads += poteaux(a, b, c, d, 0, y - 60)
        piece_j(z, (a + b) / 2, y + 70, (c + d) / 2)
    rouge(z, -300, ECHAFAUDAGES[3][4] + 80, -700)                         # rouge 3 : sur un échafaudage
    iz0 = z0 + EP
    z.quads += plateforme(x0 + EP, x1 - EP, iz0, iz0 + 300, Y_PASSERELLE, S("grille"), cote=S("grille"))
    z.quads += plateforme(PLANCHE[0], PLANCHE[1], iz0 + 300, fz0, Y_PASSERELLE, R("bois"))
    ligne_pieces(z, (2600, Y_PASSERELLE + 70, iz0 + 150), (-2600, Y_PASSERELLE + 70, iz0 + 150), 6)
    ligne_pieces(z, (-1700, fh + 70, (fz0 + fz1) / 2), (-2900, fh + 70, (fz0 + fz1) / 2), 3)
    etoile(z, 0, -3100, fh + 200, (fz0 + fz1) / 2)                        # Derrière le décor
    # devant : des pièces entre les arbres, des projecteurs, une caméra sur des rails
    ligne_pieces(z, (0, 60, 4100), (0, 60, 2900), 4)
    cercle_pieces(z, -900, 60, 2200, 350, 6)
    ligne_pieces(z, (2900, 60, 2600), (2900, 60, 1000), 4)                # vers la fente
    z.quads += projecteur(-3000, 0, 4000, 0, 1200)
    z.quads += projecteur(3000, 0, 4000, 0, 1200)
    for x in (-150, 150):
        z.quads += non_solide(bloc(x - 15, x + 15, 0, 20, 2900, 4200, S("grille")))
    z.quads += camera_film(0, 20, 3700)
    bobomb(z, -2000, 3000)
    bobomb(z, 1800, 2700)


# ---------------------------------------------------------------------------
# 3. Le ravin des décors
# ---------------------------------------------------------------------------
def ravin(z):
    G_ = S("grille")
    # la passerelle, à la sortie du plateau 1
    z.quads += plateforme(-300, 300, -1900, RAVIN[3], Y_PASSERELLE, G_, cote=G_)
    for x in (-280, 250):
        z.quads += non_solide(bloc(x, x + 30, BAS, Y_PASSERELLE - 60, -1950, -1920, G_))
    ligne_pieces(z, (0, Y_PASSERELLE + 70, -1600), (0, Y_PASSERELLE + 70, -1850), 2)
    # la grue de caméra : son mât (le bras et la nacelle tournent : un objet du Lua)
    px, py, pz = PIVOT_GRUE
    z.quads += prisme(px, pz, 200, BAS, py, S("tole"), n=10, dessous=True)
    rouge(z, px, py + 650, pz - R_GRUE)                                   # rouge 4 : au-dessus de la nacelle, au nord
    # la pile de vieux décors, le panneau couché, la lune en carton, les caisses
    a, b, c, d, y = PILE
    z.quads += bloc(a, b, BAS, y, c, d, S("caisse"), tex_cote=S("envers"), dessous=True)
    cercle_pieces(z, (a + b) / 2, y + 70, (c + d) / 2, 200, 4)
    a, b, c, d, yh, yb = PANNEAU
    z.quads += rampe(a, b, c, d, yb, yh, "z", S("foret"), S("envers"), epaisseur=60)
    for i in range(4):
        zz = c + 150 + i * (d - c - 300) / 3
        piece_j(z, (a + b) / 2, yb + (yh - yb) * (zz - c) / (d - c) + 80, zz)
    lx, lz, lr, ly = LUNE
    z.quads += prisme(lx, lz, lr, ly - 60, ly, "n_lune", n=12, dessous=True)
    z.quads += non_solide(poutre((lx, ly - 60, lz), (lx, BAS, lz + 300), 50, R("bois"), bouts=True))
    cercle_pieces(z, lx, ly + 70, lz, 250, 3)
    for (a, b, c, d, y) in CAISSES_RAVIN:
        z.quads += bloc(a, b, BAS, y, c, d, S("caisse"), dessous=True)
        piece_j(z, (a + b) / 2, y + 70, (c + d) / 2)
    a, b, c, d = SEUIL_P2
    z.quads += bloc(a, b, BAS, 0, c, d, S("plancher"), tex_cote=S("tole"), dessous=True)
    # au fond, de vieux décors qui dépassent du vide (décor)
    for (x, zz, hh) in ((-2600, -2400, 1100), (2400, -3000, 900), (1500, -4400, 1200), (-600, -2600, 700)):
        z.quads += non_solide(bloc(x - 500, x + 500, -2400, -2400 + hh, zz - 20, zz + 20, S("envers"), dessous=True,
                                   tex_cote=S("foret")))
    DONNEES["grue"] = {"x": px, "y": py, "z": pz, "r": R_GRUE, "periode": PERIODE_GRUE}


# ---------------------------------------------------------------------------
# 4. Le plateau 2 : la Montagne
# ---------------------------------------------------------------------------
def tour_regie(z):
    """La tour de régie : un noyau plein, et une rampe qui en fait deux fois le tour (7 côtés), du sol
    (coin nord-ouest) jusqu'aux cintres (coin nord-est)."""
    x0, x1, z0, z1 = REGIE
    L = 500
    coins = {"NO": (x0, x0 + L, z0, z0 + L), "SO": (x0, x0 + L, z1 - L, z1), "SE": (x1 - L, x1, z1 - L, z1),
             "NE": (x1 - L, x1, z0, z0 + L)}
    cotes = {("NO", "SO"): ("z", x0, x0 + L, z0 + L, z1 - L, 1), ("SO", "SE"): ("x", x0 + L, x1 - L, z1 - L, z1, 1),
             ("SE", "NE"): ("z", x1 - L, x1, z0 + L, z1 - L, -1), ("NE", "NO"): ("x", x0 + L, x1 - L, z0, z0 + L, -1)}
    z.quads += bloc(x0 + L, x1 - L, 0, Y_CINTRES, z0 + L, z1 - L, S("tole"), tex_cote=S("tole"))
    ordre = ["NO", "SO", "SE", "NE", "NO", "SO", "SE", "NE"]
    dy = Y_CINTRES / 7
    for k in range(7):
        a, b = ordre[k], ordre[k + 1]
        ya, yb = int(k * dy), int((k + 1) * dy)
        axe, u0, u1, v0, v1, sens = cotes[(a, b)]
        ep = yb if k == 0 else 60                 # (le premier côté part du sol : plein jusqu'au plancher)
        if axe == "z":
            ys = (ya, yb) if sens > 0 else (yb, ya)
            z.quads += rampe(u0, u1, v0, v1, ys[0], ys[1], "z", S("grille"), S("tole"), epaisseur=ep)
            piece_j(z, (u0 + u1) / 2, (ya + yb) / 2 + 70, (v0 + v1) / 2)
        else:
            ys = (ya, yb) if sens > 0 else (yb, ya)
            z.quads += rampe(u0, u1, v0, v1, ys[0], ys[1], "x", S("grille"), S("tole"), epaisseur=ep)
            piece_j(z, (u0 + u1) / 2, (ya + yb) / 2 + 70, (v0 + v1) / 2)
        if 0 < k:
            c = coins[a]
            z.quads += plateforme(c[0], c[1], c[2], c[3], ya, S("grille"), cote=S("tole"))
    # (le dernier coin, NE, est sous les cintres de l'est)


def plateau_2(z):
    x0, x1, z0, z1, h = P2
    hangar(z, x0, x1, z0, z1, h, {"S": [PORTE_P2_SUD], "O": [PORTE_P2_OUEST]}, y_bas=BAS, fond_nord=S("ciel"))
    # la montagne en mousse, en terrasses
    prec = None
    for (cx, cz, r, y) in MONTAGNE:
        z.quads += prisme(cx, cz, r, prec if prec is not None else 0, y, S("mousse"), n=12)
        prec = y
    # le drapeau du sommet
    sx, sy, sz = SOMMET
    z.quads += non_solide(prisme(sx + 150, sz, 15, sy, sy + 700, R("pied"), n=6))
    z.quads += G._deux_faces([(sx + 165, sy + 480, sz), (sx + 500, sy + 480, sz), (sx + 500, sy + 680, sz),
                              (sx + 165, sy + 680, sz)], S("clap"), (0, 0, 1))
    # le grand nuage, accroché sous le toit (l'étoile du nuage en carton)
    nx, nz, nr, ny = GRAND_NUAGE
    z.quads += prisme(nx, nz, nr, ny - 80, ny, "n_nuage_blanc", n=12, dessous=True)
    for dx in (-200, 200):
        z.quads += non_solide(bloc(nx + dx - 8, nx + dx + 8, ny, h, nz - 8, nz + 8, R("pied")))
    etoile(z, 1, nx, ny + 200, nz)                                       # Le nuage en carton
    # les cintres : une passerelle tout autour du hangar
    i0, i1, j0, j1 = x0 + EP, x1 - EP, z0 + EP, z1 - EP
    Gr = S("grille")
    # (pas au-dessus de la tour de régie : la rampe passe dessous ; les cintres de l'est s'arrêtent à son coin)
    for (a, b, c, d) in ((i0, i1, j0, j0 + 500), (i0, REGIE[0], j1 - 500, j1), (i0, i0 + 500, j0 + 500, j1 - 500),
                         (i1 - 500, i1, j0 + 500, REGIE[2] + 500)):
        z.quads += plateforme(a, b, c, d, Y_CINTRES, Gr, cote=Gr)
    # les taquets (une attaque au sol dessus fait descendre un décor) et leurs cordes
    for (tx, tz) in TAQUETS:
        z.quads += bloc(tx - 90, tx + 90, Y_CINTRES, Y_CINTRES + 120, tz - 90, tz + 90, R("bois"))
        z.quads += non_solide(bloc(tx - 10, tx + 10, Y_CINTRES + 120, h, tz - 10, tz + 10, R("pied")))
    DONNEES["taquets"] = [(tx, Y_CINTRES + 120, tz) for (tx, tz) in TAQUETS]
    DONNEES["suspendus"] = [{"nom": n, "x": x, "z": zz, "bas": y, "haut": y + MONTEE_SUSPENDUS}
                            for (n, x, zz, r, y) in SUSPENDUS]
    ligne_pieces(z, (-3000, Y_CINTRES + 70, j0 + 250), (3000, Y_CINTRES + 70, j0 + 250), 5)
    ligne_pieces(z, (i0 + 250, Y_CINTRES + 70, -10500), (i0 + 250, Y_CINTRES + 70, -6500), 3)
    rouge(z, 2000, Y_CINTRES + 80, j0 + 250)                              # rouge 5 : sur les cintres
    tour_regie(z)
    # le clap géant (une attaque au sol dessus : « Moteur ! »), une caméra, des projecteurs
    cx, cz, dx, dz, ch = CLAP
    z.quads += bloc(cx - dx, cx + dx, 0, ch, cz - dz, cz + dz, R("pied"), tex_cote=S("clap"))
    DONNEES["clap"] = {"x": cx, "z": cz, "demi_x": dx, "demi_z": dz, "y": ch}
    z.quads += camera_film(-2300, 0, -6900)
    z.quads += projecteur(-3300, 0, -6000, 135, 1400)
    z.quads += projecteur(3000, 0, -11000, -45, 1400)
    DONNEES["marques"] = MARQUES
    # les pièces de la montagne
    cercle_pieces(z, 0, MONTAGNE[0][3] + 60, -8600, 2150, 10)
    cercle_pieces(z, -500, MONTAGNE[1][3] + 60, -8800, 1450, 6)
    cercle_pieces(z, -200, MONTAGNE[2][3] + 60, -9100, 850, 5)
    cercle_pieces(z, 0, MONTAGNE[3][3] + 60, -9200, 430, 4)
    toad(z, 1500, 0, -7000, 124, 90)                                      # le machiniste, au pied de la régie
    toad(z, -2000, 0, -6000, 125, 0)                                      # le réalisateur, près du clap
    goomba(z, 1000, -9800, MONTAGNE[0][3])
    goomba(z, -2100, -8000, MONTAGNE[0][3])
    bobomb(z, -2500, -10800)


# ---------------------------------------------------------------------------
# 5. La rue des loges
# ---------------------------------------------------------------------------
def batiment(x0, x1, z0, z1, h, mur, fenetres=()):
    """Un bâtiment plein (toit plat) ; fenetres : liste de (axe, fixe, normale, u0, u1) à peindre."""
    q = bloc(x0, x1, 0, h, z0, z1, S("toit"), tex_cote=mur)
    for (axe, fixe, n, u0, u1) in fenetres:
        for u in range(u0 + 400, u1 - 200, 800):
            for y in (250, 800) if h > 1000 else (250,):
                if axe == "x":
                    pts = [(fixe, y, u - 120), (fixe, y, u + 120), (fixe, y + 220, u + 120), (fixe, y + 220, u - 120)]
                else:
                    pts = [(u - 120, y, fixe), (u + 120, y, fixe), (u + 120, y + 220, fixe), (u - 120, y + 220, fixe)]
                q.append(Quad(pts, n, S("projecteur") if (u // 800) % 3 == 0 else R("bois"), solide=False,
                              sombre=(u // 800) % 3 != 0))
    return q


def rue_des_loges(z):
    A = S("asphalte")
    z.quads += dalles(-9500, -4000, -10000, -7000, 0, A, pas=2000)
    z.quads += dalles(-9500, -6500, -7000, P3[2], 0, A, pas=2000)
    x0, x1, z0, z1, h = LOGES_NORD
    z.quads += batiment(x0, x1, z0, z1, h, "v_crepi_jaune", [("z", z1, (0, 0, 1), -9500, -4000)])
    x0, x1, z0, z1, h = LOGES_OUEST
    for k, za in enumerate(range(z0, z1, 2250)):
        coul = ("v_crepi_rose", "v_crepi_bleu", "v_crepi_vert", "v_crepi_jaune")[k % 4]
        z.quads += batiment(x0, x1, za, za + 2250, h + 150 * (k % 2), coul, [("x", x1, (1, 0, 0), za, za + 2250)])
    for k, (a, b, c, d, hh) in enumerate(MAGASIN):
        fen = [("x", a, (-1, 0, 0), c, d), ("z", c, (0, 0, -1), a, b)] if k == 0 else []
        z.quads += batiment(a, b, c, d, hh, S("tole"), fen)
    # l'enseigne du magasin des accessoires
    z.quads += non_solide(bloc(-6560, -6500, 1000, 1400, -4800, -3200, S("affiche")))
    # les caisses le long du magasin, pour monter sur son toit
    marches = [(-7000, -6500, -4500, -4100, 250), (-7000, -6500, -4100, -3700, 550),
               (-6900, -6500, -3700, -3300, 850), (-6900, -6500, -3300, -2900, 1150),
               (-6900, -6500, -2900, -2500, 1400)]
    for (a, b, c, d, y) in marches:
        z.quads += caisse(a, b, c, d, 0, y)
    rouge(z, -5200, MAGASIN[0][4] + 80, -4000)                            # rouge 6 : sur le toit du magasin
    cercle_pieces(z, -5200, MAGASIN[0][4] + 60, -4000, 500, 6)
    # le camion des costumes (cabine au sud), des portants de costumes
    a, b, c, d, hh = CAMION
    z.quads += bloc(a, b, 0, hh, c, d, S("toit"), tex_cote="v_crepi_bleu")
    z.quads += bloc(a + 100, b - 100, 0, 450, d, d + 500, S("toit"), tex_cote=S("tole"))
    z.quads += caisse(b, b + 300, d - 400, d, 0, 350)
    ligne_pieces(z, ((a + b) / 2, hh + 60, c + 200), ((a + b) / 2, hh + 60, d - 200), 3)
    for (x, zz) in ((-8800, -6000), (-8800, -4800), (-7200, -3000), (-5600, -9600)):
        z.quads += non_solide(poutre((x - 300, 900, zz), (x + 300, 900, zz), 20, R("pied"), bouts=True))
        for dx in (-300, 300):
            z.quads += non_solide(poutre((x + dx, 0, zz), (x + dx, 900, zz), 20, R("pied"), bouts=True))
        for i, coul in enumerate(("f_toile_rouge", "f_toile_bleue", "v_crepi_vert", S("velours"))):
            xc = x - 220 + i * 140
            z.quads += non_solide(bloc(xc - 50, xc + 50, 300, 880, zz - 20, zz + 20, coul))
    # le château d'eau du studio (décor)
    for (dx, dz) in ((-250, -250), (250, -250), (-250, 250), (250, 250)):
        z.quads += non_solide(poutre((-8700 + dx, 0, -9300 + dz), (-8700 + dx * 0.6, 1800, -9300 + dz * 0.6), 40, R("bois"), bouts=True))
    z.quads += non_solide(prisme(-8700, -9300, 350, 1800, 2400, R("bois"), n=10, dessous=True))
    z.quads += non_solide(tronc(-8700, -9300, 380, 10, 2400, 2700, R("tuiles"), n=10))
    z.quads += non_solide(rect("y", 2399, -9080, -8320, -9680, -8920, (0, -1, 0), R("tuiles")))
    # les pièces de la rue
    ligne_pieces(z, (-4500, 60, -7400), (-7800, 60, -7400), 5)
    ligne_pieces(z, (-8000, 60, -7200), (-8000, 60, -1800), 6)
    toad(z, -8400, 0, -5300, 126, 90)                                     # l'actrice, devant sa loge
    goomba(z, -6000, -8800)
    goomba(z, -8000, -5600)
    goomba(z, -7400, -2600)
    bobomb(z, -5000, -9200)


# ---------------------------------------------------------------------------
# 6. Le plateau 3 : le Château de façade, la trappe et les dessous
# ---------------------------------------------------------------------------
def plateau_3(z):
    x0, x1, z0, z1, h = P3
    hangar(z, x0, x1, z0, z1, h, {"N": [PORTE_P3_NORD], "E": [RIDEAU]}, y_bas=-2600, trous_sol=[TRAPPE])
    C = S("chateau")
    # la façade : face peinte à l'est, envers à l'ouest ; des créneaux ; une porte et des fenêtres peintes
    fa, fb = FACADE_X
    za, zb = FACADE_Z
    for (u0, u1) in ((za, DONJON[2]), (DONJON[3], zb)):
        q = bloc(fa, fb, 0, H_FACADE, u0, u1, S("envers"))
        q = [qq for qq in q if qq.normale != (1, 0, 0)] + rect("x", fb, u0, u1, 0, H_FACADE, (1, 0, 0), C)
        z.quads += q
        for u in range(u0, u1 - 150, 300):
            z.quads += bloc(fa, fb, H_FACADE, H_FACADE + 160, u, u + 150, C)
    dx0, dx1, dz0, dz1, dh = DONJON
    q = bloc(dx0, dx1, 0, dh, dz0, dz1, C, tex_cote=C)
    q = [qq for qq in q if qq.normale != (-1, 0, 0)] + rect("x", dx0, dz0, dz1, 0, dh, (-1, 0, 0), S("envers"))
    z.quads += q
    for u in range(dz0, dz1 - 100, 250):
        z.quads += bloc(dx1 - 80, dx1, dh, dh + 180, u, u + 125, C)
    for (u, y, l, hh) in ((2300, 0, 360, 700), (900, 900, 200, 280), (3700, 900, 200, 280), (2300, 1800, 160, 300),
                          (2300, 2500, 160, 300)):
        z.quads.append(Quad([(dx1 + 2 if dz0 <= u <= dz1 else fb + 2, y, u - l // 2),
                             (dx1 + 2 if dz0 <= u <= dz1 else fb + 2, y, u + l // 2),
                             (dx1 + 2 if dz0 <= u <= dz1 else fb + 2, y + hh, u + l // 2),
                             (dx1 + 2 if dz0 <= u <= dz1 else fb + 2, y + hh, u - l // 2)], (1, 0, 0), R("bois"),
                            solide=False, sombre=True))
    # derrière le donjon : le contrefort de planches (la cheminée de 400, pour monter de mur en mur)
    ca, cb = CONTREFORT
    z.quads += bloc(ca, cb, 0, dh - 200, dz0, dz1, S("envers"))
    for y in (700, 1300, 1900, 2500):
        piece_j(z, (cb + dx0) / 2, y, (dz0 + dz1) / 2)
    etoile(z, 3, (dx0 + dx1) / 2, dh + 220, (dz0 + dz1) / 2)             # Le donjon de façade
    # des jambes de force derrière la façade (décor)
    for u in range(za + 300, zb, 900):
        if dz0 - 150 < u < dz1 + 150:
            continue
        z.quads += non_solide(poutre((fa - 5, H_FACADE - 200, u), (fa - 900, 0, u), 50, R("bois"), bouts=True))
    # le balcon peint (rouge 8) et les caisses pour y monter
    a, b, c, d, y = BALCON
    z.quads += bloc(a, b, y - 50, y, c, d, C, dessous=True)
    rouge(z, (a + b) / 2, y + 80, (c + d) / 2)                            # rouge 8 : le balcon
    for k, yy in enumerate((350, 700, 1050)):
        z.quads += caisse(-9500 + 350 * (2 - k), -9150 + 350 * (2 - k), 1100, 1450, 0, yy)
    # le levier du rideau de fer (une attaque au sol dessus)
    lx, lz = LEVIER
    z.quads += bloc(lx - 150, lx + 150, 0, 120, lz - 150, lz + 150, R("pied"))
    z.quads += non_solide(bloc(lx - 20, lx + 20, 120, 500, lz - 20, lz + 20, R("pied")))
    z.quads += non_solide(prisme(lx, lz, 60, 500, 600, "f_toile_rouge", n=8, dessous=True))
    DONNEES["levier"] = (lx, 120, lz)
    DONNEES["rideau"] = {"x": P3[1] - EP // 2, "z0": RIDEAU[0], "z1": RIDEAU[1], "h": RIDEAU[3]}
    # le trou du souffleur, devant la trappe
    for (a, b, c, d) in ((-7460, -7430, 3040, 3560), (-6970, -6940, 3040, 3560), (-7430, -6970, 3040, 3070),
                         (-7430, -6970, 3530, 3560)):
        z.quads += non_solide(bloc(a, b, 0, 160, c, d, S("velours")))
    # projecteurs, pièces
    z.quads += projecteur(-5200, 0, 400, -60, 1300)
    z.quads += projecteur(-5200, 0, 4000, -120, 1300)
    ligne_pieces(z, (-8000, 60, -500), (-8000, 60, 1200), 4)
    ligne_pieces(z, (-6000, 60, 4900), (-8500, 60, 4900), 4)
    toad(z, -7200, 0, 3300, 127, 180)                                     # le souffleur, dans son trou
    goomba(z, -6200, 1800)
    goomba(z, -8600, 3200)
    dessous(z)


def dessous(z):
    """Les dessous de la scène : des machines au-dessus du vide (les contrepoids, le monte-charge et la
    plaque tournante sont des objets du Lua)."""
    x0, x1, z0, z1 = DESSOUS
    P = S("envers")
    # le plafond (le dessous du plancher, percé de la trappe), les murs
    z.quads += surface_trouee("y", Y_PLAFOND_DESSOUS, x0, x1, z0, z1, (0, -1, 0), S("plancher"), [TRAPPE])
    a, b, c, d = TRAPPE
    for (axe, fixe, u0, u1, n) in (("x", a, c, d, (1, 0, 0)), ("x", b, c, d, (-1, 0, 0)),
                                   ("z", c, a, b, (0, 0, 1)), ("z", d, a, b, (0, 0, -1))):
        z.quads += rect(axe, fixe, u0, u1, Y_PLAFOND_DESSOUS, 0, n, S("plancher"))
    z.quads += rect("x", x0, z0, z1, -2600, Y_PLAFOND_DESSOUS, (1, 0, 0), P)
    z.quads += rect("x", x1, z0, z1, -2600, Y_PLAFOND_DESSOUS, (-1, 0, 0), P)
    z.quads += rect("z", z0, x0, x1, -2600, Y_PLAFOND_DESSOUS, (0, 0, 1), P)
    z.quads += rect("z", z1, x0, x1, -2600, Y_PLAFOND_DESSOUS, (0, 0, -1), P)
    # des poutres du plancher (décor) et les chaînes des contrepoids
    for xx in range(x0 + 500, x1, 1000):
        z.quads += non_solide(bloc(xx - 40, xx + 40, -260, Y_PLAFOND_DESSOUS, z0, z1, R("bois"), dessous=True))
    for (a, b, c, d, y) in DESSOUS_FIXES:
        z.quads += plateforme(a, b, c, d, y, R("bois"))
        z.quads += non_solide(bloc((a + b) // 2 - 20, (a + b) // 2 + 20, y, Y_PLAFOND_DESSOUS, (c + d) // 2 - 20,
                                   (c + d) // 2 + 20, S("grille")))
    # les pièces : le long du chemin
    ligne_pieces(z, (-7200, -730, 2900), (-7200, -730, 3400), 2)
    cercle_pieces(z, -8200, -730, 3850, 220, 3)
    ligne_pieces(z, (-8200, TOURNANTE[1] + 80, 3200), (-8200, TOURNANTE[1] + 80, 1600), 3)
    cercle_pieces(z, -8200, -830, 950, 220, 3)
    ligne_pieces(z, (-5500, -730, 1500), (-5500, -730, 2500), 3)
    rouge(z, CONTREPOIDS[1][0], CONTREPOIDS[1][3] + 120, CONTREPOIDS[1][1])   # rouge 7 : au-dessus d'un contrepoids
    etoile(z, 4, -5500, -600, 3000)                                       # Les dessous de la scène
    DONNEES["trappe"] = {"x0": TRAPPE[0], "x1": TRAPPE[1], "z0": TRAPPE[2], "z1": TRAPPE[3]}
    DONNEES["monte_charge"] = MONTE_CHARGE
    DONNEES["contrepoids"] = CONTREPOIDS
    DONNEES["tournante"] = TOURNANTE
    DONNEES["dessous"] = {"x0": x0, "x1": x1, "z0": z0, "z1": z1}


# ---------------------------------------------------------------------------
# La zone
# ---------------------------------------------------------------------------
def zone():
    z = Zone(1, spawn=ARRIVEE, noeud_test=0x0A, warps_defaut=False, terrain="TERRAIN_STONE",
             musique="SEQ_LEVEL_SLIDE", fond="BACKGROUND_PURPLE_SKY",
             ambiante=(0x70, 0x6C, 0x80), diffuse=(0xFF, 0xF4, 0xE0))
    z.lointain = 32000
    n = numero("LEVEL_COULISSES")
    z.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x1E, WARP_NO_CHECKPOINT)," % n,      # (vrai niveau : le Lua
                "WARP_NODE(0xF1, %s, 0x01, 0x1F, WARP_NO_CHECKPOINT)," % n]      # renvoie au théâtre)
    enceinte(z)
    allee(z)
    plateau_1(z)
    ravin(z)
    plateau_2(z)
    rue_des_loges(z)
    plateau_3(z)
    return z


# ---------------------------------------------------------------------------
# Les acteurs
# ---------------------------------------------------------------------------
def acteur(nom, quads, rayon=600):
    dossier = os.path.join(G.DOSSIER_MOD, "actors", nom)
    os.makedirs(dossier, exist_ok=True)
    for t in sorted({q.texture for q in quads if q.texture.startswith("act_")}):
        base = t[len("act_"):]
        src = {"r_": "route", "s_": "coulisses", "n_": "nuit", "f_": "fete"}[base[:2]]
        shutil.copyfile(os.path.join(G.DOSSIER_MOD, "levels", src, base + ".rgba16.png"),
                        os.path.join(dossier, base + ".rgba16.png"))
        G.TEXTURES_ACTEURS[t] = (nom, base + ".rgba16", 64, 64)
        G.TAILLES_TEX.setdefault(t, (64, 64))
    ecrire_acteur(nom, quads, rayon)


def acteurs_coulisses():
    Gr = "act_s_grille"
    # la grue de caméra : origine au pivot (en haut du mât) ; le bras, le contrepoids, la nacelle
    r = R_GRUE
    q = non_solide(bloc(-120, 120, 0, 120, -120, 120, "act_s_toit", dessous=True))
    q += non_solide(poutre((0, 120, 0), (r, 340, 0), 70, "act_s_toit"))
    q += non_solide(poutre((0, 120, 0), (-600, 160, 0), 70, "act_s_toit"))
    q += non_solide(bloc(-800, -600, 40, 280, -150, 150, "act_s_caisse", dessous=True))
    q += bloc(r - 200, r + 200, 340, 400, -200, 200, Gr, dessous=True, tex_cote="act_s_toit")
    for (dx, dz) in ((-190, -190), (180, -190), (-190, 180), (180, 180)):
        q += non_solide(bloc(r + dx, r + dx + 10, 400, 560, dz, dz + 10, "act_s_toit"))
    q += non_solide(camera_film_acteur(r + 120, 400, 0))
    acteur("grue_camera", q, rayon=1600)
    # la plaque tournante des dessous : une barre de 1 300 x 260
    acteur("plaque_tournante", bloc(-800, 800, -60, 0, -130, 130, "act_r_bois", dessous=True), rayon=1000)
    # un contrepoids (caillebotis, chaînes)
    q = bloc(-200, 200, -100, 0, -200, 200, Gr, dessous=True, tex_cote="act_s_toit")
    for dx in (-150, 150):
        q += non_solide(bloc(dx - 10, dx + 10, 0, 1400, -10, 10, "act_s_toit"))
    acteur("contrepoids", q, rayon=1600)
    # le monte-charge (sous la trappe)
    q = bloc(-190, 190, -80, 0, -190, 190, "act_s_plancher", dessous=True, tex_cote="act_s_toit")
    for (dx, dz) in ((-185, -185), (175, -185), (-185, 175), (175, 175)):
        q += non_solide(bloc(dx, dx + 10, -1200, -80, dz, dz + 10, "act_s_toit"))
    acteur("monte_charge", q, rayon=1600)
    # les décors suspendus (disques de carton, et leurs cordes jusqu'au toit)
    for (nom, x, zz, rr, y) in SUSPENDUS:
        tex = {"soleil": "act_n_soleil", "lune": "act_n_lune", "petit_nuage": "act_n_nuage_blanc"}[nom]
        q = prisme(0, 0, rr, -60, 0, tex, n=12, dessous=True)
        if nom == "soleil":
            for i in range(8):
                a = 2 * math.pi * i / 8
                q += non_solide(poutre((int(rr * math.cos(a)), -30, int(rr * math.sin(a))),
                                       (int((rr + 110) * math.cos(a)), -30, int((rr + 110) * math.sin(a))), 40,
                                       "act_n_soleil"))
        for dx in (-rr // 2, rr // 2):
            q += non_solide(bloc(dx - 8, dx + 8, 0, 3000, -8, 8, "act_r_pied"))
        acteur("suspendu_" + nom, q, rayon=3500)
    # le rideau de fer (dans le mur est du plateau 3)
    a, b = RIDEAU[0], RIDEAU[1]
    l = (b - a) // 2
    acteur("rideau_fer", bloc(-40, 40, 0, RIDEAU[3], -l, l, "act_s_toit", tex_cote="act_s_toit"), rayon=1200)
    # la trappe de la scène : charnière au nord (origine), la planche vers le sud
    a, b, c, d = TRAPPE
    q = bloc(-(b - a) // 2, (b - a) // 2, -40, 0, 0, d - c, "act_s_plancher", dessous=True, tex_cote="act_s_plancher")
    acteur("trappe_scene", q, rayon=600)
    # la marque de tournage (un rond de lumière et sa croix), et le bâton du clap
    q = non_solide(prisme(0, 0, 150, 0, 4, "act_s_marque", n=12, image_dessus=True))
    faisceau = non_solide(tronc(0, 0, 150, 120, 4, 2000, "act_s_projecteur", n=12, solide=False))
    for f in faisceau:
        f.transparent = 90
    q += faisceau
    acteur("marque_prise", q, rayon=2500)
    cx, cz, dx, dz, ch = CLAP
    acteur("clap_baton", non_solide(bloc(0, 2 * dx, 0, 60, -dz, dz, "act_s_clap", dessous=True)), rayon=900)


def camera_film_acteur(x, y, zz):
    q = bloc(x - 70, x + 70, y, y + 130, zz - 120, zz + 120, "act_s_toit", dessous=True)
    q += prisme(x + 110, zz, 40, y + 30, y + 100, "act_s_toit", n=8)
    for dz in (-70, 70):
        q += prisme(x, zz + dz, 70, y + 130, y + 270, "act_s_toit", n=8, dessous=True)
    return q


def ecrire_donnees():
    def lua(v):
        if isinstance(v, dict):
            return "{ " + ", ".join("%s = %s" % (k, lua(x)) for k, x in v.items()) + " }"
        if isinstance(v, (list, tuple)):
            return "{ " + ", ".join(lua(x) for x in v) + " }"
        if isinstance(v, float):
            return "%g" % v
        if isinstance(v, str):
            return '"%s"' % v
        if isinstance(v, bool):
            return "true" if v else "false"
        return str(v)
    DONNEES["arrivee"] = ARRIVEE
    DONNEES["mort"] = MORT
    DONNEES["sommet"] = SOMMET
    DONNEES["plateaux"] = {"p1": P1, "p2": P2, "p3": P3, "allee": ALLEE, "ravin": RAVIN}
    lignes = ["-- Généré par outils/aventure_coulisses.py : ne pas modifier à la main.",
              "-- Les Coulisses : positions utiles au Lua (voyage_studio.lua).",
              "COULISSES_DONNEES = {"]
    for k in sorted(DONNEES):
        lignes.append("    %s = %s," % (k, lua(DONNEES[k])))
    lignes.append("    etoiles = {")
    for idx in sorted(ETOILES):
        lignes.append("        [%d] = %s," % (idx, lua(ETOILES[idx])))
    lignes.append("    },")
    lignes.append("}")
    G._ecrire(os.path.join(G.DOSSIER_MOD, "donnees_coulisses.lua"), "\n".join(lignes) + "\n")


def coulisses():
    ETOILES.clear()
    DONNEES.clear()
    z = zone()
    # le vide (ravin, dessous de la scène) : un sol invisible et mortel tout au fond, en dalles. Sans
    # sol du tout, le moteur prendrait le vide pour un mur (Mario ne pourrait pas y tomber).
    for x in range(-12000, 6000, 6000):
        for zz in range(-13000, 11000, 6000):
            z.quads += G.vide_mortel(x, x + 6000, zz, min(zz + 6000, 11000), y=-4500)
    z.quads = decouper(z.quads)
    ecrire_niveau("coulisses", "LEVEL_COULISSES", [z])
    acteurs_coulisses()
    # (les étoiles données par le Lua : la dernière prise, les 100 pièces ; celle des pièces rouges sort
    # de l'étoile cachée du jeu, au-dessus du fauteuil du réalisateur)
    ETOILES[2] = (SOMMET[0], SOMMET[1] + 250, SOMMET[2])
    ETOILES[5] = DONNEES["fauteuil"]
    ecrire_donnees()
    n = sum(1 for o in z.objets if "YELLOW_COIN" in o)
    print("Les Coulisses : %d pièces jaunes, %d rouges" % (n, sum(1 for o in z.objets if "RED_COIN" in o)))


if __name__ == "__main__":
    coulisses()
