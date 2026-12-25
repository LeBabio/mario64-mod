"""
Le relief du nouveau Grand Pays (docs/nouveau_pays.md) : 400 m d'est en ouest, d'un seul tenant, les Collines à l'ouest.
La crête du sud cache le pays jusqu'à ce qu'on soit en haut ; la rivière le coupe en deux ; au nord, le plateau blanc au-dessus de sa falaise.

La rivière est à sec quand on arrive : un ravin de 6 m, qu'on ne traverse pas (on y descend par le gué, et on en ressort du même côté).
Peinte en bleu sur la maquette, elle monte jusqu'à Y_RIV ; elle tombe dans la mer au bout de la gorge. Les parcelles sont plates (H), avec leur
bassin creusé dessous (bassin) : le couvercle qu'on voit d'habitude est posé par scripts/parcelles.gd.
"""
import math

import numpy as np
from scipy.spatial import cKDTree

from bourg import bruit2, dist_rue, lisse, lisser_pts

D = 200.0
Y_EAU, Y_RIV, Y_LIT = -0.8, 0.9, -6.0                     # la mer, la rivière quand elle coule, son lit à sec
PONT = (50.0, 153.5)                                       # là où le pont du bourg se pose
LAC, R_LAC = (120.0, 51.0), 13.0
MONT, T_MONT, Y_MONT = (158.0, 24.0), 65.0, 5.0                         # la montagne pliée, et de combien elle est tournée
CRETE = (57.0, 114.0)
FORET = (-10.0, 102.0)
CADRE, ENCRIER = (50.0, -92.0), (122.0, -62.0)
CHENE, LABY, R_LABY, ROI, GROTTE, FERME, MOULIN = (-118.0, 28.0), (-160.0, 60.0), 20.5, (-128.0, -50.0), (-168.0, -24.0), (-86.0, 98.0), (-64.4, 88.0)
FALAISE = (-49.0, -46.0)                                   # le bout ouest du plateau
PHARE, TOILE = (-183.0, 104.0), (-98.0, 142.0)
Y_PLATEAU = 16.0
# ce que la carte peut changer : x, z, rayon, hauteur du sol
PARCELLES = dict(champ=(80.0, 88.0, 14.0), clairiere=(-12.0, 80.0, 11.0), vents=(92.0, -2.0, 11.0), carre_o=(23.0, -60.0, 9.0), carre_m=(50.0, -57.0, 9.0), carre_e=(77.0, -60.0, 9.0),
                 vallon=(-128.0, 96.0, 13.0), pierre=(-156.0, 8.0, 12.0), encre=(113.0, -46.0, 9.0))
RIVIERE = lisser_pts([(112, 50), (100, 49), (88, 50), (70, 56), (50, 52), (25, 43), (0, 40), (-25, 49), (-45, 70), (-55, 98), (-60, 128), (-68, 160), (-74, 200)])
L_RIV = 8.3                                                # sa demi-largeur : 13 m de vide d'une berge à l'autre, plus qu'un saut en longueur
Z_CHUTE = 146.0                                            # au bout de la gorge, un barrage de galets : la rivière tombe dans la mer
X_GUE = 50.0                                               # là où le pont flottant attend l'eau


def r3(*p):
    """Une route : des points (x, z), ou (x, z, y) pour lui imposer sa hauteur."""
    return [tuple(q) for q in p]


# les routes : le tracé, la demi-largeur. Sans hauteur, elles suivent le terrain, lissé
ROUTES = dict(
    arrivee=(r3((50, 160, 1.9), (50, 153.5, 1.95), (49, 146, 3.2), (44, 136, 6.2), (46, 125, 9.2), (50, 116, 10.2)), 2.4),
    descente=(r3((50, 116, 10.2), (42, 104, 8.6), (38, 92, 6.4), (44, 80, 4.4), (50, 70, 2.6), (50, 64, 2.0)), 2.2),
    nord=(r3((50, 40, 2.0), (50, 33, 2.6), (48, 18, 4.6)), 2.2),
    ouest=(r3((48, 18), (28, 14), (4, 14), (-22, 20), (-46, 27), (-64, 32.5), (-81, 37.5), (-98, 40)), 2.1),
    est=(r3((48, 18), (68, 17), (90, 17), (108, 12), (120, 11.5, 5.0)), 2.1),
    rampe=(r3((48, 18, 4.6), (55, 6, 5.4), (50, -5, 7.0), (34, -11, 9.4), (16, -15, 12.0), (6, -24, 14.4), (14, -34, 16.0), (32, -38, 16.0), (37, -50, 16.0), (37, -66, 16.0), (46, -76, 17.4)), 2.0),
    encre=(r3((32, -38), (56, -40), (80, -40), (98, -37)), 1.7),
    gue=(r3((50, 70, 2.6), (58, 71.5, 2.2), (66, 68, 0.5), (73, 61.5, -2.6), (80, 55, -5.8)), 1.5),
    foret=(r3((42, 104), (28, 104), (14, 102.5), (3, 104)), 1.7),
    clairiere=(r3((14, 102.5, 7.6), (6, 96, 5.7), (-1, 90.5, 3.75)), 1.4),
    vallee=(r3((50, 116, 10.2), (70, 112), (94, 108), (118, 110), (140, 116, 11.0), (156, 122, 12.0), (178, 128, 12.4), (204, 131, 12.4), (260, 126, 12.0)), 1.9),
    ferme=(r3((-98, 40), (-94, 54), (-100, 68), (-108, 80), (-110, 94), (-106, 108), (-100, 122, 7.2), (-98, 134, 5.4), (-98, 138, 5.2)), 1.7),
    chene=(r3((-98, 40), (-106, 34), (-112.5, 33), (-117, 38.5), (-125, 40.5), (-131.5, 38.6)), 1.5),
    roi=(r3((-98, 40), (-94, 24), (-98, 6), (-108, -10), (-118, -24), (-125, -40)), 1.7),
    laby=(r3((-94, 54), (-110, 56), (-126, 58), (-138.5, 60)), 1.5),
    grotte=(r3((-108, -10), (-124, -8), (-142, -14), (-158, -19)), 1.4),
    moulin=(r3((-109, 88), (-99, 84.5), (-84, 85), (-72, 83.5), (-64.4, 82.6)), 1.4),
    phare=(r3((-106, 108), (-124, 116), (-146, 113), (-164, 108), (-177, 105)), 1.4),
    falaise=(r3((-108, -10), (-92, -20), (-76, -32), (-62, -44)), 1.3))


def _filet(P, n=8):
    """La route, lissée : (x, z, y), y = nan là où elle suit le terrain."""
    xz = np.array(lisser_pts([q[:2] for q in P], n), float)
    y = np.array([q[2] if len(q) > 2 else np.nan for q in P], float)
    i = np.arange(len(P))
    s = np.linspace(0, len(P) - 1, len(xz))
    out = np.full(len(xz), np.nan)
    for k in range(len(P) - 1):
        if not (np.isnan(y[k]) or np.isnan(y[k + 1])):
            m = (s >= k) & (s <= k + 1)
            out[m] = np.array(lisser_pts([(a, b) for (a, b) in zip(i, np.where(np.isnan(y), y[k], y))], n), float)[m, 1]
    return np.column_stack([xz, out])


class Fil:
    """Une ligne de points (x, z) ou (x, z, y) : à quelle distance on en est, et sa hauteur en face. Vite, même pour un million de points."""
    def __init__(self, P):
        P = np.asarray(P, float)
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P[:, :2], axis=0).T))])
        q = np.append(np.arange(0, s[-1], 0.5), s[-1])
        self.S = np.stack([np.interp(q, s, P[:, k]) for k in range(P.shape[1])], 1)
        self.arbre = cKDTree(self.S[:, :2])

    def __call__(self, x, z):
        x, z = np.asarray(x, float), np.asarray(z, float)
        Q = np.stack([x.ravel(), z.ravel()], 1)
        i = self.arbre.query(Q, workers=-1 if len(Q) > 20000 else 1)[1]
        d, y = np.full(len(Q), 1e9), np.zeros(len(Q))
        for j in (0, 1):                                       # le bout de ligne d'avant, et celui d'après
            a, b = self.S[np.maximum(i - 1 + j, 0)], self.S[np.minimum(i + j, len(self.S) - 1)]
            v = b[:, :2] - a[:, :2]
            t = np.clip(((Q - a[:, :2]) * v).sum(1) / np.maximum((v * v).sum(1), 1e-9), 0, 1)
            e = np.hypot(*(Q - a[:, :2] - t[:, None] * v).T)
            m = e < d
            d = np.where(m, e, d)
            if self.S.shape[1] > 2:
                y = np.where(m, a[:, 2] + (b[:, 2] - a[:, 2]) * t, y)
        return d.reshape(x.shape), y.reshape(x.shape)


LISSES, FILS = {}, {}
RUES = [(np.array(lisser_pts([q[:2] for q in P], 8), float), w) for (n, (P, w)) in ROUTES.items()]
_RUES = [(Fil(P), w) for (P, w) in RUES]
_RIV = Fil(RIVIERE)


def _tracer():
    """Pose chaque route sur le terrain nu : sa hauteur est celle du sol, lissée ; elle part de la hauteur de celle d'où elle vient."""
    for k, (P, w) in ROUTES.items():
        F = _filet(P)
        long_ = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(F[:, :2], axis=0).T))])
        y0 = nu(F[:, 0], F[:, 1])
        q = np.exp(-((long_[:, None] - long_[None]) / 9.0) ** 2)
        y = (q @ y0) / q.sum(1)
        for (i, bout) in ((0, long_), (-1, long_[-1] - long_)):                          # les deux bouts : au raccord d'une route déjà posée
            for f in FILS.values():
                d, h = f(F[i, 0], F[i, 1])
                if d < 1.5:
                    y = y + (h - y[i]) * lisse(26, 0, bout)
                    break
        fixe = ~np.isnan(F[:, 2])
        if fixe.any():
            e = np.interp(np.arange(len(F)), np.arange(len(F))[fixe], (F[:, 2] - y)[fixe])          # (l'écart, porté jusqu'aux parties libres, puis oublié)
            loin = np.min(np.abs(long_[:, None] - long_[fixe][None]), axis=1)
            y = y + e * lisse(26, 0, loin)
        LISSES[k] = (np.column_stack([F[:, :2], y]), w)
        FILS[k] = Fil(LISSES[k][0])


def _cols():
    return [[q[:2] for q in ROUTES["vallee"][0]]]


COLS = _cols()                                             # le chemin qui continue au-delà du carré (lointains.py)


def cote_sud(x, z):
    """Distance à la mer du sud (négative dedans). Une plage au milieu ; ailleurs, des falaises."""
    large = 1 - np.exp(-((x - 50) / 42.0) ** 2)                                          # (devant le pont, la côte ne bouge pas)
    return 162 + 2.5 * np.sin(x / 17.0) + 1.1 * np.sin(x / 6.3 + 1) + large * (6.0 * np.sin(x / 26.0 + 2.2) + 2.2 * np.sin(x / 10.0)) + 6 * np.exp(-((x + 98) / 24.0) ** 2) - z


def cote_ouest(x, z):
    return x + 187 + 5.5 * np.sin(z / 23.0 + 0.8) + 2.6 * np.sin(z / 8.0 + 2) + 13 * np.exp(-((z - 104) / 15.0) ** 2) - 9 * np.exp(-((z - 30) / 17.0) ** 2) * 0


def cote(x, z):
    return np.minimum(cote_sud(x, z), cote_ouest(x, z))


def sable(x):
    """Où la côte sud est une plage : au pont, et devant la toile des Collines."""
    return np.maximum(lisse(46, 30, np.abs(x - 50)), lisse(25, 15, np.abs(x - TOILE[0])))


def riviere(x, z):
    """Distance à la rivière (sans le lac)."""
    return _RIV(x, z)[0] - L_RIV - 0.6 * np.sin(x / 6.0 + z / 9.0)


def lac(x, z):
    a = np.arctan2(z - LAC[1], x - LAC[0])
    d = np.hypot(x - LAC[0], z - LAC[1]) - (R_LAC + 0.9 * np.sin(3 * a) + 0.5 * np.sin(5 * a + 1))
    d = np.minimum(d, np.hypot(x - 131.5, z - 48.0) - 10.5)                              # il vient lécher le pied de la montagne
    return np.maximum(d, 32.3 - np.hypot(x - MONT[0], z - MONT[1]))


def ravin(x, z):
    return np.minimum(riviere(x, z), lac(x, z))


def eau(x, z):
    return np.minimum(ravin(x, z), cote(x, z))


def raide(x, z):
    """Là où la berge est une paroi : la gorge du sud, et le pied de la montagne."""
    return np.maximum(lisse(108, 128, z) * lisse(-20, -40, x), lisse(41, 36, np.hypot(x - MONT[0], z - MONT[1])))


def berges(y, x, z, cs):
    """Creuse la rivière : une pente douce jusqu'à l'eau, puis la paroi du ravin ; dans la gorge, la paroi tout de suite."""
    dr, q = ravin(x, z), raide(x, z)
    doux = 0.25 + (y - 0.25) * lisse(-1.2, 5.4, dr)
    a = doux * (1 - q) + y * q
    a = a - (a - Y_LIT - 0.25 * np.sin(x / 2.7 + z / 3.3)) * lisse(-1.2 + 1.2 * q, -3.4 + 1.2 * q, dr)
    barrage = lisse(4.2, 1.4, np.abs(z - Z_CHUTE)) * lisse(1.0, -0.5, dr) * lisse(-20, -40, x)                      # les galets, un peu plus haut que la mer
    return np.where(barrage > 0, np.maximum(a, a * (1 - barrage) + (-0.45 + 0.16 * np.sin(x / 1.1) * np.sin(z / 0.9)) * barrage), a)


def parcelles(y, x, z):
    """Les parcelles sont plates, tout au bord comprises."""
    for k, (px, pz, r, h) in _PLATES.items():
        w = lisse(r + 7.0, r + 1.4, np.hypot(x - px, z - pz))
        y = y * (1 - w) + h * w
    return y


_PLATES = {}
FOND_BASSIN = 3.2                                          # (les mêmes nombres que dans scripts/parcelles.gd)


# de petites terrasses, là où quelque chose regarde devant soi : les deux terriers du Roi (le sol montait devant leur bouche)
TERRASSES = ((-139.2, 28.0, 5.2), (-75.2, -6.3, 5.2))
_TERRE = []


def bassin(x, z):
    """De combien le vrai sol est creusé, sous le couvercle des parcelles : une plage tout autour, puis le fond."""
    b = np.zeros(np.shape(x))
    for (px, pz, r) in PARCELLES.values():
        d = r - np.hypot(np.asarray(x, float) - px, np.asarray(z, float) - pz)
        b = b + 0.75 * lisse(0.0, 1.9, d) + (FOND_BASSIN - 0.75) * lisse(1.5, 4.3, d)
    return b


def plateau(x, z):
    """Distance au bord du plateau blanc (positive dessus)."""
    s = -17.5 + 3.0 * np.sin(x / 13.0) + 1.6 * np.sin(x / 5.1 + 1) + 9 * lisse(100, 128, x) - z
    o = x + 48 + 2.6 * np.sin(z / 9.0) + 1.2 * np.sin(z / 3.7)
    return np.minimum(s, o)


def dechire(x, z):
    """Au-delà du bord déchiré de la feuille, au nord (positif : personne n'a encore peint)."""
    return -104 + 4.0 * np.sin(x / 15.0) + 2.0 * np.sin(x / 5.7) + 26 * lisse(-46, -84, x) - 10 * lisse(-90, -150, x) - z


def nu(x, z):
    """Le terrain, sans les routes ni l'eau."""
    x, z = np.asarray(x, float), np.asarray(z, float)
    g = lambda cx, cz, s: np.exp(-((x - cx) ** 2 + (z - cz) ** 2) / (2 * s * s))
    # la plaine du sud et la vallée de la rivière : le sol descend vers l'eau
    dr = ravin(x, z)
    pl = 2.2 + 3.6 * lisse(3, 46, dr) + 0.9 * np.sin(x / 17.0 + 0.6) * np.cos(z / 15.0) + 0.5 * np.sin(x / 8.3 - z / 10.1)
    crete = 6.6 * np.exp(-((z - 116 - 5 * np.sin(x / 34.0)) / 13.0) ** 2) * lisse(-12, 20, x) * lisse(196, 150, x)
    pl = pl + crete + 4.0 * g(140, 74, 15) + 5.0 * lisse(116, 134, z) * lisse(-20, -36, x)                  # (les bords de la gorge)
    # les Collines : de grandes vagues d'herbe
    w = lisse(-34, -76, x)
    u = x * 0.94 + z * 0.34
    v = -x * 0.34 + z * 0.94
    vagues = 8.6 + 3.9 * np.sin(u / 9.4 + 0.9 * np.sin(v / 31.0) + 1.4) + 2.2 * np.sin(v / 14.0 + 0.6) + 1.0 * np.sin(u / 5.2 + v / 8.0)
    vagues = vagues + 13.0 * g(*CHENE, 18) + 5.0 * g(-183, 104, 13) + 3.5 * g(-150, -28, 14) + 3.0 * g(-86, -36, 12)
    vagues = 2.4 + (np.maximum(vagues, 3.0) - 2.4) * lisse(2, 24, riviere(x, z)) + 4.6 * lisse(118, 136, z) * lisse(26, 8, riviere(x, z))
    y = pl * (1 - w) + vagues * w
    # le plateau blanc
    p = plateau(x, z)
    haut = Y_PLATEAU + 0.5 * np.sin(x / 13.0) * np.cos(z / 11.0) + 5.4 * g(*CADRE, 15) + 2.4 * g(ENCRIER[0], ENCRIER[1], 15) + 2.6 * g(-14, -72, 11)
    t = lisse(-2.6, 2.6, p)
    y = y * (1 - t) + haut * t
    y = y + 2.2 * lisse(-13, -3, p) * (1 - t) * lisse(-60, -44, x)                       # l'éboulis, au pied
    # au nord, le bord déchiré de la feuille
    n = dechire(x, z)
    y = y + (11 + (2.4 * np.sin(x / 9.0) + 1.6 * np.sin(x / 3.3)) * lisse(26, 4, n)) * lisse(-1.0, 4.0, n) + 5 * lisse(6, 60, n) * (1 + 0.8 * bruit2(x, z, 30, 5) + 0.3 * bruit2(x, z, 11, 6))
    # à l'est, derrière la montagne, des falaises
    e = x - 184 + 3.0 * np.sin(z / 11.0) + 1.5 * np.sin(z / 4.3) + 14 * lisse(60, 110, z)
    y = y + (12 + 2.0 * np.sin(z / 7.0)) * lisse(-1.5, 3.5, e) * lisse(-1, 14, cote_sud(x, z))
    return y


def relief(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float)
    if not LISSES:
        _tracer()
        for k, (px, pz, r) in PARCELLES.items():
            a = np.arange(24) * 2 * math.pi / 24
            _PLATES[k] = (px, pz, r, round(float(np.median(nu(px + r * np.cos(a), pz + r * np.sin(a)))), 2))
    y = nu(x, z)
    w = lisse(40, 34.5, np.hypot(x - MONT[0], z - MONT[1]))                              # le pied de la montagne, bien plat
    y = y * (1 - w) + Y_MONT * w
    # les routes
    dd, yy = np.full(x.shape, 1e9), np.zeros(x.shape)
    for k, f in FILS.items():
        if k == "gue":
            continue
        d, h = f(x, z)
        d = d - LISSES[k][1]
        yy = np.where(d < dd, h, yy)
        dd = np.minimum(d, dd)
    k = lisse(9.5, 0.4, dd)
    y = y * (1 - k) + (yy + 0.05 * np.sin(x / 2.1 + z / 2.9)) * k
    y = parcelles(y, x, z)
    if not _TERRE:
        _TERRE.extend((tx, tz, r, float(nu(np.array([tx]), np.array([tz]))[0])) for (tx, tz, r) in TERRASSES)
    for (tx, tz, r, h) in _TERRE:
        k = lisse(r + 6.0, r, np.hypot(x - tx, z - tz)) * lisse(0.3, 3.0, dd)
        y = y * (1 - k) + h * k
    # la mer, la rivière et le lac
    cs, co = cote_sud(x, z), cote_ouest(x, z)
    s = sable(x) * lisse(20, 8, cs) * (z > 110)
    y = y * lisse(-0.8, 3.0, cs) * lisse(-0.8, 3.0, co)
    y = y * (1 - s) + np.interp(cs, (-20, -11, -5, 0, 6, 12, 18), (-7.0, -5.0, -2.5, -0.9, 0.1, 1.2, 2.4)) * s
    y = np.where(z < Z_CHUTE + 4, berges(y, x, z, cs), np.minimum(y, berges(y, x, z, cs)))
    d, h = FILS["gue"](x, z)
    k = lisse(4.4, 1.5, d) * lisse(13, 6, ravin(x, z))
    y = y * (1 - k) + h * k
    m = np.minimum(cs, co)
    return np.where(m < 0, np.minimum(y, np.interp(m, (-24, -8, -2, 0), (-7.5, -5.6, -3.0, -0.6))), y)


def masques(x, z, rues=None):
    n = 0.34 * bruit2(x, z, 2.8, 1) + 0.18 * bruit2(x, z, 1.0, 2)
    terre = np.min([f(x, z)[0] - w for (f, w) in (rues or _RUES)] + [np.hypot(x - 50, z - 116) - 6.0, np.hypot(x - 48, z - 18) - 5.0, np.hypot(x - CADRE[0], z - CADRE[1] - 15) - 7.5, np.hypot(x - LABY[0], z - LABY[1]) - 19.6,
                    np.hypot(x - ROI[0], z - ROI[1]) - 6.0], axis=0)
    dr = ravin(x, z)
    bande = np.minimum(dr - 1.2, np.minimum(cote_sud(x, z) - 1.0 - 12.0 * sable(x), cote_ouest(x, z) - 0.6))
    return 9 + 0 * x, terre + n, bande + n * 1.6
