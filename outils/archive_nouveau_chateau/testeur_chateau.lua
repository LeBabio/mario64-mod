-- name: Testeur du nouveau chateau
-- description: Parcourt le nouveau rez-de-chaussee : portes, verrous, tableaux, secrets, etages. Journal dans la console (TEST: ...).

local GALERIE = 51

local function log(msg) print("TEST: " .. msg) end
local function niv() local np = gNetworkPlayers[0]; return np.currLevelNum, np.currAreaIndex end

-- Pièces du rez-de-chaussée (x0, x1, z0, z1)
local P = {
    vestibule = { -600, 600, -2950, -2150 }, hall = { -1100, 1100, -5300, -3050 }, trone = { -1100, 1100, -6400, -5400 },
    couo = { -3400, -1200, -3350, -2800 }, coue = { 1200, 3400, -3350, -2800 },
    manger = { -3400, -1200, -5000, -3450 }, cuisine = { -3400, -2250, -6400, -5100 }, office = { -2150, -1200, -6400, -5100 },
    biblio = { 1200, 3400, -5000, -3450 }, salon = { 2250, 3400, -6400, -5100 }, trophees = { 1200, 2150, -6400, -5100 },
}

local function dans(nom, area)
    return function()
        local m = gMarioStates[0]; local l, a = niv(); local r = P[nom]
        return l == LEVEL_CASTLE and a == (area or 1) and m.pos.x > r[1] and m.pos.x < r[2] and m.pos.z > r[3] and m.pos.z < r[4]
    end
end
local function niveau(lvl, area) return function() local l, a = niv(); return l == lvl and (area == nil or a == area) end end

local PORTES = { id_bhvDoor, id_bhvDoorWarp, id_bhvStarDoor }
local function porte_proche(x, z)
    local best, d = nil, 1e9
    for _, b in ipairs(PORTES) do
        local o = obj_get_first_with_behavior_id(b)
        while o ~= nil do
            local dd = (o.oPosX - x) ^ 2 + (o.oPosZ - z) ^ 2
            if dd < d then best, d = o, dd end
            o = obj_get_next_with_same_behavior_id(o)
        end
    end
    return best
end

local marche = nil
local function placer(x, y, z, yaw, action)
    local m = gMarioStates[0]
    m.pos.x, m.pos.y, m.pos.z = x, y, z
    vec3f_set(m.vel, 0, 0, 0); m.forwardVel = 0
    m.faceAngle.y = yaw
    set_mario_action(m, action or ACT_IDLE, 0)
end
-- Place Mario en (x, z) et le fait marcher vers la porte la plus proche du point (px, pz).
local function vers_porte(x, z, px, pz)
    return function()
        local o = porte_proche(px, pz)
        if o == nil then log("ERREUR aucune porte pres de " .. px .. "," .. pz); return false end
        local cx, cz = o.oPosX + 77 * coss(o.oFaceAngleYaw), o.oPosZ - 77 * sins(o.oFaceAngleYaw)
        local y = find_floor_height(x, o.oPosY + 200, z)
        local yaw = atan2s(cz - z, cx - x)
        placer(x, y, z, yaw)
        marche = { yaw = yaw }
        return true
    end
end
-- Saut vers un mur (tableau, niche) depuis (x, z) en direction de yaw.
local saut = nil
local function sauter(x, z, yaw)
    return function()
        placer(x, 0, z, yaw)
        saut = { yaw = yaw, t = 0 }
        return true
    end
end

-- Warps vus et redirections (on évite l'écran de choix d'étoile des niveaux)
local dernierWarp = nil
local REDIRIGE = { [LEVEL_BOB] = 0x64, [LEVEL_CCM] = 0x65, [LEVEL_WF] = 0x66, [LEVEL_JRB] = 0x67,
                   [LEVEL_PSS] = 0x23, [LEVEL_SA] = 0x28, [LEVEL_BITDW] = 0x25, [LEVEL_TOTWC] = 0x23 }
hook_event(HOOK_BEFORE_WARP, function(l, a, n, arg)
    log(string.format("  (warp demande vers niveau=%d zone=%d noeud=0x%X arg=%d)", l, a, n, arg))
    dernierWarp = l
    if REDIRIGE[l] ~= nil then
        return { destLevel = LEVEL_CASTLE, destArea = 1, destWarpNode = REDIRIGE[l] }
    end
    return nil
end)
local function warp_vers(lvl) return function() return dernierWarp == lvl end end
local function et(f1, f2) return function() return f1() and f2() end end

local etapes = {}
local function E(nom, action, condition, limite) table.insert(etapes, { nom = nom, action = action, condition = condition, limite = limite or 1100 }) end
local function rien() return true end

local etoiles = 0
local function donner(n) return function()
    -- de vraies étoiles dans la sauvegarde (le jeu compte celles-là pour les portes)
    for c = 0, 2 do save_file_set_star_flags(get_current_save_file_num() - 1, c, 0x7F) end
    log("  total d'etoiles dans la sauvegarde : " .. save_file_get_total_star_count(get_current_save_file_num() - 1, 0, 24))
    etoiles = n; save_file_set_flags(SAVE_FLAG_HAVE_KEY_1 | SAVE_FLAG_HAVE_KEY_2 | SAVE_FLAG_UNLOCKED_UPSTAIRS_DOOR | SAVE_FLAG_UNLOCKED_BASEMENT_DOOR
        -- portes déjà déverrouillées (sinon le jeu affiche un message qu'il faut fermer avec A)
        | SAVE_FLAG_UNLOCKED_WF_DOOR | SAVE_FLAG_UNLOCKED_CCM_DOOR | SAVE_FLAG_UNLOCKED_JRB_DOOR | SAVE_FLAG_UNLOCKED_BITDW_DOOR); return true end end

-- 1. Entrée depuis le parc
E("entrer par la grande porte", function()
    local m = gMarioStates[0]
    local o = porte_proche(0, -2150)
    if o == nil then log("ERREUR pas de porte dans le parc"); return false end
    return vers_porte(o.oPosX + 77 * coss(o.oFaceAngleYaw), o.oPosZ - 77 * sins(o.oFaceAngleYaw) + 300, o.oPosX, o.oPosZ)()
end, dans("vestibule"))
E("donner 20 etoiles et les cles", donner(20), rien, 5)
E("couloir -> salle a manger", vers_porte(-2300, -3100, -2300, -3400), dans("manger"))
E("salle a manger -> cuisine (3 etoiles)", vers_porte(-2825, -4750, -2825, -5050), dans("cuisine"))
E("tableau Mont Frigo", sauter(-3100, -5750, 0xC000), et(warp_vers(LEVEL_CCM), dans("cuisine")))
E("cuisine -> salle a manger", vers_porte(-2825, -5350, -2825, -5050), dans("manger"))
E("tableau Bob-omb", sauter(-3100, -4225, 0xC000), et(warp_vers(LEVEL_BOB), dans("manger")))
E("salle a manger -> office", vers_porte(-1675, -4750, -1675, -5050), dans("office"))
E("toboggan (trou de l'office)", function() placer(-1400, 5, -6600, 0x8000, ACT_CRAWLING); return true end, et(warp_vers(LEVEL_PSS), dans("hall")))
E("revenir dans l'office", function() placer(-1675, 0, -5800, 0x8000); return true end, dans("office"), 30)
E("office -> sous-sol (cle 2)", vers_porte(-1675, -5900, -1675, -6400), niveau(LEVEL_CASTLE, 3))
E("sous-sol -> office", function()
    local m = gMarioStates[0]
    local o = porte_proche(m.pos.x, m.pos.z)
    return vers_porte(m.pos.x, m.pos.z, o.oPosX, o.oPosZ)()
end, dans("office"))
E("grand hall -> salle du trone (8 etoiles)", vers_porte(0, -5000, 0, -5350), dans("trone"))
E("trappe de Bowser", function() placer(0, 0, -5650, 0x8000); marche = { yaw = 0x8000 }; return true end, et(warp_vers(LEVEL_BITDW), dans("trone")))
E("balcon -> etage (cle 1)", vers_porte(0, -5000, 0, -5300), niveau(LEVEL_CASTLE, 2))
E("etage -> balcon", function()
    local m = gMarioStates[0]
    local o = porte_proche(m.pos.x, m.pos.z)
    return vers_porte(m.pos.x, m.pos.z, o.oPosX, o.oPosZ)()
end, function() local m = gMarioStates[0]; return dans("hall")() and m.pos.y > 550 end)
E("couloir -> bibliotheque", vers_porte(2300, -3100, 2300, -3400), dans("biblio"))
E("tableau Whomp", sauter(3100, -4225, 0x4000), et(warp_vers(LEVEL_WF), dans("biblio")))
E("bibliotheque -> salon (3 etoiles)", vers_porte(2825, -4750, 2825, -5050), dans("salon"))
E("tableau Baie des pirates", sauter(3100, -5750, 0x4000), et(warp_vers(LEVEL_JRB), dans("salon")))
E("aquarium", sauter(2825, -6150, 0x8000), et(warp_vers(LEVEL_SA), dans("salon")))
E("salon -> bibliotheque", vers_porte(2825, -5350, 2825, -5050), dans("biblio"))
E("bibliotheque -> trophees", vers_porte(1675, -4750, 1675, -5050), dans("trophees"))
E("trophees -> cour", vers_porte(1675, -5900, 1675, -6400), niveau(LEVEL_CASTLE_COURTYARD))
E("cour -> trophees", function()
    local m = gMarioStates[0]
    local o = porte_proche(m.pos.x, m.pos.z)
    return vers_porte(m.pos.x, m.pos.z, o.oPosX, o.oPosZ)()
end, dans("trophees"))
E("couloir ouest -> Grande Galerie", function() placer(-3000, 0, -3075, 0xC000); marche = { yaw = 0xC000 }; return true end, niveau(GALERIE, 1))
E("Galerie -> chateau", function()
    local o = porte_proche(77, 600)
    return vers_porte(0, 300, o.oPosX, o.oPosZ)()
end, dans("couo"))
E("retour au chateau", function() warp_to_level(LEVEL_CASTLE, 1, 0); return true end, dans("vestibule"))
-- En dernier : un dialogue « il faut N étoiles » resté ouvert bloquerait les portes suivantes.
E("retirer les etoiles", function()
    for c = 0, 2 do save_file_remove_star_flags(get_current_save_file_num() - 1, c, 0x7F) end
    log("  total d'etoiles : " .. save_file_get_total_star_count(get_current_save_file_num() - 1, 0, 24))
    return true end, rien, 5)
E("verrou salle du trone (8 etoiles, 0 etoile)", vers_porte(0, -5000, 0, -5350), nil, 240)
E("sortie par la grande porte", vers_porte(0, -2500, 0, -2150), niveau(LEVEL_CASTLE_GROUNDS))

-- Maintient le bouton A pendant les sauts (sinon le jeu raccourcit le saut, comme pour un vrai joueur)
hook_event(HOOK_BEFORE_MARIO_UPDATE, function(m)
    if m.playerIndex == 0 and saut ~= nil and saut.t >= 1 and saut.t < 40 then
        m.controller.buttonDown = m.controller.buttonDown | A_BUTTON
    end
end)

-- Boucle
local etape, timer, debut = 1, 0, 0
hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    debut = debut + 1
    if debut < 150 then return end

    if marche ~= nil and (m.action == ACT_IDLE or m.action == ACT_WALKING or m.action == ACT_DECELERATING or m.action == ACT_BRAKING) then
        m.faceAngle.y = marche.yaw
        if m.action ~= ACT_WALKING then set_mario_action(m, ACT_WALKING, 0) end
        m.forwardVel = 14
    end
    if saut ~= nil then
        saut.t = saut.t + 1
        if saut.t == 2 then
            m.faceAngle.y = saut.yaw
            set_mario_action(m, ACT_JUMP, 0)
            m.vel.y = 52            -- un vrai saut (le changement d'action seul ne donne pas l'élan)
            m.forwardVel = 24
        elseif saut.t > 2 and saut.t < 40 and (m.action & ACT_FLAG_AIR) ~= 0 then
            m.faceAngle.y = saut.yaw
            m.forwardVel = 24
            -- courbe d'un saut complet (A maintenu) : 52 puis -4 par image
            if saut.t <= 14 then m.vel.y = 52 - 4 * (saut.t - 2) end
        elseif saut.t >= 40 then
            saut = nil
        end
    end

    timer = timer + 1
    if timer == -40 then print("CAPTURE " .. string.format("%02d", etape - 1)) end
    local e = etapes[etape]
    if e == nil then
        if timer == -30 then log("FIN") end
        return
    end
    if timer == 1 then
        log(string.format("ETAPE %d : %s", etape, e.nom))
        dernierWarp = nil
        if not e.action() then log("ECHEC (action) " .. e.nom); etape = etape + 1; timer = -90; marche = nil; saut = nil end
        return
    end
    if timer < 20 then return end
    local l, a = niv()
    local etat = string.format("(niveau %d zone %d, X=%d Y=%d Z=%d, action=0x%X)", l, a, math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z), m.action)
    if e.condition ~= nil and e.condition() then
        log("OK " .. e.nom .. "  " .. etat)
        marche, saut = nil, nil
        etape = etape + 1; timer = -90
    elseif timer > e.limite then
        if e.condition == nil then log("OK " .. e.nom .. " : bloque comme prevu " .. etat)
        else log("ECHEC " .. e.nom .. "  " .. etat) end
        marche, saut = nil, nil
        etape = etape + 1; timer = -90
    end
end)
