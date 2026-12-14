-- Les tableaux de la mairie de Bourg-Champignon (voir docs/aventure_conception.md) :
--   - « Le Château de Peach » : ramène au hall du château ;
--   - « La Fête Foraine » (niveau 60, outils/aventure_fete.py) ;
--   - « La Galerie sans fin » (niveau 61, outils/aventure_labyrinthe.py) : un labyrinthe de tableaux ;
--   - le tableau secret, « Les Trois Époques » (niveau 64, voyage_epoques.lua).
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
function carnet_effacer(nom, bit)
    local cle = nom .. "_" .. get_current_save_file_num()
    local v = lire(nom) & ~(1 << bit)
    cacheCarnet[cle] = v
    mod_storage_save(cle, tostring(v))
end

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
CLES_CARNET = { "carnet", "pinceaux", "ciel", "objets" }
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
-- (Avant, VCUTM 4 et 5 étaient les étoiles du sommet de la grande roue et du toit du manège, WMOTR 5
-- celle du grand huit : on y montait simplement. Elles ont disparu ; les deux places du chapiteau
-- reprennent VCUTM 4 et 5, et une sauvegarde ancienne est remise à zéro sur ces trois places,
-- une fois : voir migrer_fete.)
ETOILES_FETE = {
    [0] = { COURSE_VCUTM, 4, "Le grand numéro de trapèze" },
    [1] = { COURSE_VCUTM, 5, "Le secret du manège" },     -- (avant : l'homme-canon, qui fait maintenant balancer les trapèzes)
    [2] = { COURSE_VCUTM, 6, "Le marteau de force" },
    [3] = { COURSE_WMOTR, 4, "Le roi du tape-taupe" },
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
    [5] = { nil, 14, "Le sommet du rocher givré" },        -- (bits 6 à 12 : d'anciennes étoiles, à éviter)
    [6] = { nil, 15, "100 pièces dans la galerie" },
}
local NB_FETE, NB_LABYRINTHE = 7, 7

-- Une fois par fichier : les anciennes étoiles « où il suffisait de monter » (roue, manège, grand
-- huit) sont effacées de la sauvegarde, pour que leurs places servent aux deux étoiles du chapiteau.
local migres = {}
-- Chaque migration n'est faite qu'une fois par fichier : { clé, { [cours] = étoiles à effacer } }
-- v2 : roue, manège et grand huit (où il suffisait de monter) -> places du chapiteau
-- v3 : l'homme-canon ne donne plus d'étoile (il fait balancer les trapèzes) -> secret du manège
local MIGRATIONS_FETE = {
    { "fete_v2_", { [COURSE_VCUTM] = (1 << 4) | (1 << 5), [COURSE_WMOTR] = 1 << 5 } },
    { "fete_v3_", { [COURSE_VCUTM] = 1 << 5 } },
    -- ciel v2 : les Îles et le Glacier passent à 2 étoiles (le sommet des îles et l'aiguille de glace sont retirées)
    { "galerie_v2_", { [COURSE_VCUTM] = 1 << 1, [COURSE_COTMC] = 1 << 1 } },
}
local function migrer_fete(m)
    local num = get_current_save_file_num()
    if migres[num] then return end
    migres[num] = true
    for _, mg in ipairs(MIGRATIONS_FETE) do
        local cle = mg[1] .. num
        if mod_storage_load(cle) ~= "1" then
            mod_storage_save(cle, "1")
            if not fichier_vide() then
                local f = fichier()
                local avant = save_file_get_total_star_count(f, COURSE_MIN - 1, COURSE_MAX - 1)
                for cours, bits in pairs(mg[2]) do save_file_remove_star_flags(f, cours - 1, bits) end
                local apres = save_file_get_total_star_count(f, COURSE_MIN - 1, COURSE_MAX - 1)
                if apres ~= avant then
                    save_file_do_save(f, true)
                    if m.numStars >= avant then m.numStars = m.numStars - (avant - apres) end
                end
            end
        end
    end
end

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

-- le numéro de l'étoile des 100 pièces de chaque vrai niveau de la mairie
ETOILE_CENT = { [LEVEL_FETE] = 7, [LEVEL_LABYRINTHE] = 6 }
local COMPORTEMENTS_ETOILE = { id_bhvStar, id_bhvStarSpawnCoordinates, id_bhvSpawnedStarNoLevelExit }
-- sortie : les étoiles font sortir du niveau (la Fête) ; sinon on reste dans le niveau.
-- L'étoile des 100 pièces (n° cent) ne fait jamais sortir : on continue à explorer le niveau.
function regler_etoiles_carnet(t, sortie, cent)
    for _, bhv in ipairs(COMPORTEMENTS_ETOILE) do
        local o = obj_get_first_with_behavior_id(bhv)
        while o ~= nil do
            if sortie and (cent == nil or (o.oBehParams >> 24) & 0xFF ~= cent) then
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
    local idx = avantEtoile.idx
    local e = t and t[idx]
    avantEtoile = nil
    if e == nil then return end
    -- à la Fête, l'étoile ramène à la mairie (main.lua, before_warp), sauf celle des 100 pièces
    if niv == LEVEL_FETE and idx ~= ETOILE_CENT[LEVEL_FETE] then sortieEtoileFete = true end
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
        if regle_niveau(niveau_zone(), 1, "etoile_sort") and idx ~= ETOILE_CENT[niveau_zone()] then
            spawn_default_star(o.oHomeX, o.oHomeY, o.oHomeZ)
        else
            spawn_no_exit_star(o.oHomeX, o.oHomeY, o.oHomeZ)
        end
        obj_mark_for_deletion(o)
    end
end
local id_bhvDonneur = hook_behavior(nil, OBJ_LIST_DEFAULT, true, donneur_init, donneur_boucle, "bhvTableauxDonneur")

local donnees = {}   -- [idx] = { zone, vers } : les étoiles données (à reposer si on change de zone)
local function donner_etoile(idx, depuis, vers)
    if recompenses[idx] ~= nil then return end
    recompenses[idx] = true
    local _, zone = niveau_zone()
    donnees[idx] = { zone = zone, vers = vers }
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
    -- le tableau secret (voyage_epoques.lua) : il ne s'ouvre qu'avec toutes les étoiles du mod
    epoques = function() warp_to_warpnode(LEVEL_EPOQUES, 2, 0, 0x0A) end,   -- (on arrive à l'Âge d'or)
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
            if t.nom == "epoques" and not tableau_epoques_ouvert() then
                tableau_epoques_refus(m)
            else
                plonger(m, VERS_MAIRIE[t.nom])
            end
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

-- La toile du théâtre (zone 5 du village) : elle mène aux Coulisses (voyage_studio.lua)
local TT = DV.toile_theatre
local TOILE_THEATRE = { axe = "z", plan = TT.plan, sens = 1, u0 = TT.centre - TT.largeur / 2,
                        u1 = TT.centre + TT.largeur / 2, v0 = TT.bas, v1 = TT.haut, mode = "mur" }
local function toile_theatre(m)
    if touche_tableau(m, TOILE_THEATRE) then
        plonger(m, function() warp_to_warpnode(LEVEL_COULISSES, 1, 0, 0x0A) end)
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
    return function() changer_zone(LEVEL_LABYRINTHE, dest, 0x0A) end
end
-- (pour ne pas se cogner contre les tableaux : main.lua)
table.insert(TABLEAUX_DEVANT, function(m)
    local niv, zone = niveau_zone()
    if niv == LEVEL_VILLAGE and zone == 3 then
        for _, t in ipairs(TABLEAUX_MAIRIE) do
            if touche_tableau(m, t) then return true end
        end
    elseif niv == LEVEL_VILLAGE and zone == 5 then
        return touche_tableau(m, TOILE_THEATRE)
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
local E_MODEL_TRAPEZE = smlua_model_util_get_id("trapeze_geo")
local COL_TRAPEZE = smlua_collision_util_get("trapeze_collision")
local E_MODEL_CORDES = smlua_model_util_get_id("trapeze_cordes_geo")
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

-- Les trapèzes du chapiteau : la barre reste à plat au bout de ses cordes, qui se balancent
local TRAP = DF.trapezes
local ANGLE_TRAP = math.asin(TRAP.ecart / TRAP.longueur)
-- Les trapèzes pendent immobiles tant que l'homme-canon n'a pas réussi son numéro (les 3 cerceaux
-- d'un seul tir) ; ensuite ils se balancent pour de bon (jusqu'à la sortie du niveau), en prenant
-- leur élan peu à peu. trapezesDepuis : l'image du bon tir (nil : pas encore).
trapezesDepuis = nil
local function elan_trapezes(t)
    if trapezesDepuis == nil then return 0 end
    return math.min(1, math.max(0, (t - trapezesDepuis) / 120))
end
function angle_trapeze(k, t)
    return elan_trapezes(t) * ANGLE_TRAP * math.sin(2 * math.pi * (t / TRAP.periode + TRAP.phases[k]))
end
function position_trapeze(k, t)
    local a = angle_trapeze(k, t)
    return TRAP.pivots[k] + TRAP.longueur * math.sin(a), TRAP.y_pivot - TRAP.longueur * math.cos(a), TRAP.z
end
local id_bhvTrapeze = hook_behavior(nil, OBJ_LIST_SURFACE, true, init_plateforme(COL_TRAPEZE, 700), function(o)
    deplacer(o, position_trapeze(o.oBehParams2ndByte, get_global_timer()))
    load_object_collision_model()
end, "bhvFeteTrapeze")
local id_bhvCordes = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, function(o)
    o.oFaceAngleRoll = vers_s16(angle_trapeze(o.oBehParams2ndByte, get_global_timer()))
end, "bhvFeteCordes")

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

local function rebonds(m, precedente, filet)
    if m.floor == nil or m.floor.type ~= SURFACE_NOISE_DEFAULT then return end
    if m.pos.y > m.floorHeight + 4 then return end
    local groupe = m.action & ACT_GROUP_MASK
    if groupe ~= ACT_GROUP_MOVING and groupe ~= ACT_GROUP_STATIONARY then return end
    if (m.action & ACT_FLAG_INTANGIBLE) ~= 0 then return end
    local fort = precedente == ACT_GROUND_POUND or m.action == ACT_GROUND_POUND_LAND
    if filet then
        -- le filet du chapiteau rattrape Mario et le relance un peu (pas jusqu'aux trapèzes !)
        set_mario_action(m, ACT_DOUBLE_JUMP, 0)
        m.vel.y = 62
    else
        set_mario_action(m, ACT_TRIPLE_JUMP, 0)
        m.vel.y = fort and 135 or 108
    end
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
                djui_popup_create("DING ! Le marteau de force a sonné la cloche !\nL'étoile s'envole... tout en haut des\nmontagnes russes !", 4)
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
                djui_popup_create("Bravo ! 15 taupes !\nL'étoile s'envole... au sommet de la\ngrande roue !", 4)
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

-- Passer le rideau du chapiteau (dans un sens ou dans l'autre) : l'écran s'assombrit, puis on change de zone
local function passer_rideau(m, zone, noeud)
    if jeu.rideau ~= nil then return end
    jeu.rideau = { t = 0, zone = zone, noeud = noeud }
    son(m, SOUND_GENERAL_DOOR_TURN_KEY)
    play_transition(WARP_TRANSITION_FADE_INTO_COLOR, 12, 0, 0, 0)
end
local function rideau_update(m)
    local r = jeu.rideau
    if r == nil then return false end
    r.t = r.t + 1
    vec3f_set(m.vel, 0, 0, 0)
    m.forwardVel = 0
    if r.t == 12 then changer_zone(LEVEL_FETE, r.zone, r.noeud) end
    if r.t > 90 then jeu.rideau = nil end
    return true
end
local function entree_chapiteau(m)
    local r = DF.rideau
    if math.abs(m.pos.x - r[1]) < r[3] and m.pos.z < r[2] + 90 and m.pos.z > r[2] - 300 and m.pos.y < 400 then
        passer_rideau(m, 2, 0x0A)
    end
end

-- Dans le chapiteau
local CANON = DF.canon
local LOGE = DF.loge
local FILET = DF.filet
local function sur_le_filet(m)
    return m.pos.x > FILET[1] and m.pos.x < FILET[2] and m.pos.z > FILET[3] and m.pos.z < FILET[4]
end
-- l'homme-canon : on compte les cerceaux traversés pendant un même tir
local function canon_update(m)
    if m.action ~= ACT_SHOT_FROM_CANNON then
        if jeu.tir ~= nil and jeu.tir.n > 0 and jeu.tir.n < 3 then
            djui_popup_create(string.format("%d cerceau%s sur 3... Retourne au canon !", jeu.tir.n,
                                            jeu.tir.n > 1 and "x" or ""), 3)
        end
        jeu.tir = nil
        return
    end
    local px, py, pz = m.pos.x, m.pos.y + 60, m.pos.z
    if jeu.tir == nil then jeu.tir = { n = 0, passes = {}, prec = { px, py, pz } } end
    local t = jeu.tir
    local d = CANON.normale
    for k, c in ipairs(CANON.cerceaux) do
        if not t.passes[k] then
            local s0 = (t.prec[1] - c[1]) * d[1] + (t.prec[3] - c[3]) * d[3]
            local s1 = (px - c[1]) * d[1] + (pz - c[3]) * d[3]
            if s0 < 0 and s1 >= 0 then
                local f = s0 / (s0 - s1)
                local x = t.prec[1] + (px - t.prec[1]) * f
                local y = t.prec[2] + (py - t.prec[2]) * f
                local z = t.prec[3] + (pz - t.prec[3]) * f
                if (x - c[1]) ^ 2 + (y - c[2]) ^ 2 + (z - c[3]) ^ 2 < CANON.rayon ^ 2 then
                    t.passes[k] = true
                    t.n = t.n + 1
                    son(m, SOUND_GENERAL_COIN_SPURT)
                    if t.n == 3 then
                        son(m, SOUND_GENERAL_RACE_GUN_SHOT)
                        if trapezesDepuis == nil then
                            trapezesDepuis = get_global_timer()
                            djui_popup_create("Les 3 cerceaux d'un seul tir !\nBravo l'homme-canon !\nLes trapèzes se mettent à balancer...", 4)
                        end
                    end
                end
            end
        end
    end
    t.prec = { px, py, pz }
    -- pas de raccourci : un tir de canon ne mène ni à la loge ni à l'étoile des trapèzes (on y va
    -- par les trapèzes)
    local et = DF.etoiles[0]
    if (m.pos.x > LOGE[1] - 250 and m.pos.x < LOGE[2] + 250 and m.pos.z > LOGE[3] - 250 and m.pos.z < LOGE[4] + 250
        and m.pos.y > LOGE[5] - 500)
        or ((m.pos.x - et[1]) ^ 2 + (m.pos.z - et[3]) ^ 2 < 900 * 900 and m.pos.y > et[2] - 700) then
        mario_set_forward_vel(m, -24)
        m.vel.y = 0
        set_mario_action(m, ACT_BACKWARD_AIR_KB, 0)
        djui_popup_create("Hé ! Là-haut, c'est par les trapèzes...", 2)
    end
end
-- Le secret du manège : une attaque au sol sur la boule dorée, tout en haut du toit qui tourne,
-- fait tomber une étoile sur le plateau.
local function manege_secret(m)
    if m.action ~= ACT_GROUND_POUND_LAND or recompenses[1] ~= nil then return end
    local c = DF.manege.centre
    if dist2(m, c[1], c[3]) < 160 * 160 and m.pos.y > c[2] + 1700 then
        son(m, SOUND_GENERAL_BIG_CLOCK)
        djui_popup_create("Clac ! La boule dorée s'enfonce...\nQuelque chose tombe sur le manège !", 3)
        donner_etoile(1, { c[1], c[2] + 1950, c[3] }, DF.etoiles[1])
    end
end

local function chapiteau_update(m)
    -- le filet rattrape Mario sans qu'il se fasse mal, même de très haut
    if sur_le_filet(m) and (m.action & ACT_FLAG_AIR) ~= 0 and m.pos.y > FILET[5] then
        m.peakHeight = m.pos.y
    end
    canon_update(m)
    -- la sortie : le rideau du sud
    local s = DF.sortie_chapiteau
    if math.abs(m.pos.x - s[1]) < s[3] and m.pos.z > s[2] - 120 and m.pos.y < 400 then
        passer_rideau(m, 1, 0x0B)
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

-- Tombé dans le vide : c'est un vrai niveau, Mario meurt (une vie en moins) et ressort à plat
-- ventre devant le tableau de la mairie, comme dans le jeu d'origine.
local function chute_update(m)
    if m.pos.y < -1500 and not plongeon_en_cours() and not jeu.chute then
        jeu.chute = true
        play_character_sound(m, CHAR_SOUND_WAAAOOOW)
        level_trigger_warp(m, WARP_OP_DEATH)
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

local function poser_chapiteau()
    -- le fût du canon : le jeu le crée avec un modèle qui n'est pas chargé dans nos niveaux
    if not jeu.fut then
        local f = obj_get_first_with_behavior_id(id_bhvCannonBarrel)
        if f ~= nil then
            obj_set_model_extended(f, E_MODEL_CANNON_BARREL)
            jeu.fut = true
        end
    end
    if obj_get_first_with_behavior_id(id_bhvTrapeze) ~= nil then return end
    for k = 1, #TRAP.pivots do
        local x, y, z = position_trapeze(k, get_global_timer())
        spawn_non_sync_object(id_bhvTrapeze, E_MODEL_TRAPEZE, x, y, z, function(o) o.oBehParams2ndByte = k end)
        spawn_non_sync_object(id_bhvCordes, E_MODEL_CORDES, TRAP.pivots[k], TRAP.y_pivot, TRAP.z,
                              function(o) o.oBehParams2ndByte = k end)
    end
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
    { DIALOG_158, "Bienvenue a la Fete\nForaine ! Ici, les\netoiles se meritent :\ngagne aux jeux, perds-\ntoi chez les glaces, et\nentre sous le grand\nchapiteau, au nord : le\nspectacle va commencer !\nEt si tu ramasses 100\npieces... Pour rentrer :\nStart, Quitter le niveau." },
    { DIALOG_159, "Le marteau de force !\nUne attaque au sol sur\nle coussin : plus tu\ntombes de haut, plus le\npalet monte. Ma tour, la,\nest bien haute... Si la\ncloche sonne, ton prix\ns'envole tout en haut\ndes montagnes russes !" },
    { DIALOG_160, "Le tape-taupe ! Une\nattaque au sol sur le\nbouton rouge, et ecrase\n15 taupes en 45 secondes\n(coup de poing, saut ou\nattaque au sol). Le prix\ndu gagnant s'envole au\nsommet de la grande\nroue !" },
    { DIALOG_161, "Les montagnes russes !\nMonte dans le wagon a la\ngare. Tout en haut, il y\na une plateforme vide...\nLe forain du marteau dit\nque sa cloche y envoie\nparfois un cadeau." },
    { DIALOG_165, "Le palais des glaces !\nAu centre, une etoile.\nMais attention : certains\nmiroirs ne sont que des\nreflets... On passe a\ntravers !" },
    { DIALOG_166, "La grande roue ! Saute\ndans une nacelle quand\nelle passe en bas. De\nla-haut, on voit toute\nla fete... Le roi du\ntape-taupe y trouve\nson prix, tout en haut." },
    { DIALOG_169, "Le manege tourne, les\nchevaux montent et\ndescendent. Du haut d'un\ncheval, on atteint le\ntoit... On dit qu'une\npiece rouge y brille.\nEt la boule doree, tout\nen haut ? Personne n'a\njamais ose y taper..." },
    { DIALOG_167, "Le grand numero de\ntrapeze ! Mais les\ntrapezes ne bougent pas\ntant que l'homme-canon\nn'a pas reussi son\nnumero... Ensuite, grimpe\nau poteau du mat et saute\nde trapeze en trapeze.\nL'etoile est tout en\nhaut : saute quand le\ntrapeze du milieu est au\nplus haut ! Le filet te\nrattrape." },
    { DIALOG_106, "Mesdames et messieurs...\nl'homme-canon ! Saute\ndans le canon de\nl'estrade, vise bien, et\npasse les 3 cerceaux\nenflammes d'un seul tir.\nGare aux flammes du\nbord ! Si tu reussis,\nle numero de trapeze\npourra commencer !" },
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
            jeu, recompenses, jeuTaupes, donnees = {}, {}, nil, {}
            trapezesDepuis = nil
            sortieEtoileFete = false
            palet = { y = 0, cible = 0, monte = false }
            wagon = { s = 0, attente = 0, roule = false }
        end
        jeu.poses = nil
        if (fete or laby) and niv == lieu[1] then
            -- changement de zone dans le même niveau (le chapiteau, les tableaux de la Galerie) : les
            -- objets de l'autre zone ont disparu ; une étoile donnée mais pas prise est reposée
            jeuTaupes, jeu.rideau, jeu.fut, jeu.tir = nil, nil, nil, nil
            for idx, d in pairs(donnees) do
                if d.zone == zone then
                    recompenses[idx] = nil
                    donner_etoile(idx, d.vers, d.vers)
                end
            end
        end
        local memeNiveau = niv == lieu[1]
        lieu = { niv, zone }
        if fete and memeNiveau then
            if zone == 2 then djui_popup_create("Le grand chapiteau", 2) end
        elseif fete then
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
    migrer_fete(m)
    compteur_etoiles(m)
    dialogues(fete and DIALOGUES_FETE or (laby and DIALOGUES_LABYRINTHE or nil))
    if plongeon_en_cours() then return end
    if niv == LEVEL_VILLAGE and zone == 3 then
        tableaux_mairie(m)
    elseif niv == LEVEL_VILLAGE and zone == 5 then
        toile_theatre(m)
    elseif niv == LEVEL_ANNEXES and zone == 2 then
        tableau_salon(m)
    elseif fete then
        if rideau_update(m) then return end
        regler_etoiles_carnet(ETOILES_FETE, true, ETOILE_CENT[LEVEL_FETE])
        rebonds(m, actionPrecedente, zone == 2)
        if zone == 2 then
            poser_chapiteau()
            chapiteau_update(m)
        else
            poser_fete()
            marteau_update(m)
            taupes_update(m)
            manege_secret(m)
            entree_chapiteau(m)
        end
        cent_pieces(m, ETOILE_CENT[LEVEL_FETE])
    elseif laby then
        poser_labyrinthe(zone)
        regler_etoiles_carnet(ETOILES_LABYRINTHE, true, ETOILE_CENT[LEVEL_LABYRINTHE])
        cent_pieces(m, ETOILE_CENT[LEVEL_LABYRINTHE])
        tableaux_labyrinthe(m, zone)
        chute_update(m)
        if zone == 1 then toile_update(m) end
        if zone == 2 then phare_update(m) end
    end
    actionPrecedente = m.action
end)
