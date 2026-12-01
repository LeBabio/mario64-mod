#!/usr/bin/env python3
"""
Nouveau château : remplace l'intérieur du château (niveau LEVEL_CASTLE).

- Zone 1 (rez-de-chaussée) : entièrement nouvelle, dessinée à l'échelle de la
  silhouette extérieure du château (coordonnées du parc : porte d'entrée en
  (0, -2150), façade côté z = -2150, fond du château en z = -6400).
- Zones 2 (étage) et 3 (sous-sol) : celles du jeu d'origine, reprises telles
  quelles pour l'instant (script, objets et pièces copiés dans chateau_origine/).

Usage :
    python3 outils/chateau.py
"""

import os
import re

import generer_salle as g
from generer_salle import Quad, Zone, bloc, obj, piece, position_porte, rect, TEX

ICI = os.path.dirname(os.path.abspath(__file__))
ORIGINE = os.path.join(ICI, "chateau_origine")

ECART = 100          # épaisseur des murs entre deux pièces
H = 800              # hauteur sous plafond standard

# Textures des tableaux (moitié basse, moitié haute), 64x32 chacune.
TABLEAUX = {
    "bob": ("inside_castle_seg7_texture_0700B800", "inside_castle_seg7_texture_0700A800"),
    "ccm": ("inside_castle_seg7_texture_0700D800", "inside_castle_seg7_texture_0700C800"),
    "wf":  ("inside_castle_seg7_texture_0700F800", "inside_castle_seg7_texture_0700E800"),
    "jrb": ("inside_castle_seg7_texture_07011800", "inside_castle_seg7_texture_07010800"),
}
for bas, haut in TABLEAUX.values():
    g.TAILLES_TEX[bas] = (64, 32)
    g.TAILLES_TEX[haut] = (64, 32)

T = {
    "parquet":  "inside_09003800",   # planches
    "tomette":  "inside_09003000",
    "pierre":   "inside_0900B000",
    "marbre":   "inside_09004000",
    "tapis":    "inside_09005000",
    "brique":   "fire_09006000",
    "dallage":  "fire_09005000",
    "lumiere":  "inside_09008000",   # puits de lumière (sphère bleue)
    "eau":      "texture_waterbox_water",
}


# ---------------------------------------------------------------------------
# Éléments d'architecture
# ---------------------------------------------------------------------------

def passage(salle_a, cote_a, salle_b, cote_b, centre, base=0, largeur=240, hauteur=450):
    """Ouvre un passage entre deux pièces séparées par un mur de ECART."""
    salle_a["ouv"].append((cote_a, centre, base, largeur, hauteur, ECART, False))
    salle_b["ouv"].append((cote_b, centre, base, largeur, hauteur, 0))


def salle(nom, x0, x1, z0, z1, h=H, sol=None, mur=None, plafond=None, y0=0):
    return {"nom": nom, "x0": x0, "x1": x1, "z0": z0, "z1": z1, "h": h, "y0": y0,
            "sol": sol or T["tomette"], "mur": mur or T["pierre"], "plafond": plafond or T["parquet"],
            "ouv": [], "trous_sol": []}


def construire(s):
    return piece(s["x0"], s["x1"], s["y0"], s["y0"] + s["h"], s["z0"], s["z1"], ouvertures=s["ouv"],
                 tex_sol=s["sol"], tex_mur=s["mur"], tex_plafond=s["plafond"],
                 sol=s["trous_sol"] or True)


def plan_mur(s, cote):
    return {"N": s["z0"], "S": s["z1"], "O": s["x0"], "E": s["x1"]}[cote]


def tableau(z, s, cote, centre, nom, surface, base=100, taille=600):
    """Tableau vers un niveau : trou dans le mur, image du jeu, niche invisible derrière
    dont le sol (type SURFACE_PAINTING_WARP_xx) déclenche le passage."""
    s["ouv"].append((cote, centre, base, taille, taille, 0))
    plan = plan_mur(s, cote)
    axe, n = g.COTES[cote]
    sens = -1 if cote in ("N", "O") else 1          # vers l'extérieur de la pièce
    fond = plan + sens * 400
    a, b = centre - taille // 2, centre + taille // 2
    bas_poche, haut_poche = base - 400, base + taille
    lo, hi = min(plan, fond), max(plan, fond)
    inv = dict(visible=False)
    if axe == "z":
        z.quads += [Quad(q.coins, q.normale, q.texture, surface, **inv) for q in rect("y", bas_poche, a, b, lo, hi, (0, 1, 0), "x")]
        for q in (rect("z", fond, a, b, bas_poche, haut_poche, n, "x") + rect("x", a, lo, hi, bas_poche, haut_poche, (1, 0, 0), "x")
                  + rect("x", b, lo, hi, bas_poche, haut_poche, (-1, 0, 0), "x") + rect("y", haut_poche, a, b, lo, hi, (0, -1, 0), "x")):
            z.quads.append(Quad(q.coins, q.normale, q.texture, **inv))
    else:
        z.quads += [Quad(q.coins, q.normale, q.texture, surface, **inv) for q in rect("y", bas_poche, lo, hi, a, b, (0, 1, 0), "x")]
        for q in (rect("x", fond, a, b, bas_poche, haut_poche, n, "x") + rect("z", a, lo, hi, bas_poche, haut_poche, (0, 0, 1), "x")
                  + rect("z", b, lo, hi, bas_poche, haut_poche, (0, 0, -1), "x") + rect("y", haut_poche, lo, hi, a, b, (0, -1, 0), "x")):
            z.quads.append(Quad(q.coins, q.normale, q.texture, **inv))
    # L'image, posée 3 unités devant le mur, côté pièce (visible, non solide).
    tex_bas, tex_haut = TABLEAUX[nom]
    p = plan - sens * 3
    mi = base + taille // 2
    for (y_a, y_b, tex) in ((base, mi, tex_bas), (mi, base + taille, tex_haut)):
        if axe == "z":
            # vue depuis la pièce : gauche/droite selon le côté
            g_, d_ = (a, b) if cote == "N" else (b, a)
            coins = [(g_, y_b, p), (d_, y_b, p), (d_, y_a, p), (g_, y_a, p)]
        else:
            g_, d_ = (b, a) if cote == "O" else (a, b)
            coins = [(p, y_b, g_), (p, y_b, d_), (p, y_a, d_), (p, y_a, g_)]
        uv = [(0, 0), (2048, 0), (2048, 1024), (0, 1024)]
        z.quads.append(Quad(coins, n, tex, uv=uv, solide=False))


def porte_obj(z, s, cote, centre, base, modele, comportement, param, vers_salle, decal=0):
    """Porte du jeu dans un mur de la pièce s. decal : position du plan de la porte
    par rapport au mur (vers l'extérieur), pour la centrer dans l'épaisseur du mur."""
    plan = plan_mur(s, cote)
    sens = -1 if cote in ("N", "O") else 1
    x, zz, angle = position_porte(cote, centre, plan + sens * decal, vers_salle)
    z.objets.append(obj(modele, x, base, zz, comportement, param, angle))


def escalier(x0, x1, z_bas, z_haut, h_total, marches, tex):
    """Volée de marches pleines, montant de z_bas vers z_haut."""
    q = []
    pas = (z_haut - z_bas) / marches
    for i in range(marches):
        za, zb = z_bas + pas * i, z_bas + pas * (i + 1)
        h = round(h_total * (i + 1) / marches)
        q += bloc(x0, x1, 0, h, int(round(min(za, zb))), int(round(max(za, zb))), tex)
    return q


# ---------------------------------------------------------------------------
# Le rez-de-chaussée
# ---------------------------------------------------------------------------

def rez_de_chaussee():
    z = Zone(1, spawn=(0, 0, -2600, 180), noeud_test=None, warps_defaut=False,
             ambiante=(0x78, 0x74, 0x6C), diffuse=(0xFF, 0xF4, 0xE0))

    vest   = salle("Vestibule",            -600,   600, -2950, -2150, h=700, sol=T["marbre"])
    hall   = salle("Grand hall",          -1100,  1100, -5300, -3050, h=1800, sol=T["marbre"])
    trone  = salle("Salle du trône",      -1100,  1100, -6400, -5400, h=550, sol=T["dallage"])
    couo   = salle("Couloir des portraits", -3400, -1200, -3350, -2800, h=700)
    coue   = salle("Couloir des armures",  1200,  3400, -3350, -2800, h=700)
    manger = salle("Salle à manger",      -3400, -1200, -5000, -3450, sol=T["parquet"], plafond=T["parquet"])
    cuis   = salle("Cuisine",             -3400, -2250, -6400, -5100, sol=T["dallage"])
    office = salle("Office",              -2150, -1200, -6400, -5100, sol=T["dallage"])
    biblio = salle("Bibliothèque",         1200,  3400, -5000, -3450, h=900, sol=T["parquet"])
    salon  = salle("Salon de l'aquarium",  2250,  3400, -6400, -5100, sol=T["marbre"])
    troph  = salle("Salle des trophées",   1200,  2150, -6400, -5100)
    salles = [vest, hall, trone, couo, coue, manger, cuis, office, biblio, salon, troph]

    # --- Passages ouverts -------------------------------------------------
    passage(vest, "N", hall, "S", 0, largeur=500, hauteur=500)
    passage(couo, "E", hall, "O", -3200)
    passage(coue, "O", hall, "E", -3200)

    # --- Passages avec portes (porte du jeu au milieu du mur) -------------
    def porte_entre(sa, ca, sb, cb, centre, modele, param):
        passage(sa, ca, sb, cb, centre, largeur=180, hauteur=300)
        porte_obj(z, sa, ca, centre, 0, modele, "bhvDoor", param, True, decal=ECART // 2)

    porte_entre(couo, "N", manger, "S", -2300, "MODEL_CASTLE_DOOR_0_STARS", 0)
    porte_entre(manger, "N", cuis, "S", -2825, "MODEL_CASTLE_DOOR_3_STARS", 3 << 24)
    porte_entre(manger, "N", office, "S", -1675, "MODEL_CASTLE_WOODEN_DOOR", 0)
    porte_entre(coue, "N", biblio, "S", 2300, "MODEL_CASTLE_DOOR_1_STAR", 1 << 24)
    porte_entre(biblio, "N", salon, "S", 2825, "MODEL_CASTLE_DOOR_3_STARS", 3 << 24)
    porte_entre(biblio, "N", troph, "S", 1675, "MODEL_CASTLE_WOODEN_DOOR", 0)

    # Salle du trône : portes à étoiles (8) dans un passage sous le balcon.
    passage(hall, "N", trone, "S", 0, largeur=180, hauteur=300)
    porte_obj(z, hall, "N", 0, 0, "MODEL_CASTLE_STAR_DOOR_8_STARS", "bhvStarDoor", 8 << 24, True, decal=ECART // 2)
    porte_obj(z, hall, "N", 0, 0, "MODEL_CASTLE_STAR_DOOR_8_STARS", "bhvStarDoor", 8 << 24, False, decal=ECART // 2)

    # --- Portes vers les autres lieux (warps du jeu d'origine) -----------
    # Entrée (vers le parc) : noeud 0 tourné vers l'extérieur, noeud 1 vers la pièce.
    vest["ouv"].append(("S", 0, 0, 180, 300, 300))
    porte_obj(z, vest, "S", 0, 0, "MODEL_CASTLE_CASTLE_DOOR", "bhvDoorWarp", 0x00 << 16, False)
    porte_obj(z, vest, "S", 0, 0, "MODEL_CASTLE_CASTLE_DOOR", "bhvDoorWarp", 0x01 << 16, True)
    # Étage (clé n°1) : en haut de l'escalier d'honneur, sur le balcon (y = 600).
    hall["ouv"].append(("N", 0, 600, 180, 300, 300))
    porte_obj(z, hall, "N", 0, 600, "MODEL_CASTLE_KEY_DOOR", "bhvDoorWarp", 0x01030000, True)
    porte_obj(z, hall, "N", 0, 600, "MODEL_CASTLE_KEY_DOOR", "bhvDoorWarp", 0x01040000, False)
    # Sous-sol (clé n°2) : escalier de service, au fond de l'office.
    office["ouv"].append(("N", -1675, 0, 180, 300, 300))
    porte_obj(z, office, "N", -1675, 0, "MODEL_CASTLE_KEY_DOOR", "bhvDoorWarp", 0x02050000, False)
    porte_obj(z, office, "N", -1675, 0, "MODEL_CASTLE_KEY_DOOR", "bhvDoorWarp", 0x02060000, True)
    # Cour (derrière le château) : au fond de la salle des trophées.
    troph["ouv"].append(("N", 1675, 0, 180, 300, 300))
    porte_obj(z, troph, "N", 1675, 0, "MODEL_CASTLE_WOODEN_DOOR", "bhvDoorWarp", 0x02 << 16, True)

    # --- Tableaux ----------------------------------------------------------
    tableau(z, manger, "O", -4225, "bob", "SURFACE_PAINTING_WARP_D3")
    tableau(z, cuis, "O", -5750, "ccm", "SURFACE_PAINTING_WARP_D6")
    tableau(z, biblio, "E", -4225, "wf", "SURFACE_PAINTING_WARP_D9")
    tableau(z, salon, "E", -5750, "jrb", "SURFACE_PAINTING_WARP_DC")
    # Retours des niveaux (étoile / mort), devant chaque tableau
    for (x, zz, ang, ok, mort) in ((-3150, -4225, 90, 0x32, 0x64), (-3150, -5750, 90, 0x33, 0x65),
                                   (3150, -4225, 270, 0x34, 0x66), (3150, -5750, 270, 0x35, 0x67)):
        z.objets.append(obj("MODEL_NONE", x, 0, zz, "bhvPaintingStarCollectWarp", ok << 16, ang))
        z.objets.append(obj("MODEL_NONE", x, 0, zz, "bhvPaintingDeathWarp", mort << 16, ang))

    # --- Secrets du jeu d'origine -------------------------------------------
    # Toboggan de la princesse : trou bas dans le mur du fond de l'office (il faut ramper).
    office["ouv"].append(("N", -1400, 0, 160, 130, 300))
    z.objets.append(obj("MODEL_NONE", -1400, 20, -6620, "bhvWarp", 0x000D0000))
    # Aquarium : vitre d'eau au fond du salon, on saute dedans.
    salon["ouv"].append(("N", 2825, 100, 400, 400, 300))
    z.objets.append(obj("MODEL_NONE", 2825, 100, -6520, "bhvWarp", 0x140C0000))   # rayon 200
    z.quads += rect("z", -6697, 2625, 3025, 100, 500, (0, 0, 1), T["eau"])
    z.objets.append(obj("MODEL_NONE", 2825, 400, -6100, "bhvAirborneStarCollectWarp", 0x27 << 16, 0))
    z.objets.append(obj("MODEL_NONE", 2825, 400, -6100, "bhvDeathWarp", 0x28 << 16, 0))
    # Trappe de Bowser au centre de la salle du trône (trou dans le sol + fosse).
    trone["trous_sol"] = [(-358, 358, -6206, -5594)]
    # Le fond de la fosse est juste sous la zone de passage (haute de 50 seulement) :
    # Mario la touche forcément en atterrissant, même s'il tombe vite.
    z.quads += piece(-400, 400, -400, 0, -6250, -5550, plafond=False, tex_sol=T["dallage"], tex_mur=T["dallage"])
    z.objets += [
        obj("MODEL_NONE", 0, 0, -5900, "bhvCastleFloorTrap", 0x00140000),
        obj("MODEL_NONE", 0, -380, -5900, "bhvWarp", 0x300B0000),
        obj("MODEL_NONE", 0, -380, -5900, "bhvLaunchStarCollectWarp", 0x24 << 16, 180),
        obj("MODEL_NONE", 0, -380, -5900, "bhvLaunchDeathWarp", 0x25 << 16, 180),
    ]
    # Tour des ailes : regarder le puits de lumière du hall (10 étoiles).
    z.quads += [Quad(q.coins, q.normale, q.texture, "SURFACE_LOOK_UP_WARP")
                for q in rect("y", 12, -250, 250, -3750, -3250, (0, 1, 0), T["marbre"])]   # au-dessus du tapis
    z.quads += rect("y", 1798, -250, 250, -3750, -3250, (0, -1, 0), T["lumiere"])

    # --- Décor -------------------------------------------------------------
    # Escalier d'honneur : deux volées le long des murs, jusqu'au balcon (y = 600).
    z.quads += escalier(-1100, -800, -3700, -4900, 600, 12, T["marbre"])
    z.quads += escalier(800, 1100, -3700, -4900, 600, 12, T["marbre"])
    z.quads += bloc(-1100, 1100, 520, 600, -5300, -4900, T["marbre"], dessous=True)    # balcon
    z.quads += bloc(-400, 400, 0, 10, -4900, -3100, T["tapis"])                        # tapis du hall
    z.quads += bloc(-200, 200, 0, 10, -2900, -2200, T["tapis"])                        # tapis du vestibule
    z.quads += bloc(-2700, -1900, 0, 180, -4500, -3950, T["parquet"])                  # table
    z.quads += bloc(-3350, -2350, 0, 250, -6400, -6200, T["dallage"])                  # plan de travail
    z.quads += bloc(1200, 1350, 0, 600, -4850, -3600, T["parquet"])                    # rayonnage
    z.quads += bloc(1600, 2400, 0, 120, -4400, -4000, T["parquet"])                    # table de lecture
    z.quads += bloc(-200, 200, 0, 250, -6400, -6200, T["tapis"])                       # trône

    for s in salles:
        z.quads += construire(s)

    # --- Personnages ---------------------------------------------------------
    z.objets += [
        obj("MODEL_TOAD", -700, 0, -3600, "bhvToadMessage", 133 << 24, 90),
        obj("MODEL_TOAD", 2700, 0, -3075, "bhvToadMessage", 134 << 24, 270),
        obj("MODEL_TOAD", -1600, 0, -4700, "bhvToadMessage", 135 << 24, 180),
    ]

    # --- Points d'arrivée et noeuds de warp attendus par le reste du jeu ---
    cx, cz = 0, -4300
    z.objets += [
        obj("MODEL_NONE", 0, 0, -2600, "bhvInstantActiveWarp", 0x0A << 16, 180),    # warp_to_level()
        obj("MODEL_NONE", 0, 600, -5100, "bhvInstantActiveWarp", 0x1E << 16, 0),
        obj("MODEL_NONE", 0, 0, -3400, "bhvInstantActiveWarp", 0x1F << 16, 180),
        obj("MODEL_NONE", cx, 900, cz, "bhvAirborneWarp", 0x20 << 16, 180),
        obj("MODEL_NONE", cx, 900, cz, "bhvAirborneDeathWarp", 0x21 << 16, 180),
        obj("MODEL_NONE", cx, 900, cz, "bhvHardAirKnockBackWarp", 0x22 << 16, 180),
        obj("MODEL_NONE", cx, 900, cz, "bhvDeathWarp", 0x23 << 16, 180),
        obj("MODEL_NONE", cx, 900, cz, "bhvAirborneStarCollectWarp", 0x26 << 16, 0),
    ]
    W = lambda i, lvl, a, n: "WARP_NODE(0x%02X, %s, 0x%02X, 0x%02X, WARP_NO_CHECKPOINT)," % (i, lvl, a, n)
    z.warps += [W(0x00, "LEVEL_CASTLE_GROUNDS", 1, 0x00), W(0x01, "LEVEL_CASTLE_GROUNDS", 1, 0x01),
                W(0x02, "LEVEL_CASTLE_COURTYARD", 1, 0x01),
                W(0x03, "LEVEL_CASTLE", 2, 0x00), W(0x04, "LEVEL_CASTLE", 2, 0x01),
                W(0x05, "LEVEL_CASTLE", 3, 0x00), W(0x06, "LEVEL_CASTLE", 3, 0x01),
                W(0x0A, "LEVEL_CASTLE", 1, 0x0A),
                W(0x0B, "LEVEL_BITDW", 1, 0x0A), W(0x0C, "LEVEL_SA", 1, 0x0A), W(0x0D, "LEVEL_PSS", 1, 0x0A),
                W(0xF1, "LEVEL_CASTLE_GROUNDS", 1, 0x03), W(0xF2, "LEVEL_TOTWC", 1, 0x0A)]
    for n in list(range(0x1E, 0x29)) + [0x32, 0x33, 0x34, 0x35, 0x64, 0x65, 0x66, 0x67]:
        z.warps.append(W(n, "LEVEL_CASTLE", 1, n))
    for i, lvl in enumerate(["LEVEL_BOB"] * 3 + ["LEVEL_CCM"] * 3 + ["LEVEL_WF"] * 3 + ["LEVEL_JRB"] * 3):
        z.warps.append("PAINTING_WARP_NODE(0x%02X, %s, 0x01, 0x0A, WARP_NO_CHECKPOINT)," % (i, lvl))
    return z


# ---------------------------------------------------------------------------
# Reprise de l'étage et du sous-sol d'origine
# ---------------------------------------------------------------------------

def morceaux_origine():
    src = open(os.path.join(ORIGINE, "script_origine.c"), encoding="utf-8").read()
    src = re.sub(r"DIALOG_(\d+) << 24", lambda m: "0x%08X" % (int(m.group(1)) << 24), src)

    def bloc_entre(debut, fin):
        i = src.index(debut)
        j = src.index(fin, i)
        return src[i:j + len(fin)]

    locaux = "\n\n".join(bloc_entre("static const LevelScript script_func_local_%d[] = {" % k, "};") for k in (2, 3, 4))
    entete_l = [l for l in bloc_entre("JUMP_LINK(script_func_global_16)", "castle_geo_000F00),\n\n").splitlines()
                if "JUMP_LINK" in l or "LOAD_MODEL_FROM_GEO" in l]
    entete = "\n".join("\t" + l.strip() for l in entete_l) + "\n"
    aires = "\n" + bloc_entre("    AREA(/*index*/ 2, castle_geo_001858),", "END_AREA(),") + "\n\n" \
          + bloc_entre("    AREA(/*index*/ 3, castle_geo_001C10),", "END_AREA(),") + "\n"
    return locaux, entete, aires


def main():
    z = rez_de_chaussee()
    locaux, entete, aires = morceaux_origine()
    g.ecrire_niveau("castle_inside", "LEVEL_CASTLE", [z], entete=entete, scripts_locaux=locaux, aires_supp=aires)
    dossier = os.path.join(g.DOSSIER_MOD, "levels", "castle_inside")
    for a in (2, 3):
        os.makedirs(os.path.join(dossier, "area_%d" % a), exist_ok=True)
        for f in ("room", "macro"):
            contenu = open(os.path.join(ORIGINE, "area_%d_%s.inc.c" % (a, f)), encoding="utf-8").read()
            with open(os.path.join(dossier, "area_%d" % a, "%s.inc.c" % f), "w", encoding="utf-8", newline="\n") as fh:
                fh.write(contenu)


if __name__ == "__main__":
    main()
