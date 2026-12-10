-- Les étoiles du mod : où chacune est rangée dans la sauvegarde, et de quelle couleur elle s'affiche
-- (dorée si elle n'est pas encore trouvée, bleue transparente sinon).
--
-- Le jeu ne vérifie la couleur que des étoiles posées dans le niveau, et seulement d'après le cours
-- du niveau. Les étoiles qui apparaissent (pièces rouges, boss, récompenses, 100 pièces) sont toujours
-- dorées, et les niveaux qui rangent leurs étoiles ailleurs (Grand-Route, village, tableaux de la
-- mairie et du 1er étage) se tromperaient de place. Ici, à chaque image, chaque étoile d'un niveau du
-- mod reçoit la bonne couleur, d'après la même table que le menu Aventure et le compteur.
--
-- Plan de la sauvegarde (un numéro n'appartient qu'à une seule étoile) :
--   château, salle secrète (COURSE_NONE) 5-6 ; nouvelle aile, Arsenal, grotte (SA) 1-6 ;
--   Îles (VCUTM) 2-3 ; Glacier (COTMC) 2-3 (le n°1 de chacun : d'anciennes étoiles, effacées) ; Fontaine (WMOTR) 1-3 ; Collines Sucrées (CAKE_END) 0-6 ;
--   Mine (BITFS) 1-6 et 100 pièces (BITDW 1) ; Grand-Route (TOTWC 1-4 et 6, BITS 2-6, PSS 2) ;
--   village (BITDW 2-6, PSS 3-6, COTMC 4-6) ; Fête (VCUTM 4-6, WMOTR 4-6, TOTWC 5) ;
--   Nuit étoilée (BITS 1). Le reste (100 pièces de la Fête, Galerie sans fin, Mer de nuages) va dans
--   le carnet du mod (village_tableaux.lua).
-- Ce fichier est lu en premier (ordre alphabétique) : il n'utilise les autres qu'en cours de jeu.

local function fichier() return get_current_save_file_num() - 1 end

-- Vrai quand le fichier de sauvegarde en cours n'a jamais été commencé (ou a été effacé dans le menu).
-- (save_file_get_flags rend 0 pendant le générique de fin : on regarde aussi les étoiles.)
function fichier_vide()
    return (save_file_get_flags() & SAVE_FLAG_FILE_EXISTS) == 0
        and save_file_get_total_star_count(fichier(), COURSE_MIN - 2, COURSE_MAX - 1) == 0
end

-- Les niveaux du château dont les étoiles vont dans leur propre cours, au numéro de leur paramètre.
local function cours_direct(niv)
    if niv == LEVEL_SALLE_SECRETE then return COURSE_NONE end
    if niv == LEVEL_GALERIE or niv == LEVEL_ANNEXES then return COURSE_SA end
    if niv == LEVEL_ILES then return COURSE_VCUTM end
    if niv == LEVEL_GLACIER then return COURSE_COTMC end
    if niv == LEVEL_FONTAINE then return COURSE_WMOTR end
    if niv == LEVEL_BONBONS then return COURSE_CAKE_END end
    if niv == LEVEL_MINE then return COURSE_BITFS end
    return nil
end

-- La place d'une étoile du niveau niv : { cours, numéro, nom } (sauvegarde du jeu) ou
-- { nil, bit du carnet, nom } ; nil si ce n'est pas une étoile du mod.
function place_etoile(niv, o)
    local idx = (o.oBehParams >> 24) & 0xFF
    if niv == LEVEL_ROUTE then return ETOILES_ROUTE[idx] end
    if niv == LEVEL_VILLAGE then return ETOILES_VILLAGE[idx] end
    if niv == LEVEL_FETE then return ETOILES_FETE[idx] end
    if niv == LEVEL_LABYRINTHE then return ETOILES_LABYRINTHE[idx] end
    if TABLEAUX_CARNET ~= nil and TABLEAUX_CARNET[niv] ~= nil then return TABLEAUX_CARNET[niv].etoiles[idx] end
    -- l'étoile des 100 pièces de la mine (main.lua) : n°0 du cours de la mine, rangée dans BITDW
    if niv == LEVEL_MINE and idx == 0 and get_id_from_behavior(o.behavior) == id_bhvSpawnedStarNoLevelExit then
        return { COURS_MINE_100, ETOILE_MINE_100 }
    end
    local c = cours_direct(niv)
    if c ~= nil then return { c, idx } end
    return nil
end

-- L'étoile e (même forme que place_etoile) est-elle déjà trouvée dans ce fichier de sauvegarde ?
function etoile_est_trouvee(e)
    if e[1] == nil then return carnet_a ~= nil and carnet_a(e[2]) end
    -- (COURSE_NONE - 1 = -1 : les étoiles secrètes du château)
    return save_file_get_star_flags(fichier(), e[1] - 1) & (1 << e[2]) ~= 0
end

local COMPORTEMENTS_ETOILE = { id_bhvStar, id_bhvStarSpawnCoordinates, id_bhvSpawnedStarNoLevelExit }
local function couleur_des_etoiles(niv)
    for _, bhv in ipairs(COMPORTEMENTS_ETOILE) do
        local o = obj_get_first_with_behavior_id(bhv)
        while o ~= nil do
            local e = place_etoile(niv, o)
            if e ~= nil then
                local voulu = etoile_est_trouvee(e) and E_MODEL_TRANSPARENT_STAR or E_MODEL_STAR
                if obj_has_model_extended(o, voulu) == 0 then obj_set_model_extended(o, voulu) end
            end
            o = obj_get_next_with_same_behavior_id(o)
        end
    end
end

-- Une étoile qui s'envole jusqu'à sa place (spawn_default_star, spawn_no_exit_star) : le jeu la fait
-- avancer en arc, puis redescendre quand elle passe sous sa hauteur, sans la ramener exactement à sa
-- place à l'horizontale (quelques dizaines d'unités d'écart : à côté d'une petite plateforme). Dès
-- qu'elle redescend, on la recale sur sa place.
local function recaler_etoiles_envolees()
    for _, bhv in ipairs({ id_bhvStarSpawnCoordinates, id_bhvSpawnedStarNoLevelExit }) do
        local o = obj_get_first_with_behavior_id(bhv)
        while o ~= nil do
            if o.oAction >= 2 then o.oPosX, o.oPosZ = o.oHomeX, o.oHomeZ end
            o = obj_get_next_with_same_behavior_id(o)
        end
    end
end

hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    couleur_des_etoiles(gNetworkPlayers[0].currLevelNum)
    recaler_etoiles_envolees()
end)
