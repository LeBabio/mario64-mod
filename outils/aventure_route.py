#!/usr/bin/env python3
"""
La Grand-Route : le niveau 1 de l'aventure (voir docs/aventure_conception.md).

Appelé par generer_salle.py (qui garde les outils de géométrie). Le niveau a trois zones :
  1. la Grand-Route elle-même (dehors, ~36 000 de long, du sud au nord) :
     le Relais, les Champs, les Gorges, la Forêt des Murmures, la Tour de guet, le Col ;
  2. la salle de l'auberge « Au Champignon Doré » (avec le tableau du Verger Volant) ;
  3. le Verger Volant (le petit niveau du tableau).
Les positions utiles à main.lua / suite_aventure.lua (étoiles, quêtes, plateformes) sont écrites
dans route_donnees.lua, à la racine du mod.

Repère : le nord est vers les z négatifs (le portail de la route du château est au sud).
"""

import math
import os
import random

import generer_salle as G
from generer_salle import (Quad, Zone, rect, bloc, prisme, polygone, piece, obj, vide_mortel, relief, _quad_uv,
                           _deux_faces, plan_incline, pan_epais, rampe, pignon, surface_trouee, dalles, ecrire_niveau,
                           ecrire_acteur, relier, numero, _uv_decale, _normale, TEX)

# ---------------------------------------------------------------------------
# Textures de la route (outils/dessiner_textures.py, préfixe r_)
# ---------------------------------------------------------------------------
TEXTURES_ROUTE = ["herbe", "chemin", "paves", "ble", "chaume", "tuiles", "crepi", "colombage", "grange", "bois",
                  "ecorce", "feuillage", "champignon", "pied", "falaise", "pierre", "toile", "foin", "or"]
for _n in TEXTURES_ROUTE:
    G.TEXTURES_PERSO["r_" + _n] = ("levels/route/r_%s.rgba16" % _n, 64, 64)
    G.TAILLES_TEX["r_" + _n] = (64, 64)
for _n in ("bois", "toile", "or", "pierre"):
    G.TAILLES_TEX["act_r_" + _n] = (64, 64)


def acteur(nom, quads, rayon=600):
    """Écrit un acteur de la route : ses textures (act_r_*) sont copiées dans son dossier."""
    import shutil
    dossier = os.path.join(G.DOSSIER_MOD, "actors", nom)
    os.makedirs(dossier, exist_ok=True)
    for t in sorted({q.texture for q in quads if q.texture.startswith("act_r_")}):
        base = t[len("act_"):]
        shutil.copyfile(os.path.join(G.DOSSIER_MOD, "levels", "route", base + ".rgba16.png"),
                        os.path.join(dossier, base + ".rgba16.png"))
        G.TEXTURES_ACTEURS[t] = (nom, base + ".rgba16", 64, 64)
    ecrire_acteur(nom, quads, rayon)
# Le tableau de l'auberge (outils/peindre_tableaux.py)
for _i in range(4):
    G.TEXTURES_PERSO["tableau_verger_%d" % _i] = ("levels/route/tableau_verger_%d.rgba16" % _i, 64, 64)
    G.TAILLES_TEX["tableau_verger_%d" % _i] = (64, 64)

G.NUMEROS["LEVEL_ROUTE"] = 58


def R(nom):
    return "r_" + nom


# Sol rebondissant des champignons (même type que les gelées des Collines Sucrées)
SOL_REBOND = "SURFACE_NOISE_DEFAULT"
SOL_TERRE = "SURFACE_DEFAULT"

# ---------------------------------------------------------------------------
# Le plan général de la zone 1
# ---------------------------------------------------------------------------
XV = 6000                 # demi-largeur de la vallée ; au-delà, les crêtes
XB = 8000                 # bord de la carte
Z_SUD, Z_NORD = 15500, -21400
ARRIVEE = (0, 0, 13800)
PORTAIL_SUD = 14600       # l'arche du retour vers la route du château
TUNNEL_SUD = 15100        # derrière l'arche, une courte tranchée finit sur ce tunnel (le passage)
TRANCHEE_X = 500          # demi-largeur de la tranchée
GORGE = (-2800, -1200)    # z nord, z sud des gorges
FOND_GORGE = -2700
RIVIERE_Y = -2400
TERRASSES = [(-15500, 600), (-17000, 1200), (-18500, 1800)]   # (z du mur, hauteur du dessus)
REMPART_Z = -21000
COLLINE_TOUR = (-3000, -13000, 2600, 700)                     # x, z, rayon, hauteur
TOUR = (-3600, -2400, -13600, -12400)                         # x0, x1, z0, z1
TOUR_HAUT = 700 + 3300
# La rivière de la cascade : elle sort de la montagne à l'est (une source voûtée), file vers l'ouest
# puis tourne vers le sud et tombe dans les gorges. De la vraie eau, dans un lit de pierre.
RIV_X = 4100              # axe du bras nord-sud (celui de la cascade)
RIV_Z = -4600             # axe du bras est-ouest
RIV_L = 250               # demi-largeur du lit
RIV_EAU = 120             # surface de l'eau (le fond est à 0)
RIV_BORD = 170            # hauteur des murets
SOURCE_X = 5450           # la source, au pied de la montagne (son arche va jusqu'à x = 5990)

# Le chemin (du sud au nord) : il reste à plat (y = 0) sauf sur les rampes du col.
CHEMIN = [(0, 14400), (0, 12500), (250, 9500), (-200, 6500), (300, 3500), (0, 600), (0, -1200),
          (0, -2800), (250, -4200), (-500, -6200), (300, -8200), (-300, -10200), (500, -11800),
          (1600, -13200), (2000, -14600), (2000, -15100)]
LARGEUR_CHEMIN = 520

# Zones plates (pas de bosses) : x0, x1, z0, z1
PLATS = [(-3200, 3000, 8800, 15500),          # le relais
         (-6000, 6000, -3800, -200),          # bords des gorges
         (-4600, -1200, -400, 2400),          # la ferme
         (1800, 6000, 800, 4200),             # la grange et le silo
         (900, 6000, 3800, 8600),             # le champ de l'est et le moulin
         (-6000, -800, 1800, 7200),           # le champ de l'ouest
         (2000, 5800, -10000, -6000),         # la clairière du Roi Goomba
         (3000, 6000, -5600, -2800),          # la rivière de la cascade
         (-6000, 6000, -21500, -14200)]       # le col


def _dist_segment(px, pz, a, b):
    ax, az = a
    bx, bz = b
    dx, dz = bx - ax, bz - az
    l2 = dx * dx + dz * dz
    t = 0 if l2 == 0 else max(0, min(1, ((px - ax) * dx + (pz - az) * dz) / l2))
    return math.hypot(px - ax - t * dx, pz - az - t * dz)


def dist_chemin(x, z):
    return min(_dist_segment(x, z, a, b) for a, b in zip(CHEMIN, CHEMIN[1:]))


def panneau(x, y, zz, recul=900):
    """Un panneau en bois au bord du chemin, tourné vers celui qui arrive : son devant (qui regarde
    vers +z à l'angle 0) vise le point du chemin situé `recul` avant lui, en venant du sud."""
    best = None
    cumul = 0.0
    for a, b in zip(CHEMIN, CHEMIN[1:]):
        l = math.dist(a, b)
        t = 0 if l == 0 else max(0, min(1, ((x - a[0]) * (b[0] - a[0]) + (zz - a[1]) * (b[1] - a[1])) / (l * l)))
        d = math.hypot(x - a[0] - t * (b[0] - a[0]), zz - a[1] - t * (b[1] - a[1]))
        if best is None or d < best[0]:
            best = (d, cumul + t * l)
        cumul += l
    cible = max(0.0, best[1] - recul)
    cumul = 0.0
    for a, b in zip(CHEMIN, CHEMIN[1:]):
        l = math.dist(a, b)
        if cumul + l >= cible:
            t = (cible - cumul) / l if l else 0
            px, pz = a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])
            break
        cumul += l
    angle = int(round(math.degrees(math.atan2(px - x, pz - zz)))) % 360
    return obj("E_MODEL_WOODEN_SIGNPOST", x, y, zz, "bhvStaticObject", 0, angle)


def _lisse(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def base_col(z):
    """Hauteur des terrasses du col à cette latitude (pour le pied des crêtes)."""
    h = 0
    for (zm, y) in TERRASSES:
        if z < zm:
            h = y
    return h


def hauteur(x, z):
    """Hauteur du terrain de la zone 1."""
    ax = abs(x)
    h = 0.0
    # Les bosses, loin du chemin et des constructions
    plat = 0.0
    for (x0, x1, z0, z1) in PLATS:
        dx = max(x0 - x, 0, x - x1)
        dz = max(z0 - z, 0, z - z1)
        plat = max(plat, 1 - _lisse(math.hypot(dx, dz) / 700.0))
    loin = _lisse((dist_chemin(x, z) - 700) / 900.0)
    h += 150 * math.sin(x / 1100.0 + 0.5) * math.sin(z / 1300.0) * loin * (1 - plat)
    h = max(h, 0.0) if ax < XV else h
    # La colline de la tour
    cx, cz, r, hc = COLLINE_TOUR
    d = math.hypot(x - cx, z - cz)
    if d < r:
        h = max(h, hc * _lisse((r - d) / (r - 1100)))
    # Les crêtes de part et d'autre de la vallée, et derrière le portail au sud
    pied = base_col(z)
    if ax > XV:
        t = (ax - XV) / (XB - XV)
        h = pied + (4200 - pied) * _lisse(t) + 300 * _lisse(t) * math.sin(z / 900.0) * math.cos(x / 700.0)
    if z > PORTAIL_SUD + 100:
        t = (z - PORTAIL_SUD - 100) / (Z_SUD - PORTAIL_SUD - 100)
        h = max(h, 3600 * _lisse(t))
    return h


# ---------------------------------------------------------------------------
# Petits éléments
# ---------------------------------------------------------------------------

def non_solide(quads):
    for q in quads:
        q.solide = False
    return quads


def cylindre(cx, cz, r, y0, y1, tex, n=16, dedans=True, dehors=True, epaisseur=40, porte=None, h_porte=300):
    """Mur cylindrique (silo, puits) : faces extérieures et intérieures, dessus du mur.
    porte : numéro d'un pan percé en bas (h_porte de haut) pour entrer et sortir."""
    q = []
    ri = r - epaisseur
    po, pi_ = polygone(cx, cz, r, n), polygone(cx, cz, ri, n)
    for i in range(n):
        ang = math.pi / n + 2 * math.pi * (i + 0.5) / n
        bas = y0 + h_porte if i == porte else y0
        for (pts, sens) in ((po, 1), (pi_, -1)):
            if (sens > 0 and not dehors) or (sens < 0 and not dedans):
                continue
            a, b = pts[i], pts[(i + 1) % n]
            q.append(_quad_uv([(a[0], bas, a[1]), (b[0], bas, b[1]), (b[0], y1, b[1]), (a[0], y1, a[1])], tex,
                              normale=(sens * math.cos(ang), 0, sens * math.sin(ang))))
        if i == porte:
            a, b, c_, d_ = po[i], po[(i + 1) % n], pi_[(i + 1) % n], pi_[i]
            q.append(Quad([(a[0], bas, a[1]), (b[0], bas, b[1]), (c_[0], bas, c_[1]), (d_[0], bas, d_[1])], (0, -1, 0), tex))
            # les deux tableaux de la porte, tournés vers l'ouverture
            for (e, f, g) in ((a, d_, b), (b, c_, a)):
                q.append(_quad_uv([(e[0], y0, e[1]), (f[0], y0, f[1]), (f[0], bas, f[1]), (e[0], bas, e[1])], tex,
                                  vers=(g[0] - e[0], 0, g[1] - e[1])))
    if dedans:
        pts = pi_
        # le haut du mur (on peut marcher dessus)
        po = polygone(cx, cz, r, n)
        for i in range(n):
            a, b, c_, d_ = po[i], po[(i + 1) % n], pts[(i + 1) % n], pts[i]
            q.append(Quad([(a[0], y1, a[1]), (b[0], y1, b[1]), (c_[0], y1, c_[1]), (d_[0], y1, d_[1])], (0, 1, 0), tex))
    return q


def toit_deux_pans(x0, x1, z0, z1, y, haut, tex, mur, faite="x", debord=80):
    """Toit à deux pans au-dessus d'un bâtiment (faîte selon x ou z), pignons compris.
    On peut marcher dessus (pente douce) ; dessous dessiné."""
    q = []
    d = debord
    E = 16                       # épaisseur du toit (pan_epais)

    def egout(demi):
        # hauteur du bas du pan pour que son dessous passe juste sur le haut des murs (sinon un jour
        # entre le mur et le toit, ou le mur qui perce le toit)
        k = d / (demi + d)
        return int(round((y + E - (y + haut) * k) / (1 - k)))
    if faite == "x":
        zc = (z0 + z1) // 2
        ye = egout(zc - z0)
        for (za, zb, ya, yb) in ((z0 - d, zc, ye, y + haut), (zc, z1 + d, y + haut, ye)):
            q += pan_epais(x0 - d, x1 + d, za, zb, ya, yb, "z", tex)
        q += pignon(x0, z0, z1, y, y + haut, -1, mur) + pignon(x1, z0, z1, y, y + haut, 1, mur)
    else:
        xc = (x0 + x1) // 2
        ye = egout(xc - x0)
        for (xa, xb, ya, yb) in ((x0 - d, xc, ye, y + haut), (xc, x1 + d, y + haut, ye)):
            q += pan_epais(xa, xb, z0 - d, z1 + d, ya, yb, "x", tex)
        for (zz, nz) in ((z0, -1), (z1, 1)):
            q.append(_quad_uv([(x0, y, zz), (x1, y, zz), (xc, y + haut, zz), (xc, y + haut, zz)], mur, normale=(0, 0, nz)))
    return q


def fenetre(axe, fixe, n, u, y, larg=140, haut=160):
    """Fenêtre sombre posée juste devant un mur."""
    eps = 2 * (n[0] + n[2])
    f = fixe + eps
    if axe == "x":
        pts = [(f, y, u - larg // 2), (f, y, u + larg // 2), (f, y + haut, u + larg // 2), (f, y + haut, u - larg // 2)]
    else:
        pts = [(u - larg // 2, y, f), (u + larg // 2, y, f), (u + larg // 2, y + haut, f), (u - larg // 2, y + haut, f)]
    return [Quad(pts, n, R("bois"), solide=False, sombre=True)]


def maison(x0, x1, z0, z1, h, toit_h, mur, toit, faite="x", portes=(), fenetres=True):
    """Maison pleine (on ne rentre pas) : murs, toit à deux pans, porte(s) et fenêtres sombres.
    portes : liste de côtés ("N", "S", "E", "O") où dessiner une porte (décor)."""
    q = bloc(x0, x1, 0, h, z0, z1, mur)[1:]
    q += toit_deux_pans(x0, x1, z0, z1, h, toit_h, toit, mur, faite)
    xm, zm = (x0 + x1) // 2, (z0 + z1) // 2
    for c in portes:
        if c == "S":
            q += fenetre("z", z1, (0, 0, 1), xm, 0, 160, 260)
        elif c == "N":
            q += fenetre("z", z0, (0, 0, -1), xm, 0, 160, 260)
        elif c == "E":
            q += fenetre("x", x1, (1, 0, 0), zm, 0, 160, 260)
        else:
            q += fenetre("x", x0, (-1, 0, 0), zm, 0, 160, 260)
    if fenetres:
        for (axe, fixe, n, a, b) in (("z", z1, (0, 0, 1), x0, x1), ("z", z0, (0, 0, -1), x0, x1),
                                     ("x", x1, (1, 0, 0), z0, z1), ("x", x0, (-1, 0, 0), z0, z1)):
            for u in (a + (b - a) // 4, b - (b - a) // 4):
                q += fenetre(axe, fixe, n, u, h - 300 if h > 500 else 160)
    return q


def arbre_geant(cx, cz, r, h, R_, epais=180):
    """Arbre géant de la forêt : tronc à 10 pans, couronne plate (on marche dessus)."""
    q = prisme(cx, cz, r, -20, h, R("ecorce"), n=10)[5:]
    q += prisme(cx, cz, R_, h, h + epais, R("feuillage"), n=14, dessous=True)
    # quelques grosses racines
    for k in range(5):
        a = k * 2 * math.pi / 5 + 0.4
        rx, rz = cx + int((r + 60) * math.cos(a)), cz + int((r + 60) * math.sin(a))
        q += bloc(rx - 70, rx + 70, 0, 120, rz - 70, rz + 70, R("ecorce"))
    return q


def champignon(cx, cz, y_pied, haut, rayon, rebond=True):
    """Champignon rouge à pois blancs : pied crème, chapeau (rebondissant)."""
    q = non_solide(prisme(cx, cz, max(60, rayon // 3), y_pied, haut - 60, R("pied"), n=8)[4:])
    q += bloc(cx - 40, cx + 40, y_pied, haut - 60, cz - 40, cz + 40, R("pied"))[1:]
    chapeau = prisme(cx, cz, rayon, haut - 60, haut, R("champignon"), n=12, dessous=True,
                     surface=SOL_REBOND if rebond else "SURFACE_DEFAULT")
    return q + chapeau


def piquets(x0, z0, x1, z1, pas=400, h=150):
    """Clôture de piquets et de lisses le long d'un segment."""
    q = []
    l = math.hypot(x1 - x0, z1 - z0)
    n = max(1, int(l // pas))
    for i in range(n + 1):
        x, z = x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n
        q += bloc(int(x) - 18, int(x) + 18, 0, h, int(z) - 18, int(z) + 18, R("bois"))
    # lisse (dessin) et, le long de la clôture, un mur invisible de toute sa hauteur : Mario ne passe
    # plus entre les piquets (il peut toujours sauter par-dessus)
    if x0 == x1:
        q += non_solide(bloc(x0 - 8, x0 + 8, h - 50, h - 25, min(z0, z1), max(z0, z1), R("bois")))
        mur = bloc(x0 - 20, x0 + 20, 0, h, min(z0, z1), max(z0, z1), R("bois"))
    else:
        q += non_solide(bloc(min(x0, x1), max(x0, x1), h - 50, h - 25, z0 - 8, z0 + 8, R("bois")))
        mur = bloc(min(x0, x1), max(x0, x1), 0, h, z0 - 20, z0 + 20, R("bois"))
    for qq in mur:
        qq.visible = False
    return q + mur


def ruban_chemin(points, largeur, y=0, tex=None, pas=300):
    """Le chemin peint sur le sol (sans collision : le terrain porte Mario). Il est posé exactement à
    la hauteur du sol, en décalque (LAYER_OPAQUE_DECAL) : il ne clignote pas, même de loin."""
    tex = tex or R("chemin")
    q = []
    for (a, b) in zip(points, points[1:]):
        ax, az = a
        bx, bz = b
        l = math.hypot(bx - ax, bz - az)
        if l == 0:
            continue
        ux, uz = (bx - ax) / l, (bz - az) / l
        nx, nz = -uz * largeur / 2, ux * largeur / 2
        n = max(1, int(l // pas))
        for i in range(n):
            t0, t1 = i / n, (i + 1) / n
            p0 = (ax + (bx - ax) * t0, az + (bz - az) * t0)
            p1 = (ax + (bx - ax) * t1, az + (bz - az) * t1)
            pts = [(int(p0[0] - nx), y, int(p0[1] - nz)), (int(p0[0] + nx), y, int(p0[1] + nz)),
                   (int(p1[0] + nx), y, int(p1[1] + nz)), (int(p1[0] - nx), y, int(p1[1] - nz))]
            ref = (int(p0[0]) // 512 * 512, int(p0[1]) // 512 * 512)
            qq = Quad(pts, (0, 1, 0), tex, uv=_uv_decale(pts, (0, 1, 0), *ref), solide=False)
            q.append(qq)
        # un disque au coude pour que les morceaux se raccordent
        for (cx, cz) in (b,):
            pts = polygone(cx, cz, largeur // 2, 8)
            for i in range(0, 8, 2):
                p = [(cx, y, cz)] + [(pts[(i + k) % 8][0], y, pts[(i + k) % 8][1]) for k in range(3)]
                ref = (cx // 512 * 512, cz // 512 * 512)
                q.append(Quad(p, (0, 1, 0), tex, uv=_uv_decale(p, (0, 1, 0), *ref), solide=False))
    for qq in q:
        qq.decal = True
    return q


def pieces_ligne(z, a, b, n, y=60):
    """n pièces jaunes alignées de a à b (points (x, z) ; hauteur au-dessus du terrain)."""
    for i in range(n):
        t = i / max(1, n - 1)
        x, zz = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
        z.objets.append(obj("E_MODEL_YELLOW_COIN", int(x), int(hauteur(x, zz) + y), int(zz), "bhvYellowCoin"))


def pieces_cercle(z, cx, cy, cz, r=200, n=8):
    for k in range(n):
        a = k * 2 * math.pi / n
        z.objets.append(obj("E_MODEL_YELLOW_COIN", int(cx + r * math.cos(a)), cy, int(cz + r * math.sin(a)), "bhvYellowCoin"))


# Les étoiles de la route : index (premier octet du paramètre) -> nom. Le cours et le numéro de
# sauvegarde sont dans suite_aventure.lua (places libres de la sauvegarde).
ETOILES = {}          # index -> (x, y, z) : étoiles posées dans le niveau
DONNEES = {}          # positions exportées vers route_donnees.lua


def etoile(z, idx, x, y, zz):
    ETOILES[idx] = (x, y, zz)
    z.objets.append(obj("E_MODEL_STAR", x, y, zz, "bhvStar", idx << 24))


# ---------------------------------------------------------------------------
# Zone 1 : la Grand-Route
# ---------------------------------------------------------------------------

def terrain(z):
    xs = sorted(set(range(-XB, XB + 1, 500)) | {-XV, XV})
    zs = sorted(set(range(Z_NORD, Z_SUD + 1, 500)) | {GORGE[0], GORGE[1], Z_SUD, Z_NORD} |
                {t[0] for t in TERRASSES}, reverse=True)

    def garder(cx, cz):
        if abs(cx) < XV and GORGE[0] < cz < GORGE[1]:
            return False                                   # les gorges
        if abs(cx) < XV and cz < TERRASSES[0][0]:
            return False                                   # sous les terrasses du col
        if abs(cx) < TRANCHEE_X and PORTAIL_SUD < cz < TUNNEL_SUD:
            return False                                   # la tranchée derrière l'arche du sud
        return True
    z.quads += relief(xs, zs, hauteur, garder, R("herbe"), raide=R("falaise"), seuil=0.62)
    # Murs invisibles au bord de la carte (au-dessus des crêtes)
    for (pts, n) in ((((-XB, -500, Z_NORD), (-XB, -500, Z_SUD), (-XB, 9000, Z_SUD), (-XB, 9000, Z_NORD)), (1, 0, 0)),
                     (((XB, -500, Z_NORD), (XB, -500, Z_SUD), (XB, 9000, Z_SUD), (XB, 9000, Z_NORD)), (-1, 0, 0)),
                     (((-XB, -500, Z_SUD), (XB, -500, Z_SUD), (XB, 9000, Z_SUD), (-XB, 9000, Z_SUD)), (0, 0, -1)),
                     (((-XB, -500, Z_NORD), (XB, -500, Z_NORD), (XB, 9000, Z_NORD), (-XB, 9000, Z_NORD)), (0, 0, 1))):
        z.quads.append(Quad(list(pts), n, R("herbe"), visible=False))
    # Le chemin
    z.quads += ruban_chemin(CHEMIN[:7], LARGEUR_CHEMIN)
    z.quads += ruban_chemin(CHEMIN[7:], LARGEUR_CHEMIN)


def relais(z):
    """Le Relais : l'arche du retour, l'auberge « Au Champignon Doré », l'écurie, le puits."""
    P, B_ = R("pierre"), R("bois")
    # L'arche du retour vers la route du château (le passage est un warp : voir suite_aventure.lua)
    for x in (-460, 300):
        z.quads += bloc(x, x + 160, 0, 700, PORTAIL_SUD - 100, PORTAIL_SUD + 100, P)
    z.quads += bloc(-500, 500, 700, 820, PORTAIL_SUD - 120, PORTAIL_SUD + 120, P, dessous=True)
    # Derrière l'arche, une tranchée dans la colline mène au tunnel (le passage : on y entre,
    # on se retrouve devant le tunnel de la route du château). Plus de voile noir qu'on contourne.
    TX, TZ, F = TRANCHEE_X, TUNNEL_SUD, R("falaise")
    z.quads += dalles(-TX, TX, PORTAIL_SUD, TZ, 0, R("paves"), pas=500)
    for sens in (-1, 1):                     # les parois (jusqu'aux noeuds du relief)
        x = sens * TX
        h1 = max(2, int(round(hauteur(x, TZ))))
        pts = [(x, 0, PORTAIL_SUD), (x, 0, TZ), (x, h1, TZ), (x, 1, PORTAIL_SUD)]
        z.quads.append(Quad(pts, (-sens, 0, 0), F))
    MUR, OX, OH = 1100, 240, 600
    z.quads += surface_trouee("z", TZ, -TX, TX, 0, MUR, (0, 0, -1), P, [(-OX, OX, 0, OH)])
    for (xa, xb) in ((-TX, 0), (0, TX)):     # au-dessus du mur, la colline
        ha, hb = int(round(hauteur(xa, TZ))), int(round(hauteur(xb, TZ)))
        if max(ha, hb) > MUR:
            z.quads.append(Quad([(xb, MUR, TZ), (xa, MUR, TZ), (xa, max(ha, MUR + 1), TZ), (xb, max(hb, MUR + 1), TZ)], (0, 0, -1), F))
    z.quads += bloc(-TX - 20, TX + 20, MUR, MUR + 50, TZ - 60, TZ, P, dessous=True)       # corniche
    for x in (-OX - 100, OX):                                                          # jambages
        z.quads += bloc(x, x + 100, 0, OH, TZ - 40, TZ, B_)
    z.quads += bloc(-OX - 100, OX + 100, OH, OH + 100, TZ - 40, TZ, B_, dessous=True)  # linteau de bois
    tunnel = G._niche("S", TZ, -OX, OX, 0, P, R("paves"), hauteur=OH, profondeur=380)
    for qq in tunnel:
        qq.sombre = True
    z.quads += tunnel
    DONNEES["portail_sud"] = (0, TUNNEL_SUD + 150)       # on passe en entrant dans le tunnel
    # La cour pavée devant l'auberge
    z.quads += non_solide(dalles(-800, 800, 9600, 12400, 0, R("paves"), pas=800))     # décalque (voir zone_route)
    # L'auberge (colombages, toit de tuiles, cheminée). Porte à l'est -> zone 2.
    AX0, AX1, AZ0, AZ1 = -2800, -800, 9800, 11800
    q = maison(AX0, AX1, AZ0, AZ1, 1100, 650, R("colombage"), R("tuiles"), faite="z", portes=())
    zp = (AZ0 + AZ1) // 2
    # le mur est est refait avec l'ouverture de la porte (vers la zone 2) et sa niche
    q = [qq for qq in q if not (qq.normale == (1, 0, 0) and all(c[0] == AX1 for c in qq.coins))]
    q += surface_trouee("x", AX1, AZ0, AZ1, 0, 1100, (1, 0, 0), R("colombage"),
                        [(zp - G.OUVERTURE_L // 2, zp + G.OUVERTURE_L // 2, 0, G.OUVERTURE_H)])
    niche = G._niche("O", AX1, zp - G.OUVERTURE_L // 2, zp + G.OUVERTURE_L // 2, 0, R("bois"), R("bois"))
    for qq in niche:
        qq.sombre = True
    q += niche
    for u in (AZ0 + 500, AZ1 - 500):
        q += fenetre("x", AX1, (1, 0, 0), u, 800)
    z.quads += q
    z.quads += bloc(-2500, -2250, 1300, 2100, 10200, 10450, P)          # cheminée
    z.porte("O", zp, 0, AX1, 0x0B, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)
    # enseigne : un champignon doré au-dessus de la porte
    z.quads += non_solide(bloc(AX1, AX1 + 220, 520, 540, zp - 15, zp + 15, B_))
    z.quads += non_solide(prisme(AX1 + 200, zp, 70, 380, 500, R("or"), n=8, dessous=True))
    # L'écurie : appentis ouvert, poteaux, mangeoires, bottes de foin (on monte sur le toit)
    EX0, EX1, EZ0, EZ1 = 900, 2500, 10100, 11500
    # le toit monte de 600 (avant) à 760 (fond) : le mur du fond et les poteaux vont jusque dans son
    # épaisseur (avant, un jour de 130 sous le toit au fond : le toit semblait flotter)
    z.quads += bloc(EX0, EX1, 0, 740, EZ1 - 80, EZ1, B_)                  # mur du fond
    for x in range(EX0, EX1 + 1, 400):
        z.quads += bloc(x - 30, x + 30, 0, 600, EZ0 - 30, EZ0 + 30, B_)        # jusque dans le toit
    z.quads += pan_epais(EX0 - 60, EX1 + 60, EZ0 - 120, EZ1 + 40, 600, 760, "z", R("chaume"), faite=False)
    for (x, y0, y1) in ((1150, 0, 160), (1500, 0, 160), (1500, 160, 320), (2200, 0, 160)):
        z.quads += bloc(x - 160, x + 160, y0, y1, 10700, 11000, R("foin"))
    # Le puits
    z.quads += cylindre(1000, 12800, 220, 0, 160, P, n=10, epaisseur=50)
    # l'eau : le même polygone que l'intérieur du puits (un carré dépassait par les côtés)
    pi_ = polygone(1000, 12800, 220 - 50, 10)
    for i in range(10):
        a, b = pi_[i], pi_[(i + 1) % 10]
        z.quads += non_solide([Quad([(a[0], 40, a[1]), (b[0], 40, b[1]), (1000, 40, 12800), (1000, 40, 12800)], (0, 1, 0), TEX["eau"])])
    # le toit : deux poteaux jusqu'au faîte, une poutre faîtière, deux pans épais (plus de pignons
    # plats d'une seule face, qui disparaissaient vus de dessous)
    for x in (790, 1170):
        z.quads += bloc(x, x + 40, 160, 640, 12780, 12820, B_)
    z.quads += bloc(760, 1240, 600, 640, 12780, 12820, B_, dessous=True)
    z.quads += pan_epais(740, 1260, 12560, 12800, 520, 670, "z", R("tuiles"), ep=24)
    z.quads += pan_epais(740, 1260, 12800, 13040, 670, 520, "z", R("tuiles"), ep=24)
    # Clôtures le long du chemin
    z.quads += piquets(-700, 12600, -700, 14200) + piquets(700, 13200, 700, 14200)
    z.objets += [
        panneau(420, 0, 13300),
        obj("E_MODEL_TOAD", 600, 0, 11000, "bhvToadMessage", 137 << 24, 270),      # le Toad de la course
        obj("E_MODEL_BUBBLY_TREE", -1600, 0, 13300, "bhvTree"),
        obj("E_MODEL_BUBBLY_TREE", 2300, 0, 12800, "bhvTree"),
        obj("E_MODEL_BUBBLY_TREE", -3200, 0, 9000, "bhvTree"),
        obj("E_MODEL_BUBBLY_TREE", 2800, 0, 9400, "bhvTree"),
    ]
    # Le départ de la course contre la montre : une dalle ronde avec un fanion, à côté du Toad
    # (devant l'écurie, pas sous son mur du fond)
    DX, DZ = 450, 11850
    z.quads += prisme(DX, DZ, 150, 0, 24, R("paves"), n=10)
    z.objets.append(obj("E_MODEL_KOOPA_FLAG", DX + 170, 24, DZ, "bhvKoopaFlag"))
    DONNEES["depart_course"] = (DX, 24, DZ)
    DONNEES["panneau_relais"] = (420, 13300)
    DONNEES["toad_course"] = (600, 11000)
    # pièces : une sur chaque botte de foin, couronne autour du puits, toit de l'écurie
    pieces_cercle(z, 1000, 240, 12800, 320, 8)
    for x in (1300, 1700, 2100):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, 820, 10800, "bhvYellowCoin"))
    z.objets.append(obj("E_MODEL_RED_COIN", 1900, 860, 11300, "bhvRedCoin"))     # pièce rouge 1 : toit de l'écurie
    return (AX1, zp)


def champs(z):
    """Les Champs : blé, ferme, grange, silo, épouvantail, moulin."""
    # Champs de blé : on y entre (pas de collision), les épis cachent Mario.
    for (x0, x1, z0, z1) in ((-5600, -900, 2000, 6800), (900, 3700, 4600, 7800), (-5600, -2600, -800, 1400)):
        for xa in range(x0, x1, 900):
            for za in range(z0, z1, 900):
                xb, zb = min(x1, xa + 900), min(z1, za + 900)
                z.quads += non_solide(bloc(xa, xb, 0, 170, za, zb, R("ble"))[1:] + rect("y", 170, xa, xb, za, zb, (0, 1, 0), R("ble")))
    # La ferme (colombages et chaume), le fermier devant
    z.quads += maison(-4200, -2700, 300, 1500, 650, 500, R("colombage"), R("chaume"), faite="x", portes=("E",))
    # La cheminée, contre le pignon ouest (dehors) ; une perche à côté : on y grimpe, puis on saute
    # sur la cheminée (comme le mât du silo)
    z.quads += bloc(-4440, -4200, 0, 1500, 780, 1020, R("pierre"))                   # cheminée
    for qq in bloc(-4600, -4560, 0, 1400, 880, 920, R("bois")):
        qq.solide = False
        z.quads.append(qq)
    z.objets.append(obj("MODEL_NONE", -4580, 0, 900, "bhvPoleGrabbing", (1400 // 10) << 16))
    DONNEES["epi_cheminee"] = (-4320, 1560, 900)
    z.objets.append(obj("E_MODEL_TOAD", -2300, 0, 900, "bhvToadMessage", 133 << 24, 90))   # le fermier (pas 76/82/83 : ces Toads-là donnent une étoile)
    DONNEES["fermier"] = (-2300, 0, 900)
    # La grange rouge : faîte selon z, on monte sur le toit par les bottes de foin
    GX0, GX1, GZ0, GZ1 = 2600, 4200, 1400, 3600
    z.quads += maison(GX0, GX1, GZ0, GZ1, 800, 600, R("grange"), R("bois"), faite="z", portes=("O",), fenetres=False)
    for (x, y0, y1, zz) in ((2350, 0, 200, 2000), (2350, 200, 400, 2300), (2350, 400, 600, 2600)):
        z.quads += bloc(x - 160, x + 160, y0, y1, zz - 150, zz + 150, R("foin"))
    DONNEES["epi_grange"] = (3400, 1480, 3300)
    # Le silo : on y monte par le mât (poteau), on saute dedans ; une petite porte en bas pour sortir.
    SX, SZ, SR, SH = 5000, 1600, 420, 1800
    q = cylindre(SX, SZ, SR, 0, SH, R("pierre"), n=12, epaisseur=50, porte=3, h_porte=260)    # porte au sud
    z.quads += q
    z.quads += prisme(SX, SZ, SR - 50, 0, 10, R("foin"), n=12)[:6]
    for qq in bloc(SX - SR - 70, SX - SR - 30, 0, SH, SZ - 20, SZ + 20, R("bois")):
        qq.solide = False
        z.quads.append(qq)
    z.objets.append(obj("MODEL_NONE", SX - SR - 50, 0, SZ, "bhvPoleGrabbing", (SH // 10) << 16))
    DONNEES["epi_silo"] = (SX, 80, SZ)
    # L'épouvantail, au milieu du champ de l'ouest
    EPX, EPZ = -3600, 4300
    z.quads += bloc(EPX - 25, EPX + 25, 0, 520, EPZ - 25, EPZ + 25, R("bois"))
    z.quads += bloc(EPX - 260, EPX + 260, 380, 420, EPZ - 20, EPZ + 20, R("bois"))
    z.quads += non_solide(bloc(EPX - 70, EPX + 70, 420, 560, EPZ - 50, EPZ + 50, R("foin")))
    z.quads += non_solide(prisme(EPX, EPZ, 150, 560, 580, R("chaume"), n=8, dessous=True) +
                          prisme(EPX, EPZ, 80, 580, 680, R("chaume"), n=8))
    DONNEES["epi_epouvantail"] = (EPX, 60, EPZ + 120)
    DONNEES["epi_ecurie"] = (1500, 380, 10850)
    # Le moulin à vent : tour de pierre (trois étages qui rétrécissent), galerie en haut, toit en pointe.
    MX, MZ = 5200, 6000
    z.quads += prisme(MX, MZ, 560, 0, 800, R("crepi"), n=12)
    z.quads += prisme(MX, MZ, 500, 800, 1500, R("crepi"), n=12)
    z.quads += prisme(MX, MZ, 440, 1500, 2200, R("crepi"), n=12)
    z.quads += prisme(MX, MZ, 640, 2200, 2240, R("bois"), n=12, dessous=True)        # la galerie
    for k in range(12):
        a = 2 * math.pi * k / 12
        px, pz = MX + int(610 * math.cos(a)), MZ + int(610 * math.sin(a))
        z.quads += bloc(px - 15, px + 15, 2240, 2380, pz - 15, pz + 15, R("bois"))
    # le toit conique (6 pans), non praticable
    pts = polygone(MX, MZ, 470, 6)
    for i in range(6):
        a, b = pts[i], pts[(i + 1) % 6]
        mx, mz = (a[0] + b[0]) / 2 - MX, (a[1] + b[1]) / 2 - MZ
        z.quads.append(_quad_uv([(a[0], 2240, a[1]), (b[0], 2240, b[1]), (MX, 2900, MZ), (MX, 2900, MZ)], R("chaume"),
                                vers=(mx, 300, mz)))
    z.quads.append(Quad([(MX - 30, 2900, MZ - 30), (MX + 30, 2900, MZ - 30), (MX + 30, 2900, MZ + 30), (MX - 30, 2900, MZ + 30)],
                        (0, 1, 0), R("chaume"), visible=False))
    for (y, r) in ((200, 560), (900, 500), (1600, 440)):
        z.quads += fenetre("z", MZ + int(math.ceil(r * math.cos(math.pi / 12))) + 4, (0, 0, 1), MX, y, 120, 180)
    # l'axe des ailes, côté ouest (vers le chemin) ; les ailes et les planches sont posées par le Lua
    MOYEU = (MX - 560, 1700, MZ)
    z.quads += bloc(MX - 600, MX - 420, 1640, 1760, MZ - 60, MZ + 60, R("bois"))
    DONNEES["moulin"] = {"moyeu": MOYEU, "rayon": 1150, "periode": 660}
    # une botte de foin pour attraper la planche du bas
    z.quads += bloc(MX - 900, MX - 600, 0, 250, MZ + 300, MZ + 600, R("foin"))
    etoile(z, 0, MX + 560, 2400, MZ)                     # 1. le sommet du moulin (galerie, côté est)
    # Mips n'existe pas ici : à la place, des Goombas et des Koopas gardent les champs.
    z.objets += [
        obj("E_MODEL_GOOMBA", -1800, 0, 5000, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", -4400, 0, 3000, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", 2000, 0, 6200, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", 1600, 0, 2200, "bhvGoomba", 0x00010000),
        obj("E_MODEL_GOOMBA", -1500, 0, 200, "bhvGoomba"),
        obj("E_MODEL_KOOPA_WITH_SHELL", 1500, 0, 8200, "bhvKoopa", 0x00010000),
        obj("E_MODEL_BUBBLY_TREE", -5800, int(hauteur(-5800, 8200)), 8200, "bhvTree"),
        obj("E_MODEL_BUBBLY_TREE", 4600, 0, 8200, "bhvTree"),
        obj("E_MODEL_BUBBLY_TREE", -1200, 0, -600, "bhvTree"),
        obj("E_MODEL_BUBBLY_TREE", 1500, 0, 600, "bhvTree"),
        panneau(-500, 0, 1400),
    ]
    DONNEES["panneau_ferme"] = (-500, 1400)
    # pièces : sur le toit de la grange, au sommet du silo, dans le blé
    pieces_ligne(z, (3400, 1600), (3400, 3400), 5, 1460)
    pieces_cercle(z, SX, SH + 60, SZ, 330, 8)
    # rouge 2 : au bout du bras de l'épouvantail (on la voit du chemin, au-dessus du blé ; un double saut)
    z.objets.append(obj("E_MODEL_RED_COIN", -3600 + 220, 480, 4300, "bhvRedCoin"))
    z.objets.append(obj("E_MODEL_RED_COIN", MX - 560 - 220, 1700 + 1150 + 140, MZ, "bhvRedCoin"))   # rouge 3 : en haut des ailes
    return MOYEU


def riviere(z):
    """La rivière qui alimente la cascade : vraie eau (on y nage), lit et murets de pierre."""
    P, L, GN = R("pierre"), RIV_L, GORGE[0]
    E = 70                                                        # épaisseur des murets
    # le bras est-ouest (de la source au coude) et le bras nord-sud (du coude à la cascade)
    bras = [(RIV_X - L, SOURCE_X, RIV_Z - L, RIV_Z + L), (RIV_X - L, RIV_X + L, RIV_Z - L, GN)]
    for (x0, x1, z0, z1) in bras:
        z.quads += rect("y", 0, x0, x1, z0, z1, (0, 1, 0), TEX["roche_jeu"])      # le lit (décalque)
        for ny in (1, -1):
            z.quads.append(Quad([(x0, RIV_EAU, z0), (x1, RIV_EAU, z0), (x1, RIV_EAU, z1), (x0, RIV_EAU, z1)],
                                (0, ny, 0), TEX["eau"], solide=False, transparent=True))
        z.eaux.append((x0, z0, x1, z1, RIV_EAU))
    # les murets : nord du bras est-ouest (avec le coude), sud du bras est-ouest, ouest et est du bras nord-sud
    z.quads += bloc(RIV_X - L - E, SOURCE_X, 0, RIV_BORD, RIV_Z - L - E, RIV_Z - L, P, dessous=True)
    z.quads += bloc(RIV_X + L + E, SOURCE_X, 0, RIV_BORD, RIV_Z + L, RIV_Z + L + E, P, dessous=True)
    z.quads += bloc(RIV_X - L - E, RIV_X - L, 0, RIV_BORD, RIV_Z - L, GN, P, dessous=True)
    z.quads += bloc(RIV_X + L, RIV_X + L + E, 0, RIV_BORD, RIV_Z + L, GN, P, dessous=True)
    # la source : une arche de pierre au pied de la montagne, d'où sort l'eau (fond sombre)
    # (tout reste avant x = 6000 : au-delà, le relief de la montagne passe avant nos sols dans le moteur)
    SX, FX = SOURCE_X, 5990
    z.quads += bloc(SX, FX, 0, 700, RIV_Z - L - 200, RIV_Z - L, P)
    z.quads += bloc(SX, FX, 0, 700, RIV_Z + L, RIV_Z + L + 200, P)
    z.quads += bloc(SX, FX, 380, 700, RIV_Z - L, RIV_Z + L, P, dessous=True)
    z.quads += bloc(SX - 40, FX, 700, 760, RIV_Z - L - 240, RIV_Z + L + 240, P, dessous=True)
    z.quads += rect("x", SX + 220, RIV_Z - L, RIV_Z + L, 0, 380, (-1, 0, 0), P)       # le fond (solide)
    for qq in rect("x", SX + 218, RIV_Z - L, RIV_Z + L, 0, 380, (-1, 0, 0), P):
        qq.sombre, qq.solide = True, False
        z.quads.append(qq)
    z.quads += rect("y", 0, SX, SX + 220, RIV_Z - L, RIV_Z + L, (0, 1, 0), TEX["roche_jeu"])
    for ny in (1, -1):
        z.quads.append(Quad([(SX, RIV_EAU, RIV_Z - L), (SX + 220, RIV_EAU, RIV_Z - L), (SX + 220, RIV_EAU, RIV_Z + L),
                             (SX, RIV_EAU, RIV_Z + L)], (0, ny, 0), TEX["eau"], solide=False, transparent=True))
    z.eaux.append((SX, RIV_Z - L, SX + 220, RIV_Z + L, RIV_EAU))
    z.quads += prisme(SX - 250, RIV_Z - L - 450, 160, 0, 140, P, n=7)    # un rocher près de la source


def gorges(z):
    """Les Gorges : murs à pic, torrent au fond (on y meurt), pont de pierre, pont suspendu,
    corniches jusqu'à la cascade et sa grotte."""
    GN, GS = GORGE
    F, P = R("falaise"), R("pierre")
    # Murs des gorges ; le mur nord est percé par la grotte de la cascade, le mur est par le
    # tunnel où s'engouffre le torrent
    TROU = (3850, 4350, -1000, -650)
    TUN = (GN + 300, GS - 300, FOND_GORGE, RIVIERE_Y + 450)        # z0, z1, y0, y1 du tunnel du torrent
    TL = 900                                                        # longueur du tunnel
    z.quads += surface_trouee("z", GN, -XV, XV, FOND_GORGE, 0, (0, 0, 1), F, [TROU])
    z.quads += surface_trouee("z", GS, -XV, XV, FOND_GORGE, 0, (0, 0, -1), F, [])
    z.quads += rect("x", -XV, GN, GS, FOND_GORGE, 0, (1, 0, 0), F)
    z.quads += surface_trouee("x", XV, GN, GS, FOND_GORGE, 0, (-1, 0, 0), F, [TUN])
    # Le torrent : un vrai cours d'eau (on y nage), au lit de roche ; le courant file vers l'est
    z.quads += rect("y", FOND_GORGE, -XV, XV, GN, GS, (0, 1, 0), TEX["roche_jeu"])
    z.quads += rect("y", FOND_GORGE, XV, XV + TL, TUN[0], TUN[1], (0, 1, 0), TEX["roche_jeu"])
    for ny in (1, -1):
        for (xa, xb, za, zb) in ((-XV, XV, GN, GS), (XV, XV + TL, TUN[0], TUN[1])):
            z.quads.append(Quad([(xa, RIVIERE_Y, za), (xb, RIVIERE_Y, za), (xb, RIVIERE_Y, zb), (xa, RIVIERE_Y, zb)],
                                (0, ny, 0), TEX["eau"], solide=False, transparent=True))
    z.eaux.append((-XV, GN, XV + TL, GS, RIVIERE_Y))
    # Le tunnel du torrent : il plonge dans le noir (le courant y ramène Mario au relais)
    tz0, tz1, ty0, ty1 = TUN
    z.quads += rect("z", tz0, XV, XV + TL, ty0, ty1, (0, 0, 1), F)
    z.quads += rect("z", tz1, XV, XV + TL, ty0, ty1, (0, 0, -1), F)
    z.quads += rect("y", ty1, XV, XV + TL, tz0, tz1, (0, -1, 0), F)
    for qq in rect("x", XV + TL, tz0, tz1, ty0, ty1, (-1, 0, 0), F):
        qq.sombre = True
        z.quads.append(qq)
    for qq in rect("x", XV + 450, tz0, tz1, ty0, ty1, (-1, 0, 0), F):      # le fond paraît noir
        qq.sombre, qq.solide = True, False
        z.quads.append(qq)
    z.quads += bloc(XV - 60, XV, ty1, ty1 + 90, tz0 - 60, tz1 + 60, P, dessous=True)   # une arche de pierre
    DONNEES["torrent"] = {"zn": GN, "zs": GS, "y": RIVIERE_Y, "x_fin": XV + 250,
                          "retour": (SOURCE_X + 110, 40, RIV_Z)}     # dans l'eau, sous l'arche de la source
    # Le pont de pierre du chemin (parapets ; une brèche au nord-est pour descendre aux corniches)
    z.quads += bloc(-350, 350, -100, 0, GN, GS, R("paves"), tex_cote=P, dessous=True)
    z.quads += bloc(-350, -290, 0, 130, GN, GS, P)
    z.quads += bloc(290, 350, 0, 130, GN + 260, GS, P)
    for zc in (-1700, -2300):
        z.quads += bloc(-240, 240, FOND_GORGE, -100, zc - 120, zc + 120, P)
    # Une seule planche de bois, sous la cascade, devant la grotte : il faut descendre la cascade
    # (se laisser tomber du bord) pour l'atteindre. Plus de corniches ni de pièces qui montrent le chemin.
    for (x0, x1, y) in ((3750, 4450, -1000),):
        z.quads += bloc(x0, x1, y - 60, y, GN, GN + 280, R("bois"), dessous=True)
        for x in (x0 + 40, x1 - 40):                       # jambes de force
            z.quads += non_solide(bloc(x - 15, x + 15, y - 300, y - 60, GN, GN + 30, R("bois")))
    # La cascade : la rivière sort de la montagne à l'est, coule vers l'ouest puis vers le sud dans
    # un lit de pierre, et bascule par-dessus le bord (une lèvre arrondie) en deux voiles devant la grotte
    riviere(z)
    CX0, CX1 = RIV_X - RIV_L, RIV_X + RIV_L
    LEVRE = [(RIV_EAU, GN), (RIV_EAU - 70, GN + 110), (-120, GN + 210), (-260, GN + 260)]
    for (ya, za), (yb, zb) in zip(LEVRE, LEVRE[1:]):
        for qq in _deux_faces([(CX0, yb, zb), (CX1, yb, zb), (CX1, ya, za), (CX0, ya, za)], TEX["eau"], (0, 1, 1)):
            qq.transparent = 200
            z.quads.append(qq)
    for (dz, dx, alpha) in ((260, 0, 180), (300, 60, 120)):
        for qq in _deux_faces([(CX0 + dx, RIVIERE_Y, GN + dz), (CX1 - dx, RIVIERE_Y, GN + dz),
                               (CX1 - dx, -260, GN + dz), (CX0 + dx, -260, GN + dz)], TEX["eau"], (0, 0, 1)):
            qq.transparent = alpha
            z.quads.append(qq)
    # La grotte derrière la cascade : tunnel puis salle avec un bassin profond (étoile au fond)
    TX0, TX1, TY0, TY1 = TROU
    z.quads += rect("y", TY0, TX0, TX1, -3600, GN, (0, 1, 0), F)
    z.quads += rect("y", TY1, TX0, TX1, -3600, GN, (0, -1, 0), F)
    z.quads += rect("x", TX0, -3600, GN, TY0, TY1, (1, 0, 0), F)
    z.quads += rect("x", TX1, -3600, GN, TY0, TY1, (-1, 0, 0), F)
    BASSIN = (3800, 4800, -5000, -4150)
    CX0, CX1, CZ0, CZ1 = 3300, 5300, -5300, -3600
    z.quads += piece(CX0, CX1, TY0, -200, CZ0, CZ1, ouvertures=[("S", (TX0 + TX1) // 2, TY0, TX1 - TX0, TY1 - TY0, 0)],
                     sol=[BASSIN], tex_sol=F, tex_mur=F, tex_plafond=TEX["roche_jeu"])
    bx0, bx1, bz0, bz1 = BASSIN
    FOND_B = -1950
    z.quads += rect("x", bx0, bz0, bz1, FOND_B, TY0, (1, 0, 0), F) + rect("x", bx1, bz0, bz1, FOND_B, TY0, (-1, 0, 0), F)
    z.quads += rect("z", bz0, bx0, bx1, FOND_B, TY0, (0, 0, 1), F) + rect("z", bz1, bx0, bx1, FOND_B, TY0, (0, 0, -1), F)
    z.quads += rect("y", FOND_B, bx0, bx1, bz0, bz1, (0, 1, 0), TEX["roche_jeu"])
    for ny in (1, -1):
        z.quads.append(Quad([(bx0, TY0 - 60, bz0), (bx1, TY0 - 60, bz0), (bx1, TY0 - 60, bz1), (bx0, TY0 - 60, bz1)],
                            (0, ny, 0), TEX["eau"], solide=False, transparent=True))
    z.eaux.append((bx0, bz0, bx1, bz1, TY0 - 60))
    # un rocher au fond du bassin, l'étoile cachée derrière
    z.quads += bloc(4250, 4650, FOND_B, FOND_B + 350, -4650, -4450, TEX["roche_jeu"])
    etoile(z, 3, 4450, FOND_B + 160, -4850)                # 4. le trésor de la cascade
    for (cx, cz, h) in ((3500, -3800, 500), (5100, -4100, 650), (3450, -5100, 400), (5150, -5150, 550)):
        z.quads += G.cristal_pointe(cx, cz, TY0, 60, h, TEX["cristal"])
    z.objets += [obj("E_MODEL_BUB", 4300, FOND_B + 400, -4400, "bhvBub"),
                 obj("E_MODEL_1UP", 5000, TY0 + 60, -3800, "bhv1Up")]
    for (x, zz) in ((4000, -4300), (4600, -4300), (4000, -4900)):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, FOND_B + 150, zz, "bhvYellowCoin"))
    # Le pont suspendu (à l'ouest) : poteaux fixes ; le tablier qui se balance est posé par le Lua.
    PX = -4500
    for zz in (GS + 40, GN - 40):
        for x in (PX - 190, PX + 150):
            z.quads += bloc(x, x + 40, 0, 320, zz - 20, zz + 20, R("bois"))
    for (zz, za, zb) in ((GS, GS, GS + 300), (GN, GN - 300, GN)):
        z.quads += bloc(PX - 150, PX + 150, 0, 16, za, zb, R("bois"))       # au-dessus de l'herbe
    DONNEES["pont_suspendu"] = (PX, -20, (GN + GS) // 2, GS - GN)
    # La corniche sous le pont (étoile) et les marches pour remonter
    z.quads += bloc(PX - 300, PX + 300, -860, -800, GS - 260, GS, F, dessous=True)
    z.objets.append(obj("E_MODEL_RED_COIN", PX, -720, GS - 130, "bhvRedCoin"))   # rouge 4 : sous le pont suspendu
    for (x0, x1, y) in ((PX - 750, PX - 470, -600), (PX - 1180, PX - 920, -400), (PX - 760, PX - 520, -200)):
        z.quads += bloc(x0, x1, y - 60, y, GS - 230, GS, F, dessous=True)
        z.objets.append(obj("E_MODEL_YELLOW_COIN", (x0 + x1) // 2, y + 60, GS - 115, "bhvYellowCoin"))
    z.objets.append(panneau(420, 0, GS + 300))
    DONNEES["panneau_gorges"] = (420, GS + 300)
    z.objets.append(obj("E_MODEL_TOAD", -620, 0, GS + 400, "bhvToadMessage", 134 << 24, 180))   # le Toad du pont
    DONNEES["cascade_grotte"] = ((TX0 + TX1) // 2, TY0, -3000)
    # La grotte est sous le lit de la rivière : pour le moteur, l'eau d'une boîte descend jusqu'en bas.
    # Le Lua (HOOK_ON_FIND_WATER_LEVEL) enlève la rivière quand Mario est sous son lit, sauf le bassin.
    DONNEES["grotte_eau"] = {"zone": (CX0, CX1, CZ0, GN), "y_max": -150,
                             "bassin": (bx0, bx1, bz0, bz1), "bassin_y": TY0 - 60}


def foret(z):
    """La Forêt des Murmures : arbres géants, champignons rebondissants, cabane, clairière du Roi Goomba."""
    # Les arbres géants : (x, z, rayon du tronc, hauteur de la couronne, rayon de la couronne)
    ARBRES = [(-2500, -4700, 330, 1500, 1050), (-3900, -6500, 420, 2400, 1150), (-2000, -8300, 380, 3000, 950),
              (2600, -4600, 340, 1300, 1000), (-4700, -9900, 360, 1800, 1000), (1900, -11000, 400, 2100, 1100),
              (-5000, -4300, 300, 1100, 850)]
    for (x, zz, r, h, rc) in ARBRES:
        z.quads += arbre_geant(x, zz, r, h, rc)
    # Le chemin de la cabane : champignon -> branche de l'arbre 2 -> champignon -> couronne 2 -> marches -> couronne 3
    z.quads += champignon(-2650, -6000, 0, 380, 280)                                  # M1 (sol)
    z.quads += bloc(-3500, -1950, 1440, 1500, -6600, -6400, R("bois"), dessous=True)   # la branche B1
    z.quads += champignon(-2150, -6500, 1500, 1720, 230)                              # M2 (au bout de la branche)
    # Des marches de la couronne 2 à la couronne 3, toutes en dehors de la couronne 3 (une marche
    # glissée dessous laissait 60 de haut entre elle et la couronne : Mario s'y coinçait)
    (c2x, c2z), (c3x, c3z) = (-3900, -6500), (-2000, -8300)
    ux, uz = c2x - c3x, c2z - c3z
    l = math.hypot(ux, uz)
    for (d, y) in ((1300, 2780), (1090, 2980)):         # deux marches qui ne se chevauchent pas
        mx, mz = int(c3x + ux / l * d), int(c3z + uz / l * d)
        z.quads += bloc(mx - 80, mx + 80, y - 60, y, mz - 80, mz + 80, R("bois"), dessous=True)
    # La cabane dans l'arbre 3 (au sommet : 3000 + épaisseur de la couronne)
    CY = 3000 + 180
    HX, HZ = -2000, -8300
    for (x0, x1, z0, z1) in ((HX - 350, HX + 350, HZ - 350, HZ - 300), (HX - 350, HX - 300, HZ - 300, HZ + 350),
                             (HX + 300, HX + 350, HZ - 300, HZ + 350), (HX - 350, HX - 90, HZ + 300, HZ + 350),
                             (HX + 90, HX + 350, HZ + 300, HZ + 350)):
        z.quads += bloc(x0, x1, CY, CY + 420, z0, z1, R("bois"))
    z.quads += bloc(HX - 90, HX + 90, CY + 280, CY + 420, HZ + 300, HZ + 350, R("bois"))
    z.quads += toit_deux_pans(HX - 350, HX + 350, HZ - 350, HZ + 350, CY + 420, 260, R("chaume"), R("bois"), faite="z")
    etoile(z, 5, HX, CY + 120, HZ - 50)                  # 6. la cabane dans les arbres
    # Champignons rebondissants le long du chemin (pièces au-dessus)
    for (x, zz, h, r) in ((900, -5400, 300, 260), (-1400, -7300, 260, 240), (1100, -9300, 320, 260),
                          (-1000, -10700, 280, 240), (3800, -5600, 300, 250)):
        z.quads += champignon(x, zz, 0, h, r)
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, h + 700, zz, "bhvYellowCoin"))
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, h + 900, zz, "bhvYellowCoin"))
    z.objets.append(obj("E_MODEL_RED_COIN", -3900, 2660, -6500, "bhvRedCoin"))      # rouge 5 : sur la couronne de l'arbre 2 (dessus à 2580)
    z.objets.append(obj("E_MODEL_RED_COIN", 1100, 1500, -9300, "bhvRedCoin"))       # rouge 6 : au-dessus d'un champignon
    # La clairière du Roi Goomba : un anneau de rochers bas (il ne sort pas), des fleurs
    WX, WZ, WR = 3900, -8000, 1500
    pts = polygone(WX, WZ, WR, 20)
    for i, (px, pz) in enumerate(pts):
        if i in (9, 10):                    # l'entrée, côté ouest (vers le chemin)
            continue
        z.quads += bloc(px - 140, px + 140, 0, 160, pz - 140, pz + 140, R("pierre"))
    DONNEES["clairiere"] = (WX, 0, WZ)
    DONNEES["etoile_clairiere"] = (WX, 400, WZ)
    # (le Roi Goomba et sa garde sont posés par le Lua quand Mario entre dans la clairière)
    # Ennemis et décor de la forêt
    z.objets += [
        obj("E_MODEL_PIRANHA_PLANT", -1700, 0, -5300, "bhvPiranhaPlant"),
        obj("E_MODEL_PIRANHA_PLANT", 700, 0, -7400, "bhvPiranhaPlant"),
        obj("E_MODEL_PIRANHA_PLANT", -3000, 0, -9600, "bhvPiranhaPlant"),
        obj("E_MODEL_UKIKI", -3900, 2580, -6900, "bhvUkiki", 0x00010000),
        obj("E_MODEL_GOOMBA", 1400, 0, -6400, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", -900, 0, -9000, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", 1700, 0, -10400, "bhvGoomba", 0x00010000),
        panneau(750, 0, -3600),
    ]
    DONNEES["panneau_foret"] = (750, -3600)
    for (x, zz) in ((-5600, -6000), (4900, -4000), (5000, -10600), (-5500, -11300), (-3200, -11200), (3300, -11800),
                    (1800, -7000), (-800, -4400), (5400, -6300), (2400, -9800), (-5600, -7800), (-1200, -11400)):
        z.objets.append(obj("E_MODEL_BUBBLY_TREE", x, int(hauteur(x, zz)), zz, "bhvTree"))
    # L'étoile des 8 pièces rouges apparaît ici, au bord du chemin (une souche)
    z.quads += prisme(-900, -7000, 160, 0, 140, R("ecorce"), n=8)
    z.objets.append(obj("MODEL_NONE", -900, 300, -7000, "bhvHiddenRedCoinStar", 7 << 24))
    DONNEES["etoile_rouges"] = (-900, 300, -7000)


def tour_de_guet(z):
    """La Tour de guet en ruine, sur sa colline : on l'escalade par l'extérieur."""
    X0, X1, Z0, Z1 = TOUR
    BAS = COLLINE_TOUR[3]
    P = R("pierre")
    EP = 160
    HAUT = TOUR_HAUT
    # Les quatre murs (épais), avec une porte au sud pour sortir si on tombe dedans
    z.quads += bloc(X0, X1, BAS - 40, HAUT, Z0, Z0 + EP, P)
    z.quads += bloc(X0, X0 + EP, BAS - 40, HAUT, Z0 + EP, Z1 - EP, P)
    z.quads += bloc(X1 - EP, X1, BAS - 40, HAUT, Z0 + EP, Z1 - EP, P)
    xm = (X0 + X1) // 2
    z.quads += bloc(X0, xm - 130, BAS - 40, HAUT, Z1 - EP, Z1, P)
    z.quads += bloc(xm + 130, X1, BAS - 40, HAUT, Z1 - EP, Z1, P)
    z.quads += bloc(xm - 130, xm + 130, BAS + 300, HAUT, Z1 - EP, Z1, P, dessous=True)   # au-dessus de la porte
    # le pavé du rez-de-chaussée : une dalle de 12 au-dessus de la colline (au même niveau, l'herbe
    # et le pavé clignotaient)
    z.quads += bloc(X0 + EP, X1 - EP, BAS - 20, BAS + 12, Z0 + EP, Z1 - EP, R("paves"))
    # Le sommet : un plancher, des créneaux dont certains sont tombés
    z.quads += bloc(X0 + EP, X1 - EP, HAUT - 60, HAUT, Z0 + EP, Z1 - EP, R("bois"), dessous=True)
    # Les corniches autour de la tour, en spirale : sud (vers l'est), est (vers le nord),
    # nord (vers l'ouest), ouest (vers le sud). Deux corniches par face, 200 plus haut chacune, avec
    # un vide de 180 entre les deux. La deuxième corniche d'une face continue et fait l'angle de la tour
    # (elle couvre le coin) : de là, la suivante est 200 plus haut, juste à côté, sur la face suivante.
    # Comme avant : la première à 240 au-dessus de la colline, la dernière à 260 sous le sommet.
    faces = [((X0, Z1), (1, 0), (0, 1)), ((X1, Z1), (0, -1), (1, 0)), ((X1, Z0), (-1, 0), (0, -1)), ((X0, Z0), (0, 1), (-1, 0))]
    COTE, PROF = X1 - X0, 220
    y = BAS + 240
    n = 0
    corniches = []
    while y <= HAUT - 260:
        (sx, sz), (dx, dz), (nx, nz) = faces[n % 4]
        for (a, b) in ((60, 520), (700, COTE + PROF)):
            if y > HAUT - 260:
                break
            p0 = (sx + dx * a, sz + dz * a)
            p1 = (sx + dx * b, sz + dz * b)
            p2 = (p0[0] + nx * PROF, p0[1] + nz * PROF)
            x0_, x1_ = min(p0[0], p1[0], p2[0]), max(p0[0], p1[0], p2[0])
            z0_, z1_ = min(p0[1], p1[1], p2[1]), max(p0[1], p1[1], p2[1])
            z.quads += bloc(x0_, x1_, y - 60, y, z0_, z1_, P, dessous=True)
            # le milieu de la partie le long du mur (pour les pièces)
            ca, cb = a, min(b, COTE)
            corniches.append((sx + dx * (ca + cb) // 2 + nx * PROF // 2, y, sz + dz * (ca + cb) // 2 + nz * PROF // 2))
            derniere = (x0_, x1_, z0_, z1_)
            y += 200
        n += 1
    # les créneaux (certains sont tombés) ; aucun au-dessus de la dernière corniche, pour passer
    rnd = random.Random(7)
    lx0, lx1, lz0, lz1 = derniere
    for k in range(0, 1200, 200):
        for (x, zz) in ((X0 + k, Z0), (X0 + k, Z1 - 80), (X0, Z0 + k), (X1 - 80, Z0 + k)):
            garde = rnd.random() < 0.7
            pres = x + 80 > lx0 - 200 and x < lx1 + 200 and zz + 80 > lz0 - 200 and zz < lz1 + 200
            if garde and not pres:
                z.quads += bloc(x, x + 80, HAUT, HAUT + 140, zz, zz + 80, P)
    # Un Chuckya garde le sommet
    z.objets.append(obj("E_MODEL_CHUCKYA", (X0 + X1) // 2 - 250, HAUT, (Z0 + Z1) // 2 - 250, "bhvChuckya"))
    k_rouge = len(corniches) // 2 - 1
    if k_rouge % 3 == 2:
        k_rouge -= 1
    for k, (cx, cy, cz) in enumerate(corniches):
        if k % 3 == 2 and k != k_rouge:
            z.objets.append(obj("E_MODEL_YELLOW_COIN", cx, cy + 60, cz, "bhvYellowCoin"))
    cx, cy, cz = corniches[k_rouge]
    z.objets.append(obj("E_MODEL_RED_COIN", cx, cy + 80, cz, "bhvRedCoin"))       # rouge 7 : sur une corniche (seule)
    # (plus d'étoile fixe au sommet : c'est là qu'apparaît l'étoile de la course, voir suite_aventure.lua)
    DONNEES["etoile_tour"] = ((X0 + X1) // 2, HAUT + 160, (Z0 + Z1) // 2)
    DONNEES["arrivee_course"] = ((X0 + X1) // 2 + 300, HAUT, (Z0 + Z1) // 2 + 300)
    DONNEES["tour"] = {"x0": X0, "x1": X1, "z0": Z0, "z1": Z1, "haut": HAUT}
    # drapeau de la course au sommet
    z.objets.append(obj("E_MODEL_KOOPA_FLAG", (X0 + X1) // 2 + 300, HAUT, (Z0 + Z1) // 2 + 300, "bhvKoopaFlag"))
    # le petit sentier de la colline : quelques pièces
    pieces_ligne(z, (-1200, -12000), (-2000, -12200), 4)
    return corniches


def col(z):
    """Le Col : trois terrasses reliées par des rampes en lacets, Thwomps, rochers qui roulent ;
    au bout, le rempart de Bourg-Champignon et sa grande porte (fermée pour l'instant)."""
    F, H_ = R("falaise"), R("herbe")
    for k, (zm, y) in enumerate(TERRASSES):
        # chaque terrasse s'arrête au pied du mur de la suivante (pas de sols empilés sous les terrasses)
        fin = TERRASSES[k + 1][0] if k + 1 < len(TERRASSES) else REMPART_Z - 400
        z.quads += dalles(-XV, XV, fin, zm, y, H_, pas=1500)
        z.quads += rect("z", zm, -XV, XV, y - 600, y, (0, 0, 1), F)
    # Les rampes, contre chaque mur de terrasse (en lacets : est -> ouest, ouest -> est, est -> ouest)
    RAMPES = [((2600, -1600), TERRASSES[0][0], 0, 600), ((-2600, 1600), TERRASSES[1][0], 600, 1200),
              ((2600, -1600), TERRASSES[2][0], 1200, 1800)]
    DONNEES["rampes"] = []
    for ((xa, xb), zm, ya, yb) in RAMPES:
        z0, z1 = zm, zm + 520
        x0, x1 = sorted((xa, xb))
        y0, y1 = (ya, yb) if xa < xb else (yb, ya)
        z.quads += rampe(x0, x1, z0, z1, y0, y1, "x", R("chemin"), R("pierre"), epaisseur=yb - ya + 40)
        # palier plein au haut de la rampe : on y tourne vers la terrasse sans tomber du bout
        # (avant, la rampe finissait en pointe à l'angle et Mario s'accrochait au rebord)
        px0, px1 = (xb - 400, xb) if xb < xa else (xb, xb + 400)
        z.quads += bloc(px0, px1, ya, yb, z0, z1, R("chemin"), tex_cote=R("pierre"))
        # parapet côté vide
        DONNEES["rampes"].append((xa, ya, xb, yb, (z0 + z1) // 2))
    # Le chemin sur les terrasses (dessin) : du haut de chaque rampe au bas de la suivante
    z.quads += ruban_chemin([(-1600, TERRASSES[0][0] - 300), (-2600, TERRASSES[1][0] + 260)], 520, y=600)
    z.quads += ruban_chemin([(1600, TERRASSES[1][0] - 300), (2600, TERRASSES[2][0] + 260)], 520, y=1200)
    z.quads += ruban_chemin([(-1600, TERRASSES[2][0] - 300), (0, REMPART_Z + 300)], 520, y=1800)
    # Thwomps sur les terrasses, au-dessus du chemin
    z.objets += [obj("E_MODEL_THWOMP", -2100, 600 + 600, -16200, "bhvThwomp"),
                 obj("E_MODEL_THWOMP", 2100, 1200 + 600, -17700, "bhvThwomp"),
                 obj("E_MODEL_THWOMP", -800, 1800 + 600, -19800, "bhvThwomp")]
    # Le rempart de Bourg-Champignon, avec la grande porte et deux tours
    CO, BL = TEX["corniche"], TEX["encadrement"]
    Y0, HR = 1800, 3400
    z.quads += surface_trouee("z", REMPART_Z, -XV, XV, Y0, HR, (0, 0, 1), BL, [(-400, 400, Y0, Y0 + 800)])
    z.quads += rect("y", HR, -XV, XV, REMPART_Z - 400, REMPART_Z, (0, 1, 0), CO)
    for x in range(-XV, XV, 300):
        if abs(x) > 1100:
            z.quads += bloc(x, x + 150, HR, HR + 150, REMPART_Z - 40, REMPART_Z + 60, BL)
    # La grande porte est ouverte : le fond du passage est noir, Mario y entre et arrive au bourg
    # (suite_aventure.lua). Un mur invisible derrière, au cas où.
    for qq in rect("z", REMPART_Z - 260, -400, 400, Y0, Y0 + 800, (0, 0, 1), R("bois")):
        qq.sombre, qq.solide = True, False
        z.quads.append(qq)
    z.quads.append(Quad([(-400, Y0, REMPART_Z - 250), (400, Y0, REMPART_Z - 250), (400, Y0 + 800, REMPART_Z - 250),
                         (-400, Y0 + 800, REMPART_Z - 250)], (0, 0, 1), BL, visible=False))
    # les deux battants, grands ouverts (rabattus contre les tours, côté route)
    for sx in (-1, 1):
        z.quads += bloc(min(sx * 420, sx * 460), max(sx * 420, sx * 460), Y0, Y0 + 800,
                        REMPART_Z + 10, REMPART_Z + 390, R("bois"))
    z.quads += rect("x", -400, REMPART_Z - 260, REMPART_Z, Y0, Y0 + 800, (1, 0, 0), BL)
    z.quads += rect("x", 400, REMPART_Z - 260, REMPART_Z, Y0, Y0 + 800, (-1, 0, 0), BL)
    z.quads += rect("y", Y0 + 800, -400, 400, REMPART_Z - 260, REMPART_Z, (0, -1, 0), BL)
    for xc in (-800, 800):
        z.quads += bloc(xc - 300, xc + 300, Y0, HR + 600, REMPART_Z - 100, REMPART_Z + 400, BL)
        z.quads += bloc(xc - 330, xc + 330, HR + 600, HR + 640, REMPART_Z - 130, REMPART_Z + 430, CO, dessous=True)
        for k in range(4):
            xa = xc - 300 + k * 160
            z.quads += bloc(xa, xa + 90, HR + 640, HR + 760, REMPART_Z + 330, REMPART_Z + 430, BL)
    # entre les tours, au-dessus de la porte : l'étoile du col
    z.quads += bloc(-500, 500, HR, HR + 60, REMPART_Z - 100, REMPART_Z + 400, CO, dessous=True)
    etoile(z, 8, 0, HR + 200, REMPART_Z + 150)            # 9. le col
    # Pour y monter : des consoles de pierre le long du rempart, à l'est (un Thwomp garde le passage)
    for k, y in enumerate((2100, 2400, 2700, 3000, 3300)):
        x = 4800 - k * 520
        z.quads += bloc(x - 160, x + 160, y - 60, y, REMPART_Z, REMPART_Z + 280, CO, tex_cote=BL, dessous=True)
        if k % 2 == 0:
            z.objets.append(obj("E_MODEL_YELLOW_COIN", x, y + 60, REMPART_Z + 140, "bhvYellowCoin"))
    z.objets.append(obj("E_MODEL_RED_COIN", 1600, 1200 + 600 + 400, -17700, "bhvRedCoin"))     # rouge 8 : sous le Thwomp
    # Mur invisible au-dessus du rempart (on ne passe pas de l'autre côté)
    z.quads.append(Quad([(-XB, HR, REMPART_Z - 300), (XB, HR, REMPART_Z - 300), (XB, 9000, REMPART_Z - 300),
                         (-XB, 9000, REMPART_Z - 300)], (0, 0, 1), CO, visible=False))
    # De part et d'autre du rempart, sur les crêtes : un mur invisible du bas jusqu'au ciel, dans le
    # prolongement du rempart (avant, on passait derrière le rempart par la colline, et on tombait hors du niveau)
    for (xa, xb) in ((-XB, -XV), (XV, XB)):
        z.quads.append(Quad([(xa, -500, REMPART_Z), (xb, -500, REMPART_Z), (xb, 9000, REMPART_Z),
                             (xa, 9000, REMPART_Z)], (0, 0, 1), CO, visible=False))
    z.objets.append(panneau(700, Y0, REMPART_Z + 700))
    DONNEES["panneau_porte"] = (700, REMPART_Z + 700)
    z.objets.append(obj("E_MODEL_TOAD", 2600, 0, -14800, "bhvToadMessage", 135 << 24, 200))   # le Toad du col
    DONNEES["porte_village"] = (0, Y0, REMPART_Z)
    # Pièces le long des rampes
    for (xa, ya, xb, yb, zr) in DONNEES["rampes"]:
        for k in range(1, 6):
            t = k / 6
            z.objets.append(obj("E_MODEL_YELLOW_COIN", int(xa + (xb - xa) * t), int(ya + (yb - ya) * t + 60), zr, "bhvYellowCoin"))


def zone_route():
    z = Zone(1, spawn=(ARRIVEE[0], ARRIVEE[1], ARRIVEE[2], 180), noeud_test=0x0A, warps_defaut=False,
             musique="SEQ_LEVEL_GRASS", fond="BACKGROUND_OCEAN_SKY", terrain="TERRAIN_GRASS",
             ambiante=(0x80, 0x80, 0x80), diffuse=(0xFF, 0xFF, 0xF0))
    z.lointain = 32000
    n = numero("LEVEL_ROUTE")
    # Après une chute (ou une mort) : retour au Relais
    z.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n,
                "WARP_NODE(0xF1, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n]
    # Le retour de Bourg-Champignon : devant la grande porte du col, dos au rempart
    z.objets.append(obj("MODEL_NONE", 0, 1800, REMPART_Z + 600, "bhvInstantActiveWarp", 0x0C << 16, 0))
    z.warps.append("WARP_NODE(0x0C, %s, 0x01, 0x0C, WARP_NO_CHECKPOINT)," % n)
    terrain(z)
    porte = relais(z)
    champs(z)
    gorges(z)
    foret(z)
    tour_de_guet(z)
    col(z)
    # Les pièces du chemin (une toutes les ~500 unités, sauf sur le pont)
    for (a, b) in zip(CHEMIN, CHEMIN[1:]):
        l = math.hypot(b[0] - a[0], b[1] - a[1])
        for k in range(1, int(l // 600)):
            t = k * 600 / l
            x, zz = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            if GORGE[0] - 200 < zz < GORGE[1] + 200:
                continue
            z.objets.append(obj("E_MODEL_YELLOW_COIN", int(x), 60, int(zz), "bhvYellowCoin"))
    z.objets.append(obj("E_MODEL_1UP", 0, 60, -14000, "bhv1Up"))
    z.objets.append(obj("E_MODEL_1UP", -5600, int(hauteur(-5600, -3400)) + 60, -3400, "bhv1Up"))
    # Ce qui est posé à plat sur le terrain, à la même hauteur (cour pavée, seuils et sols des niches
    # de porte) : dessiné en décalque, sinon il clignote avec l'herbe.
    herbe = R("herbe")
    for q in z.quads:
        au_dessus_du_vide = all(GORGE[0] <= c[2] <= GORGE[1] for c in q.coins)
        if q.visible and q.texture != herbe and q.normale[1] > 0.99 and all(c[1] == 0 for c in q.coins) \
                and not au_dessus_du_vide:
            q.decal = True
    return z, porte


# ---------------------------------------------------------------------------
# Zone 2 : la salle de l'auberge « Au Champignon Doré »
# ---------------------------------------------------------------------------
TABLEAU_VERGER = {"mur": -900, "centre": 0, "bas": 220, "haut": 580}   # sur le mur nord (z = -900)


def auberge():
    z = Zone(2, spawn=(500, 0, 0, 270), noeud_test=0x09, warps_defaut=False, musique="SEQ_LEVEL_INSIDE_CASTLE",
             ambiante=(0x70, 0x60, 0x50), diffuse=(0xFF, 0xE8, 0xC8))
    n = numero("LEVEL_ROUTE")
    z.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n,
                "WARP_NODE(0xF1, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n]
    X0, X1, Z0, Z1 = -1100, 1100, -900, 900
    z.quads += piece(X0, X1, 0, 900, Z0, Z1, ouvertures=[("E", 0, 0)], tex_sol=R("bois"), tex_mur=R("crepi"),
                     tex_plafond=R("bois"))
    # poutres au plafond, comptoir, tables et tabourets, cheminée
    for x in range(-900, 1000, 450):
        z.quads += bloc(x - 40, x + 40, 820, 900, Z0, Z1, R("bois"), dessous=True)
    z.quads += bloc(-1100, -700, 0, 230, -300, 700, R("bois"))                       # le comptoir
    z.quads += bloc(-1100, -1000, 230, 700, -300, 700, R("bois"))                    # étagères
    for (x, zz) in ((200, 450), (-200, -350), (650, -400)):
        z.quads += bloc(x - 160, x + 160, 140, 170, zz - 160, zz + 160, R("bois"))
        z.quads += bloc(x - 25, x + 25, 0, 140, zz - 25, zz + 25, R("bois"))
        for (dx, dz) in ((-260, 0), (260, 0)):
            z.quads += bloc(x + dx - 60, x + dx + 60, 0, 90, zz + dz - 60, zz + dz + 60, R("bois"))
    z.quads += bloc(-300, 300, 0, 600, Z1 - 120, Z1, R("pierre"))                     # cheminée (mur sud)
    z.quads.append(Quad([(-180, 0, Z1 - 121), (180, 0, Z1 - 121), (180, 260, Z1 - 121), (-180, 260, Z1 - 121)],
                        (0, 0, -1), R("pierre"), solide=False, sombre=True))
    # Le tableau du Verger Volant (mur nord)
    tb = TABLEAU_VERGER
    z.quads += G.tableau("N", tb["mur"], tb["centre"], tb["bas"], 360, tb["haut"] - tb["bas"], "tableau_verger")
    z.objets.append(obj("E_MODEL_TOAD", -600, 0, 200, "bhvToadMessage", 136 << 24, 90))     # l'aubergiste, devant son comptoir
    # porte vers la route (zone 1) : niche du mur est
    z.porte("E", 0, 0, X1, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=False)
    # arrivée en sortant du tableau (devant le tableau)
    z.objets.append(obj("MODEL_NONE", 0, 0, -500, "bhvInstantActiveWarp", 0x0B << 16, 0))
    z.warps.append("WARP_NODE(0x0B, %s, 0x02, 0x0B, WARP_NO_CHECKPOINT)," % n)
    # Le Verger est un petit niveau (bonus) : comme les tableaux du château, on en ressort en sautant
    # hors du tableau après une étoile (menu de sauvegarde, 0x0C), ou à plat ventre après une chute
    # (une vie en moins, 0x0D). Mario sort à reculons, tourné vers le tableau.
    for (nd, comp) in ((0x0C, "bhvPaintingStarCollectWarp"), (0x0D, "bhvPaintingDeathWarp")):
        z.warps.append("WARP_NODE(0x%02X, %s, 0x02, 0x%02X, WARP_NO_CHECKPOINT)," % (nd, n, nd))
        z.objets.append(obj("MODEL_NONE", 0, 380, TABLEAU_VERGER["mur"] + 200, comp, nd << 16, 180))
    for (x, zz) in ((200, 450), (-200, -350), (650, -400)):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, 230, zz, "bhvYellowCoin"))
    return z


# ---------------------------------------------------------------------------
# Zone 3 : le Verger Volant (le tableau de l'auberge)
# ---------------------------------------------------------------------------

def verger():
    z = Zone(3, spawn=(0, 0, 2600, 180), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_SLIDE",
             fond="BACKGROUND_ABOVE_CLOUDS", terrain="TERRAIN_GRASS", arrivee="bhvSpinAirborneWarp",
             ambiante=(0x80, 0x80, 0x80), diffuse=(0xFF, 0xFF, 0xF0))
    n = numero("LEVEL_ROUTE")
    # Une étoile (0xF0) ou une chute (0xF1) : on ressort du tableau de l'auberge (voir auberge())
    z.warps += ["WARP_NODE(0xF0, %s, 0x02, 0x0C, WARP_NO_CHECKPOINT)," % n,
                "WARP_NODE(0xF1, %s, 0x02, 0x0D, WARP_NO_CHECKPOINT)," % n]
    H_, T_ = R("herbe"), TEX["terre"]

    def ile(cx, cz, r, y, epais=400):
        q = prisme(cx, cz, r, y, y, H_, n=12)
        q = prisme(cx, cz, r, y - 80, y, H_, cote=T_, n=12)
        # dessous en cône (terre)
        pts = polygone(cx, cz, r, 12)
        for i in range(12):
            a, b = pts[i], pts[(i + 1) % 12]
            q.append(_quad_uv([(a[0], y - 80, a[1]), (b[0], y - 80, b[1]), (cx, y - 80 - epais, cz), (cx, y - 80 - epais, cz)],
                              T_, solide=False, vers=((a[0] + b[0]) / 2 - cx, -epais, (a[1] + b[1]) / 2 - cz)))
        return q

    def pommier(cx, cz, y, h=500, rc=420):
        q = bloc(cx - 50, cx + 50, y, y + h, cz - 50, cz + 50, R("ecorce"))
        q += prisme(cx, cz, rc, y + h, y + h + 120, R("feuillage"), n=10, dessous=True)
        return q

    # Les îles : (x, z, rayon, hauteur)
    ILES = [(0, 2600, 700, 0), (0, 900, 450, 150), (-1300, 0, 550, 400), (-200, -1300, 500, 700),
            (1400, -700, 600, 500), (2400, -2200, 450, 900), (900, -3300, 650, 1200), (-1200, -3000, 500, 1600),
            (-2600, -1800, 420, 1100)]
    for (x, zz, r, y) in ILES:
        z.quads += ile(x, zz, r, y)
    # Des pommiers sur les îles ; le plus haut porte l'étoile
    for (x, zz, y, h) in ((200, 2300, 0, 500), (-1300, 0, 400, 600), (1400, -700, 500, 500), (900, -3300, 1200, 700)):
        z.quads += pommier(x, zz, y, h)
    # Les feuilles (petites plateformes) entre les îles
    FEUILLES = [(0, 1750, 80), (-700, 500, 280), (-800, -700, 560), (500, -1100, 620), (1900, -1500, 700),
                (1700, -2800, 1050), (0, -3200, 1400), (-1900, -2400, 1350), (-2000, -800, 950)]
    for (x, zz, y) in FEUILLES:
        z.quads += prisme(x, zz, 170, y - 30, y, R("feuillage"), n=8, dessous=True)
    # Le grand pommier (au sommet, l'étoile)
    GX, GZ, GY = -1200, -3000, 1600
    # On y monte par cinq branches en spirale autour du tronc (180 de haut chacune, un quart de tour
    # entre deux) : chaque branche porte une touffe de feuilles où l'on se pose. Les touffes ne se
    # recouvrent pas (sinon on se cogne la tête dessous). La couronne, au sommet, porte l'étoile.
    RB, PAS = 480, 180
    z.quads += bloc(GX - 90, GX + 90, GY, GY + PAS * 6 - 100, GZ - 90, GZ + 90, R("ecorce"))   # jusque sous la couronne
    for k in range(5):
        a = math.pi + k * math.pi / 2           # la première branche à l'ouest, puis on tourne
        ca, sa = math.cos(a), math.sin(a)
        hy = GY + PAS * (k + 1)
        bx, bz = GX + RB * ca, GZ + RB * sa
        if k == 0:
            # la première marche : une souche pleine jusqu'au sol (sous une branche basse, on se coincerait)
            z.quads += prisme(int(bx), int(bz), 150, GY, hy, R("feuillage"), cote=R("ecorce"), n=10)
            continue
        # la branche (du tronc à la touffe), un peu sous la touffe ; la dernière part de sous la
        # couronne (une branche juste sous la couronne serait un passage trop bas)
        r0 = 300 if k == 4 else 95
        xa, xb = sorted((GX + r0 * ca, bx))
        za, zb = sorted((GZ + r0 * sa, bz))
        z.quads += bloc(int(xa - 45 * abs(sa)), int(xb + 45 * abs(sa)), hy - 60, hy - 20,
                        int(za - 45 * abs(ca)), int(zb + 45 * abs(ca)), R("ecorce"), dessous=True)
        z.quads += prisme(int(bx), int(bz), 150, hy - 40, hy, R("feuillage"), n=10, dessous=True)
    GH = GY + PAS * 6                            # le dessus de la couronne
    z.quads += prisme(GX, GZ, 300, GH - 100, GH, R("feuillage"), n=10, dessous=True)
    etoile(z, 11, GX, GH + 180, GZ)
    # Les 8 pommes d'or (pièces rouges)
    POMMES = [(0, 260, 900), (-1300, 1110, 0), (-800, 760, -700), (1400, 1110, -700), (2400, 1060, -2200),
              (1700, 1250, -2800), (-2600, 1260, -1800), (-1900, 1550, -2400)]
    for (x, y, zz) in POMMES:
        z.objets.append(obj("E_MODEL_RED_COIN", x, y, zz, "bhvRedCoin"))
    z.objets.append(obj("MODEL_NONE", 0, 300, 2300, "bhvHiddenRedCoinStar", 12 << 24))
    z.objets += [obj("E_MODEL_FLYGUY", 1300, 900, -500, "bhvFlyGuy"),
                 obj("E_MODEL_FLYGUY", -400, 1500, -2500, "bhvFlyGuy"),
                 obj("E_MODEL_FLYGUY", -2200, 1500, -1200, "bhvFlyGuy")]
    for (x, zz, y) in FEUILLES[::2]:
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, y + 60, zz, "bhvYellowCoin"))
    z.quads += vide_mortel(-6000, 6000, -6000, 6000, -3000)
    return z


# ---------------------------------------------------------------------------
# Les objets mobiles (acteurs) de la route
# ---------------------------------------------------------------------------

def acteurs_route():
    # Les ailes du moulin (décor, sans collision) : 4 ailes en croix dans le plan y-z (elles tournent
    # autour de l'axe x : tangage). Rayon 1150.
    q = []
    for k in range(4):
        a = k * math.pi / 2
        ca, sa = math.cos(a), math.sin(a)

        def p(r, l, x=0):
            # r : distance au moyeu le long de l'aile ; l : écart sur le côté
            return (x, int(r * sa + l * ca), int(r * ca - l * sa))
        # le bras
        for (dx, nx) in ((-20, -1), (20, 1)):
            q += _deux_faces([p(0, -30, dx), p(1150, -30, dx), p(1150, 30, dx), p(0, 30, dx)], "act_r_bois", (nx, 0, 0))
        # la toile
        q += _deux_faces([p(250, 30, -10), p(1150, 30, -10), p(1150, 330, -10), p(250, 330, -10)], "act_r_toile", (-1, 0, 0))
    q += non_solide(bloc(-60, 60, -90, 90, -90, 90, "act_r_bois", dessous=True))
    for qq in q:
        qq.solide = False
    acteur("ailes_moulin", q, rayon=1400)
    # La planche du moulin (au bout de chaque aile : elle reste horizontale)
    acteur("planche_moulin", bloc(-160, 160, -40, 0, -170, 170, "act_r_bois", dessous=True), rayon=400)
    # Le tablier du pont suspendu : planches avec des jours entre elles, cordes (sans collision)
    q = []
    L = 1600
    q += bloc(-120, 120, -40, -14, -L // 2, L // 2, "act_r_bois", dessous=True)     # longerons : pas de jour
    for zz in range(-L // 2, L // 2, 160):
        q += bloc(-130, 130, -14, 0, zz + 6, zz + 154, "act_r_bois", dessous=True)
    for x in (-150, 150):
        q += non_solide(bloc(x - 6, x + 6, 110, 130, -L // 2, L // 2, "act_r_bois"))
        for zz in range(-L // 2, L // 2 + 1, 400):
            q += non_solide(bloc(x - 8, x + 8, 0, 120, zz - 8, zz + 8, "act_r_bois"))
    acteur("pont_suspendu", q, rayon=1000)
    # L'épi d'or (quête du fermier) : petite gerbe dorée
    q = non_solide(bloc(-12, 12, 0, 70, -12, 12, "act_r_or"))
    q += non_solide(prisme(0, 0, 34, 70, 170, "act_r_or", n=6, dessous=True))
    acteur("epi_or", q, rayon=300)
    # La barrière du portail de la route du château (tant qu'on n'a pas 30 étoiles)
    acteur("barriere_portail", bloc(-280, 280, 0, 300, -30, 30, "act_r_bois", dessous=True), rayon=500)


# ---------------------------------------------------------------------------

def ecrire_donnees():
    """route_donnees.lua : les positions dont le Lua a besoin (généré, ne pas modifier)."""
    def lua(v):
        if isinstance(v, dict):
            return "{ " + ", ".join("%s = %s" % (k, lua(x)) for k, x in v.items()) + " }"
        if isinstance(v, (list, tuple)):
            return "{ " + ", ".join(lua(x) for x in v) + " }"
        if isinstance(v, float):
            return "%g" % v
        return str(v)
    lignes = ["-- Généré par outils/aventure_route.py : ne pas modifier à la main.",
              "-- Positions de la Grand-Route utiles au Lua (suite_aventure.lua).",
              "ROUTE_DONNEES = {"]
    for k in sorted(DONNEES):
        lignes.append("    %s = %s," % (k, lua(DONNEES[k])))
    lignes.append("    etoiles = {")
    for idx in sorted(ETOILES):
        lignes.append("        [%d] = %s," % (idx, lua(ETOILES[idx])))
    lignes.append("    },")
    lignes.append("    tableau_verger = %s," % lua(TABLEAU_VERGER))
    lignes.append("}")
    G._ecrire(os.path.join(G.DOSSIER_MOD, "route_donnees.lua"), "\n".join(lignes) + "\n")


def decouper(quads, pas=3000):
    """Découpe les grandes faces droites (alignées sur les axes, UV automatiques) en morceaux de
    `pas` au plus : sinon leurs coordonnées de texture débordent."""
    res = []
    for q in quads:
        if q.uv is not None or not q.visible:
            res.append(q)
            continue
        xs, ys, zs = zip(*q.coins)
        plans = [i for i, v in enumerate((xs, ys, zs)) if len(set(v)) == 1]
        if len(plans) != 1 or len(set(xs)) > 2 or len(set(ys)) > 2 or len(set(zs)) > 2:
            res.append(q)
            continue
        fixe = plans[0]
        axes = [i for i in range(3) if i != fixe]
        bornes = [(min(c[i] for c in q.coins), max(c[i] for c in q.coins)) for i in axes]
        if all(b - a <= pas for (a, b) in bornes):
            res.append(q)
            continue
        coupes = []
        for (a, b) in bornes:
            k = max(1, math.ceil((b - a) / pas))
            coupes.append([a + (b - a) * j // k for j in range(k + 1)])
        for ua, ub in zip(coupes[0], coupes[0][1:]):
            for va, vb in zip(coupes[1], coupes[1][1:]):
                pts = []
                for (u, v) in ((ua, va), (ub, va), (ub, vb), (ua, vb)):
                    p_ = [0, 0, 0]
                    p_[fixe] = q.coins[0][fixe]
                    p_[axes[0]], p_[axes[1]] = u, v
                    pts.append(tuple(p_))
                res.append(Quad(pts, q.normale, q.texture, q.surface, visible=q.visible, solide=q.solide,
                                sombre=q.sombre, transparent=q.transparent))
    return res


def grand_route():
    ETOILES.clear()
    DONNEES.clear()
    z1, porte = zone_route()
    z2 = auberge()
    z3 = verger()
    # La porte de l'auberge : zone 1 (0x0B, dehors) <-> zone 2 (0x0A, dedans)
    relier("LEVEL_ROUTE", z1, 0x0B, z2, 0x0A)
    for zz in (z1, z2, z3):
        zz.quads = decouper(zz.quads)
    ecrire_niveau("route", "LEVEL_ROUTE", [z1, z2, z3])
    acteurs_route()
    ecrire_donnees()
