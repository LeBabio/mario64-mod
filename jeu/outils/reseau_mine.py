#!/usr/bin/env python3
"""
Les voies de la Mine (docs/mine_reseau.md) : leur tracé, les nœuds, les trous, les barrages.

    python3 outils/reseau_mine.py [image.png]        vérifie les pentes, les virages et les croisements, et dessine le plan
"""
import math
import sys

import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator

# les nœuds : x, z, y, et le cap quand on y passe en s'éloignant de la gare (degrés : 0 vers le sud (+z), 90 vers l'est, 180 vers le nord, 270 vers l'ouest)
NOEUDS = dict(
    butoir=(4, 101, 0, 180), R=(4, 86, 0, 180), G=(2.5, 50, 0, 180), A=(-4, 30, 0, 185), X=(-60, -3, 1, 215), F=(14, -74, 8, 90),
    ile=(-113, 44, 2.6, 270), lune=(93.5, -18, 24.8, 180), T=(-22, -78, 21.5, 20), D=(11, 30, 13, 0), honneur=(-15, 80, 0, 180),
    muree=(88, -66, 8, 90), reserve=(60, 80, 0, 90), cul=(-3, 43, 12.7, 270))

C_PUITS, R_PUITS = (100.0, 6.0), 13.0


def _spirale():
    """De l'entrée du puits (au nord), en tournant par l'est ; deux tours et demi, puis tout droit par-dessus le vide."""
    P = []
    for k in range(0, 23):
        a = math.radians(180 - 360 * 2.5 * k / 22)                                # 180 : au nord
        P.append((C_PUITS[0] + R_PUITS * math.sin(a), C_PUITS[1] + R_PUITS * math.cos(a), 3.0 + 20.3 * k / 22))
    return P


# les voies : de, vers, couleur, points (x, z, y), trous [((x, z) du bord, longueur, genre)], barrages [((x, z), genre, numéro)]
VOIES = dict(
    gare=("butoir", "R", "", [], [], []),
    quai=("R", "G", "", [(3.4, 68, 0)], [], []),
    ligne=("G", "A", "", [], [], []),
    tunnel=("A", "X", "jaune", [(-9.5, 19.5, 0), (-20, 13.5, 0), (-34, 11, 0.2), (-48, 7.5, 0.6)], [], []),
    lac=("A", "ile", "bleu", [(-14, 21.5, 0), (-28, 25, 0), (-44, 32, 0.4), (-62, 40, 1.2), (-76, 43.5, 2.2), (-88, 44, 3.0)], [((-89, 44), 15, "tremplin")], []),
    rive=("ile", "G", "", [(-120, 49.5, 2.6), (-119.5, 58, 2.6), (-111, 62.5, 2.8), (-100, 64, 3.0), (-84, 65.5, 2.4), (-66, 69, 1.2), (-44, 71, 0.3), (-23, 68.5, 0), (-7, 63.5, 0), (0.5, 57, 0)],
          [((-105, 63.4), 14, "tremplin")], []),
    noire=("X", "F", "jaune", [(-69, -13, 1.3), (-82, -16, 1.8), (-97, -14, 2.2), (-109, -21, 2.6), (-110, -34, 3.0), (-100, -42, 3.4), (-88, -36, 3.9), (-77, -34, 4.4), (-72, -44, 5.0), (-77, -57, 5.6),
                                (-69, -69, 6.4), (-52, -73.5, 7.2), (-32, -74, 7.9), (-12, -74, 8)], [], []),
    gouffre=("X", "lune", "bleu", [(-66, -12, 1), (-65.5, -22, 1), (-57, -28.5, 0.9), (-46, -27, 0.7), (-34, -20, 0.6), (-22, -14.5, 0.6), (-10, -12.6, 0.6), (4, -12.2, 1.2), (18, -11.5, 0.6), (32, -9, 0.6),
                                    (48, -7, 1.0), (66, -7, 1.8), (84, -7, 2.6)] + _spirale() + [(94.6, 16.2, 24.2), (93.4, 10.5, 25.0), (93.4, 0, 25.2), (93.5, -8, 24.8)], [((3.5, -12.2), 14, "tremplin"), ((93.4, 9.0), 14, "tremplin")], []),
    raccourci=("A", "F", "vert", [(-4.6, 18, 1.3), (-4, 4, 3.2), (-2, -12, 5.2), (0, -28, 6.4), (0.5, -46, 7.4), (1.5, -60, 7.9), (5.5, -70, 8)], [((-4.3, 9), 4.5, "trou"), ((-3, -5), 4.5, "trou"), ((-0.8, -19), 4.5, "trou")], []),
    muree=("F", "muree", "rouge", [(30, -74.5, 8), (50, -73, 8), (70, -68, 8)], [], [((52, -72.7), "papier", 0)]),
    montee=("F", "T", "", [(24, -78.5, 8.6), (29, -91, 10.2), (25, -105, 12), (12, -114, 13.8), (-4, -116, 15.4), (-18, -110, 17), (-26, -99, 18.7), (-27, -87, 20.3)], [], [((26.6, -82.5), "forge", 1)]),
    viaduc=("T", "D", "", [(-16, -66, 20.6), (-9, -52, 19.6), (-6, -36, 18.6), (-1, -20, 17.4), (6, -4, 16.2), (10, 12, 14.6)], [((2, -13), 15, "tremplin")], []),
    cul=("D", "cul", "", [], [], []),
    lanternes=("D", "honneur", "jaune", [(11, 40, 12.6), (18, 51, 12), (31, 58, 11.4), (39, 69, 10.8), (39.5, 84, 9.8), (32, 95, 8.4), (22, 98.4, 7.6), (13.2, 98.6, 7.0), (-1.4, 98.6, 3.6), (-9, 97.6, 2.7), (-15.4, 92, 1.4)],
               [((13, 98.6), 14, "tremplin")], [((39.8, 76), "papier", 2)]),
    reserve=("R", "reserve", "violet", [(8, 80, 0), (20, 78.5, 0), (40, 79.5, 0)], [], [((24, 78.6), "grille", 0)]),
)
PAS = 0.5


def cap(a):
    a = math.radians(a)
    return np.array([math.sin(a), math.cos(a)])


def tracer(nom):
    """La voie, un point tous les 50 cm : x, y, z."""
    de, vers, _, pts, _, _ = VOIES[nom]
    a, b = NOEUDS[de], NOEUDS[vers]
    ta, tb = cap(a[3]), cap(b[3])
    P = np.array([(a[0], a[1], a[2])] + list(pts) + [(b[0], b[1], b[2])], float)
    u = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P[:, :2], axis=0).T) ** 0.5)])
    d = lambda i, t: t * np.hypot(*(P[i + 1, :2] - P[i, :2])) / (u[i + 1] - u[i])
    f = CubicSpline(u, P[:, :2], bc_type=((1, d(0, ta)), (1, d(len(P) - 2, tb))))
    w = np.linspace(0, u[-1], 4000)
    q = f(w)
    l = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(q, axis=0).T))])
    lu = np.interp(u, w, l)
    n = max(2, int(round(l[-1] / PAS)) + 1)
    s = np.linspace(0, l[-1], n)
    x, z = np.interp(s, l, q[:, 0]), np.interp(s, l, q[:, 1])
    y = PchipInterpolator(lu, P[:, 2])(s)
    k = np.ones(9) / 9                                       # les changements de pente, adoucis
    yy = np.convolve(np.pad(y, 4, mode="edge"), k, "valid")
    m = np.minimum(1, np.minimum(np.arange(n), np.arange(n)[::-1]) / 5.0)
    return np.stack([x, y * (1 - m) + yy * m, z], 1)


_CACHE = {}


def voie(nom):
    if nom not in _CACHE:
        _CACHE[nom] = tracer(nom)
    return _CACHE[nom]


def longueurs(P):
    return np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])


def ou(P, x, z):
    """À combien de mètres du début passe-t-elle le plus près de là ?"""
    return float(longueurs(P)[np.argmin(np.hypot(P[:, 0] - x, P[:, 2] - z))])


def trous(nom):
    P = voie(nom)
    return [[round(ou(P, *b), 2), round(ou(P, *b) + l, 2), g] for (b, l, g) in VOIES[nom][4]]


def barrages(nom):
    P = voie(nom)
    return [[round(ou(P, *b), 2), g, i] for (b, g, i) in VOIES[nom][5]]


def infos():
    """Ce que lit le jeu (scripts/wagonnet.gd)."""
    return [dict(id=k, de=v[0], vers=v[1], couleur=v[2], pts=[[round(float(c), 3) for c in p] for p in voie(k)], trous=trous(k), barrages=barrages(k)) for k, v in VOIES.items()]


def dans_un_trou(nom, marge=0.0):
    l = longueurs(voie(nom))
    m = np.zeros(len(l), bool)
    for (a, b, _) in trous(nom):
        m |= (l > a - marge) & (l < b + marge)
    return m


def verifie():
    ok = True
    print("%-10s %6s %7s %7s  trous" % ("voie", "long", "pente", "rayon"))
    for k in VOIES:
        P = voie(k)
        l = longueurs(P)
        pente = np.abs(np.diff(P[:, 1])) / np.maximum(1e-6, np.hypot(np.diff(P[:, 0]), np.diff(P[:, 2])))
        pente = pente * ~dans_un_trou(k)[1:]                    # (en vol, elle peut descendre)
        d = np.diff(P[:, [0, 2]], axis=0)
        a = np.unwrap(np.arctan2(d[:, 0], d[:, 1]))
        r = PAS * 4 / np.maximum(1e-4, np.abs(a[4:] - a[:-4]))
        i = int(np.argmin(r))
        mal = [] if pente.max() < 0.19 else ["pente en (%.0f, %.0f)" % tuple(P[int(np.argmax(pente))][[0, 2]])]
        if r.min() < 5.0:
            mal.append("virage en (%.0f, %.0f)" % (P[i + 2][0], P[i + 2][2]))
        for (x, y, g) in trous(k):
            if g == "tremplin" and min(x, l[-1] - y) < 0:
                mal.append("tremplin hors de la voie")
        ok &= not mal
        print("%-10s %6.1f %6.1f%% %7.1f  %s  %s" % (k, l[-1], pente.max() * 100, r.min(), trous(k), " !! " + ", ".join(mal) if mal else ""))
    noms = list(VOIES)
    for i, a in enumerate(noms):
        for b in noms[i + 1:]:
            A, B = voie(a), voie(b)
            d = np.hypot(A[:, None, 0] - B[None, :, 0], A[:, None, 2] - B[None, :, 2])
            h = np.abs(A[:, None, 1] - B[None, :, 1])
            commun = set(VOIES[a][:2]) & set(VOIES[b][:2])
            loin = np.ones_like(d, bool)
            for n in commun:
                c = NOEUDS[n]
                loin &= np.hypot(A[:, None, 0] - c[0], A[:, None, 2] - c[1]) > 14
            m = (d < 3.2) & (h < 3.4) & loin
            if m.any():
                p, q = np.unravel_index(np.argmin(np.where(m, d + h, 1e9)), d.shape)
                ok = False
                print("!! %s et %s se gênent en (%.0f, %.0f) : %.1f m à côté, %.1f m plus haut" % (a, b, A[p][0], A[p][2], d[p, q], h[p, q]))
    # une voie ne se gêne pas elle-même
    for a in noms:
        A = voie(a)
        l = longueurs(A)
        d = np.hypot(A[:, None, 0] - A[None, :, 0], A[:, None, 2] - A[None, :, 2])
        m = (d < 3.2) & (np.abs(A[:, None, 1] - A[None, :, 1]) < 3.4) & (np.abs(l[:, None] - l[None, :]) > 14)
        if m.any():
            p, q = np.argwhere(m)[0]
            ok = False
            print("!! %s se gêne elle-même en (%.0f, %.0f)" % (a, A[p][0], A[p][2]))
    print("total %.0f m ; %s" % (sum(longueurs(voie(k))[-1] for k in noms), "tout va bien" if ok else "à corriger"))
    return ok


def dessine(f):
    from PIL import Image, ImageDraw
    e, X0, Z0 = 6, -130, -125
    im = Image.new("RGB", (int(260 * e), int(245 * e)), "#2c2836")
    d = ImageDraw.Draw(im)
    T = {"": "#e8dcc8", "jaune": "#f6c945", "bleu": "#4f9be8", "vert": "#6fc05a", "rouge": "#e2564a", "violet": "#9a6ad8"}
    q = lambda p: ((p[0] - X0) * e, (p[-1] - Z0) * e)
    try:
        import mine
        for (x, y, z, rx, h, rz) in mine.SALLES:
            d.ellipse([*q((x - rx, z - rz)), *q((x + rx, z + rz))], fill="#4a4458")
    except Exception:
        pass
    for k in sorted(VOIES, key=lambda k: voie(k)[:, 1].mean()):
        P, m = voie(k), dans_un_trou(k)
        for i in range(len(P) - 1):
            d.line([q(P[i]), q(P[i + 1])], fill=T[VOIES[k][2]] if not m[i] else "#ff4fa0", width=7 if not m[i] else 2)
        for j in range(0, len(P), 40):
            d.text((q(P[j])[0] + 6, q(P[j])[1] - 6), "%.0f" % P[j][1], fill="#ffffff")
    for k, n in NOEUDS.items():
        x, z = q(n[:2])
        d.ellipse([x - 7, z - 7, x + 7, z + 7], fill="#ffffff")
        d.text((x + 9, z + 4), k, fill="#ffe0a0")
    for g in range(-120, 121, 20):
        d.text((q((g, 0))[0], 2), str(g), fill="#9a94a8")
        d.text((2, q((0, g))[1]), str(g), fill="#9a94a8")
    im.save(f)


if __name__ == "__main__":
    bon = verifie()
    if len(sys.argv) > 1:
        dessine(sys.argv[1])
    sys.exit(0 if bon else 1)
