"""Vérification automatique d'un niveau généré (appelée par ecrire_niveau, pour chaque niveau).

Ce qu'on cherche, zone par zone :
  1. Faces superposées (même plan, même sens, qui se recouvrent) : elles clignotent à l'écran
     (« z-fighting »). C'est le bug de texture le plus courant.
  2. Faces retournées : une face visible dont le devant est à l'intérieur d'un volume plein (on
     verrait l'intérieur, ou rien, depuis l'extérieur).
  3. Sols qui se chevauchent de peu (le terrain qui perce un plancher, deux dalles décalées) :
     bosses et clignotements.
  4. Objets dans les murs ou dans le sol, ennemis et personnages en l'air.

Le rapport complet est écrit dans outils/rapports/<niveau>.txt ; un résumé s'affiche. Une carte
(vue de dessus, problèmes en rouge) est dessinée si la variable d'environnement VERIF_CARTES donne
un dossier.
"""
import math
import os
import re
from collections import defaultdict

DOSSIER_RAPPORTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "rapports")

# Objets qui doivent être posés au sol (à moins de SOL_MAX au-dessus d'un sol).
POSES_AU_SOL = ("GOOMBA", "TOAD", "SIGNPOST", "TREE", "KOOPA_FLAG", "CHUCKYA", "BOBOMB", "PIRANHA",
                "UKIKI", "KOOPA", "BULLY", "WHOMP", "SPINDRIFT", "MR_BLIZZARD", "POKEY", "CHAIN_CHOMP")
SOL_MAX = 40
CELLULE = 1000


def _sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def _dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


class Tri:
    __slots__ = ("p", "n", "d", "q", "bb", "id")

    def __init__(self, p, q, i):
        self.p = p
        n = _cross(_sub(p[1], p[0]), _sub(p[2], p[0]))
        l = math.sqrt(_dot(n, n)) or 1.0
        n = (n[0] / l, n[1] / l, n[2] / l)
        if _dot(n, q.normale) < 0:
            n = (-n[0], -n[1], -n[2])
        self.n = n
        self.d = _dot(n, p[0])
        self.q = q
        self.id = i
        xs, ys, zs = [v[0] for v in p], [v[1] for v in p], [v[2] for v in p]
        self.bb = (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def _triangles(quads):
    tris = []
    for q in quads:
        a, b, c, d = q.ordonnes()
        for t in ((a, b, c), (a, c, d)):
            if _cross(_sub(t[1], t[0]), _sub(t[2], t[0])) != (0, 0, 0):
                tris.append(Tri(t, q, len(tris)))
    return tris


# --- géométrie 2D ------------------------------------------------------------------------------

def _proj(p, axe):
    return (p[1], p[2]) if axe == 0 else ((p[0], p[2]) if axe == 1 else (p[0], p[1]))


def _aire(poly):
    s = 0.0
    for i in range(len(poly)):
        x0, y0 = poly[i]
        x1, y1 = poly[(i + 1) % len(poly)]
        s += x0 * y1 - x1 * y0
    return s / 2


def _clip(sujet, coupe):
    """Intersection de deux polygones convexes (Sutherland-Hodgman). `coupe` dans le sens direct."""
    sortie = sujet
    for i in range(len(coupe)):
        if not sortie:
            break
        a, b = coupe[i], coupe[(i + 1) % len(coupe)]
        entree, sortie = sortie, []

        def dedans(p):
            return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0]) >= -1e-9

        def inter(p, q):
            x1, y1, x2, y2 = p[0], p[1], q[0], q[1]
            x3, y3, x4, y4 = a[0], a[1], b[0], b[1]
            den = (x1 - x2) * (y3 - y4) - (y1 - y2) * (x3 - x4)
            if abs(den) < 1e-12:
                return q
            t = ((x1 - x3) * (y3 - y4) - (y1 - y3) * (x3 - x4)) / den
            return (x1 + t * (x2 - x1), y1 + t * (y2 - y1))
        for j in range(len(entree)):
            p, q = entree[j], entree[(j + 1) % len(entree)]
            if dedans(q):
                if not dedans(p):
                    sortie.append(inter(p, q))
                sortie.append(q)
            elif dedans(p):
                sortie.append(inter(p, q))
    return sortie


def _direct(poly):
    return poly if _aire(poly) >= 0 else poly[::-1]


def _recouvrement(t1, t2):
    axe = max(range(3), key=lambda k: abs(t1.n[k]))
    a = _direct([_proj(p, axe) for p in t1.p])
    b = _direct([_proj(p, axe) for p in t2.p])
    inter = _clip(a, b)
    if len(inter) < 3:
        return 0.0
    # aire réelle (projection corrigée de l'inclinaison)
    return abs(_aire(inter)) / max(abs(t1.n[axe]), 1e-6)


# --- index spatial -----------------------------------------------------------------------------

class Index:
    """Triangles rangés par colonnes (x, z) de CELLULE de côté."""

    def __init__(self, tris):
        self.col = defaultdict(list)
        for t in tris:
            x0, x1, _, _, z0, z1 = t.bb
            for cx in range(int(x0 // CELLULE), int(x1 // CELLULE) + 1):
                for cz in range(int(z0 // CELLULE), int(z1 // CELLULE) + 1):
                    self.col[(cx, cz)].append(t)

    def colonne(self, x, z):
        return self.col.get((int(x // CELLULE), int(z // CELLULE)), ())


def _hauteur_dans(t, x, z):
    """Hauteur du plan du triangle en (x, z) si le point est dedans (projection verticale)."""
    if abs(t.n[1]) < 1e-6:
        return None
    (x0, _, z0), (x1, _, z1), (x2, _, z2) = t.p
    den = (z1 - z2) * (x0 - x2) + (x2 - x1) * (z0 - z2)
    if den == 0:
        return None
    l0 = ((z1 - z2) * (x - x2) + (x2 - x1) * (z - z2)) / den
    l1 = ((z2 - z0) * (x - x2) + (x0 - x2) * (z - z2)) / den
    l2 = 1 - l0 - l1
    if min(l0, l1, l2) < -1e-6:
        return None
    return (t.d - t.n[0] * x - t.n[2] * z) / t.n[1]


def _coupes_verticales(index, x, y, z, sauf=None):
    """(premier triangle au-dessus, premier triangle en dessous) le long de la verticale.
    sauf : une hauteur dont on ignore les faces (la face qu'on teste et celles collées à elle)."""
    haut, bas = None, None
    for t in index.colonne(x, z):
        if t.bb[0] > x or t.bb[1] < x or t.bb[4] > z or t.bb[5] < z:
            continue
        h = _hauteur_dans(t, x, z)
        if h is None or (sauf is not None and abs(h - sauf) < 2):
            continue
        if h > y and (haut is None or h < haut[0]):
            haut = (h, t)
        elif h <= y and (bas is None or h > bas[0]):
            bas = (h, t)
    return haut, bas


def _a_l_air(index, x, y, z, sauf=None):
    """Vrai si rien ne fait penser qu'on est dans un volume : au-dessus, rien ou une face tournée
    vers le bas (un plafond) ; en dessous, rien ou une face tournée vers le haut (un sol)."""
    haut, bas = _coupes_verticales(index, x, y, z, sauf)
    return (haut is None or haut[1].n[1] < -0.01) and (bas is None or bas[1].n[1] > 0.01)


def _dans_le_plein(index, x, y, z, sauf=None):
    """Vrai si le point est enfermé dans un volume : la face juste au-dessus est vue par en dessous
    alors qu'elle regarde vers le haut (on est sous le dessus d'un bloc), et la face juste en dessous
    regarde vers le bas (on est au-dessus du dessous d'un bloc)."""
    haut, bas = _coupes_verticales(index, x, y, z, sauf)
    if haut is None or bas is None:
        return False
    return haut[1].n[1] > 0.01 and bas[1].n[1] < -0.01


# --- les vérifications -------------------------------------------------------------------------

def faces_superposees(tris, ecart=3.0, aire_min=900.0, index=None):
    """Deux faces visibles dans le même plan, de textures différentes, qui se recouvrent : le
    z-buffer les départage au hasard, ça clignote. (À plat, si le devant de la zone commune est
    enfermé dans un volume, personne ne la voit : on l'ignore.)"""
    vis = [t for t in tris if t.q.visible and not getattr(t.q, "decal", False)]
    groupes = defaultdict(list)
    for t in vis:
        cle_n = tuple(int(round(v * 40)) for v in t.n)
        x0, x1, y0, y1, z0, z1 = t.bb
        for cx in range(int(x0 // CELLULE), int(x1 // CELLULE) + 1):
            for cy in range(int(y0 // CELLULE), int(y1 // CELLULE) + 1):
                for cz in range(int(z0 // CELLULE), int(z1 // CELLULE) + 1):
                    groupes[(cle_n, cx, cy, cz)].append(t)
    vus, res = set(), []
    for liste in groupes.values():
        for i in range(len(liste)):
            a = liste[i]
            for j in range(i + 1, len(liste)):
                b = liste[j]
                if a.q is b.q:
                    continue
                cle = (min(a.id, b.id), max(a.id, b.id))
                if cle in vus:
                    continue
                vus.add(cle)
                if _dot(a.n, b.n) < 0.999 or abs(a.d - b.d) > ecart:
                    continue
                if a.bb[1] < b.bb[0] or b.bb[1] < a.bb[0] or a.bb[5] < b.bb[4] or b.bb[5] < a.bb[4] \
                        or a.bb[3] < b.bb[2] or b.bb[3] < a.bb[2]:
                    continue
                if a.q.texture == b.q.texture:
                    continue        # même texture (placage selon la position) : mêmes pixels, pas de clignotement
                s = _recouvrement(a, b)
                if s < aire_min:
                    continue
                if index is not None and abs(a.n[1]) > 0.9:
                    x = (max(a.bb[0], b.bb[0]) + min(a.bb[1], b.bb[1])) / 2
                    zz = (max(a.bb[4], b.bb[4]) + min(a.bb[5], b.bb[5])) / 2
                    y = (a.bb[2] + a.bb[3]) / 2
                    devant = y + 3 * (1 if a.n[1] > 0 else -1)
                    if _dans_le_plein(index, x, devant, zz):
                        continue
                res.append((a, b, s))
    return res


def _aire_quad(q):
    a, b, c, d = q.ordonnes()
    n = _cross(_sub(c, a), _sub(d, b))
    return 0.5 * math.sqrt(_dot(n, n))


def decalques_auto(quads):
    """Correction automatique des faces superposées : quand deux faces visibles sont exactement
    dans le même plan, celle qui est « posée » sur l'autre passe en décalque (couche
    LAYER_OPAQUE_DECAL, dessinée par-dessus sans clignoter). Celle qui est posée : celle qui
    recouvre le plus de faces de l'autre texture (un tapis sur un dallage), sinon la plus petite
    (un seuil de porte sur le sol). Renvoie le nombre de faces passées en décalque."""
    tris = _triangles([q for q in quads if q.visible and not getattr(q, "transparent", False)])
    paires = faces_superposees(tris, ecart=0.5, aire_min=100.0)
    voisins = defaultdict(set)
    for a, b, s in paires:
        voisins[id(a.q)].add(id(b.q))
        voisins[id(b.q)].add(id(a.q))
    n = 0
    for a, b, s in paires:
        qa, qb = a.q, b.q
        if getattr(qa, "decal", False) or getattr(qb, "decal", False):
            continue
        va, vb = len(voisins[id(qa)]), len(voisins[id(qb)])
        if va != vb:
            pose = qa if va > vb else qb
        else:
            pose = qa if _aire_quad(qa) <= _aire_quad(qb) else qb
        pose.decal = True
        n += 1
    return n


def faces_retournees(tris, index, propres=None):
    """(propres : les quads dessinés exprès ; les dessous ajoutés automatiquement sous les sols
    sont cachés par construction, on ne les regarde pas.)"""
    res = []
    for t in tris:
        if not t.q.visible or getattr(t.q, "transparent", False):
            continue
        if propres is not None and id(t.q) not in propres:
            continue
        cx = sum(p[0] for p in t.p) / 3
        cy = sum(p[1] for p in t.p) / 3
        cz = sum(p[2] for p in t.p) / 3
        # un peu devant la face : dans le plein ; un peu derrière : à l'air libre -> retournée
        # (devant et derrière dans le plein : une face cachée, sans importance)
        sauf = cy if abs(t.n[1]) > 0.5 else None      # face à plat : on ignore son plan
        av = _dans_le_plein(index, cx + t.n[0] * 12, cy + t.n[1] * 12, cz + t.n[2] * 12, sauf)
        if av and _a_l_air(index, cx - t.n[0] * 12, cy - t.n[1] * 12, cz - t.n[2] * 12, sauf):
            res.append(t)
    return res


def sols_chevauches(tris, index, pas=100, ecart=(0.5, 2.5)):
    """Points où deux sols visibles et opaques de textures différentes sont presque au même niveau
    (de 0,5 à 2,5 unités) : de loin, ils peuvent clignoter comme des faces superposées."""
    sols = [t for t in tris if t.q.visible and t.n[1] > 0.01 and not getattr(t.q, "transparent", False)
            and not getattr(t.q, "decal", False)]
    idx = Index(sols)
    xs = [v for t in sols for v in (t.bb[0], t.bb[1])]
    zs = [v for t in sols for v in (t.bb[4], t.bb[5])]
    if not xs:
        return []
    res = []
    for x in range(int(min(xs)) // pas * pas, int(max(xs)) + 1, pas):
        for z in range(int(min(zs)) // pas * pas, int(max(zs)) + 1, pas):
            hs = []
            for t in idx.colonne(x + 0.5, z + 0.5):
                if t.bb[0] > x or t.bb[1] < x or t.bb[4] > z or t.bb[5] < z:
                    continue
                h = _hauteur_dans(t, x + 0.5, z + 0.5)
                if h is not None:
                    hs.append((h, t))
            hs.sort(key=lambda v: v[0])
            for (h0, t0), (h1, t1) in zip(hs, hs[1:]):
                if ecart[0] < h1 - h0 <= ecart[1] and t0.q.texture != t1.q.texture:
                    res.append((x, z, h0, h1, t0.q.texture, t1.q.texture))
    return res


def passages_bas(tris, pas=50, hauteur_mario=160):
    """Points où un sol praticable (solide, pas trop raide) a, juste au-dessus, un plafond solide à
    moins de la taille de Mario : un recoin où il se coince (sous une rampe trop mince, sous une
    planche posée trop bas, dans un mur qui n'a qu'une face...)."""
    sol = [t for t in tris if t.q.solide and (t.n[1] > 0.7 or t.n[1] < -0.01)]
    idx = Index(sol)
    xs = [v for t in sol for v in (t.bb[0], t.bb[1])]
    zs = [v for t in sol for v in (t.bb[4], t.bb[5])]
    if not xs:
        return []
    res, vus = [], set()
    for x in range(int(min(xs)) // pas * pas, int(max(xs)) + 1, pas):
        for z in range(int(min(zs)) // pas * pas, int(max(zs)) + 1, pas):
            hs = []
            for t in idx.colonne(x + 0.5, z + 0.5):
                if t.bb[0] > x + 0.5 or t.bb[1] < x + 0.5 or t.bb[4] > z + 0.5 or t.bb[5] < z + 0.5:
                    continue
                h = _hauteur_dans(t, x + 0.5, z + 0.5)
                if h is not None:
                    hs.append((h, t))
            hs.sort(key=lambda v: v[0])
            for (h0, t0), (h1, t1) in zip(hs, hs[1:]):
                if t0.n[1] > 0.7 and t1.n[1] < -0.01 and 5 < h1 - h0 < hauteur_mario:
                    cle = (t0.q.texture, t1.q.texture, int(h0) // 200, x // 400, z // 400)
                    if cle in vus:
                        continue
                    vus.add(cle)
                    res.append((x, z, h0, h1, t0.q.texture, t1.q.texture))
    return res


def sols_ignores(tris, index, pas=50):
    """Simule le choix du sol par le moteur : il range les sols par la hauteur de leur premier sommet
    (le générateur y met le plus haut), du plus haut au plus bas, et prend le PREMIER qui n'est pas
    à plus de 78 au-dessus de Mario, pas le plus haut. Signale les points où Mario, debout sur un sol,
    se verrait attribuer un sol plus bas : il tomberait à travers (rampe posée sur un gradin…)."""
    sols = [t for t in tris if t.q.solide and t.n[1] > 0.01]
    idx = Index(sols)
    xs = [v for t in sols for v in (t.bb[0], t.bb[1])]
    zs = [v for t in sols for v in (t.bb[4], t.bb[5])]
    if not xs:
        return []
    res, vus = [], set()
    for x in range(int(min(xs)) // pas * pas, int(max(xs)) + 1, pas):
        for z in range(int(min(zs)) // pas * pas, int(max(zs)) + 1, pas):
            px, pz = x + 0.5, z + 0.5
            hs = []
            for t in idx.colonne(px, pz):
                if t.bb[0] > px or t.bb[1] < px or t.bb[4] > pz or t.bb[5] < pz:
                    continue
                h = _hauteur_dans(t, px, pz)
                if h is not None:
                    hs.append((h, t))
            if len(hs) < 2:
                continue
            ordre = sorted(hs, key=lambda v: (-v[1].bb[3], v[1].id))
            for h0, t0 in hs:
                if t0.n[1] < 0.7 or not _a_l_air(index, px, h0 + 20, pz):
                    continue
                choisi = next(((h, t) for h, t in ordre if h0 >= h - 78), None)
                if choisi is not None and choisi[0] < h0 - 5:
                    cle = (t0.q.texture, choisi[1].q.texture, int(h0) // 200, x // 400, z // 400)
                    if cle not in vus:
                        vus.add(cle)
                        res.append((x, z, h0, choisi[0], t0.q.texture, choisi[1].q.texture))
    return res


RE_OBJ = re.compile(r"OBJECT\(([A-Z0-9_]+),\s*(-?\d+),\s*(-?\d+),\s*(-?\d+),.*?,\s*(\w+)\),")


def objets_mal_places(objets, index_solide):
    res = []
    for o in objets:
        m = RE_OBJ.search(o)
        if not m:
            continue
        modele, x, y, z, comp = m.group(1), int(m.group(2)), int(m.group(3)), int(m.group(4)), m.group(5)
        if modele in ("MODEL_NONE",) or "Warp" in comp:
            continue
        if _dans_le_plein(index_solide, x + 0.5, y + 30, z + 0.5):
            res.append((modele, comp, x, y, z, "dans un volume plein"))
            continue
        if any(k in modele for k in POSES_AU_SOL):
            haut, bas = _coupes_verticales(index_solide, x + 0.5, y + 1, z + 0.5)
            if haut is not None and haut[1].n[1] > 0.01 and haut[0] - y < 400:
                res.append((modele, comp, x, y, z, "sous le sol (%d dessous)" % (haut[0] - y)))
            elif bas is None:
                res.append((modele, comp, x, y, z, "aucun sol dessous"))
            elif y - bas[0] > SOL_MAX:
                res.append((modele, comp, x, y, z, "en l'air (%d au-dessus du sol)" % (y - bas[0])))
    return res


def _lieu(t):
    xs = [p[0] for p in t.p]
    ys = [p[1] for p in t.p]
    zs = [p[2] for p in t.p]
    return "x %d..%d y %d..%d z %d..%d" % (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def verifier_zone(nom, z, quads):
    tris = _triangles(quads)
    # les volumes : sans les dessous ajoutés automatiquement (collés aux sols, ils brouillent le
    # « dedans / dehors »)
    propres = set(id(q) for q in z.quads)
    index = Index([t for t in tris if id(t.q) in propres])
    solides = [t for t in tris if t.q.solide]
    index_solide = Index(solides)
    sup = faces_superposees(tris, index=index)
    ret = faces_retournees(tris, index, propres)
    chev = sols_chevauches(tris, index)
    bas = passages_bas(tris)
    ign = sols_ignores(tris, index)
    objs = objets_mal_places(z.objets, index_solide)
    lignes = ["== %s, zone %d : %d triangles (%d solides)" % (nom, z.index, len(tris), len(solides))]
    lignes.append("-- %d faces superposées (clignotent)" % len(sup))
    for a, b, s in sorted(sup, key=lambda v: -v[2]):
        lignes.append("   %s / %s  recouvrement %d  ecart %.1f  %s" % (a.q.texture, b.q.texture, s, abs(a.d - b.d), _lieu(a)))
    lignes.append("-- %d faces retournées (le devant est dans un volume plein)" % len(ret))
    for t in ret:
        lignes.append("   %s  normale (%.2f, %.2f, %.2f)  %s" % (t.q.texture, t.n[0], t.n[1], t.n[2], _lieu(t)))
    lignes.append("-- %d points où deux sols se chevauchent de peu" % len(chev))
    for (x, zz, h0, h1, t0, t1) in chev:
        lignes.append("   x %d z %d : %s à %.0f, %s à %.0f" % (x, zz, t0, h0, t1, h1))
    lignes.append("-- %d passages trop bas (sol + plafond à moins de 160 : Mario s'y coince)" % len(bas))
    for (x, zz, h0, h1, t0, t1) in bas:
        lignes.append("   x %d z %d : sol %s à %.0f, plafond %s à %.0f" % (x, zz, t0, h0, t1, h1))
    lignes.append("-- %d sols ignorés par le moteur (il prend un sol plus bas : Mario passe à travers)" % len(ign))
    for (x, zz, h0, h1, t0, t1) in ign:
        lignes.append("   x %d z %d : debout sur %s à %.0f, le moteur prend %s à %.0f" % (x, zz, t0, h0, t1, h1))
    lignes.append("-- %d objets mal placés" % len(objs))
    for (mo, co, x, y, zz, quoi) in objs:
        lignes.append("   %s (%s) en %d %d %d : %s" % (mo, co, x, y, zz, quoi))
    resume = "%s zone %d : %d superposées, %d retournées, %d chevauchements, %d passages bas, %d sols ignorés, %d objets mal placés" % (
        nom, z.index, len(sup), len(ret), len(chev), len(bas), len(ign), len(objs))
    carte(nom, z, tris, sup, ret, chev, objs)
    return lignes, resume, (len(sup), len(ret), len(chev), len(bas), len(ign), len(objs))


def carte(nom, z, tris, sup, ret, chev, objs):
    dossier = os.environ.get("VERIF_CARTES")
    if not dossier:
        return
    try:
        from PIL import Image, ImageDraw
    except ImportError:
        return
    xs = [v for t in tris for v in (t.bb[0], t.bb[1])]
    zs = [v for t in tris for v in (t.bb[4], t.bb[5])]
    x0, x1, z0, z1 = min(xs), max(xs), min(zs), max(zs)
    k = 1400.0 / max(x1 - x0, z1 - z0, 1)
    im = Image.new("RGB", (int((x1 - x0) * k) + 20, int((z1 - z0) * k) + 20), (30, 30, 30))
    dr = ImageDraw.Draw(im)

    def P(x, zz):
        return (10 + (x - x0) * k, 10 + (zz - z0) * k)
    for t in tris:
        if t.n[1] > 0.3 and t.q.visible:
            g = max(40, min(255, int(60 + (t.bb[3] + 3000) / 40)))
            dr.polygon([P(p[0], p[2]) for p in t.p], fill=(g // 2, g, g // 2))
    for a, b, s in sup:
        dr.polygon([P(p[0], p[2]) for p in a.p], outline=(255, 0, 0), fill=(255, 0, 0))
    for t in ret:
        dr.polygon([P(p[0], p[2]) for p in t.p], outline=(255, 0, 255))
    for (x, zz, *_r) in chev:
        cx, cy = P(x, zz)
        dr.rectangle([cx - 1, cy - 1, cx + 1, cy + 1], fill=(255, 160, 0))
    for (_m, _c, x, y, zz, _q) in objs:
        cx, cy = P(x, zz)
        dr.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], outline=(0, 200, 255), width=2)
    os.makedirs(dossier, exist_ok=True)
    im.save(os.path.join(dossier, "%s_z%d.png" % (nom, z.index)))


def verifier(nom, zones, dessins):
    """zones : les Zone du niveau ; dessins : pour chaque zone, la liste des quads dessinés."""
    os.makedirs(DOSSIER_RAPPORTS, exist_ok=True)
    tout = []
    for z, quads in zip(zones, dessins):
        lignes, resume, _n = verifier_zone(nom, z, quads)
        tout += lignes + [""]
        print("  Vérification : " + resume)
    with open(os.path.join(DOSSIER_RAPPORTS, nom + ".txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(tout))


def poser_au_sol(z, quads=None, marge=200):
    """Recale à la hauteur du sol les objets qui doivent y être posés (POSES_AU_SOL) : sur un terrain
    bosselé, un ennemi posé à y = 0 se retrouve sous une bosse, ou en l'air dans un creux."""
    tris = [t for t in _triangles(quads or z.quads) if t.q.solide and t.n[1] > 0.01]
    index = Index(tris)
    nouveaux = []
    for o in z.objets:
        m = RE_OBJ.search(o)
        if m and any(k in m.group(1) for k in POSES_AU_SOL):
            x, y, zz = int(m.group(2)), int(m.group(3)), int(m.group(4))
            _, bas = _coupes_verticales(index, x + 0.5, y + marge, zz + 0.5)
            if bas is not None and abs(bas[0] - y) < marge and int(round(bas[0])) != y:
                debut = o[:m.start(3)]
                o = debut + str(int(math.ceil(bas[0]))) + o[m.end(3):]
        nouveaux.append(o)
    z.objets[:] = nouveaux
