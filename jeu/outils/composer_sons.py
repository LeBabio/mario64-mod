#!/usr/bin/env python3
"""Synthétise les bruitages et les deux musiques du jeu (tout est calculé ici : rien n'est enregistré)."""
import os
import wave

import numpy as np

F = 32000
SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons")
rng = np.random.default_rng(5)


def t(d):
    return np.arange(int(d * F)) / F


def env(d, a=0.005, k=5.0):
    x = t(d)
    return np.minimum(1, x / a) * np.exp(-k * x / d) * np.minimum(1, (d - x) / 0.01)


def balaye(f0, f1, d, forme="sin", k=4.0):
    x = t(d)
    ph = 2 * np.pi * np.cumsum(f0 * (f1 / f0) ** (x / d)) / F
    s = np.sin(ph) if forme == "sin" else np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph)
    return s * env(d, k=k)


def souffle(d, f0, f1, k=4.0):
    """Du bruit filtré dont la hauteur glisse de f0 à f1."""
    n = rng.normal(0, 1, int(d * F))
    y, z1, z2 = np.zeros_like(n), 0.0, 0.0
    fc = f0 * (f1 / f0) ** (t(d) / d)
    for i in range(len(n)):
        g = 2 * np.sin(np.pi * min(fc[i], F / 7) / F)
        z1 += g * (n[i] - z1 - z2 * 1.0)
        z2 += g * z1
        y[i] = z1
    return y / (np.abs(y).max() + 1e-9) * env(d, a=0.01, k=k)


def note(f, d, timbre="kalimba"):
    x = t(d)
    if timbre == "kalimba":
        s = np.sin(2 * np.pi * f * x) * np.exp(-3.2 * x) + 0.4 * np.sin(2 * np.pi * f * 2.98 * x) * np.exp(-9 * x) \
            + 0.15 * np.sin(2 * np.pi * f * 6.1 * x) * np.exp(-20 * x)
    elif timbre == "basse":
        s = (np.sin(2 * np.pi * f * x) + 0.3 * np.sin(4 * np.pi * f * x)) * np.exp(-2.2 * x)
    else:                                     # flûte de verre, pour la vallée
        vib = 1 + 0.004 * np.sin(2 * np.pi * 5 * x)
        s = (np.sin(2 * np.pi * f * x * vib) + 0.18 * np.sin(4 * np.pi * f * x)) * np.minimum(1, x / 0.09) * np.exp(-1.1 * x)
    return s * np.minimum(1, x / 0.004) * np.minimum(1, (d - x) / 0.03)


def ajoute(p, s, debut):
    i = int(debut * F)
    n = np.arange(i, i + len(s)) % len(p)     # (ce qui dépasse revient au début : la boucle est sans couture)
    np.add.at(p, n, s)


def ecrire(nom, s, vol=0.8):
    s = s / (np.abs(s).max() + 1e-9) * vol
    with wave.open(os.path.join(SORTIE, nom + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(F)
        w.writeframes((s * 32767).astype("<i2").tobytes())


def melange(*parts):
    n = max(int(d * F) + len(s) for (s, d) in parts)
    p = np.zeros(n)
    for (s, d) in parts:
        p[int(d * F):int(d * F) + len(s)] += s
    return p


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def musique(nom, bpm, accords, melodie, timbre, basse=True, arpege=(0, 1, 2, 1)):
    temps = 60 / bpm
    p = np.zeros(int(len(accords) * 4 * temps * F))
    for i, ac in enumerate(accords):
        d0 = i * 4 * temps
        if basse:
            ajoute(p, 0.55 * note(hz(ac[0] - 12), 2.4 * temps, "basse"), d0)
            ajoute(p, 0.4 * note(hz(ac[0] - 12 + 7), 1.8 * temps, "basse"), d0 + 2.5 * temps)
        for k in range(8):
            ajoute(p, (0.3 if k % 2 else 0.42) * note(hz(ac[arpege[k % 4]] + 12 * (k // 4 % 2)), 1.4, "kalimba"), d0 + k * temps / 2)
    for (debut, duree, n) in melodie:
        s = 0.62 * note(hz(n), max(0.5, duree * temps * 1.5), timbre)
        ajoute(p, s, debut * temps)
        ajoute(p, 0.22 * s, debut * temps + temps * 0.75)
    ecrire(nom, p, 0.6)


if __name__ == "__main__":
    os.makedirs(SORTIE, exist_ok=True)
    ecrire("saut", melange((balaye(260, 560, 0.17), 0), (0.25 * souffle(0.12, 900, 2500), 0)), 0.45)
    ecrire("saut2", melange((balaye(330, 760, 0.19), 0), (0.25 * souffle(0.12, 900, 2500), 0)), 0.5)
    ecrire("saut3", melange((balaye(400, 1150, 0.32), 0), (0.4 * balaye(800, 2300, 0.3), 0.04), (0.3 * souffle(0.3, 900, 4000), 0)), 0.55)
    ecrire("mur", melange((balaye(180, 90, 0.07), 0), (balaye(380, 820, 0.18), 0.02)), 0.5)
    ecrire("pas", souffle(0.07, 500, 250, 6), 0.22)
    ecrire("chute", melange((balaye(150, 60, 0.14), 0), (0.5 * souffle(0.12, 700, 200), 0)), 0.45)
    ecrire("pilon", melange((balaye(200, 38, 0.4), 0), (0.7 * souffle(0.35, 1400, 120), 0)), 0.8)
    ecrire("elan", souffle(0.28, 500, 2600, 3), 0.4)
    ecrire("pinceau", melange((souffle(0.2, 1000, 3800, 3), 0), (0.3 * souffle(0.12, 400, 900), 0.08)), 0.45)
    ecrire("goutte", melange((balaye(900, 1700, 0.09, k=3), 0), (0.7 * note(hz(88), 0.4), 0.05)), 0.4)
    ecrire("vermillon", melange((note(hz(76), 0.5), 0), (note(hz(80), 0.5), 0.08), (note(hz(83), 0.7), 0.16)), 0.5)
    ecrire("eclat", melange(*[(note(hz(n), 1.6), 0.11 * i) for i, n in enumerate((60, 64, 67, 72, 76, 79, 84, 88))],
                            (0.35 * souffle(1.2, 400, 5000, 2), 0.1), (0.8 * note(hz(48), 2.0, "basse"), 0.75), (note(hz(91), 1.8), 1.0)), 0.7)
    ecrire("splotch", melange((balaye(420, 70, 0.16, "riche"), 0), (0.8 * souffle(0.22, 1800, 240), 0)), 0.6)
    ecrire("mal", melange((balaye(520, 180, 0.28, "riche"), 0), (0.3 * souffle(0.15, 900, 300), 0)), 0.5)
    ecrire("plouf", melange((souffle(0.5, 2400, 260, 4), 0), (0.5 * balaye(180, 420, 0.2), 0.12)), 0.6)
    ecrire("miroir", melange(*[(note(hz(n), 1.8, "verre"), 0.09 * i) for i, n in enumerate((69, 76, 81, 88))]), 0.55)
    ecrire("toile", melange((souffle(1.0, 200, 3000, 2), 0), (balaye(180, 720, 0.9), 0.05), (note(hz(84), 1.2), 0.8)), 0.6)
    ecrire("menu", note(hz(79), 0.25), 0.3)
    ecrire("parle", melange((balaye(300, 380, 0.05), 0), (balaye(360, 280, 0.06), 0.07)), 0.3)
    ecrire("vent", melange((souffle(4.5, 300, 2600, 1.2), 0), (0.8 * balaye(90, 40, 3.5, k=1), 0.4)), 0.7)
    ecrire("pigment", melange(*[(note(hz(n), 2.6, "verre" if i % 2 else "kalimba"), 0.15 * i) for i, n in enumerate((48, 55, 60, 64, 67, 72, 76, 79, 84, 91))],
                              *[(0.8 * note(hz(n), 3.0, "verre"), 1.7) for n in (60, 64, 67, 72, 76)], (0.5 * souffle(2.6, 300, 6000, 1.5), 0.1), (note(hz(36), 3.0, "basse"), 1.7)), 0.8)
    ecrire("porte", melange((balaye(130, 90, 0.25, "riche"), 0), (0.5 * souffle(0.4, 500, 900), 0.05), (balaye(110, 55, 0.2), 0.42)), 0.55)
    ecrire("tic", balaye(1500, 900, 0.03), 0.25)
    ecrire("feuille", melange((balaye(220, 760, 0.26), 0), (0.7 * souffle(0.25, 1800, 5000, 3), 0)), 0.5)
    ecrire("pousse", melange((souffle(0.9, 700, 3600, 2), 0), *[(0.5 * note(hz(n), 0.8), 0.09 * i) for i, n in enumerate((67, 71, 74, 79, 83))]), 0.55)
    ecrire("feu", melange((souffle(1.1, 300, 1500, 2), 0), *[(0.5 * souffle(0.05, 2500, 900, 8), 0.12 + 0.11 * i) for i in range(8)]), 0.6)
    # le jardin : majeur, léger, en balançant
    musique("m_jardin", 104, [(60, 64, 67), (57, 60, 64), (65, 69, 72), (67, 71, 74), (60, 64, 67), (64, 67, 71), (65, 69, 72), (67, 71, 74)],
            [(0, 1.5, 76), (1.5, .5, 79), (2, 2, 84), (4, 1, 81), (5, 1, 79), (6, 2, 76), (8, 1.5, 77), (9.5, .5, 81), (10, 1, 84), (11, 1, 81),
             (12, 3, 79), (16, 1.5, 76), (17.5, .5, 79), (18, 2, 84), (20, 1, 86), (21, 1, 83), (22, 2, 79), (24, 1, 81), (25, 1, 84), (26, 1, 81),
             (27, 1, 77), (28, 1, 79), (29, 1, 74), (30, 1.5, 71)], "kalimba")
    # la vallée : plus lent, un peu mystérieux, une mélodie qui se répond en miroir
    a = [(0, 2, 69), (2, 1, 72), (3, 1, 76), (4, 3, 74), (8, 2, 72), (10, 1, 71), (11, 1, 67), (12, 3, 69)]
    b = [(16 + d, l, 145 - n) for (d, l, n) in a]
    musique("m_vallee", 76, [(57, 60, 64), (62, 65, 69), (55, 59, 62), (57, 60, 64), (53, 57, 60), (60, 64, 67), (52, 56, 59), (57, 60, 64)],
            a + b, "verre")
    # le monde gris : presque rien, quelques notes loin les unes des autres
    musique("m_gris", 58, [(57, 60, 64), (53, 57, 60), (50, 53, 57), (52, 55, 59)],
            [(0, 3, 76), (3.5, 1, 72), (5, 3, 69), (9, 2, 74), (11.5, 1, 72), (13, 3, 71)], "verre", basse=False, arpege=(0, 2, 1, 2))
    # le bourg : une petite valse de marché, ramenée à quatre temps
    musique("m_bourg", 118, [(65, 69, 72), (65, 69, 72), (70, 74, 77), (72, 76, 79), (62, 65, 69), (67, 70, 74), (60, 64, 67), (65, 69, 72)],
            [(0, 1, 81), (1, .5, 84), (1.5, .5, 81), (2, 1, 77), (3, 1, 72), (4, 1, 77), (5, .5, 81), (5.5, .5, 77), (6, 2, 81), (8, 1, 82), (9, .5, 86), (9.5, .5, 82), (10, 1, 77),
             (11, 1, 82), (12, 1, 84), (13, 1, 79), (14, 1.5, 76), (16, 1, 77), (17, .5, 81), (17.5, .5, 77), (18, 2, 74), (20, 1, 82), (21, 1, 79), (22, 2, 74), (24, 1, 76),
             (25, .5, 79), (25.5, .5, 76), (26, 1, 72), (27, 1, 76), (28, 3, 77)], "kalimba")
    # la veille au soir : une berceuse
    musique("m_nuit", 66, [(60, 64, 67), (57, 60, 64), (53, 57, 60), (55, 59, 62)],
            [(0, 2, 79), (2, 1, 76), (3, 1, 72), (4, 3, 76), (8, 2, 77), (10, 1, 76), (11, 1, 72), (12, 3, 74)], "verre")
    # les collines : une promenade à trois temps cachée dans quatre, en sol
    musique("m_collines", 112, [(55, 59, 62), (60, 64, 67), (55, 59, 62), (57, 62, 66), (52, 55, 59), (60, 64, 67), (57, 60, 64), (62, 66, 69)],
            [(0, 1, 74), (1, .5, 79), (1.5, .5, 78), (2, 1.5, 79), (4, 1, 76), (5, 1, 79), (6, 1.5, 84), (8, 1, 83), (9, .5, 81), (9.5, .5, 79), (10, 2, 74), (12, 1, 78), (13, 1, 81), (14, 1.5, 74),
             (16, 1, 76), (17, .5, 79), (17.5, .5, 83), (18, 2, 79), (20, 1, 84), (21, 1, 79), (22, 1.5, 76), (24, 1, 81), (25, 1, 79), (26, 1, 76), (27, 1, 72), (28, 3, 74)], "kalimba")
    # la mine : grave, des gouttes qui tombent
    musique("m_mine", 84, [(50, 53, 57), (50, 53, 57), (46, 50, 53), (48, 52, 55), (50, 53, 57), (43, 46, 50), (45, 49, 52), (50, 53, 57)],
            [(0, 1, 74), (1.5, 1, 77), (3, 2, 81), (8, 1, 82), (9.5, 1, 81), (11, 2, 76), (16, 1, 74), (17.5, .5, 77), (18, 1, 82), (20, 2, 79), (24, 1, 76), (25, 1, 73), (26, 2, 69), (28, 3, 74)], "verre", arpege=(0, 2, 1, 2))
    # la fête : un orgue de manège qui sautille
    musique("m_fete", 138, [(60, 64, 67), (60, 64, 67), (55, 59, 62), (60, 64, 67), (65, 69, 72), (60, 64, 67), (55, 59, 62), (60, 64, 67)],
            [(0, .5, 79), (.5, .5, 78), (1, .5, 79), (1.5, .5, 84), (2, 1, 88), (3, 1, 84), (4, .5, 79), (4.5, .5, 78), (5, .5, 79), (5.5, .5, 84), (6, 2, 88), (8, .5, 86), (8.5, .5, 83), (9, 1, 79), (10, .5, 86), (10.5, .5, 83),
             (11, 1, 79), (12, .5, 84), (12.5, .5, 86), (13, 1, 88), (14, 1.5, 84), (16, .5, 81), (16.5, .5, 84), (17, 1, 89), (18, 1, 86), (19, 1, 84), (20, .5, 79), (20.5, .5, 84), (21, 1, 88), (22, 1.5, 84),
             (24, .5, 83), (24.5, .5, 86), (25, 1, 83), (26, .5, 79), (26.5, .5, 81), (27, 1, 83), (28, 1, 84), (29, .5, 79), (29.5, .5, 76), (30, 1, 72)], "kalimba", arpege=(0, 1, 2, 1))
