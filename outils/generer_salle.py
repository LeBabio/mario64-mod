#!/usr/bin/env python3
"""
Générateur de salles pour sm64coopdx (DynOS).

Décris une salle avec des « boîtes » (sol, murs, plateformes) et ce script
écrit le code C du niveau (géométrie, collisions, script) dans le dossier
du mod. Le jeu compile ce code en fichier .lvl au démarrage.

Usage :
    python3 outils/generer_salle.py

Pour créer une nouvelle salle : copie la fonction `salle_secrete()` en bas
du fichier, modifie-la, et ajoute-la dans `SALLES`.

Unités : celles de SM64. Mario mesure environ 160 unités de haut,
un saut simple monte d'environ 250, un double saut d'environ 400.
L'axe Y est la hauteur.
"""

import os

DOSSIER_MOD = os.path.join(os.path.dirname(__file__), "..", "mods", "chateau-secret")

# Une répétition de texture tous les N unités du monde.
TAILLE_TUILE = 256

# Textures d'origine du château (32x32, RGBA16). Remplace-les par n'importe
# quel nom de texture du jeu (voir README) pour changer l'apparence.
TEXTURES = {
    "sol":        "inside_09003000",
    "mur":        "inside_09004000",
    "plafond":    "inside_09005000",
    "plateforme": "inside_0900B000",
}


# ---------------------------------------------------------------------------
# Géométrie
# ---------------------------------------------------------------------------

class Quad:
    """Un rectangle (2 triangles) avec une texture et une normale."""

    def __init__(self, coins, normale, texture):
        self.coins = coins          # 4 points (x, y, z), dans l'ordre du contour
        self.normale = normale      # (nx, ny, nz) avec des valeurs -1, 0 ou 1
        self.texture = texture

    def triangles(self):
        """Renvoie les deux triangles, orientés pour que la face soit visible
        et solide du côté de la normale."""
        a, b, c, d = self.coins
        if _dot(_normale_triangle(a, b, c), self.normale) < 0:
            a, b, c, d = d, c, b, a
        return [(a, b, c), (a, c, d)], [a, b, c, d]


def _sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def _cross(u, v):
    return (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])


def _dot(u, v):
    return u[0] * v[0] + u[1] * v[1] + u[2] * v[2]


def _normale_triangle(a, b, c):
    # Même convention que SM64 : (b - a) x (c - b)
    return _cross(_sub(b, a), _sub(c, b))


def piece(x0, x1, y0, y1, z0, z1, avec_plafond=True):
    """Une pièce fermée vue de l'intérieur : sol, murs et plafond."""
    q = [
        Quad([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], (0, 1, 0), TEXTURES["sol"]),
        Quad([(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], (1, 0, 0), TEXTURES["mur"]),
        Quad([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], (-1, 0, 0), TEXTURES["mur"]),
        Quad([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], (0, 0, 1), TEXTURES["mur"]),
        Quad([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, -1), TEXTURES["mur"]),
    ]
    if avec_plafond:
        q.append(Quad([(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], (0, -1, 0), TEXTURES["plafond"]))
    return q


def bloc(x0, x1, y0, y1, z0, z1, texture=None):
    """Un bloc plein vu de l'extérieur (plateforme, pilier, marche...)."""
    t = texture or TEXTURES["plateforme"]
    return [
        Quad([(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], (0, 1, 0), t),
        Quad([(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], (-1, 0, 0), t),
        Quad([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], (1, 0, 0), t),
        Quad([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], (0, 0, -1), t),
        Quad([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1), t),
    ]


# ---------------------------------------------------------------------------
# Écriture des fichiers C
# ---------------------------------------------------------------------------

def _u8(v):
    return "0x%02X" % (v & 0xFF)


def _uv(p, n):
    """Coordonnées de texture continues selon l'orientation de la face."""
    k = 1024 // TAILLE_TUILE  # 32 px * 32 (format 10.5) = 1024 par répétition
    if n[1] != 0:
        s, t = p[0], p[2]
    elif n[0] != 0:
        s, t = p[2], -p[1]
    else:
        s, t = p[0], -p[1]
    s, t = s * k, t * k
    if not (-32768 <= s <= 32767 and -32768 <= t <= 32767):
        raise ValueError("Salle trop grande pour les coordonnées de texture : %s" % (p,))
    return s, t


def ecrire_niveau(nom, quads, script_objets, spawn, musique="SEQ_LEVEL_INSIDE_CASTLE"):
    dossier = os.path.join(DOSSIER_MOD, "levels", nom)
    os.makedirs(os.path.join(dossier, "area_1"), exist_ok=True)

    # --- model.inc.c : textures, sommets, display lists -------------------
    par_texture = {}
    for q in quads:
        par_texture.setdefault(q.texture, []).append(q)

    m = []
    m.append("Lights1 %s_lights = gdSPDefLights1(\n\t0x7F, 0x7F, 0x7F,\n\t0xFE, 0xFE, 0xFE, 0x28, 0x28, 0x28);\n" % nom)
    noms_dl = []
    for i, (tex, liste) in enumerate(par_texture.items()):
        mat = "mat_%s_%d" % (nom, i)
        tri = "%s_tri_%d" % (nom, i)
        vtx = "%s_vtx_%d" % (nom, i)
        sommets = []
        for q in liste:
            _, coins = q.triangles()
            nx, ny, nz = (c * 127 for c in q.normale)
            for p in coins:
                s, t = _uv(p, q.normale)
                sommets.append("\t{{{%d, %d, %d}, 0, {%d, %d}, {%s, %s, %s, 0xFF}}}," % (
                    p[0], p[1], p[2], s, t, _u8(nx), _u8(ny), _u8(nz)))
        m.append("Vtx %s[%d] = {\n%s\n};\n" % (vtx, len(sommets), "\n".join(sommets)))

        # 4 quads (16 sommets) par chargement
        cmds = []
        for debut in range(0, len(liste), 4):
            n = min(4, len(liste) - debut)
            cmds.append("\tgsSPVertex(%s + %d, %d, 0)," % (vtx, debut * 4, n * 4))
            for j in range(n):
                b = j * 4
                cmds.append("\tgsSP1Triangle(%d, %d, %d, 0)," % (b, b + 1, b + 2))
                cmds.append("\tgsSP1Triangle(%d, %d, %d, 0)," % (b, b + 2, b + 3))
        cmds.append("\tgsSPEndDisplayList(),")
        m.append("Gfx %s[] = {\n%s\n};\n" % (tri, "\n".join(cmds)))

        m.append(
            "Gfx %s[] = {\n"
            "\tgsDPPipeSync(),\n"
            "\tgsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),\n"
            "\tgsSPTexture(65535, 65535, 0, 0, 1),\n"
            "\tgsDPLoadTextureBlock(%s, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),\n"
            "\tgsSPSetLights1(%s_lights),\n"
            "\tgsSPEndDisplayList(),\n"
            "};\n" % (mat, tex, nom))
        noms_dl.append((mat, tri))

    corps = []
    for mat, tri in noms_dl:
        corps.append("\tgsSPDisplayList(%s)," % mat)
        corps.append("\tgsSPDisplayList(%s)," % tri)
    corps.append("\tgsSPEndDisplayList(),")
    m.append("Gfx %s_dl_geometrie[] = {\n%s\n};\n" % (nom, "\n".join(corps)))
    m.append(
        "Gfx %s_dl_revert[] = {\n"
        "\tgsDPPipeSync(),\n"
        "\tgsSPSetGeometryMode(G_LIGHTING),\n"
        "\tgsSPClearGeometryMode(G_TEXTURE_GEN),\n"
        "\tgsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),\n"
        "\tgsSPTexture(65535, 65535, 0, 0, 0),\n"
        "\tgsDPSetEnvColor(255, 255, 255, 255),\n"
        "\tgsDPSetAlphaCompare(G_AC_NONE),\n"
        "\tgsSPEndDisplayList(),\n"
        "};\n" % nom)
    _ecrire(os.path.join(dossier, "model.inc.c"), "\n".join(m))

    # --- area_1/collision.inc.c -------------------------------------------
    index = {}
    verts = []
    tris = []
    for q in quads:
        triangles, _ = q.triangles()
        for t in triangles:
            ids = []
            for p in t:
                if p not in index:
                    index[p] = len(verts)
                    verts.append(p)
                ids.append(index[p])
            tris.append(ids)
    c = ["const Collision %s_area_1_collision[] = {" % nom, "\tCOL_INIT(),",
         "\tCOL_VERTEX_INIT(%d)," % len(verts)]
    c += ["\tCOL_VERTEX(%d, %d, %d)," % p for p in verts]
    c.append("\tCOL_TRI_INIT(SURFACE_DEFAULT, %d)," % len(tris))
    c += ["\tCOL_TRI(%d, %d, %d)," % tuple(t) for t in tris]
    c += ["\tCOL_TRI_STOP(),", "\tCOL_END()", "};", ""]
    _ecrire(os.path.join(dossier, "area_1", "collision.inc.c"), "\n".join(c))

    _ecrire(os.path.join(dossier, "area_1", "macro.inc.c"),
            "const MacroObject %s_area_1_macro_objs[] = {\n\tMACRO_OBJECT_END(),\n};\n" % nom)

    # --- geo.inc.c : intérieur, fond uni, caméra libre ---------------------
    _ecrire(os.path.join(dossier, "geo.inc.c"), """const GeoLayout {n}_area_1_geo[] = {{
\tGEO_NODE_START(),
\tGEO_OPEN_NODE(),
\t\tGEO_DISPLAY_LIST(LAYER_OPAQUE, {n}_dl_geometrie),
\tGEO_CLOSE_NODE(),
\tGEO_RETURN(),
}};
const GeoLayout {n}_area_1[] = {{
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
\t\t\t\t\tGEO_BRANCH(1, {n}_area_1_geo),
\t\t\t\t\tGEO_RENDER_OBJ(),
\t\t\t\t\tGEO_ASM(ENVFX_MODE_NONE, geo_envfx_main),
\t\t\t\tGEO_CLOSE_NODE(),
\t\t\tGEO_CLOSE_NODE(),
\t\tGEO_CLOSE_NODE(),
\t\tGEO_DISPLAY_LIST(LAYER_OPAQUE, {n}_dl_revert),
\tGEO_CLOSE_NODE(),
\tGEO_END(),
}};
""".format(n=nom))

    # --- script.c : le script du niveau ------------------------------------
    sx, sy, sz, angle = spawn
    objets = "\n".join("\t\t" + o for o in script_objets)
    _ecrire(os.path.join(dossier, "script.c"), """#include <ultra64.h>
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

const LevelScript level_{n}_entry[] = {{
\tINIT_LEVEL(),
\tALLOC_LEVEL_POOL(),
\tMARIO(MODEL_MARIO, 0x00000001, bhvMario),

\tAREA(1, {n}_area_1),
\t\t/* 0x0A : arrivee, 0xF0 : sortie apres etoile, 0xF1 : sortie apres mort */
\t\tWARP_NODE(0x0A, LEVEL_CASTLE, 0x01, 0x20, WARP_NO_CHECKPOINT),
\t\tWARP_NODE(0xF0, LEVEL_CASTLE, 0x01, 0x26, WARP_NO_CHECKPOINT),
\t\tWARP_NODE(0xF1, LEVEL_CASTLE, 0x01, 0x23, WARP_NO_CHECKPOINT),
\t\tOBJECT(MODEL_NONE, {sx}, {sy}, {sz}, 0, {a}, 0, 0x000A0000, bhvInstantActiveWarp),
{objets}
\t\tTERRAIN({n}_area_1_collision),
\t\tMACRO_OBJECTS({n}_area_1_macro_objs),
\t\tSET_BACKGROUND_MUSIC(0x00, {musique}),
\t\tTERRAIN_TYPE(TERRAIN_STONE),
\tEND_AREA(),

\tFREE_LEVEL_POOL(),
\tMARIO_POS(0x01, {a}, {sx}, {sy}, {sz}),
\tCALL(0, lvl_init_or_update),
\tCALL_LOOP(1, lvl_init_or_update),
\tCLEAR_LEVEL(),
\tSLEEP_BEFORE_EXIT(1),
\tEXIT(),
}};
""".format(n=nom, sx=sx, sy=sy, sz=sz, a=angle, objets=objets, musique=musique))

    # Un ancien .lvl empêcherait le jeu de recompiler : on le supprime.
    lvl = os.path.join(DOSSIER_MOD, "levels", "level_%s_entry.lvl" % nom)
    if os.path.exists(lvl):
        os.remove(lvl)

    print("Niveau '%s' généré : %d faces, %d triangles de collision." % (nom, len(quads), len(tris)))


def _ecrire(chemin, texte):
    with open(chemin, "w", encoding="utf-8", newline="\n") as f:
        f.write(texte)


# ---------------------------------------------------------------------------
# Les salles du mod
# ---------------------------------------------------------------------------

def obj(modele, x, y, z, comportement, param=0, angle=0):
    return "OBJECT(%s, %d, %d, %d, 0, %d, 0, 0x%08X, %s)," % (modele, x, y, z, angle, param, comportement)


def salle_secrete():
    """Salle cachée sous le château : une ascension de plateformes jusqu'à
    une étoile, et 8 pièces rouges qui font apparaître une seconde étoile."""
    q = []
    # La pièce : 3000 de large (X), 4000 de long (Z), 1800 de haut.
    q += piece(-1500, 1500, 0, 1800, -2600, 1400)
    # Les plateformes, de plus en plus hautes (+250 à chaque fois).
    q += bloc(-300, 300, 0, 250, -300, 300)        # P1 : centre
    q += bloc(500, 1100, 0, 500, -900, -400)       # P2 : à droite
    q += bloc(-200, 400, 0, 750, -1500, -1000)     # P3 : au centre, plus loin
    q += bloc(-1500, 1500, 0, 1000, -2600, -1800)  # Balcon du fond

    objets = [
        # Tuyau de sortie (à gauche de l'arrivée) : ramène au hall du château.
        obj("E_MODEL_BITS_WARP_PIPE", -1100, 0, 1000, "bhvWarpPipe", 0x000B0000),
        "WARP_NODE(0x0B, LEVEL_CASTLE, 0x01, 0x20, WARP_NO_CHECKPOINT),",
        # Étoile n°6 du château (index 5) sur le balcon.
        obj("E_MODEL_STAR", 0, 1250, -2250, "bhvStar", 5 << 24),
        # Chemin de pièces jaunes.
        obj("E_MODEL_YELLOW_COIN", 0, 60, 900, "bhvYellowCoin"),
        obj("E_MODEL_YELLOW_COIN", 0, 60, 700, "bhvYellowCoin"),
        obj("E_MODEL_YELLOW_COIN", 0, 60, 500, "bhvYellowCoin"),
        obj("E_MODEL_YELLOW_COIN", 800, 560, -650, "bhvYellowCoin"),
        obj("E_MODEL_YELLOW_COIN", 100, 810, -1250, "bhvYellowCoin"),
        # 8 pièces rouges : l'étoile n°7 du château (index 6) apparaît
        # au-dessus de la première plateforme quand elles sont toutes ramassées.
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
    ecrire_niveau("salle_secrete", q, objets, spawn=(0, 0, 1000, 180))


SALLES = [salle_secrete]

if __name__ == "__main__":
    for s in SALLES:
        s()
