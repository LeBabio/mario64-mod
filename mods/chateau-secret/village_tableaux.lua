-- Les tableaux de la mairie de Bourg-Champignon (voir docs/aventure_conception.md) :
--   - « Le Château de Peach » : ramène au hall du château ;
--   - « La Fête Foraine » (niveau 60, outils/aventure_fete.py) ;
--   - « La Galerie sans fin » (niveau 61, outils/aventure_labyrinthe.py) : un labyrinthe de tableaux.
--
-- Ce fichier est lu après village.lua (ordre alphabétique) : les deux niveaux reçoivent les numéros
-- 60 et 61, ceux des scripts générés.
--
-- Le carnet d'étoiles : la sauvegarde du jeu n'a plus que 7 places libres (prises par la Fête).
-- Les autres étoiles (100 pièces de la Fête, les 5 de la Galerie) sont notées dans le carnet du mod
-- (mod_storage, une clé par fichier de sauvegarde) et ajoutées au compteur d'étoiles de Mario. Elles
-- comptent pour les portes du mod, mais pas pour les portes à étoiles du château d'origine.

---------------------------------------------------------------------------
-- Les niveaux
---------------------------------------------------------------------------
-- Ils empruntent le cours de Bowser des ténèbres, comme le village : chaque étoile prise y est retirée
-- tout de suite et rangée à sa vraie place.
COURS_TABLEAUX = COURSE_BITDW
LEVEL_FETE = level_register("level_fete_entry", COURS_TABLEAUX, "LA FETE FORAINE", "fete", 28000, 0x28, 0x28, 0x28)
LEVEL_LABYRINTHE = level_register("level_labyrinthe_entry", COURS_TABLEAUX, "LA GALERIE SANS FIN", "galerie", 28000,
                                  0x18, 0x18, 0x18)
if LEVEL_FETE ~= 60 or LEVEL_LABYRINTHE ~= 61 then
    log_to_console(string.format("Chateau Secret : Fete au niveau %d, Galerie sans fin au niveau %d (attendus 60 et 61)",
                                 LEVEL_FETE, LEVEL_LABYRINTHE))
end

local DF = FETE_DONNEES
local DL = LABYRINTHE_DONNEES
local DV = VILLAGE_DONNEES

local function fichier()
    return get_current_save_file_num() - 1
end

local function son(m, s)
    play_sound(s, m.marioObj.header.gfx.cameraToObject)
end

local function niveau_zone()
    local np = gNetworkPlayers[0]
    return np.currLevelNum, np.currAreaIndex
end

local function dist2(m, x, z)
    return (m.pos.x - x) ^ 2 + (m.pos.z - z) ^ 2
end

---------------------------------------------------------------------------
-- Le carnet d'étoiles (et les pinceaux de la Galerie)
---------------------------------------------------------------------------
local cacheCarnet = {}
local function lire(nom)
    local cle = nom .. "_" .. get_current_save_file_num()
    if cacheCarnet[cle] == nil then
        cacheCarnet[cle] = tonumber(mod_storage_load(cle) or "0") or 0
    end
    return cacheCarnet[cle]
end
local function cocher(nom, bit)
    local cle = nom .. "_" .. get_current_save_file_num()
    local v = lire(nom) | (1 << bit)
    cacheCarnet[cle] = v
    mod_storage_save(cle, tostring(v))
    save_file_set_flags(SAVE_FLAG_FILE_EXISTS)     -- (le fichier est commencé : le carnet n'est plus effacé)
end
local function compter(v)
    local n = 0
    while v ~= 0 do
        n = n + (v & 1)
        v = v >> 1
    end
    return n
end

function carnet_a(bit) return lire("carnet") & (1 << bit) ~= 0 end
-- (pour les autres fichiers : les mécanismes permanents de la Mer de nuages, voute_celeste.lua)
function carnet_lire(nom) return lire(nom) end
function carnet_cocher(nom, bit) cocher(nom, bit) end

-- Les bits du carnet qui sont vraiment des étoiles (d'anciennes versions du mod en utilisaient d'autres :
-- la Nuit étoilée et la Mer de nuages avaient 7 étoiles, bits 6 à 12. Ils ne comptent plus).
local function bits_etoiles()
    local masque = 0
    local tables = { ETOILES_FETE, ETOILES_LABYRINTHE }
    for _, c in pairs(TABLEAUX_CARNET) do table.insert(tables, c.etoiles) end
    for _, t in ipairs(tables) do
        for _, e in pairs(t) do
            if e[1] == nil then masque = masque | (1 << e[2]) end
        end
    end
    return masque
end
function carnet_nombre() return compter(lire("carnet") & bits_etoiles()) end

-- Le carnet est rangé à part (mod_storage), par numéro de fichier. Quand ce fichier de sauvegarde
-- n'existe pas (jamais commencé, ou effacé dans le menu du jeu), on efface aussi son carnet : sinon
-- une nouvelle partie hériterait des étoiles de l'ancienne (elles s'affichaient bleues sans avoir
-- été prises).
CLES_CARNET = { "carnet", "pinceaux", "ciel" }
local function oublier_si_fichier_vide()
    if not fichier_vide() then return end
    for _, nom in ipairs(CLES_CARNET) do
        if lire(nom) ~= 0 then
            cacheCarnet[nom .. "_" .. get_current_save_file_num()] = 0
            mod_storage_save(nom .. "_" .. get_current_save_file_num(), "0")
        end
    end
end
local function pinceau_trouve(k) return lire("pinceaux") & (1 << k) ~= 0 end
local function pinceaux_nombre() return compter(lire("pinceaux")) end

-- Le compteur d'étoiles de Mario : la sauvegarde + le carnet. (Seulement quand il vaut exactement le
-- total de la sauvegarde : les tests forcent parfois une autre valeur.)
local function compteur_etoiles(m)
    local base = save_file_get_total_star_count(fichier(), COURSE_MIN - 1, COURSE_MAX - 1)
    if m.numStars == base then
        local n = carnet_nombre()
        if n > 0 then m.numStars = base + n end
    end
end

---------------------------------------------------------------------------
-- Les étoiles des deux niveaux
---------------------------------------------------------------------------
-- [index (paramètre de l'étoile)] = { cours, numéro, nom } ou { nil, bit du carnet, nom }
ETOILES_FETE = {
    [0] = { COURSE_VCUTM, 4, "Au sommet de la grande roue" },
    [1] = { COURSE_VCUTM, 5, "Sur le toit du manège" },
    [2] = { COURSE_VCUTM, 6, "Le marteau de force" },
    [3] = { COURSE_WMOTR, 4, "Le roi du tape-taupe" },
    [4] = { COURSE_WMOTR, 5, "Le grand huit" },
    [5] = { COURSE_WMOTR, 6, "Le palais des glaces" },
    [6] = { COURSE_TOTWC, 5, "Les 8 pièces rouges de la fête" },     -- (avant : SA 6, la place de la grotte)
    [7] = { nil, 0, "100 pièces à la fête" },
}
ETOILES_LABYRINTHE = {
    [0] = { nil, 1, "Le Chef-d'œuvre" },
    [1] = { nil, 2, "Les cinq pinceaux" },
    [2] = { nil, 3, "Le secret des dunes" },
    [3] = { nil, 4, "Le phare de la Marine" },
    [4] = { nil, 5, "Les 8 pièces rouges de l'Atelier" },
}
local NB_FETE, NB_LABYRINTHE = 8, 5

-- Les autres niveaux qui rangent leurs étoiles dans le carnet (voute_celeste.lua) :
-- TABLEAUX_CARNET[niveau] = { nom = "...", etoiles = { [index] = { nil, bit, nom } }, nb = ... }
TABLEAUX_CARNET = {}

local function table_etoiles(niv)
    if niv == LEVEL_FETE then return ETOILES_FETE end
    if niv == LEVEL_LABYRINTHE then return ETOILES_LABYRINTHE end
    local c = TABLEAUX_CARNET[niv]
    return c and c.etoiles or nil
end

local function etoile_trouvee(e) return etoile_est_trouvee(e) end

function etoiles_trouvees(niv)
    local t, n = table_etoiles(niv), 0
    for _, e in pairs(t) do
        if etoile_trouvee(e) then n = n + 1 end
    end
    return n
end

local COMPORTEMENTS_ETOILE = { id_bhvStar, id_bhvStarSpawnCoordinates, id_bhvSpawnedStarNoLevelExit }
-- sortie : les étoiles font sortir du niveau (la Fête) ; sinon on reste dans le niveau
function regler_etoiles_carnet(t, sortie)
    for _, bhv in ipairs(COMPORTEMENTS_ETOILE) do
        local o = obj_get_first_with_behavior_id(bhv)
        while o ~= nil do
            if sortie then
                o.oInteractionSubtype = o.oInteractionSubtype & ~INT_SUBTYPE_NO_EXIT
            else
                o.oInteractionSubtype = o.oInteractionSubtype | INT_SUBTYPE_NO_EXIT
            end
            -- (la couleur, dorée ou bleue : etoiles.lua)
            o = obj_get_next_with_same_behavior_id(o)
        end
    end
end

local avantEtoile = nil
hook_event(HOOK_ALLOW_INTERACT, function(m, o, typeInteraction)
    if m.playerIndex == 0 and typeInteraction == INTERACT_STAR_OR_KEY and table_etoiles(niveau_zone()) ~= nil then
        avantEtoile = { flags = save_file_get_star_flags(fichier(), COURS_TABLEAUX - 1), idx = (o.oBehParams >> 24) & 0xFF }
    end
end)
hook_event(HOOK_ON_INTERACT, function(m, o, typeInteraction, valeur)
    if m.playerIndex ~= 0 or typeInteraction ~= INTERACT_STAR_OR_KEY or avantEtoile == nil then return end
    local niv = niveau_zone()
    local t = table_etoiles(niv)
    local f = fichier()
    local nouveaux = save_file_get_star_flags(f, COURS_TABLEAUX - 1) & ~avantEtoile.flags & 0xFF
    if nouveaux ~= 0 then save_file_remove_star_flags(f, COURS_TABLEAUX - 1, nouveaux) end
    local e = t and t[avantEtoile.idx]
    avantEtoile = nil
    if e == nil then return end
    -- à la Fête, l'étoile ramène à la mairie (main.lua, before_warp)
    if niv == LEVEL_FETE then sortieEtoileFete = true end
    if e[1] == nil then
        cocher("carnet", e[2])
    else
        save_file_set_star_flags(f, e[1] - 1, 1 << e[2])
    end
    save_file_do_save(f, true)
    m.numStars = save_file_get_total_star_count(f, COURSE_MIN - 1, COURSE_MAX - 1)
    local nom = niv == LEVEL_FETE and "La Fête Foraine" or "La Galerie sans fin"
    local nb = niv == LEVEL_FETE and NB_FETE or NB_LABYRINTHE
    if TABLEAUX_CARNET[niv] ~= nil then nom, nb = TABLEAUX_CARNET[niv].nom, TABLEAUX_CARNET[niv].nb end
    djui_popup_create(string.format("Étoile trouvée !\n%s\n(%s : %d / %d)", e[3], nom, etoiles_trouvees(niv), nb), 3)
end)

-- Les donneurs d'étoiles (invisibles) : comme au village, ils font apparaître une étoile (sans sortie,
-- sauf à la Fête : là, une étoile ramène à la mairie, comme les tableaux du château).
local recompenses = {}
local function donneur_init(o)
    o.oFlags = OBJ_FLAG_ACTIVE_FROM_AFAR
end
local function donneur_boucle(o)
    local idx = (o.oBehParams >> 24) & 0xFF
    if recompenses[idx] == true then
        recompenses[idx] = "donnee"
        if niveau_zone() == LEVEL_FETE then
            spawn_default_star(o.oHomeX, o.oHomeY, o.oHomeZ)
        else
            spawn_no_exit_star(o.oHomeX, o.oHomeY, o.oHomeZ)
        end
        obj_mark_for_deletion(o)
    end
end
local id_bhvDonneur = hook_behavior(nil, OBJ_LIST_DEFAULT, true, donneur_init, donneur_boucle, "bhvTableauxDonneur")

local function donner_etoile(idx, depuis, vers)
    if recompenses[idx] ~= nil then return end
    recompenses[idx] = true
    spawn_non_sync_object(id_bhvDonneur, E_MODEL_NONE, depuis[1], depuis[2], depuis[3], function(o)
        o.oBehParams = idx << 24
        o.oHomeX, o.oHomeY, o.oHomeZ = vers[1], vers[2], vers[3]
    end)
end

---------------------------------------------------------------------------
-- Entrer dans un tableau
---------------------------------------------------------------------------
-- t : { axe = "x"/"z" (mur) ou "y" (sol, plafond), plan, sens, u0, u1, v0, v1, mode }
local function touche_tableau(m, t)
    if t.axe == "y" then
        if m.pos.x < t.u0 or m.pos.x > t.u1 or m.pos.z < t.v0 or m.pos.z > t.v1 then return false end
        if t.mode == "sol" then
            return m.action == ACT_GROUND_POUND_LAND and math.abs(m.pos.y - t.plan) < 60
        end
        return (m.action & ACT_FLAG_AIR) ~= 0 and m.pos.y + 160 >= t.plan - 60
    end
    local p, u = m.pos.z, m.pos.x
    if t.axe == "x" then p, u = m.pos.x, m.pos.z end
    local devant = (p - t.plan) * t.sens
    -- (sous l'eau, Mario qui nage reste plus loin du mur)
    local loin = (m.action & ACT_FLAG_SWIMMING) ~= 0 and 160 or 80
    if devant < -20 or devant > loin or u < t.u0 or u > t.u1 then return false end
    if m.pos.y + 150 < t.v0 or m.pos.y > t.v1 then return false end
    if t.mode == "ramper" then
        return m.action == ACT_CRAWLING or m.action == ACT_START_CRAWLING or m.action == ACT_STOP_CRAWLING
    end
    -- comme les tableaux du château : on y entre en sautant dedans (ou en nageant), pas en marchant
    return (m.action & (ACT_FLAG_AIR | ACT_FLAG_SWIMMING)) ~= 0
end

-- (le plongeon lui-même est dans main.lua, commun à tous les tableaux)
local function plonger(m, aller)
    plonger_dans(m, aller)
end

-- Les tableaux de la mairie
local VERS_MAIRIE = {
    -- le tableau du château mène au Salon des Voyageurs (annexes, zone 2), devant son tableau du village
    chateau = function() warp_to_warpnode(LEVEL_ANNEXES, 2, 0, 0x0B) end,
    fete = function() warp_to_warpnode(LEVEL_FETE, 1, 0, 0x0A) end,
    labyrinthe = function() warp_to_warpnode(LEVEL_LABYRINTHE, 1, 0, 0x0A) end,
}
local TABLEAUX_MAIRIE = {}
for _, c in ipairs(DV.cadres_mairie) do
    if c.tableau ~= "" then
        table.insert(TABLEAUX_MAIRIE, { axe = "x", plan = c.mur, sens = c.cote == "O" and 1 or -1, u0 = c.centre - 350,
                                        u1 = c.centre + 350, v0 = c.bas, v1 = c.haut, mode = "mur", nom = c.tableau })
    end
end
local function tableaux_mairie(m)
    for _, t in ipairs(TABLEAUX_MAIRIE) do
        if touche_tableau(m, t) then
            plonger(m, VERS_MAIRIE[t.nom])
            return
        end
    end
end

-- Le tableau du village, au fond du Salon des Voyageurs (SALON dans outils/generer_salle.py) :
-- il ramène dans la mairie, devant le tableau du château.
local TABLEAU_SALON = { axe = "z", plan = -2000, sens = 1, u0 = -280, u1 = 280, v0 = 250, v1 = 930, mode = "mur" }
local function tableau_salon(m)
    if touche_tableau(m, TABLEAU_SALON) then
        plonger(m, function() warp_to_warpnode(LEVEL_VILLAGE, 3, 0, 0x0B) end)
    end
end

-- Les tableaux de la Galerie sans fin (et la toile du Vestibule, une fois peinte)
local TOILE = DL.toile
local TOILE_PEINTE = { zone = 1, axe = "x", plan = TOILE.x + 30, sens = -1, u0 = TOILE.z - TOILE.largeur / 2,
                       u1 = TOILE.z + TOILE.largeur / 2, v0 = TOILE.y, v1 = TOILE.y + TOILE.hauteur, mode = "mur", dest = 7 }
local function aller_zone(dest)
    if dest == 0 then
        return function() warp_to_warpnode(LEVEL_VILLAGE, 3, 0, 0x0D) end
    end
    return function() warp_to_warpnode(LEVEL_LABYRINTHE, dest, 0, 0x0A) end
end
-- (pour ne pas se cogner contre les tableaux : main.lua)
table.insert(TABLEAUX_DEVANT, function(m)
    local niv, zone = niveau_zone()
    if niv == LEVEL_VILLAGE and zone == 3 then
        for _, t in ipairs(TABLEAUX_MAIRIE) do
            if touche_tableau(m, t) then return true end
        end
    elseif niv == LEVEL_ANNEXES and zone == 2 then
        return touche_tableau(m, TABLEAU_SALON)
    elseif niv == LEVEL_LABYRINTHE then
        for _, t in ipairs(DL.tableaux) do
            if t.zone == zone and touche_tableau(m, t) then return true end
        end
        return zone == 1 and pinceaux_nombre() >= 5 and touche_tableau(m, TOILE_PEINTE)
    end
    return false
end)

local function tableaux_labyrinthe(m, zone)
    for _, t in ipairs(DL.tableaux) do
        if t.zone == zone and touche_tableau(m, t) then
            plonger(m, aller_zone(t.dest))
            return
        end
    end
    if zone == 1 and pinceaux_nombre() >= 5 and touche_tableau(m, TOILE_PEINTE) then
        plonger(m, aller_zone(7))
    end
end

---------------------------------------------------------------------------
-- Les objets mobiles (grande roue, nacelles, manège, chevaux, wagon, palet, taupes, îlots, cadres)
---------------------------------------------------------------------------
local E_MODEL_GRANDE_ROUE = smlua_model_util_get_id("grande_roue_geo")
local E_MODEL_NACELLE = smlua_model_util_get_id("nacelle_geo")
local COL_NACELLE = smlua_collision_util_get("nacelle_collision")
local E_MODEL_MANEGE = smlua_model_util_get_id("manege_geo")
local COL_MANEGE = smlua_collision_util_get("manege_collision")
local E_MODEL_CHEVAL = smlua_model_util_get_id("cheval_bois_geo")
local COL_CHEVAL = smlua_collision_util_get("cheval_bois_collision")
local E_MODEL_PALET = smlua_model_util_get_id("palet_geo")
local E_MODEL_TAUPE = smlua_model_util_get_id("taupe_geo")
local E_MODEL_WAGON = smlua_model_util_get_id("wagon_geo")
local COL_WAGON = smlua_collision_util_get("wagon_collision")
local E_MODEL_PINCEAU = smlua_model_util_get_id("pinceau_geo")
local E_MODEL_TOILE_PEINTE = smlua_model_util_get_id("toile_peinte_geo")
local MODELES_MOBILES = {
    ilot_nuit = { smlua_model_util_get_id("ilot_nuit_geo"), smlua_collision_util_get("ilot_nuit_collision") },
    cadre_dore = { smlua_model_util_get_id("cadre_dore_geo"), smlua_collision_util_get("cadre_dore_collision") },
}

local function vers_s16(a)
    return math.floor(a * 32768 / math.pi) & 0xFFFF
end
local function deplacer(o, x, y, z)
    o.oVelX, o.oVelY, o.oVelZ = x - o.oPosX, y - o.oPosY, z - o.oPosZ
    o.oPosX, o.oPosY, o.oPosZ = x, y, z
end
local function init_decor(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 30000
end
local function init_plateforme(col, distance)
    return function(o)
        init_decor(o)
        o.collisionData = col
        o.oCollisionDistance = distance
    end
end

-- La grande roue : elle tourne (tangage) ; les nacelles restent à plat sous leur axe
local ROUE = DF.roue
local NACELLE = 400
local function angle_roue(t)
    return 2 * math.pi * (t % ROUE.periode) / ROUE.periode
end
function position_nacelle(k, t)
    local a = 2 * math.pi * k / ROUE.n - angle_roue(t)
    return ROUE.moyeu[1], ROUE.moyeu[2] + ROUE.rayon * math.sin(a) - NACELLE, ROUE.moyeu[3] + ROUE.rayon * math.cos(a)
end
local id_bhvGrandeRoue = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, function(o)
    o.oFaceAnglePitch = vers_s16(angle_roue(get_global_timer()))
end, "bhvFeteGrandeRoue")
local id_bhvNacelle = hook_behavior(nil, OBJ_LIST_SURFACE, true, init_plateforme(COL_NACELLE, 700), function(o)
    deplacer(o, position_nacelle(o.oBehParams2ndByte, get_global_timer()))
    load_object_collision_model()
end, "bhvFeteNacelle")

-- Le manège : le plateau (et son toit) tourne, les chevaux tournent avec et montent/descendent
local MANEGE = DF.manege
local VITESSE_MANEGE = math.floor(65536 / MANEGE.periode)
local function yaw_manege(t)
    return (t * VITESSE_MANEGE) & 0xFFFF
end
function position_cheval(k, t)
    local phi = yaw_manege(t) * math.pi / 32768 + 2 * math.pi * k / MANEGE.n
    local h = MANEGE.bas + (MANEGE.haut - MANEGE.bas) * (0.5 + 0.5 * math.sin(2 * math.pi * t / MANEGE.periode_haut + k * math.pi / 2))
    return MANEGE.centre[1] + MANEGE.r_chevaux * math.sin(phi), h, MANEGE.centre[3] + MANEGE.r_chevaux * math.cos(phi), phi
end
local id_bhvManege = hook_behavior(nil, OBJ_LIST_SURFACE, true, init_plateforme(COL_MANEGE, 2500), function(o)
    o.oAngleVelYaw = VITESSE_MANEGE
    o.oFaceAngleYaw = yaw_manege(get_global_timer())
    o.oMoveAngleYaw = o.oFaceAngleYaw
    load_object_collision_model()
end, "bhvFeteManege")
local id_bhvCheval = hook_behavior(nil, OBJ_LIST_SURFACE, true, init_plateforme(COL_CHEVAL, 600), function(o)
    local x, y, z, phi = position_cheval(o.oBehParams2ndByte, get_global_timer())
    deplacer(o, x, y, z)
    local yaw = vers_s16(phi + math.pi / 2)
    o.oAngleVelYaw = (yaw - o.oFaceAngleYaw + 32768) % 65536 - 32768
    o.oFaceAngleYaw = yaw
    o.oMoveAngleYaw = yaw
    load_object_collision_model()
end, "bhvFeteCheval")

-- Le marteau de force : le palet monte d'autant plus haut qu'on est tombé de haut
local MARTEAU = DF.marteau
local palet = { y = 0, cible = 0, monte = false }
local id_bhvPalet = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, function(o)
    o.oPosY = MARTEAU.coussin[2] + palet.y
end, "bhvFetePalet")

-- Le tape-taupe
local TAUPES = DF.taupes
local jeuTaupes = nil      -- { fin, touchees, hautes = { [k] = frame de descente } }
local id_bhvTaupe = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, function(o)
    local k = o.oBehParams2ndByte
    local haute = jeuTaupes ~= nil and jeuTaupes.hautes[k] ~= nil
    local cible = TAUPES.y + (haute and 170 or -60)
    o.oPosY = o.oPosY + math.max(-40, math.min(40, cible - o.oPosY))
    o.oFaceAngleYaw = (o.oFaceAngleYaw + 0x200) & 0xFFFF
end, "bhvFeteTaupe")

-- Les montagnes russes : le wagon attend à la gare qu'on monte dedans
local RUSSES = DF.russes
local CHEMIN = RUSSES.chemin
local LONGUEURS, TOTAL, Y_MAX = { 0 }, 0, -1e9
for i = 1, #CHEMIN do
    local a, b = CHEMIN[i], CHEMIN[i % #CHEMIN + 1]
    TOTAL = TOTAL + math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2 + (b[3] - a[3]) ^ 2)
    LONGUEURS[i + 1] = TOTAL
    Y_MAX = math.max(Y_MAX, a[2])
end
function point_russes(s)
    s = s % TOTAL
    local i = 1
    while LONGUEURS[i + 1] < s do i = i + 1 end
    local a, b = CHEMIN[i], CHEMIN[i % #CHEMIN + 1]
    local l = LONGUEURS[i + 1] - LONGUEURS[i]
    local f = l > 0 and (s - LONGUEURS[i]) / l or 0
    return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f, b[1] - a[1], b[3] - a[3]
end
local wagon = { s = 0, attente = 0, roule = false }
local id_bhvWagon = hook_behavior(nil, OBJ_LIST_SURFACE, true, init_plateforme(COL_WAGON, 800), function(o)
    local m = gMarioStates[0]
    if not wagon.roule then
        if m.marioObj.platform == o then
            wagon.attente = wagon.attente + 1
            if wagon.attente > 45 then wagon.roule = true end
        else
            wagon.attente = 0
        end
    else
        local _, y = point_russes(wagon.s)
        local v = math.max(14, math.min(46, 14 + (Y_MAX - y) / 45))
        wagon.s = wagon.s + v
        if wagon.s >= TOTAL then
            wagon.s, wagon.roule, wagon.attente = 0, false, 0
        end
    end
    local x, y, z, dx, dz = point_russes(wagon.s)
    deplacer(o, x, y, z)
    local yaw = atan2s(dz, dx) & 0xFFFF
    o.oAngleVelYaw = (yaw - o.oFaceAngleYaw + 32768) % 65536 - 32768
    o.oFaceAngleYaw = yaw
    o.oMoveAngleYaw = yaw
    load_object_collision_model()
end, "bhvFeteWagon")

-- Les plateformes qui vont et viennent (îlots de la Nuit étoilée, cadres du Chef-d'œuvre)
function position_mobile(p, t)
    local d = p.amplitude * math.sin(2 * math.pi * (t / p.periode + (p.phase or 0)))
    local c = p.centre
    if p.axe == "x" then return c[1] + d, c[2], c[3] end
    if p.axe == "y" then return c[1], c[2] + d, c[3] end
    return c[1], c[2], c[3] + d
end
local id_bhvMobile = hook_behavior(nil, OBJ_LIST_SURFACE, true, function(o)
    init_decor(o)
    o.oCollisionDistance = 900
end, function(o)
    local p = DL.mobiles[o.oBehParams2ndByte]
    if p == nil then return end
    if o.collisionData == nil then o.collisionData = MODELES_MOBILES[p.acteur][2] end
    deplacer(o, position_mobile(p, get_global_timer()))
    load_object_collision_model()
end, "bhvGalerieMobile")

-- Les pinceaux de la Galerie
local id_bhvPinceau = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, function(o)
    o.oFaceAngleYaw = (o.oFaceAngleYaw + 0x300) & 0xFFFF
    o.oFaceAngleRoll = 0x1800
    o.oPosY = o.oHomeY + 25 * math.sin(get_global_timer() / 12)
    local m = gMarioStates[0]
    local k = o.oBehParams2ndByte
    if (m.pos.x - o.oPosX) ^ 2 + (m.pos.z - o.oPosZ) ^ 2 < 140 * 140 and math.abs(m.pos.y + 80 - o.oPosY) < 200 then
        cocher("pinceaux", k)
        son(m, SOUND_GENERAL_COLLECT_1UP)
        local n = pinceaux_nombre()
        if n >= 5 then
            djui_popup_create("Pinceau trouvé ! (5 / 5)\nRetourne au Vestibule : la grande toile\nattend d'être peinte.", 4)
        else
            djui_popup_create(string.format("Pinceau trouvé ! (%d / 5)", n), 3)
        end
        obj_mark_for_deletion(o)
    end
end, "bhvGaleriePinceau")
local id_bhvToilePeinte = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, function(o) end, "bhvGalerieToilePeinte")

---------------------------------------------------------------------------
-- La Fête Foraine : les attractions
---------------------------------------------------------------------------
local jeu = {}             -- l'état des jeux pendant la visite

local function rebonds(m, precedente)
    if m.floor == nil or m.floor.type ~= SURFACE_NOISE_DEFAULT then return end
    if m.pos.y > m.floorHeight + 4 then return end
    local groupe = m.action & ACT_GROUP_MASK
    if groupe ~= ACT_GROUP_MOVING and groupe ~= ACT_GROUP_STATIONARY then return end
    if (m.action & ACT_FLAG_INTANGIBLE) ~= 0 then return end
    local fort = precedente == ACT_GROUND_POUND or m.action == ACT_GROUND_POUND_LAND
    set_mario_action(m, ACT_TRIPLE_JUMP, 0)
    m.vel.y = fort and 135 or 108
    son(m, SOUND_GENERAL_BOING1)
end

-- Le marteau : on note le point le plus haut de chaque saut
local pic = 0
local function marteau_update(m)
    if (m.action & ACT_FLAG_AIR) ~= 0 then
        pic = math.max(pic, m.pos.y)
    elseif m.action ~= ACT_GROUND_POUND_LAND then
        pic = m.pos.y
    end
    local c = MARTEAU.coussin
    if m.action == ACT_GROUND_POUND_LAND and not palet.monte and dist2(m, c[1], c[3]) < (c[4] + 40) ^ 2
        and math.abs(m.pos.y - c[2]) < 40 then
        local chute = pic - c[2]
        local H = MARTEAU.haut
        palet.cible = math.min(H - c[2], (H - c[2]) * chute / 2400)
        palet.monte = true
        palet.t = 0
        pic = m.pos.y
        son(m, SOUND_GENERAL_BIG_CLOCK)
    end
    if palet.monte then
        palet.t = palet.t + 1
        if palet.t <= 40 then
            palet.y = palet.cible * math.sin(palet.t / 40 * math.pi / 2)
        elseif palet.t == 41 then
            local H = MARTEAU.haut
            if palet.cible >= H - c[2] - 1 then
                son(m, SOUND_GENERAL_COLLECT_1UP)
                local col = MARTEAU.colonne
                donner_etoile(2, { col[1], H + 200, col[2] }, DF.etoiles[2])
                djui_popup_create("DING ! Le marteau de force a sonné la cloche !", 3)
            else
                djui_popup_create(string.format("Le palet monte à %d %%... Tombe de plus haut !",
                                                math.floor(100 * palet.cible / (H - c[2]))), 3)
            end
        elseif palet.t > 60 then
            palet.y = math.max(0, palet.y - 60)
            if palet.y == 0 then palet.monte = false end
        end
    end
end

-- Le tape-taupe : une attaque au sol sur le bouton, puis 15 taupes en 45 secondes
local DUREE_TAUPES, BUT_TAUPES = 45 * 30, 15
local function taupes_update(m)
    local b = TAUPES.bouton
    if jeuTaupes == nil then
        if m.action == ACT_GROUND_POUND_LAND and dist2(m, b[1], b[3]) < (b[4] + 40) ^ 2 and math.abs(m.pos.y - b[2]) < 40
            and recompenses[3] == nil then
            jeuTaupes = { fin = get_global_timer() + DUREE_TAUPES, touchees = 0, hautes = {}, prochaine = 0 }
            son(m, SOUND_GENERAL_RACE_GUN_SHOT)
            djui_popup_create("Tape-taupe ! Écrase 15 taupes\nen 45 secondes !", 3)
        end
        return
    end
    local t = get_global_timer()
    if t > jeuTaupes.fin then
        djui_popup_create(string.format("Temps écoulé ! %d / %d taupes.\nRefais une attaque au sol sur le bouton.",
                                        jeuTaupes.touchees, BUT_TAUPES), 3)
        jeuTaupes = nil
        return
    end
    -- une taupe sort de temps en temps (de plus en plus vite)
    if t >= jeuTaupes.prochaine then
        local libres = {}
        for k = 1, #TAUPES.trous do
            if jeuTaupes.hautes[k] == nil then table.insert(libres, k) end
        end
        if #libres > 0 then
            local k = libres[math.random(#libres)]
            local duree = math.max(45, 90 - jeuTaupes.touchees * 3)
            jeuTaupes.hautes[k] = t + duree
        end
        jeuTaupes.prochaine = t + math.max(20, 45 - jeuTaupes.touchees * 2)
    end
    local frappe = m.action == ACT_GROUND_POUND_LAND or (m.flags & (MARIO_PUNCHING | MARIO_KICKING | MARIO_TRIPPING)) ~= 0
        or (m.vel.y < 0 and m.pos.y > TAUPES.y + 20)
    for k, fin in pairs(jeuTaupes.hautes) do
        local h = TAUPES.trous[k]
        if t > fin then
            jeuTaupes.hautes[k] = nil
        elseif frappe and dist2(m, h[1], h[2]) < 160 * 160 and m.pos.y < TAUPES.y + 300 then
            jeuTaupes.hautes[k] = nil
            jeuTaupes.touchees = jeuTaupes.touchees + 1
            son(m, SOUND_OBJ_STOMPED)
            if jeuTaupes.touchees >= BUT_TAUPES then
                jeuTaupes = nil
                djui_popup_create("Bravo ! 15 taupes !", 3)
                local c = TAUPES.centre
                donner_etoile(3, { c[1], TAUPES.y + 100, c[2] }, DF.etoiles[3])
                return
            end
        end
    end
end

local function cent_pieces(m, idx)
    if not jeu.cent and m.numCoins >= 100 then
        jeu.cent = true
        donner_etoile(idx, { m.pos.x, m.pos.y, m.pos.z }, { m.pos.x, m.pos.y + 300, m.pos.z })
    end
end

-- (La Fête n'a pas de sortie par l'arche : on en sort par une étoile ou par « Quitter le niveau »,
-- qui ramènent devant le tableau de la mairie, voir main.lua.)

---------------------------------------------------------------------------
-- La Galerie sans fin
---------------------------------------------------------------------------
local function phare_update(m)
    local b = DL.phare.bouton
    if jeu.phare or m.action ~= ACT_GROUND_POUND_LAND then return end
    if dist2(m, b[1], b[3]) < 160 * 160 and math.abs(m.pos.y - b[2]) < 60 then
        jeu.phare = true
        son(m, SOUND_GENERAL_BIG_CLOCK)
        djui_popup_create("Le phare s'allume !\nSon faisceau montre un îlot, au large...", 4)
        donner_etoile(3, { b[1], b[2] + 300, b[3] }, DL.phare.ilot)
    end
end

local function toile_update(m)
    if pinceaux_nombre() < 5 then return end
    if obj_get_first_with_behavior_id(id_bhvToilePeinte) == nil then
        spawn_non_sync_object(id_bhvToilePeinte, E_MODEL_TOILE_PEINTE, TOILE.x - 4, TOILE.y, TOILE.z, nil)
        if not jeu.toile_vue then
            jeu.toile_vue = true
            djui_popup_create("Les 5 pinceaux ont peint la grande toile !\nC'est un chef-d'œuvre...", 4)
        end
    end
    donner_etoile(1, { TOILE.x - 100, TOILE.y + 600, TOILE.z }, DL.etoiles[1])
end

-- Perdu dans le vide : retour au Vestibule
local function chute_update(m)
    if m.pos.y < -1500 and not plongeon_en_cours() then
        djui_popup_create("Perdu entre les tableaux...\nRetour au Vestibule.", 2)
        plonger(m, aller_zone(1))
    end
end

---------------------------------------------------------------------------
-- Poser les objets en arrivant dans une zone
---------------------------------------------------------------------------
local function poser_fete()
    if obj_get_first_with_behavior_id(id_bhvGrandeRoue) ~= nil then return end
    local mo = ROUE.moyeu
    spawn_non_sync_object(id_bhvGrandeRoue, E_MODEL_GRANDE_ROUE, mo[1], mo[2], mo[3], nil)
    for k = 0, ROUE.n - 1 do
        local x, y, z = position_nacelle(k, get_global_timer())
        spawn_non_sync_object(id_bhvNacelle, E_MODEL_NACELLE, x, y, z, function(o) o.oBehParams2ndByte = k end)
    end
    local c = MANEGE.centre
    spawn_non_sync_object(id_bhvManege, E_MODEL_MANEGE, c[1], c[2] - 30, c[3], nil)
    for k = 0, MANEGE.n - 1 do
        local x, y, z = position_cheval(k, get_global_timer())
        spawn_non_sync_object(id_bhvCheval, E_MODEL_CHEVAL, x, y, z, function(o) o.oBehParams2ndByte = k end)
    end
    local col = MARTEAU.colonne
    spawn_non_sync_object(id_bhvPalet, E_MODEL_PALET, col[1], MARTEAU.coussin[2], col[2] + 110, nil)
    for k, h in ipairs(TAUPES.trous) do
        spawn_non_sync_object(id_bhvTaupe, E_MODEL_TAUPE, h[1], TAUPES.y - 60, h[2], function(o) o.oBehParams2ndByte = k end)
    end
    local x, y, z = point_russes(wagon.s)
    spawn_non_sync_object(id_bhvWagon, E_MODEL_WAGON, x, y, z, nil)
end

local function poser_labyrinthe(zone)
    if jeu.poses == zone then return end
    jeu.poses = zone
    for i, p in ipairs(DL.mobiles) do
        if p.zone == zone then
            local x, y, z = position_mobile(p, get_global_timer())
            spawn_non_sync_object(id_bhvMobile, MODELES_MOBILES[p.acteur][1], x, y, z, function(o) o.oBehParams2ndByte = i end)
        end
    end
    for k, p in ipairs(DL.pinceaux) do
        if p[1] == zone and not pinceau_trouve(k - 1) then
            spawn_non_sync_object(id_bhvPinceau, E_MODEL_PINCEAU, p[2], p[3], p[4], function(o)
                o.oBehParams2ndByte = k - 1
                o.oHomeY = p[3]
            end)
        end
    end
end

---------------------------------------------------------------------------
-- Les dialogues (remplacés le temps de la visite ; voir la liste des bulles interdites dans village.lua)
---------------------------------------------------------------------------
local DIALOGUES_FETE = {
    { DIALOG_158, "Bienvenue a la Fete\nForaine ! Chaque\nattraction cache une\netoile, qui te ramene\na la mairie. Et si tu\nramasses 100 pieces...\nPour rentrer sans\netoile : Start, puis\nQuitter le niveau." },
    { DIALOG_159, "Le marteau de force !\nUne attaque au sol sur\nle coussin : plus tu\ntombes de haut, plus le\npalet monte. Ma tour, la,\nest bien haute..." },
    { DIALOG_160, "Le tape-taupe ! Une\nattaque au sol sur le\nbouton rouge, et ecrase\n15 taupes en 45 secondes\n(coup de poing, saut ou\nattaque au sol)." },
    { DIALOG_161, "Les montagnes russes !\nMonte dans le wagon a la\ngare. Tout en haut, il y\na une plateforme... Il\nfaudra sauter au bon\nmoment !" },
    { DIALOG_165, "Le palais des glaces !\nAu centre, une etoile.\nMais attention : certains\nmiroirs ne sont que des\nreflets... On passe a\ntravers !" },
    { DIALOG_166, "La grande roue ! Saute\ndans une nacelle quand\nelle passe en bas. Tout\nen haut, l'etoile est\njuste au-dessus de ta\ntete..." },
    { DIALOG_169, "Le manege tourne, les\nchevaux montent et\ndescendent. Du haut d'un\ncheval, on atteint le\ntoit... et sa pointe !" },
}
local DIALOGUES_LABYRINTHE = {
    { DIALOG_100, "Bienvenue dans la Galerie\nsans fin ! Chaque tableau\nmene a un autre... On s'y\nperd ! Certains ne se\nfranchissent pas en\nsautant : au sol, au\nplafond, sous l'eau, ou\nen rampant..." },
    { DIALOG_101, "Le phare est eteint...\nUne attaque au sol sur\nle bouton, tout en haut,\net il s'allumera. Et ce\nmur englouti, la-bas,\nqu'y a-t-il dessus ?" },
    { DIALOG_102, "La pyramide cache une\nchambre, au sud. Et le\ncercle de pierres, au\nnord... On dit qu'un\ntableau dort sous le\nsable. Tape fort !" },
    { DIALOG_103, "La grotte de glace, a\nl'ouest : regarde bien\nle plafond ! Et au\nsommet de la montagne,\nun tableau tout chaud..." },
    { DIALOG_104, "Ici, tu es tout petit !\n8 pieces rouges sur les\nmeubles. Et la-bas, au\nras du plancher, un\ntableau minuscule : il\nfaut ramper pour y\nentrer." },
    { DIALOG_105, "La crypte des Dunes...\nLe tresor est sur le\nsarcophage, au bout.\nAttention a la lave !" },
}
local dialoguesActifs = nil
local BULLE_ETOILE = gBehaviorValues.ShowStarDialog
local BULLE_PALIERS = gBehaviorValues.ShowStarMilestones
local function dialogues(liste)
    if dialoguesActifs == liste then return end
    if dialoguesActifs ~= nil then
        for _, d in ipairs(dialoguesActifs) do smlua_text_utils_dialog_restore(d[1]) end
        gBehaviorValues.ShowStarDialog = BULLE_ETOILE
        gBehaviorValues.ShowStarMilestones = BULLE_PALIERS
    end
    dialoguesActifs = liste
    if liste ~= nil then
        gBehaviorValues.ShowStarDialog = 0
        gBehaviorValues.ShowStarMilestones = 0
        for _, d in ipairs(liste) do smlua_text_utils_dialog_replace(d[1], 1, 6, 95, 200, d[2]) end
    end
end

---------------------------------------------------------------------------
-- HUD (le tape-taupe)
---------------------------------------------------------------------------
hook_event(HOOK_ON_HUD_RENDER, function()
    if jeuTaupes == nil or niveau_zone() ~= LEVEL_FETE then return end
    local reste = math.max(0, jeuTaupes.fin - get_global_timer())
    djui_hud_set_resolution(RESOLUTION_N64)
    djui_hud_set_font(FONT_HUD)
    djui_hud_set_color(255, 255, 255, 255)
    local w = djui_hud_get_screen_width()
    local texte = string.format("%d'%02d", math.floor(reste / 1800), math.floor(reste / 30) % 60)
    djui_hud_print_text(texte, w / 2 - djui_hud_measure_text(texte) / 2, 210, 1)
    local t = string.format("%d/%d", jeuTaupes.touchees, BUT_TAUPES)
    djui_hud_print_text(t, w / 2 - djui_hud_measure_text(t) / 2, 190, 1)
end)

---------------------------------------------------------------------------
-- Boucle
---------------------------------------------------------------------------
local NOMS_ZONES = { "Le Vestibule", "La Marine", "Les Dunes", "Les Cimes", "La Nuit étoilée", "L'Atelier",
                     "Le Chef-d'œuvre", "La Crypte" }
local lieu = { 0, 0 }
local actionPrecedente = 0

-- après chaque passage (même vers la zone où l'on est déjà) : on repose les objets de la zone
hook_event(HOOK_ON_WARP, function()
    jeu.poses = nil
    local m = gMarioStates[0]
    local niv = niveau_zone()
    if (niv == LEVEL_FETE or niv == LEVEL_LABYRINTHE) and m.health < 0x100 then m.health = 0x880 end
end)

hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    local niv, zone = niveau_zone()
    local fete, laby = niv == LEVEL_FETE, niv == LEVEL_LABYRINTHE
    if niv ~= lieu[1] or zone ~= lieu[2] then
        if niv ~= lieu[1] then
            jeu, recompenses, jeuTaupes = {}, {}, nil
            sortieEtoileFete = false
            palet = { y = 0, cible = 0, monte = false }
            wagon = { s = 0, attente = 0, roule = false }
        end
        jeu.poses = nil
        lieu = { niv, zone }
        if fete then
            djui_popup_create(string.format("La Fête Foraine\n%d / %d étoiles", etoiles_trouvees(niv), NB_FETE), 3)
        elseif laby then
            local texte = NOMS_ZONES[zone] or "La Galerie sans fin"
            if zone == 1 then
                texte = string.format("La Galerie sans fin\n%d / %d étoiles, %d / 5 pinceaux", etoiles_trouvees(niv),
                                      NB_LABYRINTHE, pinceaux_nombre())
            end
            djui_popup_create(texte, 2)
        end
        if (fete or laby) and m.health < 0x100 then m.health = 0x880 end
    end
    oublier_si_fichier_vide()
    compteur_etoiles(m)
    dialogues(fete and DIALOGUES_FETE or (laby and DIALOGUES_LABYRINTHE or nil))
    if plongeon_en_cours() then return end
    if niv == LEVEL_VILLAGE and zone == 3 then
        tableaux_mairie(m)
    elseif niv == LEVEL_ANNEXES and zone == 2 then
        tableau_salon(m)
    elseif fete then
        poser_fete()
        regler_etoiles_carnet(ETOILES_FETE, true)
        rebonds(m, actionPrecedente)
        marteau_update(m)
        taupes_update(m)
        cent_pieces(m, 7)
    elseif laby then
        poser_labyrinthe(zone)
        regler_etoiles_carnet(ETOILES_LABYRINTHE)
        tableaux_labyrinthe(m, zone)
        chute_update(m)
        if zone == 1 then toile_update(m) end
        if zone == 2 then phare_update(m) end
    end
    actionPrecedente = m.action
end)
