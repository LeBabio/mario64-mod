-- Généré par outils/aventure_ciel.py : ne pas modifier à la main.
-- Positions de la Nuit étoilée et de la Mer de nuages utiles au Lua (voute_celeste.lua).
CIEL_DONNEES = {
    anneaux = { { x = 0, y = 1600, z = -2000, yaw = 180 }, { x = -2200, y = 1450, z = -3400, yaw = 238 }, { x = -2600, y = 1250, z = -5600, yaw = 191 }, { x = -600, y = 1400, z = -6800, yaw = 120 }, { x = 1600, y = 1200, z = -5800, yaw = 65 }, { x = 2600, y = 1050, z = -3600, yaw = 24 }, { x = 1400, y = 900, z = -1800, yaw = 327 } },
    arc = { depart = { -3400, 100, 800 }, arrivee = { -4150, 900, -1720 }, largeur = 500, fleche = 200 },
    ascenseurs = { { centre = { 3500, 400, 100 }, axe = "y", amplitude = 300, periode = 180, phase = 0 }, { centre = { 3900, 700, -700 }, axe = "x", amplitude = 400, periode = 220, phase = 0.3 }, { centre = { 4100, 900, -1450 }, axe = "y", amplitude = 250, periode = 160, phase = 0.6 } },
    bouton_soleil = { -4300, 1240, -5950 },
    bouton_vent = { 4300, 1100, -5900 },
    casquette = { 0, 420, 480 },
    colonne = { x = 0, z = -1400, r = 230, y0 = 1460, y1 = 3800 },
    fondants = { { -4400, 960, -3350 }, { -4000, 1030, -3950 }, { -4450, 1100, -4550 }, { -4050, 1170, -5150 } },
    girouette = { 4560, 1800, -5900 },
    limite = 10500,
    mobiles_jardin = { { centre = { 700, 3650, -2700 }, axe = "x", amplitude = 350, periode = 200, phase = 0 }, { centre = { 1500, 3750, -3300 }, axe = "z", amplitude = 300, periode = 240, phase = 0.4 }, { centre = { 2150, 3850, -3900 }, axe = "y", amplitude = 150, periode = 160, phase = 0.7 } },
    orage = { 0, 2000, -1400 },
    pont = { x0 = 4180, x1 = 4420, z0 = -5450, z1 = -2900, y = 1100, trous = { { -3820, -3600 }, { -5020, -4800 } }, piliers = { -3250, -4200, -5200 }, pilier_x = 4510 },
    rayon_anneau = 450,
    soleil = { -6600, 3000, -6600, 700 },
    tremplin = { x = 0, y = 300, z = 0, r = 240 },
    etoiles_nuit = {
        [0] = { 0, 1500, -3580 },
    },
    etoiles_nuages = {
        [0] = { 2700, 4150, -4500 },
    },
}
