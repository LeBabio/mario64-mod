-- La Vallée du Miroir (niveau 66, outils/aventure_vallee.py ; plan : docs/vallee_miroir_conception.md)
-- La route qui part de la porte du nord de Bourg-Champignon. Un hub (types_niveaux.lua) : une étoile ne
-- fait pas sortir, une chute ramène au début, pas d'étoile des 100 pièces.
-- Ce qui reste fait pour toujours (carnet « vallee ») : les trois dalles-miroirs réveillées.
--
-- Ce fichier est lu après voyage_studio.lua (ordre alphabétique) : numéro 66.

LEVEL_VALLEE = level_register("level_vallee_entry", COURS_TABLEAUX, "LA VALLEE DU MIROIR", "vallee", 28000,
                              0x28, 0x28, 0x28)
if LEVEL_VALLEE ~= 66 then
    log_to_console(string.format("Chateau Secret : Vallee du Miroir au niveau %d (attendu 66)", LEVEL_VALLEE))
end

local D = VALLEE_DONNEES
local DV = VILLAGE_DONNEES

-- Les étoiles, dans le carnet du mod (bits 30 à 34 : les entiers de Lua ont 64 bits)
TABLEAUX_CARNET[LEVEL_VALLEE] = { nom = "La Vallée du Miroir", nb = 5, etoiles = {
    [0] = { nil, 30, "Le clocher à l'envers" },
    [1] = { nil, 31, "Le clocher à l'endroit" },
    [2] = { nil, 32, "Les 8 pièces rouges de la vallée" },
    [3] = { nil, 33, "Les trois miroirs" },
    [4] = { nil, 34, "Les aiguilles de l'est" },
} }
local ETOILES = TABLEAUX_CARNET[LEVEL_VALLEE].etoiles

table.insert(CLES_CARNET, "vallee")
local function fait(b) return carnet_lire("vallee") & (1 << b) ~= 0 end
local function nombre()
    local n = 0
    for b = 0, #D.miroirs - 1 do if fait(b) then n = n + 1 end end
    return n
end

local function lieu()
    local np = gNetworkPlayers[0]
    return np.currLevelNum, np.currAreaIndex
end
local function son(m, s) play_sound(s, m.marioObj.header.gfx.cameraToObject) end

local jeu = {}

---------------------------------------------------------------------------
-- Les dialogues (remplacés seulement pendant la visite)
---------------------------------------------------------------------------
local function textes()
    return {
        [DIALOG_123] = "Voici la Vallee du\nMiroir. Le lac est si\ncalme qu'il ne reflete\npas le clocher : il en\ncache un vrai, a\nl'envers ! Plonge, et\nentre par une fenetre.\nLa sortie du reflet est\nen bas...",
        [DIALOG_124] = string.format("Mon observatoire ne voit\nplus rien ! Il me faut\ntrois miroirs : dans le\ngrand arbre du bois, au\nbelvedere de l'ouest, et\nsur mon toit. Reveille-\nles d'une attaque au\nsol ! (%d / 3)", nombre()),
    }
end
local actifs, derniers = false, {}
local BULLE_ETOILE, BULLE_PALIERS = nil, nil
local function dialogues(oui)
    if oui then
        if not actifs then
            actifs = true
            BULLE_ETOILE, BULLE_PALIERS = gBehaviorValues.ShowStarDialog, gBehaviorValues.ShowStarMilestones
            gBehaviorValues.ShowStarDialog = 0
            gBehaviorValues.ShowStarMilestones = 0
        end
        for id, txt in pairs(textes()) do
            if derniers[id] ~= txt then
                smlua_text_utils_dialog_replace(id, 1, 6, 95, 200, txt)
                derniers[id] = txt
            end
        end
    elseif actifs then
        actifs = false
        for id in pairs(derniers) do smlua_text_utils_dialog_restore(id) end
        derniers = {}
        gBehaviorValues.ShowStarDialog, gBehaviorValues.ShowStarMilestones = BULLE_ETOILE, BULLE_PALIERS
    end
end

---------------------------------------------------------------------------
-- Les trois miroirs : une attaque au sol réveille un rayon de lumière ; les trois font sortir l'étoile
---------------------------------------------------------------------------
local E_MODEL_RAYON = smlua_model_util_get_id("marque_prise_geo")     -- (le faisceau des Coulisses)
local id_bhvRayon = hook_behavior(nil, OBJ_LIST_DEFAULT, true, function(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 30000
end, function(o)
    local s = 1 + 0.06 * math.sin(get_global_timer() * 0.25)
    obj_scale_xyz(o, s, 1, s)
end)
local function rayon(k)
    local p = D.miroirs[k]
    spawn_non_sync_object(id_bhvRayon, E_MODEL_RAYON, p[1], p[2], p[3], nil)
end

local function poser()
    if jeu.poses then return end
    jeu.poses = true
    for k = 1, #D.miroirs do if fait(k - 1) then rayon(k) end end
    -- (les trois déjà réveillés à une autre visite : l'étoile attend devant l'observatoire)
    if nombre() == #D.miroirs then jeu.donner = true end
end

local id_bhvDonneurVallee = hook_behavior(nil, OBJ_LIST_DEFAULT, true, function(o)
    o.oFlags = OBJ_FLAG_ACTIVE_FROM_AFAR
end, function(o)
    local e = D.etoile_miroirs
    spawn_sync_object(id_bhvStar, E_MODEL_STAR, e[1], e[2], e[3], function(s) s.oBehParams = 3 << 24 end)
    obj_mark_for_deletion(o)
end)

local function miroirs_update(m)
    if jeu.donner and not jeu.donnee then
        jeu.donnee = true
        local e = D.etoile_miroirs
        spawn_non_sync_object(id_bhvDonneurVallee, E_MODEL_NONE, e[1], e[2], e[3], nil)
    end
    if m.action ~= ACT_GROUND_POUND_LAND or jeu.action == ACT_GROUND_POUND_LAND then return end
    for k, p in ipairs(D.miroirs) do
        if math.abs(m.pos.x - p[1]) < 190 and math.abs(m.pos.z - p[3]) < 190 and math.abs(m.pos.y - p[2]) < 80
            and not fait(k - 1) then
            carnet_cocher("vallee", k - 1)
            rayon(k)
            son(m, SOUND_GENERAL2_RIGHT_ANSWER)
            local n = nombre()
            if n == #D.miroirs then
                jeu.donner = true
                djui_popup_create("Les trois miroirs brillent !\nUne étoile apparaît devant l'observatoire.", 3)
            else
                djui_popup_create(string.format("Le miroir s'éveille !\n(%d / 3)", n), 2)
            end
        end
    end
end

---------------------------------------------------------------------------
-- La boucle, et les passages (Bourg <-> Vallée)
---------------------------------------------------------------------------
hook_event(HOOK_ON_WARP, function()
    jeu.poses, jeu.donnee, jeu.donner = nil, nil, nil
    local m = gMarioStates[0]
    if lieu() == LEVEL_VALLEE and m.health < 0x100 then m.health = 0x880 end
end)

local precedent = 0
hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 or plongeon_en_cours() then return end
    local niv, zone = lieu()
    if niv ~= precedent then
        jeu = {}
        if niv == LEVEL_VALLEE then
            djui_popup_create(string.format("La Vallée du Miroir\n%d / 5 étoiles", etoiles_trouvees(LEVEL_VALLEE)), 3)
            if m.health < 0x100 then m.health = 0x880 end
        end
        precedent = niv
    end
    dialogues(niv == LEVEL_VALLEE)
    -- la porte du nord du Bourg
    if niv == LEVEL_VILLAGE and zone == 1 then
        local p = DV.porte_nord
        if m.pos.z < p[3] - 200 and m.pos.z > p[3] - 700 and math.abs(m.pos.x) < 450 and m.pos.y < 900 and not jeu.part then
            jeu.part = true
            warp_to_warpnode(LEVEL_VALLEE, 1, 0, 0x0A)
        end
        return
    end
    if niv ~= LEVEL_VALLEE then return end
    regler_etoiles_carnet(ETOILES, false, nil)
    poser()
    miroirs_update(m)
    -- le retour au Bourg
    if m.pos.z > D.porte_bourg[3] + 150 and math.abs(m.pos.x) < 450 and not jeu.part then
        jeu.part = true
        warp_to_warpnode(LEVEL_VILLAGE, 1, 0, 0x16)
        return
    end
    -- la porte du royaume, fermée : la suite de l'aventure
    local r = D.porte_royaume
    local pres = math.abs(m.pos.x) < 600 and m.pos.z < r[3] + 350
    if pres and not jeu.pres then
        djui_popup_create("LA PORTE DU ROYAUME\nElle est fermée... pour l'instant.", 3)
    end
    jeu.pres = pres
    jeu.action = m.action
end)

-- (pour les tests)
_G.ValleeTests = {
    nombre = nombre,
    effacer = function() for b = 0, 2 do carnet_effacer("vallee", b) end end,
}

hook_chat_command("vallee", "Aller dans la Vallée du Miroir (au nord de Bourg-Champignon)", function(msg)
    warp_to_warpnode(LEVEL_VALLEE, 1, 0, 0x0A)
    return true
end)
