#!/usr/bin/env python3
"""
Les deux tableaux du 1er étage du château (le château d'origine) :

  - « La Nuit étoilée » (niveau 62) : le tableau aux étoiles du mur de briques, au pied de l'escalier
    du 2e étage. Un ciel de nuit sur une mer de nuages bleus, comme sur la toile. 3 étoiles :
      0. Sur le croissant de lune (au bout de l'escalier d'étoiles, au nord) ;
      1. Les étoiles filantes (des étoiles qui vont et viennent, à l'ouest) ;
      2. Les 8 pièces rouges.
  - « La Mer de nuages » (niveau 63) : les deux tableaux de nuages qui encadrent celui de
    Trempe-Sèche. On arrive à l'ouest par le tableau de gauche, à l'est par celui de droite, et le
    ciel n'est pas tout à fait le même : par la gauche, un arc-en-ciel mène à l'île du couchant ; par
    la droite, des nuages-ascenseurs montent à l'île du levant (posés par le Lua, voute_celeste.lua).
    4 étoiles :
      0. Au sommet de la tour de nuages ;
      1. L'étoile du couchant (entrer par le tableau de gauche) ;
      2. L'étoile du levant (entrer par le tableau de droite) ;
      3. Les 8 pièces rouges.
Les positions utiles au Lua sont écrites dans donnees_ciel.lua. Repère : le nord est vers les z négatifs.
"""

import math
import os
import random
import shutil

import generer_salle as G
from generer_salle import (Quad, Zone, rect, bloc, prisme, obj, _quad_uv, ecrire_niveau, ecrire_acteur, numero,
                           vide_mortel)
from aventure_route import non_solide, decouper

TEXTURES_CIEL = ["nuage_nuit", "nuage_bleu", "nuage_blanc", "ciel", "etoile", "lune", "arc"]
for _n in TEXTURES_CIEL:
    G.TEXTURES_PERSO["n_" + _n] = ("levels/nuit/n_%s.rgba16" % _n, 64, 64)
    G.TAILLES_TEX["n_" + _n] = (64, 64)
    G.TAILLES_TEX["act_n_" + _n] = (64, 64)

G.NUMEROS["LEVEL_NUIT"] = 62
G.NUMEROS["LEVEL_NUAGES"] = 63

# Retour au château : le point de sortie du tableau de Trempe-Sèche (1er étage) ; le Lua replace
# ensuite Mario devant le bon tableau.
NOEUD_CHATEAU = 0x32


def N(nom):
    return "n_" + nom


ETOILES = {"nuit": {}, "nuages": {}}
DONNEES = {}


def acteur(nom, quads, rayon=600):
    dossier = os.path.join(G.DOSSIER_MOD, "actors", nom)
    os.makedirs(dossier, exist_ok=True)
    for t in sorted({q.texture for q in quads if q.texture.startswith("act_")}):
        base = t[len("act_"):]
        shutil.copyfile(os.path.join(G.DOSSIER_MOD, "levels", "nuit", base + ".rgba16.png"),
                        os.path.join(dossier, base + ".rgba16.png"))
        G.TEXTURES_ACTEURS[t] = (nom, base + ".rgba16", 64, 64)
    ecrire_acteur(nom, quads, rayon)


def etoile(z, niveau, idx, x, y, zz):
    ETOILES[niveau][idx] = (int(x), int(y), int(zz))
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


def sorties(z):
    """Après une étoile (il n'y en a pas : les étoiles ne font pas sortir) ou une chute : le château."""
    z.warps += ["WARP_NODE(0xF0, LEVEL_CASTLE, 0x02, 0x%02X, WARP_NO_CHECKPOINT)," % NOEUD_CHATEAU,
                "WARP_NODE(0xF1, LEVEL_CASTLE, 0x02, 0x%02X, WARP_NO_CHECKPOINT)," % NOEUD_CHATEAU]


# ---------------------------------------------------------------------------
# Les formes
# ---------------------------------------------------------------------------
def nuage(cx, cz, haut, r, dessus, cote=None, ep=160, bosses=6, graine=0):
    """Un nuage où l'on marche : un disque épais, et des bosses arrondies tout autour, un peu plus
    basses que le dessus (on y descend en marchant, on remonte sans sauter)."""
    cote = cote or dessus
    q = prisme(cx, cz, r, haut - ep, haut, dessus, cote, n=12, dessous=True)
    rnd = random.Random(graine * 7919 + cx * 31 + cz)
    for k in range(bosses):
        a = 2 * math.pi * (k + rnd.uniform(-0.15, 0.15)) / bosses
        rb = int(r * rnd.uniform(0.32, 0.42))
        bx, bz = int(cx + r * 0.86 * math.cos(a)), int(cz + r * 0.86 * math.sin(a))
        q += prisme(bx, bz, rb, haut - ep - rnd.randint(20, 60), haut - 20, dessus, cote, n=8, dessous=True)
    return q


def nuage_decor(cx, cy, cz, r, tex, graine=0):
    """Un gros nuage de décor (sans collision) : trois disques empilés en dôme, et des bosses."""
    q = []
    rnd = random.Random(graine)
    h = int(r * 0.35)
    for (k, f) in enumerate((1.0, 0.72, 0.42)):
        q += prisme(int(cx), int(cz), int(r * f), int(cy + k * h * 0.6), int(cy + k * h * 0.6 + h), tex, n=10,
                    dessous=(k == 0))
    for k in range(5):
        a = 2 * math.pi * k / 5 + rnd.uniform(0, 1)
        q += prisme(int(cx + r * 0.9 * math.cos(a)), int(cz + r * 0.9 * math.sin(a)), int(r * 0.4),
                    int(cy), int(cy + h * 0.8), tex, n=8, dessous=True)
    return non_solide(q)


def etoile_plate(cx, cz, r, y0, y1, tex, angle=0.0, solide=True):
    """Une étoile à cinq branches, à plat (plateforme)."""
    pts = []
    for i in range(10):
        a = angle - math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.5
        pts.append((int(round(cx + rr * math.cos(a))), int(round(cz + rr * math.sin(a)))))
    q = []
    for k in range(5):
        i0, o, i1 = (2 * k - 1) % 10, 2 * k, 2 * k + 1
        for (y, ny) in ((y1, 1), (y0, -1)):
            coins = [(cx, y, cz), (pts[i0][0], y, pts[i0][1]), (pts[o][0], y, pts[o][1]), (pts[i1][0], y, pts[i1][1])]
            q.append(_quad_uv(coins, tex, normale=(0, ny, 0), solide=solide))
    for i in range(10):
        a, b = pts[i], pts[(i + 1) % 10]
        mx, mz = (a[0] + b[0]) / 2 - cx, (a[1] + b[1]) / 2 - cz
        coins = [(a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], y1, b[1]), (a[0], y1, a[1])]
        q.append(_quad_uv(coins, tex, solide=solide, vers=(mx, 0, mz)))
    return q


def croissant(cx, cz, y0, y1, R, r, d, tex, n=24):
    """Un croissant de lune à plat : le disque (R) moins un disque (r) décalé de d vers le nord."""
    x = (R * R - r * r + d * d) / (2 * d)
    y = math.sqrt(R * R - x * x)
    ta, pa = math.atan2(y, x), math.atan2(y, x - d)

    def monde(lx, lz):       # repère local : le disque intérieur est vers +x ; +x local = nord (-z)
        return (int(round(cx + lz)), int(round(cz - lx)))

    q = []
    pts = []
    for i in range(n + 1):
        t = 0.03 + 0.94 * i / n
        th, ph = ta + (2 * math.pi - 2 * ta) * t, pa + (2 * math.pi - 2 * pa) * t
        po = monde(R * math.cos(th), R * math.sin(th))
        pi_ = monde(d + r * math.cos(ph), r * math.sin(ph))
        pts.append((po, pi_))
    for i in range(n):
        (o0, i0), (o1, i1) = pts[i], pts[i + 1]
        for (y, ny) in ((y1, 1), (y0, -1)):
            q.append(_quad_uv([(o0[0], y, o0[1]), (o1[0], y, o1[1]), (i1[0], y, i1[1]), (i0[0], y, i0[1])], tex,
                              normale=(0, ny, 0)))
        # bord extérieur (vers l'extérieur du grand disque), bord intérieur (vers le creux)
        q.append(_quad_uv([(o0[0], y0, o0[1]), (o1[0], y0, o1[1]), (o1[0], y1, o1[1]), (o0[0], y1, o0[1])], tex,
                          vers=((o0[0] + o1[0]) / 2 - cx, 0, (o0[1] + o1[1]) / 2 - cz)))
        ic = monde(d, 0)
        q.append(_quad_uv([(i0[0], y0, i0[1]), (i1[0], y0, i1[1]), (i1[0], y1, i1[1]), (i0[0], y1, i0[1])], tex,
                          vers=(ic[0] - (i0[0] + i1[0]) / 2, 0, ic[1] - (i0[1] + i1[1]) / 2)))
    for (bout, voisin) in ((pts[0], pts[1]), (pts[-1], pts[-2])):          # les deux pointes
        (o, i_), (vo, vi) = bout, voisin
        vers = ((o[0] + i_[0] - vo[0] - vi[0]) / 2, 0, (o[1] + i_[1] - vo[1] - vi[1]) / 2)
        q.append(_quad_uv([(o[0], y0, o[1]), (i_[0], y0, i_[1]), (i_[0], y1, i_[1]), (o[0], y1, o[1])], tex,
                          vers=vers))
    return q


def voute(x0, x1, z0, z1, y0, y1, tex):
    """La voûte étoilée : une grande boîte vue de l'intérieur, sans collision."""
    q = []
    q += rect("z", z0, x0, x1, y0, y1, (0, 0, 1), tex) + rect("z", z1, x0, x1, y0, y1, (0, 0, -1), tex)
    q += rect("x", x0, z0, z1, y0, y1, (1, 0, 0), tex) + rect("x", x1, z0, z1, y0, y1, (-1, 0, 0), tex)
    q += rect("y", y1, x0, x1, z0, z1, (0, -1, 0), tex)
    return non_solide(q)


def etoiles_decor(rnd, nombre, garder, tex):
    """Petites étoiles d'or dans le ciel (décor)."""
    q = []
    while nombre > 0:
        x, y, zz = rnd.uniform(-9000, 9000), rnd.uniform(1500, 7000), rnd.uniform(-9000, 9000)
        if not garder(x, y, zz):
            continue
        s = rnd.randint(40, 90)
        q += non_solide(bloc(int(x - s), int(x + s), int(y - s), int(y + s), int(zz - s), int(zz + s), tex,
                             dessous=True))
        nombre -= 1
    return q


# ---------------------------------------------------------------------------
# La Nuit étoilée
# ---------------------------------------------------------------------------
HUB = (0, 0, 240, 750)                     # le grand nuage du milieu (x, z, dessus, rayon)
ESCALIER = [(0, -1150, 420), (450, -1700, 600), (0, -2250, 780), (-450, -2800, 960), (0, -3350, 1140),
            (450, -3900, 1320)]
LUNE = (0, -5250, 1500)
FILANTES = [  # les étoiles filantes (centre, axe, amplitude, période, phase)
    {"centre": (-1350, 300, 0), "axe": "z", "amplitude": 500, "periode": 200, "phase": 0.0},
    {"centre": (-2150, 420, 0), "axe": "y", "amplitude": 200, "periode": 160, "phase": 0.25},
    {"centre": (-2950, 540, 0), "axe": "z", "amplitude": 600, "periode": 220, "phase": 0.5},
]
COUCHANT_NUIT = (-4100, 0, 640, 600)
NUAGES_EST = [(1350, 0, 330, 320), (2050, -600, 460, 320), (2350, -1450, 600, 340), (1900, -2250, 740, 320),
              (1300, -2950, 880, 300)]


def zone_nuit():
    z = Zone(1, spawn=(0, 0, 3500, 180), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_WATER",
             fond="BACKGROUND_HAUNTED", terrain="TERRAIN_SNOW", arrivee="bhvSpinAirborneWarp",
             ambiante=(0x50, 0x58, 0x90), diffuse=(0xB0, 0xC0, 0xFF))
    z.lointain = 30000
    sorties(z)
    z.quads += vide_mortel(-11000, 11000, -11000, 11000)
    B, Nn = N("nuage_bleu"), N("nuage_nuit")
    E, L = N("etoile"), N("lune")

    # l'arrivée, le chemin vers le grand nuage
    z.quads += nuage(0, 3300, 0, 750, B, Nn, graine=1)
    z.quads += nuage(-200, 2050, 80, 340, B, Nn, graine=2)
    z.quads += nuage(350, 1250, 160, 380, B, Nn, graine=3)
    hx, hz, hy, hr = HUB
    z.quads += nuage(hx, hz, hy, hr, B, Nn, graine=4)

    # au nord : l'escalier d'étoiles, puis la lune
    for (k, (x, zz, y)) in enumerate(ESCALIER):
        z.quads += etoile_plate(x, zz, 270, y - 60, y, E, angle=0.3 * k)
    lx, lz, ly = LUNE
    z.quads += croissant(lx, lz, ly - 250, ly, 1000, 800, 420, L)
    etoile(z, "nuit", 0, lx, ly + 200, lz + 690)                    # 0. sur le croissant de lune
    z.objets.append(obj("E_MODEL_1UP", lx + 560, ly + 60, lz - 520, "bhv1Up"))

    # à l'ouest : les étoiles filantes (acteurs du Lua) jusqu'au nuage du couchant
    DONNEES["filantes"] = FILANTES
    cx, cz, cy, cr = COUCHANT_NUIT
    z.quads += nuage(cx, cz, cy, cr, B, Nn, graine=5)
    etoile(z, "nuit", 1, cx, cy + 200, cz)                          # 1. les étoiles filantes

    # à l'est : les nuages bleu nuit des pièces rouges
    for (k, (x, zz, y, r)) in enumerate(NUAGES_EST):
        z.quads += nuage(x, zz, y, r, Nn, Nn, graine=10 + k)
        rouge(z, x, y + 60, zz)
    rouge(z, -200, 140, 2050)
    rouge(z, ESCALIER[2][0], ESCALIER[2][2] + 60, ESCALIER[2][1])
    rouge(z, cx + 350, cy + 60, cz - 300)
    z.objets.append(obj("MODEL_NONE", hx, hy + 260, hz, "bhvHiddenRedCoinStar", 2 << 24))   # 2. les pièces rouges
    ETOILES["nuit"][2] = (hx, hy + 260, hz)

    # pièces, habitants
    cercle_pieces(z, 0, 60, 3300, 420, 8)
    ligne_pieces(z, (-200, 140, 2050), (350, 220, 1250), 3)
    cercle_pieces(z, hx, hy + 60, hz, 480, 8)
    for (x, zz, y) in ESCALIER[1::2]:
        piece_j(z, x, y + 60, zz)
    for (x, y, zz) in ((-300, hy, -300), (300, hy, 350), (2350, 600, -1450)):
        z.objets.append(obj("E_MODEL_BOO", x, y + 40, zz, "bhvBoo"))
    z.objets.append(obj("E_MODEL_FLYGUY", 400, 1100, -2600, "bhvFlyGuy"))

    # le décor : la voûte étoilée, la mer de nuages en bas, les nuages bleu nuit à l'horizon
    z.quads += voute(-10000, 10000, -10000, 10000, -4000, 8000, N("ciel"))
    rnd = random.Random(62)
    for k in range(16):
        a = 2 * math.pi * k / 16 + rnd.uniform(-0.1, 0.1)
        d = rnd.uniform(7800, 8800)
        z.quads += nuage_decor(d * math.cos(a), rnd.uniform(-300, 900), d * math.sin(a), rnd.uniform(900, 1700),
                               Nn, graine=k)
    for k in range(24):
        x, zz = rnd.uniform(-8000, 8000), rnd.uniform(-8000, 8000)
        z.quads += nuage_decor(x, rnd.uniform(-1600, -1100), zz, rnd.uniform(1200, 2000), B, graine=100 + k)
    z.quads += etoiles_decor(rnd, 70, lambda x, y, zz: abs(x) > 4500 or abs(zz + 2000) > 4500 or y > 4000, E)
    return z


# ---------------------------------------------------------------------------
# La Mer de nuages
# ---------------------------------------------------------------------------
PLACE = (0, 1200, 0, 900)
GAUCHE, DROITE = (-3400, 1400, 100, 700), (3400, 1400, 100, 700)
TOUR = (0, -1400)
COUCHANT = (-4200, -2300, 900, 600)
LEVANT = (4200, -2300, 1100, 600)
# l'arc-en-ciel (tableau de gauche) : du nuage de gauche à l'île du couchant
ARC = {"depart": (-3400, 100, 800), "arrivee": (-4150, 900, -1720), "largeur": 500, "fleche": 200}
# les nuages-ascenseurs (tableau de droite)
ASCENSEURS = [
    {"centre": (3500, 400, 100), "axe": "y", "amplitude": 300, "periode": 180, "phase": 0.0},
    {"centre": (3900, 700, -700), "axe": "x", "amplitude": 400, "periode": 220, "phase": 0.3},
    {"centre": (4100, 900, -1450), "axe": "y", "amplitude": 250, "periode": 160, "phase": 0.6},
]


def zone_nuages():
    z = Zone(1, spawn=(GAUCHE[0], GAUCHE[2], GAUCHE[1] + 200, 90), noeud_test=0x0A, warps_defaut=False,
             musique="SEQ_LEVEL_SLIDE", fond="BACKGROUND_ABOVE_CLOUDS", terrain="TERRAIN_SNOW",
             arrivee="bhvSpinAirborneWarp", ambiante=(0x88, 0x88, 0x98), diffuse=(0xFF, 0xFF, 0xF4))
    z.lointain = 30000
    sorties(z)
    # l'arrivée par le tableau de droite
    n = numero("LEVEL_NUAGES")
    z.warps.append("WARP_NODE(0x0B, %s, 0x01, 0x0B, WARP_NO_CHECKPOINT)," % n)
    z.objets.append(obj("MODEL_NONE", DROITE[0], DROITE[2], DROITE[1] + 200, "bhvSpinAirborneWarp", 0x0B << 16, 270))
    z.quads += vide_mortel(-11000, 11000, -11000, 11000)
    W = N("nuage_blanc")

    px, pz, py, pr = PLACE
    z.quads += nuage(px, pz, py, pr, W, graine=20)
    for (sx, (x, zz, y, r)) in ((-1, GAUCHE), (1, DROITE)):
        z.quads += nuage(x, zz, y, r, W, graine=21 + sx)
        # les marchepieds vers la place
        for (k, (mx, mz, my, mr)) in enumerate(((2350, 1250, 60, 260), (1700, 1150, 30, 260), (1150, 1200, 15, 200))):
            z.quads += nuage(sx * mx, mz, my, mr, W, bosses=4, graine=30 + k + sx)
        rouge(z, sx * 1700, 90, 1150)
        ligne_pieces(z, (sx * 2900, 160, 1400), (sx * 1150, 75, 1200), 4)

    # la tour de nuages, au nord de la place : un escalier en spirale jusqu'au sommet
    z.quads += nuage(0, 0, 100, 250, W, bosses=4, graine=40)
    rouge(z, 0, 160, 0)
    tx, tz = TOUR
    marches = []
    for k in range(8):
        a = math.radians(50 * k)
        x, zz, y = int(tx + 600 * math.sin(a)), int(tz + 600 * math.cos(a)), 200 + 170 * k
        z.quads += nuage(x, zz, y, 230, W, bosses=4, graine=50 + k)
        marches.append((x, y, zz))
    for k in (2, 5):
        x, y, zz = marches[k]
        rouge(z, x, y + 60, zz)
    for k in (1, 3, 4, 6, 7):
        x, y, zz = marches[k]
        piece_j(z, x, y + 60, zz)
    z.quads += nuage(tx, tz, 1560, 330, W, graine=60)
    etoile(z, "nuages", 0, tx, 1760, tz)                          # 0. au sommet de la tour
    rouge(z, tx + 180, 1620, tz + 150)
    rouge(z, px - 450, 60, pz)
    rouge(z, px + 450, 60, pz + 300)
    z.objets.append(obj("MODEL_NONE", px, 420, pz + 300, "bhvHiddenRedCoinStar", 3 << 24))   # 3. pièces rouges
    ETOILES["nuages"][3] = (px, 420, pz + 300)

    # les deux îles des bouts du ciel (on n'y arrive que par un côté)
    for (k, (x, zz, y, r)) in ((1, COUCHANT), (2, LEVANT)):
        z.quads += nuage(x, zz, y, r, W, graine=70 + k)
        etoile(z, "nuages", k, x, y + 200, zz)                   # 1. couchant ; 2. levant
        cercle_pieces(z, x, y + 60, zz, 380, 6)
    DONNEES["arc"] = ARC
    DONNEES["ascenseurs"] = ASCENSEURS

    # habitants, pièces
    cercle_pieces(z, px, 60, pz, 600, 8)
    for (x, zz) in ((-300, 1500), (350, 900)):
        z.objets.append(obj("E_MODEL_GOOMBA", x, 0, zz, "bhvGoomba"))
    z.objets.append(obj("E_MODEL_FLYGUY", 500, 1100, -1400, "bhvFlyGuy"))
    z.objets.append(obj("E_MODEL_ENEMY_LAKITU", 0, 900, 1500, "bhvEnemyLakitu"))
    z.objets.append(obj("E_MODEL_1UP", tx - 200, 1620, tz - 120, "bhv1Up"))

    # le décor : la mer de nuages en dessous, de gros nuages au loin
    rnd = random.Random(63)
    for k in range(28):
        x, zz = rnd.uniform(-8500, 8500), rnd.uniform(-8500, 8500)
        z.quads += nuage_decor(x, rnd.uniform(-1700, -1200), zz, rnd.uniform(1300, 2100), W, graine=200 + k)
    for k in range(12):
        a = 2 * math.pi * k / 12 + rnd.uniform(-0.1, 0.1)
        d = rnd.uniform(7800, 8800)
        z.quads += nuage_decor(d * math.cos(a), rnd.uniform(-200, 1200), d * math.sin(a), rnd.uniform(1000, 1600),
                               W, graine=300 + k)
    return z


# ---------------------------------------------------------------------------
# Les acteurs
# ---------------------------------------------------------------------------
def acteurs_ciel():
    acteur("etoile_filante", etoile_plate(0, 0, 280, -60, 0, "act_n_etoile"), rayon=500)
    acteur("nuage_mobile", nuage(0, 0, 0, 300, "act_n_nuage_blanc", bosses=5, graine=90), rayon=600)
    # l'arc-en-ciel : une bande qui monte en arc, posée à son point de départ
    a, b = ARC["depart"], ARC["arrivee"]
    dx, dy, dz = b[0] - a[0], b[1] - a[1], b[2] - a[2]
    l = math.hypot(dx, dz)
    px, pz = -dz / l * ARC["largeur"] / 2, dx / l * ARC["largeur"] / 2      # demi-largeur, en travers
    n = 18
    q = []

    def point(t):
        return (dx * t, dy * t + ARC["fleche"] * math.sin(math.pi * t), dz * t)

    for i in range(n):
        p0, p1 = point(i / n), point((i + 1) / n)
        g0 = (int(p0[0] - px), int(p0[1]), int(p0[2] - pz))
        d0 = (int(p0[0] + px), int(p0[1]), int(p0[2] + pz))
        g1 = (int(p1[0] - px), int(p1[1]), int(p1[2] - pz))
        d1 = (int(p1[0] + px), int(p1[1]), int(p1[2] + pz))
        q.append(_quad_uv([g0, d0, d1, g1], "act_n_arc", vers=(0, 1, 0)))
        bas = [(c[0], c[1] - 50, c[2]) for c in (g0, d0, d1, g1)]
        q.append(_quad_uv(bas, "act_n_arc", vers=(0, -1, 0), solide=False))
        for (u, v) in ((g0, g1), (d0, d1)):
            q.append(_quad_uv([u, v, (v[0], v[1] - 50, v[2]), (u[0], u[1] - 50, u[2])], "act_n_arc",
                              vers=(u[0] - (g0[0] + d0[0]) / 2, 0, u[2] - (g0[2] + d0[2]) / 2)))
    acteur("arc_en_ciel", q, rayon=3000)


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
    lignes = ["-- Généré par outils/aventure_ciel.py : ne pas modifier à la main.",
              "-- Positions de la Nuit étoilée et de la Mer de nuages utiles au Lua (voute_celeste.lua).",
              "CIEL_DONNEES = {"]
    for k in sorted(DONNEES):
        lignes.append("    %s = %s," % (k, lua(DONNEES[k])))
    for niv in ("nuit", "nuages"):
        lignes.append("    etoiles_%s = {" % niv)
        for idx in sorted(ETOILES[niv]):
            lignes.append("        [%d] = %s," % (idx, lua(ETOILES[niv][idx])))
        lignes.append("    },")
    lignes.append("}")
    G._ecrire(os.path.join(G.DOSSIER_MOD, "donnees_ciel.lua"), "\n".join(lignes) + "\n")


def ciel():
    for v in ETOILES.values():
        v.clear()
    DONNEES.clear()
    z = zone_nuit()
    z.quads = decouper(z.quads)
    ecrire_niveau("nuit", "LEVEL_NUIT", [z])
    z = zone_nuages()
    z.quads = decouper(z.quads)
    ecrire_niveau("nuages", "LEVEL_NUAGES", [z])
    acteurs_ciel()
    ecrire_donnees()
    print("La Nuit étoilée et la Mer de nuages : %d + %d étoiles" % (len(ETOILES["nuit"]), len(ETOILES["nuages"])))


if __name__ == "__main__":
    ciel()
