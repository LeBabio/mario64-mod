#!/usr/bin/env python3
"""
La Fête Foraine : le tableau de la mairie de Bourg-Champignon (niveau 60, une zone).

Une fête au crépuscule, dans un enclos de palissades à huit côtés. On arrive par la grande porte du
sud, qui se referme derrière Mario. Des allées de sciure serpentent dans l'herbe, bordées de
lampadaires et de guirlandes : la promenade des stands mène à la grande place du kiosque, et de là
une allée part vers chaque quartier. Chaque étoile attrapée ramène à la mairie, devant le tableau
(comme les tableaux du château) ; on sort aussi par « Quitter le niveau » du menu Start.
  - la grande roue (nord-ouest) : ses nacelles restent à plat, on monte jusqu'en haut ;
  - le manège (nord-est, derrière sa barrière) : le plateau tourne, les chevaux montent et
    descendent ; on grimpe sur le toit ;
  - l'allée des jeux (nord), jusqu'au chapiteau : à gauche le marteau de force (une attaque au sol
    sur le coussin ; plus on tombe de haut, plus le palet monte : on saute de la tour du forain),
    à droite le tape-taupe (15 taupes en 45 secondes) ;
  - les montagnes russes (est, leur gare près de l'entrée) : au sommet, on saute sur la plateforme ;
  - le palais des glaces (ouest) : un labyrinthe de miroirs, dont certains sont des reflets
    qu'on peut traverser ;
  - les 8 pièces rouges (l'étoile apparaît au-dessus du kiosque), et 100 pièces.
Les positions utiles au Lua (village_fete.lua) sont écrites dans donnees_fete.lua.
Repère : le nord est vers les z négatifs.
"""

import math
import os
import random
import shutil

import generer_salle as G
from generer_salle import (Quad, Zone, rect, bloc, prisme, polygone, piece, obj, _quad_uv, dalles,
                           ecrire_niveau, ecrire_acteur, numero)
import aventure_route as AR
import aventure_village as V
from aventure_route import R, non_solide, decouper

TEXTURES_FETE = ["toile_rouge", "toile_bleue", "sciure", "bois_peint", "metal", "ampoules", "miroir", "rail",
                 "graduation", "damier", "filet"]
for _n in TEXTURES_FETE:
    G.TEXTURES_PERSO["f_" + _n] = ("levels/fete/f_%s.rgba16" % _n, 64, 64)
    G.TAILLES_TEX["f_" + _n] = (64, 64)
    G.TAILLES_TEX["act_f_" + _n] = (64, 64)

G.NUMEROS["LEVEL_FETE"] = 60


def F(nom):
    return "f_" + nom


ETOILES = {}
DONNEES = {}


def acteur(nom, quads, rayon=600):
    """Acteur de la fête : textures act_f_* (fête) et act_r_* (route) copiées dans son dossier."""
    dossier = os.path.join(G.DOSSIER_MOD, "actors", nom)
    os.makedirs(dossier, exist_ok=True)
    for t in sorted({q.texture for q in quads if q.texture.startswith("act_")}):
        base = t[len("act_"):]
        src = {"r_": "route", "f_": "fete", "v_": "village"}[base[:2]]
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


def cercle_pieces(z, cx, y, cz, r, n):
    for i in range(n):
        a = 2 * math.pi * i / n
        piece_j(z, cx + r * math.cos(a), y, cz + r * math.sin(a))


def rouge(z, x, y, zz):
    z.objets.append(obj("E_MODEL_RED_COIN", int(x), int(y), int(zz), "bhvRedCoin"))


def toad(z, x, y, zz, dialogue, angle, cle=None):
    z.objets.append(obj("E_MODEL_TOAD", int(x), int(y), int(zz), "bhvToadMessage", dialogue << 24, angle))
    if cle:
        DONNEES[cle] = (x, y, zz)


def tronc(cx, cz, r0, r1, y0, y1, tex, n=16, solide=True, dedans=False):
    """Tronc de cône (toit pointu, chapiteau) de r0 en y0 à r1 en y1. dedans : faces vues de l'intérieur
    aussi (sans collision), pour le dessous d'un toit."""
    p0, p1 = polygone(cx, cz, r0, n), polygone(cx, cz, r1, n)
    q = []
    pente = (r0 - r1) / max(1, (y1 - y0))
    for i in range(n):
        a0, b0, a1, b1 = p0[i], p0[(i + 1) % n], p1[i], p1[(i + 1) % n]
        coins = [(a0[0], y0, a0[1]), (b0[0], y0, b0[1]), (b1[0], y1, b1[1]), (a1[0], y1, a1[1])]
        ang = math.pi / n + 2 * math.pi * (i + 0.5) / n
        vers = (math.cos(ang), pente, math.sin(ang))
        q.append(_quad_uv(coins, tex, solide=solide, vers=vers))
        if dedans:
            q.append(_quad_uv(coins, tex, solide=False, vers=tuple(-v for v in vers)))
    return q


def poutre(a, b, ep, tex, solide=False, bouts=False):
    """Une poutre carrée de a à b (points 3D), d'épaisseur ep : 4 faces (et les 2 bouts si bouts)."""
    d = [b[k] - a[k] for k in range(3)]
    l = math.sqrt(sum(v * v for v in d)) or 1
    d = [v / l for v in d]
    ref = (0, 1, 0) if abs(d[1]) < 0.9 else (1, 0, 0)
    u = [d[1] * ref[2] - d[2] * ref[1], d[2] * ref[0] - d[0] * ref[2], d[0] * ref[1] - d[1] * ref[0]]
    lu = math.sqrt(sum(v * v for v in u))
    u = [v / lu * ep / 2 for v in u]
    w = [d[1] * u[2] - d[2] * u[1], d[2] * u[0] - d[0] * u[2], d[0] * u[1] - d[1] * u[0]]
    q = []
    for (s1, s2) in ((u, w), (w, [-v for v in u]), ([-v for v in u], [-v for v in w]), ([-v for v in w], u)):
        c = [tuple(int(a[k] + s1[k] + s2[k]) for k in range(3)), tuple(int(b[k] + s1[k] + s2[k]) for k in range(3)),
             tuple(int(b[k] + s1[k] - s2[k]) for k in range(3)), tuple(int(a[k] + s1[k] - s2[k]) for k in range(3))]
        q.append(_quad_uv(c, tex, solide=solide, vers=tuple(s1)))
    if bouts:
        for (p, sg) in ((a, -1), (b, 1)):
            coins = [tuple(int(p[k] + x1[k] + x2[k]) for k in range(3))
                     for (x1, x2) in ((u, w), (u, [-v for v in w]), ([-v for v in u], [-v for v in w]), ([-v for v in u], w))]
            if sg < 0:
                coins.reverse()
            q.append(_quad_uv(coins, tex, solide=solide, vers=tuple(sg * v for v in d)))
    return q


def ballon(x, y, z_, r, tex):
    """Un ballon (décor) : un petit octaèdre allongé et sa ficelle."""
    q = tronc(x, z_, r, 20, y, y + r, tex, n=8, solide=False) + tronc(x, z_, 20, r, y - int(r * 1.3), y, tex, n=8, solide=False)
    q += non_solide(bloc(x - 3, x + 3, y - int(r * 1.3) - 500, y - int(r * 1.3), z_ - 3, z_ + 3, R("pied")))
    return q


def lampadaire(x, z_):
    q = bloc(x - 30, x + 30, 0, 900, z_ - 30, z_ + 30, F("metal"))
    q += bloc(x - 90, x + 90, 900, 1000, z_ - 90, z_ + 90, F("ampoules"), dessous=True)
    return q


def stand(z, x0, x1, z0, z1, toile):
    """Un stand de foire : comptoir, poteaux, toit de toile rayée (on peut monter dessus)."""
    q = bloc(x0, x1, 0, 300, z0, z1, F("bois_peint"))
    for (px, pz) in ((x0 + 50, z0 + 50), (x1 - 50, z0 + 50), (x0 + 50, z1 - 50), (x1 - 50, z1 - 50)):
        q += bloc(px - 25, px + 25, 300, 750, pz - 25, pz + 25, F("metal"))
    q += bloc(x0 - 60, x1 + 60, 750, 800, z0 - 60, z1 + 60, toile, dessous=True)
    q += non_solide(bloc(x0 - 60, x1 + 60, 690, 750, z0 - 62, z1 + 62, F("ampoules")))
    z.quads += q


# ---------------------------------------------------------------------------
# Le plan
# ---------------------------------------------------------------------------
# Un enclos à huit côtés (les coins coupés), de l'herbe, et des allées de sciure qui serpentent :
# l'entrée au sud, la promenade des stands, la place du kiosque au centre, et de là une allée vers
# chaque quartier : la grande roue (nord-ouest), l'allée des jeux et le chapiteau (nord), le manège
# (nord-est), les montagnes russes (est, leur gare près de l'entrée), le palais des glaces (ouest).
B = 8000                         # demi-côté de l'enclos
COUPE = 3000                     # les coins coupés de l'octogone
OCTOGONE = [(-B + COUPE, -B), (B - COUPE, -B), (B, -B + COUPE), (B, B - COUPE), (B - COUPE, B),
            (-B + COUPE, B), (-B, B - COUPE), (-B, -B + COUPE)]
ARRIVEE = (0, 0, 7300)
ENTREE = (0, 6800, 1100)                       # la placette de l'entrée : x, z, rayon
KIOSQUE = (0, 1300)                            # x, z (au centre de la grande place)
PLACE = (0, 1300, 1700)
TRAMPOLINE = (1250, 0, 1950, 200)
ROUE = {"moyeu": (-5000, 2400, -2700), "rayon": 1900, "periode": 1200, "n": 8}
NACELLE = 400                    # de l'axe de la nacelle à son plancher
MANEGE = {"centre": (4500, 120, -2700), "r_plateau": 1350, "r_chevaux": 1150, "periode": 900, "n": 8,
          "bas": 350, "haut": 1150, "periode_haut": 150}
CHAPITEAU = (0, -6300, 1300)
MARTEAU = {"colonne": (-2000, -3900), "coussin": (-2000, 60, -3500, 220), "haut": 3200,
           "tour": (-1500, -1100, -3700, -3300, 2600)}
TAUPES = {"centre": (1900, -4100), "y": 250, "pas": 450, "bouton": (1900, 80, -3150, 150)}
STATION = (2000, 3400, 5850, 6400, 200)
PALAIS = (-6800, -2800, 1400, 5400, 1000)     # x0, x1, z0, z1, hauteur
CASE = 400
LARGEUR_ALLEE = 800

# Les allées (points de passage, lissés) : la promenade des stands et les branches de la place
ALLEES = {
    "promenade": [(0, 6800), (-500, 5700), (-650, 4500), (-300, 3400), (0, 2900)],
    "roue": [(-1300, 300), (-2300, -500), (-3200, -1500), (-3900, -2400)],
    "jeux": [(0, -350), (350, -1600), (0, -2900), (-200, -4200), (0, -4800)],
    "manege": [(1200, 300), (2200, -600), (2900, -1500)],
    "palais": [(-1500, 2000), (-2100, 2700), (-2500, 3400)],
    "gare": [(1000, 6500), (1700, 6200)],
}
# Les stands de la promenade (x0, x1, z0, z1, toile) ; le premier a des caisses : pièce rouge sur son toit
STANDS = [(300, 1000, 3500, 4100, "toile_rouge"), (-2050, -1350, 5100, 5700, "toile_bleue"),
          (300, 1000, 5000, 5600, "toile_bleue"), (-2000, -1300, 3700, 4300, "toile_rouge")]


def lisser(pts, pas=250):
    """Courbe (Catmull-Rom) ouverte passant par les points (x, z)."""
    p = [pts[0]] + list(pts) + [pts[-1]]
    res = []
    for i in range(1, len(p) - 2):
        p0, p1, p2, p3 = p[i - 1], p[i], p[i + 1], p[i + 2]
        k = max(2, int(math.dist(p1, p2) / pas))
        for s in range(k):
            t = s / k
            t2, t3 = t * t, t * t * t
            res.append(tuple(0.5 * ((2 * p1[c]) + (-p0[c] + p2[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t2
                                    + (-p0[c] + 3 * p1[c] - 3 * p2[c] + p3[c]) * t3) for c in range(2)))
    res.append(pts[-1])
    return [(int(x), int(zz)) for (x, zz) in res]


def disque_decal(cx, cz, r, tex, n=20):
    """Une place ronde peinte sur l'herbe (décalque, sans collision)."""
    pts = polygone(cx, cz, r, n)
    q = []
    for i in range(0, n, 2):
        p = [(cx, 0, cz)] + [(pts[(i + k) % n][0], 0, pts[(i + k) % n][1]) for k in range(3)]
        ref = (cx // 512 * 512, cz // 512 * 512)
        qq = Quad(p, (0, 1, 0), tex, uv=AR._uv_decale(p, (0, 1, 0), *ref), solide=False)
        qq.decal = True
        q.append(qq)
    return q


def mur_seg(a, b, y0, y1, ep, tex, visible=True):
    """Un pan de mur vertical de a à b (points x, z), d'épaisseur ep, avec son dessus."""
    dx, dz = b[0] - a[0], b[1] - a[1]
    l = math.hypot(dx, dz) or 1
    nx, nz = -dz / l * ep / 2, dx / l * ep / 2
    A0, A1 = (a[0] + nx, a[1] + nz), (a[0] - nx, a[1] - nz)
    B0, B1 = (b[0] + nx, b[1] + nz), (b[0] - nx, b[1] - nz)
    q = []
    for (p, r_, s) in ((A0, B0, 1), (B1, A1, -1)):
        c = [(int(p[0]), y0, int(p[1])), (int(r_[0]), y0, int(r_[1])), (int(r_[0]), y1, int(r_[1])), (int(p[0]), y1, int(p[1]))]
        q.append(_quad_uv(c, tex, vers=(s * nx, 0, s * nz)))
    for (p, r_, v) in ((A1, A0, (-dx, 0, -dz)), (B0, B1, (dx, 0, dz))):
        c = [(int(p[0]), y0, int(p[1])), (int(r_[0]), y0, int(r_[1])), (int(r_[0]), y1, int(r_[1])), (int(p[0]), y1, int(p[1]))]
        q.append(_quad_uv(c, tex, vers=v))
    c = [(int(A0[0]), y1, int(A0[1])), (int(B0[0]), y1, int(B0[1])), (int(B1[0]), y1, int(B1[1])), (int(A1[0]), y1, int(A1[1]))]
    q.append(_quad_uv(c, tex, vers=(0, 1, 0)))
    for qq in q:
        qq.visible = visible
    return q


def dans_octogone(x, zz, marge=0):
    return max(abs(x), abs(zz)) <= B - marge and abs(x) + abs(zz) <= 2 * B - COUPE - marge * 1.42


def terrain(z):
    E = 11000
    z.quads += dalles(-E, E, -E, E, 0, R("herbe"), pas=1500)
    # des arbres dehors, et quelques bosquets dans les coins de l'enclos
    rnd = random.Random(60)
    for _ in range(60):
        x, zz = rnd.uniform(-E + 400, E - 400), rnd.uniform(-E + 400, E - 400)
        if dans_octogone(x, zz, -600):
            continue
        z.quads += prisme(int(x), int(zz), 90, 0, 500, R("ecorce"), n=8)
        z.quads += tronc(int(x), int(zz), 420, 40, 400, 1300, R("feuillage"), n=8)
    for (x, zz) in ((-6200, -4300), (-5300, -5600), (5600, -5300), (6600, -4200), (-7000, 300),
                    (7000, -800), (-3600, -6600), (3700, -6700), (4900, 6600), (-5300, 6400)):
        z.quads += prisme(x, zz, 90, 0, 500, R("ecorce"), n=8)
        z.quads += tronc(x, zz, 420, 40, 400, 1300, R("feuillage"), n=8)
    # la palissade octogonale (bois peint) ; un mur invisible au-dessus : on ne sort pas
    n = len(OCTOGONE)
    for i in range(n):
        a, b = OCTOGONE[i], OCTOGONE[(i + 1) % n]
        if a == (B - COUPE, B):                       # le côté sud : coupé par l'arche
            morceaux = [(a, (500, B)), ((-500, B), b)]
        else:
            morceaux = [(a, b)]
        for (p, r_) in morceaux:
            z.quads += mur_seg(p, r_, 0, 320, 40, F("bois_peint"))
        z.quads += mur_seg(a, b, 320, 6000, 40, F("bois_peint"), visible=False)
    # l'arche du sud : la grande porte d'entrée, refermée derrière Mario
    for sx in (-1, 1):
        z.quads += [q for q in bloc(sx * 600 - 100, sx * 600 + 100, 0, 1300, B - 100, B + 100, F("toile_rouge"))
                    if q.normale != (0, 1, 0)]
        z.quads += tronc(sx * 600, B, 140, 20, 1550, 1850, F("toile_bleue"), n=8)
    z.quads += bloc(-700, 700, 1300, 1550, B - 60, B + 60, F("ampoules"), dessous=True)
    z.quads += [q for q in bloc(-500, 500, 0, 1300, B - 20, B + 20, F("bois_peint")) if q.normale[2] != 0]
    for yy in (250, 650, 1050):
        z.quads += non_solide([q for q in bloc(-480, 480, yy, yy + 60, B - 40, B - 20, F("toile_bleue"))
                               if q.normale != (0, 0, 1)])
    z.quads += non_solide([q for q in bloc(-12, 12, 0, 1300, B - 41, B - 21, F("toile_rouge"))
                           if q.normale != (0, 0, 1)])


def guirlande(a, b, y, flottant=140):
    """Une guirlande d'ampoules entre deux lampadaires (elle pend un peu au milieu)."""
    m = ((a[0] + b[0]) / 2, y - flottant, (a[1] + b[1]) / 2)
    return (non_solide(poutre((a[0], y, a[1]), m, 12, F("ampoules")))
            + non_solide(poutre(m, (b[0], y, b[1]), 12, F("ampoules"))))


def allees(z):
    """Les allées de sciure, leurs lampadaires et leurs guirlandes ; les places."""
    tex = F("sciure")
    z.quads += disque_decal(ENTREE[0], ENTREE[1], ENTREE[2], tex)
    z.quads += disque_decal(PLACE[0], PLACE[1], PLACE[2], tex)
    z.quads += disque_decal(CHAPITEAU[0], CHAPITEAU[1] + CHAPITEAU[2] + 300, 700, tex)
    DONNEES["allees"] = {}
    for nom, pts in ALLEES.items():
        chemin = lisser(pts)
        z.quads += AR.ruban_chemin(chemin, LARGEUR_ALLEE, tex=tex)
        # des lampadaires de part et d'autre, reliés par des guirlandes au-dessus de l'allée
        acc, prec = 0, chemin[0]
        for (x, zz) in chemin[1:]:
            acc += math.dist(prec, (x, zz))
            if acc >= 1300:
                acc = 0
                dx, dz = x - prec[0], zz - prec[1]
                l = math.hypot(dx, dz) or 1
                nx, nz = -dz / l * (LARGEUR_ALLEE // 2 + 120), dx / l * (LARGEUR_ALLEE // 2 + 120)
                g, d = (int(x + nx), int(zz + nz)), (int(x - nx), int(zz - nz))
                z.quads += lampadaire(*g) + lampadaire(*d)
                z.quads += guirlande(g, d, 880)
            prec = (x, zz)
        # les pièces suivent l'allée : des rangées de trois, au milieu, une tous les 170, tous les ~1500
        # (avant : une pièce isolée tous les 500, ça faisait des pièces semées au hasard)
        cumul = [0.0]
        for a_, b_ in zip(chemin, chemin[1:]):
            cumul.append(cumul[-1] + math.dist(a_, b_))
        total = cumul[-1]
        d0 = 350.0
        while d0 + 340 <= total:
            for d in (d0, d0 + 170, d0 + 340):
                i = max(k for k in range(len(cumul)) if cumul[k] <= d)
                i = min(i, len(chemin) - 2)
                t = (d - cumul[i]) / max(1e-6, cumul[i + 1] - cumul[i])
                x = chemin[i][0] + (chemin[i + 1][0] - chemin[i][0]) * t
                zz = chemin[i][1] + (chemin[i + 1][1] - chemin[i][1]) * t
                piece_j(z, x, 60, zz)
            d0 += 1500


def stands(z):
    """Les stands de la promenade, des ballons ; des caisses pour grimper sur le toit d'un stand."""
    for (x0, x1, z0, z1, toile) in STANDS:
        stand(z, x0, x1, z0, z1, F(toile))
    x0, x1, z0, z1, _ = STANDS[0]
    z.quads += bloc(x1 + 150, x1 + 450, 0, 250, z0 + 150, z0 + 450, R("bois"))
    z.quads += bloc(x1 + 150, x1 + 450, 250, 500, z0 + 300, z0 + 450, R("bois"), dessous=True)
    rouge(z, (x0 + x1) // 2, 860, (z0 + z1) // 2)                 # rouge 1 : le toit d'un stand
    rnd = random.Random(61)
    for (x, zz) in ((-1700, 5400), (650, 3800), (-1600, 1500), (1500, 900), (-900, -1300), (1000, -1400),
                    (-2300, 6600), (2400, 6600)):
        for k in range(3):
            z.quads += ballon(x + rnd.randint(-120, 120), 1300 + k * 140, zz + rnd.randint(-120, 120), 90,
                              rnd.choice((F("toile_rouge"), F("toile_bleue"), F("damier"))))


def kiosque(z):
    """Le kiosque à musique, au centre de la grande place : estrade, colonnes, toit pointu. Un trampoline à côté."""
    kx, kz = KIOSQUE
    z.quads += prisme(kx, kz, 700, 0, 150, F("bois_peint"), n=8)
    for i, (px, pz) in enumerate(polygone(kx, kz, 620, 8)):
        z.quads += bloc(px - 30, px + 30, 150, 900, pz - 30, pz + 30, F("metal"))
    z.quads += tronc(kx, kz, 820, 70, 900, 1300, F("toile_rouge"), n=8, dedans=True)
    z.quads += prisme(kx, kz, 70, 1300, 1360, R("or"), n=8, dessous=True)
    rouge(z, kx, 1230, kz - 300)                                  # rouge 2 : le toit du kiosque
    z.objets.append(obj("MODEL_NONE", kx, 1560, kz, "bhvHiddenRedCoinStar", 6 << 24))
    ETOILES[6] = (kx, 1560, kz)
    cercle_pieces(z, kx, 210, kz, 400, 8)
    # le trampoline (les rebonds sont dans le Lua : sol SURFACE_NOISE_DEFAULT)
    tx, ty, tz, tr = TRAMPOLINE
    z.quads += prisme(tx, tz, tr + 40, 0, 40, F("metal"), n=12)
    z.quads += prisme(tx, tz, tr, 40, 60, F("toile_bleue"), n=12, surface="SURFACE_NOISE_DEFAULT")
    DONNEES["trampoline"] = (tx, 60, tz, tr)
    cercle_pieces(z, tx, 950, tz, 300, 8)                         # en l'air : on les prend en rebondissant


def chapiteau(z):
    """Le grand chapiteau, au bout de l'allée des jeux : on entre en passant le rideau (zone 2, voir
    zone_chapiteau ; dedans, c'est bien plus grand qu'il n'y paraît...)."""
    cx, cz, r = CHAPITEAU
    z.quads += prisme(cx, cz, r, 0, 900, F("toile_rouge"), n=16)
    z.quads += tronc(cx, cz, r + 150, 90, 900, 2300, F("toile_rouge"), n=16)
    z.quads += prisme(cx, cz, 90, 2300, 2360, R("or"), n=8, dessous=True)
    z.quads += non_solide(bloc(cx - 6, cx + 6, 2360, 2800, cz - 6, cz + 6, R("pied")))
    z.quads += _deux_faces_drapeau(cx, 2650, cz)
    # l'entrée (rideau sombre), face à l'allée : on y entre en marchant dedans (Lua)
    for q in rect("z", cz + r + 2, cx - 250, cx + 250, 0, 600, (0, 0, 1), F("toile_rouge")):
        q.sombre, q.solide = True, False
        z.quads.append(q)
    DONNEES["rideau"] = (cx, cz + r, 250)
    # en ressortant, on arrive devant le rideau (noeud 0x0B), tourné vers l'allée
    n = numero("LEVEL_FETE")
    z.warps.append("WARP_NODE(0x0B, %s, 0x01, 0x0B, WARP_NO_CHECKPOINT)," % n)
    z.objets.append(obj("MODEL_NONE", cx, 0, cz + r + 450, "bhvInstantActiveWarp", 0x0B << 16, 0))
    for k in range(10):                                           # des pièces devant le rideau
        a = math.pi * (0.15 + 0.7 * k / 9)
        piece_j(z, cx + (r + 350) * math.cos(a), 60, cz + (r + 350) * math.sin(a))


def _deux_faces_drapeau(x, y, z_):
    return G._deux_faces([(x + 6, y, z_), (x + 260, y + 30, z_), (x + 260, y + 150, z_), (x + 6, y + 150, z_)],
                         F("toile_bleue"), (0, 0, 1))


def barriere_ronde(z, cx, cz, r, vers, largeur=1000):
    """Une barrière basse autour d'une attraction, ouverte face au point `vers` (x, z)."""
    n = 24
    pts = polygone(cx, cz, r, n)
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        mx_, mz_ = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        if math.dist((mx_, mz_), vers) < r * 0.5 + largeur / 2 and math.dist((mx_, mz_), vers) < math.dist((cx, cz), vers):
            if math.dist((mx_, mz_), vers) - (math.dist((cx, cz), vers) - r) < largeur / 2:
                continue
        z.quads += mur_seg(a, b, 0, 110, 50, F("bois_peint"))


# ---------------------------------------------------------------------------
# La grande roue
# ---------------------------------------------------------------------------
def grande_roue(z):
    mx, my, mz = ROUE["moyeu"]
    r = ROUE["rayon"]
    # les pieds en A (décor), de part et d'autre de la roue
    for sx in (-1, 1):
        for sz in (-1, 1):
            z.quads += poutre((mx + sx * 480, 0, mz + sz * 1300), (mx + sx * 420, my, mz), 90, F("metal"))
    z.quads += non_solide(bloc(mx - 480, mx + 480, my - 50, my + 50, mz - 50, mz + 50, F("metal")))
    # le quai (en bas, là où les nacelles passent au ras du sol ; on saute dedans), au bout de l'allée
    z.quads += non_solide(dalles(mx - 600, mx + 600, mz - 900, mz + 900, 0, F("damier"), pas=600))
    rouge(z, mx, my - NACELLE + 90, mz - r)                       # rouge 3 : on la prend en nacelle
    toad(z, mx + 1000, 0, mz + 1100, 166, 300, "toad_roue")
    # (pas d'étoile posée : celle du tape-taupe s'envole jusqu'ici, on monte la chercher en nacelle)
    ETOILES[3] = (mx, my + r - NACELLE + 330, mz)                 # 4. le tape-taupe : au sommet de la roue
    DONNEES["roue"] = ROUE
    # une rangée de pièces du bout de l'allée jusque sous la roue (avant : un grand cercle autour, qui
    # passait à travers les poutres)
    ligne_pieces(z, (-3700, 60, -2150), (mx + 300, 60, mz + 900), 5)


# ---------------------------------------------------------------------------
# Le manège
# ---------------------------------------------------------------------------
def manege(z):
    cx, cy, cz = MANEGE["centre"]
    z.quads += prisme(cx, cz, MANEGE["r_plateau"] + 150, 0, cy, F("bois_peint"), n=16)
    rouge(z, cx + 500, 1650, cz)                                  # rouge 4 : sur le toit du manège
    DONNEES["manege"] = MANEGE
    # une barrière basse tout autour, ouverte face à l'allée (au sud-ouest)
    barriere_ronde(z, cx, cz, MANEGE["r_plateau"] + 500, ALLEES["manege"][-1])
    toad(z, cx - 1500, 0, cz + 1500, 169, 45, "toad_manege")
    # 2. le secret du manège : une attaque au sol sur la boule dorée, tout en haut du toit, fait
    # tomber une étoile sur le plateau (Lua)
    ETOILES[1] = (cx + 520, cy + 330, cz)
    cercle_pieces(z, cx, 60, cz, MANEGE["r_plateau"] + 320, 12)


# ---------------------------------------------------------------------------
# Le marteau de force et la tour du forain
# ---------------------------------------------------------------------------
def marteau(z):
    cx, cz = MARTEAU["colonne"]
    H = MARTEAU["haut"]
    q = bloc(cx - 100, cx + 100, 0, H, cz - 100, cz + 100, F("metal"))
    # la face graduée (au sud) : une texture qui ne se répète que sur la hauteur
    q = [qq for qq in q if qq.normale != (0, 0, 1)]
    q.append(Quad([(cx - 100, 0, cz + 100), (cx + 100, 0, cz + 100), (cx + 100, H, cz + 100), (cx - 100, H, cz + 100)],
                  (0, 0, 1), F("graduation")))
    z.quads += q
    z.quads += prisme(cx, cz, 170, H, H + 160, R("or"), n=12, dessous=True)          # la cloche
    z.quads += prisme(cx, cz, 60, H + 160, H + 220, R("or"), n=8)
    px, py, pz, pr = MARTEAU["coussin"]
    z.quads += prisme(px, pz, pr, 0, py, F("toile_rouge"), n=12)
    # la tour du forain : on y monte par le mât, on saute sur le coussin d'une attaque au sol
    x0, x1, z0, z1, h = MARTEAU["tour"]
    z.quads += bloc(x0, x1, 0, h, z0, z1, F("bois_peint"), tex_cote=F("toile_bleue"))
    z.quads += non_solide(bloc(x0 - 20, x1 + 20, h - 120, h, z0 - 20, z1 + 20, F("ampoules")))
    mx_ = x1 + 60
    z.quads += non_solide(bloc(mx_ - 30, mx_ + 30, 0, h + 100, (z0 + z1) // 2 - 30, (z0 + z1) // 2 + 30, F("metal")))
    z.objets.append(obj("MODEL_NONE", mx_, 0, (z0 + z1) // 2, "bhvPoleGrabbing", ((h + 100) // 10) << 16))
    rouge(z, (x0 + x1) // 2, h + 60, (z0 + z1) // 2)               # rouge 5 : en haut de la tour
    DONNEES["marteau"] = MARTEAU
    DONNEES["tour_forain"] = ((x0 + x1) // 2, h, (z0 + z1) // 2)
    DONNEES["cloche"] = (cx, H + 420, cz)                         # (l'étoile du marteau sort de la cloche...)
    toad(z, cx - 500, 0, pz + 300, 159, 160, "toad_marteau")


# ---------------------------------------------------------------------------
# Le tape-taupe
# ---------------------------------------------------------------------------
def tape_taupe(z):
    cx, cz = TAUPES["centre"]
    y, p = TAUPES["y"], TAUPES["pas"]
    z.quads += bloc(cx - 700, cx + 700, 0, y, cz - 700, cz + 700, F("bois_peint"), tex_cote=F("toile_rouge"))
    trous = []
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            hx, hz = cx + i * p, cz + j * p
            trous.append((hx, hz))
            for qq in prisme(hx, hz, 120, y, y, R("pied"), n=12)[:6]:
                qq.sombre, qq.solide = True, False
                qq.coins = [(c[0], y + 1, c[2]) for c in qq.coins]
                z.quads.append(qq)
    TAUPES["trous"] = trous
    bx, by, bz, br = TAUPES["bouton"]
    z.quads += prisme(bx, bz, br + 60, 0, 40, F("metal"), n=12)
    z.quads += prisme(bx, bz, br, 40, by, F("toile_rouge"), n=12)
    rouge(z, cx + 600, y + 60, cz - 600)                          # rouge 6 : un coin de la table
    DONNEES["taupes"] = TAUPES
    toad(z, cx + 600, 0, bz + 100, 160, 200, "toad_taupes")


# ---------------------------------------------------------------------------
# Les montagnes russes
# ---------------------------------------------------------------------------
POINTS_RUSSES = [(2600, 260, 5600), (4500, 260, 5600), (6400, 700, 5500), (7200, 1400, 4600), (7200, 2400, 2800),
                 (6800, 2850, 1300), (5600, 2900, 900), (4300, 2700, 1100), (3200, 1600, 2000), (2300, 700, 3000),
                 (1700, 400, 4200), (1800, 280, 5200)]


def _catmull(pts, pas=110):
    """Courbe fermée passant par les points, échantillonnée environ tous les `pas`."""
    n = len(pts)
    res = []
    for i in range(n):
        p0, p1, p2, p3 = pts[(i - 1) % n], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
        l = math.dist(p1, p2)
        k = max(2, int(l / pas))
        for s in range(k):
            t = s / k
            t2, t3 = t * t, t * t * t
            res.append(tuple(0.5 * ((2 * p1[c]) + (-p0[c] + p2[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t2
                                    + (-p0[c] + 3 * p1[c] - 3 * p2[c] + p3[c]) * t3) for c in range(3)))
    return [(int(p[0]), int(p[1]), int(p[2])) for p in res]


def montagnes_russes(z):
    chemin = _catmull(POINTS_RUSSES)
    n = len(chemin)
    for i in range(n):
        a, b = chemin[i], chemin[(i + 1) % n]
        dx, dz = b[0] - a[0], b[2] - a[2]
        l = math.hypot(dx, dz) or 1
        px, pz = -dz / l * 170, dx / l * 170
        ya, yb = a[1] - 70, b[1] - 70
        coins = [(int(a[0] - px), ya, int(a[2] - pz)), (int(a[0] + px), ya, int(a[2] + pz)),
                 (int(b[0] + px), yb, int(b[2] + pz)), (int(b[0] - px), yb, int(b[2] - pz))]
        z.quads += G._deux_faces(coins, F("rail"), (0, 1, 0))
        if i % 7 == 0 and a[1] > 400:
            z.quads += non_solide(bloc(a[0] - 35, a[0] + 35, 0, a[1] - 70, a[2] - 35, a[2] + 35, F("metal")))
    # la gare (on monte dans le wagon à l'arrêt)
    x0, x1, z0, z1, h = STATION
    z.quads += bloc(x0, x1, 0, h, z0, z1, F("bois_peint"))
    z.quads += bloc(x0 - 300, x0, 0, h // 2, z0, z1, F("bois_peint"))
    for (px, pz) in ((x0 + 40, z0 + 40), (x1 - 40, z0 + 40), (x0 + 40, z1 - 40), (x1 - 40, z1 - 40)):
        z.quads += bloc(px - 30, px + 30, h, 900, pz - 30, pz + 30, F("metal"))
    z.quads += bloc(x0 - 80, x1 + 80, 900, 960, z0 - 80, z1 + 80, F("toile_bleue"), dessous=True)
    # la plateforme de l'étoile : à côté du point le plus haut, on y saute depuis le wagon
    i_haut = max(range(n), key=lambda i: chemin[i][1])
    a, b = chemin[i_haut], chemin[(i_haut + 1) % n]
    dx, dz = b[0] - a[0], b[2] - a[2]
    l = math.hypot(dx, dz) or 1
    nx, nz = -dz / l, dx / l
    if nz > 0:
        nx, nz = -nx, -nz                     # du côté nord (l'extérieur de la boucle)
    px, pz = int(a[0] + nx * 480), int(a[2] + nz * 480)
    py = a[1] + 40
    z.quads += bloc(px - 170, px + 170, py - 60, py, pz - 170, pz + 170, F("metal"), dessous=True)
    z.quads += non_solide(bloc(px - 30, px + 30, 0, py - 60, pz - 30, pz + 30, F("metal")))
    ETOILES[2] = (px, py + 200, pz)          # 3. le marteau : ... et s'envole jusqu'à la plateforme du grand huit
    # des pièces le long de la montée, et une pièce rouge à prendre en roulant
    for i in range(0, n, 9):
        if chemin[i][1] > 600:
            piece_j(z, chemin[i][0], chemin[i][1] + 120, chemin[i][2])
    j = (i_haut + n // 6) % n
    rouge(z, chemin[j][0], chemin[j][1] + 130, chemin[j][2])       # rouge 7 : dans la descente
    DONNEES["russes"] = {"chemin": chemin, "arret": 0, "vitesse": 24, "pause": 120}
    toad(z, x0 - 450, 0, z1 + 250, 161, 90, "toad_russes")


# ---------------------------------------------------------------------------
# Le palais des glaces
# ---------------------------------------------------------------------------
def palais(z):
    x0, x1, z0, z1, h = PALAIS
    nx, nz = (x1 - x0) // CASE, (z1 - z0) // CASE
    entree = (nx - 1, nz // 2)
    but = (0, nz // 2 - 1)
    rnd = random.Random(62)
    # labyrinthe parfait (parcours en profondeur) ; murs[(i, j, "E")] / murs[(i, j, "S")]
    vus = {entree}
    pile = [entree]
    ouverts = set()
    while pile:
        c = pile[-1]
        voisins = [(c[0] + di, c[1] + dj) for (di, dj) in ((1, 0), (-1, 0), (0, 1), (0, -1))
                   if 0 <= c[0] + di < nx and 0 <= c[1] + dj < nz and (c[0] + di, c[1] + dj) not in vus]
        if not voisins:
            pile.pop()
            continue
        v = rnd.choice(voisins)
        ouverts.add(frozenset((c, v)))
        vus.add(v)
        pile.append(v)
    # le chemin de l'entrée au but
    def chemin(a, b):
        prec = {a: None}
        file = [a]
        while file:
            c = file.pop(0)
            if c == b:
                break
            for (di, dj) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                v = (c[0] + di, c[1] + dj)
                if v not in prec and frozenset((c, v)) in ouverts:
                    prec[v] = c
                    file.append(v)
        res, c = [], b
        while c is not None:
            res.append(c)
            c = prec[c]
        return res[::-1]
    sol = chemin(entree, but)
    # trois faux miroirs (on les traverse) en travers du bon chemin
    faux = set()
    for k in (len(sol) // 4, len(sol) // 2, 3 * len(sol) // 4):
        faux.add(frozenset((sol[k], sol[k + 1])))
    # le cul-de-sac le plus loin de l'entrée : une pièce rouge
    culs = [c for c in vus if c not in sol and sum(1 for (di, dj) in ((1, 0), (-1, 0), (0, 1), (0, -1))
                                                    if frozenset((c, (c[0] + di, c[1] + dj))) in ouverts) == 1]
    culs.sort(key=lambda c: -abs(c[0] - entree[0]) - abs(c[1] - entree[1]))
    cul = culs[0]
    M = F("miroir")

    def cx(i):
        return x0 + i * CASE

    def czz(j):
        return z0 + j * CASE
    e = 20
    for i in range(nx):
        for j in range(nz):
            c = (i, j)
            for (di, dj) in ((1, 0), (0, 1)):
                v = (i + di, j + dj)
                if v[0] >= nx or v[1] >= nz:
                    continue
                arete = frozenset((c, v))
                if arete in ouverts and arete not in faux:
                    continue
                if di == 1:
                    q = bloc(cx(i + 1) - e, cx(i + 1) + e, 0, h, czz(j), czz(j + 1), M)
                else:
                    q = bloc(cx(i), cx(i + 1), 0, h, czz(j + 1) - e, czz(j + 1) + e, M)
                q = [qq for qq in q if qq.normale[1] == 0]
                if arete in faux:
                    non_solide(q)
                z.quads += q
    # les quatre murs (miroirs dedans, toile dehors), l'entrée à l'est, un toit pointu
    ej = entree[1]
    pz = czz(ej) + CASE // 2
    z.quads += piece(x0, x1, 0, h, z0, z1, ouvertures=[("E", pz, 0, CASE - 60, 700, 0)],
                     tex_sol=F("damier"), tex_mur=M, tex_plafond=F("toile_bleue"))
    T = F("toile_bleue")
    z.quads += G.surface_trouee("x", x1 + 40, z0 - 40, z1 + 40, 0, h, (1, 0, 0), T,
                                [(pz - (CASE - 60) // 2, pz + (CASE - 60) // 2, 0, 700)])
    z.quads += rect("x", x0 - 40, z0 - 40, z1 + 40, 0, h, (-1, 0, 0), T)
    z.quads += rect("z", z0 - 40, x0 - 40, x1 + 40, 0, h, (0, 0, -1), T)
    z.quads += rect("z", z1 + 40, x0 - 40, x1 + 40, 0, h, (0, 0, 1), T)
    z.quads += V.pyramide(x0 - 40, x1 + 40, z0 - 40, z1 + 40, h, 900, F("toile_rouge"), dessous=False)
    z.quads += non_solide(rect("x", x1 + 42, z0, z1, h - 140, h - 20, (1, 0, 0), F("ampoules")))
    gx, gz = cx(but[0]) + CASE // 2, czz(but[1]) + CASE // 2
    etoile(z, 5, gx, 200, gz)                                     # 6. le palais des glaces
    rouge(z, cx(cul[0]) + CASE // 2, 60, czz(cul[1]) + CASE // 2)   # rouge 8 : un cul-de-sac du palais
    DONNEES["palais"] = {"entree": (x1 + 300, 0, pz), "but": (gx, 0, gz)}
    toad(z, x1 + 450, 0, pz + 650, 165, 270, "toad_palais")
    # des pièces le long du bon chemin (elles montrent la voie... jusqu'au premier faux miroir)
    for c in sol[1:len(sol) // 4 + 1]:
        piece_j(z, cx(c[0]) + CASE // 2, 60, czz(c[1]) + CASE // 2)


def habitants(z):
    toad(z, 450, 0, 6600, 158, 180, "forain")
    for (x, zz) in ((-2600, -800), (2300, -700), (-400, -5300), (1400, 6200), (-1300, 1200)):
        z.objets.append(obj("E_MODEL_GOOMBA", x, 0, zz, "bhvGoomba"))
    cercle_pieces(z, ENTREE[0], 60, ENTREE[1], 700, 8)


def zone_fete():
    z = Zone(1, spawn=(ARRIVEE[0], ARRIVEE[1], ARRIVEE[2], 180), noeud_test=0x0A, warps_defaut=False,
             musique="SEQ_EVENT_MERRY_GO_ROUND", fond="BACKGROUND_PURPLE_SKY", terrain="TERRAIN_GRASS",
             ambiante=(0x78, 0x68, 0x80), diffuse=(0xFF, 0xE0, 0xD0))
    z.lointain = 32000
    n = numero("LEVEL_FETE")
    z.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x1E, WARP_NO_CHECKPOINT)," % n,      # (vrai niveau : le Lua
                "WARP_NODE(0xF1, %s, 0x01, 0x1F, WARP_NO_CHECKPOINT)," % n]      # renvoie à la mairie)
    terrain(z)
    allees(z)
    stands(z)
    kiosque(z)
    chapiteau(z)
    grande_roue(z)
    manege(z)
    marteau(z)
    tape_taupe(z)
    montagnes_russes(z)
    palais(z)
    habitants(z)
    return z, zone_chapiteau()


# ---------------------------------------------------------------------------
# Dans le chapiteau (zone 2) : le grand numéro de trapèze et l'homme-canon
# ---------------------------------------------------------------------------
TENTE = {"r": 3800, "mur": 3400, "pointe": 6400}
# Les trapèzes : on monte au mât (poteau) jusqu'à la plateforme ouest ; trois trapèzes se balancent
# (le 2e à contretemps) ; l'étoile est dans la loge de la plateforme est. Un filet en dessous.
TRAPEZES = {"z": -1300, "pivots": (-1550, 0, 1550), "y_pivot": 3650, "longueur": 1400, "ecart": 600,
            "periode": 150, "phases": (0.0, 0.5, 0.0)}
PLATEFORMES = {"y": 2400, "x": (2450, 2950), "z": (-1600, -1000)}
FILET = (-2400, 2400, -2000, -600, 450)          # x0, x1, z0, z1, y
POTEAU_MAT = (-2700, -850)
# L'homme-canon : le canon (dans le puits d'une estrade) et trois cerceaux enflammés en l'air, à
# passer d'un seul tir ; l'étoile apparaît sur le podium de Monsieur Loyal.
CANON = (2300, 400, 2000)                         # x, y de l'estrade, z
CANON_YAW0 = 0x8000                              # le canon regarde d'abord le nord (les trapèzes)
TIR = {"pitch": 0x1400, "vers": (-4700, -1300), "images": (10, 27, 44)}   # le bon réglage (secret !)
R_CERCEAU = 260
PODIUM = (0, 0, 300, 250)                        # x, z, hauteur, rayon


def s16_angle(a):
    return a * 2 * math.pi / 65536


def trajectoire_canon(pitch, yaw, n):
    """Les positions de Mario après un tir (comme le jeu : act_in_cannon puis act_shot_from_cannon)."""
    cx, cy, cz = CANON
    p, y = s16_angle(pitch), s16_angle(yaw)
    pos = [cx + 120 * math.cos(p) * math.sin(y), cy + 10 + 120 * math.sin(p), cz + 120 * math.cos(p) * math.cos(y)]
    vh, vy = 100 * math.cos(p), 100 * math.sin(p)
    res = [tuple(pos)]
    for _ in range(n):
        pos = [pos[0] + vh * math.sin(y), pos[1] + vy, pos[2] + vh * math.cos(y)]
        vy = max(-75, vy - 1)
        res.append(tuple(pos))
    return res


def cerceaux():
    yaw = int(round(math.atan2(TIR["vers"][0], TIR["vers"][1]) * 65536 / (2 * math.pi))) & 0xFFFF
    traj = trajectoire_canon(TIR["pitch"], yaw, max(TIR["images"]))
    d = (math.sin(s16_angle(yaw)), 0, math.cos(s16_angle(yaw)))
    return [(int(traj[k][0]), int(traj[k][1] + 60), int(traj[k][2])) for k in TIR["images"]], d, yaw


def cylindre_dedans(cx, cz, r, y0, y1, n, texs, r1=None):
    """Mur rond (ou toit conique si r1) vu de l'intérieur : faces tournées vers le centre."""
    r1 = r if r1 is None else r1
    p0, p1 = polygone(cx, cz, r, n), polygone(cx, cz, r1, n)
    pente = (r - r1) / max(1, (y1 - y0))
    q = []
    for i in range(n):
        a0, b0, a1, b1 = p0[i], p0[(i + 1) % n], p1[i], p1[(i + 1) % n]
        coins = [(a0[0], y0, a0[1]), (b0[0], y0, b0[1]), (b1[0], y1, b1[1]), (a1[0], y1, a1[1])]
        ang = math.pi / n + 2 * math.pi * (i + 0.5) / n
        q.append(_quad_uv(coins, texs[i % len(texs)], vers=(-math.cos(ang), -pente, -math.sin(ang))))
    return q


def zone_chapiteau():
    z = Zone(2, spawn=(0, 0, 3100, 180), noeud_test=0x0A, warps_defaut=False,
             musique="SEQ_EVENT_MERRY_GO_ROUND", terrain="TERRAIN_GRASS",
             ambiante=(0x60, 0x4C, 0x58), diffuse=(0xFF, 0xD8, 0xB8))
    n = numero("LEVEL_FETE")
    z.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x1E, WARP_NO_CHECKPOINT)," % n,      # (vrai niveau : le Lua
                "WARP_NODE(0xF1, %s, 0x01, 0x1F, WARP_NO_CHECKPOINT)," % n]      # renvoie à la mairie)
    R_, HM, HP = TENTE["r"], TENTE["mur"], TENTE["pointe"]
    toiles = (F("toile_rouge"), F("toile_bleue"))
    # la tente : sol de sciure, la piste (damier) et sa bordure, les murs et le toit de toile
    z.quads += dalles(-R_ - 200, R_ + 200, -R_ - 200, R_ + 200, 0, F("sciure"), pas=1600)
    z.quads += disque_decal(0, 0, 2150, F("damier"), n=24)
    barriere_ronde(z, 0, 0, 2200, (0, 3100), largeur=900)
    z.quads += cylindre_dedans(0, 0, R_, 0, HM, 24, toiles)
    z.quads += cylindre_dedans(0, 0, R_, HM, HP, 24, toiles, r1=150)
    z.quads += non_solide(prisme(0, 0, 150, HP - 20, HP, R("or"), n=8, dessous=True))
    # la sortie : le rideau du sud (Lua : on sort en marchant dedans)
    ap = int(R_ * math.cos(math.pi / 24))
    for q in rect("z", ap - 4, -300, 300, 0, 700, (0, 0, -1), F("toile_rouge")):
        q.sombre, q.solide = True, False
        z.quads.append(q)
    DONNEES["sortie_chapiteau"] = (0, ap, 300)
    # des guirlandes d'ampoules du mât central (décor) vers le haut des murs
    for i in range(12):
        a = 2 * math.pi * i / 12
        z.quads += non_solide(poutre((0, HP - 400, 0), (int((R_ - 150) * math.cos(a)), HM - 50, int((R_ - 150) * math.sin(a))),
                                     14, F("ampoules")))

    # --- le grand numéro de trapèze ---
    T, P = TRAPEZES, PLATEFORMES
    zt, yp = T["z"], P["y"]
    for sx in (-1, 1):
        x0, x1 = (P["x"][0], P["x"][1]) if sx > 0 else (-P["x"][1], -P["x"][0])
        z.quads += bloc(x0, x1, yp - 80, yp, P["z"][0], P["z"][1], F("bois_peint"), dessous=True,
                        tex_cote=F("ampoules"))
        mx0 = x1 - 120 if sx > 0 else x0
        z.quads += bloc(mx0, mx0 + 120, 0, T["y_pivot"] + 60, zt - 60, zt + 60, F("metal"))     # le mât
        # des haubans (décor) du mât jusqu'au sol
        for dz in (-700, 700):
            z.quads += non_solide(poutre((mx0 + 60, T["y_pivot"], zt), (mx0 + 60 - sx * 600, 0, zt + dz), 16, R("pied")))
    # la loge de l'étoile (plateforme est) : murs au nord, au sud et à l'est, un toit pointu ; ouverte
    # seulement vers les trapèzes
    x0, x1 = P["x"]
    za, zb = P["z"]
    z.quads += bloc(x0, x1, yp, yp + 450, za - 40, za, F("toile_bleue"))
    z.quads += bloc(x0, x1, yp, yp + 450, zb, zb + 40, F("toile_bleue"))
    z.quads += bloc(x1 - 120, x1, yp, yp + 450, za, zb, F("toile_bleue"))
    z.quads += V.pyramide(x0 - 40, x1 + 40, za - 80, zb + 80, yp + 450, 500, F("toile_rouge"), dessous=True)
    ligne_pieces(z, (x0 + 80, yp + 60, (za + zb) // 2), (x1 - 200, yp + 60, (za + zb) // 2), 3)    # (la loge : des pièces)
    DONNEES["loge"] = (x0, x1, za, zb, yp)
    # la poutre des trapèzes, d'un mât à l'autre
    z.quads += non_solide(bloc(-P["x"][1], P["x"][1], T["y_pivot"], T["y_pivot"] + 60, zt - 30, zt + 30, F("metal")))
    DONNEES["trapezes"] = T
    # 1. le trapèze : l'étoile flotte tout en haut, au bout de la course du trapèze du milieu. Les
    # trapèzes ne bougent qu'après le bon tir du canon (Lua) ; il faut alors sauter de la barre au
    # moment où elle est au plus haut, côté loge.
    a_max = math.asin(T["ecart"] / T["longueur"])
    xe = int(T["pivots"][1] + T["longueur"] * math.sin(a_max))
    ye = int(T["y_pivot"] - T["longueur"] * math.cos(a_max))
    etoile(z, 0, xe, ye + 320, zt)
    # le poteau pour monter au mât ouest
    px, pz = POTEAU_MAT
    z.quads += non_solide(bloc(px - 30, px + 30, 0, yp + 100, pz - 30, pz + 30, F("metal")))
    z.objets.append(obj("MODEL_NONE", px, 0, pz, "bhvPoleGrabbing", ((yp + 100) // 10) << 16))
    # le filet de sécurité (il fait rebondir, Lua) et ses piquets
    fx0, fx1, fz0, fz1, fy = FILET
    z.quads += bloc(fx0, fx1, fy - 20, fy, fz0, fz1, F("filet"), dessous=True, surface="SURFACE_NOISE_DEFAULT",
                    tex_cote=F("metal"))
    for (x, zz) in ((fx0, fz0), (fx1, fz0), (fx0, fz1), (fx1, fz1), (0, fz0), (0, fz1)):
        z.quads += bloc(x - 30, x + 30, 0, fy - 20, zz - 30, zz + 30, F("metal"))
    DONNEES["filet"] = FILET
    for x in (-1500, -500, 500, 1500):
        piece_j(z, x, fy + 260, zt)
    for k in range(3):
        piece_j(z, -P["x"][1] + 120 + k * 150, yp + 60, zt)
    toad(z, -2200, 0, -300, 167, 225, "toad_trapeze")

    # --- l'homme-canon ---
    cx, cy, cz = CANON
    h, t = 350, 150
    z.quads += bloc(cx - h, cx + h, 0, cy, cz - h, cz - t, F("bois_peint"), tex_cote=F("ampoules"))
    z.quads += bloc(cx - h, cx + h, 0, cy, cz + t, cz + h, F("bois_peint"), tex_cote=F("ampoules"))
    z.quads += bloc(cx - h, cx - t, 0, cy, cz - t, cz + t, F("bois_peint"), tex_cote=F("ampoules"))
    z.quads += bloc(cx + t, cx + h, 0, cy, cz - t, cz + t, F("bois_peint"), tex_cote=F("ampoules"))
    z.quads += bloc(cx - h - 220, cx - h, 0, 260, cz - 250, cz + 250, F("bois_peint"))      # deux marches
    z.quads += bloc(cx - h - 440, cx - h - 220, 0, 130, cz - 250, cz + 250, F("bois_peint"))
    z.objets.append(obj("E_MODEL_CANNON_BASE", cx, cy, cz, "bhvCannon", (CANON_YAW0 >> 8) << 16, 180))
    for (dx, dz) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        piece_j(z, cx + dx * 250, cy + 60, cz + dz * 250)
    centres, d, yaw = cerceaux()
    perp = (-d[2], 0, d[0])
    for k, (hx, hy, hz) in enumerate(centres):
        pts = []
        for i in range(16):
            a = 2 * math.pi * i / 16
            pts.append((hx + R_CERCEAU * math.cos(a) * perp[0], hy + R_CERCEAU * math.sin(a), hz + R_CERCEAU * math.cos(a) * perp[2]))
        for i in range(16):
            z.quads += non_solide(poutre(pts[i], pts[(i + 1) % 16], 36, R("or")))
        z.quads += non_solide(poutre((hx, hy + R_CERCEAU, hz), (hx, HM + 600, hz), 10, R("pied")))   # le câble
        for i in range(0, 16, 2):                                    # les flammes (elles brûlent !)
            x_, y_, z_ = pts[i]
            z.objets.append(obj("E_MODEL_RED_FLAME", int(x_), int(y_), int(z_), "bhvFlame"))
    DONNEES["canon"] = {"pos": CANON, "cerceaux": centres, "normale": d, "rayon": R_CERCEAU - 60,
                        "solution": (TIR["pitch"], yaw)}          # (pour les tests)
    # le podium de Monsieur Loyal (l'étoile y apparaît) et Monsieur Loyal lui-même
    px, pz, ph, pr = PODIUM
    z.quads += prisme(px, pz, pr, 0, ph, F("toile_rouge"), cote=F("ampoules"), n=12)
    z.quads += prisme(px, pz, pr + 60, 0, 60, R("or"), n=12)
    toad(z, px + 420, 0, pz + 250, 106, 200, "toad_loyal")
    cercle_pieces(z, px, 60, pz, 650, 8)
    return z


# ---------------------------------------------------------------------------
# Les acteurs : roue, nacelle, manège, cheval, palet, taupe, wagon
# ---------------------------------------------------------------------------
def acteurs_fete():
    r = ROUE["rayon"]
    q = []
    n = 24
    for x in (-260, 260):
        for i in range(n):                                          # la jante (anneau plat, deux faces)
            a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
            pts = [(x, int((r + 40) * math.sin(a0)), int((r + 40) * math.cos(a0))),
                   (x, int((r + 40) * math.sin(a1)), int((r + 40) * math.cos(a1))),
                   (x, int((r - 40) * math.sin(a1)), int((r - 40) * math.cos(a1))),
                   (x, int((r - 40) * math.sin(a0)), int((r - 40) * math.cos(a0)))]
            q += G._deux_faces(pts, "act_f_metal", (1, 0, 0))
        for k in range(ROUE["n"] * 2):                              # les rayons
            a = 2 * math.pi * k / (ROUE["n"] * 2)
            q += poutre((x, 0, 0), (x, int(r * math.sin(a)), int(r * math.cos(a))), 30, "act_f_metal")
    for k in range(ROUE["n"]):                                      # les ampoules aux bouts des rayons
        a = 2 * math.pi * k / ROUE["n"]
        y_, z_ = int(r * math.sin(a)), int(r * math.cos(a))
        q += non_solide(bloc(-300, 300, y_ - 40, y_ + 40, z_ - 40, z_ + 40, "act_f_ampoules"))
    q += non_solide(bloc(-300, 300, -120, 120, -120, 120, "act_f_ampoules"))
    acteur("grande_roue", q, rayon=2400)
    # la nacelle : un plancher (collision), un dossier et un petit toit (décor), la tige
    q = bloc(-210, 210, -40, 0, -180, 180, "act_f_bois_peint", dessous=True)
    q += non_solide(bloc(-210, 210, 0, 160, -180, -150, "act_f_toile_rouge"))
    q += non_solide(bloc(-12, 12, 160, NACELLE, -12, 12, "act_f_metal"))
    # l'axe traverse les deux jantes (en x = ±260) : la nacelle est bien accrochée à la roue
    q += non_solide(bloc(-290, 290, NACELLE - 20, NACELLE + 20, -20, 20, "act_f_metal"))
    for x in (-290, 290):
        q += non_solide(bloc(x - 15, x + 15, NACELLE - 35, NACELLE + 35, -35, 35, "act_f_metal"))
    acteur("nacelle", q, rayon=500)
    # le manège : plateau, colonne, toit pointu (tout tourne, tout porte Mario)
    M = MANEGE
    q = prisme(0, 0, M["r_plateau"], 0, 80, "act_f_damier", cote="act_f_ampoules", n=16, dessous=True)
    q += prisme(0, 0, 260, 80, 1180, "act_f_ampoules", n=12)
    q += tronc(0, 0, 900, 120, 1180, 1730, "act_f_toile_rouge", n=16, dedans=True)
    q += prisme(0, 0, 120, 1730, 1790, "act_r_or", n=8, dessous=True)
    # les barres dorées des chevaux : fixées au plateau et à une couronne de rayons sous la pointe
    # du toit (les chevaux glissent le long ; trop haut pour que Mario s'y cogne)
    r_ch, HB = M["r_chevaux"], 1640
    for k in range(M["n"]):
        a = 2 * math.pi * k / M["n"] + 120 / r_ch              # un peu devant la selle
        bx, bz = int(r_ch * math.sin(a)), int(r_ch * math.cos(a))
        q += non_solide(bloc(bx - 15, bx + 15, 80, HB + 40, bz - 15, bz + 15, "act_r_or"))
        q += non_solide(poutre((int(280 * math.sin(a)), HB + 20, int(280 * math.cos(a))), (bx, HB + 20, bz), 30, "act_r_or"))
    acteur("manege", q, rayon=1800)
    # le cheval de bois : une selle (collision), un corps, une tête (la barre est sur le manège)
    q = bloc(-80, 80, -50, 0, -170, 170, "act_f_toile_bleue", dessous=True)
    q += non_solide(bloc(-70, 70, -200, -50, -200, 200, "act_r_pied"))
    q += non_solide(bloc(-60, 60, -60, 150, 170, 290, "act_r_pied"))
    acteur("cheval_bois", q, rayon=900)
    # le palet du marteau de force
    acteur("palet", non_solide(bloc(-70, 70, -30, 30, -10, 60, "act_f_toile_rouge", dessous=True)), rayon=300)
    # la taupe : corps brun, museau rose
    q = non_solide(prisme(0, 0, 90, -170, 0, "act_r_ecorce", n=10, dessous=False))
    q += non_solide(prisme(0, 0, 70, 0, 40, "act_r_ecorce", n=10))
    q += non_solide(bloc(-25, 25, -60, -20, 80, 120, "act_f_toile_rouge"))
    acteur("taupe", q, rayon=300)
    # le wagon des montagnes russes
    q = bloc(-160, 160, -50, 0, -230, 230, "act_f_bois_peint", dessous=True)
    q += non_solide(bloc(-160, 160, 0, 90, 200, 230, "act_f_toile_rouge"))
    q += non_solide(bloc(-160, 160, 0, 90, -230, -200, "act_f_toile_rouge"))
    q += non_solide(bloc(-175, -160, 0, 90, -230, 230, "act_f_toile_rouge"))
    q += non_solide(bloc(160, 175, 0, 90, -230, 230, "act_f_toile_rouge"))
    q += non_solide(bloc(-120, 120, -110, -50, -200, 200, "act_f_metal"))
    acteur("wagon", q, rayon=600)
    # le trapèze : la barre où l'on se pose (elle reste à plat) et ses deux cordes (elles penchent avec
    # le balancement : leur origine est au pivot, en haut)
    q = bloc(-150, 150, -40, 0, -260, 260, "act_f_bois_peint", dessous=True, tex_cote="act_f_toile_rouge")
    acteur("trapeze", q, rayon=500)
    L = TRAPEZES["longueur"]
    q = []
    for zz in (-240, 240):
        q += non_solide(bloc(-10, 10, -L, 0, zz - 10, zz + 10, "act_r_pied"))
    acteur("trapeze_cordes", q, rayon=L + 200)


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
    lignes = ["-- Généré par outils/aventure_fete.py : ne pas modifier à la main.",
              "-- Positions de la Fête Foraine utiles au Lua (village_fete.lua).",
              "FETE_DONNEES = {"]
    for k in sorted(DONNEES):
        lignes.append("    %s = %s," % (k, lua(DONNEES[k])))
    lignes.append("    etoiles = {")
    for idx in sorted(ETOILES):
        lignes.append("        [%d] = %s," % (idx, lua(ETOILES[idx])))
    lignes.append("    },")
    lignes.append("}")
    G._ecrire(os.path.join(G.DOSSIER_MOD, "donnees_fete.lua"), "\n".join(lignes) + "\n")


def fete():
    ETOILES.clear()
    DONNEES.clear()
    z, z2 = zone_fete()
    z.quads = decouper(z.quads)
    z2.quads = decouper(z2.quads)
    ecrire_niveau("fete", "LEVEL_FETE", [z, z2])
    acteurs_fete()
    ecrire_donnees()
    print("La Fête Foraine : %d + %d (chapiteau) pièces jaunes, %d rouges, %d étoiles (+ les 100 pièces)" %
          (sum(1 for o in z.objets if "YELLOW_COIN" in o), sum(1 for o in z2.objets if "YELLOW_COIN" in o),
           sum(1 for o in z.objets if "RED_COIN" in o), len(ETOILES)))


if __name__ == "__main__":
    fete()
