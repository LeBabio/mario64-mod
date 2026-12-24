"""Les trois bruits de saut, tirés du même souffle de tissu (assets/sons/saut.ogg) : le deuxième et le troisième montent un peu, avec une note ronde et douce.

    python3 sauts.py            # récrit saut2.ogg et saut3.ogg
"""
import os
import subprocess

import numpy as np

SONS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons")
F = 44100


def lit(nom):
    return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(SONS, nom), "-ac", "1", "-ar", str(F), "-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32).copy()


def ecrit(nom, x, rms):
    x = x * min(0.8 / np.abs(x).max(), rms / np.sqrt((x ** 2).mean()))
    n = int(0.03 * F)
    x[-n:] *= np.linspace(1, 0, n) ** 2
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(F), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", os.path.join(SONS, nom)], input=x.astype(np.float32).tobytes(), check=True)


def vite(x, k):
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def note(f0, f1, duree, monte=0.10):
    """Une note de bois, toute ronde : elle glisse de f0 à f1, puis s'éteint."""
    t = np.arange(int(duree * F)) / F
    f = f0 + (f1 - f0) * (1 - np.exp(-t / (monte / 2.5)))
    p = 2 * np.pi * np.cumsum(f) / F
    return (np.sin(p) + 0.12 * np.sin(2 * p)) * np.minimum(t / 0.012, 1) * np.exp(-t / (duree / 4.5))


def mele(*L):
    n = max(int(d * F) + len(x) for x, d, _ in L)
    y = np.zeros(n)
    for x, d, g in L:
        a = int(d * F)
        y[a:a + len(x)] += g * x
    return y


if __name__ == "__main__":
    s = lit("saut.ogg")
    s = s / np.abs(s).max()
    r = np.sqrt((lit("saut.ogg") ** 2).mean())
    ecrit("saut2.ogg", mele((vite(s, 1.14), 0, 1.0), (note(392, 523, 0.26), 0.02, 0.20)), r * 1.05)
    ecrit("saut3.ogg", mele((vite(s, 1.10), 0, 1.0), (vite(s, 1.35), 0.13, 0.55), (note(440, 659, 0.34), 0.02, 0.19), (note(659, 880, 0.36), 0.14, 0.15)), r * 1.05)
