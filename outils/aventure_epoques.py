#!/usr/bin/env python3
"""
Les Trois Époques : le 4e tableau de la mairie de Bourg-Champignon (niveau 64, 3 zones).

Le Val d'Antan, à trois époques, aux mêmes coordonnées (plan : docs/trois_epoques_conception.md) :
  zone 1 : le Chantier (matin ; la tour en construction, le pont de planches, la rigole creusée) ;
  zone 2 : l'Âge d'or, 50 ans plus tard (soleil doré ; la tour finie, le pont de pierre, la vanne) ;
  zone 3 : les Ruines, 150 ans plus tard (soir ; la tour en ruine, tout est à sec, le puits effondré).
Le tableau mène à l'Âge d'or. Les sabliers (une attaque au sol dessus) font avancer le temps d'une
époque (1 -> 2 -> 3 -> 1), au même endroit : chacun a un point d'arrivée (noeud 0x20 + k) à la même
place dans les trois zones. Certains sabliers n'existent qu'à une époque (SEULEMENT).

  - la place (au sud) : l'arrivée, le cadran solaire (l'étoile des pièces rouges), la capsule de
    l'apprenti, le puits (et, dans les Ruines, sa grotte), le coffre du trésorier ;
  - la rivière (d'ouest en est) et son pont, jusqu'au lac (à l'est) et sa grotte (au nord du lac) ;
  - la tour (au nord, sur sa colline) ; le jardin (au sud-ouest) et sa rigole ; le gouffre (au sud-est).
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
CHANTIER, OR, RUINES = 1, 2, 3
EPOQUES = (CHANTIER, OR, RUINES)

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
EAU = -150                               # surface de la rivière et du lac (Chantier, Âge d'or)
MASSIF = (5500, BORD, -1600, 2600, 3000)  # le rocher de la cascade (x0, x1, z0, z1, hauteur)
GROTTE = (2800, 5400, -5400, -2600)      # la salle de la grotte
TUNNEL = (3700, 4300, -2600, LAC[2])     # de la paroi nord du lac à la grotte
PLAFOND_GROTTE, FOND_FOSSE, Z_FOSSE = -150, -2000, -4000
EAU_GROTTE = -800                        # la grotte est noyée jusque-là (une poche d'air au-dessus)
CORNICHE = (2900, 3500, GROTTE[2], -5050, -770)   # x0, x1, z0, z1, dessus
STALAGMITES = [(3800, -5000, -670, 150), (4250, -4800, -560, 150), (4700, -4650, -450, 150), (5150, -4500, -400, 190)]
GOUFFRE = (2500, 6000, 3400, 6200)
FOND_GOUFFRE = -3000
PLACE = (-1500, 1500, 3000, 5000)
CADRAN = (0, 4000)
PUITS = (-900, 4500)
TROU_PUITS = (-1200, -600, 4200, 4800)   # Ruines : le puits effondré (600 de côté)
FOND_PUITS = -1400
SALLE_PUITS = (-100, 900, 4050, 4950, -800)   # Ruines : la petite grotte au fond du puits (x0, x1, z0, z1, plafond)
COULOIR_PUITS = (4350, 4650, -1100)      # le couloir du puits à la salle (z0, z1, plafond)
CLE = (650, FOND_PUITS + 150, 4500)      # la clé rouillée, sur un rocher au fond de la salle
COFFRE = (600, 4600)                     # Âge d'or : le coffre du trésorier (ouvert vers le nord)
TROU = (-750, -450, 3250, 3550)          # le trou de la capsule (Chantier)
JARDIN = (-5200, -3200, 3000, 5000)
PARCELLE = (-4500, -3900, 3700, 4300)
VANNE = (-4200, 2200, 150, 90)           # Âge d'or : la vanne (centre x, z, demi-côté, hauteur)
RIGOLE = (-4250, -4150, VANNE[1] + VANNE[2], PARCELLE[2])   # la rigole : de la vanne à la parcelle
ARRIVEE = (0, 0, 5700, 180)
MORT = -2400                             # en dessous : tombé dans le gouffre (le Lua tue Mario)

# Le gouffre : 4 passages, chacun n'existe qu'à une époque, entre 3 bornes (aux trois époques)
BORNES = [(3300, 0, 4800), (4600, 450, 4100), (5450, 900, 5100)]
PLANCHES_1 = [(2780, 0, 4800)]                          # Chantier : du bord à la borne 1
PIERRES_FLOTTANTES = [(3700, 150, 4550), (4100, 300, 4300)]   # Âge d'or : borne 1 -> borne 2
PILIERS = [(4950, 600, 4400), (5250, 750, 4750)]        # Ruines : borne 2 -> borne 3
PLANCHES_2 = [(5150, 1050, 5450), (4750, 1200, 5650)]   # Chantier : borne 3 -> l'îlot
ILOT = (4250, 1350, 5800, 350)

# La tour
ECHAF_R0, ECHAF_R1 = 650, 1000           # Chantier : la bande des planches autour de la tour
MARCHE = 300                             # montée par côté
BALCON = 600 + 7 * MARCHE + 150          # en haut des échafaudages / le balcon (2 850)
PAS = 180                                # les gargouilles (Âge d'or) et les pierres (Ruines), en spirale
H_TOUR_C = 1800                          # Chantier : un tiers des murs
H_TOUR_OR = 4700                         # Âge d'or : la tour finie (et son toit pointu au-dessus)
H_TOUR_R = BALCON + 9 * PAS              # Ruines : le haut de la ruine (4 470)
Y_HORLOGE = (3800, 4180)


def _spirale():
    """Les 8 marches de la spirale (gargouilles 0 à 3 à l'Âge d'or, pierres 3 à 7 dans les Ruines)."""
    cx, cz = TC
    res = []
    for k in range(8):
        a = math.radians(-50 - 38 * k)          # en partant du balcon (est), vers le nord
        r = R_TOUR + 150
        res.append((int(cx + r * math.cos(a)), BALCON + PAS * (k + 1), int(cz + r * math.sin(a))))
    return res


SPIRALE = _spirale()
GARGOUILLES = range(0, 4)
PIERRES = range(3, 8)

# Les sabliers : (x, dessus, z)
SABLIERS = [(800, 100, 4000),                       # 0 : la place
            (TC[0] + 875, BALCON, TC[1]),           # 1 : en haut des échafaudages / le balcon de la tour
            (3200, CORNICHE[4], -5225),             # 2 : la corniche de la grotte
            BORNES[0], BORNES[1], BORNES[2],        # 3, 4, 5 : les bornes du gouffre
            (-2400, 100, 4000),                     # 6 : le jardin
            (1800, 100, -1500),                     # 7 : au nord de la rivière
            SPIRALE[3]]                             # 8 : la 4e gargouille
SOCLES = {0, 6, 7}                       # (posés au sol, sur un socle de 100 ; les autres : sur une plateforme)
SEULEMENT = {3: CHANTIER, 4: OR, 5: RUINES, 8: OR}


def sablier_ici(k, ep):
    return SEULEMENT.get(k, ep) == ep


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


def pierre(ep):
    return E("pierre_ruine") if ep == RUINES else E("pierre_neuve")


def herbe(ep):
    return E("herbe_fanee") if ep == RUINES else R("herbe")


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
    """Une pièce rouge du jeu (bhvRedCoin) : son étoile cachée est au-dessus du cadran (voir zone)."""
    z.objets.append(obj("E_MODEL_RED_COIN", int(x), int(y), int(zz), "bhvRedCoin"))
    DONNEES.setdefault("rouges", []).append((z.index, int(x), int(y), int(zz)))


def toad(z, x, y, zz, dialogue, angle):
    z.objets.append(obj("E_MODEL_TOAD", int(x), int(y), int(zz), "bhvToadMessage", dialogue << 24, angle))


def goomba(z, x, zz, y=0):
    z.objets.append(obj("E_MODEL_GOOMBA", int(x), int(y), int(zz), "bhvGoomba"))


def bobomb(z, x, zz, y=None):
    y = int(hauteur(x, zz)) + 10 if y is None else y
    z.objets.append(obj("E_MODEL_BLACK_BOBOMB", int(x), int(y), int(zz), "bhvBobomb"))


def eau(z, x0, x1, z0, z1, y):
    """Une surface d'eau (vue des deux côtés) et sa boîte d'eau."""
    for ny in (1, -1):
        for xa in range(x0, x1, 2500):
            for za in range(z0, z1, 2500):
                xb, zb = min(xa + 2500, x1), min(za + 2500, z1)
                z.quads.append(Quad([(xa, y, za), (xb, y, za), (xb, y, zb), (xa, y, zb)], (0, ny, 0), TEX["eau"],
                                    solide=False, transparent=True))
    z.eaux.append((x0, z0, x1, z1, y))


# ---------------------------------------------------------------------------
# Le terrain (commun aux trois époques, textures de l'époque)
# ---------------------------------------------------------------------------
def terrain(z, ep):
    xs = sorted(set(range(-BORD, BORD + 1, 500)) | {PARCELLE[0], PARCELLE[1]})
    zs = sorted(set(range(-BORD, BORD + 1, 500)) | {LAC[2], LAC[3], GOUFFRE[2], GOUFFRE[3],
                                                    PARCELLE[2], PARCELLE[3]})

    def garder(cx, cz):
        for r in (RIVIERE, LAC, MASSIF[:4], GOUFFRE, PLACE, PARCELLE):
            if dans(cx, cz, r):
                return False
        return True
    z.quads += relief(xs, zs, hauteur, garder, herbe(ep), raide=R("falaise"), seuil=0.7)
    # Murs invisibles au bord de la carte
    B = BORD
    for (pts, n) in ((((-B, -500, -B), (-B, -500, B), (-B, 9000, B), (-B, 9000, -B)), (1, 0, 0)),
                     (((B, -500, -B), (B, -500, B), (B, 9000, B), (B, 9000, -B)), (-1, 0, 0)),
                     (((-B, -500, B), (B, -500, B), (B, 9000, B), (-B, 9000, B)), (0, 0, -1)),
                     (((-B, -500, -B), (B, -500, -B), (B, 9000, -B), (-B, 9000, -B)), (0, 0, 1))):
        z.quads.append(Quad(list(pts), n, herbe(ep), visible=False))


def place(z, ep):
    """La place : sol, cadran solaire, puits, lampadaires, banc ; le trou de la capsule (Chantier),
    le coffre du trésorier (Âge d'or), le puits effondré et sa grotte (Ruines)."""
    x0, x1, z0, z1 = PLACE
    P = pierre(ep)
    sol = {CHANTIER: R("chemin"), OR: E("dalles_neuves"), RUINES: E("dalles_fendues")}[ep]
    trous = {CHANTIER: [TROU], OR: [], RUINES: [TROU_PUITS]}[ep]
    z.quads += surface_trouee("y", 0, x0, x1, z0, z1, (0, 1, 0), sol, trous)
    if ep == CHANTIER:
        # le trou de la capsule : 250 de profondeur, un petit coffre au fond
        a, b, c, d = TROU
        F = -250
        z.quads += rect("x", a, c, d, F, 0, (1, 0, 0), P) + rect("x", b, c, d, F, 0, (-1, 0, 0), P)
        z.quads += rect("z", c, a, b, F, 0, (0, 0, 1), P) + rect("z", d, a, b, F, 0, (0, 0, -1), P)
        z.quads += rect("y", F, a, b, c, d, (0, 1, 0), R("chemin"))
        z.quads += bloc(a + 90, b - 90, F, F + 90, c + 100, d - 100, R("bois"))
        # les piles de dalles neuves, pas encore posées
        z.quads += bloc(1000, 1300, 0, 240, 3200, 3500, E("dalles_neuves"), tex_cote=P)
        z.quads += bloc(1050, 1250, 240, 360, 3250, 3450, E("dalles_neuves"), tex_cote=P)
        z.quads += bloc(-1350, -1050, 0, 120, 3150, 3450, E("dalles_neuves"), tex_cote=P)
    DONNEES["capsule"] = {"x": (TROU[0] + TROU[1]) // 2, "z": (TROU[2] + TROU[3]) // 2,
                          "dalle_x": TROU[1] + 150, "demi": (TROU[1] - TROU[0]) // 2}
    # le cadran solaire : en construction (Chantier), neuf (Âge d'or), fendu (Ruines)
    cx, cz = CADRAN
    z.quads += prisme(cx, cz, 300, 0, 120, P, n=16)
    if ep == OR:
        z.quads += prisme(cx, cz, 240, 120, 160, "v_cadran", cote=P, n=16)
        z.quads += poutre((cx, 160, cz + 180), (cx, 380, cz - 60), 24, R("or"), solide=False, bouts=True)
    elif ep == RUINES:
        z.quads += prisme(cx, cz, 240, 120, 160, P, n=16)
        z.quads += poutre((cx, 160, cz + 180), (cx, 240, cz + 90), 24, R("or"), solide=False, bouts=True)
    # le puits
    px, pz = PUITS
    if ep == CHANTIER:
        z.quads += prisme(px, pz, 230, 0, 60, R("chemin"), cote=P, n=12)          # la margelle tracée
    elif ep == OR:
        z.quads += prisme(px, pz, 230, 0, 220, P, n=12)
        for dx in (-160, -80, 0, 80, 160):                                          # la grille
            z.quads += non_solide(bloc(px + dx - 10, px + dx + 10, 220, 232, pz - 200, pz + 200, R("pied")))
        z.quads += non_solide(bloc(px - 200, px + 200, 220, 232, pz - 10, pz + 10, R("pied")))
        for dx in (-200, 200):
            z.quads += non_solide(bloc(px + dx - 15, px + dx + 15, 220, 520, pz - 15, pz + 15, R("bois")))
        z.quads += non_solide(bloc(px - 230, px + 230, 520, 560, pz - 150, pz + 150, R("tuiles")))
    else:
        puits_effondre(z)
    # lampadaires aux coins (Âge d'or : allumés ; Ruines : éteints ; Chantier : pas encore là)
    if ep != CHANTIER:
        for (lx, lz) in ((x0 + 150, z0 + 150), (x1 - 150, z0 + 150), (x0 + 150, z1 - 150), (x1 - 150, z1 - 150)):
            z.quads += prisme(lx, lz, 40, 0, 600, R("pied"), n=8)
            if ep == OR:
                z.quads += non_solide(bloc(lx - 70, lx + 70, 600, 720, lz - 70, lz + 70, "f_ampoules"))
        z.quads += bloc(450, 950, 0, 120, 3150, 3300, R("bois"))                    # le banc
    if ep == OR:
        # le coffre du trésorier (le couvercle est un objet du Lua)
        kx, kz = COFFRE
        z.quads += bloc(kx - 170, kx + 170, 0, 150, kz - 120, kz + 120, R("bois"), dessous=False)
        for x in (kx - 140, kx + 120):
            z.quads += non_solide(bloc(x, x + 20, 0, 152, kz - 124, kz + 124, R("or")))
        z.quads += non_solide(bloc(kx - 30, kx + 30, 90, 140, kz - 130, kz - 120, R("or")))   # la serrure
    DONNEES["coffre"] = (COFFRE[0], 150, COFFRE[1])


def puits_effondre(z):
    """Ruines : le puits s'est effondré. Un puits sec de 600 de côté, des corniches pour descendre et
    remonter ; au fond, un couloir vers une petite grotte sous la place (la clé rouillée)."""
    P = E("pierre_ruine")
    Rj = TEX["roche_jeu"]
    a, b, c, d = TROU_PUITS
    F = FOND_PUITS
    cz0, cz1, cy = COULOIR_PUITS
    sx0, sx1, sz0, sz1, sy = SALLE_PUITS
    # les murs du puits (le mur est percé du couloir)
    z.quads += rect("x", a, c, d, F, 0, (1, 0, 0), P)
    z.quads += surface_trouee("x", b, c, d, F, 0, (-1, 0, 0), P, [(cz0, cz1, F, cy)])
    z.quads += rect("z", c, a, b, F, 0, (0, 0, 1), P) + rect("z", d, a, b, F, 0, (0, 0, -1), P)
    z.quads += rect("y", F, a, b, c, d, (0, 1, 0), E("terre_craquelee"))
    # la margelle cassée
    for (xa, xb, za, zb, h) in ((a - 80, a + 220, c - 80, c, 220), (b - 160, b + 80, c - 80, c, 90),
                                (a - 80, a, c + 120, d - 60, 160), (a + 100, b + 80, d, d + 80, 200),
                                (b, b + 80, c + 360, d, 120)):
        z.quads += bloc(xa, xb, 0, h, za, zb, P)
    # les corniches, en spirale le long des murs
    corniches = [(a + 150, a + 450, c, c + 140, -240), (b - 140, b, c + 150, c + 400, -480),
                 (a + 150, a + 450, d - 140, d, -720), (a, a + 140, c + 150, c + 450, -960),
                 (a + 150, a + 450, c, c + 140, -1200)]
    for (xa, xb, za, zb, y) in corniches:
        bas = F if y - 60 - F < 200 else y - 60      # (la dernière est une marche posée au fond)
        z.quads += bloc(xa, xb, bas, y, za, zb, P, dessous=bas > F)
        piece_j(z, (xa + xb) / 2, y + 70, (za + zb) / 2)
    # le couloir, puis la salle
    z.quads += rect("y", F, b, sx0, cz0, cz1, (0, 1, 0), Rj) + rect("y", cy, b, sx0, cz0, cz1, (0, -1, 0), Rj)
    z.quads += rect("z", cz0, b, sx0, F, cy, (0, 0, 1), Rj) + rect("z", cz1, b, sx0, F, cy, (0, 0, -1), Rj)
    z.quads += rect("y", F, sx0, sx1, sz0, sz1, (0, 1, 0), Rj) + rect("y", sy, sx0, sx1, sz0, sz1, (0, -1, 0), Rj)
    z.quads += surface_trouee("x", sx0, sz0, sz1, F, sy, (1, 0, 0), Rj, [(cz0, cz1, F, cy)])
    z.quads += rect("x", sx1, sz0, sz1, F, sy, (-1, 0, 0), Rj)
    z.quads += rect("z", sz0, sx0, sx1, F, sy, (0, 0, 1), Rj) + rect("z", sz1, sx0, sx1, F, sy, (0, 0, -1), Rj)
    # le rocher de la clé, et deux marches de pierres éboulées
    kx, ky, kz = CLE
    z.quads += bloc(kx - 150, kx + 150, F, ky, kz - 150, kz + 150, Rj)
    z.quads += bloc(kx - 400, kx - 200, F, F + 70, kz - 300, kz - 100, P)
    ligne_pieces(z, (b + 100, F + 60, (cz0 + cz1) / 2), (sx0 + 300, F + 60, (cz0 + cz1) / 2), 4)
    DONNEES["cle"] = CLE
    DONNEES["puits"] = {"x0": a, "x1": b, "z0": c, "z1": d, "fond": F}


def riviere(z, ep):
    x0, x1, z0, z1 = RIVIERE
    F = FOND_RIVIERE
    P = pierre(ep)
    fond = E("terre_craquelee") if ep == RUINES else E("vase")
    z.quads += dalles(x0, x1, z0, z1, F, fond, pas=2500)
    z.quads += rect("z", z0, x0, x1, F, 0, (0, 0, 1), P)
    z.quads += rect("z", z1, x0, x1, F, 0, (0, 0, -1), P)
    z.quads += rect("x", x0, z0, z1, F, 0, (1, 0, 0), P)
    # deux rampes de pierre le long des berges (un lavoir ; dans les Ruines : pour sortir du lit)
    z.quads += rampe(-3000, -1400, z0, z0 + 300, 0, F, "x", P, P, epaisseur=-F)
    z.quads += rampe(1000, 2400, z1 - 300, z1, F, 0, "x", P, P, epaisseur=-F)
    if ep == CHANTIER:
        # deux piles de pierre et une passerelle de planches
        for (za, zb) in ((1150, 1300), (1700, 1850)):
            z.quads += bloc(-220, 220, F, 60, za, zb, P)
        z.quads += bloc(-200, 200, 60, 100, z0, z1, R("bois"), dessous=True)
    elif ep == OR:
        # le pont de pierre, en dos d'âne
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
        # l'arche du milieu s'est effondrée ; ses pierres sont dans le lit à sec
        z.quads += rampe(-300, 300, z0, 1350, 0, 140, "z", R("paves"), P, epaisseur=150)
        z.quads += rampe(-300, 300, 1650, z1, 140, 0, "z", R("paves"), P, epaisseur=150)
        z.quads += bloc(-220, 220, F, -350, 1400, 1600, P)
        for (bx, bz, s) in ((-420, 1250, 160), (380, 1700, 130), (100, 1820, 110), (-150, 1150, 120)):
            z.quads += bloc(bx - s, bx + s, F, F + s, bz - s, bz + s, P)
    if ep != RUINES:
        eau(z, x0, x1, z0, z1, EAU)


def rigole(z, ep):
    """La rigole du jardinier, de la rivière à la parcelle : creusée au Chantier, avec sa vanne à
    l'Âge d'or (l'eau qui y coule est un objet du Lua) ; comblée dans les Ruines."""
    if ep == RUINES:
        return
    rx0, rx1, rz0, rz1 = RIGOLE
    for qq in rect("y", 3, rx0, rx1, rz0, rz1, (0, 1, 0), E("vase")):
        qq.solide = False
        z.quads.append(qq)
    vx, vz, d, h = VANNE
    if ep == CHANTIER:
        # une simple planche en travers (la vanne sera posée plus tard)
        z.quads += non_solide(bloc(vx - 120, vx + 120, 0, 40, vz - 20, vz + 20, R("bois")))
        z.quads += non_solide(rect("y", 3, rx0, rx1, RIVIERE[3], rz0, (0, 1, 0), E("vase")))
    else:
        # la vanne : un socle de pierre (une attaque au sol dessus), deux montants, la roue (objet du Lua)
        z.quads += bloc(vx - d, vx + d, 0, h, vz - d, vz + d, R("paves"), tex_cote=E("pierre_neuve"))
        for dx in (-d + 10, d - 40):
            z.quads += non_solide(bloc(vx + dx, vx + dx + 30, h, h + 260, vz - 15, vz + 15, R("bois")))
    DONNEES["vanne"] = {"x": vx, "z": vz, "demi": d, "y": h}
    DONNEES["rigole"] = {"x": (rx0 + rx1) // 2, "z0": rz0, "z1": rz1}


def lac(z, ep):
    x0, x1, z0, z1 = LAC
    F = FOND_LAC
    paroi = R("falaise")
    fond = E("terre_craquelee") if ep == RUINES else E("vase")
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
    if ep != RUINES:
        eau(z, x0, x1, z0, z1, EAU)
        for zz in range(200, 1000, 400):                    # la cascade (décor)
            z.quads.append(Quad([(mx0 - 6, EAU, zz), (mx0 - 6, EAU, zz + 400), (mx0 - 6, mh, zz + 400),
                                 (mx0 - 6, mh, zz)], (-1, 0, 0), TEX["eau"], solide=False, transparent=True))
        z.quads.append(Quad([(mx0, mh + 4, 200), (mx0, mh + 4, 1000), (mx0 + 600, mh + 4, 1000),
                             (mx0 + 600, mh + 4, 200)], (0, 1, 0), TEX["eau"], solide=False, transparent=True))


def grotte(z, ep):
    """La grotte, au nord du lac : un tunnel, une salle, une fosse au fond, la corniche du sablier.
    Noyée jusqu'à EAU_GROTTE (une poche d'air sous la voûte) ; dans les Ruines, à sec, et les
    stalagmites de la fosse ont poussé jusqu'en haut."""
    Rj = TEX["roche_jeu"]
    F = FOND_LAC
    t0, t1, tz0, tz1 = TUNNEL
    gx0, gx1, gz0, gz1 = GROTTE
    P = PLAFOND_GROTTE
    z.quads += rect("y", F, t0, t1, tz0, tz1, (0, 1, 0), Rj)
    z.quads += rect("y", -800, t0, t1, tz0, tz1, (0, -1, 0), Rj)
    z.quads += rect("x", t0, tz0, tz1, F, -800, (1, 0, 0), Rj) + rect("x", t1, tz0, tz1, F, -800, (-1, 0, 0), Rj)
    z.quads += rect("y", F, gx0, gx1, Z_FOSSE, gz1, (0, 1, 0), Rj)
    z.quads += rect("y", P, gx0, gx1, gz0, gz1, (0, -1, 0), Rj)
    z.quads += rect("x", gx0, gz0, gz1, FOND_FOSSE, P, (1, 0, 0), Rj) + rect("x", gx1, gz0, gz1, FOND_FOSSE, P, (-1, 0, 0), Rj)
    z.quads += rect("z", gz0, gx0, gx1, FOND_FOSSE, P, (0, 0, 1), Rj)
    z.quads += surface_trouee("z", gz1, gx0, gx1, F, P, (0, 0, -1), Rj, [(t0, t1, F, -800)])
    z.quads += rect("y", FOND_FOSSE, gx0, gx1, gz0, Z_FOSSE, (0, 1, 0), Rj)
    z.quads += rect("z", Z_FOSSE, gx0 + 400, gx1, FOND_FOSSE, F, (0, 0, -1), Rj)
    z.quads += rampe(gx0, gx0 + 400, -5000, Z_FOSSE, FOND_FOSSE, F, "z", Rj, Rj, epaisseur=600)
    cx0, cx1, cz0, cz1, cy = CORNICHE
    z.quads += bloc(cx0, cx1, FOND_FOSSE, cy, cz0, cz1, Rj)
    if ep == RUINES:
        for (x, zz, y, r) in STALAGMITES:
            z.quads += tronc(x, zz, r + 90, r, FOND_FOSSE, y, Rj, n=10)
            z.quads += prisme(x, zz, r, y - 1, y, Rj, n=10)
    else:
        h = 250 if ep == OR else 120
        for (x, zz, y, r) in STALAGMITES:
            z.quads += tronc(x, zz, r + 60, 40, FOND_FOSSE, FOND_FOSSE + h, Rj, n=10)
        eau(z, gx0, gx1, gz0, gz1, EAU_GROTTE)
        z.eaux.append((t0, tz0, t1, tz1, EAU_GROTTE))
    DONNEES["graine"] = (4700, FOND_LAC, -3000)


def tour(z, ep):
    cx, cz = TC
    y0 = COLLINE[2]
    if ep == CHANTIER:
        P = E("pierre_neuve")
        z.quads += prisme(cx, cz, R_TOUR, y0 - 50, H_TOUR_C, P, n=16)
        # des blocs de pierre posés sur le chantier, la grue
        for (bx, bz) in ((cx - 1250, cz + 200), (cx - 1250, cz + 550), (cx + 1250, cz + 600)):
            yb = int(min(hauteur(bx + dx, bz + dz) for dx in (-120, 120) for dz in (-120, 120)))
            z.quads += bloc(bx - 120, bx + 120, yb - 40, yb + 160, bz - 120, bz + 120, P)
        gx, gz = cx - 1600, cz - 900
        z.quads += bloc(gx - 60, gx + 60, 0, 3600, gz - 60, gz + 60, R("bois"))
        z.quads += non_solide(poutre((gx - 400, 3550, gz), (gx + 1500, 3550, gz + 500), 60, R("bois"), bouts=True))
        z.quads += non_solide(bloc(gx + 1380, gx + 1400, 2600, 3550, gz + 450, gz + 470, R("pied")))
        echafaudages(z)
        return
    P = pierre(ep)
    haut = H_TOUR_OR if ep == OR else H_TOUR_R
    z.quads += prisme(cx, cz, R_TOUR, y0 - 50, haut, P, cote=(P if ep == OR else E("lierre")), n=16)
    if ep == OR:
        # le toit pointu
        z.quads += tronc(cx, cz, R_TOUR + 120, 20, haut, haut + 1300, R("tuiles"), n=16)
        z.quads += prisme(cx, cz, R_TOUR + 120, haut - 1, haut, R("tuiles"), n=16, dessous=True)
        z.quads += non_solide(bloc(cx - 12, cx + 12, haut + 1300, haut + 1700, cz - 12, cz + 12, R("or")))
    else:
        # les créneaux du sommet (entre les directions, pour ne pas gêner l'arrivée depuis les pierres)
        for i in range(4):
            a = math.pi / 2 * i
            bx, bz = cx + 520 * math.cos(a), cz + 520 * math.sin(a)
            z.quads += bloc(int(bx - 70), int(bx + 70), haut, haut + 150, int(bz - 70), int(bz + 70), P)
    # les cadrans de l'horloge (arrêtée dans les Ruines), sur les quatre faces
    ya, yb = Y_HORLOGE
    for (nx, nz) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        fx, fz = cx + nx * (R_TOUR + 8), cz + nz * (R_TOUR + 8)
        e = (yb - ya) // 2
        if nx:
            pts = [(fx, ya, fz - e), (fx, ya, fz + e), (fx, yb, fz + e), (fx, yb, fz - e)]
            if nx < 0:
                pts = [pts[1], pts[0], pts[3], pts[2]]
        else:
            pts = [(fx + e, ya, fz), (fx - e, ya, fz), (fx - e, yb, fz), (fx + e, yb, fz)]
            if nz < 0:
                pts = [pts[1], pts[0], pts[3], pts[2]]
        z.quads.append(Quad(pts, (nx, 0, nz), "v_cadran", uv=[(0, 2048), (2048, 2048), (2048, 0), (0, 0)],
                            solide=False))
    # le balcon (à l'est)
    bx = cx + R_TOUR
    z.quads += bloc(bx - 20, cx + 1100, BALCON - 150, BALCON, cz - 320, cz + 320, P, dessous=True)
    for zz in (cz - 320, cz + 280):
        z.quads += bloc(cx + 650, cx + 1100, BALCON, BALCON + 140, zz, zz + 40, P)
    if ep == OR:
        # les gargouilles, en spirale : la dernière porte un sablier
        for k in GARGOUILLES:
            x, y, zz = SPIRALE[k]
            z.quads += bloc(x - 140, x + 140, y - 90, y, zz - 140, zz + 140, P, dessous=True)
            a = math.atan2(zz - cz, x - cx)
            hx, hz = x + 170 * math.cos(a), zz + 170 * math.sin(a)          # la tête, qui dépasse
            z.quads += non_solide(bloc(int(hx - 50), int(hx + 50), y - 80, y + 40, int(hz - 50), int(hz + 50), P))
    else:
        # les pierres en saillie : celles du bas sont tombées
        for k in PIERRES:
            x, y, zz = SPIRALE[k]
            z.quads += bloc(x - 140, x + 140, y - 90, y, zz - 140, zz + 140, P, dessous=True)
        etoile(z, 0, cx, H_TOUR_R + 250, cz)


def echafaudages(z):
    """Le Chantier : des planches en spirale carrée autour de la tour (deux tours), avec des trous."""
    cx, cz = TC
    y0 = COLLINE[2]
    B = R("bois")
    m = (ECHAF_R0 + ECHAF_R1) // 2       # milieu de la bande
    coins = [(1, 1), (-1, 1), (-1, -1), (1, -1)]   # sud-est, sud-ouest, nord-ouest, nord-est
    y = y0
    trous = {3, 5, 6}                    # côtés avec une planche manquante (il faut sauter)
    for k in range(7):
        a, b = coins[k % 4], coins[(k + 1) % 4]
        ya, yb = y, y + MARCHE
        ax, az = cx + a[0] * m, cz + a[1] * m
        if k > 0:                         # (le premier coin est au sol : pas de palier)
            z.quads += bloc(ax - 175, ax + 175, ya - 40, ya, az - 175, az + 175, B, dessous=True)
        ep = MARCHE + 40 if k == 0 else 40   # la première rampe est pleine jusqu'au sol
        if a[0] != b[0]:          # côté nord ou sud : le long de x
            xa, xb = sorted((cx + a[0] * (m - 175), cx + b[0] * (m - 175)))
            za, zb = sorted((cz + a[1] * ECHAF_R0, cz + a[1] * ECHAF_R1))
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
            xa, xb = sorted((cx + a[0] * ECHAF_R0, cx + a[0] * ECHAF_R1))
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
        z.quads += non_solide(bloc(ax - 15, ax + 15, y0, ya, az - 15, az + 15, B)) if ya > y0 else []
        y = yb
    # le dernier palier (nord-est), puis la planche jusqu'au sablier, au milieu du côté est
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
    if ep == CHANTIER:
        z.quads += rect("y", 0, px0, px1, pz0, pz1, (0, 1, 0), E("potager"))
        for (xa, xb, za, zb) in ((x0, x1, z0, z0 + 30), (x0, x1, z1 - 30, z1), (x0, x0 + 30, z0, z1 - 600)):
            z.quads += bloc(xa, xb, 0, 120, za, zb, R("bois"))
        for xx in range(x0 + 300, x1 - 200, 300):
            for zz in (z0 + 300, z0 + 500):
                if abs(xx - RIGOLE[0] - 50) > 150:
                    z.quads += non_solide(prisme(xx, zz, 60, 0, 90, R("feuillage"), n=6))
        ex, ez = -3500, 4600                                     # l'épouvantail
        z.quads += prisme(ex, ez, 25, 0, 420, R("bois"), n=6)
        z.quads += non_solide(bloc(ex - 220, ex + 220, 300, 330, ez - 15, ez + 15, R("bois")))
        z.quads += non_solide(prisme(ex, ez, 90, 420, 520, R("foin"), n=8))
        # la maison du jardinier, encore sans toit
        P = E("pierre_neuve")
        for (xa, xb, za, zb, h) in ((-5100, -4500, 4400, 4440, 300), (-5100, -5060, 4400, 4950, 300),
                                    (-4540, -4500, 4400, 4950, 300), (-5100, -4500, 4910, 4950, 300)):
            z.quads += bloc(xa, xb, 0, h, za, zb, P)
    elif ep == OR:
        z.quads += rect("y", 0, px0, px1, pz0, pz1, (0, 1, 0), E("potager"))
        for (xa, xb, za, zb) in ((x0, x1, z0, z0 + 30), (x0, x1, z1 - 30, z1), (x0, x0 + 30, z0, z1 - 600)):
            z.quads += bloc(xa, xb, 0, 120, za, zb, R("bois"))
        # des massifs de fleurs (le feuillage, des têtes dorées)
        for xx in range(x0 + 300, x1 - 200, 300):
            for zz in (z0 + 300, z0 + 500):
                if abs(xx - RIGOLE[0] - 50) > 150:
                    z.quads += non_solide(prisme(xx, zz, 70, 0, 110, R("feuillage"), n=6))
                    z.quads += non_solide(prisme(xx, zz, 30, 110, 150, R("or"), n=6))
        z.quads += maison(-5100, -4500, 4400, 4950, 500, 350, R("crepi"), R("tuiles"), faite="x")
        # les bottes de foin contre la maison
        z.quads += bloc(-4480, -4250, 0, 220, 4500, 4750, R("foin"))
    else:
        z.quads += rect("y", 0, px0, px1, pz0, pz1, (0, 1, 0), E("herbe_fanee"))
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
    P = pierre(ep)
    for (x, y, zz) in BORNES:
        z.quads += prisme(x, zz, 230, F, y, E("sable"), cote=P, n=12)

    def planche(x, y, zz):
        z.quads += bloc(x - 130, x + 130, y - 50, y, zz - 130, zz + 130, R("bois"), dessous=True)
        for dx in (-110, 110):          # suspendue à des cordes (décor)
            z.quads += non_solide(bloc(x + dx - 6, x + dx + 6, y, y + 900, zz - 6, zz + 6, R("pied")))
    if ep == CHANTIER:
        for p in PLANCHES_1 + PLANCHES_2:
            planche(*p)
        piece_j(z, PLANCHES_1[0][0], 80, PLANCHES_1[0][2])
        x, y, zz = PLANCHES_2[0]
        piece_j(z, x, y + 80, zz)
        ix, iy, iz, ir = ILOT
        z.quads += prisme(ix, iz, ir, iy - 300, iy, R("herbe"), cote=P, n=12, dessous=True)
        z.quads += tronc(ix, iz, 40, ir - 40, iy - 900, iy - 300, P, n=12)
        for i in range(4):              # un petit kiosque de pierre sur l'îlot
            a = math.pi / 4 + i * math.pi / 2
            z.quads += prisme(int(ix + 220 * math.cos(a)), int(iz + 220 * math.sin(a)), 30, iy, iy + 500, P, n=6)
        z.quads += prisme(ix, iz, 300, iy + 500, iy + 560, P, n=12, dessous=True)
        etoile(z, 4, ix, iy + 200, iz)
    elif ep == OR:
        # des dalles de pierre qui flottent (plus petites que les planches)
        for (x, y, zz) in PIERRES_FLOTTANTES:
            z.quads += bloc(x - 110, x + 110, y - 80, y, zz - 110, zz + 110, R("paves"), tex_cote=P, dessous=True)
        x, y, zz = PIERRES_FLOTTANTES[0]
        piece_j(z, x, y + 80, zz)
    else:
        for (x, y, zz) in PILIERS:
            z.quads += prisme(x, zz, 150, F, y, P, n=10)
            piece_j(z, x, y + 80, zz)


def sabliers(z, ep):
    for k in SOCLES:
        x, y, zz = SABLIERS[k]
        z.quads += prisme(x, zz, 220, y - 100, y, E("sable"), cote=R("or"), n=12)
    # les points d'arrivée (noeud 0x20 + k), à la même place dans les trois époques
    for k, (x, y, zz) in enumerate(SABLIERS):
        z.objets.append(obj("MODEL_NONE", x, y, zz, "bhvInstantActiveWarp", (0x20 + k) << 16, 180))


# ---------------------------------------------------------------------------
# Les pièces, les habitants
# ---------------------------------------------------------------------------
def pieces(z, ep):
    cx, cz = CADRAN
    # (environ 150 pièces en tout, rouges comprises : 100 pièces reste un petit défi)
    cercle_pieces(z, cx, 60, cz, 650, 4)
    ligne_pieces(z, (-2500, 60, 0), (-2500, 60, -2500), 4)
    ligne_pieces(z, (2200, 60, -3000), (2200, 60, -5000), 3)
    if ep == CHANTIER:
        ligne_pieces(z, (0, 170, 1100), (0, 170, 1900), 5)                  # sur la passerelle
        cercle_pieces(z, 3600, -900, 400, 450, 5)                            # sous l'eau, au fond du lac
        cercle_pieces(z, -4200, 60, 4000, 520, 8)                            # autour de la parcelle
        rouge(z, TC[0] - 825, COLLINE[2] + 6 * MARCHE + 60, TC[1] - 825)    # sur les échafaudages
        rouge(z, 0, 420, 1500)                                              # au-dessus de la passerelle
        x, y, zz = PLANCHES_2[1]
        rouge(z, x, y + 220, zz)                                            # sur la dernière planche du gouffre
    elif ep == OR:
        for i in range(5):                                                   # sur le pont
            zz = 1100 + i * 200
            piece_j(z, 0, 200 * (1 - abs(zz - 1500) / 500) + 70, zz)
        ligne_pieces(z, (4000, -1150, -1800), (4000, -1150, -2400), 4)       # dans le tunnel noyé
        ligne_pieces(z, (3100, -700, -3000), (5100, -700, -3000), 5)        # dans la poche d'air de la grotte
        for k in (0, 1):
            x, y, zz = SPIRALE[k]
            piece_j(z, x, y + 80, zz)
        cercle_pieces(z, -4200, 60, 4000, 520, 6)
        rouge(z, *(lambda p: (p[0], p[1] + 80, p[2]))(SPIRALE[2]))          # sur une gargouille
        rouge(z, 4000, -1250, -1300)                                        # au fond du lac, devant la grotte
        x, y, zz = PIERRES_FLOTTANTES[1]
        rouge(z, x, y + 220, zz)                                            # au-dessus d'une dalle flottante
    else:
        ligne_pieces(z, (-4500, FOND_RIVIERE + 60, 1500), (-600, FOND_RIVIERE + 60, 1500), 6)
        for k in PIERRES:
            if k > 3:
                x, y, zz = SPIRALE[k]
                piece_j(z, x, y + 80, zz)
        cercle_pieces(z, 4100, FOND_LAC + 60, -3300, 500, 8)               # dans la grotte à sec
        ligne_pieces(z, (3000, FOND_LAC + 60, 600), (5000, FOND_LAC + 60, 600), 6)
        for i in range(5):                                                   # sur la cale
            x = LAC[0] + 300 + i * 550
            y = FOND_LAC * (x - LAC[0]) / (LAC[1] - 200 - LAC[0])
            piece_j(z, x, y + 70, LAC[3] - 250)
        sx0, sx1, sz0, sz1, _ = SALLE_PUITS
        cercle_pieces(z, (sx0 + sx1) / 2 - 150, FOND_PUITS + 60, (sz0 + sz1) / 2, 300, 6)
        rouge(z, sx0 + 250, FOND_PUITS + 80, sz0 + 200)                     # dans la grotte du puits
        x, zz, y, r = STALAGMITES[-1]
        rouge(z, x, y + 100, zz)                                            # en haut de la dernière stalagmite


def habitants(z, ep):
    if ep == CHANTIER:
        toad(z, -300, 0, 4800, 107, 180)           # le Gardien du temps
        toad(z, -1000, 0, 3250, 108, 90)           # l'apprenti maçon, près de son trou
        toad(z, -3550, 0, 3700, 109, 225)          # le jardinier
        toad(z, TC[0] + 300, COLLINE[2], TC[1] + 1200, 110, 180)   # le chef de chantier
        goomba(z, -2000, -1200)
        goomba(z, 1500, 400)
    elif ep == OR:
        toad(z, -300, 0, 4800, 111, 180)           # le Gardien (le même : il ne vieillit pas...)
        toad(z, 250, 0, 4650, 112, 90)             # le trésorier, près de son coffre
        toad(z, -1000, 0, 3300, 113, 90)           # le maître maçon (l'apprenti, cinquante ans après)
        toad(z, -3550, 0, 3700, 119, 225)          # le fils du jardinier
        goomba(z, -2000, -1200)
        goomba(z, 1500, -2600)
    else:
        toad(z, -300, 0, 4800, 120, 180)           # le Gardien
        toad(z, 700, 120, 3225, 121, 0)            # le vieux Toad, sur le banc
        toad(z, -3550, 0, 3700, 122, 225)          # l'arrière-petit-fils du jardinier
        goomba(z, -2000, -1200)
        goomba(z, -3000, 2600)
        goomba(z, 1500, -2600)
        bobomb(z, 3000, 3000)
        bobomb(z, -1800, -2800)


# ---------------------------------------------------------------------------
# Les trois zones
# ---------------------------------------------------------------------------
REGLAGES = {
    CHANTIER: dict(musique="SEQ_LEVEL_GRASS", fond="BACKGROUND_OCEAN_SKY",
                   ambiante=(0x80, 0x80, 0x80), diffuse=(0xFF, 0xFF, 0xF0)),
    OR: dict(musique="SEQ_LEVEL_WATER", fond="BACKGROUND_ABOVE_CLOUDS",
             ambiante=(0x88, 0x78, 0x58), diffuse=(0xFF, 0xE8, 0xB0)),
    RUINES: dict(musique="SEQ_LEVEL_SNOW", fond="BACKGROUND_BELOW_CLOUDS",
                 ambiante=(0x68, 0x54, 0x5C), diffuse=(0xFF, 0xC8, 0x98)),
}


def nouvelle_zone(ep):
    z = Zone(ep, spawn=ARRIVEE, noeud_test=0x0A, warps_defaut=False, terrain="TERRAIN_GRASS", **REGLAGES[ep])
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
    rigole(z, ep)
    lac(z, ep)
    grotte(z, ep)
    tour(z, ep)
    jardin(z, ep)
    gouffre(z, ep)
    sabliers(z, ep)
    pieces(z, ep)
    habitants(z, ep)
    # l'étoile des pièces rouges (le système du jeu), au-dessus du cadran solaire, à chaque époque :
    # le Lua fait continuer le compte d'une époque à l'autre (voyage_epoques.lua)
    z.objets.append(obj("MODEL_NONE", CADRAN[0], 420, CADRAN[1], "bhvHiddenRedCoinStar", 5 << 24))
    return z


# ---------------------------------------------------------------------------
# Les acteurs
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
    # l'arbre de cent cinquante ans : un tronc, des plateformes (des touffes de feuilles) en spirale, la cime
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
    # la pousse (Chantier, une fois la graine plantée)
    q = non_solide(prisme(0, 0, 12, 0, 120, "act_r_feuillage", n=6))
    q += non_solide(prisme(0, 0, 60, 120, 170, "act_r_feuillage", n=6, dessous=True))
    acteur("pousse", q, rayon=300)
    # le jeune arbre (Âge d'or) : un tronc fin, une petite couronne
    q = prisme(0, 0, 60, 0, 700, "act_r_ecorce", n=8)
    q += non_solide(prisme(0, 0, 320, 600, 1000, "act_r_feuillage", n=10, dessous=True))
    acteur("jeune_arbre", q, rayon=1200)
    # la souche morte (Ruines, si l'arbre n'a jamais été arrosé)
    q = tronc(0, 0, 260, 200, 0, 350, "act_r_ecorce", n=10)
    q += prisme(0, 0, 200, 349, 350, "act_e_terre_craquelee", n=10)
    q += non_solide(poutre((0, 300, 0), (260, 700, 120), 50, "act_r_ecorce", bouts=True))
    acteur("souche", q, rayon=900)
    # la graine d'or
    q = non_solide(tronc(0, 0, 20, 50, 0, 50, "act_r_or", n=8))
    q += non_solide(tronc(0, 0, 50, 10, 50, 110, "act_r_or", n=8))
    acteur("graine_or", q, rayon=300)
    # la dalle de la capsule (Chantier)
    d = DONNEES["capsule"]["demi"] + 20
    acteur("dalle_capsule", bloc(-d, d, -40, 0, -d, d, "act_e_dalles_neuves", tex_cote="act_e_pierre_neuve",
                                 dessous=True), rayon=500)
    # Ruines : une petite fleur qui pousse entre les dalles, là où la capsule attend
    q = non_solide(prisme(0, 0, 6, 0, 70, "act_r_feuillage", n=4))
    q += non_solide(prisme(0, 0, 26, 70, 90, "act_r_or", n=6, dessous=True))
    acteur("fleur_dalle", q, rayon=200)
    # la vanne : la roue (elle tourne quand la vanne est ouverte), l'eau de la rigole
    q = non_solide(prisme(0, 0, 110, -12, 12, "act_r_bois", n=8, dessous=True))
    for i in range(4):
        a = math.pi / 4 * i
        q += non_solide(poutre((int(-150 * math.cos(a)), 0, int(-150 * math.sin(a))),
                               (int(150 * math.cos(a)), 0, int(150 * math.sin(a))), 20, "act_r_bois", bouts=True))
    acteur("vanne_roue", q, rayon=400)
    rx0, rx1, rz0, rz1 = RIGOLE
    e = (rx1 - rx0) // 2                 # (centrée sur l'axe de la rigole, partant de la vanne vers le sud)
    q = [Quad([(-e, 0, za), (e, 0, za), (e, 0, zb), (-e, 0, zb)], (0, 1, 0), TEX["eau"], solide=False,
              transparent=True)
         for (za, zb) in [(za, min(za + 500, rz1 - rz0)) for za in range(0, rz1 - rz0, 500)]]
    acteur("rigole_eau", q, rayon=2000)
    # le couvercle du coffre du trésorier : la charnière à l'origine (arrière du coffre, au sud), vers le nord
    q = non_solide(bloc(-176, 176, 0, 50, -248, 0, "act_r_bois", dessous=True))
    for x in (-140, 120):
        q += non_solide(bloc(x, x + 20, -2, 54, -252, 2, "act_r_or"))
    acteur("couvercle_tresor", q, rayon=500)
    # un morceau du voile du 4e tableau de la mairie (16 morceaux de 175 x 200, face à l'ouest)
    l, h = 700 // 4, 800 // 4
    q = [Quad([(0, 0, l // 2), (0, 0, -l // 2), (0, h, -l // 2), (0, h, l // 2)], (-1, 0, 0), "act_g_toile",
              solide=False)]
    acteur("voile_tableau", q, rayon=400)
    # (l'ancienne dalle gravée, des Deux Époques, n'existe plus)
    vieux = os.path.join(G.DOSSIER_MOD, "actors", "dalle_gravee")
    if os.path.isdir(vieux):
        shutil.rmtree(vieux)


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
    # sabliers : { x, dessus, z, époque (0 : les trois) }
    DONNEES["sabliers"] = [(x, y, zz, SEULEMENT.get(k, 0)) for k, (x, y, zz) in enumerate(SABLIERS)]
    DONNEES["arrivee"] = ARRIVEE
    DONNEES["cadran"] = (CADRAN[0], 420, CADRAN[1])
    DONNEES["mort"] = MORT
    DONNEES["tour"] = TC
    DONNEES["spirale"] = SPIRALE
    DONNEES["rouges_par_zone"] = [sum(1 for r in DONNEES["rouges"] if r[0] == ep) for ep in EPOQUES]
    lignes = ["-- Généré par outils/aventure_epoques.py : ne pas modifier à la main.",
              "-- Les Trois Époques : positions utiles au Lua (voyage_epoques.lua).",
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
    zones = [zone(ep) for ep in EPOQUES]
    for z in zones:
        z.quads = decouper(z.quads)
    ecrire_niveau("epoques", "LEVEL_EPOQUES", zones)
    acteurs_epoques()
    # (les étoiles données par le Lua : l'arbre, la clé, la capsule, les 100 pièces ; celle des pièces
    # rouges sort de l'étoile cachée du jeu, au-dessus du cadran)
    ETOILES[1] = (-4200, ARBRE["haut"] + 220, 4000)
    ETOILES[2] = (COFFRE[0], 450, COFFRE[1])
    ETOILES[3] = (DONNEES["capsule"]["x"], 400, DONNEES["capsule"]["z"])
    ETOILES[5] = (CADRAN[0], 420, CADRAN[1])
    ecrire_donnees()
    total = 0
    for z in zones:
        n = sum(1 for o in z.objets if "YELLOW_COIN" in o)
        total += n
        print("Les Trois Époques, zone %d : %d pièces jaunes, %d rouges" %
              (z.index, n, sum(1 for o in z.objets if "RED_COIN" in o)))
    print("En tout : %d pièces jaunes (+ 16 en rouges)" % total)


if __name__ == "__main__":
    epoques()
