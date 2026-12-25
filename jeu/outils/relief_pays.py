"""
Le relief du nouveau Grand Pays (docs/nouveau_pays.md) : 400 m d'est en ouest, d'un seul tenant, les Collines à l'ouest.
La crête du sud cache le pays jusqu'à ce qu'on soit en haut ; la rivière le coupe en deux ; au nord, le plateau blanc au-dessus de sa falaise.
"""
import math

import numpy as np

from bourg import bruit2, dist_rue, lisse, lisser_pts

D = 200.0
Y_EAU = -0.8
PONT = (50.0, 153.5)                                       # là où le pont du bourg se pose
LAC, R_LAC = (112.0, 46.0), 13.0
MONT, T_MONT = (158.0, 24.0), 65.0                         # la montagne pliée, et de combien elle est tournée
CRETE = (57.0, 114.0)
FORET = (-10.0, 102.0)
CADRE, ENCRIER = (50.0, -92.0), (122.0, -62.0)
CHENE, LABY, R_LABY, ROI, GROTTE, FERME = (-118.0, 28.0), (-160.0, 60.0), 20.5, (-128.0, -50.0), (-168.0, -24.0), (-98.0, 100.0)
FALAISE = (-49.0, -46.0)                                   # le bout ouest du plateau
PHARE, TOILE = (-183.0, 104.0), (-98.0, 142.0)
Y_PLATEAU = 16.0
# ce que la carte peut changer : x, z, rayon, hauteur du sol
PARCELLES = dict(champ=(80.0, 88.0, 14.0), clairiere=(-12.0, 80.0, 11.0), vents=(92.0, -2.0, 11.0), carre_o=(23.0, -60.0, 9.0), carre_m=(50.0, -57.0, 9.0), carre_e=(77.0, -60.0, 9.0),
                 vallon=(-128.0, 96.0, 13.0), pierre=(-156.0, 8.0, 12.0), encre=(113.0, -46.0, 9.0))
RIVIERE = lisser_pts([(104, 47), (88, 50), (70, 56), (50, 52), (25, 43), (0, 40), (-25, 49), (-45, 70), (-55, 98), (-60, 128), (-68, 160), (-74, 200)])
X_GUE = 50.0                                               # là où le pont flottant attend l'eau


def r3(*p):
    """Une route : des points (x, z), ou (x, z, y) pour lui imposer sa hauteur."""
    return [tuple(q) for q in p]


# les routes : le tracé, la demi-largeur. Sans hauteur, elles suivent le terrain, lissé
ROUTES = dict(
    arrivee=(r3((50, 160, 1.9), (50, 153.5, 1.95), (49, 146, 3.2), (44, 136, 6.2), (46, 125, 9.2), (50, 116, 10.2)), 2.4),
    descente=(r3((50, 116, 10.2), (42, 104, 8.6), (38, 92, 6.4), (44, 80, 4.4), (50, 70, 2.6), (50, 64, 2.0)), 2.2),
    nord=(r3((50, 40, 2.0), (50, 33, 2.6), (48, 18, 4.6)), 2.2),
    ouest=(r3((48, 18), (28, 14), (4, 14), (-22, 20), (-46, 27), (-66, 28), (-84, 32), (-98, 40)), 2.1),
    est=(r3((48, 18), (68, 17), (90, 17), (108, 12), (120, 11.5, 5.0)), 2.1),
    rampe=(r3((48, 18, 4.6), (55, 6, 5.4), (50, -5, 7.0), (34, -11, 9.4), (16, -15, 12.0), (6, -24, 14.4), (14, -34, 16.0), (32, -38, 16.0), (37, -50, 16.0), (37, -66, 16.0), (46, -76, 17.4)), 2.0),
    encre=(r3((32, -38), (56, -40), (80, -40), (98, -37)), 1.7),
    foret=(r3((42, 104), (28, 104), (12, 100), (0, 92)), 1.7),
    vallee=(r3((50, 116, 10.2), (70, 112), (94, 108), (118, 110), (140, 116, 11.0), (156, 122, 12.0), (178, 128, 12.4), (204, 131, 12.4), (260, 126, 12.0)), 1.9),
    ferme=(r3((-98, 40), (-94, 54), (-100, 68), (-108, 80), (-110, 94), (-106, 108), (-100, 122), (-98, 134)), 1.7),
    chene=(r3((-98, 40), (-106, 34), (-113, 30)), 1.5),
    roi=(r3((-98, 40), (-94, 24), (-98, 6), (-108, -10), (-118, -24), (-125, -40)), 1.7),
    laby=(r3((-94, 54), (-110, 56), (-126, 58), (-138.5, 60)), 1.5),
    grotte=(r3((-108, -10), (-124, -8), (-142, -14), (-158, -19)), 1.4),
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


LISSES = {}
RUES = [(np.array(lisser_pts([q[:2] for q in P], 8), float), w) for (P, w) in ROUTES.values()]


def _tracer():
    """Pose chaque route sur le terrain nu : sa hauteur est celle du sol, lissée ; elle part de la hauteur de celle d'où elle vient."""
    for k, (P, w) in ROUTES.items():
        F = _filet(P)
        long_ = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(F[:, :2], axis=0).T))])
        y0 = nu(F[:, 0], F[:, 1])
        q = np.exp(-((long_[:, None] - long_[None]) / 9.0) ** 2)
        y = (q @ y0) / q.sum(1)
        for (i, bout) in ((0, long_), (-1, long_[-1] - long_)):                          # les deux bouts : au raccord d'une route déjà posée
            for (R, _) in LISSES.values():
                d, h = sur_route(F[i:i + 1 or None, 0], F[i:i + 1 or None, 1], R)
                if d[0] < 1.5:
                    y = y + (h[0] - y[i]) * lisse(26, 0, bout)
                    break
        fixe = ~np.isnan(F[:, 2])
        if fixe.any():
            e = np.interp(np.arange(len(F)), np.arange(len(F))[fixe], (F[:, 2] - y)[fixe])          # (l'écart, porté jusqu'aux parties libres, puis oublié)
            loin = np.min(np.abs(long_[:, None] - long_[fixe][None]), axis=1)
            y = y + e * lisse(26, 0, loin)
        LISSES[k] = (np.column_stack([F[:, :2], y]), w)


def sur_route(x, z, P):
    """Distance à une route, et la hauteur de la route en face."""
    d2, y = np.full(np.shape(x), 1e9), np.zeros(np.shape(x))
    for a, b in zip(P[:-1], P[1:]):
        v = b[:2] - a[:2]
        l = max(float(v @ v), 1e-9)
        t = np.clip(((x - a[0]) * v[0] + (z - a[1]) * v[1]) / l, 0, 1)
        q = (x - a[0] - t * v[0]) ** 2 + (z - a[1] - t * v[1]) ** 2
        m = q < d2
        d2 = np.where(m, q, d2)
        y = np.where(m, a[2] + (b[2] - a[2]) * t, y)
    return np.sqrt(d2), y


def cote_sud(x, z):
    """Distance à la mer du sud (négative dedans). Une plage au milieu ; ailleurs, des falaises."""
    large = 1 - np.exp(-((x - 50) / 42.0) ** 2)                                          # (devant le pont, la côte ne bouge pas)
    return 162 + 2.5 * np.sin(x / 17.0) + 1.1 * np.sin(x / 6.3 + 1) + large * (6.0 * np.sin(x / 26.0 + 2.2) + 2.2 * np.sin(x / 10.0)) + 6 * np.exp(-((x + 98) / 24.0) ** 2) - z


def cote_ouest(x, z):
    return x + 187 + 5.5 * np.sin(z / 23.0 + 0.8) + 2.6 * np.sin(z / 8.0 + 2) + 13 * np.exp(-((z - 104) / 15.0) ** 2) - 9 * np.exp(-((z - 30) / 17.0) ** 2) * 0


def cote(x, z):
    return np.minimum(cote_sud(x, z), cote_ouest(x, z))


def sable(x):
    """Où la côte sud est une plage : au pont, et à l'embouchure."""
    return np.maximum(lisse(46, 30, np.abs(x - 50)), lisse(20, 10, np.abs(x + 66)))


def riviere(x, z):
    """Distance à la rivière (sans le lac)."""
    return dist_rue(x, z, RIVIERE) - 6.0 - 0.7 * np.sin(x / 6.0 + z / 9.0) - 4.0 * lisse(120, 165, z)


def lac(x, z):
    a = np.arctan2(z - LAC[1], x - LAC[0])
    return np.hypot(x - LAC[0], z - LAC[1]) - (R_LAC + 0.9 * np.sin(3 * a) + 0.5 * np.sin(5 * a + 1))


def eau(x, z):
    return np.minimum(np.minimum(riviere(x, z), lac(x, z)), cote(x, z))


def plateau(x, z):
    """Distance au bord du plateau blanc (positive dessus)."""
    s = -17.5 + 3.0 * np.sin(x / 13.0) + 1.6 * np.sin(x / 5.1 + 1) + 9 * lisse(100, 128, x) - z
    o = x + 48 + 2.6 * np.sin(z / 9.0) + 1.2 * np.sin(z / 3.7)
    return np.minimum(s, o)


def nu(x, z):
    """Le terrain, sans les routes ni l'eau."""
    x, z = np.asarray(x, float), np.asarray(z, float)
    g = lambda cx, cz, s: np.exp(-((x - cx) ** 2 + (z - cz) ** 2) / (2 * s * s))
    # la plaine du sud et la vallée de la rivière : le sol descend vers l'eau
    dr = np.minimum(riviere(x, z), lac(x, z))
    pl = 2.2 + 3.6 * lisse(3, 46, dr) + 0.9 * np.sin(x / 17.0 + 0.6) * np.cos(z / 15.0) + 0.5 * np.sin(x / 8.3 - z / 10.1)
    crete = 6.6 * np.exp(-((z - 116 - 5 * np.sin(x / 34.0)) / 13.0) ** 2) * lisse(-46, -10, x) * lisse(196, 150, x)
    pl = pl + crete + 4.0 * g(140, 74, 15)
    # les Collines : de grandes vagues d'herbe
    w = lisse(-34, -76, x)
    u = x * 0.94 + z * 0.34
    v = -x * 0.34 + z * 0.94
    vagues = 8.6 + 3.9 * np.sin(u / 9.4 + 0.9 * np.sin(v / 31.0) + 1.4) + 2.2 * np.sin(v / 14.0 + 0.6) + 1.0 * np.sin(u / 5.2 + v / 8.0)
    vagues = vagues + 8.0 * g(*CHENE, 17) + 5.0 * g(-183, 104, 13) + 3.5 * g(-150, -28, 14) + 3.0 * g(-86, -36, 12)
    vagues = 2.4 + (np.maximum(vagues, 3.0) - 2.4) * lisse(2, 24, riviere(x, z))
    y = pl * (1 - w) + vagues * w
    # le plateau blanc
    p = plateau(x, z)
    haut = Y_PLATEAU + 0.5 * np.sin(x / 13.0) * np.cos(z / 11.0) + 5.4 * g(*CADRE, 15) + 2.4 * g(ENCRIER[0], ENCRIER[1], 15) + 2.6 * g(-14, -72, 11)
    t = lisse(-2.6, 2.6, p)
    y = y * (1 - t) + haut * t
    y = y + 2.2 * lisse(-13, -3, p) * (1 - t) * lisse(-60, -44, x)                       # l'éboulis, au pied
    # au nord, le bord déchiré de la feuille
    n = -104 + 4.0 * np.sin(x / 15.0) + 2.0 * np.sin(x / 5.7) + 26 * lisse(-46, -84, x) - 10 * lisse(-90, -150, x) - z
    y = y + (11 + 2.4 * np.sin(x / 9.0) + 1.6 * np.sin(x / 3.3)) * lisse(-1.0, 4.0, n) + 5 * lisse(6, 60, n) * (1 + 0.6 * bruit2(x, z, 30, 5))
    # à l'est, derrière la montagne, des falaises
    e = x - 184 + 3.0 * np.sin(z / 11.0) + 1.5 * np.sin(z / 4.3) + 14 * lisse(60, 110, z)
    y = y + (12 + 2.0 * np.sin(z / 7.0)) * lisse(-1.5, 3.5, e) * lisse(-1, 14, cote_sud(x, z))
    return y


def relief(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float)
    if not LISSES:
        _tracer()
    y = nu(x, z)
    dr = np.minimum(riviere(x, z), lac(x, z))
    # les routes
    dd, yy, ww = np.full(x.shape, 1e9), np.zeros(x.shape), np.zeros(x.shape)
    for (P, l) in LISSES.values():
        d, h = sur_route(x, z, P)
        m = d - l < dd
        dd, yy = np.where(m, d - l, dd), np.where(m, h, yy)
    k = lisse(9.5, 0.4, dd)
    y = y * (1 - k) + (yy + 0.05 * np.sin(x / 2.1 + z / 2.9)) * k
    # la mer, la rivière et le lac
    cs, co = cote_sud(x, z), cote_ouest(x, z)
    s = sable(x) * lisse(20, 8, cs) * (z > 110)
    y = y * lisse(-0.8, 3.0, cs) * lisse(-0.8, 3.0, co)
    y = y * (1 - s) + np.interp(cs, (-20, -11, -5, 0, 6, 12, 18), (-7.0, -5.0, -2.5, -0.9, 0.1, 1.2, 2.4)) * s
    y = y - 5.4 * lisse(1.0, -3.4, dr) * (cs > -2) - np.maximum(y - 1.6, 0) * lisse(3.4, 0.2, dr)
    m = np.minimum(cs, co)
    y = np.where(m < 0, np.minimum(y, np.interp(m, (-24, -8, -2, 0), (-7.5, -5.6, -3.0, -0.6))), y)
    return y


def masques(x, z, rues=None):
    n = 0.34 * bruit2(x, z, 2.8, 1) + 0.18 * bruit2(x, z, 1.0, 2)
    terre = np.min([dist_rue(x, z, p) - w for (p, w) in (rues or RUES)] + [np.hypot(x - 50, z - 116) - 6.0, np.hypot(x - 48, z - 18) - 5.0, np.hypot(x - CADRE[0], z - CADRE[1] - 15) - 7.5, np.hypot(x - LABY[0], z - LABY[1]) - 19.6,
                    np.hypot(x - ROI[0], z - ROI[1]) - 6.0], axis=0)
    dr = np.minimum(riviere(x, z), lac(x, z))
    bande = np.minimum(dr - 1.2, np.minimum(cote_sud(x, z) - 1.0 - 12.0 * sable(x), cote_ouest(x, z) - 0.6))
    return 9 + 0 * x, terre + n, bande + n * 1.6
