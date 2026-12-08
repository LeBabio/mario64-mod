#!/usr/bin/env python3
"""
Les deux tableaux du 1er étage du château (le château d'origine). Une seule étoile chacun :

  - « La Nuit étoilée » (niveau 62) : le tableau aux étoiles du mur de briques, au pied de l'escalier
    du 2e étage. Un ciel de nuit sur une mer de nuages bleus. Sur le nuage d'arrivée, l'autel de la
    casquette ailée et le tremplin en étoile (il ne lance que Mario ailé) ; dans le ciel, les sept
    anneaux de la constellation de la Couronne, à traverser d'un seul vol, dans l'ordre. L'étoile se
    pose alors sur le croissant de lune (voute_celeste.lua).
  - « La Mer de nuages » (niveau 63) : les deux tableaux de nuages qui encadrent celui de
    Trempe-Sèche. Par la gauche (ouest) : l'arc-en-ciel, l'île du couchant, les nuages fondants et
    l'autel du soleil (rallumer le soleil dissipe l'orage de la tour). Par la droite (est) : les
    nuages-ascenseurs, l'île du levant, le pont des rafales et l'autel du vent (réveiller le vent fait
    monter un courant d'air au sommet de la tour). Les deux ensemble : le courant d'air mène au jardin
    des vents, et à l'étoile.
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

TEXTURES_CIEL = ["nuage_nuit", "nuage_bleu", "nuage_blanc", "ciel", "etoile", "lune", "arc", "orage", "couchant",
                 "soleil"]
for _n in TEXTURES_CIEL:
    G.TEXTURES_PERSO["n_" + _n] = ("levels/nuit/n_%s.rgba16" % _n, 64, 64)
    G.TAILLES_TEX["n_" + _n] = (64, 64)
    G.TAILLES_TEX["act_n_" + _n] = (64, 64)

G.NUMEROS["LEVEL_NUIT"] = 62
G.NUMEROS["LEVEL_NUAGES"] = 63

# Retour au château : le point de sortie du tableau de Trempe-Sèche (1er étage) ; le Lua replace
# ensuite Mario devant le bon tableau.
NOEUD_CHATEAU = 0x32
NOEUD_MORT = 0x64          # le même endroit, mais « on revient d'une chute » (pas de menu d'étoile)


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


def vide_lointain(R=24000, pas=8000):
    """Le vide mortel, très loin (pas de mur au bord du monde), en dalles : un seul grand triangle
    fait déborder un calcul en entiers du moteur (Mario se croit alors hors du niveau)."""
    q = []
    for x in range(-R, R, pas):
        for zz in range(-R, R, pas):
            q += vide_mortel(x, x + pas, zz, zz + pas)
    return q


def sorties(z):
    """Après une étoile (il n'y en a pas : les étoiles ne font pas sortir) ou une chute : le château.
    Une chute va au point « mort » du tableau (0x64) : sinon le jeu croit qu'on a pris une étoile
    et ouvre le menu de sauvegarde."""
    z.warps += ["WARP_NODE(0xF0, LEVEL_CASTLE, 0x02, 0x%02X, WARP_NO_CHECKPOINT)," % NOEUD_CHATEAU,
                "WARP_NODE(0xF1, LEVEL_CASTLE, 0x02, 0x%02X, WARP_NO_CHECKPOINT)," % NOEUD_MORT]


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


def voute(R, tex, bandes=16, tranches=32):
    """La voûte étoilée : une immense sphère vue de l'intérieur, sans collision (pas de coins de
    boîte au loin : on ne voit jamais le bord du monde). Chaque face porte une image entière de la
    texture (elle se répète sans couture), pour que ses coordonnées ne débordent pas."""
    def point(k, i):
        lat = -math.pi / 2 + math.pi * k / bandes
        lon = 2 * math.pi * i / tranches
        return (R * math.cos(lat) * math.cos(lon), R * math.sin(lat), R * math.cos(lat) * math.sin(lon))
    q = []
    for k in range(bandes):
        for i in range(tranches):
            a, b, c, d = point(k, i), point(k, i + 1), point(k + 1, i + 1), point(k + 1, i)
            m = [(a[j] + b[j] + c[j] + d[j]) / 4 for j in range(3)]
            l = math.sqrt(sum(v * v for v in m)) or 1
            coins = [tuple(int(round(v)) for v in p) for p in (a, b, c, d)]
            uv = [(0, 2048), (2048, 2048), (2048, 0), (0, 0)]
            q.append(Quad(coins, tuple(-v / l for v in m), tex, uv=uv))
    return non_solide(q)


def etoiles_decor(rnd, nombre, garder, tex):
    """Petites étoiles d'or dans le ciel (décor)."""
    q = []
    while nombre > 0:
        x, y, zz = rnd.uniform(-18000, 18000), rnd.uniform(1500, 14000), rnd.uniform(-18000, 18000)
        if not garder(x, y, zz) or x * x + y * y + zz * zz > 20000 ** 2:     # (dans la voûte)
            continue
        s = rnd.randint(40, 90)
        q += non_solide(bloc(int(x - s), int(x + s), int(y - s), int(y + s), int(zz - s), int(zz + s), tex,
                             dessous=True))
        nombre -= 1
    return q


# ---------------------------------------------------------------------------
# La Nuit étoilée : « La constellation endormie »
# ---------------------------------------------------------------------------
# Sur le grand nuage du milieu : un autel où flotte la casquette ailée, et le tremplin des étoiles,
# qui ne lance que Mario ailé (comme un canon). Dans le ciel, sept anneaux d'étoiles dessinent une
# couronne autour de la lune : il faut les traverser dans l'ordre, en volant, sans se poser (se poser
# éteint la constellation). Quand elle brille, c'est pour de bon : l'étoile apparaît sur le croissant
# de lune, qu'on n'atteint qu'en volant (et en se posant dessus).
# Le bord du monde : au-delà de ce rayon (autour de 0, 0), un vent contraire ramène doucement Mario
# (pas de mur invisible) ; les nuages du décor et la voûte sont bien plus loin.
LIMITE = 10500
HUB = (0, 0, 240, 750)                     # le grand nuage du milieu (x, z, dessus, rayon)
TREMPLIN = (0, 300, 0, 300)                # x, y du dessus, z, rayon
CASQUETTE = (0, 330, 480)                  # l'autel de la casquette ailée (x, y du dessus, z)
ANNEAUX = [(0, 1600, -2000), (-2200, 1450, -3400), (-2600, 1250, -5600), (-600, 1400, -6800),
           (1600, 1200, -5800), (2600, 1050, -3600), (1400, 900, -1800)]
RAYON_ANNEAU = 450
LUNE = (0, -4200, 1300)                     # x, z, y du dessus
NUAGES_EST = [(1350, 0, 330, 320), (2050, -600, 460, 320), (2350, -1450, 600, 340)]


def zone_nuit():
    z = Zone(1, spawn=(0, 0, 3500, 180), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_WATER",
             fond="BACKGROUND_HAUNTED", terrain="TERRAIN_SNOW", arrivee="bhvSpinAirborneWarp",
             ambiante=(0x50, 0x58, 0x90), diffuse=(0xB0, 0xC0, 0xFF))
    z.lointain = 30000
    sorties(z)
    z.quads += vide_lointain()
    B, Nn = N("nuage_bleu"), N("nuage_nuit")
    E, L = N("etoile"), N("lune")

    # l'arrivée, le chemin vers le grand nuage
    z.quads += nuage(0, 3300, 0, 750, B, Nn, graine=1)
    z.quads += nuage(-200, 2050, 80, 340, B, Nn, graine=2)
    z.quads += nuage(350, 1250, 160, 380, B, Nn, graine=3)
    hx, hz, hy, hr = HUB
    z.quads += nuage(hx, hz, hy, hr, B, Nn, graine=4)

    # le tremplin des étoiles (au milieu) et l'autel de la casquette ailée
    tx, ty, tz, tr = TREMPLIN
    z.quads += etoile_plate(tx, tz, tr, hy - 20, ty, E, angle=0.0)
    cx, cy, cz = CASQUETTE
    z.quads += prisme(cx, cz, 130, hy - 20, cy, L, E, n=10)      # (un socle rond : pas de branches minces)
    DONNEES["limite"] = LIMITE
    DONNEES["tremplin"] = {"x": tx, "y": ty, "z": tz, "r": tr - 60}
    DONNEES["casquette"] = (cx, cy + 90, cz)

    # les sept anneaux de la constellation (posés par le Lua), et des pièces qui guident d'un anneau
    # au suivant
    anneaux, prec = [], (tx, ty + 600, tz)
    for (x, y, zz) in ANNEAUX:
        yaw = int(math.degrees(math.atan2(x - prec[0], zz - prec[2]))) % 360    # dans le sens du vol
        anneaux.append({"x": x, "y": y, "z": zz, "yaw": yaw})
        for t in (0.3, 0.55, 0.8):
            piece_j(z, prec[0] + (x - prec[0]) * t, prec[1] + (y - prec[1]) * t, prec[2] + (zz - prec[2]) * t)
        prec = (x, y, zz)
    DONNEES["anneaux"] = anneaux
    DONNEES["rayon_anneau"] = RAYON_ANNEAU

    # la lune, au milieu de la couronne : l'étoile y apparaît (le Lua la pose quand la constellation
    # brille). On n'y arrive qu'en volant.
    lx, lz, ly = LUNE
    z.quads += croissant(lx, lz, ly - 250, ly, 900, 720, 380, L)
    ETOILES["nuit"][0] = (lx, ly + 200, lz + 620)
    z.objets.append(obj("E_MODEL_1UP", lx - 500, ly + 60, lz + 450, "bhv1Up"))

    # à l'est, quelques nuages bleu nuit : des pièces et un champignon
    for (k, (x, zz, y, r)) in enumerate(NUAGES_EST):
        z.quads += nuage(x, zz, y, r, Nn, Nn, graine=10 + k)
        cercle_pieces(z, x, y + 60, zz, 180, 5)
    z.objets.append(obj("E_MODEL_1UP", 2350, 660, -1450, "bhv1Up"))

    # pièces, habitants
    cercle_pieces(z, 0, 60, 3300, 420, 8)
    ligne_pieces(z, (-200, 140, 2050), (350, 220, 1250), 3)
    cercle_pieces(z, hx, hy + 60, hz, 660, 8)
    z.objets.append(obj("E_MODEL_BOO", 300, hy + 40, 2050, "bhvBoo"))
    z.objets.append(obj("E_MODEL_BOO", 2050, 500, -600, "bhvBoo"))

    # le décor : la voûte étoilée, la mer de nuages en bas, les nuages bleu nuit à l'horizon
    z.quads += voute(22000, N("ciel"))
    rnd = random.Random(62)
    for k in range(16):
        a = 2 * math.pi * k / 16 + rnd.uniform(-0.1, 0.1)
        d = rnd.uniform(12500, 14500)
        z.quads += nuage_decor(d * math.cos(a), rnd.uniform(-300, 1500), d * math.sin(a), rnd.uniform(900, 1700),
                               Nn, graine=k)
    for k in range(40):
        x, zz = rnd.uniform(-15000, 15000), rnd.uniform(-15000, 15000)
        z.quads += nuage_decor(x, rnd.uniform(-1600, -1100), zz, rnd.uniform(1200, 2000), B, graine=100 + k)
    z.quads += etoiles_decor(rnd, 160, lambda x, y, zz: abs(x) > 4500 or abs(zz + 4000) > 4500 or y > 4000, E)
    return z


# ---------------------------------------------------------------------------
# La Mer de nuages : « Le soleil et le vent »
# ---------------------------------------------------------------------------
# Une seule étoile, tout en haut, dans le jardin des vents. Pour y monter :
#   - par le tableau de gauche (on arrive à l'ouest) : l'arc-en-ciel mène à l'île du couchant, puis des
#     nuages roses qui fondent sous les pieds mènent à l'autel du soleil. Une attaque au sol sur son
#     bouton rallume le soleil couchant, pour de bon : le nuage d'orage qui coiffe la tour se dissipe ;
#   - par le tableau de droite (on arrive à l'est) : les nuages-ascenseurs mènent à l'île du levant, puis
#     un pont de nuages balayé par des rafales (on s'abrite derrière les piliers) mène à l'autel du
#     vent. Une attaque au sol sur son bouton réveille le vent, pour de bon : la girouette tourne, et un
#     courant d'air monte du sommet de la tour.
# Les deux faits, le courant d'air emporte Mario au-dessus de la tour, jusqu'au jardin des vents :
# des nuages qui bougent, et l'étoile au bout.
PLACE = (0, 1200, 0, 900)
GAUCHE, DROITE = (-3400, 1400, 100, 700), (3400, 1400, 100, 700)
TOUR = (0, -1400)
SOMMET_TOUR = 1560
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
FONDANTS = [(-4400, 960, -3350), (-4000, 1030, -3950), (-4450, 1100, -4550), (-4050, 1170, -5150)]
AUTEL_SOLEIL = (-4300, -5950, 1240, 450)
SOLEIL = (-6600, 3000, -6600, 700)          # le soleil couchant, dans le ciel (x, y, z, rayon)
PONT = {"x0": 4180, "x1": 4420, "z0": -5450, "z1": -2900, "y": 1100,
        "trous": [(-3820, -3600), (-5020, -4800)], "piliers": [-3250, -4200, -5200], "pilier_x": 4510}
AUTEL_VENT = (4300, -5900, 1100, 450)
ORAGE = (0, 2000, -1400)
COLONNE = {"x": 0, "z": -1400, "r": 230, "y0": SOMMET_TOUR - 100, "y1": 3800}
JARDIN = (0, -2200, 3600, 350)
MOBILES_JARDIN = [
    {"centre": (700, 3650, -2700), "axe": "x", "amplitude": 350, "periode": 200, "phase": 0.0},
    {"centre": (1500, 3750, -3300), "axe": "z", "amplitude": 300, "periode": 240, "phase": 0.4},
    {"centre": (2150, 3850, -3900), "axe": "y", "amplitude": 150, "periode": 160, "phase": 0.7},
]
NUAGE_ETOILE = (2700, -4500, 3950, 380)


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
    z.quads += vide_lointain()
    W = N("nuage_blanc")

    # la place, les deux nuages d'arrivée et leurs marchepieds
    px, pz, py, pr = PLACE
    z.quads += nuage(px, pz, py, pr, W, graine=20)
    for (sx, (x, zz, y, r)) in ((-1, GAUCHE), (1, DROITE)):
        z.quads += nuage(x, zz, y, r, W, graine=21 + sx)
        for (k, (mx, mz, my, mr)) in enumerate(((2350, 1250, 60, 260), (1700, 1150, 30, 260), (1150, 1200, 15, 200))):
            z.quads += nuage(sx * mx, mz, my, mr, W, bosses=4, graine=30 + k + sx)
        ligne_pieces(z, (sx * 2900, 160, 1400), (sx * 1150, 75, 1200), 4)

    # la tour de nuages, au nord de la place : un escalier en spirale jusqu'au sommet
    z.quads += nuage(0, 0, 100, 250, W, bosses=4, graine=40)
    tx, tz = TOUR
    marches = []
    for k in range(8):
        a = math.radians(50 * k)
        x, zz, y = int(tx + 600 * math.sin(a)), int(tz + 600 * math.cos(a)), 200 + 170 * k
        z.quads += nuage(x, zz, y, 230, W, bosses=4, graine=50 + k)
        marches.append((x, y, zz))
    for (x, y, zz) in marches[1::2]:
        piece_j(z, x, y + 60, zz)
    z.quads += nuage(tx, tz, SOMMET_TOUR, 330, W, graine=60)
    z.objets.append(obj("E_MODEL_1UP", tx - 200, SOMMET_TOUR + 60, tz - 120, "bhv1Up"))
    DONNEES["orage"] = ORAGE
    DONNEES["colonne"] = COLONNE

    # à l'ouest (par la gauche) : l'arc-en-ciel, l'île du couchant, les nuages qui fondent, l'autel du soleil
    x, zz, y, r = COUCHANT
    z.quads += nuage(x, zz, y, r, W, graine=71)
    cercle_pieces(z, x, y + 60, zz, 380, 6)
    DONNEES["arc"] = ARC
    DONNEES["fondants"] = FONDANTS
    for (fx, fy, fz) in FONDANTS:
        piece_j(z, fx, fy + 60, fz)
    ax, az, ay, ar = AUTEL_SOLEIL
    z.quads += nuage(ax, az, ay, ar, N("couchant"), W, graine=73)
    DONNEES["bouton_soleil"] = (ax, ay, az)
    DONNEES["soleil"] = SOLEIL

    # à l'est (par la droite) : les nuages-ascenseurs, l'île du levant, le pont des rafales, l'autel du vent
    x, zz, y, r = LEVANT
    z.quads += nuage(x, zz, y, r, W, graine=72)
    cercle_pieces(z, x, y + 60, zz, 380, 6)
    DONNEES["ascenseurs"] = ASCENSEURS
    p = PONT
    bords = [p["z0"]]
    for (a, b) in sorted(p["trous"]):
        bords += [a, b]
    bords.append(p["z1"])
    for k in range(0, len(bords), 2):
        z.quads += bloc(p["x0"], p["x1"], p["y"] - 120, p["y"], bords[k], bords[k + 1], W, dessous=True)
    for pz_ in p["piliers"]:
        z.quads += bloc(p["x1"], p["x1"] + 180, p["y"] - 120, p["y"] + 420, pz_ - 160, pz_ + 160, W, dessous=True)
    for k in range(1, 6):
        piece_j(z, (p["x0"] + p["x1"]) / 2, p["y"] + 60, p["z1"] - k * 420)
    DONNEES["pont"] = p
    ax, az, ay, ar = AUTEL_VENT
    z.quads += nuage(ax, az, ay, ar, W, graine=74)
    z.quads += bloc(ax + 230, ax + 290, ay, ay + 650, az - 30, az + 30, N("etoile"))       # le mât de la girouette
    DONNEES["bouton_vent"] = (ax, ay, az)
    DONNEES["girouette"] = (ax + 260, ay + 700, az)

    # tout en haut : le jardin des vents (où l'on arrive par le courant d'air) et l'étoile
    jx, jz, jy, jr = JARDIN
    z.quads += nuage(jx, jz, jy, jr, W, graine=80)
    DONNEES["mobiles_jardin"] = MOBILES_JARDIN
    for m in MOBILES_JARDIN:
        cx, cy, cz = m["centre"]
        piece_j(z, cx, cy + 60, cz)
    x, zz, y, r = NUAGE_ETOILE
    z.quads += nuage(x, zz, y, r, W, graine=81)
    ETOILES["nuages"][0] = (x, y + 200, zz)
    cercle_pieces(z, x, y + 60, zz, 260, 6)

    # habitants, pièces
    cercle_pieces(z, px, 60, pz, 600, 8)
    for (x, zz) in ((-300, 1500), (350, 900)):
        z.objets.append(obj("E_MODEL_GOOMBA", x, 0, zz, "bhvGoomba"))
    z.objets.append(obj("E_MODEL_FLYGUY", 500, 1100, -1400, "bhvFlyGuy"))
    z.objets.append(obj("E_MODEL_ENEMY_LAKITU", 0, 900, 1500, "bhvEnemyLakitu"))

    # le décor : la mer de nuages en dessous, de gros nuages au loin
    rnd = random.Random(63)
    for k in range(44):
        x, zz = rnd.uniform(-15000, 15000), rnd.uniform(-15000, 15000)
        z.quads += nuage_decor(x, rnd.uniform(-1700, -1200), zz, rnd.uniform(1300, 2100), W, graine=200 + k)
    for k in range(12):
        a = 2 * math.pi * k / 12 + rnd.uniform(-0.1, 0.1)
        d = rnd.uniform(12500, 14500)
        z.quads += nuage_decor(d * math.cos(a), rnd.uniform(-200, 1800), d * math.sin(a), rnd.uniform(1000, 1600),
                               W, graine=300 + k)
    return z


# ---------------------------------------------------------------------------
# Les acteurs
# ---------------------------------------------------------------------------
def anneau(tex, R=RAYON_ANNEAU, largeur=80, ep=24, n=20):
    """Un anneau d'étoiles, debout, face à +z (le Lua le tourne) : sans collision."""
    q = []
    r = R - largeur

    def p(rr, k, zz):
        a = 2 * math.pi * k / n
        return (int(rr * math.cos(a)), int(rr * math.sin(a)), zz)

    for k in range(n):
        for (zz, nz) in ((ep, 1), (-ep, -1)):
            q.append(_quad_uv([p(r, k, zz), p(R, k, zz), p(R, k + 1, zz), p(r, k + 1, zz)], tex, normale=(0, 0, nz),
                              solide=False))
        a = 2 * math.pi * (k + 0.5) / n
        for (rr, s) in ((R, 1), (r, -1)):
            q.append(_quad_uv([p(rr, k, -ep), p(rr, k + 1, -ep), p(rr, k + 1, ep), p(rr, k, ep)], tex, solide=False,
                              vers=(s * math.cos(a), s * math.sin(a), 0)))
    # cinq petites pointes, pour que l'anneau ressemble à une étoile
    for k in range(5):
        a = 2 * math.pi * k / 5 + math.pi / 2
        bx, by = R * math.cos(a), R * math.sin(a)
        ux, uy = math.cos(a), math.sin(a)
        vx, vy = -uy, ux
        pts = [(bx + vx * 60, by + vy * 60), (bx + ux * 130, by + uy * 130), (bx - vx * 60, by - vy * 60)]
        for (zz, nz) in ((ep, 1), (-ep, -1)):
            c = [(int(x), int(y), zz) for (x, y) in pts]
            q.append(_quad_uv([c[0], c[1], c[2], c[2]], tex, normale=(0, 0, nz), solide=False))
    return q


def boule(R, tex, bandes=12, tranches=24):
    """Une boule (le soleil) : une vraie sphère (méridiens et parallèles), fermée, sans collision."""
    def point(k, i):
        lat = -math.pi / 2 + math.pi * k / bandes
        lon = 2 * math.pi * i / tranches
        return (R * math.cos(lat) * math.cos(lon), R * math.sin(lat), R * math.cos(lat) * math.sin(lon))
    q = []
    for k in range(bandes):
        for i in range(tranches):
            a, b, c, d = point(k, i), point(k, i + 1), point(k + 1, i + 1), point(k + 1, i)
            coins = [tuple(int(round(v)) for v in p) for p in (a, d, c, b)]
            m = [(a[j] + b[j] + c[j] + d[j]) / 4 for j in range(3)]
            l = math.sqrt(sum(v * v for v in m)) or 1
            # l'image enroulée autour : 4 fois en largeur, 2 fois en hauteur
            uv = [(int(4096 * i / tranches), int(2048 * (bandes - k) / bandes)),
                  (int(4096 * i / tranches), int(2048 * (bandes - k - 1) / bandes)),
                  (int(4096 * (i + 1) / tranches), int(2048 * (bandes - k - 1) / bandes)),
                  (int(4096 * (i + 1) / tranches), int(2048 * (bandes - k) / bandes))]
            q.append(Quad(coins, tuple(v / l for v in m), tex, uv=uv))
    return non_solide(q)


def acteurs_ciel():
    acteur("nuage_mobile", nuage(0, 0, 0, 300, "act_n_nuage_blanc", bosses=5, graine=90), rayon=600)
    acteur("nuage_fondant", nuage(0, 0, 0, 240, "act_n_couchant", bosses=4, graine=92), rayon=500)
    acteur("nuage_orage", nuage(0, 0, 0, 650, "act_n_orage", ep=260, bosses=7, graine=91), rayon=1100)
    acteur("bouton_ciel", prisme(0, 0, 200, -40, 0, "act_n_etoile", "act_n_soleil", n=16), rayon=400)
    acteur("soleil_eteint", boule(SOLEIL[3], "act_n_orage"), rayon=1500)
    acteur("soleil_allume", boule(SOLEIL[3], "act_n_soleil"), rayon=1500)
    girouette = (bloc(-300, 300, -15, 15, -15, 15, "act_n_etoile") + bloc(300, 400, -55, 55, -15, 15, "act_n_soleil")
                 + bloc(-380, -280, -100, 100, -6, 6, "act_n_etoile") + bloc(-20, 20, -60, 15, -20, 20, "act_n_etoile"))
    acteur("girouette", non_solide(girouette), rayon=700)
    acteur("anneau_eteint", anneau("act_n_nuage_bleu"), rayon=700)
    acteur("anneau_allume", anneau("act_n_etoile"), rayon=700)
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
