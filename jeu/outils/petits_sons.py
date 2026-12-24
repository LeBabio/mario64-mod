#!/usr/bin/env python3
"""Trois petits sons calculés, sans rien demander à personne : quelqu'un qui applaudit, un accordéon à bout de souffle, une touche de piano.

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


if __name__ == "__main__":
    applaudit(), accordeon(), note()
