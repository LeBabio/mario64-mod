#!/usr/bin/env python3
"""
Les Deux Époques : le 4e tableau de la mairie de Bourg-Champignon (niveau 64, 2 zones).

Le Val d'Antan, à deux époques, aux mêmes coordonnées (voir docs/trois_epoques_conception.md) :
  zone 1 : Autrefois (grand soleil ; la tour en construction, la rivière et le lac pleins d'eau) ;
  zone 2 : Aujourd'hui, cent ans plus tard (soir doré ; la tour en ruine, tout est à sec).
Les sabliers (une attaque au sol dessus) font passer d'une époque à l'autre, au même endroit :
chacun a un point d'arrivée (noeud 0x20 + k) à la même place dans les deux zones.

  - la place (au sud) : l'arrivée, le cadran solaire, la capsule de l'apprenti, le puits ;
  - la rivière (d'ouest en est) et son pont, jusqu'au lac (à l'est) et sa grotte (au nord du lac) ;
  - la tour (au nord, sur sa colline) ; le jardin (au sud-ouest) ; le gouffre (au sud-est).
Les positions utiles au Lua (voyage_epoques.lua) sont écrites dans donnees_epoques.lua.
Repère : le nord est vers les z négatifs.
"""

import math
import os
import shutil

import generer_salle as G
from generer_salle import (Quad, Zone, rect, bloc, prisme, obj, dalles, rampe, surface_trouee, relief,
                           ecrire_niveau, ecrire_acteur, numero, TEX)
from aventure_route import R, non_solide, decouper, maison
from aventure_fete import tronc, poutre
import aventure_village  # noqa: F401  (les textures v_ : le cadran)

TEXTURES_EPOQUES = ["pierre_neuve", "pierre_ruine", "lierre", "dalles_neuves", "dalles_fendues", "herbe_fanee",
                    "terre_craquelee", "vase", "potager", "sable", "verre"]
for _n in TEXTURES_EPOQUES:
    G.TEXTURES_PERSO["e_" + _n] = ("levels/epoques/e_%s.rgba16" % _n, 64, 64)
    G.TAILLES_TEX["e_" + _n] = (64, 64)
    G.TAILLES_TEX["act_e_" + _n] = (64, 64)

G.NUMEROS["LEVEL_EPOQUES"] = 64


def E(nom):
    return "e_" + nom


ETOILES = {}
DONNEES = {}
AUTREFOIS, AUJOURDHUI = 1, 2

# ---------------------------------------------------------------------------
# Le plan
# ---------------------------------------------------------------------------
BORD = 7500                              # murs invisibles à ±BORD
TC = (-500, -3800)                       # la tour (centre)
COLLINE = (1300, 2800, 600)              # rayon du sommet plat, rayon du pied, hauteur
R_TOUR = 600
RIVIERE = (-6000, 2500, 1000, 2000)      # x0, x1, z0, z1
FOND_RIVIERE = -800
LAC = (2500, 5500, -1600, 2600)
FOND_LAC = -1400
EAU = -150                               # surface de la rivière et du lac (autrefois)
MASSIF = (5500, BORD, -1600, 2600, 3000)  # le rocher de la cascade (x0, x1, z0, z1, hauteur)
GROTTE = (2800, 5400, -5400, -2600)      # la salle de la grotte
TUNNEL = (3700, 4300, -2600, LAC[2])     # de la paroi nord du lac à la grotte
PLAFOND_GROTTE, FOND_FOSSE, Z_FOSSE = -150, -2000, -4000
EAU_GROTTE = -800                        # autrefois : la grotte est noyée jusque-là (poche d'air au-dessus)
CORNICHE = (2900, 3500, GROTTE[2], -5050, -770)   # x0, x1, z0, z1, dessus
GOUFFRE = (2500, 6000, 3400, 6200)
FOND_GOUFFRE = -3000
PLACE = (-1500, 1500, 3000, 5000)
CADRAN = (0, 4000)
PUITS = (-900, 4500)
TROU = (-750, -450, 3250, 3550)          # le trou de la capsule (autrefois)
JARDIN = (-5200, -3200, 3000, 5000)
PARCELLE = (-4500, -3900, 3700, 4300)
ARRIVEE = (0, 0, 5700, 180)
MORT = -2400                             # en dessous : tombé dans le gouffre (le Lua tue Mario)

# Le gouffre : bornes (aux deux époques, avec un sablier), piliers (aujourd'hui), passerelles (autrefois)
BORNES = [(3320, 0, 4700), (4600, 450, 4100), (5450, 900, 5100)]
PILIERS_A = [(2870, 0, 4700), (4980, 600, 4350), (5250, 750, 4700)]
PASSERELLES_E = [(3760, 150, 4450), (4160, 300, 4200), (5150, 1050, 5450), (4750, 1200, 5650)]
ILOT = (4250, 1350, 5800, 350)

# Les sabliers : (x, dessus, z). La place, la tour, la corniche de la grotte, les 3 bornes, le jardin,
# le nord de la rivière.
SABLIERS = [(800, 100, 4000), (TC[0] + 875, 3000, TC[1]), (3200, CORNICHE[4], -5225)] + \
           [(x, y, z) for (x, y, z) in BORNES] + [(-2400, 100, 4000), (1800, 100, -1500)]
# (les sabliers posés au sol ont un socle de 100 ; les autres sont sur une plateforme)
SOCLES = {0, 6, 7}

# La tour : échafaudages (autrefois) en spirale carrée autour de la tour, deux tours complètes
ECHAF_R0, ECHAF_R1 = 650, 1000           # la bande des planches autour de la tour
MARCHE = 300                             # montée par côté
BALCON = 600 + 7 * MARCHE + 150         # le sablier de la tour : en haut des échafaudages / sur le balcon
PAS_PIERRES = 180                        # aujourd'hui : 7 pierres en saillie, puis le sommet
H_TOUR_E, H_TOUR_A = 1800, BALCON + 8 * PAS_PIERRES


def _lisse(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def hauteur(x, z):
    h = 0.0
    r0, r1, hc = COLLINE
    d = math.hypot(x - TC[0], z - TC[1])
    if d < r1:
        h = max(h, hc * _lisse((r1 - d) / (r1 - r0)))
    e = max(abs(x) - 6200, -z - 6200, z - 6600)
    if e > 0:
        t = _lisse(e / 1300)
        h = max(h, 3500 * t + 220 * t * math.sin(x / 700.0) * math.cos(z / 800.0))
    return h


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
    DONNEES.setdefault("rouges", []).append((z.index, int(x), int(y), int(zz)))


def toad(z, x, y, zz, dialogue, angle):
    z.objets.append(obj("E_MODEL_TOAD", int(x), int(y), int(zz), "bhvToadMessage", dialogue << 24, angle))


def goomba(z, x, zz, y=0):
    z.objets.append(obj("E_MODEL_GOOMBA", int(x), int(y), int(zz), "bhvGoomba"))


def eau(z, x0, x1, z0, z1, y):
    """Une surface d'eau (vue des deux côtés) et sa boîte d'eau."""
    for ny in (1, -1):
        for xa in range(x0, x1, 2500):
            for za in range(z0, z1, 2500):
                xb, zb = min(xa + 2500, x1), min(za + 2500, z1)
                z.quads.append(Quad([(xa, y, za), (xb, y, za), (xb, y, zb), (xa, y, zb)], (0, ny, 0), TEX["eau"],
                                    solide=False, transparent=True))
    z.eaux.append((x0, z0, x1, z1, y))


def sablier_socle(z, k, ep):
    """Le socle d'un sablier posé au sol : un disque de pierre, dessus de sable doré."""
    x, y, zz = SABLIERS[k]
    z.quads += prisme(x, zz, 220, y - 100, y, E("sable"), cote=R("or"), n=12)


def colonne(x, zz, r, y0, y1, dessus, cote, n=12):
    return prisme(x, zz, r, y0, y1, dessus, cote=cote, n=n, dessous=True)


# ---------------------------------------------------------------------------
# Le terrain (commun aux deux époques, textures de l'époque)
# ---------------------------------------------------------------------------
def terrain(z, ep):
    herbe = R("herbe") if ep == AUTREFOIS else E("herbe_fanee")
    xs = sorted(set(range(-BORD, BORD + 1, 500)) | {PARCELLE[0], PARCELLE[1]})
    zs = sorted(set(range(-BORD, BORD + 1, 500)) | {LAC[2], LAC[3], GOUFFRE[2], GOUFFRE[3],
                                                    PARCELLE[2], PARCELLE[3]})

    def garder(cx, cz):
        for r in (RIVIERE, LAC, MASSIF[:4], GOUFFRE, PLACE, PARCELLE):
            if dans(cx, cz, r):
                return False
        return True
    z.quads += relief(xs, zs, hauteur, garder, herbe, raide=R("falaise"), seuil=0.7)
    # Murs invisibles au bord de la carte
    B = BORD
    for (pts, n) in ((((-B, -500, -B), (-B, -500, B), (-B, 9000, B), (-B, 9000, -B)), (1, 0, 0)),
                     (((B, -500, -B), (B, -500, B), (B, 9000, B), (B, 9000, -B)), (-1, 0, 0)),
                     (((-B, -500, B), (B, -500, B), (B, 9000, B), (-B, 9000, B)), (0, 0, -1)),
                     (((-B, -500, -B), (B, -500, -B), (B, 9000, -B), (-B, 9000, -B)), (0, 0, 1))):
        z.quads.append(Quad(list(pts), n, herbe, visible=False))


def place(z, ep):
    """La place : dallage, cadran solaire, puits ; autrefois le trou de la capsule."""
    x0, x1, z0, z1 = PLACE
    dal = E("dalles_neuves") if ep == AUTREFOIS else E("dalles_fendues")
    pierre = E("pierre_neuve") if ep == AUTREFOIS else E("pierre_ruine")
    trous = [(TROU[0], TROU[1], TROU[2], TROU[3])] if ep == AUTREFOIS else []
    z.quads += surface_trouee("y", 0, x0, x1, z0, z1, (0, 1, 0), dal, trous)
    if ep == AUTREFOIS:
        # le trou de la capsule : 250 de profondeur, un petit coffre au fond
        a, b, c, d = TROU
        P = -250
        z.quads += rect("x", a, c, d, P, 0, (1, 0, 0), pierre) + rect("x", b, c, d, P, 0, (-1, 0, 0), pierre)
        z.quads += rect("z", c, a, b, P, 0, (0, 0, 1), pierre) + rect("z", d, a, b, P, 0, (0, 0, -1), pierre)
        z.quads += rect("y", P, a, b, c, d, (0, 1, 0), R("chemin"))
        z.quads += bloc(a + 90, b - 90, P, P + 90, c + 100, d - 100, R("bois"))
        DONNEES["capsule"] = {"x": (a + b) // 2, "z": (c + d) // 2, "dalle_x": b + 150, "demi": (b - a) // 2}
    # le cadran solaire : un socle rond, un style (l'aiguille) doré
    cx, cz = CADRAN
    z.quads += prisme(cx, cz, 300, 0, 120, pierre, n=16)
    z.quads += prisme(cx, cz, 240, 120, 160, "v_cadran" if ep == AUTREFOIS else pierre, cote=pierre, n=16)
    z.quads += poutre((cx, 160, cz + 180), (cx, 380, cz - 60), 24, R("or"), solide=False, bouts=True)
    # le puits
    px, pz = PUITS
    z.quads += prisme(px, pz, 230, 0, 220, pierre, n=12)
    if ep == AUTREFOIS:
        for dx in (-200, 200):
            z.quads += non_solide(bloc(px + dx - 15, px + dx + 15, 220, 520, pz - 15, pz + 15, R("bois")))
        z.quads += non_solide(bloc(px - 230, px + 230, 520, 560, pz - 150, pz + 150, R("tuiles")))
    # lampadaires aux coins (aujourd'hui : penchés, éteints... on les laisse droits)
    for (lx, lz) in ((x0 + 150, z0 + 150), (x1 - 150, z0 + 150), (x0 + 150, z1 - 150), (x1 - 150, z1 - 150)):
        z.quads += prisme(lx, lz, 40, 0, 600, R("pied"), n=8)
        if ep == AUTREFOIS:
            z.quads += non_solide(bloc(lx - 70, lx + 70, 600, 720, lz - 70, lz + 70, "f_ampoules"))
    # le banc (aujourd'hui, celui du vieux Toad ; autrefois, il est neuf)
    z.quads += bloc(450, 950, 0, 120, 3150, 3300, R("bois"))


def riviere(z, ep):
    x0, x1, z0, z1 = RIVIERE
    F = FOND_RIVIERE
    berge = E("pierre_neuve") if ep == AUTREFOIS else E("pierre_ruine")
    fond = E("vase") if ep == AUTREFOIS else E("terre_craquelee")
    z.quads += dalles(x0, x1, z0, z1, F, fond, pas=2500)
    z.quads += rect("z", z0, x0, x1, F, 0, (0, 0, 1), berge)
    z.quads += rect("z", z1, x0, x1, F, 0, (0, 0, -1), berge)
    z.quads += rect("x", x0, z0, z1, F, 0, (1, 0, 0), berge)
    # deux rampes de pierre le long des berges (autrefois : un lavoir ; aujourd'hui : pour sortir du lit)
    z.quads += rampe(-3000, -1400, z0, z0 + 300, 0, F, "x", berge, berge, epaisseur=-F)
    z.quads += rampe(1000, 2400, z1 - 300, z1, F, 0, "x", berge, berge, epaisseur=-F)
    # le pont (au milieu), en dos d'âne
    neuf = ep == AUTREFOIS
    P = E("pierre_neuve") if neuf else E("pierre_ruine")
    if neuf:
        z.quads += rampe(-300, 300, z0, 1500, 0, 200, "z", R("paves"), P, epaisseur=150)
        z.quads += rampe(-300, 300, 1500, z1, 200, 0, "z", R("paves"), P, epaisseur=150)
        for (xa, xb) in ((-300, -240), (240, 300)):
            # les parapets, posés sur le tablier (sans face du dessous : elle serait collée au tablier)
            for q in rampe(xa, xb, z0, 1500, 110, 310, "z", P, P, epaisseur=110) + \
                    rampe(xa, xb, 1500, z1, 310, 110, "z", P, P, epaisseur=110):
                if q.normale[1] > -0.5:
                    z.quads.append(q)
        z.quads += bloc(-220, 220, F, 50, 1400, 1600, P)
    else:
        # aujourd'hui : l'arche du milieu s'est effondrée ; ses pierres sont dans le lit à sec
        z.quads += rampe(-300, 300, z0, 1350, 0, 140, "z", R("paves"), P, epaisseur=150)
        z.quads += rampe(-300, 300, 1650, z1, 140, 0, "z", R("paves"), P, epaisseur=150)
        z.quads += bloc(-220, 220, F, -350, 1400, 1600, P)
        for (bx, bz, s) in ((-420, 1250, 160), (380, 1700, 130), (100, 1820, 110), (-150, 1150, 120)):
            z.quads += bloc(bx - s, bx + s, F, F + s, bz - s, bz + s, P)
    if ep == AUTREFOIS:
        eau(z, x0, x1, z0, z1, EAU)


def lac(z, ep):
    x0, x1, z0, z1 = LAC
    F = FOND_LAC
    paroi = R("falaise")
    fond = E("vase") if ep == AUTREFOIS else E("terre_craquelee")
    z.quads += dalles(x0, x1, z0, z1, F, fond, pas=2500)
    t0, t1 = TUNNEL[0], TUNNEL[1]
    # la paroi nord, percée de l'entrée de la grotte
    z.quads += surface_trouee("z", z0, x0, x1, F, 0, (0, 0, 1), paroi, [(t0, t1, F, -800)])
    z.quads += rect("z", z1, x0, x1, F, 0, (0, 0, -1), paroi)
    # à l'ouest : la rivière arrive (marche de 600 entre son lit et le fond du lac)
    rz0, rz1 = RIVIERE[2], RIVIERE[3]
    z.quads += rect("x", x0, z0, rz0, F, 0, (1, 0, 0), paroi) + rect("x", x0, rz1, z1, F, 0, (1, 0, 0), paroi)
    z.quads += rect("x", x0, rz0, rz1, F, FOND_RIVIERE, (1, 0, 0), paroi)
    # la cale : une rampe le long de la rive sud, du fond du lac jusqu'à l'herbe
    z.quads += rampe(x0, x1 - 200, z1 - 500, z1, 0, F, "x", R("paves"), paroi, epaisseur=-F)
    # le rocher de la cascade (à l'est), haut de 3 000
    mx0, mx1, mz0, mz1, mh = MASSIF
    z.quads += bloc(mx0, mx1, F, mh, mz0, mz1, R("falaise"))
    if ep == AUTREFOIS:
        eau(z, x0, x1, z0, z1, EAU)
        # la cascade (décor)
        for zz in range(200, 1000, 400):
            z.quads.append(Quad([(mx0 - 6, EAU, zz), (mx0 - 6, EAU, zz + 400), (mx0 - 6, mh, zz + 400),
                                 (mx0 - 6, mh, zz)], (-1, 0, 0), TEX["eau"], solide=False, transparent=True))
        z.quads.append(Quad([(mx0, mh + 4, 200), (mx0, mh + 4, 1000), (mx0 + 600, mh + 4, 1000),
                             (mx0 + 600, mh + 4, 200)], (0, 1, 0), TEX["eau"], solide=False, transparent=True))


def grotte(z, ep):
    """La grotte, au nord du lac : un tunnel, une salle, une fosse au fond, la corniche du sablier.
    Autrefois noyée jusqu'à EAU_GROTTE ; aujourd'hui à sec, des stalagmites ont poussé dans la fosse."""
    R_ = TEX["roche_jeu"]
    F = FOND_LAC
    t0, t1, tz0, tz1 = TUNNEL
    gx0, gx1, gz0, gz1 = GROTTE
    P = PLAFOND_GROTTE
    # le tunnel
    z.quads += rect("y", F, t0, t1, tz0, tz1, (0, 1, 0), R_)
    z.quads += rect("y", -800, t0, t1, tz0, tz1, (0, -1, 0), R_)
    z.quads += rect("x", t0, tz0, tz1, F, -800, (1, 0, 0), R_) + rect("x", t1, tz0, tz1, F, -800, (-1, 0, 0), R_)
    # la salle : sol (devant la fosse), plafond, murs
    z.quads += rect("y", F, gx0, gx1, Z_FOSSE, gz1, (0, 1, 0), R_)
    z.quads += rect("y", P, gx0, gx1, gz0, gz1, (0, -1, 0), R_)
    z.quads += rect("x", gx0, gz0, gz1, FOND_FOSSE, P, (1, 0, 0), R_) + rect("x", gx1, gz0, gz1, FOND_FOSSE, P, (-1, 0, 0), R_)
    z.quads += rect("z", gz0, gx0, gx1, FOND_FOSSE, P, (0, 0, 1), R_)
    z.quads += surface_trouee("z", gz1, gx0, gx1, F, P, (0, 0, -1), R_, [(t0, t1, F, -800)])
    # la fosse (au nord), et sa rampe de sortie (à l'ouest)
    z.quads += rect("y", FOND_FOSSE, gx0, gx1, gz0, Z_FOSSE, (0, 1, 0), R_)
    z.quads += rect("z", Z_FOSSE, gx0 + 400, gx1, FOND_FOSSE, F, (0, 0, -1), R_)
    z.quads += rampe(gx0, gx0 + 400, -5000, Z_FOSSE, FOND_FOSSE, F, "z", R_, R_, epaisseur=600)
    # la corniche (le sablier), contre la paroi nord de la fosse
    cx0, cx1, cz0, cz1, cy = CORNICHE
    z.quads += bloc(cx0, cx1, FOND_FOSSE, cy, cz0, cz1, R_)
    if ep == AUJOURDHUI:
        # les stalagmites : en cent ans, elles ont poussé jusqu'en haut
        for (x, zz, y, r) in STALAGMITES:
            z.quads += tronc(x, zz, r + 90, r, FOND_FOSSE, y, R_, n=10)
            z.quads += prisme(x, zz, r, y - 1, y, R_, n=10)
    else:
        for (x, zz, y, r) in STALAGMITES:
            z.quads += tronc(x, zz, r + 60, 40, FOND_FOSSE, FOND_FOSSE + 250, R_, n=10)
        eau(z, gx0, gx1, gz0, gz1, EAU_GROTTE)
        z.eaux.append((t0, tz0, t1, tz1, EAU_GROTTE))


STALAGMITES = [(3800, -5000, -670, 150), (4250, -4800, -560, 150), (4700, -4650, -450, 150), (5150, -4500, -400, 190)]


def tour(z, ep):
    cx, cz = TC
    y0 = COLLINE[2]
    if ep == AUTREFOIS:
        P = E("pierre_neuve")
        z.quads += prisme(cx, cz, R_TOUR, y0 - 50, H_TOUR_E, P, n=16)
        # des blocs de pierre posés sur le chantier, la grue
        for (bx, bz) in ((cx - 1250, cz + 200), (cx - 1250, cz + 550), (cx + 1250, cz + 600)):
            yb = int(min(hauteur(bx + dx, bz + dz) for dx in (-120, 120) for dz in (-120, 120)))
            z.quads += bloc(bx - 120, bx + 120, yb - 40, yb + 160, bz - 120, bz + 120, P)
        gx, gz = cx - 1600, cz - 900
        z.quads += bloc(gx - 60, gx + 60, 0, 3600, gz - 60, gz + 60, R("bois"))
        z.quads += non_solide(poutre((gx - 400, 3550, gz), (gx + 1500, 3550, gz + 500), 60, R("bois"), bouts=True))
        z.quads += non_solide(bloc(gx + 1380, gx + 1400, 2600, 3550, gz + 450, gz + 470, R("pied")))
        echafaudages(z)
    else:
        z.quads += prisme(cx, cz, R_TOUR, y0 - 50, H_TOUR_A, E("pierre_ruine"), cote=E("lierre"), n=16)
        # les créneaux du sommet
        for i in range(4):
            a = math.pi / 4 + math.pi / 2 * i
            bx, bz = cx + 520 * math.cos(a), cz + 520 * math.sin(a)
            z.quads += bloc(int(bx - 70), int(bx + 70), H_TOUR_A, H_TOUR_A + 150, int(bz - 70), int(bz + 70),
                            E("pierre_ruine"))
        # les cadrans de l'horloge (arrêtée), sur les quatre faces
        for (nx, nz) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            fx, fz = cx + nx * (R_TOUR + 8), cz + nz * (R_TOUR + 8)
            if nx:
                pts = [(fx, 3500, fz - 230), (fx, 3500, fz + 230), (fx, 3960, fz + 230), (fx, 3960, fz - 230)]
                if nx < 0:
                    pts = [pts[1], pts[0], pts[3], pts[2]]
            else:
                pts = [(fx + 230, 3500, fz), (fx - 230, 3500, fz), (fx - 230, 3960, fz), (fx + 230, 3960, fz)]
                if nz < 0:
                    pts = [pts[1], pts[0], pts[3], pts[2]]
            z.quads.append(Quad(pts, (nx, 0, nz), "v_cadran", uv=[(0, 2048), (2048, 2048), (2048, 0), (0, 0)],
                                solide=False))
        # le balcon (à l'est), et les pierres en saillie qui montent en spirale jusqu'en haut
        bx = cx + R_TOUR
        z.quads += bloc(bx - 20, cx + 1100, BALCON - 150, BALCON, cz - 320, cz + 320, E("pierre_ruine"), dessous=True)
        for zz in (cz - 320, cz + 280):
            z.quads += bloc(cx + 650, cx + 1100, BALCON, BALCON + 140, zz, zz + 40, E("pierre_ruine"))
        for k, (x, y, zz) in enumerate(PIERRES_TOUR):
            z.quads += bloc(x - 140, x + 140, y - 90, y, zz - 140, zz + 140, E("pierre_ruine"), dessous=True)
        etoile(z, 0, cx, H_TOUR_A + 250, cz)


def _pierres_tour():
    cx, cz = TC
    res = []
    for k in range(7):
        a = math.radians(-50 - 38 * k)          # en partant du balcon (est), vers le nord
        r = R_TOUR + 150
        res.append((int(cx + r * math.cos(a)), BALCON + PAS_PIERRES * (k + 1), int(cz + r * math.sin(a))))
    return res


PIERRES_TOUR = _pierres_tour()


def echafaudages(z):
    """Autrefois : des planches en spirale carrée autour de la tour (deux tours), avec des trous."""
    cx, cz = TC
    y0 = COLLINE[2]
    B = R("bois")
    m = (ECHAF_R0 + ECHAF_R1) // 2       # milieu de la bande
    # coins (dans l'ordre de la montée) : sud-est, sud-ouest, nord-ouest, nord-est
    coins = [(1, 1), (-1, 1), (-1, -1), (1, -1)]
    y = y0
    trous = {5, 6}                       # côtés de la 2e tour avec une planche manquante (il faut sauter)
    for k in range(7):
        a, b = coins[k % 4], coins[(k + 1) % 4]
        ya, yb = y, y + MARCHE
        # le palier du coin de départ (carré)
        ax, az = cx + a[0] * m, cz + a[1] * m
        if k > 0:                         # (le premier coin est au sol : pas de palier)
            z.quads += bloc(ax - 175, ax + 175, ya - 40, ya, az - 175, az + 175, B, dessous=True)
        ep = MARCHE + 40 if k == 0 else 40   # la première rampe est pleine jusqu'au sol (pas de dessous bas)
        # la rampe le long du côté, entre les deux paliers
        if a[0] != b[0]:          # côté nord ou sud : le long de x
            xa, xb = sorted((cx + a[0] * (m - 175), cx + b[0] * (m - 175)))
            za, zb = cz + a[1] * ECHAF_R0, cz + a[1] * ECHAF_R1
            za, zb = min(za, zb), max(za, zb)
            hauts = (ya, yb) if xa == cx + a[0] * (m - 175) else (yb, ya)
            morceaux = [(xa, xb)]
            if k in trous:
                mil = (xa + xb) // 2
                morceaux = [(xa, mil - 180), (mil + 180, xb)]
            for (u0, u1) in morceaux:
                h0 = hauts[0] + (hauts[1] - hauts[0]) * (u0 - xa) / (xb - xa)
                h1 = hauts[0] + (hauts[1] - hauts[0]) * (u1 - xa) / (xb - xa)
                z.quads += rampe(u0, u1, za, zb, int(h0), int(h1), "x", B, B, epaisseur=ep)
                piece_j(z, (u0 + u1) / 2, (h0 + h1) / 2 + 80, (za + zb) / 2)
        else:                     # côté est ou ouest : le long de z
            za, zb = sorted((cz + a[1] * (m - 175), cz + b[1] * (m - 175)))
            xa, xb = cx + a[0] * ECHAF_R0, cx + a[0] * ECHAF_R1
            xa, xb = min(xa, xb), max(xa, xb)
            hauts = (ya, yb) if za == cz + a[1] * (m - 175) else (yb, ya)
            morceaux = [(za, zb)]
            if k in trous:
                mil = (za + zb) // 2
                morceaux = [(za, mil - 180), (mil + 180, zb)]
            for (u0, u1) in morceaux:
                h0 = hauts[0] + (hauts[1] - hauts[0]) * (u0 - za) / (zb - za)
                h1 = hauts[0] + (hauts[1] - hauts[0]) * (u1 - za) / (zb - za)
                z.quads += rampe(xa, xb, u0, u1, int(h0), int(h1), "z", B, B, epaisseur=ep)
                piece_j(z, (xa + xb) / 2, (h0 + h1) / 2 + 80, (u0 + u1) / 2)
        # les poteaux du coin (décor, du sol au palier)
        z.quads += non_solide(bloc(ax - 15, ax + 15, y0, ya, az - 15, az + 15, B)) if ya > y0 else []
        y = yb
    # le dernier palier (nord-est, à y0 + 7 * MARCHE), puis la planche jusqu'au sablier, au milieu du côté est
    ax, az = cx + m, cz - m
    z.quads += bloc(ax - 175, ax + 175, y - 40, y, az - 175, az + 175, B, dessous=True)
    z.quads += non_solide(bloc(ax - 15, ax + 15, y0, y, az - 15, az + 15, B))
    z.quads += rampe(cx + ECHAF_R0, cx + ECHAF_R1 + 100, az + 175, cz - 320, y, BALCON, "z", B, B, epaisseur=40)
    z.quads += bloc(cx + ECHAF_R0, cx + 1100, BALCON - 40, BALCON, cz - 320, cz + 320, B, dessous=True)
    z.quads += non_solide(bloc(cx + 1050, cx + 1080, y0, BALCON, cz - 15, cz + 15, B))
    DONNEES["haut_echafaudage"] = y


def jardin(z, ep):
    x0, x1, z0, z1 = JARDIN
    px0, px1, pz0, pz1 = PARCELLE
    if ep == AUTREFOIS:
        z.quads += rect("y", 0, px0, px1, pz0, pz1, (0, 1, 0), E("potager"))
        # la clôture, des rangées de légumes, l'épouvantail
        for (xa, xb, za, zb) in ((x0, x1, z0, z0 + 30), (x0, x1, z1 - 30, z1), (x0, x0 + 30, z0, z1 - 600)):
            z.quads += bloc(xa, xb, 0, 120, za, zb, R("bois"))
        for xx in range(x0 + 300, x1 - 200, 300):
            for zz in (z0 + 300, z0 + 500):
                z.quads += non_solide(prisme(xx, zz, 60, 0, 90, R("feuillage"), n=6))
        ex, ez = -3500, 4600
        z.quads += prisme(ex, ez, 25, 0, 420, R("bois"), n=6)
        z.quads += non_solide(bloc(ex - 220, ex + 220, 300, 330, ez - 15, ez + 15, R("bois")))
        z.quads += non_solide(prisme(ex, ez, 90, 420, 520, R("foin"), n=8))
        z.quads += maison(-5100, -4500, 4400, 4950, 500, 350, R("crepi"), R("tuiles"), faite="x")
    else:
        z.quads += rect("y", 0, px0, px1, pz0, pz1, (0, 1, 0), E("herbe_fanee"))
        # la clôture effondrée, la maison en ruine (sans toit)
        for (xa, xb, za, zb) in ((x0, x0 + 700, z0, z0 + 30), (x1 - 500, x1, z1 - 30, z1)):
            z.quads += bloc(xa, xb, 0, 60, za, zb, R("bois"))
        P = E("pierre_ruine")
        for (xa, xb, za, zb, h) in ((-5100, -4500, 4400, 4440, 380), (-5100, -5060, 4400, 4950, 260),
                                    (-4540, -4500, 4400, 4950, 450), (-5100, -4800, 4910, 4950, 200)):
            z.quads += bloc(xa, xb, 0, h, za, zb, P)
    DONNEES["parcelle"] = {"x": (px0 + px1) // 2, "z": (pz0 + pz1) // 2, "demi": (px1 - px0) // 2}


def gouffre(z, ep):
    x0, x1, z0, z1 = GOUFFRE
    F = FOND_GOUFFRE
    paroi = R("falaise")
    z.quads += dalles(x0, x1, z0, z1, F, TEX["roche_jeu"], pas=2500)
    z.quads += rect("x", x0, z0, z1, F, 0, (1, 0, 0), paroi) + rect("x", x1, z0, z1, F, 0, (-1, 0, 0), paroi)
    z.quads += rect("z", z0, x0, x1, F, 0, (0, 0, 1), paroi) + rect("z", z1, x0, x1, F, 0, (0, 0, -1), paroi)
    P = E("pierre_neuve") if ep == AUTREFOIS else E("pierre_ruine")
    for (x, y, zz) in BORNES:
        z.quads += prisme(x, zz, 230, F, y, E("sable"), cote=P, n=12)
    if ep == AUJOURDHUI:
        for (x, y, zz) in PILIERS_A:
            z.quads += prisme(x, zz, 150, F, y, P, n=10)
            piece_j(z, x, y + 80, zz)
    else:
        for (x, y, zz) in PASSERELLES_E:
            z.quads += bloc(x - 130, x + 130, y - 50, y, zz - 130, zz + 130, R("bois"), dessous=True)
            for dx in (-110, 110):          # suspendues à des cordes (décor)
                z.quads += non_solide(bloc(x + dx - 6, x + dx + 6, y, y + 900, zz - 6, zz + 6, R("pied")))
        ix, iy, iz, ir = ILOT
        z.quads += prisme(ix, iz, ir, iy - 300, iy, R("herbe"), cote=P, n=12, dessous=True)
        z.quads += tronc(ix, iz, 40, ir - 40, iy - 900, iy - 300, P, n=12)
        # un petit kiosque de pierre sur l'îlot
        for i in range(4):
            a = math.pi / 4 + i * math.pi / 2
            z.quads += prisme(int(ix + 220 * math.cos(a)), int(iz + 220 * math.sin(a)), 30, iy, iy + 500, P, n=6)
        z.quads += prisme(ix, iz, 300, iy + 500, iy + 560, P, n=12, dessous=True)
        etoile(z, 4, ix, iy + 200, iz)


def sabliers(z, ep):
    for k in SOCLES:
        sablier_socle(z, k, ep)
    # les points d'arrivée (noeud 0x20 + k), à la même place dans les deux époques
    for k, (x, y, zz) in enumerate(SABLIERS):
        z.objets.append(obj("MODEL_NONE", x, y, zz, "bhvInstantActiveWarp", (0x20 + k) << 16, 180))


# ---------------------------------------------------------------------------
# Les pièces, les habitants
# ---------------------------------------------------------------------------
def pieces(z, ep):
    cx, cz = CADRAN
    if ep == AUTREFOIS:
        cercle_pieces(z, cx, 60, cz, 650, 8)
        for i in range(5):                                       # sur le pont
            zz = 1100 + i * 200
            y = 200 * (1 - abs(zz - 1500) / 500)
            piece_j(z, 0, y + 70, zz)
        cercle_pieces(z, 3600, -900, 400, 450, 8)                # sous l'eau, au fond du lac
        ligne_pieces(z, (4000, -1150, -1800), (4000, -1150, -2400), 4)   # dans le tunnel noyé
        cercle_pieces(z, -4200, 60, 4000, 520, 8)                # autour de la parcelle
        for (x, y, zz) in PASSERELLES_E[:1] + PASSERELLES_E[2:]:
            piece_j(z, x, y + 80, zz)
        ligne_pieces(z, (-2500, 60, 0), (-2500, 60, -2500), 6)
        ligne_pieces(z, (2200, 60, -3000), (2200, 60, -5000), 5)
        # les pièces rouges d'autrefois
        rouge(z, TC[0] - 825, COLLINE[2] + 6 * MARCHE + 60, TC[1] - 825)     # sur les échafaudages
        rouge(z, 4000, -1250, -1300)                                        # au fond du lac, devant la grotte
        rouge(z, 0, 380, 1500)                                              # au-dessus du pont
        x, y, zz = PASSERELLES_E[1]
        rouge(z, x, y + 80, zz)                                             # sur une passerelle du gouffre
    else:
        cercle_pieces(z, cx, 60, cz, 650, 8)
        ligne_pieces(z, (-4500, FOND_RIVIERE + 60, 1500), (-600, FOND_RIVIERE + 60, 1500), 10)
        for (x, y, zz) in PIERRES_TOUR:
            piece_j(z, x, y + 80, zz)
        cercle_pieces(z, 4100, FOND_LAC + 60, -3300, 500, 8)               # dans la grotte à sec
        ligne_pieces(z, (3000, FOND_LAC + 60, 600), (5000, FOND_LAC + 60, 600), 6)
        for i in range(5):                                                   # sur la cale
            x = LAC[0] + 300 + i * 550
            y = FOND_LAC * (x - LAC[0]) / (LAC[1] - 200 - LAC[0])
            piece_j(z, x, y + 70, LAC[3] - 250)
        cercle_pieces(z, -4200, 60, 4000, 520, 6)
        ligne_pieces(z, (-2500, 60, 0), (-2500, 60, -2500), 6)
        ligne_pieces(z, (2200, 60, -3000), (2200, 60, -5000), 5)
        # les pièces rouges d'aujourd'hui
        rouge(z, 0, FOND_RIVIERE + 60, 1500)                                # sous le pont effondré
        rouge(z, 3400, FOND_LAC + 80, -3000)                                # dans la grotte
        x, y, zz = PILIERS_A[1]
        rouge(z, x, y + 200, zz)                                            # au-dessus d'un pilier du gouffre
        rouge(z, 4300, FOND_FOSSE + 60, -4300)                              # au fond de la fosse


def habitants(z, ep):
    if ep == AUTREFOIS:
        toad(z, 300, 0, 4800, 107, 180)            # le Gardien du temps
        toad(z, -1000, 0, 3250, 108, 90)           # l'apprenti maçon, près de son trou
        toad(z, -3550, 0, 3700, 109, 225)          # le jardinier
        toad(z, TC[0] + 300, COLLINE[2], TC[1] + 1200, 110, 180)   # le chef de chantier
        goomba(z, -2000, -1200)
        goomba(z, 1500, 400)
    else:
        toad(z, 300, 0, 4800, 111, 180)            # le Gardien du temps (le même, il n'a pas vieilli...)
        toad(z, 700, 120, 3225, 112, 0)            # le vieux Toad, sur le banc
        toad(z, -3550, 0, 3700, 113, 225)          # l'arrière-petit-fils du jardinier
        goomba(z, -2000, -1200)
        goomba(z, -3000, 2600)
        goomba(z, 1500, -2600)


# ---------------------------------------------------------------------------
# Les deux zones
# ---------------------------------------------------------------------------
def nouvelle_zone(ep):
    if ep == AUTREFOIS:
        z = Zone(1, spawn=ARRIVEE, noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_GRASS",
                 fond="BACKGROUND_OCEAN_SKY", terrain="TERRAIN_GRASS",
                 ambiante=(0x80, 0x80, 0x80), diffuse=(0xFF, 0xFF, 0xF0))
    else:
        z = Zone(2, spawn=ARRIVEE, noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_SNOW",
                 fond="BACKGROUND_BELOW_CLOUDS", terrain="TERRAIN_GRASS",
                 ambiante=(0x68, 0x54, 0x5C), diffuse=(0xFF, 0xC8, 0x98))
    n = numero("LEVEL_EPOQUES")
    z.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x1E, WARP_NO_CHECKPOINT)," % n,      # (vrai niveau : le Lua
                "WARP_NODE(0xF1, %s, 0x01, 0x1F, WARP_NO_CHECKPOINT)," % n]      # renvoie à la mairie)
    # les arrivées des sabliers (0x20 + k) : le moteur ne trouve un point d'arrivée que s'il a son WARP_NODE
    z.warps += ["WARP_NODE(0x%02X, %s, 0x%02X, 0x%02X, WARP_NO_CHECKPOINT)," % (0x20 + k, n, z.index, 0x20 + k)
                for k in range(len(SABLIERS))]
    return z


def zone(ep):
    z = nouvelle_zone(ep)
    terrain(z, ep)
    place(z, ep)
    riviere(z, ep)
    lac(z, ep)
    grotte(z, ep)
    tour(z, ep)
    jardin(z, ep)
    gouffre(z, ep)
    sabliers(z, ep)
    pieces(z, ep)
    habitants(z, ep)
    if ep == AUJOURDHUI:
        x, zz, y, r = STALAGMITES[-1]
        etoile(z, 2, x, y + 140, zz)
    return z


# ---------------------------------------------------------------------------
# Les acteurs : le sablier (qui tourne), l'arbre de cent ans, la pousse, la graine, la dalle
# ---------------------------------------------------------------------------
ARBRE = {"rayon": 300, "haut": 3350, "n": 16}


def _plateformes_arbre():
    res = []
    for i in range(ARBRE["n"]):
        a = math.radians(45 * i)
        r = {ARBRE["n"] - 1: 1050, ARBRE["n"] - 2: 950}.get(i, 650)
        res.append((int(r * math.cos(a)), 200 + 190 * i, int(r * math.sin(a))))
    return res


def acteur(nom, quads, rayon=600):
    dossier = os.path.join(G.DOSSIER_MOD, "actors", nom)
    os.makedirs(dossier, exist_ok=True)
    for t in sorted({q.texture for q in quads if q.texture.startswith("act_")}):
        base = t[len("act_"):]
        src = {"r_": "route", "e_": "epoques", "g_": "labyrinthe"}[base[:2]]
        shutil.copyfile(os.path.join(G.DOSSIER_MOD, "levels", src, base + ".rgba16.png"),
                        os.path.join(dossier, base + ".rgba16.png"))
        G.TEXTURES_ACTEURS[t] = (nom, base + ".rgba16", 64, 64)
        G.TAILLES_TEX.setdefault(t, (64, 64))
    ecrire_acteur(nom, quads, rayon)


def acteurs_epoques():
    # le sablier (décor, au-dessus du socle) : deux cônes de verre, du sable, deux disques dorés
    q = non_solide(prisme(0, 0, 130, -170, -140, "act_r_or", n=10, dessous=True))
    q += non_solide(prisme(0, 0, 130, 140, 170, "act_r_or", n=10, dessous=True))
    q += non_solide(tronc(0, 0, 110, 18, -140, 0, "act_e_verre", n=10))
    q += non_solide(tronc(0, 0, 18, 110, 0, 140, "act_e_verre", n=10))
    q += non_solide(tronc(0, 0, 90, 10, -140, -60, "act_e_sable", n=10))
    for i in range(3):
        a = 2 * math.pi * i / 3
        q += non_solide(bloc(int(120 * math.cos(a)) - 10, int(120 * math.cos(a)) + 10, -140, 140,
                             int(120 * math.sin(a)) - 10, int(120 * math.sin(a)) + 10, "act_r_or"))
    acteur("sablier", q, rayon=400)
    # l'arbre de cent ans : un tronc, des plateformes (des touffes de feuilles) en spirale, la cime
    A = ARBRE
    q = prisme(0, 0, A["rayon"], 0, A["haut"] - 150, "act_r_ecorce", n=12)
    for (x, y, zz) in _plateformes_arbre():
        q += prisme(x, zz, 220, y - 60, y, "act_r_feuillage", n=8, dessous=True)
        d = math.hypot(x, zz)
        q += poutre((0, y - 80, 0), (int(x * (d - 200) / d), y - 80, int(zz * (d - 200) / d)), 60, "act_r_ecorce")
    q += prisme(0, 0, 800, A["haut"] - 150, A["haut"], "act_r_feuillage", n=12, dessous=True)
    q += non_solide(prisme(0, 0, 650, A["haut"], A["haut"] + 200, "act_r_feuillage", n=12))
    acteur("arbre_cent_ans", q, rayon=4200)
    DONNEES["arbre"] = {"haut": A["haut"], "plateformes": _plateformes_arbre()}
    # la pousse (autrefois, une fois la graine plantée)
    q = non_solide(prisme(0, 0, 12, 0, 120, "act_r_feuillage", n=6))
    q += non_solide(prisme(0, 0, 60, 120, 170, "act_r_feuillage", n=6, dessous=True))
    acteur("pousse", q, rayon=300)
    # la graine d'or
    q = non_solide(tronc(0, 0, 20, 50, 0, 50, "act_r_or", n=8))
    q += non_solide(tronc(0, 0, 50, 10, 50, 110, "act_r_or", n=8))
    acteur("graine_or", q, rayon=300)
    # la dalle de la capsule (autrefois : neuve ; aujourd'hui : gravée d'une étoile dorée)
    d = DONNEES["capsule"]["demi"] + 20
    acteur("dalle_capsule", bloc(-d, d, -40, 0, -d, d, "act_e_dalles_neuves", tex_cote="act_e_pierre_neuve",
                                 dessous=True), rayon=500)
    acteur("dalle_gravee", bloc(-d, d, -20, 0, -d, d, "act_r_or", tex_cote="act_e_pierre_ruine", dessous=True),
           rayon=500)
    # un morceau du voile du 4e tableau de la mairie (16 morceaux de 175 x 200, face à l'ouest)
    l, h = 700 // 4, 800 // 4
    q = [Quad([(0, 0, l // 2), (0, 0, -l // 2), (0, h, -l // 2), (0, h, l // 2)], (-1, 0, 0), "act_g_toile",
              solide=False)]
    acteur("voile_tableau", q, rayon=400)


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
        return str(v)
    DONNEES["sabliers"] = SABLIERS
    DONNEES["arrivee"] = ARRIVEE
    DONNEES["cadran"] = (CADRAN[0], 0, CADRAN[1])
    DONNEES["graine"] = (4700, FOND_LAC, -3000)
    DONNEES["mort"] = MORT
    DONNEES["tour"] = TC
    lignes = ["-- Généré par outils/aventure_epoques.py : ne pas modifier à la main.",
              "-- Les Deux Époques : positions utiles au Lua (voyage_epoques.lua).",
              "EPOQUES_DONNEES = {"]
    for k in sorted(DONNEES):
        lignes.append("    %s = %s," % (k, lua(DONNEES[k])))
    lignes.append("    etoiles = {")
    for idx in sorted(ETOILES):
        lignes.append("        [%d] = %s," % (idx, lua(ETOILES[idx])))
    lignes.append("    },")
    lignes.append("}")
    G._ecrire(os.path.join(G.DOSSIER_MOD, "donnees_epoques.lua"), "\n".join(lignes) + "\n")


def epoques():
    ETOILES.clear()
    DONNEES.clear()
    z1, z2 = zone(AUTREFOIS), zone(AUJOURDHUI)
    z1.quads = decouper(z1.quads)
    z2.quads = decouper(z2.quads)
    ecrire_niveau("epoques", "LEVEL_EPOQUES", [z1, z2])
    acteurs_epoques()
    # (les étoiles données par le Lua : l'arbre, la capsule, les pièces rouges, les 100 pièces)
    ETOILES[1] = (-4200, ARBRE["haut"] + 220, 4000)
    ETOILES[3] = (DONNEES["capsule"]["x"], 400, DONNEES["capsule"]["z"])
    ETOILES[5] = (CADRAN[0], 600, CADRAN[1])
    ecrire_donnees()
    for z in (z1, z2):
        print("Les Deux Époques, zone %d : %d pièces jaunes, %d rouges" %
              (z.index, sum(1 for o in z.objets if "YELLOW_COIN" in o), sum(1 for o in z.objets if "RED_COIN" in o)))


if __name__ == "__main__":
    epoques()
