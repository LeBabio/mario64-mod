#!/usr/bin/env python3
"""
Génère les modèles 3D des portails (bleu et orange) du mod « Pistolet à portails ».

Chaque portail est un ovale plat dans le plan XY, tourné vers +Z, centré sur l'origine :
- un disque intérieur sombre qui s'éclaircit vers le bord (le « vortex ») ;
- un anneau lumineux ;
- un halo semi-transparent autour.

Les couleurs sont portées par les sommets, sans éclairage (le portail « brille »).

Usage : python3 outils/generer_portail.py
"""

import math
import os

DOSSIER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mods", "pistolet-portails", "actors")

DEMI_LARGEUR = 110   # unités SM64 (Mario fait environ 160 de haut)
DEMI_HAUTEUR = 175
SEGMENTS = 32

COULEURS = {
    # nom : (centre du vortex, bord intérieur, anneau, halo)
    "portail_bleu":   ((0x04, 0x10, 0x30), (0x10, 0x60, 0xD0), (0x80, 0xD0, 0xFF), (0x30, 0x90, 0xFF)),
    "portail_orange": ((0x30, 0x10, 0x02), (0xD0, 0x60, 0x08), (0xFF, 0xD8, 0x80), (0xFF, 0x80, 0x10)),
}


def ovale(f, i):
    a = 2 * math.pi * i / SEGMENTS
    return (round(DEMI_LARGEUR * f * math.cos(a)), round(DEMI_HAUTEUR * f * math.sin(a)))


def vtx(x, y, z, c, alpha=0xFF):
    return "\t{{{%d, %d, %d}, 0, {0, 0}, {0x%02X, 0x%02X, 0x%02X, 0x%02X}}}," % (x, y, z, c[0], c[1], c[2], alpha)


def anneau(nom, f0, f1, c0, c1, z, a0=0xFF, a1=0xFF):
    """Couronne entre les ellipses f0 et f1 : retourne (sommets, triangles)."""
    sommets, tris = [], []
    for i in range(SEGMENTS):
        x0, y0 = ovale(f0, i)
        x1, y1 = ovale(f1, i)
        x2, y2 = ovale(f1, i + 1)
        x3, y3 = ovale(f0, i + 1)
        b = len(sommets)
        sommets += [vtx(x0, y0, z, c0, a0), vtx(x1, y1, z, c1, a1), vtx(x2, y2, z, c1, a1), vtx(x3, y3, z, c0, a0)]
        # sens trigonométrique vu depuis +Z
        tris += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    return sommets, tris


def disque(nom, f, c_centre, c_bord, z):
    sommets, tris = [], []
    for i in range(SEGMENTS):
        x1, y1 = ovale(f, i)
        x2, y2 = ovale(f, i + 1)
        b = len(sommets)
        sommets += [vtx(0, 0, z, c_centre), vtx(x1, y1, z, c_bord), vtx(x2, y2, z, c_bord)]
        tris.append((b, b + 1, b + 2))
    return sommets, tris


def liste_affichage(nom, partie, sommets, tris):
    """Écrit les sommets et une display list qui les charge par paquets de 15."""
    out = ["Vtx %s_%s_vtx[%d] = {\n%s\n};\n" % (nom, partie, len(sommets), "\n".join(sommets))]
    cmds = []
    # Regroupe les triangles par paquets de sommets contigus (15 max par chargement)
    i = 0
    while i < len(tris):
        debut = min(tris[i])
        paquet = []
        while i < len(tris) and max(tris[i]) - debut < 15:
            paquet.append(tris[i])
            i += 1
        fin = max(max(t) for t in paquet)
        cmds.append("\tgsSPVertex(%s_%s_vtx + %d, %d, 0)," % (nom, partie, debut, fin - debut + 1))
        for t in paquet:
            cmds.append("\tgsSP1Triangle(%d, %d, %d, 0)," % tuple(v - debut for v in t))
    cmds.append("\tgsSPEndDisplayList(),")
    out.append("Gfx %s_%s_tri[] = {\n%s\n};\n" % (nom, partie, "\n".join(cmds)))
    return "\n".join(out)


def generer(nom, couleurs):
    c_centre, c_bord, c_anneau, c_halo = couleurs
    d = os.path.join(DOSSIER, nom)
    os.makedirs(d, exist_ok=True)

    s_disque, t_disque = disque(nom, 0.86, c_centre, c_bord, 0)
    s_anneau, t_anneau = anneau(nom, 0.86, 1.0, c_bord, c_anneau, 1)
    s_halo, t_halo = anneau(nom, 1.0, 1.18, c_halo, c_halo, 2, 0xC0, 0x00)

    model = [
        liste_affichage(nom, "disque", s_disque, t_disque),
        liste_affichage(nom, "anneau", s_anneau, t_anneau),
        liste_affichage(nom, "halo", s_halo, t_halo),
        """Gfx mat_%(n)s_lumineux[] = {
\tgsDPPipeSync(),
\tgsSPClearGeometryMode(G_LIGHTING),
\tgsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, SHADE, 0, 0, 0, SHADE, 0, 0, 0, SHADE),
\tgsSPTexture(65535, 65535, 0, 0, 0),
\tgsSPEndDisplayList(),
};

Gfx mat_revert_%(n)s_lumineux[] = {
\tgsDPPipeSync(),
\tgsSPSetGeometryMode(G_LIGHTING),
\tgsSPEndDisplayList(),
};

Gfx %(n)s_opaque[] = {
\tgsSPDisplayList(mat_%(n)s_lumineux),
\tgsSPDisplayList(%(n)s_disque_tri),
\tgsSPDisplayList(%(n)s_anneau_tri),
\tgsSPDisplayList(mat_revert_%(n)s_lumineux),
\tgsSPEndDisplayList(),
};

Gfx %(n)s_transparent[] = {
\tgsSPDisplayList(mat_%(n)s_lumineux),
\tgsSPDisplayList(%(n)s_halo_tri),
\tgsSPDisplayList(mat_revert_%(n)s_lumineux),
\tgsSPEndDisplayList(),
};
""" % {"n": nom},
    ]
    with open(os.path.join(d, "model.inc.c"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(model))

    with open(os.path.join(d, "geo.inc.c"), "w", encoding="utf-8", newline="\n") as f:
        f.write("""const GeoLayout %(n)s_geo[] = {
\tGEO_NODE_START(),
\tGEO_OPEN_NODE(),
\t\tGEO_DISPLAY_LIST(LAYER_OPAQUE, %(n)s_opaque),
\t\tGEO_DISPLAY_LIST(LAYER_TRANSPARENT, %(n)s_transparent),
\tGEO_CLOSE_NODE(),
\tGEO_END(),
};
""" % {"n": nom})

    # Un ancien .bin empêcherait le jeu de recompiler le modèle.
    vieux = os.path.join(DOSSIER, "%s_geo.bin" % nom)
    if os.path.exists(vieux):
        os.remove(vieux)
    print("Modèle %s : %d triangles" % (nom, len(t_disque) + len(t_anneau) + len(t_halo)))


if __name__ == "__main__":
    for nom, couleurs in COULEURS.items():
        generer(nom, couleurs)
