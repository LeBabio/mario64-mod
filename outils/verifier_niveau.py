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
    # Un décalque n'est dessiné que là où une face est déjà dessinée exactement dessous : s'il
    # dépasse de sa face d'appui, on voit À TRAVERS la partie qui dépasse (murs « à moitié
    # transparents »). On ne passe donc en décalque qu'une face entièrement recouverte ; sinon on
    # la décolle de 2 unités vers l'avant (plus de clignotement, et rien de transparent).
    couvert = defaultdict(float)
    for a, b, s in paires:
        couvert[id(a.q)] += s
        couvert[id(b.q)] += s
    def entiere(q):
        return couvert[id(q)] >= 0.98 * _aire_quad(q)
    n = 0
    for a, b, s in paires:
        qa, qb = a.q, b.q
        if getattr(qa, "decal", False) or getattr(qb, "decal", False) \
                or getattr(qa, "decolle", False) or getattr(qb, "decolle", False):
            continue
        va, vb = len(voisins[id(qa)]), len(voisins[id(qb)])
        if va != vb:
            pose = qa if va > vb else qb
        else:
            pose = qa if _aire_quad(qa) <= _aire_quad(qb) else qb
        autre = qb if pose is qa else qa
        if not entiere(pose) and entiere(autre):
            pose, autre = autre, pose
        if entiere(pose):
            pose.decal = True
        else:
            nu = _normale_unite(pose.normale)
            pose.coins = [(c[0] + nu[0] * 2, c[1] + nu[1] * 2, c[2] + nu[2] * 2) for c in pose.coins]
            pose.decolle = True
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
        # (et encore dans le plein 30 plus loin : le haut d'un poteau caché dans l'épaisseur d'un toit
        # n'est pas une face retournée)
        if av and _dans_le_plein(index, cx + t.n[0] * 30, cy + t.n[1] * 30, cz + t.n[2] * 30, sauf) \
                and _a_l_air(index, cx - t.n[0] * 12, cy - t.n[1] * 12, cz - t.n[2] * 12, sauf):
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


# --- murs minces et murs à une seule face -----------------------------------------------------
# Dans le moteur, un mur ne repousse Mario que vers son devant, dès qu'il est à moins de 50 de son
# plan, d'un côté comme de l'autre. Un mur fait d'une seule face se traverse donc par derrière, et
# une dalle plus mince qu'EP_MIN se traverse en courant.
EP_MIN = 30
EP_AUTO = 60


def _inter_rayon(t, o, d):
    """Distance le long du rayon o + s.d jusqu'au triangle t (Möller-Trumbore), ou None."""
    a, b, c = t.p
    e1, e2 = _sub(b, a), _sub(c, a)
    h = _cross(d, e2)
    det = _dot(e1, h)
    if abs(det) < 1e-9:
        return None
    f = 1.0 / det
    sv = _sub(o, a)
    u = f * _dot(sv, h)
    if u < -1e-6 or u > 1 + 1e-6:
        return None
    qv = _cross(sv, e1)
    v = f * _dot(d, qv)
    if v < -1e-6 or u + v > 1 + 1e-6:
        return None
    return f * _dot(e2, qv)


def _rayon(index, o, d, lmax, sauf=None):
    """Triangles touchés en premier par un rayon horizontal : (distance, [triangles à cette distance,
    à 2 près]) ou None. Plusieurs : faces collées (un poteau contre une paroi)."""
    vus, hits = set(), []
    pas = CELLULE / 4
    for k in range(int(lmax // pas) + 2):
        s = min(lmax, k * pas)
        for t in index.colonne(o[0] + d[0] * s, o[2] + d[2] * s):
            if t.id in vus or t is sauf:
                continue
            vus.add(t.id)
            h = _inter_rayon(t, o, d)
            if h is not None and 0.5 < h < lmax:
                hits.append((h, t))
    if not hits:
        return None
    h0 = min(h for h, _ in hits)
    return h0, [t for h, t in hits if h < h0 + 2]


def _de_dos(r, d):
    """Le rayon sort-il d'un volume (il touche une face par derrière) ?"""
    return r is not None and any(_dot(t.n, d) > 0.3 for t in r[1])


def _dans_un_volume(index, q, directions, sauf=None):
    """Vrai si un des rayons horizontaux partant de q sort d'un volume : q est dans un bloc, une
    cabane fermée, une montagne..."""
    return any(_de_dos(_rayon(index, q, d, 3000, sauf), d) for d in directions)


def _echantillons(t, pas):
    a, b, c = t.p
    ab, ac = _sub(b, a), _sub(c, a)
    lu, lv = math.sqrt(_dot(ab, ab)), math.sqrt(_dot(ac, ac))
    while (lu / pas) * (lv / pas) > 800:
        pas *= 1.5
    nu, nv = max(1, int(lu // pas)), max(1, int(lv // pas))
    for i in range(nu + 1):
        for j in range(nv + 1):
            u, v = (i + 0.5) / (nu + 1), (j + 0.5) / (nv + 1)
            if u + v < 1:
                yield (a[0] + u * ab[0] + v * ac[0], a[1] + u * ab[1] + v * ac[1], a[2] + u * ab[2] + v * ac[2])


def _debout(index, q):
    """Vrai si Mario peut se tenir là, ce point à hauteur de son corps (sol praticable dessous, à
    moins de 110, et de la place au-dessus)."""
    haut, bas = _coupes_verticales(index, q[0], q[1], q[2])
    if bas is None or bas[1].n[1] < 0.7 or not (10 <= q[1] - bas[0] <= 110):
        return False
    return haut is None or (haut[1].n[1] < -0.01 and haut[0] - bas[0] >= 150)


def murs_minces(tris, pas=60):
    """Renvoie (une_face, minces) : pour chaque quad de mur solide en défaut, la liste des points
    (point, place libre derrière ou épaisseur, quad).
    Une face : derrière le mur, Mario peut se tenir debout (sol praticable, assez de hauteur), hors
    de tout volume : il traverse le mur en venant de ce côté.
    Mince : le mur est le devant d'une dalle de moins d'EP_MIN, devant laquelle on se tient, et
    derrière laquelle on ressort à l'air libre (pas deux blocs qui s'interpénètrent)."""
    solides = [t for t in tris if t.q.solide]
    idx = Index(solides)
    une_face, minces = defaultdict(list), defaultdict(list)
    for w in solides:
        n = w.n
        if abs(n[1]) > 0.02:
            continue
        arr = (-n[0], 0.0, -n[2])
        tg = (n[2], 0.0, -n[0])
        cotes = (arr, tg, (-tg[0], 0.0, -tg[2]))
        for p in _echantillons(w, pas):
            q = (p[0] - n[0] * 3, p[1], p[2] - n[2] * 3)
            r = _rayon(idx, q, arr, 400, sauf=w)
            if _de_dos(r, arr):                                     # on est dans une dalle
                if r[0] + 3 >= EP_MIN:
                    continue
                devant = (p[0] + n[0] * 3, p[1], p[2] + n[2] * 3)
                sortie = (q[0] + arr[0] * (r[0] + 3), q[1], q[2] + arr[2] * (r[0] + 3))
                if _debout(idx, devant) and not _dans_un_volume(idx, sortie, cotes):
                    minces[id(w.q)].append((p, r[0] + 3, w.q))
                continue
            if _debout(idx, q) and not _dans_un_volume(idx, q, cotes, sauf=w):
                une_face[id(w.q)].append((p, r[0] if r else 400.0, w.q))
    return une_face, minces


def _normale_unite(v):
    l = math.sqrt(_dot(v, v)) or 1.0
    return (v[0] / l, v[1] / l, v[2] / l)


def _texture_dos(tris, q, n):
    """Texture de la face dos à dos avec q (même plan, normale opposée) qui la recouvre le plus."""
    d = _dot(n, q.coins[0])
    xs, ys, zs = [c[0] for c in q.coins], [c[1] for c in q.coins], [c[2] for c in q.coins]
    meilleur, aire = None, 0.0
    for t in tris:
        if t.q is q or not t.q.visible or _dot(t.n, n) > -0.99 or abs(_dot(t.n, t.p[0]) + d) > 2:
            continue
        b = t.bb
        ox = max(0.0, min(b[1], max(xs)) - max(b[0], min(xs)))
        oy = max(0.0, min(b[3], max(ys)) - max(b[2], min(ys)))
        oz = max(0.0, min(b[5], max(zs)) - max(b[4], min(zs)))
        a = oy * max(ox, oz)
        if a > aire:
            meilleur, aire = t.q.texture, a
    return meilleur


def epaissir_murs(quads, Quad, passes=3):
    """Épaissit les murs à une face, en plusieurs passes (un mur épaissi peut en découvrir un autre)."""
    total, rates = 0, []
    for _ in range(passes):
        n, rates = _epaissir_une_passe(quads, Quad)
        total += n
        if n == 0:
            break
    return total, rates


def _epaissir_une_passe(quads, Quad):
    """Corrige les murs à une face : chaque quad en défaut reçoit une face arrière (même texture)
    à EP_AUTO derrière lui (moins s'il y a quelque chose plus près) et des tranches sur ses bords :
    il devient un vrai mur plein. Renvoie (nombre de murs épaissis, liste des murs impossibles à
    épaissir). Les dalles trop minces sont seulement signalées."""
    tris = _triangles(quads)
    une_face, _ = murs_minces(tris)
    idx_h = Index([t for t in tris if t.q.solide and abs(t.n[1]) > 0.01])
    faits, rates = 0, []
    for cle, pts in une_face.items():
        q = pts[0][2]
        libre = min(e[1] for e in pts)
        ep = min(EP_AUTO, int(libre) - 6)
        if ep < 20:
            rates.append((q, libre))
            continue
        n = _normale_unite(q.normale)
        coins = list(q.coins)
        dos = [(c[0] - n[0] * ep, c[1] - n[1] * ep, c[2] - n[2] * ep) for c in coins]
        arr = tuple(round(-v, 4) for v in n)
        # le dos se voit depuis l'autre côté : s'il y avait là une face (dos à dos, même plan, une
        # paroi entre deux salles), on garde sa texture
        tex_dos = _texture_dos(tris, q, n) or q.texture
        neuf = [Quad(list(reversed(dos)), arr, tex_dos, surface=q.surface, sombre=q.sombre, visible=q.visible)]
        cx = sum(c[0] for c in coins) / 4.0
        cy = sum(c[1] for c in coins) / 4.0
        cz = sum(c[2] for c in coins) / 4.0
        for i in range(4):
            a, b = coins[i], coins[(i + 1) % 4]
            if a == b:
                continue
            e = _sub(b, a)
            m = _normale_unite(_cross(e, n))
            milieu = ((a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0, (a[2] + b[2]) / 2.0)
            if _dot(m, _sub(milieu, (cx, cy, cz))) < 0:
                m = (-m[0], -m[1], -m[2])
            a2, b2 = dos[i], dos[(i + 1) % 4]
            if abs(m[1]) > 0.9:
                # tranche horizontale : dessous d'un mur posé sur un sol (ou presque), ou dessus
                # avec quelque chose juste au-dessus -> inutile, et ferait un passage trop bas
                # sondé en plusieurs points le long du bord (le sol dessous peut être en pente)
                inutile = False
                for t in (0.1, 0.3, 0.5, 0.7, 0.9):
                    px = (a[0] + (b[0] - a[0]) * t + a2[0] + (b2[0] - a2[0]) * t) / 2.0
                    pz = (a[2] + (b[2] - a[2]) * t + a2[2] + (b2[2] - a2[2]) * t) / 2.0
                    haut, bas = _coupes_verticales(idx_h, px, a[1] + m[1] * 1, pz)
                    if m[1] < 0 and bas is not None and a[1] - bas[0] < 170:
                        inutile = True
                    if m[1] > 0 and haut is not None and haut[0] - a[1] < 170:
                        inutile = True
                    if m[1] > 0 and bas is not None and a[1] - bas[0] < 40:
                        inutile = True   # dessus presque au ras d'un sol : un rebord inutile
                if inutile:
                    continue
                if m[1] > 0:
                    # un sol en pente passe juste dessous et monte aussi haut que ce dessus : à égalité,
                    # le moteur le prendrait en premier (Mario s'enfoncerait). On monte le dessus de 1.
                    y = a[1]
                    for t in (0.05, 0.25, 0.5, 0.75, 0.95):
                        px = (a[0] + (b[0] - a[0]) * t + a2[0] + (b2[0] - a2[0]) * t) / 2.0
                        pz = (a[2] + (b[2] - a[2]) * t + a2[2] + (b2[2] - a2[2]) * t) / 2.0
                        for tr in idx_h.colonne(px, pz):
                            if tr.n[1] > 0.01 and a[1] - 0.5 <= tr.bb[3] <= a[1] + 4:
                                h = _hauteur_dans(tr, px, pz)
                                if h is not None and h < y - 0.5:
                                    y = max(y, tr.bb[3] + 1)
                    if y != a[1]:
                        d = y - a[1]
                        a, b, a2, b2 = [(c[0], c[1] + d, c[2]) for c in (a, b, a2, b2)]
            # un mur invisible (limite du niveau) reste invisible une fois épaissi : sinon ses tranches
            # se voyaient dans le ciel comme deux fils
            neuf.append(Quad([a, b, b2, a2], tuple(round(v, 4) for v in m), q.texture, surface=q.surface, sombre=q.sombre,
                             visible=q.visible))
        quads.extend(neuf)
        faits += 1
        # la face dos à dos que ce mur recouvre est maintenant dans son épaisseur : invisible
        dq = _dot(n, coins[0])
        bx = [c[0] for c in coins]; by = [c[1] for c in coins]; bzs = [c[2] for c in coins]
        for o in quads:
            if o is q or not o.visible:
                continue
            no = _normale_unite(o.normale)
            if _dot(no, n) > -0.99 or abs(_dot(n, o.coins[0]) - dq) > 2:
                continue
            if all(min(bx) - 2 <= c[0] <= max(bx) + 2 and min(by) - 2 <= c[1] <= max(by) + 2
                   and min(bzs) - 2 <= c[2] <= max(bzs) + 2 for c in o.coins):
                o.visible = False
                continue
            # recouverte en partie (mur vertical aligné sur x ou z) : on ne garde que ce qui dépasse
            ax = 0 if abs(n[0]) > 0.99 else (2 if abs(n[2]) > 0.99 else None)
            if ax is None or o.uv is not None or abs(no[1]) > 0.01:
                continue
            u = 2 - ax                     # l'axe horizontal dans le plan du mur
            ou = [c[u] for c in o.coins]; oy = [c[1] for c in o.coins]
            qu = [c[u] for c in coins]
            u0, u1, y0, y1 = min(ou), max(ou), min(oy), max(oy)
            U0, U1, Y0, Y1 = max(u0, min(qu)), min(u1, max(qu)), max(y0, min(by)), min(y1, max(by))
            if U1 - U0 < 4 or Y1 - Y0 < 4:
                continue                   # pas de recouvrement
            plan = o.coins[0][ax]
            morceaux = [(u0, u1, y0, Y0), (u0, u1, Y1, y1), (u0, U0, Y0, Y1), (U1, u1, Y0, Y1)]
            o.visible = False
            for (a0, a1, b0, b1) in morceaux:
                if a1 - a0 < 1 or b1 - b0 < 1:
                    continue
                cs = []
                for (uu, yy) in ((a0, b0), (a1, b0), (a1, b1), (a0, b1)):
                    c = [0, yy, 0]; c[ax] = plan; c[u] = uu
                    cs.append(tuple(c))
                quads.append(Quad(cs, o.normale, o.texture, surface=o.surface, solide=False,
                                  sombre=o.sombre))
    return faits, rates

def _sur_triangle(t, p, tol=1.5):
    """Vrai si le point p est sur le triangle t (à tol près, bords compris)."""
    if abs(_dot(t.n, p) - t.d) > tol:
        return False
    bb = t.bb
    if (p[0] < bb[0] - tol or p[0] > bb[1] + tol or p[1] < bb[2] - tol or p[1] > bb[3] + tol
            or p[2] < bb[4] - tol or p[2] > bb[5] + tol):
        return False
    ax = max(range(3), key=lambda i: abs(t.n[i]))
    u, v = [i for i in range(3) if i != ax]
    sg = 1.0 if _signe_tri(t, u, v) > 0 else -1.0
    a, b, c = t.p
    for (p0, p1) in ((a, b), (b, c), (c, a)):
        e0, e1 = p1[u] - p0[u], p1[v] - p0[v]
        l = math.hypot(e0, e1) or 1.0
        if sg * (e0 * (p[v] - p0[v]) - e1 * (p[u] - p0[u])) / l < -tol:   # distance signée au bord
            return False
    return True


def _signe_tri(t, u, v):
    a, b, c = t.p
    return (b[u] - a[u]) * (c[v] - a[v]) - (b[v] - a[v]) * (c[u] - a[u])


def bords_sans_epaisseur(tris, index, pas=40, longueur_min=60):
    """Bords de faces visibles où rien n'est attaché : une feuille d'épaisseur nulle vue par la
    tranche (le haut d'un mur qui ne touche aucun plafond, l'encadrement d'un passage percé dans
    une paroi de 0, une plateforme sans côtés...). Une face dos à dos dans le même plan ne compte
    pas comme attache (c'est toujours 0 d'épaisseur). Le bord est caché s'il s'enfonce dans un
    volume plein. Renvoie [(quad, longueur nue, point)]."""
    vus = {}
    for t in tris:
        q = t.q
        if q.visible and not q.transparent and not getattr(q, "decal", False):
            vus.setdefault(id(q), q)
    # le bord de la carte (le haut des collines qui ferment le niveau) : on ne le voit jamais
    bx0 = min(t.bb[0] for t in tris if t.q.visible) if tris else 0
    bx1 = max(t.bb[1] for t in tris if t.q.visible) if tris else 0
    bz0 = min(t.bb[4] for t in tris if t.q.visible) if tris else 0
    bz1 = max(t.bb[5] for t in tris if t.q.visible) if tris else 0
    res = []
    for q in vus.values():
        n = _normale_unite(q.normale)
        coins = list(q.coins)
        cx = sum(c[0] for c in coins) / 4.0
        cy = sum(c[1] for c in coins) / 4.0
        cz = sum(c[2] for c in coins) / 4.0
        nu, ex = 0.0, None
        for i in range(4):
            a, b = coins[i], coins[(i + 1) % 4]
            e = _sub(b, a)
            l = math.sqrt(_dot(e, e))
            if l < 1:
                continue
            m = _normale_unite(_cross(e, n))
            mil = ((a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0, (a[2] + b[2]) / 2.0)
            if _dot(m, _sub(mil, (cx, cy, cz))) < 0:
                m = (-m[0], -m[1], -m[2])
            k = max(1, min(30, int(l // pas)))
            for j in range(k):
                f = (j + 0.5) / k
                pt = (a[0] + e[0] * f, a[1] + e[1] * f, a[2] + e[2] * f)
                if min(abs(pt[0] - bx0), abs(pt[0] - bx1), abs(pt[2] - bz0), abs(pt[2] - bz1)) < 2:
                    continue
                attache = False
                for t2 in index.colonne(pt[0], pt[2]):
                    if t2.q is q or not t2.q.visible:
                        continue
                    c = _dot(t2.n, n)
                    if c < -0.99 and abs(_dot(t2.n, pt) - t2.d) < 2:
                        continue                  # dos à dos dans le même plan : pas une épaisseur
                    if _sur_triangle(t2, pt):
                        attache = True
                        break
                if not attache:
                    sonde = (pt[0] + m[0] * 4 - n[0] * 4, pt[1] + m[1] * 4 - n[1] * 4, pt[2] + m[2] * 4 - n[2] * 4)
                    if _dans_le_plein(index, *sonde):
                        attache = True
                    else:
                        # sous le sol (le premier dessus au-dessus est le dessus d'un terrain, tout
                        # près) : le bord est enterré, on ne le voit pas
                        for so in (sonde, (pt[0] + m[0] * 4 + n[0] * 4, pt[1] + m[1] * 4 + n[1] * 4, pt[2] + m[2] * 4 + n[2] * 4)):
                            haut, _ = _coupes_verticales(index, so[0], so[1], so[2])
                            if haut is not None and haut[1].n[1] > 0.01 and haut[0] - so[1] < 3000 and haut[1].q is not q:
                                attache = True
                if not attache and abs(n[1]) < 0.1:
                    # le bas d'un mur posé sur un sol (le sol est juste devant, à la même hauteur)
                    _, sol = _coupes_verticales(index, pt[0] + n[0] * 4, pt[1] + 1, pt[2] + n[2] * 4)
                    if sol is not None and sol[1].n[1] > 0.5 and pt[1] + 1 - sol[0] <= 3:
                        attache = True
                if not attache:
                    # un « autocollant » (fenêtre, panneau peint) posé juste devant un mur ou un sol
                    dos = (pt[0] - n[0] * 3, pt[1] - n[1] * 3, pt[2] - n[2] * 3)
                    for t2 in index.colonne(dos[0], dos[2]):
                        if t2.q is not q and _dot(t2.n, n) > 0.99 and _sur_triangle(t2, dos, 2.5):
                            attache = True
                            break
                if not attache:
                    nu += l / k
                    ex = ex or pt
        if nu >= longueur_min:
            res.append((q, nu, ex))
    return res


def dessous_ouverts(tris, index, pas=40, longueur_min=60, jeu=8, dessus=None):
    """Volumes ouverts par en dessous : un bloc (créneau, corniche, parapet...) qui déborde dans le
    vide sans face de dessous. Vu d'en bas, on voit le ciel à travers : le morceau « ne tient sur
    rien ». On prend le bas de chaque face verticale visible ; juste derrière elle (dans le volume,
    sous son dessus), la première face en dessous doit être son propre dessous ou un appui tout
    près. Renvoie [(quad, longueur ouverte, point)].
    dessus : un dict rempli avec {id(quad du dessus): (quad du dessus, hauteur du bas, quad de côté)}
    pour chaque volume ouvert (de quoi le fermer)."""
    vus = {}
    index_vu = Index([t for t in tris if t.q.visible])     # le sol d'où l'on regarde : un vrai sol, pas le vide
    for t in tris:
        q = t.q
        if q.visible and not q.transparent and not getattr(q, "decal", False) and abs(t.n[1]) < 0.1:
            vus.setdefault(id(q), q)
    res = []
    for q in vus.values():
        n = _normale_unite(q.normale)
        coins = list(q.coins)
        ymin = min(c[1] for c in coins)
        ymax = max(c[1] for c in coins)
        # une fenêtre peinte, un panneau collé contre un mur : pas un volume
        cx = sum(c[0] for c in coins) / 4.0
        cy = sum(c[1] for c in coins) / 4.0
        cz = sum(c[2] for c in coins) / 4.0
        dos = (cx - n[0] * 3, cy, cz - n[2] * 3)
        if any(t2.q is not q and _dot(t2.n, n) > 0.99 and _sur_triangle(t2, dos, 2.5) for t2 in index_vu.colonne(dos[0], dos[2])):
            continue
        # une feuille à deux faces (voile, drapeau) : ce n'est pas un volume (les bords nus s'en occupent)
        dos0 = (cx, cy, cz)
        if any(t2.q is not q and _dot(t2.n, n) < -0.99 and _sur_triangle(t2, dos0, 1.0) for t2 in index_vu.colonne(cx, cz)):
            continue
        ouvert, ex = 0.0, None
        for i in range(4):
            a, b = coins[i], coins[(i + 1) % 4]
            if abs(a[1] - ymin) > 0.5 or abs(b[1] - ymin) > 0.5:
                continue
            e = _sub(b, a)
            l = math.sqrt(_dot(e, e))
            if l < 1:
                continue
            k = max(1, min(30, int(l // pas)))
            for j in range(k):
                f = (j + 0.5) / k
                # le mur continue plus bas (face découpée en morceaux) : ce n'est pas son bas
                sous = (a[0] + e[0] * f, ymin - 2, a[2] + e[2] * f)
                if any(t2.q is not q and t2.q.visible and _dot(t2.n, n) > 0.99 and _sur_triangle(t2, sous)
                       for t2 in index_vu.colonne(sous[0], sous[2])):
                    continue
                o = (a[0] + e[0] * f - n[0] * 4, ymin + 1, a[2] + e[2] * f - n[2] * 4)
                haut, bas = _coupes_verticales(index, o[0], o[1], o[2])
                if haut is None or haut[1].n[1] <= 0.01 or haut[0] > ymax + 2:
                    continue                    # pas sous le dessus de ce volume (une paroi de salle...)
                if bas is not None and (bas[1].n[1] < -0.01 or o[1] - bas[0] <= jeu):
                    continue                    # son dessous, ou posé sur quelque chose
                # et on peut regarder ce trou d'en bas : devant la face, sous son bas, de l'air
                # puis un sol (sinon, le bas est au ras du sol ou sous le terrain)
                _, sol = _coupes_verticales(index_vu, o[0] + n[0] * 8, ymin - 1, o[2] + n[2] * 8)
                if sol is None or sol[1].n[1] < 0.01 or ymin - sol[0] <= jeu:
                    continue
                ouvert += l / k
                ex = ex or o
                if dessus is not None and haut[1].n[1] > 0.7 and abs(haut[0] - ymax) < 3:
                    # (seulement un dessus à plat, au ras du haut de la face : un vrai bloc ; une roue
                    # couchée ou un toit en pente restent signalés, à corriger à la main)
                    tq = haut[1].q
                    if id(tq) not in dessus or dessus[id(tq)][1] > ymin:
                        dessus[id(tq)] = (tq, ymin, q)
        if ouvert >= longueur_min:
            res.append((q, ouvert, ex))
    return res


def fermer_dessous(quads, Quad):
    """Correction automatique des volumes ouverts par en dessous : on ajoute sous chacun la copie
    de son dessus, posée à la hauteur de son bas et tournée vers le bas (texture des côtés).
    Renvoie le nombre de dessous ajoutés."""
    tris = _triangles(quads)
    dessus = {}
    dessous_ouverts(tris, Index(tris), longueur_min=0, dessus=dessus)
    for (tq, y, cote) in dessus.values():
        coins = [(c[0], y, c[2]) for c in reversed(list(tq.coins))]
        # sans collision : on ne change rien au jeu (et pas de faux « passage bas » sous une rambarde)
        quads.append(Quad(coins, (0, -1, 0), cote.texture, solide=False, sombre=cote.sombre))
    return len(dessus)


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


def _lieu_q(q):
    xs, ys, zs = [c[0] for c in q.coins], [c[1] for c in q.coins], [c[2] for c in q.coins]
    return "x %d..%d y %d..%d z %d..%d" % (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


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
    une_face, minces = murs_minces(tris)
    index_tous = Index(tris)
    nus = bords_sans_epaisseur(tris, index_tous)
    ouverts = dessous_ouverts(tris, index_tous)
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
    lignes.append("-- %d murs à une seule face (Mario les traverse par derrière)" % len(une_face))
    for pts in une_face.values():
        lignes.append("   %s  %s  (%d points, %d de libre derrière)" % (pts[0][2].texture, _lieu_q(pts[0][2]), len(pts), min(e[1] for e in pts)))
    lignes.append("-- %d murs trop minces (moins de %d d'épaisseur : on passe à travers)" % (len(minces), EP_MIN))
    for pts in minces.values():
        lignes.append("   %s  %s  (épaisseur %d)" % (pts[0][2].texture, _lieu_q(pts[0][2]), min(e[1] for e in pts)))
    lignes.append("-- %d faces avec un bord sans épaisseur (feuille de 0 vue par la tranche)" % len(nus))
    for (q, l, pt) in sorted(nus, key=lambda v: -v[1]):
        lignes.append("   %s  %s  (%d de bord nu, vers %d %d %d)" % (q.texture, _lieu_q(q), l, pt[0], pt[1], pt[2]))
    lignes.append("-- %d volumes ouverts par en dessous (on voit le ciel au travers)" % len(ouverts))
    for (q, l, pt) in sorted(ouverts, key=lambda v: -v[1]):
        lignes.append("   %s  %s  (%d de bas ouvert, vers %d %d %d)" % (q.texture, _lieu_q(q), l, pt[0], pt[1], pt[2]))
    lignes.append("-- %d objets mal placés" % len(objs))
    for (mo, co, x, y, zz, quoi) in objs:
        lignes.append("   %s (%s) en %d %d %d : %s" % (mo, co, x, y, zz, quoi))
    resume = "%s zone %d : %d superposées, %d retournées, %d chevauchements, %d passages bas, %d sols ignorés, %d murs à une face, %d murs minces, %d bords nus, %d dessous ouverts, %d objets mal placés" % (
        nom, z.index, len(sup), len(ret), len(chev), len(bas), len(ign), len(une_face), len(minces), len(nus), len(ouverts), len(objs))
    carte(nom, z, tris, sup, ret, chev, objs)
    return lignes, resume, (len(sup), len(ret), len(chev), len(bas), len(ign), len(une_face), len(minces), len(nus), len(ouverts), len(objs))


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
