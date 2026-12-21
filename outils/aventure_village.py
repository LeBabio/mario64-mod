#!/usr/bin/env python3
"""
Bourg-Champignon : le niveau 2 de l'aventure (voir docs/aventure_conception.md).

Appelé par generer_salle.py. Le niveau a quatre zones :
  1. le bourg (dehors) : les remparts et leurs deux portes, la grande rue, la Grand-Place (fontaine,
     marché, mairie, boutique), le quartier haut en terrasses, le clocher, le port sur le lac et
     son moulin à eau ;
  2. l'intérieur du clocher (on y monte : corniches, engrenages qui tournent, la cloche en haut) ;
  3. la mairie (le maire, et des cadres encore vides pour les futurs tableaux) ;
  4. les égouts (canal, citerne, et la vanne qui fait baisser l'eau).
Les positions utiles au Lua (village.lua) sont écrites dans donnees_village.lua.

Repère : comme la Grand-Route, le nord est vers les z négatifs. On entre par la porte du sud.
"""

import math
import os

import generer_salle as G
from generer_salle import (Quad, Zone, rect, bloc, prisme, polygone, piece, obj, relief, _quad_uv, _deux_faces,
                           pan_epais, rampe, surface_trouee, dalles, ecrire_niveau, ecrire_acteur, relier, numero,
                           TEX)
import aventure_route as AR
from aventure_route import R, non_solide, toit_deux_pans, decouper

TEXTURES_VILLAGE = ["crepi_rose", "crepi_jaune", "crepi_bleu", "crepi_vert", "ardoise", "auvent", "auvent_vert",
                    "cadran", "bronze", "egout"]
for _n in TEXTURES_VILLAGE:
    G.TEXTURES_PERSO["v_" + _n] = ("levels/village/v_%s.rgba16" % _n, 64, 64)
    G.TAILLES_TEX["v_" + _n] = (64, 64)
    G.TAILLES_TEX["act_v_" + _n] = (64, 64)
# les tableaux de la mairie (outils/peindre_tableaux.py)
TABLEAUX_MAIRIE = {("O", -700): "chateau", ("O", 700): "fete", ("E", -700): "labyrinthe", ("E", 700): "epoques"}
for _t in TABLEAUX_MAIRIE.values():
    for _i in range(4):
        G.TEXTURES_PERSO["tableau_%s_%d" % (_t, _i)] = ("levels/village/tableau_%s_%d.rgba16" % (_t, _i), 64, 64)
        G.TAILLES_TEX["tableau_%s_%d" % (_t, _i)] = (64, 64)
# la toile du théâtre (Les Coulisses) et les textures du studio qu'il emprunte
for _i in range(4):
    G.TEXTURES_PERSO["tableau_coulisses_%d" % _i] = ("levels/village/tableau_coulisses_%d.rgba16" % _i, 64, 64)
    G.TAILLES_TEX["tableau_coulisses_%d" % _i] = (64, 64)
G.TEXTURES_PERSO.setdefault("f_ampoules", ("levels/fete/f_ampoules.rgba16", 64, 64))
G.TAILLES_TEX.setdefault("f_ampoules", (64, 64))
for _n in ("velours", "affiche", "plancher"):
    G.TEXTURES_PERSO["s_" + _n] = ("levels/coulisses/s_%s.rgba16" % _n, 64, 64)
    G.TAILLES_TEX["s_" + _n] = (64, 64)
# textures du château (mairie)
for _n in ("c_marbre", "c_boiserie", "c_tapis", "c_dalles", "c_pierre"):
    G.TAILLES_TEX.setdefault(_n, (64, 64))

G.NUMEROS["LEVEL_VILLAGE"] = 59



# Les « vrais niveaux » des tableaux de la mairie (voir CLAUDE.md, types de niveaux) : points de
# sortie devant leur tableau, (après une étoile, après une chute ou « Quitter le niveau »).
SORTIES_VRAIS_NIVEAUX = {"fete": (0x2C, 0x1C), "labyrinthe": (0x2D, 0x1D), "epoques": (0x2E, 0x1E)}

def V(nom):
    return "v_" + nom


def acteur(nom, quads, rayon=600):
    """Acteur du village : textures act_r_* (route) et act_v_* (village) copiées dans son dossier."""
    import shutil
    dossier = os.path.join(G.DOSSIER_MOD, "actors", nom)
    os.makedirs(dossier, exist_ok=True)
    for t in sorted({q.texture for q in quads if q.texture.startswith("act_")}):
        base = t[len("act_"):]
        src = "route" if base.startswith("r_") else "village"
        shutil.copyfile(os.path.join(G.DOSSIER_MOD, "levels", src, base + ".rgba16.png"),
                        os.path.join(dossier, base + ".rgba16.png"))
        G.TEXTURES_ACTEURS[t] = (nom, base + ".rgba16", 64, 64)
    ecrire_acteur(nom, quads, rayon)


# ---------------------------------------------------------------------------
# Le plan du bourg (zone 1)
# ---------------------------------------------------------------------------
X_OUEST, Z_NORD, Z_SUD = -7500, -7500, 8000      # faces extérieures des remparts ouest, nord, sud
EP = 500                                         # épaisseur des remparts (chemin de ronde 400 + créneaux)
H_MUR = 2000                                     # hauteur des remparts (le chemin de ronde)
QUAI = 3500                                      # le bord du quai (le lac commence à l'est)
XI0, ZI0, ZI1 = X_OUEST + EP, Z_NORD + EP, Z_SUD - EP   # l'intérieur : x > XI0, ZI0 < z < ZI1
LAC = (QUAI, 9500, -7500, 8000)                  # x0, x1, z0, z1 du bassin du lac
EAU_Y, FOND_LAC = -150, -900
BORD = (-12000, 13500, -11500, 12000)            # bord de la carte (collines au-delà des remparts)
ARRIVEE = (0, 0, 7000)
PORTE_SUD_X = 450                                # demi-largeur de la porte du sud (et du nord)

PLACE = (-2400, 2400, 600, 4600)                 # la Grand-Place
FONTAINE = (0, 2600)
BASSIN = 700                                     # demi-côté du bassin (carré)
PUITS = (-560, -260, 2840, 3140)                 # le trou au fond du bassin (x0, x1, z0, z1)
SALLE_SECRETE = (-2400, -1100, 2300, 3700, -1700, -700)   # x0, x1, z0, z1, y0, y1 (sous la place)
EAU_SALLE = -1060

MAIRIE = (-1400, 1400, -1700, 200, 1300)         # x0, x1, z0, z1, hauteur
BOUTIQUE = (1900, 3100, 1300, 3100, 1000)
CLOCHER = (1600, 2800, -4600, -3400)             # x0, x1, z0, z1
H_CLOCHER = 4400
HUTTE_EGOUTS = (2500, 3200, 5300, 6100)          # la cabane de l'entrée des égouts (porte à l'ouest)
# Le quartier haut : trois terrasses (x0, x1, z0, z1, hauteur du dessus)
TERRASSES = [(XI0, -1800, -3700, -1500, 400), (XI0, -2600, -5600, -3700, 800), (XI0, -3600, ZI0, -5600, 1200)]
# Le moulin à eau, sur sa jetée au nord du lac ; la roue tourne contre la face est
JETEE_MOULIN = (QUAI, 5000, -7500, -5800)
MOULIN = (3700, 5000, -7300, -6100, 1900)        # x0, x1, z0, z1, hauteur
ROUE = {"moyeu": (5140, 450, -6700), "rayon": 820, "periode": 600, "n": 8}
GRENIER = (-6950, -6450, 1450, 1800)             # z0, z1, y0, y1 de la lucarne du grenier (face est)

ETOILES = {}          # index -> (x, y, z)
DONNEES = {}


def etoile(z, idx, x, y, zz):
    ETOILES[idx] = (x, y, zz)
    z.objets.append(obj("E_MODEL_STAR", x, y, zz, "bhvStar", idx << 24))


def piece_j(z, x, y, zz):
    z.objets.append(obj("E_MODEL_YELLOW_COIN", int(x), int(y), int(zz), "bhvYellowCoin"))


def ligne_pieces(z, a, b, n):
    """n pièces jaunes de a à b (points (x, y, z))."""
    for i in range(n):
        t = i / max(1, n - 1)
        piece_j(z, *(a[k] + (b[k] - a[k]) * t for k in range(3)))


def rouge(z, x, y, zz):
    z.objets.append(obj("E_MODEL_RED_COIN", int(x), int(y), int(zz), "bhvRedCoin"))


def toad(z, x, y, zz, dialogue, angle, cle=None):
    z.objets.append(obj("E_MODEL_TOAD", x, y, zz, "bhvToadMessage", dialogue << 24, angle))
    if cle:
        DONNEES[cle] = (x, y, zz)


def decaler(quads, dx, dy, dz):
    for q in quads:
        q.coins = [(p[0] + dx, p[1] + dy, p[2] + dz) for p in q.coins]
    return quads


def boite(x0, x1, y0, y1, z0, z1, tex, trous=None, sans=(), tex_sol=None, tex_plafond=None):
    """Volume creux vu de l'intérieur (puits, tunnel, salle souterraine). `trous` : {face: [(ua, ub,
    va, vb), ...]} avec les faces "x0", "x1", "y0", "y1", "z0", "z1" (mêmes axes u, v que rect) ;
    `sans` : faces à ne pas dessiner."""
    trous = trous or {}
    q = []
    faces = {"x0": ("x", x0, z0, z1, y0, y1, (1, 0, 0), tex), "x1": ("x", x1, z0, z1, y0, y1, (-1, 0, 0), tex),
             "z0": ("z", z0, x0, x1, y0, y1, (0, 0, 1), tex), "z1": ("z", z1, x0, x1, y0, y1, (0, 0, -1), tex),
             "y0": ("y", y0, x0, x1, z0, z1, (0, 1, 0), tex_sol or tex),
             "y1": ("y", y1, x0, x1, z0, z1, (0, -1, 0), tex_plafond or tex)}
    for nom, (axe, fixe, u0, u1, v0, v1, n, t) in faces.items():
        if nom in sans:
            continue
        q += surface_trouee(axe, fixe, u0, u1, v0, v1, n, t, trous.get(nom, []))
    return q


def pyramide(x0, x1, z0, z1, y, h, tex, dessous=True):
    """Toit en pyramide (flèche du clocher, tourelles) : quatre pans triangulaires."""
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    s = (int(cx), y + h, int(cz))
    q = []
    for (a, b, n) in (((x0, z1), (x1, z1), (0, 0, 1)), ((x1, z1), (x1, z0), (1, 0, 0)),
                      ((x1, z0), (x0, z0), (0, 0, -1)), ((x0, z0), (x0, z1), (-1, 0, 0))):
        q.append(_quad_uv([(a[0], y, a[1]), (b[0], y, b[1]), s, s], tex, vers=(n[0], 0.5, n[2])))
    if dessous:
        q += rect("y", y, x0, x1, z0, z1, (0, -1, 0), tex)
    return q


def facade_porte(q, cote, fixe, u0, u1, y, h, mur, centre, tex_niche=None):
    """Perce la porte d'une maison faite par maison() : retire le mur plein du côté `cote` de la
    maison ("S" : mur en z = fixe, tourné vers +z ; "N", "E", "O" de même) et le refait avec
    l'ouverture et une niche sombre. Renvoie les quads et le côté pour Zone.porte."""
    n = {"S": (0, 0, 1), "N": (0, 0, -1), "E": (1, 0, 0), "O": (-1, 0, 0)}[cote]
    axe = "z" if cote in ("S", "N") else "x"
    k = 2 if axe == "z" else 0
    q = [qq for qq in q if not (qq.normale == n and all(c[k] == fixe for c in qq.coins))]
    L = G.OUVERTURE_L // 2
    q += surface_trouee(axe, fixe, u0, u1, y, y + h, n, mur, [(centre - L, centre + L, y, y + G.OUVERTURE_H)])
    # la pièce « dehors » voit ce mur comme son mur N (porte au sud de la maison), S, O ou E
    cote_salle = {"S": "N", "N": "S", "E": "O", "O": "E"}[cote]
    niche = G._niche(cote_salle, fixe, centre - L, centre + L, y, tex_niche or R("bois"), tex_niche or R("bois"))
    for qq in niche:
        qq.sombre = True
    return q + niche, cote_salle


def fenetre_v(axe, fixe, n, u, y, larg=140, haut=160):
    """Fenêtre sombre peinte sur le mur (même plan : le vérificateur la passe en décalque)."""
    if axe == "x":
        pts = [(fixe, y, u - larg // 2), (fixe, y, u + larg // 2), (fixe, y + haut, u + larg // 2), (fixe, y + haut, u - larg // 2)]
    else:
        pts = [(u - larg // 2, y, fixe), (u + larg // 2, y, fixe), (u + larg // 2, y + haut, fixe), (u - larg // 2, y + haut, fixe)]
    return [Quad(pts, n, R("bois"), solide=False, sombre=True)]


def maison(x0, x1, z0, z1, h, toit_h, mur, toit, faite="x", portes=(), fenetres=True):
    """Comme la maison de la route, mais fenêtres et portes peintes à même le mur (décalques)."""
    q = bloc(x0, x1, 0, h, z0, z1, mur)[1:]
    q += toit_deux_pans(x0, x1, z0, z1, h, toit_h, toit, mur, faite)
    xm, zm = (x0 + x1) // 2, (z0 + z1) // 2
    murs = {"S": ("z", z1, (0, 0, 1), xm), "N": ("z", z0, (0, 0, -1), xm), "E": ("x", x1, (1, 0, 0), zm),
            "O": ("x", x0, (-1, 0, 0), zm)}
    for c in portes:
        axe, fixe, n, u = murs[c]
        q += fenetre_v(axe, fixe, n, u, 0, 160, 260)
    if fenetres:
        for (axe, fixe, n, a, b) in (("z", z1, (0, 0, 1), x0, x1), ("z", z0, (0, 0, -1), x0, x1),
                                     ("x", x1, (1, 0, 0), z0, z1), ("x", x0, (-1, 0, 0), z0, z1)):
            for u in (a + (b - a) // 4, b - (b - a) // 4):
                q += fenetre_v(axe, fixe, n, u, h - 300 if h > 500 else 160)
    return q


def maison_v(x0, x1, z0, z1, y, h, toit_h, mur, toit, faite="x", portes=(), fenetres=True):
    """Maison pleine posée à la hauteur y (sur une terrasse)."""
    return decaler(maison(x0, x1, z0, z1, h, toit_h, mur, toit, faite, portes, fenetres), 0, y, 0)


def cheminee(x, z_, y, h=500):
    return bloc(x - 90, x + 90, y, y + h, z_ - 90, z_ + 90, R("pierre"), dessous=False) + \
        bloc(x - 110, x + 110, y + h, y + h + 40, z_ - 110, z_ + 110, R("pierre"), dessous=True)


def coin_rampe(x0, x1, z0, z1, y_bas, y_haut, haut, dessus, cote, sans=()):
    """Rampe pleine posée au sol (y_bas) : le dessus monte jusqu'à y_haut du côté `haut` ("x0", "x1",
    "z0", "z1"). Deux flancs triangulaires et la face du bout haut ; pas de dessous. `sans` : faces
    à ne pas dessiner (celle qui touche un mur ou une terrasse)."""
    def y(x, z_):
        t = {"x0": (x1 - x) / (x1 - x0), "x1": (x - x0) / (x1 - x0),
             "z0": (z1 - z_) / (z1 - z0), "z1": (z_ - z0) / (z1 - z0)}[haut]
        return int(round(y_bas + (y_haut - y_bas) * t))
    c = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
    q = [_quad_uv([(px, y(px, pz), pz) for (px, pz) in c], dessus, vers=(0, 1, 0))]
    faces = {"x0": ((x0, z0), (x0, z1), (-1, 0, 0)), "x1": ((x1, z1), (x1, z0), (1, 0, 0)),
             "z0": ((x1, z0), (x0, z0), (0, 0, -1)), "z1": ((x0, z1), (x1, z1), (0, 0, 1))}
    for nom, (a, b, n) in faces.items():
        if nom in sans:
            continue
        ya, yb = y(*a), y(*b)
        if ya == y_bas and yb == y_bas:
            continue                               # le bout bas : rien à fermer
        pts = [(a[0], y_bas, a[1]), (b[0], y_bas, b[1]), (b[0], max(yb, y_bas + 1) if yb == y_bas else yb, b[1]),
               (a[0], ya, a[1])]
        if ya == y_bas or yb == y_bas:             # un flanc triangulaire
            hautp = a if ya > yb else b
            pts = [(a[0], y_bas, a[1]), (b[0], y_bas, b[1]), (hautp[0], max(ya, yb), hautp[1]),
                   (hautp[0], max(ya, yb), hautp[1])]
        q.append(_quad_uv(pts, cote, normale=n))
    return q


def lanterne(x, z_, y=0):
    """Réverbère : poteau de bois, lanterne dorée."""
    q = bloc(x - 25, x + 25, y, y + 520, z_ - 25, z_ + 25, R("bois"))
    q += bloc(x - 60, x + 60, y + 520, y + 640, z_ - 60, z_ + 60, R("or"), dessous=True)
    q += pyramide(x - 80, x + 80, z_ - 80, z_ + 80, y + 640, 90, V("ardoise"))
    return q


def arbre(x, z_, r, h, rc, y=0):
    """Un arbre de jardin : tronc à 8 pans, couronne plate en deux étages."""
    q = prisme(x, z_, r, y, y + h, R("ecorce"), n=8)[1:]
    q += prisme(x, z_, rc, y + h, y + h + 120, R("feuillage"), n=12, dessous=True)
    q += prisme(x, z_, int(rc * 0.65), y + h + 120, y + h + 260, R("feuillage"), n=12)
    return q


def tonneau(x, z_, y=0, r=90, h=180):
    return prisme(x, z_, r, y, y + h, R("bois"), n=8, dessous=False)


def caisse(x, z_, y=0, c=120):
    return bloc(x - c, x + c, y, y + 2 * c, z_ - c, z_ + c, R("bois"), dessous=y > 0)


# ---------------------------------------------------------------------------
# Le terrain : le sol du bourg, le lac, les collines au-delà des remparts
# ---------------------------------------------------------------------------
def _lisse(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def hauteur_dehors(x, z):
    """Collines autour du bourg et du lac : 0 au pied des remparts et au bord du lac, jusqu'à
    ~3 800 au bord de la carte. Une vallée plate part de la porte du sud (la route du col)."""
    x0, x1, z0, z1 = X_OUEST, LAC[1], Z_NORD, Z_SUD
    dx = max(x0 - x, 0, x - x1)
    dz = max(z0 - z, 0, z - z1)
    d = math.hypot(dx, dz)
    if (z > Z_SUD or z < Z_NORD) and abs(x) <= 700:
        return 0.0
    h = 3800 * _lisse(d / 3600) + 260 * math.sin(x / 830.0) * math.sin(z / 1170.0) * _lisse(d / 1500)
    if (z > Z_SUD or z < Z_NORD) and abs(x) < 2200:                # la vallée de la route s'évase doucement
        h *= _lisse((abs(x) - 700) / 1500)
    return max(0.0, h)


def terrain(z):
    # Le sol pavé du bourg (percé au fond du bassin de la fontaine)
    z.quads += surface_trouee("y", 0, XI0, QUAI, ZI0, ZI1, (0, 1, 0), R("paves"), [PUITS])
    # Les collines, hors du bourg et du lac
    xs = sorted(set(range(BORD[0], BORD[1] + 1, 750)) | {X_OUEST, LAC[1], -700, 700, BORD[1]})
    zs = sorted(set(range(BORD[2], BORD[3] + 1, 750)) | {Z_NORD, Z_SUD, BORD[3]})

    def garder(cx, cz):
        return not (X_OUEST < cx < LAC[1] and Z_NORD < cz < Z_SUD)
    z.quads += relief(xs, zs, hauteur_dehors, garder, R("herbe"), raide=R("falaise"), seuil=0.75)
    # Mur invisible au bord de la carte
    X0, X1, Z0, Z1 = BORD
    for (pts, n) in ((((X0, -500, Z0), (X0, -500, Z1), (X0, 9000, Z1), (X0, 9000, Z0)), (1, 0, 0)),
                     (((X1, -500, Z0), (X1, -500, Z1), (X1, 9000, Z1), (X1, 9000, Z0)), (-1, 0, 0)),
                     (((X0, -500, Z1), (X1, -500, Z1), (X1, 9000, Z1), (X0, 9000, Z1)), (0, 0, -1)),
                     (((X0, -500, Z0), (X1, -500, Z0), (X1, 9000, Z0), (X0, 9000, Z0)), (0, 0, 1))):
        z.quads.append(Quad(list(pts), n, R("herbe"), visible=False))
    # La route du col, devant la porte du sud (dessin sur l'herbe)
    z.quads += AR.ruban_chemin([(0, Z_SUD), (0, BORD[3] - 300)], 700)
    z.quads += AR.ruban_chemin([(0, Z_NORD), (0, BORD[2] + 300)], 700)


def lac(z):
    x0, x1, z0, z1 = LAC
    F, P = R("falaise"), R("pierre")
    z.quads += dalles(x0, x1, z0, z1, FOND_LAC, R("chemin"), pas=1500)
    # les berges : falaises à l'est, au nord et au sud ; le quai de pierre à l'ouest
    z.quads += rect("x", x1, z0, z1, FOND_LAC, 0, (-1, 0, 0), F)
    z.quads += rect("z", z0, JETEE_MOULIN[1], x1, FOND_LAC, 0, (0, 0, 1), F)
    z.quads += rect("z", z1, x0, x1, FOND_LAC, 0, (0, 0, -1), F)
    z.quads += rect("x", QUAI, JETEE_MOULIN[3], z1, FOND_LAC, 0, (1, 0, 0), P)
    # l'eau
    for ny in (1, -1):
        for (xa, xb, za, zb) in [(xa, min(xa + 3000, x1), za, min(za + 3000, z1))
                                 for xa in range(x0, x1, 3000) for za in range(z0, z1, 3000)]:
            z.quads.append(Quad([(xa, EAU_Y, za), (xb, EAU_Y, za), (xb, EAU_Y, zb), (xa, EAU_Y, zb)],
                                (0, ny, 0), TEX["eau"], solide=False, transparent=True))
    z.eaux.append((x0, z0, x1, z1, EAU_Y))
    # L'îlot au milieu du lac (un arbre, un petit Toad caché derrière)
    z.quads += prisme(7300, 300, 650, FOND_LAC, 60, R("herbe"), cote=F, n=12)
    z.quads += arbre(7300, 300, 110, 700, 420, y=60)
    # Les marches qui descendent dans l'eau, le long du quai (pour remonter du lac)
    for zc in (-3600, 4600):
        for k in range(5):
            y = -40 - k * 70
            z.quads += bloc(QUAI + k * 140, QUAI + (k + 1) * 140, FOND_LAC, y, zc - 250, zc + 250, P, tex_cote=P)
    # Les pontons de bois (sur pilotis), et les barques amarrées
    for (zc, longueur) in ((2000, 3000), (-2000, 2500)):
        z.quads += bloc(QUAI, QUAI + longueur, -40, 0, zc - 200, zc + 200, R("bois"), dessous=True)
        for x in range(QUAI + 400, QUAI + longueur + 1, 600):
            for dz in (-170, 170):
                z.quads += bloc(x - 30, x + 30, FOND_LAC, -40, zc + dz - 30, zc + dz + 30, R("bois"))
        DONNEES["ponton_%s" % ("sud" if zc > 0 else "nord")] = (QUAI + longueur - 150, 0, zc)
    for (x, zc) in ((5600, 2700), (6200, 1300), (5200, -2700)):
        z.quads += barque(x, zc)
    # Lampadaires le long du quai
    for zc in range(-5000, 7001, 2000):
        z.quads += lanterne(QUAI - 150, zc + 300)


def barque(x, zc):
    """Une barque amarrée : coque de bois qui flotte (dessus juste au-dessus de l'eau), deux bancs."""
    B = R("bois")
    q = bloc(x - 160, x + 160, EAU_Y - 120, EAU_Y + 70, zc - 420, zc + 420, B, dessous=True)
    for dz in (-160, 160):
        q += bloc(x - 160, x + 160, EAU_Y + 70, EAU_Y + 110, zc + dz - 40, zc + dz + 40, B)
    return q


# ---------------------------------------------------------------------------
# Les remparts, la porte du sud (vers la Grand-Route), la porte du nord (fermée)
# ---------------------------------------------------------------------------
BRECHES_SUD = [(-6350, -6000, [])]                          # (début, fin, pierres au milieu) le long de x
BRECHES_OUEST = [(5100, 5450, []), (2300, 2750, []), (-900, -300, [-600]), (-4300, -3300, [-4000, -3600])]   # le long de z
Y_BRECHE = 1450


def mur_rempart(axe, a0, a1, e0, e1, cote_int, breches, trou_int=None, trou_ext=None):
    """Une courtine : axe "x" (elle court le long de x, épaisseur en z) ou "z". Dessus (chemin de
    ronde) en morceaux, faces intérieure et extérieure (percées aux brèches et à la porte).
    cote_int : +1 si l'intérieur du bourg est du côté e1, -1 du côté e0."""
    CO, BL = TEX["corniche"], TEX["encadrement"]
    q = []
    # le dessus, coupé aux brèches
    coupes = sorted([b[0] for b in breches] + [b[1] for b in breches])
    bornes = [a0] + coupes + [a1]
    for i, (u, v) in enumerate(zip(bornes, bornes[1:])):
        y = Y_BRECHE if i % 2 == 1 else H_MUR
        if axe == "x":
            q += rect("y", y, u, v, e0, e1, (0, 1, 0), CO)
        else:
            q += rect("y", y, e0, e1, u, v, (0, 1, 0), CO)
    for (u, v, pierres) in breches:
        for (pos, n) in ((u, 1), (v, -1)):          # les bords de la brèche
            if axe == "x":
                q += rect("x", pos, e0, e1, Y_BRECHE, H_MUR, (n, 0, 0), BL)
            else:
                q += rect("z", pos, e0, e1, Y_BRECHE, H_MUR, (0, 0, n), BL)
        for p in pierres:                         # des pierres tombées où l'on peut sauter
            if axe == "x":
                q += bloc(p - 140, p + 140, Y_BRECHE, H_MUR - 30, e0 + 60, e1 - 140, CO, tex_cote=BL)
            else:
                q += bloc(e0 + 60, e1 - 140, Y_BRECHE, H_MUR - 30, p - 140, p + 140, CO, tex_cote=BL)
    trous_b = [(u, v, Y_BRECHE, H_MUR) for (u, v, _) in breches]
    # faces intérieure et extérieure
    for (e, n, trou, debut) in ((e0, -1, trou_ext if cote_int > 0 else trou_int, None),
                                (e1, 1, trou_int if cote_int > 0 else trou_ext, None)):
        interieur = (n == cote_int)
        nn = (0, 0, n) if axe == "x" else (n, 0, 0)
        trous = trous_b + ([trou] if trou else [])
        u0, u1 = a0, a1
        if interieur:                               # l'intérieur s'arrête aux autres courtines
            u0, u1 = max(a0, XI0) if axe == "x" else max(a0, ZI0), min(a1, ZI1) if axe == "z" else a1
        q += surface_trouee(axe and ("z" if axe == "x" else "x"), e, u0, u1, 0, H_MUR, nn, BL, trous)
    return q


def merlons(axe, a0, a1, e_ext, sens, breches, pas=320):
    """Créneaux sur le bord extérieur du chemin de ronde (sens : vers l'extérieur, +1 ou -1)."""
    CO, BL = TEX["corniche"], TEX["encadrement"]
    q = []
    for u in range(a0 + 60, a1 - 150, pas):
        if any(b[0] - 160 < u < b[1] + 10 for b in breches):
            continue
        e_a, e_b = sorted((e_ext, e_ext - sens * 100))
        if axe == "x":
            q += bloc(u, u + 150, H_MUR, H_MUR + 170, e_a, e_b, BL)
        else:
            q += bloc(e_a, e_b, H_MUR, H_MUR + 170, u, u + 150, BL)
    return q


def remparts(z):
    CO, BL = TEX["corniche"], TEX["encadrement"]
    PX = PORTE_SUD_X
    # La courtine du sud, avec la porte (vers la Grand-Route)
    z.quads += mur_rempart("x", X_OUEST, QUAI, ZI1, Z_SUD, -1, BRECHES_SUD,
                           trou_int=(-PX, PX, 0, 900), trou_ext=(-PX, PX, 0, 900))
    z.quads += rect("x", QUAI, ZI1, Z_SUD, 0, H_MUR, (1, 0, 0), BL)
    z.quads += rect("y", 0, -PX, PX, ZI1, Z_SUD, (0, 1, 0), R("paves"))
    z.quads += rect("x", -PX, ZI1, Z_SUD, 0, 900, (1, 0, 0), BL) + rect("x", PX, ZI1, Z_SUD, 0, 900, (-1, 0, 0), BL)
    z.quads += rect("y", 900, -PX, PX, ZI1, Z_SUD, (0, -1, 0), BL)
    # La courtine de l'ouest (le chemin de ronde mène à la tour du nord-ouest)
    z.quads += mur_rempart("z", ZI0, ZI1, X_OUEST, XI0, 1, BRECHES_OUEST)
    for (za, zb) in ((Z_NORD, ZI0), (ZI1, Z_SUD)):                     # les angles (bouts des courtines N et S)
        z.quads += rect("x", X_OUEST, za, zb, 0, H_MUR, (-1, 0, 0), BL)
    # La courtine du nord, avec la porte du nord, ouverte (vers la Vallée du Miroir : voyage_vallee.lua)
    z.quads += mur_rempart("x", X_OUEST, QUAI, Z_NORD, ZI0, 1, [], trou_int=(-PX, PX, 0, 1000), trou_ext=(-PX, PX, 0, 1000))
    z.quads += rect("x", QUAI, Z_NORD, ZI0, 0, H_MUR, (1, 0, 0), BL)
    z.quads += rect("x", -PX, Z_NORD, ZI0, 0, 1000, (1, 0, 0), BL) + rect("x", PX, Z_NORD, ZI0, 0, 1000, (-1, 0, 0), BL)
    z.quads += rect("y", 1000, -PX, PX, Z_NORD, ZI0, (0, -1, 0), BL)
    z.quads += rect("y", 0, -PX, PX, Z_NORD, ZI0, (0, 1, 0), R("paves"))
    # (mur invisible au bout : on ne sort pas dans les collines, le passage se fait avant)
    z.quads.append(Quad([(-PX, 0, Z_NORD + 40), (PX, 0, Z_NORD + 40), (PX, 1000, Z_NORD + 40), (-PX, 1000, Z_NORD + 40)],
                        (0, 0, 1), BL, visible=False))
    DONNEES["porte_nord"] = (0, 0, ZI0)
    # Les créneaux (bord extérieur)
    z.quads += merlons("x", X_OUEST, QUAI, Z_SUD, 1, BRECHES_SUD)
    z.quads += merlons("z", Z_NORD, Z_SUD, X_OUEST, -1, BRECHES_OUEST)
    z.quads += merlons("x", X_OUEST, QUAI, Z_NORD, -1, [])
    # Mur invisible au-dessus des faces extérieures : on ne saute pas dehors depuis le chemin de ronde
    for (pts, n) in ((((X_OUEST, H_MUR, Z_NORD), (X_OUEST, H_MUR, Z_SUD), (X_OUEST, 9000, Z_SUD), (X_OUEST, 9000, Z_NORD)), (1, 0, 0)),
                     (((X_OUEST, H_MUR, Z_SUD), (QUAI, H_MUR, Z_SUD), (QUAI, 9000, Z_SUD), (X_OUEST, 9000, Z_SUD)), (0, 0, -1)),
                     (((X_OUEST, H_MUR, Z_NORD), (QUAI, H_MUR, Z_NORD), (QUAI, 9000, Z_NORD), (X_OUEST, 9000, Z_NORD)), (0, 0, 1))):
        z.quads.append(Quad(list(pts), n, CO, visible=False))
    # On ne sort pas du bourg : murs invisibles au bout de la porte du sud (le passage vers la
    # Grand-Route se fait avant) et au sud et au nord du lac (on ne fait plus le tour des remparts
    # par les collines pour revenir par la porte, à l'envers)
    for qq in bloc(-PX, PX, -1000, 9000, Z_SUD - 60, Z_SUD - 20, BL):
        qq.visible = False
        z.quads.append(qq)
    murs = [((QUAI, Z_SUD), (BORD[1], Z_SUD), (0, 0, -1)),
            ((QUAI, Z_NORD), (BORD[1], Z_NORD), (0, 0, 1))]
    for ((xa, za), (xb, zb), n) in murs:
        z.quads.append(Quad([(xa, -1000, za), (xb, -1000, zb), (xb, 9000, zb), (xa, 9000, za)], n, BL, visible=False))
    # Les tours de la porte du sud (dehors), et des échauguettes aux angles
    for (xa, xb) in ((-1250, -PX), (PX, 1250)):
        q = bloc(xa, xb, -200, 2600, Z_SUD, Z_SUD + 500, BL, tex_cote=BL)
        z.quads += [qq for qq in q if qq.normale != (0, 0, -1)]
        z.quads += rect("z", Z_SUD, xa, xb, H_MUR, 2600, (0, 0, -1), BL)
    z.quads += decaler(merlons("x", -1250, -PX, Z_SUD + 500, 1, []) + merlons("x", PX, 1250, Z_SUD + 500, 1, []), 0, 600, 0)
    # (posées à cheval sur l'angle du rempart, avec un cul-de-lampe en pointe dessous : avant, elles
    # étaient à 100 du mur et flottaient au-dessus des collines)
    for (cx, cz) in ((X_OUEST - 140, Z_SUD + 140), (X_OUEST - 140, Z_NORD - 140), (QUAI - 400, Z_NORD - 140)):
        # (le toit est assez haut pour qu'on tienne debout sur les créneaux en dessous)
        z.quads += prisme(cx, cz, 200, 1300, 2400, CO, cote=BL, n=8, dessous=False)
        z.quads += pyramide(cx - 230, cx + 230, cz - 230, cz + 230, 2400, 480, V("ardoise"))
        pts = G.polygone(cx, cz, 200, 8)
        for k in range(8):
            a, b = pts[k], pts[(k + 1) % 8]
            z.quads.append(G._quad_uv([(b[0], 1300, b[1]), (a[0], 1300, a[1]), (cx, 900, cz), (cx, 900, cz)], BL,
                                      vers=((a[0] + b[0]) / 2 - cx, -100, (a[1] + b[1]) / 2 - cz)))
    # La rampe du chemin de ronde, contre la courtine du sud (à l'ouest de la porte)
    z.quads += coin_rampe(-5300, -1300, ZI1 - 420, ZI1, 0, H_MUR, "x0", CO, BL, sans=("z1",))
    DONNEES["rampe_remparts"] = (-1300, 0, ZI1 - 210)
    # Le bout du chemin de ronde : la plateforme du nord-ouest et son étoile
    etoile(z, 10, X_OUEST + 250, H_MUR + 220, Z_NORD + 250)        # 11. le tour des remparts
    # Des pièces le long du chemin de ronde
    ligne_pieces(z, (-4800, H_MUR + 60, ZI1 + 200), (-6900, H_MUR + 60, ZI1 + 200), 6)
    ligne_pieces(z, (X_OUEST + 200, H_MUR + 60, 6500), (X_OUEST + 200, H_MUR + 60, 3200), 5)
    ligne_pieces(z, (X_OUEST + 200, H_MUR + 60, 1500), (X_OUEST + 200, H_MUR + 60, -2000), 5)
    ligne_pieces(z, (X_OUEST + 200, H_MUR + 60, -5000), (X_OUEST + 200, H_MUR + 60, -6800), 4)
    # Deux Goombas de garde sur le chemin de ronde
    z.objets.append(obj("E_MODEL_GOOMBA", X_OUEST + 200, H_MUR, 4000, "bhvGoomba"))
    z.objets.append(obj("E_MODEL_GOOMBA", X_OUEST + 200, H_MUR, -2500, "bhvGoomba"))


# ---------------------------------------------------------------------------
# La Grand-Place : la fontaine (et sa salle secrète), le marché, la boutique, la mairie
# ---------------------------------------------------------------------------
def fontaine(z):
    P, OR = R("pierre"), R("or")
    fx, fz = FONTAINE
    B = BASSIN
    # le bassin (margelle de pierre, carré) ; l'eau monte à 200
    for (x0, x1, z0, z1) in ((fx - B, fx + B, fz - B, fz - B + 100), (fx - B, fx + B, fz + B - 100, fz + B),
                             (fx - B, fx - B + 100, fz - B + 100, fz + B - 100), (fx + B - 100, fx + B, fz - B + 100, fz + B - 100)):
        z.quads += bloc(x0, x1, 0, 260, z0, z1, P)
    xi0, xi1, zi0, zi1 = fx - B + 100, fx + B - 100, fz - B + 100, fz + B - 100
    for ny in (1, -1):
        z.quads.append(Quad([(xi0, 200, zi0), (xi1, 200, zi0), (xi1, 200, zi1), (xi0, 200, zi1)], (0, ny, 0),
                            TEX["eau"], solide=False, transparent=True))
    z.eaux.append((xi0, zi0, xi1, zi1, 200))
    # la statue : un socle, quatre bornes aux coins, une colonne, un champignon doré (la pièce rouge dessus).
    # On y monte : margelle (260) -> socle (340, un saut au-dessus de l'eau) -> une borne (500) -> le chapeau (640).
    # Le chapeau (rayon 200) ne touche pas les bornes, et il reste 220 sous lui : Mario ne s'y coince pas.
    # (Le socle s'arrête à 250 du centre : le puits du bassin commence à 260.)
    z.quads += bloc(fx - 250, fx + 250, 0, 340, fz - 250, fz + 250, P)
    for sx in (-1, 1):
        for sz in (-1, 1):
            z.quads += bloc(fx + sx * 170, fx + sx * 250, 340, 500, fz + sz * 170, fz + sz * 250, P)
    z.quads += prisme(fx, fz, 90, 340, 560, P, n=8)[1:]
    z.quads += prisme(fx, fz, 200, 560, 640, OR, n=12, dessous=True)
    rouge(z, fx, 700, fz)                                                    # rouge 1 : la statue
    # Le passage secret : un puits au fond du bassin, un boyau, une salle sous la place (étoile)
    px0, px1, pz0, pz1 = PUITS
    S0, S1, SZ0, SZ1, SY0, SY1 = SALLE_SECRETE
    BOYAU = (-1500, -1200)                     # y0, y1 du boyau
    T = V("egout")
    z.quads += boite(px0, px1, BOYAU[0], 0, pz0, pz1, T, trous={"x0": [(pz0, pz1, BOYAU[0], BOYAU[1])]}, sans=("y1",))
    z.quads += boite(S1, px0, BOYAU[0], BOYAU[1], pz0, pz1, T, sans=("x0", "x1"))
    z.quads += boite(S0, S1, SY0, SY1, SZ0, SZ1, T, trous={"x1": [(pz0, pz1, BOYAU[0], BOYAU[1])]},
                     tex_sol=TEX["roche_jeu"])
    z.eaux.append((S1, pz0, xi0, pz1, BOYAU[1] + 50))
    z.eaux.append((S0, SZ0, S1, SZ1, EAU_SALLE))
    for ny in (1, -1):
        z.quads.append(Quad([(S0, EAU_SALLE, SZ0), (S1, EAU_SALLE, SZ0), (S1, EAU_SALLE, SZ1), (S0, EAU_SALLE, SZ1)],
                            (0, ny, 0), TEX["eau"], solide=False, transparent=True))
    # un îlot de pierre au milieu de la salle (à l'air), l'étoile dessus
    cx, cz = (S0 + S1) // 2, (SZ0 + SZ1) // 2
    z.quads += bloc(cx - 260, cx + 260, SY0, EAU_SALLE + 60, cz - 260, cz + 260, P)
    etoile(z, 7, cx, EAU_SALLE + 260, cz)                                 # 8. le secret de la fontaine
    for k in range(3):
        piece_j(z, (px0 + px1) // 2, -300 - k * 380, (pz0 + pz1) // 2)
    ligne_pieces(z, (px0 - 100, BOYAU[0] + 150, (pz0 + pz1) // 2), (S1 + 100, BOYAU[0] + 150, (pz0 + pz1) // 2), 3)
    z.objets.append(obj("E_MODEL_1UP", cx, EAU_SALLE + 120, cz + 180, "bhv1Up"))


def etal(z, xc, zc, toile):
    """Un étal du marché : comptoir, poteaux, auvent rayé qui penche vers la place."""
    B = R("bois")
    q = bloc(xc - 380, xc + 380, 0, 280, zc - 150, zc + 150, B)
    x0, x1, ya, yb = xc - 460, xc + 460, 790, 650

    def y_auvent(x):
        return ya + (yb - ya) * (x - x0) / (x1 - x0)
    for (px, pz) in ((xc - 400, zc - 330), (xc + 400, zc - 330), (xc - 400, zc + 330), (xc + 400, zc + 330)):
        q += bloc(px - 22, px + 22, 0, int(y_auvent(px)) - 18, pz - 22, pz + 22, B)
    q += pan_epais(x0, x1, zc - 400, zc + 400, ya, yb, "x", toile, faite=False)
    # des fruits sur le comptoir (décor)
    for k, dz in enumerate((-90, 0, 90)):
        q += non_solide(prisme(xc - 200 + k * 200, zc + dz, 50, 280, 360, R("champignon") if k != 1 else R("feuillage"),
                               n=6, dessous=False))
    z.quads += q
    return int(y_auvent(xc))


def marche(z):
    # Quatre étals à l'ouest de la place
    hauteurs = []
    for k, zc in enumerate((1200, 2200, 3200, 4200)):
        hauteurs.append(etal(z, -1900, zc, V("auvent") if k % 2 == 0 else V("auvent_vert")))
    rouge(z, -1900, hauteurs[0] + 70, 1200)                                 # rouge 2 : un auvent
    rouge(z, -1900, hauteurs[3] + 70, 4200)                                 # rouge 3 : un autre auvent
    # caisses et tonneaux
    for (x, zz) in ((-2250, 1700), (-2250, 2700), (-1500, 3700)):
        z.quads += caisse(x, zz)
    z.quads += caisse(-2250, 1700, 240, 100)
    rouge(z, -2250, 520, 1700)                                              # rouge 4 : sur les caisses
    for (x, zz) in ((-2300, 3700), (-2100, 3700), (-1500, 1700)):
        z.quads += tonneau(x, zz)
    # Les pièces jaunes de la place
    AR_cercle(z, FONTAINE[0], 60, FONTAINE[1], 1000, 10)


def AR_cercle(z, cx, cy, cz, r, n):
    for k in range(n):
        a = k * 2 * math.pi / n
        piece_j(z, cx + r * math.cos(a), cy, cz + r * math.sin(a))


def boutique(z):
    x0, x1, z0, z1, h = BOUTIQUE
    q = maison(x0, x1, z0, z1, h, 450, V("crepi_jaune"), R("tuiles"), faite="z", portes=(), fenetres=False)
    zm = (z0 + z1) // 2
    q += fenetre_v("x", x0, (-1, 0, 0), zm, 300, 900, 360)                   # la vitrine
    q += fenetre_v("x", x0, (-1, 0, 0), z0 + 250, 0, 160, 260)                # la porte (décor)
    q += cheminee(x1 - 250, z1 - 300, h, 750)
    z.quads += q
    # l'auvent vert et le comptoir ; le marchand se tient devant
    z.quads += pan_epais(x0 - 420, x0, z0 + 150, z1 - 150, 560, 700, "x", V("auvent_vert"), faite=False)
    for zz in (z0 + 190, z1 - 190):
        z.quads += bloc(x0 - 400, x0 - 360, 0, 562, zz - 20, zz + 20, R("bois"))
    z.quads += bloc(x0 - 200, x0, 0, 280, zm - 450, zm + 450, R("bois"))
    rouge(z, x0 - 250, 720, zm + 500)                                       # rouge 5 : l'auvent de la boutique
    toad(z, x0 - 300, 0, zm, 141, 270, "marchand")
    # une enseigne : une étoile dorée au-dessus de la vitrine
    z.quads += non_solide(prisme(x0 - 30, zm, 110, 820, 900, R("or"), n=5, dessous=True))


def mairie(z):
    x0, x1, z0, z1, h = MAIRIE
    M = TEX["encadrement"]
    q = maison(x0, x1, z0, z1, h, 700, M, V("ardoise"), faite="x", portes=(), fenetres=True)
    q, cote = facade_porte(q, "S", z1, x0, x1, 0, h, M, 0)
    z.quads += q
    z.porte(cote, 0, 0, z1, 0x0C, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)
    DONNEES["porte_mairie"] = (0, 0, z1)            # (village.lua : il faut 30 étoiles ; la plaque au-dessus)
    # le porche : deux colonnes et un balcon (pièce rouge), un fronton, un mât et son drapeau
    for x in (-520, 520):
        z.quads += prisme(x, z1 + 300, 80, 0, 900, M, n=8)
    z.quads += bloc(-660, 660, 900, 960, z1, z1 + 420, M, dessous=True)
    z.quads += bloc(-660, 660, 960, 1100, z1 + 380, z1 + 420, M)          # le garde-corps (plein)
    rouge(z, 0, 1020, z1 + 220)                                             # rouge 6 : le balcon
    # des caisses pour monter au balcon
    for k, (xa, ht) in enumerate(((1260, 240), (1020, 480), (780, 720))):
        z.quads += bloc(xa, xa + 240, 0, ht, z1 + 180, z1 + 420, R("bois"))
    z.quads += bloc(-60, 60, h + 700, h + 1300, z0 + 900, z0 + 1020, R("bois"))   # mât sur le faîte
    for qq in _deux_faces([(60, h + 1050, z0 + 960), (460, h + 1050, z0 + 960), (460, h + 1280, z0 + 960),
                           (60, h + 1280, z0 + 960)], V("auvent"), (0, 0, 1)):
        z.quads.append(qq)
    # Un plan du bourg : le panneau devant la mairie
    z.objets.append(AR.panneau(-900, 0, z1 + 700))
    DONNEES["panneau_place"] = (-900, z1 + 700)
    toad(z, -700, 0, z1 + 500, 140, 0, "facteur")                           # le facteur


# ---------------------------------------------------------------------------
# Les maisons : grande rue, quartier bas (ouest), quartier haut (terrasses), autour du clocher
# ---------------------------------------------------------------------------
COULEURS = ["crepi_rose", "crepi_jaune", "crepi_bleu", "crepi_vert"]
# (x0, x1, z0, z1, base, hauteur, toit, faîte)
MAISONS_BAS = [
    # la grande rue
    (-2400, -800, 5000, 6000, 0, 900, 450, "x"), (-2400, -1000, 6200, 6900, 0, 800, 400, "x"),
    (800, 1800, 4900, 5900, 0, 1000, 450, "x"), (800, 2200, 6200, 7100, 0, 800, 400, "x"),   # (ruelle de la cabane des égouts)
    # le quartier bas, à l'ouest de la place
    (-6600, -5600, -900, 100, 0, 800, 400, "z"), (-5200, -4200, -900, 100, 0, 900, 450, "z"),
    (-3800, -2900, -900, 100, 0, 700, 380, "z"),
    (-6600, -5600, 700, 1800, 0, 900, 400, "z"), None,                  # (à la place : le théâtre)
    (-6600, -5600, 2400, 3400, 0, 800, 400, "z"), None,
    None,                                                               # (le parvis du théâtre)
    (-6600, -5500, 4100, 5100, 0, 900, 450, "x"), (-5000, -3900, 4100, 5200, 0, 800, 420, "x"),
    (-3400, -2800, 4300, 5000, 0, 700, 350, "z"),
    (-6500, -5600, 5700, 6600, 0, 700, 380, "x"),
    # au nord de la mairie, le long de la rue de la porte du nord
    (-1500, -700, -3600, -2500, 0, 900, 420, "z"), (-1500, -700, -5400, -4300, 0, 1000, 450, "z"),
    (-1500, -700, -6700, -6000, 0, 800, 400, "z"),
    (600, 1300, -3300, -2300, 0, 800, 400, "z"), (600, 1400, -6500, -5400, 0, 900, 420, "z"),
    (2000, 3000, -6700, -5600, 0, 900, 450, "x"), (2400, 3200, -2600, -1600, 0, 700, 380, "x"),
]
MAISONS_HAUT = [
    # terrasse 1 (y = 400)
    (-6800, -5900, -3500, -2700, 400, 700, 300, "x"), (-5700, -4800, -3500, -2700, 400, 750, 300, "x"),
    (-4600, -3700, -3500, -2700, 400, 700, 300, "x"),
    # terrasse 2 (y = 800), deux rangées
    (-6800, -6000, -4400, -3800, 800, 700, 250, "x"), (-5800, -5000, -4400, -3800, 800, 700, 250, "x"),
    (-4800, -4000, -4400, -3800, 800, 650, 250, "x"),
    (-6800, -5900, -5400, -4800, 800, 800, 300, "x"), (-5700, -4800, -5400, -4800, 800, 750, 300, "x"),
    # terrasse 3 (y = 1200)
    (-6800, -5900, -6400, -5800, 1200, 800, 300, "x"),
]
TOUR_ARRIVEE = (-5500, -4600, -6700, -5800, 1200, 1300)          # la maison-tour (toit plat) : fin de la course


def maisons(z):
    for k, maison_k in enumerate(MAISONS_BAS + MAISONS_HAUT):
        if maison_k is None:
            continue
        x0, x1, z0, z1, y, h, t, f = maison_k
        mur = V(COULEURS[k % 4]) if k % 5 != 3 else R("colombage")
        toit = R("tuiles") if k % 3 != 2 else V("ardoise")
        cote_porte = "S" if f == "x" else ("E" if x1 < 0 else "O")
        z.quads += maison_v(x0, x1, z0, z1, y, h, t, mur, toit, f, portes=(cote_porte,))
        if k % 2 == 0:
            z.quads += cheminee(x0 + 200, (z0 + z1) // 2 + (150 if f == "x" else 0), y + h, t + 300)
    # la maison-tour du quartier haut (toit-terrasse crénelé) : l'arrivée de la course sur les toits
    x0, x1, z0, z1, y, h = TOUR_ARRIVEE
    z.quads += bloc(x0, x1, y, y + h, z0, z1, R("pierre"), tex_cote=V("crepi_rose"))[0:5]
    for (a, b) in ((x0, x0 + 120), (x1 - 120, x1)):
        z.quads += bloc(a, b, y + h, y + h + 150, z0, z0 + 120, R("pierre"))
        z.quads += bloc(a, b, y + h, y + h + 150, z1 - 120, z1, R("pierre"))
    for (axe, fixe, n, a, b) in (("z", z1, (0, 0, 1), x0, x1), ("x", x1, (1, 0, 0), z0, z1)):
        for u in (a + (b - a) // 3, b - (b - a) // 3):
            z.quads += fenetre_v(axe, fixe, n, u, y + h - 400)
    DONNEES["arrivee_toits"] = ((x0 + x1) // 2, y + h, (z0 + z1) // 2, (x1 - x0) // 2, (z1 - z0) // 2)


def terrasses(z):
    F, P = R("pierre"), R("paves")
    T_ = TERRASSES
    for i, (x0, x1, z0, z1, y) in enumerate(T_):
        z.quads += rect("y", y, x0, x1, z0, z1, (0, 1, 0), P)
        z.quads += rect("x", x1, z0, z1, 0, y, (1, 0, 0), F)                 # face est
        y_sud = 0 if i == 0 else T_[i - 1][4]                                 # face sud, au-dessus de la terrasse d'avant
        z.quads += rect("z", z1, x0, x1, y_sud, y, (0, 0, 1), F)
        if i + 1 < len(T_):                                                   # face nord : ce qui dépasse à l'est
            z.quads += rect("z", z0, T_[i + 1][1], x1, 0, y, (0, 0, -1), F)
    (a0, a1, b0, b1, ya), (c0, c1, d0, d1, yb), (e0, e1, f0, f1, yc) = T_
    # les escaliers (rampes) : sol -> T1, T1 -> T2, T2 -> T3
    RAMPES = [(-3000, -2400, b1, b1 + 800, ya, 0), (-3400, -2800, d1, d1 + 800, yb, ya), (-4400, -3800, f1, f1 + 800, yc, yb)]
    for (x0, x1, za, zb, y_haut, y_bas) in RAMPES:
        z.quads += coin_rampe(x0, x1, za, zb, y_bas, y_haut, "z0", R("paves"), F, sans=("z0",))
    DONNEES["rampes_haut"] = [((x0 + x1) // 2, y_bas, zb - 60) for (x0, x1, za, zb, y_haut, y_bas) in RAMPES]
    # garde-corps de bois au bord des terrasses : des poteaux (avant, la main courante flottait seule),
    # une ouverture en haut de chaque escalier, et un mur invisible (on ne passe pas au travers ;
    # on peut sauter par-dessus)
    for i, (x0, x1, z0, z1, y) in enumerate(TERRASSES):
        rx0, rx1 = RAMPES[i][0], RAMPES[i][1]
        for (a, b) in ((x0 + 40, rx0), (rx1, x1)):
            if b - a < 100:
                continue
            z.quads += non_solide(bloc(a, b, y + 140, y + 170, z1 - 30, z1, R("bois")))
            n = max(1, (b - a) // 400)
            for k in range(n + 1):
                px = int(a + (b - a) * k / n)
                px = min(max(px, a + 20), b - 20)
                z.quads += bloc(px - 20, px + 20, y, y + 170, z1 - 35, z1 + 5, R("bois"))
            mur = bloc(a, b, y, y + 170, z1 - 40, z1, R("bois"))
            for qq in mur:
                qq.visible = False
            z.quads += mur
    # des pièces sur les rampes et les terrasses
    for (x0, x1, za, zb, y_haut, y_bas) in RAMPES:
        # (hauteur prise sur la pente : avant, les pièces du bas étaient à moitié dans la rampe)
        def y_pente(zz):
            return y_bas + (zb - zz) / (zb - za) * (y_haut - y_bas) + 60
        ligne_pieces(z, ((x0 + x1) // 2, y_pente(zb - 100), zb - 100), ((x0 + x1) // 2, y_pente(za + 100), za + 100), 4)
    # la course sur les toits : la dalle de départ (avec un fanion) et le Toad le Rapide
    dx, dz_ = -2200, -2100
    z.quads += non_solide(prisme(dx, dz_, 130, ya, ya + 8, R("or"), n=8, dessous=False))
    DONNEES["depart_toits"] = (dx, ya, dz_)
    z.objets.append(obj("E_MODEL_KOOPA_FLAG", dx + 180, ya, dz_, "bhvKoopaFlag"))
    toad(z, -2000, ya, -2600, 143, 0, "toad_rapide")
    # des caisses pour monter sur le premier toit (la maison de l'est de la terrasse 1)
    for (x, zz, h_) in ((-3450, -2500, 300), (-3450, -2250, 150)):
        z.quads += bloc(x - 130, x + 130, ya, ya + h_, zz - 125, zz + 125, R("bois"))
    # le bébé pingouin perdu : tout au fond de la terrasse 3, derrière la maison
    DONNEES["bebe_pingouin"] = (-6700, yc, -6750)
    z.objets.append(obj("E_MODEL_PENGUIN", -6700, yc, -6750, "bhvSmallPenguin"))
    # cordes à linge entre les maisons (décor)
    for (xa, xb, zz, y) in ((-5900, -5700, -3100, 1150), (-4800, -4600, -3100, 1150), (-6000, -5800, -4100, 1500)):
        z.quads += non_solide(bloc(xa, xb, y, y + 6, zz - 3, zz + 3, R("bois")))
        for k in range(3):
            x = xa + 30 + k * 60
            for qq in _deux_faces([(x, y - 120, zz), (x + 40, y - 120, zz), (x + 40, y, zz), (x, y, zz)],
                                  V("auvent") if k % 2 else V("auvent_vert"), (0, 0, 1)):
                z.quads.append(qq)


def clocher(z):
    x0, x1, z0, z1 = CLOCHER
    H = H_CLOCHER
    P, CO = R("pierre"), TEX["corniche"]
    q = bloc(x0, x1, 0, H, z0, z1, CO, tex_cote=P)
    xm = (x0 + x1) // 2
    q, cote = facade_porte(q, "S", z1, x0, x1, 0, H, P, xm)
    z.quads += q
    z.porte(cote, xm, 0, z1, 0x0B, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)
    # corniche, cadrans d'horloge sur les quatre faces
    z.quads += bloc(x0 - 60, x1 + 60, H, H + 60, z0 - 60, z1 + 60, CO, dessous=True)
    C = V("cadran")
    uv = [(0, 2048), (2048, 2048), (2048, 0), (0, 0)]
    yc0, yc1 = 2900, 3600
    zm = (z0 + z1) // 2
    for (pts, n) in (([(xm - 350, yc0, z1 + 3), (xm + 350, yc0, z1 + 3), (xm + 350, yc1, z1 + 3), (xm - 350, yc1, z1 + 3)], (0, 0, 1)),
                     ([(xm + 350, yc0, z0 - 3), (xm - 350, yc0, z0 - 3), (xm - 350, yc1, z0 - 3), (xm + 350, yc1, z0 - 3)], (0, 0, -1)),
                     ([(x1 + 3, yc0, zm + 350), (x1 + 3, yc0, zm - 350), (x1 + 3, yc1, zm - 350), (x1 + 3, yc1, zm + 350)], (1, 0, 0)),
                     ([(x0 - 3, yc0, zm - 350), (x0 - 3, yc0, zm + 350), (x0 - 3, yc1, zm + 350), (x0 - 3, yc1, zm - 350)], (-1, 0, 0))):
        z.quads.append(Quad(pts, n, C, uv=uv, solide=False))
    # le beffroi : quatre piliers, les abat-sons sombres, la flèche d'ardoise et sa boule dorée
    for (a, b) in ((x0, x0 + 220), (x1 - 220, x1)):
        for (c, d) in ((z0, z0 + 220), (z1 - 220, z1)):
            z.quads += bloc(a, b, H + 60, H + 900, c, d, P)
    for qq in (rect("z", z1 - 110, x0 + 220, x1 - 220, H + 60, H + 900, (0, 0, 1), P) +
               rect("z", z0 + 110, x0 + 220, x1 - 220, H + 60, H + 900, (0, 0, -1), P) +
               rect("x", x1 - 110, z0 + 220, z1 - 220, H + 60, H + 900, (1, 0, 0), P) +
               rect("x", x0 + 110, z0 + 220, z1 - 220, H + 60, H + 900, (-1, 0, 0), P)):
        qq.sombre = True
        z.quads.append(qq)
    z.quads += bloc(x0 - 80, x1 + 80, H + 900, H + 960, z0 - 80, z1 + 80, CO, dessous=True)
    z.quads += pyramide(x0 - 60, x1 + 60, z0 - 60, z1 + 60, H + 960, 1500, V("ardoise"), dessous=False)
    z.quads += non_solide(prisme(xm, zm, 70, H + 2400, H + 2560, R("or"), n=8, dessous=True))
    z.objets.append(AR.panneau(xm + 700, 0, z1 + 400))
    DONNEES["panneau_clocher"] = (xm + 700, z1 + 400)


THEATRE = (-5200, -4000, 600, 3600, 1300)        # x0, x1, z0, z1, hauteur (porte à l'est)


def theatre(z):
    """Le théâtre du bourg, à l'ouest de la Grand-Place : sa toile mène aux Coulisses (zone 5)."""
    x0, x1, z0, z1, h = THEATRE
    M = V("crepi_rose")
    q = maison(x0, x1, z0, z1, h, 550, M, V("ardoise"), faite="z", portes=(), fenetres=False)
    zm = (z0 + z1) // 2
    q, cote = facade_porte(q, "E", x1, z0, z1, 0, h, M, zm, tex_niche=TEX["cadre"])
    z.quads += q
    z.porte(cote, zm, 0, x1, 0x0E, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)
    # le péristyle : quatre colonnes, un fronton plat, une frise d'ampoules
    E_ = TEX["encadrement"]
    for dz in (-900, -350, 350, 900):
        z.quads += prisme(x1 + 350, zm + dz, 70, 0, 1050, E_, n=8)
    z.quads += bloc(x1, x1 + 480, 1050, 1180, zm - 1050, zm + 1050, E_, dessous=True)
    z.quads += non_solide(bloc(x1 + 480, x1 + 500, 1070, 1160, zm - 1000, zm + 1000, "f_ampoules"))
    # les affiches, de part et d'autre de la porte
    for dz in (-650, 650):
        z.quads.append(Quad([(x1, 250, zm + dz - 180), (x1, 250, zm + dz + 180), (x1, 750, zm + dz + 180),
                             (x1, 750, zm + dz - 180)], (1, 0, 0), "s_affiche", solide=False))
    DONNEES["porte_theatre"] = (x1, 0, zm)


def hutte_egouts(z):
    x0, x1, z0, z1 = HUTTE_EGOUTS
    q = maison(x0, x1, z0, z1, 700, 300, R("pierre"), V("ardoise"), faite="z", portes=(), fenetres=False)
    zm = (z0 + z1) // 2
    q, cote = facade_porte(q, "O", x0, z0, z1, 0, 700, R("pierre"), zm)
    z.quads += q
    z.porte(cote, zm, 0, x0, 0x0D, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)
    z.objets.append(AR.panneau(x0 - 500, 0, z1 + 150))
    DONNEES["panneau_egouts"] = (x0 - 500, z1 + 150)


def moulin_a_eau(z):
    """Le moulin à eau, sur sa jetée de pierre au nord du lac. La roue (acteur, comme les ailes du
    moulin de la route) tourne contre la face est ; ses aubes (planches) portent Mario jusqu'à la
    lucarne du grenier (étoile)."""
    jx0, jx1, jz0, jz1 = JETEE_MOULIN
    z.quads += bloc(jx0, jx1, FOND_LAC, 0, jz0, jz1, R("paves"), tex_cote=R("pierre"))
    x0, x1, z0, z1, h = MOULIN
    q = maison(x0, x1, z0, z1, h, 600, R("pierre"), R("tuiles"), faite="z", portes=("O",), fenetres=False)
    # la lucarne du grenier sur la face est : ouverture et petite pièce (le grenier) derrière
    gz0, gz1, gy0, gy1 = GRENIER
    q = [qq for qq in q if not (qq.normale == (1, 0, 0) and all(c[0] == x1 for c in qq.coins))]
    q += surface_trouee("x", x1, z0, z1, 0, h, (1, 0, 0), R("pierre"), [(gz0, gz1, gy0, gy1)])
    g = boite(x1 - 500, x1, gy0, gy1, gz0, gz1, R("bois"), sans=("x1",))
    q += g
    q += bloc(x1, x1 + 140, gy0 - 40, gy0, gz0 - 40, gz1 + 40, R("bois"), dessous=True)   # l'appui de la lucarne
    for u in (x0 + 350, x1 - 350):
        q += fenetre_v("z", z1, (0, 0, 1), u, 900)
    z.quads += q
    etoile(z, 8, x1 - 250, gy0 + 160, (gz0 + gz1) // 2)               # 9. la roue du moulin à eau
    mx, my, mz = ROUE["moyeu"]
    # l'axe de la roue, qui sort du mur
    z.quads += non_solide(bloc(x1, mx + 60, my - 40, my + 40, mz - 40, mz + 40, R("bois")))
    DONNEES["roue"] = ROUE
    for k in range(4):
        piece_j(z, x1 + 350, 200 + k * 300, mz + ROUE["rayon"] + 250)


# ---------------------------------------------------------------------------
# Zone 1 : le bourg
# ---------------------------------------------------------------------------
def habitants(z):
    """Les Toads du bourg (dialogues dans village.lua) et quelques décors de rue."""
    fx, fz = FONTAINE
    toad(z, 950, 0, fz + 1100, 142, 315, "commere")                         # la commère de la fontaine
    toad(z, -350, 0, 4250, 144, 0, "chef_cache")                            # Pipo, le chef de bande (cache-cache)
    toad(z, 450, 0, 6600, 145, 180, "garde_sud")                            # le garde de la porte du sud
    toad(z, 700, 0, ZI0 + 450, 146, 180, "garde_nord")                      # le garde de la porte du nord (lettre)
    toad(z, DONNEES["ponton_nord"][0], 0, DONNEES["ponton_nord"][2], 147, 90, "pecheur")   # le pêcheur (lettre)
    # le ramoneur, sur le faîte d'une maison de la terrasse 2 (lettre)
    x0, x1, z0, z1, y, h, t, f = MAISONS_HAUT[5]
    toad(z, (x0 + x1) // 2, y + h + t + 4, (z0 + z1) // 2, 148, 180, "ramoneur")
    # la maman pingouin, au bout du ponton du sud
    px, py, pz = DONNEES["ponton_sud"]
    z.objets.append(obj("E_MODEL_PENGUIN", px, py, pz, "bhvTuxiesMother", 5 << 24, 270))
    DONNEES["maman_pingouin"] = (px, py, pz)
    # les cinq petits Toads cachés (posés par le Lua : ils disparaissent quand on les trouve)
    DONNEES["caches"] = [(0, 0, MAIRIE[2] - 250),                          # derrière la mairie
                         (-2250, 240, 2700),                                # sur une caisse du marché
                         (7300, 60, 750),                                   # sur l'îlot du lac
                         (-3900, TERRASSES[2][4], -6800),                   # au fond de la terrasse 3
                         (-3000, H_MUR, Z_NORD + 250)]                      # sur le chemin de ronde du nord
    # réverbères, bancs, arbres
    for (x, zz) in ((-600, 4900), (600, 4900), (-950, 750), (950, 750), (-2500, 600), (2500, 4400), (-600, 6800)):
        z.quads += lanterne(x, zz)
    for (x, zz, r, hh, rc) in ((-6600, 7100, 110, 600, 350), (-3000, 3600, 100, 550, 380), (2000, -1100, 120, 650, 420),
                               (-2200, -800, 110, 600, 400), (3150, -5000, 100, 550, 380)):
        z.quads += arbre(x, zz, r, hh, rc)
    for (x, zz) in ((-1300, 2600), (1300, 2600)):
        z.quads += bloc(x - 60, x + 60, 0, 160, zz - 300, zz + 300, R("bois"))
    # les pièces de la grande rue et du quartier bas
    ligne_pieces(z, (0, 60, 6800), (0, 60, 5000), 5)
    ligne_pieces(z, (-5400, 60, 6200), (-5400, 60, 300), 7)          # (dans la ruelle : plus dans les maisons)
    ligne_pieces(z, (0, 60, -2000), (0, 60, -6200), 6)
    ligne_pieces(z, (3350, 60, -4000), (3350, 60, 4000), 6)
    ligne_pieces(z, (QUAI + 300, 60, 2000), (QUAI + 2800, 60, 2000), 6)      # le ponton du sud
    ligne_pieces(z, (QUAI + 300, 60, -2000), (QUAI + 2300, 60, -2000), 5)    # le ponton du nord
    AR_cercle(z, 7300, 120, 300, 450, 6)                                     # autour de l'arbre de l'îlot
    ligne_pieces(z, (-2600, TERRASSES[0][4] + 60, -1900), (-6600, TERRASSES[0][4] + 60, -1900), 8)
    ligne_pieces(z, (-4200, TERRASSES[1][4] + 60, -4600), (-6600, TERRASSES[1][4] + 60, -4600), 6)
    AR_cercle(z, (CLOCHER[0] + CLOCHER[1]) // 2, 60, (CLOCHER[2] + CLOCHER[3]) // 2, 900, 8)
    ligne_pieces(z, (1000, 60, 7300), (3000, 60, 7300), 5)
    ligne_pieces(z, (-1650, 60, -3800), (-1650, 60, -6600), 6)
    # des pièces rouges ailleurs dans le marché
    rouge(z, 350, 60, 2200)                                                 # rouge 7 : au fond du bassin de la fontaine
    rouge(z, -2000, 60, -450)                                               # rouge 8 : sous l'arbre du coin de la place
    # l'étoile des 8 pièces rouges apparaît au-dessus de la fontaine
    z.objets.append(obj("MODEL_NONE", fx, 1400, fz, "bhvHiddenRedCoinStar", 9 << 24))
    DONNEES["etoile_rouges"] = (fx, 1400, fz)
    # quelques Goombas dans le quartier bas
    for (x, zz) in ((-4600, 3800), (-5600, 1300), (-3000, -400)):
        z.objets.append(obj("E_MODEL_GOOMBA", x, 0, zz, "bhvGoomba"))


def zone_bourg():
    z = Zone(1, spawn=(ARRIVEE[0], ARRIVEE[1], ARRIVEE[2], 180), noeud_test=0x0A, warps_defaut=False,
             musique="SEQ_LEVEL_WATER", fond="BACKGROUND_OCEAN_SKY", terrain="TERRAIN_STONE",
             ambiante=(0x80, 0x80, 0x80), diffuse=(0xFF, 0xFF, 0xF0))
    z.lointain = 32000
    n = numero("LEVEL_VILLAGE")
    z.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n,
                "WARP_NODE(0xF1, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n]
    # Le retour de la Vallée du Miroir : devant la porte du nord, dos au rempart
    z.objets.append(obj("MODEL_NONE", 0, 0, ZI0 + 400, "bhvInstantActiveWarp", 0x16 << 16, 0))
    z.warps.append("WARP_NODE(0x16, %s, 0x01, 0x16, WARP_NO_CHECKPOINT)," % n)
    terrain(z)
    lac(z)
    remparts(z)
    fontaine(z)
    # la Grand-Place : un dallage clair (décalque), percé au fond du bassin
    z.quads += non_solide(surface_trouee("y", 0, PLACE[0], PLACE[1], PLACE[2], PLACE[3], (0, 1, 0), TEX["dallage"], [PUITS]))
    marche(z)
    boutique(z)
    mairie(z)
    terrasses(z)
    maisons(z)
    clocher(z)
    hutte_egouts(z)
    theatre(z)
    moulin_a_eau(z)
    habitants(z)
    DONNEES["porte_sud"] = (0, 0, ZI1 + 250)
    return z


# ---------------------------------------------------------------------------
# Zone 2 : l'intérieur du clocher
# ---------------------------------------------------------------------------
CL = 800                    # demi-côté de la salle du clocher
H_CL = 5200
Y_ANNEAU = 4200             # le plancher du haut (un anneau le long des murs) et le dessus de la cloche
ENGRENAGES = [(0, 2000, 0, 0x60), (0, 3000, 0, -0x80)]       # x, y, z, vitesse (oAngleVelYaw)


def zone_clocher():
    z = Zone(2, spawn=(0, 0, 500, 180), noeud_test=0x09, warps_defaut=False, musique="SEQ_LEVEL_SLIDE",
             fond="BACKGROUND_OCEAN_SKY", ambiante=(0x70, 0x68, 0x60), diffuse=(0xFF, 0xF0, 0xD8))
    n = numero("LEVEL_VILLAGE")
    z.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n,
                "WARP_NODE(0xF1, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n]
    P, B = R("pierre"), R("bois")
    # les abat-sons du beffroi, en haut : on voit le ciel
    ouv = [("S", 0, 0)] + [(c, 0, 4500, 900, 500, 0) for c in ("N", "S", "E", "O")]
    z.quads += piece(-CL, CL, 0, H_CL, -CL, CL, ouvertures=ouv, tex_sol=B, tex_mur=P, tex_plafond=B)
    z.porte("S", 0, 0, CL, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=False)
    for c, (axe, fixe, nn) in (("N", ("z", -CL, (0, 0, 1))), ("S", ("z", CL, (0, 0, -1))),
                               ("E", ("x", CL, (-1, 0, 0))), ("O", ("x", -CL, (1, 0, 0)))):
        if axe == "z":
            z.quads += bloc(-470, 470, 4440, 4500, fixe - 60 if fixe > 0 else fixe, fixe if fixe > 0 else fixe + 60, P, dessous=True)
        else:
            z.quads += bloc(fixe - 60 if fixe > 0 else fixe, fixe if fixe > 0 else fixe + 60, 4440, 4500, -470, 470, P, dessous=True)
    for c in ("N", "S", "E", "O"):            # l'épaisseur des abat-sons (tableaux et linteau)
        s_ = {"N": -1, "S": 1, "E": 1, "O": -1}[c]
        if c in ("N", "S"):
            f0, f1 = sorted((s_ * CL, s_ * (CL + 80)))
            z.quads += rect("x", -450, f0, f1, 4500, 5000, (1, 0, 0), P) + rect("x", 450, f0, f1, 4500, 5000, (-1, 0, 0), P)
            z.quads += rect("y", 5000, -450, 450, f0, f1, (0, -1, 0), P) + rect("y", 4500, -450, 450, f0, f1, (0, 1, 0), P)
        else:
            f0, f1 = sorted((s_ * CL, s_ * (CL + 80)))
            z.quads += rect("z", -450, f0, f1, 4500, 5000, (0, 0, 1), P) + rect("z", 450, f0, f1, 4500, 5000, (0, 0, -1), P)
            z.quads += rect("y", 5000, f0, f1, -450, 450, (0, -1, 0), P) + rect("y", 4500, f0, f1, -450, 450, (0, 1, 0), P)
    # Les corniches de bois en spirale le long des murs (dans le sens des aiguilles d'une montre)
    chemin = []
    I = CL - 160                     # milieu des corniches
    tour = [(I, CL - 300), (I, -I), (-I, -I), (-I, I), (I, I)]    # depuis le coin sud-est, vers le nord
    pts = []
    for (a, b) in zip(tour, tour[1:]):
        l = math.hypot(b[0] - a[0], b[1] - a[1])
        k = int(l // 470)
        for i in range(k):
            t = (i + 0.5) / k
            pts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    corniches = []
    y, i = 220, 0
    while y <= Y_ANNEAU - 220:
        if y not in (2020, 3020):        # là, on passe par l'engrenage du milieu
            corniches.append((int(round(pts[i % len(pts)][0])), y, int(round(pts[i % len(pts)][1]))))
        y += 200
        i += 1
    for (x, y, zz) in corniches:
        if abs(abs(x) - I) <= 1:          # contre le mur est ou ouest
            x0, x1 = (CL - 320, CL) if x > 0 else (-CL, -CL + 320)
            z0, z1 = zz - 170, zz + 170
        else:                             # contre le mur nord ou sud
            z0, z1 = (CL - 320, CL) if zz > 0 else (-CL, -CL + 320)
            x0, x1 = x - 170, x + 170
        z.quads += bloc(x0, x1, y - 50, y, z0, z1, B, dessous=True)
        if (y // 200) % 3 == 0:
            piece_j(z, x, y + 60, zz)
    DONNEES["corniches_clocher"] = corniches
    # L'anneau du haut, les poutres vers la cloche, la cloche (on y fait une attaque au sol)
    A = Y_ANNEAU
    for (x0, x1, z0, z1) in ((-80, 80, -CL, -220), (-80, 80, 220, CL), (-CL, -220, -80, 80), (220, CL, -80, 80)):
        z.quads += bloc(x0, x1, A - 60, A, z0, z1, B, dessous=True)        # quatre poutres, du mur à la cloche
    for (r, ya, yb) in ((450, 3500, 3640), (400, 3640, 3780), (330, 3780, 3920), (220, 3920, A)):
        z.quads += prisme(0, 0, r, ya, yb, V("bronze"), n=16, dessous=True)
    z.quads += bloc(-30, 30, A, H_CL, -30, 30, B)                         # la corde / l'attache
    z.quads += bloc(-CL, CL, 4900, 4980, -50, 50, B, dessous=True)          # la poutre de la cloche
    DONNEES["cloche"] = (0, A, 0, 220)
    DONNEES["engrenages"] = ENGRENAGES
    # deux grands engrenages décoratifs aux murs est et ouest (posés par le Lua), à moitié dans le mur ;
    # un bloc invisible les rend solides (avant, Mario passait à moitié au travers)
    MURS = [(CL - 30, 1400, 200), (-CL + 30, 2600, -200)]
    DONNEES["engrenages_murs"] = MURS
    for (x, y, zz) in MURS:
        x0, x1 = (x - 30, CL) if x > 0 else (-CL, x + 30)
        for qq in bloc(x0, x1, y - 450, y + 450, zz - 450, zz + 450, P):
            qq.visible = False
            z.quads.append(qq)
    z.objets.append(obj("E_MODEL_1UP", 0, A + 60, -CL + 150, "bhv1Up"))
    return z


# ---------------------------------------------------------------------------
# Zone 3 : la mairie (le maire, et des cadres vides : les futurs tableaux)
# ---------------------------------------------------------------------------
MX, MZ, MH = 1800, 2000, 1600
CADRES = [("O", -MX, -700), ("O", -MX, 700), ("E", MX, -700), ("E", MX, 700)]      # côté, mur, centre


def zone_mairie():
    z = Zone(3, spawn=(0, 0, 1400, 180), noeud_test=0x09, warps_defaut=False, musique="SEQ_LEVEL_INSIDE_CASTLE",
             ambiante=(0x70, 0x68, 0x60), diffuse=(0xFF, 0xF0, 0xE0))
    n = numero("LEVEL_VILLAGE")
    z.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n,
                "WARP_NODE(0xF1, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n]
    z.quads += piece(-MX, MX, 0, MH, -MZ, MZ, ouvertures=[("S", 0, 0)], tex_sol="c_marbre", tex_mur="c_boiserie",
                     tex_plafond=TEX["plafond"])
    z.porte("S", 0, 0, MZ, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=False)
    # le tapis rouge, de la porte au bureau du maire
    z.quads += non_solide(rect("y", 0, -300, 300, -1300, MZ - 100, (0, 1, 0), "c_tapis"))
    # le bureau du maire, ses bibliothèques, deux colonnes de chaque côté
    z.quads += bloc(-600, 600, 0, 300, -1700, -1400, R("bois"))
    for x in (-1400, -1000, 1000, 1400):
        z.quads += bloc(x - 180, x + 180, 0, 1000, -MZ, -MZ + 260, R("bois"))
    for x in (-1100, 1100):
        for zz in (-1200, 1200):
            z.quads += prisme(x, zz, 110, 0, MH, TEX["encadrement"], n=8)
    toad(z, 0, 0, -1150, 149, 0, "maire")
    # Les tableaux : le château de Peach, la Fête Foraine, la Galerie sans fin, et le tableau secret (Les
    # Deux Époques : voilé, il se peint au fil des étoiles du mod). Devant chacun, un point d'arrivée.
    DONNEES["cadres_mairie"] = []
    noeuds = {"chateau": 0x0B, "fete": 0x0C, "labyrinthe": 0x0D, "epoques": 0x0E}
    DONNEES["sorties_mairie"] = {k: {"etoile": v[0], "mort": v[1]} for k, v in SORTIES_VRAIS_NIVEAUX.items()}
    for (cote, mur, c) in CADRES:
        nom = TABLEAUX_MAIRIE.get((cote, c))
        z.quads += G.tableau(cote, mur, c, 300, 700, 800, ("tableau_" + nom) if nom else R("pied"), cadre=R("or"))
        if nom:
            nn = noeuds[nom]
            ax = mur + (500 if cote == "O" else -500)
            z.warps.append("WARP_NODE(0x%02X, %s, 0x03, 0x%02X, WARP_NO_CHECKPOINT)," % (nn, n, nn))
            z.objets.append(obj("MODEL_NONE", ax, 0, c, "bhvInstantActiveWarp", nn << 16, 90 if cote == "O" else 270))
            if nom in SORTIES_VRAIS_NIVEAUX:
                # comme les tableaux du château : on en ressort en sautant (après une étoile : menu de
                # sauvegarde) ou en tombant à plat ventre (après une chute, ou « Quitter le niveau »)
                ne, nm = SORTIES_VRAIS_NIVEAUX[nom]
                # (Mario sort à reculons, tourné vers le tableau, comme au château)
                sx = mur + (200 if cote == "O" else -200)
                for (nd, comp) in ((ne, "bhvPaintingStarCollectWarp"), (nm, "bhvPaintingDeathWarp")):
                    z.warps.append("WARP_NODE(0x%02X, %s, 0x03, 0x%02X, WARP_NO_CHECKPOINT)," % (nd, n, nd))
                    z.objets.append(obj("MODEL_NONE", sx, 420, c, comp, nd << 16, 270 if cote == "O" else 90))
        nx = 1 if cote == "O" else -1
        fx = mur + nx * 4
        z.quads.append(Quad([(fx, 160, c - 110), (fx, 160, c + 110), (fx, 230, c + 110), (fx, 230, c - 110)],
                            (nx, 0, 0), R("or"), solide=False))
        DONNEES["cadres_mairie"].append({"mur": mur, "centre": c, "bas": 300, "haut": 1100, "cote": cote,
                                         "tableau": nom or ""})
    # des lustres (décor) et quelques pièces sur les bibliothèques
    for zz in (-600, 600):
        z.quads += non_solide(prisme(0, zz, 260, MH - 260, MH - 200, R("or"), n=8, dessous=True))
        z.quads += non_solide(bloc(-10, 10, MH - 200, MH, zz - 10, zz + 10, R("or")))
    for x in (-1400, -1000, 1000, 1400):
        piece_j(z, x, 1060, -MZ + 130)
    return z


# ---------------------------------------------------------------------------
# Zone 5 : la salle du théâtre (la toile du fond de scène mène aux Coulisses)
# ---------------------------------------------------------------------------
TX, TZ, TH = 1500, 2200, 1900
SCENE = (400, -TZ + 1300)          # hauteur de la scène, son bord
TOILE = (0, 500, 1800, 1000)       # centre x, bas, largeur, hauteur (sur le mur du nord)
SORTIES_THEATRE = (0x2C, 0x1C)     # devant la toile : après une étoile, après une chute (ou « Quitter »)


def zone_theatre():
    z = Zone(5, spawn=(0, 0, TZ - 600, 180), noeud_test=0x09, warps_defaut=False, musique="SEQ_LEVEL_INSIDE_CASTLE",
             ambiante=(0x60, 0x54, 0x58), diffuse=(0xFF, 0xE8, 0xD0))
    n = numero("LEVEL_VILLAGE")
    z.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n,
                "WARP_NODE(0xF1, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n]
    z.quads += piece(-TX, TX, 0, TH, -TZ, TZ, ouvertures=[("S", 0, 0)], tex_sol="s_plancher", tex_mur="c_boiserie",
                     tex_plafond=TEX["plafond"])
    z.porte("S", 0, 0, TZ, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=False)
    Vl = "s_velours"
    ys, zs = SCENE
    # la scène, son rideau de devant (relevé), les rideaux des côtés, les marches
    z.quads += bloc(-TX, TX, 0, ys, -TZ, zs, "s_plancher", tex_cote=R("bois"))
    for (a, b) in ((-TX, -TX + 260), (TX - 260, TX)):
        z.quads += bloc(a, b, ys, TH, zs - 200, zs, Vl)
    z.quads += non_solide(bloc(-TX + 260, TX - 260, TH - 380, TH, zs - 200, zs, Vl, dessous=True))
    for (x, sens) in ((-1050, -1), (1050, 1)):
        z.quads += bloc(x - 200, x + 200, 0, 130, zs, zs + 260, R("bois"))
        z.quads += bloc(x - 200, x + 200, 0, 260, zs, zs + 130, R("bois"))
    # la toile du fond de scène (un tableau : on y plonge) ; devant, les deux points de sortie
    cx, bas, larg, haut = TOILE
    z.quads += G.tableau("N", -TZ, cx, bas, larg, haut, "tableau_coulisses", cadre=R("or"))
    ne, nm = SORTIES_THEATRE
    for (nd, comp) in ((ne, "bhvPaintingStarCollectWarp"), (nm, "bhvPaintingDeathWarp")):
        z.warps.append("WARP_NODE(0x%02X, %s, 0x05, 0x%02X, WARP_NO_CHECKPOINT)," % (nd, n, nd))
        z.objets.append(obj("MODEL_NONE", cx, ys + 420, -TZ + 200, comp, nd << 16, 180))
    DONNEES["toile_theatre"] = {"plan": -TZ, "centre": cx, "bas": bas, "haut": bas + haut, "largeur": larg}
    DONNEES["sorties_theatre"] = {"etoile": ne, "mort": nm, "zone": 5}
    # les fauteuils : quatre rangées de part et d'autre de l'allée
    for k, zz in enumerate((-300, 300, 900, 1500)):
        for (a, b) in ((-TX + 150, -300), (300, TX - 150)):
            z.quads += bloc(a, b, 0, 180, zz, zz + 260, Vl, tex_cote=Vl)
            z.quads += bloc(a, b, 0, 420 + 40 * k, zz + 260, zz + 330, Vl, tex_cote=Vl)
    # un lustre
    z.quads += non_solide(prisme(0, 600, 300, TH - 320, TH - 260, R("or"), n=8, dessous=True))
    z.quads += non_solide(bloc(-10, 10, TH - 260, TH, 590, 610, R("or")))
    return z


# ---------------------------------------------------------------------------
# Zone 4 : les égouts
# ---------------------------------------------------------------------------
EAU_HAUTE, EAU_BASSE_CANAL, EAU_BASSE_CITERNE = -700, -1250, -2450
CANAL = (-350, 350, -6000, 600)          # le canal (x0, x1, z0, z1), fond à -1300
CITERNE = (-1800, 1800, -9500, -6000)   # fond à -2600
FOND_CANAL, FOND_CITERNE, Y_QUAIS, VOUTE = -1300, -2600, -600, 300
VANNE = (3200, -2950)                   # le centre du disque de la vanne (on y fait une attaque au sol)


def zone_egouts():
    z = Zone(4, spawn=(650, 0, 2300, 180), noeud_test=0x09, warps_defaut=False, musique="SEQ_LEVEL_UNDERGROUND",
             ambiante=(0x50, 0x52, 0x4C), diffuse=(0xC8, 0xD0, 0xB8))
    n = numero("LEVEL_VILLAGE")
    z.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n,
                "WARP_NODE(0xF1, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % n]
    T, P, Pv = V("egout"), R("pierre"), R("paves")
    # la salle d'entrée (porte au sud), l'escalier qui descend au quai est
    z.quads += piece(-200, 1500, 0, 700, 1600, 2800, ouvertures=[("S", 650, 0), ("N", 650, 0, 400, 700, 0)],
                     tex_sol=Pv, tex_mur=T, tex_plafond=T)
    z.porte("S", 650, 0, 2800, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=False)
    z.quads += boite(450, 850, Y_QUAIS, 700, 600, 1600, T, sans=("z0", "z1", "y0"))
    z.quads += coin_rampe(450, 850, 600, 1600, Y_QUAIS, 0, "z1", Pv, T, sans=("z1", "x0", "x1"))
    z.quads += rect("z", 600, 450, 850, VOUTE, 700, (0, 0, 1), T)          # au-dessus de la voûte de la galerie
    # la grande galerie : le canal entre deux quais, sous une voûte
    cx0, cx1, cz0, cz1 = CANAL
    GX = 900
    z.quads += boite(-GX, GX, FOND_CANAL, VOUTE, cz0, cz1, T, sans=("y0", "z0"),
                     trous={"z1": [(450, 850, Y_QUAIS, 700)], "x1": [(-3200, -2700, Y_QUAIS, 0)]})
    z.quads += rect("y", FOND_CANAL, cx0, cx1, cz0, cz1, (0, 1, 0), TEX["roche_jeu"])
    for (xa, xb, nx) in ((-GX, cx0, 1), (cx1, GX, -1)):
        z.quads += rect("y", Y_QUAIS, xa, xb, cz0, cz1, (0, 1, 0), Pv)
        bord = cx0 if nx == 1 else cx1
        z.quads += rect("x", bord, cz0, cz1, FOND_CANAL, Y_QUAIS, (nx, 0, 0), T)
    for (xa, xb) in ((-GX, cx0), (cx1, GX)):                              # le bout des quais (côté citerne)
        z.quads += rect("z", cz0, xa, xb, FOND_CANAL, Y_QUAIS, (0, 0, -1), T)
    for zz in (-1500, -4000):                                              # deux passerelles
        z.quads += bloc(cx0, cx1, Y_QUAIS - 40, Y_QUAIS, zz - 150, zz + 150, R("bois"), dessous=True)
    # le tunnel de la vanne (à l'est) et la salle de la vanne
    z.quads += boite(GX, 2600, Y_QUAIS, 0, -3200, -2700, T, sans=("x0", "x1"), tex_sol=Pv)
    vx0, vx1, vz0, vz1 = 2600, 4000, -3700, -2200
    z.quads += boite(vx0, vx1, Y_QUAIS, 500, vz0, vz1, T, trous={"x0": [(-3200, -2700, Y_QUAIS, 0)]}, tex_sol=Pv)
    vx, vz = VANNE
    z.quads += prisme(vx, vz, 220, Y_QUAIS, Y_QUAIS + 40, V("bronze"), n=12)
    # la grande roue de la vanne, contre le mur du fond (décor)
    for k in range(12):
        a = 2 * math.pi * k / 12
        zz, yy = vz + int(480 * math.cos(a)), 0 + int(480 * math.sin(a)) - 80
        z.quads += non_solide(bloc(vx1 - 60, vx1, yy - 40, yy + 40, zz - 40, zz + 40, V("bronze")))
    z.quads += non_solide(bloc(vx1 - 70, vx1, -120, -40, vz - 480, vz + 480, V("bronze")))
    z.quads += non_solide(bloc(vx1 - 70, vx1, -520, 360, vz - 40, vz + 40, V("bronze")))
    DONNEES["vanne"] = (vx, Y_QUAIS + 40, vz, 220)
    # La citerne, au bout de la galerie : profonde, l'étoile au fond (il faut la vider)
    ix0, ix1, iz0, iz1 = CITERNE
    z.quads += boite(ix0, ix1, FOND_CITERNE, VOUTE, iz0, iz1, T, tex_sol=TEX["roche_jeu"],
                     trous={"z1": [(-GX, GX, FOND_CANAL, VOUTE)]})
    # la galerie se termine sur un balcon ; un escalier de service descend le long du mur est
    z.quads += bloc(ix0, ix1, Y_QUAIS - 60, Y_QUAIS, iz1 - 300, iz1, Pv, dessous=True)
    y = Y_QUAIS - 220
    zz = iz1 - 500
    marches = []
    while y > FOND_CITERNE + 150:        # (la dernière marche à 180 du fond : on y remonte d'un saut)
        z.quads += bloc(ix1 - 400, ix1, y - 60, y, zz - 220, zz, P, dessous=True)
        marches.append((ix1 - 200, y, zz - 110))
        y -= 200
        zz -= 330
    z.quads += bloc(-200, 200, FOND_CITERNE, FOND_CITERNE + 180, -7950, -7550, P)
    etoile(z, 6, 0, FOND_CITERNE + 340, -7750)                         # 7. la vanne des égouts
    for k in range(8):
        a = 2 * math.pi * k / 8
        piece_j(z, 900 * math.cos(a), FOND_CITERNE + 60, -7750 + 900 * math.sin(a))
    # l'eau (boîtes 0 : canal, 1 : citerne) ; la surface est un acteur que le Lua monte et descend
    z.eaux.append((cx0, cz0, cx1, cz1, EAU_HAUTE))
    z.eaux.append((ix0, iz0, ix1, iz1, EAU_HAUTE))
    DONNEES["eaux_egouts"] = {"haute": EAU_HAUTE, "basse_canal": EAU_BASSE_CANAL, "basse_citerne": EAU_BASSE_CITERNE,
                              "citerne": CITERNE, "canal": CANAL}
    # habitants : le gardien (indice), des chauves-souris, des Bubs dans la citerne
    toad(z, 1200, 0, 2000, 157, 0, "gardien")
    for (x, zz) in ((-600, -1000), (600, -3500), (-600, -5200)):
        z.objets.append(obj("E_MODEL_SWOOP", x, VOUTE - 120, zz, "bhvSwoop"))
    for (x, zz) in ((-800, -7400), (800, -8300)):
        z.objets.append(obj("E_MODEL_BUB", x, -1200, zz, "bhvBub"))
    ligne_pieces(z, (650, Y_QUAIS + 60, 300), (650, Y_QUAIS + 60, -5600), 8)
    ligne_pieces(z, (1100, Y_QUAIS + 60, -2950), (2500, Y_QUAIS + 60, -2950), 4)
    return z


# ---------------------------------------------------------------------------
# Les acteurs (objets mobiles posés par village.lua)
# ---------------------------------------------------------------------------
def acteurs_village():
    # La roue du moulin à eau : jante, rayons, aubes (dans le plan y-z ; elle tourne autour de x)
    r = ROUE["rayon"]
    q = []
    n = 16
    for i in range(n):
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        for (rr, x) in ((r - 60, -60), (r - 60, 60)):
            pa = (x, int(rr * math.sin(a0)), int(rr * math.cos(a0)))
            pb = (x, int(rr * math.sin(a1)), int(rr * math.cos(a1)))
            pa2 = (x, int((rr - 70) * math.sin(a0)), int((rr - 70) * math.cos(a0)))
            pb2 = (x, int((rr - 70) * math.sin(a1)), int((rr - 70) * math.cos(a1)))
            for nx in (1, -1):
                q.append(Quad([pa, pb, pb2, pa2], (nx, 0, 0), "act_r_bois", solide=False))
    for k in range(ROUE["n"]):
        a = 2 * math.pi * k / ROUE["n"]
        ca, sa = math.cos(a), math.sin(a)
        # rayon (une poutre de x = -60 à 60)
        for nx in (1, -1):
            w = 30
            q.append(Quad([(nx * 61, int(-w * ca), int(w * sa)), (nx * 61, int(-w * ca + r * sa), int(w * sa + r * ca)),
                           (nx * 61, int(w * ca + r * sa), int(-w * sa + r * ca)), (nx * 61, int(w * ca), int(-w * sa))],
                          (nx, 0, 0), "act_r_bois", solide=False))
    q += non_solide(bloc(-80, 80, -90, 90, -90, 90, "act_r_bois", dessous=True))
    acteur("roue_moulin", q, rayon=1300)
    # Les engrenages du clocher : un disque de bronze à dents (on marche dessus, il tourne)
    q = prisme(0, 0, 330, -60, 0, "act_v_bronze", n=16, dessous=True)
    for k in range(12):
        a = 2 * math.pi * k / 12
        cx, cz = int(390 * math.cos(a)), int(390 * math.sin(a))
        q += bloc(cx - 55, cx + 55, -60, 0, cz - 55, cz + 55, "act_v_bronze", dessous=True)
    acteur("engrenage", q, rayon=700)
    # L'engrenage décoratif des murs (sans collision : le niveau a un bloc invisible à sa place), centré
    # sur son épaisseur (60) : il tourne sans sortir de son bloc
    q = prisme(0, 0, 330, -30, 30, "act_v_bronze", n=16, dessous=True)
    for k in range(12):
        a = 2 * math.pi * k / 12
        cx, cz = int(390 * math.cos(a)), int(390 * math.sin(a))
        q += bloc(cx - 55, cx + 55, -30, 30, cz - 55, cz + 55, "act_v_bronze", dessous=True)
    acteur("engrenage_deco", non_solide(q), rayon=700)
    # L'eau des égouts : la surface du canal et celle de la citerne (montées et descendues par le Lua)
    for (nom, (x0, x1, z0, z1)) in (("eau_canal", CANAL), ("eau_citerne", CITERNE)):
        q = []
        for ny in (1, -1):
            for (za, zb) in [(za, min(za + 2000, z1)) for za in range(z0, z1, 2000)]:
                q.append(Quad([(x0, 0, za), (x1, 0, za), (x1, 0, zb), (x0, 0, zb)], (0, ny, 0), TEX["eau"],
                              solide=False, transparent=True))
        acteur(nom, q, rayon=12000)   # centré à l'origine : la citerne va jusqu'à z = -9500


# ---------------------------------------------------------------------------

def ecrire_donnees():
    """donnees_village.lua : les positions dont le Lua a besoin (généré, ne pas modifier)."""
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
    lignes = ["-- Généré par outils/aventure_village.py : ne pas modifier à la main.",
              "-- Positions de Bourg-Champignon utiles au Lua (village.lua).",
              "VILLAGE_DONNEES = {"]
    for k in sorted(DONNEES):
        lignes.append("    %s = %s," % (k, lua(DONNEES[k])))
    lignes.append("    etoiles = {")
    for idx in sorted(ETOILES):
        lignes.append("        [%d] = %s," % (idx, lua(ETOILES[idx])))
    lignes.append("    },")
    lignes.append("}")
    G._ecrire(os.path.join(G.DOSSIER_MOD, "donnees_village.lua"), "\n".join(lignes) + "\n")


def village():
    ETOILES.clear()
    DONNEES.clear()
    z1 = zone_bourg()
    z2 = zone_clocher()
    z3 = zone_mairie()
    z4 = zone_egouts()
    z5 = zone_theatre()
    relier("LEVEL_VILLAGE", z1, 0x0B, z2, 0x0A)
    relier("LEVEL_VILLAGE", z1, 0x0C, z3, 0x0A)
    relier("LEVEL_VILLAGE", z1, 0x0D, z4, 0x0A)
    relier("LEVEL_VILLAGE", z1, 0x0E, z5, 0x0A)
    for zz in (z1, z2, z3, z4, z5):
        zz.quads = decouper(zz.quads)
    ecrire_niveau("village", "LEVEL_VILLAGE", [z1, z2, z3, z4, z5])
    acteurs_village()
    ecrire_donnees()
    n = sum(1 for zz in (z1, z2, z3, z4) for o in zz.objets if "YELLOW_COIN" in o)
    print("Bourg-Champignon : %d pièces jaunes, %d rouges, %d étoiles posées" %
          (n, sum(1 for o in z1.objets if "RED_COIN" in o), len(ETOILES)))


if __name__ == "__main__":
    village()
