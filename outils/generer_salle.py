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
TEX = {
    "sol":        "inside_09003000",   # tomettes ocre
    "mur":        "inside_0900B000",   # pierre grise du château
    "plafond":    "inside_09003800",   # planches de bois
    "plateforme": "inside_09004000",   # damier de marbre
    "tapis":      "inside_09005000",   # tapis rouge
    "pierre":     "fire_09006000",     # briques grises
    "dallage":    "fire_09005000",     # dallage
    "lave":       "texture_waterbox_lava",
    "brique":     "fire_09004800",     # briques rouges (salle de lave)
    "roche":      "fire_09005800",     # roche volcanique sombre
}

# Numéros que le jeu attribue aux niveaux du mod (ordre des level_register de main.lua,
# à partir de 50). Les scripts de niveau ne peuvent pas utiliser la variable Lua dans un
# WARP_NODE : le compilateur de niveaux de sm64coopdx plante. On écrit donc le numéro,
# et main.lua corrige la destination si un autre mod a décalé les numéros.
NUMEROS = {"LEVEL_SALLE_SECRETE": 50, "LEVEL_GALERIE": 51}


def numero(niveau_lua):
    return str(NUMEROS.get(niveau_lua, niveau_lua))


# Taille des textures qui ne font pas 32x32 (largeur, hauteur) et répétition.
TAILLES_TEX = {}


def taille_tex(t):
    return TAILLES_TEX.get(t, (32, 32))


# Portes : le modèle du jeu fait 154 de large et 256 de haut, charnière à l'origine.
LARGEUR_PORTE = 154
OUVERTURE_L = 180    # largeur de l'ouverture dans le mur
OUVERTURE_H = 300    # hauteur de l'ouverture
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

    def __init__(self, coins, normale, texture, surface="SURFACE_DEFAULT", uv=None, visible=True, solide=True):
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
                q += _niche(cote, fixe, a, b_, base, tm, ts, h, prof, fond)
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


def bloc(x0, x1, y0, y1, z0, z1, texture=None, dessous=False, surface="SURFACE_DEFAULT"):
    """Un bloc plein vu de l'extérieur (plateforme, pilier, mur de labyrinthe...)."""
    t = texture or TEX["plateforme"]
    q = rect("y", y1, x0, x1, z0, z1, (0, 1, 0), t, surface)
    q += rect("x", x0, z0, z1, y0, y1, (-1, 0, 0), t)
    q += rect("x", x1, z0, z1, y0, y1, (1, 0, 0), t)
    q += rect("z", z0, x0, x1, y0, y1, (0, 0, -1), t)
    q += rect("z", z1, x0, x1, y0, y1, (0, 0, 1), t)
    if dessous:
        q += rect("y", y0, x0, x1, z0, z1, (0, -1, 0), t)
    return q


# ---------------------------------------------------------------------------
# Zones (une zone = une salle chargée séparément) et niveaux
# ---------------------------------------------------------------------------

def obj(modele, x, y, z, comportement, param=0, angle=0):
    return "OBJECT(%s, %d, %d, %d, 0, %d, 0, 0x%08X, %s)," % (modele, x, y, z, angle, param, comportement)


class Zone:
    def __init__(self, index, spawn, musique="SEQ_LEVEL_INSIDE_CASTLE",
                 ambiante=(0x7F, 0x7F, 0x7F), diffuse=(0xFE, 0xFE, 0xFE), noeud_test=0x09, warps_defaut=True):
        self.index = index
        # Point d'arrivée sans porte. warp_to_level() cherche toujours le noeud 0x0A :
        # le garder libre pour les zones qui n'ont pas de porte 0x0A.
        self.noeud_test = noeud_test
        # False : pas de noeuds 0xF0/0xF1 vers le hall (le château définit les siens)
        self.warps_defaut = warps_defaut
        self.quads = []
        self.objets = []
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


def position_porte(cote, centre, plan, vers_salle):
    """Charnière et angle d'une porte centrée sur `centre` le long du mur."""
    demi = LARGEUR_PORTE // 2
    table = {  # côté : (x, z, angle) pour une porte tournée vers la salle
        "N": (centre - demi, plan, 0),
        "S": (centre + demi, plan, 180),
        "O": (plan, centre + demi, 90),
        "E": (plan, centre - demi, 270),
    }
    x, z, angle = table[cote]
    if not vers_salle:
        # Demi-tour : la charnière passe à l'autre bout.
        x2, z2, _ = {"N": (centre + demi, plan, 0), "S": (centre - demi, plan, 0),
                     "O": (plan, centre - demi, 0), "E": (plan, centre + demi, 0)}[cote]
        x, z, angle = x2, z2, (angle + 180) % 360
    return x, z, angle


def relier(niveau_lua, zone_a, noeud_a, zone_b, noeud_b):
    """Déclare les deux sens d'un passage entre deux zones du même niveau."""
    n = numero(niveau_lua)
    zone_a.warps.append("WARP_NODE(0x%02X, %s, 0x%02X, 0x%02X, WARP_NO_CHECKPOINT)," % (noeud_a, n, zone_b.index, noeud_b))
    zone_b.warps.append("WARP_NODE(0x%02X, %s, 0x%02X, 0x%02X, WARP_NO_CHECKPOINT)," % (noeud_b, n, zone_a.index, noeud_a))


def _masque(v):
    return {16: 4, 32: 5, 64: 6, 128: 7}[v]


def _u8(v):
    return "0x%02X" % (v & 0xFF)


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


def ecrire_niveau(nom, niveau_lua, zones, entete="", scripts_locaux="", aires_supp=""):
    """Écrit levels/<nom>/ : model.inc.c, geo.inc.c, script.c, area_N/*."""
    dossier = os.path.join(DOSSIER_MOD, "levels", nom)
    os.makedirs(dossier, exist_ok=True)
    modele, geo, aires = [], [], []

    for z in zones:
        pz = "%s_z%d" % (nom, z.index)
        a, d = z.ambiante, z.diffuse
        modele.append("Lights1 %s_lights = gdSPDefLights1(\n\t0x%02X, 0x%02X, 0x%02X,\n\t0x%02X, 0x%02X, 0x%02X, 0x28, 0x28, 0x28);\n"
                      % (pz, a[0], a[1], a[2], d[0], d[1], d[2]))
        par_texture = {}
        for q in z.quads:
            if q.visible:
                par_texture.setdefault(q.texture, []).append(q)
        corps = []
        for i, (tex, liste) in enumerate(par_texture.items()):
            vtx, tri, mat = "%s_vtx_%d" % (pz, i), "%s_tri_%d" % (pz, i), "mat_%s_%d" % (pz, i)
            sommets = []
            for q in liste:
                nx, ny, nz = (c * 127 for c in q.normale)
                for p, (s, t) in zip(q.ordonnes(), q.uvs()):
                    sommets.append("\t{{{%d, %d, %d}, 0, {%d, %d}, {%s, %s, %s, 0xFF}}}," % (
                        p[0], p[1], p[2], s, t, _u8(nx), _u8(ny), _u8(nz)))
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
            modele.append(
                "Gfx %s[] = {\n"
                "\tgsDPPipeSync(),\n"
                "\tgsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),\n"
                "\tgsSPTexture(65535, 65535, 0, 0, 1),\n"
                "\tgsDPLoadTextureBlock(%s, G_IM_FMT_RGBA, G_IM_SIZ_16b, %d, %d, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, %d, %d, G_TX_NOLOD, G_TX_NOLOD),\n"
                "\tgsSPSetLights1(%s_lights),\n"
                "\tgsSPEndDisplayList(),\n"
                "};\n" % ((mat, tex) + taille_tex(tex) + tuple(_masque(v) for v in taille_tex(tex)) + (pz,)))
            corps += ["\tgsSPDisplayList(%s)," % mat, "\tgsSPDisplayList(%s)," % tri]
        corps.append("\tgsSPEndDisplayList(),")
        modele.append("Gfx %s_dl[] = {\n%s\n};\n" % (pz, "\n".join(corps)))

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
        c += ["\tCOL_TRI_STOP(),", "\tCOL_END()", "};", "",
              "const MacroObject %s_macro_objs[] = {" % pz, "\tMACRO_OBJECT_END(),", "};", ""]
        d_area = os.path.join(dossier, "area_%d" % z.index)
        os.makedirs(d_area, exist_ok=True)
        _ecrire(os.path.join(d_area, "collision.inc.c"), "\n".join(c))

        geo.append(GEO_ZONE.format(p=pz, nom=nom))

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
                "\t\t" + obj("MODEL_NONE", sx, sy, sz, "bhvInstantActiveWarp", z.noeud_test << 16, sa),
            ]
        lignes += ["\t\t" + w for w in z.warps]
        lignes += ["\t\t" + o for o in z.objets]
        lignes += [
            "\t\tTERRAIN(%s_collision)," % pz,
            "\t\tMACRO_OBJECTS(%s_macro_objs)," % pz,
            "\t\tSET_BACKGROUND_MUSIC(0x00, %s)," % z.musique,
            "\t\tTERRAIN_TYPE(TERRAIN_STONE),",
            "\tEND_AREA(),",
            "",
        ]
        aires.append("\n".join(lignes))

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
\t\t\t\tGEO_BACKGROUND_COLOR(0x0001),
\t\t\tGEO_CLOSE_NODE(),
\t\tGEO_CLOSE_NODE(),
\t\tGEO_ZBUFFER(1),
\t\tGEO_OPEN_NODE(),
\t\t\tGEO_CAMERA_FRUSTUM_WITH_FUNC(45.0000, 100, 20000, geo_camera_fov),
\t\t\tGEO_OPEN_NODE(),
\t\t\t\tGEO_CAMERA(CAMERA_MODE_FREE_ROAM, 0, 0, 0, 0, -100, 0, geo_camera_main),
\t\t\t\tGEO_OPEN_NODE(),
\t\t\t\t\tGEO_DISPLAY_LIST(LAYER_OPAQUE, {p}_dl),
\t\t\t\t\tGEO_RENDER_OBJ(),
\t\t\t\t\tGEO_ASM(ENVFX_MODE_NONE, geo_envfx_main),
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
        hub.quads += bloc(-780, -620, 0, 1100, zc - 80, zc + 80, TEX["pierre"])
        hub.quads += bloc(620, 780, 0, 1100, zc - 80, zc + 80, TEX["pierre"])
    hub.quads += bloc(-300, 300, 0, 20, -3300, 0, TEX["tapis"])          # tapis central
    # Porte vers le hall du château. On y arrive par warp_to_warpnode (DynOS), qui place
    # Mario 300 unités devant la face de la porte : elle doit donc être tournée vers la salle.
    hub.porte("S", 0, 0, 600, 0x0A, "E_MODEL_CASTLE_CASTLE_DOOR", vers_salle=True)
    hub.warps.append("WARP_NODE(0x0A, LEVEL_CASTLE, 0x01, 0x20, WARP_NO_CHECKPOINT),")
    hub.porte("O", -1200, 0, -900, 0x0B, "E_MODEL_CASTLE_DOOR_1_STAR", vers_salle=True)
    hub.porte("E", -1200, 0, 900, 0x0C, "E_MODEL_HMC_WOODEN_DOOR", vers_salle=True)
    hub.porte("N", 0, 0, -3600, 0x0D, "E_MODEL_CASTLE_DOOR_3_STARS", vers_salle=True)
    for zc in range(-200, -3201, -500):
        hub.objets.append(obj("E_MODEL_YELLOW_COIN", 0, 80, zc, "bhvYellowCoin"))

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
    lave.porte("S", 0, 200, 600, 0x0A, "E_MODEL_CASTLE_DOOR_1_STAR", vers_salle=False)
    relier(L, hub, 0x0B, lave, 0x0A)
    for (px, pz, h) in piliers[1::2]:
        lave.objets.append(obj("E_MODEL_YELLOW_COIN", px, h + 60, pz, "bhvYellowCoin"))
    lave.objets += [
        obj("E_MODEL_BULLY", -700, 700, -2800, "bhvSmallBully"),
        obj("E_MODEL_STAR", -1100, 900, -2950, "bhvStar", 1 << 24),
    ]

    # --- Zone 3 : l'arène des Goombas -------------------------------------
    arene = Zone(3, spawn=(0, 0, 300, 180))
    arene.quads += piece(-1600, 1600, 0, 1800, -3200, 600, ouvertures=[("S", 0, 0)])
    marches = [(-1100, -600, 200), (-1100, -1300, 400), (-400, -1900, 600),
               (400, -1900, 800), (1100, -1300, 1000), (1100, -2000, 1200)]
    for (px, pz, h) in marches:
        arene.quads += bloc(px - 250, px + 250, 0, h, pz - 250, pz + 250)
    arene.porte("S", 0, 0, 600, 0x0A, "E_MODEL_HMC_WOODEN_DOOR", vers_salle=False)
    relier(L, hub, 0x0C, arene, 0x0A)
    for (gx, gz) in ((-500, -300), (500, -500), (0, -1200), (-800, -2200), (900, -2800), (300, -2600)):
        arene.objets.append(obj("E_MODEL_GOOMBA", gx, 0, gz, "bhvGoomba"))
    arene.objets += [
        obj("E_MODEL_GOOMBA", 0, 0, -2000, "bhvGoomba", 0x00010000),           # Goomba géant
        obj("E_MODEL_BLACK_BOBOMB", -400, 600, -1900, "bhvBobomb"),
        obj("E_MODEL_BLACK_BOBOMB", 400, 800, -1900, "bhvBobomb"),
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
                        tex_sol=TEX["dallage"], tex_mur=TEX["pierre"])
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
            laby.quads += bloc(lx0 + c * CASE, lx0 + d * CASE, 0, 600, z0, z0 + CASE, TEX["pierre"])
            c = d
        for c, ch in enumerate(ligne):
            cx, cz = lx0 + c * CASE + CASE // 2, z0 + CASE // 2
            if ch == "S":
                laby.objets.append(obj("MODEL_NONE", cx, 60, cz, "bhvHiddenStarTrigger"))
            elif ch == "C":
                laby.objets.append(obj("MODEL_NONE", cx, 250, cz, "bhvHiddenStar", 3 << 24))
            elif ch == "." and (r + c) % 4 == 0:
                laby.objets.append(obj("E_MODEL_YELLOW_COIN", cx, 60, cz, "bhvYellowCoin"))
    laby.porte("S", 0, 0, lz1, 0x0A, "E_MODEL_CASTLE_DOOR_3_STARS", vers_salle=False)
    relier(L, hub, 0x0D, laby, 0x0A)

    # --- Zone 5 : la Tour (accès par la porte de droite du hall) -----------
    tour = Zone(5, spawn=(0, 0, 600, 180), musique="SEQ_LEVEL_SLIDE", ambiante=(0x68, 0x68, 0x80))
    tour.quads += piece(-1100, 1100, 0, 4200, -1100, 1100, ouvertures=[("S", 0, 0)])
    marche, rayon = 200, 720
    paliers = []
    for i in range(16):
        ang = math.radians(i * 45)                # départ côté est, en spirale
        px = int(round(rayon * math.cos(ang) / 10.0)) * 10
        pz = int(round(-rayon * math.sin(ang) / 10.0)) * 10
        h = 200 + i * marche
        paliers.append((px, pz, h))
        tour.quads += bloc(px - 180, px + 180, h - 80, h, pz - 180, pz + 180, TEX["plateforme"], dessous=True)
    tour.quads += bloc(-300, 300, 3380, 3460, -300, 300, TEX["plateforme"], dessous=True)  # sommet
    tour.porte("S", 0, 0, 1100, 0x0A, "E_MODEL_CASTLE_METAL_DOOR", vers_salle=True)   # arrivée DynOS, comme la galerie
    tour.warps.append("WARP_NODE(0x0A, LEVEL_CASTLE, 0x01, 0x20, WARP_NO_CHECKPOINT),")
    for (px, pz, h) in paliers[2::3]:
        tour.objets.append(obj("E_MODEL_YELLOW_COIN", px, h + 60, pz, "bhvYellowCoin"))
    tour.objets += [
        obj("E_MODEL_1UP", paliers[9][0], paliers[9][2] + 60, paliers[9][1], "bhv1Up"),
        obj("E_MODEL_STAR", 0, 3650, 0, "bhvStar", 4 << 24),
    ]

    ecrire_niveau("galerie", L, [hub, lave, arene, laby, tour])


NIVEAUX = [salle_secrete, galerie]

if __name__ == "__main__":
    for n in NIVEAUX:
        n()
