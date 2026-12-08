#!/usr/bin/env python3
"""
La Galerie sans fin : le tableau-labyrinthe de la mairie de Bourg-Champignon (niveau 61, 8 zones).

Chaque zone est un tableau, et chaque zone contient d'autres tableaux qui mènent à d'autres zones
(chacun montre la zone où il mène). Certains reviennent au début. Il faut trouver comment entrer
dans chaque tableau : un tableau au mur (on saute dedans), au sol (attaque au sol), au plafond (on
saute la tête la première), sous l'eau (on nage dedans), ou minuscule au ras du plancher (on y entre
en rampant).

  1. le Vestibule (un petit musée)     -> 2, 3, 4, 1 (mise en abyme), la mairie (sortie)
  2. la Marine (le phare, la mer)      -> 5 (en haut du phare), 1 (rocher de la plage), 6 (sous l'eau)
  3. les Dunes (pyramide, obélisque)   -> 4 (dans la pyramide), 2 (sur l'obélisque), 8 (au sol, caché)
  4. les Cimes (montagne enneigée)     -> 3 (au sommet), 5 (au plafond de la grotte de glace), 1
  5. la Nuit étoilée (îlots dans le vide) -> 6 (tout au bout), 4, 1
  6. l'Atelier (Mario tout petit)      -> 7 (minuscule, au ras du sol : en rampant), 2, 3
  7. le Chef-d'œuvre (la fin)          -> 1
  8. la Crypte (secrète)               -> 3
Tomber dans le vide ramène au Vestibule. Les données des tableaux (pour village_tableaux.lua) sont
écrites dans donnees_labyrinthe.lua.
"""

import math
import os
import random
import shutil

import generer_salle as G
from generer_salle import (Quad, Zone, rect, bloc, prisme, polygone, piece, obj, dalles, rampe, surface_trouee,
                           ecrire_niveau, ecrire_acteur, numero, TEX)
from aventure_route import R, non_solide
import aventure_village as V
from aventure_fete import tronc, poutre

TEXTURES_LABY = ["tenture", "parquet", "dune", "gres", "nuit", "peinture", "toile", "phare"]
for _n in TEXTURES_LABY:
    G.TEXTURES_PERSO["g_" + _n] = ("levels/labyrinthe/g_%s.rgba16" % _n, 64, 64)
    G.TAILLES_TEX["g_" + _n] = (64, 64)
    G.TAILLES_TEX["act_g_" + _n] = (64, 64)
PEINTURES = ["vestibule", "marine", "dunes", "cimes", "nuit", "atelier", "chef", "crypte", "mairie"]
for _t in PEINTURES:
    for _i in range(4):
        G.TEXTURES_PERSO["tableau_l_%s_%d" % (_t, _i)] = ("levels/labyrinthe/tableau_l_%s_%d.rgba16" % (_t, _i), 64, 64)
        G.TAILLES_TEX["tableau_l_%s_%d" % (_t, _i)] = (64, 64)

G.NUMEROS["LEVEL_LABYRINTHE"] = 61

# numéro de zone -> nom de la peinture qui la montre ; 0 : la mairie (sortie)
NOMS = {0: "mairie", 1: "vestibule", 2: "marine", 3: "dunes", 4: "cimes", 5: "nuit", 6: "atelier", 7: "chef",
        8: "crypte"}


def L(nom):
    return "g_" + nom


ETOILES = {}
DONNEES = {"tableaux": [], "pinceaux": [], "mobiles": []}


def acteur(nom, quads, rayon=600):
    dossier = os.path.join(G.DOSSIER_MOD, "actors", nom)
    os.makedirs(dossier, exist_ok=True)
    for t in sorted({q.texture for q in quads if q.texture.startswith("act_")}):
        base = t[len("act_"):]
        src = {"r_": "route", "f_": "fete", "v_": "village", "g_": "labyrinthe"}[base[:2]]
        shutil.copyfile(os.path.join(G.DOSSIER_MOD, "levels", src, base + ".rgba16.png"),
                        os.path.join(dossier, base + ".rgba16.png"))
        G.TEXTURES_ACTEURS[t] = (nom, base + ".rgba16", 64, 64)
    ecrire_acteur(nom, quads, rayon)


def etoile(z, idx, x, y, zz):
    ETOILES[idx] = (x, y, zz)
    z.objets.append(obj("E_MODEL_STAR", int(x), int(y), int(zz), "bhvStar", idx << 24))


def piece_j(z, x, y, zz):
    z.objets.append(obj("E_MODEL_YELLOW_COIN", int(x), int(y), int(zz), "bhvYellowCoin"))


def ligne_pieces(z, a, b, n):
    for i in range(n):
        t = i / max(1, n - 1)
        piece_j(z, *(a[k] + (b[k] - a[k]) * t for k in range(3)))


def cercle_pieces(z, cx, y, cz, r, n, sauf=()):
    for i in range(n):
        if i in sauf:          # (une pièce qui tomberait dans un décor)
            continue
        a = 2 * math.pi * i / n
        piece_j(z, cx + r * math.cos(a), y, cz + r * math.sin(a))


def rouge(z, x, y, zz):
    z.objets.append(obj("E_MODEL_RED_COIN", int(x), int(y), int(zz), "bhvRedCoin"))


def toad(z, x, y, zz, dialogue, angle):
    z.objets.append(obj("E_MODEL_TOAD", int(x), int(y), int(zz), "bhvToadMessage", dialogue << 24, angle))


def pinceau(z, x, y, zz):
    """Un des 5 pinceaux (posé par le Lua, qui sait s'il a déjà été ramassé)."""
    DONNEES["pinceaux"].append((z.index, int(x), int(y), int(zz)))


# ---------------------------------------------------------------------------
# Les tableaux
# ---------------------------------------------------------------------------
def tableau_mur(z, cote, plan, centre, base, dest, largeur=500, hauteur=600, mode="mur", cadre=None):
    """Un tableau au mur (côté N/S/O/E comme generer_salle.tableau) qui mène à la zone `dest`."""
    z.quads += G.tableau(cote, plan, centre, base, largeur, hauteur, "tableau_l_" + NOMS[dest], cadre=cadre or R("or"))
    axe, n = G.COTES[cote]
    sens = n[0] + n[2]
    DONNEES["tableaux"].append({"zone": z.index, "mode": mode, "axe": axe, "plan": plan, "sens": sens,
                                "u0": centre - largeur // 2, "u1": centre + largeur // 2,
                                "v0": base, "v1": base + hauteur, "dest": dest})


def tableau_horizontal(z, x0, x1, z0, z1, y, dest, plafond=False):
    """Un tableau au sol (on y entre par une attaque au sol) ou au plafond (on y saute la tête la
    première). Le haut de l'image est au nord."""
    tex = "tableau_l_" + NOMS[dest]
    xm, zm = (x0 + x1) // 2, (z0 + z1) // 2
    ny = -1 if plafond else 1
    yy = y - 2 if plafond else y + 2
    for i, (xa, xb, za, zb) in enumerate(((x0, xm, z0, zm), (xm, x1, z0, zm), (x0, xm, zm, z1), (xm, x1, zm, z1))):
        coins = [(xa, yy, za), (xb, yy, za), (xb, yy, zb), (xa, yy, zb)]
        uv = [(0, 0), (2048, 0), (2048, 2048), (0, 2048)]
        z.quads.append(Quad(coins, (0, ny, 0), "%s_%d" % (tex, i), uv=uv, solide=False))
    e = 40
    for (a0, a1, b0, b1) in ((x0 - e, x1 + e, z0 - e, z0), (x0 - e, x1 + e, z1, z1 + e), (x0 - e, x0, z0, z1),
                             (x1, x1 + e, z0, z1)):
        if plafond:
            z.quads += non_solide(bloc(a0, a1, y - 30, y, b0, b1, R("or"), dessous=True))
        else:
            z.quads += bloc(a0, a1, y, y + 20, b0, b1, R("or"))
    DONNEES["tableaux"].append({"zone": z.index, "mode": "plafond" if plafond else "sol", "axe": "y", "plan": y,
                                "sens": ny, "u0": x0, "u1": x1, "v0": z0, "v1": z1, "dest": dest})


def stele(z, x, zz, y, largeur, hauteur, tex, face="N", ep=120):
    """Un panneau de pierre debout (pour y accrocher un tableau) ; face : le côté du tableau."""
    l = largeur // 2 + 80
    if face in ("N", "S"):
        z.quads += bloc(x - l, x + l, y, y + hauteur + 200, zz - ep // 2, zz + ep // 2, tex)
        return zz + (ep // 2 if face == "N" else -ep // 2)
    z.quads += bloc(x - ep // 2, x + ep // 2, y, y + hauteur + 200, zz - l, zz + l, tex)
    return x + (ep // 2 if face == "O" else -ep // 2)


def murs_invisibles(z, x0, x1, z0, z1, y0=-3000, y1=8000):
    for (axe, fixe, a, b, n) in (("z", z0, x0, x1, (0, 0, 1)), ("z", z1, x0, x1, (0, 0, -1)),
                                 ("x", x0, z0, z1, (1, 0, 0)), ("x", x1, z0, z1, (-1, 0, 0))):
        for q in rect(axe, fixe, a, b, y0, y1, n, TEX["sol"]):
            q.visible = False
            z.quads.append(q)


def rampe_pleine(x0, x1, z0, z1, y_a, y_b, axe, base, dessus, cote):
    """Une rampe pleine jusqu'en bas (base) : pas de dessous sous lequel Mario se coincerait."""
    q = G.plan_incline(x0, x1, z0, z1, y_a, y_b, axe, dessus)
    if axe == "z":
        for (x, nx) in ((x0, -1), (x1, 1)):
            q.append(Quad([(x, base, z0), (x, base, z1), (x, y_b, z1), (x, y_a, z0)], (nx, 0, 0), cote))
        q += rect("z", z0, x0, x1, base, y_a, (0, 0, -1), cote) + rect("z", z1, x0, x1, base, y_b, (0, 0, 1), cote)
    else:
        for (zz, nz) in ((z0, -1), (z1, 1)):
            q.append(Quad([(x0, base, zz), (x1, base, zz), (x1, y_b, zz), (x0, y_a, zz)], (0, 0, nz), cote))
        q += rect("x", x0, z0, z1, base, y_a, (-1, 0, 0), cote) + rect("x", x1, z0, z1, base, y_b, (1, 0, 0), cote)
    return q


def sol_invisible(x0, x1, z0, z1, y=-3000):
    """Un sol invisible tout en bas du vide : sans sol, Mario ne pourrait pas sauter dans le vide (le jeu
    l'arrête au bord). Le Lua le ramène au Vestibule dès qu'il tombe sous -1500."""
    return [Quad([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], (0, 1, 0), TEX["sol"], visible=False)]


def nouvelle_zone(index, spawn, **k):
    z = Zone(index, spawn=spawn, noeud_test=0x0A, warps_defaut=False, **k)
    n = numero("LEVEL_LABYRINTHE")
    z.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x1E, WARP_NO_CHECKPOINT)," % n,      # (vrai niveau : le Lua
                "WARP_NODE(0xF1, %s, 0x01, 0x1F, WARP_NO_CHECKPOINT)," % n]      # renvoie à la mairie)
    return z


# ---------------------------------------------------------------------------
# 1. Le Vestibule
# ---------------------------------------------------------------------------
VX, VZ, VH = 1600, 2200, 1600


def zone_vestibule():
    z = nouvelle_zone(1, (0, 0, 1500, 180), musique="SEQ_LEVEL_INSIDE_CASTLE",
                      ambiante=(0x70, 0x60, 0x60), diffuse=(0xFF, 0xF0, 0xE0))
    z.quads += piece(-VX, VX, 0, VH, -VZ, VZ, tex_sol=L("parquet"), tex_mur=L("tenture"), tex_plafond="c_boiserie")
    # les trois grands tableaux du fond : la Marine, les Dunes, les Cimes
    for (x, dest) in ((-1000, 2), (0, 3), (1000, 4)):
        tableau_mur(z, "N", -VZ, x, 250, dest, 520, 650)
    # derrière l'arrivée : la sortie (la mairie de Bourg-Champignon)
    tableau_mur(z, "S", VZ, 0, 250, 0, 520, 650, cadre="c_boiserie")
    # à l'ouest : le Vestibule lui-même (on revient au début...)
    tableau_mur(z, "O", -VX, 0, 300, 1, 360, 440)
    # à l'est : la grande toile vierge (les 5 pinceaux la peindront)
    z.quads += G.tableau("E", VX, 0, 250, 800, 900, L("toile"), cadre=R("or"))
    DONNEES["toile"] = {"x": VX - 30, "z": 0, "y": 250, "largeur": 800, "hauteur": 900}
    ETOILES[1] = (VX - 500, 250, 0)
    # cordons, banquette, colonnes, lustres
    z.quads += bloc(-500, 500, 0, 220, -200, 200, R("toile"), tex_cote=R("bois"))
    for x in (-1100, 1100):
        for zz in (-1300, 1300):
            z.quads += prisme(x, zz, 110, 0, VH, TEX["encadrement"], n=8)
    for x in range(-1300, 1301, 520):
        z.quads += prisme(x, -1600, 25, 0, 260, R("or"), n=8)
        z.quads += prisme(x, -1600, 45, 260, 300, R("or"), n=8, dessous=True)
    for zz in (-900, 900):
        z.quads += non_solide(prisme(0, zz, 260, VH - 260, VH - 200, R("or"), n=8, dessous=True))
        z.quads += non_solide(bloc(-10, 10, VH - 200, VH, zz - 10, zz + 10, R("or")))
    toad(z, 700, 0, 1300, 100, 225)
    cercle_pieces(z, 0, 60, 900, 300, 6)
    return z


# ---------------------------------------------------------------------------
# 2. La Marine : une île, son phare, la mer
# ---------------------------------------------------------------------------
PHARE = (0, -600, 450, 3100)       # x, z, rayon, hauteur


def zone_marine():
    z = nouvelle_zone(2, (0, 100, 1700, 180), musique="SEQ_LEVEL_WATER", fond="BACKGROUND_OCEAN_SKY",
                      terrain="TERRAIN_SAND", ambiante=(0x70, 0x78, 0x88), diffuse=(0xFF, 0xFF, 0xF0))
    E = 9000
    z.quads += dalles(-E, E, -E, E, -1200, TEX["sable"], pas=3000)
    z.eaux.append((-E, -E, E, E, 0))
    # la surface de la mer (semi-transparente, vue d'en haut et d'en dessous)
    for x0 in range(-E, E, 3000):
        for z0 in range(-E, E, 3000):
            for ny in (1, -1):
                z.quads.append(Quad([(x0, 0, z0), (x0 + 3000, 0, z0), (x0 + 3000, 0, z0 + 3000), (x0, 0, z0 + 3000)],
                                    (0, ny, 0), TEX["eau"], solide=False, transparent=True))
    murs_invisibles(z, -E, E, -E, E, -1300, 6000)
    # l'île
    z.quads += prisme(0, 0, 2400, -1200, 100, TEX["sable"], cote=TEX["dallage"], n=20)
    # le phare et son escalier en colimaçon (50 marches de 60)
    px, pz, pr, ph = PHARE
    z.quads += prisme(px, pz, pr, 100, ph, L("phare"), n=16)
    for k in range(50):
        a = math.radians(-90 + k * 18)
        cx, cz = px + 1150 * math.cos(a), pz + 1150 * math.sin(a)
        y1 = 100 + (k + 1) * 60
        y0 = 100 if y1 < 500 else y1 - 60          # les premières marches sont pleines (on ne passe pas dessous)
        z.quads += bloc(int(cx - 170), int(cx + 170), y0, y1, int(cz - 170), int(cz + 170), TEX["plateforme"],
                        dessous=y0 > 100)
        if k % 2 == 0:          # une tige vers la tour
            z.quads += poutre((px + (pr - 10) * math.cos(a), y1 - 30, pz + (pr - 10) * math.sin(a)),
                              (cx, y1 - 30, cz), 30, R("bois"))
    # la galerie en haut, la lanterne, le toit
    z.quads += prisme(px, pz, 950, ph, ph + 60, TEX["plateforme"], n=16, dessous=True)
    z.quads += prisme(px, pz, 300, ph + 60, ph + 560, R("or"), n=12)
    z.quads += prisme(px, pz, 380, ph + 560, ph + 600, L("phare"), n=12, dessous=True)   # le bord du toit
    z.quads += tronc(px, pz, 380, 40, ph + 600, ph + 860, L("phare"), n=12)
    # le bouton de la lanterne (attaque au sol : le phare s'allume)
    z.quads += prisme(px + 600, pz, 110, ph + 60, ph + 110, TEX["lave"], n=12)
    DONNEES["phare"] = {"bouton": (px + 600, ph + 110, pz), "ilot": (5200, 350, -4200)}
    ETOILES[3] = (5200, 350, -4200)
    # en haut : le tableau de la Nuit étoilée
    f = stele(z, px, pz - 760, ph + 60, 420, 520, L("gres"), "N")
    tableau_mur(z, "N", f, px, ph + 160, 5, 420, 520)
    # l'îlot du large (l'étoile du phare y apparaît)
    z.quads += prisme(5200, -4200, 500, -1200, 150, TEX["dallage"], n=12)
    # un rocher sur la plage : un tableau qui ramène au Vestibule
    z.quads += bloc(1300, 1900, 100, 1000, 900, 1100, TEX["roche_jeu"])
    tableau_mur(z, "N", 1100, 1600, 250, 1, 380, 460)
    # un mur englouti : le tableau de l'Atelier, sous l'eau
    z.quads += bloc(-4600, -3400, -1200, -300, 2400, 2550, TEX["dallage"])
    tableau_mur(z, "N", 2550, -4000, -1050, 6, 500, 600)
    ligne_pieces(z, (-3000, -200, 2000), (-3000, -900, 2800), 5)
    # l'îlot du pinceau, à l'ouest
    z.quads += prisme(-5500, -2500, 400, -1200, 300, TEX["dallage"], n=10)
    z.quads += prisme(-5500, -2500, 160, 300, 500, TEX["dallage"], n=10)
    pinceau(z, -5500, 620, -2500)
    # des pièces autour de l'île et le long de l'escalier
    cercle_pieces(z, 0, 160, 0, 1900, 12, sauf=(1, 9))     # (1 : dans le rocher, 9 : dans une marche)
    for k in range(4, 50, 7):
        a = math.radians(-90 + k * 18)
        piece_j(z, px + 1150 * math.cos(a), 100 + (k + 1) * 60 + 80, pz + 1150 * math.sin(a))
    for (x, zz) in ((2500, -2500), (-2500, 3000), (3500, 3500)):
        z.objets.append(obj("E_MODEL_CLAM_SHELL", x, -1200, zz, "bhvClamShell"))
    toad(z, -700, 100, 1500, 101, 135)
    return z


# ---------------------------------------------------------------------------
# 3. Les Dunes : la pyramide (on entre dedans), l'obélisque, le cercle de pierres
# ---------------------------------------------------------------------------
PYR = (0, -2000)
CHAMBRE = (-900, 900, -2900, -1200, 800)


def zone_dunes():
    z = nouvelle_zone(3, (0, 0, 5200, 180), musique="SEQ_LEVEL_HOT", fond="BACKGROUND_DESERT", terrain="TERRAIN_SAND",
                      ambiante=(0x88, 0x70, 0x58), diffuse=(0xFF, 0xF0, 0xD0))
    E = 7000
    z.quads += dalles(-E - 3000, E + 3000, -E - 3000, E + 3000, 0, L("dune"), pas=2000)
    murs_invisibles(z, -E, E, -E, E, -100, 6000)
    # des dunes au loin (décor)
    rnd = random.Random(63)
    # (sur un carré au-delà des murs invisibles : avant, celles des diagonales étaient à portée de
    # Mario, qui les traversait ; là, on ne peut plus les atteindre)
    for _ in range(14):
        a = rnd.uniform(0, 2 * math.pi)
        c, s_ = math.cos(a), math.sin(a)
        k = 8200 / max(abs(c), abs(s_))
        x, zz = k * c, k * s_
        z.quads += non_solide(V.pyramide(int(x - 900), int(x + 900), int(zz - 700), int(zz + 700), 0,
                                         rnd.randint(300, 900), L("dune"), dessous=False))
    # la pyramide à gradins (un socle de 400 puis 6 gradins de 250), avec une chambre dedans. Le socle
    # est haut pour que le plafond du couloir d'entrée (240) soit épais : avec 10 d'épaisseur, le jeu
    # prenait le gradin du dessus pour le sol et Mario passait au travers en sautant.
    cx, cz = PYR
    x0c, x1c, z0c, z1c, hc = CHAMBRE
    for k in range(7):
        y0, y1, h = (0, 400, 2400) if k == 0 else (150 + k * 250, 400 + k * 250, 2400 - k * 330)
        trous = [(x0c, x1c, z0c, z1c)] if y1 < hc else []
        z.quads += surface_trouee("y", y1, cx - h, cx + h, cz - h, cz + h, (0, 1, 0), L("gres"), trous)
        z.quads += rect("x", cx - h, cz - h, cz + h, y0, y1, (-1, 0, 0), L("gres"))
        z.quads += rect("x", cx + h, cz - h, cz + h, y0, y1, (1, 0, 0), L("gres"))
        z.quads += rect("z", cz - h, cx - h, cx + h, y0, y1, (0, 0, -1), L("gres"))
        if k == 0:
            z.quads += surface_trouee("z", cz + h, cx - h, cx + h, y0, y1, (0, 0, 1), L("gres"), [(-200, 200, 0, 240)])
        else:
            z.quads += rect("z", cz + h, cx - h, cx + h, y0, y1, (0, 0, 1), L("gres"))
    # le couloir et la chambre
    z.quads += piece(x0c, x1c, 0, hc, z0c, z1c, ouvertures=[("S", 0, 0, 400, 240, 0)], sol=False,
                     tex_mur=L("gres"), tex_plafond=L("gres"))
    zs = cz + 2400
    z.quads += rect("x", -200, z1c, zs, 0, 240, (1, 0, 0), L("gres"))
    z.quads += rect("x", 200, z1c, zs, 0, 240, (-1, 0, 0), L("gres"))
    z.quads += rect("y", 240, -200, 200, z1c, zs, (0, -1, 0), L("gres"))
    tableau_mur(z, "N", z0c, 0, 150, 4, 460, 560)                  # -> les Cimes
    for x in (-700, 700):
        z.quads += bloc(x - 60, x + 60, 0, 120, z0c + 40, z0c + 160, L("gres"))
        z.objets.append(obj("E_MODEL_RED_FLAME", x, 120, z0c + 100, "bhvFlame"))
    piece_j(z, 0, 60, -1700)
    # le sommet de la pyramide : un pinceau
    pinceau(z, cx, 1900 + 120, cz)
    # l'obélisque (on monte par le mât) et le tableau de la Marine en haut
    ox, oz = 4200, -1200
    z.quads += bloc(ox - 160, ox + 160, 0, 2500, oz - 160, oz + 160, L("gres"))
    z.quads += bloc(ox - 380, ox + 380, 2500, 2560, oz - 380, oz + 380, L("gres"), dessous=True)
    # le mât est hors du débord de la dalle (±380) : dessous, Mario se cognait au plafond
    z.quads += non_solide(bloc(ox - 25, ox + 25, 0, 2560, oz + 425, oz + 475, R("bois")))
    z.objets.append(obj("MODEL_NONE", ox, 0, oz + 450, "bhvPoleGrabbing", (2560 // 10) << 16))
    f = stele(z, ox, oz - 280, 2560, 360, 440, L("gres"), "N")
    tableau_mur(z, "N", f, ox, 2620, 2, 360, 440)                  # -> la Marine
    # derrière la pyramide, un cercle de pierres... et un tableau couché dans le sable
    sx, sz = 0, -5600
    for (x, zz) in polygone(sx, sz, 900, 8):
        z.quads += bloc(x - 110, x + 110, 0, 700, zz - 110, zz + 110, L("gres"))
    tableau_horizontal(z, sx - 300, sx + 300, sz - 300, sz + 300, 0, 8)
    # des Goombas (les Pokey s'affichaient en erreur : leurs modèles ne sont chargés que dans le
    # désert d'origine), des pièces
    for (x, zz) in ((-3000, 1500), (3000, 2500), (-4200, -3500), (-2600, 2100), (3500, 3100)):
        z.objets.append(obj("E_MODEL_GOOMBA", x, 0, zz, "bhvGoomba"))
    ligne_pieces(z, (0, 60, 4600), (0, 60, 1000), 7)
    cercle_pieces(z, ox, 60, oz, 600, 8)
    cercle_pieces(z, sx, 60, sz, 600, 8)
    toad(z, 900, 0, 4600, 102, 200)
    return z


# ---------------------------------------------------------------------------
# 4. Les Cimes : la montagne (on monte par des rampes), la grotte de glace, le lac gelé
# ---------------------------------------------------------------------------
MONT = (0, -1500)
GROTTE = (-5200, -3000, 0, 2200, 480)


def zone_cimes():
    z = nouvelle_zone(4, (0, 0, 4800, 180), musique="SEQ_LEVEL_SNOW", fond="BACKGROUND_SNOW_MOUNTAINS",
                      effets="ENVFX_SNOW_NORMAL", terrain="TERRAIN_SNOW", ambiante=(0x78, 0x80, 0x90),
                      diffuse=(0xF0, 0xF8, 0xFF))
    E = 6500
    N, G_, C, RG = TEX["neige"], TEX["glace"], TEX["cristal"], TEX["roche_givre"]
    z.quads += dalles(-E, E, -E, E, 0, N, pas=2000)
    murs_invisibles(z, -E, E, -E, E, -100, 7000)
    for (x0, x1, z0, z1) in ((-E, E, -E - 400, -E), (-E, E, E, E + 400), (-E - 400, -E, -E, E), (E, E + 400, -E, E)):
        z.quads += bloc(x0, x1, 0, 1800, z0, z1, RG)
    # la montagne : quatre étages, reliés par des rampes
    mx, mz = MONT
    etages = [(2600, 600), (2000, 1200), (1400, 1800), (800, 2400)]
    y0 = 0
    for (r, y1) in etages:
        z.quads += prisme(mx, mz, r, y0, y1, N, cote=RG, n=16)
        y0 = y1
    c = math.cos(math.pi / 16)
    f0, f1, f2, f3 = (int(r * c) for (r, _) in etages)
    # Chaque rampe longe la face plate d'un étage et monte jusqu'à un palier, à la hauteur de l'étage
    # du dessus et collé contre sa face : on arrive sur le palier puis on passe sur l'étage (avant, la
    # rampe s'arrêtait en l'air au bout, contre le mur). Les faces cachées (palier contre la rampe,
    # palier contre l'étage) sont retirées.
    #   (rampe, palier (x0, x1, z0, z1, bas, haut), faces du palier à retirer, face de la rampe à retirer)
    rampes = [
        ((mx + f0, mx + f0 + 400, mz, mz + 1300, 600, 0, "z", 0),
         (mx + f0, mx + f0 + 400, mz - 450, mz, 0, 600), (("z", mz), ("x", mx + f0)), ("z", mz)),            # est
        ((mx - f1 - 300, mx - f1, mz + 100, mz + 1150, 1200, 600, "z", 600),
         (mx - f1 - 300, mx - f1, mz - 350, mz + 100, 600, 1200), (("z", mz + 100), ("x", mx - f1)), ("z", mz + 100)),  # ouest
        ((mx, mx + 1000, mz - f2 - 280, mz - f2, 1800, 1200, "x", 1200),
         (mx - 260, mx, mz - f2 - 280, mz - f2, 1200, 1800), (("x", mx), ("z", mz - f2)), ("x", mx)),        # nord
        ((mx - 880, mx, mz + f3, mz + f3 + 260, 1800, 2400, "x", 1800),
         (mx, mx + 150, mz + f3, mz + f3 + 260, 1800, 2400), (("x", mx), ("z", mz + f3)), ("x", mx)),        # sud (face du sommet : x de -156 à 156)
    ]

    def sur_plan(q, plan):
        axe, v = plan
        k = 0 if axe == "x" else 2
        return all(c[k] == v for c in q.coins)

    for (r, (px0, px1, pz0, pz1, pb, ph), faces_palier, face_rampe) in rampes:
        # (flancs en neige : en roche, comme la montagne, la rampe pleine avait l'air d'une feuille collée au rocher)
        z.quads += [q for q in rampe_pleine(*r, N, N) if not sur_plan(q, face_rampe)]
        z.quads += [q for q in bloc(px0, px1, pb, ph, pz0, pz1, N, tex_cote=N)
                    if not any(sur_plan(q, f) for f in faces_palier)]
    # le sommet : un drapeau, le tableau des Dunes
    z.quads += non_solide(bloc(mx + 400, mx + 420, 2400, 3000, mz - 10, mz + 10, R("bois")))
    z.quads += G._deux_faces([(mx + 420, 2780, mz), (mx + 700, 2800, mz), (mx + 700, 2980, mz), (mx + 420, 3000, mz)],
                             R("toile"), (0, 0, 1))
    f = stele(z, mx, mz - 350, 2400, 400, 500, RG, "N")
    tableau_mur(z, "N", f, mx, 2470, 3, 400, 500)                  # -> les Dunes
    # la grotte de glace : un tableau au plafond (la Nuit étoilée)
    x0, x1, z0, z1, h = GROTTE
    z.quads += piece(x0, x1, 0, h, z0, z1, ouvertures=[("E", (z0 + z1) // 2, 0, 500, 360, 0)],
                     tex_sol=G_, tex_mur=C, tex_plafond=C, surface_sol="SURFACE_ICE")
    z.quads += bloc(x0 - 300, x1 + 300, h, h + 500, z0 - 300, z1 + 300, N, tex_cote=RG)
    z.quads += rect("x", x0 - 300, z0 - 300, z1 + 300, 0, h, (-1, 0, 0), RG)
    z.quads += rect("z", z0 - 300, x0 - 300, x1 + 300, 0, h, (0, 0, -1), RG)
    z.quads += rect("z", z1 + 300, x0 - 300, x1 + 300, 0, h, (0, 0, 1), RG)
    zm = (z0 + z1) // 2
    z.quads += surface_trouee("x", x1 + 300, z0 - 300, z1 + 300, 0, h, (1, 0, 0), RG, [(zm - 250, zm + 250, 0, 360)])
    for (a, b, n) in ((zm - 250, zm - 250, (0, 0, 1)), (zm + 250, zm + 250, (0, 0, -1))):
        z.quads += rect("z", a, x1, x1 + 300, 0, 360, n, C)
    z.quads += rect("y", 360, x1, x1 + 300, zm - 250, zm + 250, (0, -1, 0), C)
    gx = (x0 + x1) // 2
    z.quads += bloc(gx - 260, gx + 260, 0, 100, zm - 260, zm + 260, C)
    tableau_horizontal(z, gx - 230, gx + 230, zm - 230, zm + 230, h, 5, plafond=True)
    ligne_pieces(z, (x1 - 200, 60, zm + 450), (x0 + 300, 60, zm + 450), 5)    # (à côté du bloc de cristal)
    # un rocher près de l'arrivée : un tableau qui ramène au Vestibule
    z.quads += bloc(2300, 3100, 0, 1100, 2700, 3500, RG)
    tableau_mur(z, "E", 2300, 3100, 250, 1, 400, 480)
    # l'étoile cachée des Cimes : tout en haut du rocher (1100), qu'on n'atteint qu'en rebondissant
    # de mur en mur entre sa face est et une colonne de glace, un peu plus haute, à côté
    z.quads += bloc(3450, 3650, 0, 1300, 2850, 3350, C, tex_cote=G_)
    etoile(z, 5, 2750, 1300, 3100)
    # le lac gelé et son îlot : un pinceau
    lx, lz = 3800, -4000
    z.quads += prisme(lx, lz, 1700, 0, 40, G_, n=20, surface="SURFACE_ICE")
    z.quads += prisme(lx, lz, 260, 2, 200, N, cote=RG, n=10)
    pinceau(z, lx, 320, lz)
    for (x, zz) in ((-2500, 3000), (2500, 500), (-3000, -3500)):
        z.objets.append(obj("E_MODEL_SPINDRIFT", x, 0, zz, "bhvSpindrift"))
    cercle_pieces(z, mx, 660, mz, 2300, 10)
    cercle_pieces(z, mx, 1260, mz, 1700, 8)
    cercle_pieces(z, lx, 60, lz, 1000, 8)
    toad(z, -600, 0, 4300, 103, 160)
    return z


# ---------------------------------------------------------------------------
# 5. La Nuit étoilée : des îlots dans le vide
# ---------------------------------------------------------------------------
def ilot(z, x, y, zz, r=350):
    z.quads += prisme(x, zz, r, y - 120, y, L("nuit"), n=10, dessous=True)


def zone_nuit():
    z = nouvelle_zone(5, (0, 0, 0, 180), musique="SEQ_LEVEL_SPOOKY", fond="BACKGROUND_HAUNTED",
                      ambiante=(0x50, 0x58, 0x80), diffuse=(0xC0, 0xC8, 0xFF))
    z.quads += sol_invisible(-12000, 12000, -14000, 8000)
    ilot(z, 0, 0, 0, 700)
    # vers l'ouest : tout près, les Cimes
    ilot(z, -1300, 100, -400, 350)
    ilot(z, -2200, 200, -900, 500)
    f = stele(z, -2200, -1250, 200, 380, 460, L("nuit"), "N")
    tableau_mur(z, "N", f, -2200, 280, 4, 380, 460)                # -> les Cimes
    # vers l'est : un peu plus loin, le Vestibule
    # (avant : trois îlots avec 450 de vide entre eux, en montant : trop loin. Maintenant quatre îlots,
    # environ 150 à 200 de vide entre chacun)
    EST = ((1150, 100, -250), (1900, 200, -450), (2650, 300, -550), (3400, 450, -500))
    for (x, y, zz) in EST:
        ilot(z, x, y, zz, 300)
    ilot(z, 4300, 600, -500, 500)
    f = stele(z, 4300, -850, 600, 380, 460, L("nuit"), "N")
    tableau_mur(z, "N", f, 4300, 680, 1, 380, 460)                 # -> le Vestibule
    # vers le nord : la grande traversée, avec des îlots qui bougent (Lua), jusqu'à l'Atelier
    # Chaque saut : au plus 300 de vide et 200 de montée (les îlots mobiles : quand ils passent au
    # plus près). Les îlots mobiles font 320 de rayon.
    for p in ((0, 150, -1250), (0, 300, -2000), (0, 450, -2750)):
        ilot(z, *p, r=300)
    DONNEES["mobiles"] += [
        {"zone": 5, "acteur": "ilot_nuit", "centre": (0, 550, -3600), "axe": "x", "amplitude": 700, "periode": 240},
        {"zone": 5, "acteur": "ilot_nuit", "centre": (0, 750, -4500), "axe": "x", "amplitude": 700, "periode": 200, "phase": 0.5},
        {"zone": 5, "acteur": "ilot_nuit", "centre": (0, 950, -5400), "axe": "y", "amplitude": 450, "periode": 180},
    ]
    ilot(z, 0, 1300, -6250, 350)
    ilot(z, -600, 1500, -7000, 350)
    ilot(z, 0, 1700, -7900, 650)
    f = stele(z, 0, -8300, 1700, 420, 520, L("nuit"), "N")
    tableau_mur(z, "N", f, 0, 1780, 6, 420, 520)                   # -> l'Atelier
    # la lune (à côté du chemin, depuis l'îlot de 1300) : un pinceau dessus, deux petits îlots pour y aller
    z.quads += prisme(2600, -5500, 700, 1400, 1600, R("or"), n=16, dessous=True)
    z.quads += prisme(2600, -5500, 500, 1200, 1400, R("or"), n=16, dessous=True)
    ilot(z, 900, 1400, -6150, 250)
    ilot(z, 1550, 1500, -5900, 200)
    pinceau(z, 2600, 1720, -5500)
    # des étoiles (décor, loin)
    rnd = random.Random(64)
    for _ in range(60):
        x, y, zz = rnd.uniform(-9000, 9000), rnd.uniform(-2000, 6000), rnd.uniform(-14000, 6000)
        if abs(x) < 5000 and -10000 < zz < 2000 and -500 < y < 3000:
            continue
        s = rnd.randint(30, 70)
        z.quads += non_solide(bloc(int(x - s), int(x + s), int(y - s), int(y + s), int(zz - s), int(zz + s), R("or"),
                                   dessous=True))
    cercle_pieces(z, 0, 60, 0, 450, 6)
    for (x, y, zz) in EST[::2]:
        piece_j(z, x, y + 60, zz)
    ligne_pieces(z, (0, 1360, -6250), (0, 1760, -7700), 4)
    z.objets.append(obj("E_MODEL_BOO", 2000, 600, -2500, "bhvBoo"))
    z.objets.append(obj("E_MODEL_BOO", -1500, 1200, -6000, "bhvBoo"))
    return z


# ---------------------------------------------------------------------------
# 6. L'Atelier : un atelier de peintre géant (Mario tout petit)
# ---------------------------------------------------------------------------
AX, AZ, AH = 3200, 3200, 3200


def pot(z, x, zz, y, r, h, couleur):
    z.quads += prisme(x, zz, r, y, y + h, couleur, cote=TEX["encadrement"], n=12)


def zone_atelier():
    z = nouvelle_zone(6, (0, 0, 2400, 180), musique="SEQ_LEVEL_INSIDE_CASTLE",
                      ambiante=(0x78, 0x70, 0x68), diffuse=(0xFF, 0xF8, 0xE8))
    P, B = L("parquet"), R("bois")
    z.quads += piece(-AX, AX, 0, AH, -AZ, AZ, tex_sol=P, tex_mur=L("peinture"), tex_plafond="c_boiserie")
    # la grande table (nord-ouest), la chaise, une pile de livres pour y monter
    z.quads += bloc(-2900, -700, 800, 900, -2900, -1300, B, dessous=True)
    for (x, zz) in ((-2800, -2800), (-800, -2800), (-2800, -1400), (-800, -1400)):
        z.quads += bloc(x - 70, x + 70, 0, 800, zz - 70, zz + 70, B)
    z.quads += bloc(-1700, -1100, 450, 520, -1150, -600, B, dessous=True)                       # l'assise
    z.quads += bloc(-1700, -1100, 520, 1300, -1150, -1080, B)                                   # le dossier
    for (x, zz) in ((-1650, -1100), (-1150, -1100), (-1650, -650), (-1150, -650)):
        z.quads += bloc(x - 40, x + 40, 0, 450, zz - 40, zz + 40, B)
    for (k, (x0, x1, z0, z1, h)) in enumerate(((-2300, -1900, -600, -300, 160), (-2350, -1850, -1000, -620, 300))):
        z.quads += bloc(x0, x1, 0, h, z0, z1, (TEX["tapis"], L("toile"))[k], tex_cote=(R("toile"), TEX["tapis"])[k])
    # sur la table : des pots de peinture géants, un pinceau géant couché
    pot(z, -2400, -2400, 900, 260, 420, "c_lave")
    pot(z, -1800, -2500, 900, 220, 300, "c_haie")
    pot(z, -1300, -2200, 900, 240, 520, "c_vitrail")
    z.quads += poutre((-2700, 940, -1600), (-1000, 940, -1500), 80, R("bois"), solide=True, bouts=True)
    # la bibliothèque (nord-est) : des étagères tous les 350
    z.quads += bloc(500, 2900, 0, 2100, -AZ, -AZ + 200, B)
    for k, y in enumerate(range(300, 2101, 300)):
        z.quads += bloc(500, 2900, y - 40, y, -AZ + 200, -AZ + 600 - (k % 2) * 150, B, dessous=True)
    z.quads += bloc(500, 2900, 2100, 2160, -AZ, -AZ + 600, B, dessous=True)
    # le tableau des Dunes, au-dessus de la bibliothèque
    tableau_mur(z, "N", -AZ, 1700, 2350, 3, 500, 600)
    # le chevalet (est) avec sa toile : le tableau de la Marine ; on monte par des tubes de peinture
    z.quads += bloc(2650, 2750, 0, 2200, -900, 900, B)
    z.quads += bloc(2350, 2650, 520, 580, -900, 900, B, dessous=True)
    tableau_mur(z, "E", 2650, 0, 640, 2, 700, 800)
    for (x0, x1, z0, z1, h, t) in ((1500, 1800, 900, 1500, 250, "c_lave"), (1900, 2250, 1100, 1500, 450, "c_haie")):
        z.quads += bloc(x0, x1, 0, h, z0, z1, t, tex_cote=TEX["encadrement"])
    # un crayon géant couché au pied du mur ouest : un vrai volume (on monte dessus), sa pointe taillée
    z.quads += bloc(-AX + 100, -1800, 0, 220, 1090, 1310, "c_haie", tex_cote=R("bois"))
    pointe = (-1450, 30, 1200)          # (pointe presque au sol : pas de dessous où Mario se glisserait)
    bout = [(-1800, 0, 1090), (-1800, 220, 1090), (-1800, 220, 1310), (-1800, 0, 1310)]
    for i in range(4):
        a, b = bout[i], bout[(i + 1) % 4]
        m = [(a[k] + b[k] + pointe[k]) / 3 - (-1750, 110, 1200)[k] for k in range(3)]
        f = G._quad_uv([b, a, pointe, pointe], R("bois"), vers=tuple(m))
        f.solide = a[1] > 0 or b[1] > 0          # la face du dessous (au ras du sol) : décor seulement
        z.quads.append(f)
    # au ras du plancher (sud), un tout petit tableau : on y entre en rampant
    tableau_mur(z, "S", AZ, 2200, 30, 7, 150, 120, mode="ramper")
    z.quads += non_solide(bloc(2050, 2350, 0, 6, AZ - 300, AZ, TEX["tapis"]))
    # les 8 pièces rouges
    for p in ((-1400, 960, -1760), (-1400, 580, -900), (-2100, 360, -800), (2000, 640, 0), (700, 760, -AZ + 400),
              (2700, 2220, -AZ + 300), (-2400, 1380, -2400), (-1100, 100, -2100)):
        rouge(z, *p)
    z.objets.append(obj("MODEL_NONE", 0, 300, 0, "bhvHiddenRedCoinStar", 4 << 24))
    ETOILES[4] = (0, 300, 0)
    # en haut de la bibliothèque : un pinceau. On y monte par le manche d'un pinceau géant planté
    # debout dans le coin (un mât : on grimpe, puis on saute sur le dessus de la bibliothèque)
    MX_, MZ_ = 3050, -AZ + 450
    z.quads += non_solide(bloc(MX_ - 35, MX_ + 35, 0, 2250, MZ_ - 35, MZ_ + 35, R("bois")))
    z.quads += non_solide(bloc(MX_ - 50, MX_ + 50, 2250, 2330, MZ_ - 50, MZ_ + 50, R("or"), dessous=True))
    z.quads += non_solide(prisme(MX_, MZ_, 70, 2330, 2600, "c_vitrail", n=8, dessous=True))
    z.objets.append(obj("MODEL_NONE", MX_, 0, MZ_, "bhvPoleGrabbing", (2250 // 10) << 16))
    pinceau(z, 1700, 2280, -AZ + 300)
    cercle_pieces(z, 0, 60, 0, 900, 10)
    ligne_pieces(z, (-2600, 960, -1800), (-1000, 960, -1800), 5)
    toad(z, -600, 0, 2200, 104, 135)
    return z


# ---------------------------------------------------------------------------
# 7. Le Chef-d'œuvre : la grande galerie dorée, des cadres flottants au-dessus du vide
# ---------------------------------------------------------------------------
def zone_chef():
    z = nouvelle_zone(7, (0, 0, 600, 180), musique="SEQ_LEVEL_KOOPA_ROAD",
                      ambiante=(0x80, 0x70, 0x50), diffuse=(0xFF, 0xF0, 0xC0))
    X0, X1, Z0, Z1, H = -1000, 1000, -6400, 1000, 2200
    T = L("tenture")
    z.quads += rect("y", H, X0, X1, Z0, Z1, (0, -1, 0), "c_boiserie")
    for (axe, fixe, a, b, n) in (("x", X0, Z0, Z1, (1, 0, 0)), ("x", X1, Z0, Z1, (-1, 0, 0)),
                                 ("z", Z0, X0, X1, (0, 0, 1)), ("z", Z1, X0, X1, (0, 0, -1))):
        z.quads += rect(axe, fixe, a, b, -3000, H, n, T)
    # le départ et l'arrivée ; entre les deux, le vide
    z.quads += sol_invisible(X0, X1, Z0, Z1)
    z.quads += bloc(X0, X1, -3000, 0, 0, Z1, "c_marbre", tex_cote=R("or"))
    z.quads += bloc(X0, X1, -3000, 0, Z0, -5200, "c_marbre", tex_cote=R("or"))
    # des cadres dorés qui bougent (Lua) : il faut sauter de l'un à l'autre
    DONNEES["mobiles"] += [
        {"zone": 7, "acteur": "cadre_dore", "centre": (0, 0, -800), "axe": "x", "amplitude": 550, "periode": 150},
        {"zone": 7, "acteur": "cadre_dore", "centre": (0, 150, -1700), "axe": "x", "amplitude": 550, "periode": 150, "phase": 0.5},
        {"zone": 7, "acteur": "cadre_dore", "centre": (0, 300, -2600), "axe": "y", "amplitude": 300, "periode": 120},
        {"zone": 7, "acteur": "cadre_dore", "centre": (-450, 300, -3500), "axe": "z", "amplitude": 300, "periode": 140},
        {"zone": 7, "acteur": "cadre_dore", "centre": (400, 150, -4400), "axe": "x", "amplitude": 300, "periode": 110, "phase": 0.25},   # (bord à 980 : ne rentre plus dans le mur à 1000)
    ]
    # les tableaux de la galerie (de simples décors : tous les tableaux du labyrinthe)
    for k, nom in enumerate(("marine", "dunes", "cimes", "nuit", "atelier", "crypte")):
        zz = -700 - k * 800
        cote, plan = ("O", X0) if k % 2 == 0 else ("E", X1)
        z.quads += G.tableau(cote, plan, zz, 700, 400, 500, "tableau_l_" + nom, cadre=R("or"))
    # au bout : le piédestal et l'étoile, et le tableau du Vestibule pour repartir
    z.quads += prisme(0, -5800, 300, 0, 200, R("or"), n=12)
    etoile(z, 0, 0, 450, -5800)
    tableau_mur(z, "N", Z0, 0, 250, 1, 500, 600)
    for x in (-700, 700):
        z.quads += prisme(x, -6100, 90, 0, H, TEX["encadrement"], n=8)
    ligne_pieces(z, (0, 260, -800), (0, 260, -4400), 5)
    return z


# ---------------------------------------------------------------------------
# 8. La Crypte (sous les Dunes) : la lave, des piliers, le sarcophage
# ---------------------------------------------------------------------------
def zone_crypte():
    z = nouvelle_zone(8, (0, 0, 500, 180), musique="SEQ_LEVEL_UNDERGROUND",
                      ambiante=(0x60, 0x48, 0x38), diffuse=(0xFF, 0xB0, 0x80))
    X0, X1, Z0, Z1, H = -900, 900, -5200, 900, 1400
    Gr = L("gres")
    for (axe, fixe, a, b, n) in (("x", X0, Z0, Z1, (1, 0, 0)), ("x", X1, Z0, Z1, (-1, 0, 0)),
                                 ("z", Z0, X0, X1, (0, 0, 1)), ("z", Z1, X0, X1, (0, 0, -1))):
        z.quads += rect(axe, fixe, a, b, -400, H, n, Gr)
    z.quads += rect("y", H, X0, X1, Z0, Z1, (0, -1, 0), Gr)
    z.quads += bloc(X0, X1, -400, 0, 0, Z1, Gr)
    z.quads += bloc(X0, X1, -400, 0, Z0, -4100, Gr)
    z.quads += rect("y", -300, X0, X1, -4100, 0, (0, 1, 0), TEX["lave"], "SURFACE_BURNING")
    # le retour : le tableau des Dunes, derrière l'arrivée
    tableau_mur(z, "S", Z1, 0, 250, 3, 460, 560)
    # les piliers dans la lave (en zigzag), des flammes sur certains
    rnd = random.Random(65)
    piliers = []
    for k in range(9):
        x = (-450 if k % 2 == 0 else 450) + rnd.randint(-80, 80)
        zz = -350 - k * 420
        piliers.append((x, zz))
        z.quads += prisme(x, zz, 210, -300, 0, Gr, n=10)
    for k in (2, 5, 7):
        x, zz = piliers[k]
        z.objets.append(obj("E_MODEL_RED_FLAME", x + (150 if x < 0 else -150), 0, zz, "bhvFlame"))
    # le sarcophage et l'étoile
    z.quads += bloc(-260, 260, 0, 300, -4900, -4300, "c_tour", tex_cote=R("or"))
    etoile(z, 2, 0, 550, -4600)
    for x in (-700, 700):
        for zz in (-4400, -5000):
            z.quads += bloc(x - 60, x + 60, 0, 160, zz - 60, zz + 60, Gr)
            z.objets.append(obj("E_MODEL_RED_FLAME", x, 160, zz, "bhvFlame"))
    for (x, zz) in piliers[1::2]:
        piece_j(z, x, 60, zz)
    toad(z, 500, 0, 600, 105, 225)
    return z


# ---------------------------------------------------------------------------
# Les acteurs : pinceau, îlot de la nuit, cadre doré, la toile peinte
# ---------------------------------------------------------------------------
def acteurs_labyrinthe():
    q = non_solide(poutre((0, -60, 0), (0, 120, 0), 26, "act_r_bois"))
    q += non_solide(poutre((0, 120, 0), (0, 150, 0), 34, "act_r_or"))
    q += non_solide(tronc(0, 0, 30, 6, 150, 230, "act_g_peinture", n=8))
    acteur("pinceau", q, rayon=300)
    acteur("ilot_nuit", prisme(0, 0, 320, -120, 0, "act_g_nuit", n=10, dessous=True), rayon=500)
    q = bloc(-280, 280, -60, 0, -220, 220, "act_r_or", dessous=True)
    q += non_solide(bloc(-200, 200, 1, 3, -140, 140, "act_g_toile"))
    acteur("cadre_dore", q, rayon=500)
    # la toile peinte du Vestibule (apparaît quand les 5 pinceaux sont rapportés)
    t = DONNEES["toile"]
    l, h = t["largeur"], t["hauteur"]
    q = []
    for i in range(4):
        col, lig = i % 2, i // 2
        za, zb = -l // 2 + col * l // 2, -l // 2 + (col + 1) * l // 2
        ya, yb = h - (lig + 1) * h // 2, h - lig * h // 2
        # le tableau regarde vers -x : vu de face, la gauche de l'image est vers -z
        coins = [(0, ya, za), (0, ya, zb), (0, yb, zb), (0, yb, za)]
        uv = [(0, 2048), (2048, 2048), (2048, 0), (0, 0)]
        q.append(Quad(coins, (-1, 0, 0), "act_tableau_l_chef_%d" % i, uv=uv, solide=False))
    dossier = os.path.join(G.DOSSIER_MOD, "actors", "toile_peinte")
    os.makedirs(dossier, exist_ok=True)
    for i in range(4):
        shutil.copyfile(os.path.join(G.DOSSIER_MOD, "levels", "labyrinthe", "tableau_l_chef_%d.rgba16.png" % i),
                        os.path.join(dossier, "tableau_l_chef_%d.rgba16.png" % i))
        G.TEXTURES_ACTEURS["act_tableau_l_chef_%d" % i] = ("toile_peinte", "tableau_l_chef_%d.rgba16" % i, 64, 64)
        G.TAILLES_TEX["act_tableau_l_chef_%d" % i] = (64, 64)
    ecrire_acteur("toile_peinte", q, rayon=900)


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
    lignes = ["-- Généré par outils/aventure_labyrinthe.py : ne pas modifier à la main.",
              "-- La Galerie sans fin : tableaux, pinceaux, plateformes mobiles (pour village_tableaux.lua).",
              "LABYRINTHE_DONNEES = {"]
    for k in sorted(DONNEES):
        if isinstance(DONNEES[k], list):
            lignes.append("    %s = {" % k)
            for x in DONNEES[k]:
                lignes.append("        %s," % lua(x))
            lignes.append("    },")
        else:
            lignes.append("    %s = %s," % (k, lua(DONNEES[k])))
    lignes.append("    etoiles = {")
    for idx in sorted(ETOILES):
        lignes.append("        [%d] = %s," % (idx, lua(ETOILES[idx])))
    lignes.append("    },")
    lignes.append("}")
    G._ecrire(os.path.join(G.DOSSIER_MOD, "donnees_labyrinthe.lua"), "\n".join(lignes) + "\n")


def labyrinthe():
    ETOILES.clear()
    DONNEES.clear()
    DONNEES.update({"tableaux": [], "pinceaux": [], "mobiles": []})
    zones = [zone_vestibule(), zone_marine(), zone_dunes(), zone_cimes(), zone_nuit(), zone_atelier(), zone_chef(),
             zone_crypte()]
    ecrire_niveau("labyrinthe", "LEVEL_LABYRINTHE", zones)
    acteurs_labyrinthe()
    ecrire_donnees()
    print("La Galerie sans fin : %d zones, %d tableaux, %d pinceaux, %d pièces jaunes, %d rouges" %
          (len(zones), len(DONNEES["tableaux"]), len(DONNEES["pinceaux"]),
           sum(sum(1 for o in z.objets if "YELLOW_COIN" in o) for z in zones),
           sum(sum(1 for o in z.objets if "RED_COIN" in o) for z in zones)))


if __name__ == "__main__":
    labyrinthe()
