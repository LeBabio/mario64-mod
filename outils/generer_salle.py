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
import re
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
           "LEVEL_FONTAINE": 54, "LEVEL_ANNEXES": 55, "LEVEL_BONBONS": 56, "LEVEL_MINE": 57}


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
for _n in ["iles", "glacier", "bonbons", "mine", "village"]:
    for _i in range(4):
        TEXTURES_PERSO["tableau_%s_%d" % (_n, _i)] = ("levels/galerie/tableau_%s_%d.rgba16" % (_n, _i), 64, 64)
# La Mine de Cristal : textures dessinées par outils/dessiner_textures.py (64x64).
TEXTURES_MINE = ["roche", "roche_sombre", "gravier", "herbe", "poutre", "planches", "rails_ns", "rails_eo", "tole",
                 "tole_ondulee", "charbon", "filon", "cristal_bleu", "cristal_rose", "cristal_vert", "fissure",
                 "brique_four", "strates"]
for _n in TEXTURES_MINE:
    TEXTURES_PERSO["m_" + _n] = ("levels/mine/m_%s.rgba16" % _n, 64, 64)
# Les salles du château : textures dessinées, rangées avec la galerie (utilisables par tous les niveaux).
for _n in ["c_pierre", "c_tour", "c_brique", "c_marbre", "c_tapis", "c_boiserie", "c_planches", "c_roche",
           "c_lave", "c_dalles", "c_haie", "c_sable", "c_vitrail", "c_carrelage", "c_faience", "c_fonte",
           "c_plaque", "c_cuivre", "c_soupe", "c_verre", "c_livres", "c_parquet", "c_pages", "c_couverture",
           "c_champi", "c_champi_pied"]:
    TEXTURES_PERSO[_n] = ("levels/galerie/%s.rgba16" % _n, 64, 64)
# Textures des acteurs (dans actors/<acteur>/) : nom -> (acteur, fichier sans .png, largeur, hauteur)
TEXTURES_ACTEURS = {
    "act_gaufrette": ("gaufrette_mobile", "gaufrette.rgba16", 64, 64),
    "act_genoise":   ("gaufrette_mobile", "genoise.rgba16", 64, 64),
    "act_planches":  ("plateau_tour", "c_planches.rgba16", 64, 64),
    "act_tour":      ("plateau_tour", "c_tour.rgba16", 64, 64),
    "act_cage_tole":   ("cage_mine", "m_tole.rgba16", 64, 64),
    "act_cage_poutre": ("cage_mine", "m_poutre.rgba16", 64, 64),
    "act_wag_tole":    ("wagonnet", "m_tole.rgba16", 64, 64),
    "act_wag_charbon": ("wagonnet", "m_charbon.rgba16", 64, 64),
    "act_roue_poutre": ("roue_poulie", "m_poutre.rgba16", 64, 64),
    "act_roue_tole":   ("roue_poulie", "m_tole.rgba16", 64, 64),
    "act_fissure":     ("mur_fissure", "m_fissure.rgba16", 64, 64),
    "act_fou_tole":    ("wagon_fou", "m_tole.rgba16", 64, 64),
    "act_fou_poutre":  ("wagon_fou", "m_poutre.rgba16", 64, 64),
    "act_fou_cristal": ("wagon_fou", "m_cristal_rose.rgba16", 64, 64),
    "act_fou_charbon": ("wagon_fou", "m_charbon.rgba16", 64, 64),
    "act_trappe_dalles": ("trou_hall", "c_dalles.rgba16", 64, 64),
    "act_coffre_bois": ("coffre", "c_planches.rgba16", 64, 64),
    "act_coffre_or":   ("coffre", "r_or.rgba16", 64, 64),
    "act_couvercle_bois": ("couvercle", "c_planches.rgba16", 64, 64),
    "act_couvercle_or":   ("couvercle", "r_or.rgba16", 64, 64),
    "act_poele_fonte":  ("poele", "c_fonte.rgba16", 64, 64),
    "act_poele_cuivre": ("poele", "c_cuivre.rgba16", 64, 64),
    "act_livre_couv":   ("livre_marche", "c_couverture.rgba16", 64, 64),
    "act_livre_pages":  ("livre_marche", "c_pages.rgba16", 64, 64),
    "act_livre_or":     ("livre_or", "r_or.rgba16", 64, 64),
    "act_livre_or_pages": ("livre_or", "c_pages.rgba16", 64, 64),
    "act_echelle_bois": ("echelle", "c_boiserie.rgba16", 64, 64),
    "act_echelle_cuivre": ("echelle", "c_cuivre.rgba16", 64, 64),
    "act_champi":     ("mini_champignon", "c_champi.rgba16", 64, 64),
    "act_champi_pied": ("mini_champignon", "c_champi_pied.rgba16", 64, 64),
    "act_biblio_livres": ("porte_biblio", "c_livres.rgba16", 64, 64),
    "act_biblio_bois":   ("porte_biblio", "c_boiserie.rgba16", 64, 64),
    "act_plaque_1":  ("plaque_1", "plaque_1.rgba16", 64, 32),
    "act_plaque_15": ("plaque_15", "plaque_15.rgba16", 64, 32),
    "act_plaque_30": ("plaque_30", "plaque_30.rgba16", 64, 32),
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
        # dessiné en « décalque » (LAYER_OPAQUE_DECAL) : posé exactement sur un autre sol (chemin
        # peint sur l'herbe) sans clignoter
        self.decal = False

    def ordonnes(self):
        a, b, c, d = self.coins
        # Même convention que SM64 : normale = (b - a) x (c - b). Le sens se lit sur tout le contour
        # (méthode de Newell) : un « rectangle » à deux coins confondus (un triangle, comme le flanc
        # d'une rampe) a (b - a) x (c - b) nul, et gardait alors son sens au hasard (face à l'envers,
        # invisible de dehors, mur qui ne bloque pas du bon côté).
        pts = (a, b, c, d)
        n = [0.0, 0.0, 0.0]
        for i in range(4):
            p, q = pts[i], pts[(i + 1) % 4]
            n[0] += (p[1] - q[1]) * (p[2] + q[2])
            n[1] += (p[2] - q[2]) * (p[0] + q[0])
            n[2] += (p[0] - q[0]) * (p[1] + q[1])
        if _dot(n, self.normale) < 0:
            a, b, c, d = d, c, b, a
        return a, b, c, d

    def uvs(self):
        pts = self.ordonnes()
        if self.uv is None:
            uv = [_uv(p, self.normale, verifier=False) for p in pts]
            if all(-32768 <= c <= 32767 for st in uv for c in st):
                return uv
            # Loin du centre : on décale d'un nombre entier de répétitions de la texture
            l, h = taille_tex(self.texture)
            ps, pt = l * 32, h * 32
            ds = (min(st[0] for st in uv) // ps) * ps
            dt = (min(st[1] for st in uv) // pt) * pt
            uv = [(st[0] - ds, st[1] - dt) for st in uv]
            if not all(-32768 <= c <= 32767 for st in uv for c in st):
                raise ValueError("Face trop grande pour les coordonnées de texture : %s" % (pts,))
            return uv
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


def non_solide(quads):
    for q in quads:
        q.solide = False
    return quads


def densifier(quads, f=3):
    """Texture f fois plus serrée (les salles à taille normale : carreaux, livres... à l'échelle de Mario)."""
    for q in quads:
        q.uv = [(int(st[0] * f), int(st[1] * f)) for st in (_uv(p, q.normale, verifier=False) for p in q.coins)]
    return quads


def vide_mortel(x0, x1, z0, z1, y=-4500):
    """Sol invisible qui tue Mario quand il tombe (sous les îles, au fond des crevasses).
    Attention : le jeu tue Mario dès qu'il est à moins de 2048 unités au-dessus de ce sol.
    À -4500, Mario tombe donc jusqu'à environ -2450 : il a le temps de se rattraper au bord."""
    return [Quad([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], (0, 1, 0), TEX["sol"],
                 "SURFACE_DEATH_PLANE", visible=False)]


def mode_tex(tex):
    """Les carreaux des tableaux ne se répètent pas (G_TX_CLAMP) : sinon le filtrage mélange le
    bord d'un carreau avec le bord opposé, et les coutures dessinent une croix sur l'image."""
    return "G_TX_CLAMP | G_TX_NOMIRROR" if "tableau_" in tex else "G_TX_WRAP | G_TX_NOMIRROR"   # (aussi act_tableau_*)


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
    q += bloc(-a - 44, a + 44, h, h + 40, 0, p, T, dessous=True)        # linteau
    q += bloc(-a - 62, a + 62, h + 40, h + 62, 0, p + 14, C, dessous=True)   # corniche
    q += bloc(-22, 22, h - 6, h + 48, 0, p + 8, C, dessous=True)        # clé de voûte
    q += bloc(-a - 52, -a + 2, 0, 36, 0, p + 10, C)       # socles
    q += bloc(a - 2, a + 52, 0, 36, 0, p + 10, C)
    # On ne garde pas les faces collées au mur (w = 0) ni celles posées au sol (v = 0).
    q = [qq for qq in q if not (qq.normale == (0, 0, -1) or (qq.normale == (0, -1, 0) and qq.coins[0][1] == 0))]
    # les dessous (linteau, corniche, clé) : du décor, sans collision (en plafond, ils gênaient
    # l'approche de la porte du hall)
    for qq in q:
        if qq.normale == (0, -1, 0):
            qq.solide = False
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
    if comportement == "bhvPoleGrabbing" and (param >> 16) > 255:
        # la hauteur d'un mât est rangée sur un octet (en dizaines) : au plus 2550. Au-delà, elle
        # repartait de 0 (mât de 0 de haut : impossible de s'y accrocher). On monte le pied du mât.
        y += ((param >> 16) - 255) * 10
        param = (param & 0xFFFF) | (255 << 16)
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
        # Dessous automatique : chaque sol reçoit une face tournée vers le bas (vue seulement), pour
        # que le niveau ne soit pas transparent quand on le voit d'en dessous (en tombant).
        # Seulement dehors (zones avec un ciel) : dans les salles, un plafond pourrait être au même niveau.
        self.dessous_auto = fond is not None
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


def _uv(p, n, verifier=True):
    k = 1024 // TAILLE_TUILE  # 32 px x 32 (format 10.5) = 1024 par répétition
    if n[1] != 0:
        s, t = p[0], p[2]
    elif n[0] != 0:
        s, t = p[2], -p[1]
    else:
        s, t = p[0], -p[1]
    s, t = s * k, t * k
    if verifier and not (-32768 <= s <= 32767 and -32768 <= t <= 32767):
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
            groupes.setdefault((q.texture, q.sombre, q.transparent, getattr(q, "decal", False),
                                getattr(q, "decoupe", False)), []).append(q)
    opaque, transp, decal = [], [], []
    _listes_affichage.decoupe = []
    for i, ((tex, sombre, transparent, est_decal, decoupe), liste) in enumerate(groupes.items()):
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
            "\tgsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, %s, TEXEL0, 0, SHADE, 0, %s),\n"
            "\tgsDPSetEnvColor(255, 255, 255, %d),\n"
            "\tgsSPTexture(65535, 65535, 0, 0, 1),\n"
            "\tgsDPLoadTextureBlock(%s, G_IM_FMT_RGBA, G_IM_SIZ_16b, %d, %d, 0, %s, %s, %d, %d, G_TX_NOLOD, G_TX_NOLOD),\n"
            "\tgsSPSetLights1(%s),\n"
            "\tgsSPEndDisplayList(),\n"
            "};\n" % (mat, *((("TEXEL0, 0, ENVIRONMENT, 0",) * 2) if decoupe else (("0, 0, 0, ENVIRONMENT",) * 2)),
                       (150 if transparent is True else int(transparent)) if transparent else 255, tex, l, h, mode_tex(tex), mode_tex(tex), _masque(l), _masque(h),
                       pz + ("_lights_sombre" if sombre else "_lights")))
        (_listes_affichage.decoupe if decoupe else
         transp if transparent else (decal if est_decal else opaque)).extend(
            ["\tgsSPDisplayList(%s)," % mat, "\tgsSPDisplayList(%s)," % tri])
    return modele, opaque, transp, decal


# Texture du dessous d'un sol, quand elle diffère du dessus (l'herbe a de la terre dessous).
TEX_DESSOUS = {TEX["herbe"]: TEX["terre"], TEX["neige"]: TEX["roche_givre"]}


def dessous_auto(quads):
    """Faces du dessous des sols (normale vers le haut) : même forme, tournées vers le bas,
    dessinées mais sans collision. Un sol qui a déjà sa face du dessous n'est pas doublé."""
    deja = {frozenset(q.coins) for q in quads if q.visible and q.normale[1] < 0}

    def boite(q):
        xs, ys, zs = zip(*q.coins)
        return min(xs), max(xs), min(zs), max(zs), min(ys), max(ys)
    # Dessous plats existants, rangés par hauteur : un nouveau dessous à la même hauteur qui les
    # recouvre clignoterait (le bout d'un poteau sous un disque, par exemple).
    plats = {}
    for q in quads:
        if q.visible and q.normale[1] < -0.2:
            b = boite(q)
            if b[4] == b[5]:
                plats.setdefault(b[4], []).append(b)
    res = []
    for q in quads:
        if not q.visible or q.transparent or q.normale[1] <= 0.2 or getattr(q, "decal", False):
            continue
        if frozenset(q.coins) in deja:
            continue
        b = boite(q)
        if b[4] == b[5] and any(c[0] < b[1] and b[0] < c[1] and c[2] < b[3] and b[2] < c[3] for c in plats.get(b[4], ())):
            continue
        n = tuple(-c for c in q.normale)
        res.append(Quad(list(q.coins), n, TEX_DESSOUS.get(q.texture, q.texture), uv=q.uv, solide=False,
                        sombre=q.sombre))
    return res


def ecrire_niveau(nom, niveau_lua, zones, entete="", scripts_locaux="", aires_supp=""):
    """Écrit levels/<nom>/ : model.inc.c, geo.inc.c, script.c, area_N/*."""
    dossier = os.path.join(DOSSIER_MOD, "levels", nom)
    os.makedirs(dossier, exist_ok=True)
    modele, geo, aires = [], [], []

    import verifier_niveau
    dessins = []
    for z in zones:
        verifier_niveau.poser_au_sol(z)     # arbres, ennemis, Toads : exactement sur le terrain
        ne, rates = verifier_niveau.epaissir_murs(z.quads, Quad)   # murs à une face -> murs pleins
        if ne:
            print("  Zone %d : %d mur(s) à une seule face épaissi(s)" % (z.index, ne))
        for q, libre in rates:
            print("  Zone %d : ATTENTION mur à une face impossible à épaissir (%s, %d de libre)" % (z.index, q.texture, libre))
        nf = verifier_niveau.fermer_dessous(z.quads, Quad)   # volumes ouverts par en dessous -> fermés
        if nf:
            print("  Zone %d : %d dessous de volume(s) fermé(s) (on voyait le ciel au travers)" % (z.index, nf))
        nd = verifier_niveau.decalques_auto(z.quads)   # faces dans le même plan -> décalques
        if nd:
            print("  Zone %d : %d face(s) superposée(s) passée(s) en décalque" % (z.index, nd))
        pz = "%s_z%d" % (nom, z.index)
        dessin = z.quads + (dessous_auto(z.quads) if z.dessous_auto else [])
        dessins.append(dessin)
        lignes_modele, opaque, transp, decal = _listes_affichage(pz, dessin, z.ambiante, z.diffuse)
        modele += lignes_modele
        modele.append("Gfx %s_dl[] = {\n%s\n};\n" % (pz, "\n".join(opaque + ["\tgsSPEndDisplayList(),"])))
        if transp:
            modele.append("Gfx %s_dl_eau[] = {\n%s\n};\n" % (pz, "\n".join(transp + ["\tgsSPEndDisplayList(),"])))
        if decal:
            modele.append("Gfx %s_dl_decal[] = {\n%s\n};\n" % (pz, "\n".join(decal + ["\tgsSPEndDisplayList(),"])))

        # Collisions, regroupées par type de surface
        index, verts, groupes = {}, [], {}
        for q in z.quads:
            if not q.solide:
                continue
            a_, b_, c_, d_ = q.ordonnes()
            for t in ((a_, b_, c_), (a_, c_, d_)):
                t = _ordre_moteur(t)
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
        eau = ("\n\t\t\t\t\tGEO_DISPLAY_LIST(LAYER_TRANSPARENT, %s_dl_eau)," % pz) if transp else ""
        if decal:
            eau = ("\n\t\t\t\t\tGEO_DISPLAY_LIST(LAYER_OPAQUE_DECAL, %s_dl_decal)," % pz) + eau
        geo.append(GEO_ZONE.format(p=pz, nom=nom, fond=fond, effets=z.effets, eau=eau, loin=getattr(z, "lointain", 20000)))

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
    if os.environ.get("VERIFIER", "1") != "0":
        import verifier_niveau
        verifier_niveau.verifier(nom, zones, dessins)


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
\t\t\tGEO_CAMERA_FRUSTUM_WITH_FUNC(45.0000, 100, {loin}, geo_camera_fov),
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
    """Le cachot sous le hall : on y tombe par la trappe de l'emblème (3 pilonnages, cachot.lua).
    Un coffre qui mord garde l'étoile (bit 5 des étoiles secrètes du château) ; un vieux Toad est
    enfermé dans la cellule voisine, derrière des barreaux ; une corde pend du puits de la trappe
    pour remonter dans le hall."""
    _nettoyer_ancien_format("salle_secrete")
    # (Mario arrive en tombant du puits de la trappe : 1100 de haut, juste sous la chute qui fait mal)
    z = Zone(1, spawn=(-130, 1100, 130, 180), noeud_test=0x0A, musique="SEQ_LEVEL_SPOOKY",
             ambiante=(0x50, 0x46, 0x3C), diffuse=(0xFF, 0xC8, 0x90))
    P, B, D, F, M, R = "c_pierre", "c_brique", "c_dalles", "r_foin", "m_tole", "r_chaume"
    X0, X1, Z0, Z1, H = -1000, 1000, -1200, 800, 800
    T = 260                                              # demi-côté du puits de la trappe
    CZ0, CZ1 = -700, 200                                 # la cellule voisine (à l'est), derrière les barreaux
    q = piece(X0, X1, 0, H, Z0, Z1, ouvertures=[("E", (CZ0 + CZ1) // 2, 0, CZ1 - CZ0, 620, 0)], plafond=False,
              tex_sol=D, tex_mur=B)
    q += surface_trouee("y", H, X0, X1, Z0, Z1, (0, -1, 0), P, [(-T, T, -T, T)])
    # le puits de la trappe, jusqu'au dessous du hall (le haut se perd dans le noir)
    q += rect("x", -T, -T, T, H, 2200, (1, 0, 0), P)
    q += rect("x", T, -T, T, H, 2200, (-1, 0, 0), P)
    q += rect("z", -T, -T, T, H, 2200, (0, 0, 1), P)
    q += rect("z", T, -T, T, H, 2200, (0, 0, -1), P)
    for qq in rect("y", 2200, -T, T, -T, T, (0, -1, 0), P):
        qq.sombre = True
        q.append(qq)
    # la litière de paille, dans les coins
    q += bloc(X0, -450, 0, 14, Z0, -650, F)
    q += bloc(450, X1, 0, 14, Z1 - 450, Z1, F)
    # un banc de pierre et une cruche, des chaînes au mur du fond
    q += bloc(-950, -500, 0, 160, 300, 520, P)
    q += non_solide(prisme(-620, 410, 45, 160, 260, M, n=8))
    for x in (-350, 350):
        for k in range(6):
            q += non_solide(bloc(x - 12, x + 12, 620 - k * 70, 670 - k * 70, Z0, Z0 + 14 + (k % 2) * 10, M))
        q += non_solide(bloc(x - 40, x + 40, 230, 250, Z0, Z0 + 40, M))          # le bracelet
    # des torches aux murs (support de fer + flamme du jeu)
    for (x, zz, ang) in ((X0, -300, 90), (X0, 500, 90), (0, Z0, 0)):
        if ang == 90:
            q += bloc(x, x + 70, 400, 430, zz - 20, zz + 20, M)
            z.objets.append(obj("E_MODEL_RED_FLAME", x + 55, 450, zz, "bhvFlame"))
        else:
            q += bloc(x - 20, x + 20, 400, 430, zz, zz + 70, M)
            z.objets.append(obj("E_MODEL_RED_FLAME", x, 450, zz + 55, "bhvFlame"))
    # la cellule voisine et ses barreaux (le mur est un mur invisible : on voit, on ne passe pas)
    q += piece(X1, X1 + 700, 0, 620, CZ0, CZ1, ouvertures=[("O", (CZ0 + CZ1) // 2, 0, CZ1 - CZ0, 620, 0)],
               tex_sol=F, tex_mur=B, tex_plafond=P)
    for qq in rect("x", X1, CZ0, CZ1, 0, 620, (-1, 0, 0), B):
        qq.visible = False
        q.append(qq)
    for zz in range(CZ0 + 40, CZ1 - 20, 85):
        q += non_solide(bloc(X1 - 10, X1 + 10, 0, 620, zz - 10, zz + 10, M))
    for y in (40, 560):
        q += non_solide(bloc(X1 - 14, X1 + 14, y, y + 26, CZ0, CZ1, M))
    q += bloc(X1 + 450, X1 + 680, 0, 120, CZ0 + 20, CZ0 + 300, F)             # sa paillasse
    z.objets.append(obj("E_MODEL_RED_FLAME", X1 + 640, 450, CZ1 - 60, "bhvFlame"))
    q += bloc(X1 + 650, X1 + 700, 400, 430, CZ1 - 80, CZ1 - 40, M)
    z.objets.append(obj("E_MODEL_TOAD", X1 + 300, 0, (CZ0 + CZ1) // 2, "bhvToadMessage", DIALOGUE_PRISONNIER << 24, 270))
    # la corde qui pend du puits : on y grimpe pour remonter (cachot.lua ramène dans le hall)
    CX, CZ = 150, -150
    q += non_solide(bloc(CX - 14, CX + 14, 120, 2200, CZ - 14, CZ + 14, R))
    z.objets.append(obj("MODEL_NONE", CX, 120, CZ, "bhvPoleGrabbing", (1900 // 10) << 16))
    z.quads += q
    for x in (-700, 700):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, 60, -300, "bhvYellowCoin"))
    z.objets.append(obj("E_MODEL_YELLOW_COIN", -720, 220, 410, "bhvYellowCoin"))     # sur le banc
    ecrire_niveau("salle_secrete", "LEVEL_SALLE_SECRETE", [z])


# Le dialogue du prisonnier du cachot (cachot.lua le remplit)
DIALOGUE_PRISONNIER = 23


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


# La Cuisine (galerie, zone 2) et la Bibliothèque (zone 3). salles_aile.lua reprend ces valeurs.
CU_X0, CU_X1, CU_Z0 = -2200, 2200, -3800
CUISINIERE_H = 500                                      # le dessus de la cuisinière
PLAQUES_CUISINE = [(-1600, -750), (-1600, -1600), (-1600, -2450)]
MARMITES = PLAQUES_CUISINE[1:]                          # (la première plaque reste nue, avec une flamme)
MARMITE_H = 820                                         # le dessus de la soupe
ETAGERE_H, ETAGERE_X1 = 1600, -1950                     # l'étagère à épices
BUFFET_H, BUFFET_Z1 = 2100, -3300
BOCAL, BOCAL_H = (450, -3550), 2480
COUVERCLE = (-200, -3550)
TABLE_H = 760
BI_X, BI_Z0 = 1800, -4000
MEZZ_H, MEZZ_Z1 = 1250, -3500                           # la mezzanine (dessus)
LIVRES_MARCHES = [(200 + 180 * k, -1100 - 440 * k) for k in range(6)]   # (dessus, z) des livres qui sortent
ECHELLE_X, ECHELLE_BAS, ECHELLE_HAUT, ECHELLE_Z = -1680, 1300, 2650, (-3750, -1150)
RAYON_H, RAYON_X1, RAYON_Z = 2680, -1400, (-1000, -150)  # le plus haut rayon
# La Cuisine et la Bibliothèque à taille normale (zones 6 et 7) : on y entre par les portes de la Grande
# Galerie ; un mini-champignon caché fait rapetisser Mario, qui se retrouve dans la version géante (zones
# 2 et 3, petits niveaux). salles_aile.lua reprend ces valeurs.
CHAMPI_CUISINE = (330, 420, -1730)          # sur le haut du buffet, derrière le bocal
CHAMPI_BIBLIO = (1250, 20, -950)             # dans la niche secrète, derrière le pan de bibliothèque
LIVRE_SECRET = (1040, 150, -1250)           # le livre doré qui dépasse du rayon (on le frappe)
PAN_BIBLIO = (1040, 0, -800)                # la charnière du pan de bibliothèque secret
SORTIES_MINI = {6: (300, 0, -1250, 180), 7: (760, 0, -1250, 270)}   # retour du niveau géant (étoile, chute)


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
    hub.porte("O", -1200, 0, -900, 0x0B, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)    # libre
    hub.porte("E", -1200, 0, 900, 0x0C, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)    # libre
    hub.porte("N", 0, 0, -3600, 0x0D, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)    # libre
    for zc in range(-200, -3201, -500):
        hub.objets.append(obj("E_MODEL_YELLOW_COIN", 0, 80, zc, "bhvYellowCoin"))

    # Tableaux vers les nouveaux niveaux (on saute dedans, voir TABLEAUX dans main.lua).
    # Au retour (étoile ou chute), Mario réapparaît devant le tableau : noeuds 0x30 à 0x33.
    for (cote, plan, centre, tex, x_retour, angle, n_etoile, n_mort) in (
            ("O", -900, -750, "tableau_iles", -650, 90, 0x30, 0x31),
            ("E", 900, -750, "tableau_glacier", 650, 270, 0x32, 0x33),
            ("O", -900, -2500, "tableau_bonbons", -650, 90, 0x34, 0x35),
            ("E", 900, -2500, "tableau_mine", 650, 270, 0x36, 0x37)):
        hub.quads += tableau(cote, plan, centre, 220, 360, 360, tex)
        for (noeud, comportement) in ((n_etoile, "bhvPaintingStarCollectWarp"), (n_mort, "bhvPaintingDeathWarp")):
            hub.warps.append("WARP_NODE(0x%02X, %s, 0x01, 0x%02X, WARP_NO_CHECKPOINT)," % (noeud, numero(L), noeud))
            hub.objets.append(obj("MODEL_NONE", x_retour, 0, centre, comportement, noeud << 16, angle))

    # --- Zone 2 : la Cuisine du château (docs/cuisine_bibliotheque.md) -----------
    # Mario minuscule dans une cuisine géante : cuisinière (plaques brûlantes), marmites dont la
    # vapeur porte vers le haut (salles_aile.lua), étagère à épices, poêles suspendues (plateformes
    # mobiles, GAUFRETTES de main.lua), buffet, et le bocal à cookies où est l'étoile.
    cuisine = Zone(2, spawn=(0, 0, 300, 180), ambiante=(0x78, 0x70, 0x66), warps_defaut=False)
    sortie_mini(L, cuisine, 6)
    cuisine.quads += piece(CU_X0, CU_X1, 0, 2700, CU_Z0, 600, ouvertures=[("S", 0, 0)],
                           tex_sol="c_carrelage", tex_mur="c_faience", tex_plafond="c_boiserie")
    # la cuisinière : fonte, porte du four (décor), barre de cuivre
    cuisine.quads += bloc(CU_X0, -1200, 0, CUISINIERE_H, -2900, -300, "c_fonte")
    cuisine.quads += non_solide(rect("x", -1198, -2000, -1200, 110, 400, (1, 0, 0), "c_verre"))
    for qq in cuisine.quads[-1:]:
        qq.sombre = True
    cuisine.quads += non_solide(bloc(-1200, -1175, 430, 455, -2050, -1150, "c_cuivre"))
    for (cx, cz) in PLAQUES_CUISINE:                       # les plaques rondes, brûlantes
        cuisine.quads += prisme(cx, cz, 240, CUISINIERE_H, CUISINIERE_H + 6, "c_plaque", cote="c_fonte",
                                surface="SURFACE_BURNING", image_dessus=True)
    for (cx, cz) in MARMITES:                              # les marmites de soupe (brûlante)
        cuisine.quads += prisme(cx, cz, 220, CUISINIERE_H + 6, MARMITE_H, "c_soupe", cote="c_cuivre",
                                surface="SURFACE_BURNING")
        for sx in (-1, 1):                                 # les anses
            cuisine.quads += non_solide(bloc(cx - 40, cx + 40, MARMITE_H - 90, MARMITE_H - 50,
                                             cz + sx * 220 - (60 if sx < 0 else 0), cz + sx * 220 + (60 if sx > 0 else 0),
                                             "c_cuivre"))
    # la pile de livres de cuisine, pour monter sur la cuisinière
    cuisine.quads += bloc(-1200, -750, 0, 200, -900, -450, "c_couverture", tex_cote="c_pages")
    cuisine.quads += bloc(-1200, -900, 200, 360, -850, -520, "c_couverture", tex_cote="c_pages")
    # l'étagère à épices (mur ouest) et ses consoles
    cuisine.quads += bloc(CU_X0, ETAGERE_X1, ETAGERE_H - 100, ETAGERE_H, -3300, -400, "c_planches",
                          tex_cote="c_boiserie", dessous=True)
    for zc in (-700, -2000, -3100):
        cuisine.quads += non_solide(bloc(CU_X0, CU_X0 + 60, ETAGERE_H - 400, ETAGERE_H - 100, zc - 30, zc + 30, "c_boiserie", dessous=True))
    for (zc, h) in ((-1000, 260), (-1500, 200), (-2300, 300), (-2900, 230)):     # pots d'épices
        cuisine.quads += bloc(CU_X0, CU_X0 + 120, ETAGERE_H, ETAGERE_H + h, zc - 90, zc + 90, "c_cuivre",
                              tex_cote="c_verre")
    # le porte-casseroles (décor au plafond)
    cuisine.quads += non_solide(bloc(-1900, -500, 2560, 2600, -3480, -3420, "c_cuivre"))
    # le buffet et ses vitrines (décor)
    cuisine.quads += bloc(-800, 800, 0, BUFFET_H, CU_Z0, BUFFET_Z1, "c_planches", tex_cote="c_boiserie")
    for xc in (-450, 450):
        cuisine.quads += non_solide(rect("z", BUFFET_Z1 + 2, xc - 250, xc + 250, 900, 1800, (0, 0, 1), "c_verre"))
        cuisine.quads += non_solide(bloc(xc - 270, xc + 270, 380, 420, BUFFET_Z1, BUFFET_Z1 + 10, "c_cuivre"))
    # le bocal à cookies : quatre parois de verre (on voit l'étoile au travers), un bord de cuivre
    bx, bz = BOCAL
    e, d = 40, 220
    for (x0, x1, z0, z1) in ((bx - d, bx + d, bz - d, bz - d + e), (bx - d, bx + d, bz + d - e, bz + d),
                             (bx - d, bx - d + e, bz - d + e, bz + d - e), (bx + d - e, bx + d, bz - d + e, bz + d - e)):
        paroi = bloc(x0, x1, BUFFET_H, BOCAL_H, z0, z1, "c_cuivre", tex_cote="c_verre")
        for qq in paroi:
            if qq.texture == "c_verre":
                qq.transparent = 150
        cuisine.quads += paroi
    cuisine.quads += prisme(bx, bz, 150, BUFFET_H, BUFFET_H + 50, "b_biscuit")          # les cookies
    cuisine.quads += prisme(bx + 60, bz - 40, 90, BUFFET_H + 50, BUFFET_H + 80, "b_biscuit")
    cuisine.quads += prisme(COUVERCLE[0], COUVERCLE[1], 240, BUFFET_H, BUFFET_H + 90, "c_verre", cote="c_cuivre")
    cuisine.quads += prisme(COUVERCLE[0], COUVERCLE[1], 50, BUFFET_H + 90, BUFFET_H + 150, "c_cuivre")
    # la table, sa chaise et un tabouret (côté est) : un détour, avec des pièces et un 1-up
    cuisine.quads += bloc(700, 1900, TABLE_H - 70, TABLE_H, -2300, -900, "c_planches", tex_cote="c_boiserie", dessous=True)
    for (lx, lz) in ((760, -2240), (1840, -2240), (760, -960), (1840, -960)):
        cuisine.quads += bloc(lx - 50, lx + 50, 0, TABLE_H - 70, lz - 50, lz + 50, "c_boiserie")
    cuisine.quads += bloc(1350, 1850, 390, 450, -750, -300, "c_planches", tex_cote="c_boiserie", dessous=True)
    for (lx, lz) in ((1390, -710), (1810, -710), (1390, -340), (1810, -340)):
        cuisine.quads += bloc(lx - 35, lx + 35, 0, 390, lz - 35, lz + 35, "c_boiserie")
    cuisine.quads += bloc(1350, 1850, 450, 1150, -300, -250, "c_boiserie")           # le dossier
    cuisine.quads += prisme(1050, -400, 170, 0, 220, "c_tapis", cote="c_boiserie")    # le tabouret
    cuisine.quads += prisme(1300, -1600, 300, TABLE_H, TABLE_H + 25, "c_faience")    # l'assiette
    cuisine.quads += bloc(1200, 1450, TABLE_H + 25, TABLE_H + 230, -1700, -1450, "b_creme", tex_cote="b_genoise")  # le gâteau
    cuisine.quads += porte_geante(600)
    for zc in (300, 0, -300):
        cuisine.objets.append(obj("E_MODEL_YELLOW_COIN", -700, 60, zc, "bhvYellowCoin"))
    for zc in (-1180, -2030, -2850):                       # entre les plaques, sur la fonte
        cuisine.objets.append(obj("E_MODEL_YELLOW_COIN", -2050, CUISINIERE_H + 60, zc, "bhvYellowCoin"))
    for zc in (-700, -1250, -1800, -2600, -3200):          # sur l'étagère
        cuisine.objets.append(obj("E_MODEL_YELLOW_COIN", -2010, ETAGERE_H + 60, zc, "bhvYellowCoin"))
    for (x, z) in ((900, -1100), (1100, -1100), (1700, -1100), (1700, -2100), (900, -2100)):
        cuisine.objets.append(obj("E_MODEL_YELLOW_COIN", x, TABLE_H + 60, z, "bhvYellowCoin"))
    for x in (-500, -200, 100):
        cuisine.objets.append(obj("E_MODEL_YELLOW_COIN", x, BUFFET_H + 60, -3550, "bhvYellowCoin"))
    cuisine.objets += [
        obj("E_MODEL_1UP", 1300, TABLE_H + 300, -1600, "bhv1Up"),
        obj("E_MODEL_GOOMBA", 600, 0, -1800, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", -300, 0, -2600, "bhvGoomba"),
        obj("E_MODEL_RED_FLAME", PLAQUES_CUISINE[0][0], CUISINIERE_H + 6, PLAQUES_CUISINE[0][1], "bhvFlame"),
        obj("E_MODEL_STAR", bx, BUFFET_H + 200, bz, "bhvStar", 1 << 24),
    ]

    # --- Zone 3 : la Bibliothèque (docs/cuisine_bibliotheque.md) --------------
    # Des rayonnages géants. Le livre d'or (mur est) fait sortir un escalier de livres pour 10 s
    # (salles_aile.lua) jusqu'à la mezzanine ; l'échelle roulante (mur ouest) emporte Mario jusqu'au
    # plus haut rayon, où est l'étoile.
    biblio = Zone(3, spawn=(0, 0, 300, 180), ambiante=(0x70, 0x64, 0x58), diffuse=(0xFF, 0xE8, 0xC8),
                  warps_defaut=False)
    sortie_mini(L, biblio, 7)
    biblio.quads += piece(-BI_X, BI_X, 0, 3300, BI_Z0, 600, ouvertures=[("S", 0, 0)],
                          tex_sol="c_parquet", tex_mur="c_livres", tex_plafond="c_boiserie")
    biblio.quads += bloc(-500, 500, 0, 15, -3300, 300, "c_tapis")
    for xc in (-800, 800):                                 # les tables de lecture
        biblio.quads += bloc(xc - 300, xc + 300, 360, 400, -2300, -1300, "c_planches", tex_cote="c_boiserie", dessous=True)
        for (lx, lz) in ((xc - 250, -2250), (xc + 250, -2250), (xc - 250, -1350), (xc + 250, -1350)):
            biblio.quads += bloc(lx - 30, lx + 30, 0, 360, lz - 30, lz + 30, "c_boiserie")
        biblio.quads += bloc(xc - 120, xc + 120, 400, 520, -1900, -1700, "c_couverture", tex_cote="c_pages")
    # la mezzanine (mur nord), sa balustrade (ouverte aux deux bouts) et ses colonnes
    biblio.quads += bloc(-BI_X, BI_X, MEZZ_H - 100, MEZZ_H, BI_Z0, MEZZ_Z1, "c_parquet", tex_cote="c_boiserie", dessous=True)
    biblio.quads += bloc(-1350, 1350, MEZZ_H, MEZZ_H + 140, MEZZ_Z1 - 30, MEZZ_Z1, "c_boiserie")
    for xc in (-900, 0, 900):
        biblio.quads += bloc(xc - 60, xc + 60, 0, MEZZ_H - 100, MEZZ_Z1 - 60, MEZZ_Z1, "c_boiserie")
    # le rail de l'échelle (décor) et le plus haut rayon, avec son pupitre
    biblio.quads += non_solide(bloc(-BI_X, -BI_X + 30, ECHELLE_HAUT + 10, ECHELLE_HAUT + 50, ECHELLE_Z[0] - 250,
                                    ECHELLE_Z[1] + 150, "c_cuivre"))
    biblio.quads += bloc(-BI_X, RAYON_X1, RAYON_H - 80, RAYON_H, RAYON_Z[0], RAYON_Z[1], "c_planches",
                         tex_cote="c_boiserie", dessous=True)
    biblio.quads += bloc(-BI_X + 40, -BI_X + 200, RAYON_H, RAYON_H + 120, -600, -400, "c_boiserie")
    biblio.quads += non_solide(bloc(-BI_X + 30, -BI_X + 210, RAYON_H + 120, RAYON_H + 140, -650, -350, "c_pages"))
    biblio.quads += porte_geante(600)
    for (x, z) in ((-800, -1500), (-800, -2100), (800, -1500), (800, -2100)):
        biblio.objets.append(obj("E_MODEL_YELLOW_COIN", x, 460, z, "bhvYellowCoin"))
    for zc in (200, -400, -1000):
        biblio.objets.append(obj("E_MODEL_YELLOW_COIN", 0, 80, zc, "bhvYellowCoin"))
    for (y, z) in LIVRES_MARCHES[1::2]:                    # sur les livres qui sortent
        biblio.objets.append(obj("E_MODEL_YELLOW_COIN", BI_X - 180, y + 60, z, "bhvYellowCoin"))
    for x in (-600, -200, 200, 600, 1000):                  # sur la mezzanine
        biblio.objets.append(obj("E_MODEL_YELLOW_COIN", x, MEZZ_H + 60, -3780, "bhvYellowCoin"))
    biblio.objets += [
        obj("E_MODEL_1UP", -1300, MEZZ_H + 60, -3800, "bhv1Up"),
        obj("E_MODEL_YELLOW_COIN", -1600, RAYON_H + 60, -850, "bhvYellowCoin"),
        obj("E_MODEL_BOOKEND", 300, MEZZ_H + 250, -3750, "bhvFlyingBookend"),
        obj("E_MODEL_BOOKEND", -300, 600, -2600, "bhvFlyingBookend"),
        obj("E_MODEL_STAR", -1620, RAYON_H + 130, -800, "bhvStar", 2 << 24),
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

    fixes = [(-700, 700, 200), (-800, 200, 400), (-800, -170, 600),                 # vers l'ascenseur 1
             (900, 400, 1700), (850, -100, 1900), (700, -600, 2100), (200, -700, 2300), (-300, -500, 2500),
             (900, 300, 2800)]
    for (cx, cz, h) in fixes:
        if h <= 200:      # la première, posée sur le sol : un bloc plein (on ne se glisse pas dessous)
            tour.quads += bloc(cx - 160, cx + 160, 0, h, cz - 160, cz + 160, TEX["planches_tour"], tex_cote=TEX["pierre"])
        else:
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

    cuisine_n = cuisine_normale()
    relier(L, hub, 0x0B, cuisine_n, 0x0A)
    biblio_n = bibliotheque_normale()
    relier(L, hub, 0x0C, biblio_n, 0x0A)
    for (z, n) in ((cuisine_n, 6), (biblio_n, 7)):
        x, y, zz, a = SORTIES_MINI[n]
        for (noeud, comportement) in ((0x20, "bhvPaintingStarCollectWarp"), (0x21, "bhvPaintingDeathWarp")):
            z.warps.append("WARP_NODE(0x%02X, %s, 0x%02X, 0x%02X, WARP_NO_CHECKPOINT)," % (noeud, numero(L), n, noeud))
            z.objets.append(obj("MODEL_NONE", x, y, zz, comportement, noeud << 16, a))

    ecrire_niveau("galerie", L, [hub, cuisine, biblio, laby, tour, cuisine_n, biblio_n])


def sortie_mini(L, zone, vers):
    """Le niveau géant (Mario minuscule) : arrivée en tombant du ciel (0x0A, après le mini-champignon),
    et sortie après une étoile (0xF0) ou une chute (0xF1) dans la salle à taille normale."""
    n = numero(L)
    zone.warps += ["WARP_NODE(0xF0, %s, 0x%02X, 0x20, WARP_NO_CHECKPOINT)," % (n, vers),
                   "WARP_NODE(0xF1, %s, 0x%02X, 0x21, WARP_NO_CHECKPOINT)," % (n, vers),
                   "WARP_NODE(0x0A, %s, 0x%02X, 0x0A, WARP_NO_CHECKPOINT)," % (n, zone.index)]
    zone.objets.append(obj("MODEL_NONE", 0, 900, -300, "bhvSpinAirborneWarp", 0x0A << 16, 180))


def porte_geante(z_mur):
    """Une porte de la Grande Galerie vue par un Mario minuscule (décor contre le mur sud) : battants de
    bois, encadrement de pierre, poignée de cuivre."""
    q = non_solide(bloc(-750, 750, 0, 2400, z_mur - 40, z_mur, "c_boiserie"))
    q += non_solide(bloc(-900, -750, 0, 2550, z_mur - 60, z_mur, TEX["encadrement"]))
    q += non_solide(bloc(750, 900, 0, 2550, z_mur - 60, z_mur, TEX["encadrement"]))
    q += non_solide(bloc(-750, 750, 2400, 2550, z_mur - 60, z_mur, TEX["encadrement"]))
    q += non_solide(bloc(-12, 12, 0, 2400, z_mur - 46, z_mur - 40, "c_planches"))     # la fente entre les battants
    q += non_solide(prisme(-200, z_mur - 90, 60, 1050, 1120, "c_cuivre", n=12, dessous=True))
    # (un prisme vertical sert de bouton : on le couche contre la porte)
    return [qq for qq in q if not (qq.normale == (0, 0, 1))]      # le dos, contre le mur, ne se voit pas


def cuisine_normale():
    """La Cuisine du château à taille normale (zone 6) : la même cuisine que la version géante, vue
    par un Mario de taille normale. Le mini-champignon est caché sur le haut du buffet : on y monte
    par la cuisinière, puis l'étagère à épices (en équerre dans le coin nord-ouest)."""
    z = Zone(6, spawn=(0, 0, 200, 180), ambiante=(0x78, 0x70, 0x66))
    z.quads += densifier(piece(-1100, 1100, 0, 800, -1800, 400, ouvertures=[("S", 0, 0)],
                               tex_sol="c_carrelage", tex_mur="c_faience", tex_plafond="c_boiserie"))
    # la cuisinière (mur ouest), sa porte de four, ses trois plaques et deux marmites
    z.quads += bloc(-1100, -850, 0, 130, -1350, -350, "c_fonte")
    four = non_solide(rect("x", -848, -1150, -550, 20, 105, (1, 0, 0), "c_verre"))
    for qq in four:
        qq.sombre = True
    z.quads += four
    z.quads += non_solide(bloc(-850, -838, 108, 116, -1120, -580, "c_cuivre"))        # la barre du four
    for zc in (-550, -850, -1150):
        z.quads += non_solide(prisme(-975, zc, 58, 130, 134, "c_plaque", cote="c_fonte", image_dessus=True))
    for zc in (-850, -1150):
        z.quads += prisme(-975, zc, 48, 130, 200, "c_soupe", cote="c_cuivre")
        for sz in (-1, 1):
            z.quads += non_solide(bloc(-985, -965, 180, 190, zc + sz * 48 - (14 if sz < 0 else 0),
                                       zc + sz * 48 + (14 if sz > 0 else 0), "c_cuivre"))
    # l'étagère à épices, en équerre : le long du mur ouest puis du mur nord, jusqu'au buffet
    z.quads += bloc(-1100, -940, 290, 310, -1800, -1400, "c_planches", tex_cote="c_boiserie", dessous=True)
    z.quads += bloc(-940, -420, 290, 310, -1800, -1640, "c_planches", tex_cote="c_boiserie", dessous=True)
    for (zc, h) in ((-1450, 50), (-1560, 40)):                           # deux pots d'épices
        z.quads += bloc(-1100, -1060, 310, 310 + h, zc - 22, zc + 22, "c_cuivre", tex_cote="c_verre")
    for xc in (-1000, -600):                                              # consoles (décor)
        z.quads += non_solide(bloc(xc - 10, xc + 10, 200, 290, -1800, -1770, "c_boiserie", dessous=True))
    # le porte-casseroles au-dessus de l'étagère, et deux petites poêles (décor)
    z.quads += non_solide(bloc(-1000, -480, 640, 650, -1790, -1780, "c_cuivre", dessous=True))
    for xc in (-860, -620):
        z.quads += non_solide(bloc(xc - 2, xc + 2, 560, 640, -1787, -1783, "c_cuivre"))
        z.quads += non_solide(prisme(xc, -1745, 40, 548, 560, "c_fonte", cote="c_cuivre", dessous=True))
    # le buffet et ses vitrines, avec le bocal à cookies sur le dessus
    z.quads += bloc(-400, 400, 0, 420, -1800, -1550, "c_planches", tex_cote="c_boiserie")
    for xc in (-200, 200):
        z.quads += non_solide(rect("z", -1548, xc - 150, xc + 150, 200, 390, (0, 0, 1), "c_verre"))
        z.quads += non_solide(bloc(xc - 160, xc + 160, 90, 100, -1550, -1545, "c_cuivre"))
    z.quads += prisme(150, -1675, 45, 420, 500, "c_cuivre", cote="c_verre")      # le bocal à cookies
    z.quads += non_solide(prisme(150, -1675, 12, 500, 515, "c_cuivre"))
    # la table (une nappe jusqu'au sol), deux chaises et un tabouret
    z.quads += bloc(350, 950, 0, 100, -1050, -350, "c_planches", tex_cote="c_tapis")
    z.quads += prisme(650, -700, 70, 100, 104, "c_faience")                          # l'assiette
    z.quads += bloc(610, 690, 104, 150, -740, -660, "b_creme", tex_cote="b_genoise")  # une part de gâteau
    for (xc, zc, dos) in ((650, -250, 1), (650, -1150, -1)):
        z.quads += bloc(xc - 90, xc + 90, 0, 60, zc - 80, zc + 80, "c_planches", tex_cote="c_boiserie")
        zd = zc + dos * 80
        z.quads += bloc(xc - 90, xc + 90, 60, 200, min(zd, zd - dos * 30), max(zd, zd - dos * 30), "c_boiserie")
    z.quads += prisme(180, -250, 55, 0, 70, "c_tapis", cote="c_boiserie")             # le tabouret
    # une fenêtre (mur est)
    FEN = TEX["fenetre"]
    z.quads.append(Quad([(1098, 250, -1000), (1098, 250, -600), (1098, 650, -600), (1098, 650, -1000)],
                        (-1, 0, 0), FEN, uv=[(0, 4096), (2048, 4096), (2048, 0), (0, 0)], solide=False))
    z.quads += bloc(1070, 1100, 230, 250, -1030, -570, TEX["encadrement"], dessous=True)
    z.porte("S", 0, 0, 400, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=False)
    # quelques pièces : elles montrent le chemin vers le haut du buffet
    for zc in (-1000, -700):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", -1040, 190, zc, "bhvYellowCoin"))
    for (x, zc) in ((-1020, -1500), (-800, -1720), (-560, -1720)):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, 370, zc, "bhvYellowCoin"))
    for x in (-400, 0, 400):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, 60, 0, "bhvYellowCoin"))
    return z


def bibliotheque_normale():
    """La Bibliothèque à taille normale (zone 7). Des rayonnages le long des murs, une cheminée, deux
    tables de lecture. Un livre doré dépasse d'un rayon (mur est) : un coup dessus fait pivoter un pan
    de bibliothèque, qui découvre une niche où attend le mini-champignon (salles_aile.lua)."""
    z = Zone(7, spawn=(0, 0, 200, 180), ambiante=(0x70, 0x64, 0x58), diffuse=(0xFF, 0xE8, 0xC8))
    px, py, pz = CHAMPI_BIBLIO
    z.quads += piece(-1100, 1100, 0, 900, -1800, 400, ouvertures=[("S", 0, 0), ("E", -950, 0, 300, 420, 320, True)],
                     tex_sol="c_parquet", tex_mur="c_boiserie", tex_plafond="c_boiserie")
    z.quads += bloc(px - 60, px + 60, 0, py, pz - 60, pz + 60, "c_couverture", tex_cote="c_pages")   # le socle

    def rayonnage(x0, x1, z0, z1, face):
        q = bloc(x0, x1, 0, 600, z0, z1, "c_planches", tex_cote="c_boiserie")
        for qq in q:
            if qq.normale == face:
                qq.texture = "c_livres"
        return densifier(q, 3)

    # rayonnages : mur nord (de part et d'autre de la cheminée), murs ouest et est (le pan secret à part)
    z.quads += rayonnage(-1100, -360, -1800, -1740, (0, 0, 1))
    z.quads += rayonnage(360, 1100, -1800, -1740, (0, 0, 1))
    z.quads += rayonnage(-1100, -1040, -1738, -200, (1, 0, 0))
    z.quads += rayonnage(1040, 1100, -1738, -1102, (-1, 0, 0))
    z.quads += rayonnage(1040, 1100, -798, -200, (-1, 0, 0))
    # la cheminée (mur nord) : manteau de pierre, foyer sombre, braises
    PI = TEX["encadrement"]
    z.quads += bloc(-360, -260, 0, 300, -1800, -1700, PI)
    z.quads += bloc(260, 360, 0, 300, -1800, -1700, PI)
    z.quads += bloc(-380, 380, 300, 340, -1800, -1680, PI, dessous=True)
    z.quads += bloc(-260, 260, 0, 20, -1800, -1700, PI)
    fond = non_solide(rect("z", -1798, -260, 260, 20, 300, (0, 0, 1), "c_fonte"))
    for qq in fond:
        qq.sombre = True
    z.quads += fond
    z.objets.append(obj("E_MODEL_RED_FLAME", 0, 20, -1760, "bhvFlame"))
    # deux tables de lecture (pleines) et leurs livres, un fauteuil près du feu, un globe
    for xc in (-450, 450):
        z.quads += bloc(xc - 220, xc + 220, 0, 100, -1000, -650, "c_planches", tex_cote="c_boiserie")
        z.quads += bloc(xc - 60, xc + 60, 100, 130, -880, -780, "c_couverture", tex_cote="c_pages")
    z.quads += bloc(-700, -520, 0, 60, -1450, -1270, "c_tapis", tex_cote="c_tapis")         # le fauteuil
    z.quads += bloc(-700, -520, 60, 200, -1450, -1420, "c_tapis")
    z.quads += prisme(-800, -300, 30, 0, 90, "c_boiserie")                                 # le globe
    z.quads += prisme(-800, -300, 70, 90, 210, "c_verre", cote="c_cuivre")
    z.quads += densifier(bloc(-450, 450, 0, 6, -1500, 100, "c_tapis"), 2)                   # le tapis
    # l'échelle de bibliothèque, appuyée au rayonnage ouest (décor)
    for zc in (-1350, -1150):
        z.quads += non_solide(bloc(-1040, -1020, 0, 620, zc - 10, zc + 10, "c_boiserie"))
    for y in range(80, 600, 90):
        z.quads += non_solide(bloc(-1036, -1024, y, y + 10, -1340, -1160, "c_cuivre"))
    z.porte("S", 0, 0, 400, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=False)
    for (x, zc) in ((-450, -830), (450, -830), (0, -300), (0, -1300)):
        z.objets.append(obj("E_MODEL_YELLOW_COIN", x, 160 if abs(x) > 100 else 60, zc, "bhvYellowCoin"))
    return z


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
    Étoiles (cours « Vanish Cap », bits 2 et 3, le jeu d'origine n'utilise que le 0 ; le bit 1, l'ancienne
    étoile du sommet, est libre : une pièce rouge a pris sa place, en haut de la tour du nord) :
      2. Les 8 pièces rouges
      3. L'escalier secret : l'interrupteur violet de l'île ouest fait apparaître six blocs en zigzag,
         qui montent vers l'île dorée, à enchaîner avant qu'ils ne disparaissent (un Fly Guy rôde)."""
    z = Zone(1, spawn=(0, 0, 450, 180), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_GRASS",
             fond="BACKGROUND_BELOW_CLOUDS", terrain="TERRAIN_GRASS",
             ambiante=(0x80, 0x80, 0x80), diffuse=(0xFF, 0xFF, 0xF0))
    sortie_vers_tableau(z, 0x30, 0x31)
    z.quads += vide_mortel(-7000, 7000, -7000, 7000)

    # Île de départ et pont vers l'île ouest
    z.quads += ile(-700, 700, -700, 700, 0)
    z.quads += bloc(-1500, -700, -40, 0, -120, 120, TEX["planches"], dessous=True)
    z.quads += ile(-2500, -1500, -600, 600, 0, 400)                     # île ouest (interrupteur)
    # Escalier secret vers l'île de l'étoile 3 (blocs cachés, voir objets) : l'île dorée, haute, au
    # nord-ouest, au bout d'un zigzag
    z.quads += ile(-2900, -2300, -3150, -2650, 900, 300, TEX["or"], TEX["pierre_ocre"])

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
        obj("MODEL_NONE", 0, 350, -350, "bhvHiddenRedCoinStar", 2 << 24),
        obj("E_MODEL_STAR", -2600, 1100, -2900, "bhvStar", 3 << 24),
        # Pièces rouges
        obj("E_MODEL_RED_COIN", -550, 60, -550, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", -1100, 60, 0, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", -2350, 60, -450, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 500, 310, -1400, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 2050, 460, -1650, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 950, 460, -2550, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", 2350, 260, 650, "bhvRedCoin"),
        obj("E_MODEL_RED_COIN", -400, 1560, -4350, "bhvRedCoin"),          # en haut de la tour du nord
        # Interrupteur violet et escalier caché (blocs temporaires)
        obj("E_MODEL_PURPLE_SWITCH", -2000, 0, 300, "bhvFloorSwitchHiddenObjects"),
        # (6 blocs en zigzag : un saut de biais à chaque fois, et deux plus longs, aux 4e et 5e blocs)
        obj("E_MODEL_BREAKABLE_BOX", -1800, -60, -850, "bhvHiddenObject"),
        obj("E_MODEL_BREAKABLE_BOX", -2150, 100, -1150, "bhvHiddenObject"),
        obj("E_MODEL_BREAKABLE_BOX", -1850, 260, -1450, "bhvHiddenObject"),
        obj("E_MODEL_BREAKABLE_BOX", -2250, 400, -1750, "bhvHiddenObject"),
        obj("E_MODEL_BREAKABLE_BOX", -2650, 540, -2000, "bhvHiddenObject"),
        obj("E_MODEL_BREAKABLE_BOX", -2350, 700, -2350, "bhvHiddenObject"),
        obj("E_MODEL_FLYGUY", -2350, 900, -1650, "bhvFlyGuy"),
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
    Étoiles (cours « Metal Cap », bits 2 et 3, le jeu d'origine n'utilise que le 0 ; le bit 1, l'ancienne
    étoile de l'aiguille, est libre) :
      2. Les 8 pièces rouges (dont une sur un îlot flottant et une au fond de la crevasse)
      3. Les 5 secrets du glacier (l'étoile apparaît au-dessus du lac), jamais là où il y a une pièce
         rouge : le bloc de glace du milieu du pont, le bloc de pierre du plateau est, la pointe de
         l'aiguille de glace, et deux petites missions (main.lua, glacier_secrets) : pousser les trois
         Bullies des glaces dans le vide depuis leur arène, et ramener le petit pingouin dans sa maison."""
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
    # L'arène des Bullies des glaces : une terrasse de glace accrochée au bord ouest, entourée de vide
    # sur trois côtés (on les y pousse ; eux aussi poussent Mario)
    z.quads += bloc(-3700, -2500, -300, 0, -1350, 50, G, tex_cote=C, dessous=True, surface="SURFACE_ICE")
    # La maison du petit pingouin : toute petite, en rondins, toit de neige, porte au nord. On y ramène
    # le pingouin (il naît loin d'elle, sur le plateau sud) et on l'y pose : c'est un secret.
    RD = TEX["rondins"]
    z.quads += bloc(-1700, -1300, 0, 240, 2410, 2450, RD)                    # mur du fond (sud)
    z.quads += bloc(-1700, -1660, 0, 240, 2100, 2410, RD)                    # ouest
    z.quads += bloc(-1340, -1300, 0, 240, 2100, 2410, RD)                    # est
    z.quads += bloc(-1700, -1580, 0, 240, 2100, 2140, RD)                    # façade, à gauche de la porte
    z.quads += bloc(-1420, -1300, 0, 240, 2100, 2140, RD)                    # façade, à droite
    z.quads += bloc(-1580, -1420, 220, 240, 2100, 2140, RD, dessous=True)    # linteau (porte de 220)
    z.quads += bloc(-1740, -1260, 240, 280, 2060, 2490, N, tex_cote=RD, dessous=True)   # toit
    z.quads += bloc(-1640, -1360, 280, 330, 2160, 2390, N, tex_cote=C)                  # faîte

    z.objets += [
        # Étoiles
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
        obj("MODEL_NONE", 1350, 60, -300, "bhvHiddenStarTrigger"),        # sur le bloc de glace du milieu du pont
        obj("MODEL_NONE", 2300, 360, -2300, "bhvHiddenStarTrigger"),      # sur le bloc de pierre
        obj("MODEL_NONE", cx, 1390, cz, "bhvHiddenStarTrigger"),          # la pointe de l'aiguille de glace
        # (ces deux-là attendent sous le niveau : main.lua les pose sur Mario quand la mission est faite)
        obj("MODEL_NONE", -3100, -3000, -650, "bhvHiddenStarTrigger"),    # les trois Bullies dans le vide
        obj("MODEL_NONE", -1500, -3000, 2275, "bhvHiddenStarTrigger"),    # le pingouin dans sa maison
        # Ennemis et habitants
        obj("E_MODEL_MR_BLIZZARD", -1500, 0, 1500, "bhvMrBlizzard", 0x00010000),
        obj("E_MODEL_MR_BLIZZARD", 2200, 0, 1200, "bhvMrBlizzard", 0x00010000),
        obj("E_MODEL_MR_BLIZZARD", 2300, 0, -1500, "bhvMrBlizzard", 0x00010000),
        obj("E_MODEL_MR_BLIZZARD", -700, 0, -2600, "bhvMrBlizzard", 0x00010000),
        obj("E_MODEL_CHILL_BULLY", -3300, 0, -1000, "bhvSmallChillBully"),    # dans leur arène, au bord du vide
        obj("E_MODEL_CHILL_BULLY", -2900, 0, -650, "bhvSmallChillBully"),
        obj("E_MODEL_CHILL_BULLY", -3300, 0, -300, "bhvSmallChillBully"),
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
    z.quads += bloc(-90, 90, 120, 300, -1500, -900, TEX["roche_jeu"], dessous=True)   # le fût dépasse de l'affût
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
    # le chemin : peint sur le pré, en décalque (une dalle de 6 de haut clignotait de loin)
    for (za, zb) in ((RZ1, 600), (Z0, RZ0)):
        for qq in rect("y", 0, -200, 200, za, zb, (0, 1, 0), T):
            qq.solide, qq.decal = False, True
            z.quads.append(qq)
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
    # (le pré, et la tranchée de la route qui entre dans la colline au nord, jusqu'au tunnel)
    TX, TZ = 400, -9000                             # demi-largeur de la tranchée, z de l'entrée du tunnel
    dans_pre = lambda cx, cz: (abs(cx) < X and cz > Z0) or (abs(cx) < TX and cz > TZ)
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
    # La tranchée : ses deux parois de terre, son sol d'herbe et la suite du chemin
    zl = [v for v in zs if TZ <= v <= Z0]
    for sens in (-1, 1):
        for za, zb in zip(zl, zl[1:]):
            z.quads += talus((sens * TX, za), (sens * TX, zb), 0, 0, (-sens, 0, 0))
    z.quads += dalles(-TX, TX, TZ, Z0, 0, H)
    for qq in rect("y", 0, -200, 200, TZ, Z0, (0, 1, 0), T):
        qq.solide, qq.decal = False, True
        z.quads.append(qq)
    # Au bout, le mur de soutènement en pierre et l'entrée du tunnel de la Grand-Route
    MUR, OX, OH = 1000, 220, 560                    # hauteur du mur, demi-largeur et hauteur du tunnel
    z.quads += surface_trouee("z", TZ, -TX, TX, 0, MUR, (0, 0, 1), BL, [(-OX, OX, 0, OH)])
    for (xa, xb) in ((-TX, 0), (0, TX)):            # au-dessus du mur, la colline (terre)
        pts = [(xa, MUR, TZ), (xb, MUR, TZ), (xb, int(round(hauteur(xb, TZ))), TZ), (xa, int(round(hauteur(xa, TZ))), TZ)]
        z.quads.append(Quad(pts, (0, 0, 1), T))
    z.quads += rect("y", MUR, -TX, TX, TZ - 100, TZ, (0, 1, 0), T)                          # dessus du mur, sous la colline
    z.quads += bloc(-TX - 20, TX + 20, MUR, MUR + 50, TZ, TZ + 60, CO, dessous=True)        # corniche
    for x in (-OX - 90, OX):                                                               # jambages
        z.quads += bloc(x, x + 90, 0, OH, TZ, TZ + 40, CO)
    z.quads += bloc(-OX - 90, OX + 90, OH, OH + 110, TZ, TZ + 40, CO, dessous=True)         # linteau
    z.quads += bloc(-60, 60, OH - 20, OH + 150, TZ + 40, TZ + 70, CO, dessous=True)         # clé de voûte
    tunnel = _niche("N", TZ, -OX, OX, 0, BL, TEX["dallage"], hauteur=OH, profondeur=700)
    for qq in tunnel:
        qq.sombre = True
    z.quads += tunnel
    # Murs invisibles au bord extérieur des collines et au-dessus du rempart
    for (pts, n) in ((((-X - W, 0, Z0 - W), (-X - W, 0, Z1), (-X - W, 7000, Z1), (-X - W, 7000, Z0 - W)), (1, 0, 0)),
                     (((X + W, 0, Z0 - W), (X + W, 0, Z1), (X + W, 7000, Z1), (X + W, 7000, Z0 - W)), (-1, 0, 0)),
                     (((-X - W, 0, Z0 - W), (X + W, 0, Z0 - W), (X + W, 7000, Z0 - W), (-X - W, 7000, Z0 - W)), (0, 0, 1)),
                     (((-X - W, 1350, Z1), (X + W, 1350, Z1), (X + W, 7000, Z1), (-X - W, 7000, Z1)), (0, 0, -1))):
        z.quads.append(Quad(list(pts), n, H, visible=False))

    # Le pont de bois et ses rambardes
    z.quads += bloc(-260, 260, -40, 30, RZ0 - 100, RZ1 + 100, TEX["planches"], dessous=True)
    for x in (-240, 220):                           # sur le tablier (-260..260), sans déborder
        z.quads += bloc(x - 20, x + 40, 30, 130, RZ0 - 100, RZ1 + 100, TEX["rondins"])   # 60 d'épaisseur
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
    # Le rempart a une vraie épaisseur (EP) : face arrière, chemin de ronde entre deux rangées de
    # créneaux, bouts fermés, et le sol de la cour derrière. Sans cela, vu d'en haut (des collines),
    # le mur n'était qu'une façade et ses créneaux semblaient flotter dans le vide.
    EP = 400
    XW = X + W
    for xa in range(-XW, XW, 1400):
        xb = min(XW, xa + 1400)
        z.quads += rect("z", Z1 + EP, xa, xb, 0, 1200, (0, 0, 1), BR)            # face arrière
        z.quads += rect("y", 1200, xa, xb, Z1, Z1 + EP, (0, 1, 0), CO)           # chemin de ronde
    for sens in (-1, 1):                                                         # bouts du mur
        z.quads += rect("x", sens * XW, Z1, Z1 + EP, 0, 1350, (sens, 0, 0), BR)
    for x in range(-XW, XW - 150 + 1, 300):                                      # créneaux, devant et derrière
        z.quads += bloc(x, x + 150, 1200, 1350, Z1 - 40, Z1 + 60, BR)
        z.quads += bloc(x, x + 150, 1200, 1350, Z1 + EP - 60, Z1 + EP + 40, BR)
    z.quads += bloc(-XW, XW, 1200, 1250, Z1 - 40, Z1, BR)                        # parapets bas entre les créneaux
    z.quads += bloc(-XW, XW, 1200, 1250, Z1 + EP, Z1 + EP + 40, BR)
    # créneaux et parapets débordent de 40 devant et derrière : on ferme leur dessous (sinon on voit
    # le ciel au travers, d'en bas, et ils ne tiennent sur rien)
    for xa in range(-XW, XW, 1400):
        xb = min(XW, xa + 1400)
        z.quads += rect("y", 1200, xa, xb, Z1 - 40, Z1, (0, -1, 0), BR)
        z.quads += rect("y", 1200, xa, xb, Z1 + EP, Z1 + EP + 40, (0, -1, 0), BR)
    z.quads += dalles(-XW, XW, Z1 + EP, Z1 + EP + 4000, 0, TEX["dallage"])      # la cour, derrière
    z.quads.append(Quad([(-XW, 1200, Z1 + EP - 60), (XW, 1200, Z1 + EP - 60), (XW, 7000, Z1 + EP - 60),
                         (-XW, 7000, Z1 + EP - 60)], (0, 0, -1), H, visible=False))   # on ne passe pas derrière
    for xc in (-700, 700, -X - 900, X + 900):
        z.quads += bloc(xc - 250, xc + 250, 0, 1700, Z1 - 250, Z1 + EP + 150, BR)
        z.quads += bloc(xc - 270, xc + 270, 1700, 1740, Z1 - 270, Z1 + EP + 170, BL, dessous=True)
        for k in range(4):
            xa = xc - 250 + k * 140
            z.quads += bloc(xa, xa + 80, 1740, 1860, Z1 - 250, Z1 - 170, BR)
            z.quads += bloc(xa, xa + 80, 1740, 1860, Z1 + EP + 70, Z1 + EP + 150, BR)
        for k in range(1, 4):
            za = Z1 - 250 + k * (EP + 400) // 4
            for xa in (xc - 250, xc + 170):
                z.quads += bloc(xa, xa + 80, 1740, 1860, za - 40, za + 40, BR)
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
    # Deux piliers marquent l'entrée de la tranchée ; le passage vers la Grand-Route (niveau 1 de
    # l'aventure) est le tunnel au bout. Tant qu'on n'a pas 30 étoiles, suite_aventure.lua pose une
    # barrière (acteur) devant le tunnel.
    for x in (-TX - 160, TX + 20):
        z.quads += bloc(x, x + 140, 0, 600, Z0 - 70, Z0 + 70, BL)
        z.quads += bloc(x - 20, x + 160, 600, 660, Z0 - 90, Z0 + 90, CO, dessous=True)
    # Retour de la Grand-Route : dans la tranchée, devant le tunnel, tourné vers le château
    z.objets.append(obj("MODEL_NONE", 0, 0, TZ + 400, "bhvInstantActiveWarp", 0x22 << 16, 0))
    z.warps.append("WARP_NODE(0x22, %s, 0x04, 0x22, WARP_NO_CHECKPOINT)," % numero("LEVEL_ANNEXES"))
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
        obj("E_MODEL_WOODEN_SIGNPOST", 330, 0, -7300, "bhvStaticObject"),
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
    z.quads += piece(-1600, 1600, 0, 1900, -3400, 800, sol=[LAC], tex_sol="m_gravier", tex_mur="m_roche",
                     tex_plafond="m_roche_sombre")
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
    # La colonne (un pilier rond, de la roche de la mine) et sa rampe en spirale de dalles rondes
    CX, CZ = 0, -2800
    RM, RS, CB, CR = "m_roche", "m_roche_sombre", "m_cristal_bleu", "m_cristal_rose"
    z.quads += prisme(CX, CZ, 300, 0, 1300, RS, cote=RM, n=16)
    marches = []
    for i in range(6):
        a = math.radians(200 - i * 70)
        mx, mz = CX + int(470 * math.cos(a)), CZ - int(470 * math.sin(a))
        h = 200 + i * 200
        marches.append((mx, mz, h))
        z.quads += prisme(mx, mz, 165, 0 if i == 0 else h - 60, h, RS, cote=RM, n=12, dessous=i > 0)
    # Des rochers contre les parois (elles ne sont plus de grands murs plats), des stalagmites au sol
    rochers = [(-1600, -1450, 2600, 2950, 0, 700), (-1600, -1350, 1200, 1700, 0, 450), (-1600, -1500, -100, 500, 0, 900),
               (1450, 1600, 2500, 3100, 0, 800), (1350, 1600, 1350, 1700, 0, 500), (1500, 1600, 300, 900, 0, 1100),
               (-900, -300, -3400, -3250, 0, 900), (500, 1200, -3400, -3200, 0, 600), (-300, 300, -3400, -3330, 0, 1400)]
    for (x0, x1, za_, zb_, y0, y1) in rochers:
        z.quads += bloc(x0, x1, y0, y1, -zb_, -za_, RS, tex_cote=RM)
    for (cx, cz, r, h) in ((-1250, -1400, 110, 260), (1200, -2300, 90, 200), (-700, 300, 80, 160), (1000, -500, 100, 220),
                           (-1300, -2300, 90, 330), (700, -3000, 80, 180)):
        z.quads += prisme(cx, cz, r, 0, h, RS, cote=RM, n=8)
        z.quads += prisme(cx, cz, r * 0.55, h, h + 120, RS, cote=RM, n=8)
    # Des stalactites au plafond (décor)
    for (cx, cz, r, l) in ((-900, -800, 120, 300), (700, -900, 100, 260), (-300, -1700, 140, 380), (900, -2200, 110, 300),
                           (-1100, -2700, 120, 350), (400, -300, 90, 220), (-500, 200, 100, 260), (1200, -3000, 100, 280),
                           (200, -1200, 80, 200)):
        for (rr, y0, y1) in ((r, 1900 - l * 0.45, 1900), (r * 0.6, 1900 - l * 0.8, 1900 - l * 0.45), (r * 0.25, 1900 - l, 1900 - l * 0.8)):
            z.quads += non_solide(prisme(cx, cz, rr, int(y0), int(y1), RS, cote=RM, n=8, dessous=True))
    # Des grappes de cristaux bleus et roses qui brillent dans le noir
    for (cx, cz, h, tex) in ((-1350, -300, 500, CB), (1300, -1200, 700, CR), (-1250, -2900, 900, CB), (1300, -3050, 600, CR),
                             (900, 500, 400, CB), (-400, -3250, 700, CR), (1250, 200, 450, CR)):
        z.quads += prisme(cx, cz, 70, 0, h, tex, n=6)
        z.quads += prisme(cx + 110, cz + 60, 45, 0, int(h * 0.6), tex, n=6)
        z.quads += prisme(cx - 90, cz + 80, 40, 0, int(h * 0.45), tex, n=6)
    # Des cristaux tout autour du lac, au bord de l'eau
    for (cx, cz) in ((-1180, -700), (1180, -1900), (-1180, -1700), (1180, -600)):
        z.quads += prisme(cx, cz, 50, 0, 260, CB, n=6)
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


# Le Salon des Voyageurs (annexes, zone 2) : on y arrive par le tableau « château » de la mairie
# du village. Sa porte du château (étage, salle ronde) reste fermée tant qu'on n'est pas venu du
# village ; le grand tableau du village, au fond, y ramène (main.lua, village_tableaux.lua).
SALON = {"x0": -1100, "x1": 1100, "z0": -2000, "z1": 600, "haut": 1000,
         "tableau": (0, 250, 560, 680)}          # centre, bas, largeur, hauteur (mur nord)
NOEUD_SALON = 0x0B                               # arrivée devant le tableau


def salon_voyageurs():
    """Un petit salon chaleureux : parquet et tapis, cheminée qui crépite, fauteuils, étagères,
    et le grand tableau de Bourg-Champignon (cadre doré) sur le mur du fond."""
    s = SALON
    z = Zone(2, spawn=(0, 0, 0, 180), warps_defaut=False, musique="SEQ_LEVEL_INSIDE_CASTLE",
             ambiante=(0x78, 0x6A, 0x5C), diffuse=(0xFF, 0xEC, 0xD0))
    BOIS, PL, TAP, BRI, COR, OR = TEX["plafond"], TEX["planches_tour"], TEX["tapis"], TEX["brique"], TEX["corniche"], "r_or"
    z.quads += piece(s["x0"], s["x1"], 0, s["haut"], s["z0"], s["z1"], ouvertures=[("S", 0, 0)],
                     tex_sol=PL, tex_mur=TEX["mur"], tex_plafond=BOIS)
    z.porte("S", 0, 0, s["z1"], 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)
    z.warps.append(RETOUR_CHATEAU)
    # Lambris bas tout autour (décor collé aux murs, non solide)
    for q in (bloc(s["x0"], s["x1"], 0, 160, s["z0"], s["z0"] + 12, BOIS),
              bloc(s["x0"], s["x0"] + 12, 0, 160, s["z0"], s["z1"], BOIS),
              bloc(s["x1"] - 12, s["x1"], 0, 160, s["z0"], s["z1"], BOIS)):
        for qq in q:
            qq.solide = False
        z.quads += q
    # Le grand tableau du village
    c, b, l, h = s["tableau"]
    z.quads += tableau("N", s["z0"], c, b, l, h, "tableau_village", cadre=OR)
    # Tapis royal au centre (plat, collé au sol)
    z.quads += bloc(-450, 450, 0, 6, -1500, 100, TAP)
    # Cheminée contre le mur est : deux jambages, un manteau, une hotte ; une grille basse devant le feu
    zc = -700
    z.quads += bloc(s["x1"] - 220, s["x1"], 0, 520, zc - 300, zc - 200, BRI)
    z.quads += bloc(s["x1"] - 220, s["x1"], 0, 520, zc + 200, zc + 300, BRI)
    z.quads += bloc(s["x1"] - 250, s["x1"], 520, 590, zc - 330, zc + 330, COR, dessous=True)
    z.quads += bloc(s["x1"] - 180, s["x1"], 590, s["haut"], zc - 260, zc + 260, BRI)
    z.quads += bloc(s["x1"] - 240, s["x1"] - 200, 0, 90, zc - 200, zc + 200, OR)
    z.objets.append(obj("E_MODEL_RED_FLAME", s["x1"] - 90, 0, zc, "bhvFlame"))
    # Deux fauteuils tournés vers la cheminée, et un guéridon entre eux
    for fz in (zc - 330, zc + 330):
        z.quads += bloc(420, 640, 0, 130, fz - 110, fz + 110, TAP)                  # assise
        z.quads += bloc(420, 470, 130, 330, fz - 110, fz + 110, TAP)                # dossier
        z.quads += bloc(470, 640, 130, 200, fz - 110, fz - 80, BOIS)                # accoudoirs
        z.quads += bloc(470, 640, 130, 200, fz + 80, fz + 110, BOIS)
    z.quads += bloc(560, 700, 0, 160, zc - 70, zc + 70, BOIS)
    # Étagères contre le mur ouest (on peut grimper de l'une à l'autre)
    for (za, zb, haut) in ((-1800, -1400, 500), (-1250, -850, 700), (-700, -300, 500)):
        z.quads += bloc(s["x0"], s["x0"] + 160, 0, haut, za, zb, PL)
        for y in range(150, haut, 150):                                           # tablettes
            z.quads += [qq for qq in bloc(s["x0"] + 160, s["x0"] + 180, y - 12, y, za, zb, BOIS, dessous=True)
                        if qq.normale != (-1, 0, 0)]
    # Deux colonnes de part et d'autre du tableau
    for x in (-500, 500):
        z.quads += bloc(x - 60, x + 60, 0, s["haut"], s["z0"], s["z0"] + 120, TEX["pierre"])
    # Arrivée depuis la mairie : devant le tableau, dos à lui
    z.warps.append("WARP_NODE(0x%02X, %s, 0x02, 0x%02X, WARP_NO_CHECKPOINT),"
                   % (NOEUD_SALON, numero("LEVEL_ANNEXES"), NOEUD_SALON))
    z.objets.append(obj("MODEL_NONE", 0, 0, s["z0"] + 500, "bhvInstantActiveWarp", NOEUD_SALON << 16, 0))
    return z


def annexes():
    """Les annexes du château, derrière les portes ajoutées hors de l'aile : l'Arsenal des Bob-ombs
    (zone 1), le Salon des Voyageurs (zone 2), une salle d'essai vide (zone 3), la route
    à l'extérieur du château (zone 4) et la grotte secrète de la rivière (zone 5). Chaque porte ramène devant sa porte du château."""
    zones = [arsenal(), salon_voyageurs()]
    z = Zone(3, spawn=(0, 0, 0, 180), warps_defaut=False)
    z.quads += piece(-900, 900, 0, 800, -1800, 600, ouvertures=[("S", 0, 0)], tex_mur=TEX["roche"])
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


def pan_epais(x0, x1, z0, z1, y_a, y_b, axe, texture, ep=16, faite=True, surface="SURFACE_DEFAULT"):
    """Un pan de toit avec une vraie épaisseur : le dessus (on marche dessus), le dessous (sans
    collision) `ep` plus bas, et les rives sur les bords (sans elles, vu par la tranche, le toit
    n'était qu'une feuille de 0). faite=True : pas de rive au bord le plus haut (l'autre pan s'y
    colle)."""
    q = plan_incline(x0, x1, z0, z1, y_a, y_b, axe, texture, surface)
    q += [setattr(d, "solide", False) or d for d in plan_incline(x0, x1, z0, z1, y_a - ep, y_b - ep, axe, texture, sous=True)]
    if axe == "x":
        for (zz, nz) in ((z0, -1), (z1, 1)):
            q.append(_quad_uv([(x0, y_a - ep, zz), (x1, y_b - ep, zz), (x1, y_b, zz), (x0, y_a, zz)], texture, vers=(0, 0, nz), solide=False))
        bords = ((x0, y_a, -1), (x1, y_b, 1))
        for (xx, y, nx) in bords:
            if faite and y == max(y_a, y_b):
                continue
            q.append(_quad_uv([(xx, y - ep, z0), (xx, y - ep, z1), (xx, y, z1), (xx, y, z0)], texture, vers=(nx, 0, 0), solide=False))
    else:
        for (xx, nx) in ((x0, -1), (x1, 1)):
            q.append(_quad_uv([(xx, y_a - ep, z0), (xx, y_b - ep, z1), (xx, y_b, z1), (xx, y_a, z0)], texture, vers=(nx, 0, 0), solide=False))
        for (zz, y, nz) in ((z0, y_a, -1), (z1, y_b, 1)):
            if faite and y == max(y_a, y_b):
                continue
            q.append(_quad_uv([(x0, y - ep, zz), (x1, y - ep, zz), (x1, y, zz), (x0, y, zz)], texture, vers=(0, 0, nz), solide=False))
    return q


def _ordre_moteur(t):
    """Fait tourner un triangle de collision (sans changer son sens) pour que le moteur le range
    bien : il trie les sols par la hauteur de leur PREMIER sommet (du plus haut au plus bas), les
    plafonds du plus bas au plus haut, et prend le premier sol qui convient sous Mario, pas le plus
    haut. Sans ça, un sol caché sous une rampe (même premier sommet) pouvait passer avant la rampe :
    Mario tombait à travers. On met donc en tête le sommet le plus haut (sol) ou le plus bas (plafond)."""
    (ax, ay, az), (bx, by, bz), (cx, cy, cz) = t
    ny = (bz - az) * (cx - ax) - (bx - ax) * (cz - az)
    if ny == 0:
        return t                                           # mur : l'ordre ne compte pas
    k = max(range(3), key=lambda i: t[i][1]) if ny > 0 else min(range(3), key=lambda i: t[i][1])
    return t[k:] + t[:k]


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
    # L'intérieur (pas accessible) : murs, plafond. Sans lui, la caméra qui suit Mario à travers la
    # porte voyait l'intérieur vide de la maison (l'envers des murs et du toit).
    dedans = rect("x", x0, z0, z1, 0, haut, (1, 0, 0), mur) + rect("x", x1, z0, z1, 0, haut, (-1, 0, 0), mur)
    dedans += rect("z", z0, x0, x1, 0, haut, (0, 0, 1), mur)
    dedans += surface_trouee("z", z1, x0, x1, 0, haut, (0, 0, -1), mur, [(xp - 81, xp + 81, 0, OUVERTURE_H)])
    dedans += rect("y", haut, x0, x1, z0, z1, (0, -1, 0), B("genoise"))
    for qq in dedans:
        qq.solide = False
        qq.sombre = True
    q += dedans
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
        # les tranches du pan (bas du toit et pignons) : le toit a une épaisseur, pas une feuille
        ze = za                                    # le bas du pan (l'avant-toit)
        q.append(_quad_uv([(x0 - debord, ya - 20, ze), (x1 + debord, ya - 20, ze), (x1 + debord, ya, ze), (x0 - debord, ya, ze)],
                          toit, vers=(0, 0, 1 if za > zb else -1), solide=False))
        for (x, nx) in ((x0 - debord, -1), (x1 + debord, 1)):
            q.append(_quad_uv([(x, ya - 20, za), (x, yb - 20, zb), (x, yb, zb), (x, ya, za)], toit, vers=(nx, 0, 0), solide=False))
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


def _quad_uv(pts, texture, normale=None, solide=True, sombre=False, surface="SURFACE_DEFAULT", vers=None):
    """Quad quelconque (même penché) avec des UV calculées dans son propre plan : la texture garde
    sa taille, quelle que soit l'orientation. `vers` : un vecteur qui indique le côté visible."""
    a, b, c, d = pts
    n = normale
    if n is None:
        n = _cross(_sub(c, a), _sub(d, b))
        l = math.sqrt(sum(v * v for v in n)) or 1.0
        n = tuple(v / l for v in n)
        if vers is not None and _dot(n, vers) < 0:
            n = tuple(-v for v in n)
    # axes du plan : u le long de a->b (ou a->d si a=b), v perpendiculaire
    ab = _sub(b, a) if b != a else _sub(d, a)
    lu = math.sqrt(sum(v * v for v in ab)) or 1.0
    u = tuple(v / lu for v in ab)
    w = _cross(n, u)
    k = 1024 // TAILLE_TUILE
    uv = []
    for p in pts:
        r = _sub(p, a)
        uv.append((int(_dot(r, u) * k), int(-_dot(r, w) * k)))
    return Quad(list(pts), n, texture, surface, uv=uv, solide=solide, sombre=sombre)


def _deux_faces(pts, texture, vers):
    """Une plaque fine visible des deux côtés (voile, drapeau) : pas de collision."""
    q1 = _quad_uv(pts, texture, solide=False, vers=vers)
    q2 = _quad_uv(pts, texture, solide=False, vers=tuple(-v for v in vers))
    return [q1, q2]


def bateau(xs, zc, fond, yd):
    """Le bateau en biscuit coulé au fond du lac de chocolat : coque effilée (proue à l'ouest),
    pont de gaufrette, bastingage, château arrière avec ses fenêtres, deux mâts de réglisse, une
    voile déchirée et un nid-de-pie. La poupe (à l'est, x = xs) est percée d'une brèche sombre."""
    coque, pont, bord = B("biscuit"), B("gaufrette"), B("chocolat")
    # Couples : (distance depuis la poupe, demi-largeur au pont). La quille est plus étroite.
    couples = [(0, 380), (400, 440), (1000, 460), (1600, 420), (2000, 300), (2300, 130), (2450, 0)]
    QUILLE = 0.45
    q = []
    pts_pont, pts_quille = [], []
    for i, (d, w) in enumerate(couples):
        x = xs - d
        xq = x + (230 if i == len(couples) - 1 else 0)    # l'étrave est inclinée
        pts_pont.append((x, w))
        pts_quille.append((xq, int(w * QUILLE) if i < len(couples) - 1 else 0))
    for i in range(len(couples) - 1):
        (x0, w0), (x1, w1) = pts_pont[i], pts_pont[i + 1]
        (k0, v0), (k1, v1) = pts_quille[i], pts_quille[i + 1]
        for s in (1, -1):
            pts = [(x0, yd, zc + s * w0), (x1, yd, zc + s * w1), (k1, fond, zc + s * v1), (k0, fond, zc + s * v0)]
            if pts[1] == pts[2]:
                pts = [pts[0], pts[1], pts[3], pts[3]]
            q.append(_quad_uv(pts, coque, vers=(0, 0, s)))
            # bastingage épais de 40 (face extérieure, face intérieure avec collision, dessus)
            wi0, wi1 = max(w0 - 40, 0), max(w1 - 40, 0)
            haut = [(x0, yd, zc + s * w0), (x1, yd, zc + s * w1), (x1, yd + 110, zc + s * w1), (x0, yd + 110, zc + s * w0)]
            q.append(_quad_uv(haut, bord, vers=(0, 0, s)))
            dedans = [(x0, yd, zc + s * wi0), (x1, yd, zc + s * wi1), (x1, yd + 110, zc + s * wi1), (x0, yd + 110, zc + s * wi0)]
            q.append(_quad_uv(dedans, bord, vers=(0, 0, -s)))
            q.append(_quad_uv([(x0, yd + 110, zc + s * w0), (x1, yd + 110, zc + s * w1), (x1, yd + 110, zc + s * wi1),
                               (x0, yd + 110, zc + s * wi0)], bord, vers=(0, 1, 0)))
        # pont
        q.append(_quad_uv([(x0, yd, zc - w0), (x1, yd, zc - w1), (x1, yd, zc + w1), (x0, yd, zc + w0)], pont,
                          vers=(0, 1, 0)))
    # La poupe : un tableau arrière en trapèze, percé d'une brèche en bas
    w0, v0 = couples[0][1], int(couples[0][1] * QUILLE)
    TR = 110                                   # demi-largeur de la brèche
    YH = fond + 260                            # haut de la brèche
    wh = int(v0 + (w0 - v0) * (YH - fond) / (yd - fond))
    E = (1, 0, 0)
    q.append(_quad_uv([(xs, YH, zc - wh), (xs, YH, zc + wh), (xs, yd, zc + w0), (xs, yd, zc - w0)], coque, vers=E))
    for s in (1, -1):
        q.append(_quad_uv([(xs, fond, zc + s * v0), (xs, fond, zc + s * TR), (xs, YH, zc + s * TR), (xs, YH, zc + s * wh)],
                          coque, vers=E))
    trou = _niche("O", xs, zc - TR, zc + TR, fond, B("chocolat"), B("chocolat"), YH - fond, 320)
    # pas de sol propre à la brèche : il serait collé au fond du lac (deux textures au même endroit)
    trou = [qq for qq in trou if not all(abs(p[1] - fond) < 1 for p in qq.coins)]
    for qq in trou:
        qq.sombre = True
    q += trou
    # bastingage de la poupe
    for (x, sens) in ((xs, 1), (xs - 32, -1)):
        q.append(_quad_uv([(x, yd, zc - w0), (x, yd, zc + w0), (x, yd + 110, zc + w0), (x, yd + 110, zc - w0)], bord,
                          vers=(sens, 0, 0)))
    q.append(_quad_uv([(xs - 32, yd + 110, zc - w0), (xs, yd + 110, zc - w0), (xs, yd + 110, zc + w0), (xs - 32, yd + 110, zc + w0)],
                      bord, vers=(0, 1, 0)))
    # Château arrière, avec deux fenêtres sombres de chaque côté et à la poupe
    q += bloc(xs - 520, xs - 20, yd, yd + 280, zc - 330, zc + 330, pont, tex_cote=coque)
    for (za, zb) in ((zc - 250, zc - 110), (zc + 110, zc + 250)):
        q.append(Quad([(xs - 18, yd + 120, za), (xs - 18, yd + 120, zb), (xs - 18, yd + 230, zb), (xs - 18, yd + 230, za)],
                      (1, 0, 0), bord, solide=False, sombre=True))
    for s in (1, -1):
        for (xa, xb) in ((xs - 460, xs - 330), (xs - 220, xs - 90)):
            zf = zc + s * 332
            q.append(Quad([(xa, yd + 120, zf), (xb, yd + 120, zf), (xb, yd + 230, zf), (xa, yd + 230, zf)],
                          (0, 0, s), bord, solide=False, sombre=True))
    # Hublots le long de la coque
    # (collés sur la coque, qui se resserre vers la quille : la largeur dépend de x et de y)
    def demi_largeur(x, y):
        d = xs - x
        for (d0, w0_), (d1, w1_) in zip(couples, couples[1:]):
            if d0 <= d <= d1:
                w = w0_ + (w1_ - w0_) * (d - d0) / (d1 - d0)
                break
        f = (y - fond) / (yd - fond)
        return w * (QUILLE + (1 - QUILLE) * f) + 4
    for s in (1, -1):
        for d in (700, 1100, 1500):
            x = xs - d
            pts = [(xx, yy, int(zc + s * demi_largeur(xx, yy))) for (xx, yy) in
                   ((x - 50, yd - 220), (x + 50, yd - 220), (x + 50, yd - 120), (x - 50, yd - 120))]
            q.append(_quad_uv(pts, bord, vers=(0, 0, s), solide=False, sombre=True))
    # Mâts, vergues, voile déchirée, nid-de-pie, drapeau
    R = B("reglisse")
    xm, xf = xs - 1100, xs - 1800
    q += bloc(xm - 40, xm + 40, yd, 580, zc - 40, zc + 40, R)          # le drapeau est cloué au sommet
    q += bloc(xf - 35, xf + 35, yd, 120, zc - 35, zc + 35, R)
    q += bloc(xm - 25, xm + 25, 230, 270, zc - 460, zc + 460, R)
    q += bloc(xf - 25, xf + 25, -100, -60, zc - 380, zc + 380, R)
    voile = [(xm + 45, -560, zc - 420), (xm + 45, -560, zc + 250), (xm + 45, 225, zc + 440), (xm + 45, 225, zc - 440)]
    q += _deux_faces(voile, B("glacage_rose"), (1, 0, 0))
    q += prisme(xm, zc, 150, 380, 440, B("gaufrette"), B("chocolat"), n=8, dessous=True)
    q += _deux_faces([(xm, 450, zc), (xm, 450, zc + 220), (xm, 560, zc + 220), (xm, 560, zc)], B("glacage_rose"), (1, 0, 0))
    # Beaupré (le mât de l'avant, incliné)
    xb = xs - couples[-1][0]
    q += bloc(xb - 500, xb + 280, yd, yd + 80, zc - 30, zc + 30, R)     # posé sur le pont de l'avant
    return q


# La cale de l'épave (zone 3 des Collines) : main.lua y fait remonter un fort courant de
# chocolat (on ne peut pas nager jusqu'au fond) et pose la casquette de métal dans la cabine.
CALE_EAU = 200
CALE_COURANT = (-1400, 1400)          # x de la cale où le courant remonte (sous y = 120)
CALE_CASQUETTE = (-1875, 1060, 0)     # dans un bloc jaune au-dessus de la table de la cabine du capitaine
CALE_PLAFOND = 1800


def cale_epave():
    """La cale de l'épave du lac (zone 3) : on arrive sous l'eau, au fond de la soute arrière, par
    la brèche de la poupe. On remonte à la surface, on traverse la cale au-dessus de l'eau
    (passerelle, caisses flottantes, le grand mât à escalader, la vergue) jusqu'à la cabine du
    capitaine, où se trouve une casquette de métal. Un courant de chocolat empêche de nager
    jusqu'au fond de la cale : seul Mario de métal peut y descendre, et l'étoile est au fond,
    dans un enclos de caisses. Un trou au fond de la soute arrière ramène dans le lac."""
    c = Zone(3, spawn=(1750, -1300, 300, 270), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_WATER",
             terrain="TERRAIN_SPOOKY", ambiante=(0x5C, 0x48, 0x40), diffuse=(0xE8, 0xC8, 0xA8))
    c.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x34, WARP_NO_CHECKPOINT)," % numero("LEVEL_GALERIE"),
                "WARP_NODE(0xF1, %s, 0x01, 0x35, WARP_NO_CHECKPOINT)," % numero("LEVEL_GALERIE"),
                "WARP_NODE(0x21, %s, 0x01, 0x21, WARP_NO_CHECKPOINT)," % numero("LEVEL_BONBONS")]
    W = CALE_EAU
    BOIS, SOL, PLAF, NOIR = B("genoise"), B("chocolat"), B("gaufrette"), B("reglisse")
    # La coque vue de l'intérieur, avec le trou de sortie au bas de la poupe (est)
    H = CALE_PLAFOND
    c.quads += piece(-2200, 2200, -1500, H, -900, 900, ouvertures=[("E", 400, -1500, 240, 260, 320, True)],
                     tex_sol=SOL, tex_mur=BOIS, tex_plafond=PLAF)
    c.objets.append(obj("MODEL_NONE", 2400, -1480, 400, "bhvWarp", (15 << 24) | (0x21 << 16)))
    # Membrures (les côtes de la coque) le long des murs
    for x in range(-1800, 2200, 600):
        for (za, zb) in ((-900, -860), (860, 900)):
            c.quads += bloc(x - 35, x + 35, -1500, H, za, zb, SOL)
    # L'eau
    for ny in (1, -1):
        for (xa, xb) in ((-2200, 0), (0, 2200)):
            c.quads.append(Quad([(xa, W, -900), (xb, W, -900), (xb, W, 900), (xa, W, 900)], (0, ny, 0),
                                B("chocolat_chaud"), solide=False, transparent=200))
    c.eaux.append((-2200, -900, 2600, 900, W))
    # Soute arrière : cloison, quai au nord pour sortir de l'eau
    c.quads += bloc(1400, 1450, -1500, 260, -900, 900, PLAF, tex_cote=SOL)
    c.quads += bloc(1450, 2200, -1500, 260, -900, -450, PLAF, tex_cote=SOL)
    # L'avant : la cabine du capitaine, en hauteur, ouverte sur la cale par une porte
    c.quads += bloc(-2200, -1400, -1500, 700, -900, 900, PLAF, tex_cote=SOL)
    c.quads += bloc(-1460, -1400, 700, H, -900, -300, BOIS)                         # cloison de 60
    c.quads += bloc(-1460, -1400, 700, H, 300, 900, BOIS)
    c.quads += bloc(-1460, -1400, 1300, H, -300, 300, BOIS)                          # porte haute (on arrive de la vergue)
    c.quads += bloc(-2050, -1700, 700, 830, -180, 180, SOL, tex_cote=BOIS)              # la table
    for (bx, bz) in ((-2050, 650), (-2050, -650), (-1700, -700)):                     # tonneaux
        c.quads += prisme(bx, bz, 110, 700, 900, PLAF, SOL, n=8)
    # La traversée de la cale, au-dessus de l'eau
    c.quads += bloc(300, 1400, W - 10, 250, -900, -660, PLAF, tex_cote=SOL, dessous=True)   # passerelle
    c.quads += bloc(-50, 190, W - 80, 320, -560, -320, PLAF, tex_cote=BOIS, dessous=True)    # caisse 1 (à moitié dans l'eau)
    c.quads += bloc(-480, -240, W - 60, 380, -180, 60, PLAF, tex_cote=BOIS, dessous=True)    # caisse 2
    # Le grand mât : on l'escalade jusqu'en haut (poirier au sommet, on se tourne), puis on saute
    # sur la vergue qui mène à la porte haute de la cabine. La vergue reste à distance du mât pour
    # ne pas gêner la montée.
    c.quads += bloc(-690, -610, -1500, W, -40, 40, NOIR)[1:]          # (sans dessus : le haut du mât continue)
    for qq in bloc(-690, -610, W, H, -40, 40, NOIR):
        qq.solide = False
        c.quads.append(qq)
    c.objets.append(obj("MODEL_NONE", -650, W, 0, "bhvPoleGrabbing", (1000 // 10) << 16))   # sommet : Mario à 1100
    c.quads += bloc(-1380, -830, 920, 960, -70, 70, NOIR, dessous=True)                    # la vergue
    for qq in bloc(-830, -690, 925, 955, -50, 50, NOIR):                                    # attachée au mât (décor)
        qq.solide = False
        c.quads.append(qq)
    # La casquette de métal, dans un bloc jaune au-dessus de la table
    c.objets.append(obj("E_MODEL_EXCLAMATION_BOX", *CALE_CASQUETTE, "bhvExclamationBox", (1 << 24) | (1 << 16)))
    # Le fond de la cale : caisses et tonneaux, et l'enclos de l'étoile
    for (xa, xb, za, zb, h) in ((-900, -500, -700, -300, -1250), (-200, 200, 300, 800, -1200), (200, 500, -800, -400, -1300),
                                (-1300, -1000, 400, 800, -1150)):
        c.quads += bloc(xa, xb, -1500, h, za, zb, PLAF, tex_cote=BOIS)
    for (xa, xb, za, zb) in ((600, 1200, 150, 210), (1150, 1210, 150, 750), (600, 1200, 690, 750), (600, 660, 450, 750)):
        c.quads += bloc(xa, xb, -1500, -1150, za, zb, SOL, tex_cote=BOIS)
    c.objets += [
        obj("E_MODEL_STAR", 900, -1350, 450, "bhvStar", 2 << 24),                  # 3. l'épave
        obj("E_MODEL_SWOOP", -1000, 1000, 300, "bhvSwoop"),
        obj("E_MODEL_SWOOP", 300, 900, 400, "bhvSwoop"),
        obj("E_MODEL_1UP", -2050, 760, 400, "bhv1Up"),
    ]
    pieces = [(1800, y, 300) for y in range(-1100, 150, 250)]                    # pour reprendre son souffle
    pieces += [(x, 310, -780) for x in (500, 800, 1100)] + [(70, 380, -440), (-360, 440, -60)]
    pieces += [(-1000, 1020, 0), (-1200, 1020, 0)]
    pieces += [(-800, -1440, 0), (-400, -1440, -100), (0, -1440, -100), (400, -1440, -100), (800, -1440, -200)]  # au fond
    for (x, y, zz) in pieces:
        c.objets.append(obj("E_MODEL_YELLOW_COIN", x, y, zz, "bhvYellowCoin"))
    return c


# Le toboggan de la maison (zone 2 des Collines) : un tracé courbe (spline) qui descend de
# 6 000 en spirale autour de la zone. Points de passage : (x, z, y, largeur du fond,
# hauteur des bords relevés, hauteur des murs, particularités du tronçon qui part de ce point).
TOBOGGAN_HAUT = 6000
TOBOGGAN_POINTS = [
    (0, 400, 6000, 700, 120, 400, ""),           # départ, droit, avec des murs
    (0, -2200, 5500, 700, 140, 400, ""),
    (1600, -4400, 5100, 700, 230, 420, ""),      # grand virage relevé
    (4000, -5300, 4700, 650, 200, 380, ""),
    (4900, -5300, 4500, 340, 0, 0, ""),          # passage étroit, sans bord ni mur
    (5900, -5150, 4300, 340, 0, 0, ""),
    (6600, -4600, 4100, 600, 240, 420, ""),      # virage relevé
    (6800, -3500, 3850, 600, 240, 420, ""),
    (6400, -2300, 3600, 600, 160, 300, ""),
    (6200, -1300, 3350, 600, 160, 300, "trou"),  # premier saut, en ligne droite
    (6050, -100, 3000, 600, 160, 300, ""),
    (6450, 1300, 2750, 460, 130, 260, "pieces"), # chicane
    (5800, 2700, 2500, 460, 130, 260, "pieces"),
    (6000, 3800, 2250, 500, 160, 300, ""),
    (5300, 5000, 1950, 650, 240, 420, ""),       # virage relevé
    (3500, 5500, 1650, 650, 160, 300, ""),
    (1500, 5250, 1300, 480, 0, 0, "obstacles"),  # étroit et droit, sans murs, sucres d'orge à éviter
    (-700, 5250, 950, 480, 0, 0, "trou"),        # second saut, sans murs
    (-2700, 5000, 620, 600, 160, 300, ""),
    (-4700, 4000, 200, 650, 240, 420, ""),       # virage
    (-5500, 1700, -100, 700, 140, 400, ""),
    (-5450, -300, -350, 800, 130, 0, "rebonds"), # bonbons rebondissants, en ligne droite, petits bords sans murs :
    (-5350, -2100, -650, 800, 130, 0, "rebonds"),  # ils poussent vers le vide
    (-4200, -3100, -900, 650, 230, 420, ""),     # dernier virage, relevé
    (-2600, -3000, -1150, 650, 200, 400, ""),
    (-1200, -3300, -1350, 650, 160, 400, ""),
    (-700, -4300, -1500, 700, 140, 400, ""),
    (-700, -5400, -1600, 700, 140, 400, ""),     # arrivée (salle de l'étoile)
]
TOBOGGAN_TOIT = 700          # hauteur minimale du toit au-dessus du fond (le toboggan est un tunnel)
TOBOGGAN_SAUT = 260          # le bord de réception est plus bas que le tremplin
TROU = (0.38, 0.66)          # où est le trou dans un tronçon « trou »


def _catmull(p0, p1, p2, p3, t):
    return tuple(0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t ** 3)
                 for a, b, c, d in zip(p0, p1, p2, p3))


def chemin_toboggan(pas=200):
    """Échantillons du tracé : liste de dicts (x, y, z, l, hb, hm, tronçon, t, dans_trou)."""
    P = TOBOGGAN_POINTS
    pts = [(p[0], p[2], p[1]) for p in P]          # (x, y, z)
    ech = []
    decalage = 0
    for k in range(len(P) - 1):
        p0, p1, p2, p3 = pts[max(k - 1, 0)], pts[k], pts[k + 1], pts[min(k + 2, len(P) - 1)]
        longueur = math.dist(p1, p2)
        n = max(3, int(longueur / pas))
        for i in range(n):
            t = i / n
            x, y, zz = _catmull(p0, p1, p2, p3, t)
            s = t * t * (3 - 2 * t)
            l = P[k][3] + (P[k + 1][3] - P[k][3]) * s
            hb = P[k][4] + (P[k + 1][4] - P[k][4]) * s
            hm = P[k][5] + (P[k + 1][5] - P[k][5]) * s
            trou = "trou" in P[k][6] and TROU[0] <= t < TROU[1]
            if "trou" in P[k][6] and t >= TROU[1] and (i == 0 or (i - 1) / n < TROU[1]):
                decalage += TOBOGGAN_SAUT
            ech.append(dict(x=x, y=y - decalage, z=zz, l=l, hb=hb, hm=hm, k=k, t=t, trou=trou))
    x, y, zz = pts[-1]
    ech.append(dict(x=x, y=y - decalage, z=zz, l=P[-1][3], hb=P[-1][4], hm=P[-1][5], k=len(P) - 1, t=0, trou=False))
    # Direction latérale (vers la gauche) de chaque échantillon
    for i, e in enumerate(ech):
        a, b = ech[max(i - 1, 0)], ech[min(i + 1, len(ech) - 1)]
        dx, dz = b["x"] - a["x"], b["z"] - a["z"]
        n = math.hypot(dx, dz) or 1.0
        e["dx"], e["dz"] = dx / n, dz / n
        e["lx"], e["lz"] = dz / n, -dx / n
    # Les deux bouts entrent dans une salle par un mur nord-sud : la section y est exactement
    # perpendiculaire (sinon elle traverse le mur de biais et laisse des fentes)
    for e in (ech[0], ech[-1]):
        e["dx"], e["dz"], e["lx"], e["lz"] = 0.0, -1.0, -1.0, 0.0
    # Vérification : un virage plus serré que la demi-largeur du toboggan (bords compris) ferait
    # se croiser les bords côté intérieur (Mario s'y coince).
    for i in range(1, len(ech) - 1):
        a, b = ech[i - 1], ech[i + 1]
        dth = abs(math.atan2(a["dx"] * b["dz"] - a["dz"] * b["dx"], a["dx"] * b["dx"] + a["dz"] * b["dz"]))
        ds = math.hypot(b["x"] - a["x"], b["z"] - a["z"])
        rayon = ds / dth if dth > 1e-6 else 1e9
        mini = 1.4 * (ech[i]["l"] / 2 + 220)
        if rayon < mini:
            print("  ATTENTION toboggan : virage trop serré à l'échantillon %d (%d, %d) : rayon %d < %d"
                  % (i, ech[i]["x"], ech[i]["z"], rayon, mini))
    return ech


def toit_toboggan(e):
    """Hauteur du toit du toboggan au-dessus du milieu du fond."""
    return max(e["hb"] + e["hm"] + 120, TOBOGGAN_TOIT)


def toboggan_quads(ech):
    """Le toboggan, en volume fermé : fond et bords relevés (avec collision), murs épais de EP_TOB
    (face intérieure avec collision, face extérieure en décor), plafond et toit là où il y a des
    murs ; dessous et côtés extérieurs en décor. Là où il n'y a pas de murs, ni toit ni piliers :
    on voit le ciel (et qui tombe meurt). À chaque changement (trou, début ou fin des murs), un
    bouchon ferme la tranche : aucune feuille d'épaisseur nulle n'est visible."""
    q = []
    BORD, EP, DESSOUS = 220, 50, -90
    sols = [B("glacage_rose"), B("creme")]

    def section(e):
        h = e["l"] / 2
        wi = h + (BORD if e["hb"] > 1 else 0)
        return dict(h=h, wi=wi, wo=wi + EP, hb=e["hb"] if e["hb"] > 1 else 0, H=toit_toboggan(e))

    def P(e, off, dy):
        return (int(round(e["x"] + e["lx"] * off)), int(round(e["y"] + dy)), int(round(e["z"] + e["lz"] * off)))

    def murs(i):
        return max(ech[i]["hm"], ech[i + 1]["hm"]) > 1

    dist = 0.0
    n = len(ech)
    for i in range(n - 1):
        a, b = ech[i], ech[i + 1]
        A, Bs = section(a), section(b)
        seg = math.dist((a["x"], a["y"], a["z"]), (b["x"], b["y"], b["z"]))
        v0 = int((dist % 512) * 4)
        v1 = v0 + int(seg * 4)
        dist += seg
        trou, avec_murs = a["trou"], murs(i)
        cote = lambda sens: (a["lx"] * sens, 0, a["lz"] * sens)
        if not trou:
            sol = sols[a["k"] % 2]
            ha, hb_ = int(A["h"] * 4), int(Bs["h"] * 4)
            pts = [P(a, A["h"], 0), P(a, -A["h"], 0), P(b, -Bs["h"], 0), P(b, Bs["h"], 0)]
            q.append(Quad(pts, _normale(*pts), sol, uv=[(ha, v0), (-ha, v0), (-hb_, v1), (hb_, v1)]))
            for sens in (1, -1):
                if A["wi"] > A["h"] or Bs["wi"] > Bs["h"]:            # bords relevés
                    pts = [P(a, sens * A["wi"], A["hb"]), P(a, sens * A["h"], 0), P(b, sens * Bs["h"], 0), P(b, sens * Bs["wi"], Bs["hb"])]
                    q.append(Quad(pts, _normale(*pts), B("genoise"), uv=[(0, v0), (900, v0), (900, v1), (0, v1)]))
                if not avec_murs:                                      # le rebord plat, au sommet du bord
                    pts = [P(a, sens * A["wi"], A["hb"]), P(a, sens * A["wo"], A["hb"]), P(b, sens * Bs["wo"], Bs["hb"]), P(b, sens * Bs["wi"], Bs["hb"])]
                    q.append(_quad_uv(pts, B("genoise"), vers=(0, 1, 0)))
                # côté extérieur, du dessous jusqu'au rebord
                pts = [P(a, sens * A["wo"], DESSOUS), P(b, sens * Bs["wo"], DESSOUS), P(b, sens * Bs["wo"], Bs["hb"]), P(a, sens * A["wo"], A["hb"])]
                q.append(_quad_uv(pts, B("chocolat"), vers=cote(sens), solide=False))
            pts = [P(a, A["wo"], DESSOUS), P(a, -A["wo"], DESSOUS), P(b, -Bs["wo"], DESSOUS), P(b, Bs["wo"], DESSOUS)]
            q.append(_quad_uv(pts, B("chocolat"), vers=(0, -1, 0), solide=False))
        if avec_murs:
            for sens in (1, -1):
                # face intérieure (collision), face extérieure (décor), et dessous du mur au-dessus d'un trou
                pts = [P(a, sens * A["wi"], A["hb"]), P(b, sens * Bs["wi"], Bs["hb"]), P(b, sens * Bs["wi"], Bs["H"]), P(a, sens * A["wi"], A["H"])]
                q.append(_quad_uv(pts, B("biscuit"), vers=tuple(-v for v in cote(sens))))
                pts = [P(a, sens * A["wo"], A["hb"]), P(b, sens * Bs["wo"], Bs["hb"]), P(b, sens * Bs["wo"], Bs["H"] + EP), P(a, sens * A["wo"], A["H"] + EP)]
                q.append(_quad_uv(pts, B("biscuit"), vers=cote(sens), solide=False))
                if trou:
                    pts = [P(a, sens * A["wi"], A["hb"]), P(a, sens * A["wo"], A["hb"]), P(b, sens * Bs["wo"], Bs["hb"]), P(b, sens * Bs["wi"], Bs["hb"])]
                    q.append(_quad_uv(pts, B("chocolat"), vers=(0, -1, 0), solide=False))
            pts = [P(a, A["wi"], A["H"]), P(a, -A["wi"], A["H"]), P(b, -Bs["wi"], Bs["H"]), P(b, Bs["wi"], Bs["H"])]
            q.append(_quad_uv(pts, B("chocolat"), vers=(0, -1, 0)))                     # plafond
            pts = [P(a, A["wo"], A["H"] + EP), P(a, -A["wo"], A["H"] + EP), P(b, -Bs["wo"], Bs["H"] + EP), P(b, Bs["wo"], Bs["H"] + EP)]
            q.append(_quad_uv(pts, B("glacage_rose"), vers=(0, 1, 0), solide=False))  # toit

    # Les bouchons : à chaque échantillon (sauf le premier et le dernier, collés aux salles), une
    # partie de la section qui existe d'un côté et pas de l'autre est fermée par une face.
    for i in range(1, n - 1):
        e = ech[i]
        S = section(e)
        av, ap = i - 1, i
        d = (e["dx"], 0, e["dz"])
        def bouchon(pts, present_avant, texture, solide=False):
            vers = d if present_avant else tuple(-v for v in d)
            q.append(_quad_uv(pts, texture, vers=vers, solide=solide))
        sol_av, sol_ap = not ech[av]["trou"], not ech[ap]["trou"]
        if sol_av != sol_ap:                    # bout d'un tremplin ou bord d'une réception
            solide = sol_ap                     # on se cogne au bord de la réception
            bouchon([P(e, S["h"], DESSOUS), P(e, -S["h"], DESSOUS), P(e, -S["h"], 0), P(e, S["h"], 0)], sol_av, B("chocolat"), solide)
            for sens in (1, -1):
                if S["wi"] > S["h"]:
                    bouchon([P(e, sens * S["h"], DESSOUS), P(e, sens * S["wi"], DESSOUS), P(e, sens * S["wi"], S["hb"]), P(e, sens * S["h"], 0)],
                            sol_av, B("chocolat"), solide)
                bouchon([P(e, sens * S["wi"], DESSOUS), P(e, sens * S["wo"], DESSOUS), P(e, sens * S["wo"], S["hb"]), P(e, sens * S["wi"], S["hb"])],
                        sol_av, B("chocolat"), solide)
        m_av, m_ap = murs(av), murs(ap)
        if m_av != m_ap:                        # entrée ou sortie du tunnel
            for sens in (1, -1):
                bouchon([P(e, sens * S["wi"], S["hb"]), P(e, sens * S["wo"], S["hb"]), P(e, sens * S["wo"], S["H"] + EP), P(e, sens * S["wi"], S["H"] + EP)],
                        m_av, B("biscuit"))
            bouchon([P(e, S["wi"], S["H"]), P(e, -S["wi"], S["H"]), P(e, -S["wi"], S["H"] + EP), P(e, S["wi"], S["H"] + EP)], m_av, B("chocolat"))
    # Aux deux bouts, la salle couvre l'ouverture (du sol au plafond) : on ferme ce qui dépasse, le
    # corps du toboggan sous le sol de la salle et l'épaisseur du toit au-dessus de son plafond
    for e, dedans in ((ech[0], True), (ech[-1], False)):
        S = section(e)
        vers = (e["dx"], 0, e["dz"]) if not dedans else (-e["dx"], 0, -e["dz"])
        q.append(_quad_uv([P(e, S["wo"], DESSOUS), P(e, -S["wo"], DESSOUS), P(e, -S["wo"], 0), P(e, S["wo"], 0)], B("chocolat"), vers=vers, solide=False))
        q.append(_quad_uv([P(e, S["wo"], S["H"]), P(e, -S["wo"], S["H"]), P(e, -S["wo"], S["H"] + EP), P(e, S["wo"], S["H"] + EP)], B("chocolat"), vers=vers, solide=False))
        if S["wi"] > S["h"]:                    # le bout des bords relevés (triangle au-dessus du sol)
            for sens in (1, -1):
                q.append(_quad_uv([P(e, sens * S["h"], 0), P(e, sens * S["wi"], 0), P(e, sens * S["wi"], S["hb"]), P(e, sens * S["h"], 0)],
                                  B("genoise"), vers=vers, solide=False))
    return q


def toboggan_objets(ech):
    """Pièces sur la trajectoire, au-dessus des trous, et sucres d'orge à éviter (un tous les 8
    échantillons, de part et d'autre : la pièce est du côté libre). Remplit aussi e["cx"], e["cz"] :
    la trajectoire idéale (pour le robot de test)."""
    pieces, obstacles, rebonds = [], [], []
    for e in ech:
        e["cx"], e["cz"] = e["x"], e["z"]
    for i, e in enumerate(ech):
        P = TOBOGGAN_POINTS[e["k"]]
        if e["trou"]:
            if i % 2 == 0:
                pieces.append((e["x"], e["y"] + 160, e["z"]))
            continue
        if "rebonds" in P[6] and i % 6 == 3:
            cote = 1 if (i // 6) % 2 else -1
            off = cote * e["l"] * 0.12
            rebonds.append((e["x"] + e["lx"] * off, e["y"], e["z"] + e["lz"] * off))
            pieces.append((e["x"] - e["lx"] * e["l"] * 0.3 * cote, e["y"] + 60, e["z"] - e["lz"] * e["l"] * 0.3 * cote))
            for j in range(max(0, i - 3), min(len(ech), i + 2)):
                f = ech[j]
                f["cx"], f["cz"] = f["x"] - f["lx"] * e["l"] * 0.28 * cote, f["z"] - f["lz"] * e["l"] * 0.28 * cote
            continue
        if "obstacles" in P[6] and i % 8 == 4:
            cote = 1 if (i // 8) % 2 else -1
            off = cote * e["l"] * 0.22
            obstacles.append((e["x"] + e["lx"] * off, e["y"], e["z"] + e["lz"] * off))
            pieces.append((e["x"] - e["lx"] * off, e["y"] + 60, e["z"] - e["lz"] * off))
            for j in range(max(0, i - 3), min(len(ech), i + 2)):
                f = ech[j]
                f["cx"], f["cz"] = f["x"] - f["lx"] * off, f["z"] - f["lz"] * off
            continue
        if "pieces" in P[6] and i % 2 == 0:
            # la chicane : les pièces suivent la corde des virages
            off = math.sin(e["t"] * math.pi) * e["l"] * 0.3 * (1 if e["k"] % 2 else -1)
            pieces.append((e["x"] + e["lx"] * off, e["y"] + 60, e["z"] + e["lz"] * off))
            continue
        if i % 5 == 0 and i > 3:
            pieces.append((e["x"], e["y"] + 60, e["z"]))
    arrondi = lambda l: [tuple(int(round(v)) for v in p) for p in l]
    return arrondi(pieces), arrondi(obstacles), arrondi(rebonds)


def ecrire_chemin_test(ech):
    """Le tracé, pour le robot de test qui descend le toboggan (outils/tests/)."""
    lignes = ["-- Généré par outils/generer_salle.py : le tracé du toboggan des Collines Sucrées.",
              "CHEMIN_TOBOGGAN = {"]
    for e in ech:
        lignes.append("    { %d, %d, %d, %s, %d, %d }," % (e["x"], e["y"], e["z"], "true" if e["trou"] else "false",
                                                         e.get("cx", e["x"]), e.get("cz", e["z"])))
    lignes.append("}")
    _ecrire(os.path.join(os.path.dirname(os.path.abspath(__file__)), "tests", "chemin_toboggan.lua"), "\n".join(lignes) + "\n")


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
        xr = x - 20 if x < 0 else x                          # 40 d'épaisseur (20 se traversait)
        z.quads += rampe(xr, xr + 40, 4300, 5000, 110, 410, "z", B("sucre_orge"), B("sucre_orge"), epaisseur=30)
        for zz in (4350, 4650, 4950):
            yb = int(300 * (zz - 4300) / 700)
            z.quads += bloc(xr, xr + 40, yb, yb + 110, zz - 20, zz + 20, B("sucre_orge"))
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
    # (sur l'étage 4, entre l'étage 5 et le bord : aucune ne dépasse dans le vide)
    for (ang, h, c) in ((125, 2600, "gelee_verte"), (95, 2800, "gelee_orange"), (62, 3000, "gelee_violette")):
        bx, bz = int(gx + 680 * math.cos(math.radians(ang))), int(gz + 680 * math.sin(math.radians(ang)))
        z.quads += bougie(bx, bz, 2400, h, c)
    # Bougies décoratives au bord de l'étage 1
    for k in range(8):
        a = 2 * math.pi * (k + 0.5) / 8
        z.quads += bougie(int(gx + 2250 * math.cos(a)), int(gz + 2250 * math.sin(a)), 600, 900, "gelee_verte" if k % 2 else "gelee_orange")

    # --- Le lac de chocolat chaud (ouest), sa fontaine et l'épave ---------------
    LX0, LX1, LZ0, LZ1, FOND, EAU = -7700, -3000, -5900, 4100, -1600, -150
    z.quads += dalles(LX0, LX1, LZ0, LZ1, FOND, B("chocolat"))
    # Rives : falaises de biscuit à l'ouest et au nord (le bord du niveau), berge au sud
    z.quads += bloc(-7900, LX0, -1700, 900, -6100, 4300, B("pate_amande"), tex_cote=B("biscuit"))
    z.quads += bloc(LX0, -3000, -1700, 900, -6100, LZ0, B("pate_amande"), tex_cote=B("biscuit"))
    z.quads += plateau(LX0, -3000, -1700, 0, LZ1, 4300, B("pate_amande"), B("biscuit"))
    z.quads += rect("x", -3000, LZ0, LZ1, FOND, -1300, (-1, 0, 0), B("biscuit"))   # bas de la rive est
    for ny in (1, -1):
        for xa in range(LX0, LX1, 2400):
            for za in range(LZ0, LZ1, 2500):
                xb, zb = min(xa + 2400, LX1), min(za + 2500, LZ1)
                z.quads.append(Quad([(xa, EAU, za), (xb, EAU, za), (xb, EAU, zb), (xa, EAU, zb)], (0, ny, 0),
                                    B("chocolat_chaud"), solide=False, transparent=215))
    z.eaux.append((LX0, LZ0, LX1, LZ1, EAU))
    z.quads += prisme(-4800, -1500, 500, FOND, 150, B("gelee_violette"), n=12)        # île de guimauve
    z.quads += bloc(-3400, -3000, FOND, -120, -200, 400, B("chocolat"))               # marches pour sortir
    z.quads += bloc(-3400, -3000, FOND, -120, 2900, 3500, B("chocolat"))
    # La fontaine de chocolat (nord-ouest) : une vasque d'où l'on sort de l'eau, puis 3 étages
    # de 260 (doubles sauts) le long desquels coule le chocolat. Deux gaufrettes y mènent depuis
    # la rive est (main.lua). Une pièce rouge au sommet.
    FC = (-6400, -3900)
    z.quads += prisme(FC[0], FC[1], 1100, FOND, -80, B("biscuit"), B("chocolat"))
    for (r, y0, y1) in ((650, -80, 180), (420, 180, 440), (230, 440, 700)):
        z.quads += prisme(FC[0], FC[1], r, y0, y1, B("chocolat"), B("chocolat_chaud"))
    z.quads += prisme(FC[0], FC[1], 90, 700, 760, B("creme"), B("chocolat_chaud"), n=8)
    # L'épave : un vrai bateau en biscuit posé au fond, la poupe à l'est. Une brèche sombre au bas
    # de la poupe mène dans la cale (zone 3).
    ZC, XS, YD = 1000, -4500, -950
    z.quads += bateau(XS, ZC, FOND, YD)
    z.objets.append(obj("MODEL_NONE", XS - 200, FOND + 20, ZC, "bhvWarp", (15 << 24) | (0x20 << 16)))
    z.warps.append("WARP_NODE(0x20, %s, 0x03, 0x0A, WARP_NO_CHECKPOINT)," % numero("LEVEL_BONBONS"))
    # Retour de la cale : devant la poupe
    z.warps.append("WARP_NODE(0x21, %s, 0x01, 0x21, WARP_NO_CHECKPOINT)," % numero("LEVEL_BONBONS"))
    z.objets.append(obj("MODEL_NONE", XS + 500, FOND + 150, ZC, "bhvInstantActiveWarp", 0x21 << 16, 90))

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
    # (le bâton part du caramel et touche le disque : ni dans le vide, ni sous un disque qui flotte)
    poteau(z, 7100, -3000, CARAMEL, 1140 - CARAMEL)
    z.quads += prisme(7100, -3000, 450, 1140, 1200, B("sucette"), B("creme"), dessous=True, image_dessus=True)
    for (sx, sz, h) in ((7500, -1300, 650), (7500, 1500, 700), (3800, -5800, 760)):
        z.quads += sucette_debout(sx, sz, h)

    # --- Le ciel de barbe à papa et la Sucette céleste ----------------------
    NUAGES = [(2700, 2250, 2200), (3350, 1700, 2300), (4900, 500, 2450), (5700, -300, 2550), (6400, -1150, 2600),
              (6950, -2150, 2600)]
    for (cx, cz, h) in NUAGES:
        z.quads += nuage_sucre(cx, cz, h)            # des nuages : ils flottent, sans bâton
    z.quads += gelee(6950, -2150, 2600, 140, "gelee_verte")                           # pour remonter à la Sucette
    SC = (6650, -2950, 3050)
    z.quads += prisme(SC[0], SC[1], 600, SC[2] - 60, SC[2], B("sucette"), B("creme"), dessous=True, image_dessus=True)
    z.quads += bloc(SC[0] - 40, SC[0] + 40, SC[2] - 900, SC[2] - 60, SC[1] - 40, SC[1] + 40, B("sucre_orge"))
    # Le bâton de la Sucette est planté dans un gros nuage (il ne flotte plus dans le vide)
    z.quads += nuage_sucre(SC[0], SC[1], SC[2] - 870, rayon=560)
    z.quads += nuage_sucre(SC[0] + 380, SC[1] + 260, SC[2] - 920, rayon=300)
    z.quads += nuage_sucre(SC[0] - 360, SC[1] - 200, SC[2] - 930, rayon=280)

    # --- Étoiles ----------------------------------------------------------
    o += [
        obj("E_MODEL_STAR", gx, 3550, gz, "bhvStar", 0 << 24),                       # 1. la cerise
        obj("E_MODEL_STAR", SC[0], SC[2] + 300, SC[1], "bhvStar", 3 << 24),           # 4. la Sucette céleste
        obj("MODEL_NONE", 0, 700, 5600, "bhvHiddenRedCoinStar", 4 << 24),             # 5. pièces rouges
        obj("E_MODEL_BULLY_BOSS", IB[0], 0, IB[1], "bhvBigBully", 1 << 24),           # 2. le Gros Bully
    ]
    for (x, y, zz) in ((-1400, faite + 80, 1100), (0, -270, 4380), (FC[0], 820, FC[1]), (7100, 1260, -3000),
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
        obj("E_MODEL_BULLY", -1150, 1200, gz + 1100, "bhvSmallBully"),
        obj("E_MODEL_THWOMP", 0, 1800, gz - face(900) - 250, "bhvThwomp"),
        obj("E_MODEL_FLYGUY", 1400, 2800, gz, "bhvFlyGuy"),
        obj("E_MODEL_BUB", -6000, -1200, 2000, "bhvBub"),
        obj("E_MODEL_BUB", -5800, -1000, -2500, "bhvBub"),
        obj("E_MODEL_BUB", -5000, -900, 300, "bhvBub"),
        obj("E_MODEL_BUB", -4200, -700, 1700, "bhvBub"),
        obj("E_MODEL_SKEETER", -5200, EAU, 2600, "bhvSkeeter"),
        obj("E_MODEL_SKEETER", -4300, EAU, -3500, "bhvSkeeter"),
        obj("E_MODEL_SKEETER", -6200, EAU, -1500, "bhvSkeeter"),
        obj("E_MODEL_BULLY", 5200, 0, -5800, "bhvSmallBully"),
        obj("E_MODEL_BULLY", 6200, 0, 4100, "bhvSmallBully"),
        obj("E_MODEL_BULLY", 7600, 0, -800, "bhvSmallBully"),
        obj("E_MODEL_FLYGUY", 2300, 900, 3250, "bhvFlyGuy"),
        obj("E_MODEL_FLYGUY", 5200, 800, -1000, "bhvFlyGuy"),
        obj("E_MODEL_1UP", -4800, 220, -1650, "bhv1Up"),
        obj("E_MODEL_1UP", -1000, 1860, gz, "bhv1Up"),
        obj("E_MODEL_1UP", 7100, 60, 4100, "bhv1Up"),
    ]
    # Panneaux (main.lua affiche leur texte quand on s'approche)
    # (angle : vers où regarde le devant du panneau, c'est-à-dire vers celui qui arrive pour le lire)
    for (x, y, zz, a) in ((450, 300, 5550, 0), (-450, 0, 2350, 0), (-2850, 0, 3100, 90), (2800, 0, -400, 270),
                          (-1000, 0, 1900, 0), (-2800, 0, -3300, 90)):
        o.append(obj("E_MODEL_WOODEN_SIGNPOST", x, y, zz, "bhvStaticObject", 0, a))

    # --- Pièces jaunes (plus de 100 au total avec les rouges, les bleues et les ennemis) ---
    pieces += [(0, 360, 6500), (0, 360, 6000), (0, 60, 3800), (0, 60, 3200), (0, 60, 2600), (0, 60, 2000),
               (0, 60, 1400), (0, 60, 800), (0, 60, 200), (0, 60, -400), (0, 60, -1000), (0, 60, -1600)]
    pieces += [(900, 160, 2700), (-300, 160, -900), (SG[0], 260, SG[1])]
    for i in range(12):                                     # couronne de l'étage 1, une sur deux (sauf derrière : pièce rouge)
        if i == 9 or i % 2 == 1:
            continue
        a = 2 * math.pi * i / 12
        pieces.append((int(gx + 2150 * math.cos(a)), 660, int(gz + 2150 * math.sin(a))))
    # (moins de pièces qu'avant : 100 pièces doit rester un défi ; environ 150 en tout, bleues et rouges comprises)
    for i in range(4):                                      # couronne de l'étage 3
        a = 2 * math.pi * i / 4
        pieces.append((int(gx + 1150 * math.cos(a)), 1860, int(gz + 1150 * math.sin(a))))
    pieces += [(XS - 700, YD + 60, ZC), (XS - 1500, YD + 60, ZC), (XS - 1900, YD + 60, ZC)]   # sur le pont de l'épave
    for i in range(4):                                      # étage 1 de la fontaine
        a = 2 * math.pi * (i + 0.5) / 4
        pieces.append((int(FC[0] + 540 * math.cos(a)), 240, int(FC[1] + 540 * math.sin(a))))
    for i in range(4):                                      # couronne de l'étage 2
        a = 2 * math.pi * (i + 0.5) / 4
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
    # Zone 2 : l'intérieur de la maison, un grenier tout en haut puis un long toboggan courbe
    # (comme la glissade de la princesse : terrain « glissade »). Voir TOBOGGAN_POINTS.
    Y0 = TOBOGGAN_HAUT
    m = Zone(2, spawn=(0, Y0, 1000, 180), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_SLIDE",
             fond="BACKGROUND_ABOVE_CLOUDS", terrain="TERRAIN_SLIDE", ambiante=(0x80, 0x70, 0x68), diffuse=(0xFF, 0xEC, 0xD8))
    m.warps += ["WARP_NODE(0xF0, %s, 0x01, 0x34, WARP_NO_CHECKPOINT)," % numero("LEVEL_GALERIE"),
                "WARP_NODE(0xF1, %s, 0x01, 0x35, WARP_NO_CHECKPOINT)," % numero("LEVEL_GALERIE")]
    m.quads += vide_mortel(-8000, 8000, -8000, 8000, y=-7000)
    # Le grenier (départ) : porte au sud, grande ouverture au nord sur le toboggan
    m.quads += piece(-700, 700, Y0, Y0 + TOBOGGAN_TOIT, 400, 1600, tex_sol=B("gaufrette"), tex_mur=B("biscuit"),
                     tex_plafond=B("chocolat"), ouvertures=[("S", 0, Y0), ("N", 0, Y0, 1140, TOBOGGAN_TOIT, 0)])
    m.porte("S", 0, Y0, 1600, 0x0B, "E_MODEL_HMC_WOODEN_DOOR", vers_salle=True)
    relier("LEVEL_BONBONS", z, 0x0B, m, 0x0B)
    ech = chemin_toboggan()
    m.quads += toboggan_quads(ech)
    pieces_tob, obstacles, rebonds = toboggan_objets(ech)
    ecrire_chemin_test(ech)
    for (x, y, zz) in obstacles:
        m.quads += bloc(x - 60, x + 60, y - 60, y + 280, zz - 60, zz + 60, B("sucre_orge"))
    # Les bonbons rebondissants : leurs côtés sont en gelée (SOL_GELEE) ; main.lua renvoie Mario de côté
    for (x, y, zz) in rebonds:
        bonbon = prisme(x, zz, 130, y - 80, y + 240, B("gelee_violette"), B("gelee_orange"), n=8, surface=SOL_GELEE, dessous=True)
        for qq in bonbon:
            qq.surface = SOL_GELEE
        m.quads += bonbon
    # La salle d'arrivée : l'étoile, et une porte qui ramène devant la maison
    YF = int(round(ech[-1]["y"]))
    XF, ZF = int(round(ech[-1]["x"])), int(round(ech[-1]["z"]))
    m.quads += piece(XF - 1100, XF + 1100, YF, YF + 900, ZF - 2400, ZF, tex_sol=B("gaufrette"), tex_mur=B("biscuit"),
                     tex_plafond=B("chocolat"), ouvertures=[("S", XF, YF, 1140, TOBOGGAN_TOIT, 0), ("O", ZF - 1700, YF)])
    m.porte("O", ZF - 1700, YF, XF - 1100, 0x0C, "E_MODEL_HMC_WOODEN_DOOR", vers_salle=True)
    m.warps.append("WARP_NODE(0x0C, %s, 0x01, 0x0C, WARP_NO_CHECKPOINT)," % numero("LEVEL_BONBONS"))
    m.objets.append(obj("E_MODEL_STAR", XF, YF + 250, ZF - 1500, "bhvStar", 5 << 24))       # 6. le toboggan
    for (x, y, zz) in pieces_tob:
        m.objets.append(obj("E_MODEL_YELLOW_COIN", x, y, zz, "bhvYellowCoin"))

    ecrire_niveau("bonbons", "LEVEL_BONBONS", [z, m, cale_epave()])


# ---------------------------------------------------------------------------
# La Mine de Cristal (quatrième tableau de la Grande Galerie) : voir docs/mine_conception.md
# ---------------------------------------------------------------------------

def M(nom):
    """Texture dessinée pour la Mine de Cristal (voir outils/dessiner_textures.py)."""
    return "m_" + nom


def voie(x0, x1, z0, z1, y, sens="ns"):
    """Voie ferrée sur son ballast (6 de haut). Les rails suivent z (« ns ») ou x (« eo ») ;
    la voie fait 512 de large, une largeur de texture : les UV sont posées à la main."""
    q = bloc(x0, x1, y, y + 6, z0, z1, M("gravier"))[1:]
    k = 4
    if sens == "ns":
        for za in range(z0, z1, 1024):
            zb = min(z1, za + 1024)
            pts = [(x0, y + 6, za), (x1, y + 6, za), (x1, y + 6, zb), (x0, y + 6, zb)]
            q.append(Quad(pts, (0, 1, 0), M("rails_ns"), uv=[(0, za * k), (2048, za * k), (2048, zb * k), (0, zb * k)]))
    else:
        for xa in range(x0, x1, 1024):
            xb = min(x1, xa + 1024)
            pts = [(xa, y + 6, z0), (xb, y + 6, z0), (xb, y + 6, z1), (xa, y + 6, z1)]
            q.append(Quad(pts, (0, 1, 0), M("rails_eo"), uv=[(xa * k, 0), (xb * k, 0), (xb * k, 2048), (xa * k, 2048)]))
    return q


def pignon(x, z0, z1, y0, y1, nx, tex):
    """Pignon triangulaire d'un toit à deux pentes (le faîte suit x)."""
    zc = (z0 + z1) // 2
    return [_quad_uv([(x, y0, z0), (x, y0, z1), (x, y1, zc), (x, y1, zc)], tex, normale=(nx, 0, 0))]


def cabane(x0, x1, z0, z1, h=460, toit=200, porte="S"):
    """Baraque de mineurs : murs de planches, toit de tôle ondulée à deux pentes (on peut monter
    dessus), une porte et des fenêtres sombres."""
    P, T = M("planches"), M("tole_ondulee")
    q = bloc(x0, x1, 0, h, z0, z1, P, tex_cote=P)[1:]
    zc = (z0 + z1) // 2
    d = 60
    E = 16                                   # épaisseur de la tôle (avec ses rives, pas une feuille de 0)
    # hauteur de l'égout pour que le dessous de la tôle passe juste sur le haut des murs (avant, le
    # haut des murs et des pignons dépassait un peu de la tôle)
    k = d / (zc - z0 + d)
    ye = int(round((h + E - (h + toit) * k) / (1 - k)))
    for (za, zb, ya, yb) in ((z0 - d, zc, ye, h + toit), (zc, z1 + d, h + toit, ye)):
        q += plan_incline(x0 - d, x1 + d, za, zb, ya, yb, "z", T)
        q += plan_incline(x0 - d, x1 + d, za, zb, ya - E, yb - E, "z", T, sous=True)
        for (x, nx) in ((x0 - d, -1), (x1 + d, 1)):          # rives des pignons
            q.append(_quad_uv([(x, ya - E, za), (x, yb - E, zb), (x, yb, zb), (x, ya, za)], T, vers=(nx, 0, 0), solide=False))
        ze, ye, nz = (za, ya, -1) if ya < yb else (zb, yb, 1)  # l'égout (le bas du pan)
        q.append(_quad_uv([(x0 - d, ye - E, ze), (x1 + d, ye - E, ze), (x1 + d, ye, ze), (x0 - d, ye, ze)], T, vers=(0, 0, nz), solide=False))
    q += pignon(x0, z0, z1, h, h + toit, -1, P) + pignon(x1, z0, z1, h, h + toit, 1, P)
    # Porte et fenêtres (sombres, juste devant le mur)
    xm = (x0 + x1) // 2
    if porte == "S":
        q.append(Quad([(xm - 80, 0, z1 + 2), (xm + 80, 0, z1 + 2), (xm + 80, 250, z1 + 2), (xm - 80, 250, z1 + 2)],
                      (0, 0, 1), P, solide=False, sombre=True))
    else:
        q.append(Quad([(xm - 80, 0, z0 - 2), (xm + 80, 0, z0 - 2), (xm + 80, 250, z0 - 2), (xm - 80, 250, z0 - 2)],
                      (0, 0, -1), P, solide=False, sombre=True))
    for (x, nx) in ((x0 - 2, -1), (x1 + 2, 1)):
        q.append(Quad([(x, 180, zc - 90), (x, 180, zc + 90), (x, 300, zc + 90), (x, 300, zc - 90)],
                      (nx, 0, 0), P, solide=False, sombre=True))
    return q


def wagonnet_fixe(cx, cz, y=0, sens="ns", charge="charbon"):
    """Wagonnet à l'arrêt sur une voie, plein de charbon (ou de cristaux) : on peut monter dessus."""
    lx, lz = (110, 160) if sens == "ns" else (160, 110)
    q = bloc(cx - lx, cx + lx, y + 70, y + 250, cz - lz, cz + lz, M(charge), tex_cote=M("tole"))
    # le châssis, plein jusqu'aux rails : sans lui, Mario passait sous la caisse (64 de haut) et s'y coinçait
    q += bloc(cx - lx + 30, cx + lx - 30, y, y + 70, cz - lz + 30, cz + lz - 30, M("charbon"))[1:]
    for (dx, dz) in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
        wx, wz = cx + dx * (lx - 40), cz + dz * (lz - 50)
        q += bloc(wx - 20, wx + 20, y, y + 70, wz - 35, wz + 35, M("charbon"))   # jusque sous la caisse
    return q


def cristal_pointe(cx, cz, y, r, h, tex, solide=True):
    """Un cristal : prisme à 6 faces terminé en pointe."""
    pts = polygone(cx, cz, r, 6)
    pointe = (cx, y + h + int(r * 1.3), cz)
    q = []
    for i in range(6):
        a, b = pts[i], pts[(i + 1) % 6]
        mx, mz = (a[0] + b[0]) / 2 - cx, (a[1] + b[1]) / 2 - cz
        q.append(_quad_uv([(a[0], y, a[1]), (b[0], y, b[1]), (b[0], y + h, b[1]), (a[0], y + h, a[1])], tex,
                          solide=solide, vers=(mx, 0, mz)))
        q.append(_quad_uv([(a[0], y + h, a[1]), (b[0], y + h, b[1]), pointe, pointe], tex, solide=False,
                          vers=(mx, r * 0.8, mz)))
    return q


def amas_cristaux(cx, cz, y, tex, taille=1.0, graine=0, solide=True):
    """Grappe de cristaux de tailles différentes."""
    import random
    rnd = random.Random(graine)
    q = cristal_pointe(cx, cz, y, int(70 * taille), int(320 * taille), tex, solide)
    for k in range(4):
        a = k * math.pi / 2 + rnd.uniform(-0.4, 0.4)
        d = 110 * taille
        q += cristal_pointe(int(cx + d * math.cos(a)), int(cz + d * math.sin(a)), y,
                            int((35 + rnd.random() * 25) * taille), int((90 + rnd.random() * 160) * taille), tex, solide)
    return q


# Le carreau (zone 1)
PLAINE = (-6200, 6200, -3400, 5800)          # zone plate (y = 0) ; montagnes autour, falaise au nord
PUITS = (0, -1300)                           # centre du puits (sous le chevalement)
PUITS_DEMI = 250
CARRIERE = (2600, 5800, -2800, 3200)         # bord de la carrière
CARR_PAS, CARR_H = 300, 400                  # largeur des gradins, hauteur des marches (3 gradins + fond)
RAVIN = (-3600, -2900)                       # le ravin, du nord au sud
RAVIN_LAVE = -1300                           # la lave au fond du ravin
ENTREE_MINE = -1800                          # x de l'entrée de la mine (falaise nord)


def carreau_mine():
    """Le carreau de la mine (zone 1, dehors) : camp, chevalement, carrière, ravin, terrils."""
    z = Zone(1, spawn=(0, 0, 5200, 180), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_HOT",
             fond="BACKGROUND_GREEN_SKY", terrain="TERRAIN_STONE", arrivee="bhvSpinAirborneWarp",
             ambiante=(0x84, 0x78, 0x6C), diffuse=(0xFF, 0xEC, 0xD4))
    sortie_vers_tableau(z, 0x36, 0x37)
    z.quads += vide_mortel(-7900, 7900, -7900, 7900, y=-4000)
    o = z.objets
    pieces = []
    X0, X1, Z0, Z1 = PLAINE
    CX0, CX1, CZ0, CZ1 = -2400, 2400, -2400, 4600            # le camp (gravier)
    px, pz = PUITS
    trou_puits = (px - PUITS_DEMI, px + PUITS_DEMI, pz - PUITS_DEMI, pz + PUITS_DEMI)
    # --- Le sol : herbe sèche autour, gravier au camp ; trous du puits, de la carrière, du ravin
    QX0, QX1, QZ0, QZ1 = CARRIERE
    z.quads += surface_trouee("y", 0, X0, X1, Z0, Z1, (0, 1, 0), M("herbe"),
                              [(CX0, CX1, CZ0, CZ1), (QX0, QX1, QZ0, QZ1), (RAVIN[0], RAVIN[1], Z0, Z1)])
    z.quads += surface_trouee("y", 0, CX0, CX1, CZ0, CZ1, (0, 1, 0), M("gravier"), [trou_puits])
    # --- Montagnes : elles montent autour de la plaine ; au nord, une falaise de 2 400
    def hauteur(x, zz):
        dx = max(0, X0 - x, x - X1)
        dz = max(0, Z0 - zz, zz - Z1)
        nord = zz <= Z0                   # le haut de la falaise nord est à 2 400
        if dx == 0 and dz == 0 and not nord:
            return 0
        t = min(1.0, math.hypot(dx, dz) / 2000.0)
        base = 2400 if nord else 0
        h = base + (3800 - base) * t * t * (3 - 2 * t) + 220 * t * math.sin(x / 650.0) * math.cos(zz / 800.0)
        return max(0, h)
    xs = sorted(set(range(X0 - 2400, X1 + 2401, 400)) | {X0, X1})
    zs = sorted(set(range(Z0 - 2400, Z1 + 2401, 400)) | {Z0, Z1})
    dedans = lambda cx, cz: X0 < cx < X1 and Z0 < cz < Z1
    z.quads += relief(xs, zs, hauteur, lambda cx, cz: not dedans(cx, cz), M("herbe"), raide=M("roche"), seuil=0.6)
    # Falaise nord, avec l'entrée de la mine
    z.quads += surface_trouee("z", Z0, X0, X1, 0, 2400, (0, 0, 1), M("roche"),
                              [(ENTREE_MINE - 220, ENTREE_MINE + 220, 0, 480)])
    # Les deux coins nord : entre le bord de la falaise et la montagne de côté, la pente part de
    # 2 400 (en haut de la falaise) et retombe à 0 en 400 : on la voyait par en dessous (le vide à
    # travers). Une paroi de roche verticale ferme le coin.
    zl = [v for v in zs if Z0 <= v <= Z1]
    for (xb, nx) in ((X0, 1), (X1, -1)):
        for za, zb in zip(zl, zl[1:]):
            ha, hb = int(round(hauteur(xb, za))), int(round(hauteur(xb, zb)))
            if ha <= 0 and hb <= 0:
                continue
            z.quads.append(Quad([(xb, 0, za), (xb, 0, zb), (xb, max(hb, 1), zb), (xb, max(ha, 1), za)], (nx, 0, 0), M("roche")))
    # Murs invisibles au bord des montagnes
    E = 7000
    for (pts, n) in ((((X0 - 2400, 0, -E), (X0 - 2400, 0, E), (X0 - 2400, 9000, E), (X0 - 2400, 9000, -E)), (1, 0, 0)),
                     (((X1 + 2400, 0, -E), (X1 + 2400, 0, E), (X1 + 2400, 9000, E), (X1 + 2400, 9000, -E)), (-1, 0, 0)),
                     (((-E - 2000, 0, Z0 - 2400), (E + 2000, 0, Z0 - 2400), (E + 2000, 9000, Z0 - 2400), (-E - 2000, 9000, Z0 - 2400)), (0, 0, 1)),
                     (((-E - 2000, 0, Z1 + 2400), (E + 2000, 0, Z1 + 2400), (E + 2000, 9000, Z1 + 2400), (-E - 2000, 9000, Z1 + 2400)), (0, 0, -1))):
        z.quads.append(Quad(list(pts), n, M("roche"), visible=False))

    # --- L'entrée de la mine : boisage et galerie sombre (elle mène aux galeries, zone 2)
    ex = ENTREE_MINE
    tunnel = _niche("N", Z0, ex - 220, ex + 220, 0, M("roche"), M("gravier"), 480, 700)
    for qq in tunnel:
        qq.sombre = True
    z.quads += tunnel
    z.quads += bloc(ex - 280, ex - 200, 0, 560, Z0 - 10, Z0 + 70, M("poutre"))
    z.quads += bloc(ex + 200, ex + 280, 0, 560, Z0 - 10, Z0 + 70, M("poutre"))
    z.quads += bloc(ex - 320, ex + 320, 480, 580, Z0 - 10, Z0 + 90, M("poutre"), dessous=True)
    z.quads += voie(ex - 256, ex + 256, Z0, Z0 + 1400, 0, "ns")
    o.append(obj("MODEL_NONE", ex, 0, Z0 - 600, "bhvWarp", (20 << 24) | (0x21 << 16)))
    z.warps.append("WARP_NODE(0x21, %s, 0x02, 0x21, WARP_NO_CHECKPOINT)," % numero("LEVEL_MINE"))
    z.warps.append("WARP_NODE(0x22, %s, 0x01, 0x22, WARP_NO_CHECKPOINT)," % numero("LEVEL_MINE"))
    o.append(obj("MODEL_NONE", ex, 0, Z0 + 400, "bhvInstantActiveWarp", 0x22 << 16, 0))
    # Retour du fond du puits (par la cage) : devant le chevalement
    z.warps.append("WARP_NODE(0x23, %s, 0x01, 0x23, WARP_NO_CHECKPOINT)," % numero("LEVEL_MINE"))
    o.append(obj("MODEL_NONE", 0, 0, -400, "bhvInstantActiveWarp", 0x23 << 16, 0))
    # La chute dans le puits : main.lua emmène Mario au fond (zone 2, noeud 0x20)
    z.warps.append("WARP_NODE(0x20, %s, 0x02, 0x20, WARP_NO_CHECKPOINT)," % numero("LEVEL_MINE"))

    # --- Le puits et le chevalement ---------------------------------------------
    D = PUITS_DEMI
    for (pts, n) in ((("z", pz - D, px - D, px + D), (0, 0, 1)), (("z", pz + D, px - D, px + D), (0, 0, -1)),
                     (("x", px - D, pz - D, pz + D), (1, 0, 0)), (("x", px + D, pz - D, pz + D), (-1, 0, 0))):
        z.quads += rect(pts[0], pts[1], pts[2], pts[3], -2600, 0, n, M("roche_sombre"))
    for (xa, xb, za, zb) in ((px - D - 60, px + D + 60, pz - D - 60, pz - D), (px - D - 60, px + D + 60, pz + D, pz + D + 60),
                             (px - D - 60, px - D, pz - D, pz + D), (px + D, px + D + 60, pz - D, pz + D)):
        z.quads += bloc(xa, xb, 0, 60, za, zb, M("poutre"))                   # margelle
    L = 500                                                                   # demi-largeur de la tour
    PB = M("poutre")
    for (sx, sz) in ((-1, -1), (-1, 1), (1, -1), (1, 1)):                    # 4 montants
        z.quads += bloc(px + sx * L - 40, px + sx * L + 40, 0, 2500, pz + sz * L - 40, pz + sz * L + 40, PB)
    for y in (700, 1300, 1900):                                               # ceintures de poutres
        for (xa, xb, za, zb) in ((px - L, px + L, pz - L - 30, pz - L + 30), (px - L, px + L, pz + L - 30, pz + L + 30),
                                 (px - L - 30, px - L + 30, pz - L, pz + L), (px + L - 30, px + L + 30, pz - L, pz + L)):
            z.quads += bloc(xa, xb, y - 70, y - 10, za, zb, PB, dessous=True)
    PL = M("planches")
    # Palier 1 (700) : en L au nord et à l'est, avec un balcon à l'ouest (pour le mât)
    z.quads += bloc(px - 700, px + L, 640, 700, pz - L, pz - L + 300, PL, tex_cote=PB, dessous=True)
    z.quads += bloc(px + L - 300, px + L, 640, 700, pz - L + 300, pz + L, PL, tex_cote=PB, dessous=True)
    # Palier 2 (1300) : à l'ouest
    z.quads += bloc(px - L, px - L + 300, 1240, 1300, pz - L, pz + L, PL, tex_cote=PB, dessous=True)
    # Palier 3 (1900) : au nord et à l'est
    z.quads += bloc(px - L, px + L, 1840, 1900, pz - L, pz - L + 300, PL, tex_cote=PB, dessous=True)
    z.quads += bloc(px + L - 300, px + L, 1840, 1900, pz - L + 300, pz + L, PL, tex_cote=PB, dessous=True)
    # Le sommet (2500) : plancher plein, et le portique de la grande roue
    z.quads += bloc(px - L - 60, px + L + 60, 2440, 2500, pz - L - 60, pz + L + 60, PL, tex_cote=PB, dessous=True)
    for sx in (-1, 1):
        z.quads += bloc(px + sx * 120 - 30, px + sx * 120 + 30, 2500, 3000, pz - 30, pz + 30, PB)
    z.quads += bloc(px - 150, px + 150, 3000, 3060, pz - 40, pz + 40, PB, dessous=True)
    # Montées : mât à l'ouest (palier 1 -> 2), marches suspendues au sud-est (3 -> sommet)
    poteau_mine(z, px - 620, pz - L + 150, 700, 700)
    for k, (dx, dz, y) in enumerate(((L + 220, 300, 2020), (L + 220, 650, 2150), (L - 100, 820, 2280), (L - 450, 820, 2410))):
        z.quads += bloc(px + dx - 90, px + dx + 90, y - 40, y, pz + dz - 90, pz + dz + 90, PL, tex_cote=PB, dessous=True)
    # --- Le camp ------------------------------------------------------------------
    z.quads += cabane(-2100, -1100, 900, 1700)
    z.quads += cabane(1000, 2000, 1300, 2100, porte="N")
    z.quads += cabane(-2100, -1300, 2800, 3500)
    z.quads += cabane(-5800, -4700, 1000, 2000)                              # le dépôt d'outils, derrière le ravin
    # Caisses pour monter sur la première baraque
    z.quads += bloc(-1700, -1500, 0, 380, 1760, 1960, PL, tex_cote=PB)
    z.quads += bloc(-1700, -1500, 0, 200, 1960, 2160, PL, tex_cote=PB)
    # Château d'eau : 4 pieds, une citerne, un mât pour y grimper
    wx, wz = 1700, 3500
    for (sx, sz) in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
        z.quads += bloc(wx + sx * 220 - 30, wx + sx * 220 + 30, 0, 850, wz + sz * 220 - 30, wz + sz * 220 + 30, PB)
    z.quads += prisme(wx, wz, 330, 850, 1250, M("tole"), M("tole"), n=12, dessous=True)
    poteau_mine(z, wx + 420, wz, 0, 1330)
    # Voies ferrées : du camp au chevalement (nord-sud), et vers la carrière (est-ouest)
    z.quads += voie(-1024, -512, -800, 4600, 0, "ns")
    z.quads += voie(-512, 2560, 512, 1024, 0, "eo")
    z.quads += wagonnet_fixe(-768, 2400)
    z.quads += wagonnet_fixe(-768, 300)
    z.quads += wagonnet_fixe(1600, 768, sens="eo", charge="cristal_bleu")
    # --- La carrière : 3 gradins et le fond, reliés par des rampes en spirale
    def rect_k(k):
        i = k * CARR_PAS
        return (QX0 + i, QX1 - i, QZ0 + i, QZ1 - i)
    for k in range(4):                    # le mur sous le bord du rectangle k (de y_(k+1) à y_k)
        x0, x1, z0, z1 = rect_k(k)
        yh, yb = -k * CARR_H, -(k + 1) * CARR_H
        z.quads += rect("z", z0, x0, x1, yb, yh, (0, 0, 1), M("strates"))
        z.quads += rect("z", z1, x0, x1, yb, yh, (0, 0, -1), M("strates"))
        z.quads += rect("x", x0, z0, z1, yb, yh, (1, 0, 0), M("strates"))
        z.quads += rect("x", x1, z0, z1, yb, yh, (-1, 0, 0), M("strates"))
        if k < 3:                         # le gradin k+1 : anneau entre les rectangles k et k+1
            a, b = rect_k(k + 1)[:2], rect_k(k + 1)[2:]
            z.quads += surface_trouee("y", yb, x0, x1, z0, z1, (0, 1, 0), M("gravier"), [(a[0], a[1], b[0], b[1])])
        else:
            z.quads += rect("y", yb, x0, x1, z0, z1, (0, 1, 0), M("gravier"))
    R1, R2, R3 = rect_k(1), rect_k(2), rect_k(3)
    # (rampes pleines jusqu'au gradin du dessous : une rampe mince laissait un vide dessous où
    # Mario se coinçait)
    EPR = CARR_H + 40
    # Chaque rampe part du pied d'un mur et arrive au ras du bord du gradin du dessus (sans fente :
    # un vide de 100 à 300 entre le haut d'une rampe et le gradin faisait tomber ou cogner Mario).
    z.quads += rampe(QX0, R1[0], QZ1 - 1400, QZ1, -400, 0, "z", M("gravier"), M("strates"), epaisseur=EPR)
    z.quads += rampe(R1[0], R1[0] + 1300, R1[2], R2[2], -400, -800, "x", M("gravier"), M("strates"), epaisseur=EPR)
    z.quads += rampe(R3[1], R2[1], R2[2], R2[2] + 1300, -800, -1200, "z", M("gravier"), M("strates"), epaisseur=EPR)
    z.quads += rampe(R3[1] - 1300, R3[1], R3[3] - CARR_PAS, R3[3], -1600, -1200, "x", M("gravier"), M("strates"), epaisseur=EPR)
    # Échafaudage et treuil au bord de la carrière (pièce rouge) ; rochers dans l'arène
    z.quads += bloc(QX0 - 300, QX0 - 60, 0, 500, QZ0 + 600, QZ0 + 840, PB)
    z.quads += bloc(QX0 - 340, QX0 + 120, 500, 560, QZ0 + 560, QZ0 + 880, PL, tex_cote=PB, dessous=True)
    for (bx, bz, r, h) in ((R3[0] + 250, R3[2] + 400, 160, 220), (R3[1] - 260, R3[3] - 900, 180, 260)):
        z.quads += prisme(bx, bz, r, -1600, -1600 + h, M("roche"), M("roche"), n=8)
    # --- Le ravin et son pont de rails --------------------------------------------
    RX0, RX1 = RAVIN
    LAVE_RAVIN = RAVIN_LAVE
    z.quads += rect("x", RX0, Z0, Z1, LAVE_RAVIN, 0, (1, 0, 0), M("roche"))
    z.quads += rect("x", RX1, Z0, Z1, LAVE_RAVIN, 0, (-1, 0, 0), M("roche"))
    z.quads += rect("z", Z0, RX0, RX1, LAVE_RAVIN, 0, (0, 0, 1), M("roche"))
    z.quads += rect("z", Z1, RX0, RX1, LAVE_RAVIN, 0, (0, 0, -1), M("roche"))
    # Au fond, une rivière de lave : on voit que la chute est mortelle, et on ne passe plus à travers
    # le sol (main.lua tue Mario quand il la touche ; elle brûle aussi d'elle-même).
    z.quads += rect("y", LAVE_RAVIN, RX0, RX1, Z0, Z1, (0, 1, 0), TEX["lave"], "SURFACE_BURNING")
    bz = 1792
    z.quads += bloc(RX0, RX1, -60, 0, bz - 300, bz + 300, PL, tex_cote=PB, dessous=True)
    z.quads += voie(RX0 - 100, RX1 + 100, bz - 256, bz + 256, 0, "eo")
    for x in (RX0 + 120, RX1 - 120):                                         # tréteaux
        for zz in (bz - 260, bz + 260):
            z.quads += bloc(x - 30, x + 30, LAVE_RAVIN, -60, zz - 30, zz + 30, PB)
    # La traverse sous le pont (pièce rouge) : assez large pour que l'échelle, qui descend du bord
    # est du ravin, s'y pose (on descend l'échelle, on marche sur la traverse, on remonte)
    # (l'échelle est à 250 du pont et de ses tréteaux, pas collée contre eux)
    z.quads += bloc(RX0 + 90, RX1 - 60, -520, -460, bz - 290, bz + 680, PB, dessous=True)
    poteau_mine(z, RX1 - 120, bz + 560, -460, 460)
    # --- Les terrils (tas de charbon) à l'ouest
    for (tx, tz, r0) in ((-5000, -1600, 900), (-4700, 3900, 700)):
        for k, f in enumerate((1.0, 0.72, 0.46, 0.22)):
            z.quads += prisme(tx, tz, int(r0 * f), k * 200, (k + 1) * 200, M("charbon"), M("charbon"), n=12)

    # --- Objets -------------------------------------------------------------------------
    o += [
        obj("E_MODEL_STAR", px, 2650, pz + 360, "bhvStar", 1 << 24),                       # 1. le sommet du chevalement (devant la roue)
        # 2. le Wagonnet Fou : posé et animé par main.lua (arène : le fond de la carrière, R3)
        obj("MODEL_NONE", 0, 300, 2600, "bhvHiddenRedCoinStar", 5 << 24),           # 5. les pépites rouges
        obj("E_MODEL_WOODEN_SIGNPOST", 450, 0, 5000, "bhvStaticObject", 0, 20),
        obj("E_MODEL_WOODEN_SIGNPOST", ex + 450, 0, Z0 + 500, "bhvStaticObject", 0, 0),
        obj("E_MODEL_WOODEN_SIGNPOST", QX0 - 250, 0, 0, "bhvStaticObject", 0, 270),
        # Ennemis
        obj("E_MODEL_GOOMBA", 700, 0, 3000, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", -300, 0, 2000, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", 1500, 0, 300, "bhvGoomba"),
        obj("E_MODEL_GOOMBA", -5200, 0, 2600, "bhvGoomba"),
        obj("E_MODEL_BLACK_BOBOMB", 1200, 0, 3800, "bhvBobomb"),
        obj("E_MODEL_BLACK_BOBOMB", -1500, 0, -300, "bhvBobomb"),
        obj("E_MODEL_FLYGUY", px + 900, 1600, pz, "bhvFlyGuy"),
        obj("E_MODEL_FLYGUY", px - 900, 2200, pz + 300, "bhvFlyGuy"),
        obj("E_MODEL_WHOMP", QX0 + 150, -400, QZ0 + 2500, "bhvSmallWhomp"),
        obj("E_MODEL_WHOMP", R2[1] + 150, -800, 600, "bhvSmallWhomp"),
        # Bonus
        obj("E_MODEL_1UP", -4700, 860, 3900, "bhv1Up"),
        obj("E_MODEL_BREAKABLE_BOX", 900, 0, 2600, "bhvBreakableBox"),
        obj("E_MODEL_BREAKABLE_BOX", -2400, 0, 300, "bhvBreakableBox"),
    ]
    # Pièces rouges (8)
    for (x, y, zz) in ((-1600, 760, 1300),                    # toit de la première baraque
                       (wx, 1310, wz),                        # citerne du château d'eau
                       (1600, 310, 768),                      # dans le wagonnet de cristaux
                       ((RX0 + RX1) // 2, -400, bz),          # sous le pont du ravin
                       (-5000, 860, -1600),                   # sommet du grand terril
                       (R2[1] + 150, -740, -1500),            # un gradin de la carrière
                       (px - 600, 760, pz - L + 150),         # balcon du chevalement
                       (ex, 640, Z0 + 40)):                   # sur le linteau de l'entrée de la mine
        o.append(obj("E_MODEL_RED_COIN", x, y, zz, "bhvRedCoin"))
    # Pièces jaunes
    for zc in range(5000, 1000, -500):
        pieces.append((0, 60, zc))
    for k in range(0, 8, 2):                                  # couronne autour du puits (4)
        a = k * math.pi / 4
        pieces.append((int(px + 700 * math.cos(a)), 60, int(pz + 700 * math.sin(a))))
    for (x, y, zz) in ((px + L - 150, 760, pz), (px - L + 150, 1360, pz), (px, 1960, pz - L + 150),
                       (px + L + 220, 2080, pz + 300), (px + L - 100, 2340, pz + 820)):
        pieces.append((x, y, zz))
    for k in range(6):                                        # le long des rampes de la carrière
        f = (k + 0.5) / 6
        pieces.append((QX0 + 150, int(-400 * f) + 60, QZ1 - 200 - int(1200 * f)))
        pieces.append((R1[0] + 100 + int(1200 * f), int(-400 - 400 * f) + 60, R1[2] + 150))
        pieces.append((R3[1] + 150, int(-800 - 400 * f) + 60, R2[2] + 300 + int(1200 * f)))
        pieces.append((R3[0] + 1300 - int(1200 * f), int(-1200 - 400 * f) + 60, R3[3] - 150))
    for x in range(RX0 - 500, RX1 + 600, 500):                # sur le pont (une sur deux : ~150 pièces en tout)
        pieces.append((x, 60, bz))
    for (tx, tz, r0) in ((-5000, -1600, 900), (-4700, 3900, 700)):
        for k in range(4):
            a = k * math.pi / 2
            pieces.append((int(tx + 0.6 * r0 * math.cos(a)), 460, int(tz + 0.6 * r0 * math.sin(a))))
    for (x, y, zz) in pieces:
        o.append(obj("E_MODEL_YELLOW_COIN", x, y, zz, "bhvYellowCoin"))
    return z


def poteau_mine(zone, x, z, y0, hauteur):
    """Échelle de bois où Mario peut grimper (comme un mât) : dessin seul, la prise est un objet."""
    for q in bloc(x - 30, x + 30, y0, y0 + hauteur, z - 30, z + 30, M("poutre")):
        q.solide = False
        zone.quads.append(q)
    zone.objets.append(obj("MODEL_NONE", x, y0, z, "bhvPoleGrabbing", (hauteur // 10) << 16))


# Les galeries (zone 2)
FOURNEAU = (6700, -1700, 600)                # le haut fourneau : x, z, rayon (sommet à 300)
FOURNEAU_MARCHES = 9


def marche_fourneau(k):
    """La k-ième marche autour du haut fourneau : elle part du quai (nord, z < -2200) et tourne
    vers l'ouest puis le sud ; 180 de montée par marche, la dernière à 140 sous le sommet."""
    hx, hz, hr = FOURNEAU
    a = -math.pi / 2 - 0.25 - k * 0.5
    r = hr + 140
    return int(hx + r * math.cos(a)), int(hz + r * math.sin(a)), -1260 + 180 * k


CAVERNE = (-3600, 3600, -2600, 3600)        # la Grande Caverne (sol à 0, plafond à 2 600)
GOUFFRE = (200, 1400)                        # z du gouffre qui la coupe d'est en ouest
GOUFFRE_LAVE = -1500                         # la lave au fond du gouffre
MUR_FISSURE = (-2300, -2600)                 # le mur fissuré (main.lua y pose l'objet qui saute)
CRISTAUX_CHANTANTS = [(3350, 900, -1800), (-6300, 150, -1200), (800, -400, 320), (7200, -1400, 300), (-600, 450, -1500)]
CAGES_MINE = [(700, 40, -1300, 700), (600, 0, -3150, 2000)]   # zone 1 puis zone 2 : x, y bas, z, y haut


EP_PASSAGE = 200       # épaisseur de roche entre deux salles des galeries (le passage est un vrai tunnel)


def tunnel(axe, a, b, c, l, base, h, tm, ts):
    """Le revêtement d'un passage percé dans un mur épais : tunnel le long de `axe` ("x" ou "z")
    entre les plans a et b, centré en c (sur l'autre axe horizontal), large de l, haut de h. Une
    seule texture pour les parois et le plafond (tm), le sol en ts."""
    a, b = min(a, b), max(a, b)
    c0, c1 = c - l // 2, c + l // 2
    if axe == "x":
        return (rect("z", c0, a, b, base, base + h, (0, 0, 1), tm) + rect("z", c1, a, b, base, base + h, (0, 0, -1), tm)
                + rect("y", base, a, b, c0, c1, (0, 1, 0), ts) + rect("y", base + h, a, b, c0, c1, (0, -1, 0), tm))
    return (rect("x", c0, a, b, base, base + h, (1, 0, 0), tm) + rect("x", c1, a, b, base, base + h, (-1, 0, 0), tm)
            + rect("y", base, c0, c1, a, b, (0, 1, 0), ts) + rect("y", base + h, c0, c1, a, b, (0, -1, 0), tm))


def galeries_mine():
    """Les galeries sous la montagne (zone 2) : tunnel d'entrée, Grande Caverne et son gouffre,
    lac de cristal, géode secrète, fonderie dans la lave, fond du puits."""
    g = Zone(2, spawn=(0, 0, 5800, 180), noeud_test=0x0A, warps_defaut=False, musique="SEQ_LEVEL_UNDERGROUND",
             terrain="TERRAIN_STONE", ambiante=(0x58, 0x56, 0x64), diffuse=(0xD8, 0xD4, 0xE8))
    sortie_vers_tableau(g, 0x36, 0x37)
    g.quads += vide_mortel(-7900, 7900, -7900, 7900, y=-4500)
    o = g.objets
    pieces = []
    RO, RS, PB, PL = M("roche"), M("roche_sombre"), M("poutre"), M("planches")
    mine = numero("LEVEL_MINE")
    g.warps += ["WARP_NODE(0x21, %s, 0x02, 0x21, WARP_NO_CHECKPOINT)," % mine,
                "WARP_NODE(0x22, %s, 0x01, 0x22, WARP_NO_CHECKPOINT)," % mine,
                "WARP_NODE(0x20, %s, 0x02, 0x20, WARP_NO_CHECKPOINT)," % mine,
                "WARP_NODE(0x23, %s, 0x01, 0x23, WARP_NO_CHECKPOINT)," % mine]

    # --- Le tunnel d'entrée (sud), boisé, avec ses rails ----------------------------
    g.quads += piece(-300, 300, 0, 600, 3600 + EP_PASSAGE, 6400, ouvertures=[("N", 0, 0, 600, 600, 0)],
                     tex_sol=M("gravier"), tex_mur=RO, tex_plafond=RO)
    g.quads += tunnel("z", 3600, 3600 + EP_PASSAGE, 0, 600, 0, 600, RO, M("gravier"))
    g.quads.append(Quad([(-300, 0, 6390), (300, 0, 6390), (300, 600, 6390), (-300, 600, 6390)], (0, 0, -1), RO,
                        solide=False, sombre=True))
    g.quads += voie(-256, 256, 3600, 6400, 0, "ns")
    for zf in range(3800, 6400, 400):
        g.quads += bloc(-300, -250, 0, 600, zf - 30, zf + 30, PB) + bloc(250, 300, 0, 600, zf - 30, zf + 30, PB)
        g.quads += bloc(-300, 300, 540, 600, zf - 30, zf + 30, PB, dessous=True)
    o.append(obj("MODEL_NONE", 0, 0, 6250, "bhvWarp", (15 << 24) | (0x22 << 16)))
    o.append(obj("MODEL_NONE", 0, 0, 5800, "bhvInstantActiveWarp", 0x21 << 16, 180))

    # --- La Grande Caverne ------------------------------------------------------------
    X0, X1, Z0, Z1 = CAVERNE
    G0, G1 = GOUFFRE
    g.quads += piece(X0, X1, 0, 2600, Z0, Z1, sol=False, tex_mur=RO, tex_plafond=RS,
                     ouvertures=[("S", 0, 0, 600, 600, 0), ("O", 2600, 0, 900, 700, 0), ("E", 2600, 0, 900, 700, 0),
                                 ("N", 0, 0, 800, 700, 0), ("N", MUR_FISSURE[0], 0, 600, 600, 0)])
    g.quads += rect("y", 0, X0, X1, G1, Z1, (0, 1, 0), M("gravier"))
    g.quads += rect("y", 0, X0, X1, Z0, G0, (0, 1, 0), M("gravier"))
    # Le gouffre : parois jusqu'à -3 000 (sous le sol seulement : au-dessus, c'est le mur de la caverne,
    # deux murs au même endroit clignoteraient). Le fond est un décor : on tombe, on meurt.
    LG = GOUFFRE_LAVE
    g.quads += rect("z", G0, X0, X1, LG, 0, (0, 0, 1), RS) + rect("z", G1, X0, X1, LG, 0, (0, 0, -1), RS)
    g.quads += rect("x", X0, G0, G1, LG, 0, (1, 0, 0), RS) + rect("x", X1, G0, G1, LG, 0, (-1, 0, 0), RS)
    # au fond, de la lave (main.lua tue Mario qui la touche) : on voit que la chute est mortelle
    g.quads += rect("y", LG, X0, X1, G0, G1, (0, 1, 0), TEX["lave"], "SURFACE_BURNING")
    # L'interrupteur des pièces bleues : en haut d'une pile de caisses, à la sortie du tunnel
    for (xa, xb, za, zb, h) in ((1950, 2350, 3000, 3400, 300), (1950, 2350, 2700, 3000, 150)):
        g.quads += bloc(xa, xb, 0, h, za, zb, PL, tex_cote=PB)
    o.append(obj("E_MODEL_BLUE_COIN_SWITCH", 2150, 300, 3200, "bhvBlueCoinSwitch"))
    # Le pont de rails, cassé au milieu, sur ses tréteaux
    for (za, zb) in ((G0, 700), (900, G1)):
        g.quads += bloc(-2048, -1536, -80, 0, za, zb, PL, tex_cote=PB, dessous=True)
        g.quads += voie(-2048, -1536, za, zb, 0, "ns")
    for zz in (450, 1150):
        for x in (-2000, -1584):
            g.quads += bloc(x - 30, x + 30, GOUFFRE_LAVE, -80, zz - 30, zz + 30, PB)
    # Corniche dans le gouffre (cristal chantant) et échelle pour remonter
    g.quads += bloc(500, 1100, -460, -400, G0, G0 + 240, RO, dessous=True)
    poteau_mine(g, 1000, G0 + 190, -400, 430)
    # Échafaudages contre la paroi est (cristal chantant en haut)
    for (za, zb, h) in ((-800, -400, 300), (-1400, -1000, 600), (-2000, -1600, 900)):
        g.quads += bloc(3100, X1, h - 60, h, za, zb, PL, tex_cote=PB, dessous=True)
        for (x, zz) in ((3130, za + 30), (3130, zb - 30)):
            g.quads += bloc(x - 25, x + 25, 0, h - 60, zz - 25, zz + 25, PB)
    # La colonne de cristal (cristal chantant au sommet)
    g.quads += prisme(-600, -1500, 220, 0, 450, M("cristal_bleu"), M("cristal_bleu"), n=6)
    # Grappes de cristaux le long des parois
    for k, (cx, cz, tex) in enumerate(((-3300, 3300, "cristal_bleu"), (3300, 3300, "cristal_rose"), (-3300, -2300, "cristal_vert"),
                                       (2600, -2300, "cristal_bleu"), (-3300, 1700, "cristal_rose"), (3300, 1700, "cristal_vert"),
                                       (-1000, -2300, "cristal_rose"), (1500, 3300, "cristal_bleu"), (-1500, 3300, "cristal_vert"))):
        g.quads += amas_cristaux(cx, cz, 0, M(tex), 1.2, graine=k)
    # Le mur fissuré (objet de main.lua) et la géode du filon secret, derrière
    gx, gz = MUR_FISSURE
    g.quads += piece(gx - 600, gx + 600, 0, 900, gz - 1200 - EP_PASSAGE, gz - EP_PASSAGE, ouvertures=[("S", gx, 0, 600, 600, 0)],
                     tex_sol=M("filon"), tex_mur=M("cristal_rose"), tex_plafond=M("cristal_bleu"))
    g.quads += tunnel("z", gz - EP_PASSAGE, gz, gx, 600, 0, 600, RO, M("gravier"))
    for k, (dx, dz, tex) in enumerate(((-450, -1050, "cristal_bleu"), (450, -1050, "cristal_vert"), (-450, -400, "cristal_vert"),
                                       (450, -400, "cristal_bleu"))):
        g.quads += amas_cristaux(gx + dx, gz + dz, 0, M(tex), 0.9, graine=20 + k)
    g.quads += bloc(gx - 160, gx + 160, 0, 120, gz - 860, gz - 540, M("filon"))

    # --- Le lac de cristal (ouest) ---------------------------------------------------
    LX0 = -7200
    LX1 = X0 - EP_PASSAGE                     # entre le lac et la caverne : un mur de roche épais
    g.quads += piece(LX0, LX1, -1000, 1800, Z0, Z1, ouvertures=[("E", 2600, 0, 900, 700, 0)],
                     tex_sol=RS, tex_mur=RO, tex_plafond=RS)
    g.quads += tunnel("x", LX1, X0, 2600, 900, 0, 700, RO, M("gravier"))
    g.quads += bloc(-4600, LX1, -1000, 0, 1000, Z1, M("gravier"), tex_cote=RO)          # la rive
    for ny in (1, -1):
        for (za, zb) in ((Z0, 500), (500, Z1)):
            g.quads.append(Quad([(LX0, -100, za), (LX1, -100, za), (LX1, -100, zb), (LX0, -100, zb)], (0, ny, 0),
                                TEX["eau"], solide=False, transparent=True))
    g.eaux.append((LX0, Z0, LX1, Z1, -100))
    iles = [(-5000, 1800, 350, 0), (-5800, 900, 300, 60), (-5300, -200, 300, 120), (-6300, -1200, 350, 150),
            (-4600, -1600, 280, 80), (-6500, 2300, 300, 40)]
    for k, (ix, iz, r, h) in enumerate(iles):
        g.quads += prisme(ix, iz, r, -1000, h, M("gravier"), RO, n=10)
        if k in (1, 3, 5):
            g.quads += amas_cristaux(ix + r // 3, iz - r // 3, h, M(("cristal_bleu", "cristal_rose", "cristal_vert")[k // 2]),
                                     0.6, graine=30 + k)
    for (cx, cz, tex) in ((-6700, 3100, "cristal_bleu"), (-4300, -2200, "cristal_rose"), (-6900, 100, "cristal_vert"),
                          (-6000, -2200, "cristal_bleu")):
        g.quads += prisme(cx, cz, 160, -1000, 1800, M(tex), M(tex), n=6)            # colonnes de cristal

    # --- La fonderie (est, en contrebas) ---------------------------------------------
    FX1 = 7600
    FX0 = X1 + EP_PASSAGE                     # entre la caverne et la fonderie : un mur de roche épais
    g.quads += piece(FX0, FX1, -1500, 1400, Z0, Z1, ouvertures=[("O", 2600, 0, 900, 700, 0)],
                     tex_sol=TEX["lave"], surface_sol="SURFACE_BURNING", tex_mur=RS, tex_plafond=RO)
    g.quads += tunnel("x", X1, FX0, 2600, 900, 0, 700, RO, M("gravier"))
    TO, BF = M("tole"), M("brique_four")
    g.quads += bloc(FX0, 4400, -1500, 0, 1800, 3400, TO, tex_cote=BF)                 # balcon d'arrivée
    # rampe le long du mur sud : pleine jusqu'à la lave (une rampe mince, Mario passait dessous)
    g.quads += rampe(4400, 7000, 3000, 3400, 0, -1400, "x", TO, BF, epaisseur=1560)
    g.quads += bloc(6400, FX1, -1500, -1400, 1800, Z1, RS)                            # quai du bas
    g.quads += bloc(6000, 7400, -1500, -1400, -300, 500, RS)                          # île 1
    g.quads += bloc(4400, 6000, -1500, -1400, -100, 100, RS)                          # passage étroit (Thwomps)
    g.quads += bloc(3800, 4400, -1500, -1400, -900, 300, RS)                          # île 2
    g.quads += bloc(3800, FX1, -1500, -1400, Z0, -2200, RS)                           # quai du haut fourneau
    # Le haut fourneau, et ses marches tout autour
    hx, hz, hr = FOURNEAU
    g.quads += prisme(hx, hz, hr, -1500, 300, BF, BF, n=12)
    # les marches en spirale : la première est sur le quai (au nord), au pied du fourneau ; ce sont
    # des colonnes de briques pleines (de la lave jusqu'à la marche), collées au fourneau
    for k in range(FOURNEAU_MARCHES):
        sx, sz, y = marche_fourneau(k)
        g.quads += prisme(sx, sz, 165, -1500, y, TO, BF, n=8)
    for (x, z_) in ((4100, -2400), (5000, 1000)):
        g.quads += amas_cristaux(x, z_, -1400 if z_ < 0 else -1500, M("cristal_rose"), 0.8, graine=40)

    # --- Le fond du puits (nord) -------------------------------------------------------
    # Le bassin est bien plus bas que les galeries (eau à -1 300) : qui tombe dans le puits doit
    # remonter par les marches de bois du mur ouest jusqu'au quai (y = 0), où sont la cage et la
    # sortie vers la caverne.
    PUITS_EAU = -1300
    PZ1 = Z0 - EP_PASSAGE                     # entre le puits et la caverne : un mur de roche épais
    g.quads += piece(-900, 900, -2200, 2600, -4400, PZ1, ouvertures=[("S", 0, 0, 800, 700, 0), ("E", -3550, 2000, 300, 350, 400)],
                     tex_sol=RS, tex_mur=RS, tex_plafond=RS)
    g.quads += tunnel("z", PZ1, Z0, 0, 800, 0, 700, RO, M("gravier"))
    g.quads.append(Quad([(-300, 2598, -3900), (300, 2598, -3900), (300, 2598, -3300), (-300, 2598, -3300)], (0, -1, 0), RS,
                        solide=False, sombre=True))                                   # l'ouverture du puits, là-haut
    g.quads += bloc(-900, 900, -2200, 0, -3000, PZ1, M("gravier"), tex_cote=RS)      # le quai
    g.quads += bloc(-900, 900, -2200, PUITS_EAU + 100, -4400, -4150, M("gravier"), tex_cote=RS)   # la margelle du fond
    for k in range(5):                                       # les marches du mur ouest, jointives,
        za = -4100 + 220 * k                                 # la dernière collée au quai (z = -3000)
        g.quads += bloc(-900, -560, -2200, -1000 + 200 * k, za, za + 220, PL, tex_cote=PB)
        pieces.append((-730, -1000 + 200 * k + 40, za + 110))
    for ny in (1, -1):
        g.quads.append(Quad([(-900, PUITS_EAU, -4400), (900, PUITS_EAU, -4400), (900, PUITS_EAU, -3000), (-900, PUITS_EAU, -3000)],
                            (0, ny, 0), TEX["eau"], solide=False, transparent=True))
    g.eaux.append((-900, -4400, 900, -3000, PUITS_EAU))
    g.quads += bloc(300, 900, 1940, 2000, -3800, -3300, PL, tex_cote=PB, dessous=True)  # palier du haut (cage)
    o.append(obj("MODEL_NONE", 1200, 2000, -3550, "bhvWarp", (15 << 24) | (0x23 << 16)))
    o.append(obj("MODEL_NONE", 0, 2200, -3700, "bhvSpinAirborneWarp", 0x20 << 16, 180))

    # --- Objets --------------------------------------------------------------------------
    o += [
        obj("E_MODEL_STAR", gx, 250, gz - 700, "bhvStar", 6 << 24),                 # 6. le filon secret
        obj("E_MODEL_STAR", hx, 450, hz, "bhvStar", 4 << 24),                       # 4. le haut fourneau
        obj("MODEL_NONE", -5300, 350, -200, "bhvHiddenStar", 3 << 24),              # 3. les cristaux chantants
        obj("E_MODEL_WOODEN_SIGNPOST", 400, 0, 3300, "bhvStaticObject", 0, 20),
        obj("E_MODEL_WOODEN_SIGNPOST", gx + 650, 0, gz + 300, "bhvStaticObject", 0, 0),
        obj("E_MODEL_WOODEN_SIGNPOST", 4200, 0, 2500, "bhvStaticObject", 0, 270),
        # Ennemis
        obj("E_MODEL_SCUTTLEBUG", -4100, 0, 1600, "bhvScuttlebug"),
        obj("E_MODEL_SCUTTLEBUG", -4200, 0, 3000, "bhvScuttlebug"),
        obj("E_MODEL_SCUTTLEBUG", 1800, 0, -1200, "bhvScuttlebug"),
        obj("E_MODEL_BLACK_BOBOMB", -1500, 0, -1800, "bhvBobomb"),
        obj("E_MODEL_BLACK_BOBOMB", -1100, 0, -2200, "bhvBobomb"),
        obj("E_MODEL_BLACK_BOBOMB", -2900, 0, -1400, "bhvBobomb"),
        obj("E_MODEL_THWOMP", 5500, -900, 0, "bhvThwomp"),
        obj("E_MODEL_THWOMP", 4900, -900, 0, "bhvThwomp"),
        obj("E_MODEL_BULLY", 6500, -1400, 100, "bhvSmallBully"),
        obj("E_MODEL_BULLY", 5200, -1400, -2400, "bhvSmallBully"),
        obj("MODEL_NONE", 5200, -1380, -400, "bhvFlamethrower", 0, 0),
        obj("MODEL_NONE", 6900, -1380, 2400, "bhvFlamethrower", 0, 270),
        obj("E_MODEL_1UP", -6500, 120, 2300, "bhv1Up"),
    ]
    # Les chauves-souris dorment accrochées sous des rochers qui pendent du plafond (pas en l'air) :
    # assez bas pour qu'elles voient Mario (elles plongent à moins de 1 500)
    for (x, zz, plafond, bas) in ((-1000, 2400, 2600, 1300), (1500, -1000, 2600, 1350), (-200, -400, 2600, 1300),
                                  (-5600, 1000, 1800, 1150)):
        g.quads += prisme(x, zz, 170, bas, plafond, RO, RO, n=8, dessous=True)
        o.append(obj("E_MODEL_SWOOP", x, bas - 10, zz, "bhvSwoop"))
    for (x, y, zz) in CRISTAUX_CHANTANTS:                     # les cristaux chantants (secrets du jeu)
        o.append(obj("MODEL_NONE", x, y + 20, zz, "bhvHiddenStarTrigger"))
    for (x, y, zz) in CRISTAUX_CHANTANTS[1:4]:
        g.quads += amas_cristaux(x + 150, zz + 120, y, M("cristal_vert"), 0.5, graine=50 + int(x), solide=False)
    for k in range(6):                                        # pièces bleues (interrupteur des caisses)
        o.append(obj("E_MODEL_BLUE_COIN", -2400 + 400 * k, 60, 2400, "bhvHiddenBlueCoin"))
    # Pièces jaunes
    for zc in range(5600, 3700, -400):
        pieces.append((0, 60, zc))
    for x in range(-2800, 2900, 700):
        pieces.append((x, 60, -800))
    for zz in (300, 500, 1100, 1300):                         # sur le pont
        pieces.append((-1792, 60, zz))
    for (za, h) in ((-600, 300), (-1200, 600), (-1800, 900)):  # échafaudages
        pieces.append((3350, h + 60, za))
    for (ix, iz, r, h) in iles:
        pieces.append((ix, h + 60, iz))
    for x in range(4600, 6900, 500):                          # rampe de la fonderie
        pieces.append((x, int(-1400 * (x - 4400) / 2600) + 60, 3200))
    for x in (4600, 5200, 5800):                              # passage étroit
        pieces.append((x, -1340, 0))
    for k in range(FOURNEAU_MARCHES):                         # marches du haut fourneau
        sx, sz, y = marche_fourneau(k)
        pieces.append((sx, y + 60, sz))
    for k in range(8):                                        # géode
        a = k * math.pi / 4
        pieces.append((int(gx + 300 * math.cos(a)), 60, int(gz - 700 + 300 * math.sin(a))))
    # Une pièce posée au sol sur chaque cristal chantant (elle signale le secret), sauf s'il y a déjà
    # une pièce tout près (jaune, rouge ou bleue)
    deja = list(pieces)
    for t in o:
        mo = re.search(r"OBJECT\((E_MODEL_\w*COIN\w*),\s*(-?\d+),\s*(-?\d+),\s*(-?\d+)", t)
        if mo:
            deja.append((int(mo.group(2)), int(mo.group(3)), int(mo.group(4))))
    for (x, y, zz) in CRISTAUX_CHANTANTS:
        if not any(abs(px - x) < 350 and abs(pz - zz) < 350 and abs(py - y) < 300 for (px, py, pz) in deja):
            pieces.append((x, y + 60, zz))
    for (x, y, zz) in pieces:
        o.append(obj("E_MODEL_YELLOW_COIN", x, y, zz, "bhvYellowCoin"))
    return g


def mine():
    """La Mine de Cristal (voir docs/mine_conception.md) : 6 missions (étoiles n°1 à 6 du cours
    « Bowser dans la lave », qu'aucune étoile du jeu n'utilise) et 100 pièces (main.lua)."""
    ecrire_niveau("mine", "LEVEL_MINE", [carreau_mine(), galeries_mine()])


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
    modele, opaque, transp, decal = _listes_affichage(nom, quads, (0x80, 0x80, 0x80), (0xFF, 0xFF, 0xFF))
    opaque = opaque + decal
    utilisees = sorted({q.texture for q in quads if q.visible and q.texture in TEXTURES_ACTEURS})
    modele[:0] = ["Texture %s[] = {\n#include \"actors/%s/%s.inc.c\"\n};\n" % ((t,) + TEXTURES_ACTEURS[t][:2])
                  for t in utilisees]
    revert = ["\tgsDPPipeSync(),", "\tgsSPTexture(65535, 65535, 0, 0, 0),",
              "\tgsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),",
              "\tgsDPSetEnvColor(255, 255, 255, 255),", "\tgsSPEndDisplayList(),"]
    listes = []
    if opaque:
        modele.append("Gfx %s_dl[] = {\n%s\n};\n" % (nom, "\n".join(opaque + revert)))
        listes.append("\t\tGEO_DISPLAY_LIST(LAYER_OPAQUE, %s_dl),\n" % nom)
    if _listes_affichage.decoupe:   # une texture à trous (l'emblème du hall), dessinée par-dessus
        modele.append("Gfx %s_dl_decoupe[] = {\n%s\n};\n" % (nom, "\n".join(_listes_affichage.decoupe + revert)))
        listes.append("\t\tGEO_DISPLAY_LIST(LAYER_ALPHA, %s_dl_decoupe),\n" % nom)
    if transp:        # un acteur semi-transparent (l'eau des égouts qui monte et descend)
        modele.append("Gfx %s_dl_eau[] = {\n%s\n};\n" % (nom, "\n".join(transp + revert)))
        listes.append("\t\tGEO_DISPLAY_LIST(LAYER_TRANSPARENT, %s_dl_eau),\n" % nom)
    _ecrire(os.path.join(dossier, "model.inc.c"), "\n".join(modele))
    _ecrire(os.path.join(dossier, "geo.inc.c"),
            "const GeoLayout %s_geo[] = {\n\tGEO_CULLING_RADIUS(%d),\n\tGEO_OPEN_NODE(),\n%s"
            "\tGEO_CLOSE_NODE(),\n\tGEO_END(),\n};\n" % (nom, rayon, "".join(listes)))
    index, verts, tris = {}, [], []
    for q in quads:
        if not q.solide:
            continue
        a_, b_, c_, d_ = q.ordonnes()
        for t in ((a_, b_, c_), (a_, c_, d_)):
            t = _ordre_moteur(t)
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


def acteurs_mine():
    """Les objets mobiles de la Mine de Cristal (posés et animés par main.lua)."""
    # La cage d'ascenseur : plancher de tôle, quatre montants, un toit (sans collision)
    q = bloc(-150, 150, -40, 0, -150, 150, "act_cage_tole", dessous=True)
    for (sx, sz) in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
        for qq in bloc(sx * 135 - 15, sx * 135 + 15, 0, 320, sz * 135 - 15, sz * 135 + 15, "act_cage_poutre"):
            qq.solide = False
            q.append(qq)
    for qq in bloc(-160, 160, 320, 340, -160, 160, "act_cage_tole", dessous=True):
        qq.solide = False
        q.append(qq)
    ecrire_acteur("cage_mine", q, rayon=500)
    # Le wagonnet (on se tient sur son chargement de charbon) : il roule selon z
    q = bloc(-110, 110, -200, 0, -160, 160, "act_wag_charbon", tex_cote="act_wag_tole", dessous=True)
    for (sx, sz) in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
        for qq in bloc(sx * 90 - 20, sx * 90 + 20, -270, -190, sz * 110 - 35, sz * 110 + 35, "act_wag_charbon"):
            qq.solide = False
            q.append(qq)
    ecrire_acteur("wagonnet", q, rayon=500)
    # La grande roue de la poulie (décor, elle tourne autour de l'axe x)
    q = []
    n, R, r = 16, 260, 215
    for i in range(n):
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        pts = lambda rr, a: (0, int(rr * math.sin(a)), int(rr * math.cos(a)))
        for x in (-22, 22):
            p = [pts(R, a0), pts(R, a1), pts(r, a1), pts(r, a0)]
            q += _deux_faces([(x, c[1], c[2]) for c in p], "act_roue_tole", (1, 0, 0))
        for (rr, sens) in ((R, 1), (r, -1)):
            p0, p1 = pts(rr, a0), pts(rr, a1)
            q += _deux_faces([(-22, p0[1], p0[2]), (22, p0[1], p0[2]), (22, p1[1], p1[2]), (-22, p1[1], p1[2])], "act_roue_tole",
                             (0, sens * math.sin((a0 + a1) / 2), sens * math.cos((a0 + a1) / 2)))
    for k in range(4):
        a = k * math.pi / 4
        c, s_ = math.cos(a), math.sin(a)
        for (dx, v) in ((-12, (-1, 0, 0)), (12, (1, 0, 0))):
            q += _deux_faces([(dx, int(-r * s_ - 14 * c), int(-r * c + 14 * s_)), (dx, int(r * s_ - 14 * c), int(r * c + 14 * s_)),
                              (dx, int(r * s_ + 14 * c), int(r * c - 14 * s_)), (dx, int(-r * s_ + 14 * c), int(-r * c - 14 * s_))],
                             "act_roue_poutre", v)
    for qq in q:
        qq.solide = False
    ecrire_acteur("roue_poulie", q, rayon=600)
    # Le Wagonnet Fou, le boss de la carrière (main.lua) : un gros wagonnet de tôle qui charge.
    # L'avant regarde +z. On le bat en pilonnant son chargement de cristal (le dessus, à 290).
    T, P, C, K = "act_fou_tole", "act_fou_poutre", "act_fou_cristal", "act_fou_charbon"
    q = bloc(-170, 170, 40, 220, -260, 260, K, tex_cote=T, dessous=True)              # la caisse
    q += bloc(-120, 120, 220, 290, -190, 190, C, dessous=False)                      # le chargement de cristal
    for (sx, sz) in ((-1, -1), (-1, 1), (1, -1), (1, 1)):                           # les roues (décor)
        for qq in bloc(sx * 185 - 25, sx * 185 + 25, 0, 110, sz * 170 - 55, sz * 170 + 55, P):
            qq.solide = False
            q.append(qq)
    for qq in bloc(-190, 190, 70, 140, 260, 300, P, dessous=True):                   # le pare-chocs
        qq.solide = False
        q.append(qq)
    for x in (-110, 60):                                                             # les yeux (lanternes)
        for qq in bloc(x, x + 50, 160, 205, 260, 275, C):
            qq.solide = False
            q.append(qq)
    for x in (-130, 40):                                                             # sourcils de colère
        for qq in _deux_faces([(x, 215, 276), (x + 90, 200, 276), (x + 90, 212, 276), (x, 227, 276)], P, (0, 0, 1)):
            qq.solide = False
            q.append(qq)
    ecrire_acteur("wagon_fou", q, rayon=700)
    # Le mur fissuré, qui saute quand une Bob-omb explose contre lui
    ecrire_acteur("mur_fissure", bloc(-300, 300, 0, 600, -60, 60, "act_fissure", dessous=True), rayon=700)


def _copier_textures_acteur(nom, fichiers):
    import shutil
    dossier = os.path.join(DOSSIER_MOD, "actors", nom)
    os.makedirs(dossier, exist_ok=True)
    for src in fichiers:
        shutil.copyfile(os.path.join(DOSSIER_MOD, src), os.path.join(dossier, os.path.basename(src)))


def _peindre_plaque(n):
    """Une plaque de porte : une étoile dorée et le nombre d'étoiles qu'il faut (64 x 32)."""
    from PIL import Image, ImageDraw, ImageFont
    im = Image.new("RGBA", (64, 32), (40, 34, 70, 255))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 63, 31), outline=(214, 170, 60, 255), width=2)
    cx, cy, r1, r2 = 15, 16, 11, 4.6
    pts = []
    for k in range(10):
        r = r1 if k % 2 == 0 else r2
        a = -math.pi / 2 + k * math.pi / 5
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    d.polygon(pts, fill=(255, 214, 60, 255), outline=(150, 100, 20, 255))
    police = ImageFont.load_default(size=21)
    texte = str(n)
    l, t, r, b = d.textbbox((0, 0), texte, font=police)
    x, y = 45 - (r - l) / 2 - l, 16 - (b - t) / 2 - t
    d.text((x + 1, y + 1), texte, font=police, fill=(20, 14, 30, 255))
    d.text((x, y), texte, font=police, fill=(255, 236, 160, 255))
    dossier = os.path.join(DOSSIER_MOD, "actors", "plaque_%d" % n)
    os.makedirs(dossier, exist_ok=True)
    im.save(os.path.join(dossier, "plaque_%d.rgba16.png" % n))


# L'emblème du sol du hall (castle_inside, zone 1) : 4 carrés de 266 autour de (-1023, 717), à
# y = -50, en texture inside_castle_seg7_texture_07000800 (32 x 32, un quart d'emblème, en miroir).
# Dessous, le dallage du hall : inside_09004000, plaqué comme dans le jeu.
EMBLEME = (-1023, -50, 717)
EMBLEME_R = 266
TEX_EMBLEME = "inside_castle_seg7_texture_07000800"
TEX_DALLAGE_HALL = "inside_09004000"


def _uv_dallage_hall(x, z):
    # (mêmes coordonnées de texture que le sol du jeu sous l'emblème)
    return (round(-1052 + (x + 1433) * 4086 / 820), round(2522 + (z - 307) * 4088 / 819))


def _battant_embleme(sens):
    """Un battant (la moitié gauche, sens = 1, ou droite, sens = -1 de l'emblème), charnière à
    l'origine sur le bord extérieur, à plat ; coordonnées de texture prises à sa place dans le hall."""
    cx, _, cz = EMBLEME
    R = EMBLEME_R
    hx = cx - sens * R                  # la charnière, dans le hall
    q = []
    xs = sorted((0, sens * R))
    # le dallage dessous
    coins = [(xs[0], 0, -R), (xs[1], 0, -R), (xs[1], 0, R), (xs[0], 0, R)]
    q.append(Quad(coins, (0, 1, 0), TEX_DALLAGE_HALL, solide=False,
                  uv=[_uv_dallage_hall(hx + c[0], cz + c[2]) for c in coins]))
    # l'emblème : deux quarts (au nord et au sud du centre), en miroir comme dans le jeu
    for z0, z1 in ((-R, 0), (0, R)):
        coins = [(xs[0], 2, z0), (xs[1], 2, z0), (xs[1], 2, z1), (xs[0], 2, z1)]
        uv = []
        for c in coins:
            dx, dz = abs(hx + c[0] - cx), abs(c[2])
            uv.append((round(990 * (1 - dx / R)), round(990 * (1 - dz / R))))
        e = Quad(coins, (0, 1, 0), TEX_EMBLEME, solide=False, uv=uv)
        e.decoupe = True
        q.append(e)
    return q


def acteurs_cachot():
    """La trappe de l'emblème du hall (deux battants qui s'ouvrent vers le haut, et le trou noir),
    le coffre du cachot et son couvercle, les plaques des portes à étoiles (cachot.lua, main.lua)."""
    _copier_textures_acteur("trou_hall", ["levels/galerie/c_dalles.rgba16.png"])
    _copier_textures_acteur("coffre", ["levels/galerie/c_planches.rgba16.png", "levels/route/r_or.rgba16.png"])
    _copier_textures_acteur("couvercle", ["levels/galerie/c_planches.rgba16.png", "levels/route/r_or.rgba16.png"])
    # Les deux battants : exactement l'emblème du sol du hall (texture du jeu, par son nom : rien
    # n'est copié de la ROM) sur le dallage du hall. Chacun a sa charnière à l'origine, sur le bord
    # extérieur de l'emblème ; le battant gauche va vers +x, le droit vers -x (cachot.lua les
    # replie vers leur charnière : ils basculent dans le trou).
    for nom, sens in (("trappe_hall_g", 1), ("trappe_hall_d", -1)):
        ecrire_acteur(nom, _battant_embleme(sens), rayon=600)
    trou = [Quad([(-EMBLEME_R, 0, -EMBLEME_R), (-EMBLEME_R, 0, EMBLEME_R), (EMBLEME_R, 0, EMBLEME_R),
                  (EMBLEME_R, 0, -EMBLEME_R)], (0, 1, 0), "act_trappe_dalles", sombre=True, solide=False)]
    ecrire_acteur("trou_hall", trou, rayon=600)
    # le coffre : la caisse (collision), ses ferrures dorées ; ouverture vers +z
    W, L, HC = 170, 120, 150
    q = bloc(-W, W, 0, HC, -L, L, "act_coffre_bois", dessous=True)
    for x in (-W + 30, W - 50):
        q += non_solide(bloc(x, x + 20, 0, HC + 2, -L - 4, L + 4, "act_coffre_or"))
    q += non_solide(bloc(-30, 30, HC - 60, HC - 10, L, L + 10, "act_coffre_or"))       # la serrure
    for qq in q:
        if qq.normale == (0, 1, 0) and qq.texture == "act_coffre_bois":
            qq.sombre = True                                                          # (le dedans, sombre)
    ecrire_acteur("coffre", q, rayon=500)
    # le couvercle : la charnière à l'origine (arrière de la caisse), le couvercle vers +z
    q = non_solide(bloc(-W - 6, W + 6, 0, 50, 0, 2 * L + 8, "act_couvercle_bois", dessous=True))
    q += non_solide(prisme(0, L + 4, W + 6, 50, 70, "act_couvercle_bois", n=4))[:1]
    for x in (-W + 30, W - 50):
        q += non_solide(bloc(x, x + 20, -2, 54, -2, 2 * L + 10, "act_couvercle_or"))
    # des dents ! (le coffre mord)
    for x in range(-W + 30, W - 20, 50):
        q += non_solide(bloc(x, x + 26, -24, 0, 2 * L - 14, 2 * L + 4, "act_couvercle_or"))
    ecrire_acteur("couvercle", q, rayon=500)
    # les plaques des portes à étoiles
    for n in PLAQUES:
        _peindre_plaque(n)
        nom = "plaque_%d" % n
        ecrire_acteur(nom, [Quad([(-90, 0, 0), (90, 0, 0), (90, 90, 0), (-90, 90, 0)], (0, 0, 1), "act_" + nom,
                                 uv=[(0, 1024), (2048, 1024), (2048, 0), (0, 0)], solide=False)], rayon=300)


PLAQUES = (1, 15, 30)


def acteurs_aile():
    """Les objets mobiles de la Cuisine et de la Bibliothèque (salles_aile.lua, main.lua)."""
    _copier_textures_acteur("poele", ["levels/galerie/c_fonte.rgba16.png", "levels/galerie/c_cuivre.rgba16.png"])
    _copier_textures_acteur("livre_marche", ["levels/galerie/c_couverture.rgba16.png", "levels/galerie/c_pages.rgba16.png"])
    _copier_textures_acteur("livre_or", ["levels/route/r_or.rgba16.png", "levels/galerie/c_pages.rgba16.png"])
    _copier_textures_acteur("echelle", ["levels/galerie/c_boiserie.rgba16.png", "levels/galerie/c_cuivre.rgba16.png"])
    # la poêle : un disque de fonte (dessus à 0), fond de cuivre, un manche (décor) vers +x, la chaîne
    q = prisme(0, 0, 180, -40, 0, "act_poele_fonte", cote="act_poele_cuivre", n=16, dessous=True)
    # le rebord : ses côtés vus de dehors ET de dedans (avant, vu d'au-dessus, le rebord du fond
    # disparaissait : une seule face), et un anneau de cuivre sur le dessus
    rebord = prisme(0, 0, 180, 0, 30, "act_poele_cuivre", n=16)[8:]
    rebord += [Quad(list(qq.coins), (-qq.normale[0], 0, -qq.normale[2]), "act_poele_cuivre", uv=None)
               for qq in prisme(0, 0, 165, 0, 30, "act_poele_cuivre", n=16)[8:]]
    ext, inte = polygone(0, 0, 180, 16), polygone(0, 0, 165, 16)
    for i in range(16):
        a, b, c, d = ext[i], ext[(i + 1) % 16], inte[(i + 1) % 16], inte[i]
        rebord.append(Quad([(a[0], 30, a[1]), (b[0], 30, b[1]), (c[0], 30, c[1]), (d[0], 30, d[1])], (0, 1, 0),
                           "act_poele_cuivre"))
    q += non_solide(rebord)
    q += non_solide(bloc(170, 420, -10, 20, -25, 25, "act_poele_fonte", dessous=True))
    q += non_solide(bloc(-8, 8, 30, 900, -8, 8, "act_poele_cuivre"))    # la chaîne, jusqu'au porte-casseroles
    ecrire_acteur("poele", q, rayon=1000)
    # le livre-marche : couché, il sort du rayon vers -x (dessus à 0), dos tourné vers la salle
    q = bloc(-360, 0, -120, 0, -200, 200, "act_livre_couv", tex_cote="act_livre_pages", dessous=True)
    for qq in q:
        if qq.normale == (-1, 0, 0):
            qq.texture = "act_livre_couv"
    ecrire_acteur("livre_marche", q, rayon=500)
    # le livre d'or : debout, il dépasse du rayon (vers -x) ; on le frappe
    q = non_solide(bloc(-70, 0, 0, 300, -60, 60, "act_livre_or_pages", dessous=True))
    for qq in q:
        if qq.normale in ((-1, 0, 0), (0, 0, 1), (0, 0, -1)):
            qq.texture = "act_livre_or"
    ecrire_acteur("livre_or", q, rayon=400)
    # l'échelle roulante : deux montants, des barreaux, les roues du haut (décor ; le poteau du jeu
    # bhvPoleGrabbing la suit). Origine : en bas, au milieu ; elle est contre le mur ouest (-x).
    H = ECHELLE_HAUT - ECHELLE_BAS
    q = []
    for zc in (-110, 110):
        q += non_solide(bloc(-60, -30, 0, H + 40, zc - 15, zc + 15, "act_echelle_bois", dessous=True))
    for y in range(80, H, 150):
        q += non_solide(bloc(-55, -35, y, y + 20, -95, 95, "act_echelle_cuivre"))
    for zc in (-110, 110):
        q += non_solide(prisme(-80, zc, 30, H + 30, H + 70, "act_echelle_cuivre", n=8, dessous=True))
    ecrire_acteur("echelle", q, rayon=1600)
    # le mini-champignon (Cuisine et Bibliothèque à taille normale) : pied crème, chapeau bleu à pois.
    # Origine : au sol, au milieu. Il fait rapetisser Mario (salles_aile.lua).
    _copier_textures_acteur("mini_champignon", ["levels/galerie/c_champi.rgba16.png",
                                                "levels/galerie/c_champi_pied.rgba16.png"])
    q = prisme(0, 0, 13, 0, 22, "act_champi_pied", n=8)
    q += prisme(0, 0, 30, 20, 30, "act_champi", n=12, dessous=True, image_dessus=True)
    q += prisme(0, 0, 22, 30, 38, "act_champi", n=12, image_dessus=True)
    q += prisme(0, 0, 11, 38, 42, "act_champi", n=12, image_dessus=True)
    ecrire_acteur("mini_champignon", non_solide(q), rayon=300)
    # le pan de bibliothèque secret (Bibliothèque à taille normale) : charnière à l'origine, le pan
    # va de z = -300 à 0, son dos contre le mur (+x) ; la façade (x = 0) montre des livres.
    _copier_textures_acteur("porte_biblio", ["levels/galerie/c_livres.rgba16.png", "levels/galerie/c_boiserie.rgba16.png"])
    q = bloc(0, 60, 0, 600, -300, 0, "act_biblio_bois", dessous=True)
    for qq in q:
        if qq.normale == (-1, 0, 0):
            qq.texture = "act_biblio_livres"
    densifier(q, 3)
    ecrire_acteur("porte_biblio", q, rayon=800)


def acteurs():
    """Encadrement posé autour des nouvelles portes dans le château d'origine (avec un fond noir :
    ces portes sont contre un mur plein)."""
    ecrire_acteur("cadre_porte", encadrement(fond_noir=True))
    acteurs_cachot()
    gaufrette_mobile()
    plateau_tour()
    acteurs_aile()
    acteurs_mine()


NIVEAUX = [salle_secrete, galerie, iles, glacier, fontaine, annexes, bonbons, mine, acteurs]

if __name__ == "__main__":
    import aventure_route          # la Grand-Route (niveau 1 de l'aventure), dans son propre fichier
    import aventure_village        # Bourg-Champignon (niveau 2)
    import aventure_fete           # la Fête Foraine (tableau de la mairie)
    import aventure_labyrinthe     # la Galerie sans fin (tableau de la mairie)
    import aventure_ciel           # la Nuit étoilée et la Mer de nuages (tableaux du 1er étage du château)
    import aventure_epoques        # Les Trois Époques (le 4e tableau de la mairie)
    import aventure_coulisses      # Les Coulisses (la toile du théâtre du Bourg)
    import aventure_vallee         # la Vallée du Miroir (la porte du nord du Bourg)
    for n in NIVEAUX + [aventure_route.grand_route, aventure_village.village, aventure_fete.fete,
                        aventure_labyrinthe.labyrinthe, aventure_ciel.ciel, aventure_epoques.epoques,
                        aventure_coulisses.coulisses, aventure_vallee.vallee]:
        n()
