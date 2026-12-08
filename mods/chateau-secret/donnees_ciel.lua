-- Généré par outils/aventure_ciel.py : ne pas modifier à la main.
-- Positions de la Nuit étoilée et de la Mer de nuages utiles au Lua (voute_celeste.lua).
CIEL_DONNEES = {
    arc = { depart = { -3400, 100, 800 }, arrivee = { -4150, 900, -1720 }, largeur = 500, fleche = 200 },
    ascenseurs = { { centre = { 3500, 400, 100 }, axe = "y", amplitude = 300, periode = 180, phase = 0 }, { centre = { 3900, 700, -700 }, axe = "x", amplitude = 400, periode = 220, phase = 0.3 }, { centre = { 4100, 900, -1450 }, axe = "y", amplitude = 250, periode = 160, phase = 0.6 } },
    filantes = { { centre = { -1350, 300, 0 }, axe = "z", amplitude = 500, periode = 200, phase = 0 }, { centre = { -2150, 420, 0 }, axe = "y", amplitude = 200, periode = 160, phase = 0.25 }, { centre = { -2950, 540, 0 }, axe = "z", amplitude = 600, periode = 220, phase = 0.5 } },
    etoiles_nuit = {
        [0] = { 0, 1700, -4560 },
        [1] = { -4100, 840, 0 },
        [2] = { 0, 500, 0 },
    },
    etoiles_nuages = {
        [0] = { 0, 1760, -1400 },
        [1] = { -4200, 1100, -2300 },
        [2] = { 4200, 1300, -2300 },
        [3] = { 0, 420, 1500 },
    },
}
