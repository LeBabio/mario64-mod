#!/usr/bin/env python3
"""De petits sons calculés, sans rien demander à personne : quelqu'un qui applaudit, un accordéon à bout de souffle, une touche de piano,
un petit vaporisateur, une vague d'eau claire.

    python3 outils/petits_sons.py
"""
import os
import subprocess

import numpy as np

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons")
F = 44100
g = np.random.default_rng(7)


def bande(x, a, b):
    X, f = np.fft.rfft(x), np.fft.rfftfreq(len(x), 1 / F)
    return np.fft.irfft(X * np.exp(-0.5 * (np.log(np.maximum(f, 1) / np.sqrt(a * b)) / np.log(b / a) * 2.2) ** 2), len(x))


def salle(x, duree, force):                                   # l'écho d'une petite salle en bois
    n = int(duree * F)
    r = bande(g.normal(size=n), 300, 3500) * np.exp(-np.arange(n) / F * 5.5 / duree)
    r /= np.sqrt((r ** 2).sum())
    y = np.convolve(x, r)[:len(x) + n // 2]
    return np.pad(x, (0, len(y) - len(x))) + force * y


def ecrire(nom, x, rms_db):
    n = int(0.02 * F)
    x = x.copy()
    x[-n * 4:] *= np.linspace(1, 0, n * 4)
    fort = np.sort(np.abs(x))[-len(x) // 5:]
    x *= 10 ** (rms_db / 20) / np.sqrt((fort ** 2).mean())
    x = np.tanh(x * 1.1) / 1.1
    p = subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(F), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", os.path.join(SORTIE, nom + ".ogg")], stdin=subprocess.PIPE)
    p.communicate(x.astype("<f4").tobytes())
    print(nom, "%.2f s" % (len(x) / F))


def applaudit():
    x = np.zeros(int(2.5 * F))
    for q in range(3):                                        # trois personnes, chacune à son rythme
        t, pas, ton = 0.05 + 0.13 * q, 0.235 + 0.028 * q, (900, 1250, 1050)[q]
        fin = (2.0, 1.6, 2.25)[q]
        while t < fin:
            n = int(0.05 * F)
            c = bande(g.normal(size=n), ton * g.uniform(0.7, 0.85), ton * g.uniform(1.9, 2.5)) * np.exp(-np.arange(n) / F * 110)
            i = int(t * F)
            x[i:i + n] += c / np.abs(c).max() * g.uniform(0.6, 1.0) * (1.0, 0.7, 0.55)[q] * min(1, (fin - t) * 2 + 0.35)
            t += pas * g.uniform(0.92, 1.08)
    ecrire("applaudit", salle(x, 0.7, 0.55), -21)


def accordeon():
    T = 1.9
    t = np.arange(int(T * F)) / F
    x = np.zeros_like(t)
    def anche(f, t0, t1, force):                              # deux anches mal accordées, un souffle qui faiblit
        k = np.clip((t - t0) / 0.07, 0, 1) * np.clip((t1 - t) / 0.16, 0, 1)
        fin = np.clip((t - 1.25) / 0.6, 0, 1)
        r = np.zeros_like(t)
        for d in (1.0, 1.011):
            ph = np.cumsum(f * d * (1 - 0.10 * fin ** 2) * (1 + 0.004 * np.sin(2 * np.pi * 5.3 * t))) / F * 2 * np.pi
            for h in range(1, 13):
                r += np.sin(h * ph + h) * (1.0 if h % 2 else 0.7) / h ** 1.05
        return r * k * force
    x += anche(311, 0.05, 0.62, 1.0) + anche(392, 0.08, 0.62, 0.8) + anche(294, 0.70, 1.8, 1.0) + anche(415, 0.74, 1.75, 0.75)
    souffle = bande(g.normal(size=len(t)), 500, 2600)
    x += souffle / np.abs(souffle).max() * (1.1 * np.clip((t - 1.2) / 0.5, 0, 1) * np.clip((1.9 - t) / 0.2, 0, 1) + 0.25)
    ecrire("accordeon", salle(x * 0.3, 0.3, 0.2), -23)


def note():
    t = np.arange(int(1.6 * F)) / F
    x = np.zeros_like(t)
    f = 392.0
    for h in range(1, 11):
        fh = f * h * np.sqrt(1 + 0.0006 * h * h)
        for d in (0.9994, 1.0007):
            x += np.sin(2 * np.pi * fh * d * t) * np.exp(-t * (2.0 + 0.9 * h)) / h ** 1.35
    m = bande(g.normal(size=len(t)), 150, 900) * np.exp(-t * 70)       # le marteau
    x += m / np.abs(m).max() * 0.35
    ecrire("note", salle(x * np.clip(t / 0.004, 0, 1), 0.5, 0.25), -22)


def vapo():                                                   # on souffle dans un petit tuyau : pschiiit, et des gouttelettes
    t = np.arange(int(0.62 * F)) / F
    x = bande(g.normal(size=len(t)), 2600, 9000)
    x = x / np.abs(x).max() * np.clip(t / 0.05, 0, 1) * np.clip((0.55 - t) / 0.22, 0, 1) * (1 + 0.25 * np.sin(2 * np.pi * 23 * t))
    b = bande(g.normal(size=len(t)), 350, 1100)               # le souffle, dessous
    x += b / np.abs(b).max() * 0.35 * np.clip(t / 0.09, 0, 1) * np.clip((0.50 - t) / 0.25, 0, 1)
    ecrire("vapo", salle(x, 0.25, 0.15), -25)


def lavage():                                                 # l'eau qui part en rond, loin, et qui s'en va
    t = np.arange(int(2.6 * F)) / F
    x = np.zeros_like(t)
    for a, b, t0, monte, tombe, force in ((180, 900, 0.0, 0.10, 1.6, 1.0), (900, 3800, 0.05, 0.35, 2.4, 0.7), (3000, 9000, 0.25, 0.7, 2.5, 0.35)):
        r = bande(g.normal(size=len(t)), a, b)
        x += r / np.abs(r).max() * force * np.clip((t - t0) / monte, 0, 1) * np.clip((tombe - t) / (tombe * 0.75), 0, 1) ** 1.6
    for i in range(26):                                       # des gouttes qui retombent
        t0 = 0.4 + 1.9 * g.random() ** 0.8
        f = g.uniform(700, 1900)
        n = int(0.09 * F); k = int(t0 * F)
        if k + n > len(x): continue
        q = np.arange(n) / F
        x[k:k + n] += np.sin(2 * np.pi * (f * q + f * 3.0 * q ** 2)) * np.exp(-q * 55) * 0.16 * (1.2 - t0 / 2.6)
    ecrire("lavage", salle(x, 0.6, 0.3), -21)


def voix(f0, T, formants, souffle=0.05, grain=0.0):              # une petite voix de bête : des impulsions, et la forme de la bouche
    n = int(T * F)
    t = np.arange(n) / F
    f = f0(t / T)
    ph = np.cumsum(f) / F
    if grain:
        ph = ph + grain * np.cumsum(g.normal(size=n)) / np.sqrt(F)
    x = np.clip(1.0 - 5.0 * (ph % 1.0), -0.25, 1.0) + souffle * g.normal(size=n)
    X, q = np.fft.rfft(x), np.fft.rfftfreq(n, 1 / F)
    m = sum(a * np.exp(-0.5 * ((q - c) / l) ** 2) for (c, l, a) in formants)
    return np.fft.irfft(X * m, n), t / T


def coa():                                                    # la grenouille : deux petits coups de gorge
    y = np.zeros(int(0.46 * F))
    for d, T, h in ((0.0, 0.13, 1.0), (0.17, 0.24, 1.22)):
        x, u = voix(lambda k, h=h: h * (64 + 26 * np.sin(np.pi * k)), T, ((620, 150, 1.0), (1500, 260, 0.55), (2500, 300, 0.16)), 0.03, 0.02)
        x *= np.minimum(1, u * 9) * np.minimum(1, (1 - u) * 5)
        i = int(d * F)
        y[i:i + len(x)] += x
    ecrire("coa", salle(y, 0.3, 0.2), -20)


def coin():                                                   # le canard : un « coin » tout nasal
    x, u = voix(lambda k: 255 - 70 * k + 18 * np.sin(k * 40), 0.21, ((950, 190, 0.8), (1750, 230, 1.0), (3000, 380, 0.45)), 0.10, 0.012)
    ecrire("coin", salle(x * np.minimum(1, u * 14) * np.minimum(1, (1 - u) * 4), 0.3, 0.2), -20)


def bele():                                                   # le mouton
    x, u = voix(lambda k: 300 + 24 * np.sin(k * 0.72 * 2 * np.pi * 8.5) - 40 * k, 0.72, ((700, 170, 1.0), (1650, 260, 0.6), (2700, 320, 0.22)), 0.05, 0.008)
    ecrire("bele", salle(x * (0.72 + 0.28 * np.sin(u * 0.72 * 2 * np.pi * 8.5)) * np.minimum(1, u * 10) * np.minimum(1, (1 - u) * 3.5), 0.4, 0.25), -21)


def a_cascade():                                              # la cascade de la Vallée : une boucle sans couture (tout est périodique)
    n = 6 * F
    f = np.fft.rfftfreq(n, 1 / F)
    def souffle(a, b):                                       # du bruit dont la fin rejoint le début
        X = (g.normal(size=len(f)) + 1j * g.normal(size=len(f))) * np.exp(-0.5 * (np.log(np.maximum(f, 1) / np.sqrt(a * b)) / np.log(b / a) * 2.2) ** 2)
        x = np.fft.irfft(X, n)
        return x / x.std()
    t = np.arange(n) / n * 2 * np.pi
    x = souffle(90, 420) * (1 + 0.16 * np.sin(5 * t) + 0.10 * np.sin(13 * t + 1)) + 0.62 * souffle(500, 2600) * (1 + 0.20 * np.sin(9 * t + 2)) + 0.20 * souffle(3000, 9000) * (1 + 0.3 * np.sin(17 * t))
    x *= 0.12 / x.std()
    p = subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(F), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", os.path.join(SORTIE, "a_cascade.ogg")], stdin=subprocess.PIPE)
    p.communicate(np.tanh(x).astype("<f4").tobytes())
    print("a_cascade 6 s")


def rail():                                                   # le wagonnet passe un joint : ta-tac, du fer posé sur du bois
    t = np.arange(int(0.42 * F)) / F
    def tac(haut):
        x = sum(a * np.sin(2 * np.pi * f * haut * t + p) * np.exp(-t * k) for (f, a, k, p) in ((132, 1.0, 34, 0.3), (205, 0.6, 40, 1.0), (610, 0.34, 62, 0.0), (1385, 0.20, 80, 0.6), (2240, 0.10, 95, 0.2)))
        x += 0.9 * bande(g.normal(size=len(t)), 300, 2600) * np.exp(-t * 130)
        x[:60] *= np.linspace(0, 1, 60)
        return x
    x = tac(1.0)
    d = int(0.085 * F)
    x[d:] += 0.74 * tac(0.93)[:-d]
    ecrire("rail", salle(x, 0.5, 0.30), -19)


def rail_roule():                                             # et entre les joints, il gronde : une boucle sans couture
    n = 2 * F
    f = np.fft.rfftfreq(n, 1 / F)
    def souffle(a, b):
        X = (g.normal(size=len(f)) + 1j * g.normal(size=len(f))) * np.exp(-0.5 * (np.log(np.maximum(f, 1) / np.sqrt(a * b)) / np.log(b / a) * 2.2) ** 2)
        x = np.fft.irfft(X, n)
        return x / x.std()
    t = np.arange(n) / n * 2 * np.pi
    x = souffle(55, 210) * (1 + 0.22 * np.sin(14 * t)) + 0.30 * souffle(240, 900) * (1 + 0.35 * np.sin(14 * t + 1)) + 0.07 * souffle(1500, 4200) * (1 + 0.5 * np.sin(28 * t))
    x *= 0.13 / x.std()
    p = subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(F), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", os.path.join(SORTIE, "rail_roule.ogg")], stdin=subprocess.PIPE)
    p.communicate(np.tanh(x).astype("<f4").tobytes())
    print("rail_roule 2 s")


if __name__ == "__main__":
    import sys
    tous = {f.__name__: f for f in (applaudit, accordeon, note, vapo, lavage, coa, coin, bele, a_cascade, rail, rail_roule)}
    for n in sys.argv[1:] or tous: tous[n]()
