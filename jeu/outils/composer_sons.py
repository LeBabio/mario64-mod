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
