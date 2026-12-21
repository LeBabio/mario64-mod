#!/usr/bin/env python3
"""
La Vallée du Miroir : la route qui part de la porte du nord de Bourg-Champignon (niveau 66, une zone).

Plan : docs/vallee_miroir_conception.md. Du sud au nord, d'un seul tenant : la porte du bourg -> le bois
-> le lac Miroir (l'île, son clocher, et son reflet : un vrai clocher à l'envers, sous l'eau) -> la
montée -> l'observatoire -> la porte du royaume (fermée, pour la suite). Sur les crêtes : les piliers
de l'ouest (le belvédère) et les aiguilles de l'est.
Les positions utiles au Lua (voyage_vallee.lua) sont écrites dans donnees_vallee.lua.
Repère : le nord est vers les z négatifs.
"""

import math
import os

import generer_salle as G
from generer_salle import Zone, Quad, rect, bloc, prisme, obj, relief, surface_trouee, ecrire_niveau, numero, TEX
import aventure_village as AV
from aventure_village import V
from aventure_route import R, non_solide, decouper

G.NUMEROS["LEVEL_VALLEE"] = 66

ETOILES = {}
DONNEES = {}

XB = 8000                                  # bord de la carte
XV = 5600                                  # demi-largeur de la vallée (au-delà : les crêtes)
Z_NORD, Z_SUD = -14600, 12600              # le mur du royaume, le rempart du bourg
ARRIVEE = (0, 600, 11400, 180)
R_LAC, FOND, EAU_Y = 4200, -3400, -60
ILE = 800                                  # rayon de l'île (un disque : le reflet pend dessous)
T, TI = 350, 290                           # demi-côté du clocher (dehors, dedans)
H_TOUR = 2200
ARBRE = (-3700, 7600)
Y_COURONNE = 1300                          # hauteur de la couronne au-dessus du sol
OBS = (0, -12200)
R_OBS, H_OBS = 900, 800


def _lisse(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def hauteur(x, z):
    # le profil de la route : la porte du bourg est haute, le lac est en bas, l'observatoire en haut
    h = 600 * _lisse((z - 5600) / 3800) + 1000 * _lisse((-5600 - z) / 3800)
    r = math.hypot(x, z)
    if r < R_LAC:
        return FOND * _lisse((R_LAC - r) / 1900)
    d = abs(x) - XV
    if d > 0:
        h += 3600 * _lisse(d / (XB - XV)) + 150 * math.sin(z / 700.0) * _lisse(d / 900)
    elif abs(x) > 1500 and abs(z) > 5200:   # de légères bosses hors de la route
        h += 90 * math.sin(x / 640.0) * math.sin(z / 590.0) * _lisse((abs(x) - 1500) / 900) * _lisse((abs(z) - 5200) / 800)
    return h


def sol(x, z):
    return int(round(hauteur(x, z)))


def etoile(z, idx, x, y, zz):
    ETOILES[idx] = (x, y, zz)
    z.objets.append(obj("E_MODEL_STAR", x, y, zz, "bhvStar", idx << 24))


def piece(z, x, y, zz):
    z.objets.append(obj("E_MODEL_YELLOW_COIN", int(x), int(y), int(zz), "bhvYellowCoin"))


def rouge(z, x, y, zz):
    z.objets.append(obj("E_MODEL_RED_COIN", int(x), int(y), int(zz), "bhvRedCoin"))


def pointe(cx, cz, demi, y0, y1, tex):
    """Une flèche à quatre pans, vers le haut (y1 > y0) ou vers le bas (le reflet)."""
    c = [(cx - demi, cz - demi), (cx + demi, cz - demi), (cx + demi, cz + demi), (cx - demi, cz + demi)]
    q = []
    for k in range(4):
        a, b = c[k], c[(k + 1) % 4]
        q.append(G._quad_uv([(b[0], y0, b[1]), (a[0], y0, a[1]), (cx, y1, cz), (cx, y1, cz)], tex,
                            vers=((a[0] + b[0]) / 2 - cx, 100 if y1 > y0 else -100, (a[1] + b[1]) / 2 - cz)))
    return q


def terrain(z):
    # (mailles plus fines autour du lac : une rive ronde ; et une bande de 600 pour le chemin de terre)
    xs = sorted(set(range(-XB, -4500, 500)) | set(range(-4500, 4501, 300)) | set(range(5000, XB + 1, 500)))
    zs = sorted(set(range(-15000, -4500, 600)) | set(range(-4500, 4501, 300)) | set(range(5100, 13201, 600)) | {13200})
    q = relief(xs, zs, hauteur, lambda x, zz: True, R("herbe"), raide=R("falaise"), seuil=0.72)
    for qq in q:
        cx = sum(c[0] for c in qq.coins) / 4
        cz = sum(c[2] for c in qq.coins) / 4
        r = math.hypot(cx, cz)
        route = abs(cx) < 300 and (cz > 4100 or cz < -4100)                  # la route
        rive = r > 4000 and r < 4700 and cx < 0                               # elle contourne le lac par l'ouest
        if qq.texture == R("herbe") and (route or rive or r < 4000):          # (et le fond du lac)
            qq.texture = R("chemin")
    z.quads += q
    for (pts, n) in ((((-XB, -500, -15000), (-XB, -500, 13200), (-XB, 9000, 13200), (-XB, 9000, -15000)), (1, 0, 0)),
                     (((XB, -500, -15000), (XB, -500, 13200), (XB, 9000, 13200), (XB, 9000, -15000)), (-1, 0, 0)),
                     (((-XB, -500, 13150), (XB, -500, 13150), (XB, 9000, 13150), (-XB, 9000, 13150)), (0, 0, -1)),
                     (((-XB, 2600, Z_NORD), (XB, 2600, Z_NORD), (XB, 9000, Z_NORD), (-XB, 9000, Z_NORD)), (0, 0, 1)),
                     (((-XB, 2600, Z_SUD), (XB, 2600, Z_SUD), (XB, 9000, Z_SUD), (-XB, 9000, Z_SUD)), (0, 0, -1))):
        z.quads.append(Quad(list(pts), n, R("herbe"), visible=False))
    # l'eau du lac
    for ny in (1, -1):
        for xa in range(-4500, 4500, 3000):
            for za in range(-4500, 4500, 3000):
                z.quads.append(Quad([(xa, EAU_Y, za), (xa + 3000, EAU_Y, za), (xa + 3000, EAU_Y, za + 3000),
                                     (xa, EAU_Y, za + 3000)], (0, ny, 0), TEX["eau"], solide=False, transparent=True))
    z.eaux.append((-4500, -4500, 4500, 4500, EAU_Y))


def portes(z):
    P, BL = R("pierre"), TEX["encadrement"]
    # au sud, le rempart de Bourg-Champignon et sa porte (le passage : voyage_vallee.lua)
    for (xa, xb) in ((-XB, -450), (450, XB)):
        z.quads += bloc(xa, xb, 0, 2600, Z_SUD, 13150, BL, tex_cote=BL)
    z.quads += bloc(-450, 450, 1500, 2600, Z_SUD, 13150, BL, tex_cote=BL, dessous=True)
    for x in (-900, 900):
        z.quads += bloc(x - 350, x + 350, 0, 3000, Z_SUD - 300, Z_SUD, BL, tex_cote=BL)
        z.quads += pointe(x, Z_SUD - 150, 380, 3000, 3600, V("ardoise"))
    DONNEES["porte_bourg"] = (0, 600, Z_SUD)
    # au nord, le mur du royaume : une grande porte de bois, fermée (la suite de l'aventure)
    z.quads += bloc(-XB, XB, 0, 2600, -15000, Z_NORD, P, tex_cote=P)
    for x in (-1000, 1000):
        z.quads += bloc(x - 400, x + 400, 500, 3400, Z_NORD, Z_NORD + 400, P, tex_cote=P)
    z.quads += bloc(-600, 600, 500, 2100, Z_NORD, Z_NORD + 60, R("bois"), tex_cote=R("bois"))
    for y in (1300, 1800):
        z.quads += non_solide(bloc(-580, 580, y, y + 50, Z_NORD + 60, Z_NORD + 75, R("or")))
    DONNEES["porte_royaume"] = (0, 1000, Z_NORD + 60)


def bois(z):
    # le grand arbre : six touffes en spirale, puis la couronne et son miroir
    cx, cz = ARBRE
    y0 = sol(cx, cz)
    z.quads += prisme(cx, cz, 170, y0 - 150, y0 + Y_COURONNE - 100, R("ecorce"), n=10, dessous=False)
    z.quads += prisme(cx, cz, 450, y0 + Y_COURONNE - 100, y0 + Y_COURONNE, R("feuillage"), n=14, dessous=True)
    z.quads += prisme(cx - 330, cz - 800, 160, y0 - 500, y0 + 40, R("ecorce"), n=10, dessous=False)   # la souche
    for k in range(6):
        a = math.radians(-80 + 52 * k)               # (la première du côté le plus bas de la pente)
        x, zz = int(cx + 660 * math.cos(a)), int(cz + 660 * math.sin(a))
        y = y0 + 200 * (k + 1)
        z.quads += prisme(x, zz, 180, y - 70, y, R("feuillage"), n=10, dessous=True)
        if k % 2 == 0:
            piece(z, x, y + 60, zz)
    miroir(z, cx, y0 + Y_COURONNE, cz)
    # le bois, des deux côtés de la route
    for (x, zz, r, h, rc) in ((-1700, 9600, 110, 650, 420), (1900, 9900, 120, 750, 450), (3300, 9000, 100, 600, 400),
                              (1700, 7900, 110, 650, 420), (4500, 7600, 120, 800, 460), (2900, 6700, 100, 600, 400),
                              (-1800, 6600, 110, 700, 420), (-4900, 9800, 110, 700, 430), (-2900, 10600, 100, 600, 400),
                              (3900, 10800, 110, 700, 430)):
        z.quads += [q for q in AV.arbre(x, zz, r, h + 100, rc, y=sol(x, zz) - 100)]
    rouge(z, 4500, sol(4500, 7600) + 60, 7850)                    # rouge 1 : derrière le grand arbre de l'est
    rouge(z, cx, y0 + 60, cz - 330)                               # rouge 2 : au pied du grand arbre
    for (x, zz) in ((1200, 8600), (-2400, 8800), (3200, 7600)):
        z.objets.append(obj("E_MODEL_GOOMBA", x, sol(x, zz), zz, "bhvGoomba"))


def miroir(z, x, y, zz):
    """Une dalle-miroir : un cadre doré et une plaque d'eau dormante (attaque au sol dessus)."""
    z.quads += bloc(x - 150, x + 150, y, y + 30, zz - 150, zz + 150, R("or"), tex_cote=R("or"))
    q = rect("y", y + 30, x - 120, x + 120, zz - 120, zz + 120, (0, 1, 0), V("cadran"))
    for qq in q:
        qq.decal = True
    z.quads += non_solide(q)
    DONNEES.setdefault("miroirs", []).append((x, y + 30, zz))


def lac(z):
    P, BZ, A = R("pierre"), V("bronze"), V("ardoise")
    # l'île : un disque posé sur l'eau. Le clocher au-dessus ; son reflet, bien réel, pend dessous.
    z.quads += prisme(0, 0, ILE, -160, 0, R("herbe"), cote=R("falaise"), n=16, dessous=True)
    z.quads += bloc(-T, T, 0, H_TOUR, -T, T, P, tex_cote=P)
    # dix pierres en saillie, qui tournent autour du clocher
    PIERRES = [("s", -200), ("s", 200), ("e", 200), ("e", -200), ("n", 200), ("n", -200), ("o", -200), ("o", 200),
               ("s", -200), ("s", 200)]
    for k, (c, u) in enumerate(PIERRES):
        y = 210 * (k + 1)
        a, b = u - 120, u + 120
        boite = {"s": (a, b, T, T + 230), "n": (a, b, -T - 230, -T), "e": (T, T + 230, a, b), "o": (-T - 230, -T, a, b)}[c]
        z.quads += bloc(boite[0], boite[1], y - 40, y, boite[2], boite[3], P, tex_cote=P, dessous=True)
    for (x, zz) in ((-T + 50, -T + 50), (T - 50, -T + 50), (-T + 50, T - 50), (T - 50, T - 50)):
        z.quads += bloc(x - 40, x + 40, H_TOUR, H_TOUR + 500, zz - 40, zz + 40, P, tex_cote=P)
    z.quads += bloc(-T - 40, T + 40, H_TOUR + 500, H_TOUR + 540, -T - 40, T + 40, BZ, tex_cote=BZ, dessous=True)
    z.quads += pointe(0, 0, T + 40, H_TOUR + 540, H_TOUR + 1250, A)
    etoile(z, 1, 0, H_TOUR + 180, 0)
    # le reflet : creux, on y entre par les fenêtres du bas (celles du haut, à l'endroit)
    y0, y1 = -H_TOUR, -160
    F = (-130, 130, y0 + 250, y0 + 560)                            # la fenêtre (u0, u1, bas, haut)
    for s in (-1, 1):
        for axe in ("x", "z"):
            n = lambda k: (k, 0, 0) if axe == "x" else (0, 0, k)   # noqa: E731
            trous = [F] if axe == "z" else []
            z.quads += surface_trouee(axe, s * T, -T, T, y0, y1, n(s), P, trous)
            z.quads += surface_trouee(axe, s * TI, -TI, TI, y0 + 60, y1, n(-s), P, trous)
        za, zb = sorted((s * TI, s * T))
        z.quads += rect("x", F[0], za, zb, F[2], F[3], (1, 0, 0), P) + rect("x", F[1], za, zb, F[2], F[3], (-1, 0, 0), P)
        z.quads += rect("y", F[2], F[0], F[1], za, zb, (0, 1, 0), P) + rect("y", F[3], F[0], F[1], za, zb, (0, -1, 0), P)
    z.quads += rect("y", y0 + 60, -TI, TI, -TI, TI, (0, 1, 0), P)
    z.quads += pointe(0, 0, T, y0, y0 - 750, A)
    etoile(z, 0, 0, -420, 0)                                       # tout en haut du reflet, sous l'île
    for k in range(5):
        piece(z, 0, y0 + 350 + k * 260, 0)
    # des pierres plates, de la rive du sud à l'île (on peut aussi nager)
    for k in range(6):
        zz = 3700 - k * 480
        x = (-140, 160, -60, 200, -180, 40)[k]
        z.quads += prisme(x, zz, 150, sol(x, zz) - 40, 30, P, cote=P, n=8, dessous=False)
        piece(z, x, 90, zz)
    rouge(z, 0, 60, -T - 230)                                      # rouge 3 : derrière le clocher
    rouge(z, 0, y0 - 850, 0)                                       # rouge 4 : sous la pointe du reflet
    rouge(z, 2900, sol(2900, -1200) + 80, -1200)                   # rouge 5 : au fond du lac, à l'est
    z.objets.append(obj("MODEL_NONE", 560, 220, 560, "bhvHiddenRedCoinStar", 2 << 24))
    ETOILES[2] = (560, 220, 560)


def cretes(z):
    P = R("falaise")
    # à l'ouest : les piliers du belvédère, larges ; tout en haut, un miroir
    for k in range(8):
        x, zz = (-5250, -5450)[k % 2], -4300 + k * 560
        y = 200 * (k + 1)
        d = 180 if k < 7 else 300
        z.quads += bloc(x - d, x + d, -200, y, zz - d, zz + d, R("pierre"), tex_cote=P)
        if k in (1, 3, 5):
            piece(z, x, y + 60, zz)
        if k == 4:
            rouge(z, x, y + 60, zz)                                # rouge 6 : au milieu des piliers
        if k == 7:
            miroir(z, x, y, zz)
    # à l'est : les aiguilles, plus étroites et plus hautes ; l'étoile est sur la dernière
    for k in range(10):
        x, zz = (5150, 5400, 5250)[k % 3], 4700 - k * 540
        y = 215 * (k + 1)
        d = 115 if k < 9 else 200
        z.quads += bloc(x - d, x + d, -200, y, zz - d, zz + d, R("pierre"), tex_cote=P)
        if k == 6:
            rouge(z, x, y + 60, zz)                                # rouge 7 : sur la septième aiguille
        if k == 9:
            etoile(z, 4, x, y + 180, zz)


def observatoire(z):
    cx, cz = OBS
    y = 1000
    P = R("pierre")
    z.quads += prisme(cx, cz, R_OBS, y - 200, y + H_OBS, P, cote=V("crepi_bleu"), n=16, dessous=False)
    z.quads += prisme(cx, cz, 520, y + H_OBS, y + H_OBS + 200, V("bronze"), n=16, dessous=False)
    z.quads += non_solide(bloc(cx - 200, cx + 200, y, y + 420, cz + R_OBS - 30, cz + R_OBS + 6, R("bois")))
    # les marches de pierre, le long du mur de l'est et du nord
    for k in range(4):
        a = math.radians(50 - 34 * k)
        x, zz = int(cx + 1060 * math.cos(a)), int(cz + 1060 * math.sin(a))
        z.quads += prisme(x, zz, 170, y - 200, y + 190 * (k + 1), P, cote=P, n=10, dessous=False)
    miroir(z, cx, y + H_OBS + 200, cz)
    rouge(z, 0, y + 60, cz - R_OBS - 300)                          # rouge 8 : derrière l'observatoire
    DONNEES["etoile_miroirs"] = (0, y + 250, -10400)
    ETOILES[3] = DONNEES["etoile_miroirs"]
    for (x, zz) in ((1800, -10800), (-2100, -11400)):
        z.objets.append(obj("E_MODEL_GOOMBA", x, sol(x, zz), zz, "bhvGoomba"))


def zone():
    z = Zone(1, spawn=ARRIVEE, noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_WATER",
             fond="BACKGROUND_OCEAN_SKY", terrain="TERRAIN_GRASS", ambiante=(0x80, 0x80, 0x88), diffuse=(0xFF, 0xF8, 0xF0))
    z.lointain = 32000
    n = numero("LEVEL_VALLEE")
    z.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n,
                "WARP_NODE(0xF1, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n]
    terrain(z)
    portes(z)
    bois(z)
    lac(z)
    cretes(z)
    observatoire(z)
    AV.toad(z, 350, sol(350, 10700), 10700, 123, 0)
    AV.toad(z, -700, 1000, -10700, 124, 0)
    # les pièces de la route : la descente, la rive de l'ouest, la montée
    for zz in range(10400, 5000, -700):
        piece(z, 0, hauteur(0, zz) + 60, zz)
    for k in range(9):
        a = math.radians(110 + 17 * k)
        piece(z, 4600 * math.cos(a), hauteur(4600 * math.cos(a), 4600 * math.sin(a)) + 60, 4600 * math.sin(a))
    for zz in range(-5600, -10200, -700):
        piece(z, 0, hauteur(0, zz) + 60, zz)
    return z


def ecrire_donnees():
    def lua(v):
        if isinstance(v, (list, tuple)):
            return "{ " + ", ".join(lua(x) for x in v) + " }"
        return "%g" % v if isinstance(v, float) else str(v)
    lignes = ["-- Généré par outils/aventure_vallee.py : ne pas modifier à la main.",
              "-- La Vallée du Miroir : positions utiles au Lua (voyage_vallee.lua).", "VALLEE_DONNEES = {"]
    lignes += ["    %s = %s," % (k, lua(DONNEES[k])) for k in sorted(DONNEES)]
    lignes += ["    etoiles = {"] + ["        [%d] = %s," % (i, lua(ETOILES[i])) for i in sorted(ETOILES)] + ["    },", "}"]
    G._ecrire(os.path.join(G.DOSSIER_MOD, "donnees_vallee.lua"), "\n".join(lignes) + "\n")


def vallee():
    ETOILES.clear()
    DONNEES.clear()
    z = zone()
    z.quads = decouper(z.quads)
    ecrire_niveau("vallee", "LEVEL_VALLEE", [z])
    ecrire_donnees()
    print("La Vallée du Miroir : %d pièces jaunes, %d rouges" % (sum("YELLOW_COIN" in o for o in z.objets),
                                                                 sum("RED_COIN" in o for o in z.objets)))


if __name__ == "__main__":
    vallee()
