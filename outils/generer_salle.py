#!/usr/bin/env python3
"""
Générateur de niveaux pour sm64coopdx (DynOS).

On décrit des salles avec des « boîtes » (pièces, plateformes, murs) et des
portes ; ce script écrit le code C des niveaux (géométrie, collisions,
scripts) dans le dossier du mod. Le jeu compile ce code en fichiers .lvl au
démarrage.

Usage :
    python3 outils/generer_salle.py

Unités : celles de SM64. Mario mesure environ 160 unités de haut, un saut
simple monte d'environ 220, un double saut d'environ 350. L'axe Y est la
hauteur. Les côtés d'une pièce : "N" (z minimum), "S" (z maximum),
"O" (x minimum), "E" (x maximum).
"""

import math
import os
from collections import deque

DOSSIER_MOD = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mods", "chateau-secret")

TAILLE_TUILE = 256  # une répétition de texture tous les N unités

# Textures d'origine du jeu (32x32, RGBA16). Voir le README pour la liste.
# Les salles du château utilisent des textures dessinées pour le mod (outils/dessiner_textures.py,
# préfixe c_) ; les niveaux des tableaux gardent celles du jeu.
TEX = {
    "sol":        "c_marbre",          # damier de marbre crème et rose
    "mur":        "c_pierre",          # pierre de taille claire
    "plafond":    "c_boiserie",        # lames de bois et poutres
    "plateforme": "c_dalles",          # dalles de pierre
    "tapis":      "c_tapis",           # tapis royal
    "pierre":     "c_tour",            # pierre bleutée (colonnes, Tour)
    "dallage":    "c_dalles",          # dalles de pierre irrégulières
    "lave":       "c_lave",
    "sable":      "c_sable",           # sol de l'arène
    "haie":       "c_haie",            # murs du labyrinthe
    "planches_tour": "c_planches",     # plateformes de la Tour
    "vitrail":    "c_vitrail",         # (ancien) vitraux
    "fenetre":    "outside_09005800",  # fenêtre grillagée de l'extérieur du château (fenêtres de la Tour)
    "brique_chateau": "outside_09006800",  # briques des murs de la cour (rempart de la route)
    "laby_mur":   "fire_09006000",     # briques grises (labyrinthe, comme à l'origine)
    "laby_sol":   "fire_09005000",     # dallage (labyrinthe)
    "laby_plafond": "inside_09003800", # planches (plafond du labyrinthe)
    "roche_jeu":  "fire_09005800",     # roche sombre du jeu (lit de la rivière, grottes)
    "cadre":      "generic_09006000",  # bois (cadres des tableaux)
    "encadrement": "outside_09001000", # pierre blanche (encadrements de portes)
    "corniche":   "outside_09000800",  # pierre claire (corniches et socles des portes)
    "eau":        "texture_waterbox_water",
    # Les Îles du ciel
    "herbe":      "grass_09005800",    # herbe
    "terre":      "grass_09004800",    # terre orangée (flancs des îles)
    "nuage":      "grass_0900A800",    # nuage blanc
    "planches":   "grass_09006800",    # planches de bois (ponts)
    "pierre_ocre": "grass_09007000",   # pierre de taille claire
    "or":         "generic_09000800",  # blocs dorés
    # Le Glacier
    "neige":      "snow_09008800",     # neige
    "glace":      "snow_09000800",     # glace bleue
    "cristal":    "snow_09002000",     # glace cristalline
    "roche_givre": "snow_09003800",    # roche sombre givrée
    "rondins":    "snow_09008000",     # rondins de bois
    "brique":     "c_brique",          # briques rouges (salle de lave, Arsenal)
    "roche":      "c_roche",           # roche volcanique, fissures rougeoyantes
}

# Numéros que le jeu attribue aux niveaux du mod (ordre des level_register de main.lua,
# à partir de 50). Les scripts de niveau ne peuvent pas utiliser la variable Lua dans un
# WARP_NODE : le compilateur de niveaux de sm64coopdx plante. On écrit donc le numéro,
# et main.lua corrige la destination si un autre mod a décalé les numéros.
NUMEROS = {"LEVEL_SALLE_SECRETE": 50, "LEVEL_GALERIE": 51, "LEVEL_ILES": 52, "LEVEL_GLACIER": 53,
           "LEVEL_FONTAINE": 54, "LEVEL_ANNEXES": 55, "LEVEL_BONBONS": 56}


def numero(niveau_lua):
    return str(NUMEROS.get(niveau_lua, niveau_lua))


# Taille des textures qui ne font pas 32x32 (largeur, hauteur) et répétition.
TAILLES_TEX = {"outside_09001000": (64, 32), "outside_09006800": (64, 32)}

# Textures du mod (images PNG dans le dossier du mod) : nom -> (chemin sans .png, largeur, hauteur).
# DynOS lit le PNG au chargement du niveau.
TEXTURES_PERSO = {
}
# Les Collines Sucrées : textures dessinées par outils/dessiner_textures.py (64x64).
TEXTURES_BONBONS = ["biscuit", "chocolat", "glacage_rose", "creme", "sucre_orge", "gelee_verte", "gelee_violette",
                    "gelee_orange", "gaufrette", "caramel", "chocolat_chaud", "genoise", "barbe_a_papa",
                    "pate_amande", "sucette", "reglisse", "cerise"]
for _n in TEXTURES_BONBONS:
    TEXTURES_PERSO["b_" + _n] = ("levels/bonbons/%s.rgba16" % _n, 64, 64)
# Les tableaux peints (outils/peindre_tableaux.py) : 128 x 128, en 4 carreaux de 64 x 64.
for _n in ["iles", "glacier", "bonbons"]:
    for _i in range(4):
        TEXTURES_PERSO["tableau_%s_%d" % (_n, _i)] = ("levels/galerie/tableau_%s_%d.rgba16" % (_n, _i), 64, 64)
# Les salles du château : textures dessinées, rangées avec la galerie (utilisables par tous les niveaux).
for _n in ["c_pierre", "c_tour", "c_brique", "c_marbre", "c_tapis", "c_boiserie", "c_planches", "c_roche",
           "c_lave", "c_dalles", "c_haie", "c_sable", "c_vitrail"]:
    TEXTURES_PERSO[_n] = ("levels/galerie/%s.rgba16" % _n, 64, 64)
# Textures des acteurs (dans actors/<acteur>/) : nom -> (acteur, fichier sans .png, largeur, hauteur)
TEXTURES_ACTEURS = {
    "act_gaufrette": ("gaufrette_mobile", "gaufrette.rgba16", 64, 64),
    "act_genoise":   ("gaufrette_mobile", "genoise.rgba16", 64, 64),
    "act_planches":  ("plateau_tour", "c_planches.rgba16", 64, 64),
    "act_tour":      ("plateau_tour", "c_tour.rgba16", 64, 64),
}
for _nom, (_chemin, _l, _h) in TEXTURES_PERSO.items():
    TAILLES_TEX[_nom] = (_l, _h)
for _nom, (_a, _f, _l, _h) in TEXTURES_ACTEURS.items():
    TAILLES_TEX[_nom] = (_l, _h)


def taille_tex(t):
    return TAILLES_TEX.get(t, (32, 32))


# Portes : le modèle du jeu fait 154 de large et 256 de haut, centré sur son origine.
LARGEUR_PORTE = 154
OUVERTURE_L = 162    # largeur de l'ouverture dans le mur (juste la porte)
OUVERTURE_H = 262    # hauteur de l'ouverture
SAILLIE_CADRE = 40   # l'encadrement de pierre dépasse du mur de 40 unités
# L'animation « pousser/tirer la porte » fait avancer Mario d'environ 150 unités à travers
# la porte : il faut un vrai couloir derrière, sinon il sort du niveau et le jeu le tue.
PROFONDEUR_NICHE = 300


# ---------------------------------------------------------------------------
# Géométrie de base
# ---------------------------------------------------------------------------

def _sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def _cross(u, v):
    return (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])


def _dot(u, v):
    return u[0] * v[0] + u[1] * v[1] + u[2] * v[2]


class Quad:
    """Un rectangle (2 triangles) avec une texture, une normale et un type de sol."""

    def __init__(self, coins, normale, texture, surface="SURFACE_DEFAULT", uv=None, visible=True, solide=True,
                 sombre=False, transparent=False):
        self.sombre = sombre          # dessiné presque noir (fond d'un passage)
        self.transparent = transparent  # dessiné en semi-transparent (surface de l'eau) ; un nombre : opacité 0-255
        self.coins = coins
        self.normale = normale
        self.texture = texture
        self.surface = surface
        self.uv = uv              # UV explicites (4 couples), sinon placage continu
        self.visible = visible    # dessiné à l'écran
        self.solide = solide      # présent dans les collisions

    def ordonnes(self):
        a, b, c, d = self.coins
        # Même convention que SM64 : normale = (b - a) x (c - b)
        if _dot(_cross(_sub(b, a), _sub(c, b)), self.normale) < 0:
            a, b, c, d = d, c, b, a
        return a, b, c, d

    def uvs(self):
        pts = self.ordonnes()
        if self.uv is None:
            return [_uv(p, self.normale) for p in pts]
        # UV explicites : donnés dans l'ordre des coins d'origine
        return [self.uv[self.coins.index(p)] for p in pts]


def rect(axe, fixe, u0, u1, v0, v1, normale, texture, surface="SURFACE_DEFAULT"):
    """Rectangle perpendiculaire à un axe.
    axe "y" : sol/plafond (u = x, v = z) ; axe "x" : mur (u = z, v = y) ; axe "z" : mur (u = x, v = y)."""
    if u0 == u1 or v0 == v1:
        return []
    if axe == "y":
        pts = [(u0, fixe, v0), (u1, fixe, v0), (u1, fixe, v1), (u0, fixe, v1)]
    elif axe == "x":
        pts = [(fixe, v0, u0), (fixe, v0, u1), (fixe, v1, u1), (fixe, v1, u0)]
    else:
        pts = [(u0, v0, fixe), (u1, v0, fixe), (u1, v1, fixe), (u0, v1, fixe)]
    return [Quad(pts, normale, texture, surface)]


# Pour chaque côté : axe du mur, sens « vers l'intérieur » de la pièce.
COTES = {
    "N": ("z", (0, 0, 1)),
    "S": ("z", (0, 0, -1)),
    "O": ("x", (1, 0, 0)),
    "E": ("x", (-1, 0, 0)),
}


def piece(x0, x1, y0, y1, z0, z1, ouvertures=(), plafond=True,
          tex_sol=None, tex_mur=None, tex_plafond=None, surface_sol="SURFACE_DEFAULT", sol=True):
    """Une pièce fermée vue de l'intérieur. `ouvertures` : liste de
    (côté, centre, base[, largeur, hauteur, profondeur, fond]) qui percent un mur.
    profondeur > 0 crée un couloir derrière l'ouverture (fermé au bout si fond=True) ;
    profondeur 0 laisse un simple trou (la pièce voisine fournit le passage)."""
    ts, tm, tp = tex_sol or TEX["sol"], tex_mur or TEX["mur"], tex_plafond or TEX["plafond"]
    if sol is True:
        q = rect("y", y0, x0, x1, z0, z1, (0, 1, 0), ts, surface_sol)
    elif sol:  # liste de trous (xa, xb, za, zb) dans le sol
        q = surface_trouee("y", y0, x0, x1, z0, z1, (0, 1, 0), ts, sol, surface_sol)
    else:
        q = []
    if plafond:
        q += rect("y", y1, x0, x1, z0, z1, (0, -1, 0), tp)
    plans = {"N": z0, "S": z1, "O": x0, "E": x1}
    bornes = {"N": (x0, x1), "S": (x0, x1), "O": (z0, z1), "E": (z0, z1)}
    for cote, (axe, n) in COTES.items():
        trous = []
        for o in ouvertures:
            if o[0] != cote:
                continue
            c, b = o[1], o[2]
            l = o[3] if len(o) > 3 else OUVERTURE_L
            h = o[4] if len(o) > 4 else OUVERTURE_H
            prof = o[5] if len(o) > 5 else PROFONDEUR_NICHE
            fond = o[6] if len(o) > 6 else True
            trous.append((c - l // 2, c + l // 2, b, h, prof, fond))
        u_min, u_max = bornes[cote]
        fixe = plans[cote]
        q += surface_trouee(axe, fixe, u_min, u_max, y0, y1, n, tm,
                            [(a, b_, base, min(base + h, y1)) for (a, b_, base, h, prof, fond) in trous])
        for (a, b_, base, h, prof, fond) in trous:
            if prof > 0:
                niche = _niche(cote, fixe, a, b_, base, tm, ts, h, prof, fond)
                for qq in niche:
                    qq.sombre = True
                q += niche
    return q


def surface_trouee(axe, fixe, u0, u1, v0, v1, normale, texture, trous, surface="SURFACE_DEFAULT"):
    """Rectangle percé de trous rectangulaires (u_a, u_b, v_a, v_b), découpé en grille."""
    us = sorted(set([u0, u1] + [max(u0, min(u1, t[0])) for t in trous] + [max(u0, min(u1, t[1])) for t in trous]))
    q = []
    for ua, ub in zip(us, us[1:]):
        if ub <= ua:
            continue
        vs = [(v0, v1)]
        for (ta, tb, va, vb) in trous:
            if ta <= ua and ub <= tb:          # ce trou couvre la colonne
                nouv = []
                for (a, b) in vs:
                    if vb <= a or va >= b:
                        nouv.append((a, b))
                    else:
                        if va > a: nouv.append((a, va))
                        if vb < b: nouv.append((vb, b))
                vs = nouv
        for (a, b) in vs:
            q += rect(axe, fixe, ua, ub, a, b, normale, texture, surface)
    return q


def _niche(cote, fixe, a, b, base, tm, ts, hauteur=OUVERTURE_H, profondeur=PROFONDEUR_NICHE, avec_fond=True):
    """Couloir derrière une ouverture (vu de l'intérieur de la pièce)."""
    axe, n = COTES[cote]
    sens = -1 if cote in ("N", "O") else 1           # vers l'extérieur
    fond = fixe + sens * profondeur
    haut = base + hauteur
    q = []
    if axe == "z":
        if avec_fond:
            q += rect("z", fond, a, b, base, haut, n, tm)
        q += rect("x", a, min(fixe, fond), max(fixe, fond), base, haut, (1, 0, 0), tm)
        q += rect("x", b, min(fixe, fond), max(fixe, fond), base, haut, (-1, 0, 0), tm)
        q += rect("y", base, a, b, min(fixe, fond), max(fixe, fond), (0, 1, 0), ts)
        q += rect("y", haut, a, b, min(fixe, fond), max(fixe, fond), (0, -1, 0), tm)
    else:
        if avec_fond:
            q += rect("x", fond, a, b, base, haut, n, tm)
        q += rect("z", a, min(fixe, fond), max(fixe, fond), base, haut, (0, 0, 1), tm)
        q += rect("z", b, min(fixe, fond), max(fixe, fond), base, haut, (0, 0, -1), tm)
        q += rect("y", base, min(fixe, fond), max(fixe, fond), a, b, (0, 1, 0), ts)
        q += rect("y", haut, min(fixe, fond), max(fixe, fond), a, b, (0, -1, 0), tm)
    return q


def bloc(x0, x1, y0, y1, z0, z1, texture=None, dessous=False, surface="SURFACE_DEFAULT",
         tex_cote=None, tex_dessous=None, surface_cote="SURFACE_DEFAULT"):
    """Un bloc plein vu de l'extérieur (plateforme, pilier, mur de labyrinthe, île...).
    `texture` : dessus ; `tex_cote` : côtés (par défaut la même) ; `dessous=True` ferme le dessous."""
    t = texture or TEX["plateforme"]
    tc = tex_cote or t
    q = rect("y", y1, x0, x1, z0, z1, (0, 1, 0), t, surface)
    q += rect("x", x0, z0, z1, y0, y1, (-1, 0, 0), tc, surface_cote)
    q += rect("x", x1, z0, z1, y0, y1, (1, 0, 0), tc, surface_cote)
    q += rect("z", z0, x0, x1, y0, y1, (0, 0, -1), tc, surface_cote)
    q += rect("z", z1, x0, x1, y0, y1, (0, 0, 1), tc, surface_cote)
    if dessous:
        q += rect("y", y0, x0, x1, z0, z1, (0, -1, 0), tex_dessous or tc)
    return q


def vide_mortel(x0, x1, z0, z1, y=-4500):
    """Sol invisible qui tue Mario quand il tombe (sous les îles, au fond des crevasses).
    Attention : le jeu tue Mario dès qu'il est à moins de 2048 unités au-dessus de ce sol.
    À -4500, Mario tombe donc jusqu'à environ -2450 : il a le temps de se rattraper au bord."""
    return [Quad([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], (0, 1, 0), TEX["sol"],
                 "SURFACE_DEATH_PLANE", visible=False)]


def mode_tex(tex):
    """Les carreaux des tableaux ne se répètent pas (G_TX_CLAMP) : sinon le filtrage mélange le
    bord d'un carreau avec le bord opposé, et les coutures dessinent une croix sur l'image."""
    return "G_TX_CLAMP | G_TX_NOMIRROR" if tex.startswith("tableau_") else "G_TX_WRAP | G_TX_NOMIRROR"


def _morceau_tableau(axe, fixe, n, pts, horiz, hmin, largeur, col, ya, yb, tex):
    """Un quart d'image de tableau : la colonne `col` (0 à gauche vue de face), de la hauteur ya à yb."""
    coords = sorted({p[2] if axe == "x" else p[0] for p in pts})
    a, b = coords
    m = (a + b) // 2
    morceaux = []
    for (u0, u1) in ((a, m), (m, b)):
        if axe == "x":
            q = [(fixe, ya, u0), (fixe, ya, u1), (fixe, yb, u1), (fixe, yb, u0)]
        else:
            q = [(u0, ya, fixe), (u1, ya, fixe), (u1, yb, fixe), (u0, yb, fixe)]
        gauche = min(horiz(p) for p in q) - hmin
        if int(round(gauche / (largeur / 2))) != col:
            continue
        uv = [(int(round((horiz(p) - hmin - gauche) / (largeur / 2) * 64 * 32)), int(round((yb - p[1]) / (yb - ya) * 64 * 32)))
              for p in q]
        morceaux.append(Quad([tuple(int(round(c)) for c in p) for p in q], n, tex, uv=uv, solide=False))
    return morceaux


def tableau(cote, plan, centre, base, largeur, hauteur, texture, cadre=None, epaisseur=24):
    """Un tableau accroché à un mur de pièce (côté N/S/O/E, vu de l'intérieur) :
    l'image (texture étirée une seule fois) et un cadre en bois. Rien n'est solide :
    Mario saute « dans » le tableau (le passage est géré par main.lua)."""
    axe, n = COTES[cote]
    tw, th = taille_tex(texture)
    # droite de l'image vue de face = (direction du regard) x (haut), le regard allant vers le mur
    droite = (n[2], 0, -n[0])
    fixe = plan + n[0] * 2 + n[2] * 2         # 2 unités devant le mur
    a, b = centre - largeur // 2, centre + largeur // 2
    y0, y1 = base, base + hauteur
    if axe == "x":
        pts = [(fixe, y0, a), (fixe, y0, b), (fixe, y1, b), (fixe, y1, a)]
        horiz = lambda p: p[2] * droite[2]
    else:
        pts = [(a, y0, fixe), (b, y0, fixe), (b, y1, fixe), (a, y1, fixe)]
        horiz = lambda p: p[0] * droite[0]
    hmin = min(horiz(p) for p in pts)
    if texture + "_0" in TEXTURES_PERSO:
        # Image en 4 carreaux (haut-gauche, haut-droite, bas-gauche, bas-droite) : 4 morceaux de cadre.
        q = []
        for i in range(4):
            col, lig = i % 2, i // 2
            ya, yb = y1 - (lig + 1) * hauteur / 2, y1 - lig * hauteur / 2
            q += _morceau_tableau(axe, fixe, n, pts, horiz, hmin, largeur, col, ya, yb, texture + "_%d" % i)
    else:
        uv = [(int(round((horiz(p) - hmin) / largeur * tw * 32)), int(round((y1 - p[1]) / hauteur * th * 32))) for p in pts]
        q = [Quad(pts, n, texture, uv=uv, solide=False)]
    # Cadre : 4 baguettes qui dépassent du mur
    c = cadre or TEX["cadre"]
    e = 30
    if axe == "x":
        lo, hi = sorted((plan, plan + n[0] * epaisseur))
        for (za, zb, ya, yb) in ((a - e, b + e, y1, y1 + e), (a - e, b + e, y0 - e, y0),
                                 (a - e, a, y0, y1), (b, b + e, y0, y1)):
            q += [qq for qq in bloc(lo, hi, ya, yb, za, zb, c) if qq.normale != (-n[0], 0, 0)]
    else:
        lo, hi = sorted((plan, plan + n[2] * epaisseur))
        for (xa, xb, ya, yb) in ((a - e, b + e, y1, y1 + e), (a - e, b + e, y0 - e, y0),
                                 (a - e, a, y0, y1), (b, b + e, y0, y1)):
            q += [qq for qq in bloc(xa, xb, ya, yb, lo, hi, c) if qq.normale != (0, 0, -n[2])]
    for qq in q[1:]:
        qq.solide = False
    return q


def encadrement(fond_noir=False):
    """Encadrement de porte en pierre, en coordonnées locales : u le long du mur, v vers le haut,
    w vers la salle (le mur est en w = 0). L'ouverture fait OUVERTURE_L x OUVERTURE_H.
    `fond_noir` : ajoute un fond noir dans l'ouverture (pour une porte posée contre un mur plein,
    la porte semble alors donner sur un couloir sombre)."""
    a, h, p = OUVERTURE_L // 2, OUVERTURE_H, SAILLIE_CADRE
    T, C = TEX["encadrement"], TEX["corniche"]
    q = []
    q += bloc(-a - 44, -a, 0, h, 0, p, T)                 # montant gauche
    q += bloc(a, a + 44, 0, h, 0, p, T)                   # montant droit
    q += bloc(-a - 44, a + 44, h, h + 40, 0, p, T)        # linteau
    q += bloc(-a - 62, a + 62, h + 40, h + 62, 0, p + 14, C)   # corniche
    q += bloc(-22, 22, h - 6, h + 48, 0, p + 8, C)        # clé de voûte
    q += bloc(-a - 52, -a + 2, 0, 36, 0, p + 10, C)       # socles
    q += bloc(a - 2, a + 52, 0, 36, 0, p + 10, C)
    # On ne garde pas les faces collées au mur (w = 0) ni celles posées au sol (v = 0).
    q = [qq for qq in q if not (qq.normale == (0, 0, -1) or (qq.normale == (0, -1, 0) and qq.coins[0][1] == 0))]
    if fond_noir:
        q += [Quad([(-a, 0, 1), (a, 0, 1), (a, h, 1), (-a, h, 1)], (0, 0, 1), T, sombre=True)]
    return q


# Orientation d'une porte selon le côté de la pièce : angle (vers la salle) et axes u (le long du mur), w (vers la salle).
AXES_COTE = {
    "N": (0, (1, 0, 0), (0, 0, 1)),
    "S": (180, (-1, 0, 0), (0, 0, -1)),
    "O": (90, (0, 0, -1), (1, 0, 0)),
    "E": (270, (0, 0, 1), (-1, 0, 0)),
}


def placer_local(quads, cx, base, cz, cote):
    """Passe des coordonnées locales d'un encadrement aux coordonnées du niveau."""
    _, u, w = AXES_COTE[cote]
    def tr(p):
        return (cx + u[0] * p[0] + w[0] * p[2], base + p[1], cz + u[2] * p[0] + w[2] * p[2])
    def trn(n):
        return (u[0] * n[0] + w[0] * n[2], n[1], u[2] * n[0] + w[2] * n[2])
    res = []
    for qq in quads:
        res.append(Quad([tr(p) for p in qq.coins], trn(qq.normale), qq.texture, qq.surface, qq.uv,
                        qq.visible, qq.solide, qq.sombre, qq.transparent))
    return res


# ---------------------------------------------------------------------------
# Zones (une zone = une salle chargée séparément) et niveaux
# ---------------------------------------------------------------------------

def obj(modele, x, y, z, comportement, param=0, angle=0):
    return "OBJECT(%s, %d, %d, %d, 0, %d, 0, 0x%08X, %s)," % (modele, x, y, z, angle, param, comportement)


class Zone:
    def __init__(self, index, spawn, musique="SEQ_LEVEL_INSIDE_CASTLE",
                 ambiante=(0x7F, 0x7F, 0x7F), diffuse=(0xFE, 0xFE, 0xFE), noeud_test=0x09, warps_defaut=True,
                 fond=None, effets="ENVFX_MODE_NONE", terrain="TERRAIN_STONE", arrivee="bhvInstantActiveWarp"):
        self.index = index
        self.arrivee = arrivee    # comportement du point d'arrivée (bhvSpinAirborneWarp : Mario tombe en tournoyant)
        self.fond = fond          # ex. "BACKGROUND_BELOW_CLOUDS" : ciel du jeu (sinon fond noir)
        self.effets = effets      # ex. "ENVFX_SNOW_NORMAL" : flocons
        self.terrain = terrain    # bruits de pas (TERRAIN_GRASS, TERRAIN_SNOW...)
        # Point d'arrivée sans porte. warp_to_level() cherche toujours le noeud 0x0A :
        # le garder libre pour les zones qui n'ont pas de porte 0x0A.
        self.noeud_test = noeud_test
        # False : pas de noeuds 0xF0/0xF1 vers le hall (le château définit les siens)
        self.warps_defaut = warps_defaut
        self.quads = []
        self.objets = []
        self.eaux = []            # boîtes d'eau : (x0, z0, x1, z1, hauteur de la surface)
        self.warps = []
        self.spawn = spawn            # (x, y, z, angle) : point d'arrivée de test (noeud 0x09)
        self.musique = musique
        self.ambiante = ambiante
        self.diffuse = diffuse

    def porte(self, cote, centre, base, plan, noeud, modele, vers_salle):
        """Place une porte du jeu (bhvDoorWarp) dans la niche d'un mur.
        `vers_salle` : True si la porte est tournée vers l'intérieur de la salle.
        Pour une paire de portes reliées, l'une doit être tournée vers sa salle
        et l'autre vers son mur (comme les deux faces d'une même porte)."""
        x, z, angle = position_porte(cote, centre, plan, vers_salle)
        self.objets.append(obj(modele, x, base, z, "bhvDoorWarp", noeud << 16, angle))
        cx, cz = (centre, plan) if cote in ("N", "S") else (plan, centre)
        self.quads += placer_local(encadrement(), cx, base, cz, cote)


def position_porte(cote, centre, plan, vers_salle):
    """Position et angle d'une porte centrée sur `centre` le long du mur. Le modèle de porte
    du jeu est centré sur son origine (ce n'est pas la charnière)."""
    x, z = (centre, plan) if cote in ("N", "S") else (plan, centre)
    angle = {"N": 0, "S": 180, "O": 90, "E": 270}[cote]
    if not vers_salle:
        angle = (angle + 180) % 360
    return x, z, angle


def relier(niveau_lua, zone_a, noeud_a, zone_b, noeud_b):
    """Déclare les deux sens d'un passage entre deux zones du même niveau."""
    n = numero(niveau_lua)
    zone_a.warps.append("WARP_NODE(0x%02X, %s, 0x%02X, 0x%02X, WARP_NO_CHECKPOINT)," % (noeud_a, n, zone_b.index, noeud_b))
    zone_b.warps.append("WARP_NODE(0x%02X, %s, 0x%02X, 0x%02X, WARP_NO_CHECKPOINT)," % (noeud_b, n, zone_a.index, noeud_a))


def _masque(v):
    return {16: 4, 32: 5, 64: 6, 128: 7}[v]


def _u8(v):
    return "0x%02X" % (int(round(v)) & 0xFF)


def _uv(p, n):
    k = 1024 // TAILLE_TUILE  # 32 px x 32 (format 10.5) = 1024 par répétition
    if n[1] != 0:
        s, t = p[0], p[2]
    elif n[0] != 0:
        s, t = p[2], -p[1]
    else:
        s, t = p[0], -p[1]
    s, t = s * k, t * k
    if not (-32768 <= s <= 32767 and -32768 <= t <= 32767):
        raise ValueError("Zone trop grande pour les coordonnées de texture : %s" % (p,))
    return s, t


def _listes_affichage(pz, quads, ambiante, diffuse):
    """Code C des sommets et des listes d'affichage, regroupés par matériau.
    Renvoie (lignes de déclaration, appels opaques, appels semi-transparents)."""
    a, d = ambiante, diffuse
    modele = ["Lights1 %s_lights = gdSPDefLights1(\n\t0x%02X, 0x%02X, 0x%02X,\n\t0x%02X, 0x%02X, 0x%02X, 0x28, 0x28, 0x28);\n"
              % (pz, a[0], a[1], a[2], d[0], d[1], d[2])]
    if any(q.sombre for q in quads if q.visible):
        modele.append("Lights1 %s_lights_sombre = gdSPDefLights1(\n\t0x06, 0x06, 0x08,\n\t0x00, 0x00, 0x00, 0x28, 0x28, 0x28);\n" % pz)
    groupes = {}
    for q in quads:
        if q.visible:
            groupes.setdefault((q.texture, q.sombre, q.transparent), []).append(q)
    opaque, transp = [], []
    for i, ((tex, sombre, transparent), liste) in enumerate(groupes.items()):
        vtx, tri, mat = "%s_vtx_%d" % (pz, i), "%s_tri_%d" % (pz, i), "mat_%s_%d" % (pz, i)
        sommets = []
        for q in liste:
            nx, ny, nz = (c * 127 for c in q.normale)
            for p, (s_, t) in zip(q.ordonnes(), q.uvs()):
                sommets.append("\t{{{%d, %d, %d}, 0, {%d, %d}, {%s, %s, %s, 0xFF}}}," % (
                    p[0], p[1], p[2], s_, t, _u8(nx), _u8(ny), _u8(nz)))
        modele.append("Vtx %s[%d] = {\n%s\n};\n" % (vtx, len(sommets), "\n".join(sommets)))
        cmds = []
        for debut in range(0, len(liste), 4):
            n = min(4, len(liste) - debut)
            cmds.append("\tgsSPVertex(%s + %d, %d, 0)," % (vtx, debut * 4, n * 4))
            for j in range(n):
                b = j * 4
                cmds.append("\tgsSP1Triangle(%d, %d, %d, 0)," % (b, b + 1, b + 2))
                cmds.append("\tgsSP1Triangle(%d, %d, %d, 0)," % (b, b + 2, b + 3))
        cmds.append("\tgsSPEndDisplayList(),")
        modele.append("Gfx %s[] = {\n%s\n};\n" % (tri, "\n".join(cmds)))
        l, h = taille_tex(tex)
        modele.append(
            "Gfx %s[] = {\n"
            "\tgsDPPipeSync(),\n"
            "\tgsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),\n"
            "\tgsDPSetEnvColor(255, 255, 255, %d),\n"
            "\tgsSPTexture(65535, 65535, 0, 0, 1),\n"
            "\tgsDPLoadTextureBlock(%s, G_IM_FMT_RGBA, G_IM_SIZ_16b, %d, %d, 0, %s, %s, %d, %d, G_TX_NOLOD, G_TX_NOLOD),\n"
            "\tgsSPSetLights1(%s),\n"
            "\tgsSPEndDisplayList(),\n"
            "};\n" % (mat, (150 if transparent is True else int(transparent)) if transparent else 255, tex, l, h, mode_tex(tex), mode_tex(tex), _masque(l), _masque(h),
                       pz + ("_lights_sombre" if sombre else "_lights")))
        (transp if transparent else opaque).extend(["\tgsSPDisplayList(%s)," % mat, "\tgsSPDisplayList(%s)," % tri])
    return modele, opaque, transp


def ecrire_niveau(nom, niveau_lua, zones, entete="", scripts_locaux="", aires_supp=""):
    """Écrit levels/<nom>/ : model.inc.c, geo.inc.c, script.c, area_N/*."""
    dossier = os.path.join(DOSSIER_MOD, "levels", nom)
    os.makedirs(dossier, exist_ok=True)
    modele, geo, aires = [], [], []

    for z in zones:
        pz = "%s_z%d" % (nom, z.index)
        lignes_modele, opaque, transp = _listes_affichage(pz, z.quads, z.ambiante, z.diffuse)
        modele += lignes_modele
        modele.append("Gfx %s_dl[] = {\n%s\n};\n" % (pz, "\n".join(opaque + ["\tgsSPEndDisplayList(),"])))
        if transp:
            modele.append("Gfx %s_dl_eau[] = {\n%s\n};\n" % (pz, "\n".join(transp + ["\tgsSPEndDisplayList(),"])))

        # Collisions, regroupées par type de surface
        index, verts, groupes = {}, [], {}
        for q in z.quads:
            if not q.solide:
                continue
            a_, b_, c_, d_ = q.ordonnes()
            for t in ((a_, b_, c_), (a_, c_, d_)):
                ids = []
                for p in t:
                    if p not in index:
                        index[p] = len(verts)
                        verts.append(p)
                    ids.append(index[p])
                groupes.setdefault(q.surface, []).append(ids)
        c = ["const Collision %s_collision[] = {" % pz, "\tCOL_INIT(),", "\tCOL_VERTEX_INIT(%d)," % len(verts)]
        c += ["\tCOL_VERTEX(%d, %d, %d)," % p for p in verts]
        for surf, tris in groupes.items():
            c.append("\tCOL_TRI_INIT(%s, %d)," % (surf, len(tris)))
            c += ["\tCOL_TRI(%d, %d, %d)," % tuple(t) for t in tris]
        c.append("\tCOL_TRI_STOP(),")
        if z.eaux:
            c.append("\tCOL_WATER_BOX_INIT(%d)," % len(z.eaux))
            for k, (x0, z0, x1, z1, y) in enumerate(z.eaux):
                c.append("\tCOL_WATER_BOX(%d, %d, %d, %d, %d, %d)," % (k, x0, z0, x1, z1, y))
        c += ["\tCOL_END()", "};", "",
              "const MacroObject %s_macro_objs[] = {" % pz, "\tMACRO_OBJECT_END(),", "};", ""]
        d_area = os.path.join(dossier, "area_%d" % z.index)
        os.makedirs(d_area, exist_ok=True)
        _ecrire(os.path.join(d_area, "collision.inc.c"), "\n".join(c))

        fond = ("GEO_BACKGROUND(%s, geo_skybox_main)" % z.fond) if z.fond else "GEO_BACKGROUND_COLOR(0x0001)"
        eau = ("\n\t\t\t\t\tGEO_DISPLAY_LIST(LAYER_TRANSPARENT, %s_dl_eau)," % pz) if any(q.transparent and q.visible for q in z.quads) else ""
        geo.append(GEO_ZONE.format(p=pz, nom=nom, fond=fond, effets=z.effets, eau=eau))

        sx, sy, sz, sa = z.spawn
        lignes = ["\tAREA(%d, %s_geo)," % (z.index, pz)]
        if z.warps_defaut:
            lignes += [
                "\t\tWARP_NODE(0xF0, LEVEL_CASTLE, 0x01, 0x26, WARP_NO_CHECKPOINT),",
                "\t\tWARP_NODE(0xF1, LEVEL_CASTLE, 0x01, 0x23, WARP_NO_CHECKPOINT),",
            ]
        if z.noeud_test is not None:
            lignes += [
                "\t\tWARP_NODE(0x%02X, %s, 0x%02X, 0x%02X, WARP_NO_CHECKPOINT)," % (z.noeud_test, numero(niveau_lua), z.index, z.noeud_test),
                "\t\t" + obj("MODEL_NONE", sx, sy, sz, z.arrivee, z.noeud_test << 16, sa),
            ]
        lignes += ["\t\t" + w for w in z.warps]
        lignes += ["\t\t" + o for o in z.objets]
        lignes += [
            "\t\tTERRAIN(%s_collision)," % pz,
            "\t\tMACRO_OBJECTS(%s_macro_objs)," % pz,
            "\t\tSET_BACKGROUND_MUSIC(0x00, %s)," % z.musique,
            "\t\tTERRAIN_TYPE(%s)," % z.terrain,
            "\tEND_AREA(),",
            "",
        ]
        aires.append("\n".join(lignes))

    utilisees = sorted({q.texture for z in zones for q in z.quads if q.visible and q.texture in TEXTURES_PERSO})
    modele[:0] = ["Texture %s[] = {\n#include \"%s.inc.c\"\n};\n" % (n, TEXTURES_PERSO[n][0]) for n in utilisees]
    modele.append(REVERT.format(nom=nom))
    _ecrire(os.path.join(dossier, "model.inc.c"), "\n".join(modele))
    _ecrire(os.path.join(dossier, "geo.inc.c"), "\n".join(geo))

    sx, sy, sz, sa = zones[0].spawn
    _ecrire(os.path.join(dossier, "script.c"), SCRIPT.format(
        nom=nom, aires="\n".join(aires) + aires_supp, sx=sx, sy=sy, sz=sz, sa=sa,
        entete=entete, scripts_locaux=scripts_locaux))

    # Un ancien .lvl empêcherait le jeu de recompiler : on le supprime.
    lvl = os.path.join(DOSSIER_MOD, "levels", "level_%s_entry.lvl" % nom)
    if os.path.exists(lvl):
        os.remove(lvl)
    total = sum(len(z.quads) for z in zones)
    print("Niveau '%s' : %d zone(s), %d faces." % (nom, len(zones), total))


GEO_ZONE = """const GeoLayout {p}_geo[] = {{
\tGEO_NODE_SCREEN_AREA(10, SCREEN_WIDTH/2, SCREEN_HEIGHT/2, SCREEN_WIDTH/2, SCREEN_HEIGHT/2),
\tGEO_OPEN_NODE(),
\t\tGEO_ZBUFFER(0),
\t\tGEO_OPEN_NODE(),
\t\t\tGEO_NODE_ORTHO(100.0000),
\t\t\tGEO_OPEN_NODE(),
\t\t\t\t{fond},
\t\t\tGEO_CLOSE_NODE(),
\t\tGEO_CLOSE_NODE(),
\t\tGEO_ZBUFFER(1),
\t\tGEO_OPEN_NODE(),
\t\t\tGEO_CAMERA_FRUSTUM_WITH_FUNC(45.0000, 100, 20000, geo_camera_fov),
\t\t\tGEO_OPEN_NODE(),
\t\t\t\tGEO_CAMERA(CAMERA_MODE_FREE_ROAM, 0, 0, 0, 0, -100, 0, geo_camera_main),
\t\t\t\tGEO_OPEN_NODE(),
\t\t\t\t\tGEO_DISPLAY_LIST(LAYER_OPAQUE, {p}_dl),{eau}
\t\t\t\t\tGEO_RENDER_OBJ(),
\t\t\t\t\tGEO_ASM({effets}, geo_envfx_main),
\t\t\t\tGEO_CLOSE_NODE(),
\t\t\tGEO_CLOSE_NODE(),
\t\tGEO_CLOSE_NODE(),
\t\tGEO_DISPLAY_LIST(LAYER_OPAQUE, {nom}_dl_revert),
\tGEO_CLOSE_NODE(),
\tGEO_END(),
}};
"""

REVERT = """Gfx {nom}_dl_revert[] = {{
\tgsDPPipeSync(),
\tgsSPSetGeometryMode(G_LIGHTING),
\tgsSPClearGeometryMode(G_TEXTURE_GEN),
\tgsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
\tgsSPTexture(65535, 65535, 0, 0, 0),
\tgsDPSetEnvColor(255, 255, 255, 255),
\tgsDPSetAlphaCompare(G_AC_NONE),
\tgsSPEndDisplayList(),
}};
"""

SCRIPT = """#include <ultra64.h>
#include "sm64.h"
#include "behavior_data.h"
#include "model_ids.h"
#include "seq_ids.h"
#include "dialog_ids.h"
#include "segment_symbols.h"
#include "level_commands.h"
#include "game/level_update.h"
#include "levels/scripts.h"
#include "make_const_nonconst.h"

/* Genere par outils/generer_salle.py : modifier le generateur plutot que ce fichier. */
/* Noeuds : 0x09/0x0A arrivee sans porte, 0xF0 sortie apres etoile, 0xF1 sortie apres mort. */
{scripts_locaux}
const LevelScript level_{nom}_entry[] = {{
\tINIT_LEVEL(),
\tALLOC_LEVEL_POOL(),
\tMARIO(MODEL_MARIO, 0x00000001, bhvMario),
{entete}
{aires}
\tFREE_LEVEL_POOL(),
\tMARIO_POS(0x01, {sa}, {sx}, {sy}, {sz}),
\tCALL(0, lvl_init_or_update),
\tCALL_LOOP(1, lvl_init_or_update),
\tCLEAR_LEVEL(),
\tSLEEP_BEFORE_EXIT(1),
\tEXIT(),
}};
"""


def _ecrire(chemin, texte):
    with open(chemin, "w", encoding="utf-8", newline="\n") as f:
        f.write(texte)


def _nettoyer_ancien_format(nom):
    """L'ancienne version écrivait geo/script différemment : on supprime area_1 obsolète."""
    ancien = os.path.join(DOSSIER_MOD, "levels", nom, "area_1", "macro.inc.c")
    if os.path.exists(ancien):
        os.remove(ancien)


# ---------------------------------------------------------------------------
# Les niveaux du mod
# ---------------------------------------------------------------------------

# Porte d'une zone du mod vers le château d'origine. Le noeud 0x03 (une porte du hall) sert de
# signal : main.lua remplace la destination par la porte du château qui mène à cette zone et
# fait ressortir Mario de cette porte.
RETOUR_CHATEAU = "WARP_NODE(0x0A, LEVEL_CASTLE, 0x01, 0x03, WARP_NO_CHECKPOINT),"

def salle_secrete():
    """Salle cachée sous le hall : une ascension de plateformes jusqu'à une
    étoile, et 8 pièces rouges qui font apparaître une seconde étoile.
    Étoiles : bits 5 et 6 des étoiles secrètes du château."""
    _nettoyer_ancien_format("salle_secrete")
    z = Zone(1, spawn=(0, 0, 1000, 180), noeud_test=0x0A)   # 0x0A : utilisé par warp_to_level()
    z.quads += piece(-1500, 1500, 0, 1800, -2600, 1400)
    z.quads += bloc(-300, 300, 0, 250, -300, 300)        # P1 : centre
    z.quads += bloc(500, 1100, 0, 500, -900, -400)       # P2 : à droite
    z.quads += bloc(-200, 400, 0, 750, -1500, -1000)     # P3 : au centre, plus loin
    z.quads += bloc(-1500, 1500, 0, 1000, -2600, -1800)  # balcon du fond
    z.warps.append("WARP_NODE(0x0B, LEVEL_CASTLE, 0x01, 0x20, WARP_NO_CHECKPOINT),")
    z.objets += [
        obj("E_MODEL_BITS_WARP_PIPE", -1100, 0, 1000, "bhvWarpPipe", 0x0B << 16),   # sortie
        obj("E_MODEL_STAR", 0, 1250, -2250, "bhvStar", 5 << 24),
        obj("E_MODEL_YELLOW_COIN", 0, 60, 900, "bhvYellowCoin"),
        obj("E_MODEL_YELLOW_COIN", 0, 60, 700, "bhvYellowCoin"),
        obj("E_MODEL_YELLOW_COIN", 0, 60, 500, "bhvYellowCoin"),
        obj("E_MODEL_YELLOW_COIN", 800, 560, -650, "bhvYellowCoin"),
        obj("E_MODEL_YELLOW_COIN", 100, 810, -1250, "bhvYellowCoin"),
        obj("E_MODEL_RED_COIN", 0, 310, 0, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 1000, 560, -500, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 300, 810, -1400, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 1350, 60, 1250, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", -1350, 60, -1600, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 1350, 1060, -2450, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", -1350, 1060, -2450, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 1350, 60, -1600, "bhvRedCoin"),
        obj("MODEL_NONE", 0, 450, 0, "bhvHiddenRedCoinStar", 6 << 24),
    ]
    ecrire_niveau("salle_secrete", "LEVEL_SALLE_SECRETE", [z])


# Labyrinthe : '#' mur, '.' couloir, 'S' secret, 'C' étoile, 'E' entrée (au sud).
LABYRINTHE = [
    "S..#...#..S",
    "##.#.#.#.##",
    "S....#.....",
    ".###.###.#.",
    ".#.......#.",
    ".#.##C##.#S",
    "...#.....#.",
    "##.#.#####.",
    "S....#...#.",
    "####.#.#...",
    ".....E.####",
]
CASE = 400


def _verifier_labyrinthe(grille):
    h, w = len(grille), len(grille[0])
    depart = next((r, c) for r in range(h) for c in range(w) if grille[r][c] == "E")
    vus, file = {depart}, deque([depart])
    while file:
        r, c = file.popleft()
        for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            rr, cc = r + dr, c + dc
            if 0 <= rr < h and 0 <= cc < w and grille[rr][cc] != "#" and (rr, cc) not in vus:
                vus.add((rr, cc))
                file.append((rr, cc))
    cibles = [(r, c) for r in range(h) for c in range(w) if grille[r][c] in "SC"]
    manquants = [t for t in cibles if t not in vus]
    assert not manquants, "Cases inaccessibles dans le labyrinthe : %s" % manquants
    assert sum(row.count("S") for row in grille) == 5, "Il faut exactement 5 secrets"


def galerie():
    """La Grande Galerie et ses salles. Étoiles : bits 1 à 4 du cours
    « Aquarium secret » (le jeu d'origine n'utilise que le bit 0)."""
    L = "LEVEL_GALERIE"

    # --- Zone 1 : la Grande Galerie (le hub) ------------------------------
    hub = Zone(1, spawn=(0, 0, 200, 180))
    hub.quads += piece(-900, 900, 0, 1100, -3600, 600, ouvertures=[
        ("S", 0, 0), ("O", -1200, 0), ("E", -1200, 0), ("N", 0, 0)])
    for zc in (-300, -2100, -2900):                          # colonnes
        hub.quads += bloc(-780, -620, 0, 1100, zc - 80, zc + 80, TEX["encadrement"])
        hub.quads += bloc(620, 780, 0, 1100, zc - 80, zc + 80, TEX["encadrement"])
    hub.quads += bloc(-300, 300, 0, 20, -3300, 0, TEX["tapis"])          # tapis central
    # Porte vers le hall du château. On y arrive par warp_to_warpnode (DynOS), qui place
    # Mario 300 unités devant la face de la porte : elle doit donc être tournée vers la salle.
    hub.porte("S", 0, 0, 600, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)
    hub.warps.append(RETOUR_CHATEAU)
    hub.porte("O", -1200, 0, -900, 0x0B, "E_MODEL_CASTLE_DOOR_3_STARS", vers_salle=True)    # 3 étoiles
    hub.porte("E", -1200, 0, 900, 0x0C, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)    # libre
    hub.porte("N", 0, 0, -3600, 0x0D, "E_MODEL_CASTLE_DOOR_0_STARS", vers_salle=True)    # 8 étoiles
    for zc in range(-200, -3201, -500):
        hub.objets.append(obj("E_MODEL_YELLOW_COIN", 0, 80, zc, "bhvYellowCoin"))

    # Tableaux vers les nouveaux niveaux (on saute dedans, voir TABLEAUX dans main.lua).
    # Au retour (étoile ou chute), Mario réapparaît devant le tableau : noeuds 0x30 à 0x33.
    for (cote, plan, centre, tex, x_retour, angle, n_etoile, n_mort) in (
            ("O", -900, -750, "tableau_iles", -650, 90, 0x30, 0x31),
            ("E", 900, -750, "tableau_glacier", 650, 270, 0x32, 0x33),
            ("O", -900, -2500, "tableau_bonbons", -650, 90, 0x34, 0x35)):
        hub.quads += tableau(cote, plan, centre, 220, 360, 360, tex)
        for (noeud, comportement) in ((n_etoile, "bhvPaintingStarCollectWarp"), (n_mort, "bhvPaintingDeathWarp")):
            hub.warps.append("WARP_NODE(0x%02X, %s, 0x01, 0x%02X, WARP_NO_CHECKPOINT)," % (noeud, numero(L), noeud))
            hub.objets.append(obj("MODEL_NONE", x_retour, 0, centre, comportement, noeud << 16, angle))

    # --- Zone 2 : la salle de lave ----------------------------------------
    lave = Zone(2, spawn=(0, 200, 300, 180), musique="SEQ_LEVEL_HOT", ambiante=(0x70, 0x38, 0x28), diffuse=(0xFF, 0xB0, 0x70))
    lave.quads += piece(-1500, 1500, 0, 1400, -3200, 600, ouvertures=[("S", 0, 200)],
                        tex_sol=TEX["lave"], tex_mur=TEX["brique"], tex_plafond=TEX["roche"],
                        surface_sol="SURFACE_BURNING")
    lave.quads += bloc(-1500, 1500, 0, 200, 0, 600, TEX["roche"])               # quai d'arrivée
    piliers = [(0, -400, 250), (550, -800, 320), (950, -1350, 390), (450, -1800, 460),
               (-150, -2150, 530), (-750, -2100, 600)]
    for (px, pz, h) in piliers:
        lave.quads += bloc(px - 180, px + 180, 0, h, pz - 180, pz + 180, TEX["roche"])
    lave.quads += bloc(-1500, -400, 0, 700, -3200, -2550, TEX["roche"])          # plateforme finale
    lave.porte("S", 0, 200, 600, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=False)
    relier(L, hub, 0x0B, lave, 0x0A)
    for (px, pz, h) in piliers[1::2]:
        lave.objets.append(obj("E_MODEL_YELLOW_COIN", px, h + 60, pz, "bhvYellowCoin"))
    lave.objets += [
        obj("E_MODEL_BULLY", -700, 700, -2800, "bhvSmallBully"),
        obj("E_MODEL_STAR", -1100, 900, -2950, "bhvStar", 1 << 24),
    ]

    # --- Zone 3 : l'arène des Goombas -------------------------------------
    arene = Zone(3, spawn=(0, 0, 300, 180))
    arene.quads += piece(-1600, 1600, 0, 1800, -3200, 600, ouvertures=[("S", 0, 0)], tex_sol=TEX["sable"])
    marches = [(-1100, -600, 200), (-1100, -1300, 400), (-400, -1900, 600),
               (400, -1900, 800), (1100, -1300, 1000), (1100, -2000, 1200)]
    for (px, pz, h) in marches:
        arene.quads += bloc(px - 250, px + 250, 0, h, pz - 250, pz + 250)
    arene.porte("S", 0, 0, 600, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=False)
    relier(L, hub, 0x0C, arene, 0x0A)
    for (gx, gz) in ((-500, -300), (500, -500), (0, -1200), (-800, -2200), (900, -2800), (300, -2600)):
        arene.objets.append(obj("E_MODEL_GOOMBA", gx, 0, gz, "bhvGoomba"))
    arene.objets += [
        obj("E_MODEL_GOOMBA", 0, 0, -2000, "bhvGoomba", 0x00010000),           # Goomba géant
        obj("E_MODEL_BLACK_BOBOMB", -400, 0, -2600, "bhvBobomb"),     # au sol (sur un pilier, il tombait)
        obj("E_MODEL_BLACK_BOBOMB", 400, 0, -2600, "bhvBobomb"),
        obj("E_MODEL_1UP", 1100, 1060, -1300, "bhv1Up"),
        obj("E_MODEL_STAR", 1100, 1400, -2000, "bhvStar", 2 << 24),
    ]

    # --- Zone 4 : le labyrinthe -------------------------------------------
    _verifier_labyrinthe(LABYRINTHE)
    lignes, colonnes = len(LABYRINTHE), len(LABYRINTHE[0])
    lx0 = -colonnes * CASE // 2
    lz1 = 600
    lz0 = lz1 - lignes * CASE
    laby = Zone(4, spawn=(0, 0, 300, 180), musique="SEQ_LEVEL_SPOOKY", ambiante=(0x50, 0x58, 0x70))
    laby.quads += piece(lx0, -lx0, 0, 900, lz0, lz1, ouvertures=[("S", 0, 0)],
                        tex_sol=TEX["laby_sol"], tex_mur=TEX["laby_mur"], tex_plafond=TEX["laby_plafond"])
    for r, ligne in enumerate(LABYRINTHE):
        z0 = lz0 + r * CASE
        c = 0
        while c < colonnes:                       # fusionne les murs contigus
            if ligne[c] != "#":
                c += 1
                continue
            d = c
            while d < colonnes and ligne[d] == "#":
                d += 1
            laby.quads += bloc(lx0 + c * CASE, lx0 + d * CASE, 0, 600, z0, z0 + CASE, TEX["laby_mur"])
            c = d
        for c, ch in enumerate(ligne):
            cx, cz = lx0 + c * CASE + CASE // 2, z0 + CASE // 2
            if ch == "S":
                laby.objets.append(obj("MODEL_NONE", cx, 60, cz, "bhvHiddenStarTrigger"))
            elif ch == "C":
                laby.objets.append(obj("MODEL_NONE", cx, 250, cz, "bhvHiddenStar", 3 << 24))
            elif ch == "." and (r + c) % 4 == 0:
                laby.objets.append(obj("E_MODEL_YELLOW_COIN", cx, 60, cz, "bhvYellowCoin"))
    laby.porte("S", 0, 0, lz1, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=False)
    relier(L, hub, 0x0D, laby, 0x0A)

    # --- Zone 5 : la Tour (accès par la porte de droite du hall) -----------
    # Une haute salle de pierre bleutée éclairée par des vitraux. On grimpe par des consoles de bois
    # fixes et par des plateaux mobiles (posés et animés par main.lua, liste GAUFRETTES) :
    # ascenseur 1 -> corniche nord -> navette 1 -> corniche sud -> consoles -> navette 2 -> ascenseur 2 -> sommet.
    tour = Zone(5, spawn=(0, 0, 600, 180), musique="SEQ_LEVEL_SLIDE", ambiante=(0x60, 0x60, 0x78))
    tour.quads += piece(-1100, 1100, 0, 4200, -1100, 1100, ouvertures=[("S", 0, 0)],
                        tex_sol=TEX["dallage"], tex_mur=TEX["pierre"])

    def console(cx, cz, haut, demi=160):
        return bloc(cx - demi, cx + demi, haut - 80, haut, cz - demi, cz + demi, TEX["planches_tour"],
                    tex_cote=TEX["pierre"], dessous=True)

    fixes = [(-700, 700, 200), (-800, 200, 400), (-800, -100, 600),                 # vers l'ascenseur 1
             (900, 400, 1700), (850, -100, 1900), (700, -600, 2100), (200, -700, 2300), (-300, -500, 2500),
             (900, 300, 2800)]
    for (cx, cz, h) in fixes:
        tour.quads += console(cx, cz, h)
    # Corniches (le long des murs nord et sud) et sommet
    tour.quads += bloc(-1100, 300, 1420, 1500, -1100, -750, TEX["planches_tour"], tex_cote=TEX["pierre"], dessous=True)
    tour.quads += bloc(-300, 1100, 1420, 1500, 800, 1100, TEX["planches_tour"], tex_cote=TEX["pierre"], dessous=True)
    tour.quads += bloc(-300, 300, 3380, 3460, -300, 300, TEX["plateforme"], tex_cote=TEX["pierre"], dessous=True)
    # Pilier central sous le sommet (décor qui guide le regard)
    tour.quads += bloc(-80, 80, 0, 1300, -80, 80, TEX["pierre"])
    # Fenêtres (décor, juste devant les murs) : la fenêtre grillagée de l'extérieur du château,
    # dans un encadrement de pierre blanche avec un appui
    FEN, ENC = TEX["fenetre"], TEX["encadrement"]
    uv_fen = [(0, 4096), (2048, 4096), (2048, 0), (0, 0)]       # 2 x 4 carreaux de grille
    for (y0, y1) in ((700, 1200), (1900, 2400), (3000, 3500)):
        for c in (-500, 500):
            tour.quads.append(Quad([(c - 140, y0, -1098), (c + 140, y0, -1098), (c + 140, y1, -1098), (c - 140, y1, -1098)],
                                   (0, 0, 1), FEN, uv=uv_fen, solide=False))
            tour.quads.append(Quad([(-1098, y0, c - 140), (-1098, y0, c + 140), (-1098, y1, c + 140), (-1098, y1, c - 140)],
                                   (1, 0, 0), FEN, uv=uv_fen, solide=False))
            tour.quads.append(Quad([(1098, y0, c - 140), (1098, y0, c + 140), (1098, y1, c + 140), (1098, y1, c - 140)],
                                   (-1, 0, 0), FEN, uv=uv_fen, solide=False))
            # encadrement : linteau, appui et montants (ils dépassent un peu du mur)
            for (a0, a1, b0, b1) in ((c - 180, c + 180, y1, y1 + 40), (c - 190, c + 190, y0 - 40, y0),
                                     (c - 180, c - 140, y0, y1), (c + 140, c + 180, y0, y1)):
                tour.quads += bloc(a0, a1, b0, b1, -1100, -1075, ENC)
                tour.quads += bloc(-1100, -1075, b0, b1, a0, a1, ENC)
                tour.quads += bloc(1075, 1100, b0, b1, a0, a1, ENC)
    tour.porte("S", 0, 0, 1100, 0x0A, "E_MODEL_CASTLE_METAL_DOOR", vers_salle=True)   # arrivée DynOS, comme la galerie
    tour.warps.append(RETOUR_CHATEAU)
    for (cx, cz, h) in fixes[1::2]:
        tour.objets.append(obj("E_MODEL_YELLOW_COIN", cx, h + 60, cz, "bhvYellowCoin"))
    tour.objets += [
        obj("E_MODEL_YELLOW_COIN", -400, 1560, -900, "bhvYellowCoin"),
        obj("E_MODEL_YELLOW_COIN", 400, 1560, 950, "bhvYellowCoin"),
        obj("E_MODEL_1UP", 900, 1560, 950, "bhv1Up"),
        obj("E_MODEL_STAR", 0, 3650, 0, "bhvStar", 4 << 24),
    ]

    ecrire_niveau("galerie", L, [hub, lave, arene, laby, tour])


def sortie_vers_tableau(zone, noeud_etoile, noeud_mort):
    """Après une étoile (0xF0) ou une chute (0xF1), retour devant le tableau de la galerie."""
    g = numero("LEVEL_GALERIE")
    zone.warps.append("WARP_NODE(0xF0, %s, 0x01, 0x%02X, WARP_NO_CHECKPOINT)," % (g, noeud_etoile))
    zone.warps.append("WARP_NODE(0xF1, %s, 0x01, 0x%02X, WARP_NO_CHECKPOINT)," % (g, noeud_mort))


def ile(x0, x1, z0, z1, haut, epaisseur=500, dessus=None, cote=None, surface="SURFACE_DEFAULT"):
    """Une île flottante : herbe dessus, terre sur les flancs et dessous."""
    return bloc(x0, x1, haut - epaisseur, haut, z0, z1, dessus or TEX["herbe"], dessous=True,
                tex_cote=cote or TEX["terre"], surface=surface)


def nuage(cx, cz, haut, demi=200):
    """Un petit nuage solide sur lequel on peut sauter."""
    return bloc(cx - demi, cx + demi, haut - 60, haut, cz - demi, cz + demi, TEX["nuage"], dessous=True)


def iles():
    """Les Îles du ciel : un archipel flottant au-dessus des nuages.
    Étoiles (cours « Vanish Cap », bits 1 à 3, le jeu d'origine n'utilise que le 0) :
      1. Au sommet de l'archipel (tour du nord)
      2. Les 8 pièces rouges
      3. L'escalier secret : l'interrupteur violet de l'île ouest fait apparaître des blocs espacés,
         à enchaîner avant qu'ils ne disparaissent."""
    z = Zone(1, spawn=(0, 0, 450, 180), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_GRASS",
             fond="BACKGROUND_BELOW_CLOUDS", terrain="TERRAIN_GRASS",
             ambiante=(0x80, 0x80, 0x80), diffuse=(0xFF, 0xFF, 0xF0))
    sortie_vers_tableau(z, 0x30, 0x31)
    z.quads += vide_mortel(-7000, 7000, -7000, 7000)

    # Île de départ et pont vers l'île ouest
    z.quads += ile(-700, 700, -700, 700, 0)
    z.quads += bloc(-1500, -700, -40, 0, -120, 120, TEX["planches"], dessous=True)
    z.quads += ile(-2500, -1500, -600, 600, 0, 400)                     # île ouest (interrupteur)
    # Escalier secret vers l'île de l'étoile 3 (blocs cachés, voir objets)
    z.quads += ile(-2300, -1700, -2700, -2200, 800, 300, TEX["or"], TEX["pierre_ocre"])

    # Chemin du nord : nuages, grande île, piliers, sommet
    z.quads += nuage(0, -1000, 100)
    z.quads += nuage(500, -1400, 250)
    z.quads += ile(800, 2200, -2700, -1500, 400, 600)                   # grande île
    z.quads += bloc(1350, 1650, 300, 600, -3150, -2850, TEX["pierre_ocre"], dessous=True)
    z.quads += bloc(1000, 1400, 500, 800, -3650, -3250, TEX["pierre_ocre"], dessous=True)
    z.quads += bloc(300, 700, 700, 1000, -3950, -3550, TEX["pierre_ocre"], dessous=True)
    z.quads += ile(-900, 100, -4800, -3800, 1200, 600)                  # sommet
    z.quads += bloc(-550, -250, 1200, 1500, -4500, -4200, TEX["pierre_ocre"])   # tour de l'étoile

    # Île est, par les nuages
    z.quads += nuage(1000, 50, 100, 150)
    z.quads += ile(1300, 2500, -400, 800, 200, 400)

    z.objets += [
        # Étoiles
        obj("E_MODEL_STAR", -400, 1750, -4350, "bhvStar", 1 << 24),
        obj("MODEL_NONE", 0, 350, -350, "bhvHiddenRedCoinStar", 2 << 24),
        obj("E_MODEL_STAR", -2000, 1000, -2450, "bhvStar", 3 << 24),
        # Pièces rouges
        obj("E_MODEL_RED_COIN", -550, 60, -550, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", -1100, 60, 0, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", -2350, 60, -450, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 500, 310, -1400, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 2050, 460, -1650, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 950, 460, -2550, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 2350, 260, 650, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", -800, 1260, -4650, "bhvRedCoin"),
        # Interrupteur violet et escalier caché (blocs temporaires)
        obj("E_MODEL_PURPLE_SWITCH", -2000, 0, 300, "bhvFloorSwitchHiddenObjects"),
        obj("E_MODEL_BREAKABLE_BOX", -2000, -60, -800, "bhvHiddenObject"),
        obj("E_MODEL_BREAKABLE_BOX", -2000, 110, -1150, "bhvHiddenObject"),
        obj("E_MODEL_BREAKABLE_BOX", -2000, 280, -1500, "bhvHiddenObject"),
        obj("E_MODEL_BREAKABLE_BOX", -2000, 450, -1850, "bhvHiddenObject"),
        # Ennemis
        obj("E_MODEL_GOOMBA", 300, 0, -300, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", 1200, 400, -2000, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", 1800, 400, -2300, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", 1700, 400, -1800, "bhvGoomba", 0x00010000),       # géant
        obj("E_MODEL_GOOMBA", -2300, 0, 200, "bhvGoomba"),          # (des Bob-ombs tombaient de l'île)
        obj("E_MODEL_GOOMBA", -1700, 0, -300, "bhvGoomba"),
        obj("E_MODEL_FLYGUY", -400, 1500, -4000, "bhvFlyGuy"),
        obj("E_MODEL_FLYGUY", 1500, 700, -2200, "bhvFlyGuy"),
        obj("E_MODEL_AMP", 1900, 310, 200, "bhvCirclingAmp"),      # à hauteur de Mario (île à 200)
        # Bonus
        obj("E_MODEL_1UP", 100, 1260, -4700, "bhv1Up"),
    ]
    for (cx, cz, y) in ((0, 300, 60), (0, 0, 60), (-400, -1000, 160), (1500, -2100, 460),
                        (1500, -3000, 660), (1200, -3450, 860), (500, -3750, 1060), (1900, 200, 260)):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", cx, y, cz, "bhvYellowCoin"))
    ecrire_niveau("iles", "LEVEL_ILES", [z])


def glacier():
    """Le Glacier : un plateau enneigé, un lac gelé, une crevasse et une pyramide de glace.
    Étoiles (cours « Metal Cap », bits 1 à 3, le jeu d'origine n'utilise que le 0) :
      1. Sur l'aiguille de glace, au sommet de la pyramide (gradins hauts et glissants)
      2. Les 8 pièces rouges (dont une sur un îlot flottant et une au fond de la crevasse)
      3. Les 5 secrets du glacier (l'étoile apparaît au-dessus du lac)."""
    z = Zone(1, spawn=(0, 0, 2100, 180), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_SNOW",
             fond="BACKGROUND_SNOW_MOUNTAINS", effets="ENVFX_SNOW_NORMAL", terrain="TERRAIN_SNOW",
             ambiante=(0x78, 0x80, 0x90), diffuse=(0xF0, 0xF8, 0xFF))
    sortie_vers_tableau(z, 0x32, 0x33)
    z.quads += vide_mortel(-7000, 7000, -7000, 7000)

    N, C, G = TEX["neige"], TEX["roche_givre"], TEX["glace"]
    # Plateau principal (ouest), découpé autour du lac gelé
    z.quads += bloc(-2500, 1000, -600, 0, 600, 2500, N, tex_cote=C)          # sud
    z.quads += bloc(-2500, -2000, -600, 0, -1500, 600, N, tex_cote=C)        # bord ouest du lac
    z.quads += bloc(-500, 1000, -600, 0, -1500, 600, N, tex_cote=C)          # est du lac
    z.quads += bloc(-2500, 1000, -600, 0, -2900, -1500, N, tex_cote=C)       # nord (pied de la pyramide)
    z.quads += bloc(-2000, -500, -600, 0, -1500, 600, G, surface="SURFACE_ICE")   # lac gelé
    # Plateau est, au-delà de la crevasse
    z.quads += bloc(1700, 2800, -600, 0, -2900, 2500, N, tex_cote=C)
    # Pour traverser : un seul rondin étroit et glissant au sud, ou des blocs de glace au nord
    z.quads += bloc(1000, 1700, -50, 0, 945, 1055, TEX["rondins"], dessous=True, surface="SURFACE_ICE")
    for xc in (1170, 1350, 1530):
        z.quads += bloc(xc - 50, xc + 50, -250, 0, -350, -250, G, dessous=True, surface="SURFACE_ICE")
    # Corniche au fond de la crevasse (pièce rouge), et marches de glace pour remonter
    z.quads += bloc(1000, 1200, -520, -480, -1300, -900, C, dessous=True)
    for k, (xc, zc) in enumerate(((1350, -1100), (1550, -1100), (1550, -1350))):
        haut = -380 + 130 * k
        z.quads += bloc(xc - 70, xc + 70, haut - 40, haut, zc - 70, zc + 70, G, dessous=True)

    # Pyramide de glace : 4 gradins de 280 (il faut un double saut), étroits et glissants,
    # puis une aiguille de glace qui porte l'étoile.
    cx, cz = 250, -2200
    for k, demi in enumerate((650, 500, 350, 200)):
        surface = "SURFACE_DEFAULT" if k == 0 else "SURFACE_ICE"
        tex = N if k == 0 else TEX["cristal"]
        z.quads += bloc(cx - demi, cx + demi, 0, 280 * (k + 1), cz - demi, cz + demi, tex, tex_cote=G, surface=surface)
    z.quads += bloc(cx - 60, cx + 60, 1120, 1370, cz - 60, cz + 60, TEX["cristal"], tex_cote=G, surface="SURFACE_ICE")

    # Pilier de neige (accessible par deux blocs) et bloc de pierre sur le plateau est
    z.quads += bloc(-2450, -2250, 0, 260, 1500, 1700, N, tex_cote=C)
    z.quads += bloc(-2150, -1950, 0, 520, 1700, 1900, N, tex_cote=C)
    z.quads += bloc(-2450, -2250, 0, 780, 1950, 2150, N, tex_cote=C)
    z.quads += bloc(2100, 2500, 0, 300, -2500, -2100, C)
    # Îlot flottant au-dessus du vide, au sud-ouest (saut en longueur depuis le plateau)
    z.quads += bloc(-3150, -2850, -200, 0, 900, 1200, N, dessous=True, tex_cote=C)

    z.objets += [
        # Étoiles
        obj("E_MODEL_STAR", cx, 1520, cz, "bhvStar", 1 << 24),
        obj("MODEL_NONE", 0, 300, 1500, "bhvHiddenRedCoinStar", 2 << 24),
        obj("MODEL_NONE", -1250, 350, -450, "bhvHiddenStar", 3 << 24),
        # Pièces rouges
        obj("E_MODEL_RED_COIN", -1250, 60, -450, "bhvRedCoin"),              # milieu du lac
        obj("E_MODEL_RED_COIN", 1350, 60, 1000, "bhvRedCoin"),               # sur le rondin
        obj("E_MODEL_RED_COIN", 1100, -420, -1100, "bhvRedCoin"),            # corniche de la crevasse
        obj("E_MODEL_RED_COIN", cx + 425, 620, cz, "bhvRedCoin"),            # 2e gradin
        obj("E_MODEL_RED_COIN", cx - 275, 900, cz - 275, "bhvRedCoin"),      # 3e gradin, derrière
        obj("E_MODEL_RED_COIN", -3000, 60, 1050, "bhvRedCoin"),              # îlot flottant
        obj("E_MODEL_RED_COIN", 2650, 60, -2750, "bhvRedCoin"),              # coin du plateau est
        obj("E_MODEL_RED_COIN", -2350, 840, 2050, "bhvRedCoin"),             # sommet du pilier de neige
        # Les 5 secrets
        obj("MODEL_NONE", -2350, 840, 2050, "bhvHiddenStarTrigger"),      # sommet du pilier de neige
        obj("MODEL_NONE", 2300, 360, -2300, "bhvHiddenStarTrigger"),      # sur le bloc de pierre
        obj("MODEL_NONE", 1350, 60, -300, "bhvHiddenStarTrigger"),        # sur le bloc de glace du milieu
        obj("MODEL_NONE", 1550, -160, -1350, "bhvHiddenStarTrigger"),     # marches de la crevasse
        obj("MODEL_NONE", cx, 1180, cz + 150, "bhvHiddenStarTrigger"),    # dernier gradin
        # Ennemis et habitants
        obj("E_MODEL_MR_BLIZZARD", -1500, 0, 1500, "bhvMrBlizzard", 0x00010000),
        obj("E_MODEL_MR_BLIZZARD", 2200, 0, 1200, "bhvMrBlizzard", 0x00010000),
        obj("E_MODEL_MR_BLIZZARD", 2300, 0, -1500, "bhvMrBlizzard", 0x00010000),
        obj("E_MODEL_MR_BLIZZARD", -700, 0, -2600, "bhvMrBlizzard", 0x00010000),
        obj("E_MODEL_CHILL_BULLY", -1250, 0, -800, "bhvSmallChillBully"),
        obj("E_MODEL_CHILL_BULLY", -1000, 0, 0, "bhvSmallChillBully"),
        obj("E_MODEL_CHILL_BULLY", -1600, 0, -200, "bhvSmallChillBully"),
        obj("E_MODEL_SPINDRIFT", 400, 0, -1100, "bhvSpindrift"),
        obj("E_MODEL_SPINDRIFT", 2200, 0, -500, "bhvSpindrift"),
        obj("E_MODEL_SPINDRIFT", 2500, 0, 1800, "bhvSpindrift"),
        obj("E_MODEL_PENGUIN", 500, 0, 1800, "bhvSmallPenguin"),
    ]
    for (x, zc) in ((0, 1700), (0, 1300), (0, 900), (-600, -1200), (600, -1300), (2200, -1500), (2200, 0), (2200, 800)):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, 60, zc, "bhvYellowCoin"))
    ecrire_niveau("glacier", "LEVEL_GLACIER", [z])


def fontaine():
    """La Fontaine aux étoiles : un jardin clos autour d'un immense bassin, sous la fontaine de
    la cour du château (on y entre par un pilonnage dans l'eau de la fontaine).
    Étoiles (cours « Wing Mario over the Rainbow », bits 1 à 3, le jeu d'origine n'utilise que le 0) :
      1. Au sommet de la vasque centrale (4 étages de 260, Amp et Fly Guys)
      2. Les 8 pièces rouges (dont 3 au fond du bassin)
      3. La grotte engloutie : l'entrée est une petite ouverture au pied de la paroi nord du bassin ;
         un tunnel noyé (couloir, puits, couloir) mène à une grotte avec une poche d'air, gardée par des
         Bubs ; l'étoile est sur une corniche au-dessus de l'eau."""
    z = Zone(1, spawn=(0, 700, 2700, 180), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_WATER",
             fond="BACKGROUND_OCEAN_SKY", terrain="TERRAIN_GRASS", arrivee="bhvSpinAirborneWarp",
             ambiante=(0x80, 0x80, 0x88), diffuse=(0xFF, 0xFF, 0xF4))
    z.warps += ["WARP_NODE(0xF0, LEVEL_CASTLE_COURTYARD, 0x01, 0x0A, WARP_NO_CHECKPOINT),",
                "WARP_NODE(0xF1, LEVEL_CASTLE_COURTYARD, 0x01, 0x0B, WARP_NO_CHECKPOINT),"]
    z.quads += vide_mortel(-7000, 7000, -7000, 7000, -3000)

    H, B, D = TEX["herbe"], TEX["pierre"], TEX["dallage"]
    BL, CO = TEX["encadrement"], TEX["corniche"]
    J, BA, FOND, EAU = 3400, 1500, -1400, 40         # jardin ±J, bassin ±BA, fond du bassin, surface de l'eau
    # Jardin : pelouse percée par le bassin, hauts murs de briques
    z.quads += surface_trouee("y", 0, -J, J, -J, J, (0, 1, 0), H, [(-BA, BA, -BA, BA)])
    for cote, (axe, n) in COTES.items():
        fixe = {"N": -J, "S": J, "O": -J, "E": J}[cote]
        z.quads += rect(axe, fixe, -J, J, 0, 900, n, B)
    # Allées de dalles et margelle du bassin
    z.quads += bloc(-200, 200, 0, 10, BA + 140, J, D)
    z.quads += bloc(-BA - 140, BA + 140, 0, 80, BA, BA + 140, CO)
    z.quads += bloc(-BA - 140, BA + 140, 0, 80, -BA - 140, -BA, CO)
    z.quads += bloc(-BA - 140, -BA, 0, 80, -BA, BA, CO)
    z.quads += bloc(BA, BA + 140, 0, 80, -BA, BA, CO)
    # Parois du bassin (vues de l'intérieur) ; la paroi nord est percée de l'entrée de la grotte
    TX0, TX1, TH = -1250, -1000, 220                   # largeur et hauteur du tunnel
    TC = (TX0 + TX1) // 2
    for cote, (axe, n) in COTES.items():
        fixe = {"N": -BA, "S": BA, "O": -BA, "E": BA}[cote]
        trous = [(TX0, TX1, FOND, FOND + TH)] if cote == "N" else []
        z.quads += surface_trouee(axe, fixe, -BA, BA, FOND, 0, n, BL, trous)
    z.quads += rect("y", FOND, -BA, BA, -BA, BA, (0, 1, 0), D)
    # La grotte engloutie, sous la pelouse du jardin (au nord du bassin)
    R = TEX["roche_jeu"]
    PB = FOND - 600                                    # fond du puits et de la grotte
    PO = (-2250, -2000)                                # z du puits
    g = piece(TX0, TX1, FOND, FOND + TH, PO[1], -BA, tex_sol=R, tex_mur=R, tex_plafond=R,
              ouvertures=[("S", TC, FOND, TX1 - TX0, TH, 0), ("N", TC, FOND, TX1 - TX0, TH, 0)])
    g += piece(TX0, TX1, PB, FOND + TH, PO[0], PO[1], tex_sol=R, tex_mur=R, tex_plafond=R,
               ouvertures=[("S", TC, FOND, TX1 - TX0, TH, 0), ("E", sum(PO) // 2, PB, PO[1] - PO[0], TH, 0)])
    g += piece(TX1, -200, PB, PB + TH, PO[0], PO[1], tex_sol=R, tex_mur=R, tex_plafond=R,
               ouvertures=[("O", sum(PO) // 2, PB, PO[1] - PO[0], TH, 0), ("E", sum(PO) // 2, PB, PO[1] - PO[0], TH, 0)])
    KX0, KX1, KZ0, KZ1, KH = -200, 900, -3000, -1800, FOND + 800    # la grotte et sa poche d'air
    g += piece(KX0, KX1, PB, KH, KZ0, KZ1, tex_sol=R, tex_mur=R, tex_plafond=R,
               ouvertures=[("O", sum(PO) // 2, PB, PO[1] - PO[0], TH, 0)])
    NIVEAU_GROTTE = FOND + 250                         # surface de l'eau dans la grotte
    g += bloc(500, 760, PB, NIVEAU_GROTTE + 40, -2900, -2640, R)          # rocher qui sort de l'eau
    g += bloc(560, 880, PB, NIVEAU_GROTTE + 200, -2980, -2700, R)         # corniche de l'étoile, plus haut
    z.quads += g
    for ny in (1, -1):
        z.quads.append(Quad([(KX0, NIVEAU_GROTTE, KZ0), (KX1, NIVEAU_GROTTE, KZ0), (KX1, NIVEAU_GROTTE, KZ1),
                             (KX0, NIVEAU_GROTTE, KZ1)], (0, ny, 0), TEX["eau"], solide=False, transparent=True))
    z.eaux.append((-1400, -3100, 1000, -BA, NIVEAU_GROTTE))
    # Surface de l'eau (deux faces : visible du dessus et du dessous)
    for ny in (1, -1):
        z.quads.append(Quad([(-BA, EAU, -BA), (BA, EAU, -BA), (BA, EAU, BA), (-BA, EAU, BA)], (0, ny, 0), TEX["eau"],
                            solide=False, transparent=True))
    z.eaux.append((-BA, -BA, BA, BA, EAU))

    # La vasque centrale : 4 étages qui sortent de l'eau, et un socle pour l'étoile
    for k, demi in enumerate((520, 380, 250, 130)):
        haut = 400 + 260 * k
        z.quads += bloc(-demi, demi, FOND, haut, -demi, demi, CO, tex_cote=BL)
    # Nénuphars (plateformes flottantes) pour sortir de l'eau jusqu'au premier étage
    for (x, zc, haut) in ((0, 1050, 110), (-450, 850, 200), (-850, 450, 290)):
        z.quads += bloc(x - 110, x + 110, haut - 30, haut, zc - 110, zc + 110, H, dessous=True, tex_cote=TEX["terre"])

    # Haies du jardin (blocs d'herbe) : on monte dessus pour les pièces
    haies = [(-3000, -2200, 2200, 3000, 300), (2200, 3000, 2200, 3000, 300), (-3000, -2200, -3000, -2200, 500),
             (2200, 3000, -3000, -2200, 300), (2600, 3000, -1800, -1400, 600)]
    for (x0, x1, z0, z1, haut) in haies:
        z.quads += bloc(x0, x1, 0, haut, z0, z1, H)
    z.quads += bloc(-3000, -2600, 0, 250, -2000, -1600, H)   # marche vers la haute haie

    z.objets += [
        # Étoiles
        obj("E_MODEL_STAR", 0, 1400, 0, "bhvStar", 1 << 24),
        obj("MODEL_NONE", 0, 300, 2300, "bhvHiddenRedCoinStar", 2 << 24),
        obj("E_MODEL_STAR", 720, NIVEAU_GROTTE + 340, -2840, "bhvStar", 3 << 24),
        # Pièces rouges
        obj("E_MODEL_RED_COIN", 1300, FOND + 60, 1300, "bhvRedCoin"),         # fond du bassin
        obj("E_MODEL_RED_COIN", 1300, FOND + 60, -1300, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", -1300, FOND + 60, 1300, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 450, 460, 0, "bhvRedCoin"),                   # 1er étage de la vasque
        obj("E_MODEL_RED_COIN", 0, 980, -320, "bhvRedCoin"),                  # 3e étage
        obj("E_MODEL_RED_COIN", -2600, 560, -2600, "bhvRedCoin"),             # haute haie
        obj("E_MODEL_RED_COIN", 2800, 660, -1600, "bhvRedCoin"),              # colonne de haie
        obj("E_MODEL_RED_COIN", 2600, 360, 2600, "bhvRedCoin"),               # haie sud-est
        # Ennemis
        obj("E_MODEL_AMP", 0, 510, 0, "bhvCirclingAmp", 2 << 16),   # rayon 400, à hauteur de Mario sur la vasque
        obj("E_MODEL_FLYGUY", 300, 1300, 300, "bhvFlyGuy"),
        obj("E_MODEL_FLYGUY", -300, 900, -300, "bhvFlyGuy"),
        obj("E_MODEL_GOOMBA", -2000, 0, 2400, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", 2000, 0, 2400, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", 2400, 0, -2400, "bhvGoomba", 0x00010000),
        obj("E_MODEL_BLACK_BOBOMB", -2400, 0, -1000, "bhvBobomb"),
        obj("E_MODEL_BLACK_BOBOMB", 2400, 0, 0, "bhvBobomb"),
        # Bonus
        obj("E_MODEL_1UP", -2600, 360, 2600, "bhv1Up"),
        # Gardiens de la grotte
        obj("E_MODEL_BUB", 200, FOND - 200, -2400, "bhvBub"),
        obj("E_MODEL_BUB", 400, FOND - 100, -2700, "bhvBub"),
        obj("E_MODEL_BUB", -600, PB + 110, -2125, "bhvBub"),
    ]
    # Pièces jaunes : une allée, quelques-unes dans le bassin et dans le tunnel (pour reprendre son souffle)
    for zc in (2900, 2500, 2100, 1800):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", 0, 60, zc, "bhvYellowCoin"))
    for (x, y, zc) in ((800, -1300, -800), (-800, -1300, -800), (TC, FOND + 110, -1800),
                       (TC, PB + 110, -2125), (-500, PB + 110, -2125), (300, PB + 300, -2400)):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, y, zc, "bhvYellowCoin"))
    ecrire_niveau("fontaine", "LEVEL_FONTAINE", [z])


def dalles(x0, x1, z0, z1, y, texture, pas=2000, surface="SURFACE_DEFAULT"):
    """Grand sol découpé en dalles (évite les triangles géants)."""
    q = []
    for xa in range(x0, x1, pas):
        for za in range(z0, z1, pas):
            q += rect("y", y, xa, min(xa + pas, x1), za, min(za + pas, z1), (0, 1, 0), texture, surface)
    return q


def arsenal():
    """L'Arsenal des Bob-ombs (derrière la porte de la salle du tableau Bob-omb) : un grand
    entrepôt de briques plein de Bob-ombs, d'étagères et de caisses. 5 caisses cachent chacune
    un secret ; les 5 secrets font apparaître une étoile (cours « Aquarium secret », bit 5)."""
    z = Zone(1, spawn=(0, 0, 0, 180), warps_defaut=False, musique="SEQ_LEVEL_GRASS",
             ambiante=(0x70, 0x68, 0x60), diffuse=(0xFF, 0xF0, 0xD8))
    z.warps += ["WARP_NODE(0xF0, LEVEL_CASTLE, 0x01, 0x03, WARP_NO_CHECKPOINT),",
                "WARP_NODE(0xF1, LEVEL_CASTLE, 0x01, 0x03, WARP_NO_CHECKPOINT),"]
    B, P, R = TEX["brique"], TEX["planches"], TEX["rondins"]
    z.quads += piece(-1400, 1400, 0, 1400, -3000, 600, ouvertures=[("S", 0, 0)],
                     tex_sol=TEX["dallage"], tex_mur=B, tex_plafond=TEX["plafond"])
    z.porte("S", 0, 0, 600, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)
    z.warps.append(RETOUR_CHATEAU)
    # Étagères en escalier le long des murs : ouest (250, 500), fond (750), est (1000)
    etageres = [(-1400, -1100, 250, -600, -100), (-1400, -1100, 500, -1500, -900),
                (-1400, -1100, 750, -2400, -1800), (-1100, 1100, 750, -3000, -2700),
                (1100, 1400, 1000, -2400, -1800), (1100, 1400, 1000, -1500, -900)]
    for (x0, x1, haut, z0, z1) in etageres:
        z.quads += bloc(x0, x1, haut - 40, haut, z0, z1, P, dessous=True)
    # Piliers de soutien sous les étagères
    for (x, zc) in ((-1150, -350), (-1150, -1200), (-1150, -2100), (1150, -2100), (1150, -1200)):
        z.quads += bloc(x - 40, x + 40, 0, 200, zc - 40, zc + 40, R)
    # Caisses de bois (décor) et tonneaux, et un recoin caché derrière une pile de caisses
    for (x0, x1, z0, z1, haut) in ((900, 1400, 200, 600, 300), (1000, 1400, -150, 200, 600),
                                   (-1400, -1000, 300, 600, 200), (-300, 300, -2300, -2100, 150),
                                   (500, 900, -2950, -2700, 400)):
        z.quads += bloc(x0, x1, 0, haut, z0, z1, P)
    z.quads += bloc(1050, 1400, 0, 900, -700, -400, P)                    # mur de caisses : le recoin est derrière
    # Le canon de l'arsenal (décor) : un affût et un fût en pierre sombre
    z.quads += bloc(-250, 250, 0, 120, -1350, -1050, R)
    z.quads += bloc(-90, 90, 120, 300, -1500, -900, TEX["roche_jeu"])
    z.objets += [
        # Les 5 caisses : chacune cache un secret (on la casse d'un coup de poing)
        obj("E_MODEL_BREAKABLE_BOX", 0, 0, -1900, "bhvBreakableBox"),          # au milieu des Bob-ombs
        obj("E_MODEL_BREAKABLE_BOX", -1250, 500, -1200, "bhvBreakableBox"),    # 2e étagère ouest
        obj("E_MODEL_BREAKABLE_BOX", 0, 750, -2850, "bhvBreakableBox"),        # étagère du fond
        obj("E_MODEL_BREAKABLE_BOX", 1250, 1000, -1200, "bhvBreakableBox"),    # dernière étagère est
        obj("E_MODEL_BREAKABLE_BOX", 1150, 0, -275, "bhvBreakableBox"),        # recoin caché
        obj("MODEL_NONE", 0, 0, -1900, "bhvHiddenStarTrigger"),
        obj("MODEL_NONE", -1250, 500, -1200, "bhvHiddenStarTrigger"),
        obj("MODEL_NONE", 0, 750, -2850, "bhvHiddenStarTrigger"),
        obj("MODEL_NONE", 1250, 1000, -1200, "bhvHiddenStarTrigger"),
        obj("MODEL_NONE", 1150, 0, -275, "bhvHiddenStarTrigger"),
        obj("MODEL_NONE", 0, 600, -1200, "bhvHiddenStar", 5 << 24),
        obj("E_MODEL_1UP", 1330, 30, -275, "bhv1Up"),                          # derrière la caisse du recoin
    ]
    for (x, zc) in ((-700, -700), (700, -700), (-500, -1500), (500, -1500), (-800, -2300), (800, -2300),
                    (0, -500), (-300, -2600), (300, -1800), (900, -1100)):
        z.objets.append(obj("E_MODEL_BLACK_BOBOMB", x, 0, zc, "bhvBobomb"))
    for (x, y, zc) in ((-1250, 310, -350), (-1250, 560, -1000), (-1250, 810, -2100), (-600, 810, -2850),
                       (600, 810, -2850), (1250, 1060, -2100), (1250, 1060, -1400)):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, y, zc, "bhvYellowCoin"))
    return z


def _normale(a, b, c, d):
    """Normale moyenne (unitaire) d'un quadrilatère a-b-c-d, tournée vers le haut."""
    n = _cross(_sub(c, a), _sub(d, b))
    if n[1] < 0:
        n = tuple(-v for v in n)
    l = math.sqrt(sum(v * v for v in n)) or 1.0
    return tuple(v / l for v in n)


def _uv_decale(pts, n, x_ref, z_ref):
    """UV continues (une répétition tous les 512) calculées près de l'origine (x_ref, z_ref),
    pour rester dans les limites des coordonnées de texture loin du centre du niveau."""
    k = 1024 // TAILLE_TUILE
    if abs(n[1]) >= max(abs(n[0]), abs(n[2])):
        return [((p[0] - x_ref) * k, (p[2] - z_ref) * k) for p in pts]
    if abs(n[0]) >= abs(n[2]):
        return [((p[2] - z_ref) * k, -p[1] * k) for p in pts]
    return [((p[0] - x_ref) * k, -p[1] * k) for p in pts]


def relief(xs, zs, hauteur, garder, texture, raide=None, seuil=0.6):
    """Terrain en pente : une grille (xs, zs) dont chaque noeud a la hauteur hauteur(x, z).
    `garder(cx, cz)` dit si la case de centre (cx, cz) est dessinée. Les cases trop raides
    (normale.y < seuil) prennent la texture `raide`."""
    q = []
    for xa, xb in zip(xs, xs[1:]):
        for za, zb in zip(zs, zs[1:]):
            if not garder((xa + xb) / 2, (za + zb) / 2):
                continue
            pts = [(xa, int(round(hauteur(xa, za))), za), (xb, int(round(hauteur(xb, za))), za),
                   (xb, int(round(hauteur(xb, zb))), zb), (xa, int(round(hauteur(xa, zb))), zb)]
            n = _normale(*pts)
            tex = raide if (raide and n[1] < seuil) else texture
            x_ref, z_ref = (xa // 512) * 512, (za // 512) * 512
            q.append(Quad(pts, n, tex, uv=_uv_decale(pts, n, x_ref, z_ref)))
    return q


def route():
    """L'extérieur du château, derrière la porte du fond de la cour : un chemin de terre entre les
    prés, une rivière et son pont, et un portail au bout de la route. De hautes collines en pente
    ferment le paysage (on ne voit plus l'extérieur). La rivière entre et sort par deux buses
    voûtées sous les collines ; au fond de celle de l'ouest, sous l'eau, un trou sombre mène à
    la grotte secrète (zone 5)."""
    z = Zone(4, spawn=(0, 0, 0, 180), warps_defaut=False, musique="SEQ_LEVEL_GRASS",
             fond="BACKGROUND_OCEAN_SKY", terrain="TERRAIN_GRASS",
             ambiante=(0x80, 0x80, 0x80), diffuse=(0xFF, 0xFF, 0xF0))
    # Après une étoile ou une chute : retour dans la cour (comme pour la fontaine)
    z.warps += ["WARP_NODE(0xF0, LEVEL_CASTLE_COURTYARD, 0x01, 0x0A, WARP_NO_CHECKPOINT),",
                "WARP_NODE(0xF1, LEVEL_CASTLE_COURTYARD, 0x01, 0x0B, WARP_NO_CHECKPOINT),"]
    H, T, CO, BL = TEX["herbe"], TEX["terre"], TEX["corniche"], TEX["encadrement"]
    X, Z0, Z1 = 3000, -7600, 600                    # le pré : x ±X, z de Z0 à Z1 (rempart au sud)
    RZ0, RZ1, FOND = -3600, -3000, -350             # la rivière
    RC = (RZ0 + RZ1) // 2
    W, HMAX = 2600, 2900                            # largeur et hauteur des collines
    BUSE, VOUTE = 800, 260                          # longueur des buses, hauteur de leur voûte
    # Prés (avec la tranchée de la rivière) et chemin de terre
    z.quads += dalles(-X, X, RZ1, Z1, 0, H) + dalles(-X, X, Z0, RZ0, 0, H)
    z.quads += bloc(-200, 200, 0, 6, RZ1, 600, T) + bloc(-200, 200, 0, 6, Z0, RZ0, T)
    # La rivière : berges, fond, eau (jusqu'au bout des buses)
    z.quads += rect("z", RZ1, -X, X, FOND, 0, (0, 0, -1), TEX["terre"])
    z.quads += rect("z", RZ0, -X, X, FOND, 0, (0, 0, 1), TEX["terre"])
    z.quads += dalles(-X - BUSE, X + BUSE, RZ0, RZ1, FOND, TEX["roche_jeu"], pas=BUSE)
    for ny in (1, -1):
        for (xa, xb) in ((-X - BUSE, -X), (-X, X), (X, X + BUSE)):
            z.quads.append(Quad([(xa, -60, RZ0), (xb, -60, RZ0), (xb, -60, RZ1), (xa, -60, RZ1)], (0, ny, 0),
                                TEX["eau"], solide=False, transparent=True))
    z.eaux.append((-X - BUSE - 400, RZ0, X + BUSE, RZ1, -60))    # jusqu'au bout du trou secret
    # Les buses : voûte de pierre, murs, fond. À l'ouest, un trou sombre au bas du mur du fond.
    for sens in (-1, 1):
        xa, xb = sorted((sens * X, sens * (X + BUSE)))
        z.quads += rect("y", VOUTE, xa, xb, RZ0, RZ1, (0, -1, 0), BL)
        z.quads += rect("z", RZ0, xa, xb, FOND, VOUTE, (0, 0, 1), BL)
        z.quads += rect("z", RZ1, xa, xb, FOND, VOUTE, (0, 0, -1), BL)
        bout = sens * (X + BUSE)
        trous = [(RC - 110, RC + 110, FOND, FOND + 200)] if sens < 0 else []
        fond_buse = surface_trouee("x", bout, RZ0, RZ1, FOND, VOUTE, (-sens, 0, 0), BL, trous)
        for qq in fond_buse:
            qq.sombre = True
        z.quads += fond_buse
    trou = _niche("O", -X - BUSE, RC - 110, RC + 110, FOND, BL, TEX["roche_jeu"], 200, 400)
    for qq in trou:
        qq.sombre = True
    z.quads += trou
    z.objets.append(obj("MODEL_NONE", -X - BUSE - 250, FOND + 20, RC, "bhvWarp", (15 << 24) | (0x20 << 16)))
    z.warps.append("WARP_NODE(0x20, %s, 0x05, 0x0A, WARP_NO_CHECKPOINT)," % numero("LEVEL_ANNEXES"))
    # Retour de la grotte : sur la berge, près de la buse ouest
    z.warps.append("WARP_NODE(0x21, %s, 0x04, 0x21, WARP_NO_CHECKPOINT)," % numero("LEVEL_ANNEXES"))
    z.objets.append(obj("MODEL_NONE", -X + 400, 0, RZ1 + 400, "bhvInstantActiveWarp", 0x21 << 16, 90))

    # Les collines : la hauteur monte avec la distance au pré, avec quelques bosses. Près du
    # rempart, elles restent sous ses créneaux ; autour des buses, un replat au-dessus de la voûte.
    def hauteur(x, zz):
        dx, dz = max(0, abs(x) - X), max(0, Z0 - zz)
        t = min(1.0, math.hypot(dx, dz) / W)
        h = HMAX * t * t * (3 - 2 * t) + 260 * t * math.sin(x / 700.0 + 1.3) * math.cos(zz / 900.0)
        if zz > Z1 - 2000:
            k = max(0.0, min(1.0, (Z1 - zz) / 2000.0))
            h = min(h, 1100 + (HMAX - 1100) * k)
        if abs(zz - RC) <= 700 and abs(x) >= X:
            h = max(h, 520)
        return max(0, h)
    xs = sorted(set(range(-X - W, X + W + 1, 400)) | {-X, X, -X - BUSE, X + BUSE})
    zs = sorted(set(range(Z1, Z0 - W - 1, -400)) | {Z0, Z0 - W, RZ0, RZ1, RC - 700, RC + 700})
    dans_pre = lambda cx, cz: abs(cx) < X and cz > Z0
    z.quads += relief(xs, zs, hauteur, lambda cx, cz: not dans_pre(cx, cz), H, raide=T, seuil=0.55)
    # Bords des collines contre le pré (là où elles ne partent pas de 0) : talus de terre
    def talus(p0, p1, bas0, bas1, normale):
        h0, h1 = int(round(hauteur(*p0))), int(round(hauteur(*p1)))
        if h0 <= bas0 and h1 <= bas1:
            return []
        h0, h1 = max(h0, bas0 + 2), max(h1, bas1 + 2)
        pts = [(p0[0], bas0, p0[1]), (p1[0], bas1, p1[1]), (p1[0], h1, p1[1]), (p0[0], h0, p0[1])]
        return [Quad(pts, normale, T, uv=_uv_decale(pts, normale, (p0[0] // 512) * 512, (p0[1] // 512) * 512))]
    for sens in (-1, 1):
        zl = [v for v in zs if Z0 <= v <= Z1]
        for za, zb in zip(zl, zl[1:]):
            bas = VOUTE if RZ0 <= za and zb <= RZ1 else 0
            z.quads += talus((sens * X, za), (sens * X, zb), bas, bas, (-sens, 0, 0))
    # Murs invisibles au bord extérieur des collines et au-dessus du rempart
    for (pts, n) in ((((-X - W, 0, Z0 - W), (-X - W, 0, Z1), (-X - W, 7000, Z1), (-X - W, 7000, Z0 - W)), (1, 0, 0)),
                     (((X + W, 0, Z0 - W), (X + W, 0, Z1), (X + W, 7000, Z1), (X + W, 7000, Z0 - W)), (-1, 0, 0)),
                     (((-X - W, 0, Z0 - W), (X + W, 0, Z0 - W), (X + W, 7000, Z0 - W), (-X - W, 7000, Z0 - W)), (0, 0, 1)),
                     (((-X - W, 1350, Z1), (X + W, 1350, Z1), (X + W, 7000, Z1), (-X - W, 7000, Z1)), (0, 0, -1))):
        z.quads.append(Quad(list(pts), n, H, visible=False))

    # Le pont de bois et ses rambardes
    z.quads += bloc(-260, 260, -40, 30, RZ0 - 100, RZ1 + 100, TEX["planches"], dessous=True)
    for x in (-250, 230):
        z.quads += bloc(x, x + 20, 30, 130, RZ0 - 100, RZ1 + 100, TEX["rondins"])
    # Le rempart du château, derrière la porte (avec créneaux et quatre tours), sur toute la largeur.
    # Mêmes briques que les murs de la cour (de l'autre côté de la porte).
    BR = TEX["brique_chateau"]
    for (xa, xb) in ((-X - W, -X), (X, X + W)):
        for k in range(0, xb - xa, 1400):
            z.quads += rect("z", Z1, xa + k, min(xb, xa + k + 1400), 0, 1200, (0, 0, -1), BR)
    z.quads += surface_trouee("z", Z1, -X, X, 0, 1200, (0, 0, -1), BR, [(-81, 81, 0, OUVERTURE_H)])
    niche = _niche("S", Z1, -81, 81, 0, BR, TEX["dallage"])      # passage sombre derrière la porte
    for qq in niche:
        qq.sombre = True
    z.quads += niche
    for xa in range(-X - W, X + W, 1400):                         # chemin de ronde (le haut du mur)
        z.quads += rect("y", 1200, xa, min(X + W, xa + 1400), Z1, Z1 + 150, (0, 1, 0), CO)
    for x in range(-X - W, X + W, 300):
        z.quads += bloc(x, x + 150, 1200, 1350, Z1 - 40, Z1 + 100, BR)
    for xc in (-700, 700, -X - 900, X + 900):
        z.quads += bloc(xc - 250, xc + 250, 0, 1700, Z1 - 250, Z1 + 100, BR)
        z.quads += bloc(xc - 270, xc + 270, 1700, 1740, Z1 - 270, Z1 + 100, BL)
        for k in range(4):
            xa = xc - 250 + k * 140
            z.quads += bloc(xa, xa + 80, 1740, 1860, Z1 - 250, Z1 - 170, BR)
    z.porte("S", 0, 0, Z1, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)
    z.warps.append(RETOUR_CHATEAU)
    # Clôtures le long du chemin
    for zc in list(range(400, RZ1 + 200, -500)) + list(range(RZ0 - 300, Z0 + 500, -500)):
        for x in (-450, 450):
            z.quads += bloc(x - 20, x + 20, 0, 140, zc - 20, zc + 20, TEX["rondins"])
    # Une colline en gradins à escalader (pièces au sommet) et un rocher
    for k, (x0, x1, z0, z1) in enumerate(((-2800, -1200, -6800, -5000), (-2600, -1500, -6500, -5300),
                                          (-2400, -1800, -6200, -5600))):
        z.quads += bloc(x0, x1, 0, 200 * (k + 1), z0, z1, H, tex_cote=T)
    z.quads += bloc(1300, 2700, 0, 250, -2200, -800, H, tex_cote=T)
    # Le portail au bout de la route
    for x in (-420, 280):
        z.quads += bloc(x, x + 140, 0, 600, -7300, -7160, BL)
        z.quads += bloc(x - 20, x + 160, 600, 660, -7320, -7140, CO)
    z.quads += bloc(-280, 280, 0, 300, -7260, -7200, TEX["rondins"])          # barrière fermée
    z.objets += [
        obj("E_MODEL_GOOMBA", 1200, 0, -1500, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", -1500, 0, -2000, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", 1500, 0, -5000, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", -800, 0, -4500, "bhvGoomba", 0x00010000),
        obj("E_MODEL_1UP", 0, 60, -7000, "bhv1Up"),
        obj("E_MODEL_BUBBLY_TREE", -1200, 0, -400, "bhvTree"),
        obj("E_MODEL_BUBBLY_TREE", 1600, 0, -300, "bhvTree"),
        obj("E_MODEL_BUBBLY_TREE", -2200, 0, -2400, "bhvTree"),
        obj("E_MODEL_BUBBLY_TREE", 900, 0, -4300, "bhvTree"),
        obj("E_MODEL_BUBBLY_TREE", 2200, 0, -6000, "bhvTree"),
        obj("E_MODEL_BUBBLY_TREE", -900, 0, -6400, "bhvTree"),
        obj("E_MODEL_WOODEN_SIGNPOST", 330, 0, -7000, "bhvStaticObject"),
    ]
    # Arbres au pied des collines
    for (x, zz) in ((-3500, -1200), (3600, -5200), (-3300, -6900), (2600, -8100), (-1500, -8000), (3400, -1500)):
        z.objets.append(obj("E_MODEL_BUBBLY_TREE", x, int(hauteur(x, zz)), zz, "bhvTree"))
    for zc in range(-400, -7000, -600):
        if not (RZ0 - 200 < zc < RZ1 + 200):
            z.objets.append(obj("E_MODEL_YELLOW_COIN", 0, 60, zc, "bhvYellowCoin"))
    for k in range(8):                                                       # couronne au sommet de la colline
        a = k * math.pi / 4
        z.objets.append(obj("E_MODEL_YELLOW_COIN", int(-2100 + 200 * math.cos(a)), 660, int(-5900 + 200 * math.sin(a)), "bhvYellowCoin"))
    # Trois pièces sous l'eau qui mènent vers la buse ouest
    for x in (-2000, -2600, -3200):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, FOND + 80, RC, "bhvYellowCoin"))
    return z


def grotte_riviere():
    """La grotte secrète de la rivière (zone 5 des annexes) : on y arrive par le trou au fond
    de la buse ouest. Un lac souterrain à traverser sur des pierres, puis une colonne de roche
    à gravir en spirale, gardée par des Swoops. L'étoile (cours « Aquarium secret », bit 6)
    est au sommet. Un tuyau ramène sur la berge de la rivière."""
    z = Zone(5, spawn=(0, 0, 300, 180), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_UNDERGROUND",
             terrain="TERRAIN_STONE", ambiante=(0x40, 0x48, 0x60), diffuse=(0xB0, 0xC8, 0xFF))
    # Après une étoile ou une chute : retour dans la cour (comme pour la fontaine)
    z.warps += ["WARP_NODE(0xF0, LEVEL_CASTLE_COURTYARD, 0x01, 0x0A, WARP_NO_CHECKPOINT),",
                "WARP_NODE(0xF1, LEVEL_CASTLE_COURTYARD, 0x01, 0x0B, WARP_NO_CHECKPOINT),"]
    R, RJ = TEX["roche"], TEX["roche_jeu"]
    LAC = (-1100, 1100, -2100, -500)
    PROF = -600
    z.quads += piece(-1600, 1600, 0, 1900, -3400, 800, sol=[LAC], tex_sol=RJ, tex_mur=R, tex_plafond=RJ)
    # Le lac : parois, fond, eau
    xa, xb, za, zb = LAC
    z.quads += rect("x", xa, za, zb, PROF, 0, (1, 0, 0), RJ) + rect("x", xb, za, zb, PROF, 0, (-1, 0, 0), RJ)
    z.quads += rect("z", za, xa, xb, PROF, 0, (0, 0, 1), RJ) + rect("z", zb, xa, xb, PROF, 0, (0, 0, -1), RJ)
    z.quads += rect("y", PROF, xa, xb, za, zb, (0, 1, 0), RJ)
    for ny in (1, -1):
        z.quads.append(Quad([(xa, -80, za), (xb, -80, za), (xb, -80, zb), (xa, -80, zb)], (0, ny, 0), TEX["eau"],
                            solide=False, transparent=True))
    z.eaux.append((xa, za, xb, zb, -80))
    # Pierres de gué
    gue = [(0, -800, 40), (-450, -1100, 90), (50, -1450, 140), (550, -1750, 60)]
    for (cx, cz, h) in gue:
        z.quads += bloc(cx - 130, cx + 130, PROF, h, cz - 130, cz + 130, RJ, tex_cote=R)
    # La colonne et sa rampe en spirale
    CX, CZ = 0, -2800
    z.quads += bloc(CX - 260, CX + 260, 0, 1300, CZ - 260, CZ + 260, R)
    marches = []
    for i in range(6):
        a = math.radians(200 - i * 70)
        mx, mz = CX + int(470 * math.cos(a)), CZ - int(470 * math.sin(a))
        h = 200 + i * 200
        marches.append((mx, mz, h))
        z.quads += bloc(mx - 150, mx + 150, h - 60, h, mz - 150, mz + 150, RJ, tex_cote=R, dessous=True)
    # Cristaux (décor)
    for (cx, cz, h) in ((-1300, -300, 500), (1350, -1200, 700), (-1250, -2900, 900), (1300, -3100, 600), (900, 500, 400)):
        z.quads += bloc(cx - 60, cx + 60, 0, h, cz - 60, cz + 60, TEX["cristal"])
    # Retour : tuyau vers la berge de la rivière
    z.objets.append(obj("E_MODEL_BITS_WARP_PIPE", -1100, 0, 450, "bhvWarpPipe", 0x21 << 16))
    z.warps.append("WARP_NODE(0x21, %s, 0x04, 0x21, WARP_NO_CHECKPOINT)," % numero("LEVEL_ANNEXES"))
    z.objets += [
        obj("E_MODEL_STAR", CX, 1450, CZ, "bhvStar", 6 << 24),
        obj("E_MODEL_SWOOP", -500, 1500, -2300, "bhvSwoop"),
        obj("E_MODEL_SWOOP", 600, 1500, -1700, "bhvSwoop"),
        obj("E_MODEL_SWOOP", 300, 1700, -3100, "bhvSwoop"),
        obj("E_MODEL_BUB", 400, -300, -1200, "bhvBub"),
        obj("E_MODEL_1UP", 1300, 60, 300, "bhv1Up"),
    ]
    for (cx, cz, h) in gue:
        z.objets.append(obj("E_MODEL_YELLOW_COIN", cx, h + 60, cz, "bhvYellowCoin"))
    for (mx, mz, h) in marches[1::2]:
        z.objets.append(obj("E_MODEL_YELLOW_COIN", mx, h + 60, mz, "bhvYellowCoin"))
    return z


def annexes():
    """Les annexes du château, derrière les portes ajoutées hors de l'aile : l'Arsenal des Bob-ombs
    (zone 1), deux salles d'essai vides pour valider des emplacements (zones 2 et 3), la route
    à l'extérieur du château (zone 4) et la grotte secrète de la rivière (zone 5). Chaque porte ramène devant sa porte du château."""
    zones = [arsenal()]
    for i, mur in ((2, TEX["pierre"]), (3, TEX["roche"])):
        z = Zone(i, spawn=(0, 0, 0, 180), warps_defaut=False)
        z.quads += piece(-900, 900, 0, 800, -1800, 600, ouvertures=[("S", 0, 0)], tex_mur=mur)
        z.porte("S", 0, 0, 600, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)
        z.warps.append(RETOUR_CHATEAU)
        zones.append(z)
    zones.append(route())
    zones.append(grotte_riviere())
    ecrire_niveau("annexes", "LEVEL_ANNEXES", zones)


# ---------------------------------------------------------------------------
# Les Collines Sucrées (tableau de la Grande Galerie, côté ouest, au fond)
# ---------------------------------------------------------------------------

def B(nom):
    """Texture dessinée pour les Collines Sucrées (voir outils/dessiner_textures.py)."""
    return "b_" + nom


def polygone(cx, cz, rayon, n=16):
    """Sommets d'un polygone régulier (une face plate tournée vers chaque axe)."""
    rot = math.pi / n
    return [(int(round(cx + rayon * math.cos(rot + 2 * math.pi * i / n))),
             int(round(cz + rayon * math.sin(rot + 2 * math.pi * i / n)))) for i in range(n)]


def prisme(cx, cz, rayon, y0, y1, dessus, cote=None, n=16, dessous=False, surface="SURFACE_DEFAULT",
           image_dessus=False):
    """Un cylindre (gâteau, bonbon, disque de sucette) : polygone régulier à n côtés (n pair).
    image_dessus : l'image du dessus est posée une seule fois (sucette), au lieu d'être répétée."""
    pts = polygone(cx, cz, rayon, n)
    cote = cote or dessus
    q = []

    def uv_image(p):
        return (int(1024 + (p[0] - cx) / rayon * 1024), int(1024 + (p[2] - cz) / rayon * 1024))

    for (y, ny, tex, surf) in ((y1, 1, dessus, surface), (y0, -1, cote, "SURFACE_DEFAULT")):
        if ny < 0 and not dessous:
            continue
        for i in range(0, n, 2):
            a, b, d = pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
            coins = [(cx, y, cz), (a[0], y, a[1]), (b[0], y, b[1]), (d[0], y, d[1])]
            uv = [uv_image(c) for c in coins] if (image_dessus and ny > 0) else None
            q.append(Quad(coins, (0, ny, 0), tex, surf, uv=uv))
    cumul = 0.0
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        ang = math.pi / n + 2 * math.pi * (i + 0.5) / n
        longueur = math.hypot(b[0] - a[0], b[1] - a[1])
        u0 = int((cumul % 512) * 4)
        u1 = u0 + int(longueur * 4)
        coins = [(a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], y1, b[1]), (a[0], y1, a[1])]
        uv = [(u0, -y0 * 4), (u1, -y0 * 4), (u1, -y1 * 4), (u0, -y1 * 4)]
        q.append(Quad(coins, (math.cos(ang), 0, math.sin(ang)), cote, uv=uv))
        cumul += longueur
    return q


def sucette_debout(cx, cz, haut, rayon=260, epaisseur=40, n=16):
    """Sucette géante plantée dans le sol : bâton de sucre d'orge et disque vertical (face au sud et au nord)."""
    q = bloc(cx - 30, cx + 30, 0, haut - rayon + 20, cz - 30, cz + 30, B("sucre_orge"))
    cy = haut
    pts = [(int(round(cx + rayon * math.cos(math.pi / n + 2 * math.pi * i / n))),
            int(round(cy + rayon * math.sin(math.pi / n + 2 * math.pi * i / n)))) for i in range(n)]
    for (zf, nz) in ((cz + epaisseur // 2, 1), (cz - epaisseur // 2, -1)):
        for i in range(0, n, 2):
            a, b, d = pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
            coins = [(cx, cy, zf), (a[0], a[1], zf), (b[0], b[1], zf), (d[0], d[1], zf)]
            uv = [(int(1024 + (c[0] - cx) / rayon * 1024 * nz), int(1024 - (c[1] - cy) / rayon * 1024)) for c in coins]
            q.append(Quad(coins, (0, 0, nz), B("sucette"), uv=uv))
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        ang = math.pi / n + 2 * math.pi * (i + 0.5) / n
        coins = [(a[0], a[1], cz - epaisseur // 2), (b[0], b[1], cz - epaisseur // 2),
                 (b[0], b[1], cz + epaisseur // 2), (a[0], a[1], cz + epaisseur // 2)]
        q.append(Quad(coins, (math.cos(ang), math.sin(ang), 0), B("glacage_rose"), uv=[(0, 0), (256, 0), (256, 160), (0, 160)]))
    return q


def poteau(zone, x, z, y0, hauteur):
    """Sucre d'orge où Mario peut grimper (comme un mât) : dessin seul, la prise est un objet."""
    for q in bloc(x - 35, x + 35, y0, y0 + hauteur, z - 35, z + 35, B("sucre_orge")):
        q.solide = False
        zone.quads.append(q)
    zone.objets.append(obj("MODEL_NONE", x, y0, z, "bhvPoleGrabbing", (hauteur // 10) << 16))


def plateau(x0, x1, y0, y1, z0, z1, dessus, cote, pas=2000):
    """Grand bloc plat : le dessus est découpé en dalles."""
    return dalles(x0, x1, z0, z1, y1, dessus, pas) + bloc(x0, x1, y0, y1, z0, z1, cote, dessous=True)[1:]


# Gelée rebondissante : main.lua fait rebondir Mario sur ce type de sol.
SOL_GELEE = "SURFACE_NOISE_DEFAULT"
# Super-gelée (violette) : elle envoie beaucoup plus haut (jusqu'aux nuages).
SOL_SUPER_GELEE = "SURFACE_NOISE_SLIPPERY"


def gelee(x, z, y, demi=150, couleur="gelee_verte", surface=SOL_GELEE):
    return bloc(x - demi, x + demi, y, y + 60, z - demi, z + demi, B(couleur), surface=surface)


def plan_incline(x0, x1, z0, z1, y_a, y_b, axe, texture, surface="SURFACE_DEFAULT", sous=False):
    """Plan incliné rectangulaire : la hauteur va de y_a (côté x0 ou z0) à y_b (côté x1 ou z1)
    selon `axe` ("x" ou "z"). sous=True : face tournée vers le bas (plafond, dessous d'un toit)."""
    if axe == "x":
        pts = [(x0, y_a, z0), (x1, y_b, z0), (x1, y_b, z1), (x0, y_a, z1)]
    else:
        pts = [(x0, y_a, z0), (x1, y_a, z0), (x1, y_b, z1), (x0, y_b, z1)]
    n = _normale(*pts)
    if sous:
        n = tuple(-v for v in n)
    return [Quad(pts, n, texture, surface)]


def rampe(x0, x1, z0, z1, y_a, y_b, axe, dessus, cote, epaisseur=80):
    """Rampe pleine (pont incliné) : dessus incliné, côtés et dessous."""
    q = plan_incline(x0, x1, z0, z1, y_a, y_b, axe, dessus)
    q += plan_incline(x0, x1, z0, z1, y_a - epaisseur, y_b - epaisseur, axe, cote, sous=True)
    e = epaisseur
    if axe == "z":
        for (x, nx) in ((x0, -1), (x1, 1)):
            q.append(Quad([(x, y_a - e, z0), (x, y_b - e, z1), (x, y_b, z1), (x, y_a, z0)], (nx, 0, 0), cote))
        q += rect("z", z0, x0, x1, y_a - e, y_a, (0, 0, -1), cote) + rect("z", z1, x0, x1, y_b - e, y_b, (0, 0, 1), cote)
    else:
        for (zz, nz) in ((z0, -1), (z1, 1)):
            q.append(Quad([(x0, y_a - e, zz), (x1, y_b - e, zz), (x1, y_b, zz), (x0, y_a, zz)], (0, 0, nz), cote))
        q += rect("x", x0, z0, z1, y_a - e, y_a, (-1, 0, 0), cote) + rect("x", x1, z0, z1, y_b - e, y_b, (1, 0, 0), cote)
    return q


def maison_pain_epices(z, x0, x1, z0, z1, haut=700, pente=0.58, debord=100):
    """La maison de Mamie Praline : murs de biscuit, toit à deux pans (en pente douce, on peut y
    marcher), pignons qui suivent exactement le toit, porte au sud (vers la zone 2), fenêtres.
    Renvoie la hauteur du faîte."""
    zc = (z0 + z1) // 2
    demi = (z1 - z0) // 2
    faite = int(haut + demi * pente)
    bas_toit = int(haut - debord * pente)
    mur, toit = B("biscuit"), B("chocolat")
    q = []
    # Murs (vus de l'extérieur) ; le mur sud est percé de la porte
    q += rect("x", x0, z0, z1, 0, haut, (-1, 0, 0), mur) + rect("x", x1, z0, z1, 0, haut, (1, 0, 0), mur)
    q += rect("z", z0, x0, x1, 0, haut, (0, 0, -1), mur)
    xp = (x0 + x1) // 2
    q += surface_trouee("z", z1, x0, x1, 0, haut, (0, 0, 1), mur, [(xp - 81, xp + 81, 0, OUVERTURE_H)])
    niche = _niche("N", z1, xp - 81, xp + 81, 0, mur, B("chocolat"))
    for qq in niche:
        qq.sombre = True
    q += niche
    # Pignons (est et ouest) : un triangle exactement sous les deux pans (visuel ; le toit est solide)
    for (x, nx) in ((x0, -1), (x1, 1)):
        q.append(Quad([(x, haut, z0), (x, haut, z1), (x, faite, zc), (x, faite, zc)], (nx, 0, 0), mur, solide=False))
    # Les deux pans (dessus solide en chocolat, dessous visible), qui débordent des murs
    for (za, zb, ya, yb) in ((z1 + debord, zc, bas_toit, faite), (z0 - debord, zc, bas_toit, faite)):
        lo, hi = sorted((za, zb))
        y_lo, y_hi = (ya, yb) if za < zb else (yb, ya)
        q += plan_incline(x0 - debord, x1 + debord, lo, hi, y_lo, y_hi, "z", toit)
        dessous = plan_incline(x0 - debord, x1 + debord, lo, hi, y_lo - 20, y_hi - 20, "z", B("genoise"), sous=True)
        for qq in dessous:
            qq.solide = False
        q += dessous
    # Bordure de crème au faîte, cheminée, fenêtres en sucre d'orge (gelée orange)
    q += bloc(x0 - debord, x1 + debord, faite - 10, faite + 30, zc - 40, zc + 40, B("creme"))
    q += bloc(x0 + 250, x0 + 400, faite - 200, faite + 350, zc - 300, zc - 150, B("chocolat"), tex_cote=B("biscuit"))
    for xf in (x0 + 180, x1 - 330):
        q.append(Quad([(xf, 280, z1 + 2), (xf + 150, 280, z1 + 2), (xf + 150, 480, z1 + 2), (xf, 480, z1 + 2)],
                      (0, 0, 1), B("gelee_orange"), solide=False))
    for zf in (z0 + 200, z1 - 350):
        for (x, nx) in ((x0 - 2, -1), (x1 + 2, 1)):
            q.append(Quad([(x, 280, zf), (x, 280, zf + 150), (x, 480, zf + 150), (x, 480, zf)], (nx, 0, 0),
                          B("gelee_orange"), solide=False))
    z.quads += q
    z.porte("N", xp, 0, z1, 0x0B, "E_MODEL_HMC_WOODEN_DOOR", vers_salle=False)
    return faite


def canal(axe, a0, a1, c0, c1, y0, y1, sol, mur, hmur=450):
    """Un tronçon de toboggan : sol incliné le long de `axe` (de a0, hauteur y0, à a1, hauteur y1)
    entre c0 et c1, avec un mur de chaque côté."""
    lo, hi = sorted((a0, a1))
    ya, yb = (y0, y1) if a0 < a1 else (y1, y0)
    if axe == "z":
        q = plan_incline(c0, c1, lo, hi, ya, yb, "z", sol)
        for (c, n) in ((c0, (1, 0, 0)), (c1, (-1, 0, 0))):
            q.append(Quad([(c, ya, lo), (c, yb, hi), (c, yb + hmur, hi), (c, ya + hmur, lo)], n, mur))
    else:
        q = plan_incline(lo, hi, c0, c1, ya, yb, "x", sol)
        for (c, n) in ((c0, (0, 0, 1)), (c1, (0, 0, -1))):
            q.append(Quad([(lo, ya, c), (hi, yb, c), (hi, yb + hmur, c), (lo, ya + hmur, c)], n, mur))
    return q


def palier(x0, x1, z0, z1, y, sol, mur, murs, hmur=450):
    """Virage du toboggan : un sol plat et des murs sur les côtés extérieurs (`murs` : "NSOE")."""
    q = rect("y", y, x0, x1, z0, z1, (0, 1, 0), sol)
    for c in murs:
        if c == "N":
            q += rect("z", z0, x0, x1, y, y + hmur, (0, 0, 1), mur)
        elif c == "S":
            q += rect("z", z1, x0, x1, y, y + hmur, (0, 0, -1), mur)
        elif c == "O":
            q += rect("x", x0, z0, z1, y, y + hmur, (1, 0, 0), mur)
        else:
            q += rect("x", x1, z0, z1, y, y + hmur, (-1, 0, 0), mur)
    return q


def nuage_sucre(cx, cz, haut, rayon=380):
    """Nuage de barbe à papa (on peut marcher dessus)."""
    return prisme(cx, cz, rayon, haut - 120, haut, B("barbe_a_papa"), n=12, dessous=True)


def bougie(cx, cz, y0, haut, couleur):
    """Bougie d'anniversaire plantée dans le gâteau (on saute de bougie en bougie)."""
    q = prisme(cx, cz, 110, y0, haut, B("creme"), B(couleur), n=8)
    q += [qq for qq in prisme(cx, cz, 30, haut, haut + 90, B("gelee_orange"), n=6)]
    return q


GATEAU = (0, -4800)


def bonbons():
    """Les Collines Sucrées, version 2 (voir docs/collines_sucrees_conception.md).
    Un vrai niveau avec sélecteur d'étoiles (cours n°25, « The End », dont l'emplacement de
    sauvegarde est libre) : 6 missions (étoiles 0 à 5) et 100 pièces (étoile 6).
      0. La cerise sur le gâteau        3. La sucette dans les nuages (super-gelée cachée)
      1. Le Gros Bully du caramel       4. Les 8 pièces rouges
      2. L'épave du lac de chocolat     5. Le toboggan de la maison (zone 2)"""
    z = Zone(1, spawn=(0, 1100, 6900, 180), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_GRASS",
             fond="BACKGROUND_ABOVE_CLOUDS", terrain="TERRAIN_GRASS", arrivee="bhvSpinAirborneWarp",
             ambiante=(0x84, 0x74, 0x7C), diffuse=(0xFF, 0xF2, 0xF4))
    sortie_vers_tableau(z, 0x34, 0x35)
    z.quads += vide_mortel(-7900, 7900, -7900, 7900)
    o = z.objets
    pieces = []

    # --- Le biscuit de départ (sud) et son pont de gaufrette --------------------
    z.quads += plateau(-1500, 1500, -700, 300, 5000, 7600, B("biscuit"), B("genoise"))
    z.quads += rampe(-250, 250, 4300, 5000, 0, 300, "z", B("gaufrette"), B("genoise"))
    for x in (-270, 250):                                    # rambardes en sucre d'orge
        z.quads += rampe(x, x + 20, 4300, 5000, 110, 410, "z", B("sucre_orge"), B("sucre_orge"), epaisseur=30)
        for zz in (4350, 4650, 4950):
            yb = int(300 * (zz - 4300) / 700)
            z.quads += bloc(x, x + 20, yb, yb + 110, zz - 10, zz + 10, B("sucre_orge"))
    # Corniche cachée sous le pont (pièce rouge) et sucre d'orge pour remonter
    z.quads += bloc(-260, 520, -410, -330, 4300, 4460, B("chocolat"), dessous=True)
    poteau(z, 420, 4400, -330, 330)
    # Corniche cachée derrière le biscuit (pièce rouge), avec une gelée pour remonter
    z.quads += bloc(-450, 450, -180, -100, 7600, 7900, B("biscuit"), dessous=True)
    z.quads += gelee(120, 7750, -100, 120)

    # --- La grande plaine : prairie, village, forêt de sucettes, plaine du gâteau ---
    z.quads += plateau(-3000, 3000, -1300, 0, -7800, 4300, B("pate_amande"), B("genoise"))
    faite = maison_pain_epices(z, -2100, -700, 600, 1600)
    # Marches de chocolat vers le toit (côté est) : la pièce rouge est sur le faîte
    z.quads += bloc(-650, -400, 0, 250, 1150, 1400, B("chocolat"))
    z.quads += bloc(-650, -400, 0, 450, 900, 1150, B("chocolat"))
    z.quads += bloc(-700, -450, 0, 650, 650, 900, B("chocolat"))
    # Gelées de la prairie
    z.quads += gelee(900, 2700, 0)
    z.quads += gelee(-300, -900, 0, 130, "gelee_orange")
    # La forêt de sucettes (est de la prairie) et la super-gelée cachée au milieu
    for (sx, sz, h) in ((1300, 1000, 700), (1850, 1500, 820), (2450, 900, 760), (1500, 2350, 900), (2550, 2950, 700),
                        (1900, 3600, 780), (1150, 3150, 650), (2600, 2050, 860), (2050, 2900, 950), (2650, 3700, 720)):
        z.quads += sucette_debout(sx, sz, h)
    SG = (2150, 2350)
    z.quads += gelee(SG[0], SG[1], 0, 140, "gelee_violette", surface=SOL_SUPER_GELEE)
    # Interrupteur bleu (derrière la maison) et pièces bleues autour de la maison
    o.append(obj("E_MODEL_BLUE_COIN_SWITCH", -1400, 0, 300, "bhvBlueCoinSwitch"))
    for (x, zz) in ((-2400, 300), (-2450, 1100), (-2400, 1900), (-1400, 2150), (-400, 1900), (-350, 300)):
        o.append(obj("E_MODEL_BLUE_COIN", x, 60, zz, "bhvHiddenBlueCoin"))

    # --- Le Grand Gâteau (nord) : 5 étages à gravir en spirale ----------------
    gx, gz = GATEAU
    ETAGES = [(2400, 0, 600, "creme", "genoise"), (1900, 600, 1200, "glacage_rose", "genoise"),
              (1400, 1200, 1800, "creme", "chocolat"), (900, 1800, 2400, "glacage_rose", "genoise"),
              (500, 2400, 3000, "creme", "chocolat")]
    for (r, y0, y1, dessus, cote) in ETAGES:
        z.quads += prisme(gx, gz, r, y0, y1, B(dessus), B(cote))
    z.quads += prisme(gx, gz, 260, 3000, 3220, B("cerise"), n=12)
    z.quads += prisme(gx, gz, 170, 3220, 3320, B("cerise"), n=12)
    face = lambda r: int(r * math.cos(math.pi / 16))       # distance du centre à une face plate
    # Étage 1 (sud) : marches de chocolat
    z.quads += bloc(-300, 300, 0, 200, gz + face(2400) + 300, gz + face(2400) + 550, B("chocolat"))
    z.quads += bloc(-300, 300, 0, 400, gz + face(2400), gz + face(2400) + 300, B("chocolat"))
    # Étage 2 (est) : une gelée sur l'étage 1
    z.quads += gelee(gx + 2150, gz, 600, 140)
    # Étage 3 (nord) : blocs de chocolat, gardés par un Thwomp
    zn = gz - (face(1900) + face(1400)) // 2
    z.quads += bloc(300, 600, 1200, 1400, zn - 170, zn + 170, B("chocolat"))
    z.quads += bloc(-150, 150, 1200, 1600, zn - 170, zn + 170, B("chocolat"))
    # Étage 4 (ouest) : ascenseur de gaufrette (posé par main.lua) ; étage 5 (sud) : bougies
    for (bx, bz, h, c) in ((-480, gz + 700, 2600, "gelee_verte"), (-80, gz + 730, 2800, "gelee_orange"),
                           (330, gz + 660, 3000, "gelee_violette")):
        z.quads += bougie(bx, bz, 2400, h, c)
    # Bougies décoratives au bord de l'étage 1
    for k in range(8):
        a = 2 * math.pi * (k + 0.5) / 8
        z.quads += bougie(int(gx + 2250 * math.cos(a)), int(gz + 2250 * math.sin(a)), 600, 900, "gelee_verte" if k % 2 else "gelee_orange")

    # --- Le lac de chocolat chaud (ouest) et l'épave -------------------------
    LX0, LX1, LZ0, LZ1, FOND, EAU = -7400, -3000, -5600, 3900, -1600, -150
    z.quads += dalles(LX0, LX1, LZ0, LZ1, FOND, B("chocolat"))
    for (x0, x1, z0_, z1_) in ((-7800, LX0, -6000, 4300), (LX0, -3000, -6000, LZ0), (LX0, -3000, LZ1, 4300)):
        z.quads += plateau(x0, x1, -1700, 0, z0_, z1_, B("pate_amande"), B("biscuit"))
    z.quads += rect("x", -3000, LZ0, LZ1, FOND, -1300, (-1, 0, 0), B("biscuit"))   # bas de la rive est
    for ny in (1, -1):
        for xa in range(LX0, LX1, 2200):
            for za in range(LZ0, LZ1, 2400):
                xb, zb = min(xa + 2200, LX1), min(za + 2400, LZ1)
                z.quads.append(Quad([(xa, EAU, za), (xb, EAU, za), (xb, EAU, zb), (xa, EAU, zb)], (0, ny, 0),
                                    B("chocolat_chaud"), solide=False, transparent=215))
    z.eaux.append((LX0, LZ0, LX1, LZ1, EAU))
    z.quads += prisme(-4800, -1500, 500, FOND, 150, B("gelee_violette"), n=12)        # île de guimauve
    z.quads += bloc(-3400, -3000, FOND, -120, -200, 400, B("chocolat"))               # marches pour sortir
    z.quads += bloc(-3400, -3000, FOND, -120, 2900, 3500, B("chocolat"))
    # L'épave : une coque de biscuit couchée au fond, une brèche à la poupe (est), le mât qui dépasse
    EX0, EX1, EZ0, EZ1, EY = -6200, -4600, 600, 1400, -850
    BR = (850, 1150, FOND, FOND + 320)                     # la brèche (z, y)
    coque = B("gaufrette")
    z.quads += rect("y", EY, EX0, EX1, EZ0, EZ1, (0, 1, 0), B("genoise"))           # pont
    z.quads += rect("x", EX0, EZ0, EZ1, FOND, EY, (-1, 0, 0), coque)
    z.quads += surface_trouee("x", EX1, EZ0, EZ1, FOND, EY, (1, 0, 0), coque, [BR])
    z.quads += rect("z", EZ0, EX0, EX1, FOND, EY, (0, 0, -1), coque) + rect("z", EZ1, EX0, EX1, FOND, EY, (0, 0, 1), coque)
    I = 60                                                  # épaisseur de la coque (vue de l'intérieur)
    z.quads += piece(EX0 + I, EX1 - I, FOND, EY - I, EZ0 + I, EZ1 - I, sol=False, tex_mur=B("genoise"),
                     tex_plafond=B("genoise"), ouvertures=[("E", 1000, FOND, BR[1] - BR[0], BR[3] - BR[2], I, False)])
    z.quads += bloc(-5440, -5360, EY, 450, 960, 1040, B("reglisse"))                  # le mât
    z.quads += bloc(-5440, -5360, 250, 300, 700, 1300, B("reglisse"))                 # la vergue
    z.quads += bloc(-5420, -5380, 300, 440, 960, 1300, B("glacage_rose"))             # le drapeau

    # --- La fosse de caramel (est) et l'île du Gros Bully ---------------------
    CX0, CX1, CZ0, CZ1, CARAMEL = 3000, 7400, -5600, 3900, -500
    z.quads += dalles(CX0, CX1, CZ0, CZ1, CARAMEL, B("caramel"), surface="SURFACE_BURNING")
    for (x0, x1, z0_, z1_) in ((CX1, 7800, -6000, 4300), (CX0, CX1, -6000, CZ0), (CX0, CX1, CZ1, 4300)):
        z.quads += plateau(x0, x1, -1300, 0, z0_, z1_, B("pate_amande"), B("biscuit"))
    IB = (5200, -1000)
    z.quads += prisme(IB[0], IB[1], 1000, CARAMEL - 100, 0, B("glacage_rose"), B("genoise"))
    z.quads += bloc(4550, 5050, CARAMEL - 100, 0, 1250, 1750, B("chocolat"))           # pilier entre les gaufrettes
    for (px, pz, h) in ((6000, 3450, 0), (6450, 2850, 150), (6050, 2250, 300), (5600, 1700, 150), (5500, 1050, 0),
                        (5450, 450, 50)):
        z.quads += bloc(px - 220, px + 220, CARAMEL - 100, h, pz - 220, pz + 220, B("chocolat"))
    # La grande sucette de l'est (bâton à grimper, disque au sommet)
    poteau(z, 7100, -3000, 0, 1100)
    z.quads += prisme(7100, -3000, 450, 1140, 1200, B("sucette"), B("creme"), dessous=True, image_dessus=True)
    for (sx, sz, h) in ((7500, -1300, 650), (7500, 1500, 700), (3800, -5800, 760)):
        z.quads += sucette_debout(sx, sz, h)

    # --- Le ciel de barbe à papa et la Sucette céleste ----------------------
    NUAGES = [(2700, 2250, 2200), (3350, 1700, 2300), (4900, 500, 2450), (5700, -300, 2550), (6400, -1150, 2600),
              (6950, -2150, 2600)]
    for (cx, cz, h) in NUAGES:
        z.quads += nuage_sucre(cx, cz, h)
    z.quads += gelee(6950, -2150, 2600, 140, "gelee_verte")                           # pour remonter à la Sucette
    SC = (6650, -2950, 3050)
    z.quads += prisme(SC[0], SC[1], 600, SC[2] - 60, SC[2], B("sucette"), B("creme"), dessous=True, image_dessus=True)
    z.quads += bloc(SC[0] - 40, SC[0] + 40, SC[2] - 900, SC[2] - 60, SC[1] - 40, SC[1] + 40, B("sucre_orge"))

    # --- Étoiles ----------------------------------------------------------
    o += [
        obj("E_MODEL_STAR", gx, 3550, gz, "bhvStar", 0 << 24),                       # 1. la cerise
        obj("E_MODEL_STAR", EX0 + 200, FOND + 200, 1000, "bhvStar", 2 << 24),         # 3. l'épave (proue)
        obj("E_MODEL_STAR", SC[0], SC[2] + 300, SC[1], "bhvStar", 3 << 24),           # 4. la Sucette céleste
        obj("MODEL_NONE", 0, 700, 5600, "bhvHiddenRedCoinStar", 4 << 24),             # 5. pièces rouges
        obj("E_MODEL_BULLY_BOSS", IB[0], 0, IB[1], "bhvBigBully", 1 << 24),           # 2. le Gros Bully
    ]
    for (x, y, zz) in ((-1400, faite + 80, 1100), (0, -270, 4380), (-5150, EY + 60, 1000), (7100, 1260, -3000),
                       (4900, 2510, 500), (-4800, 210, -1500), (0, 660, gz - 2150), (-300, -40, 7750)):
        o.append(obj("E_MODEL_RED_COIN", x, y, zz, "bhvRedCoin"))

    # --- Ennemis ---------------------------------------------------------
    o += [
        obj("E_MODEL_GOOMBA", 800, 0, 600, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", 1400, 0, -800, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", -1300, 0, 3000, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", 500, 0, 3500, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", -1500, 0, -1300, "bhvGoomba", 0x00010000),
        obj("E_MODEL_BLACK_BOBOMB", 300, 0, -1300, "bhvBobomb"),
        obj("E_MODEL_BLACK_BOBOMB", 1200, 0, 1900, "bhvBobomb"),
        obj("E_MODEL_CHUCKYA", -400, 0, -200, "bhvChuckya"),
        obj("E_MODEL_GOOMBA", -1700, 600, gz - 900, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", 1650, 600, gz + 1100, "bhvGoomba"),
        obj("E_MODEL_POKEY_HEAD", -1150, 1200, gz + 1100, "bhvPokey"),
        obj("E_MODEL_THWOMP", 0, 1800, gz - face(900) - 250, "bhvThwomp"),
        obj("E_MODEL_FLYGUY", 1400, 2800, gz, "bhvFlyGuy"),
        obj("E_MODEL_BUB", -5600, FOND + 150, 1050, "bhvBub"),
        obj("E_MODEL_BUB", -5000, -900, 300, "bhvBub"),
        obj("E_MODEL_BUB", -4200, -700, 1700, "bhvBub"),
        obj("E_MODEL_SKEETER", -5200, EAU, 2600, "bhvSkeeter"),
        obj("E_MODEL_SKEETER", -4300, EAU, -3500, "bhvSkeeter"),
        obj("E_MODEL_BULLY", 5200, 0, -5800, "bhvSmallBully"),
        obj("E_MODEL_BULLY", 6200, 0, 4100, "bhvSmallBully"),
        obj("E_MODEL_BULLY", 7600, 0, -800, "bhvSmallBully"),
        obj("E_MODEL_FLYGUY", 2300, 900, 2900, "bhvFlyGuy"),
        obj("E_MODEL_FLYGUY", 5200, 800, -1000, "bhvFlyGuy"),
        obj("E_MODEL_1UP", -4800, 220, -1650, "bhv1Up"),
        obj("E_MODEL_1UP", -1000, 1860, gz, "bhv1Up"),
        obj("E_MODEL_1UP", 7100, 60, 4100, "bhv1Up"),
    ]
    # Panneaux (main.lua affiche leur texte quand on s'approche)
    for (x, y, zz, a) in ((450, 300, 5550, 180), (-450, 0, 2350, 180), (-2850, 0, 3100, 270), (2800, 0, -400, 90),
                          (-1000, 0, 1900, 180)):
        o.append(obj("E_MODEL_WOODEN_SIGNPOST", x, y, zz, "bhvStaticObject", 0, a))

    # --- Pièces jaunes (plus de 100 au total avec les rouges, les bleues et les ennemis) ---
    pieces += [(0, 360, 6500), (0, 360, 6000), (0, 60, 3800), (0, 60, 3200), (0, 60, 2600), (0, 60, 2000),
               (0, 60, 1400), (0, 60, 800), (0, 60, 200), (0, 60, -400), (0, 60, -1000), (0, 60, -1600)]
    pieces += [(900, 160, 2700), (-300, 160, -900), (SG[0], 260, SG[1])]
    for i in range(12):                                     # couronne de l'étage 1
        a = 2 * math.pi * i / 12
        pieces.append((int(gx + 2150 * math.cos(a)), 660, int(gz + 2150 * math.sin(a))))
    for i in range(8):                                      # couronne de l'étage 3
        a = 2 * math.pi * i / 8
        pieces.append((int(gx + 1150 * math.cos(a)), 1860, int(gz + 1150 * math.sin(a))))
    for i in range(8):                                      # anneau autour du mât
        a = 2 * math.pi * i / 8
        pieces.append((int(-5400 + 500 * math.cos(a)), -500, int(1000 + 500 * math.sin(a))))
    pieces += [(-5800, FOND + 100, 1000), (-5400, FOND + 100, 1000), (-5000, FOND + 100, 1000)]   # dans l'épave
    for i in range(6):                                      # autour de l'île de guimauve
        a = 2 * math.pi * i / 6
        pieces.append((int(-4800 + 700 * math.cos(a)), -60, int(-1500 + 700 * math.sin(a))))
    for i in range(8):                                      # couronne de l'étage 2
        a = 2 * math.pi * (i + 0.5) / 8
        pieces.append((int(gx + 1630 * math.cos(a)), 1260, int(gz + 1630 * math.sin(a))))
    pieces += [(0, 160, 4500), (0, 260, 4800), (-1400, 60, 2400), (-2300, 60, 2400)]
    for x in range(3300, 4401, 550):                        # chemin des gaufrettes
        pieces.append((x, 160, 1500))
    for (cx, cz, h) in NUAGES:
        pieces.append((cx, h + 60, cz))
    for (px, pz, h) in ((6000, 3450, 0), (6050, 2250, 300), (5500, 1050, 0)):
        pieces.append((px, h + 60, pz))
    for (x, y, zz) in pieces:
        o.append(obj("E_MODEL_YELLOW_COIN", x, y, zz, "bhvYellowCoin"))
    # Retour du toboggan : devant la maison
    z.warps.append("WARP_NODE(0x0C, %s, 0x01, 0x0C, WARP_NO_CHECKPOINT)," % numero("LEVEL_BONBONS"))
    o.append(obj("MODEL_NONE", -1400, 0, 1950, "bhvInstantActiveWarp", 0x0C << 16, 0))

    # =====================================================================
    # Zone 2 : l'intérieur de la maison, un grenier puis un long toboggan (comme la glissade de
    # la princesse : terrain « glissade », Mario glisse dès que le sol penche).
    m = Zone(2, spawn=(0, 4000, 1000, 180), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_SLIDE", fond="BACKGROUND_ABOVE_CLOUDS",
             terrain="TERRAIN_SLIDE", ambiante=(0x80, 0x70, 0x68), diffuse=(0xFF, 0xEC, 0xD8))
    m.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x34, WARP_NO_CHECKPOINT)," % numero("LEVEL_GALERIE"),
                "WARP_NODE(0xF1, %s, 0x01, 0x35, WARP_NO_CHECKPOINT)," % numero("LEVEL_GALERIE")]
    m.quads += vide_mortel(-7000, 7000, -7000, 7000)
    SOL, MUR = B("glacage_rose"), B("genoise")
    # Le grenier (départ) : porte au sud, ouverture au nord sur le toboggan
    m.quads += piece(-700, 700, 4000, 4600, 400, 1600, tex_sol=B("gaufrette"), tex_mur=B("biscuit"),
                     tex_plafond=B("chocolat"), ouvertures=[("S", 0, 4000), ("N", 0, 4000, 600, 450, 0)])
    m.porte("S", 0, 4000, 1600, 0x0B, "E_MODEL_HMC_WOODEN_DOOR", vers_salle=True)
    relier("LEVEL_BONBONS", z, 0x0B, m, 0x0B)
    # Le toboggan : 4 descentes et 3 virages
    m.quads += canal("z", 400, -3000, -300, 300, 4000, 3000, SOL, MUR)
    m.quads += palier(-300, 900, -3600, -3000, 3000, SOL, MUR, "NO")
    m.quads += rect("z", -3000, 300, 900, 3000, 3450, (0, 0, -1), MUR)
    m.quads += canal("x", 900, 3900, -3600, -3000, 3000, 2000, B("creme"), MUR)
    m.quads += palier(3900, 4500, -3600, -3000, 2000, SOL, MUR, "NE")
    m.quads += canal("z", -3000, 1800, 3900, 4500, 2000, 900, SOL, MUR)
    m.quads += palier(3900, 4500, 1800, 2400, 900, SOL, MUR, "ES")
    m.quads += canal("x", 3900, -1000, 1800, 2400, 900, 0, B("creme"), MUR)
    # La salle d'arrivée : l'étoile, et une porte qui ramène devant la maison
    m.quads += piece(-3000, -1000, 0, 900, 1200, 3000, tex_sol=B("gaufrette"), tex_mur=B("biscuit"),
                     tex_plafond=B("chocolat"), ouvertures=[("E", 2100, 0, 600, 450, 0), ("O", 2100, 0)])
    m.porte("O", 2100, 0, -3000, 0x0C, "E_MODEL_HMC_WOODEN_DOOR", vers_salle=True)
    m.warps.append("WARP_NODE(0x0C, %s, 0x01, 0x0C, WARP_NO_CHECKPOINT)," % numero("LEVEL_BONBONS"))
    m.objets.append(obj("E_MODEL_STAR", -2200, 250, 2100, "bhvStar", 5 << 24))       # 6. le toboggan
    for (x, y, zz) in ((0, 3880, -300), (0, 3530, -1500), (0, 3180, -2700), (1800, 2780, -3300), (2900, 2420, -3300),
                       (4200, 1880, -2000), (4200, 1610, -500), (4200, 1330, 1000), (3000, 790, 2100), (1500, 520, 2100),
                       (0, 240, 2100), (-1500, 60, 2100)):
        m.objets.append(obj("E_MODEL_YELLOW_COIN", x, y, zz, "bhvYellowCoin"))

    ecrire_niveau("bonbons", "LEVEL_BONBONS", [z, m])


def gaufrette_mobile():
    """La gaufrette qui sert de plateforme mobile (posée et animée par main.lua)."""
    ecrire_acteur("gaufrette_mobile", bloc(-200, 200, -60, 0, -200, 200, "act_gaufrette", tex_cote="act_genoise",
                                           dessous=True), rayon=400)


def plateau_tour():
    """Le plateau de bois qui monte et file entre les consoles de la Tour (animé par main.lua)."""
    ecrire_acteur("plateau_tour", bloc(-150, 150, -60, 0, -150, 150, "act_planches", tex_cote="act_tour",
                                       dessous=True), rayon=400)


def ecrire_acteur(nom, quads, rayon=600):
    """Écrit actors/<nom>/ : un modèle 3D (avec collisions) que main.lua pose dans les niveaux
    du jeu d'origine (smlua_model_util_get_id("<nom>_geo"), smlua_collision_util_get("<nom>_collision"))."""
    dossier = os.path.join(DOSSIER_MOD, "actors", nom)
    os.makedirs(dossier, exist_ok=True)
    modele, opaque, transp = _listes_affichage(nom, quads, (0x80, 0x80, 0x80), (0xFF, 0xFF, 0xFF))
    utilisees = sorted({q.texture for q in quads if q.visible and q.texture in TEXTURES_ACTEURS})
    modele[:0] = ["Texture %s[] = {\n#include \"actors/%s/%s.inc.c\"\n};\n" % ((t,) + TEXTURES_ACTEURS[t][:2])
                  for t in utilisees]
    revert = ["\tgsDPPipeSync(),", "\tgsSPTexture(65535, 65535, 0, 0, 0),",
              "\tgsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),",
              "\tgsDPSetEnvColor(255, 255, 255, 255),", "\tgsSPEndDisplayList(),"]
    modele.append("Gfx %s_dl[] = {\n%s\n};\n" % (nom, "\n".join(opaque + revert)))
    _ecrire(os.path.join(dossier, "model.inc.c"), "\n".join(modele))
    _ecrire(os.path.join(dossier, "geo.inc.c"),
            "const GeoLayout %s_geo[] = {\n\tGEO_CULLING_RADIUS(%d),\n\tGEO_OPEN_NODE(),\n"
            "\t\tGEO_DISPLAY_LIST(LAYER_OPAQUE, %s_dl),\n\tGEO_CLOSE_NODE(),\n\tGEO_END(),\n};\n" % (nom, rayon, nom))
    index, verts, tris = {}, [], []
    for q in quads:
        if not q.solide:
            continue
        a_, b_, c_, d_ = q.ordonnes()
        for t in ((a_, b_, c_), (a_, c_, d_)):
            ids = []
            for pt in t:
                if pt not in index:
                    index[pt] = len(verts)
                    verts.append(pt)
                ids.append(index[pt])
            tris.append(ids)
    c = ["const Collision %s_collision[] = {" % nom, "\tCOL_INIT(),", "\tCOL_VERTEX_INIT(%d)," % len(verts)]
    c += ["\tCOL_VERTEX(%d, %d, %d)," % pt for pt in verts]
    c += ["\tCOL_TRI_INIT(SURFACE_DEFAULT, %d)," % len(tris)]
    c += ["\tCOL_TRI(%d, %d, %d)," % tuple(t) for t in tris]
    c += ["\tCOL_TRI_STOP(),", "\tCOL_END(),", "};", ""]
    _ecrire(os.path.join(dossier, "collision.inc.c"), "\n".join(c))
    # Les .bin/.col compilés par le jeu seraient plus récents : on les supprime pour forcer la recompilation.
    for f in os.listdir(os.path.join(DOSSIER_MOD, "actors")):
        if f.startswith(nom) and (f.endswith(".bin") or f.endswith(".col")):
            os.remove(os.path.join(DOSSIER_MOD, "actors", f))
    print("Acteur '%s' : %d faces." % (nom, len(quads)))


def acteurs():
    """Encadrement posé autour des nouvelles portes dans le château d'origine (avec un fond noir :
    ces portes sont contre un mur plein)."""
    ecrire_acteur("cadre_porte", encadrement(fond_noir=True))
    gaufrette_mobile()
    plateau_tour()


NIVEAUX = [salle_secrete, galerie, iles, glacier, fontaine, annexes, bonbons, acteurs]

if __name__ == "__main__":
    for n in NIVEAUX:
        n()
